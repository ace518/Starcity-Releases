extends "res://scripts/guidance.gd"

const Mixer=preload("res://scripts/audio.gd")
const SEQUENCE=1.34
const ADDRESSES=["TR4-118","VL7-352","HN2-906"]
const GUIDE_QUALITY=["Efficiency","Balanced","High","Ultra"]
var sound
var hud
var overlay=""
var message=""
var message_detail=""
var note_timeout=0.
var panel_focus=0
var cursor_free=false
var touch_active=false
var controls_hint=10.
var last_action=""
var launch_time=0.
var fade_cover=0.
var seat_phase=""
var seat_time=0.
var seat_afterglow=0.
var orbit=0.
var slot_hold=0.
var start_return=Transform3D.IDENTITY
var destination=0
var dial_angle=0.
var dial_start=0.
var dial_focus=0.
var reactor_speed=1.
var cargo_open=false
var warm=true
var scan_time=0.
var sample_time=0.
var scope_time=0.
var chart_time=0.
var speed_chart=1.
var visible_ring=[]
var guide_page=0
var options_index=0
var last_frame_sample=0.
var draw_fps=0.
var fps_on=false
var film_free=false
var quality_changed=false
var is_dim=false
var visual_grade=0.
var on_platform=false
var clock_held=false
var route_xy=Vector2.ZERO
var script_mode=""
var verification_dir=""
var last_scene=""
var qa_driver
var hover_ring:MeshInstance3D
var fade_near=.0
const DIRECTORY_TABS=12
const GATE_MAP=["gate_lift_up","gate","ops","director","briefing","balcony","west_terrace","east_terrace","skiff_stair","circ_gallery","circ_catwalk","circ_s01","gatemed"]
const FLIGHT_MAP=["skiff","skiff_gallery","skiff_service","skywalk","skiff_stairs"]
var nav_map_floor=0
var look_target=O
var loading_step=0
var build_queue=[]
var build_start=0
var built=false
var boot_phase=false
var control_ticks=0
var debug_step=0

func prepare_systems():
	sound=Mixer.new()
	add_child(sound)
	sound.setup(self)
	pointer=OmniLight3D.new()
	pointer.name="Resonance"
	pointer.light_color=Color("42bdff")
	pointer.light_energy=0.
	pointer.light_specular=.041
	pointer.omni_range=2.21
	add_child(pointer)
	var mesh=TorusMesh.new()
	mesh.inner_radius=.093
	mesh.outer_radius=.101
	mesh.rings=36
	mesh.ring_segments=5
	hover_ring=MeshInstance3D.new()
	hover_ring.mesh=mesh
	hover_ring.material_override=mats["ice"]
	hover_ring.visible=false
	hover_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hover_ring)
	apply_quality(quality)
	update_telemetry(1.)
func apply_quality(value:int):
	quality=clampi(value,0,3)
	var vp=get_viewport()
	if OS.has_feature("web"):
		# The browser player sizes the canvas directly. FSR and FXAA are not
		# available in the compatibility renderer.
		vp.scaling_3d_scale=1.
		vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
		vp.msaa_3d=Viewport.MSAA_DISABLED
	else:
		vp.scaling_3d_scale=[.67,.85,1.,1.][quality]
		vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if quality<2 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if quality<3 else Viewport.SCREEN_SPACE_AA_DISABLED
		# Slice 1 change 1 (MSAA at High) switched off in slice 2: with it a bright glare blooms at the spire base in command_quarter.
		vp.msaa_3d=Viewport.MSAA_2X if quality>=2 else Viewport.MSAA_DISABLED
	sea_surface.material_override.set_shader_parameter("reflection_steps",[0,6,10,12][quality])
	env.ssao_enabled=quality>0
	# Indirect bounce and reflections use the previous frame in Forward+.
	env.ssil_enabled=quality>=2
	env.ssil_radius=3.7
	env.ssil_intensity=1.68
	env.ssil_sharpness=.86
	# Slice 1 change 3: at High and Ultra, run ambient occlusion and indirect light at full resolution.
	# Half-resolution results are upsampled and their edges flicker on moving stairs, rails and railings.
	# Full-resolution AO/SSIL only on Ultra: with MSAA at High it cost about 1 to 2.7 ms more in the gate chamber, and switching MSAA at the doorway hitched for about 0.8 s.
	var full_res=quality>=3
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM,not full_res,.5,2,50.,300.)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM,not full_res,.5,4,50.,300.)
	env.ssr_enabled=quality>=2 and reflections_indoors(cam.position)
	env.ssr_max_steps=48 if quality==3 else 28
	env.ssr_depth_tolerance=.24
	env.glow_enabled=quality>0
	sun.shadow_enabled=quality>0
	if quality==0:vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	sun.directional_shadow_mode=[DirectionalLight3D.SHADOW_ORTHOGONAL,DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][quality]
	sun.directional_shadow_split_1=.217 if quality<2 else .084
	sun.directional_shadow_max_distance=[35.,69.,109.,145.][quality]
	if OS.has_feature("web") and quality==1:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance=42.
	sun_reach=sun.directional_shadow_max_distance
	apply_sun_range()
	sun.directional_shadow_blend_splits=quality>1
	RenderingServer.directional_shadow_atlas_set_size([1536,2048,4096,4096][quality],true)

func interact_label()->String:
	if zoomed:return "Leave the telescope"
	if seat_phase!="":return "Leave the control chair"
	if focus.is_empty():return ""
	match focus.tag:
		"core":return ("Remove " if boost else "Seat ")+Naming.POWER+" 1"
		"pcrystal_seat":return ("Remove " if module_seated[focus.panel] else "Seat ")+Naming.POWER+" "+str(focus.panel+1)
		"shield_switch":
			if module_count()==0:return "City shield  /  no power"
			return "Lower the city shield" if shield_on else "Raise the city shield"
		"dial":
			if gate_phase=="idle":return "Dial  "+gate_address()
			if gate_phase=="open":return "Disengage the gate"
			if gate_phase=="close":return "Closing the iris"
			return "Abort dialing"
		"cargo":return "Seal supply case" if cargo_open else "Open supply case"
		"cabin":return "Dim cabin lights" if warm else "Brighten cabin lights"
		"pump":return "Restore pump speed" if practice else "Slow cooling pumps"
		"sky":return "Return to daylight" if is_dim else "Switch to night"
		"scope":return "Leave the telescope" if zoomed else "Look through telescope"
		"chart":return "Next stellar course"
		"machine":
			var clear=stand_clear(focus.device)
			if clear!="":return clear
	return focus.name
var stand_noticed=false
func notify(s:String,sub="",duration=3.2):
	message=s
	message_detail=sub
	note_timeout=duration
func cursor_sync():
	if test:return
	if OS.has_feature("web"):
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if cursor_free or not overlay.is_empty() or touch_active else Input.MOUSE_MODE_CAPTURED
func open_overlay(kind:String):
	if kind in ["readout","story","sonar"]:return
	overlay=kind
	cursor_free=false
	move_stick=Vector2.ZERO
	run_toggle=false
	if kind=="map":
		var place=map_nodes.get(closest_room(),{})
		nav_map_floor=1 if feet.y< -5 else (2 if feet.y>25 else 0)
		if place.has("outdoor"):nav_map_floor=3
		elif place.get("pier",-1)>=0:nav_map_floor=4+place.pier
		var selected_id=guide_goal if guide_goal!="" else closest_room()
		if selected_id in GATE_MAP:nav_map_floor=10
		elif selected_id in FLIGHT_MAP:nav_map_floor=11
		elif place.get("id","") in GATE_MAP:nav_map_floor=10
		elif place.get("id","") in FLIGHT_MAP:nav_map_floor=11
		panel_focus=maxi(0,deck_locations().find(selected_id))
	if kind=="guide":options_index=0
	cursor_sync()
	if hud:hud.queue_redraw()
func deck_locations()->Array:
	if nav_map_floor==10:return GATE_MAP
	if nav_map_floor==11:return FLIGHT_MAP
	var ids=[]
	for node in regions:
		if nav_map_floor==3:
			if node.has("outdoor"):ids.append(node.id)
		elif nav_map_floor>3:
			if node.get("pier",-1)==nav_map_floor-4 and not node.has("outdoor"):ids.append(node.id)
		elif not node.has("pier") and node.at.y==[0.,DEEP,CROWN][nav_map_floor]:ids.append(node.id)
	return ids
var journal=preload("res://scripts/quest_log.gd").new()
var away=false
var tour_kind=""
func earth_course()->bool:
	return journal.tracking=="homecoming" and journal.progress.homecoming>=1 and not away
func gate_address()->String:
	return "EARTH  /  COMMAND" if earth_course() or address_length==8 else ADDRESSES[destination]
func quest_event(tag:String):
	if journal.tracking=="" or tour_kind!="":return
	var result=journal.event(tag,active_room)
	if result!="":notify("Journal",result,5.)
func done_task(name_tag:String):
	quest_event(name_tag)
	if not completed.has(name_tag):
		completed[name_tag]=tick
		print("Interactive check • ",name_tag," at ",feet)
func station_map(_at:Dictionary):
	pass
func activate():
	if not ready_to_walk:return
	if overlay!="":
		open_overlay("")
		return
	if seat_phase!="":
		if seat_phase!="leave":leave_seat()
		return
	if riding!=null:return
	if zoomed:
		zoomed=false
		return
	focus=find_target()
	if focus.is_empty():return
	last_action=focus.tag
	sound.cue("signal",-18.,1.03)
	match focus.tag:
		"lift":
			riding=lift_here(feet)
			if riding==null:return
			board_lift(riding,feet)
			sound.cue("travel",-13.,4.7/riding.duration)
			done_task(riding.id)
		"chair":
			start_eye=cam.transform
			seat_phase="enter"
			seat_time=0.
			orbit=-1.748
			dial_focus=0.
			sound.cue("ignite",-15.,1.44)
		"machine":
			var obj=pier_controls[focus.device]
			var clear=stand_clear(focus.device)
			if clear!="":
				notify(clear)
				return
			obj.on=not obj.on
			if focus.device in ["sentry","shield"]:shield_timer=4.96
			notify(obj.name,obj.yes if obj.on else obj.no)
			sound.cue("clamp",-14.,1.176 if obj.on else .866,focus.at)
			done_task(focus.device)
		"core":toggle_module(0)
		"pcrystal_seat":toggle_module(focus.panel)
		"shield_switch":toggle_shield()
		"dial":toggle_gate()
		"beam":station_map(focus)
		"shield":
			shield_timer=4.96
			sound.cue("beam",-15.,.839)
			if shield_up():notify("Shield pulse transmitted","Look up to follow the wave across the dome")
			else:notify("Shield is down","No pulse. Raise it at the switch in the power room")
			done_task("shield")
		"sky":
			is_dim=not is_dim
			notify("Night illumination" if is_dim else "Daylight illumination","Crown observatory")
			done_task("sky")
		"cargo":
			cargo_open=not cargo_open
			sound.cue("clamp",-12.,.75)
			notify("Manifest  •  IC-08" if cargo_open else "Case secured","Eight environmental survey cartridges" if cargo_open else "Storage bay 02")
			done_task("cargo")
		"cabin":
			warm=not warm
			for f in bed_lamps:f.visible=warm
			notify("Cabin lights restored" if warm else "Cabin lights dimmed","Expedition quarters")
			done_task("cabin")
		"pump":
			practice=not practice
			sound.cue("spin",-14.,.66)
			notify("Cooling pumps","Flow  36 L/s" if practice else "Flow  128 L/s")
			done_task("pump")
		"scope":
			if focus.has("lens"):
				optics={"glass":focus.lens,"axis":focus.bearing,"yaw":yaw,"pitch":pitch}
				yaw=optics.axis
				pitch=.012
			zoomed=true
			notify("Optical magnification  •  "+("3.3×" if optics.is_empty() else "5×"),"Look around   /   E to step away")
			done_task("scope")
		"scan":
			scan_time=5.43
			sound.cue("beam",-14.,.82)
			notify("Calibration sweep","Bed 05   /   testing emitter alignment")
			done_task("scan")
		"chart":
			if earth_course():notify("Earth course reserved","Pause Homecoming in the journal to change course")
			elif gate_phase=="idle":
				destination=(destination+1)%3
				chart_time=2.1
				gate_state.text="MERIDIAN   /   "+ADDRESSES[destination]
				notify("New course  •  "+ADDRESSES[destination],"Navigation console updated")
				done_task("chart")
			else:notify("Destination locked","Disengage the gate before changing course")
		_:
			push_error("Unknown interaction: "+str(focus.tag))
	focus={}
var closing_wave=Vector2.ZERO
func forming_wave(t:float)->Vector2:
	var radius=smoothstep(.0,.63,t)
	return Vector2(radius,sin(PI*clampf(t/1.51,0.,1.))*radius)
func set_wave(wave:Vector2):
	aperture.material_override.set_shader_parameter("iris",wave.x)
	aperture.material_override.set_shader_parameter("burst",wave.y)
func toggle_module(k:int):
	module_seated[k]=not module_seated[k]
	sound.cue("ignite",-10.,1.13 if module_seated[k] else .81,CORE+Y*2.)
	done_task("core")
	var lost=shield_on and module_count()==0
	if lost:shield_on=false
	if shield_up():shield_timer=2.6
	var detail="%d of 3 seated   /   %d %% power"%[module_count(),power_pct()]
	if lost:detail+="   /   shield down"
	notify(Naming.POWER_TITLE+" %d "%(k+1)+("seated" if module_seated[k] else "removed"),detail)
func toggle_shield():
	if module_count()==0:
		notify("No power","Seat a "+Naming.POWER+" before raising the shield")
		return
	shield_on=not shield_on
	if shield_on:shield_timer=2.6
	sound.cue("beam",-15.,.839 if shield_on else .62)
	notify("City shield up" if shield_on else "City shield down","%d %% power"%power_pct())
## Field, sockets 2 and 3, and the switch panel. Materials are only touched when the state changes.
var shield_wash_now:=-1.
## Set, never added: field strength x night blend, so toggles cannot build up brightness.
func update_wash():
	var wash=snappedf(shield_field*visual_grade,.004)
	if wash==shield_wash_now:return
	shield_wash_now=wash
	for m in mats.values():
		if m is ShaderMaterial and m!=sea_surface.material_override:m.set_shader_parameter("shield_wash",wash)

func update_power(delta:float):
	update_wash()
	if shield_on and module_count()==0:shield_on=false
	var goal=1. if shield_up() else 0.
	if shield_field!=goal:
		shield_field=move_toward(shield_field,goal,delta*.8)
		fx_dome.set_shader_parameter("field",shield_field)
		fx_canopy.visible=shield_field>0.
	for k in [1,2]:
		var want=0. if module_seated[k] else 1.
		if module_lift[k]!=want:
			module_lift[k]=move_toward(module_lift[k],want,delta*.69)
			set_pcrystal_lift(k,module_lift[k])
	var state=int(module_seated[0])+2*int(module_seated[1])+4*int(module_seated[2])+8*int(shield_on)
	if state!=sw_shown and sw_text!=null:
		sw_shown=state
		show_switch_state()
func show_switch_state():
	var links=[[0,1],[1,2],[2,0]]
	for k in 3:
		sw_mats[k].emission_energy_multiplier=1.5 if module_seated[k] else .04
		sw_mats[3+k].emission_energy_multiplier=1.5 if module_seated[links[k][0]] and module_seated[links[k][1]] else .03
	sw_mats[6].emission=Color("58ff9a") if shield_up() else Color("ff5a3c")
	sw_mats[6].emission_energy_multiplier=1.5
	sw_text.text="CITY SHIELD  %s\nPOWER  %d %%   (%d / 3)\nLINKS  %d / 3"%["UP" if shield_up() else "DOWN",power_pct(),module_count(),[0,0,1,3][module_count()]]
func toggle_gate():
	if gate_phase=="close":return
	if gate_phase=="idle":
		address_length=8 if earth_course() else 7
		gate_phase="dial"
		dial_start=rotor.rotation.z
		lock_count=0
		gate_clock=0.
		dial_focus=1.04
		gate_state.text="ADDRESS   /   "+gate_address()
		sound.cue("spin",-8.,1.,GATE_POINT)
		notify("Dialing "+gate_address(),"%d chevrons"%address_length,1.67)
	else:
		closing_wave=forming_wave(gate_clock) if gate_phase=="forming" else (Vector2.RIGHT if gate_phase=="open" else Vector2.ZERO)
		gate_phase="close"
		gate_clock=0.
		dial_focus=0.
		notify("Gate disengaging")
		sound.cue("engage",-16.,1.63,GATE_POINT)
func update_gate(delta:float):
	if gate_phase=="idle":return
	gate_clock+=delta
	if gate_phase=="dial":
		var j=mini(address_length-1,int(gate_clock/SEQUENCE))
		var u=clampf((gate_clock-j*SEQUENCE)/SEQUENCE,0.,1.)
		var sign_k=1. if j%2==0 else -1.
		var angle=(1.74 if j%2==1 else 0.)+j*.1745
		rotor.rotation.z=dial_start+angle+(sign_k*1.74+.1745)*smoothstep(.022,.846,u)
		platform_group.rotation.y+=delta*.39*(.71+sin(u*PI))
		if lock_count==j and u>=.806:
			lock_count+=1
			sound.cue("clamp",-5.6,1.+j*.04,GATE_POINT)
			gate_state.text="CHEVRON    %02d  /  %02d"%[lock_count,address_length]
			print("Chevron ",lock_count,"  ",gate_clock)
		if lock_count==j+1 and u>.928 and j<address_length-1 and debug_step!=j+1:
			debug_step=j+1
			sound.cue("spin",-10.,.84+j*.053,GATE_POINT)
		gate_glow.light_energy=.25*lock_count+2.4*exp(-pow((u-.86)*13.,2.))
		if gate_clock>=SEQUENCE*address_length:
			gate_phase="forming"
			gate_clock=0.
			lock_count=address_length
			debug_step=0
			aperture.visible=true
			gate_state.text="LOCKED  /  "+gate_address()
			sound.cue("engage",-5.,1.,GATE_POINT)
			shield_timer=2.7
	if gate_phase=="forming":
		var wave=forming_wave(gate_clock)
		set_wave(wave)
		gate_glow.light_energy=10.+16.*sin(wave.x*PI)
		if gate_clock>1.53:
			gate_phase="open"
			gate_clock=0.
			done_task("dial")
			notify("Wormhole established",gate_address()+"   /   %d locked"%address_length,4.)
	if gate_phase=="open":
		gate_glow.light_energy=8.58+1.1*sin(tick*2.72)
	if gate_phase=="close":
		set_wave(closing_wave*Vector2(1.-smoothstep(.0,.91,gate_clock),1.-smoothstep(.0,.48,gate_clock)))
		gate_glow.light_energy=move_toward(gate_glow.light_energy,0.,delta*18.)
		lock_count=mini(lock_count,maxi(0,address_length-int(gate_clock*7.6)))
		if gate_clock>1.17:
			aperture.visible=false
			gate_phase="idle"
			mats.lock7.emission_energy_multiplier=.156
			gate_locks[7][1].position=O
			address_length=7
			gate_state.text="ADDRESS   /   "+gate_address()
			gate_glow.light_energy=0.
			debug_step=0
	for i in address_length:
		var which=EARTH_ORDER[i] if address_length==8 else LOCK_ORDER[i]
		var mat=mats["lock"+str(which)]
		var shoe=gate_locks[which][1]
		mat.emission_energy_multiplier=move_toward(mat.emission_energy_multiplier,4.52 if i<lock_count else .156,delta*34.)
		shoe.position=shoe.position.move_toward(-shoe.basis.y*(.21 if i<lock_count else 0.),1.77*delta)

func leave_seat():
	start_return=cam.transform
	if aerial:
		start_return=chair_transform()
		fade_cover=1.
	cam.near=.046
	seat_phase="leave"
	aerial=false
	seat_time=0.
	seat_afterglow=7.41
	sound.cue("signal",-14.,.83)
func city_camera(angle:float,zoom:float):
	cam.near=.61
	cam.fov=46.5
	cam.position=face(angle)*1286.4*zoom+Y*(796.8+sin(angle*2.71)*24.8)*zoom
	cam.look_at(face(angle)*110.+Y*40.,Y)
func chair_transform()->Transform3D:
	return Transform3D(rot(PI)*Basis(X,-.076),Vector3(0.,DAIS+1.62,-.024))
func chair_update(delta:float):
	seat_time+=delta
	var seat=chair_transform()
	var entry=start_eye
	var lift=Vector3(0.,3.721,.91)
	if seat_phase=="enter":
		var u=smoothstep(0.,1.47,seat_time)
		var p=entry.origin.lerp(lift,u).lerp(lift.lerp(seat.origin,u),u)
		cam.transform=Transform3D(entry.basis.slerp(seat.basis,u),p)
		if seat_time>=1.47:
			seat_phase="seated"
			seat_time=0.
			done_task("chair")
			notify("Neural interface online","Acquiring the city view",2.)
	elif seat_phase=="seated":
		cam.transform=seat
		fade_cover=smoothstep(1.74,2.15,seat_time)
		if seat_time>2.15:
			seat_phase="orbit"
			aerial=true
			seat_time=0.
	elif seat_phase=="orbit":
		fade_cover=maxf(0.,1.-seat_time*1.92)
		orbit+=delta*.026
		city_camera(orbit,1.)
	elif seat_phase=="leave":
		fade_cover=maxf(0.,1.-seat_time*3.33)
		var u=smoothstep(.0,1.08,seat_time)
		var p=start_return.origin.lerp(lift,u).lerp(lift.lerp(entry.origin,u),u)
		cam.transform=Transform3D(start_return.basis.slerp(entry.basis,u),p)
		if seat_time>1.08:
			seat_phase=""
			seat_time=0.
			fade_cover=0.
			move_eyes()
func lighting_grade(delta:float)->float:
	return move_toward(visual_grade,1. if is_dim else 0.,delta*.36)
func update_effects(delta:float):
	service_devices(delta,tick)
	# The switches face away from the openings, so say why a door has stopped.
	var held=j_hatch_held or j_iris_held
	if held and not stand_noticed:notify("Stand clear of the opening")
	stand_noticed=held
	skiff_effects(delta)
	seat_afterglow=maxf(0.,seat_afterglow-delta)
	seat_lights.emission_energy_multiplier=move_toward(seat_lights.emission_energy_multiplier,(4.6+.33*sin(tick*4.)) if seat_afterglow>0. or seat_phase!="" else .53,delta*6.5)
	update_power(delta)
	core_blend=move_toward(core_blend,1. if boost else 0.,delta*.69)
	core_light.light_energy=1.37+core_blend*1.54+sin(tick*4.)*.18
	sample_zr_meters()
	update_pcrystal_pedestal(core_blend,tick)
	core_power.emission_energy_multiplier=1.49+core_blend*3.41+.32*cos(tick*3.7)
	mats.plasma.set_shader_parameter("flux",1.37+core_blend*2.63+.39*cos(tick*4.12))
	pad_timer=maxf(0.,pad_timer-delta)
	shield_timer=maxf(0.,shield_timer-delta)
	fx_dome.set_shader_parameter("surge",shield_timer*.24)
	beam_column.visible=pad_timer>0.
	if beam_column.visible:
		beam_column.rotate_y(.86*delta)
		var flash=smoothstep(0.,.63,pad_timer)*smoothstep(4.32,3.98,pad_timer)
		mats.beam.set_shader_parameter("flux",(.46+.11*sin(17.*tick)+1.48*flash)*flash)
		lift_fx.light_energy=2.41+flash*6.91
	chart_time=maxf(0.,chart_time-delta)
	for s in orreries:s.rotate_y(delta*(.137+chart_time*1.329))
	for f in fans:f.rotate_z(delta*(.61 if practice else 2.93))
	index_arm.rotate_y(.163*delta)
	projector.rotate_y(.63*delta)
	cargo_shutter.rotation.x=move_toward(cargo_shutter.rotation.x,1.43 if cargo_open else 0.,delta*1.84)
	if scan_time>0.:
		scan_time=maxf(0.,scan_time-delta)
		gurney_scanner.position.z=-.887*cos(scan_time*TAU/5.43)
		if scan_time==0.:notify("Emitter calibrated","Bed 05   /   alignment complete")
	else:gurney_scanner.position.z=-.887
	for l in laboratory_lamps:l.light_energy=.32 if scan_time==0. else 4.+sin(tick*7.41)
	var approach=clampf((-cam.position.y-6.36)/4.7,0.,1.)
	reefs.visible=cam.position.y<SEA+2.4
	visual_grade=lighting_grade(delta)
	atrium_tick(delta)
	atrium_daylight(1.-visual_grade)
	set_evening(visual_grade)
	sun.light_energy=(1.887-.99*approach)*(1.-.8*visual_grade)
	# The web renderer clips pale courtyard stone under the desktop sun.
	# Preserve night and the original lamp energy inside.
	if OS.has_feature("web"):sun.light_energy*=lerpf(.39,1.,visual_grade)
	# Screen reflections smear walls across the pavement as the view moves. Keep them for polished floors indoors.
	env.ssr_enabled=quality>=2 and reflections_indoors(cam.position)
	var survey=cam.position.y>101. and not t_at_level(cam.position)
	env.fog_density=lerpf(.000056 if survey else .000217,.033,approach)
	env.fog_light_color=Color("a2c4d6").lerp(Color("4769a7"),visual_grade).lerp(Color("126786"),approach)
	env.fog_sky_affect=approach
	env.fog_aerial_perspective=.51*(1.-approach)
	env.fog_light_energy=(.64-.31*visual_grade)*(1.-.23*approach)
	env.ambient_light_energy=(.318-.118*approach)*(1.+.318*visual_grade)
	env.background_energy_multiplier=1.
func reflections_indoors(p:Vector3)->bool:
	# The whole central tower counts as indoors, also spots that belong to no named room.
	var v=p-A_ROOT
	if v.y> -2.51 and v.y<J_ROOF-.648 and Geometry2D.is_point_in_polygon(xx(v),j_tower):return true
	if lobby_at(p)!="":return true
	var place=zone_of(p)
	return place!="" and not map_nodes.get(place,{}).has("outdoor")
func update_zone():
	var id=lobby_at(feet)
	if id!=active_shell:
		active_shell=id
		room_time=4.87
	var place=zone_of(feet)
	if riding!=null:place="lift"
	if place!=active_room:
		if place in map_nodes:
			entered[place]=tick
			room_time=4.87
			if place==guide_goal and not assisted:
				guide_goal=""
				notify("Arrived",map_nodes[place].title)
		active_room=place
		quest_event("enter")
func update_hover():
	if overlay!="" or seat_phase!="" or riding!=null or zoomed:
		focus={}
	else:focus=find_target()
	hover_ring.visible=labels_visible and not focus.is_empty() and focus.tag not in ["lift","storey"]
	if hover_ring.visible:
		var offset=(cam.position-focus.at).normalized()
		var q:Vector3=focus.at+offset*minf(.17,cam.position.distance_to(focus.at)*.23)
		if focus.has("screen_tr"):
			q=focus.screen_tr.origin+focus.screen_tr.basis.z*.053
			if hover_row>=0:
				q+=focus.screen_tr.basis*Vector3(-focus.size.x*.079,focus.size.y*(.5-(118+73*hover_row)/480.),0)
		hover_ring.position=q
		hover_ring.basis=Basis.looking_at(offset,Vector3.UP)*Basis(X,PI/2.)
		hover_ring.scale=Vector3.ONE*(.54 if focus.has("screen_tr") else (.37 if focus.tag=="core" or focus.has("reading") else .83))*(1.+.08*sin(5.*tick))
		pointer.position=q+offset*.31
		pointer.light_energy=(.41 if focus.tag=="core" else .94)+.14*sin(tick*4.61)
	else:pointer.light_energy=0.
func frame(delta:float,manual=false):
	tick+=delta
	launch_time+=delta
	note_timeout=maxf(0.,note_timeout-delta)
	room_time=maxf(0.,room_time-delta)
	controls_hint=maxf(0.,controls_hint-delta)
	if riding!=null:
		feet=move_lift(riding,delta)
		if not riding.ride:
			sound.cue("clamp",-15.,1.22)
			riding=null
		move_eyes()
	elif seat_phase!="":chair_update(delta)
	elif not manual:
		if overlay=="" and not cursor_free:
			if dial_focus>0.:
				dial_focus=maxf(.0,dial_focus-delta)
				var direction=(GATE_POINT-cam.position).normalized()
				var n=Basis.looking_at(direction,Y).get_euler()
				yaw=lerp_angle(yaw,n.y,1.-exp(-delta*6.108))
				pitch=lerpf(pitch,n.x-.064,1.-exp(-delta*6.108))
			var amount=travel_input(delta)
			if next_step<=0. and amount>.002:
				sound.foot()
				next_step=1.549 if speed_now>4.4 else 1.042
		move_eyes()
	if not manual and not aerial:
		var lens=24. if optics.is_empty() else 15.94
		cam.fov=lerpf(cam.fov,lens if zoomed else 70.,1.-exp(-delta*7.19))
	update_zone()
	update_gate(delta)
	update_culling()
	update_telemetry(delta)
	update_effects(delta)
	update_hover()
	sound.update(delta)

