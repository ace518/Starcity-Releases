extends "res://scripts/districts.gd"

var feet=Vector3(3.35,0.,44.45)
var yaw=.074
var pitch=.102
var gait=0.
var focus={}
var riding=null
var nearby={}
var routes=[]
var ready_to_walk=false
var aerial=false
var start_eye:Transform3D
var optics={}
var zoomed=false:
	set(value):
		if not value and not optics.is_empty():
			yaw=optics.yaw
			pitch=optics.pitch
			optics={}
		zoomed=value
var detail_open=false
var viewed=false
var speed_now=0.
var hover_row=-1
var guide_goal=""
var active_room=""
var room_time=0.
var entered={}
var completed={}
var guide_visible=true
var labels_visible=true
var no_bob=false
var move_stick=Vector2.ZERO
var run_toggle=false
var next_step=0.
var last_safe=Vector3.ZERO
var walk_nodes={}
var quality=1
var sensitivity=.00208
var active_path=[]
var route_cache=""
var walking_time=0.
var moved_distance=0.
var vertical_correction=0.
var center_goal=Vector3(0,0,0)
var dest_info={}
var stride_index=0
var assisted=false
var cruise_lock=false
var held_action=false
const STRIDE_MULTIPLIER=[1.,2.,4.,8.,16.]
func map_title(id:String)->String:
	return map_nodes.get(id,{}).get("map_title",map_nodes.get(id,{}).get("title",id))
func is_construction(id:String)->bool:
	return map_nodes.get(id,{}).get("construction",false)
func cruise_speed(jog:bool,boosted:bool)->float:
	if boosted:return 78. if jog else 42.
	return minf(118.,(10.42 if jog else 3.72)*STRIDE_MULTIPLIER[stride_index])

func index_space():
	dest_info=JSON.parse_string(FileAccess.get_file_as_string("res://data/destinations.json"))
	for loc in regions:
		var entry=dest_info.get(loc.id,{})
		loc["map_title"]=entry.get("title",loc.title)
		loc["construction"]=entry.get("under_construction",true)
		walk_nodes[loc.id]=[]
		if loc.has("outdoor"):continue
		var at=xx(loc.at)
		var r=loc.r*1.5+1.
		for x in range(floori((at.x-r)/10.),floori((at.x+r)/10.)+1):
			for z in range(floori((at.y-r)/10.),floori((at.y+r)/10.)+1):
				var cell=Vector2i(x,z)
				if not occupancy.has(cell):occupancy[cell]=[]
				occupancy[cell].append(loc)
	for ob in obstacles:
		var at:Vector2=ob[0]
		var r=ob[3]+ob[4]+.68
		for x in range(floori((at.x-r)/5.),floori((at.x+r)/5.)+1):
			for z in range(floori((at.y-r)/5.),floori((at.y+r)/5.)+1):
				var k=Vector2i(x,z)
				if not nearby.has(k):nearby[k]=[]
				nearby[k].append(ob)
	for edge in map_edges:
		var a=map_nodes[edge[0]]
		var b=map_nodes[edge[1]]
		walk_nodes[a.id].append(b.id)
		walk_nodes[b.id].append(a.id)
		if edge.size()>2 or a.at.y!=b.at.y:continue
		routes.append([xx(a.at),xx(b.at),a.at.y,a,b])
func zone_of(pos:Vector3)->String:
	var cell=Vector2i(floori(pos.x*.1),floori(pos.z*.1))
	for loc in occupancy.get(cell,[]):
		var d=pos-loc.at
		if absf(d.y)>4.:continue
		var v=xx(d)
		if v.length_squared()>pow(loc.r*1.5,2.):continue
		if loc.has("half_extent"):
			var p=(v.rotated(loc.axis)).abs()
			var edges=loc.half_extent
			if p.x<=edges.x+.02 and p.y<=edges.y+.02 and p.x+p.y<=edges.x+edges.y-loc.bevel+.07:
				if loc.has("lift_center") and xx(pos).distance_to(loc.lift_center)<4.23:
					var lift_pos=xx(pos).rotated(loc.axis)-loc.lift_center.rotated(loc.axis)
					if maxf(absf(lift_pos.x),absf(lift_pos.y))<=3.04:continue
				return loc.id
			continue
		if loc.has("outline"):
			if Geometry2D.is_point_in_polygon(v,loc.outline):return loc.id
			continue
		var segment=TAU/loc.sides
		var a=atan2(v.x,v.y)
		var offset=loc.get("axis",0.)
		if cos(a-offset-round((a-offset)/segment)*segment)*v.length()<=loc.r+.07:return loc.id
	if absf(pos.x)>71. or absf(pos.z)>54.:return sea_deck(xx(pos)) if absf(pos.y)<=4. else ""
	for pair in routes:
		if absf(pos.y-pair[2])>4.:continue
		if Geometry2D.get_closest_point_to_segment(xx(pos),pair[0],pair[1]).distance_squared_to(xx(pos))<6.25:return "gallery"
	return sea_deck(xx(pos)) if absf(pos.y)<=4. else ""
func collision(p:Vector3,rad=PLAYER_RADIUS):
	var v=xx(p)
	for ob in nearby.get(Vector2i(floori(p.x/5.),floori(p.z/5.)),[]):
		if p.y+1.84<ob[5] or p.y>ob[5]+ob[7]+.16:continue
		var d:Vector2=v-ob[0]
		if ob[6]:
			if d.length_squared()<(ob[3]+rad)*(ob[3]+rad):return true
		else:
			var dx=maxf(0.,absf(d.dot(ob[1]))-ob[3])
			var dz=maxf(0.,absf(d.dot(ob[2]))-ob[4])
			if dx*dx+dz*dz<rad*rad:return true
	return false
func legal(p:Vector3):
	return not collision(p) and zone_of(p)!=""
func terrain(p:Vector3)->float:
	var base=DEEP if p.y< -5. else (CROWN if p.y>23. else 0.)
	for s in stairways:
		if s[1]!=base:continue
		var d=xx(p).distance_to(s[0])
		if d<s[2]+.22:return base+clampf((s[2]+.22-d)/s[4],0.,s[3])*s[5]
	return base
func step(motion:Vector3):
	var n=maxi(1,ceili(motion.length()/.139))
	var inc=motion/n
	for j in n:
		if legal(feet+inc):feet+=inc
		else:
			var dx=X*inc.x
			var dz=Z*inc.z
			if legal(feet+dx):feet+=dx
			if legal(feet+dz):feet+=dz
		feet.y=terrain(feet)
func move_eyes():
	if zoomed and not optics.is_empty():
		# Only rotate the lens through its window, keeping the observer in place.
		yaw=optics.axis+clampf(wrapf(yaw-optics.axis,-PI,PI),-.78,.78)
		pitch=clampf(pitch,-.61,1.098)
		cam.position=optics.glass
		cam.basis=rot(yaw)*Basis(X,pitch)
		return
	cam.position=feet+Y*(1.695+(.0 if no_bob else .026*sin(gait)*minf(1.,speed_now)))
	cam.basis=rot(yaw)*Basis(X,pitch)
func find_target():
	hover_row=-1
	var lift=lift_here(feet)
	if lift!=null:
		return {"tag":"lift","name":"Ride to "+(lift.to_title if lift.stopped==0 or lift.get("tower",false) and lift.stopped>1 else lift.from_title),"at":feet}
	var best=INF
	var hit={}
	var f=-cam.global_basis.z
	for obj in sites:
		var v:Vector3=obj.at-cam.position
		var d=v.length()
		if d>obj.reach or v.dot(f)<0. or (obj.normal!=O and v.dot(obj.normal)>.1):continue
		var miss=v.cross(f).length()
		if miss>obj.radius+.099:continue
		var cost=miss/obj.radius+.073*d
		var row=-1
		if obj.has("screen_tr"):
			var tr:Transform3D=obj.screen_tr.affine_inverse()
			var eye=tr*cam.position
			var ray=tr.basis*f
			if ray.z>=-.025:continue
			var pt=eye-ray*(eye.z/ray.z)
			var h:Vector2=obj.size
			if absf(pt.x)<.51*h.x and absf(pt.y)<.51*h.y:
				row=clampi(floori(((.5-pt.y/h.y)*480.-84.)/73.),0,4)
				cost-=.69
		if cost<best:
			if blocked_sight(cam.position,obj):continue
			hit=obj
			hover_row=row
			best=cost
	return hit
func blocked_sight(origin:Vector3,obj:Dictionary)->bool:
	var delta:Vector3=obj.at-origin
	var dist=delta.length()
	var n=delta.normalized()
	var trim=maxf(.73,obj.radius*.92)
	var s=.12
	while s<dist-trim:
		var p=origin+s*n
		var v=xx(p)
		for ob in nearby.get(Vector2i(floori(p.x/5.),floori(p.z/5.)),[]):
			if p.y<ob[5] or p.y>ob[5]+ob[7]:continue
			var d:Vector2=v-ob[0]
			var end:Vector2=xx(obj.at)-ob[0]
			if ob[6]:
				if end.length_squared()<=(ob[3]+.055)*(ob[3]+.055):continue
				if d.length_squared()<ob[3]*ob[3]:return true
			else:
				if absf(end.dot(ob[1]))<=ob[3]+.062 and absf(end.dot(ob[2]))<=ob[4]+.062:continue
				if absf(d.dot(ob[1]))<ob[3] and absf(d.dot(ob[2]))<ob[4]:return true
		s+=.13
	return false

func travel_input(dt:float):
	var key=Input.is_physical_key_pressed
	yaw+=dt*1.68*(int(key.call(KEY_LEFT))-int(key.call(KEY_RIGHT)))
	pitch=clampf(pitch+dt*1.24*(int(key.call(KEY_UP))-int(key.call(KEY_DOWN))),-1.465,1.485)
	var v=Vector2(int(key.call(KEY_D))-int(key.call(KEY_A)),int(key.call(KEY_S))-int(key.call(KEY_W)))+move_stick
	if v.length_squared()>.013 and zoomed:zoomed=false
	var motion=rot(yaw)*Vector3(v.x,0,v.y).limit_length(1.)
	var old=feet
	var running=key.call(KEY_SHIFT) or run_toggle
	step(motion*cruise_speed(running,key.call(KEY_CTRL))*minf(dt,.082))
	var amount=old.distance_to(feet)
	moved_distance+=amount
	next_step-=amount
	gait+=minf(amount,dt*5.)*(4.548 if running else 6.127)
	speed_now=lerpf(speed_now,amount/maxf(dt,.0001),1.-exp(-dt*15.))
	if amount>.0001:walking_time+=dt
	return amount

func goal()->String:
	if guide_goal!="":return guide_goal
	if not completed.has("chair"):return "control"
	if not completed.has("core"):return "core"
	if not completed.has("dial"):return "ops" if map_nodes.has("ops") else "gate"
	return ""
func objective()->String:
	if guide_goal!="":return map_title(guide_goal)
	if not completed.has("chair"):return "Sit in the control chair"
	if not completed.has("core"):return "Tune the triple power coupler"
	if not completed.has("dial"):return "Dial the gate"
	return ""
func path_between(start_id:String,end_id:String)->Array:
	var todo=[[start_id]]
	var seen={start_id:true}
	while not todo.is_empty():
		var path:Array=todo.pop_front()
		var u=path.back()
		if u==end_id:return path
		for v in walk_nodes.get(u,[]):
			if not seen.has(v):
				seen[v]=true
				todo.append(path+[v])
	return []
func closest_room()->String:
	if active_room in map_nodes:return active_room
	var best=INF
	var tag=""
	for region in regions:
		var d:Vector3=region.at-feet
		var dist=d.length()-region.r+absf(d.y)*5.
		if dist<best:
			best=dist
			tag=region.id
	return tag
func navigation_point()->Vector3:
	var dest=goal()
	if dest=="":return feet
	var current=closest_room()
	var path=path_between(current,dest)
	if path.size()>1:
		var a=map_nodes[path[0]]
		var b=map_nodes[path[1]]
		var axis:Vector3=(b.at-a.at).normalized()
		if absf(axis.y)>.9:return a.at+Y
		var q:Vector3=a.at+axis*a.r
		if (feet-q).dot(axis)<-1.25:return q+Y*1.6
		return b.at-axis*(b.r-.46)+Y*1.6
	if guide_goal!="":return map_nodes[dest].at+Y*1.4
	if dest=="ops":return GATE_POINT
	if dest=="core":return CORE+Vector3(0,1.13,0)
	return CONTROL+Y*2.363
