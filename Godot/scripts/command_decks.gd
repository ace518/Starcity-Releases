extends "res://scripts/tower.gd"
## The lab and the main power room are separate from
## the base power crystals. Both use the existing north opening of the through-car.
## Work bays, heights, lift access and exact switch functions are inferred.
var switch_bank:Node3D
const SERVICE_CEILING=4.31
const SpireRooms=preload("res://scripts/spire_rooms.gd")
var spire_rooms={}

func service_stop(p:Vector3)->int:
	if p.y<12. or p.y>=T_H-.001:return -1
	var local:Vector3=p-T_GROUND
	if in_crossing(local):return 2 if local.y>=(COMMAND_HEIGHTS[2]+COMMAND_HEIGHTS[3])*.5 else 3
	# S-01 west workroom and its two links, local z = world z + 52. Stop 4 only.
	if local.x>=-13.1 and local.x<=-2.79 and local.z>=4.1 and local.z<=20.5 and not spire.is_empty():
		var s01_y:float=spire[0].y
		if absf(local.y-s01_y)<2.4:return 4
	# S-02 west ready room and its two links. Stop 5 only.
	if local.x>=-12.6 and local.x<=-2.79 and local.z>=4.1 and local.z<=20.5 and spire.size()>1:
		var s02_y:float=spire[1].y
		if absf(local.y-s02_y)<2.4:return 5
	if absf(local.x)>2.79 or local.z<.74 or local.z>29.32:return -1
	for i in [2,3]:
		if absf(local.y-COMMAND_HEIGHTS[i])<2.4:return i
	for k in spire.size():
		if absf(local.y-spire[k].y)<2.4:return 4+k
	return -1

# Spire floors exist only while the car is there or on its way.

func terrain(p:Vector3)->float:
	var local=p-T_GROUND
	if in_crossing(local):return crossing_height(local)
	var i=service_stop(p)
	if i>=0:return stop_height(i)
	return super.terrain(p)

func zone_of(p:Vector3)->String:
	if service_stop(p)>=0:return "gate_lift"
	return super.zone_of(p)

func shell_gate():
	super.shell_gate()
	for i in [2,3]:
		start("Command deck - "+COMMAND_STOPS[i],T_GROUND+Y*COMMAND_HEIGHTS[i])
		var first=sites.size()
		service_gallery(i)
		if i==2:command_lab()
		else:command_switches()
		for j in range(first,sites.size()):sites[j]["command_stop"]=i
		a_flush()
	build_crossing()

func service_gallery(index:int):
	var h=SERVICE_CEILING
	var lab=index==2
	box(Vector3(0,-.14,12.75),Vector3(5.53,.28,23.99),"a_lower" if lab else "a_keys")
	box(Vector3(0,h+.1,12.75),Vector3(5.53,.2,24.),"a_column")
	# Flush bronze seams lead from the car to a chamfered bulkhead.
	for s in A_BANDS:
		var walls=[[.75,24.75]] if s<0. else [[.75,16.23],[18.78,24.75]]
		for wall in walls:
			var mid=(wall[0]+wall[1])*.5
			var span=wall[1]-wall[0]
			box(Vector3(s*2.719,h*.5,mid),Vector3(.19,h,span),"a_wall")
			barrier(Vector3(s*2.72,0,mid),.28,span)
			for y in [.15,h-.26]:
				box(Vector3(s*2.58,y,mid),Vector3(.18,.27,span),"a_portal")
				box(Vector3(s*2.477,y,mid),Vector3(.033,.047,span),"a_glint",0.,4)
		box(Vector3(s*2.37,1.98,24.65),Vector3(.72,3.97,.19),"a_column")
		barrier(Vector3(s*2.37,0,24.65),.72,.28)

		for x in [.842,1.008,2.217]:
			box(Vector3(s*x,.008,12.77),Vector3(.046,.014,23.88),"a_trim" if x<1. else "a_line",0.,4)
		for z in [1.4,5.89,10.38,14.87,19.36,23.85]:
			push(Vector3(2.49*s,0,z),-s*PI*.5)
			box(Y*h*.5,Vector3(.397,h,.244),"a_portal")
			box(Y*h*.5+Z*.138,Vector3(.198,h-.06,.063),"a_recess",0.,4)
			for k in A_BANDS:box(Vector3(k*.14,h*.5,.145),Vector3(.029,h,.061),"a_glint",0.,4)
			a_leds(Vector3(0,2.096,.178),21,.17,Vector3(.121,.078,.021),"a_light",Y)
			stick(Vector3(0,h-.98,.151),Vector3(0,h-.11,1.109),.186,.165,"a_ring",4)
			pop()
		for z in [3.7,8.17,12.695,17.11,21.85]:
			box(Vector3(s*1.378,h-.123,z),Vector3(.39,.231,3.492),"a_portal",0.,4)
			box(Vector3(s*1.378,h-.251,z),Vector3(.173,.035,3.21),"a_soft" if lab else "a_amber",0.,4)
		for z in [15.14,21.71]:
			box(Vector3(s*1.955,1.55,z),Vector3(1.437,3.13,.43),"a_wall")
			barrier(Vector3(s*1.955,0,z),1.47,.47)
			box(Vector3(s*1.221,1.446,z),Vector3(.168,2.91,.49),"a_column")
			for side in A_BANDS:
				box(Vector3(s*1.239,1.442,z+side*.263),Vector3(.038,2.581,.024),"a_amber",0.,2)
				stick(Vector3(s*1.205,2.456,z+.242*side),Vector3(s*.686,2.981,z+.242*side),.109,.11,"a_glint")
	for z in [15.14,21.71,24.61]:
		box(Vector3(0,3.649,z),Vector3(5.39,1.35,.426),"a_portal")
		box(Vector3(0,2.947,z),Vector3(2.395,.098,.457),"a_glint",0.,4)
		box(Vector3(0,2.873,z),Vector3(1.376,.047,.22),"a_amber",0.,4)
	for z in [3.25,8.79,13.23,18.05,23.313]:
		a_bounce(Vector3(0.,3.197,z),"c5edff" if lab and z<15. else "ffce96",3.98,6.71,.36)
	a_sign(Vector3(0.,3.34,21.96),0.,COMMAND_STOPS[index],"Command tower / Research" if lab else "Command tower / Distribution",2.64)
	a_sign(Vector3(0.,3.34,14.89),PI,"Command lift","Gate room / Concourse",2.64)
	barrier(Vector3(0,0,.97),5.523,.289)

func command_lab():
	# Work surfaces flank a clear line to the tower window.
	for s in A_BANDS:
		box(Vector3(s*1.961,2.15,.95),Vector3(1.57,4.3,.32),"a_wall")
		box(Vector3(s*1.181,1.892,1.059),Vector3(.136,2.56,.457),"a_glint")
	for q in [[.412,.824],[3.661,1.3]]:
		box(Vector3(0,q[0],.951),Vector3(2.36,q[1],.313),"a_wall")
	box(Vector3(0,1.937,.952),Vector3(2.197,2.242,.028),"a_clear",0.,0)
	for y in [.827,3.011]:box(Vector3(0,y,1.09),Vector3(2.435,.127,.514),"a_column")
	a_bounce(Vector3(0.,2.45,1.87),"bce9ff",3.42,5.78,.69,true)
	lab_bench(Vector3(-1.948,0.,7.891),PI*.5,2)
	table(Vector3(1.898,0,5.115),5.317,1.256,-PI*.5,.878,"a_table")
	a_field_laptop(Vector3(1.665,.88,5.238),-1.526,"Read laboratory telemetry","sensor",.69)
	mug(Vector3(1.572,.883,6.141),"a_porcelain")
	bookstack(Vector3(1.864,.882,3.421),4,-.16)
	lamp_stand(Vector3(2.161,.884,4.433),false)
	for j in 3:
		a_comms_rack(Vector3(-2.125,0.,2.746+j*.732),PI*.5,j)
		a_comms_rack(Vector3(2.135,0.,11.505+j*.739),-PI*.5,2-j)
	for j in 4:
		var x=1.57+j*.201
		disk(Vector3(x,.933,6.864),.093,.094,"a_ring",8)
		taper(Vector3(x,1.105,6.864),.061,.014,.262,"a_teal" if j%2 else "a_azul",6)
	a_field_case(Vector3(-1.661,0,12.657),.287,"cargo",2)
	foliage(Vector3(-1.943,0.,17.553),.425)
	a_papers(Vector3(1.724,.881,2.976),-.18,3)

func command_switches():
	box(Vector3(0,2.154,.955),Vector3(5.54,4.31,.377),"a_wall")
	box(Vector3(0,1.954,1.138),Vector3(3.447,3.562,.219),"a_portal")
	box(Vector3(0,1.735,1.251),Vector3(2.894,2.863,.096),"a_recess")
	for j in 5:
		var x=(j-2)*.543
		box(Vector3(x,1.526,1.328),Vector3(.48,2.251,.141),"a_column")
		box(Vector3(x,1.508,1.418),Vector3(.331,1.41,.085),"a_recess")
		a_leds(Vector3(x,2.428,1.424),4,.076,Vector3(.259,.048,.04),"a_amber")
		box(Vector3(x,.599,1.417),Vector3(.354,.09,.045),"a_teal",0.,4)
	switch_bank=child("Distribution levers",Vector3(0,1.52,1.443))
	for j in 5:
		var x=(j-2)*.543
		for k in A_BANDS:
			stick(X*(x+k*.141),Vector3(x+k*.141,0.,.41),.062,.086,"a_glint")
		box(Vector3(x,0.,.408),Vector3(.37,.135,.134),"a_trim")
		box(Vector3(x,0.,.486),Vector3(.289,.06,.026),"a_amber",0.,4)
	end_child()
	barrier(Vector3(0.,0.,1.368),3.447,.606)
	site("core",Vector3(0.,1.507,1.891),"Switch distribution bank",1.157,3.2,Z)
	a_sign(Vector3(0.,2.952,1.412),0.,"Main power",Naming.POWER+" distribution",2.311)
	for s in A_BANDS:
		for j in 3:
			var z=4.073+3.824*j
			var p=Vector3(s*2.026,0.,z)
			barrier(p,1.13,2.334)
			for y in [.296,3.768]:
				box(p+Y*y,Vector3(1.068,.588,2.472),"a_column")
				box(p+Y*(y+.308),Vector3(1.142,.065,2.489),"a_glint",0.,4)
			for k in range(-2,3):
				var q=p+Z*(k*.435)
				disk(q+Y*2.028,.191,2.913,"a_ring",8)
				box(q-X*(s*.192)+Y*2.011,Vector3(.036,2.483,.073),"a_teal" if k%2 else "a_amber",0.,4)
				for y in [1.08,3.026]:disk(q+Y*y,.224,.177,"a_glint",8)
			a_bounce(p+Y*1.99-X*s*.597,"69dafb",.914,3.21,.12)
	for j in 3:a_comms_rack(Vector3(-2.109,0.,16.804+j*.805),PI*.5,j)
	crate(Vector3(1.813,0.,20.413),.08,.771,"cargo")

# Four flights between the power room and lab, then eight to the Gate Room.
# Heights follow the structural bays. Lab and Gate Room ceilings differ.
const CROSS_STEP=(COMMAND_HEIGHTS[2]-COMMAND_HEIGHTS[3])*.25
const CROSS_UPPER=(T_H-COMMAND_HEIGHTS[2])*.125
const CROSS_NORTH=11.27
const CROSS_SOUTH=16.09
const CROSS_X=5.62

func in_crossing(q:Vector3)->bool:
	if q.y<COMMAND_HEIGHTS[3]-.35 or q.y>T_H+.001:return false
	if q.y>=T_H-.001:return q.x>5.623 and q.x<7.662 and q.z>10.363 and q.z<CROSS_SOUTH
	if q.x<2.56 or q.x>7.72 or q.z<9.13 or q.z>18.98:return false
	return q.x>3.5 or (q.z>=16.23 and q.z<=18.78)

func crossing_height(q:Vector3)->float:
	var u=clampf((CROSS_SOUTH-q.z)/(CROSS_SOUTH-CROSS_NORTH),0.,1.)
	var pos=cross_index(q.y)
	var t=u if q.x<CROSS_X else 2.-u
	if q.z>=CROSS_SOUTH:
		t=clampf(roundf(pos*.5)*2.,0.,12.)
	else:
		t+=clampf(roundf((pos-t)*.5)*2.,0.,10.)
	return cross_elevation(t)

func cross_index(y:float)->float:
	return (y-COMMAND_HEIGHTS[3])/CROSS_STEP if y<COMMAND_HEIGHTS[2] else 4.+(y-COMMAND_HEIGHTS[2])/CROSS_UPPER

func cross_elevation(t:float)->float:
	return COMMAND_HEIGHTS[3]+CROSS_STEP*t if t<4. else COMMAND_HEIGHTS[2]+CROSS_UPPER*(t-4.)

func collision(p:Vector3,rad=PLAYER_RADIUS):
	var q=p-T_GROUND
	if in_crossing(q):
		if absf(crossing_height(q)-q.y)>.27:return true
		if q.z<9.28+rad or q.z>18.91-rad or q.x>7.557-rad:return true
		if q.x<3.697+rad and (q.z<16.28+rad or q.z>18.76-rad or minf(absf(q.y-COMMAND_HEIGHTS[3]),absf(q.y-COMMAND_HEIGHTS[2]))>1.1):return true
		if absf(q.x-CROSS_X)<.151+rad and q.z<CROSS_SOUTH+rad and q.z>CROSS_NORTH-rad:return true
		if q.z<CROSS_SOUTH+rad and q.z>15.86:
			if q.x>CROSS_X and q.y<COMMAND_HEIGHTS[3]+.25:return true
			if q.x<CROSS_X and q.y>T_H-.25:return true
	if q.z>24.14 and q.z<25.17 and absf(q.x)<2.27 and not t_lift.is_empty():
		var stop=service_stop(p)
		if stop>=0 and (t_lift.ride or stop!=t_lift.stopped):return true
	# The gate (north opening) and the ground (south opening) are guarded the same way.
	# service_stop() is -1 at both, so they are named here. Off while routes are sampled.
	if absf(q.x)<2.27 and not t_lift.is_empty() and not get_meta("circ_nav",false):
		var guard=-1
		if absf(q.y-T_H)<.6 and q.z>24.14 and q.z<25.17:guard=1
		elif absf(q.y)<.6 and q.z>28.83 and q.z<29.86:guard=0
		if guard>=0 and (t_lift.ride or t_lift.stopped!=guard):return true
	if in_crossing(q) and q.y<T_H-.27:return false
	var deck=service_stop(p)
	if deck>=4:return SpireRooms.blocked(self,deck,p,rad)
	return super.collision(p,rad)

# Spire floors exist only while the car is there or on its way.
func spire_sync():
	var want=[]
	if not t_lift.is_empty():
		if t_lift.stopped>=4:want.append(int(t_lift.stopped))
		if t_lift.ride and t_lift.arrival>=4:want.append(int(t_lift.arrival))
		# S-01 also stays while someone is on the stair down, in the passage or inside it.
		if has_method("circ_holds_floor") and call("circ_holds_floor") and not want.has(4):want.append(4)
		# S-02 stays under a player on it until the called lift arrives.
		if not want.has(5) and riding==null and service_stop(feet)==5 and not in_crossing(feet-T_GROUND):want.append(5)
	for i in spire_rooms.keys():
		if i not in want:
			for s in spire_rooms[i].sites:sites.erase(s)
			spire_rooms[i].node.queue_free()
			spire_rooms.erase(i)
	for i in want:
		if not spire_rooms.has(i):spire_rooms[i]=SpireRooms.build(self,i)
	_s01_sync_closures(spire_rooms.has(4))
	_s02_sync_closures(spire_rooms.has(5))

## Two plain panels close the S-02 slot-wall holes while S-02 is not loaded.

func _s01_sync_closures(loaded:bool)->void:
	var held:Variant=null
	if has_meta("s01_west_closures"):held=get_meta("s01_west_closures")
	if is_instance_valid(held):
		var root:Node3D=held
		if root.visible==loaded:root.visible=not loaded
		return
	if spire.is_empty():return
	var floor_y:float=T_GROUND.y+spire[0].y
	var holder:Node3D=Node3D.new()
	holder.name="S01WestClosures"
	holder.visible=not loaded
	_s01_add_closure(holder,floor_y,-41.5,-38.7)
	_s01_add_closure(holder,floor_y,-36.25,-34.45)
	add_child(holder)
	set_meta("s01_west_closures",holder)

## One panel, world z0 to z1, h -0.28 to 3.00 above the S-01 floor.
func _s01_add_closure(holder:Node3D,floor_y:float,z0:float,z1:float)->void:
	var box:BoxMesh=BoxMesh.new()
	box.size=Vector3(.06,3.28,z1-z0)
	var panel:MeshInstance3D=MeshInstance3D.new()
	panel.mesh=box
	panel.material_override=self.mats["t_seam"]
	panel.position=Vector3(-3.5,floor_y+1.36,(z0+z1)*.5)
	holder.add_child(panel)

func t_refresh_car():
	super.t_refresh_car()
	spire_sync()

func build_crossing():
	start("Command stairwell",T_GROUND+Y*COMMAND_HEIGHTS[3])
	show_between(0.,108.)
	var h=T_H-COMMAND_HEIGHTS[3]-.162
	for x in [3.578,7.662]:
		if x<4.:
			box(Vector3(x,h*.5,12.647),Vector3(.21,h,7.135),"a_wall")
			for interval in [[3.024,CROSS_STEP*4.],[CROSS_STEP*4.+3.024,h]]:
				var bottom=interval[0]
				var top=interval[1]
				box(Vector3(x,(bottom+top)*.5,17.611),Vector3(.21,top-bottom,2.803),"a_wall")
		else:box(Vector3(x,h*.5,14.07),Vector3(.21,h,9.86),"a_wall")
	for z in [9.17,19.022]:
		box(Vector3(CROSS_X,h*.5,z),Vector3(4.036,h,.214),"a_column")
		for x in [4.21,5.62,7.03]:
			box(Vector3(x,h*.5,z+(.154 if z<14 else -.154)),Vector3(.289,h,.136),"a_portal")
			a_leds(Vector3(x,h*.5,z+(.228 if z<14 else -.228)),154,.211,Vector3(.161,.097,.027),"a_amber")
	for i in 12:
		var ht=cross_elevation(i)-COMMAND_HEIGHTS[3]
		var north=i%2==1
		var z=10.216 if north else 17.533
		box(Vector3(CROSS_X,ht-.133,z),Vector3(4.134,.258,2.112 if north else 2.904),"a_stair")
		a_bounce(Vector3(CROSS_X,ht+2.371,z),"ffdaaf",2.614,5.46,.422)
		if i in [0,4]:
			box(Vector3(3.175,ht-.133,17.532),Vector3(.824,.258,2.621),"a_lower")
			box(Vector3(3.14,ht+3.234,17.512),Vector3(1.113,.462,2.616),"a_column")
			for edge in [16.24,18.78]:
				box(Vector3(3.123,ht+1.536,edge),Vector3(1.028,3.08,.173),"a_glint")
			var label="Up to laboratory" if i==0 else "Up to Gate Room / Down to power"
			a_sign(Vector3(2.594,ht+3.292,17.516),-PI*.5,"East stair",label,2.41)
		if i==0:
			var x=6.61
			box(Vector3(x,ht+.573,16.061),Vector3(1.902,1.156,.104),"a_clear",0.,0)
			box(Vector3(x,ht+1.136,16.061),Vector3(1.952,.073,.137),"a_glint")
			for dx in [-.891,.891]:
				box(Vector3(x+dx,ht+.552,16.061),Vector3(.103,1.116,.131),"a_column")
		if not north:
			var destination="Gate Room" if i>4 else ("Laboratory" if i>0 else "Main power")
			a_sign(Vector3(5.623,ht+1.834,18.743),PI,destination,"Up to gate / "+str((12-i)/2)+" levels",2.314)
		var center=6.615 if north else 4.625
		var z0=CROSS_NORTH if north else CROSS_SOUTH
		var z1=CROSS_SOUTH if north else CROSS_NORTH
		var next_height=cross_elevation(i+1)-COMMAND_HEIGHTS[3]
		a_switchback(center,ht,next_height,z0,z1,16,1.897)
		stick(Vector3(center,ht-.201,z0),Vector3(center,next_height-.201,z1),.296,.314,"a_column",1,X)
	a_flush()

func atrium_tick(delta:float):
	super.atrium_tick(delta)
	if not t_lift.is_empty() and riding==null:
		var stop=service_stop(feet)
		if t_at_level(feet) and feet.y>=T_H-.001 and t_lift.stopped>1:stop=1
		if stop>=0 and not in_crossing(feet-T_GROUND) and t_lift.stopped!=stop and not t_lift.ride:
			t_depart(stop,T_CAR+Y*t_lift.cab.position.y)
		if t_lift.ride:move_lift(t_lift,delta)
	if is_instance_valid(switch_bank):
		switch_bank.rotation.x=move_toward(switch_bank.rotation.x,-.813 if boost else .813,delta*3.581)

func _s02_sync_closures(loaded:bool)->void:
	var held:Variant=null
	if has_meta("s02_west_closures"):held=get_meta("s02_west_closures")
	if is_instance_valid(held):
		var root:Node3D=held
		if root.visible==loaded:root.visible=not loaded
		return
	if spire.size()<2:return
	var floor_y:float=T_GROUND.y+spire[1].y
	var holder:Node3D=Node3D.new()
	holder.name="S02WestClosures"
	holder.visible=not loaded
	_s01_add_closure(holder,floor_y,-41.5,-38.7)
	_s01_add_closure(holder,floor_y,-36.25,-34.45)
	add_child(holder)
	set_meta("s02_west_closures",holder)
