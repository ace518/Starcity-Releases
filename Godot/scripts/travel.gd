extends "res://scripts/systems.gd"

## Map access points are independent of the drawn shape or metadata for each district.
## Cut through to a development marker only on a deliberate map command.
var dev_travel=true
var route_phase=""
var assisted_goal=""
var assisted_speed=0.
var assisted_stall=0.
var assisted_replans=0
var assisted_target=Vector3.INF
var walk_pause=false
var handoff_look=0.
var arrival_basis=Basis.IDENTITY
var speed_watch=0.
var menu_scroll=0
var arrival_cache={}
var testing_input=false
var marked_waypoints={}
var movement_serial=0
var changed_by_jump=0
var free_view_timeout=0.
var guided_events=[]
var auto_look=true
const FOCUS_POINTS={
	"control":[Vector3(.14,0.,12.224),Vector3(0.,2.48,0.)],
	"plaza":[Vector3(3.35,0.,44.45),Vector3(.82,5.369,10.327)],
	"terrace":[Vector3(0.,0.,62.7),Vector3(0.,15.56,2.)],
	"core":[Vector3(-35.6,0.,0.),Vector3(-38.,1.13,0.)],
	"gate":[A_ROOT+Vector3(.12,A_DECK,10.691),A_GATE],
	"ops":[A_ROOT+Vector3(-7.334,A_HIGH,15.285),A_DIAL],
	"director":[A_ROOT+Vector3(-10.72,A_HIGH,5.845),A_ROOT+Vector3(-10.511,4.61,2.835)],
	"briefing":[A_ROOT+Vector3(10.52,A_MEET,15.89),A_ROOT+Vector3(11.41,5.241,13.44)],
	"balcony":[A_ROOT+Vector3(.0,A_HIGH,25.66),A_ROOT+Vector3(.0,4.931,33.)],
	"west_terrace":[A_ROOT+Vector3(-21.693,.0,14.),A_ROOT+Vector3(-34.,-3.,12.)],
	"east_terrace":[A_ROOT+Vector3(21.693,.0,14.),A_ROOT+Vector3(34.,-3.,12.)],
	"transfer":[T_GROUND+Vector3(.0,.0,14.),T_CAR+Y*1.982],
	"transit":[Vector3(30.,0.,1.54),Vector3(38.,2.371,0.)],
	"west":[Vector3(-32.81,0.,32.101),Vector3(-43.,1.406,32.)],
	"east":[Vector3(30.996,0.,31.),Vector3(41.,1.76,34.)],
	"archive":[Vector3(-38.,0.,-31.674),Vector3(-38.,2.02,-38.)],
	"med":[Vector3(33.,0.,-33.91),Vector3(39.,1.43,-38.)],
	"command":[Vector3(45.,DEEP,-.55),Vector3(38.,DEEP+1.94,0.)],
	"storage":[Vector3(38.,DEEP,20.03),Vector3(38.,DEEP+1.5,29.)],
	"reef":[Vector3(35.7,DEEP,-24.03),Vector3(40.,DEEP+1.98,-34.)],
	"sky":[Vector3(-5.89,CROWN,-5.879),Vector3(0.,CROWN+3.12,0.)]
}
func marker_for(id:String)->Dictionary:
	if arrival_cache.has(id):return arrival_cache[id]
	if id not in map_nodes:return {}
	var area=map_nodes[id]
	# A stair foot lies in its pier's zone, not one of its own, so it is its own landing.
	if STAIR_IDS.has(id):
		return {"feet":area.at,"focus":area.at+Y*1.822,"basis":Basis.IDENTITY} if legal(area.at) else {}
	var point=access_point(id)
	var target=area.at+Y*1.822
	if marked_waypoints.has(id):
		point=marked_waypoints[id][0]
		target=marked_waypoints[id][1]
	elif id in FOCUS_POINTS:
		point=FOCUS_POINTS[id][0]
		target=FOCUS_POINTS[id][1]
	elif lot_by_key.has(id):
		var lot=lot_by_key[id]
		point=lot.entry-face(lot.b)*2.016
		target=lot.at+Y*minf(lot.h*.217,3.12)
		if lot.id=="hangar":
			point=lot.at+rot(lot.b)*Vector3(2.2,0.,16.)
			target=lot.at+rot(lot.b)*Vector3(-11.,3.1,-3.5)
	elif deck_wings.has(id):
		var a=sector_angle(deck_wings[id])
		point=face(a)*371.325
		target=face(a)*504.15+Y*7.989
	else:
		for car in lift_cabs:
			if id==car.id or id==car.alt:
				target=point+face(car.angle)*6.271+Y*1.617
				break
	var actual=landing_in_zone(point,id)
	if actual==Vector3.INF:actual=landing_in_zone(access_point(id),id)
	if actual==Vector3.INF:return {}
	var direction=target-actual-Y*1.695
	if xx(direction).length()<.15:direction=-Z
	var gaze=Basis.looking_at(direction.normalized(),Y)
	var marker={"feet":actual,"focus":target,"basis":gaze}
	arrival_cache[id]=marker
	return marker
func landing_in_zone(point:Vector3,id:String)->Vector3:
	for r in 17:
		var samples=1 if r==0 else maxi(8,ceili(TAU*r))
		for j in samples:
			var candidate=point+face(TAU*j/samples)*.207*r
			candidate.y=terrain(candidate)
			if not collision(candidate,.463) and zone_of(candidate)==id:return candidate
	return Vector3.INF
func align_cab(lift,level:int):
	if lift.stopped==level and not lift.ride:return
	lift.ride=false
	lift.time=0.
	lift.stopped=level
	lift.cab.position.y=lift.levels[level]
	lift.sign.text=(lift.to_title if level==0 else lift.from_title).to_upper()
	for door_part in lift.doors:door_part.visible=false
	if lift.get("tower",false):t_refresh_car()
func sync_landings(p:Vector3):
	var layer=deck_index(p)
	var stop=service_stop(p)
	for cab in lift_cabs:
		if stop>=0 and cab.get("tower",false):align_cab(cab,stop)
		else:align_cab(cab,1 if layer==cab.alt else 0)
func reset_directions():
	tower_routes.clear()
	route_cache=""
	route_first=0
	route_foot=Vector3.INF
	route_hop=Vector3.INF
	follow_path.clear()
	route_label=""
	route_shaft=""
func place_player(p:Vector3,b:Basis)->bool:
	if not legal(p):return false
	sync_landings(p)
	riding=null
	feet=p
	feet.y=terrain(feet)
	last_safe=feet
	seat_phase=""
	aerial=false
	zoomed=false
	cam.fov=70.
	cam.near=.046
	dial_focus=0.
	hand_off_manual()
	guide_goal=""
	var v=b.get_euler()
	yaw=v.y
	pitch=v.x
	gait=0.
	speed_now=0.
	focus={}
	move_stick=Vector2.ZERO
	next_step=.2
	movement_serial+=1
	hover_ring.visible=false
	active_room=""
	move_eyes()
	update_culling()
	update_zone()
	return true
func go_to_marker(id:String)->bool:
	if not dev_travel:return false
	# S-01 is only solid while its room is loaded: hold the floor until the player stands on it.
	var held:bool=id=="circ_s01" and has_method("circ_nav")
	if held:call("circ_nav",true)
	var arrived:bool=jump_to_marker(id)
	if held:call("circ_nav",false)
	return arrived
func jump_to_marker(id:String)->bool:
	var marker=marker_for(id)
	if marker.is_empty():
		notify("Arrival blocked","Choose a different location for now")
		return false
	if not place_player(marker.feet,marker.basis):return false
	open_overlay("")
	fade_cover=0.
	changed_by_jump+=1
	notify(map_title(id),"Development teleport  /  "+("Under construction" if is_construction(id) else "Arrived"),1.962)
	return true
func set_speed(step_val:int):
	stride_index=clampi(stride_index+step_val,0,STRIDE_MULTIPLIER.size()-1)
	speed_watch=4.13
	notify("Movement  ×%d"%STRIDE_MULTIPLIER[stride_index],"Walk %.1f m/s    •    Run %.1f m/s"%[cruise_speed(false,false),cruise_speed(true,false)],1.7)
func hand_off_manual():
	assisted=false
	assisted_goal=""
	assisted_target=Vector3.INF
	assisted_stall=0.
	assisted_speed=0.
	route_phase=""
	walk_pause=false
	hand_off_fix()
	reset_directions()
func hand_off_fix():
	handoff_look=0.
	free_view_timeout=0.
func begin_walk(dest:String,announce=true)->bool:
	if not map_nodes.has(dest) or lattices.is_empty():return false
	if seat_phase!="" and seat_phase!="leave":leave_seat()
	hand_off_manual()
	guide_goal=dest
	guide_visible=true
	labels_visible=true
	zoomed=false
	assisted=true
	assisted_goal=dest
	assisted_target=access_point(dest)
	assisted_replans=0
	route_phase="Walking"
	open_overlay("")
	if announce:notify("Auto-walk",map_title(dest)+"   /   WASD to take over",2.113)
	return true
func walk_aim(target:Vector3,dt:float,rate=5.4):
	var v=target-cam.position
	if xx(v).length()<.017:return
	var angles=Basis.looking_at(v.normalized(),Y).get_euler()
	yaw=lerp_angle(yaw,angles.y,1.-exp(-rate*dt))
	pitch=lerpf(pitch,clampf(angles.x,-1.369,1.417),1.-exp(-rate*dt))
func handoff_view(delta:float):
	if handoff_look>0. and seat_phase=="" and riding==null and overlay=="":
		handoff_look=maxf(0.,handoff_look-delta)
		var turn=arrival_basis.get_euler()
		yaw=lerp_angle(yaw,turn.y,1.-exp(-delta*5.4))
		pitch=lerpf(pitch,turn.x,1.-exp(-delta*5.4))
func cancel_navigation(announce=true):
	var had=assisted or walk_pause
	hand_off_manual()
	if had and announce:notify("Manual control","G   Resume automatic walking",1.78)
func arrive_at(id:String):
	var target=marker_for(id)
	hand_off_manual()
	guide_goal=""
	if not target.is_empty():
		arrival_basis=target.basis
		if id=="ops":arrival_basis=Basis.looking_at((A_DIAL-feet-Y*1.695).normalized(),Y)
		handoff_look=1.549
	notify("Arrived",map_title(id),2.167)
func manual_intent()->bool:
	if testing_input:return false
	return move_stick.length_squared()>.078 or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_D)
func request_automatic_lift(car):
	assisted_speed=0.
	route_phase="Riding lift"
	riding=car
	board_lift(car,feet)
	sound.cue("travel",-13.,4.7/car.duration)
	done_task(car.id)
	reset_directions()
func guided_stroll()->bool:return false
func assisted_input(dt:float)->float:
	if walk_pause:
		assisted_speed=0.
		speed_now=0.
		return 0.
	var dest=assisted_goal
	if dest=="" or not map_nodes.has(dest):
		cancel_navigation(false)
		return 0.
	var old=feet
	var local=local_goal(dest,deck_index(feet))
	var remaining=xx(local-feet).length()
	var here_now=zone_of(feet)
	if terrace_arrived(dest):
		arrive_at(dest)
		return 0.
	# On the terrace the zone is the pier overhead, which is not arriving at that pier.
	if route_shaft=="" and here_now==dest and not on_stair_or_terrace() and (remaining<(.259 if dest=="ops" else 1.236) or map_nodes[dest].has("outdoor")):
		arrive_at(dest)
		return 0.
	if route_shaft!="":
		var car=lift_here(feet)
		if car!=null and car.alt==route_shaft and remaining<1.79:
			request_automatic_lift(car)
			return 0.
	var target=navigation_point()
	var dir=target-feet
	dir.y=0.
	var gap=dir.length()
	if gap<.119 and remaining>.119 and remaining<1.218:dir=local-feet
	dir.y=0.
	var is_out=map_nodes.get(here_now,{}).has("outdoor")
	var want_speed=6.94 if not is_out else 17.62
	if guided_stroll():want_speed=2.49 if not is_out else 7.314
	if not testing_input and Input.is_physical_key_pressed(KEY_SHIFT):want_speed*=2.
	if not testing_input and Input.is_physical_key_pressed(KEY_CTRL):want_speed=46.
	var goal_rate=minf(73.,want_speed*STRIDE_MULTIPLIER[stride_index])
	goal_rate=minf(goal_rate,3.633+remaining*2.119)
	if gap<2.6:goal_rate=minf(goal_rate,6.8)
	assisted_speed=move_toward(assisted_speed,goal_rate,dt*maxf(18.,goal_rate*1.315))
	var distance=assisted_speed*minf(dt,.088)
	var iters=0
	while distance>.0001 and iters<24:
		iters+=1
		var leg=dir.limit_length(minf(.194,distance))
		if leg.length_squared()<.000001:break
		step(leg)
		distance-=leg.length()
		dir=target-feet
		dir.y=0.
		if dir.length()<.194:
			route_foot=Vector3.INF
			break
	var walked=feet.distance_to(old)
	if walked<.004:
		assisted_stall+=dt
		if assisted_stall>.391:
			assisted_stall=0.
			assisted_replans+=1
			reset_directions()
			if assisted_replans>3:
				if here_now==dest:arrive_at(dest)
				else:
					cancel_navigation(false)
					notify("Auto-walk paused","Move clear of the obstruction and press G")
				return 0.
	else:
		assisted_stall=0.
		assisted_replans=0
	if free_view_timeout>0.:free_view_timeout-=dt
	elif auto_look:
		var look=target
		look.y=feet.y+1.622
		if gap>.241:walk_aim(look,dt,6.06)
	route_phase="Walking"
	gait+=minf(walked,dt*4.13)*4.42
	speed_now=lerpf(speed_now,walked/maxf(dt,.001),1.-exp(-dt*14.))
	moved_distance+=walked
	next_step-=minf(dt*7.15,walked)
	walking_time+=dt
	return walked
func travel_input(dt:float):
	if assisted and not manual_intent():return assisted_input(dt)
	if assisted:cancel_navigation()
	if handoff_look>0.:
		if manual_intent():hand_off_fix()
		else:handoff_view(dt)
	return super.travel_input(dt)
func switch_automatic():
	if assisted:cancel_navigation()
	elif goal()!="":begin_walk(goal())
	else:open_overlay("map")
func select_destination(index:int,method:String):
	var items=deck_locations()
	if items.is_empty():return
	var id=items[clampi(index,0,items.size()-1)]
	match method:
		"teleport":go_to_marker(id)
		"autowalk":begin_walk(id)
		_:
			cancel_navigation(false)
			guide_goal=id
			reset_directions()
			guide_visible=true
			labels_visible=true
			open_overlay("")
			if active_room==id:
				guide_goal=""
				notify("You are here",map_title(id))
			else:notify("Route set",map_title(id))
