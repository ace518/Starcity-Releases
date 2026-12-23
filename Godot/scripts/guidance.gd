extends "res://scripts/central_webs.gd"
## Bake a conservative navigation lattice using the very same collision and surface tests as footsteps.
## Only row runs are persisted. The player always walks, even along a suggested route.
const GroundChart=preload("res://scripts/deck_routes.gd")
const CELL_M=.5625
const TRACKS="res://data/wayfinding.json"
var lattices={}
var tower_routes=preload("res://scripts/tower_routes.gd").new()
var route_end=Vector3.INF
var route_foot=Vector3.INF
var route_hop=Vector3.INF
var route_first=0
var follow_path=PackedVector2Array()
var route_shaft=""
var route_label=""
var route_count=0
func stages()->Array:
	return [
		["Preparing the expedition",palette],["Opening the sky",atmosphere],["Calibrating instruments",instrument_texture],
		["Surveying the island",seamount],["Sealing the city hull",waterfront],["Mapping the reef",bed],["Opening the plaza",open_plaza],
		["Connecting the control room",shell_control],["Raising the central spire",shell_spire],
		["Stabilizing the power core",shell_power],["Aligning the gate",shell_gate],
		["Charging the transporter",shell_transit],["Bringing districts online",shells_districts],
		["Pressurizing Fathom base",shells_depths],["Testing the upper lift",make_lift.bind(true)],
		["Testing the lower lift",make_lift.bind(false)],["Connecting galleries",connectors],
		["Linking the chair",furnish_control],["Reading "+Naming.POWER+" status",furnish_core],
		["Calculating stellar routes",navigate],["Loading the two Skiff bays",skiff_hangar],
		["Starting phase coils",transporter_deck],
		["Lighting the quarters",quarters],["Preparing the infirmary",medical],
		["Testing life support",utilities],["Contacting Fathom command",command],
		["Checking equipment",storehouse],["Indexing crystals",repository],
		["Surveying marine life",marine_lab],["Orienting the observatory",observatory],
		["Setting navigation markers",plaza_details],["Reading pier plans",read_districts],
		["Science pier",build_sector.bind(0)],["Operations pier",build_sector.bind(1)],
		["Exploration pier",build_sector.bind(2)],["Defence pier",build_sector.bind(3)],
		["Flight pier",build_sector.bind(4)],["Habitat pier",build_sector.bind(5)],["Powering the piers",harbour],
		["Opening tower lobbies",build_skyline_blocks],["Joining the piers",build_spines],["Linking the tower groups",build_tower_links],["Raising the command precinct",build_keel],["Joining the spire",build_shoulders],["Sheathing the upper tower",build_mantle],["Cladding the sea walls",build_hull_strakes],["Laying the lower terrace",build_terrace],["Plating the piers",build_pier_fields],
		["Fitting sea intakes",build_pier_edges],["Cutting quay panels",build_quay_plates],
		["Joining the lower spires",build_central_webs],
		["Balancing window light",build_lightmap],["Finishing geometry",flush],["Mapping the decks",index_space]]

func build():
	# Headless tools and live loading must produce the same geometry in the same order.
	for job in stages():job[1].call()

func deck_index(p:Vector3)->String:
	if t_at_level(p) or tower_routes.extra(p-A_ROOT):return "gate_lift_up"
	if not terrace.is_empty() and p.y< -.6 and p.y>-8. and on_terrace(xx(p)):return "terrace"
	if p.y< -8.:return "drop_lower"
	if p.y<20.:return "main"
	var key="rise_top"
	var best=INF
	for lift in lift_cabs:
		if not lift.upper or lift.get("tower",false):continue
		var d=xx(lift.at-p).length_squared()
		if d<best:
			best=d
			key=lift.alt
	return key
func bake_lattices():
	var pages=[]
	var ground=GroundChart.new()
	ground.make(self,CELL_M,.476)
	pages.append(ground.pack())
	var zones=["drop_lower"]
	for lift in lift_cabs:
		if lift.upper and not lift.get("tower",false):zones.append(lift.alt)
	for key in zones:
		var p0=Vector2i(43,-88)
		var p1=Vector2i(126,92)
		var y=DEEP
		if key!="drop_lower":
			var c=Vector2i(xx(map_nodes[key].at)/CELL_M)
			p0=c-Vector2i(64,64)
			p1=c+Vector2i(64,64)
			y=CROWN
		var runs=PackedInt32Array()
		for z in range(p0.y,p1.y):
			var run_start=p0.x
			var blocked=false
			for x in range(p0.x,p1.x):
				var pos=Vector3(x*CELL_M,y,z*CELL_M)
				pos.y=terrain(pos)
				var inside=zone_of(pos)!=""
				var obstacle=not inside or collision(pos,.476)
				if obstacle==blocked:continue
				if obstacle:run_start=x
				else:runs.append_array(PackedInt32Array([run_start,z,x-run_start]))
				blocked=obstacle
			if blocked:runs.append_array(PackedInt32Array([run_start,z,p1.x-run_start]))
		pages.append({"key":key,"x":p0.x,"z":p0.y,"w":p1.x-p0.x,"d":p1.y-p0.y,"blocked":Array(runs)})
	var tmp=TRACKS+".tmp"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:
		push_error("Could not create navigation staging file")
		return
	f.store_string(JSON.stringify({"pitch":CELL_M,"count":obstacles.size(),"pages":pages,"tower":tower_routes.bake(self) if t_ready else {}}))
	var err=f.get_error()
	f.close()
	if err!=OK or DirAccess.rename_absolute(tmp,TRACKS)!=OK:
		push_error("Failed to publish navigation charts")
		return
	print("Navigation baked • ",pages.size()," charts")
func read_lattices():
	if not FileAccess.file_exists(TRACKS):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(TRACKS))
	if data==null or data.pitch!=CELL_M or int(data.count)!=obstacles.size():return
	tower_routes.read(data.get("tower",{}))
	for entry in data.pages:
		if entry.key=="main":
			var ground=GroundChart.new()
			if not ground.restore(entry,CELL_M):
				printerr("Main deck chart is missing or outdated")
				return
			lattices[entry.key]=ground
			continue
		var g=AStarGrid2D.new()
		g.region=Rect2i(int(entry.x),int(entry.z),int(entry.w),int(entry.d))
		g.cell_size=Vector2.ONE*CELL_M
		g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		g.update()
		var cuts=entry.blocked
		for j in range(0,cuts.size(),3):
			g.fill_solid_region(Rect2i(int(cuts[j]),int(cuts[j+1]),int(cuts[j+2]),1),true)
		lattices[entry.key]=g
	print("Navigation ready • ",lattices.size()," charts")
func open_cell(g,p:Vector2)->Vector2i:
	var at=Vector2i((p/CELL_M).round())
	var best=INF
	var out=at
	for r in 13:
		for dx in range(-r,r+1):
			for dz in range(-r,r+1):
				if maxi(absi(dx),absi(dz))!=r:continue
				var q=at+Vector2i(dx,dz)
				if not g.is_in_boundsv(q) or g.is_point_solid(q):continue
				var d=p.distance_squared_to(Vector2(q)*CELL_M)
				if d<best:
					best=d
					out=q
		if best<INF:return out
	return at
func access_point(dest:String)->Vector3:
	var m=map_nodes[dest]
	if m.get("atrium",false):return a_world(.0,A_DECK,10.691) if dest=="gate" else m.at
	if m.has("entry"):return m.entry-face(m.axis)*2.417
	if dest=="control":return Vector3(0.,0.,2.541)
	if dest=="core":
		return Vector3(-43.73,0.,3.149) if completed.has("core") and guide_goal.is_empty() else Vector3(-35.6,0.,0.)
	if dest=="plaza":return Vector3(3.351,.0,41.217)
	return m.at
func local_goal(dest:String,layer:String)->Vector3:
	route_shaft=""
	var endpoint=access_point(dest)
	var target_layer=deck_index(endpoint)
	if target_layer==layer:return endpoint
	# The terrace hangs off the main deck by its stairs, not by a lift.
	if layer=="terrace":return endpoint
	if target_layer=="terrace":
		if layer=="main":
			var top=stair_point(maxi(0,STAIR_IDS.find(dest)),-1.2)
			return Vector3(top.x,0.,top.y)
		target_layer="main"
	route_shaft=layer if layer!="main" else target_layer
	for lift in lift_cabs:
		if lift.alt==route_shaft:
			return lift.at+Y*(0. if layer=="main" else lift.levels[1])
	return endpoint
func unblocked_segment(a:Vector3,b:Vector2)->bool:
	var v=b-xx(a)
	var n=ceili(v.length()/.183)
	var d=Vector3(v.x,0.,v.y)/maxi(1,n)
	for j in n:
		a+=d
		a.y=terrain(a)
		if collision(a,.397) or zone_of(a)=="":return false
	return true
func navigation_point()->Vector3:
	var dest=goal()
	route_label=""
	var hop=terrace_hop(dest)
	if hop!=Vector3.INF:return hop
	if dest!="" and (t_at_level(feet) or tower_routes.extra(feet-A_ROOT)):
		var end_at=local_goal(dest,"gate_lift_up")
		if dest=="ops" and active_room=="ops" and guide_goal=="" and xx(feet-A_DIAL).length()<1.9:
			route_label="Use the dialing console"
			return A_DIAL
		var waypoint=tower_routes.target(self,end_at)
		route_label=tower_routes.hint
		return waypoint
	if dest=="" or lattices.is_empty():return super.navigation_point()
	if dest==active_room and guide_goal=="":
		route_cache=""
		return super.navigation_point()
	var layer=deck_index(feet)
	if not lattice_valid(layer):return super.navigation_point()
	var target=local_goal(dest,layer)
	var cache=dest+":"+layer
	if route_shaft!="":
		var cabin=lift_here(feet)
		if cabin!=null and cabin.alt==route_shaft:route_label="Use the lift"
	if cache==route_cache and target==route_end and route_foot.distance_squared_to(feet)<.128 and route_hop!=Vector3.INF and xx(route_hop-feet).length_squared()>.01:return route_hop
	var start=xx(feet)
	var best=INF
	if cache==route_cache and target==route_end:
		for j in range(maxi(0,route_first-5),mini(route_first+36,follow_path.size())):
			var dd=start.distance_squared_to(follow_path[j])
			if dd>best:continue
			best=dd
			route_first=j
	if best>2.47:
		var grid=lattices[layer]
		var p0=open_cell(grid,start)
		var p1=open_cell(grid,xx(target))
		route_end=target
		route_cache=cache
		route_count+=1
		# Detached viewpoints and lift transitions can be outside the chart.
		# Discard an old route before asking Godot to search another deck.
		follow_path.clear()
		if grid.is_in_boundsv(p0) and grid.is_in_boundsv(p1):
			follow_path=grid.get_point_path(p0,p1)
		else:
			route_hop=Vector3.INF
		route_first=0
	route_foot=feet
	if follow_path.is_empty():return super.navigation_point()
	var j=mini(follow_path.size()-1,route_first+22)
	while j>route_first+1:
		if unblocked_segment(feet,follow_path[j]):break
		j=route_first+(j-route_first)/2
	var q=follow_path[j]
	route_hop=Vector3(q.x,feet.y+1.54,q.y)
	return route_hop
## Walking chart of the lower terrace, made from the loaded collisions the first time it is wanted.
func terrace_chart()->AStarGrid2D:
	if lattices.has("terrace"):return lattices["terrace"]
	var lo=Vector2i((terrace_box.position/CELL_M).floor())
	var hi=Vector2i((terrace_box.end/CELL_M).ceil())
	var g=AStarGrid2D.new()
	g.region=Rect2i(lo,hi-lo)
	g.cell_size=Vector2.ONE*CELL_M
	g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	var level=terrace_floor()
	for z in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var v=Vector2(x,z)*CELL_M
			var p=Vector3(v.x,level,v.y)
			if not on_terrace(v) or stair_at(v)>=0 or zone_of(p)=="" or collision(p,.476):g.set_point_solid(Vector2i(x,z))
	lattices["terrace"]=g
	return g
## The next point to walk to when the terrace or a stair is part of the route; INF when it is not.
func terrace_hop(dest:String)->Vector3:
	if dest=="" or terrace.is_empty() or lattices.is_empty() or not map_nodes.has(dest):return Vector3.INF
	var v=xx(feet)
	var want=STAIR_IDS.find(dest)
	var below=feet.y< -.05 and feet.y>-8. and not is_nan(terrace_level(v))
	if not below:
		# From the deck the ordinary chart leads to the stair top; here we only take the last step down.
		if want<0 or feet.y< -.6 or feet.y>.6:return Vector3.INF
		var d=stair_coords(v,want)
		if d.x< -2.2 or d.x>.3 or absf(d.y)>1.3:return Vector3.INF
		return terrace_waypoint(stair_point(want,maxf(0.,d.x)+2.5))
	var j=want
	if j<0:
		var end=xx(access_point(dest))
		var best=INF
		for i in terrace.stairs.size():
			var cost=v.distance_to(stair_point(i,float(terrace.stairs[i].run)))+stair_point(i,0.).distance_to(end)
			if cost<best:
				best=cost
				j=i
		var on=stair_at(v)
		if on>=0:j=on
	var run=float(terrace.stairs[j].run)
	var at=stair_coords(v,j)
	var mouth=absf(at.y)<1.2 and at.x> -2. and at.x<run+1.6
	if stair_at(v)==j or mouth:
		if want<0:return terrace_waypoint(stair_point(j,at.x-2.5))
		return terrace_waypoint(stair_point(j,minf(run+2.5,at.x+2.5)))
	var g=terrace_chart()
	var from=open_cell(g,v)
	var to=open_cell(g,stair_point(j,run+1.2))
	var path=g.get_point_path(from,to) if g.is_in_boundsv(from) and g.is_in_boundsv(to) else PackedVector2Array()
	if path.is_empty():return Vector3.INF
	var k=mini(path.size()-1,22)
	while k>1 and not unblocked_segment(feet,path[k]):k/=2
	return terrace_waypoint(path[k])
func terrace_waypoint(q:Vector2)->Vector3:
	route_hop=Vector3(q.x,feet.y+1.54,q.y)
	route_cache=""
	return route_hop
func lattice_valid(layer:String)->bool:
	return (t_ready and layer=="gate_lift_up") or lattices.has(layer)
func route_audit()->int:
	var errors=0
	var count=0
	for loc in regions:
		var finish=access_point(loc.id)
		var key=deck_index(finish)
		if key=="gate_lift_up":
			if not tower_routes.check(self,finish,loc.id):
				printerr("FAIL • Missing tower guide to ",loc.id," near ",finish)
				errors+=1
			count+=1
			continue
		if key=="terrace":terrace_chart()
		if not lattices.has(key):
			printerr("FAIL • Missing chart ",key)
			return 1
		if key=="terrace":
			var tg=terrace_chart()
			if tg.get_point_path(open_cell(tg,stair_point(0,float(terrace.stairs[0].run)+2.5)),open_cell(tg,xx(finish))).is_empty():
				printerr("FAIL • Missing terrace guide to ",loc.id)
				errors+=1
			count+=1
			continue
		var src=xx(feet) if key=="main" else xx(map_nodes[key].at)
		var g=lattices[key]
		var q=open_cell(g,xx(finish))
		var begin=open_cell(g,src)
		var arr=g.get_point_path(begin,q) if g.is_in_boundsv(begin) and g.is_in_boundsv(q) else PackedVector2Array()
		if arr.is_empty() or zone_of(Vector3(q.x*CELL_M,finish.y,q.y*CELL_M))!=loc.id:
			printerr("FAIL • Missing guide to ",loc.id," near ",finish," / ",Vector2(q)*CELL_M)
			errors+=1
		count+=1
	print("Verified ",count-errors," / ",count," guided destinations")
	if "shell_entries" in self and lattices.has("main"):
		errors+=audit_shell_entries(get("shell_entries"))
	return errors
func audit_shell_entries(entries:Dictionary)->int:
	var g=lattices["main"]
	var home=open_cell(g,xx(access_point("plaza")))
	var failures=0
	for key in entries:
		var shell=entries[key]
		var a:Vector3=shell.outside
		var b:Vector3=shell.inside
		var p=open_cell(g,xx(a))
		var q=open_cell(g,xx(b))
		var clear=not collision(a) and not collision(b) and zone_of(a)!="" and zone_of(b)!=""
		var near=Vector2(p).distance_to(xx(a)/CELL_M)<1.5 and Vector2(q).distance_to(xx(b)/CELL_M)<1.5
		var linked=near and g.connected(home,p) and g.connected(p,q)
		var direct=clear and unblocked_segment(a,xx(b))
		if linked and direct and lobby_at(b)==key and lobby_at(a)=="":continue
		failures+=1
		printerr("FAIL • Lobby ",key," ",a," → ",b," • clear ",clear," • near ",near," • connected ",linked," • passage ",direct)
	print("Verified ",entries.size()-failures," / ",entries.size()," shell lobbies from the plaza")
	return failures
