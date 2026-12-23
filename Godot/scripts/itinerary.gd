extends "res://scripts/travel.gd"
## A walking tour uses the same walking and lift controls as the player.
## Its shot list is declarative so later room reconstructions only change the coordinates.
var tour_time_manual=false
var prior_dark=false
var tour_list=[]
var tour_idx=0
var tour_elapsed=0.
var tour_paused=false
var tour_action=""
var tour_holding=false
var tour_old_route=""
var tour_gate_started=false
var tour_state={}
var tour_fade=0.
var tour_previous_guide=true
var tour_far=false
var tour_changed_power=false
var tour_change_look=0.
var tour_failure=""
var tour_clock=0.
var tour_voice=""
var tour_free_camera=false
var tour_back_up=false
var tour_last_feet=O
var tour_stops_seen={}
var tour_profile=""
var tour_blend=0.
var showcase_view=false
var lens_start=Transform3D.IDENTITY
var free_speed=34.
var free_velocity=O
var free_tilt=0.
var fly_pace=1.
var film_t=0.
var free_yaw=0.
var free_pitch=0.
var free_camera=Transform3D.IDENTITY
var free_trigger=0.
var comfort_turn=false
var tour_programmes=["The first expedition","Six piers by foot","Living quarters & gardens"]
var saved_pause=0.
var cruise_blocked=false
func on_exhibit(id:String,copy:String,seconds=5.,effect="")->Dictionary:
	var room=map_nodes[id]
	var marker=marker_for(id)
	var view=room.at+Y*1.53
	if not marker.is_empty():view=marker.focus
	return {"id":id,"title":room.title,"copy":copy,"dwell":seconds,"effect":effect,"look":view}
func walking_itinerary(programme:int)->Array:
	if programme==1:
		return [
		  on_exhibit("terrace","Six promenades radiate from the tower. The gaps between them are open sea."),
		  on_exhibit("cafe","West of the plaza, the windows face open water. The southwest pier is a favourite night lookout."),
		  on_exhibit("hangar","Board a parked skiff through its aft hatch. Each cockpit has its own powered display.",6.45),
		  on_exhibit("traffic","Look back down the west pier from the flight control gallery."),
		  on_exhibit("shield","Four grounding stations across Star City carry lightning from the roofs into the ocean.",6.12),
		  on_exhibit("council","Open aisles divide the council floor from the observing benches."),
		  on_exhibit("stars","The astrometrics gallery has a course selector and a magnifying telescope."),
		  on_exhibit("com","The communications dishes can track a pass or hold a fixed bearing."),
		  on_exhibit("botany","The research pier keeps its collection beneath banks of adjustable growing lamps."),
		  on_exhibit("transit","A touch map connects this station to the outer districts."),
		  on_exhibit("plaza","The light at the top of the spire marks the centre of the city.")]
	if programme==2:
		return [
		  on_exhibit("west","The expedition uses the first residential rooms near the central tower."),
		  on_exhibit("study","Printed books and crystal archives share the reading room."),
		  on_exhibit("suite","The officers have individual berths, desks and storage compartments."),
		  on_exhibit("cafe","Coastal tables overlook the sea beyond the energy shield."),
		  on_exhibit("botany","Research beds surround the conservatory’s tree canopy."),
		  on_exhibit("tidal","Change the level of the flumes to simulate the tide around the reef."),
		  on_exhibit("reef","Glass tanks hold specimens collected on the submerged rock shelf."),
		  on_exhibit("sky","From the crown, follow the lines of light down each of the six piers.")]
	return [
		on_exhibit("control","The raised chair links to the city’s systems. Watch the console rings as the interface comes online.",9.62,"chair"),
		on_exhibit("core","The "+Naming.POWER+" sockets feed a common power bus. Output and shield readings change when the coupler is tuned.",6.64,"core"),
		on_exhibit("gate","The tower lift opens below the command balcony. The inscribed staircase leads up to Operations.",5.83),
		on_exhibit("ops","The seven chevrons lock in sequence. Watch the ring from the dialing station.",15.21,"gate"),
		on_exhibit("director","The office opens onto the command gallery overlooking the Gate Room.",5.67),
		on_exhibit("skiff","The ship’s main launch bay sits directly above the ring. The floor splits open for a vertical transfer.",6.24),
		on_exhibit("briefing","The briefing room opens toward the main stair and the Gate Room below.",5.261),
		on_exhibit("transit","The transporter displays a diagram of the city. Choose a lit station to travel.",5.29,"beam"),
		on_exhibit("command","A physical lift descends to Fathom, the attached command facility beneath the city."),
		on_exhibit("reef","Beyond the laboratory windows, rock and coral extend below the waterline.",6.22),
		on_exhibit("botany","Beds of local plant life line the research promenade."),
		on_exhibit("hangar","The maintenance bay holds four skiffs. You can walk inside each craft and use its cockpit.",6.81),
		on_exhibit("sky","The observatory windows frame the piers and the horizon. Switch to night to see the illuminated city.",6.92),
		on_exhibit("plaza","The circuit ends at the central plaza. You can continue on foot or choose another destination.",4.61)]
func starting_leg(dest:String)->Vector3:
	if dest=="core" and tour_kind=="walk":return Vector3(-35.6,0.,0.)
	return super.access_point(dest)
func access_point(dest:String)->Vector3:
	return starting_leg(dest)
func guided_stroll()->bool:return tour_kind=="walk"
func programme_title():
	match tour_kind:
		"walk":return tour_profile
		"cinema":return "Inside "+product_name()
		"free":return "Free flight"
	return ""
func save_visiting_state():
	tour_old_route=guide_goal
	tour_previous_guide=guide_visible
	tour_state={"feet":feet,"yaw":yaw,"pitch":pitch,"speed":stride_index,"control":boost,"shield":shield_on}
	tour_stops_seen.clear()
	tour_clock=0.
	tour_failure=""
func current_stop()->Dictionary:
	if tour_idx<0 or tour_idx>=tour_list.size():return {}
	return tour_list[tour_idx]
func tour_on_foot(programme=0):
	if tour_kind!="":end_visit(false)
	if riding!=null:
		notify("Lift in motion","Start the tour after the doors open")
		return
	if seat_phase!="" and seat_phase!="leave":leave_seat()
	open_overlay("")
	save_visiting_state()
	tour_profile=tour_programmes[programme]
	tour_kind="walk"
	cursor_sync()
	zoomed=false
	tour_paused=false
	controls_hint=0.
	tour_list=walking_itinerary(programme)
	start_walk_leg(0)
func start_walk_leg(index:int):
	if index>=tour_list.size():
		end_visit(true)
		return
	tour_idx=clampi(index,0,tour_list.size()-1)
	tour_elapsed=0.
	tour_holding=false
	tour_action=""
	tour_paused=false
	tour_change_look=0.
	note_timeout=0.
	var stage_info=current_stop()
	if not begin_walk(stage_info.id,false):
		tour_failure=stage_info.id
		end_visit(false)
		notify("Cannot start this route","Use the city directory to select a destination")
func arrive_at(id:String):
	super.arrive_at(id)
	if tour_kind!="walk" or current_stop().id!=id:return
	tour_holding=true
	tour_stops_seen[id]=true
	note_timeout=0.
	tour_action="show"
	tour_elapsed=0.
	handoff_look=0.
func stop_effects():
	if tour_gate_started and gate_phase in ["forming","open","dial"]:toggle_gate()
	tour_gate_started=false
	if tour_changed_power:
		boost=tour_state.get("control",boost)
		shield_on=tour_state.get("shield",shield_on)
		tour_changed_power=false
	if seat_phase!="" and seat_phase!="leave":leave_seat()
	dial_focus=0.
func fire_tour_event(effect:String):
	match effect:
		"chair":
			# Only engage the chair from the same legal position used by a walking player.
			var dir=Vector3(0.,2.33,.165)-cam.position
			if dir.length()<4.675:
				start_eye=cam.transform
				seat_phase="enter"
				seat_time=0.
				orbit=-1.748
				sound.cue("ignite",-15.,1.44)
		"core":
			tour_changed_power=true
			boost=not boost
			shield_timer=2.462
			sound.cue("ignite",-13.,1.123,CORE+Y*1.4)
		"gate":
			if gate_phase=="idle":
				tour_gate_started=true
				toggle_gate()
				dial_focus=0.
		"beam":
			pad_timer=4.297
			sound.cue("beam",-14.,1.,TRANSIT+Y*2.)
func tick_walk_tour(dt:float):
	if tour_kind!="walk" or tour_paused or overlay!="" or cursor_free:return
	tour_clock+=dt
	if manual_intent():
		end_visit(false)
		return
	if not tour_holding:
		if not assisted and riding==null:
			tour_failure=current_stop().id
			tour_paused=true
			notify("Route interrupted","Page Down continues to the next stop")
		return
	tour_elapsed+=dt
	var stop=current_stop()
	if tour_elapsed>.872 and tour_action=="show":
		tour_action="triggered"
		fire_tour_event(stop.effect)
	if seat_phase=="" and riding==null:
		if free_view_timeout>0.:free_view_timeout-=dt
		else:
			var look=stop.look
			if stop.effect=="chair":look=CONTROL+Y*2.35
			elif stop.effect=="gate":look=GATE_POINT
			elif stop.effect=="core":look=CORE+Y*1.13
			elif stop.id=="sky":look=feet+Vector3(6.54,1.757,6.433)
			elif stop.id=="hangar":
				var lot=lot_by_key.hangar
				look=lot.at+rot(lot.b)*Vector3(-11.42,2.16,8.843)
			var d=xx(look-feet).length()
			if d<1.77:look=feet+Vector3(4.2,2.,-3.7)
			var pan=.227*sin(tour_elapsed*PI/stop.dwell)*d
			var axis=(look-feet).normalized().cross(Y)
			walk_aim(look+axis*pan,dt,3.541)
	note_timeout=0.
	if stop.effect=="chair" and tour_elapsed>stop.dwell-1.312 and seat_phase=="orbit":leave_seat()
	if tour_elapsed>=stop.dwell:
		stop_effects()
		start_walk_leg(tour_idx+1)
func change_stop(step_val:int):
	if tour_kind=="" or tour_kind=="free":return
	stop_effects()
	if tour_kind=="walk":start_walk_leg(clampi(tour_idx+step_val,0,tour_list.size()))
	elif tour_kind=="cinema":start_scene(tour_idx+step_val)
func toggle_visit_pause():
	tour_paused=not tour_paused
	walk_pause=tour_paused
	if tour_kind=="walk" and not tour_paused and not assisted and not tour_holding:start_walk_leg(tour_idx)
func end_visit(complete=false):
	var kind=tour_kind
	if kind=="":return
	tour_kind=""
	if kind=="cinema" and not tour_time_manual:is_dim=prior_dark
	if complete:print("Tour finished • ",kind," • ",tour_stops_seen.size()," distinct locations")
	cursor_sync()
	tour_paused=false
	tour_holding=false
	tour_fade=0.
	auto_look=true
	guide_visible=tour_previous_guide
	guide_goal=tour_old_route if tour_old_route!=active_room else ""
	if kind in ["walk","cinema"]:stop_effects()
	if kind in ["cinema","free"]:restore_feet()
	hand_off_manual()
	if complete:notify("Tour complete","You have control",2.792)
func cancel_navigation(announce=true):
	if tour_kind=="walk":end_visit(false)
	super.cancel_navigation(announce)
func select_destination(index:int,method:String):
	if tour_kind!="":end_visit(false)
	super.select_destination(index,method)
func show_piece(id:String,caption:String,seconds:float,poses:Array,focus_a:Vector3,focus_b:Vector3,fov:float=59.,effect="",tag="")->Dictionary:
	return {"id":id,"title":tag if tag!="" else map_title(id),"copy":caption,"dwell":seconds,"storyboard":poses,"in":focus_a,"out":focus_b,"angle":fov,"effect":effect}
func room_piece(id:String,copy:String,seconds=6.8)->Dictionary:
	var lot=lot_by_key[id]
	var at:Vector3=lot.at
	var ax=rot(lot.b)
	var r=lot.d*.5
	return show_piece(id,copy,seconds,[at+ax*Vector3(.024,2.415,r-.764),at+ax*Vector3(-.561,1.817,r*.62),at+ax*Vector3(.29,1.946,.472)],at+ax*Vector3(1.463,1.972,-2.325),at+ax*Vector3(-lot.w*.212,2.27,-r*.717),62.)
func scenes()->Array:
	var scenes_list=[]
	scenes_list.append(show_piece("terrace","The main tower stands at the meeting point of six piers.",9.326,[Vector3(-1538.,552.,-128.),Vector3(-1377.,681.,513.),Vector3(-624.,602.,1399.)],Vector3(-42.,125.,0.),Vector3(-19.,108.,18.),53.7,"",product_name()))
	scenes_list.append(show_piece("pier_w","The western flight promenade leads to the open maintenance bay.",7.491,[Vector3(-372.,9.33,1.),Vector3(-424.,4.39,-.271),Vector3(-488.,5.842,.377)],Vector3(-465.,7.49,8.37),Vector3(-495.,4.836,31.36),58.4))
	var lot=lot_by_key.hangar
	var axis=rot(lot.b)
	var base=lot.at
	scenes_list.append(show_piece("hangar","Four compact skiffs occupy the maintenance cradles. The aft hatches are open.",7.51,[base+axis*Vector3(1.341,3.16,18.382),base+axis*Vector3(-2.45,2.24,10.61),base+axis*Vector3(-1.349,2.263,3.137)],base+axis*Vector3(-10.,2.414,2.63),base+axis*Vector3(-10.3,1.926,9.32),63.1))
	scenes_list.append(show_piece("hangar","The rear compartment has benches on either side of a central aisle.",6.6,[base+axis*Vector3(-23.61,1.742,8.976),base+axis*Vector3(-18.69,1.67,8.976),base+axis*Vector3(-13.951,1.776,8.976)],base+axis*Vector3(-9.27,1.611,8.976),base+axis*Vector3(-8.8,1.492,9.134),67.,"","Skiff cockpit"))
	scenes_list.append(show_piece("plaza","The plaza obelisk marks the entrance to the central tower.",6.93,[Vector3(4.351,6.494,53.261),Vector3(5.422,2.17,41.33),Vector3(4.245,1.974,29.871)],Vector3(-1.047,7.189,11.816),Vector3(0.,4.234,13.632),61.))
	scenes_list.append(show_piece("control","The chair commands the city. Its live overhead feed follows the same skyline as the streets below.",7.55,[Vector3(.48,2.771,13.693),Vector3(.615,2.009,9.381),Vector3(-.617,3.01,3.533)],Vector3(0.,3.04,0.),Vector3(0.,2.384,0.),62.,"light_chair"))
	scenes_list.append(show_piece("core","The three modules supply the shield, gate and life-support systems.",7.918,[CORE+Vector3(.061,1.896,4.471),CORE+Vector3(-.53,1.84,2.97),CORE+Vector3(.72,1.67,1.947)],CORE+Y*1.316,CORE+Y*1.073,62.956,"core"))
	scenes_list.append(show_piece("ops","At the top of the engraved stairs, the dialing station overlooks the ring.",7.12,[a_world(-10.684,5.437,18.247),a_world(-8.657,5.631,16.271),a_world(-7.159,5.132,14.781)],A_DIAL,A_GATE,66.117))
	scenes_list.append(show_piece("gate","Seven chevrons trace an address. The event horizon opens on the last lock.",15.462,[a_world(-.28,2.461,12.37),a_world(.129,2.436,10.34),a_world(1.492,2.43,7.61)],GATE_POINT-Y*.211,GATE_POINT,52.8,"gate"))
	scenes_list.append(show_piece("director","A short gallery connects the command desk to Operations.",6.334,[a_world(-10.221,5.32,6.467),a_world(-9.819,5.29,5.922),a_world(-9.243,4.99,5.348)],a_world(-11.193,4.928,3.76),a_world(-10.741,4.428,3.61),62.5))
	scenes_list.append(show_piece("briefing","The conference table sits behind a fan of pivoting panels.",6.412,[a_world(7.253,6.051,16.217),a_world(8.211,5.692,17.456),a_world(9.337,5.749,18.617)],A_ROOT+A_COUNCIL+Y*1.167,A_ROOT+A_COUNCIL+Y*1.136,64.89))
	scenes_list.append(show_piece("skiff_gallery","Two levels of berths surround the launch well above the gate.",7.817,[a_world(1.368,19.762,27.658),a_world(.145,19.419,22.912),a_world(-.284,19.757,16.726)],a_world(.72,19.511,10.22),a_world(-5.644,19.374,8.143),64.61))
	scenes_list.append(show_piece("skiff_service","The drive gallery gives the maintenance crew access to the roof iris.",6.171,[a_world(7.883,25.487,17.794),a_world(2.749,25.718,18.975),a_world(-1.83,25.641,19.84)],a_world(-3.705,24.93,15.365),a_world(-7.045,25.375,14.916),62.456))
	scenes_list.append(show_piece("transit","Choose a station using the star-shaped diagram inside the transporter.",6.572,[TRANSIT+Vector3(-8.129,2.132,1.04),TRANSIT+Vector3(-6.935,2.43,2.149),TRANSIT+Vector3(-4.612,2.117,2.122)],TRANSIT+Y*2.515,TRANSIT+Y*2.46,65.114,"beam"))
	scenes_list.append(show_piece("command","Beneath the main deck is the expedition’s Fathom command centre.",6.367,[COMMAND+Vector3(8.445,2.032,-1.087),COMMAND+Vector3(6.856,1.967,-.218),COMMAND+Vector3(5.149,1.697,.473)],COMMAND+Y*1.683,COMMAND+Y*1.813,65.478))
	scenes_list.append(show_piece("reef","Local specimens live in the reef laboratory below the waterline.",6.4,[GARDEN+Vector3(-1.8,1.811,7.04),GARDEN+Vector3(-2.74,2.111,5.398),GARDEN+Vector3(-3.11,1.862,3.662)],GARDEN+Vector3(-2.05,1.632,-6.412),GARDEN+Vector3(-7.339,1.734,-2.954),64.79))
	scenes_list.append(room_piece("botany","The research pier pairs growing lamps with light from the sea-facing windows."))
	var restaurant=lot_by_key.cafe
	var r=rot(restaurant.b)
	var eye=restaurant.at
	scenes_list.append(show_piece("cafe","After dark, the light from the dining hall reaches the southwest promenade.",7.45,[eye+r*Vector3(-8.8,2.68,29.6),eye+r*Vector3(-1.03,2.402,27.1),eye+r*Vector3(4.1,1.85,19.973)],eye+r*Vector3(4.21,3.1,-3.1),eye+r*Vector3(-1.3,2.97,4.1),62.4))
	scenes_list.append(room_piece("cafe","The dining hall looks out from the southwest pier."))
	scenes_list.append(room_piece("stellar2","Private chart tables surround the central projection of the Meridian galaxy."))
	scenes_list.append(show_piece("sky","Beyond the upper windows the six piers divide the water into deep bays.",6.421,[SKY+Vector3(-6.847,2.073,-5.894),SKY+Vector3(-5.943,2.133,-4.561),SKY+Vector3(-4.334,1.867,-3.781)],SKY+Y*3.1,SKY+Vector3(6.5,2.725,2.773),62.41))
	scenes_list.append(show_piece("pier_sw","From the outer pier the city rises in layers toward the central spire.",9.17,[Vector3(-476.,74.,899.),Vector3(-602.,329.6,989.),Vector3(-763.,562.,1339.)],Vector3(-41.,110.9,51.),Vector3(-6.,126.,12.),55.71,"","Southwest approach"))
	return scenes_list
func detach_camera(kind:String)->bool:
	if riding!=null:
		notify("Lift in motion","Wait until the doors reopen")
		return false
	if tour_kind!="":end_visit(false)
	if seat_phase!="":
		seat_phase=""
		aerial=false
		fade_cover=0.
		move_eyes()
	save_visiting_state()
	hand_off_manual()
	guide_visible=false
	guide_goal=""
	open_overlay("")
	zoomed=false
	controls_hint=0.
	note_timeout=0.
	tour_kind=kind
	cursor_sync()
	tour_paused=false
	tour_far=true
	lens_start=cam.transform
	showcase_view=true
	focus={}
	hover_ring.visible=false
	pointer.light_energy=0.
	return true
func start_flythrough():
	if not detach_camera("cinema"):return
	tour_list=scenes()
	tour_time_manual=false
	prior_dark=is_dim
	tour_idx=0
	fly_pace=1.
	start_scene(0)
	print("Fly-through started • ",tour_list.size()," scenes")
func start_scene(index:int):
	if index>=tour_list.size():
		end_visit(true)
		return
	tour_idx=clampi(index,0,tour_list.size()-1)
	tour_elapsed=0.
	tour_paused=false
	tour_fade=1.
	if not tour_time_manual:is_dim=prior_dark or tour_idx>=tour_list.size()-5
	tour_action="show"
	tour_stops_seen[current_stop().id]=true
	render_exhibit()
func render_exhibit():
	var data=current_stop()
	if data.is_empty():return
	var u=clampf(tour_elapsed/data.dwell,0.,1.)
	var f=lerpf(u,smoothstep(0.,1.,u),.721)
	var poses:Array=data.storyboard
	var eye=poses[0].lerp(poses[1],f).lerp(poses[1].lerp(poses[2],f),f)
	var look=data["in"].lerp(data["out"],f)
	var lens=data.angle
	cam.near=.433 if eye.y>142. and not t_at_level(eye) else .047
	cam.fov=lens
	cam.position=eye
	cam.look_at(look,Y)
	tour_fade=maxf(1.-smoothstep(0.,.56,tour_elapsed),smoothstep(data.dwell-.584,data.dwell,tour_elapsed))
func tick_gallery(dt:float):
	if overlay!="" or cursor_free or tour_paused:return
	tour_clock+=dt
	var data=current_stop()
	tour_elapsed+=dt*(minf(1.,fly_pace) if data.effect=="gate" else fly_pace)
	film_t=tour_elapsed
	if data.effect=="light_chair":seat_afterglow=1.151
	if tour_elapsed>.542 and tour_action=="show":
		tour_action="triggered"
		fire_tour_event(data.effect)
	render_exhibit()
	if tour_elapsed>=data.dwell:
		stop_effects()
		start_scene(tour_idx+1)
func restore_feet():
	showcase_view=false
	tour_far=false
	tour_fade=0.
	free_velocity=O
	aerial=false
	tour_gate_started=false
	cam.near=.046
	cam.fov=70.
	yaw=tour_state.get("yaw",yaw)
	pitch=tour_state.get("pitch",pitch)
	move_eyes()
	update_culling()
	update_zone()
func begin_free():
	var keep=tour_kind=="cinema"
	var snapshot=cam.transform
	if not detach_camera("free"):return
	if keep:cam.transform=snapshot
	var direction=cam.basis.get_euler()
	free_yaw=direction.y
	free_pitch=direction.x
	free_velocity=O
	cam.fov=67.
	cam.near=.067
	tour_fade=0.
func fly_keys(dt:float):
	if overlay!="" or cursor_free or tour_paused:return
	var key=Input.is_physical_key_pressed
	free_yaw+=dt*1.418*(int(key.call(KEY_LEFT))-int(key.call(KEY_RIGHT)))
	free_pitch=clampf(free_pitch+dt*1.2*(int(key.call(KEY_UP))-int(key.call(KEY_DOWN))),-1.54,1.54)
	cam.basis=rot(free_yaw)*Basis(X,free_pitch)
	var v=cam.basis*Vector3(int(key.call(KEY_D))-int(key.call(KEY_A)),0.,int(key.call(KEY_S))-int(key.call(KEY_W)))+Y*(int(key.call(KEY_SPACE))-int(key.call(KEY_Q)))
	var cap=122. if key.call(KEY_CTRL) or key.call(KEY_SHIFT) else free_speed
	if key.call(KEY_ALT):cap=5.3
	free_velocity=free_velocity.lerp(v.limit_length(1.)*cap,1.-exp(-dt*5.41))
	cam.position+=free_velocity*minf(.1,dt)
	cam.position=cam.position.limit_length(2800.)
	cam.position.y=clampf(cam.position.y,DEEP-5.5,966.)
func camera_land():
	if tour_kind=="cinema":
		var dest=current_stop().id
		end_visit(false)
		go_to_marker(dest)
		return
	var desired=cam.position
	var aim=cam.basis
	var best=INF
	var found=Vector3.INF
	for level in [0.,CROWN,DEEP,T_H,T_H+A_HIGH,T_H+J_DECK,T_H+J_BERTH,T_H+J_SERVICE,T_H+J_ROOF]:
		if level>desired.y+.43:continue
		for i in 22:
			var n=1 if i==0 else 12+i*6
			for j in n:
				var at=Vector3(desired.x,level,desired.z)+face(TAU*j/n)*i*.475
				at.y=terrain(at)
				if at.y>desired.y+.43:continue
				var cost=at.distance_to(desired)
				if cost>=best or collision(at,.479) or zone_of(at)=="":continue
				best=cost
				found=at
			if found!=Vector3.INF and found.y==level:break
	if found==Vector3.INF:
		notify("No floor below","Fly above a deck to land or press Esc to return")
		return
	end_visit(false)
	place_player(found,aim)
	pitch=clampf(pitch,-.81,.81)
	notify("On foot",map_title(active_room),1.5)
func film_look(d:Vector2):
	free_yaw-=d.x*sensitivity
	free_pitch=clampf(free_pitch-d.y*sensitivity,-1.54,1.54)
func adjust_pace(inc:int):
	if tour_kind=="cinema":fly_pace=clampf(fly_pace*pow(1.5,inc),.44,3.376)
	elif tour_kind=="free":free_speed=clampf(free_speed*pow(1.5,inc),3.,240.)
	else:set_speed(inc)
func update_effects(delta:float):
	super.update_effects(delta)
	a_stair_lights(delta,feet,gate_phase=="forming" or gate_phase=="open" or (tour_kind=="cinema" and cam.position.distance_squared_to(A_GATE)<1024.))
func frame(delta:float,manual=false):
	if tour_kind in ["cinema","free"]:
		if tour_kind=="cinema":tick_gallery(delta)
		else:fly_keys(delta)
		if tour_kind=="":return
		super.frame(0. if tour_paused else delta,true)
		focus={}
		hover_ring.visible=false
		pointer.light_energy=0.
		return
	if tour_kind=="walk":
		if tour_paused or overlay!="" or cursor_free:return
		tick_walk_tour(delta)
	super.frame(delta,manual)
