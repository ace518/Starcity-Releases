extends RefCounted
## Sparse ground navigation. Coordinates in the chart are integer walking cells.
## Every saved [z, left, right] run contains only open cells. Equal runs on
## successive rows form a single convex rectangle. Adjacent rectangles must
## overlap in x, so diagonally touching corners never connect two routes.
const FORMAT=2
const PAD=36.
const MIN_SIDE=864.
const TILE_WIDTH=14.
var pitch=.5625
var region:Rect2i
var graph=AStar2D.new()
var runs=PackedInt32Array()
var row_start=PackedInt32Array()
var owners=PackedInt32Array()
var left=PackedInt32Array()
var right=PackedInt32Array()
var top=PackedInt32Array()
var bottom=PackedInt32Array()
var groups=PackedInt32Array()
var open_count=0
var last_ms=0
var last_corridor=0
var last_points=0
var paths_taken=0
var max_us=0
var total_us=0

func is_in_boundsv(p:Vector2i)->bool:
	return region.has_point(p)
func rectangle(p:Vector2i)->int:
	if not region.has_point(p):return -1
	var row=p.y-region.position.y
	var low=row_start[row]
	var high=row_start[row+1]-1
	while low<=high:
		var i=(low+high)>>1
		if p.x<runs[3*i+1]:high=i-1
		elif p.x>runs[3*i+2]:low=i+1
		else:return owners[i]
	return -1
func is_point_solid(p:Vector2i)->bool:
	return rectangle(p)<0
func connected(a:Vector2i,b:Vector2i)->bool:
	var m=rectangle(a)
	var n=rectangle(b)
	return m>=0 and n>=0 and groups[m]==groups[n]
func get_id_path(a:Vector2i,b:Vector2i)->Array[Vector2i]:
	# Same return type as AStarGrid2D.get_id_path. proof.gd's grid() can hand
	# back either class, and returning rectangle ids here crashed the engine.
	var cells:Array[Vector2i]=[]
	for p in get_point_path(a,b):cells.append(Vector2i((p/pitch).round()))
	return cells
func corridor_ids(a:Vector2i,b:Vector2i)->PackedInt64Array:
	var m=rectangle(a)
	var n=rectangle(b)
	if m<0 or n<0 or groups[m]!=groups[n]:return PackedInt64Array()
	return graph.get_id_path(m,n)
func get_point_path(a:Vector2i,b:Vector2i)->PackedVector2Array:
	var start=Time.get_ticks_usec()
	var rects=corridor_ids(a,b)
	if rects.is_empty():return PackedVector2Array()
	var points=string_pull(rects,a,b)
	var path=PackedVector2Array()
	path.append(Vector2(a)*pitch)
	var prev=a
	for goal in points:
		if goal==prev:continue
		var delta=goal-prev
		var steps=maxi(absi(delta.x),absi(delta.y))
		var p=Vector2(prev)
		var direction=Vector2(delta)/steps
		for j in steps:
			var q=Vector2i((p+direction*(j+1)).round())
			path.append(Vector2(q)*pitch)
		prev=goal
	last_corridor=rects.size()
	last_points=points.size()
	paths_taken+=1
	var us=Time.get_ticks_usec()-start
	total_us+=us
	max_us=maxi(max_us,us)
	return path
func turn(a:Vector2i,b:Vector2i,c:Vector2i)->int:
	return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
func string_pull(corridor:PackedInt64Array,a:Vector2i,b:Vector2i)->Array[Vector2i]:
	# Both rows of a crossing are constrained to their common opening. Keep
	# a funnel through that sequence and turn at a jamb only when necessary.
	var output:Array[Vector2i]=[]
	var l0=a
	var r0=a
	var apex=a
	var li=0
	var ri=0
	var stop=2*(corridor.size()-1)+1
	var k=1
	while k<=stop:
		var l1=b
		var r1=b
		if k<stop:
			var id=(k-1)>>1
			var u=corridor[id]
			var v=corridor[id+1]
			var second=0 if k%2 else 1
			if top[v]>bottom[u] or top[u]>bottom[v]:
				var positive=top[v]>bottom[u]
				var z=(bottom[u]+second if positive else top[u]-second)
				var lo=maxi(left[u],left[v])
				var hi=mini(right[u],right[v])
				l1=Vector2i(lo if positive else hi,z)
				r1=Vector2i(hi if positive else lo,z)
			else:
				var positive=left[v]>right[u]
				var x=(right[u]+second if positive else left[u]-second)
				var lo=maxi(top[u],top[v])
				var hi=mini(bottom[u],bottom[v])
				l1=Vector2i(x,hi if positive else lo)
				r1=Vector2i(x,lo if positive else hi)
		if turn(apex,r0,r1)>=0:
			if apex==r0 or turn(apex,l0,r1)<0:
				r0=r1
				ri=k
			else:
				apex=l0
				output.append(apex)
				r0=apex
				ri=li
				k=li+1
				continue
		if turn(apex,l0,l1)<=0:
			if apex==l0 or turn(apex,r0,l1)>0:
				l0=l1
				li=k
			else:
				apex=r0
				output.append(apex)
				l0=apex
				li=ri
				k=ri+1
				continue
		k+=1
	output.append(b)
	return output

func set_bounds(game,cell:float):
	pitch=cell
	var radius=MIN_SIDE
	for ring in game.top_rings:
		for p in ring:radius=maxf(radius,maxf(absf(p.x),absf(p.y))+PAD)
	var size=ceili(radius/cell)
	region=Rect2i(-size,-size,2*size+1,2*size+1)
func crossings(rings:Array)->Array:
	var rows=[]
	rows.resize(region.size.y)
	for i in rows.size():rows[i]=[]
	for ring in rings:
		for i in ring.size():
			var a:Vector2=ring[i]
			var b:Vector2=ring[(i+1)%ring.size()]
			if a.y==b.y:continue
			var slope=(b.x-a.x)/(b.y-a.y)
			var first=ceili(minf(a.y,b.y)/pitch)
			var end=ceili(maxf(a.y,b.y)/pitch)
			for z in range(first,end):
				rows[z-region.position.y].append((a.x+(z*pitch-a.y)*slope)/pitch)
	return rows
func on_rounded_box(x:int,z:float,p:Vector2,u:Vector2,v:Vector2,w:float,d:float,r2:float)->bool:
	var rel=Vector2(x*pitch-p.x,z)
	var dx=maxf(.0,absf(rel.dot(u))-w)
	var dz=maxf(.0,absf(rel.dot(v))-d)
	return dx*dx+dz*dz<r2
func blocked_rows(objects:Array,r:float)->Array:
	var rows=[]
	rows.resize(region.size.y)
	for j in rows.size():rows[j]=[]
	var r2=r*r
	for ob in objects:
		# Upper and lower decks keep their own charts. The central stepped
		# rooms are sampled at their true height separately.
		if ob[5]>1.84 or ob[5]+ob[7]+.16<.0:continue
		var p:Vector2=ob[0]
		var u:Vector2=ob[1]
		var v:Vector2=ob[2]
		var w:float=ob[3]
		var d:float=ob[4]
		var ball:bool=ob[6]
		var xspan=w+r if ball else absf(u.x)*w+absf(v.x)*d+r
		var zspan=w+r if ball else absf(u.y)*w+absf(v.y)*d+r
		if absf(p.x)+xspan<72. and absf(p.y)+zspan<60.:continue
		var first=maxi(region.position.y,ceili((p.y-zspan)/pitch))
		var end=mini(region.end.y,floori((p.y+zspan)/pitch)+1)
		for z in range(first,end):
			var dz=z*pitch-p.y
			var x0=-xspan
			var x1=xspan
			if ball:
				var half=sqrt(maxf(.0,(w+r)*(w+r)-dz*dz))
				x0=-half
				x1=half
			else:
				# Intersect the only two slabs of the rotated rectangle first.
				# Clipping the rounded corners at both ends matches collision().
				if absf(u.x)>.000001:
					var center=-dz*u.y/u.x
					var half=(w+r)/absf(u.x)
					x0=maxf(x0,center-half)
					x1=minf(x1,center+half)
				if absf(v.x)>.000001:
					var center=-dz*v.y/v.x
					var half=(d+r)/absf(v.x)
					x0=maxf(x0,center-half)
					x1=minf(x1,center+half)
			var start=ceili((p.x+x0)/pitch)
			var last=floori((p.x+x1)/pitch)
			if not ball:
				while start<=last and not on_rounded_box(start,dz,p,u,v,w,d,r2):start+=1
				while last>=start and not on_rounded_box(last,dz,p,u,v,w,d,r2):last-=1
			if start<=last:rows[z-region.position.y].append(Vector2i(start,last))
	return rows
func add_run(z:int,lo:int,hi:int):
	if hi<lo:return
	if not runs.is_empty() and runs[-3]==z and lo<=runs[-1]+1:
		runs[-1]=maxi(runs[-1],hi)
		return
	runs.append(z)
	runs.append(lo)
	runs.append(hi)
func sample_inside(game,z:int,width:int,margin:float):
	var start=-width
	var p=Vector3(.0,.0,z*pitch)
	for x in range(-width,width+1):
		p.x=x*pitch
		p.y=0.
		p.y=game.terrain(p)
		if game.zone_of(p)!="" and not game.collision(p,margin):continue
		add_run(z,start,x-1)
		start=x+1
	add_run(z,start,width)
func make(game,cell:float,margin:float):
	var start=Time.get_ticks_msec()
	set_bounds(game,cell)
	runs.clear()
	var shore=crossings(game.top_rings)
	var blocks=blocked_rows(game.obstacles,margin)
	var center_x=floori(75./pitch)
	var center_z=floori(62./pitch)
	for t in shore.size():
		var z=t+region.position.y
		var center=absi(z)<=center_z
		var boundary:Array=shore[t]
		if boundary.is_empty() and not center:continue
		boundary.sort()
		var cuts:Array=blocks[t]
		cuts.sort()
		var spans=[]
		var j=0
		for k in range(0,boundary.size()-1,2):
			var x0=ceili(boundary[k])
			var x1=floori(boundary[k+1])
			while j<cuts.size() and cuts[j].x<=x1:
				var cut:Vector2i=cuts[j]
				if cut.x>x0:spans.append(Vector2i(x0,cut.x-1))
				x0=maxi(x0,cut.y+1)
				if cut.y>x1:break
				j+=1
			if x0<=x1:spans.append(Vector2i(x0,x1))
		if center:
			for span in spans:add_run(z,span.x,mini(span.y,-center_x-1))
			sample_inside(game,z,center_x,margin)
			for span in spans:add_run(z,maxi(span.x,center_x+1),span.y)
		else:
			for span in spans:add_run(z,span.x,span.y)
	compile()
	last_ms=Time.get_ticks_msec()-start
	print("Ground chart • ",open_count," open cells • ",runs.size()/3," spans • ",left.size()," rectangles • ",last_ms," ms")


func group(id:int)->int:
	var v=id
	while groups[v]!=v:
		groups[v]=groups[groups[v]]
		v=groups[v]
	return v
func join(u:int,v:int):
	var a=group(u)
	var b=group(v)
	if a!=b:groups[maxi(a,b)]=mini(a,b)
func divide(width:int):
	var split=PackedInt32Array()
	for j in range(0,runs.size(),3):
		var z=runs[j]
		var a=runs[j+1]
		var b=runs[j+2]
		while a<=b:
			var end=mini(b,a-posmod(a,width)+width-1)
			split.append(z)
			split.append(a)
			split.append(end)
			a=end+1
	runs=split
func compile():
	graph.clear()
	var width=ceili(TILE_WIDTH/pitch)
	divide(width)
	open_count=0
	left.clear()
	right.clear()
	top.clear()
	bottom.clear()
	groups.clear()
	var n=runs.size()/3
	row_start.resize(region.size.y+1)
	owners.resize(n)
	var ptr=0
	var links=PackedInt32Array()
	for row in region.size.y:
		row_start[row]=ptr
		var z=row+region.position.y
		var previous=row_start[row-1] if row>0 else 0
		var end=ptr
		while ptr<n and runs[3*ptr]==z:
			var a=runs[3*ptr+1]
			var b=runs[3*ptr+2]
			open_count+=b-a+1
			while previous<end and runs[3*previous+2]<a:previous+=1
			if previous<end and runs[3*previous+1]==a and runs[3*previous+2]==b and posmod(z,width)!=0:
				owners[ptr]=owners[previous]
				bottom[owners[ptr]]=z
			else:
				var id=left.size()
				owners[ptr]=id
				left.append(a)
				right.append(b)
				top.append(z)
				bottom.append(z)
				groups.append(id)
				var k=previous
				while k<end and runs[3*k+1]<=b:
					links.append(id)
					links.append(owners[k])
					join(id,owners[k])
					k+=1
			if ptr>end and runs[3*ptr-1]+1==a:
				var u=owners[ptr-1]
				var v=owners[ptr]
				if top[u]==z or top[v]==z:
					links.append(u)
					links.append(v)
					join(u,v)
			ptr+=1
	row_start[-1]=ptr
	if left.size()>0:
		graph.reserve_space(left.size())
		for i in left.size():
			groups[i]=group(i)
			graph.add_point(i,Vector2((left[i]+right[i])*.5,(top[i]+bottom[i])*.5))
		for i in range(0,links.size(),2):graph.connect_points(links[i],links[i+1])
func pack()->Dictionary:
	var bytes=var_to_bytes(runs)
	var compressed=bytes.compress(FileAccess.COMPRESSION_ZSTD)
	return {"key":"main","version":FORMAT,"x":region.position.x,"z":region.position.y,"w":region.size.x,"d":region.size.y,"bytes":bytes.size(),"runs":Marshalls.raw_to_base64(compressed)}
func restore(data:Dictionary,cell:float)->bool:
	if int(data.get("version",0))!=FORMAT:return false
	var count=int(data.get("bytes",0))
	if count<16 or count>48000000:return false
	var start=Time.get_ticks_msec()
	var compressed=Marshalls.base64_to_raw(data.get("runs",""))
	var bytes=compressed.decompress(count,FileAccess.COMPRESSION_ZSTD)
	var values=bytes_to_var(bytes)
	if not (values is PackedInt32Array) or values.size()%3!=0:return false
	region=Rect2i(int(data.x),int(data.z),int(data.w),int(data.d))
	if region.size.x<=0 or region.size.y<=0 or region.size.y>64000:return false
	pitch=cell
	runs=values
	compile()
	last_ms=Time.get_ticks_msec()-start
	print("Ground chart • ",left.size()," rectangles • ",last_ms," ms to load")
	return not left.is_empty()

