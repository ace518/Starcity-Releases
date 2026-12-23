extends RefCounted
## Spire floors built on demand from data/spire_floors.json, in the north slot
## beside the through-car (same footprint as the existing lab and power decks).
## Room-local coordinates: origin on the spire axis at floor height, car at z=27.
## Furniture collision stays inside the room record, so the city obstacle list
## (and saved walk routes) never change.

# A floor may have its own file, scripts/spire_floors/<id>.gd. It replaces the
# shared furniture; shell, lift and signs stay. A file with no furnish(), or with
# BARE=true, gives a bare floor: no furniture, no console, no laptop.
#   CONSOLE=false  no console on a furnished floor (CONSOLE=true keeps it on a bare one)
# The use "empty" in spire_floors.json gives a floor with neither.
const FLOOR_DIR="res://scripts/spire_floors/"

static func floor_file(id:String)->GDScript:
	var path=FLOOR_DIR+id+".gd"
	if not ResourceLoader.exists(path):return null
	var own=load(path) as GDScript
	return own if own!=null and own.can_instantiate() else null

static func build(g,i:int)->Dictionary:
	var started=Time.get_ticks_usec()
	var d:Dictionary=g.spire[i-4]
	g.flush()
	var before=[g.obstacles.size(),g.sites.size(),g.lamps.size()]
	var prior_stage=g.stage
	var prior_pose=g.pose
	var room=Node3D.new()
	room.name="Spire "+str(d.id)
	g.add_child(room)
	room.position=g.T_GROUND+Vector3(0.,d.y,0.)
	g.stage=room
	g.pose=Transform3D.IDENTITY
	var own=floor_file(str(d.id))
	var says:Dictionary={} if own==null else own.get_script_constant_map()
	var bare=own!=null and (says.get("BARE",false) or not own.get_script_method_list().any(func(m):return m.name=="furnish"))
	shell(g,d,i,says.get("CONSOLE",not bare and str(d.use)!="empty"))
	if own==null:call_use(g,str(d.use),int(str(d.id).substr(2)))
	elif not bare:
		# Commit the shared shell as usual first. a_flush() would repack its pieces.
		g.flush()
		# Commit only this floor's own faces. Faces left pending by others stay pending.
		var pending=g.a_faces
		g.a_faces={}
		own.furnish(g,d,i)
		g.a_flush()
		g.a_faces=pending
	g.flush()
	var record={"sites":[],"node":room,"obstacles":g.obstacles.slice(before[0]),"ms":0.}
	g.obstacles.resize(before[0])
	record.sites=g.sites.slice(before[1])
	g.lamps.resize(before[2])
	g.stage=prior_stage
	g.pose=prior_pose
	record.ms=(Time.get_ticks_usec()-started)*.001
	return record

static func blocked(g,i:int,p:Vector3,rad:float)->bool:
	var q:Vector3=p-g.T_GROUND
	if absf(q.y-g.stop_height(i))>.3:return true
	if q.z<1.14+rad or q.z>29.3-rad:return true
	# the one real side door: S-01 (stop 4), east wall, local z 22..23.6
	var side_door:bool=i==4 and q.x>0. and q.z>22.+rad and q.z<23.6-rad and g.has_method("circ_side_door") and g.call("circ_side_door")
	# S-01 only: two openings in the west wall and the workroom behind them
	var west_open:bool=i==4 and q.x<0. and _s01_west_clear(q,rad)
	# S-02 only: the same two openings, with the ready room behind them
	var ready_open:bool=i==5 and q.x<0. and _s02_west_clear(q,rad)
	if q.z<24.4 and absf(q.x)>2.6-rad and not side_door and not west_open and not ready_open:return true
	if q.z>24.14 and q.z<25.17 and (g.t_lift.ride or g.t_lift.stopped!=i):return true
	if not g.spire_rooms.has(i):return q.z<24.8
	var v:Vector2=Vector2(p.x,p.z)
	for ob in g.spire_rooms[i].obstacles:
		var o:Vector2=v-ob[0]
		if ob[6]:
			if o.length_squared()<(ob[3]+rad)*(ob[3]+rad):return true
		else:
			var dx:float=maxf(0.,absf(o.dot(ob[1]))-ob[3])
			var dz:float=maxf(0.,absf(o.dot(ob[2]))-ob[4])
			if dx*dx+dz*dz<rad*rad:return true
	return false

## S-02 ready room and its two links. q is room-local (z = world z + 52).
## Outer limit x -12.4; the openings reach rad past both wall faces.

static func _s01_west_clear(q:Vector3,rad:float)->bool:
	if q.x>-2.6+rad:return false
	if q.x>=-3.8-rad:
		var in_o1:bool=q.z>=10.6+rad and q.z<=13.2-rad
		var in_o2:bool=q.z>=15.85+rad and q.z<=17.45-rad
		return in_o1 or in_o2
	return q.x>=-12.9+rad and q.z>=4.3+rad and q.z<=20.3-rad

static func shell(g,d:Dictionary,i:int,console:=true):
	var h:float=g.SERVICE_CEILING
	var use:String=str(d.use)
	var cool:bool=use in ["research","security"]
	var floor_mat:String="a_lower" if cool else "a_keys"
	var glow:String="a_soft" if cool else "a_amber"
	g.box(Vector3(0,-.14,12.75),Vector3(5.53,.28,23.99),floor_mat)
	g.box(Vector3(0,h+.1,12.75),Vector3(5.53,.2,24.),"a_column")
	for s in [-1.,1.]:
		# S-01 has a side door to the stair from the gate gallery.
		var door:bool=i==4 and s>0.
		# S-01 and S-02 are open to the west.
		var west:bool=(i==4 or i==5) and s<0.
		if door:
			g.box(Vector3(s*2.719,h*.5,11.375),Vector3(.19,h,21.25),"a_wall")
			g.box(Vector3(s*2.719,h*.5,24.175),Vector3(.19,h,1.15),"a_wall")
			g.box(Vector3(s*2.719,(h+3.2)*.5,22.8),Vector3(.19,h-3.2,1.6),"a_wall")
		elif west:
			for wall_run in [Vector2(.75,10.5),Vector2(13.3,15.75),Vector2(17.55,24.75)]:
				var wall_span:Vector2=wall_run
				g.box(Vector3(-2.719,h*.5,(wall_span.x+wall_span.y)*.5),Vector3(.19,h,wall_span.y-wall_span.x),"a_wall")
			for over_run in [Vector2(10.5,13.3),Vector2(15.75,17.55)]:
				var over_span:Vector2=over_run
				g.box(Vector3(-2.719,(h+3.)*.5,(over_span.x+over_span.y)*.5),Vector3(.19,h-3.,over_span.y-over_span.x),"a_wall")
		else:g.box(Vector3(s*2.719,h*.5,12.75),Vector3(.19,h,24.),"a_wall")
		for y in [.15,h-.26]:
			var runs:Array=[[.75,24.75]]
			if door and y<1.:
				runs=[[.75,22.],[23.6,24.75]]
			elif west and y<1.:
				runs=[[.75,10.44],[13.36,15.69],[17.61,24.75]]
			for run in runs:
				var mid:float=(run[0]+run[1])*.5
				var length:float=run[1]-run[0]
				g.box(Vector3(s*2.58,y,mid),Vector3(.18,.27,length),"a_portal")
				g.box(Vector3(s*2.477,y,mid),Vector3(.033,.047,length),"a_glint",0.,4)
		g.box(Vector3(s*.842,.008,12.77),Vector3(.046,.014,23.88),"a_trim",0.,4)
		for z in [1.4,6.9,12.4,17.9,23.85]:
			# This west pilaster stands in the north opening.
			if west and is_equal_approx(z,12.4):
				continue
			g.box(Vector3(s*2.53,h*.5,z),Vector3(.2,h,.34),"a_portal")
			g.box(Vector3(s*2.42,h*.5,z),Vector3(.03,h-.5,.06),"a_glint",0.,4)
		for z in [4.1,9.6,15.1,20.6]:
			g.box(Vector3(s*1.378,h-.123,z),Vector3(.39,.231,3.492),"a_portal",0.,4)
			g.box(Vector3(s*1.378,h-.251,z),Vector3(.173,.035,3.21),glow,0.,4)
		g.box(Vector3(s*1.83,2.15,.95),Vector3(1.83,4.3,.32),"a_wall")
	# Window wall at the far end.
	for q in [[.412,.824],[3.661,1.3]]:g.box(Vector3(0,q[0],.951),Vector3(1.9,q[1],.313),"a_wall")
	g.box(Vector3(0,1.937,.952),Vector3(1.85,2.242,.028),"a_clear",0.,0)
	for y in [.827,3.011]:g.box(Vector3(0,y,1.09),Vector3(2.,.127,.3),"a_column")
	for z in [7.,17.]:g.a_bounce(Vector3(0.,3.2,z),"c5edff" if cool else "ffce96",3.4,8.5,.36)
	g.a_sign(Vector3(0.,3.34,21.96),0.,g.stop_name(i),"Command spire",2.64)
	g.a_sign(Vector3(0.,3.34,14.89),PI,"Command lift",str(d.id),2.2)
	if i==4:
		_west_room(g,floor_mat)
		_west_furniture(g)
		_west_arch(g)
	if i==5:
		_s02_room(g,floor_mat)
	# Deck console beside the entrance, outside the centre aisle.
	if console:
		var cz:float=21.3 if i==4 else 22.5     # clear of the S-01 rack and side door
		g.box(Vector3(2.08,.43,cz),Vector3(.62,.86,.9),"a_column")
		g.barrier(Vector3(2.08,0.,cz),.62,.9)
		g.a_field_laptop(Vector3(2.02,.87,cz),-1.526,"Read "+use+" deck status","sensor",.69)
	# The same fixed lift entrance as the lab and power decks.
	g.push(Vector3(0.,-d.y,27.))
	g.t_car_hall(d.y,false)
	g.pop()

## S-02 ready room architecture. Uses only material:sh pairs the corridor shell
## already draws, so it joins those batches and adds no draw.

static func _west_room(g,floor_mat:String):
	var h:float=4.31
	g.box(Vector3(-8.35,-.14,12.3),Vector3(9.5,.28,16.4),floor_mat)
	g.box(Vector3(-8.35,h+.1,12.3),Vector3(9.5,.2,16.4),"a_column")
	g.box(Vector3(-13.,h*.5,12.3),Vector3(.2,h,16.4),"a_wall")
	for z in [4.2,20.4]:
		g.box(Vector3(-8.35,h*.5,z),Vector3(9.1,h,.2),"a_wall")
	for wall_run in [Vector2(4.1,10.6),Vector2(13.2,15.85),Vector2(17.45,20.5)]:
		var wall_span:Vector2=wall_run
		g.box(Vector3(-3.7,h*.5,(wall_span.x+wall_span.y)*.5),Vector3(.2,h,wall_span.y-wall_span.x),"a_wall")
	for opening_run in [Vector2(10.6,13.2),Vector2(15.85,17.45)]:
		var opening:Vector2=opening_run
		var mid:float=(opening.x+opening.y)*.5
		var width:float=opening.y-opening.x
		g.box(Vector3(-3.7,(h+2.8)*.5,mid),Vector3(.2,h-2.8,width),"a_wall")
		g.box(Vector3(-3.1825,-.14,mid),Vector3(.835,.28,width+.2),floor_mat)
		g.box(Vector3(-3.112,2.9,mid),Vector3(.976,.2,width+.2),"a_wall")
		for z in [opening.x-.05,opening.y+.05]:
			g.box(Vector3(-3.112,1.4,z),Vector3(.976,2.8,.1),"a_wall")
		_west_frame(g,-2.624,1.,opening)
		_west_frame(g,-3.8,-1.,opening)
	g.box(Vector3(-12.81,.15,12.3),Vector3(.18,.27,16.),"a_portal")
	for z in [4.39,20.21]:
		g.box(Vector3(-8.35,.15,z),Vector3(8.74,.27,.18),"a_portal")
	for skirt_run in [Vector2(4.48,10.44),Vector2(13.36,15.69),Vector2(17.61,20.12)]:
		var skirt:Vector2=skirt_run
		g.box(Vector3(-3.89,.15,(skirt.x+skirt.y)*.5),Vector3(.18,.27,skirt.y-skirt.x),"a_portal")
	g.box(Vector3(-12.81,h-.26,12.3),Vector3(.18,.27,16.),"a_portal")
	g.box(Vector3(-3.89,h-.26,12.3),Vector3(.18,.27,15.64),"a_portal")
	for z in [4.39,20.21]:
		g.box(Vector3(-8.35,h-.26,z),Vector3(8.74,.27,.18),"a_portal")
	for x in [-12.707,-3.993]:
		g.box(Vector3(x,h-.26,12.3),Vector3(.033,.047,15.58),"a_glint",0.,4)
	for z in [4.493,20.107]:
		g.box(Vector3(-8.35,h-.26,z),Vector3(8.68,.047,.033),"a_glint",0.,4)
	for z in [10.,16.]:
		g.box(Vector3(-12.8,h*.5,z),Vector3(.2,h,.34),"a_portal")
		g.box(Vector3(-12.69,h*.5,z),Vector3(.03,h-.5,.06),"a_glint",0.,4)

static func _west_frame(g,face:float,side:float,opening:Vector2):
	var mid:float=(opening.x+opening.y)*.5
	var width:float=opening.y-opening.x
	# Two stepped layers give the portal its bevelled look.
	for layer in [[.02,.04,.16,"a_portal"],[.055,.03,.07,"a_trim"]]:
		var x:float=face+side*layer[0]
		var depth:float=layer[1]
		var border:float=layer[2]
		var mat:String=layer[3]
		for z in [opening.x-border*.5,opening.y+border*.5]:
			g.box(Vector3(x,1.4,z),Vector3(depth,2.8,border),mat,0.,4)
		g.box(Vector3(x,2.8+border*.5,mid),Vector3(depth,border,width+border*2.),mat,0.,4)

static func _west_furniture(g) -> void:
	var bench_turn: float = PI * 0.5
	var bench_zs: Array[float] = [7.5, 12.5]
	for bench_z: float in bench_zs:
		var bench_pos: Vector3 = Vector3(-12.2, 0.0, bench_z)
		g.lab_bench(bench_pos, bench_turn, 2)

	var work_pos: Vector3 = Vector3(-7.4, 0.0, 7.2)
	g.table(work_pos, 4.2, 1.4, 0.0, 0.872, "a_table")

	var work_stool_xs: Array[float] = [-8.5, -6.3]
	for stool_x: float in work_stool_xs:
		g.stool(Vector3(stool_x, 0.0, 5.7), PI, true)
		g.stool(Vector3(stool_x, 0.0, 8.7), 0.0, true)

	var small_pos: Vector3 = Vector3(-9.5, 0.0, 17.6)
	g.table(small_pos, 2.0, 1.0, 0.0, 0.872, "a_table")

	g.stool(Vector3(-9.5, 0.0, 16.3), PI, true)
	g.stool(Vector3(-9.5, 0.0, 18.9), 0.0, true)
	g.stool(Vector3(-7.7, 0.0, 17.6), PI * 0.5, true)

	var locker_zs: Array[float] = [18.1, 18.83, 19.56]
	for locker_z: float in locker_zs:
		locker(g, Vector3(-12.56, 0.0, locker_z), -1.0, false)

	_west_apparatus(g, Vector3(-11.0, 0.0, 4.56), Vector3(0.0, 0.0, 1.0), 1.6, "a_amber")
	_west_apparatus(g, Vector3(-4.9, 0.0, 4.56), Vector3(0.0, 0.0, 1.0), 1.2, "a_teal")
	_west_apparatus(g, Vector3(-4.06, 0.0, 7.5), Vector3(-1.0, 0.0, 0.0), 2.2, "a_amber")
	_west_apparatus(g, Vector3(-4.06, 0.0, 19.0), Vector3(-1.0, 0.0, 0.0), 1.6, "a_teal")
	_west_apparatus(g, Vector3(-6.5, 0.0, 20.04), Vector3(0.0, 0.0, -1.0), 2.4, "a_amber")

	var light_zs: Array[float] = [7.5, 12.3, 17.1]
	for light_z: float in light_zs:
		g.box(Vector3(-8.35, 4.155, light_z), Vector3(0.55, 0.31, 3.0), "a_portal", 0.0, 4)
		g.box(Vector3(-8.35, 3.985, light_z), Vector3(0.25, 0.03, 2.76), "a_amber", 0.0, 4)
		g.a_bounce(Vector3(-8.35, 3.2, light_z), "ffce96", 3.4, 8.5, 0.36)

static func _west_apparatus(g, pos: Vector3, front: Vector3, width: float, accent: String) -> void:
	var along: Vector3 = Vector3(absf(front.z), 0.0, absf(front.x))
	var deep: Vector3 = front.abs()
	var body_size: Vector3 = along * width + Vector3(0.0, 2.1, 0.0) + deep * 0.5
	g.box(pos + Vector3(0.0, 1.05, 0.0), body_size, "a_column")

	var face_size: Vector3 = along * (width - 0.16) + Vector3(0.0, 1.45, 0.0) + deep * 0.012
	g.box(pos + front * 0.256 + Vector3(0.0, 1.18, 0.0), face_size, "a_recess", 0.0, 4)

	var rail_size: Vector3 = along * width + Vector3(0.0, 0.12, 0.0) + deep * 0.06
	g.box(pos + front * 0.28 + Vector3(0.0, 0.39, 0.0), rail_size, "a_portal")
	g.box(pos + front * 0.28 + Vector3(0.0, 1.97, 0.0), rail_size, "a_portal")

	var cheek_size: Vector3 = along * 0.08 + Vector3(0.0, 1.46, 0.0) + deep * 0.06
	var cheek_offset: Vector3 = along * (width * 0.5 - 0.04)
	g.box(pos + front * 0.28 - cheek_offset + Vector3(0.0, 1.18, 0.0), cheek_size, "a_portal")
	g.box(pos + front * 0.28 + cheek_offset + Vector3(0.0, 1.18, 0.0), cheek_size, "a_portal")

	var gauge_size: Vector3 = along * (width * 0.55) + Vector3(0.0, 0.05, 0.0) + deep * 0.012
	g.box(pos + front * 0.268 + Vector3(0.0, 1.58, 0.0), gauge_size, accent, 0.0, 4)
	var vent_size: Vector3 = along * (width * 0.65) + Vector3(0.0, 0.16, 0.0) + deep * 0.02
	g.box(pos + front * 0.272 + Vector3(0.0, 0.8, 0.0), vent_size, "a_trim", 0.0, 4)

	var duct_size: Vector3 = Vector3(0.16, 2.21, 0.16)
	g.box(pos + Vector3(0.0, 3.205, 0.0), duct_size, "a_portal", 0.0, 4)

	var foot_pos: Vector3 = pos + front * 0.03
	var foot_size: Vector3 = along * width + deep * 0.56
	g.barrier(foot_pos, foot_size.x, foot_size.z)

static func call_use(g,use:String,n:int):
	# Bays along both walls, a clear centre aisle. The floor number shifts the mix.
	for k in 4:
		for s in [-1.,1.]:
			var z=4.1+k*5.2
			var p=Vector3(s*1.85,0.,z)
			var v=(int(n/6)+k+(1 if s>0. else 0))%3
			var turn=-s*PI*.5
			match use:
				"empty":pass
				"research":
					if v==2:
						for j in 3:g.a_comms_rack(Vector3(s*2.12,0.,z-.75+j*.74),turn,j)
					else:g.lab_bench(p,turn,v)
				"engineering":
					if v==0:g.lab_bench(p,turn,2)
					else:
						for j in 3:g.a_comms_rack(Vector3(s*2.12,0.,z-.75+j*.74),turn,(j+v)%3)
				"security":
					if v==0:desk(g,p,s,"a_table")
					else:
						for j in 4:locker(g,Vector3(s*2.2,0.,z-1.1+j*.73),s,v==1)
				"briefing":
					if v==2:board(g,s,z)
					else:
						desk(g,p,s,"a_table")
						for j in [-1,1]:g.stool(Vector3(s*1.12,0.,z+j*.8),turn,true)
				"maintenance":
					if v==1:g.lab_bench(p,turn,1)
					else:
						for j in 3:g.crate(Vector3(s*1.95,0.,z-1.+j),.1*j*s,.78,"cargo")
				_:
					desk(g,p,s,"wood")
					g.stool(Vector3(s*1.1,0.,z),turn,true)
					if v!=0:g.bookstack(Vector3(s*1.9,.88,z+.7),3+v,.2*s)

static func desk(g,p:Vector3,s:float,mat:String):
	g.table(p,2.8,.9,-s*PI*.5,.872,mat)
	g.box(p+Vector3(s*.2,1.19,0.),Vector3(.04,.42,.82),"a_column")
	g.box(p+Vector3(s*.176,1.19,0.),Vector3(.012,.36,.76),"a_teal",0.,4)

static func locker(g,p:Vector3,s:float,lit:bool):
	g.box(p+Vector3(0,1.15,0),Vector3(.62,2.3,.68),"a_column")
	g.box(p+Vector3(-s*.318,1.15,0),Vector3(.02,2.14,.6),"a_recess",0.,4)
	g.box(p+Vector3(-s*.333,1.72,0),Vector3(.012,.04,.34),"a_amber" if lit else "a_teal",0.,4)
	g.barrier(p,.66,.72)

static func board(g,s:float,z:float):
	g.box(Vector3(s*2.55,2.05,z),Vector3(.09,1.7,3.4),"a_column")
	g.box(Vector3(s*2.49,2.05,z),Vector3(.02,1.52,3.18),"a_recess",0.,4)
	for j in 5:g.box(Vector3(s*2.47,1.5+j*.27,z-.5+.2*(j%3)),Vector3(.012,.035,1.6),"a_teal",0.,4)

static func _west_arch(g) -> void:
	# Ceiling: six stepped coffers flanking the existing light fixtures.
	var coffer_xs: Array[float] = [-11.45, -5.3]
	var coffer_zs: Array[float] = [7.5, 12.3, 17.1]
	for i: int in coffer_xs.size():
		var turn: float = 1.0 if i == 0 else -1.0
		for coffer_z: float in coffer_zs:
			_west_coffer(g, Vector3(coffer_xs[i], 0.0, coffer_z), turn)

	# Paired overhead rails, clear of fixtures and apparatus ducts.
	var pair_xs: Array[float] = [-10.0, -6.85]
	var tie_zs: Array[float] = [5.25, 9.9, 14.7, 19.35]
	for pair_x: float in pair_xs:
		for side: float in [-1.0, 1.0]:
			g.box(Vector3(pair_x + side * 0.15, 4.145, 12.3), Vector3(0.09, 0.11, 14.9), "a_portal", 0.0, 4)
		for tie_z: float in tie_zs:
			g.box(Vector3(pair_x, 4.255, tie_z), Vector3(0.48, 0.11, 0.18), "a_trim", 0.0, 4)

	# Layered instrument bays above the two west benches.
	var bay_zs: Array[float] = [7.5, 12.5]
	for bay_z: float in bay_zs:
		_west_bay(g, bay_z)

	# Floor: fine panel joints.
	var joint_zs: Array[float] = [6.4, 8.8, 14.5, 19.0]
	for joint_z: float in joint_zs:
		g.box(Vector3(-8.35, 0.001, joint_z), Vector3(9.0, 0.004, 0.018), "a_recess", 0.0, 4)
	var joint_xs: Array[float] = [-9.25, -6.55]
	for joint_x: float in joint_xs:
		g.box(Vector3(joint_x, 0.0015, 12.3), Vector3(0.018, 0.004, 15.8), "a_recess", 0.0, 4)

	# Industrial perimeter inlay.
	for edge_x: float in [-11.2, -4.75]:
		g.box(Vector3(edge_x, 0.003, 12.4), Vector3(0.09, 0.006, 14.19), "a_portal", 0.0, 4)
	for edge_z: float in [5.35, 19.45]:
		g.box(Vector3(-7.975, 0.003, edge_z), Vector3(6.54, 0.006, 0.09), "a_portal", 0.0, 4)

	# Guide lines aligned to both door jambs, with threshold bars.
	var jamb_zs: Array[float] = [10.6, 13.2, 15.85, 17.45]
	for jamb_z: float in jamb_zs:
		g.box(Vector3(-7.5, 0.0045, jamb_z), Vector3(7.4, 0.007, 0.035), "a_trim", 0.0, 4)
	for door in [Vector2(11.9, 2.6), Vector2(16.65, 1.6)]:
		var opening: Vector2 = door
		g.box(Vector3(-4.2, 0.005, opening.x), Vector3(0.18, 0.008, opening.y), "a_portal", 0.0, 4)

static func _west_coffer(g, centre: Vector3, turn: float) -> void:
	var x: float = centre.x
	var z: float = centre.z
	g.box(Vector3(x, 4.303, z), Vector3(1.72, 0.012, 3.22), "a_recess", 0.0, 4)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(x + side * 0.98, 4.27, z), Vector3(0.12, 0.08, 3.0), "a_portal", 0.0, 4)
		g.box(Vector3(x, 4.27, z + side * 1.74), Vector3(1.44, 0.08, 0.12), "a_portal", 0.0, 4)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(x + side * 0.8, 4.255, z + side * turn * 1.56), Vector3(0.24, 0.07, 0.24), "a_trim", 0.0, 4)

static func _west_bay(g, z: float) -> void:
	# Shared stepped frame: 5 boxes. Each variant adds 14.
	g.box(Vector3(-12.895, 2.74, z), Vector3(0.03, 1.76, 3.3), "a_recess", 0.0, 4)
	g.box(Vector3(-12.72, 3.62, z), Vector3(0.38, 0.12, 3.54), "a_portal", 0.0, 4)
	g.box(Vector3(-12.75, 1.92, z), Vector3(0.3, 0.12, 3.54), "a_portal", 0.0, 4)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(-12.76, 2.77, z + side * 1.71), Vector3(0.26, 1.58, 0.12), "a_column", 0.0, 4)

	# Fan at the -40.1 bay (or local 7.5); other bays alternate by z, with 12.5 as cassettes.
	if absf(z + 40.1) < 2.5 or is_equal_approx(z, 7.5):
		_west_fan(g, z)
	elif is_equal_approx(z, 12.5) or posmod(floori(z / 5.0), 2) == 0:
		_west_cassettes(g, z)
	else:
		_west_housing(g, z)

static func _west_fan(g, z: float) -> void:
	var tops: Array[float] = [2.68, 3.02, 3.3, 3.4, 3.18, 2.84]
	for i: int in tops.size():
		var blade_z: float = z - 1.25 + float(i) * 0.5
		var front: float = -12.74 + float(i) * 0.025
		var top: float = tops[i]
		g.box(Vector3(front - 0.06, (2.3 + top) * 0.5, blade_z), Vector3(0.12, top - 2.3, 0.34), "a_column", 0.0, 4)
		g.box(Vector3(front - 0.04, top + 0.03, blade_z), Vector3(0.18, 0.06, 0.42), "a_trim", 0.0, 4)
	g.box(Vector3(-12.73, 2.2, z), Vector3(0.3, 0.24, 0.55), "a_portal", 0.0, 4)
	g.box(Vector3(-12.63, 2.07, z), Vector3(0.1, 0.06, 2.9), "a_trim", 0.0, 4)

static func _west_cassettes(g, z: float) -> void:
	for shelf_y: float in [2.15, 2.88]:
		g.box(Vector3(-12.74, shelf_y, z), Vector3(0.28, 0.07, 3.3), "a_portal", 0.0, 4)
	var offsets: Array[float] = [-1.22, -0.5, 0.38, 1.18]
	var widths: Array[float] = [0.56, 0.64, 0.82, 0.54]
	var heights: Array[float] = [0.52, 0.43, 0.48, 0.55]
	for i: int in offsets.size():
		var lower_h: float = heights[i]
		var upper_h: float = heights[3 - i]
		var reach: float = 0.09 if i == 2 else 0.0
		g.box(Vector3(-12.78 + reach, 2.185 + lower_h * 0.5, z + offsets[i]), Vector3(0.16, lower_h, widths[i]), "a_column", 0.0, 4)
		g.box(Vector3(-12.8, 2.915 + upper_h * 0.5, z - offsets[i]), Vector3(0.14, upper_h, widths[i]), "a_column", 0.0, 4)
		g.box(Vector3(-12.68 + reach, 2.34, z + offsets[i]), Vector3(0.05, 0.055, widths[i] * 0.55), "a_trim", 0.0, 4)

static func _west_housing(g, z: float) -> void:
	var core_z: float = z + 0.58
	g.box(Vector3(-12.83, 2.74, core_z), Vector3(0.1, 1.3, 1.85), "a_portal", 0.0, 4)
	g.box(Vector3(-12.74, 2.74, core_z), Vector3(0.1, 1.02, 1.45), "a_column", 0.0, 4)
	g.box(Vector3(-12.65, 2.74, core_z), Vector3(0.1, 0.64, 0.98), "a_portal", 0.0, 4)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(-12.575, 2.74, core_z + side * 0.54), Vector3(0.05, 0.76, 0.07), "a_trim", 0.0, 4)
	g.box(Vector3(-12.82, 2.72, z - 1.38), Vector3(0.08, 1.35, 0.08), "a_trim", 0.0, 4)
	for i: int in 7:
		var length: float = 0.76 if i % 3 == 0 else 0.46
		g.box(Vector3(-12.78, 2.2 + float(i) * 0.17, z - 1.34 + length * 0.5), Vector3(0.1, 0.045, length), "a_column", 0.0, 4)
	g.box(Vector3(-12.69, 2.88, z - 0.72), Vector3(0.08, 0.055, 0.66), "a_amber", 0.0, 4)

static func _s02_west_clear(q:Vector3,rad:float)->bool:
	if q.x>-2.6+rad:return false
	if q.x>=-3.8-rad:
		var in_o1:bool=q.z>=10.6+rad and q.z<=13.2-rad
		var in_o2:bool=q.z>=15.85+rad and q.z<=17.45-rad
		return in_o1 or in_o2
	return q.x>=-12.4+rad and q.z>=4.3+rad and q.z<=20.3-rad

static func _s02_room(g,floor_mat:String)->void:
	var h:float=4.31
	# Envelope: clear x -12.4..-3.8, z 4.3..20.3.
	g.box(Vector3(-8.1,-.14,12.3),Vector3(9.,.28,16.4),floor_mat)
	g.box(Vector3(-8.1,h+.1,12.3),Vector3(9.,.2,16.4),"a_column")
	g.box(Vector3(-12.5,h*.5,12.3),Vector3(.2,h,16.4),"a_wall")
	for z: float in [4.2,20.4]:
		g.box(Vector3(-8.1,h*.5,z),Vector3(8.6,h,.2),"a_wall")
	for wall_span: Vector2 in [Vector2(4.1,10.6),Vector2(13.2,15.85),Vector2(17.45,20.5)]:
		g.box(Vector3(-3.7,h*.5,(wall_span.x+wall_span.y)*.5),Vector3(.2,h,wall_span.y-wall_span.x),"a_wall")
	# Openings: head, link floor, link ceiling, jambs, threshold plate, two frames.
	for opening: Vector2 in [Vector2(10.6,13.2),Vector2(15.85,17.45)]:
		var mid:float=(opening.x+opening.y)*.5
		var width:float=opening.y-opening.x
		g.box(Vector3(-3.7,(h+2.8)*.5,mid),Vector3(.2,h-2.8,width),"a_wall")
		g.box(Vector3(-3.1825,-.14,mid),Vector3(.835,.28,width+.2),floor_mat)
		g.box(Vector3(-3.112,2.9,mid),Vector3(.976,.2,width+.2),"a_wall")
		for z: float in [opening.x-.05,opening.y+.05]:
			g.box(Vector3(-3.112,1.4,z),Vector3(.976,2.8,.1),"a_wall")
		g.box(Vector3(-3.7,-.004,mid),Vector3(.2,.02,width),"a_portal",0.,4)
		_west_frame(g,-2.624,1.,opening)
		_west_frame(g,-3.8,-1.,opening)
	# Skirts. The outer one stops at the locker wall.
	for run: Vector2 in [Vector2(4.29,6.25),Vector2(18.35,20.31)]:
		g.box(Vector3(-12.315,.13,(run.x+run.y)*.5),Vector3(.19,.28,run.y-run.x),"a_portal")
	for z: float in [4.385,20.215]:
		g.box(Vector3(-8.1,.13,z),Vector3(8.24,.28,.19),"a_portal")
	for run: Vector2 in [Vector2(4.29,10.44),Vector2(13.36,15.69),Vector2(17.61,20.31)]:
		g.box(Vector3(-3.885,.13,(run.x+run.y)*.5),Vector3(.19,.28,run.y-run.x),"a_portal")
	# Cornice and its copper-pale line.
	for x: float in [-12.315,-3.885]:
		g.box(Vector3(x,h-.26,12.3),Vector3(.19,.27,16.02),"a_portal")
	for z: float in [4.385,20.215]:
		g.box(Vector3(-8.1,h-.26,z),Vector3(8.24,.27,.19),"a_portal")
	for x: float in [-12.207,-3.993]:
		g.box(Vector3(x,h-.26,12.3),Vector3(.033,.047,15.62),"a_glint",0.,4)
	for z: float in [4.493,20.107]:
		g.box(Vector3(-8.1,h-.26,z),Vector3(8.18,.047,.033),"a_glint",0.,4)
	# Cross beams, sunk into the ceiling.
	for z: float in [5.7,10.6,15.2,19.1]:
		g.box(Vector3(-8.1,4.26,z),Vector3(8.64,.14,.22),"a_portal",0.,4)
	# Piers on the end and inner walls.
	for x: float in [-11.,-4.8]:
		_s02_pier(g,Vector3(x,0.,4.37),Vector3(.34,0.,.16),Vector3(0.,0.,.085))
		_s02_pier(g,Vector3(x,0.,20.23),Vector3(.34,0.,.16),Vector3(0.,0.,-.085))
	for z: float in [7.4,19.]:
		_s02_pier(g,Vector3(-3.87,0.,z),Vector3(.16,0.,.34),Vector3(-.085,0.,0.))
	# Deep canopy over the locker wall.
	g.box(Vector3(-11.97,3.325,12.3),Vector3(.9,.25,12.2),"a_portal")
	g.box(Vector3(-11.52,3.27,12.3),Vector3(.02,.04,12.1),"a_trim",0.,4)
	# Hung frame over the briefing table: two rails, two ties, four rods.
	for x: float in [-8.25,-7.15]:
		g.box(Vector3(x,3.41,7.7),Vector3(.12,.12,2.12),"a_portal",0.,4)
		for z: float in [6.9,8.5]:
			g.box(Vector3(x,3.895,z),Vector3(.05,.87,.05),"a_trim",0.,4)
	for z: float in [6.7,8.7]:
		g.box(Vector3(-7.7,3.41,z),Vector3(.98,.12,.12),"a_portal",0.,4)
	# Floor: briefing mat and two guide lines from the north opening.
	g.box(Vector3(-7.7,-.007,7.9),Vector3(3.2,.026,3.6),"a_portal",0.,4)
	for z: float in [10.6,13.2]:
		g.box(Vector3(-6.74,.001,z),Vector3(5.5,.016,.035),"a_trim",0.,4)

## One wall pier with its collision and a pale line on the room face.

static func _s02_pier(g,foot:Vector3,size:Vector3,out:Vector3)->void:
	g.box(foot+Vector3(0.,2.155,0.),Vector3(size.x,4.33,size.z),"a_portal")
	g.barrier(foot,size.x,size.z)
	var line:Vector3=Vector3(.06,3.81,.03) if size.x>size.z else Vector3(.03,3.81,.06)
	g.box(foot+out+Vector3(0.,2.155,0.),line,"a_glint",0.,4)
