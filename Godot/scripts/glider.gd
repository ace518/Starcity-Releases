extends "res://scripts/explorer.gd"
## One closed curve through real entrances. Speeds are in metres per second.
## Camera banking and gaze are filtered on the periodic timeline, including across the seam.
var circling=false
var flyway=null
const FLY_VARIANTS=5
const FLY_OPEN=["terrace","pier_w","pier_sw","pier_se","pier_e","pier_nw","pier_ne","west_terrace","east_terrace"]
var fly_variant=0
var fly_rng:RandomNumberGenerator
var fly_next=null
var fly_next_variant=0
var fly_task=-1
var web_routes:Array=[]
var look_speed=1.
var glide_clock=0.
var flight_round=0
var offer_input=0.
var guide_hidden=false
var fly_track="terrace"
var glide_velocity=0.
var glide_roll=0.
var route_waypoints=[]
var orbit_previous_key=""
var drift_autolight=true
var showcase_dark=0.
var visit_gate=true
var flight_shutters={}
const RoofRoute=preload("res://scripts/crown_loop.gd")
func air_leg(id:String,knots:Array,base=O,axis=Basis.IDENTITY):
	for row in knots:
		var q=base+axis*Vector3(row[0],row[1],row[2])
		var aim=O
		if row.size()>4:aim=base+axis*row[4]
		var blend=row[5] if row.size()>5 else 0.
		route_waypoints.append([q,float(row[3]),id,aim,blend])
func air_plan()->Array:
	route_waypoints=[]
	# Enter the first loop over open sea, then slip through the south arcade.
	var spire=Vector3(0.,93.,-17.)
	air_leg("terrace",[
		[134.,442.,1810.,58.42,Vector3(4.,57.,0.),1.],
		[-123.86,424.62,1727.37,61.85,Vector3(0.,67.,0.),1.],
		[-209.72,378.,1380.,68.473,Vector3(0.,89.,-7.),.987],
		[-34.,288.,897.,69.,Vector3(0.,81.,0.),.922],
		[1.84,174.,603.,61.,Vector3(32.,78.,7.),.679],
		[107.,103.,376.,52.,Vector3(63.,49.,22.),.529],
		[143.83,54.365,275.,41.,Vector3(69.,25.,123.),.448],
		[122.625,25.4,212.394,34.,Vector3(47.,32.,82.),.419],
		[99.2,10.42,171.82,28.,Vector3(48.,11.,83.),.386],
		[76.,6.83,131.64,24.,Vector3(24.,8.,40.),.326],
		[54.129,5.66,93.66,19.,Vector3(30.,9.4,53.),.29],
		[42.5,4.76,74.79,15.5,Vector3(12.6,9.,57.44),.28],
		[27.612,4.36,62.1,13.54,Vector3(.54,6.,36.),.35],
		[9.19,3.542,56.6,10.16,Vector3(.19,6.,18.),.27],
		[2.588,2.81,51.63,7.98]])
	air_leg("plaza",[
		[.12,2.33,46.1,5.676,Vector3(0.,4.25,30.),.42],
		[2.78,2.03,38.49,4.77,Vector3(.21,4.17,27.36),.26],
		[3.71,2.544,31.31,4.72,Vector3(0.,3.69,19.),.25],
		[2.517,2.33,24.31,5.18],
		[.16,2.133,18.37,4.83]])
	air_leg("control",[
		[0.,2.084,13.755,4.35,Vector3(0.,2.49,0.),.61],
		[.08,2.487,9.471,3.41,Vector3(.0,2.56,.0),.72],
		[-.046,2.87,5.433,2.297,Vector3(0.,2.631,.0),.598],
		[-1.346,2.729,3.666,1.831,Vector3(-.461,2.44,.16),.478],
		[-3.71,2.381,1.904,2.59,Vector3(-9.1,2.17,.1),.249],
		[-7.44,1.791,.134,4.23],
		[-14.88,2.142,0.,6.33],
		[-20.762,2.35,-.076,5.871]])
	air_core()
	var hang=lot_by_key.hangar
	air_leg("pier_w",[
		[-57.81,2.26,0.,8.775],
		[-72.3,5.9,.71,15.083,Vector3(-150.,7.,0.),.34],
		[-108.,7.44,.83,23.,Vector3(-159.,4.41,7.),.41],
		[-164.08,6.39,-.644,33.5,Vector3(-228.,5.62,-8.597),.351],
		[-243.,9.72,-1.843,41.6,Vector3(-347.,13.78,-17.84),.386],
		[-332.,7.57,1.73,37.74,Vector3(-413.,10.62,11.88),.34],
		[-384.,5.27,.42,28.69,Vector3(-433.,7.23,.0),.297],
		[-416.9,6.51,-.92,22.18,Vector3(-480.,6.47,9.83),.217],
		[-454.1,3.84,-.611,15.18,Vector3(-488.,5.,8.27),.237],
		[-476.6,2.36,-.44,11.91,Vector3(-494.,4.,14.),.337],
		[-486.21,2.141,1.74,6.31,Vector3(-497.,3.37,19.),.32]])
	# Follow the central handling lane, banking around the painted turning circle.
	air_leg("hangar",[
		[4.61,2.312,29.72,5.35],
		[3.282,2.91,22.32,5.332,Vector3(12.7,2.47,6.77),.39],
		[3.617,2.18,13.824,4.86,Vector3(12.1,2.34,5.36),.46],
		[3.314,2.38,4.641,5.121,Vector3(12.19,2.1,-6.73),.32],
		[3.66,3.241,-3.219,4.482,Vector3(2.89,1.87,-11.18),.32],
		[3.153,4.624,-9.77,3.631,Vector3(-8.43,2.17,-10.88),.357],
		[-.252,4.94,-12.31,2.957,Vector3(-13.19,2.14,-9.47),.49],
		[-3.59,3.69,-9.76,3.58,Vector3(-10.42,2.26,-6.751),.402],
		[-4.01,2.109,-2.41,4.14,Vector3(-10.73,2.36,9.),.466],
		[-3.11,2.22,8.476,5.725,Vector3(-8.76,2.24,13.21),.33],
		[-2.64,3.864,20.177,6.84],[-3.537,4.541,27.14,7.45]],
		hang.at,rot(hang.b))
	air_leg("pier_w",[
		[-503.51,5.417,1.78,10.39],[-523.65,7.34,-.419,17.45],
		[-568.39,8.382,.746,29.372,Vector3(-637.,6.19,4.7),.32],
		[-628.93,16.74,-1.084,37.552,Vector3(-704.,7.441,1.92),.37],
		[-690.21,21.19,-.36,41.23,Vector3(-798.,8.35,1.2),.42],
		[-773.92,17.16,-4.78,44.42,Vector3(-886.,5.2,6.95),.329],
		# Round the western launch fingers just above the swell. Linger on
		# the copper intakes before climbing toward the southwest terrace.
		[-851.3,8.12,-10.7,38.52,Vector3(-954.,2.5,39.),.457],
		[-903.8,1.24,2.2,31.7,Vector3(-909.,3.2,108.),.561],
		[-931.6,-2.98,41.4,28.8,Vector3(-693.,23.92,66.),.911],
		[-933.8,-3.46,92.52,27.21,Vector3(-644.,28.28,39.),1.],
		[-915.2,-.615,154.35,32.37,Vector3(-616.,30.37,54.),.957],
		[-863.3,3.59,208.71,44.7,Vector3(-504.,27.,65.),.784],
		[-753.16,6.83,258.365,56.77,Vector3(-345.,27.,118.),.562],
		[-594.253,8.21,281.94,61.84,Vector3(-192.,32.,167.),.427]])
	air_leg("pier_sw",[
		[-472.93,33.38,333.87,54.7,Vector3(-161.,35.,180.),.52],
		[-367.941,112.294,408.447,49.657,Vector3(-168.,32.,302.),.617],
		[-265.772,147.87,468.876,48.4,Vector3(-61.,47.,135.),.673],
		[-135.628,94.41,525.747,53.17,Vector3(0.,58.,43.),.837],
		[-47.77,27.42,477.993,51.95,Vector3(27.,34.,89.),.532],
		[.941,-1.768,375.441,47.93,Vector3(62.19,21.,120.),.24]])
	air_leg("pier_se",[
		[44.37,6.65,288.46,41.39,Vector3(151.,28.,217.),.388],
		[104.,56.73,251.32,39.525,Vector3(224.,48.,335.),.575],
		[174.34,121.79,276.41,44.66,Vector3(236.,74.,441.),.717],
		[262.17,178.61,345.29,48.81,Vector3(193.,72.,494.),.938],
		[357.49,213.36,467.7,56.374,Vector3(136.,58.,438.),.984],
		[503.511,193.972,489.21,60.311,Vector3(108.,52.,339.),.931],
		[617.109,89.38,411.923,61.91,Vector3(149.,47.,173.),.737],
		[691.824,16.111,273.491,61.311,Vector3(410.,15.,62.),.546]])
	air_leg("pier_e",[
		[781.14,2.17,154.26,52.881,Vector3(661.,13.,22.),.442],
		[827.814,17.88,74.18,43.772,Vector3(637.,8.,1.64),.493],
		[794.45,36.39,14.461,39.57,Vector3(569.,17.,0.),.41],
		[712.186,21.632,1.74,42.47,Vector3(621.,4.71,.18),.352],
		[632.48,7.73,-.55,44.41,Vector3(517.,12.,3.34),.412],
		[548.119,5.1,1.54,41.742,Vector3(448.,5.4,0.),.394],
		[421.61,3.179,-1.428,36.113,Vector3(356.,5.43,.0),.297],
		[346.73,4.463,.904,37.31,Vector3(260.,7.79,0.),.177],
		[260.831,8.631,-2.42,43.71,Vector3(103.,28.,13.),.514],
		[174.74,7.89,.433,33.462,Vector3(84.,14.,7.),.329],
		[112.21,5.96,-.46,18.44],
		[83.821,5.236,3.33,12.94],
		[70.67,3.069,9.19,9.49],
		[59.01,2.344,8.61,7.136]])
	air_leg("transit",[
		[49.5,2.19,4.766,5.03,Vector3(38.,2.47,0.),.574],
		[45.31,2.196,3.41,3.64,Vector3(38.,2.13,0.),.543],
		[42.428,2.161,1.26,2.985,Vector3(38.,2.09,-.17),.528],
		[42.83,2.67,-2.57,2.917,Vector3(38.,2.236,-1.44),.265],
		[40.982,2.94,-5.69,3.781],
		[38.317,2.574,-9.357,4.23],
		[38.,2.386,-12.51,5.336]])
	air_leg("med",[
		[38.,2.008,-18.361,6.871],
		[38.,2.361,-26.811,4.412,Vector3(38.,1.769,-38.),.391],
		[38.401,2.613,-30.387,3.52,Vector3(41.4,1.92,-37.341),.348],
		[39.38,3.16,-34.356,3.116,Vector3(38.,1.839,-38.112),.351],
		[37.416,3.647,-37.824,3.879,Vector3(33.49,1.557,-37.123),.311],
		[32.618,2.87,-39.163,4.62],
		[26.511,2.042,-38.02,5.774]])
	concourse_flight()
	air_leg("archive",[
		[-26.437,2.017,-38.006,4.577,Vector3(-38.,2.557,-38.),.44],
		[-31.715,2.21,-38.557,3.521,Vector3(-38.,2.23,-38.),.588],
		[-34.24,2.378,-40.772,2.934,Vector3(-37.85,2.34,-38.96),.294],
		[-36.856,2.294,-43.186,3.248],
		[-38.,1.942,-47.916,4.78],
		[-38.,2.22,-53.711,6.373]])
	air_leg("pier_nw",[
		[-38.,5.917,-67.714,12.2],
		[-49.219,8.326,-86.247,17.557],
		[-72.738,3.41,-123.718,23.791],
		[-96.46,8.113,-165.612,28.236,Vector3(-111.693,6.17,-219.),.444],
		[-129.84,32.411,-225.324,37.46,Vector3(-139.,36.912,-343.),.526],
		[-161.33,77.17,-299.861,39.33,Vector3(-104.,49.91,-386.),.631],
		[-193.427,136.145,-383.423,46.871,Vector3(-78.,53.,-375.),.803],
		[-208.159,156.141,-498.17,50.629,Vector3(-66.,62.72,-302.),.948],
		[-153.711,104.421,-598.1,57.88,Vector3(-42.,63.312,-261.),.875],
		[-5.82,27.413,-651.61,64.55,Vector3(-16.,36.,-163.),.633]])
	air_leg("pier_ne",[
		[129.21,6.12,-612.48,56.987,Vector3(216.,27.,-431.),.498],
		[194.647,95.482,-564.33,54.741,Vector3(254.,76.,-420.),.511],
		[267.91,199.214,-474.483,52.3,Vector3(263.,57.84,-412.2),.612],
		[297.861,235.14,-355.211,54.712,Vector3(233.,38.44,-404.2),.647],
		[222.17,204.43,-263.682,58.95,Vector3(0.,129.,-47.),.652],
		[98.171,216.412,-213.391,55.123,Vector3(0.,171.316,-47.),.848],
		[4.913,238.71,-181.,41.577,Vector3(0.,232.,-49.),.788]])
	# Approach the raised control tower on its west shoulder. The real roof opens
	# above the Skiff stacks. The return route climbs out of the same aperture.
	var mast=A_ROOT+Vector3(0.,39.,23.)
	air_leg("west_terrace",[
		[-43.86,252.23,-124.,34.651,Vector3(0.,216.,-38.),.692],
		[-69.71,269.431,-78.23,28.94,Vector3(0.,246.,-39.),.69],
		[-61.18,284.41,-49.527,25.336,Vector3(0.,291.,-36.),.731],
		[-45.31,306.278,-37.173,22.921,Vector3(-7.,301.,-35.),.736],
		[-31.421,324.781,-30.285,14.214,mast,.706],
		[-25.842,332.252,-24.588,9.564,mast,.84]])
	RoofRoute.append_to(self,A_ROOT,false,visit_gate)
	air_leg("east_terrace",[
		[-23.529,338.4,-17.461,12.151,mast,.931],
		[-35.418,341.461,-8.685,16.717,mast,.973],
		[-71.849,322.119,-6.271,25.128,Vector3(0.,299.,-36.),.979],
		[-109.451,292.717,-53.912,32.533,Vector3(0.,282.,-36.),1.],
		[-91.612,281.15,-138.21,40.51,Vector3(0.,244.,-36.),1.],
		[23.471,259.127,-219.911,46.152,Vector3(0.,197.,-28.),1.],
		[174.16,232.13,-215.19,53.87,Vector3(0.,161.,-23.),1.]])
	air_leg("terrace",[
		[351.24,214.43,-103.57,59.19,Vector3(0.,103.,-17.),1.],
		[547.37,239.,68.59,65.143,spire,1.],
		[769.68,281.91,335.2,69.84,spire,1.],
		[943.613,384.5,687.82,72.212,spire,1.],
		[921.49,492.1,1074.62,72.,spire,1.],
		[779.31,532.67,1459.28,70.,spire,1.],
		[568.44,513.11,1674.43,69.13,Vector3(0.,75.,21.),1.],
		[339.41,472.19,1783.1,63.11,Vector3(3.,65.,9.),1.]])
	return route_waypoints
func air_core():
	var coupler=CORE+Y*1.2
	air_leg("core",[
		[-26.071,2.123,0.,4.671,coupler,.536],
		[-30.44,2.12,0.,3.917,coupler,.572],
		[-35.,2.12,0.,2.881,coupler,.529],
		[-38.,2.12,2.24,2.84,coupler,.399],
		[-41.,2.12,0.,2.871,Vector3(-43.,2.17,1.841),.369],
		[-45.916,2.381,1.171,4.176],
		[-49.961,1.961,.074,5.329]])
func concourse_flight():
	var station=t_ground(.0,1.37,5.189)
	air_leg("transfer",[
		[19.32,2.041,-38.,5.466,station,.085],
		[12.756,2.036,-38.,4.2,station,.284],
		[7.672,2.429,-38.13,3.51,station,.379],
		[4.266,3.097,-39.365,3.417,station,.531],
		[.42,3.88,-40.43,3.29,station,.48],
		[-3.41,3.311,-39.729,3.576,station,.326],
		[-7.982,2.648,-38.553,4.11,Vector3(-13.,2.31,-38.),.277],
		[-12.941,2.15,-38.,5.11],[-19.41,2.3,-38.,6.471]])
## Distance from a point to the nearest tower or hall box; negative inside.
func fly_clearance(p:Vector3)->float:
	var best=1000.
	for table in [shell_entries,lot_by_key]:
		for id in table:
			var e=table[id]
			if absf(p.x-e.at.x)>90. or absf(p.z-e.at.z)>90.:continue
			var tower=is_same(table,shell_entries)
			var half:Vector2=e.half if tower else Vector2(e.w,e.d)*.5
			var yaw:float=e.yaw if tower else e.b
			var q=Vector2(p.x-e.at.x,p.z-e.at.z).rotated(yaw).abs()-half
			var up=p.y-(e.at.y+float(e.h)+3.)
			var out=Vector3(maxf(q.x,0.),maxf(up,0.),maxf(q.y,0.)).length()
			best=minf(best,out if out>0. else maxf(maxf(q.x,q.y),up))
	return best

## Same knots with smooth sideways and height drift on open-air stretches only. Doors, hatch, interiors,
## the lap seam and the knot on each side of a fixed one are never moved. Variant 0 is the original.
func fly_vary(anchors:Array,variant:int)->Array:
	var rows=anchors.duplicate(true)
	if variant==0:return rows
	var rng=RandomNumberGenerator.new()
	rng.seed=7919*variant+17
	var side_phase=rng.randf()*TAU
	var high_phase=rng.randf()*TAU
	var n=anchors.size()
	var open=func(i:int)->bool:
		var q:Vector3=anchors[i][0]
		# never near the central spire and its roof approaches
		var out=Vector2(q.x,q.z).length()
		return anchors[i][2] in FLY_OPEN and out>=150. and (q.y>=150. or out>=650.)
	for i in range(5,n-5):
		if not (open.call(i-1) and open.call(i) and open.call(i+1)):continue
		var q:Vector3=anchors[i][0]
		var along:Vector3=anchors[i+1][0]-anchors[i-1][0]
		var side=Vector3(-along.z,0.,along.x).normalized()
		var shift=side*38.*sin(i*.55+side_phase)+Vector3.UP*18.*sin(i*.4+high_phase)
		for part in [1.,.5,0.]:
			var moved:Vector3=q+shift*part
			if part==0. or fly_clearance(moved)>=minf(18.,fly_clearance(q)):
				rows[i][0]=moved
				# the viewpoint drifts a little with the route
				if rows[i][4]>0.:rows[i][3]+=shift*part*.3
				break
	return rows

## Next lap: any variant except the one just flown, baked off the main thread.
func fly_queue():
	# Single-thread browser builds run the next-lap bake inline. Reuse the
	# prepared variant until it is consumed or the hatch interlock changes.
	if OS.has_feature("web") and fly_next!=null:return
	if fly_rng==null:
		fly_rng=RandomNumberGenerator.new()
		var chosen=1009 if headless else 0
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--flyseed="):chosen=int(arg.trim_prefix("--flyseed="))
		if chosen:fly_rng.seed=chosen
		else:fly_rng.randomize()
	fly_drop()
	fly_next_variant=(fly_variant+1+fly_rng.randi_range(0,FLY_VARIANTS-2))%FLY_VARIANTS
	if OS.has_feature("web"):
		fly_next=web_routes[fly_next_variant]
		return
	var rows=fly_vary(air_plan(),fly_next_variant)
	fly_next=preload("res://scripts/airpath.gd").new()
	fly_task=WorkerThreadPool.add_task(fly_next.bake.bind(rows))

func fly_drop():
	if fly_task>=0:WorkerThreadPool.wait_for_task_completion(fly_task)
	fly_task=-1
	fly_next=null

func fly_advance():
	if fly_next==null:return
	if fly_task>=0:WorkerThreadPool.wait_for_task_completion(fly_task)
	fly_task=-1
	flyway=fly_next
	fly_variant=fly_next_variant
	fly_next=null
	fly_queue()

func prepare_flyway():
	# The local interlock keeps the deck closed while anyone is on the hatch.
	# In that case we visit the upper berths without diving into the gate hall.
	var allow_dive=not on_transfer_plate()
	if flyway and allow_dive==visit_gate:return
	visit_gate=allow_dive
	fly_drop()
	fly_variant=0
	flyway=preload("res://scripts/airpath.gd").new()
	var anchors=air_plan()
	flyway.bake(anchors)
	# Web workers execute synchronously. Prepare each deterministic route once
	# per hatch state so crossing the seam only swaps references.
	if OS.has_feature("web"):
		web_routes=[flyway]
		for variant in range(1,FLY_VARIANTS):
			var path=preload("res://scripts/airpath.gd").new()
			path.bake(fly_vary(anchors,variant))
			web_routes.append(path)
func start_flythrough():
	# The fly-through drives both bay doors, so it does not start from inside a door zone.
	if j_in_hatch_zone() or j_in_iris_zone():
		open_overlay("")
		notify("Stand clear of the opening")
		return
	if not detach_camera("cinema"):return
	prepare_flyway()
	flight_shutters.clear()
	for key in [J_IRIS,J_SLOT]:
		if key==J_SLOT and not visit_gate:continue
		flight_shutters[key]=pier_controls[key].on
		pier_controls[key].on=true
	circling=true
	glide_clock=0.
	flight_round=0
	fly_pace=1.
	look_speed=1.
	tour_time_manual=false
	prior_dark=is_dim
	showcase_dark=visual_grade
	drift_autolight=not is_dim
	orbit_previous_key=""
	tour_elapsed=0.
	tour_list=[]
	labels_visible=true
	guide_hidden=false
	point_hud()
	fly_queue()
	sample_flight(0.)
	print("Continuous flight â€¢ %.2f seconds  /  %d knots"%[flyway.seconds,route_waypoints.size()])
func start_chapters():
	super.start_flythrough()
func end_visit(complete=false):
	var airborne=circling
	if airborne:
		circling=false
		for key in flight_shutters:pier_controls[key].on=flight_shutters[key]
		flight_shutters.clear()
		if not OS.has_feature("web"):fly_drop()
	super.end_visit(complete)
	if airborne:
		guide_hidden=false
		cursor_sync()
func point_hud():
	offer_input=6.114 if glide_clock<.07 else 3.575
	if guide_hidden:
		guide_hidden=false
		cursor_sync()
func adjust_pace(inc:int):
	if circling:
		fly_pace=clampf(fly_pace*pow(1.36,inc),.252,2.51)
		point_hud()
	else:super.adjust_pace(inc)
func change_stop(step_val:int):
	if circling:adjust_pace(step_val)
	else:super.change_stop(step_val)
func camera_land():
	if not circling:
		super.camera_land()
		return
	var dest=fly_track
	var track=cam.position
	var orientation=cam.basis.get_euler()
	var p=Vector3(track.x,0.,track.z)
	p.y=terrain(p)
	end_visit(false)
	if track.y<16. and legal(p) and zone_of(p)!="" and place_player(p,rot(orientation.y)*Basis(X,clampf(orientation.x,-.36,.31))):
		notify("On foot",map_title(active_room))
	else:go_to_marker(dest)
func sample_flight(t:float):
	var view=flyway.pose(t)
	cam.transform=view[0]
	cam.fov=view[1]
	cam.near=.044 if t_at_level(cam.position) else lerpf(.044,.562,smoothstep(32.,169.,cam.position.y))
	fly_track=view[2]
	glide_velocity=view[3]
	glide_roll=view[4]
	if fly_track!=orbit_previous_key:
		orbit_previous_key=fly_track
		if fly_track=="control":seat_afterglow=9.
		if fly_track=="transit":fire_tour_event("beam")
		if fly_track=="core":fire_tour_event("core")
		elif tour_changed_power:
			boost=tour_state.control
			tour_changed_power=false
		if fly_track=="skiff_gallery" and tour_gate_started:stop_effects()
	if visit_gate:
		var until_dive=flyway.timestamps.gate+16.39-t
		if until_dive>0. and until_dive<=10.7*look_speed and gate_phase=="idle":fire_tour_event("gate")
	if not tour_time_manual and drift_autolight:
		# Through the first turn the sun sets. The next lap is a moonlit return flight.
		var fraction=(flight_round%2)+t/flyway.seconds
		var lighting=smoothstep(.891,.989,fraction)*(1.-smoothstep(1.891,1.989,fraction))
		showcase_dark=lighting
		is_dim=lighting>.5
		visual_grade=lighting
func tick_gallery(dt:float):
	if not circling:
		super.tick_gallery(dt)
		return
	if overlay!="" or cursor_free or tour_paused:return
	look_speed=lerpf(look_speed,fly_pace,1.-exp(-dt*3.121))
	glide_clock+=dt*look_speed
	if glide_clock>=flyway.seconds:
		glide_clock-=flyway.seconds
		flight_round+=1
		fly_advance()
		print("Flight circuit complete â€¢ ",flight_round)
	tour_elapsed=glide_clock
	if offer_input>0.:offer_input-=dt
	if offer_input<=0. and not guide_hidden and not touch_active:
		guide_hidden=true
		cursor_sync()
	sample_flight(glide_clock)
func lighting_grade(delta:float)->float:
	if circling and not tour_time_manual and drift_autolight:return showcase_dark
	return super.lighting_grade(delta)
