extends "res://scripts/hull_strakes.gd"
## Low service equipment on the empty outer aprons of the six piers.
## Contract: build_pier_fields() runs after build_hull_strakes and before build_lightmap, so every
## collider it must avoid already exists. One merged mesh per material per pier; no per-frame work.
## Flat panel runs stay at most 0.09 m high and have no collision. Raised casings have one box
## collider each and always keep FIELD_LANE of open deck to every other collider.

const FIELD_TRIS_PER_PIER:=7300
const FIELD_LANE:=2.8          # open deck kept round every raised casing
const FIELD_RIM:=6.0           # bare deck at the sea edge
const FIELD_ROAD:=22.0         # half-width left clear along each pier's centre line
const FIELD_CORE:=150.0        # nothing inside this radius of the main tower
const FIELD_MODULE:=14.0
const FIELD_PITCH:=15.6        # module pitch along a run
const FIELD_SIZE:=[1.0,0.92,1.08,0.88,1.12,0.96] # per pier

var field_log:=[]              # per pier: {tris, meshes, panels, casings}
var field_parts:=[]            # [pier, centre, axis, half_length, half_width, height]
var field_tools:={}
var field_tris:=0
var field_grid:={}             # Vector2i -> Array of [centre, ax, az, hx, hz]
var field_rim:={}              # same cells, holding the sea edges
var field_keep_polys:=[]
var field_keep_discs:=[]       # [Vector2, radius]
var field_keep_lines:=[]       # [from, to]

func build_pier_fields()->void:
	field_log=[]
	field_parts=[]
	_fields_survey()
	for pier in 6:
		_fields_pier(pier)
	field_grid.clear()
	field_rim.clear()

## Everything the fields must stay off.
func _fields_survey()->void:
	field_grid={}
	field_keep_polys=[]
	field_keep_discs=[]
	field_keep_lines=[]
	for o in obstacles:
		if o[5]>-1.5 and o[5]<3.0:
			_field_block(o[0],o[1],o[2],o[3],o[4])
	field_rim={}
	for ring:PackedVector2Array in top_rings:
		for k in ring.size():
			var from:=ring[k]
			var to:=ring[(k+1)%ring.size()]
			var along:=(to-from).normalized()
			_field_block((from+to)*.5,along,along.orthogonal(),from.distance_to(to)*.5,0.,field_rim)
	var approaches:=[]
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/massing.json"))
	if data is Dictionary:
		for c in data.get("keep_clear",[]):
			var reach:=float(c.radius)+7.0
			field_keep_discs.append([Vector2(c.x,c.z),maxf(reach,8.0)])
			if c.kind in ["transporter","pier_stop","grounding","pad"]:approaches.append(Vector2(c.x,c.z))
		for b in data.get("buildings",[]):
			var poly:=PackedVector2Array()
			for q in b.get("footprint",[]):poly.append(Vector2(q[0],q[1]))
			if poly.size()>2:field_keep_polys.append(poly)
			if b.has("approach"):
				var a:=Vector2(b.approach.x,b.approach.z)
				field_keep_discs.append([a,6.0])
				approaches.append(a)
	for lot in all_lots:
		var pier:=int(lot.i)
		var half_w:=float(lot.w)*.5
		var half_d:=float(lot.d)*.5
		var poly:=PackedVector2Array()
		# lots: x across the arm, z along it, w along the arm, d across it
		for s in [Vector2(-half_d,-half_w),Vector2(half_d,-half_w),Vector2(half_d,half_w),Vector2(-half_d,half_w)]:
			poly.append(_field_world(pier,float(lot.x)+s.x,float(lot.z)+s.y))
		field_keep_polys.append(poly)
		approaches.append(_field_world(pier,float(lot.x),float(lot.z)))
	# A straight walk from every door, stop and pad to its pier road stays clear.
	for a:Vector2 in approaches:
		for pier in 6:
			var local:=_field_local(pier,a)
			if local.y>FIELD_CORE-20. and absf(local.x)<260. and int(fposmod(atan2(a.x,a.y),TAU)*3./PI)%6==pier:
				field_keep_lines.append([a,_field_world(pier,0.,local.y)])

func _field_world(pier:int,u:float,d:float)->Vector2:
	var p:=rot(sector_angle(pier))*Vector3(u,0.,d)
	return Vector2(p.x,p.z)
func _field_local(pier:int,w:Vector2)->Vector2:
	var p:=rot(sector_angle(pier)).inverse()*Vector3(w.x,0.,w.y)
	return Vector2(p.x,p.z)

func _field_block(centre:Vector2,ax:Vector2,az:Vector2,hx:float,hz:float,grid:Dictionary=field_grid)->void:
	var reach:=Vector2(hx,hz).length()
	var entry:=[centre,ax,az,hx,hz]
	for i in range(floori((centre.x-reach)/24.),floori((centre.x+reach)/24.)+1):
		for j in range(floori((centre.y-reach)/24.),floori((centre.y+reach)/24.)+1):
			var key:=Vector2i(i,j)
			if not grid.has(key):grid[key]=[]
			grid[key].append(entry)

## Separating-axis test of two ground rectangles, the first grown by margin.
func _field_hits(c:Vector2,a:Vector2,hl:float,hw:float,margin:float,grid:Dictionary=field_grid)->bool:
	var b:=a.orthogonal()
	var reach:=Vector2(hl,hw).length()+margin
	for i in range(floori((c.x-reach)/24.),floori((c.x+reach)/24.)+1):
		for j in range(floori((c.y-reach)/24.),floori((c.y+reach)/24.)+1):
			for e in grid.get(Vector2i(i,j),[]):
				var d:Vector2=e[0]-c
				var apart:=false
				for axis:Vector2 in [a,b,e[1],e[2]]:
					var mine:=(hl+margin)*absf(axis.dot(a))+(hw+margin)*absf(axis.dot(b))
					var theirs:float=e[3]*absf(axis.dot(e[1]))+e[4]*absf(axis.dot(e[2]))
					if absf(axis.dot(d))>mine+theirs:
						apart=true
						break
				if not apart:return true
	return false

func _field_free(pier:int,c:Vector2,a:Vector2,hl:float,hw:float,height:float)->bool:
	var b:=a.orthogonal()
	var local:=_field_local(pier,c)
	var reach:=Vector2(hl,hw).length()
	if c.length()<FIELD_CORE or absf(local.x)<FIELD_ROAD+reach:return false
	if sea_deck(c)!="pier_"+PIER_IDS[pier]:return false
	for s in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2.ZERO]:
		if not inside_deck(c+a*s.x*hl+b*s.y*hw):return false
	if _field_hits(c,a,hl,hw,FIELD_RIM,field_rim):return false
	for disc in field_keep_discs:
		if c.distance_to(disc[0])<disc[1]+reach:return false
	for line in field_keep_lines:
		if Geometry2D.get_closest_point_to_segment(c,line[0],line[1]).distance_to(c)<3.0+(reach if height>.1 else hw):return false
	for poly:PackedVector2Array in field_keep_polys:
		if Geometry2D.is_point_in_polygon(c,poly):return false
		for k in poly.size():
			if Geometry2D.get_closest_point_to_segment(c,poly[k],poly[(k+1)%poly.size()]).distance_to(c)<reach+3.5:return false
	return not _field_hits(c,a,hl,hw,FIELD_LANE if height>.1 else .5)

func _fields_pier(pier:int)->void:
	var dice:=RandomNumberGenerator.new()
	dice.seed=44017+pier*131
	var size:float=FIELD_SIZE[pier]
	start("Pier equipment "+PIER_NAMES[pier])
	field_tools={}
	field_tris=0
	var tally:={"tris":0,"meshes":0,"panels":0,"casings":0}
	# Field seeds on a staggered lattice; a loose pull to the tower clusters, then thinning outward.
	var seeds:=[]
	var row:=0
	var d:=FIELD_CORE+12.
	while d<760.:
		var u:=-330.+(29. if row%2 else 0.)
		while u<=330.:
			var w:=_field_world(pier,u+dice.randf_range(-4.,4.),d+dice.randf_range(-5.,5.))
			if sea_deck(w)=="pier_"+PIER_IDS[pier] and absf(_field_local(pier,w).x)>FIELD_ROAD+6.:
				var near:=1e9
				for poly:PackedVector2Array in field_keep_polys:near=minf(near,w.distance_to(poly[0]))
				seeds.append([near*.3+dice.randf_range(0.,170.),w])
			u+=58.
		d+=46.
		row+=1
	seeds.sort_custom(func(x,y):return x[0]<y[0])
	for seed_entry in seeds:
		if field_tris>FIELD_TRIS_PER_PIER-420:break
		var centre:Vector2=seed_entry[1]
		var local:=_field_local(pier,centre)
		var side:=1. if local.x>0. else -1.
		# Runs rake away from the road, like the angled traces of the deck plan.
		var heading:=_field_world(pier,side*sin(deg_to_rad(30.)),cos(deg_to_rad(30.))).normalized()
		var across:=heading.orthogonal()
		var count:=dice.randi_range(3,5)
		for lane in [0,-1,1]:
			var raised:bool=lane==0
			var n:int=count if raised else count-1
			var shift:float=0. if raised else dice.randf_range(-.6,.6)*FIELD_PITCH
			var own:=[]
			for k in n:
				if field_tris>FIELD_TRIS_PER_PIER-80:break
				var t:=(float(k)+.5)/n
				var taper:=.52+.48*sin(PI*t) # full in the middle, narrow and low at both ends
				var hl:=FIELD_MODULE*.5*size*(.86+.14*taper)*(.82 if raised else 1.)
				var hw:=(3.0 if raised else 2.7)*size*taper
				var height:=(1.1+1.35*taper*taper)*size if raised else .085
				var c:Vector2=centre+heading*((k-(n-1)*.5)*FIELD_PITCH*size+shift)+across*(lane*12.2*size)
				if not _field_free(pier,c,heading,hl,hw,height):continue
				if raised:
					_field_casing(c,heading,hl,hw,height,side,k)
					tally.casings+=1
				else:
					_field_panel(c,heading,hl,hw,side*lane,k)
					tally.panels+=1
				field_parts.append([pier,c,heading,hl,hw,height])
				own.append([c,heading,heading.orthogonal(),hl,hw])
			# Registered after the lane, so modules of one run can sit close together.
			for e in own:_field_block(e[0],e[1],e[2],e[3],e[4])
	for key:String in field_tools:
		var tool:SurfaceTool=field_tools[key]
		tool.index()
		var node:=unique(tool.commit(),O,mats[key.get_slice(":",0)],0.,key.ends_with(":1"))
		node.name="fields_"+key.replace(":","_")
		tally.meshes+=1
	field_tools={}
	tally.tris=field_tris
	field_log.append(tally)

func _field_face(mat:String,points:Array,n:Vector3,casts:bool)->void:
	var key:=mat+(":1" if casts else ":0")
	if not field_tools.has(key):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		field_tools[key]=tool
	add_face(field_tools[key],points,n)
	field_tris+=points.size()-2

## Ground point in a module's own axes: x along the run, z across it.
func _field_at(c:Vector2,a:Vector2,x:float,y:float,z:float)->Vector3:
	var b:=a.orthogonal()
	return Vector3(c.x+a.x*x+b.x*z,y,c.y+a.y*x+b.y*z)

## Extruded convex outline with a top that may slope; top.size() == base.size().
func _field_solid(mat:String,base:Array,top:Array,casts:bool)->void:
	_field_face(mat,top,(top[1]-top[0]).cross(top[2]-top[0]).normalized()*(1. if (top[1]-top[0]).cross(top[2]-top[0]).y>0. else -1.),casts)
	var middle:=Vector3.ZERO
	for v:Vector3 in base:middle+=v/base.size()
	for i in base.size():
		var j:=(i+1)%base.size()
		var edge:Vector3=base[j]-base[i]
		var out:Vector3=edge.cross(top[i]-base[i]).normalized()
		if out.dot((base[i]+base[j])*.5-middle)<0.:out=-out
		_field_face(mat,[base[i],base[j],top[j],top[i]],out,casts)

## Interlocking chevron plate with a bronze lip and three raked radiator slots.
func _field_panel(c:Vector2,a:Vector2,hl:float,hw:float,rake:float,k:int)->void:
	var point:=hw*.55
	var base:=[]
	var top:=[]
	for q in [Vector2(-hl,-hw),Vector2(hl-point,-hw),Vector2(hl,0),Vector2(hl-point,hw),Vector2(-hl,hw),Vector2(-hl+point,0)]:
		base.append(_field_at(c,a,q.x,.0,q.y))
		top.append(_field_at(c,a,q.x,.06,q.y))
	# the outline is a chevron: cap it as two convex halves
	var skin:="steel" if k%3 else "alloy"
	_field_face(skin,[top[0],top[1],top[2],top[5]],Y,false)
	_field_face(skin,[top[5],top[2],top[3],top[4]],Y,false)
	for i in 6:
		var j:=(i+1)%6
		var edge:Vector3=base[j]-base[i]
		_field_face("gunmetal",[base[i],base[j],top[j],top[i]],Vector3(edge.z,0.,-edge.x).normalized(),false)
	for z in [-hw*.86,hw*.86]:
		_field_face("bronze",[_field_at(c,a,-hl*.72,.075,z-.13),_field_at(c,a,hl*.5,.075,z-.13),_field_at(c,a,hl*.5,.075,z+.13),_field_at(c,a,-hl*.72,.075,z+.13)],Y,false)
	var lean:=signf(rake)*hw*.45
	for i in 3:
		var x:=-hl*.45+i*hl*.36
		_field_face("void",[_field_at(c,a,x-lean,.068,-hw*.62),_field_at(c,a,x-lean+hl*.15,.068,-hw*.62),_field_at(c,a,x+lean+hl*.15,.068,hw*.62),_field_at(c,a,x+lean,.068,hw*.62)],Y,false)

## Angular service casing: sloped steel body, bronze saddle and dark side louvres.
func _field_casing(c:Vector2,a:Vector2,hl:float,hw:float,h:float,side:float,k:int)->void:
	var nose:=hl*.22
	var outline:=[Vector2(-hl,-hw*.55),Vector2(-hl+nose,-hw),Vector2(hl-nose,-hw),Vector2(hl,-hw*.55),Vector2(hl,hw*.55),Vector2(hl-nose,hw),Vector2(-hl+nose,hw),Vector2(-hl,hw*.55)]
	var plinth:=[]
	var lip:=[]
	for q in outline:
		plinth.append(_field_at(c,a,q.x,0.,q.y))
		lip.append(_field_at(c,a,q.x,.3,q.y))
	_field_solid("gunmetal",plinth,lip,true)
	# Canted hood: the high end alternates so neighbouring casings interlock.
	var high:=1. if k%2==0 else -1.
	var base:=[]
	var roof:=[]
	for q in [Vector2(-hl*.9,-hw*.8),Vector2(hl*.9,-hw*.8),Vector2(hl*.9,hw*.8),Vector2(-hl*.9,hw*.8)]:
		var tall:=h if q.x*high>0. else h*.56
		base.append(_field_at(c,a,q.x,.3,q.y))
		roof.append(_field_at(c,a,q.x*.86,tall,q.y*.55))
	_field_solid("steel" if k%3 else "alloy",base,roof,true)
	for x in [-hl*.36,hl*.36]:
		var y:=lerpf(h*.56,h,.5+x*high/(hl*1.548))+.07
		var run:=hl*.09
		var lift:=run*high*h*.44/(hl*1.548)
		_field_face("bronze",[_field_at(c,a,x-run,y-lift,-hw*.5),_field_at(c,a,x+run,y+lift,-hw*.5),_field_at(c,a,x+run,y+lift,hw*.5),_field_at(c,a,x-run,y-lift,hw*.5)],Y,false)
	for s in [-1.,1.]:
		for i in 3:
			var x:=-hl*.4+i*hl*.33
			# laid on the canted side, a hand proud of it so it never z-fights
			var tall:=lerpf(h*.56,h,clampf(.5+(x+hl*.1)*high/(hl*1.8),0.,1.))
			var foot:=.3+(tall-.3)*.12
			var head:=.3+(tall-.3)*.62
			var low:float=s*(hw*.77+.05)
			var up:float=s*(hw*.645+.05)
			_field_face("void",[_field_at(c,a,x,foot,low),_field_at(c,a,x+hl*.14,foot,low),_field_at(c,a,x+hl*.21,head,up),_field_at(c,a,x+hl*.07,head,up)],_field_at(c,a,0,0,s)-_field_at(c,a,0,0,0),false)
	# The box covers the plinth; its local x runs along the module.
	barrier(Vector3(c.x,0.,c.y),hl*2.,hw*2.,atan2(-a.y,a.x),false,h)
