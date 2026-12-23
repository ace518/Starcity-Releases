extends "res://scripts/storeys.gd"
## Walkable tower links (SC-WALKWAYS). One link so far: shell_037 <-> shell_038 at lift floor 4.
## The deck plate from tower_links.gd stays; this adds the floor, rails, both door openings,
## the doors and the handover, because only one tower interior is loaded at a time.
## Collision is answered here (no new obstacles, so the baked walking map is unchanged).
## The bridge must leave two facing tower walls square: both towers have the same yaw and
## B lies toward A's local -X. u = metres from A's centre toward B, v = metres off the centre line.
const WK_SPECS:=[{"id":"WK1","a":"shell_037","b":"shell_038","level":4,"c":4.9}]
const WK_RAIL:=1.3       # inner face of each rail
const WK_GAP:=1.42       # half opening cut in each facade
const WK_NEAR_IN:=5.     # a door opens this far away on its tower side
const WK_NEAR_OUT:=3.15  # and this far on the bridge side (under half the span: see wk_update)
const WK_OPEN:=4.2       # opening per second
const WK_SHUT:=10.       # closing per second
const WK_POCKET:=2.68    # outer edge of the housing a leaf slides into
const WK_SWITCH:=.4      # hysteresis either side of mid span, metres

var wk_links:Array=[]

func stages()->Array:
	var list=super.stages()
	for i in list.size():
		if list[i][0]=="Linking the tower groups":
			list.insert(i+1,["Opening the walkway",build_walkways])
			break
	return list

func build_walkways():
	wk_links.clear()
	for spec in WK_SPECS:
		var a:Dictionary=shell_entries[spec.a]
		var b:Dictionary=shell_entries[spec.b]
		var rel:Vector3=rot(-a.yaw)*(b.at-a.at)
		assert(absf(wrapf(a.yaw-b.yaw,-PI,PI))<.001 and rel.x<0.)
		var link:Dictionary=spec.duplicate()
		link.ea=a
		link.eb=b
		link.y=storey_height(spec.level)
		link.ua=floor_extent(a,spec.level).x
		link.ub=-rel.x-floor_extent(b,spec.level).x
		link.ends={spec.a:{"face":6,"z":spec.c},spec.b:{"face":2,"z":spec.c-rel.z}}
		link.doors=[]
		wk_draw(link)
		wk_links.append(link)
	wk_cut_skin()

## Holes in the painted outer armour (skyline_blocks BK_SHADER) at both doors.
func wk_cut_skin():
	var at:=PackedVector4Array()
	for link in wk_links:
		for code in link.ends:
			var e:Dictionary=shell_entries[code]
			var half:Vector2=floor_extent(e,link.level)
			var x:float=-half.x if link.ends[code].face==6 else half.x
			var p:Vector3=e.at+rot(e.yaw)*Vector3(x,0,link.ends[code].z)
			at.append(Vector4(p.x,link.y,p.z,e.yaw))
	for m in bk_facades:
		m.set_shader_parameter("gate_count",at.size())
		m.set_shader_parameter("gate_at",at)

func wk_draw(link:Dictionary):
	var root=Node3D.new()
	root.name="Walkway "+link.id
	add_child(root)
	root.transform=local_frame(link.ea.at,link.ea.yaw)
	var previous=stage
	var frame_before=pose
	stage=root
	pose=Transform3D.IDENTITY
	var y:float=link.y
	var c:float=link.c
	var span:float=link.ub-link.ua
	var mid:float=-(link.ua+link.ub)*.5
	child("Deck and rails")
	# The walking surface, its top exactly at the lift floor.
	box(Vector3(mid,y-.06,c),Vector3(span+.12,.12,WK_RAIL*2.+.3),"gunmetal",0.,0)
	box(Vector3(mid,y+.008,c),Vector3(span,.012,.07),"brass",0.,0)
	for s in [-1.,1.]:
		var z:float=c+s*(WK_RAIL+.07)
		box(Vector3(mid,y+.3,z),Vector3(span,.6,.12),"steel")
		box(Vector3(mid,y+.86,z),Vector3(span,.06,.05),"bronze",0.,0)
		box(Vector3(mid,y+1.15,z),Vector3(span,.1,.16),"brass")
		box(Vector3(mid,y+.04,z-s*.1),Vector3(span-.3,.03,.05),"bk_warm",0.,0)
		var posts:int=ceili(span/1.45)
		for i in posts+1:
			box(Vector3(-link.ua-span*float(i)/posts,y+.66,z),Vector3(.08,1.04,.1),"gunmetal")
	end_child()
	for side in 2:
		var u:float=link.ua if side==0 else link.ub
		var code:String=link.a if side==0 else link.b
		child("Door frame")
		for s in [-1.,1.]:
			box(Vector3(-u,y+1.6,c+s*(WK_GAP-.07)),Vector3(.5,3.2,.16),"bronze")
		box(Vector3(-u,y+(3.15+LAND_H)*.5,c),Vector3(.3,LAND_H-3.15,WK_GAP*2.),"gunmetal")
		box(Vector3(-u,y+3.14,c),Vector3(.56,.06,WK_GAP*2.-.1),"brass",0.,0)
		box(Vector3(-u,y+3.36,c),Vector3(.33,.07,1.6),"bk_lamp",0.,0)
		box(Vector3(-u,y+.006,c),Vector3(.6,.012,WK_GAP*2.-.3),"alloy",0.,0)
		end_child()
		var out:float=1. if side==0 else -1.     # from this wall toward the bridge, in u
		child("Door pockets")
		for s in [-1.,1.]:
			var z:float=c+s*(1.43+WK_POCKET)*.5
			var wide:float=WK_POCKET-1.43
			box(Vector3(-(u+out*.3),y+1.66,z),Vector3(.04,3.32,wide),"gunmetal")
			box(Vector3(-(u+out*.15),y+3.29,z),Vector3(.34,.07,wide),"bronze",0.,0)
			box(Vector3(-(u+out*.15),y+1.66,c+s*(WK_POCKET-.035)),Vector3(.34,3.32,.07),"bronze")
			box(Vector3(-(u+out*.325),y+1.1,z),Vector3(.012,.09,wide-.16),"brass",0.,0)
			box(Vector3(-(u+out*.325),y+2.75,z),Vector3(.012,.035,wide-.3),"bk_warm",0.,0)
		end_child()
		var leaves=[]
		for s in [-1.,1.]:
			var leaf=child("Walkway door leaf",Vector3(-(u+out*.07),y,c+s*.64))
			box(Vector3(0,1.56,0),Vector3(.1,3.1,1.29),"steel")
			for face in [-1.,1.]:
				box(Vector3(face*.056,1.62,-s*.5),Vector3(.014,2.2,.05),"bk_warm",0.,0)
				box(Vector3(face*.056,1.1,0),Vector3(.018,.09,1.2),"brass",0.,0)
			end_child()
			leaves.append(leaf)
		link.doors.append({"id":"%s-%s-%s"%[link.id,"A" if side==0 else "B",code],"u":u,"code":code,"dir":1. if side==0 else -1.,"open":0.,"leaves":leaves,"z":c})
	stage=previous
	pose=frame_before

func wk_local(link:Dictionary,p:Vector3)->Vector2:      # (u, v)
	var v:Vector3=rot(-link.ea.yaw)*(p-link.ea.at)
	return Vector2(-v.x,v.z-link.c)

## The link whose walking strip (bridge plus a short stub inside each tower) holds p, else {}.
func wk_at(p:Vector3)->Dictionary:
	for link in wk_links:
		if absf(p.y-link.y)>=.39:continue
		var q=wk_local(link,p)
		if q.x>link.ua-.8 and q.x<link.ub+.8 and absf(q.y)<2.2:return link
	return {}

func wk_outside(link:Dictionary,p:Vector3)->bool:
	var u:float=wk_local(link,p).x
	return u>link.ua and u<link.ub

## Which tower's interior belongs to a walker on the open span.
func wk_owner(link:Dictionary,p:Vector3)->String:
	var u:float=wk_local(link,p).x
	var mid:float=(link.ua+link.ub)*.5
	var now:String="" if tower_unit.is_empty() else tower_unit.code
	# never drop an interior while its door still shows it
	for d in link.doors:
		if d.code==now and d.open>0.:return now
	if now==link.a and u<mid+WK_SWITCH:return link.a
	if now==link.b and u>mid-WK_SWITCH:return link.b
	return link.a if u<mid else link.b

## Stream one tower at an upper floor, its lift parked there.
func mount_level(code:String,level:int):
	if tower_unit.is_empty() or tower_unit.code!=code:tower_open(shell_entries[code])
	tower_level=level
	tower_car.position.y=storey_height(level)
	tower_sign.text=storey_name(level).to_upper()
	landing_show(level)
	active_shell=code

func wk_reset():
	for link in wk_links:
		for d in link.doors:
			d.open=0.
			wk_pose(d)

func wk_pose(door:Dictionary):
	for i in 2:
		door.leaves[i].position.z=door.z+(i*2.-1.)*(.64+door.open*1.3)

func wk_update(delta:float):
	for link in wk_links:
		var q=wk_local(link,feet)
		var level_ok:bool=absf(feet.y-link.y)<.39 and riding==null
		for d in link.doors:
			# Only the loaded tower's door may open, so no door ever shows an empty tower.
			var out:float=(q.x-d.u)*d.dir
			var near:bool=level_ok and not tower_unit.is_empty() and tower_unit.code==d.code and out>-WK_NEAR_IN and out<WK_NEAR_OUT and absf(q.y)<2.
			var next:float=move_toward(d.open,1. if near else 0.,delta*(WK_OPEN if near else WK_SHUT))
			if next!=d.open:
				d.open=next
				wk_pose(d)

func frame(delta:float,manual=false):
	super.frame(delta,manual)
	wk_update(delta)

func collision(p:Vector3,rad=PLAYER_RADIUS):
	var link=wk_at(p)
	if not link.is_empty():
		var q=wk_local(link,p)
		for d in link.doors:
			# a door that is not yet open is a wall across the whole strip
			if d.open<.85 and absf(q.x-d.u)<.06+rad and absf(q.y)<WK_GAP:return true
		var wall:float=.42+rad
		if q.x>link.ua-wall and q.x<link.ub+wall:return absf(q.y)>WK_RAIL-rad
	return super.collision(p,rad)

func zone_of(p:Vector3)->String:
	var link=wk_at(p)
	if not link.is_empty() and wk_outside(link,p):return sea_deck(xx(link.ea.at))
	return super.zone_of(p)

func terrain(p:Vector3)->float:
	var link=wk_at(p)
	if not link.is_empty() and wk_outside(link,p):return link.y
	return super.terrain(p)

func lobby_at(p:Vector3)->String:
	var link=wk_at(p)
	if not link.is_empty() and wk_outside(link,p) and riding==null:return wk_owner(link,p)
	return super.lobby_at(p)

func update_zone():
	# Hand over before storeys.gd sees a tower that does not match (it would drop it).
	var link=wk_at(feet)
	if not link.is_empty() and riding==null and wk_outside(link,feet):
		var code=wk_owner(link,feet)
		if tower_unit.is_empty() or tower_unit.code!=code or tower_level!=link.level:mount_level(code,link.level)
	super.update_zone()

## "Return to the lift" from the open span goes back through the owner's door first.
func car_return()->Vector3:
	var link=wk_at(feet)
	if not link.is_empty() and wk_outside(link,feet):
		var u:float=link.ua-1.4 if tower_unit.code==link.a else link.ub+1.4
		var p:Vector3=link.ea.at+rot(link.ea.yaw)*Vector3(-u,0,link.c)
		p.y=link.y
		return p
	return super.car_return()

## Keep near_rooms.gd's stand-in rooms out of the doorways and off the floor that is really there.
func wk_rooms():
	if near_rooms.openings.is_empty():
		for link in wk_links:
			for code in link.ends:
				var plus:bool=link.ends[code].face==2
				near_rooms.openings[code]={"level":link.level,"face":2 if plus else 3,"t":(-1. if plus else 1.)*link.ends[code].z}
	var live:=""
	if not tower_unit.is_empty() and tower_level>0 and wk_has(tower_unit.code):live="%s:%d"%[tower_unit.code,tower_level]
	near_rooms.live=live

func wk_has(code:String)->bool:
	for link in wk_links:
		if link.ends.has(code):return true
	return false

## A glazed wall face, with the walkway opening left out of it.
func wk_skin(entry:Dictionary,level:int,k:int,a:Vector3,b:Vector3,mat:String):
	for link in wk_links:
		if link.level==level and link.ends.has(entry.code) and link.ends[entry.code].face==k:
			var t:float=(link.ends[entry.code].z-a.z)/(b.z-a.z)
			var half:float=WK_GAP/absf(b.z-a.z)
			landing_skin(k,a,a.lerp(b,t-half),mat)
			landing_skin(k,a.lerp(b,t+half),b,mat)
			return
	landing_skin(k,a,b,mat)

## Free flight above the open span lands on the walkway: itinerary.gd only tries a fixed list of
## floor heights, and 24.1 is not one of them. Below the deck or outside the rails is unchanged.
func camera_land():
	if tour_kind=="free":
		var p:Vector3=cam.position
		for link in wk_links:
			var q=wk_local(link,p)
			if p.y<link.y or q.x<=link.ua or q.x>=link.ub or absf(q.y)>WK_RAIL:continue
			var keep:float=WK_RAIL-PLAYER_RADIUS-.02
			# clear of both shut doors, inside the strip the walker can stand on
			var u:float=clampf(q.x,link.ua+.5,link.ub-.5)
			var at:Vector3=link.ea.at+rot(link.ea.yaw)*Vector3(-u,0,link.c+clampf(q.y,-keep,keep))
			at.y=link.y
			var aim:Basis=cam.basis
			end_visit(false)
			wk_reset()
			riding=null
			mount_level(wk_owner(link,at),link.level)
			if place_player(at,aim):
				pitch=clampf(pitch,-.81,.81)
				update_zone()
				notify("On foot","Walkway",1.5)
			return
	super.camera_land()
