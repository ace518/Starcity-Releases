extends "res://scripts/skyline.gd"

const DOOR=4.48
const CONTROL=Vector3(0,0,0)
const PLAZA=Vector3(0,0,31.5)
const CORE=Vector3(-38,0,0)
const TRANSIT=Vector3(38,0,0)
const GATE=Vector3(0,0,-38)
const WEST=Vector3(-38,0,32)
const EAST=Vector3(38,0,32)
const LIBRARY=Vector3(-38,0,-38)
const MED=Vector3(38,0,-38)
const DROP=Vector3(63,0,0)
const COMMAND=Vector3(38,DEEP,0)
const STORAGE=Vector3(38,DEEP,29)
const GARDEN=Vector3(38,DEEP,-30)
const SKY=Vector3(0,CROWN,0)
const RISE=Vector3(-15,0,-15)
const GLYPH_POINTS=[Vector2(-.35,-.5),Vector2(.0,-.5),Vector2(.35,-.5),Vector2(-.35,0.),Vector2(0.,0.),Vector2(.35,0.),Vector2(-.35,.5),Vector2(0.,.5),Vector2(.35,.5)]
const RUNES=["16363452","01214778","062845","200637","170538","024647","02867514","025438","60428837","063548","047582","213670","638028","160258","317482","014763","081762","623314","174502","650182","067525","068157","032517","264680"]
# --- Slice 4: early-building skin. Only active between skin_on=true/false (round chambers, district halls).
# New material names only; the shared names (steel, brass, gold ...) are never recoloured.
const S4_SKIN={
	"atrium_pier":"s4_ti","chalk":"s4_ti","lime":"s4_ti","silver":"s4_ti","brilliant":"s4_ti","verdigris":"s4_ti","ivory":"s4_ti","mist_stone":"s4_ti",
	"basalt":"s4_pewter","oxide":"s4_pewter","alloy":"s4_pewter","gunmetal":"s4_pewter","granite":"s4_pewter","old":"s4_pewter","tile":"s4_pewter",
	"claret":"s4_bronze","aged_trim":"s4_bronze","brass":"s4_bronze","gold":"s4_bronze","copper":"s4_bronze","bronze":"s4_bronze",
	"steel":"s4_dark","ebony":"s4_dark","void":"s4_dark",
	"glass":"s4_glass","hallit":"s4_glass","hallblue":"s4_glass","topaz":"s4_bronze","aqua":"s4_bronze","cobalt":"s4_glass","tint":"s4_glass","amberglass":"s4_glass","blueglass":"s4_glass","greenlight":"s4_glass",
	"lantern":"s4_lantern"}
const S4_SEAMS=["azure","ice","dim","sun","honey","mint","violet","amber","citrine","rose_light","opal_slot","standby"]
const S4_SEAM_COLOUR={"ice":"58b4e8","sun":"f29440","mint":"48cf9c","violet":"9478f0","azure":"3f93e0","honey":"eab14e"}
# Night fill per metal (linear light): neutral blue-grey, about tower armour on screen.
const S4_FILL={"s4_ti":Vector3(.0139,.0219,.0318),"s4_pewter":Vector3(.0120,.0189,.0273),"s4_bronze":Vector3(.0165,.0154,.0172),"s4_dark":Vector3(.0076,.0120,.0175)}
# Halls: the walls take the light tower metal, the dark trim stays for the deep base courses.
const S4_HALL={"steel":"s4_ti","oxide":"s4_ti","alloy":"s4_ti","verdigris":"s4_ti","gunmetal":"s4_pewter","ebony":"s4_pewter"}
# The towers' brushed armour (skyline_blocks.gd BK_SHADER) without their glazing: same textures, tint family,
# metal, roughness and floor-pitch panel joints, with the stain and relief variation damped.
const S4_METAL="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
uniform vec3 tint:source_color;
uniform sampler2D plate:source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust:filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pressed:hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night=0.;
uniform vec3 fill=vec3(0.);
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float band(float f,float a,float b,float w){ return smoothstep(a-w,a+w,f)-smoothstep(b-w,b+w,f); }
void fragment(){
	vec3 n=normalize(wn);
	float side=1.-smoothstep(.47,.76,abs(n.y));
	float u=dot(wp.xz,normalize(vec2(-n.z,n.x)+vec2(1e-5,0.)));
	float v=wp.y;
	vec2 metal_uv=mix(wp.xz,vec2(u,v),side)*.145;
	float relief=mix(.45,texture(rust,metal_uv*.718).g,.22);
	float stain=mix(.2,dot(texture(plate,metal_uv).rgb,vec3(.4,.45,.15)),.3);
	float row=(v-5.2)/3.15;
	float wv=fwidth(row)+.0001;
	float col=u/2.6;
	float wu=fwidth(col)+.0001;
	float vis=(1.-smoothstep(.06,.25,max(wu,wv)))*side;
	float block=hash(vec2(floor(u/5.2),floor(row*.5))+floor(n.xz*10.));
	float seam=max(band(fract(row),.02,.032,wv),band(fract(col),.012,.022,wu))*vis;
	float bevel=max(band(fract(row),.032,.046,wv),band(fract(col),.022,.032,wu))*vis;
	vec3 alloy=tint*vec3(.9,.875,.85)*(.86+.13*block);
	alloy*=.71+.49*relief+.85*stain;
	alloy*=1.-.5*seam+.24*bevel;
	float shade=city_shadow(wp,n,CAMERA_POSITION_WORLD);
	AO=1.-shade*.725;
	AO_LIGHT_AFFECT=.934;
	ALBEDO=alloy*mix(1.,.77,night)*(1.-.303*shade);
	METALLIC=.6;
	ROUGHNESS=.26+.145*relief;
	// a little neutral night fill (tower armour level) so plates and joints stay readable; nothing by day
	float facet=.82+.18*abs(dot(n,vec3(.8,0.,.6)));
	EMISSION=fill*night*facet*(1.-.6*seam+.45*bevel)*(.86+.14*block)+shield_light(ALBEDO,wp,n,shade);
	vec2 d=texture(pressed,metal_uv).rg*2.-1.;
	vec3 t=normalize(mix(vec3(1.,0.,0.),vec3(-n.z,0.,n.x),side));
	vec3 b=normalize(cross(t,n));
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+(t*d.x+b*d.y)*.3),0.)).xyz);
}
"""
# Recessed glass. By day: dark from outside, the old clear glass from inside. At night the pane stays see-through
# so the real room shows, with a warm ceiling glow, a faint sill line, pane divisions and a steady tone per window.
# far=1 is for the distant hall silhouettes, which have no room behind the glass.
const S4_GLASS="""
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform float night=0.;
uniform float far=0.;
// 1: the far panes of a round chamber; they lie over the real window and fade in with distance
uniform float ring=0.;
// emission of those fading panes: chambers .55, halls 1
uniform float lift=.55;
// s11: room light added on the real window of a hall with dark finishes (0 elsewhere)
uniform float boost=0.;
varying vec3 inward;
varying vec3 local;
uniform vec3 tone:source_color=vec3(1.,.69,.38);
varying flat float room;
varying flat float span;
void vertex(){
	inward=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz);
	local=VERTEX;
	span=length(MODEL_MATRIX[0].xyz);
	room=fract(sin(dot(floor(MODEL_MATRIX[3].xz*.9),vec2(12.9898,78.233)))*43758.5453);
}
void fragment(){
	float fresnel=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),3.);
	// far panes belong to the hall silhouettes: only ever seen from outside, and their face frame points +Z outward
	float outside=max(far*night,smoothstep(.02,.35,-dot(inward,VIEW)));
	vec3 clear_tint=pow(vec3(.514,.694,.741),vec3(2.2));
	vec3 dark_tint=pow(vec3(.07,.13,.18),vec3(2.2));
	ALBEDO=mix(clear_tint,dark_tint,outside);
	ROUGHNESS=.11;
	METALLIC=.36;
	SPECULAR=.65;
	float x=clamp(local.x+.5,0.,1.);
	float y=clamp(local.y+.5,0.,1.);
	float n=max(1.,floor(span/1.3+.5));
	float px=fract(x*n);
	float aa=fwidth(x*n)+.001;
	float frame=1.-smoothstep(.025,.025+aa,min(px,1.-px));
	frame=max(frame,1.-smoothstep(.006,.012,abs(y-.74)));
	float ceiling=exp(-(1.-y)*6.);
	float sill=exp(-y*11.);
	float lamp=outside*night;
	float near_glow=(.04+.3*ceiling+.07*sill)*(.6+.8*fract(room*7.3));
	float far_glow=(.1+.32*ceiling)*(.45+1.1*fract(room*7.3));
	EMISSION=tone*lamp*mix(near_glow,far_glow,far)*(1.-.8*frame);
	float day_alpha=mix(.102,.2,outside);
	float night_alpha=mix(.102,mix(.09,.9,far),outside)+lamp*(.09*ceiling+.4*frame);
	ALPHA=clamp(mix(day_alpha,night_alpha,night)+mix(.275,.34,outside)*fresnel,0.,.95);
	// s11: added light, not added cover (divided by ALPHA), so the room stays visible through the pane.
	// Off up close, full from 75 m; the far panes take over from 103 m.
	if(boost>0.){EMISSION+=tone*lamp*boost*smoothstep(25.,75.,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD))*(.75+.5*ceiling)*(1.-.8*frame)/max(ALPHA,.05);}
	// hall silhouettes cross-fade into the near hall over 98..126 m (kit.show_between(112.,..,14.)); fade the lit pane with them
	if(ring>.5){
		// night only; fully opaque by 116 m, before the chamber lamps start to fade (117 m)
		float keep=smoothstep(103.,116.,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD))*night;
		ALPHA=mix(ALPHA,1.,night)*keep;
		EMISSION*=lift; // ALPHA alone fades it (no dip on the way in)
	}else if(far>.5){float keep=smoothstep(98.,126.,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD));keep=mix(1.,keep,night);ALPHA*=keep;EMISSION*=keep;}
}
"""
# Window glow (s6): light that leaves a lit pane, as two cheap additive quads, no lamps. s6_halo lies on the wall face
# round the pane (frame and sill), s6_spill lies on the paving in front and fades out within 5.5 m. Night only.
const S6_HALO="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float night=0.;
uniform vec3 tone:source_color;
// 0: chamber, 1: hall (both steady: their walls never fade). 2: unused since s10.
uniform float swap=0.;
varying vec2 at;
varying flat vec2 size;
varying flat float dim;
void vertex(){
	float keep=smoothstep(98.,126.,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD));
	dim=swap<1.5?1.:keep;
	size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	at=VERTEX.xy*size;
}
void fragment(){
	vec2 half_pane=size*.5-vec2(.45);
	vec2 off=max(abs(at)-half_pane,vec2(0.));
	float d=length(off);
	float sill=at.y<-half_pane.y?2.1:1.;
	float edge=1.-smoothstep(.25,.45,max(off.x,off.y));
	ALBEDO=tone*night*dim*.3*sill*exp(-d/.2)*edge*smoothstep(0.,.02,d);
}
"""
const S6_SPILL="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float night=0.;
uniform vec3 tone:source_color;
// 0: chamber, 1: hall (both steady: their walls never fade). 2: unused since s10.
uniform float swap=0.;
varying vec2 at;
varying flat vec2 size;
varying flat float dim;
void vertex(){
	float keep=smoothstep(98.,126.,distance(NODE_POSITION_WORLD,CAMERA_POSITION_WORLD));
	dim=swap<1.5?1.:keep;
	size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	at=vec2(VERTEX.x*size.x,(VERTEX.y+.5)*size.y);
}
void fragment(){
	float half_pane=size.x*.5-1.3;
	float d=at.y;
	float soft=.25+d*.45;
	float side=1.-smoothstep(half_pane-soft*.6,half_pane+soft,abs(at.x));
	ALBEDO=tone*night*dim*(swap<.5?.75:.5)*side*exp(-d/2.1)*(1.-smoothstep(size.y-2.,size.y,d))*smoothstep(0.,.12,d);
}
"""
# room light colours: amber, honey, cool white. One per building, shared by its panes and their spill.
const S6_TONES=[Color(1.,.5,.17),Color(1.,.69,.38),Color(.72,.84,1.)]
var skin_room=1
# s11: halls whose room finishes are so dark that the windows fell under 0.6 of their far brightness
const S11_BOOST={"stellar":.05,"stellar2":.05,"mission":.05,"probe":.05,"armory":.05,"training":.05,"repair":.05,"fighter":.05,"flight":.05,"cafe":.05,"guest":.05}
var skin_dim=""
# s8: lamp fade start for hall ceiling lamps. The fade is 12 m long and the hall interior is drawn to 126 m.
const HALL_LAMP_FADE=120.
# s9: the hall roof and outer pilasters sit on their own render layer, which the unshadowed ceiling lamps skip
const HALL_OUTSIDE=1<<17
# s10: hall roof slopes. Moon shadows end at 87..109 m (High) and the baked field barely applies at night, so a
# shadowed slope turned pale with distance. So sun and moon skip these slopes at every distance, day and night.
const HALL_ARMOUR=1<<16
func room_of(id:String)->int:
	match id:
		"core","west","storage":return 0
		"control","transit":return 2
		"east","med","archive","sky","command","reef":return 1
	return [0,1,0,1,2,1][absi(hash(id))%6]
func window_glow(at:Vector3,width:float,height:float,out:float,pool:bool):
	var turn=Basis(Y,PI) if out>0. else Basis.IDENTITY
	var id="%d_%d"%[skin_room,(2 if skin_far else 1) if skin_hall else 0]
	super.shape("panel",Vector3(at.x,at.y,out*.37),Vector3(width+.9,height+.9,1.),"s6_halo"+id,turn,0)
	if not pool:return
	var reach=5.5
	super.shape("panel",Vector3(at.x,.045,out*(.36+reach*.5)),Vector3(width+2.6,reach,1.),"s6_spill"+id,turn*Basis(X,-PI/2.),0)
var skin_on=false
var skin_hall=false
var skin_walk=false
var skin_far=false
# Control room only: warm copper on the room side of its walls, as in the Unreal reference.
const S5_CONTROL_WALLS={"atrium_pier":"s5_copper","gunmetal":"s5_copper","amberglass":"s5_copper"}
var skin_inner:Dictionary={}
var skin_glyph=false
var skin_wall=false
var skin_wall_pose=Transform3D.IDENTITY
var skin_seam="s4_seam_ice"
func skin_for(id:String)->String:
	match id:
		"core","west","storage":return "s4_seam_sun"
		"east","med","reef":return "s4_seam_mint"
		"archive":return "s4_seam_violet"
	return "s4_seam_ice"
func skin_palette():
	var metal=Shader.new()
	metal.code=S4_METAL
	for spec in [["s4_ti","928878"],["s4_pewter","625f59"],["s4_bronze","6e5440"],["s4_dark","262a2f"]]:
		var m=ShaderMaterial.new()
		m.shader=metal
		m.set_shader_parameter("tint",Color(spec[1]))
		m.set_shader_parameter("fill",S4_FILL[spec[0]])
		m.set_shader_parameter("pressed",load("res://assets/brushed_n.jpg"))
		m.set_shader_parameter("plate",load("res://assets/brushed_color.jpg"))
		m.set_shader_parameter("rust",load("res://assets/patina_arm.jpg"))
		mats[spec[0]]=m
	var pane=Shader.new()
	pane.code=S4_GLASS
	# walkway panes run lengthwise, so the in/out test of s4_glass does not apply to them: plain dark-clear glass
	glass("s4_walk_glass","24333d",.13,.3)
	surface("s5_copper","calcite","80603c",4.84,2.45,.49,.52,.2,.117,.91)
	var halo=Shader.new()
	halo.code=S6_HALO
	var pool=Shader.new()
	pool.code=S6_SPILL
	for i in S6_TONES.size():
		var g=ShaderMaterial.new()
		g.shader=pane
		g.set_shader_parameter("tone",S6_TONES[i])
		mats["s4_glass%d"%i]=g
		var gf=g.duplicate()
		gf.set_shader_parameter("far",1.)
		# s10: the hall panes lie over the real window and fade in like the chamber ones
		gf.set_shader_parameter("ring",1.)
		gf.set_shader_parameter("lift",1.)
		gf.render_priority=1
		mats["s4_glass_far%d"%i]=gf
		var gr=gf.duplicate()
		gr.set_shader_parameter("lift",.55)
		mats["s4_glass_ring%d"%i]=gr
		for row in [["s6_halo",halo],["s6_spill",pool]]:
			for swap in 3:
				var m=ShaderMaterial.new()
				m.shader=row[1]
				m.set_shader_parameter("tone",S6_TONES[i])
				m.set_shader_parameter("swap",float(swap))
				# drawn after the fading walls of either stage, or they cover it during the 98..126 m cross-fade
				m.render_priority=1
				mats["%s%d_%d"%[row[0],i,swap]]=m
	mats["s4_lantern"]=mats["lantern"].duplicate()
	var glyph=glow("s4_glyph","d3a06a",.42)
	glyph.albedo_color=Color("a87f57")
	glyph.metallic=.55
	glyph.roughness=.34
	for k in S4_SEAM_COLOUR:
		# albedo stays in colour and the emission low, so the night bloom does not wash the seam to white
		for nm in ["s4_seam_"+k,"s4_tint_"+k]:
			var m=glow(nm,S4_SEAM_COLOUR[k],.8)
			m.albedo_color=Color(S4_SEAM_COLOUR[k])*.45
func palette():
	super.palette()
	skin_palette()
func build_lightmap():
	super.build_lightmap()
	var field=load("res://assets/daylight.res")
	for id in ["s4_ti","s4_pewter","s4_bronze","s4_dark"]:
		sun_receivers.append(mats[id])
		mats[id].set_shader_parameter("sun_heights",field)
	apply_sun_range()
func set_evening(t:float):
	super.set_evening(t)
	var v=roundi(t*144.)/144.
	sun.light_cull_mask=0xFFFFF&~HALL_ARMOUR
	for id in ["s4_lantern","s4_ti","s4_pewter","s4_bronze","s4_dark"]:mats[id].set_shader_parameter("night",v)
	for i in S6_TONES.size():
		for id in ["s4_glass","s4_glass_far","s4_glass_ring"]:mats["%s%d"%[id,i]].set_shader_parameter("night",v)
		for swap in 3:
			for id in ["s6_halo","s6_spill"]:mats["%s%d_%d"%[id,i,swap]].set_shader_parameter("night",v)
	for id in S11_BOOST:
		if mats.has("s11_glass_"+id):mats["s11_glass_"+id].set_shader_parameter("night",v)
	for k in S4_SEAM_COLOUR:
		for nm in ["s4_seam_"+k,"s4_tint_"+k]:mats[nm].emission_energy_multiplier=lerpf(.8,.56,v)
func wall_begin():
	skin_wall=true
	skin_wall_pose=pose
func wall_end():
	skin_wall=false
func shape(kind:String,p:Vector3,sz:Vector3,mat:String,b=0.,sh=1):
	var room_mat:String=skin_inner.get(mat,mat)
	if not skin_on:
		super.shape(kind,p,sz,room_mat,b,sh)
		return
	var next=mat
	if skin_glyph:next="s4_glyph"
	elif skin_walk and (mat=="glass" or mat=="tint"):next="s4_walk_glass"
	elif skin_hall and S4_HALL.has(mat):next=S4_HALL[mat]
	elif S4_SKIN.has(mat):next=S4_SKIN[mat]
	elif mat in S4_SEAMS:next=skin_seam
	var pane=next=="s4_glass"
	if pane:next=(("s4_glass_far%d" if skin_hall else "s4_glass_ring%d") if skin_far else "s4_glass%d")%skin_room
	# s11: a dim hall uses its own copy of the window glass
	if pane and not skin_far and skin_hall and S11_BOOST.has(skin_dim):
		next="s11_glass_"+skin_dim
		if not mats.has(next):
			var m=mats["s4_glass%d"%skin_room].duplicate()
			m.set_shader_parameter("boost",S11_BOOST[skin_dim])
			mats[next]=m
		pane=true
	if pane and skin_wall and kind=="box" and sz.y>1.5 and sz.x>.9:
		var seat:Transform3D=skin_wall_pose.affine_inverse()*pose*local_frame(p,b)
		var held=pose
		pose=skin_wall_pose
		window_glow(seat.origin,absf(sz.x),sz.y,-1.,absf(stage.transform.origin.y+skin_wall_pose.origin.y)<.5)
		pose=held
	if not skin_wall or next==mat:
		super.shape(kind,p,sz,next,b,sh)
		return
	# Inside a wall frame local +Z points into the building. Only the outer side takes the new skin,
	# so rooms keep their old walls. A box that runs through the wall is cut at the wall plane.
	var frame=local_frame(p,b)
	var at:Transform3D=skin_wall_pose.affine_inverse()*pose*frame.scaled_local(sz)
	var half=(absf(at.basis.x.z)+absf(at.basis.y.z)+(absf(at.basis.z.z) if kind!="panel" else 0.))*.5
	var z=at.origin.z
	# the teal/amber window frames sit inside the pane: their street half is muted, the room half keeps its colour
	var framed=(mat=="aqua" or mat=="topaz") and kind=="box" and z-half<-.001 and z+half>.001
	if framed:
		var way=signf(at.basis.z.z)
		for part in [[z-half,0.,next],[0.,z+half,room_mat]]:
			super.shape(kind,p+frame.basis.z*((part[0]+part[1])*.5-z)*way,Vector3(sz.x,sz.y,part[1]-part[0]),part[2],b,sh)
	elif z-half>-.02 and not (pane and z<.05):
		super.shape(kind,p,sz,room_mat,b,sh)
	elif z+half<.02 or (pane and z<.05):
		super.shape(kind,p,sz,next,b,sh)
	elif half>.1 and kind in ["box","edge"] and absf(at.basis.x.z)<.001 and absf(at.basis.y.z)<.001:
		var flip=signf(at.basis.z.z)
		for part in [[z-half,0.,next],[0.,z+half,room_mat]]:
			var depth=part[1]-part[0]
			var shift=(part[0]+part[1])*.5-z
			super.shape(kind,p+frame.basis.z*shift*flip,Vector3(sz.x,sz.y,depth),part[2],b,sh)
	else:
		super.shape(kind,p,sz,next if z<=.02 else room_mat,b,sh)
func marks(p:Vector3,s:float,n:int,seed_num=0,mat="dim",vertical=false):
	skin_glyph=true
	for j in n:
		var g:String=RUNES[(seed_num*7+j*13+int(j/3)*2)%RUNES.size()]
		var center=p+(-Y if vertical else X)*(float(j)-.5*(n-1))*s*(1.48 if vertical else 1.18)
		for k in range(0,g.length()-1,2):
			var a:Vector2=GLYPH_POINTS[int(g[k])]
			var b:Vector2=GLYPH_POINTS[int(g[k+1])]
			stick(center+(X*a.x+Y*a.y)*s,center+(X*b.x+Y*b.y)*s,s*.083,.012,mat,2)
	skin_glyph=false
func crest(p:Vector3,s:float,mat="brass",bright="azure"):
	for side in [-1,1]:
		var a=p+Y*s
		var b=p+X*s*.68*side
		var c=p-Y*s
		stick(a,b,s*.081,.052,mat,0)
		stick(b,c,s*.081,.052,mat,0)
		stick(p+Y*s*.43,p+X*s*.23*side-Y*s*.08,s*.061,.07,bright,0)
		stick(p+X*s*.23*side-Y*s*.08,p-Y*s*.43,s*.061,.07,bright,0)
	slab(p,Vector3(.11,.26,.13)*s,bright,0.,0)
func signboard(p:Vector3,label:String,b=0.,w=3.85):
	push(p,b)
	var width=clampf(.144*label.length()+.72,1.35,w)
	slab(O,Vector3(width+.075,.453,.103),"aged_trim")
	box(Z*.061,Vector3(width,.387,.067),"steel")
	text3(label.to_upper(),Z*.105,minf(.212,(width-.389)*1.26/maxi(label.length(),1)),Color("f6e7ce"))
	for s in [-1.,1.]:
		for j in 3:box(Vector3(s*(width*.5-.124),.071*(j-1),.1),Vector3(.078,.026,.021),"opal_slot",0.,4)
	pop()
func trim_ring(r:float,y:float,t=.035,mat="brass",n=64):
	torus(Y*y,r,t,mat,0.,0,n)
func round_floor(r:float,n:int,mat="tile"):
	var c=r/cos(PI/n)
	disk(-Y*.38,c,.76,"basalt",n,PI/n)
	disk(-Y*.041,c-.036,.084,mat,n,PI/n)
	disk(-Y*.73,c+.12,.16,"oxide",n,PI/n)
	disk(-Y*.95,c-.05,.31,"steel",n,PI/n)
	for j in n:
		var a=TAU*j/n
		push(face(a)*(r-.3),a)
		box(Y*.009,Vector3(2.*(r-.3)*tan(PI/n),.017,.126),"brass",0.,0)
		box(Y*.012-Z*.173,Vector3(2.*(r-.48)*tan(PI/n),.022,.028),"ebony",0.,0)
		pop()
	for rad in [r*.51,r-.96,r-1.26]:
		trim_ring(rad,.005,.036 if rad<r*.7 else .023)
	for j in 32:
		var a=TAU*j/32.
		box(face(a)*r*.7+Y*.008,Vector3(.039,.012,r*.382),"steel",a,0)
		if j%2==0:
			box(face(a)*(r-1.12)+Y*.017,Vector3(.56,.032,.083),"gold",a,0)
func plinth(r:float,at_y=0.,deep=false):
	var h=17. if deep else (2.01 if stage.position.x>24. else 11.)
	taper(Y*(at_y-1.12),r*.91,r+.13,.54,"copper",16,PI/16.)
	taper(Y*(at_y-2.3),r*.71,r*.94,1.94,"old",16,PI/16.)
	taper(Y*(at_y-3.54),r*.68,r*.76,.56,"steel",16,PI/16.)
	taper(Y*(at_y-3.78-h*.5),r*.51,r*.66,h,"old",16,PI/16.)
	disk(Y*(at_y-1.56),r*.94,.13,"azure",16,PI/16.,0)
	for i in 16:
		var a=i*TAU/16
		push(face(a)*r*.72+Y*at_y,a)
		stick(Vector3(0,-.94,r*.25),Vector3(0,-6.2,-.08*r),r*.082,.59,"basalt")
		stick(Vector3(0,-.88,r*.261),Vector3(0,-6.06,-.058*r),r*.027,.52,"brass")
		pop()
func post(p:Vector3,w:float,h:float,mat="basalt"):
	push(p)
	slab(Y*(h*.5),Vector3(w,h,w*.83),mat)
	for k in [-1.,1.]:
		slab(Y*h*.51+X*k*w*.37+Z*.411*w,Vector3(w*.11,h*.915,.087),"brass")
	for t in [.12,.36,h-.36,h-.12]:
		slab(Y*t,Vector3(w*1.21,.176,w*1.04),"brass" if t<.3 or t>h-.3 else "copper")
	slab(Y*h*.5+Z*w*.42,Vector3(w*.39,h*.79,.088),"steel")
	box(Y*h*.5+Z*(w*.42+.054),Vector3(.04,h*.72,.035),"dim",0.,0)
	pop()

func door(w:float,h:float,label:String,title:String,accent="azure"):
	var open=DOOR
	var jamb=(w-open)*.5
	var door_h=minf(4.92,h-.32)
	if jamb>.025:
		for s in [-1.,1.]:
			box(X*s*(open*.5+jamb*.5)+Y*door_h*.5,Vector3(jamb,door_h,.6),"atrium_pier")
			barrier(X*s*(open*.5+jamb*.5),jamb,.66)
	if h-door_h>.01:
		box(Y*(door_h+(h-door_h)*.5),Vector3(w,h-door_h,.53),"atrium_pier")
		if h>6.7:
			for i in range(1,int((h-door_h)/1.264)):
				box(Y*(door_h+i*1.264)+Z*.272,Vector3(w,.028,.051),"aged_trim",0.,0)
	for s in [-1.,1.]:
		push(X*s*(open*.5+.032))
		slab(Y*2.04,Vector3(.29,4.08,1.03),"steel")
		barrier(O,.34,1.04)
		slab(Y*2.05-X*s*.13,Vector3(.129,4.09,.88),"aged_trim")
		for k in [1.,-1.]:
			box(Y*2.09+Z*.534*k,Vector3(.062,3.63,.04),accent,0.,0)
		stick(Y*3.56,Y*door_h-X*1.13*s,.39,1.02,"claret")
		for k in [1.,-1.]:
			stick(Y*3.56+Z*.518*k,Y*door_h-X*1.13*s+Z*.518*k,.052,.044,accent,0)
		for y in [.18,.34,3.52]:
			slab(Y*y,Vector3(.42,.13,1.18),"aged_trim")
		pop()
	slab(Y*(door_h-.059),Vector3(w,.28,1.11),"aged_trim")
	signboard(Y*(door_h-.204)+Z*.594,label)
	signboard(Y*(door_h-.204)-Z*.594,title,PI)
	threshold_crown(w,h,accent)
	box(Y*.014,Vector3(open,.028,.43),"steel",0.,0)
	box(Y*.032,Vector3(open,.012,.042),accent,0.,0)
func lancet(w:float,h:float,choice:int,deep:bool,accent:String):
	# Recessed window bays, with a clear central view and paired segmented lights.
	var ht=clampf(h*.65,4.55,10.8)
	var sill=.54
	var t=ht+sill
	box(Y*.26,Vector3(w,.52,.58),"atrium_pier")
	slab(Y*.50,Vector3(w+.05,.105,.78),"aged_trim")
	box(Y*(sill+.5*ht),Vector3(w,ht,.045),"glass" if deep else ("hallblue" if choice%4==0 else "hallit"),0.,0)
	if not deep:
		spill(Y*minf(4.71,ht*.556)+Z*1.17,choice%4!=0,7.92)
		box(Y*(t-.21)+Z*.211,Vector3(w*.68,.064,.122),"ice" if choice%4==0 else "honey",0.,0)
	barrier(O,w+.06,.45)
	if h>t:
		box(Y*(h+t)*.5,Vector3(w,h-t,.62),"atrium_pier")
		slab(Y*t,Vector3(w,.24,.85),"claret")
		box(Y*(t+.23)+Z*.34,Vector3(w,.068,.04),"gold",0.,0)
		if h-t>1.6:
			for u in [-1.,1.]:
				box(Vector3(u*w*.263,t+.662,.341),Vector3(w*.38,.125,.071),"opal_slot",0.,4)
	for s in [-1.,1.]:
		var edge=s*w*.5
		var jamb=edge-s*.269
		box(Vector3(jamb,t*.5,.052),Vector3(.542,t,.591),"atrium_pier")
		box(Vector3(jamb,t*.5,.368),Vector3(.237,t,.116),"steel")
		box(Vector3(jamb-s*.181,t*.5,.347),Vector3(.066,t,.119),"aged_trim")
		for j in 17:
			if j in [5,11]:continue
			box(Vector3(jamb,.887+j*.192,.434),Vector3(.147,.059,.027),"opal_slot",0.,4)
		var inset=s*w*.263
		var crown=t-.184
		var bend=t-.88
		var foot=sill+.139
		box(Vector3(inset,(t+sill)*.5,.129),Vector3(.147,ht,.183),"steel")
		box(Vector3(inset-s*.063,(t+sill)*.5,.223),Vector3(.036,ht,.052),"aged_trim",0.,4)
		stick(Vector3(inset,bend,.133),Vector3(s*.57,crown,.133),.146,.193,"steel")
		stick(Vector3(inset,foot+.91,.142),Vector3(s*.59,foot,.142),.168,.191,"steel")
		box(Vector3(s*w*.336,t-1.044,.154),Vector3(w*.115,1.776,.087),"topaz",0.,0)
		box(Vector3(s*w*.336,t-1.941,.157),Vector3(w*.134,.088,.142),"aged_trim",0.,0)
		stick(Vector3(jamb-s*.22,t*.61,.258),Vector3(inset,t*.61+.57,.258),.078,.114,"aged_trim",0)
	for y in [1.433,t-1.988]:
		box(Vector3(0.,y,.135),Vector3(w-.88,.117,.147),"steel",0.,0)
	box(Vector3(0.,t-.109,.136),Vector3(w-.94,.223,.248),"claret")
	box(Vector3(0.,t-.246,.204),Vector3(w*.367,.043,.103),"opal_slot",0.,4)
func buttress(p:Vector3,a:float,height:float,w:float,count:int):
	push(p,a)
	# Exterior fluted fins, socketed in the lower hull and locked to the upper cornice.
	var h=height
	if skin_on:
		# Flat angled armour instead of fluted fins: a plain core, a skirt that flares out at the foot and a
		# cornice plate that leans out at the head, with one thin seam between them.
		slab(Y*(h*.5-.86)+Z*.32,Vector3(w*.89,h+1.72,.96),"basalt")
		stick(Y*.15+Z*1.12,Y*h*.46+Z*.8,w*.8,.2,"s4_ti",1,Z)
		stick(Y*h*.46+Z*.8,Y*(h+.7)+Z*1.12,w*.8,.2,"s4_ti",1,Z)
		slab(Y*(h*.5)+Z*.93,Vector3(.06,h*.78,.05),"dim",0.,0)
		for level in [h*.46,h+.1]:
			slab(Y*level+Z*.5,Vector3(w*1.0,.14,1.2),"bronze")
		if count%2==0:
			stick(Y*(h*.7)+Z*1.0,Y*(h+1.3)+Z*.4,w*.5,.3,"oxide")
		pop()
		return
	slab(Y*(h*.5-.86)+Z*.32,Vector3(w*.89,h+1.72,.96),"basalt")
	slab(Y*(h*.5-.64)+Z*.83,Vector3(w*.42,h+1.28,.27),"copper")
	slab(Y*(h*.5)+Z*.981,Vector3(.063,h*.94,.041),"dim",0.,0)
	for level in [0.,h*.31,h*.83,h]:
		slab(Y*level+Z*.45,Vector3(w*1.11,.28,1.38),"brass")
	if count%2==0:
		stick(Y*(h*.66)+Z*1.14,Y*(h+1.48)+Z*.32,w*.64,.64,"oxide")
		stick(-Y*1.74+Z*.27,Y*3.4+Z*1.09,w*.61,.59,"oxide")
	pop()
func dome_roof(r:float,h:float,n:int,_style:int,accent:String):
	# Retain the circular interior lens beneath a continuous faceted exterior.
	var rr=r/cos(PI/n)
	disk(Y*(h+.24),rr+.39,.49,"steel",n,PI/n)
	for i in range(3):
		trim_ring(r*(.34+.23*i),h-.18,.126,"brass")
		trim_ring(r*(.34+.23*i)-.22,h-.173,.044,accent)
	disk(Y*(h-.025),r*.325,.12,"oxide",48)
	disk(Y*(h-.14),r*.28,.179,"tint",48,0.,0)
	trim_ring(r*.193,h-.28,.083,"honey")
	disk(Y*(h-.273),.62,.23,"honey",24,0.,0)
	for i in n:
		var angle=TAU*i/n+PI/n
		push(O,angle)
		stick(Vector3(0,h-.68,r-.36),Vector3(0,h-.19,r*.25),.19,.28,"copper",1,X)
		stick(Vector3(0,h-.96,r-.39),Vector3(0,h-.391,r*.57),.085,.062,"honey",0,X)
		stick(Vector3(0,h-.75,r),Vector3(0,h-3.25,r-.26),.22,.69,"brass",1,X)
		pop()

## One wall identity per surface chamber, below the overhead deck. Visual only, no barriers.
## Face frame: -Z is outside. Corner frame: +Z is outside.
func sol_face(id:String,w:float,h:float):
	var t=clampf(h*.65,4.55,10.8)+.54
	match id:
		"core": # paired bays: one deep central pier and two slot frames
			box(Vector3(0,t*.5,-.36),Vector3(.3,t,.2),"gunmetal")
			for s in [-1.,1.]:box(Vector3(s*w*.25,t*.5,-.33),Vector3(.07,t-.9,.14),"bronze")
			box(Vector3(0,t+.16,-.4),Vector3(w*.92,.34,.3),"gunmetal")
		"transit": # one long ribbon: a continuous brow and a thin mid rail, no uprights
			box(Vector3(0,t-.55,-.42),Vector3(w+.12,.2,.46),"steel")
			box(Vector3(0,t*.36,-.34),Vector3(w+.04,.09,.16),"steel")
		"west": # cabin windows: a grid of small panes
			for x in [-.22,.05,.3]:box(Vector3(x*w,t*.52,-.33),Vector3(.08,t-.7,.14),"bronze")
			for y in [.34,.56,.78]:box(Vector3(0,t*y,-.33),Vector3(w-.6,.09,.14),"bronze")
		"east": # wide then narrow: one off-centre pier and a sloped hood
			box(Vector3(w*.19,t*.5,-.36),Vector3(.24,t,.2),"oxide")
			stick(Vector3(-w*.46,t-.95,-.36),Vector3(w*.19,t-.05,-.36),.16,.24,"oxide",1,Z)
		"archive": # slit bays: three deep vertical blades
			for x in [-.2,0.,.2]:box(Vector3(x*w,t*.5+.15,-.38),Vector3(.11,t-.35,.3),"gunmetal")
		"med": # calm bays: chamfered window head and a broad sill band
			for s in [-1.,1.]:stick(Vector3(s*w*.45,t-1.25,-.36),Vector3(s*w*.2,t-.3,-.36),.2,.22,"silver",1,Z)
			box(Vector3(0,t-.3,-.36),Vector3(w*.42,.2,.22),"silver")
			box(Vector3(0,.86,-.38),Vector3(w,.36,.3),"silver")
func sol_corner(id:String,p:Vector3,a:float,h:float,j:int):
	var t=clampf(h*.65,4.55,10.8)+.54
	push(p,a)
	match id:
		"core":
			for s in [-1.,1.]:stick(Vector3(s*.5,.1,1.22),Vector3(s*.3,h*.82,1.04),.17,.3,"gunmetal",1,Z)
		"transit":
			box(Vector3(0,t-.55,1.08),Vector3(1.3,.2,.72),"steel")
		"west":
			for k in 3:box(Vector3(0,1.5+k*(t-2.)*.42,1.2),Vector3(1.22-k*.2,.3,.56-k*.1),"bronze")
		"east":
			if j%2==0:
				stick(Vector3(0,.15,1.5),Vector3(0,h*.78,.98),.3,.34,"oxide",1,Z)
			else:
				for s in [-.18,.18]:stick(Vector3(s,.1,1.26),Vector3(s,t+.6,1.26),.14,.14,"copper",1,Z)
		"archive":
			stick(Vector3(0,2.4,1.56),Vector3(0,h-.3,1.16),.13,.5,"gunmetal",1,Z)
		"med":
			stick(Vector3(0,.15,1.16),Vector3(0,t,1.16),.62,.16,"silver",1,Z)
	pop()
## Faceted plan per room: corners move out onto a chamfered rectangle shaped for its use. Corners that
## touch a doorway stay on the original polygon, so all 32 doors and walkways are unchanged.
func outline_of(id:String,r:float,exits:Dictionary,shell:int)->PackedVector2Array:
	var table:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/chamber_outlines.json"))
	var plan:Array=table.get(id,[1.,1.])
	var base=r/cos(PI/shell)
	var points=PackedVector2Array()
	for k in shell:
		var dir=face(TAU*k/shell-PI/shell)
		var reach=base
		if not exits.has(k) and not exits.has((k+shell-1)%shell):
			reach=maxf(base,minf(float(plan[0])*r/maxf(absf(dir.x),.001),float(plan[1])*r/maxf(absf(dir.z),.001)))
		points.append(Vector2(dir.x,dir.z)*reach)
	return points

## Closed faceted mass following a plan, from y0 (scaled s0) up to y1 (scaled s1). Visual only.
func plan_mass(points:PackedVector2Array,y0:float,y1:float,s0:float,s1:float,mat:String):
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=points.size()
	for j in n:
		var a:Vector2=points[j]
		var b:Vector2=points[(j+1)%n]
		var out=Vector3((a.x+b.x)*.5,0.,(a.y+b.y)*.5).normalized()
		var p=[Vector3(a.x*s0,y0,a.y*s0),Vector3(b.x*s0,y0,b.y*s0),Vector3(b.x*s1,y1,b.y*s1),Vector3(a.x*s1,y1,a.y*s1)]
		var side:Vector3=(p[1]-p[0]).cross(p[3]-p[0]).normalized()
		if side.dot(out)<0.:side=-side
		# every vertex needs the same attributes, so sides carry UVs like the caps
		var flip:bool=(p[1]-p[0]).cross(p[2]-p[0]).dot(side)>0.
		for i in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
			tool.set_normal(side)
			tool.set_uv(Vector2(p[i].distance_to(Vector3(p[0].x,p[i].y,p[0].z)),p[i].y))
			tool.add_vertex(p[i])
		for cap in [[y1,s1,Vector3.UP],[y0,s0,Vector3.DOWN]]:
			var tri=[Vector3(0,cap[0],0),Vector3(a.x*cap[1],cap[0],a.y*cap[1]),Vector3(b.x*cap[1],cap[0],b.y*cap[1])]
			if ((tri[1]-tri[0]).cross(tri[2]-tri[0]).y>0.)==(cap[2].y>0.):tri=[tri[0],tri[2],tri[1]]
			for v in tri:
				tool.set_normal(cap[2])
				tool.set_uv(Vector2(v.x,v.z))
				tool.add_vertex(v)
	tool.index()
	tool.generate_tangents()
	unique(tool.commit(),O,mats[mat],0.,true)

func plan_extent(points:PackedVector2Array)->Vector2:
	var e=Vector2.ZERO
	for p in points:e=e.max(p.abs())
	return e

## Directional deck: straight seams along the long axis, two threshold bands, no rings or spokes.
func plan_floor(points:PackedVector2Array,mat:String):
	plan_mass(points,-.76,0.,1.,1.,"basalt")
	plan_mass(points,-.083,.001,.996,.996,mat)
	plan_mass(points,-.95,-.65,.99,1.012,"oxide")
	# light strips along the foot and head of the walls
	for j in points.size():
		var a:Vector2=points[j]*.94
		var b:Vector2=points[(j+1)%points.size()]*.94
		var mid=(a+b)*.5
		var turn=atan2(-(b-a).y,(b-a).x)
		box(Vector3(mid.x,.011,mid.y),Vector3(a.distance_to(b)*.62,.012,.09),"sun",turn,0)
	var e=plan_extent(points)
	var turn=0. if e.y>=e.x else PI*.5
	var long=maxf(e.x,e.y)
	var short=minf(e.x,e.y)
	push(O,turn)
	for x in [-.52,-.18,.18,.52]:
		box(Vector3(x*short,.009,0),Vector3(.09 if absf(x)>.3 else .05,.016,long*1.5),"brass",0.,0)
	for z in [-.62,.62]:
		box(Vector3(0,.012,z*long),Vector3(short*1.04,.018,.16),"ebony",0.,0)
		box(Vector3(0,.016,z*long+.17),Vector3(short*1.04,.018,.05),"brass",0.,0)
	pop()

## Tapered hull under a chamber, following its plan.
func plan_plinth(points:PackedVector2Array,r:float,deep:bool):
	var down=17. if deep else (2.01 if stage.position.x>24. else 11.)
	plan_mass(points,-1.39,-.85,.93,1.02,"copper")
	plan_mass(points,-3.27,-1.39,.76,.93,"old")
	plan_mass(points,-3.82,-3.27,.72,.76,"steel")
	plan_mass(points,-3.82-down,-3.82,.54,.68,"old")
	for i in range(0,points.size(),2):
		var p:Vector2=points[(i+3)%points.size()]
		var a=atan2(p.x,p.y)
		push(face(a)*p.length()*.72,a)
		stick(Vector3(0,-.94,r*.25),Vector3(0,-6.2 if down>5. else -3.6,-.08*r),r*.082,.59,"basalt")
		stick(Vector3(0,-.88,r*.261),Vector3(0,-6.06 if down>5. else -3.5,-.058*r),r*.027,.52,"brass")
		pop()

## Flat directional ceiling and a low stepped roof in place of the ringed dome.
func plan_roof(points:PackedVector2Array,h:float,accent:String):
	plan_mass(points,h,h+.5,1.035,1.02,"s4_pewter")
	plan_mass(points,h+.5,h+1.15,.82,.74,"steel")
	plan_mass(points,h+1.15,h+1.6,.55,.46,"s4_pewter")
	var e=plan_extent(points)
	var turn=0. if e.y>=e.x else PI*.5
	var long=maxf(e.x,e.y)
	var short=minf(e.x,e.y)
	push(O,turn)
	for z in [-.6,-.3,0.,.3,.6]:
		box(Vector3(0,h-.17,z*long),Vector3(short*1.7,.3,.24),"copper")
		box(Vector3(0,h-.335,z*long),Vector3(short*1.1,.035,.07),"honey",0.,0)
	box(Vector3(0,h-.09,0),Vector3(short*.42,.12,long*1.08),"tint",0.,0)
	for s in [-1.,1.]:
		box(Vector3(s*short*.24,h-.19,0),Vector3(.12,.16,long*1.12),"brass")
		box(Vector3(s*short*.27,h-.21,0),Vector3(.05,.06,long*1.1),accent,0.,0)
	pop()

## Deck and ceiling pieces between the old 16-gon and the new outline.
func outline_slab(inner:float,points:PackedVector2Array,y:float,mat:String,up:bool):
	var n=points.size()
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for j in n:
		var a=face(TAU*j/n-PI/n)*(inner/cos(PI/n))+Y*y
		var b=face(TAU*j/n+PI/n)*(inner/cos(PI/n))+Y*y
		var c=Vector3(points[(j+1)%n].x,y,points[(j+1)%n].y)
		var d=Vector3(points[j].x,y,points[j].y)
		if a.distance_to(d)<.01 and b.distance_to(c)<.01:continue
		for tri in [[a,b,c],[a,c,d]]:
			var order=[tri[0],tri[1],tri[2]]
			# Godot front faces wind clockwise seen from the lit side.
			if ((order[1]-order[0]).cross(order[2]-order[0]).y>0.)==up:order=[tri[0],tri[2],tri[1]]
			for v in order:
				tool.set_normal(Vector3.UP if up else Vector3.DOWN)
				tool.set_uv(Vector2(v.x,v.z))
				tool.add_vertex(v)
			count+=1
	if count==0:return
	var piece=MeshInstance3D.new()
	tool.generate_tangents()
	piece.mesh=tool.commit()
	piece.material_override=mats[mat]
	stage.add_child(piece)

func chamber(id:String,title:String,at:Vector3,r:float,h:float,exits:Dictionary,blurb:String,style=1,accent="azure",ground="tile",shell=16):
	# Use the same radius, window bays and footing in the distant render.
	# The roof and all tall fins remain at full resolution across the switch.
	var horizon=116.
	skin_seam=skin_for(id)
	skin_inner=S5_CONTROL_WALLS if id=="control" else {}
	skin_room=room_of(id)
	skin_hall=false
	skin_on=true
	# s9: the chamber itself is always drawn and always solid. Two see-through shells that cross-faded left it
	# without walls (any instance transparency stops depth writing). Only lit panes fade in over the windows.
	if at.y>=SEA:
		start(title+" silhouette",at)
		show_between(horizon-26.,15000.)
		skin_far=true
		var bay_width=2.*r*tan(PI/shell)
		var bay_height=clampf(h*.65,4.55,10.8)
		var far_outline=outline_of(id,r,exits,shell)
		for side in shell:
			if walled_section(id,side):continue
			var angle=TAU*side/shell
			var door_h=minf(4.92,h-.32)
			var open=exits.has(side)
			var size=Vector3(DOOR if open else bay_width-.12,door_h if open else bay_height,.168)
			var p0:Vector2=far_outline[side]
			var p1:Vector2=far_outline[(side+1)%shell]
			var mid=(p0+p1)*.5
			var turn=atan2(-(p1-p0).y,(p1-p0).x)
			if face(turn).dot(Vector3(mid.x,0.,mid.y))<0.:turn+=PI
			box(Vector3(mid.x,0.,mid.y)+face(turn)*.068+Y*((0. if open else .54)+size.y*.5),size,"hallit",turn,0)
		skin_far=false
	start(title,at)
	if at.y<SEA:show_between(0.,horizon)
	location(id,title,at,r,blurb,shell)
	var outline=outline_of(id,r,exits,shell)
	regions.back()["outline"]=outline
	var finish=ground
	if id in ["control","west","archive"]:finish="hall_paving"
	elif id in ["med","east","transit","sky"]:finish="gallery_paving"
	skin_on=false
	# polished copy of this floor for the room only, so the walkways outside keep their finish
	var polish="room_"+finish
	if not mats.has(polish):
		var copy=mats[finish].duplicate()
		if copy is ShaderMaterial:
			copy.set_shader_parameter("gloss",.15)
			copy.set_shader_parameter("metal",.34)
		mats[polish]=copy
	plan_floor(outline,polish)
	skin_on=true
	if at.y<CROWN:plan_plinth(outline,r,at.y<SEA)
	var w=2.*r*tan(PI/shell)
	for j in shell:
		var p0:Vector2=outline[j]
		var p1:Vector2=outline[(j+1)%shell]
		var mid=(p0+p1)*.5
		var edge=p1-p0
		var a=atan2(-edge.y,edge.x)
		if face(a).dot(Vector3(mid.x,0.,mid.y))<0.:a+=PI
		w=edge.length()
		push(Vector3(mid.x,0.,mid.y),PI+a)
		wall_begin()
		if exits.has(j):
			door(w,h,exits[j],title,accent)
		elif walled_section(id,j):
			bulkhead(w,h,id,j,accent)
		else:
			lancet(w,h,j+style,at.y<SEA,accent)
			sol_face(id,w,h)
		wall_end()
		pop()
		# corner pieces face along the wall normals, not out from the centre
		var p2:Vector2=outline[(j+2)%shell]
		var n0=Vector2(edge.y,-edge.x).normalized()
		var n1=Vector2((p2-p1).y,-(p2-p1).x).normalized()
		if n0.dot(mid)<0.:n0=-n0
		if n1.dot((p1+p2)*.5)<0.:n1=-n1
		var bisect=(n0+n1).normalized()
		var corner=atan2(bisect.x,bisect.y)
		var reach=p1.length()
		var at_corner=Vector3(p1.x,0.,p1.y)
		buttress(at_corner,corner,h,.84,j)
		sol_corner(id,at_corner,corner,h,j)
		skin_on=false # the corner posts face into the room and keep their old look
		push(at_corner-Vector3(p1.x,0.,p1.y)/reach*.2,corner+PI)
		post(O,.61,h,"atrium_pier" if j%2==0 else "claret")
		barrier(O,.74,.85)
		if j%2==0:
			slab(Vector3(0.,2.09,.36),Vector3(.47,2.54,.18),"ebony")
			marks(Vector3(0,2.09,.468),.211,7,j,"sun",true)
			slab(Vector3(0,3.49,.41),Vector3(.56,.188,.36),"honey",0.,0)
			light(Vector3(0,3.25,.81),"ffae61",3.56,5.85)
		pop()
		skin_on=true
	for j in 4:
		var a=TAU*j/4.+.71
		# s8: the room lamps stay lit as long as the chamber interior is drawn (to horizon+13)
		light(face(a)*r*.54+Y*minf(5.94,h*.56),"ffc083" if j%2==0 else "80bded",3.28,9.78,false,horizon+1.)
	light(Y*minf(h-.7,6.3),"ffd6a7",3.06,11.71,false,horizon+1.)
	if at.y>=SEA:start(title+" crown",at)
	skin_on=false # the dome is the room's ceiling; only a cap over its outer rim takes the new metal
	plan_roof(outline,h,accent)
	preload("res://scripts/chamber_forms.gd").build(self,id)
	# gate room style reflections: one baked box probe per surface room
	if not headless and absf(at.y)<.1:
		var reach=plan_extent(outline)
		var probe=ReflectionProbe.new()
		probe.position=Y*h*.5
		probe.size=Vector3(reach.x*2.,h,reach.y*2.)
		probe.box_projection=true
		probe.interior=true
		probe.intensity=.7
		probe.max_distance=probe.size.length()
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		probe.enable_shadows=false
		probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
		stage.add_child(probe)
	# floor level spill beside four corners
	for j in range(1,shell,4):
		var q:Vector2=outline[j]*.86
		light(Vector3(q.x,.45,q.y),"ffc083",1.3,4.2,false,horizon+1.)
	skin_inner={}

func rail_line(p:Vector3,b:float,length:float,h=1.12,solid=true):
	push(p,b)
	var amount=maxi(1,ceili(length/2.56))
	if solid:barrier(O,length+.08,.27,0.,false,h)
	box(Y*.1,Vector3(length,.2,.31),"steel")
	box(Y*(h*.5),Vector3(length,h-.18,.052),"tint",0.,0)
	slab(Y*h,Vector3(length+.021,.119,.182),"brass")
	box(Y*(h-.103),Vector3(length,.038,.082),"dim",0.,0)
	for j in range(amount+1):
		var q=X*(float(j)/amount-.5)*length
		slab(q+Y*h*.49,Vector3(.139,h,.19),"oxide")
		slab(q+Y*h*.93,Vector3(.19,.18,.23),"gold")
		slab(q+Y*.22,Vector3(.23,.24,.31),"brass")
	pop()
func gallery(a:String,b:String,covered=false):
	link(a,b)
	var src=map_nodes[a]
	var dest=map_nodes[b]
	var f:Vector3=(dest.at-src.at).normalized()
	var start_at:Vector3=src.at+f*src.r
	var end_at:Vector3=dest.at-f*dest.r
	var length:float=start_at.distance_to(end_at)+.16
	var yaw=atan2(f.x,f.z)
	start(src.title+" — "+dest.title,(start_at+end_at)*.5,yaw)
	skin_on=covered or src.at.y!=0. # slice 4: enclosed walkways in the same family; paving and the open paths' lamp posts stay
	skin_walk=true
	skin_seam="s4_seam_ice"
	box(-Y*.35,Vector3(5.23,.7,length),"basalt")
	box(-Y*.051,Vector3(4.93,.108,length),"gallery_paving")
	box(-Y*.74,Vector3(5.38,.17,length),"copper")
	box(-Y*.945,Vector3(4.83,.26,length),"steel")
	for s in [-1.,1.]:
		box(Vector3(1.54*s,.012,0),Vector3(.32,.017,length),"ebony",0.,0)
		box(Vector3(1.45*s,.027,0),Vector3(.062,.019,length),"brass",0.,0)
		box(Vector3(1.62*s,.027,0),Vector3(.042,.019,length),"dim",0.,0)
		if covered or src.at.y!=0.:rail_line(X*2.41*s,PI/2,length)
		if covered:
			box(Vector3(2.43*s,2.66,0),Vector3(.037,3.39,length),"glass",0.,0)
			barrier(2.43*s*X,.19,length,0.,false,4.5)
			box(Vector3(2.32*s,4.31,0),Vector3(.13,.18,length),"sun",0.,0)
	var steps=maxi(1,roundi(length/3.))
	for i in range(steps+1):
		var p=Z*length*(float(i)/steps-.5)
		box(p+Y*.012,Vector3(2.8,.021,.037),"brass",0.,0)
		if i<steps and i>0 and (covered or steps>3):
			for s in [-1,1]:
				slab(p+Vector3(s*2.44,1.81 if covered else .32,0),Vector3(.28,5.4 if covered else 2.18,.4),"steel")
				slab(p+Vector3(s*2.44,4.4 if covered else 1.41,0),Vector3(.35,.16,.49),"honey",0.,0)
				if covered:stick(p+Vector3(s*2.35,3.27,0),p+Vector3(s*1.22,4.47,0),.23,.24,"brass")
			if covered:
				box(p+4.45*Y,Vector3(4.94,.21,.35),"brass")
				light(p+3.8*Y,"d6e4f0",1.7,5.)
	if absf(src.at.y)<.1 and absf(dest.at.y)<.1:
		# same depth limit as the chamber hulls: shallow east of x 24, where something sits below
		var steps_down=[[-1.1,-3.5,7.6]] if maxf(src.at.x,dest.at.x)>24. else [[-1.1,-3.5,8.4],[-3.5,-7.,6.4],[-7.,-10.6,4.2]]
		for row in steps_down:
			box(Y*(row[0]+row[1])*.5,Vector3(row[2],row[0]-row[1],length*.98),"old")
			box(Y*row[1],Vector3(row[2]+.25,.16,length*.99),"steel")
	if covered:
		box(Y*4.65,Vector3(5.24,.31,length),"basalt")
		box(Y*4.84,Vector3(5.33,.086,length),"brass")
	skin_on=false
	skin_walk=false

func walled_section(id:String,i:int)->bool:
	match id:
		"control":return i in [1,7,9,15]
		"core":return not i in [1,5,9,13,15]
		"gate":return not i in [2,5,11,14]
		"west":return i in [0,2,5,6,7,10,12,14]
		"east":return i not in [1,5,9,11,14]
		"transit":return i%4!=1
		"med":return i not in [2,4,6,11,14]
		"archive":return i not in [1,3,7,13]
		"storage":return i not in [1,5,10,14]
		"command":return i in [1,2,6,7,10,12,14]
		"reef":return i==8
	return false
func bulkhead(w:float,h:float,id:String,index:int,accent:String):
	var steel=id in ["command","storage","east","reef"]
	var tall=id in ["gate","control","archive"]
	var vivid=id in ["gate","control","transit","archive","west","med"]
	var base="steel" if steel else ("oxide" if id=="med" else "gunmetal")
	barrier(O,w+.05,.51)
	box(Y*h*.5,Vector3(w,h,.407),base)
	box(Vector3(0,.394,.223),Vector3(w,.788,.21),"basalt")
	slab(Vector3(0,.836,.265),Vector3(w,.13,.19),"bronze")
	box(Vector3(0,.92,.284),Vector3(w,.028,.124),"dim",0.,0)
	var window_h=h*.62 if tall else h*.579
	var mid=h*.54
	for s in [-1.,1.]:
		var x=w*.426*s
		box(Vector3(x,mid,.264),Vector3(.207,h*.867,.15),"bronze")
		box(Vector3(x-s*.132,mid,.271),Vector3(.038,h*.821,.044),"gold",0.,0)
		if not steel:
			stick(Vector3(s*w*.371,h*.61,.29),Vector3(s*w*.137,h*.79,.29),.102,.125,"brass")
			stick(Vector3(s*w*.371,h*.614,.278),Vector3(s*w*.371,h*.252,.278),.113,.127,"brass")
		else:
			for k in 3:
				rod(Vector3(x-.114*k*s,.39,.278),Vector3(x-.114*k*s,h-.09,.278),.043,"alloy")
	if vivid:
		push(Y*mid+Z*.254)
		var m="amberglass" if id not in ["med","archive"] else "blueglass"
		slab(O,Vector3(w*.652,window_h+.18,.11),"bronze")
		shape("panel",Z*.061,Vector3(w*.61,window_h,1.),m,0.,0)
		for d in [-1.,1.]:
			box(Vector3(d*w*.214,0,.094),Vector3(.101,window_h,.102),"steel")
			box(Vector3(d*w*.213,0,.149),Vector3(.029,window_h,.025),"brass",0.,0)
			for y in [.29,.412,-.44]:
				stick(Vector3(d*w*.317,y*window_h,.123),Vector3(0,(y+.074)*window_h,.123),.101,.131,"steel")
		pop()
	else:
		for j in 5:
			var y=1.347+(h-1.61)*j/5.
			box(Vector3(0,y,.226),Vector3(w*.73,.092,.142),"bronze")
			box(Vector3(0,y+.118,.221),Vector3(w*.68,.062,.128),"void")
			if not steel:
				box(Vector3(0,y+.163,.266),Vector3(w*.62,.025,.042),accent,0.,0)
		if steel:
			slab(Vector3(0,h*.633,.288),Vector3(2.439,1.291,.186),"steel")
			text3("IC  /  %02d"%(index+1) if id!="east" else "H₂O  /  %02d"%(index+1),Vector3(0,h*.662,.393),.335,AMBER,0.,TYPE)
			marks(Vector3(0,h*.581,.396),.129,12,index,"dim")
		else:
			crest(Vector3(0,h*.63,.354),1.31,"gold","sun")
	if id in ["command","storage"]:
		for k in [-1,1]:
			stick(Vector3(-.6,h*.83+k*.123,.411),Vector3(.6,h*.83+k*.123,.411),.084,.118,"honey",0)
	# Exterior rainscreen, copper seams and recessed light strips.
	for s in [-1,1]:
		box(Vector3(s*w*.298,h*.47,-.309),Vector3(w*.324,h*.932,.214),"verdigris")
		slab(Vector3(s*w*.212,h*.546,-.459),Vector3(.222,h*.856,.133),"bronze")
		box(Vector3(s*w*.211,h*.531,-.537),Vector3(.051,h*.788,.052),accent,0.,0)
		stick(Vector3(s*w*.205,h*.891,-.517),Vector3(s*w*.399,h,-.517),.133,.158,"brass")
		for y in [.18,.58,.79]:
			box(Vector3(s*w*.318,h*y,-.418),Vector3(w*.256,.103,.079),"steel")
	slab(Vector3(0,h*.521,-.316),Vector3(w*.216,h*.942,.252),"oxide")
	marks(Vector3(0,h*.552,-.451),.314,8,index,"gold",true)


func threshold_crown(w:float,h:float,accent:String):
	# Outer door face, looking towards the open plaza. The sign is below the lowest brace.
	if h<7.1:return
	var foot=5.09
	var rise=h-foot
	push(Y*foot,PI)
	for s in [-1.,1.]:
		var a=Vector3(s*(w*.46),.04,.333)
		var b=Vector3(s*(w*.46),rise*.61,.333)
		var c=Vector3(0.,rise*.823,.333)
		stick(a,b,.341,.353,"oxide")
		stick(b,c,.341,.353,"oxide")
		for step in 3:
			var dz=Vector3(-s*w*(.057+.087*step),0,.039)
			var stop=Vector3(0.,rise*(.741-.113*step),.382)
			var knee=b+dz-Y*rise*(step*.081+.061)
			stick(a+dz,knee,.136,.182,"silver" if step==1 else "bronze")
			stick(knee,stop,.136,.182,"silver" if step==1 else "bronze")
			if step==1:
				stick(knee+Z*.117,stop+Z*.117,.039,.033,accent,0)
				stick(a+dz+Z*.117,knee+Z*.117,.039,.033,accent,0)
	if h>10.:
		crest(Y*rise*.316+Z*.46,minf(1.345,w*.21),"gold",accent)
		marks(Y*rise*.125+Z*.494,.297,6,6,"gold")
	pop()

