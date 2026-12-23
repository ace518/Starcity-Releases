extends "res://scripts/motion.gd"
## The lower terrace between the E and NE arms: mesh, rim, rail, stairs and walking limit.
## Footprints come from data/terrace.json and every height follows its terrace_y.
const TERRACE_SKIN=.037   # drawn floor sits this far under the walking height, like the upper deck
const TERRACE_BASE=-8.12
var terrace_box=Rect2()
## Guidance: one destination just past the foot of each stair, in the order of data/terrace.json "stairs".
const STAIR_IDS=["stair_ne","stair_e"]
const STAIR_TITLES=["Lower terrace, northeast stair","Lower terrace, east stair"]
const STAIR_PIERS=["pier_ne","pier_e"]
## A point on a stair's centre line, d metres out from its top.
func stair_point(i:int,d:float)->Vector2:
	var s=terrace.stairs[i]
	return Vector2(s.top[0],s.top[1])+Vector2(s.out[0],s.out[1])*d
func on_stair_or_terrace()->bool:
	return feet.y< -.05 and feet.y>-8. and not terrace.is_empty() and not is_nan(terrace_level(xx(feet)))
func terrace_arrived(dest:String)->bool:
	var i=STAIR_IDS.find(dest)
	if i<0 or terrace.is_empty() or feet.y>-.6:return false
	return xx(feet).distance_to(stair_point(i,float(terrace.stairs[i].run)+2.5))<1.3

func terrace_floor()->float:
	return float(terrace.terrace_y)
func stair_coords(v:Vector2,i:int=0)->Vector2:
	var s=terrace.stairs[i]
	var d=v-Vector2(s.top[0],s.top[1])
	return Vector2(d.dot(Vector2(s.out[0],s.out[1])),d.dot(Vector2(s.along[0],s.along[1])))
## Index of the stair this ground point stands on, -1 for none.
func stair_at(v:Vector2)->int:
	for i in terrace.stairs.size():
		var s=terrace.stairs[i]
		var at=stair_coords(v,i)
		if at.x>=-.02 and at.x<=float(s.run) and absf(at.y)<=float(s.width)*.5:return i
	return -1
## Walking height on the terrace or a stair at this ground point, NAN elsewhere.
func terrace_level(v:Vector2)->float:
	var i=stair_at(v)
	if i>=0:return terrace_floor()*clampf(stair_coords(v,i).x/float(terrace.stairs[i].run),0.,1.)
	return terrace_floor() if on_terrace(v) else NAN
func terrace_near(p:Vector3)->bool:
	return not terrace.is_empty() and p.y<3. and p.y>-8.5 and terrace_box.has_point(xx(p))
func zone_of(pos:Vector3)->String:
	if terrace_near(pos):
		var v=xx(pos)
		var level=terrace_level(v)
		if not is_nan(level):
			if absf(pos.y-level)>.6:return ""
			return "pier_"+PIER_IDS[int(fposmod(atan2(v.x,v.y),TAU)*3./PI)%6]
		if pos.y< -.6:return ""
	return super.zone_of(pos)
func terrain(p:Vector3)->float:
	if terrace_near(p):
		var level=terrace_level(xx(p))
		if not is_nan(level) and absf(p.y-level)<=.6:return level
	return super.terrain(p)

func terrace_solid(tool:SurfaceTool,section:Dictionary,top:float,bottom:float,walls:SurfaceTool):
	var pts=section.points
	for k in range(0,section.indices.size(),3):
		var tri=[]
		for m in 3:
			var q=pts[int(section.indices[k+m])]
			tri.append(Vector2(q[0],q[1]))
		add_face(tool,[Vector3(tri[0].x,top,tri[0].y),Vector3(tri[1].x,top,tri[1].y),Vector3(tri[2].x,top,tri[2].y)],Y)
		add_face(walls,[Vector3(tri[0].x,bottom,tri[0].y),Vector3(tri[1].x,bottom,tri[1].y),Vector3(tri[2].x,bottom,tri[2].y)],-Y)
	# The first ring runs one way and any opening the other, so one rule gives outward normals.
	for ring in section.rings:
		for j in ring.size():
			var a=Vector2(ring[j][0],ring[j][1])
			var b=Vector2(ring[(j+1)%ring.size()][0],ring[(j+1)%ring.size()][1])
			var e=(b-a).normalized()
			add_face(walls,[Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(b.x,bottom,b.y),Vector3(a.x,bottom,a.y)],Vector3(e.y,0.,-e.x))

func terrace_commit(tool:SurfaceTool,mat:String,title:String):
	tool.index()
	var node=unique(tool.commit(),O,mats[mat],0.,false)
	node.name=title

func terrace_tool()->SurfaceTool:
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool

func build_terrace():
	if terrace.is_empty():return
	var level=terrace_floor()
	var box2=Rect2(terrace_ring[0],Vector2.ZERO)
	for v in terrace_ring:box2=box2.expand(v)
	terrace_box=box2.grow(8.)
	start("Lower terrace")
	var floor_tool=terrace_tool()
	var wall_tool=terrace_tool()
	terrace_solid(floor_tool,terrace.body,level-TERRACE_SKIN,TERRACE_BASE,wall_tool)
	terrace_commit(floor_tool,"apron","terrace_floor")
	terrace_commit(wall_tool,"gunmetal","terrace_hull")
	var rib_top=terrace_tool()
	var rib_side=terrace_tool()
	for rib in terrace.ribs:
		terrace_solid(rib_top,rib,level-TERRACE_SKIN+.1,level-TERRACE_SKIN-.2,rib_side)
	terrace_commit(rib_top,"steel","terrace_rib_top")
	terrace_commit(rib_side,"steel","terrace_rib_side")
	for i in terrace.stairs.size():terrace_stair(level,terrace.stairs[i],"terrace_stair" if i==0 else "terrace_stair_%d"%(i+1))
	for i in mini(terrace.stairs.size(),STAIR_IDS.size()):
		var foot=stair_point(i,float(terrace.stairs[i].run)+2.5)
		berth(STAIR_IDS[i],STAIR_TITLES[i],Vector3(foot.x,level,foot.y),"Lower terrace at the foot of the stair",["ne","e"].map(func(k):return PIER_IDS.find(k))[i])
		outside_link(STAIR_IDS[i],STAIR_PIERS[i])
	flush()
	start("Safety rail terrace")
	var k=0
	for e in terrace.water:
		gunwale(Vector3(e[0][0],level,e[0][1]),Vector3(e[1][0],level,e[1][1]),k)
		k+=1
	rail_finish()
	flush()
	print("Terrace • y ",level," • stairs ",terrace.stairs.size()," • stair run ",terrace.stairs[0].run," • ",terrace.water.size()," rail edges")

## One closed stepped solid from the upper deck to the terrace, with a rail on both sides.
func terrace_stair(level:float,s:Dictionary,title:String):
	var run=float(s.run)
	var half=float(s.width)*.5
	var out=Vector2(s.out[0],s.out[1])
	var along=Vector2(s.along[0],s.along[1])
	var top=Vector2(s.top[0],s.top[1])
	var point=func(d:float,l:float,y:float)->Vector3:
		var q=top+out*d+along*l
		return Vector3(q.x,y,q.y)
	var steps=maxi(2,ceili(-level/.18))
	var rise=-level/steps
	var tread=run/(steps-1)
	var base=level-TERRACE_SKIN-.2
	var profile=PackedVector2Array([Vector2(-.05,base),Vector2(-.05,-TERRACE_SKIN-rise)])
	for i in range(1,steps):
		var y=-TERRACE_SKIN-i*rise
		profile.append(Vector2(i*tread,y))
		if i<steps-1:profile.append(Vector2(i*tread,y-rise))
	profile.append(Vector2(run,base))
	var tool=terrace_tool()
	for j in profile.size():
		var a=profile[j]
		var b=profile[(j+1)%profile.size()]
		var e=(b-a).normalized()
		# The profile runs clockwise in (d, y): up the back, down the steps, back along the base.
		var n2=Vector2(-e.y,e.x)
		var n=Vector3(out.x*n2.x,n2.y,out.y*n2.x)
		add_face(tool,[point.call(a.x,-half,a.y),point.call(b.x,-half,b.y),point.call(b.x,half,b.y),point.call(a.x,half,a.y)],n)
	var tris=Geometry2D.triangulate_polygon(profile)
	for side in [-1.,1.]:
		var n=Vector3(along.x,0.,along.y)*side
		for k in range(0,tris.size(),3):
			add_face(tool,[point.call(profile[tris[k]].x,half*side,profile[tris[k]].y),point.call(profile[tris[k+1]].x,half*side,profile[tris[k+1]].y),point.call(profile[tris[k+2]].x,half*side,profile[tris[k+2]].y)],n)
	terrace_commit(tool,"silver",title)
	var yaw_out=atan2(-out.y,out.x)
	for side in [-1.,1.]:
		var l=(half+.12)*side
		stick(point.call(0.,l,1.05),point.call(run,l,level+1.05),.1,.1,"bronze")
		var posts=maxi(2,ceili(run/1.6))
		for i in posts+1:
			var d=run*i/posts
			var y=level*d/run
			stick(point.call(d,l,level-.1),point.call(d,l,y+1.05),.09,.09,"silver")
		var mid:Vector3=point.call(run*.5,l,level)
		barrier(mid,run,.16,yaw_out,false,-level+1.15)
