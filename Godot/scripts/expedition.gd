extends "res://scripts/balcony.gd"

const Instruments=preload("res://scripts/interface.gd")
const TestPilot=preload("res://scripts/proof.gd")
var feedback=preload("res://scripts/feedback.gd").new()
var move_touch=-1
var web_press=false
var web_drag=0.
var web_pointer
func web_release():
	if web_pointer!=null:web_pointer.release()
	web_press=false
var look_touch=-1
var draw_interval=0.
var boot_frames=0
var portrait=false
var scene_start=0
var photo_pending=false
var controls_shown=true
var mouse_panel=false
var launch_tour=false
var hosted_preview=false
var preview_poll=1.
const ACTIVE_PREVIEW="user://preview-instance.txt"
func cursor_sync():
	if test:return
	# Only a deliberate click in the game can capture the pointer.
	if OS.has_feature("web"):
		if cursor_free or overlay!="" or mouse_panel or touch_active or tour_kind!="":
			web_release()
		return
	var visible_cursor=cursor_free or overlay!="" or touch_active or mouse_panel or tour_kind in ["walk","cinema"]
	if circling and guide_hidden and not cursor_free and overlay=="" and not tour_paused:
		Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	else:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if visible_cursor else Input.MOUSE_MODE_CAPTURED
	if not visible_cursor and hud:hud.pointer=Vector2(-5.,-5.)

func _ready():
	if OS.has_feature("web"):web_pointer=JavaScriptBridge.get_interface("cityPointer")
	headless=DisplayServer.get_name()=="headless"
	# Pick a native starting preset once. Explicit command line choices win.
	if not headless and not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--qa=")):
		if RenderingServer.get_video_adapter_type()==RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:quality=0
		elif RenderingServer.get_video_adapter_name().contains("RTX 40"):quality=2
		# Browsers hide the adapter; start at Balanced, the in-game setting still changes it.
		if OS.has_feature("web"):quality=1
	for arg in OS.get_cmdline_user_args():
		if arg=="--flythrough":launch_tour=true
		if arg=="--hosted-preview":hosted_preview=true
		if arg=="--night":is_dim=true
		if arg.begins_with("--qa="):script_mode=arg.trim_prefix("--qa=")
		if arg.begins_with("--report="):verification_dir=arg.trim_prefix("--report=")
		if arg.begins_with("--quality="):
			var v=["economy","balanced","high","ultra"].find(arg.trim_prefix("--quality="))
			if v>=0:quality=v
	test=headless or not script_mode.is_empty()
	cam=Camera3D.new()
	cam.name="Expedition camera"
	add_child(cam)
	cam.fov=70.
	cam.near=.046
	cam.far=38500.
	move_eyes()
	var layer=CanvasLayer.new()
	layer.name="Field instruments"
	add_child(layer)
	hud=Instruments.new()
	hud.game=self
	layer.add_child(hud)
	hud.add_child(feedback)
	build_queue=stages()
	build_start=Time.get_ticks_msec()
	boot_phase=true
	touch_active=not test and DisplayServer.is_touchscreen_available()
	get_window().min_size=Vector2i(840,480)
	if not test:
		get_window().focus_exited.connect(unfocus)
		get_window().focus_entered.connect(refocus)
func refocus():
	if ready_to_walk and tour_kind in ["walk","cinema"]:
		cursor_free=false
		cursor_sync()
func unfocus():
	if ready_to_walk and overlay=="" and not touch_active and not circling:
		mouse_panel=false
		cursor_free=true
		cursor_sync()
var landing_camera
var preview_stand=Vector3.INF
# Double-tap Space toggles free flight (Unreal Spire.cpp, 0.36 s).
const TAP_WINDOW=.36
var tap_clock:=0.
var last_jump_tap:=-1.
func show_gate():
	var target=A_ROOT+Vector3(.093,2.917,1.073)
	for spot in [Vector3(-5.306,3.564,13.552),Vector3(-.881,A_DECK,9.329),Vector3(.0,A_DECK,10.859)]:
		var p=A_ROOT+spot
		var b=Basis.looking_at(target-(p+Y*1.695),Y)
		if not place_player(p,b):continue
		preview_stand=feet
		cam.fov=42.41
		room_time=0.
		guide_visible=false
		toggle_gate()
		dial_focus=0.
		print("Gate preview at ",feet," Ã¢â‚¬Â¢ ",active_room)
		return
func finish_build():
	if headless and script_mode=="bake" and OS.has_feature("editor"):bake_lattices()
	read_lattices()
	prepare_systems()
	assemble_crew()
	journal.setup(map_nodes,test)
	if not headless:
		landing_camera=preload("res://scripts/landing_camera.gd").new()
		landing_camera.setup(self)
	boot_phase=false
	built=true
	ready_to_walk=true
	launch_time=0.
	controls_hint=12.
	update_zone()
	if launch_tour:
		start_flythrough()
		if not test and OS.get_cmdline_user_args().has("--tour-stills"):capture_tour_stills()
	elif "--balcony-preview" in OS.get_cmdline_user_args():
		if place_player(A_ROOT+Vector3(.0,A_DECK,-9.08),rot(PI)):
			apse_open=true
			toggle_gate()
			dial_focus=0.
			change_perch(2)
	elif "--gate-preview" in OS.get_cmdline_user_args():show_gate()
	hosted_preview=hosted_preview and circling and not test
	if hosted_preview:
		var handle=FileAccess.open(ACTIVE_PREVIEW,FileAccess.WRITE)
		if handle:
			handle.store_line(str(OS.get_process_id()))
			handle.close()
		else:hosted_preview=false
	cursor_sync()
	hud.queue_redraw()
	print(product_name()," v1 | ",item_count," components, ",sites.size()," interactions, ",obstacles.size()," collisions, ",regions.size()," zones, ",Time.get_ticks_msec()-build_start," ms to build")
	if test:
		if script_mode=="smoke":
			get_tree().quit()
			return
		qa_driver=TestPilot.new()
		add_child(qa_driver)
		qa_driver.begin(self,script_mode,verification_dir)
func load_frame():
	boot_frames+=1
	if boot_frames>2:
		var t=Time.get_ticks_msec()
		# Do not draw the half-built city behind the loading screen in a browser.
		if OS.has_feature("web"):get_viewport().disable_3d=true
		while loading_step<build_queue.size():
			var job=build_queue[loading_step]
			hud.loading_caption=job[0]
			var began=Time.get_ticks_msec()
			job[1].call()
			if OS.has_feature("web") or OS.get_cmdline_user_args().has("--stage-times"):print("stage ",loading_step," ",job[0]," ",Time.get_ticks_msec()-began," ms")
			loading_step+=1
			hud.loading_progress=float(loading_step)/build_queue.size()
			if not headless and Time.get_ticks_msec()-t>34:break
		if loading_step==build_queue.size():
			finish_build()
			if OS.has_feature("web"):get_viewport().disable_3d=false
			if OS.has_feature("web") or OS.get_cmdline_user_args().has("--web-lod"):print("web lod: draw distance set on ",preload("res://scripts/web_lod.gd").apply(self)," pieces")
			if OS.has_feature("web") and not launch_tour:web_prepare_views()
	hud.queue_redraw()
# WebGL compiles a material variant the first time it is actually drawn.
# Keep the loading HUD up and render representative sightlines, without moving
# the player, entering rooms or starting the tour. Original camera returns last.
var web_lenses:Array[Vector4]=[]
var web_hatch_pose=Vector2.ZERO
var web_open_hatch=false
var web_views:Array[Transform3D]=[]
var web_lamps:Array[OmniLight3D]=[]
var web_shadow_views=0
func web_prepare_views():
	frame(0.)
	move_eyes()
	var home=cam.transform
	web_views.append(home)
	for meters in [0.45,2.,5.,8.,11.,13.,15.,17.,20.,23.,26.,28.,29.,30.,31.,32.,34.,35.,35.5,36.,36.5,37.,37.5,38.,38.5,39.,39.5,40.,41.,42.,43.,44.]:
		var point=home.origin-rot(yaw).z*meters
		web_views.append(Transform3D(home.basis,point))
		if meters in [2.,15.,29.,34.,36.,37.,38.,39.,40.,41.,44.]:
			for angle in [PI*.5,PI,-PI*.5]:
				web_views.append(Transform3D(rot(angle)*home.basis,point))
	prepare_flyway()
	fly_queue()
	# Sample first-use lighting at tower, pier and interior transitions.
	var moments=[0.,2.,6.,27.7,28.5,29.6,38.,79.2,79.4,79.6,79.9,80.1,80.4,81.3,81.5,81.8,82.5,84.,184.1,184.4,184.9,185.6,186.5,197.,199.3,199.6,200.,203.5,206.2,207.6,212.,213.2,214.]
	# The upper dock uses a separate reflection environment. Prepare both
	# sides of the hangar threshold and the portal before the first lap.
	moments.append_array([233.6,235.6,254.7,255.4,274.4,274.55,274.7,274.8,275.,275.1,275.2,275.3,275.4,275.6,275.8,275.9,276.,276.2,276.4,277.,278.,282.6,283.4,284.4,284.7,285.,285.4,285.8,289.7,290.6,290.75,291.,293.,293.4,293.8,298.,299.3,299.5,300.,301.,301.4,302.,305.,309.9,310.5,310.8,311.5,311.8,312.,312.3,313.,318.,322.,327.,348.8])
	# Reflection probes finish over multiple rendered frames. Revisit the
	# west approach after their first captures, with the duty roster present.
	moments.append_array([274.5,275.,275.3,275.55,275.85,276.2,276.55,277.,280.,291.,299.2,301.4,309.5,311.8,312.6])
	# By now the surface rooms have had time to capture their light probes.
	# Warm both sides of the archive door before the upper deck's final pass.
	# Follow the camera continuously through the archive's probe volume.
	# Its distant instanced trim uses the single-probe, no-local-light variant.
	for i in 55:moments.append(226.+i*.20)
	for i in 23:moments.append(233.+i*.16)
	for moment in moments:
		var shot=flyway.pose(moment)
		var eye:Vector3=shot[0].origin
		web_views.append(shot[0])
		web_lenses.append(Vector4(shot[1],.044 if t_at_level(eye) else lerpf(.044,.562,smoothstep(32.,169.,eye.y)),1. if moment>=199. and moment<=207.6 else 0.,1. if moment>=305. and moment<=327. else 0.))
	# Draw the gallery crew and trim in the overlapping reflection volumes.
	# At long range Godot omits local lights, which needs a distinct program.
	var angles=[Vector3(-3.,6.,14.),Vector3(-5.,4.9,21.),Vector3(1.,3.,16.)]
	for eye in angles:
		web_views.append(Transform3D(Basis.IDENTITY,A_ROOT+eye).looking_at(A_ROOT+Vector3(-8.,4.6,19.6)))
		web_lenses.append(Vector4(82.,.044,0.,1.))
	var upper=[301.1,301.4,311.7,312.]
	for moment in upper:
		var shot=flyway.pose(moment)
		web_views.append(shot[0])
		web_lenses.append(Vector4(shot[1],.562,0.,1.))
	web_shadow_views=angles.size()+upper.size()
	web_lenses.append(Vector4(cam.fov,cam.near,float(beam_column.visible),float(aperture.visible)))
	web_views.append(home)
	ready_to_walk=false
	hud.loading_caption="Preparing lighting"
	hud.queue_redraw()

func web_deck_mask():
	var eye=cam.position
	var d=eye-A_ROOT
	var well=absf(d.x)<4.5 and d.z>2. and d.z<11.6 and d.y>0.3
	var upper=well and d.y<34.
	var lower=well and d.y<24.
	if cam.get_cull_mask_value(12)==upper:cam.set_cull_mask_value(12,not upper)
	if cam.get_cull_mask_value(13)==lower:cam.set_cull_mask_value(13,not lower)
	var on_deck=eye.y>.45 and eye.y<7. and absf(eye.x)<44. and absf(eye.z)<46.
	if cam.get_cull_mask_value(16)==on_deck:cam.set_cull_mask_value(16,not on_deck)
func _process(dt):
	
	if not web_views.is_empty():
		if web_views.size()==web_lenses.size():
			var lens:Vector4=web_lenses.pop_front()
			aperture.visible=lens.w>0.
			beam_column.visible=lens.z>0.
			cam.fov=lens.x
			cam.near=lens.y
		cam.transform=web_views.pop_front()
		if web_views.size()==web_shadow_views:
			for lamp in find_children("*","OmniLight3D",true,false):
				if lamp.visible and lamp.global_position.distance_squared_to(A_ROOT)<2500.:
					web_lamps.append(lamp)
					lamp.visible=false
		elif web_views.is_empty():
			for lamp in web_lamps:lamp.visible=true
			web_lamps.clear()
		# Use the same render pose as the fly-through for the high views.
		# No switch is actuated and no simulation time passes.
		var open_view=j_ready and cam.position.y>240. and not web_views.is_empty()
		if open_view!=web_open_hatch:
			if open_view:web_hatch_pose=Vector2(j_open_amount,j_floor_amount)
			j_open_amount=1. if open_view else web_hatch_pose.x
			j_floor_amount=1. if open_view else web_hatch_pose.y
			j_move_iris(0.)
			j_move_transfer(0.)
			web_open_hatch=open_view
		if j_ready:j_visible_decks()
		t_cull_detail()
		duty_update(0.)
		unreal.update()
		near_rooms.update(cam.position,shell_entries,bk_facades,bk_night)
		update_culling()
		update_hover()
		web_deck_mask()
		if landing_camera:landing_camera.update(self)
		if web_views.is_empty():
			ready_to_walk=true
			hud.queue_redraw()
		return
	if web_pointer!=null and web_pointer.active:
		if overlay!="" or mouse_panel or touch_active or tour_kind in ["walk","cinema"]:
			web_release()
		else:
			var motion=Vector2(web_pointer.dx,web_pointer.dy)
			web_pointer.dx=0.
			web_pointer.dy=0.
			if motion!=Vector2.ZERO:look_at_delta(motion)
	if boot_phase:
		load_frame()
		return
	if not ready_to_walk:return
	if not test:
		# A newly launched showcase may retire an unattended tour only.
		# Mouse clicks, keys and touch hand the session to the player permanently.
		if hosted_preview:
			preview_poll-=dt
			if preview_poll<=0.:
				preview_poll=2.0
				var current=FileAccess.get_file_as_string(ACTIVE_PREVIEW).strip_edges()
				if circling and not tour_paused and current.is_valid_int() and int(current)!=OS.get_process_id():
					get_tree().quit()
					return
		frame(minf(.125,dt))
		if preview_stand!=Vector3.INF:
			if tour_kind!="" or zoomed or seat_phase!="" or feet.distance_to(preview_stand)>.08:
				preview_stand=Vector3.INF
				guide_visible=true
			else:cam.fov=42.41
	elif qa_driver:
		qa_driver.on_frame(dt)
	if landing_camera:landing_camera.update(self)
	if OS.has_feature("web"):web_deck_mask()
	control_ticks+=1
	if OS.has_feature("web") and control_ticks%15==0:web_state()
	draw_interval-=dt
	if draw_interval<=0.:
		draw_interval=.05 if overlay.is_empty() else .016
		draw_fps=Engine.get_frames_per_second()
		hud.queue_redraw()
func choose_level(n:int):
	nav_map_floor=posmod(n,DIRECTORY_TABS)
	panel_focus=0
func route_here():
	select_destination(panel_focus,"goto")
func preference(id:int,step_val=1):
	options_index=id
	match id:
		0:apply_quality(posmod(quality+step_val,4))
		1:
			var sensitivity_index=roundi(sensitivity/.000416)
			sensitivity=.000416*(2+posmod(sensitivity_index-2+step_val,9))
		2:no_bob=not no_bob
		3:sound.mute=not sound.mute
		4:touch_active=not touch_active
		5:switch_time()
func switch_time():
	if tour_kind=="cinema":tour_time_manual=true
	is_dim=not is_dim
	notify("Night" if is_dim else "Daylight","F9   Change lighting",1.86)
func journal_action(s:String):
	var book=journal.books[journal.index]
	match s:
		"journal":open_overlay("" if overlay=="journal" else "journal")
		"previous_book","next_book":journal.index=posmod(journal.index+(-1 if s=="previous_book" else 1),journal.books.size())
		"track":
			if away or gate_phase!="idle":return
			journal.track()
			open_overlay("")
			if journal.tracking!="":
				if book.steps[journal.progress[book.id]].event=="enter":quest_event("enter")
				if journal.tracking!="":notify(book.title,book.steps[journal.progress[book.id]].text,5.)
			else:notify("Mission paused","Open J to resume.")
			gate_state.text="ADDRESS   /   "+gate_address()
		"quest_walk":
			if away or journal.tracking!=book.id:return
			var step=book.steps[journal.progress[book.id]]
			var target=step.get("room","")
			if target=="earth_command":target="gate"
			if step.event=="dial":target="ops"
			if target in map_nodes:begin_walk(target)
func handle_action(s:String):
	if overlay=="feedback":
		feedback.act(self,s)
		return
	if s=="feedback":
		feedback.enter(self)
		return
	if falling:return
	if s.begins_with("spirestep"):
		spire_step(s.trim_prefix("spirestep").to_int())
		return
	if s=="spirego":
		command_select(4+spire_pick)
		return
	if s.begins_with("commandstop"):
		command_select(s.trim_prefix("commandstop").to_int())
		return
	if s=="perch":press_key(KEY_B);return
	if s=="glass":press_key(KEY_K);return
	if s=="jump":start_jump();return
	if perch:change_perch(0)
	if s in ["journal","previous_book","next_book","track","quest_walk"]:
		journal_action(s)
		return
	if away and s not in ["controls","act","close","camera","crew","daynight","run"]:
		notify("Earth Command","Return through the gate to access city travel")
		return
	if circling:point_hud()
	match s:
		"controls":controls_shown=not controls_shown
		"camera":switch_crew(false)
		"crew":switch_crew(true)
		"travelstation":depart()
		"ridefloor":tower_ride(tower_selection)
		"act":activate()
		"close":open_overlay("")
		"guide":open_overlay("guide")
		"map":open_overlay("map")
		"goto":route_here()
		"teleport","autowalk":select_destination(panel_focus,s)
		"pace+":adjust_pace(1)
		"pace-":adjust_pace(-1)
		"takeover":switch_automatic()
		"tour":tour_on_foot(0)
		"tourpiers":tour_on_foot(1)
		"tourquiet":tour_on_foot(2)
		"tourfly":start_flythrough()
		"chapters":start_chapters()
		"free":begin_free()
		"tourpause":toggle_visit_pause()
		"tournext":change_stop(1)
		"tourback":change_stop(-1)
		"tourstop":end_visit(false)
		"explore":
			if tour_far:camera_land()
			else:end_visit(false)
		"daynight":switch_time()
		"route":
			cancel_navigation(false)
			guide_goal=""
			guide_visible=true
			labels_visible=true
			open_overlay("")
			if goal()=="":notify("Main route complete","Open the deck map to explore further")
		"run":run_toggle=not run_toggle
		"quit":get_tree().quit()
		_:
			if s.begins_with("floor") and overlay=="storeys":tower_selection=s.trim_prefix("floor").to_int()
			elif s.begins_with("station"):choose_station(s.trim_prefix("station").to_int())
			elif s.begins_with("option"):preference(s.trim_prefix("option").to_int())
			elif s.begins_with("level"):choose_level(s.trim_prefix("level").to_int())
			elif s.begins_with("map"):
				var j=s.trim_prefix("map").to_int()
				panel_focus=j
	cursor_sync()
	hud.queue_redraw()
func in_command_car()->bool:
	return not t_lift.is_empty() and riding==null and lift_here(feet)==t_lift and not t_lift.ride

var spire_pick=0
func spire_step(by:int):
	if not spire.is_empty():spire_pick=clampi(spire_pick+by,0,spire.size()-1)

func command_select(index:int):
	if not in_command_car() or overlay!="" or tour_kind!="" or transfer_left>0. or index==t_lift.stopped:return
	if index<0 or index>=4+spire.size():return
	cancel_navigation(false)
	t_depart(index,feet)
	riding=t_lift
	sound.cue("travel",-13.,4.7/riding.duration)
	reset_directions()

func can_tap_fly()->bool:
	# Refused wherever F8 is refused, plus menus, seats, lifts, transporter travel and tours.
	return overlay=="" and tour_kind in ["","free"] and not circling and not away and not falling and not perch and riding==null and seat_phase=="" and transfer_left<=0. and not zoomed
func double_tap()->bool:
	if not can_tap_fly():
		last_jump_tap=-1.
		return false
	if last_jump_tap<0. or tap_clock-last_jump_tap>TAP_WINDOW:
		last_jump_tap=tap_clock
		return false
	last_jump_tap=-1.
	if tour_kind=="free":camera_land()
	else:
		begin_free()
		air_speed=0.
		air_height=0.
	return true
func frame(delta:float,manual=false):
	tap_clock+=delta
	super.frame(delta,manual)
func press_key(k:int):
	if overlay=="feedback":
		if k in [KEY_ESCAPE,KEY_F4]:feedback.act(self,"close")
		return
	if k==KEY_F4 and overlay in ["","guide"] and not falling:
		feedback.enter(self)
		return
	if falling:
		if k==KEY_ESCAPE:fall_tick(40.)
		return
	# Only real presses arrive here: _input drops key repeat, so holding Space never counts.
	if k==KEY_SPACE and double_tap():return
	if overlay=="" and tour_kind=="":
		if k>=KEY_1 and k<=KEY_4 and in_command_car():
			command_select(COMMAND_KEYS[k-KEY_1])
			return
		if (k==KEY_5 or k==KEY_6) and in_command_car():
			spire_step(1 if k==KEY_5 else -1)
			return
		if k==KEY_7 and in_command_car():
			command_select(4+spire_pick)
			return
		if k==KEY_B and can_see_apse():
			preview_stand=Vector3.INF
			change_perch((perch+1)%4)
			return
		if k==KEY_K:
			toggle_apse()
			return
		if perch and k in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_ESCAPE,KEY_E,KEY_SPACE,KEY_M,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_J]:
			change_perch(0)
			if k==KEY_ESCAPE:return
		if k==KEY_SPACE:
			start_jump()
			return
	if transfer_left>0.:return
	if circling:point_hud()
	if k==KEY_F2:
		controls_shown=not controls_shown
		labels_visible=true
		return
	if k==KEY_F12:
		save_photograph()
		return
	if k==KEY_F11:
		get_window().mode=Window.MODE_WINDOWED if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
		return
	if k==KEY_F3:
		fps_on=not fps_on
		return
	if k==KEY_F9:
		switch_time()
		return
	if k==KEY_J and overlay in ["","journal"] and tour_kind=="":
		journal_action("journal")
		return
	if overlay=="journal":
		if k==KEY_ESCAPE:open_overlay("")
		if k==KEY_LEFT:journal_action("previous_book")
		if k==KEY_RIGHT:journal_action("next_book")
		if k==KEY_ENTER:journal_action("track")
		if k==KEY_G:journal_action("quest_walk")
		return
	if away:
		if k==KEY_ESCAPE:open_overlay("journal")
		if k in [KEY_E,KEY_ENTER]:activate()
		if k in [KEY_M,KEY_F5,KEY_F6,KEY_F7,KEY_F8]:notify("Earth Command","Return through the gate to access city travel")
		return
	if k==KEY_ESCAPE:
		if overlay!="":open_overlay("")
		elif tour_kind!="":end_visit(false)
		elif seat_phase!="":leave_seat()
		elif zoomed:zoomed=false
		elif assisted:cancel_navigation()
		else:open_overlay("guide")
		return
	if overlay in ["","guide","map"] and k==KEY_F5:
		if tour_kind=="cinema" and not circling:end_visit(false)
		else:start_chapters()
		return
	if overlay in ["","guide","map"] and k in [KEY_F6,KEY_F7,KEY_F8]:
		if k==KEY_F6:
			if tour_kind=="walk":end_visit(false)
			else:tour_on_foot(0)
		elif k==KEY_F7:
			if circling:end_visit(false)
			else:start_flythrough()
		else:
			if tour_kind=="free":end_visit(false)
			else:begin_free()
		return
	if overlay=="storeys":
		var limit=int(tower_unit.count)
		if k==KEY_LEFT:tower_selection=posmod(tower_selection-1,limit+1)
		if k==KEY_RIGHT:tower_selection=posmod(tower_selection+1,limit+1)
		if k==KEY_UP:tower_selection=maxi(0,tower_selection-8)
		if k==KEY_DOWN:tower_selection=mini(limit,tower_selection+8)
		if k==KEY_HOME:tower_selection=0
		if k==KEY_END:tower_selection=limit
		if k in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_KP_ENTER]:tower_ride(tower_selection)
		return
	if overlay=="transporter":
		if k in [KEY_UP,KEY_LEFT]:step_station(-1)
		if k in [KEY_DOWN,KEY_RIGHT]:step_station(1)
		if k in [KEY_E,KEY_SPACE,KEY_ENTER]:depart()
		if k>=KEY_1 and k<KEY_1+stations.size():choose_station(k-KEY_1)
		return
	if k==KEY_M:
		open_overlay("" if overlay=="map" else "map")
		return
	if k==KEY_F1:
		open_overlay("" if overlay=="guide" else "guide")
		return
	if overlay!="":
		if overlay=="map":
			if k==KEY_UP:panel_focus=posmod(panel_focus-1,deck_locations().size())
			if k==KEY_DOWN:panel_focus=posmod(panel_focus+1,deck_locations().size())
			if k==KEY_LEFT:choose_level(nav_map_floor-1)
			if k==KEY_RIGHT:choose_level(nav_map_floor+1)
			if k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_G,KEY_A,KEY_R]:
				select_destination(panel_focus,"goto" if k==KEY_R else ("autowalk" if k in [KEY_A,KEY_G] else "teleport"))
				return
		if overlay=="guide":
			if k==KEY_UP:options_index=posmod(options_index-1,6)
			if k==KEY_DOWN:options_index=posmod(options_index+1,6)
			if k in [KEY_LEFT,KEY_RIGHT,KEY_ENTER]:
				preference(options_index,-1 if k==KEY_LEFT else 1)
				return
		if k in [KEY_E,KEY_ENTER,KEY_SPACE]:open_overlay("")
		return
	if cursor_free:
		cursor_free=false
		cursor_sync()
	if k in [KEY_C,KEY_V] and not tour_far:
		switch_crew(k==KEY_C)
		return
	if tour_kind!="":
		match k:
			KEY_P:
				toggle_visit_pause()
				return
			KEY_PAGEUP:
				change_stop(-1)
				return
			KEY_PAGEDOWN:
				change_stop(1)
				return
			KEY_E,KEY_ENTER:
				if tour_far:camera_land()
				else:end_visit(false)
				return
			KEY_H:
				labels_visible=not labels_visible
				return
		if tour_far:
			if k in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD]:adjust_pace(1)
			if k in [KEY_MINUS,KEY_KP_SUBTRACT]:adjust_pace(-1)
			return
	if k in [KEY_E,KEY_ENTER]:
		if assisted:cancel_navigation(false)
		activate()
	elif k==KEY_G:switch_automatic()
	elif k in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD]:set_speed(1)
	elif k in [KEY_MINUS,KEY_KP_SUBTRACT]:set_speed(-1)
	elif k==KEY_P and assisted:walk_pause=not walk_pause
	elif k==KEY_TAB:guide_visible=not guide_visible
	elif k==KEY_H:labels_visible=not labels_visible
	elif k==KEY_T:
		touch_active=not touch_active
		cursor_sync()
func save_photograph():
	if photo_pending or test:return
	photo_pending=true
	var before=hud.visible
	hud.visible=false
	await RenderingServer.frame_post_draw
	var shot=get_viewport().get_texture().get_image()
	hud.visible=before
	photo_pending=false
	var folder="user://Screenshots"
	var file_name=product_name()+" "+Time.get_datetime_string_from_system(false,true).replace(":","-")+" "+str(Time.get_ticks_msec())+".png"
	var result=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if result==OK:result=shot.save_png(folder.path_join(file_name))
	if result==OK:notify("Photograph saved",ProjectSettings.globalize_path(folder),4.)
	else:notify("Could not save the photograph",error_string(result))
func look_at_delta(d:Vector2):
	if perch:return
	if tour_far:
		if tour_kind=="free":film_look(d)
		return
	if seat_phase=="orbit":
		orbit-=d.x*sensitivity
	elif seat_phase=="":
		if d.length_squared()>3.:
			handoff_look=0.
			free_view_timeout=2.21
		yaw-=d.x*sensitivity*(.39 if zoomed else 1.)
		pitch=clampf(pitch-d.y*sensitivity*(.39 if zoomed else 1.),-1.465,1.485)
		if d.length_squared()>29.:dial_focus=0.
func _input(e):
	if not ready_to_walk or test or transfer_left>0.:return
	if hosted_preview and (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():hosted_preview=false
	if overlay=="feedback":
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_F4]:
			press_key(e.keycode)
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseMotion:hud.pointer=e.position
		elif (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT or e is InputEventScreenTouch) and e.pressed:
			var tag=hud.detect(e.position)
			if tag!="":
				handle_action(tag)
				get_viewport().set_input_as_handled()
		return
	if OS.has_feature("web") and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE and web_pointer!=null and web_pointer.active:
		web_release()
		return
	if e is InputEventKey and e.keycode==KEY_ALT and not e.echo:
		mouse_panel=e.pressed
		cursor_sync()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		press_key(e.keycode)
	elif e is InputEventMouseMotion:
		if circling and e.relative.length_squared()>.07:point_hud()
		if web_pointer!=null and web_pointer.active:return
		if overlay=="" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:look_at_delta(e.screen_relative)
		else:
			hud.pointer=e.position
			if web_press and overlay=="" and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
				web_drag+=e.relative.length()
				look_at_delta(e.screen_relative)
	elif e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT and web_press:
		web_press=false
		if web_drag<6. and overlay=="" and tour_kind=="" and (web_pointer==null or web_pointer.fallback):activate()
	elif e is InputEventMouseButton and e.pressed:
		if circling and guide_hidden:
			point_hud()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			if cursor_free and overlay=="":
				cursor_free=false
				cursor_sync()
				if tour_kind not in ["walk","cinema"] and not OS.has_feature("web"):return
			if overlay!="" or touch_active or mouse_panel or tour_kind in ["walk","cinema"]:
				var tag=hud.detect(e.position)
				if tag!="":handle_action(tag)
			elif tour_kind!="":
				if tour_far:camera_land()
				else:end_visit(false)
			else:
				# In a browser a press may start a drag; use the control only if it was a click.
				if OS.has_feature("web") and (web_pointer==null or not web_pointer.active):
					web_press=true
					web_drag=0.
				else:
					if assisted:cancel_navigation(false)
					activate()
		elif e.button_index==MOUSE_BUTTON_RIGHT:press_key(KEY_ESCAPE)
	elif e is InputEventScreenTouch:
		touch_active=true
		if e.pressed:
			var tag=hud.detect(e.position)
			if tag!="":
				handle_action(tag)
				return
			if overlay!="":return
			if e.position.x<377 and e.position.y>hud.h*.49:
				move_touch=e.index
				move_stick=((e.position-Vector2(155,hud.h-164))/71.).limit_length()
			else:look_touch=e.index
		else:
			if e.index==move_touch:
				move_stick=Vector2.ZERO
				move_touch=-1
			if e.index==look_touch:look_touch=-1
	elif e is InputEventScreenDrag and overlay=="":
		if e.index==move_touch:move_stick=((e.position-Vector2(155,hud.h-164))/71.).limit_length()
		if e.index==look_touch:look_at_delta(e.relative*1.74)


# Read-only status for the hosting page (window.starCity).
func web_state():
	JavaScriptBridge.eval("window.starCity=%s" % JSON.stringify({"ready":ready_to_walk,"room":active_room,"position":[snappedf(feet.x,.01),snappedf(feet.y,.01),snappedf(feet.z,.01)],"yaw":snappedf(yaw,.001),"tour":tour_kind,"overlay":overlay,"fps":Engine.get_frames_per_second(),"eye":[cam.position.x,cam.position.y,cam.position.z],"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"captured":web_pointer!=null and web_pointer.active}),true)

# Opt-in desktop checkpoint photos only. Use normal in-game HUD-free capture.
func capture_tour_stills():
	for delay in [7.0, 15.0, 21.0]:
		await get_tree().create_timer(delay).timeout
		if not circling:return
		await save_photograph()
