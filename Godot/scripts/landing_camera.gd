extends RefCounted
## Gate room light. Two jobs: a true mirror of the room in the polished landing,
## and a sealed-chamber grade so the open sky no longer washes the walls out.
const LAYER=1<<18
const LEVEL=291.98
const SOURCES=["Gate apse","Portal • raking columns","Gate • Meridian","Gate • vault","Gate hall • side galleries","Gate hall • west gallery","Gate hall • east gallery","Navigation • light wells"]
## Values can be overridden for a study run with --look=<json>.
var look={
	"mirror":[0.,0.,.75,1.],"hdr":false,"linear":false,"bg":false,"atlas0":false,"wide":false,"mood":true,
	"ambient":.27,"exposure":1.16,"contrast":1.1,"saturation":1.07,
	"cool_gain":.42,"warm_gain":1.05,"cool_to":"8fb0c4",
	"wall":"2f4a46","ssil":2.4,"sdfgi":1.,"sdfgi_energy":1.9,"sdfgi_bounce":.55,"sdfgi_cell":.3,"sdfgi_cascades":3,
	"gate_range":13.,"gate_gain":1.3,"gate_spec":0.,
	"glow_threshold":.94,"glow_intensity":.6,
	"window":.5,"strip":.72,"reflect":.84,"ring_fill":3.5,"keep":.4,"floor":"6b3a22","fresnel0":.17,
}
var mirror:SubViewport
var lens:Camera3D
var running=false
var shelter=0.
var fills=[]
var saved={}
func setup(game):
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			var row=JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--look=")))
			if row is Dictionary:look.merge(row,true)
	var count=0
	var origin:Vector3=game.A_ROOT
	for section in game.assemblies:
		if not is_instance_valid(section):continue
		if look.wide:
			if absf(section.global_position.y-origin.y)>14. or section.global_position.distance_to(origin)>46.:continue
		elif String(section.name) not in SOURCES:continue
		for shape in section.find_children("*","GeometryInstance3D",true,false):
			if shape.material_override==game.mats.a_floor:continue
			shape.layers|=LAYER
			count+=1
	mirror=SubViewport.new()
	mirror.disable_3d=false
	mirror.transparent_bg=not look.bg
	mirror.use_hdr_2d=look.hdr
	if look.atlas0:mirror.positional_shadow_atlas_size=0
	mirror.size=Vector2i(640,360)
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.world_3d=game.get_viewport().world_3d
	game.add_child(mirror)
	lens=Camera3D.new()
	lens.cull_mask=LAYER
	lens.near=.035
	lens.far=66.
	lens.environment=game.env.duplicate()
	var e=lens.environment
	e.ssr_enabled=false
	e.ssil_enabled=false
	e.ssao_enabled=false
	e.glow_enabled=false
	e.fog_enabled=false
	e.adjustment_enabled=false
	if look.linear:
		e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		e.tonemap_exposure=1.
	if look.bg:
		e.background_mode=Environment.BG_COLOR
		e.background_color=Color(.004,.006,.009)
	mirror.add_child(lens)
	lens.current=true
	game.mats.a_floor.set_shader_parameter("court_image",mirror.get_texture())
	game.mats.a_floor.set_shader_parameter("court_base",look.fresnel0)
	game.mats.a_floor.set_shader_parameter("court_gain",look.reflect)
	game.mats.a_floor.set_shader_parameter("court_keep",look.keep)
	game.mats.a_floor.set_shader_parameter("pigment",Color(look.floor))
	if game.mats.has("a_wall"):game.mats.a_wall.set_shader_parameter("pigment",Color(look.wall))
	for lamp in game.lamps:
		if not is_instance_valid(lamp) or lamp==game.gate_glow:continue
		var d=lamp.global_position-origin
		if absf(d.x)>21. or d.y<-1. or d.y>12. or d.z<-13. or d.z>32.:continue
		var c:Color=lamp.light_color
		var cool=c.b>c.r
		fills.append([lamp,cool])
		if cool:lamp.light_color=c.lerp(Color(look.cool_to),.6)
		var k=look.cool_gain if cool else look.warm_gain
		lamp.light_energy*=k
		for row in game.a_diffusers:
			if row[0]==lamp:row[1]*=k
	game.gate_glow.omni_range=look.gate_range
	game.gate_glow.light_specular=look.gate_spec
	game.gate_glow.shadow_enabled=game.quality>=2
	game.gate_glow.shadow_blur=2.2
	game.gate_glow.light_size=.35
	for sx in [-1.,1.]:
		var f=OmniLight3D.new()
		f.light_color=Color("ffb27a")
		f.light_energy=0.
		f.omni_range=11.
		f.omni_attenuation=1.2
		f.light_specular=.05
		f.shadow_enabled=false
		f.position=game.GATE_POINT+Vector3(sx*4.6,-1.4,6.)
		game.add_child(f)
		ring_fills.append(f)
	print("Court reflection sources ",count,"  fills ",fills.size())
func chamber(p:Vector3)->float:
	var lo=Vector3(-19.,-2.,-11.)
	var hi=Vector3(19.,11.5,31.)
	var gap=(lo-p).max(p-hi).max(Vector3.ZERO).length()
	return 1.-smoothstep(0.,3.,gap)
func grade(game):
	var env:Environment=game.env
	var w=chamber(game.cam.global_position-game.A_ROOT)
	env.ambient_light_energy*=lerpf(1.,look.ambient,w)
	if w<=0. and shelter<=0.:return
	var v=game.visual_grade
	env.tonemap_exposure=(.91+.102*v)*lerpf(1.,look.exposure,w)
	env.glow_hdr_threshold=lerpf(1.2-.58*v,look.glow_threshold,w)
	env.glow_intensity=lerpf(.44+.46*v,look.glow_intensity,w)
	env.adjustment_enabled=w>0.
	env.adjustment_contrast=lerpf(1.,look.contrast,w)
	env.adjustment_saturation=lerpf(1.,look.saturation,w)
	env.ssil_intensity=lerpf(1.68,look.ssil,w)
	var bounce=w>.5 and look.sdfgi>0. and game.quality>=2
	if env.sdfgi_enabled!=bounce:
		env.sdfgi_cascades=look.sdfgi_cascades
		env.sdfgi_min_cell_size=look.sdfgi_cell
		env.sdfgi_use_occlusion=true
		env.sdfgi_read_sky_light=false
		env.sdfgi_bounce_feedback=look.sdfgi_bounce
		env.sdfgi_energy=look.sdfgi_energy
		env.sdfgi_y_scale=Environment.SDFGI_Y_SCALE_100_PERCENT
		env.sdfgi_enabled=bounce
	tame(game,w)
	shelter=w
var strips={}
var tamed=-1.
## 2d: inside the room the window panes and light strips are brought down a notch so they keep colour and
## their tracery instead of clipping to flat white.
func tame(game,w:float):
	if w==tamed or (absf(w-tamed)<.01 and w>0. and w<1.):return
	tamed=w
	if game.a_window_shader:game.a_window_shader.set_shader_parameter("room_gain",lerpf(1.,look.window,w))
	for tag in ["a_light","a_soft","a_keys_lit","a_amber","a_const"]:
		var m=game.mats.get(tag)
		if m==null:continue
		if not strips.has(tag):strips[tag]=m.emission_energy_multiplier
		m.emission_energy_multiplier=strips[tag]*lerpf(1.,look.strip,w)
var gate_out=-1.
var ring_fills=[]
## 2c: the open gate throws more blue light. systems.gd sets the energy every frame, so scale what it set.
func gate_light(game,w:float):
	var g=game.gate_glow
	if g.light_energy==gate_out:return
	var base=g.light_energy
	g.light_energy=base*lerpf(1.,look.gate_gain,w)
	gate_out=g.light_energy
## Slice 3d: lit towers throw their colour onto the deck. Six soft lights follow the nearest towers at night;
## each fades out before it moves to another tower, so nothing pops.
const DECK_LIGHTS=6
var deck_pool=[]
var deck_ids=[]
var deck_timer=0.
var deck_want={}
func deck_colour(id:String)->Color:
	var h=float(hash(id)%1000)/1000.
	if h<.62:return Color(1.,.62,.27)
	if h<.74:return Color(1.,.78,.45)
	var a=fmod(h*13.,1.)
	if a<.25:return Color(.1,.9,.85)
	if a<.5:return Color(.62,.38,1.)
	if a<.75:return Color(.45,1.,.42)
	return Color(1.,.3,.55)
## Stand the light out from its own tower, and not against a neighbour's wall (that draws a round hot spot).
func deck_spot(game,id,dir:Vector3)->Vector3:
	var e=game.shell_entries[id]
	var base=maxf(e.half.x,e.half.y)
	var best:Vector3=e.at+dir*(base+9.)
	var room=-INF
	for turn in [0.,.6,-.6,1.2,-1.2]:
		for extra in [9.,6.]:
			var p:Vector3=e.at+dir.rotated(Vector3.UP,turn)*(base+extra)
			var near=INF
			for other in game.shell_entries:
				if other==id:continue
				var o=game.shell_entries[other]
				near=minf(near,maxf(absf(p.x-o.at.x)-o.half.x,absf(p.z-o.at.z)-o.half.y))
			if near>=7.:return p+Vector3(0.,3.2,0.)
			if near>room:
				room=near
				best=p
	return best+Vector3(0.,3.2,0.)
func deck_lights(game,dt:float):
	if deck_pool.is_empty():
		for i in DECK_LIGHTS:
			var l=OmniLight3D.new()
			l.omni_range=34.
			l.omni_attenuation=1.5
			l.light_specular=0.
			l.shadow_enabled=false
			l.light_energy=0.
			l.visible=false
			game.add_child(l)
			deck_pool.append(l)
			deck_ids.append("")
	var night=smoothstep(.3,.9,game.visual_grade)
	deck_timer-=dt
	if deck_timer<=0.:
		deck_timer=.5
		deck_want.clear()
		if night>.01 and game.quality>=1:
			var cp=game.cam.global_position
			var best=[]
			for id in game.shell_entries:
				var e=game.shell_entries[id]
				var d=e.at.distance_to(cp)
				if d<150.:best.append([d,id])
			best.sort()
			for k in mini(DECK_LIGHTS,best.size()):deck_want[best[k][1]]=true
	for i in DECK_LIGHTS:
		var l:OmniLight3D=deck_pool[i]
		var id=deck_ids[i]
		var keep=id!="" and deck_want.has(id)
		if keep:
			l.light_energy=move_toward(l.light_energy,12.0*night,dt*10.)
		else:
			l.light_energy=move_toward(l.light_energy,0.,dt*5.)
			if l.light_energy<=.001:
				l.visible=false
				deck_ids[i]=""
				# take the nearest tower that has no light yet
				for want in deck_want:
					if not deck_ids.has(want):
						var e=game.shell_entries[want]
						var to_cam=(game.cam.global_position-e.at)
						to_cam.y=0.
						l.global_position=deck_spot(game,want,to_cam.normalized())
						l.light_color=deck_colour(str(want))
						deck_ids[i]=want
						l.visible=true
						break
func update(game):
	grade(game)
	deck_lights(game,game.get_process_delta_time())
	var room=chamber(game.cam.global_position-game.A_ROOT)
	gate_light(game,room)
	# Night, gate closed: a little warm light on the ring and columns so they do not vanish.
	var dark=smoothstep(.3,.9,game.visual_grade)*(1.-clampf(game.gate_glow.light_energy/4.,0.,1.))
	for f in ring_fills:f.light_energy=look.ring_fill*dark*room
	var cam=game.cam
	var offset=cam.global_position-game.GATE_POINT
	var weight=(1.-smoothstep(24.,34.,offset.length()))*smoothstep(.05,.4,cam.global_position.y-LEVEL)
	if weight<=.001 or game.quality<2 or offset.y>11.:
		if running:
			game.mats.a_floor.set_shader_parameter("court_weight",0.)
			mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
			running=false
		return
	var e=lens.environment
	e.ambient_light_energy=game.env.ambient_light_energy*1.6
	e.ambient_light_color=game.env.ambient_light_color
	var view=game.get_viewport()
	var screen=Vector2(view.get_texture().get_size())
	var dims=Vector2i(screen*look.mirror[game.quality])
	if dims!=mirror.size:mirror.size=dims
	var eye=cam.global_position
	eye.y=2.*LEVEL-eye.y
	var axis=cam.global_basis
	lens.global_transform=Transform3D(Basis(axis.x.bounce(Vector3.UP),-axis.y.bounce(Vector3.UP),axis.z.bounce(Vector3.UP)),eye)
	lens.fov=cam.fov
	game.mats.a_floor.set_shader_parameter("court_weight",weight)
	if not running:
		mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		running=true
