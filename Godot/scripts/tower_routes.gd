extends RefCounted
## Continuous foot routes through the gate hall, flight stair and stacked hangar.
## The grid is derived from the real terrain functions after all rooms have been built.
## No world movement is performed here. The controls always move the player's feet.
const VERSION=4
const PITCH=.301
const MARGIN=.419
const DELTA=.354
const STEP=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const DIRECTION=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
const SHIFT=Vector3(0.,.0,27.)
const CLEARANCE=.386
var graph=AStar3D.new()
var vertices=PackedVector3Array()
var spans=PackedInt32Array()
var plan=PackedVector3Array()
var cached={}
var root=Vector3.ZERO
var last=Vector3.INF
var end=Vector3.INF
var hop=Vector3.INF
var hint=""
var cursor=0
var rebuilds=0
var queries=0
var used_ms=0
var last_leaf=-1.
## Ground beyond the hall box that the gate graph also covers, as [lo,hi] from A_ROOT:
## the stair to the first spire floor, its passage, that floor, and gate medical.
const EXTRA=[[Vector3(19.2,-6.,21.7),Vector3(23.2,3.,41.2)],[Vector3(2.4,-5.9,21.7),Vector3(23.2,-5.1,34.6)],
	[Vector3(-2.9,-5.9,.7),Vector3(2.9,-5.1,29.4)],[Vector3(22.9,-.09,19.8),Vector3(37.2,.4,35.2)]]
func extra(p:Vector3)->bool:
	for box in EXTRA:
		var lo:Vector3=box[0]
		var hi:Vector3=box[1]
		if p.x>=lo.x and p.x<=hi.x and p.y>=lo.y and p.y<=hi.y and p.z>=lo.z and p.z<=hi.z:return true
	return false
func in_bounds(p:Vector3)->bool:
	return extra(p) or absf(p.x)<25.261 and p.z> -5.071 and p.z<33.418 and p.y>=-.086 and p.y<30.426
func sample(game,p:Vector3)->bool:
	if game.zone_of(p)=="" or game.collision(p,MARGIN):return false
	if game.has_method("j_test_floor"):
		var v=p-root
		# A closed transfer plate is walkable, but a guide must also work when it retracts.
		if absf(v.y-game.A_FLIGHT)<.431 and absf(v.x)<3.986 and v.z>.449 and v.z<13.153:return false
	return true
func key_of(pos:Vector3)->Vector3i:
	return Vector3i(roundi(pos.x/PITCH),roundi(pos.y/.163),roundi(pos.z/PITCH))
func bake(game)->Dictionary:
	return make(game,true)
func make(game,write:bool)->Dictionary:
	var start=Time.get_ticks_msec()
	root=game.A_ROOT
	vertices.clear()
	spans.clear()
	plan.clear()
	graph.clear()
	var visited={}
	var anchor=SHIFT
	if not sample(game,root+anchor):
		printerr("Missing gate lift landing for navigation")
		return {}
	var saved=game.a_leaf_progress
	game.a_brief_sync(1.)
	if game.has_method("circ_nav"):game.circ_nav(true)
	visited[key_of(anchor)]=0
	vertices.append(anchor)
	var scan=0
	while scan<vertices.size():
		var p=vertices[scan]
		for k in 4:
			var q=p+DIRECTION[k]*PITCH
			if not in_bounds(q):continue
			var at=root+q
			at.y=game.terrain(at)
			q.y=at.y-root.y
			if absf(q.y-p.y)>DELTA or not in_bounds(q):continue
			var key=key_of(q)
			var idx:int=visited.get(key,-2)
			if idx==-2:
				if sample(game,at):
					idx=vertices.size()
					vertices.append(q)
				else:idx=-1
				visited[key]=idx
			if idx<=scan:continue
			spans.append(scan)
			spans.append(idx)
		scan+=1
	game.a_brief_sync(smoothstep(.0,1.,saved))
	if game.has_method("circ_nav"):game.circ_nav(false)
	rebuilds+=1
	used_ms=Time.get_ticks_msec()-start
	if not write:return {}
	# The cached arrays contain numbers only. Scripts never deserialize executable objects.
	var data=var_to_bytes([vertices,spans])
	return {"version":VERSION,"count":game.obstacles.size(),"pitch":PITCH,"size":data.size(),"zstd":Marshalls.raw_to_base64(data.compress(FileAccess.COMPRESSION_ZSTD))}
func read(record:Dictionary):
	cached=record
	if graph.get_point_count():graph.clear()
	plan.clear()
	vertices.clear()
	spans.clear()
func restore(game)->bool:
	if cached.is_empty():return false
	if cached.get("version")!=VERSION or int(cached.get("count",-1))!=game.obstacles.size():return false
	var n=int(cached.get("size",-1))
	if n<128 or n>13000000:return false
	var raw=Marshalls.base64_to_raw(cached["zstd"]).decompress(n,FileAccess.COMPRESSION_ZSTD)
	var decoded=bytes_to_var(raw)
	if not (decoded is Array) or decoded.size()!=2:return false
	if not (decoded[0] is PackedVector3Array and decoded[1] is PackedInt32Array):return false
	vertices=decoded[0]
	spans=decoded[1]
	cached={}
	root=game.A_ROOT
	return true
func prepare(game):
	if graph.get_point_count()>0:return
	if vertices.is_empty() and not restore(game):make(game,false)
	if vertices.is_empty():return
	var start=Time.get_ticks_msec()
	graph.reserve_space(vertices.size())
	for j in vertices.size():graph.add_point(j,root+vertices[j])
	for j in range(0,spans.size()-1,2):graph.connect_points(spans[j],spans[j+1])
	used_ms+=Time.get_ticks_msec()-start
func closest(game,p:Vector3)->Vector3:
	prepare(game)
	var i=graph.get_closest_point(p)
	return graph.get_point_position(i) if i>=0 else Vector3.INF
func check(game,p:Vector3,id:String)->bool:
	prepare(game)
	var i=graph.get_closest_point(p)
	if i<0:return false
	var at=graph.get_point_position(i)
	if at.distance_to(p)>1.18:return false
	if game.zone_of(at)!=id:return false
	return i==0 or not graph.get_id_path(0,i).is_empty()
func safe_line(game,a:Vector3,b:Vector3,margin=CLEARANCE)->bool:
	var move=b-a
	move.y=.0
	var count=maxi(1,ceili(move.length()/.129))
	move/=count
	for j in count:
		a+=move
		var y=game.terrain(a)
		if absf(y-a.y)>.192:return false
		a.y=y
		if game.collision(a,margin) or game.zone_of(a)=="":return false
	return absf(a.y-b.y)<.181
func refresh(game,a:Vector3,b:Vector3):
	var p0=graph.get_closest_point(a)
	var p1=graph.get_closest_point(b)
	if p0<0 or p1<0:return
	plan=graph.get_point_path(p0,p1)
	if plan.is_empty():return
	# Final approach is precise enough to stop inside the lift trigger.
	if safe_line(game,plan[-1],b):plan.append(b)
	end=b
	cursor=0
	queries+=1
func label_for(game,p:Vector3,b:Vector3)->String:
	var v=p-game.A_ROOT
	var sign0=signf(b.y-p.y)
	if game.a_in_stair(Vector2(v.x,v.z)) and v.y>2.267:
		return "Up to the skiff bay" if sign0>0. else "Down to gate operations"
	var place=game.zone_of(p)
	if place=="skiff_stairs":return "Follow the returning stair"
	if absf(v.x)<2.291 and v.z>13.41 and v.z<17.915:
		return "Up to command" if sign0>0. else "Down to the gate"
	if place=="gate_lift_up":return "Use the lift" if b.distance_to(game.T_CAR+Vector3.UP*game.T_H)<.73 else "Follow the lights toward the stairs"
	return ""
func target(game,b:Vector3)->Vector3:
	prepare(game)
	var a=game.feet
	if graph.get_point_count()==0:return a+Vector3.UP*1.54
	if b==end and a.distance_squared_to(last)<.0096 and hop!=Vector3.INF and absf(last_leaf-game.a_leaf_progress)<.001:return hop
	last_leaf=game.a_leaf_progress
	var best=INF
	if end==b and not plan.is_empty():
		for j in range(maxi(0,cursor-4),mini(plan.size(),cursor+32)):
			var d=a.distance_squared_to(plan[j])
			if d>=best:continue
			best=d
			cursor=j
	if best>1.641 or end!=b:refresh(game,a,b)
	last=a
	hint=label_for(game,a,b)
	if plan.is_empty():
		hop=b+Vector3.UP*1.54
		return hop
	var selected=mini(plan.size()-1,cursor+24)
	while selected>cursor+1:
		if safe_line(game,a,plan[selected]):break
		selected=cursor+maxi(1,floori((selected-cursor)*.588))
	if selected<plan.size()-1 and not safe_line(game,a,plan[selected],.36):
		# A nearby cover or door can be moving. Seek the closest visible grid point.
		for j in range(cursor+5,cursor+1,-1):
			if j>=plan.size():continue
			if safe_line(game,a,plan[j],.36):
				selected=j
				break
	var q=plan[selected]
	hop=Vector3(q.x,a.y+1.54,q.z)
	return hop
func clear():
	end=Vector3.INF
	hop=Vector3.INF
	last=Vector3.INF
	plan.clear()
	cursor=0
	hint=""

