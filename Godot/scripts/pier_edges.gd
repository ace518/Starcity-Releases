extends "res://scripts/pier_fields.gd"
## Mechanical bays set into the large outer hull faces of the six branches, over the hull strakes.
## Contract: build_pier_edges() runs after build_hull_strakes (it reads that mesh) and before
## build_lightmap. Visual only: no colliders, lamps, sites or new materials.
## One merged mesh per material per branch. Set edge_detail=0 before the build for the lean set.

const EDGE_TRIS_PER_PIER:=9000
const EDGE_BAYS_PER_PIER:=[34,34]   # lean, full
const EDGE_GAP:=16.0                # plain hull between bays, so it never reads as a fence
const EDGE_END:=7.0                 # bare hull at each corner of a coast span
const EDGE_WIDTH:=[21.0,26.0,23.0,22.0,19.0,24.0]
## Rib outline as (metres outward from the deck line, height). The back stays buried in the hull.
const EDGE_RIB:=[Vector2(.30,-1.15),Vector2(1.55,-1.60),Vector2(1.55,-2.75),Vector2(2.25,-3.15),
	Vector2(3.05,-3.70),Vector2(3.05,-5.75),Vector2(3.30,-6.45),Vector2(3.30,-7.45),Vector2(.30,-7.75)]

var edge_detail:=1
var edge_log:=[]                    # per branch: {tris, meshes, bays, lights}
var edge_bays:=[]                   # [branch, point, along, outward, width]
var edge_tools:={}
var edge_tris:=0
var edge_hull:={}                   # Vector2i(12 m cell) -> PackedVector3Array of strake triangles

func build_pier_edges()->void:
	edge_log=[]
	edge_bays=[]
	_edge_read_hull()
	var spans:=[]
	for i in 6:spans.append([])
	for ring:PackedVector2Array in top_rings:
		if absf(hs_area(ring))<1000.:continue
		for k in ring.size():
			var a:=ring[k]
			var b:=ring[(k+1)%ring.size()]
			var length:=a.distance_to(b)
			var width_needed:=14.0+EDGE_END*2.
			if length<width_needed or shared_edge(a,b):continue
			var mid:=(a+b)*.5
			if mid.length()<170.:continue
			var along:=(b-a)/length
			var out:=along.orthogonal()
			if inside_deck(mid+out*3.):out=-out
			if inside_deck(mid+out*3.) or not inside_deck(mid-out*3.) or on_terrace(mid+out*3.):continue
			spans[int(fposmod(atan2(mid.x,mid.y),TAU)*3./PI)%6].append([length,a,along,out])
	for pier in 6:
		_edge_pier(pier,spans[pier])
	edge_hull.clear()

## The strake mesh, bucketed so a bay can ask how far out the wall really is.
func _edge_read_hull()->void:
	edge_hull={}
	for stage_node in get_children():
		if not str(stage_node.name).begins_with("Hull strakes"):continue
		for node in stage_node.get_children():
			if not node is MeshInstance3D:continue
			var faces:PackedVector3Array=node.transform*node.mesh.get_faces()
			var shift:Transform3D=stage_node.transform
			for i in range(0,faces.size(),3):
				var p:=shift*faces[i]
				var q:=shift*faces[i+1]
				var r:=shift*faces[i+2]
				if maxf(p.y,maxf(q.y,r.y))<-4.6 or minf(p.y,minf(q.y,r.y))>-4.6:continue
				for x in range(floori(minf(p.x,minf(q.x,r.x))/12.),floori(maxf(p.x,maxf(q.x,r.x))/12.)+1):
					for z in range(floori(minf(p.z,minf(q.z,r.z))/12.),floori(maxf(p.z,maxf(q.z,r.z))/12.)+1):
						var key:=Vector2i(x,z)
						if not edge_hull.has(key):edge_hull[key]=PackedVector3Array()
						var list:PackedVector3Array=edge_hull[key]
						list.append_array([p,q,r])
						edge_hull[key]=list

## Outward distance of the strake belly at a point of the deck line, or -9 where there is none.
func edge_wall(at:Vector2,out:Vector2)->float:
	var from:=Vector3(at.x+out.x*8.,-4.6,at.y+out.y*8.)
	var dir:=Vector3(-out.x,0.,-out.y)
	var best:=-9.
	var seen:={}
	for step_m in [0.,3.,6.,9.,12.]:
		var probe:Vector3=from+dir*step_m
		var key:=Vector2i(floori(probe.x/12.),floori(probe.z/12.))
		if seen.has(key):continue
		seen[key]=true
		var list:PackedVector3Array=edge_hull.get(key,PackedVector3Array())
		for i in range(0,list.size(),3):
			var hit=Geometry3D.ray_intersects_triangle(from,dir,list[i],list[i+1],list[i+2])
			if hit!=null:best=maxf(best,8.-from.distance_to(hit))
	return best

## A bay needs open water ahead and an unbroken belly behind: no dock slot, seam or corner.
func _edge_clear(a:Vector2,along:Vector2,out:Vector2,from:float,width:float)->bool:
	var samples:=ceili(width/1.0)
	for i in samples+1:
		var p:=a+along*(from+width*i/samples)
		if i%4==0 and (inside_deck(p+out*5.) or inside_deck(p+out*12.) or not inside_deck(p-out*2.)):return false
		var wall:=edge_wall(p,out)
		if wall<2.1 or wall>2.56:return false
	return true

func _edge_pier(pier:int,spans:Array)->void:
	var dice:=RandomNumberGenerator.new()
	dice.seed=90210+pier*57
	edge_tools={}
	edge_tris=0
	var tally:={"tris":0,"meshes":0,"bays":0,"lights":0}
	spans.sort_custom(func(x,y):return x[0]>y[0])
	var base:float=EDGE_WIDTH[pier]
	for span in spans:
		var length:float=span[0]
		var a:Vector2=span[1]
		var along:Vector2=span[2]
		var out:Vector2=span[3]
		var u:float=EDGE_END+dice.randf_range(0.,5.)
		while u+14.<=length-EDGE_END:
			if tally.bays>=EDGE_BAYS_PER_PIER[edge_detail] or edge_tris>EDGE_TRIS_PER_PIER-600:break
			var width:=minf(base*dice.randf_range(.78,1.18),length-EDGE_END-u)
			# a bay may shrink to fit between the strake seams
			var placed:=false
			for share in [1.,.74,.55]:
				var w:float=maxf(width*share,11.)
				if u+w>length-EDGE_END or not _edge_clear(a,along,out,u,w):continue
				var centre:=a+along*(u+w*.5)
				var lit:bool=edge_detail>0 and tally.bays%4==1
				_edge_bay(pier,centre,along,out,w,lit)
				edge_bays.append([pier,centre,along,out,w])
				tally.bays+=1
				if lit:tally.lights+=1
				u+=w+EDGE_GAP*dice.randf_range(.8,1.7)
				placed=true
				break
			if not placed:u+=6.
	if not edge_tools.is_empty():
		start("Pier edges "+PIER_NAMES[pier])
		for mat:String in edge_tools:
			var tool:SurfaceTool=edge_tools[mat]
			tool.index()
			var node:=unique(tool.commit(),O,mats[mat],0.,false)
			node.name="edge_"+mat
			tally.meshes+=1
	edge_tools={}
	tally.tris=edge_tris
	edge_log.append(tally)

# --- bay pieces, in bay coordinates: u along the wall, y height, o outward from the deck line
var _eo:=Vector2.ZERO
var _et:=Vector2.ZERO
var _en:=Vector2.ZERO
func _ev(u:float,y:float,o:float)->Vector3:
	var p:=_eo+_et*u+_en*o
	return Vector3(p.x,y,p.y)
func _ed(u:float,y:float,o:float)->Vector3:
	return _ev(u,y,o)-_ev(0.,0.,0.)

func _edge_face(mat:String,points:Array,n:Vector3)->void:
	if not edge_tools.has(mat):
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		edge_tools[mat]=tool
	add_face(edge_tools[mat],points,n)
	edge_tris+=points.size()-2

## The stepped rib, swept from u0 to u1. `rake` slides its foot sideways, `reach` scales its depth.
func _edge_rib(mat:String,u:float,thick:float,rake:=0.,reach:=1.,first:=0,last:=8)->void:
	var near:=[]
	var far:=[]
	for k in range(first,last+1):
		var p:Vector2=EDGE_RIB[k]
		var o:=.3+(p.x-.3)*reach
		var slide:=rake*((p.y+1.15)/-6.6)
		near.append(_ev(u-thick*.5+slide,p.y,o))
		far.append(_ev(u+thick*.5+slide,p.y,o))
	for i in near.size()-1:
		var down:Vector3=near[i+1]-near[i]
		var n:Vector3=down.cross(far[i]-near[i]).normalized()
		if n.dot(_ed(0.,0.,1.))<-.001 or (absf(n.dot(_ed(0.,0.,1.)))<=.001 and n.y<0.):n=-n
		_edge_face(mat,[near[i],far[i],far[i+1],near[i+1]],n)
	# end caps as strips back to the buried face
	for side in [[near,-1.],[far,1.]]:
		var line:Array=side[0]
		for i in line.size()-1:
			var p:Vector2=EDGE_RIB[first+i]
			var q:Vector2=EDGE_RIB[first+i+1]
			var back_a:Vector3=line[i]+_ed(0.,0.,.3-(.3+(p.x-.3)*reach))
			var back_b:Vector3=line[i+1]+_ed(0.,0.,.3-(.3+(q.x-.3)*reach))
			_edge_face(mat,[line[i],line[i+1],back_b,back_a],_ed(side[1],0.,0.))

## A ledge or louvre from u0 to u1: top, front, underside and both ends.
func _edge_beam(mat:String,u0:float,u1:float,y0:float,y1:float,o:float,back:=2.3,drop:=0.)->void:
	var f:=[_ev(u0,y1-drop,o),_ev(u1,y1-drop,o),_ev(u1,y0,o),_ev(u0,y0,o)]
	var b:=[_ev(u0,y1,back),_ev(u1,y1,back),_ev(u1,y0,back),_ev(u0,y0,back)]
	_edge_face(mat,f,_ed(0.,0.,1.))
	_edge_face(mat,[b[0],b[1],f[1],f[0]],Vector3.UP)
	_edge_face(mat,[f[3],f[2],b[2],b[3]],Vector3.DOWN)
	_edge_face(mat,[b[0],f[0],f[3],b[3]],_ed(-1.,0.,0.))
	_edge_face(mat,[f[1],b[1],b[2],f[2]],_ed(1.,0.,0.))

## The shadow the ribs frame: a dark sheet just proud of the belly.
func _edge_back(u0:float,u1:float,y0:float,y1:float)->void:
	_edge_face("void",[_ev(u0,y1,2.54),_ev(u1,y1,2.54),_ev(u1,y0,2.54),_ev(u0,y0,2.54)],_ed(0.,0.,1.))

func _edge_bay(pier:int,centre:Vector2,along:Vector2,out:Vector2,width:float,lit:bool)->void:
	_eo=centre
	_et=along
	_en=out
	var h:=width*.5
	var full:=edge_detail>0
	match pier:
		0: # tall narrow slots between paired ribs, under one lintel
			_edge_back(-h,h,-6.3,-3.55)
			var n:=maxi(3,roundi(width/(3.6 if full else 5.6)))
			for i in n+1:_edge_rib("t_clad",-h+width*i/n,.9)
			_edge_beam("t_vault",-h-.6,h+.6,-3.55,-2.95,3.2)
			_edge_beam("t_vein",-h-.6,h+.6,-6.75,-6.30,3.42)
			if lit:_edge_beam("ice",-h*.5,h*.1,-3.72,-3.62,2.66,2.5)
		1: # stacked louvres held by three heavy ribs
			_edge_back(-h,h,-6.4,-3.4)
			for u in [-h,0.,h]:_edge_rib("t_clad",u,1.3)
			var rows:=4 if full else 2
			for i in rows:
				var y:float=-6.2+i*(2.8/rows)
				for s in [[-h+.65,-.65],[.65,h-.65]]:_edge_beam("t_vein",s[0],s[1],y,y+.34,3.0,2.5,.16)
			_edge_beam("t_vault",-h-.8,h+.8,-3.4,-2.85,3.25)
			if lit:_edge_beam("bk_warm",h*.2,h*.82,-4.02,-3.92,2.64,2.5)
		2: # raked ribs leaning toward a central pier
			_edge_back(-h,h,-6.35,-3.5)
			var n:=maxi(2,roundi(h/(3.4 if full else 5.4)))
			for s in [-1.,1.]:
				for i in n:_edge_rib("t_clad",s*(1.9+(h-1.9)*(i+1)/n),.85,-s*1.7)
			_edge_rib("t_vein",0.,2.1,0.,1.08)
			_edge_beam("t_vault",-h-.5,h+.5,-3.35,-2.9,3.12)
			if lit:
				for s in [-1.,1.]:_edge_beam("ice",s*1.45-.07,s*1.45+.07,-5.9,-4.3,2.66,2.5)
		3: # a deep service dock between two stepped buttresses
			_edge_back(-h*.62,h*.62,-6.75,-3.3)
			for s in [-1.,1.]:
				_edge_rib("t_clad",s*h*.78,2.6,0.,1.12)
				_edge_rib("t_vein",s*h*.98,1.1,0.,.82)
				if full:_edge_rib("t_clad",s*h*.56,.7,s*-.0,.95,3,8)
			_edge_beam("t_vault",-h*.86,h*.86,-3.3,-2.55,3.4,2.3,.3)
			_edge_beam("t_vein",-h*.62,h*.62,-7.15,-6.75,3.5)
			if full:_edge_beam("t_seam",-h*.3,h*.3,-6.75,-4.9,2.72,2.5)
			if lit:_edge_beam("bk_warm",-h*.42,h*.42,-3.52,-3.42,2.68,2.5)
		4: # a comb of short fins hanging below a heavy ledge
			_edge_beam("t_vault",-h-.5,h+.5,-3.65,-2.95,3.5,2.3,.25)
			_edge_back(-h,h,-6.0,-3.65)
			var n:=maxi(4,roundi(width/(2.1 if full else 3.8)))
			for i in n+1:_edge_rib("t_clad",-h+width*i/n,.55,0.,1. if i%3==0 else .9,3,6 if i%3 else 8)
			_edge_beam("t_vein",-h,h,-6.35,-6.0,3.05)
			if lit:_edge_beam("ice",-h*.15,h*.55,-3.82,-3.73,2.66,2.5)
		5: # staggered casemates: alternating deep blocks and open shadow
			_edge_back(-h,h,-6.5,-3.3)
			var n:=maxi(4,roundi(width/(4.2 if full else 6.4)))
			var cell:=width/n
			for i in n:
				var u:=-h+cell*i
				var high:=i%2==0
				_edge_beam("t_clad" if high else "t_vein",u+.25,u+cell-.25,-4.75 if high else -6.5,-3.45 if high else -5.2,3.15 if high else 2.95,2.3,.22)
			for u in [-h,h]:_edge_rib("t_clad",u,1.2)
			_edge_beam("t_vault",-h-.6,h+.6,-3.3,-2.85,3.22)
			if lit:_edge_beam("bk_warm",-h+cell+.4,-h+cell*2.-.4,-4.5,-4.4,2.66,2.5)
