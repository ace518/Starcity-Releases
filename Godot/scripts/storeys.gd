extends "res://scripts/itinerary.gd"
## Generic, deliberately unassigned tower interiors. One occupied storey is
## streamed at a time. World coordinates and lift travel stay continuous.
const LAND_H=BK_PITCH-.18
var tower_unit={}
var tower_room:Node3D
var tower_car:Node3D
var tower_doors:Array=[]
var tower_sign:Label3D
var tower_level=0
var tower_selection=0
var tower_deck:Node3D
var flight_shell={}
var flight_level=-1
## Slice 5: Unreal lights (floor downlights, concourse fills, chair lamps, lower deck sky dimming).
var unreal
## Furnished rooms seen from outside (view only, separate from the flight preview and landing).
var near_rooms

func frame(delta:float,manual=false):
	core_door_tick(delta)
	core_in_frame=true
	if unreal==null:
		unreal=preload("res://scripts/unreal_lights.gd").new()
		unreal.setup(self)
	super.frame(delta,manual)
	core_in_frame=false
	unreal.update()
	if near_rooms==null:
		near_rooms=preload("res://scripts/near_rooms.gd").new()
		near_rooms.setup(self)
	wk_rooms()
	near_rooms.update(cam.position,shell_entries,bk_facades,bk_night)

func storey_height(n:int)->float:
	return 0. if n<=0 else BK_LOBBY+(n-1)*BK_PITCH

func storey_name(n:int)->String:
	return "Lobby" if n==0 else "Level %02d"%n

func tower_local(p:Vector3)->Vector3:
	return rot(-tower_unit.yaw)*(p-tower_unit.at)

func cab_world()->Vector3:
	return tower_unit.at+rot(tower_unit.yaw)*Vector3(0,storey_height(tower_level),tower_unit.hoist)

func at_car()->bool:
	if tower_unit.is_empty() or riding!=null:return false
	var p=rot(-tower_unit.yaw)*(feet-cab_world())
	return absf(p.x)<1.29 and absf(p.y)<.32 and p.z> -1.23 and p.z<1.43

func storey_local_hit(v:Vector3,e:Dictionary,radius:float)->bool:
	var own=BkVariant.of(e.code)
	if own!=null and v.y>=BK_LOBBY-.4:
		var level=1+floori((v.y-BK_LOBBY+.38)/BK_PITCH)
		if level<=e.count and own.upper_hit(self,e,level,floor_extent(e,level),v,radius):return true
	var storey=1+floori((v.y-BK_LOBBY+.38)/BK_PITCH)
	var half=floor_extent(e,storey)
	var mid:=floor_centre(e,storey)
	var x=absf(v.x-mid.x)
	var z=absf(v.z-mid.y)
	var wall=.42+radius
	if x>half.x-wall or z>half.y-wall:return true
	# Distance to one of the four diagonal walls of the octagonal floor.
	var inset=Vector2(1./half.x,1./half.y)
	if Vector2(x,z).dot(inset)>2.-2.*BK_CHAMFER-wall*inset.length():return true
	var dz=v.z-e.hoist
	# the lift stays on the lot axis
	if absf(dz)<=1.98+radius and absf(absf(v.x)-1.81)<.185+radius:return true
	return absf(v.x)<1.98+radius and absf(dz+1.776)<.208+radius

func tower_inside(p:Vector3)->bool:
	return tower_level>0 and not tower_unit.is_empty() and absf(p.y-storey_height(tower_level))<.39 and xx(tower_local(p)).abs().x<tower_unit.half.x and absf(tower_local(p).z)<tower_unit.half.y

func zone_of(p:Vector3)->String:
	if tower_inside(p):return sea_deck(xx(tower_unit.at))
	return super.zone_of(p)

func collision(p:Vector3,rad=PLAYER_RADIUS):
	if tower_level>0 and not tower_unit.is_empty() and absf(p.y-storey_height(tower_level))<2.7:
		var v=tower_local(p)
		if absf(v.x)<tower_unit.half.x+1. and absf(v.z)<tower_unit.half.y+1.:
			return storey_local_hit(v,tower_unit,rad)
	return super.collision(p,rad)

func terrain(p:Vector3)->float:
	if tower_inside(p):return storey_height(tower_level)
	return super.terrain(p)

func lobby_at(p:Vector3)->String:
	if tower_inside(p) or (riding!=null and riding.has("local_tower")):return tower_unit.code
	return super.lobby_at(p)

func update_zone():
	super.update_zone()
	if not tower_unit.is_empty():
		if tower_unit.code!=active_shell:tower_leave()
		elif tower_level>0 and riding==null and absf(feet.y)<.38:
			# A landing from free flight can return to this same lobby.
			tower_level=0
			tower_car.position.y=0.
			tower_sign.text="LOBBY"
			landing_show(0)
	if active_shell!="" and tower_unit.is_empty() and not tour_far and absf(feet.y)<.38:
		tower_open(shell_entries[active_shell])

func tower_leave():
	if tower_room!=null:
		tower_room.visible=false
		tower_room.queue_free()
	tower_room=null
	tower_car=null
	tower_deck=null
	tower_doors.clear()
	tower_sign=null
	tower_unit={}
	tower_level=0

func tower_open(entry:Dictionary):
	mount_shell(build_shell(entry))

func mount_shell(model:Dictionary):
	if not tower_unit.is_empty():tower_leave()
	tower_unit=model.entry
	tower_room=model.room
	tower_car=model.car
	tower_doors=model.doors
	tower_sign=model.sign
	tower_deck=model.deck
	tower_level=model.level

func build_shell(entry:Dictionary)->Dictionary:
	var room=Node3D.new()
	room.name="Occupied tower "+entry.code
	add_child(room)
	room.transform=local_frame(entry.at,entry.yaw)
	var previous=stage
	var frame_before=pose
	stage=room
	pose=Transform3D.IDENTITY
	var car=child("Service car",Z*entry.hoist)
	var doors=[]
	var sign=car_trim(entry,doors)
	end_child()
	stage=previous
	pose=frame_before
	return {"entry":entry,"room":room,"car":car,"sign":sign,"doors":doors,"level":0,"deck":null}

func car_trim(entry:Dictionary,doors:Array)->Label3D:
	# The cabin occupies the clear aperture in the base deck and each upper landing.
	slab(-Y*.082,Vector3(3.54,.184,3.57),"alloy")
	box(Y*.015,Vector3(3.297,.018,3.44),"steel",0.,0)
	for j in [-1.,1.]:
		box(Vector3(1.597*j,.028,0),Vector3(.05,.012,3.42),"honey",0.,0)
		box(Vector3(0,.028,1.65*j),Vector3(3.14,.012,.05),"brass",0.,0)
		box(Vector3(1.706*j,1.76,0),Vector3(.113,3.49,3.56),"gunmetal",0.,0)
		for z in [-1.41,.77,1.58]:
			box(Vector3(j*1.59,1.71,z),Vector3(.14,3.4,.15),"oxide",0.,0)
			box(Vector3(j*1.51,1.72,z),Vector3(.032,2.88,.056),"ice",0.,0)
		box(Vector3(1.536*j,1.1,-.26),Vector3(.079,.088,2.294),"brass",0.,0)
	box(Vector3(0,1.75,-1.673),Vector3(3.49,3.5,.159),"steel",0.,0)
	slab(Vector3(0,1.74,-1.568),Vector3(2.01,2.868,.084),"bronze",0.,0)
	slab(Vector3(0,1.74,-1.508),Vector3(1.894,2.761,.053),"ebony",0.,0)
	for x in [-1.261,1.261]:
		box(Vector3(x,1.72,-1.551),Vector3(.063,2.925,.053),"bk_lamp",0.,0)
	for k in 3:
		push(Vector3(0,1.695,-1.455),Basis(Z,TAU*k/3.))
		stick(Y*.098,Y*.322,.048,.04,"honey",0)
		stick(Y*.304,Y*.456+X*.12,.048,.04,"brass",0)
		pop()
	text3("TOWER    /    %03d"%(1+int(entry.code.right(3))),Vector3(0,2.342,-1.448),.147,AMBER,0.,TYPE,9.)
	var sign=text3("LOBBY",Vector3(.0,1.129,-1.448),.175,FACE,0.,UI_FONT,9.)
	box(Y*3.477,Vector3(3.49,.161,3.569),"steel",0.,0)
	box(Y*3.383,Vector3(1.72,.049,2.47),"bk_lamp",0.,0)
	for i in [-1.,1.]:
		var door=child("Car door",Vector3(i*2.5,0,1.712))
		box(Vector3(0,1.687,0),Vector3(1.749,3.42,.109),"steel",0.,0)
		box(Vector3(i*.728,1.687,-.065),Vector3(.071,3.42,.07),"bronze",0.,0)
		box(Vector3(-i*.758,1.687,-.066),Vector3(.028,3.42,.046),"honey",0.,0)
		end_child()
		door.visible=false
		doors.append(door)
	return sign

func landing_ring(path:Array,y:float,mat:String,normal:Vector3,hoist:float):
	var mid=landing_polygon(Vector2.ONE*BK_BAY,.01)
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var j=(i+1)%8
		add_face(t,[path[i],path[j],mid[j]+Z*hoist,mid[i]+Z*hoist],normal)
	t.index()
	unique(t.commit(),Y*y,mats[mat],0.,true)

func landing_skin(index:int,a:Vector3,b:Vector3,colour:String):
	var along=(b-a).normalized()
	var normal=Vector3(-along.z,0,along.x)
	var span=a.distance_to(b)
	push((a+b)*.5,atan2(normal.x,normal.z))
	# The inset ring is independent of the metal skin. Windows look out on the same city.
	var corner=index%2==1
	# Stretch glazing and mullions while retaining human-height rails and sills.
	var extra=LAND_H-4.02
	var size_x=span+.09
	box(Vector3(0,.354,.011),Vector3(size_x,.708,.208),"gunmetal")
	box(Vector3(0,.092,.13),Vector3(size_x,.167,.094),"bronze")
	box(Vector3(0,.714,.094),Vector3(size_x,.109,.291),colour)
	box(Vector3(0,LAND_H-.335,.04),Vector3(size_x,.755,.254),"steel")
	box(Vector3(0,LAND_H-.697,.12),Vector3(size_x,.1,.251),"brass")
	if corner:
		box(Vector3(0,2.052+extra*.5,.073),Vector3(size_x,2.589+extra,.191),"oxide")
		box(Vector3(0,2.056+extra*.5,.193),Vector3(size_x*.72,2.454+extra,.116),"steel",0.,0)
		for s in [-1.,1.]:
			stick(Vector3(s*span*.385,.68,.31),Vector3(s*span*.162,3.333+extra,.31),.215,.151,"bronze",0)
			stick(Vector3(s*span*.368,.74,.384),Vector3(s*span*.147,3.263+extra,.384),.041,.032,"ice",0)
		box(Vector3(0,2.12+extra*.5,.287),Vector3(.22,1.29+extra*.5,.06),"bk_lamp",0.,0)
	else:
		shape("panel",Vector3(0,2.011+extra*.5,-.005),Vector3(span,2.642+extra,1.),"glass",0.,0)
		var sections=maxi(3,ceili(span/4.22))
		for k in sections+1:
			var x=span*(float(k)/sections-.5)
			box(Vector3(x,2.031+extra*.5,.085),Vector3(.124,2.596+extra,.219),colour)
			if k%2==0:
				box(Vector3(x,2.035+extra*.5,.214),Vector3(.188,3.975+extra,.291),"gunmetal")
				box(Vector3(x,2.156+extra*.5,.374),Vector3(.064,2.831+extra,.045),"brass",0.,0)
				box(Vector3(x,1.938+extra*.5,.403),Vector3(.047,1.582+extra*.67,.018),"bk_warm",0.,0)
			if k==sections:break
			var p=x+.5*span/sections
			box(Vector3(p,LAND_H-.413,.176),Vector3(span/sections*.862,.334,.134),"oxide",0.,0)
			box(Vector3(p,LAND_H-.371,.249),Vector3(span/sections*.53,.044,.028),"honey",0.,0)
			box(Vector3(p,LAND_H-.227,1.09),Vector3(.148,.33,2.3),"gunmetal",0.,0)
			box(Vector3(p,LAND_H-.422,1.091),Vector3(.077,.064,1.597),"bk_lamp",0.,0)
		for s in [-1.,1.]:
			stick(Vector3(s*span*.5,.69,.185),Vector3(s*(span*.5-.764),3.461+extra,.185),.227,.21,"oxide")
			stick(Vector3(s*(span*.5-.037),.71,.292),Vector3(s*(span*.5-.794),3.471+extra,.292),.046,.036,"brass",0)
		box(Vector3(0,1.084,.187),Vector3(span,.067,.101),"bronze")
	box(Vector3(0,.012,.662),Vector3(span,.022,.058),"brass",0.,0)
	box(Vector3(0,.01,.862),Vector3(span,.017,.23),colour,0.,0)
	pop()

func fit_landing(level:int):
	tower_deck=landing_for(tower_deck,tower_room,tower_unit,level)
	# Slice 5a: four downlights ride on the deck the player is on (only on foot, never in the flight preview).
	if unreal!=null and level>0:unreal.floor_lights(tower_deck,floor_extent(tower_unit,level))

func landing_for(old:Node3D,room:Node3D,entry:Dictionary,level:int)->Node3D:
	var half=floor_extent(entry,level)
	if old!=null:
		var own=BkVariant.of(entry.code)
		if old.get_meta("extent")==half and old.get_meta("centre")==floor_centre(entry,level) and ((own==null and not wk_has(entry.code)) or old.get_meta("level")==level):return old
		old.visible=false
		old.queue_free()
	return build_landing(room,entry,level)

func build_landing(room:Node3D,entry:Dictionary,level=1)->Node3D:
	var old=stage
	var frame_before=pose
	stage=room
	pose=Transform3D.IDENTITY
	var deck=child("Unassigned floor")
	var half=floor_extent(entry,level)
	deck.set_meta("extent",half)
	deck.set_meta("level",level)
	var mid:=floor_centre(entry,level)
	var off:=Vector3(mid.x,0.,mid.y)
	deck.set_meta("centre",mid)
	var shape_path=landing_polygon(half,BK_CHAMFER)
	for k in shape_path.size():shape_path[k]+=off
	var mat="oxide" if entry.pier in [0,2,4] else "bronze"
	# 009 keeps the same floor, ceiling and windows from outside to inside.
	if entry.code!=CORE_ID:
		landing_ring(shape_path,.0,unreal.paving() if unreal!=null else "gallery_paving",Y,entry.hoist)
		landing_ring(shape_path,LAND_H,"steel",-Y,entry.hoist)
	var own=BkVariant.of(entry.code)
	var keep_props:bool=entry.code!=CORE_ID and (own==null or own.keeps_props)
	if own!=null:BkVariant.draw(self,own.upper_pieces(self,entry,level,half))
	if own==null or not own.drew(self,"storey",[entry,level,half,shape_path]):
		for k in 8:
			if entry.code==CORE_ID:continue
			wk_skin(entry,level,k,shape_path[k],shape_path[(k+1)%8],mat)
	for s in [-1.,1.]:
		for n in ([] if entry.code==CORE_ID else [-1.,1.]):
			var q=off+Vector3(s*half.x*.51,0,n*half.y*.53)
			box(q+Y*(LAND_H-.051),Vector3(half.x*.62,.146,.524),"gunmetal",0.,0)
			box(q+Y*(LAND_H-.131),Vector3(half.x*.4,.018,.045),"bk_lamp",0.,0)
		for j in (3 if keep_props else 0):
			var x=s*(half.x*(.32+j*.196))
			box(off+Vector3(x,LAND_H-.078,0),Vector3(.107,.212,half.y*1.53),"bronze",0.,0)
			var span=minf(half.y*1.55,(half.y*.835+half.y*clampf((half.x-absf(x))*.9/half.x,0.,.81)))
			box(off+Vector3(x,.006,.0),Vector3(.053,.012,span),"alloy",0.,0)
	# vacant floor: low path markers from the lift toward the windows instead of office lighting
	for k in range(1,int((mid.y+half.y-entry.hoist-2.6)/2.2)+1 if keep_props else 1):
		for s in [-1.,1.]:box(Vector3(s*1.2,.022,entry.hoist+1.6+k*2.2),Vector3(.07,.012,.55),"bk_warm",0.,0)
	push(Z*entry.hoist)
	for s in [-1.,1.]:
		if entry.code!=CORE_ID:box(Vector3(s*1.88,LAND_H*.5,0),Vector3(.25,LAND_H+.012,3.93),"steel")
		box(Vector3(s*1.82,LAND_H*.5,1.855),Vector3(.36,LAND_H,.31),mat)
		box(Vector3(s*1.77,1.977,2.029),Vector3(.092,3.731,.052),"bk_warm",0.,0)
		# 009 has a permanent lift lining visible through the glass.
		if entry.code==CORE_ID:continue
		box(Vector3(s*2.011,2.24,0),Vector3(.071,3.297,3.17),"oxide")
		for k in 8:
			box(Vector3(s*2.08,2.05,k*.368-1.29),Vector3(.092,3.01,.182),"steel",0.,0)
		box(Vector3(s*2.19,.016,0.),Vector3(.12,.026,4.582),"brass",0.,0)
	if entry.code!=CORE_ID:box(Vector3(0,LAND_H*.5,-1.867),Vector3(3.815,LAND_H+.012,.231),"gunmetal")
	box(Vector3(0,(LAND_H+3.488)*.5,1.831),Vector3(3.47,LAND_H-3.488,.285),"gunmetal")
	for s in [-1.,1.]:
		stick(Vector3(s*1.61,LAND_H-.11,1.998),Vector3(s*.46,3.94,1.998),.164,.094,"bronze",0)
		for i in 6:
			box(Vector3(s*.157,4.042+i*.281,1.985),Vector3(.202,.069,.056),"bk_warm",0.,0)
	box(Vector3(0,3.496,1.836),Vector3(3.57,.059,.3),"brass",0.,0)
	box(Vector3(0,3.677,1.992),Vector3(1.64,.033,.037),"bk_lamp",0.,0)
	pop()
	end_child()
	stage=old
	pose=frame_before
	return deck

## Overridden by walkway.gd, which also leaves door openings.
func wk_rooms():pass
func wk_has(_code:String)->bool:return false
func wk_skin(_entry:Dictionary,_level:int,k:int,a:Vector3,b:Vector3,mat:String):landing_skin(k,a,b,mat)

func landing_show(level:int):
	if level>0:fit_landing(level)
	if tower_deck!=null:
		tower_deck.visible=level>0
		tower_deck.position.y=storey_height(level)

# Preview an upper deck while flying through a tower. Keep on-foot state
# separate so Esc always returns to the player's original floor.
func clear_flight_shell():
	if not flight_shell.is_empty():
		flight_shell.room.visible=false
		flight_shell.room.queue_free()
		flight_shell={}
	if tower_room!=null:tower_room.visible=true
	flight_level=-1

func preview_storey():
	var p=cam.position
	if p.y>=BK_LOBBY:
		var level=1+floori((p.y-BK_LOBBY)/BK_PITCH)
		for id in shell_cells.get(Vector2i(floori(p.x/32.),floori(p.z/32.)),[]):
			var entry=shell_entries[id]
			if level>entry.count:continue
			var uv=(xx(p-entry.at).rotated(entry.yaw)-floor_centre(entry,level)).abs()/floor_extent(entry,level)
			if uv.x>1. or uv.y>1. or uv.x+uv.y>2.-BK_CHAMFER*2.:continue
			if flight_shell.is_empty() or flight_shell.entry.code!=id:
				clear_flight_shell()
				flight_shell=build_shell(entry)
				if tower_room!=null and tower_unit.code==id:tower_room.visible=false
			if flight_level!=level:
				flight_shell.deck=landing_for(flight_shell.deck,flight_shell.room,entry,level)
				flight_shell.level=level
				flight_level=level
				flight_shell.car.position.y=storey_height(level)
				flight_shell.deck.position.y=storey_height(level)
				flight_shell.sign.text=storey_name(level).to_upper()
			return
	if flight_level>0:clear_flight_shell()

func fly_keys(dt:float):
	super.fly_keys(dt)
	preview_storey()

func end_visit(complete=false):
	clear_flight_shell()
	super.end_visit(complete)

func camera_land():
	if tour_kind!="free":
		super.camera_land()
		return
	preview_storey()
	if flight_shell.is_empty():
		super.camera_land()
		return
	var entry=flight_shell.entry
	var basis=rot(entry.yaw)
	var at=basis.inverse()*(cam.position-entry.at)
	at.y=storey_height(flight_level)
	if storey_local_hit(at,entry,.48):
		at=Vector3(0.,at.y,entry.hoist+2.92)
	var target=entry.at+basis*at
	var aim=cam.basis
	var active=flight_shell
	flight_shell={}
	end_visit(false)
	mount_shell(active)
	if place_player(target,aim):
		pitch=clampf(pitch,-.81,.81)
		notify("Tower %03d    /    %s"%[int(entry.code.right(3))+1,storey_name(tower_level)],"Under construction",2.)
	else:
		tower_leave()
		update_zone()
		notify("Landing blocked","Return to the lift to choose a floor")

func find_target():
	if at_car():return {"tag":"storey","name":"Choose a floor","at":cab_world()+Y*1.61}
	return super.find_target()

func activate():
	if ready_to_walk and overlay=="" and at_car() and seat_phase=="" and not zoomed:
		tower_selection=0 if tower_level>0 else int(tower_unit.count)
		open_overlay("storeys")
		return
	super.activate()

func tower_ride(level:int):
	if not at_car() or level<0 or level>tower_unit.count:return
	open_overlay("")
	if level==tower_level:return
	var to_y=storey_height(level)
	riding={"id":tower_unit.code,"local_tower":true,"ride":true,"stopped":0,
		"origin":feet,"end":Vector3(feet.x,to_y,feet.z),"next":level,
		"duration":2.69+absf(to_y-feet.y)/14.6,"time":0.,
		"to_title":storey_name(level),"from_title":storey_name(tower_level)}
	tower_sign.text=storey_name(level).to_upper()
	sound.cue("travel",-15.,4.7/riding.duration)
	if level>0 and tower_deck==null:
		fit_landing(level)
		tower_deck.visible=false

func move_lift(car:Dictionary,delta:float)->Vector3:
	if not car.get("local_tower",false):return super.move_lift(car,delta)
	car.time=minf(car.duration,car.time+delta)
	var t=clampf((car.time-.59)/(car.duration-1.18),0.,1.)
	var r=.18
	var travel=(t-r*.5)/(1.-r)
	if t<r:travel=t*t/(2.*r*(1.-r))
	elif t>1.-r:travel=1.-(1.-t)*(1.-t)/(2.*r*(1.-r))
	var p:Vector3=car.origin.lerp(car.end,travel)
	tower_car.position.y=p.y
	if t>.43 and not car.has("switched"):
		landing_show(car.next)
		car["switched"]=true
	var gap=1.-smoothstep(.0,.57,minf(car.time,car.duration-car.time))
	for j in 2:
		tower_doors[j].visible=gap<.99
		tower_doors[j].position.x=(j*2.-1.)*(.862+gap*1.747)
	if car.time>=car.duration:
		tower_level=car.next
		reset_directions()
		car.ride=false
		last_safe=p
		room_time=4.86
	return p

func car_return()->Vector3:
	var car=cab_world()
	var q=rot(-tower_unit.yaw)*(feet-car)
	var sx=-1. if q.x<0. else 1.
	# Around the car, through the centre of its opening, then into the cabin.
	if q.z< -2.28 and absf(q.x)<2.64:return car+rot(tower_unit.yaw)*Vector3(sx*2.89,0,-2.71)
	if q.z<2.64 and absf(q.x)>1.22:return car+rot(tower_unit.yaw)*Vector3(sx*maxf(2.81,absf(q.x)*.73),0,2.91)
	if absf(q.x)>1.22:return car+rot(tower_unit.yaw)*Z*2.735
	return car

func service_return()->Vector3:
	var p=feet-T_GROUND
	var car=T_CAR+Y*feet.y
	if in_crossing(p):
		# Descend to the first occupied landing. Cross the divider only
		# after clearing the handrails, then use the center aisle.
		var lane=4.625 if p.x<CROSS_X else 6.615
		var z=17.48 if p.x<CROSS_X else 10.24
		if p.z<=CROSS_NORTH and p.x>4.91:
			lane=4.625
			z=10.24
		elif p.z>=CROSS_SOUTH:
			var door=roundi(cross_index(p.y)) in [0,4]
			if door or p.x<6.32:
				lane=0. if door else 6.615
				z=17.48
		if absf(lane-p.x)>.35 and ((p.z>=CROSS_SOUTH and z>16.) or (p.z<=CROSS_NORTH and z<11.)) and absf(p.z-z)>.14:
			return feet+Z*(z-p.z)
		return T_GROUND+Vector3(lane,p.y,z)
	# Furniture occupies the two outer strips. Use the center aisle.
	if absf(p.x)>.46 and p.z<24.4:return feet-X*p.x
	return car

## From S-01 the stair reaches the gate level too, so a goal on that graph is walked.
func by_stair(dest:String)->bool:
	return service_stop(feet)==4 and dest!="" and tower_routes.extra(feet-A_ROOT) and deck_index(access_point(dest))=="gate_lift_up"
func navigation_point()->Vector3:
	if service_stop(feet)>=0 and not by_stair(goal()):
		route_label="Select a deck" if lift_here(feet)!=null else "Return to the lift"
		if in_crossing(feet-T_GROUND):route_label="Follow the east stair down"
		return service_return()
	if tower_level>0 and not tower_unit.is_empty():
		route_label="Ride to the lobby" if at_car() else "Return to the lift"
		return car_return()
	return super.navigation_point()

func assisted_input(dt:float)->float:
	if service_stop(feet)>=0 and not by_stair(assisted_goal):
		if walk_pause:return 0.
		if lift_here(feet)!=null:
			var upstairs=t_at_level(access_point(assisted_goal))
			t_depart(1 if upstairs else 0,feet)
			riding=t_lift
			reset_directions()
			return 0.
		var old_pos=feet
		var point=service_return()
		walk_aim(point+Y*1.428,dt)
		step((point-feet).limit_length(dt*4.37))
		return feet.distance_to(old_pos)
	if tower_level<=0:return super.assisted_input(dt)
	if walk_pause:return 0.
	if at_car():
		tower_ride(0)
		return 0.
	var dir=car_return()-feet
	if dir.length()<.001:return 0.
	var old=feet
	yaw=lerp_angle(yaw,atan2(-dir.x,-dir.z),1.-exp(-dt*6.6))
	pitch=lerpf(pitch,-.086,1.-exp(-dt*5.))
	step(dir.limit_length(dt*5.19))
	return feet.distance_to(old)

