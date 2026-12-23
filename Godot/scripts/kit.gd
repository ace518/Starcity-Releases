extends Node3D
## Reusable architectural kit. Geometry and its walk constraints share local frames.
const Naming=preload("res://scripts/naming.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const UI_FONT=preload("res://assets/ui.tres")
const TYPE=preload("res://assets/mono.tres")
const DISPLAY=preload("res://assets/display.tres")
static func product_name()->String:
	return str(ProjectSettings.get_setting("application/config/name")).get_slice(" | ",0)
const SEA=-7.4
const DEEP=-19.0
const CROWN=43.0
const PLAYER_RADIUS=0.36
const FACE=Color("#a8ecfe")
const AMBER=Color("#ffce83")
const FLOOR_EPS=.016

const StaticMerge=preload("res://scripts/static_merge.gd")
var combine_details=not OS.get_cmdline_user_args().has("--individual-details")
var mats:Dictionary={}
var meshes:Dictionary={}
var batches:Dictionary={}
var stage:Node3D
var frames:Array[Transform3D]=[]
var parents:Array=[]
var pose=Transform3D.IDENTITY
var obstacles:Array=[]
var regions:Array=[]
var sites:Array=[]
var assemblies:Array=[]
var lamps:Array=[]
var item_count=0
var rnd=RandomNumberGenerator.new()
var cam:Camera3D
var env:Environment
var sun:DirectionalLight3D
var fx_dome:ShaderMaterial
var fx_canopy:MeshInstance3D
var pointer:OmniLight3D
var screen_source:SubViewport
var wall_display:Control
var banners:Array=[]
var test=false
var headless=false
var painting=false
var map_nodes:Dictionary={}
var map_edges:Array=[]
var depth_signs=[]
var decorative_lights=0
var cull_bands=[]
var last_cull=Vector3(9999.,9999.,9999.)
# Only matched near/far shells overlap. Cache their renderers once after
# assembly so movement through a transition never walks the whole scene tree.
var active_blends=[]
func show_between(start_m:float,end_m:float,object:Node3D=null,blend=0.):
	var part:Node3D=stage if object==null else object
	var band=[part,part.global_position,start_m*start_m,end_m*end_m]
	if blend>0.:
		var split=start_m if start_m>0. else end_m
		var near_edge=split-blend
		var far_edge=split+blend
		band[2]=near_edge*near_edge if start_m>0. else 0.
		if start_m==0.:band[3]=far_edge*far_edge
		band.append_array([near_edge,far_edge,[],0.])
	cull_bands.append(band)
	var d=cam.global_position.distance_squared_to(band[1])
	part.visible=d>=band[2] and d<band[3]
func update_blend(band:Array):
	var t=smoothstep(band[4],band[5],cam.position.distance_to(band[1]))
	var fade=1.-t if band[2]>0. else t
	if absf(band[7]-fade)<.001 and fade!=0.:return
	if band[7]==fade:return
	if band[6].is_empty():
		band[6]=band[0].find_children("*","GeometryInstance3D",true,false)
	for visual in band[6]:visual.transparency=fade
	band[7]=fade
func update_culling():
	if last_cull.distance_squared_to(cam.position)<.5625:
		for band in active_blends:update_blend(band)
		return
	last_cull=cam.position
	active_blends.clear()
	for band in cull_bands:
		var d=last_cull.distance_squared_to(band[1])
		var should_show=d>=band[2] and d<band[3]
		if band[0].visible!=should_show:band[0].visible=should_show
		if not should_show or band.size()==4:continue
		if d>=band[4]*band[4] and d<=band[5]*band[5]:
			active_blends.append(band)
			update_blend(band)
		elif band[7]!=0.:update_blend(band)

func rot(a:float)->Basis:
	return Basis(Y,a)
func face(a:float)->Vector3:
	return Vector3(sin(a),0,cos(a))
func xx(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)
func local_frame(p:Vector3,b=0.0)->Transform3D:
	return Transform3D(b if b is Basis else rot(b),p)
func here(p:Vector3)->Vector3:
	return stage.global_transform*(pose*p)
func push(p:Vector3,b=0.0):
	frames.append(pose)
	pose=pose*local_frame(p,b)
func pop():
	pose=frames.pop_back()
# One WebGL material per set of maps. Each triangle carries a palette
# offset so metal, grain, colour, normal strength and tiling stay independent.
var web_finish={}
var web_tables={}
func web_register_finish(tag:String,source:String,m:ShaderMaterial,colour:Color,values:Array):
	if not OS.has_feature("web") or not (tag.begins_with("a_") or tag.begins_with("j_")):return
	if tag in ["a_floor","a_wall"] or source not in ["patina","calcite","aggregate","hide"]:return
	var key="web_stack_"+source
	if not web_tables.has(key):
		var table=PackedVector4Array()
		table.resize(96)
		web_tables[key]=[table,0]
		var surface_mat=ShaderMaterial.new()
		surface_mat.shader=preload("res://shaders/stack.gdshader")
		for uniform_name in ["base_tex","arm_tex","fine_tex"]:
			surface_mat.set_shader_parameter(uniform_name,m.get_shader_parameter(uniform_name))
		mats[key]=surface_mat
	var data=web_tables[key]
	var idx:int=data[1]
	if idx>=96:return
	var tint=colour
	data[0][idx]=Vector4(tint.r,tint.g,tint.b,values[0])
	data[0][idx+1]=Vector4(values[1],values[2],values[3],values[4])
	data[0][idx+2]=Vector4(values[5],values[6],0.,0.)
	mats[key].set_shader_parameter("palette",data[0])
	web_finish[tag]=[key,idx]
	data[1]+=3
func surface(tag:String,source:String,color:String,size_m:float,gain:float,grain:float,rgh:float,metal:float,relief:float,neutral=.7,submerged=false):
	var m=ShaderMaterial.new()
	m.shader=preload("res://shaders/surface.gdshader")
	m.set_shader_parameter("base_tex",load("res://assets/"+source+"_color.jpg"))
	m.set_shader_parameter("fine_tex",load("res://assets/"+source+"_n.jpg"))
	m.set_shader_parameter("arm_tex",load("res://assets/"+source+"_arm.jpg"))
	m.set_shader_parameter("pigment",Color(color))
	m.set_shader_parameter("tiles",1.0/size_m)
	m.set_shader_parameter("gain",gain)
	m.set_shader_parameter("grain",grain)
	m.set_shader_parameter("gloss",rgh)
	m.set_shader_parameter("metal",metal)
	m.set_shader_parameter("relief",relief)
	m.set_shader_parameter("neutral",neutral)
	m.set_shader_parameter("submerged",submerged)
	mats[tag]=m
	if not submerged:web_register_finish(tag,source,m,Color(color),[1./size_m,gain,grain,rgh,metal,relief,neutral])
# Only constant emitters. Keep animated signals and individual controls separate.
var web_lamp_palette=PackedVector4Array()
var web_lamp_slots={}
func glow(tag:String,color:String,energy:float):
	if OS.has_feature("web") and tag in ["j_warm","j_lamp","j_led","j_day","j_orange","j_guide","j_flight_blue","j_low"]:
		var key="web_stack_lamps"
		if not mats.has(key):
			web_lamp_palette.resize(24)
			var lamp=ShaderMaterial.new()
			lamp.shader=preload("res://shaders/lamps.gdshader")
			mats[key]=lamp
		if not web_lamp_slots.has(tag):web_lamp_slots[tag]=web_lamp_slots.size()
		var slot:int=web_lamp_slots[tag]
		var c=Color(color)
		web_lamp_palette[slot]=Vector4(c.r,c.g,c.b,energy)
		mats[key].set_shader_parameter("palette",web_lamp_palette)
		web_finish[tag]=[key,slot]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)*.28
	m.emission_enabled=true
	m.emission=Color(color)
	m.emission_energy_multiplier=energy
	m.roughness=.22
	mats[tag]=m
	return m
func plain(tag:String,color:String,rough=.5,metal=.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=rough
	m.metallic=metal
	mats[tag]=m
func glass(tag:String,color:String,density:float,edge=.32):
	var m=ShaderMaterial.new()
	m.shader=preload("res://shaders/glass.gdshader")
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("density",density)
	m.set_shader_parameter("edge",edge)
	mats[tag]=m
func energy(tag:String,color:String,flux:float,mode=0.):
	var m=ShaderMaterial.new()
	m.shader=preload("res://shaders/energy.gdshader")
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("flux",flux)
	m.set_shader_parameter("mode",mode)
	mats[tag]=m
	return m
func palette():
	rnd.seed=791345
	surface("court_paving","aggregate","8b8980",5.12,5.18,.38,.5,.2,.1,.93)
	surface("hall_paving","calcite","854e39",3.93,2.41,.65,.292,.24,.129,.84)
	surface("gallery_paving","aggregate","576665",5.12,5.18,.38,.3,.27,.1,.93)
	surface("bay_deck","aggregate","353642",4.57,5.7,.52,.262,.39,.095,.89)
	surface("atrium_pier","calcite","435858",4.84,2.45,.49,.623,.12,.117,.91)
	surface("claret","burl","68382b",1.83,10.64,.67,.38,.19,.221,.62)
	surface("aged_trim","patina","8e6748",2.5,2.47,.39,.44,.69,.132,.76)
	glow("opal_slot","ffe8cc",1.96)
	for floor_id in ["court_paving","hall_paving","gallery_paving"]:
		mats[floor_id].set_shader_parameter("deck_finish",2. if floor_id=="court_paving" else 1.)
	surface("chalk","calcite","f7f3e3",2.65,2.48,.96,.42,.06,.68,.80)
	surface("lime","ashlar","f4e8d3",5.3,2.62,.98,.67,.015,.42,.77)
	surface("old","aggregate","a5a199",5.12,5.18,.55,.72,.06,.45,.93,true)
	mats.old.set_shader_parameter("panel_seams",1.)
	surface("basalt","aggregate","616b78",3.7,6.2,.90,.42,.15,.44,.9)
	surface("tile","aggregate","a5b1b3",5.12,5.18,.38,.3,.16,.1,.93)
	surface("ebony","aggregate","273344",3.2,6.4,.81,.26,.2,.32,.92)
	surface("cliff","schist","b6adaa",6.7,8.2,.99,.76,.04,1.25,.41,true)
	surface("coal","rhyolite","79838a",4.3,35.,.99,.59,.10,.93,.67,true)
	surface("sand","shoal","dcd3bb",5.,3.5,.97,.75,.01,.76,.52,true)
	surface("brass","patina","eeb66d",1.64,2.9,.53,.38,.76,.32,.68)
	surface("gold","patina","ffdd97",1.46,2.9,.25,.25,.79,.13,.88)
	surface("copper","patina","b7714d",1.44,2.7,.63,.38,.67,.35,.76)
	surface("oxide","patina","537e80",2.25,3.0,.58,.45,.58,.51,.92)
	surface("alloy","patina","788e9e",1.58,2.7,.52,.34,.7,.25,.89)
	surface("silver","patina","acbfc0",3.49,2.44,.43,.33,.64,.196,.92)
	surface("brilliant","patina","e2e4d7",3.61,2.41,.501,.316,.54,.279,.917)
	surface("steel","patina","303e50",1.88,2.68,.48,.37,.67,.23,.86)
	surface("plate","brushed","8e989d",1.7,15.,.94,.47,.6,.56,.9)
	surface("linen","twill","efe7d6",.46,2.38,.82,.74,.0,.7,.90)
	surface("quilt","twill","3a7f90",.45,2.21,.87,.78,.0,.71,.82)
	surface("red","twill","af482f",.58,2.3,.84,.65,.06,.62,.98)
	surface("wood","burl","cc8a58",1.88,16.,.96,.43,.08,.52,.38)
	surface("hide","hide","63382f",.89,19.,.66,.53,.0,.42,.72)
	surface("navy","hide","243649",.79,21.,.55,.42,.15,.43,.97)
	surface("ivory","calcite","e0e5de",1.7,2.44,.21,.29,.23,.28,.85)
	plain("void","091422",.36,.26)
	plain("charcoal","17222c",.68,.1)
	plain("rubber","0c141d",.9)
	plain("leaf","52814f",.57)
	plain("fern","90ae58",.59)
	plain("reef","f66d43",.66)
	plain("rose","e88e8d",.61)
	plain("kelp","387754",.58)
	plain("cargo","6b7861",.47,.39)
	plain("tangerine","d2742e",.42,.4)
	glow("azure","2cbfff",2.15)
	glow("ice","83edff",3.2)
	glow("dim","439fc9",.92)
	glow("sun","ffb865",2.3)
	glow("honey","ffdd9c",3.5)
	glow("amber","ff780e",2.46)
	glow("citrine","ffbc21",5.)
	glow("mint","63ffc4",1.94)
	glow("violet","a69fff",2.32)
	glow("rose_light","ff6542",1.85)
	glow("standby","284d63",.79)
	glass("glass","6cbbca",.115)
	for pair in [["hallit","ffbd78"],["hallblue","8aceff"]]:
		glass(pair[0],"83b1bd",.102,.275)
		mats[pair[0]].set_shader_parameter("bounced",Color(pair[1]))
	var lantern=ShaderMaterial.new()
	lantern.shader=preload("res://shaders/lantern.gdshader")
	mats["lantern"]=lantern
	glass("tint","10536e",.33,.43)
	glass("topaz","e89430",.65,.28)
	glass("aqua","24a9bc",.57,.24)
	glass("cobalt","164697",.63,.24)
	energy("mist","57dcff",.37)
	energy("beam","4edaff",2.15,1.)
	energy("plasma","ffc136",2.6,1.)
	energy("shafts","58ddff",.23)
	surface("verdigris","patina","37716d",3.8,2.62,.84,.452,.61,.37,.52)
	surface("bronze","patina","956348",2.7,2.74,.69,.41,.657,.361,.71)
	surface("gunmetal","aggregate","2c3642",4.62,5.68,.68,.38,.486,.28,.89)
	surface("granite","aggregate","494950",2.76,6.36,.761,.313,.28,.226,.87)
	surface("mist_stone","calcite","a9a091",2.87,2.47,.88,.43,.18,.55,.84)
	for spec in [["amberglass","ffab44","244b5c",1.17],["blueglass","68d4fb","182f5e",1.21],["greenlight","efc064","224343",.88]]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://shaders/leadlight.gdshader")
		m.set_shader_parameter("patina",load("res://assets/swell.res"))
		m.set_shader_parameter("base",Color(spec[2]))
		m.set_shader_parameter("luminous",Color(spec[1]))
		m.set_shader_parameter("intensity",spec[3])
		mats[spec[0]]=m
	var contact=ShaderMaterial.new()
	contact.shader=preload("res://shaders/contact.gdshader")
	contact.render_priority=-2
	mats["footing"]=contact
	primitive_library()

func primitive_library():
	var unit=BoxMesh.new()
	unit.size=Vector3.ONE
	meshes["box"]=unit
	meshes["edge"]=beveled(.041)
	meshes["soft"]=beveled(.145)
	for n in [4,6,8,10,12,16,24,32,48,64,96]:
		var shape=CylinderMesh.new()
		shape.height=1.
		shape.radial_segments=n
		shape.rings=0
		meshes["c"+str(n)]=shape
	var ball=SphereMesh.new()
	ball.radius=.5
	ball.height=1.
	ball.radial_segments=12
	ball.rings=6
	meshes["sphere"]=ball
	var bud=SphereMesh.new()
	bud.radius=.5
	bud.height=1.
	bud.radial_segments=7
	bud.rings=2
	meshes["bud"]=bud
	var plane=QuadMesh.new()
	plane.size=Vector2.ONE
	meshes["panel"]=plane

func add_face(t:SurfaceTool,points:Array,n:Vector3):
	var flip:bool=(points[1]-points[0]).cross(points[2]-points[0]).dot(n)>0.
	for i in range(1,len(points)-1):
		for j in ([0,i+1,i] if flip else [0,i,i+1]):
			t.set_normal(n.normalized())
			t.add_vertex(points[j])
func beveled(b:float)->ArrayMesh:
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w=.5-b
	var axes=[X,Y,Z]
	for i in 3:
		var a:Vector3=axes[i]
		var u:Vector3=axes[(i+1)%3]
		var v:Vector3=axes[(i+2)%3]
		for s in [-1.,1.]:
			var p=a*.5*s
			add_face(t,[p-u*w-v*w,p+u*w-v*w,p+u*w+v*w,p-u*w+v*w],a*s)
			for k in [-1.,1.]:
				var q=a*(w*s)+u*(w*k)
				add_face(t,[q+a*s*b-v*w,q+a*s*b+v*w,q+u*k*b+v*w,q+u*k*b-v*w],a*s+u*k)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			for k in [-1.,1.]:
				var corner=Vector3(i,j,k)
				var p=corner*w
				add_face(t,[p+X*b*i,p+Y*b*j,p+Z*b*k],corner)
	t.index()
	return t.commit()

func start(title:String,at=O,b=0.):
	flush()
	assert(frames.is_empty())
	pose=Transform3D.IDENTITY
	stage=Node3D.new()
	stage.name=title
	add_child(stage)
	stage.transform=local_frame(at,b)
	assemblies.append(stage)
	if " • " in title and not title.ends_with("shaft") and not title.begins_with("Fathom • kelp"):show_between(0.,68.)
	if " — " in title:show_between(0.,108.)

func child(title:String,at=O,b=0.)->Node3D:
	flush()
	var next=Node3D.new()
	next.name=title
	stage.add_child(next)
	next.transform=pose*local_frame(at,b)
	parents.append([stage,pose])
	stage=next
	pose=Transform3D.IDENTITY
	return next
func end_child():
	flush()
	var pair=parents.pop_back()
	stage=pair[0]
	pose=pair[1]
var packed_codes={}
func flush():
	if combine_details:StaticMerge.run(self)
	for k in batches:
		var rows:Array=batches[k]
		var mesh_key:String=k.get_slice(":",0)
		var mat_key:String=k.get_slice(":",1)
		var unit:Mesh=meshes[mesh_key]
		var visual:GeometryInstance3D
		if rows.size()==1:
			var m=MeshInstance3D.new()
			m.mesh=unit
			m.transform=rows[0]
			visual=m
		else:
			var field=MultiMesh.new()
			field.transform_format=MultiMesh.TRANSFORM_3D
			field.mesh=unit
			var codes:PackedByteArray=packed_codes.get(k,PackedByteArray())
			field.use_custom_data=not codes.is_empty()
			field.instance_count=rows.size()
			for i in codes.size():field.set_instance_custom_data(i,Color(float(codes[i]),0.,0.,0.))
			for j in rows.size():
				field.set_instance_transform(j,rows[j])
			var inst=MultiMeshInstance3D.new()
			inst.multimesh=field
			visual=inst
		visual.material_override=mats[mat_key]
		visual.name=mat_key+"_"+str(item_count)
		item_count+=rows.size()
		stage.add_child(visual)
		if k.ends_with(":0"):
			visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k.ends_with(":4"):
			visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visual.visibility_range_end=76.
			visual.visibility_range_end_margin=6.
		if k.ends_with(":2"):
			visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			visual.visibility_range_end=37.
			visual.visibility_range_end_margin=5.
	packed_codes.clear()
	batches.clear()
func shape(kind:String,p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	var k=kind+":"+mat+":"+str(sh)
	if not batches.has(k): batches[k]=[]
	batches[k].append(pose*local_frame(p,b).scaled_local(sz))
func box(p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	shape("box",p,sz,mat,b,sh)
func shade(p:Vector3,w:float,d:float,angle=.0):
	shape("panel",p+.017*Y,Vector3(w,d,1.),"footing",rot(angle)*Basis(X,-PI/2.),2)
func slab(p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	# Thin inlays have sub-millimetre profiles and can share the adjacent
	# plain faces' batch. Keep large handles and visible broad bevels.
	var s=sz.abs()
	var narrow=s[s.min_axis_index()]<.084 and s[s.max_axis_index()]<1.26
	shape("box" if narrow else "edge",p,sz,mat,b,sh)
func pad(p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	shape("soft",p,sz,mat,b,sh)
func ball(p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	var small=sz.max_axis_index()
	shape("bud" if sz[small]<=.22 or mat=="kelp" else "sphere",p,sz,mat,b,sh)
# Inside the surface chambers large round props are cut to eight facets.
func in_room(p:Vector3)->bool:
	if stage==null:return false
	var at=here(p)
	if at.y< -1. or at.y>20.:return false
	for q in [Vector3(0,0,0),Vector3(-38,0,0),Vector3(38,0,0),Vector3(-38,0,32),Vector3(38,0,32),Vector3(-38,0,-38),Vector3(38,0,-38)]:
		if Vector2(at.x-q.x,at.z-q.z).length_squared()<144.:return true
	return false
func disk(p:Vector3,r:float,h:float,mat:String,n=32,b=0.,sh=1):
	if r<.188:n=mini(n,12)
	elif r<.53:n=mini(n,16)
	if r>=.53 and in_room(p):n=mini(n,8)
	shape("c"+str(n),p,Vector3(2.*r,h,2.*r),mat,b,sh)
func taper(p:Vector3,r1:float,r2:float,h:float,mat:String,n=8,b=0.,sh=1):
	var r=maxf(r1,.00001)
	var key="fr"+str(n)+"_"+str(snappedf(r2/r,.001))
	if not meshes.has(key):
		var c=CylinderMesh.new()
		c.bottom_radius=.5
		c.top_radius=r2/r*.5
		c.height=1.
		c.radial_segments=n
		c.rings=0
		meshes[key]=c
	shape(key,p,Vector3(2.*r,h,2.*r),mat,b,sh)
func torus(p:Vector3,r:float,t:float,mat:String,b=0.,sh=0,steps=64):
	if r>=.53 and in_room(p):steps=mini(steps,8)
	if r<.132:steps=mini(steps,12)
	elif r<.33:steps=mini(steps,16)
	elif r<1.:steps=mini(steps,28)
	var ratio=snappedf(t/r,.0005)
	var key="tor"+str(steps)+"_"+str(ratio)+("t" if ratio*r<.021 else "")
	if not meshes.has(key):
		var m=TorusMesh.new()
		m.inner_radius=1.-ratio
		m.outer_radius=1.+ratio
		m.rings=steps
		m.ring_segments=5 if ratio*r<.021 else 6
		meshes[key]=m
	shape(key,p,Vector3.ONE*r,mat,b,sh)
func axis_line(a:Vector3,b:Vector3,front=Z)->Basis:
	var v=(b-a).normalized()
	var s=v.cross(front)
	if s.length_squared()<.00001:s=v.cross(X)
	s=s.normalized()
	return Basis(s,v,s.cross(v).normalized())
func stick(a:Vector3,b:Vector3,width:float,depth:float,mat:String,sh=1,front=Z):
	if a.distance_squared_to(b)<.0000001:return
	box((a+b)*.5,Vector3(width,a.distance_to(b)+.002,depth),mat,axis_line(a,b,front),sh)
func rod(a:Vector3,b:Vector3,r:float,mat:String,sh=1,n=8):
	if a.distance_squared_to(b)<.0000001:return
	disk((a+b)*.5,r,a.distance_to(b),mat,n,axis_line(a,b),sh)
func unique(mesh:Mesh,p:Vector3,material:Material,b=0.,casts=false)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=material
	m.transform=pose*local_frame(p,b)
	if not casts:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(m)
	return m

func text3(s:String,p:Vector3,size:float,color=FACE,b=0.,font=UI_FONT,reach=32.)->Label3D:
	var l=Label3D.new()
	l.font=font
	l.font_size=64
	l.pixel_size=size/64.
	l.outline_size=3
	l.outline_modulate=Color(.01,.04,.07,.87)
	l.text=s
	l.modulate=color
	l.shaded=false
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.transform=pose*local_frame(p,b)
	l.visibility_range_end=reach
	l.visibility_range_end_margin=3.
	l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(l)
	return l
func light(p:Vector3,color:String,power:float,r:float,shadow=false,fade=45.)->OmniLight3D:
	var f=OmniLight3D.new()
	f.transform=pose*local_frame(p)
	f.light_color=Color(color)
	f.light_energy=power
	f.omni_range=r
	f.omni_attenuation=1.38
	f.light_size=.032
	f.shadow_enabled=shadow
	f.light_specular=.19
	f.distance_fade_enabled=true
	f.distance_fade_begin=fade
	f.distance_fade_length=12.
	stage.add_child(f)
	lamps.append(f)
	return f

func barrier(p:Vector3,sx:float,sz:float,a=0.,circle=false,h=3.):
	var tr:Transform3D=stage.global_transform*pose*local_frame(p,a)
	obstacles.append([xx(tr.origin),xx(tr.basis.x).normalized(),xx(tr.basis.z).normalized(),sx*.5,sz*.5,tr.origin.y,circle,h])
func round_stop(p:Vector3,r:float,h=3.):
	barrier(p,2*r,2*r,0.,true,h)
func site(tag:String,p:Vector3,caption:String,rad=.95,reach=3.7,normal=O,display_id=-1):
	# Display props keep geometry and telemetry but never enter the interaction list.
	# Some builders attach local metadata to the returned dictionary.
	if tag in ["sensor","archive","plotter","specimen"]:return {}
	var a=here(p)
	var n=stage.global_basis*pose.basis*normal
	sites.append({"tag":tag,"at":a,"name":caption,"radius":rad,"reach":reach,"normal":n,"panel":display_id})
	return sites.back()
func location(key:String,title:String,at:Vector3,r:float,blurb:String,sides=16):
	regions.append({"id":key,"title":title,"at":at,"r":r,"blurb":blurb,"sides":sides})
	map_nodes[key]=regions.back()
func outside_link(a:String,b:String):
	map_edges.append([a,b,true])
func link(a:String,b:String):
	map_edges.append([a,b])
