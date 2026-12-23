extends RefCounted
## Slice 5: Unreal lights that Godot lacked. One small helper, created by storeys.gd on its first frame.
##  5a  four soft downlights on the occupied tower floor (Lift.cpp UpdateDeckLights)
##  5b  nine concourse and hall fills, L30 to L38 (Interior.cpp InitBounce); the six gate-level fills L41 to L48 are skipped
##  5c  four warm chair lamps in the control room (Facets.py)
##  5d  lower deck sky dimming (StarcityHUD.cpp UpdateShelter, Hall / Core / Aisle zones)
## Lumens do not convert to Godot energy one to one. The ratios between lamps are kept, K values set by picture.
## Study switch: --s5=off turns everything off, --s5=<file.json> overrides values in `look`.
var look={
	"on":true,"floor":true,"fills":true,"chair":true,"sky":true,
	"floor_k":4.5,"floor_range":20.,"floor_cone":78.,"floor_att":.5,"floor_spec":.055,
	"paving":true,"paving_pigment":"a9ab9d","paving_gain":1.75,"paving_gloss":.55,
	"fill_k":1.0,"fill_per_lm":.02,"hall_fill_per_lm":.005,
	"chair_energy":9.6,"chair_range":10.,
	"wall_energy_k":2.0,"wall_range_k":2.0,
	"sky_floor":.23,"sky_fade":4.1,
}
const COOL=Color(.62,.82,1.)
const PEARL=Color(.98,.87,.72)
const GREEN=Color(.58,1.,.87)
## Godot metres: x = Unreal Y/100, y = Z/100, z = -X/100. Row: position, range, lumens, colour.
const FILLS=[
	[Vector3(38.,4.8,32.),11.9,530,COOL],
	[Vector3(24.7,3.4,31.7),8.35,290,PEARL],
	[Vector3(38.,3.47,18.95),8.62,310,COOL],
	[Vector3(38.,3.68,44.8),7.8,270,PEARL],
	[Vector3(27.2,3.25,20.8),7.2,155,GREEN],
	[Vector3(0.,6.7,0.),16.7,1380,COOL],
	[Vector3(-37.8,5.4,0.),13.3,710,PEARL],
	[Vector3(38.,4.65,0.),12.5,680,PEARL],
]
const CHAIRS=[Vector3(-6.8,4.1,7.2),Vector3(6.8,4.1,7.2),Vector3(-6.8,4.1,-5.),Vector3(6.8,4.1,-5.)]
var game
var rig:Node3D
var chair_lamps=[]
var fill_lamps=[]
var applied=-1.
var base=-1.
var gain_now=1.
var live_floor=0

func setup(owner_game):
	game=owner_game
	for arg in OS.get_cmdline_user_args():
		if arg=="--s5=off":look.on=false
		elif arg.begins_with("--s5=") and arg.ends_with(".json"):
			var row=JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--s5=")))
			if row is Dictionary:look.merge(row,true)
	if not look.on:return
	if look.chair:reach_walls()
	rig=Node3D.new()
	rig.name="Unreal lights"
	game.add_child(rig)
	if look.fills:
		for row in FILLS:
			var f=OmniLight3D.new()
			f.position=row[0]
			f.omni_range=row[1]
			f.omni_attenuation=1.38
			f.light_color=row[3]
			# L36, the control room fill, has its own value: the chair and wall lamps carry that room.
			var per=look.hall_fill_per_lm if row[0].x==0. and row[0].z==0. else look.fill_per_lm
			f.light_energy=row[2]*per*look.fill_k*(.3 if row[3]==GREEN else 1.) # the two green lamps sit outside, close to a wall
			f.light_specular=0.
			f.light_size=0.
			f.shadow_enabled=false
			f.distance_fade_enabled=true
			f.distance_fade_begin=48.
			f.distance_fade_length=14.
			rig.add_child(f)
			fill_lamps.append(f)
	if look.chair:
		for p in CHAIRS:
			var f=OmniLight3D.new()
			f.position=p
			f.omni_range=look.chair_range
			f.omni_attenuation=1.38
			f.light_color=Color(1.,.851,.722)
			f.light_energy=look.chair_energy
			f.light_specular=0.
			f.light_size=0.
			f.shadow_enabled=false
			f.distance_fade_enabled=true
			f.distance_fade_begin=40.
			f.distance_fade_length=10.
			rig.add_child(f)
			chair_lamps.append(f)

## 5c: the warm wall lamps of the control room (built by hull.gd) get enough reach to light the wall around them.
func reach_walls():
	for l in game.lamps:
		if not is_instance_valid(l):continue
		var p:Vector3=l.global_position
		if Vector2(p.x,p.z).length()>15.5 or p.y<2. or p.y>5.:continue
		var c:Color=l.light_color
		if c.r<=c.b:continue
		l.omni_range*=look.wall_range_k
		l.light_energy*=look.wall_energy_k

## 5a: tower floors get their own paler paving (a copy of gallery_paving, so the shared one is untouched).
func paving()->String:
	if not look.on or not look.paving:return "gallery_paving"
	if not game.mats.has("tower_paving"):
		var m:ShaderMaterial=game.mats.gallery_paving.duplicate()
		m.set_shader_parameter("pigment",Color(look.paving_pigment))
		m.set_shader_parameter("gain",look.paving_gain)
		m.set_shader_parameter("gloss",look.paving_gloss) # rougher than the gallery: less glare at grazing angles
		game.mats["tower_paving"]=m
		game.sun_receivers.append(m)
		game.apply_sun_range()
	return "tower_paving"

## 5a: called when a tower floor deck is fitted. The lights are children of the deck, so they move with it,
## go dark when the deck is hidden (floor left, lobby) and are freed with it. One deck exists at a time.
func floor_lights(deck:Node3D,half:Vector2):
	if not look.on or not look.floor or deck==null or deck.has_node("Floor lights"):return
	var set=Node3D.new()
	set.name="Floor lights"
	deck.add_child(set)
	for s in [-1.,1.]:
		for n in [-1.,1.]:
			var f=SpotLight3D.new()
			f.position=Vector3(s*half.x*.51,5.82,n*half.y*.53)
			f.rotation_degrees=Vector3(-90.,0.,0.)
			f.spot_range=look.floor_range
			f.spot_angle=look.floor_cone
			f.spot_attenuation=look.floor_att
			f.spot_angle_attenuation=1.
			f.light_color=Color(1.,.86,.71)
			f.light_energy=850./1000.*look.floor_k*.45
			f.light_specular=look.floor_spec
			f.light_size=0.
			f.shadow_enabled=false
			set.add_child(f)

## 5d: Unreal gain = Lerp(.23, 1, SmoothStep(0, 4.1 m, Edge)), Edge = max(min(Hall, Core, Aisle), |y - 2.4| - 2.7).
func edge(p:Vector3)->float:
	var hall=Vector2(p.x,p.z).length()-11.5
	var core=Vector2(p.x+38.,p.z).length()-9.7
	# Aisle box: x in [-32.5, -5.5], z in [-3.1, 3.1]; Unreal takes the larger of the two per-axis overshoots.
	var aisle=maxf(absf(p.z)-3.1,absf(p.x+19.)-13.5)
	var vertical=absf(p.y-2.4)-2.7
	return maxf(minf(hall,minf(core,aisle)),vertical)
func gain(p:Vector3)->float:
	return lerpf(look.sky_floor,1.,smoothstep(0.,look.sky_fade,edge(p)))

## Called after the frame has set env.ambient_light_energy. If the value was not rewritten since the last call
## we keep the remembered base, so the dimming never compounds and leaving restores the exact value.
func update():
	if not look.on or not look.sky:return
	var env:Environment=game.env
	var cur=env.ambient_light_energy
	if applied<0. or absf(cur-applied)>1e-7:base=cur
	var g=gain(game.cam.global_position)
	# The gate room grade (landing_camera.gd) multiplies afterwards. The stronger of the two wins, they never multiply.
	var lc=game.landing_camera
	if lc!=null and lc.shelter>0.:
		var room=lerpf(1.,lc.look.ambient,lc.shelter)
		g=g/room if g<room else 1.
	gain_now=g
	applied=base*g
	env.ambient_light_energy=applied
