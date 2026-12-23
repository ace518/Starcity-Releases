extends "res://scripts/kit.gd"

var kelp_nodes:Array=[]
var shaft_fx:Array=[]
var sky_shader:ShaderMaterial
var sea_surface:MeshInstance3D
var grade_step=-1
var window_lights=[]
var ground_spill=[]
var sun_receivers:Array=[]
var sun_reach:=90.
var sun_weight:=1.0

func apply_sun_range():
	var fade=Vector2(sun_reach,sun_weight)
	for m in sun_receivers:m.set_shader_parameter("sun_blend",fade)

func ground_light(p:Vector3,power:float,warm:bool):
	if absf(p.y)<9.1:ground_spill.append([xx(p),power,warm])
func build_lightmap():
	# A broad footprint per real window, quayside marker and streetlight.
	# This survives hardware light culling in the overhead chair and fly-through.
	var im=Image.create(1024,1024,false,Image.FORMAT_RG8)
	for l in ground_spill:
		var c:Vector2=l[0]*(1024./1664.)+Vector2(512.,512.)
		var r=maxi(3,ceili(l[1]*.68))
		var origin=Vector2i(c)
		var k=Color(.612,.0,0.) if l[2] else Color(.0,.557,.0)
		for y in range(maxi(0,origin.y-r),mini(1024,origin.y+r+1)):
			for x in range(maxi(0,origin.x-r),mini(1024,origin.x+r+1)):
				var s=maxf(0.,1.-c.distance_squared_to(Vector2(x,y))/float(r*r))
				if s>0.:im.set_pixel(x,y,im.get_pixel(x,y)+k*s*s*s)
	im.generate_mipmaps()
	ground_spill.clear()
	var field=load("res://assets/daylight.res")
	sun_receivers=[mats.apron,sea_surface.material_override]
	for m in mats.values():
		if m is ShaderMaterial and m.shader in [preload("res://shaders/surface.gdshader"),preload("res://shaders/stack.gdshader")]:
			sun_receivers.append(m)
	for id in ["bk_titanium","bk_pewter","bk_patina","bk_bronze"]:
		sun_receivers.append(mats[id])
	if mats.has("bk_packed"):sun_receivers.append(mats.bk_packed)
	for m in sun_receivers:m.set_shader_parameter("sun_heights",field)
	apply_sun_range()
	var lighting=ImageTexture.create_from_image(im)
	mats.apron.set_shader_parameter("footprints",lighting)
	sea_surface.material_override.set_shader_parameter("footprints",lighting)
func spill(p:Vector3,bright:bool,r:float):
	var bulb=light(p,"ffd199" if bright else "98d5ff",.52,r,false,78.)
	bulb.light_specular=.06
	window_lights.append(bulb)
	ground_light(here(p),r+.32,bright)
func set_evening(t:float):
	var level=roundi(t*144.)
	if level==grade_step:return
	grade_step=level
	var v=level/144.
	sun_weight=1.-smoothstep(.0,.92,v)*.912
	apply_sun_range()
	sky_shader.set_shader_parameter("night",v)
	sea_surface.material_override.set_shader_parameter("night",v)
	for id in ["lantern","hallblue","hallit","apron"]:mats[id].set_shader_parameter("night",v)
	for light_node in window_lights:light_node.light_energy=.54+v*5.81
	sun.light_color=Color("fff2dc").lerp(Color("aacdff"),v)
	sun.look_at(Vector3(.712,-lerpf(.612,.336,v),-.347),Y)
	env.ambient_light_color=(Color("c3d3dd") if OS.has_feature("web") else Color("acccea")).lerp(Color("7da7dd"),v)
	env.glow_intensity=.44+.46*v
	env.glow_hdr_threshold=1.2-.58*v
	env.tonemap_exposure=.91+.102*v
var reefs:Node3D

func atmosphere():
	start("Firmament")
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_256
	sky_shader=ShaderMaterial.new()
	sky_shader.shader=preload("res://shaders/horizon.gdshader")
	sky_shader.set_shader_parameter("radiance_map",load("res://assets/high_sea.hdr"))
	sky.sky_material=sky_shader
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.53
	env.ambient_light_color=Color("acccea")
	env.ambient_light_energy=.5
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.91
	env.tonemap_white=6.8
	env.ssao_enabled=true
	env.ssao_radius=1.23
	env.ssao_intensity=3.
	env.ssao_power=1.53
	env.ssao_detail=.72
	env.ssao_light_affect=.52
	env.glow_enabled=true
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_strength=.88
	env.glow_intensity=.44
	env.glow_hdr_threshold=1.2
	env.glow_hdr_scale=1.32
	env.glow_bloom=.019
	env.fog_enabled=true
	env.fog_light_color=Color("a6cada")
	env.fog_density=.00135
	env.fog_light_energy=.67
	env.fog_sun_scatter=.3
	env.fog_sky_affect=0.
	env.fog_aerial_perspective=.53
	var layer=WorldEnvironment.new()
	layer.environment=env
	add_child(layer)
	sun=DirectionalLight3D.new()
	sun.light_color=Color("ffedce")
	sun.light_energy=1.83
	sun.light_angular_distance=.83
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance=156
	sun.directional_shadow_split_1=.084
	sun.directional_shadow_split_2=.209
	sun.directional_shadow_split_3=.478
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=.026
	sun.shadow_normal_bias=.96
	sun.shadow_blur=1.24
	stage.add_child(sun)
	sun.look_at(Vector3(.712,-.612,-.347),Y)
	var globe=SphereMesh.new()
	globe.radial_segments=112
	globe.rings=54
	globe.radius=911.
	globe.height=1822.
	fx_dome=ShaderMaterial.new()
	fx_dome.shader=preload("res://shaders/shield.gdshader")
	var canopy=unique(globe,Vector3(0.,SEA,0.),fx_dome)
	fx_canopy=canopy
	canopy.scale.y=.535
	fx_dome.render_priority=45
	var ocean=PlaneMesh.new()
	ocean.size=Vector2(600.,600.)
	ocean.subdivide_width=127
	ocean.subdivide_depth=127
	var tide=ShaderMaterial.new()
	tide.shader=preload("res://shaders/ocean.gdshader")
	tide.set_shader_parameter("swell",load("res://assets/swell.res"))
	sea_surface=unique(ocean,Vector3(0,SEA,24),tide)
	sea_surface.custom_aabb=AABB(Vector3(-45900.,-.86,-45900.),Vector3(91800.,1.72,91800.))
	# The abyss is continuous below the suspension rock and visible from Fathom.
	disk(Vector3(0,-36,20),265.,2.,"sand",64,0.,0)

func boulder_mesh(k:int):
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise=FastNoiseLite.new()
	noise.seed=67228+k*38
	noise.frequency=1.7
	noise.fractal_octaves=4
	var rows:Array=[]
	var cuts=[21,16,9,7,9][k]
	for m in range(cuts+1):
		var v=PI*float(m)/cuts
		var row=PackedVector3Array()
		for j in range(cuts*2):
			var u=PI*j/cuts
			var a=Vector3(sin(u)*sin(v),cos(v),cos(u)*sin(v))
			var f=noise.get_noise_3dv(a)
			var point=a*(1.0+.32*f)
			point.y=clampf(point.y*1.16,-.96,.88)+.078*f+.042*sin(a.x*7.+a.z*3.)
			point.x+=.19*point.y
			row.append(point)
		rows.append(row)
	for m in cuts:
		for j in range(cuts*2):
			var i=(j+1)%(cuts*2)
			for tri in [[rows[m][j],rows[m+1][j],rows[m][i]],[rows[m][i],rows[m+1][j],rows[m+1][i]]]:
				var n:Vector3=(tri[1]-tri[0]).cross(tri[2]-tri[0])
				if n.length_squared()<1e-11:continue
				if n.dot(tri[0])<0:
					n=-n
					tri.reverse()
				for h in [0,2,1]:
					t.set_normal(n.normalized().lerp(tri[h].normalized(),.49).normalized())
					t.add_vertex(tri[h])
	t.index()
	meshes["reef"+str(k)]=t.commit()

func island(at:Vector3,rx:float,rz:float,amplitude:float,count:int):
	shape("reef0",at,Vector3(rx,amplitude,rz),"cliff",0.,1)
	for j in count:
		var a=TAU*j/count+rnd.randf_range(-.04,.04)
		var s=rnd.randf_range(.69,1.04)
		var r=rnd.randf_range(.1,.3)*minf(rx,rz)
		var p=Vector3(rx*sin(a)*s,-amplitude*.24+amplitude*rnd.randf_range(0.,.31),rz*cos(a)*s)+at
		var hh=rnd.randf_range(.39,.92)*amplitude
		shape("reef"+str(rnd.randi_range(1,4)),p,Vector3(r,hh,r*.93),"cliff" if j%3 else "coal",a)
		for i in 3:
			var rr=rnd.randf_range(.12,.57)*r
			shape("reef3",p+face(a+i*.56-.62)*r*.98-Y*hh*.16,Vector3(rr,hh*rnd.randf_range(.38,1.04),rr),"coal" if i==1 else "cliff",a)
func seamount():
	start("The foundation rock")
	# A submerged object only visible through the Fathom galleries and from the water.
	show_between(0.,156.)
	for j in 5:boulder_mesh(j)
	island(Vector3(-8.,-13.7,1.3),24.,31.,12.6,42)
	island(Vector3(-38.,-13.4,4.1),15.8,48.,12.3,30)
	island(Vector3(.3,-11.6,32.),17.,16.,10.,24)

func corallite(p:Vector3,oo:Vector3,sz:float,depth:int,mat):
	var tip=p+oo*sz
	rod(p,tip,sz*.095,mat,0,4 if depth<2 else 6)
	if depth>0:
		for j in 2:
			var aug=Vector3((j*2-1)*rnd.randf_range(.24,.68),.2,rnd.randf_range(-.27,.27))
			corallite(tip,(oo+aug).normalized(),sz*rnd.randf_range(.54,.83),depth-1,mat)
	else:
		ball(tip,Vector3.ONE*sz*.24,"rose",0.,0)

func bed():
	start("Fathom • kelp forest")
	reefs=stage
	for p in [Vector3(38,DEEP,0),Vector3(38,DEEP,29),Vector3(38,DEEP,-30)]:
		for j in 24:
			var a=j*TAU/24.
			if absf(cos(a))>.88 or absf(sin(a))>.93:continue
			var r=rnd.randf_range(16.5,23.5)
			var root=p+face(a)*r
			var h=rnd.randf_range(9.2,16.6)
			var w=rnd.randf_range(2.2,4.5)
			shape("reef2",root-14.*Y,Vector3(w,h,w),"cliff",a,0)
			for k in 4:
				var s=root-Y*(14.9-.77*h)+face(a+1.57)*rnd.randf_range(-.72,.72)
				push(s,a+.32*k)
				corallite(O,Y,rnd.randf_range(.54,1.27),3,"reef" if j%2 else "rose")
				for m in 6:
					ball(Vector3(.53*cos(m),.73,.57*sin(m)),Vector3(.19,2.7,.08),"kelp",rot(float(m))*Basis(X,.51),0)
				pop()
			for k in 2:
				var q=root+Y*1.42+face(a+1.57)*rnd.randf_range(-2.4,2.4)
				taper(q,.69,.14,24.,"shafts",12,Basis(Z,.35),0)
	for i in 90:
		var p=Vector3(rnd.randf_range(12.,86.),-33,rnd.randf_range(-66.,66.))
		var r=rnd.randf_range(1.,3.)
		shape("reef3",p,Vector3(r,r*1.6,r),"coal",float(i),0)
	flush()
