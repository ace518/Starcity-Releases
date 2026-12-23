extends "res://scripts/skiffs.gd"
## The 238 walk-in towers. Run after harbour(), before build_lightmap() and index_space().
## Local frame per building: origin ground centre, +Z through the open door.
const BK_DATA="res://data/massing.json"
# Building 009 only: outside mass, street wall and sliding door come from its own module.
const CORE_ID="shell_009"
const Core009=preload("res://scripts/core009/009_mass.gd")
const Core009Glass=preload("res://scripts/core009/009_glass.gd")
const Core009Mess=preload("res://scripts/core009/009_mess.gd")
const CORE_DOOR_RANGE:=4.5    # leaves open when the walker is this close
const CORE_DOOR_TIME:=.55     # seconds, closed to open
var core_leaves:Array=[]
var core_door:={}
var core_frame:=Transform3D.IDENTITY
var core_open:=0.
var core_in_frame:=false  # true while frame() runs; it has already moved the leaves
const BkVariant=preload("res://scripts/building_variant.gd")
const BK_LOBBY=5.2
const BK_PITCH=6.3
const BK_BAY=1.78
const BK_SPAN=.89
const BK_DOOR=3.0
const BK_DOOR_H=3.7
const BK_WALL=.9          # collision depth of a lobby wall, ribs included
const BK_CHAMFER=.16
const BK_NEAR=125.0       # fit-out is drawn within this range of its cell
const BK_CELL=80.0
const BK_TONES=["bk_titanium","bk_pewter","bk_titanium","bk_patina","bk_pewter","bk_bronze"]
const BK_SHADER="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/daylight.gdshaderinc"
uniform vec3 tint:source_color;
uniform bool packed_alloys=false;
uniform vec3 alloy_pewter:source_color;
uniform vec3 alloy_bronze:source_color;
uniform vec3 alloy_patina:source_color;
varying flat vec4 alloy_props;
uniform sampler2D plate:source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rust:filter_linear_mipmap, repeat_enable;
uniform sampler2D pressed:hint_normal, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float moon_cap=0.; // only the light titanium skin: its moon-facing roof caps glowed white
// Floors with real rooms behind the glass (near_rooms.gd): centre and yaw, half size, floor base and fade.
uniform int near_count=0;
uniform vec4 near_a[16];
uniform vec4 near_b[16];
uniform float near_top[16];
// Walkway door openings (walkway.gd): world x, floor y, z, and the tower yaw.
uniform int gate_count=0;
uniform vec4 gate_at[4];
varying vec3 wp;
varying vec3 wn;
varying vec3 loc;
varying flat vec4 facade;
varying flat float tw;
varying flat vec2 centre;
varying flat float facing;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	alloy_props=vec4(tint,moon_cap);
	if(packed_alloys){
		float code=INSTANCE_CUSTOM.r;
		alloy_props=code<.5?vec4(tint,1.):vec4(code<1.5?alloy_pewter:(code<2.5?alloy_patina:alloy_bronze),0.);
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 dims=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 tc=floor(MODEL_MATRIX[3].xz/24.);
	tw=(mod(tc.x+2.*tc.y,4.)+.5)/4.;
	float edge=step(.94,abs(NORMAL.z));
	float seed=hash(floor(MODEL_MATRIX[3].xz*2.0)+NORMAL.xz*23.);
	// Only the hollow wall mesh carries this reserved UV tag.
	float shaft=step(1.75,UV.x);
	facade=vec4(seed,shaft,step(.94,max(abs(NORMAL.z),abs(NORMAL.x))),mix(dims.z,dims.x,edge));
	loc=vec3(mix(VERTEX.z,VERTEX.x,edge),VERTEX.y,dims.y);
	centre=MODEL_MATRIX[3].xz;
	facing=NORMAL.z>.94?0.:(NORMAL.z< -.94?1.:(NORMAL.x>.94?2.:(NORMAL.x< -.94?3.:-1.)));
}
// facade-off: 0 draws light only for rooms that exist; 1 restores the CP8 painted rooms (--painted-facades)
uniform float painted=0.;
float band(float f,float a,float b,float w){ return smoothstep(a-w,a+w,f)-smoothstep(b-w,b+w,f); }
// Filter both neighbouring scales before changing the window pattern.
void fragment(){
	for(int g=0;g<gate_count;g++){
		vec3 gd=wp-gate_at[g].xyz;
		vec2 across=vec2(cos(gate_at[g].w),-sin(gate_at[g].w));
		if(abs(dot(gd.xz,across))<.6 && abs(dot(gd.xz,vec2(-across.y,across.x)))<1.42 && gd.y>-.02 && gd.y<3.25)discard;
	}
	vec3 n=normalize(wn);
	float side=1.-smoothstep(.47,.76,abs(n.y));
	float u=dot(wp.xz,normalize(vec2(-n.z,n.x)+vec2(1e-5,0.)));
	float v=wp.y;
	float s=facade.x;
	float row=(v-5.2)/6.3;
	float wu=fwidth(u)*.278+.0001;
	float wv=fwidth(row)+.0001;
	float vis=(1.-smoothstep(.17,.5,max(wu,wv)))*side;
	float edge=fwidth(loc.x)+.0001;
	float face=facade.y*facade.z*side;
	float offset=sign(s-.56)*.048*step(.44,s);
	float x=abs(loc.x-offset);
	vec2 metal_uv=mix(wp.xz,vec2(u,v),side)*.145;
	float relief=texture(rust,metal_uv*.718).g;
	float stain=dot(texture(plate,metal_uv).rgb,vec3(.4,.45,.15));
	// Clusters of windows sit behind a band of blue glass between armour plates.
	float width=mix(.063,.207,smoothstep(.06,.915,s));
	float cap=smoothstep(.486,.532,abs(loc.y)+.018*step(.56,s));
	float ribbon=(1.-smoothstep(width-edge,width+edge,x))*face*(1.-cap);
	float jamb=band(x,width+.002,width+.027,edge)*face;
	float reveal=band(x,width+.025,width+.036,edge)*face;
	float stile=band(x,.27,.294,edge)*face;
	float key=band(x,.262,.267,edge)*face;
	float block=hash(vec2(floor(u/5.),floor(v/9.))+floor(n.xz*10.));
	float mark=band(fract(u*.222),.041,.067,wu*.8)*vis;
	float etch=band(fract(u*.444),.722,.751,wu*1.6)*vis;
	float stepwall=band(fract(v/14.),.91,.939,wv*.3)*side*(1.-smoothstep(.5,1.5,wv));
	float seam=band(fract(row),.04,.068,wv)*vis;
	float bevel=band(fract(row),.068,.098,wv)*vis;
	float streak=hash(vec2(floor(u*4.),floor(v*.038)))*vis;
	vec3 warm=vec3(1.107,1.041,.959);
	vec3 alloy=alloy_props.rgb*mix(vec3(.61,.644,.701),warm,s)*(.777+.209*block+.12*streak);
	alloy*=.71+.49*relief+.85*stain;
	alloy*=1.-.57*seam+.26*bevel-.26*mark-.12*etch-.29*stepwall;
	alloy*=1.-.69*stile-.62*jamb+1.09*reveal+1.28*key;
	// A deep spine between two lengths of glazing, inset with a plated
	// guide. The twin panels use the same floor pitch as the lift car.
	float fork=face*smoothstep(.13,.176,width)*step(.56,s);
	float rail=band(x,.0,.019,edge)*fork;
	ribbon*=1.-rail;
	if(UV.x>2.5){
		float p_left=band(loc.x,-.158,-.030,edge);
		float p_right=band(loc.x,.030,.112,edge);
		float p_spine=band(loc.x,-.030,.030,edge);
		float p_floor=mix(band(fract(row),.018,.074,wv),.056,smoothstep(.09,.32,wv));
		ribbon=clamp(p_left+p_right,0.,1.)*face*(1.-cap)*(1.-.64*p_floor);
		jamb=clamp(band(loc.x,-.184,-.158,edge)+band(loc.x,.112,.138,edge),0.,1.)*face;
		reveal=clamp(band(loc.x,-.168,-.158,edge)+band(loc.x,.112,.122,edge)+band(loc.x,-.040,-.030,edge)+band(loc.x,.030,.040,edge),0.,1.)*face;
		stile=band(x,.270,.288,edge)*face;
		key=band(x,.263,.270,edge)*face;
		rail=0.;
		float aperture_mask=clamp(p_left+p_right,0.,1.)*step(.11,fract(row))*step(fract(row),.86)*face*(1.-p_spine);
		if(aperture_mask>.5){
			discard;
		}
		float p_age=clamp(.48+.62*(stain-.4)+.34*(relief-.5)+.22*(streak-.5*vis),0.,1.);
		float p_drift=.5+.5*sin(v*.117+s*11.+u*.31);
		alloy=mix(vec3(.125,.215,.225),vec3(.215,.355,.340),p_age);
		alloy=mix(alloy,alloy_props.rgb*vec3(.72,.90,.94),.22);
		alloy*=.91+.12*p_drift+.04*block+.07*relief;
		alloy=mix(alloy,vec3(.075,.135,.150),.72*p_spine*face);
		alloy=mix(alloy,vec3(.165,.245,.255),.65*jamb);
		alloy=mix(alloy,vec3(.470,.515,.525),.76*reveal);
		alloy=mix(alloy,vec3(.350,.385,.390),.42*stile);
		alloy=mix(alloy,vec3(.390,.320,.225),.58*key);
	}
	// Open the glass where a furnished room stands behind it; thin mullions stay.
	if(UV.x<2.5 && near_count>0 && face>.5 && ribbon>.5 && fract(row)>.11 && fract(row)<.86 && abs(fract(u/1.7)-.5)<.462){
		for(int i=0;i<near_count;i++){
			float dy=wp.y-near_b[i].z;
			if(dy<0. || wp.y>=near_top[i])continue;
			vec2 rel=wp.xz-near_a[i].xy;
			vec2 q=abs(vec2(near_a[i].z*rel.x-near_a[i].w*rel.y,near_a[i].w*rel.x+near_a[i].z*rel.y));
			if(q.x>near_b[i].x+.3 || q.y>near_b[i].y+.3)continue;
			if(fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))<near_b[i].w)discard;
		}
	}
	float throat=band(x,width+.041,width+.073,edge)*face;
	float track=band(x,width+.051,width+.059,edge)*face;
	float overlap=band(x,.195,.247,edge)*face*step(width,.157);
	float rake=loc.y+(.61-.286*s)*loc.x*sign(s-.5);
	float shoe=1.-smoothstep(-.34,-.319,rake);
	float seam_y=band(rake,-.342,-.327,fwidth(rake)+.001);
	float leaf=side*(1.-face);
	float notch=band(abs(loc.x),.239,.274,edge)*leaf;
	float flashing=band(abs(loc.x),.204,.237,edge)*leaf;
	float rivet=band(fract(row*.25+s),.405,.429,wv*.25)*face;
	vec3 patina=vec3(.302,.226,.119)*(.57+1.06*relief);
	alloy*=mix(vec3(1.),vec3(.56,.653,.72),shoe*face);
	alloy*=max(.126,1.-throat*.73-overlap*.36-notch*.53-seam_y*face*.6-.68*rail);
	alloy=mix(alloy,patina,clamp(.64*track+.75*key+.65*flashing+.74*rail+.71*rivet*throat,0.,.94));
	float groove=fract((loc.x+.5)*facade.w*.808);
	float slat=band(groove,.19,.26,min(.22,wu*2.))*vis;
	float stripe=band(fract(row),.145,.235,wv)*vis;
	float ribbon_seam=band(fract(row*.2),.001,.061,wv*.2)*side;
	float lateral=smoothstep(.53,1.,x/(width+.001));
	vec3 glass=vec3(.013,.031,.045)*(.89+.16*block-.39*lateral-.28*slat+.53*stripe*painted-.52*ribbon_seam);
	vec2 grid=vec2(u*.61+s*5.,row);
	vec2 footprint=vec2(wu*2.196,wv);
	float lod=max(0.,log2(max(wu,wv)*2.1)+.6);
	float base=exp2(floor(lod));
	vec3 lights=vec3(0.);
	// facade.x is flat per face; the interpolated normal is not, and floor() of it flickers per pixel.
	vec2 rkey=vec2(floor(s*977.),floor(s*331.)*7.);
	float fy=fract(row);
	vec4 room=vec4(0.);
	float bay_x=-1.;
	float bay_w=3.6;
	if(facade.y>.5 && facing> -.5){
		int side_id=int(facing+.5);
		float along=(side_id==0||side_id==3)?loc.x:-loc.x;
		float wide=facade.w*.54;
		float bays=max(1.,floor(wide/3.6+.5));
		int bay=int(clamp(floor((along*facade.w+wide*.5)/(wide/bays)),0.,bays-1.));
		bay_w=wide/bays;
		float from_end=along*facade.w+wide*.5;
		if(from_end>=0. && from_end<=wide)bay_x=fract(from_end/bay_w);
		int seed_n=int(mod(floor(centre.x)*73.+floor(centre.y)*179.,9973.));
		int m=(seed_n+(int(floor(row))+1)*7919+side_id*1237+bay*613)%9973;
		int hsh=((m*m)%9973*31+m*17+5)%9973;
		int pick=(hsh/100)%4;
		vec3 hue=pick==0?vec3(1.,.456,.125):(pick==1?vec3(1.,.693,.352):(pick==2?vec3(.521,.76,1.):vec3(.275,.807,.645)));
		room=vec4(hue*1.6,hsh%100>=38?1.:0.);
	}
	// hollow shaft walls on an axis face are the only ones near_rooms.gd furnishes
	float real=step(.5,facade.y)*step(-.5,facing);
	room.a*=max(painted,real);
	float glaze=ribbon;
	float cover=max(fwidth(u)/3.4,fwidth(row));
	float bx=fwidth(u)/bay_w;
	float lamp_bar=band(bay_x,.28,.72,bx+.01)*band(fy,.795,.845,wv+.004)*step(0.,bay_x)*(1.-smoothstep(.6,1.4,cover));
	// where the furnished room has taken over, its mullions must not carry the distant lamp as well
	if(UV.x>2.5)lamp_bar=0.;
	if(painted<.5 && lamp_bar>0.){
		for(int i=0;i<near_count;i++){
			if(wp.y<near_b[i].z || wp.y>=near_top[i])continue;
			vec2 rel=wp.xz-near_a[i].xy;
			vec2 q=abs(vec2(near_a[i].z*rel.x-near_a[i].w*rel.y,near_a[i].w*rel.x+near_a[i].z*rel.y));
			if(q.x<=near_b[i].x+.3 && q.y<=near_b[i].y+.3)lamp_bar*=1.-near_b[i].w;
		}
	}
	vec3 rooms=room.rgb*room.a*lamp_bar*glaze*1.6;
	float slit=band(fract(row),.425,.496,wv)*vis;
	float ran=0.;
	float shade=city_shadow(wp,n,CAMERA_POSITION_WORLD);
	AO=1.-shade*.725;
	AO_LIGHT_AFFECT=.934;
	float moon_face=night*smoothstep(-.1,.25,dot(n,normalize(vec3(-.712,.336,.347))));
	ALBEDO=mix(alloy,glass*.35,glaze)*mix(1.,.77,night)*(1.-.303*shade);
	float hot=alloy_props.a*night*smoothstep(-.1,.25,dot(n,normalize(vec3(-.712,.336,.347))))*smoothstep(150.,190.,wp.y)*(1.-ribbon);
	ALBEDO*=1.-.92*hot;
	SPECULAR=.5*(1.-.9*hot);
	METALLIC=mix(.626,.25,ribbon);
	vec2 d=texture(pressed,metal_uv).rg*2.-1.;
	vec3 t=normalize(mix(vec3(1.,0.,0.),vec3(-n.z,0.,n.x),side));
	vec3 b=normalize(cross(t,n));
	vec3 dn=(t*d.x+b*d.y)*mix(.516,.073,ribbon);
	float stile_edge=band(x,width+.001,width+.011,edge)-band(x,width+.033,width+.044,edge);
	dn+=t*(.207*stile_edge*face+.084*key)*sign(loc.x)*vis;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+dn-n*dot(n,dn)),0.)).xyz);
	ROUGHNESS=mix(.259+.145*relief,.07,ribbon)+.073*stile+.093*throat;
	EMISSION=lights*mix(.291,4.815,night)+vec3(1.,.68,.42)*ran*(.106+.893*night)+rooms*mix(mix(.07,.3,1.-smoothstep(90.,220.,distance(wp,CAMERA_POSITION_WORLD))),1.35,night)+vec3(.004,.008,.016)*ribbon*night*mix(.7,.4+.6*fy,painted)*(1.-room.a)+vec3(.34,.40,.48)*.022*night*side*(1.-ribbon)*exp(-max(v,0.)/5.)+shield_light(ALBEDO,wp,n,shade);
}
"""
var shell_entries:Dictionary={}
var shell_cells={}
var active_shell=""
var bk_facades:Array=[]
var bk_warm:StandardMaterial3D
var bk_lamp:StandardMaterial3D
var bk_night:=0.

func build_skyline_blocks():
	var data=JSON.parse_string(FileAccess.get_file_as_string(BK_DATA))
	bk_library()
	bk_crowns=JSON.parse_string(FileAccess.get_file_as_string("res://data/crowns.json"))
	shell_entries.clear()
	shell_cells.clear()
	var regions_of={}
	for b in data.buildings:
		var key="core" if b.pier==null else str(b.pier)
		if not regions_of.has(key):regions_of[key]=[]
		regions_of[key].append(b)
	var masts={}
	for m in data.roof_masts:masts[m.on]=m
	BkVariant.vet_all(self,data.buildings)
	for key in regions_of:
		# far silhouette: one stage per region, so a few batches carry the district
		start("Blocks "+key)
		bk_cuffs=SurfaceTool.new()
		bk_cuffs.begin(Mesh.PRIMITIVE_TRIANGLES)
		bk_cuff_count=0
		var cells={}
		for b in regions_of[key]:
			push(Vector3(b.x,0.,b.z),b.a)
			bk_shaft(b)
			bk_lobby_shell(b)
			pop()
			if masts.has(b.id):bk_mast(masts[b.id],bk_tip_height(b))
			var cell=Vector2i(floori(b.x/BK_CELL),floori(b.z/BK_CELL))
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(b)
		if bk_cuff_count>0:
			bk_cuffs.index()
			unique(bk_cuffs.commit(),O,mats.bk_pewter,0.,true)
		bk_cuffs=null
		if OS.has_feature("web"):bk_pack_alloys()
		for cell in cells:
			var mid=Vector3.ZERO
			for b in cells[cell]:mid+=Vector3(b.x,0.,b.z)
			mid/=cells[cell].size()
			start("Blocks fit %s %d %d"%[key,cell.x,cell.y],mid)
			show_between(0.,BK_NEAR)
			for b in cells[cell]:
				push(Vector3(b.x,0.,b.z)-mid,b.a)
				bk_fit(b)
				bk_collide(b)
				bk_register(b)
				pop()
	flush()
	for b in data.buildings:
		if b.id==CORE_ID:core_build_leaves(b)

# Each leaf is its own node so that it can slide into the wall.
func core_build_leaves(b:Dictionary):
	var prior=[stage,pose]
	core_leaves.clear()
	for side in [-1.,1.]:
		var node:=Node3D.new()
		node.name="Core009 leaf %s"%("left" if side<0. else "right")
		add_child(node)
		node.global_transform=core_frame
		stage=node
		pose=Transform3D.IDENTITY
		Core009.leaf(self,b,side)
		flush()
		core_leaves.append([node,side])
	stage=prior[0]
	pose=prior[1]

func core_door_near()->bool:
	var at:Vector3=core_frame.affine_inverse()*feet
	return absf(at.y)<2. and Vector2(at.x,at.z-core_door.z).length()<CORE_DOOR_RANGE

func core_door_tick(dt:float):
	if core_door.is_empty():return
	core_open=move_toward(core_open,1. if core_door_near() else 0.,dt/CORE_DOOR_TIME)
	for row in core_leaves:row[0].global_transform=core_frame.translated_local(Vector3(row[1]*core_door.travel*core_open,0.,0.))

# Closed or part-open leaves block a walker who is at the door. The door is automatic, so for
# route questions asked with nobody there the doorway counts as a passage.
func core_door_blocks(p:Vector3,rad:float)->bool:
	if core_door.is_empty() or core_open>.95 or not core_door_near():return false
	var at:Vector3=core_frame.affine_inverse()*p
	if at.y< -1.84 or at.y>core_door.height:return false
	return absf(at.x)<core_door.width*.5+rad and absf(at.z-core_door.z)<core_door.leaf.z*.5+rad

# Walking takes time, so a scripted or catch-up walk with no frames moves the leaves here.
# On screen frame() moves them, once. Far from the door the step is passed on unchanged.
func step(motion:Vector3):
	if core_in_frame or core_door.is_empty() or (core_frame.affine_inverse()*feet-Vector3(0.,0.,core_door.z)).length()>CORE_DOOR_RANGE+motion.length():
		super.step(motion)
		return
	var n:=maxi(1,ceili(motion.length()/.139))
	for i in n:
		core_door_tick(motion.length()/n/5.19)
		super.step(motion/n)

func collision(p:Vector3,rad=PLAYER_RADIUS):
	if core_door_blocks(p,rad):return true
	return super.collision(p,rad)

static func painted_facades()->float:
	return 1. if "--painted-facades" in OS.get_cmdline_user_args() else 0.

## Call from the host when the light changes: 0 day, 1 night.
func bk_set_night(night:float):
	var v=clampf(night,0.,1.)
	bk_night=v
	for m in bk_facades:m.set_shader_parameter("night",v)
	if bk_warm!=null:bk_warm.emission_energy_multiplier=.8+2.0*v

func set_evening(t:float):
	if roundi(t*144.)==grade_step:return
	super.set_evening(t)
	bk_set_night(t)
	for tag in ["t_seam","t_mint","t_clad","t_lode"]:
		if mats.has(tag):
			mats[tag].set_shader_parameter("tower_windows",t)
			mats[tag].set_shader_parameter("painted_rooms",painted_facades())
	for tag in ["t_pin","t_slat","t_forge"]:
		if mats.has(tag):mats[tag].emission_energy_multiplier={"t_pin":1.783,"t_slat":.458,"t_forge":1.173}[tag]*(1.+2.15*t)

func bk_library():
	if not meshes.has("box"):
		var unit=BoxMesh.new()
		unit.size=Vector3.ONE
		meshes["box"]=unit
	if not meshes.has("bk_oct"):
		meshes["bk_oct"]=bk_prism(1.,0.)
		meshes["bk_shell"]=bk_prism(1.,0.,true)
		meshes["bk_taper"]=bk_prism(.74,0.)
		meshes["bk_wedge"]=bk_prism(.86,1.)
		meshes["bk_rake"]=bk_prism(.744,.966)
	if bk_facades.is_empty():
		var shader=Shader.new()
		shader.code=BK_SHADER
		for spec in [["bk_titanium","8b8a7f"],["bk_pewter","555e62"],["bk_patina","526561"],["bk_bronze","817660"]]:
			var m=ShaderMaterial.new()
			m.shader=shader
			m.set_shader_parameter("tint",Color(spec[1]))
			m.set_shader_parameter("painted",painted_facades())
			m.set_shader_parameter("pressed",load("res://assets/brushed_n.jpg"))
			m.set_shader_parameter("plate",load("res://assets/brushed_color.jpg"))
			m.set_shader_parameter("rust",load("res://assets/patina_arm.jpg"))
			if spec[0]=="bk_titanium":m.set_shader_parameter("moon_cap",1.)
			mats[spec[0]]=m
			bk_facades.append(m)
		if OS.has_feature("web"):
			var packed=mats.bk_titanium.duplicate()
			packed.set_shader_parameter("packed_alloys",true)
			for key in ["pewter","bronze","patina"]:
				packed.set_shader_parameter("alloy_"+key,mats["bk_"+key].get_shader_parameter("tint"))
			mats["bk_packed"]=packed
			bk_facades.append(packed)
		plain("bk_edge","9ba6ab",.28,.75)
		plain("bk_dark","10151c",.22,.4)
		plain("bk_floor","2b3038",.55,.5)
		bk_warm=glow("bk_warm","ffb867",.8)
		bk_lamp=glow("bk_lamp","ffe3bd",2.2)

## Unit chamfered prism. slope 1 cuts the roof from full height at -x to nothing at +x.
func bk_prism(top:float,slope:float,open=false)->ArrayMesh:
	var c=BK_CHAMFER
	var plan=[Vector2(-.5+c,-.5),Vector2(.5-c,-.5),Vector2(.5,-.5+c),Vector2(.5,.5-c),Vector2(.5-c,.5),Vector2(-.5+c,.5),Vector2(-.5,.5-c),Vector2(-.5,-.5+c)]
	var lo=[]
	var hi=[]
	for p in plan:
		lo.append(Vector3(p.x,-.5,p.y))
		hi.append(Vector3(p.x*top,.5-slope*(p.x+.5)*.96,p.y*top))
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	if open:t.set_uv(Vector2(2.,0.))
	for i in 8:
		var j=(i+1)%8
		var out=Vector3(plan[j].y-plan[i].y,0.,plan[i].x-plan[j].x)
		var n=(hi[i]-lo[i]).cross(lo[j]-lo[i]).normalized()
		if n.dot(out)<0.:n=-n
		add_face(t,[lo[i],lo[j],hi[j],hi[i]],n)
	var up=(hi[2]-hi[0]).cross(hi[5]-hi[0]).normalized()
	if up.y<0.:up=-up
	if not open:
		add_face(t,hi,up)
		add_face(t,lo,-Y)
	t.index()
	return t.commit()

# ------------------------------------------------------------------ pieces
func bk_oct(x:float,z:float,y0:float,y1:float,w:float,d:float,mat:String,kind="bk_oct",yaw=0.,sh=1):
	shape(kind,Vector3(x,(y0+y1)*.5,z),Vector3(w,y1-y0,d),mat,yaw,sh)

## Slanted head: high on the side away from dir.
func bk_head(x:float,z:float,y0:float,y1:float,w:float,d:float,mat:String,dir:float):
	bk_oct(x,z,y0,y1,w,d,mat,"bk_wedge",0. if dir>0. else PI)

func bk_count(b:Dictionary)->int:
	return maxi(1,floori((b.h*(.74+.083*b.s)-BK_LOBBY)/BK_PITCH))

func bk_tip_height(b:Dictionary)->float:
	var base=BK_LOBBY+BK_PITCH*bk_count(b)
	# Keep every landing. Shorten the crown only where a nearby tower competes
	# with the head of the command spire when viewed from the sea.
	var reduction=0.
	if b.tier=="core":
		reduction=smoothstep(158.,230.,b.h)*(.51 if b.x<0 else .40)
	elif b.tier=="wide_pier":
		# From the water the tallest buildings near the prow are much closer
		# than the central tower. Keep their decks, step the crest inboard.
		var radius=Vector2(b.x,b.z).length()
		reduction=.58*smoothstep(385.,558.,radius)*smoothstep(86.,149.,b.h)
	return maxf(base+1.15,lerpf(b.h,base,reduction))

func bk_hoist(depth:float)->float:
	return -minf(depth*.185,depth*.445-3.19)

# The lobby stays the full lot width. At tall towers the outer armour
# steps in on a slab line, with a fixed central lift through every section.
# Each row is [first storey, last storey, usable outer half-size].
func bk_sections(b:Dictionary)->Array:
	if b.id==CORE_ID:return Core009.sections(b)
	return bk_sections_today(b)

func bk_sections_today(b:Dictionary)->Array:
	var n=bk_count(b)
	var full=Vector2(b.w,b.d)*(.5*BK_SPAN)
	var k=int(b.s*997.)+int(b.m)
	var sections=[]
	if n<6 or (n<11 and b.style=="drum"):
		return [[1,n,full]]
	var narrow=.668+posmod(k,6)*.034
	var broad=.86+posmod(k/3,4)*.031
	var taper=Vector2(narrow,broad)
	if (k%3==1) or b.style=="ribbed":taper=Vector2(broad,narrow)
	if b.style=="bullet":taper=Vector2(.753,.789)
	var minimum=Vector2(7.46,absf(bk_hoist(b.d))+4.62)
	var head=full.min((full*taper).max(minimum))
	if full.distance_to(head)<1.5:return [[1,n,full]]
	var split_at=clampi(floori(n*(.558+.053*posmod(k/11,6))),3,n-2)
	if n>=13 and k%5!=0:
		var lower=clampi(split_at-3-posmod(k,2),5,n-6)
		var upper=clampi(split_at+2,lower+3,n-3)
		sections.append([1,lower,full])
		sections.append([lower+1,upper,full.lerp(head,.488)])
		sections.append([upper+1,n,head])
	else:
		sections.append([1,split_at,full])
		sections.append([split_at+1,n,head])
	return sections

func floor_extent(entry:Dictionary,level:int)->Vector2:
	for part in entry.sections:
		if level<=part[1]:return part[2]
	return entry.sections.back()[2]

## Upper floors may sit off the lot centre (building 009): the 4th entry of a section row, local x and z.
func floor_centre(entry:Dictionary,level:int)->Vector2:
	for part in entry.sections:
		if level<=part[1]:return part[3] if part.size()>3 else Vector2.ZERO
	var last:Array=entry.sections.back()
	return last[3] if last.size()>3 else Vector2.ZERO

func landing_polygon(half:Vector2,cut:float)->Array:
	var x=half.x
	var z=half.y
	var t=1.-cut*2.
	return [Vector3(-x*t,0,-z),Vector3(x*t,0,-z),Vector3(x,0,-z*t),Vector3(x,0,z*t),
		Vector3(x*t,0,z),Vector3(-x*t,0,z),Vector3(-x,0,z*t),Vector3(-x,0,-z*t)]

var bk_cuffs:SurfaceTool
var bk_cuff_count:=0
func bk_setback(low:Vector2,high:Vector2,y:float):
	# Three continuous metal rings seal the slab. They stop below the
	# sill and never cross the lift shaft. Merge them in each district.
	var previous=[]
	for row in [[low,-.09],[low*1.012,.052],[low*1.009,.23],[high,.638]]:
		var path=landing_polygon(row[0],BK_CHAMFER)
		for j in 8:path[j]=pose*(path[j]+Y*(y+row[1]))
		if previous:
			for j in 8:
				var next=(j+1)%8
				var a:Vector3=previous[j]
				var b:Vector3=previous[next]
				var c:Vector3=path[next]
				var d:Vector3=path[j]
				var n=(d-a).cross(b-a).normalized()
				add_face(bk_cuffs,[a,b,c,d],n)
		previous=path
	bk_cuff_count+=1

func bk_shaft(b:Dictionary):
	if b.id==CORE_ID:
		Core009.shaft(self,b)
		return
	bk_shaft_today(b)

func bk_shaft_today(b:Dictionary):
	var k=int(b.s*997.)+int(b.m)
	var skin:String=BK_TONES[k%BK_TONES.size()]
	var alt:String=BK_TONES[(k+1+int(b.s*31.)%3)%BK_TONES.size()]
	var dir=1. if int(b.s*100.)%2==0 else -1.
	var previous=Vector2.ZERO
	var own=BkVariant.of(b.id)
	if own!=null:
		var t={"skin":skin,"alt":alt}
		own.apply_tones(self,b,t)
		skin=t.skin
		alt=t.alt
	for part in bk_sections(b):
		var bottom=BK_LOBBY+(part[0]-1)*BK_PITCH
		var cap=BK_LOBBY+part[1]*BK_PITCH
		var half:Vector2=part[2]
		if previous!=Vector2.ZERO:bk_setback(previous,half,bottom)
		var w=2.*half.x
		var d=2.*half.y
		bk_oct(0,0,bottom,cap,w,d,skin,"bk_shell" if own==null else own.shaft_mesh(self,w,d,bottom,cap))
		if own==null or not own.drew(self,"dress",[b,{"index":part[0],"w":w,"d":d,"bottom":bottom,"cap":cap,"k":k+part[0]-1,"dir":dir,"skin":skin,"alt":alt}]):cr_dress(w,d,cap,k+part[0]-1,dir,alt,bottom+.02)
		previous=half
		if part[1]==bk_count(b):
			bk_oct(0,0,cap-.036,cap+.24,w*1.017,d*1.017,"bk_pewter")
			if own!=null and own.drew(self,"crown",[b,{"w":w,"d":d,"cap":cap,"tip":bk_tip_height(b),"dir":dir,"k":k,"skin":skin,"alt":alt}]):pass
			elif bk_crowns.has(b.id):cr_split(bk_crowns[b.id][0],w,d,cap,bk_tip_height(b),-dir if bk_crowns[b.id][1] else dir,skin,alt)
			elif not preload("res://scripts/skyline_profiles.gd").build(self,b.id,w,d,cap,bk_tip_height(b),skin,alt):cr_cap(b.style,w,d,cap,bk_tip_height(b),dir,skin,alt,k)

# ------------------------------------------------------------------ split crowns
var bk_crowns:={}
## Five silhouettes between the last deck (base) and the tip (h). w is made the long axis.
func cr_split(prof:String,w:float,d:float,base:float,h:float,dir:float,main:String,alt:String):
	var turn=d>w
	if turn:
		push(O,PI*.5)
		var tmp=w
		w=d
		d=tmp
	var flank="bk_pewter" if main!="bk_pewter" else "bk_titanium"
	var top=base+minf(2.14,(h-base)*.15)
	var span=h-top
	bk_oct(0,0,base+.09,top,w*.982,d*.982,"bk_dark","bk_oct")
	bk_oct(0,0,top-.17,top+.04,w*.953,d*.953,flank)
	match prof:
		"SC-A": # cleft: two blades either side of a slot, shoulders tapering in
			for s in [-1.,1.]:
				bk_oct(s*w*.275,0.,top,top+span*.56,w*.33,d*.82,main,"bk_taper")
				cr_rake(s*w*.262,0.,top+span*.56,h,w*.25,d*.56,main,s)
			bk_oct(0.,0.,top,top+span*.1,w*.21,d*.5,"bk_dark")
		"SC-B": # offset fork: unequal prongs, slot off centre
			var tall=-dir
			bk_oct(tall*w*.2,0.,top,top+span*.64,w*.48,d*.8,main,"bk_taper")
			cr_rake(tall*w*.2,0.,top+span*.64,h,w*.36,d*.56,main,tall)
			bk_oct(dir*w*.325,0.,top,top+span*.62,w*.23,d*.72,alt)
			cr_rake(dir*w*.325,0.,top+span*.62,top+span*.86,w*.23,d*.72,alt,dir)
		"SC-C": # tapered shoulders in three steps, narrow saddle
			var low=top
			for row in [[.40,.90],[.66,.72],[.86,.53]]:
				var up=top+span*row[0]
				bk_oct(0.,0.,low,up,w*row[1],d*row[1],main if row[1]!=.72 else alt)
				bk_oct(0.,0.,up-.16,up+.06,w*(row[1]+.025),d*(row[1]+.025),flank)
				low=up
			for s in [-1.,1.]:cr_rake(s*w*.15,0.,low,top+span*.96,w*.17,d*.42,main,s)
			bk_oct(0.,0.,low,h,w*.1,d*.36,flank,"bk_taper")
		"SC-D": # deep central reveal between two masses, chisel tops
			bk_oct(0.,0.,top,h-.2,w*.2,d*.56,"bk_dark")
			for s in [-1.,1.]:
				bk_oct(s*w*.29,0.,top,top+span*.78,w*.36,d*.9,main)
				cr_rake(s*w*.29,0.,top+span*.78,top+span*.94,w*.36,d*.9,alt,s)
				for z in [-1.,1.]:bk_oct(s*w*.13,z*d*.4,top,top+span*.86,w*.045,d*.1,flank,"bk_oct",0.,0)
		"SC-E": # trident
			bk_oct(0.,0.,top,top+span*.7,w*.17,d*.74,main)
			cr_rake(0.,0.,top+span*.7,h,w*.17,d*.6,main,dir,true)
			for s in [-1.,1.]:
				var y=top+span*(.6 if s*dir>0. else .5)
				bk_oct(s*w*.32,0.,top,y,w*.17,d*.66,alt,"bk_taper")
				cr_rake(s*w*.32,0.,y,y+span*.2,w*.13,d*.5,alt,s)
	if turn:pop()

# ------------------------------------------------------------------ crown
## A wall with an angled blade end. u,v,su,sv are fractions of w and d.
## The roof is high toward `high` (+1/-1) along x, or along z when `deep`.
func cr_rake(x:float,z:float,l:float,h:float,w:float,d:float,skin:String,sign_x:float,across=false):
	if across:bk_oct(x,z,l,h,d,w,skin,"bk_rake",PI*.5 if sign_x>0. else -PI*.5)
	else:bk_oct(x,z,l,h,w,d,skin,"bk_rake",PI if sign_x>0. else 0.)

# Each roof grows around a continuous core supporting any roof antenna.
# Break up the cross section in both axes so an end-on view is still raked.
func cr_cap(style:String,w:float,d:float,base:float,h:float,dir:float,main:String,alt:String,k:int):
	var turn=posmod(k/3,7) in [0,1,5]
	if turn:
		push(O,PI*.5)
		var tmp=w
		w=d
		d=tmp
	var rise=h-base
	var tall=h>46. and rise>4.3
	var top=base+minf(2.14,rise*(.106 if tall else .22))
	var slot="bk_dark"
	var flank="bk_pewter" if main!="bk_pewter" else "bk_titanium"
	var sweep=1. if k%4<2 else -1.
	var step_height=top+(h-top)*(.27+.059*posmod(k/7,5))
	bk_oct(0,0,base+.09,top,w*.982,d*.982,slot,"bk_oct")
	bk_oct(0,0,top-.17,top+.04,w*.953,d*.953,flank)
	if not tall:
		var y=top+(h-top)*.65
		var n=3+posmod(k,4)
		bk_oct(-dir*w*.136,0.,top,y,w*.648,d*.901,alt,"bk_taper")
		bk_oct(-dir*w*.126,0.,y,h,w*.469,d*.471,main,"bk_oct",0.,0)
		for j in n:
			var z=d*.695*((j+.5)/n-.5)
			var peak=top+(y-top)*(.81-.26*float(j)/n)
			cr_rake(dir*w*.308,z,top,peak,w*.295,d*.558/n,"bk_pewter",-dir)
		if turn:pop()
		return
	var span=h-top
	var offset=top+span*.235
	var step=top+span*.563
	var a=-dir*w
	var b=sweep*d
	match style:
		"blade":
			bk_oct(a*.167,b*.031,top,step,w*.494,d*.611,main)
			cr_rake(a*.186,b*.05,step,h,w*.375,d*.573,main,sweep,true)
			cr_rake(a*.402,b*.045,top,top+span*.864,w*.124,d*.714,flank,dir)
			cr_rake(-a*.225,-b*.102,top,step_height+span*.23,w*.374,d*.664,alt,-sweep,true)
			cr_rake(-a*.378,b*.237,top,step_height,w*.201,d*.372,flank,-dir)
			cr_rake(a*.159,b*.365,top,step_height+span*.295,w*.24,d*.148,"bk_dark",-dir)
		"slab":
			bk_oct(-a*.109,-b*.013,top,step,w*.588,d*.827,main,"bk_taper")
			cr_rake(-a*.12,-b*.017,step,h,w*.427,d*.593,main,dir)
			cr_rake(a*.33,-b*.073,top,top+.773*span,w*.214,d*.682,alt,-sweep,true)
			cr_rake(-a*.389,b*.113,top,top+.86*span,w*.119,d*.517,flank,sweep,true)
			cr_rake(a*.175,b*.257,top,step_height,w*.357,d*.335,alt,-dir)
		"twin":
			for side in [-1.,1.]:
				var y=h if side>0. else top+span*.72
				var knee=lerpf(top,y,.64)
				bk_oct(a*.231*side,side*b*.082,top,knee,w*.392,d*.619,main if side>0. else alt)
				cr_rake(a*.231*side,side*b*.083,knee,y,w*.35,d*.558,main if side>0. else alt,side*sweep,true)
				cr_rake(a*.387*side,-side*b*.205,top,knee,w*.14,d*.369,flank,side*dir)
			bk_oct(0.,0.,top,step_height,w*.416,d*.783,slot)
		"ribbed":
			bk_oct(.038*a,0.,top,step,w*.416,d*.727,flank)
			cr_rake(.041*a,-.036*b,step,h,w*.361,d*.635,main,sweep,true)
			for side in [-1.,1.]:
				var p=a*side
				var y=top+span*(.713+side*.111)
				cr_rake(p*.276,-b*.092*side,top,y,w*.188,d*.684,alt,-dir*side)
				cr_rake(p*.414,b*.043,top,y-span*.223,w*.106,d*.539,main,sweep*side,true)
		"bullet","drum":
			var drum=style=="drum"
			var neck=top+span*(.49 if drum else .763)
			var wide=.719 if drum else .603
			bk_oct(0,0,top,neck,w*wide,d*.782,alt,"bk_taper")
			cr_rake(0,0,neck,h,w*wide*.723,d*.567,main,sweep,true)
			for s in [-1.,1.]:
				bk_oct(a*.318*s,b*.046*s,top,offset,w*.28,d*.731,flank)
				cr_rake(a*.322*s,b*.046*s,offset,top+span*(.633+.186*s),w*.274,d*.662,main,dir*s)
		_:
			cr_rake(0,0,top,h,w*.734,d*.753,main,dir,true)
			cr_rake(-w*.343,0,top,step,w*.217,d*.839,alt,-dir)
	# Recessed end machinery. Each comb has a shoulder at its foot and
	# a dark slot against the roof. There is always a physical load path.
	var step_count=2+posmod(k/11,3)
	var spread=.246 if step_count<4 else .299
	for j in step_count:
		var xpos=a*(.133+(float(j)/(step_count-1)-.5)*spread)
		var reach=lerpf(offset,step_height,.38)+span*.145*float(j)/step_count
		var zpos=-b*.41
		bk_oct(xpos,zpos,top,reach,w*.054,d*.124,flank,"bk_oct",0.,0)
		cr_rake(xpos,zpos,reach,reach+span*.133,w*.049,d*.109,alt,sweep,true)
	bk_oct(0,0,top,h,w*.097,d*.092,"bk_pewter","bk_taper",0.,0)
	if h>60. and style!="drum":
		var aerials=1+int(style in ["ribbed","slab","twin"])+int(k%5==0)
		var pick=posmod(k/5,7)
		for j in aerials:
			var dist=1. if j==0 else (-1. if j==1 else .559)
			var x=a*dist*(.319 if j!=2 else .254)
			var z=b*(.132 if j==0 else -.177)
			var anchor=top+span*(.61-j*.127)
			var reach=h+minf(rise*.886,h*.21)*(.42+.098*pick)-span*j*.358
			var r=.285 if j==0 else .177
			bk_oct(x,z,top,anchor,w*.058,d*.057,"bk_pewter","bk_taper",0.,0)
			box(Vector3(x,(anchor+reach)*.5,z),Vector3(r,reach-anchor,r),"steel",0.,0)
			box(Vector3(x,reach-minf(1.74,span*.17),z),Vector3(r*1.94,.372,r*1.94),"bk_edge",0.,0)
			if j==0:
				var notch=anchor+(reach-anchor)*.44
				bk_oct(x,z,anchor,notch,r*2.11,r*2.11,"bk_bronze","bk_taper",0.,0)
	if turn:pop()

## Long reinforcing vanes run up the chamfered edges of the occupied floors.
func cr_prop(sx:float,sz:float,y0:float,y1:float,t:float,along:float,w:float,d:float,mat:String,sloped=false,sh=1):
	var cut=Vector2(BK_CHAMFER*w,BK_CHAMFER*d)
	var n=Vector3(sx*cut.y,0,sz*cut.x)/cut.length()
	var mid=Vector3(sx*w*(.5-BK_CHAMFER*.5),(y0+y1)*.5,sz*d*(.5-BK_CHAMFER*.5))
	var size=Vector3(t,y1-y0,cut.length()*along)
	shape("bk_wedge" if sloped else "box",mid+n*t*.5,size,mat,atan2(-n.z,n.x),sh)

const FR_GLASS:=.272        # half-width of the glazed ribbon, as a share of the face (see BK_SHADER)
const FR_FLAT:=.34          # half-width of the flat face before the chamfer starts
const FR_TALL:=25.0         # dressed height from which a tower gets the full treatment

## A piece on one face. along_x: the face runs along x and looks towards z. side +-1 picks the face.
## u0..u1 are shares of the face's length, t is how far it stands off the shaft.
func fr_face(along_x:bool,side:float,u0:float,u1:float,y0:float,y1:float,t:float,w:float,d:float,mat:String,kind="box",sh=1):
	if y1-y0<.3:return
	var length:=w if along_x else d
	var wall:=(d if along_x else w)*.5
	var u:=(u0+u1)*.5*length
	var wide:=absf(u1-u0)*length
	var p:=Vector3(u,(y0+y1)*.5,side*(wall+t*.5)) if along_x else Vector3(side*(wall+t*.5),(y0+y1)*.5,u)
	shape(kind,p,Vector3(wide,y1-y0,t) if along_x else Vector3(t,y1-y0,wide),mat,0.,sh)

## The diagonal fold that closes a step: full depth at the foot, nothing at the head.
func fr_fold(along_x:bool,side:float,u0:float,u1:float,y0:float,y1:float,t:float,w:float,d:float,mat:String):
	if y1-y0<.3:return
	var length:=w if along_x else d
	var wall:=(d if along_x else w)*.5
	var u:=(u0+u1)*.5*length
	var wide:=absf(u1-u0)*length
	var out:=Vector3(0,0,side) if along_x else Vector3(side,0,0)
	var p:=out*(wall+t*.5)+Vector3(u if along_x else 0.,(y0+y1)*.5,0. if along_x else u)
	shape("bk_wedge",p,Vector3(t,y1-y0,wide),mat,atan2(-out.z,out.x),1)

## A heavy spine on one flank of a face: thick lower leg, fold, thinner upper leg, and a
## matching pier round the corner so it reads as one load-bearing member.
func fr_spine(along_x:bool,side:float,flank:float,y0:float,knee:float,y1:float,t:float,w:float,d:float,mat:String,cap_mat:String):
	var fold:=minf(minf((y1-knee)*.6,(knee-y0)*.6),clampf(t*6.,2.5,13.))
	var a:=flank*(FR_GLASS+.002)
	var b:=flank*(FR_FLAT+.025)              # just past the arris, into the corner pier
	fr_face(along_x,side,a,b,y0,knee,t,w,d,mat,"bk_oct")
	fr_fold(along_x,side,a,b,knee,knee+fold,t,w,d,cap_mat)
	fr_face(along_x,side,a,b,knee+fold,y1,t*.55,w,d,mat,"bk_oct")
	var sx:float=flank if along_x else side
	var sz:float=side if along_x else flank
	var corner:=minf(w,d)*.048
	cr_prop(sx,sz,y0,knee-fold,corner,.94,w,d,mat)
	cr_prop(sx,sz,knee-fold,knee+fold*.3,corner,.94,w,d,cap_mat,true)
	# the upper leg keeps a slimmer pier, so the member carries on to its head
	cr_prop(sx,sz,knee+fold*.3,y1-fold*.5,corner*.55,.5,w,d,mat)
	cr_prop(sx,sz,y1-fold*.5,y1,corner*.55,.5,w,d,cap_mat,true)

## Dark breaks beside a spine: unequal lengths, unequal gaps.
func fr_recess(along_x:bool,side:float,flank:float,y0:float,y1:float,pattern:int,w:float,d:float):
	var runs:Array=[[.04,.31,.37,.55,.66,.94],[.10,.22,.28,.69,.76,.90],[.02,.46,.58,.72,.79,.97]][pattern%3]
	var H:=y1-y0
	for i in 3:
		var from:float=y0+H*runs[i*2]
		var to:float=y0+H*runs[i*2+1]
		fr_face(along_x,side,flank*(FR_GLASS+.001),flank*(FR_GLASS+.024),from,to,.09,w,d,"bk_dark","box",0)
		# a short lintel caps each break and throws the shadow
		fr_face(along_x,side,flank*(FR_GLASS+.001),flank*(FR_GLASS+.04),to,to+.34,.3,w,d,"bk_pewter","box",0)

func cr_dress(w:float,d:float,base:float,k:int,dir:float,alt:String,start_y:float):
	var y0:float=start_y
	var y1:=base-.12
	var H:=y1-y0
	if H<2.:return
	var along_x:=w>=d                              # long faces
	var lot_across:=(d if along_x else w)/BK_SPAN
	var lot_along:=(w if along_x else d)/BK_SPAN
	var t:=lot_across*.052                         # .055 of the lot is free outside the shaft
	var t_end:=lot_along*.052
	var other:="bk_patina" if alt!="bk_patina" else "bk_pewter"
	var pick:=posmod(k/3,3)
	if H<FR_TALL:
		# low blocks: one buttress spine and an end plate, no collar
		fr_face(along_x,1.,dir*(FR_GLASS+.002),dir*(FR_FLAT-.002),y0,y0+H*.72,t*.8,w,d,alt,"bk_oct")
		fr_fold(along_x,1.,dir*(FR_GLASS+.002),dir*(FR_FLAT-.002),y0+H*.72,y0+H*.9,t*.8,w,d,"bk_pewter")
		cr_prop(-dir,-1.,y0,y0+H*.42,minf(w,d)*.044,.6,w,d,"bk_pewter",true)
		fr_face(not along_x,dir,-dir*.33,-dir*.28,y0+H*.2,y0+H*.8,t_end*.5,w,d,other,"box",0)
		return
	# two spines, on opposite long faces and opposite flanks, breaking at different heights
	var knee_a:float=y0+H*[.64,.71,.57][pick]
	var knee_b:float=y0+H*[.38,.45,.31][posmod(k,3)]
	var top_b:float=y0+H*(.80 if k%2==0 else .91)
	fr_spine(along_x,1.,dir,y0,knee_a,y1,t,w,d,alt,"bk_pewter")
	fr_spine(along_x,-1.,-dir,y0,knee_b,top_b,t*.86,w,d,"bk_pewter",alt)
	fr_recess(along_x,1.,-dir,y0+1.,y1-1.,pick,w,d)
	fr_recess(along_x,-1.,dir,y0+H*.12,y1-1.,pick+1,w,d)
	# stepped armour collar: unequal lugs on the two free corners and their flanks
	var collar:float=y0+H*[.52,.78,.44][posmod(k/7,3)]
	var tall:=clampf(H*.12,3.5,12.)
	var corner:=minf(w,d)*.048
	for face_side in [1.,-1.]:
		var flank:float=-dir if face_side>0. else dir
		var sx:float=flank if along_x else face_side
		var sz:float=face_side if along_x else flank
		var from:float=collar+(0. if face_side>0. else -tall*.6)
		cr_prop(sx,sz,from,from+tall,corner,1.,w,d,other,false)
		cr_prop(sx,sz,from+tall,from+tall*1.45,corner,1.,w,d,"bk_pewter",true)
		cr_prop(sx,sz,from-tall*.5,from,corner*.62,.8,w,d,"bk_pewter",false,0)
		fr_face(along_x,face_side,flank*(FR_GLASS+.046),flank*(FR_FLAT+.02),from-tall*.2,from+tall*.85,t*.82,w,d,other)
	# end faces: one long rib and one offset slot each, mirrored by no one
	for end in [-1.,1.]:
		var flank:float=end*dir
		var reach:float=y0+H*(.66 if end>0. else .43)
		fr_face(not along_x,end,flank*(FR_GLASS+.008),flank*(FR_GLASS+.046),y0,reach,t_end*(.72 if end>0. else .5),w,d,"bk_pewter","bk_oct")
		fr_fold(not along_x,end,flank*(FR_GLASS+.008),flank*(FR_GLASS+.046),reach,reach+minf(y1-reach,3.),t_end*(.72 if end>0. else .5),w,d,alt)
		fr_face(not along_x,end,-flank*(FR_GLASS+.006),-flank*(FR_GLASS+.03),y0+H*.3,y1-H*(.08 if end>0. else .24),.09,w,d,"bk_dark","box",0)

func bk_mast(m:Dictionary,top_y:float):
	var sink:float=.62
	push(Vector3(m.x,top_y-sink,m.z),m.a)
	stick(O,Y*(m.h+sink),.696,.696,"bk_edge",0)
	box(Y*(sink-.66),Vector3(1.286,2.177,1.283),"bk_pewter",0.,0)
	for f in [.34,.62]:
		box(Y*(sink+m.h*f),Vector3(m.w*(1.-f*.5),.35,m.d*.22),"bk_pewter",0.,0)
		box(Y*(sink+m.h*f),Vector3(m.w*.22,.35,m.d*(1.-f*.5)),"bk_pewter",0.,0)
	pop()

## Lobby walls, roof and door frame: always drawn so no tower floats.
func bk_lobby_shell(b:Dictionary):
	if b.id==CORE_ID:
		Core009.shell(self,b)
		Core009Glass.draw(self,b)
		return
	bk_lobby_shell_today(b)

func bk_lobby_shell_today(b:Dictionary):
	var w:float=b.w
	var d:float=b.d
	var k=int(b.s*997.)+int(b.m)
	var mat:String=BK_TONES[(k+4)%BK_TONES.size()]
	var own=BkVariant.of(b.id)
	if own!=null:
		var picked={"lobby":mat}
		own.apply_tones(self,b,picked)
		mat=picked.lobby
	var t=BK_WALL-.3          # solid wall; the last .3 m out is for ribs
	var front=(w-BK_DOOR)*.5
	box(Vector3(0,BK_LOBBY*.5,-d*.5+.3+t*.5),Vector3(w-.6,BK_LOBBY,t),mat)
	for s in [-1.,1.]:
		box(Vector3(s*(w*.5-.3-t*.5),BK_LOBBY*.5,0),Vector3(t,BK_LOBBY,d-.6),mat)
		box(Vector3(s*(BK_DOOR*.5+(front-.3)*.5),BK_LOBBY*.5,d*.5-.3-t*.5),Vector3(front-.3,BK_LOBBY,t),mat)
		# angled jambs and highlight, clear of the opening
		box(Vector3(s*(BK_DOOR*.5+.2),BK_DOOR_H*.5,d*.5-.2),Vector3(.3,BK_DOOR_H,.36),"bk_edge",0.,0)
		stick(Vector3(s*(BK_DOOR*.5+1.5),0,d*.5-.15),Vector3(s*(BK_DOOR*.5+.45),BK_LOBBY,d*.5-.15),.55,.3,"bk_pewter",0)
	box(Vector3(0,(BK_DOOR_H+BK_LOBBY)*.5,d*.5-.3-t*.5),Vector3(BK_DOOR,BK_LOBBY-BK_DOOR_H,t),mat)
	box(Vector3(0,BK_DOOR_H+.18,d*.5-.12),Vector3(BK_DOOR+1.3,.3,.24),"bk_edge",0.,0)
	box(Vector3(0,BK_DOOR_H+.52,d*.5-.2),Vector3(BK_DOOR+2.2,.26,.4),"bk_dark",0.,0)
	box(Vector3(0,BK_DOOR_H+.09,d*.5-.31),Vector3(BK_DOOR-.2,.08,.1),"bk_warm",0.,0)
	# Keep the soffit clear of the streamed first floor at BK_LOBBY.
	# The old coincident top faces flashed to tread plate at oblique angles.
	var soffit=.18
	var center_y=BK_LOBBY-.24+soffit*.5
	var z=bk_hoist(d)
	for s in [-1.,1.]:
		var rx=(w-.6)*.5
		var rz=(d-.6)*.5
		var gap=rz-z*s-BK_BAY
		box(Vector3(s*(rx+BK_BAY)*.5,center_y,0),Vector3(rx-BK_BAY,soffit,d-.6),"bk_pewter",0.,0)
		box(Vector3(0,center_y,z+s*(BK_BAY+gap*.5)),Vector3(BK_BAY*2.,soffit,gap),"bk_pewter",0.,0)

## Unassigned interiors use wall trim, recessed lamps and a clear lift aisle.
const BK_HEAD:=3.0
const BK_RELIEF:=.09
const BK_LIFT_HALF:=2.14       # lift enclosure half-width that ceiling work stays clear of
const BK_LIFT_REACH:=2.25      # and half-depth about bk_hoist(d)

## 0 piers and straight coves, 1 raked vanes and cross coves, 2 canted bays and a ring cove.
func bk_lobby_kind(style:String)->int:
	if style in ["slab","ribbed"]:return 0
	if style in ["blade","twin","bullet"]:return 1
	return 2

func bk_fit(b:Dictionary):
	if b.id==CORE_ID:
		# the dining room replaces the generic lobby trim, which would cross it
		var hz9:float=bk_hoist(b.d)
		bk_lobby_floor(b.w,b.d,b.w*.5-BK_WALL,b.d*.5-BK_WALL,hz9,bk_lobby_kind(b.style))
		Core009Mess.draw(self,b)
		Core009Mess.lights(self,b)
		bk_lobby_lift(Z*hz9)
		return
	var w:float=b.w
	var d:float=b.d
	var kind:=bk_lobby_kind(b.style)
	var seed_n:=int(b.s*997.)+int(b.m)
	var ix:=w*.5-BK_WALL
	var iz:=d*.5-BK_WALL
	var hz:float=bk_hoist(d)
	var own=BkVariant.of(b.id)
	var keep_props:bool=own==null or own.keeps_props
	if keep_props:bk_lobby_floor(w,d,ix,iz,hz,kind)
	else:box(Vector3(0,-.014,0),Vector3(w-.8,.05,d-.8),"basalt",0.,0)
	if own!=null:BkVariant.draw(self,own.ground_pieces(self,b))
	if own!=null and own.drew(self,"lobby",[b,{"ix":ix,"iz":iz,"hz":hz,"kind":kind,"seed":seed_n}]):
		bk_lobby_lift(Z*hz)
		return
	# walls: [centre on the collision face, along, into the room, length]
	var faces:=[[Vector3(0,0,-iz),X,Z,ix*2.],[Vector3(-ix,0,0),Z,X,iz*2.],[Vector3(ix,0,0),Z,-X,iz*2.]]
	var front:=ix-BK_DOOR*.5-1.2
	if front>2.:
		for s in [-1.,1.]:
			faces.append([Vector3(s*(BK_DOOR*.5+1.2+front*.5),0,iz),X,-Z,front])
	for f_i in (faces.size() if keep_props else 0):
		bk_lobby_wall(faces[f_i],kind,seed_n+f_i)
	bk_lobby_ceiling(ix,iz,hz,kind)
	bk_lobby_lift(Z*hz)

## A box laid on a wall: u along it, y up, standing `out` metres off the collision face.
func bk_on_wall(f:Array,u:float,y:float,size_u:float,size_y:float,out:float,mat:String,lift:=0.):
	var along:Vector3=f[1]
	var into:Vector3=f[2]
	var at:Vector3=f[0]+along*u+into*(lift+out*.5-.01)+Y*y
	box(at,Vector3(size_u,size_y,out+.02) if absf(along.x)>.5 else Vector3(out+.02,size_y,size_u),mat,0.,0)

## A flat bar in the wall plane from (u0,y0) to (u1,y1).
func bk_wall_bar(f:Array,u0:float,y0:float,u1:float,y1:float,wide:float,out:float,mat:String):
	var along:Vector3=f[1]
	var into:Vector3=f[2]
	var lift:Vector3=into*(out*.5-.01)
	stick(f[0]+along*u0+Y*y0+lift,f[0]+along*u1+Y*y1+lift,wide,out+.02,mat,0,into)

func bk_lobby_wall(f:Array,kind:int,n_seed:int):
	var length:float=f[3]
	var n:=maxi(1,roundi(length/10.5))
	var bay:=length/n
	# Layered head across the whole wall: three steps, deeper as they rise.
	bk_on_wall(f,0.,3.19,length-.1,.2,.16,"bronze")
	bk_on_wall(f,0.,3.62,length-.1,.42,.10,"gunmetal")
	bk_on_wall(f,0.,4.62,length-.1,.34,.34,"gunmetal")
	for i in n+1:
		var u:=clampf((float(i)/n-.5)*length,-length*.5+.24,length*.5-.24)
		bk_on_wall(f,u,BK_HEAD*.5,.46,BK_HEAD,BK_RELIEF,"gunmetal")
		if kind==1:bk_wall_bar(f,u,3.1,u,4.9,.3,.5,"bronze")
		else:bk_on_wall(f,u,4.05,.62 if kind==0 else .4,1.3,.46,"bronze" if kind==0 else "verdigris")
	for i in n:
		var u:=(float(i+.5)/n-.5)*length
		var open:=bay-.9
		# back of the bay: metals take turns so no wall reads as one sheet
		var skin:String=["verdigris","bronze","oxide"][(i+n_seed)%3]
		bk_on_wall(f,u,1.62,open,2.6,.012,skin)
		var half:=open*.5-.12
		match kind:
			0:
				# inset frame: a dark reveal and two narrow standing vanes
				bk_on_wall(f,u,1.66,open*.44,2.34,.018,"bk_dark",.012)
				for s in [-1.,1.]:bk_on_wall(f,u+s*open*.3,1.62,.14,2.48,.075,"brass")
			1:
				# raked vanes leaning into the bay
				for s in [-1.,1.]:
					bk_wall_bar(f,u+s*half,.42,u+s*half*.42,2.82,.2,.07,"gunmetal")
					if s==(1. if i%2==0 else -1.):bk_wall_bar(f,u+s*half*.72,.42,u+s*half*.2,2.5,.07,.05,"brass")
			2:
				# canted head over a recessed centre
				for s in [-1.,1.]:
					bk_wall_bar(f,u+s*half,.36,u+s*half,2.24,.16,.08,"gunmetal")
					bk_wall_bar(f,u+s*half,2.2,u+s*half*.55,2.92,.16,.08,"gunmetal")
				bk_on_wall(f,u,1.46,open*.34,1.9,.02,"bk_dark",.012)
		if (i+n_seed)%2==0:bk_on_wall(f,u,1.7,.09,1.7,.02,"bk_warm",.03)

## A hung trough with a warm underside broken into slots. Split where it would cross the lift.
func bk_cove(x:float,z:float,length:float,along_x:bool,hz:float,y:=4.46):
	var spans:=[[-length*.5,length*.5]]
	var across:=absf(z-hz) if along_x else absf(x)
	var reach:=BK_LIFT_REACH if along_x else BK_LIFT_HALF
	var half_hole:=BK_LIFT_HALF if along_x else BK_LIFT_REACH
	var mid:=-x if along_x else hz-z
	if across<reach+.55:spans=[[-length*.5,minf(length*.5,mid-half_hole)],[maxf(-length*.5,mid+half_hole),length*.5]]
	var dir:=X if along_x else Z
	var centre:=Vector3(x,0,z)
	for s in spans:
		var run:float=s[1]-s[0]
		if run<1.6:continue
		var at:Vector3=centre+dir*((s[0]+s[1])*.5)
		var roof:=4.97
		var deep:=roof-(y-.12)
		box(at+Y*(roof-deep*.5),Vector3(run,deep,1.02) if along_x else Vector3(1.02,deep,run),"gunmetal",0.,0)
		box(at+Y*(y-.135),Vector3(run-.24,.03,.6) if along_x else Vector3(.6,.03,run-.24),"bk_lamp",0.,0)
		var slots:=maxi(1,floori(run/5.))
		for k in slots:
			var p:Vector3=at+dir*((float(k+.5)/slots-.5)*(run-.3))
			box(p+Y*(y-.19),Vector3(.2,.08,1.04) if along_x else Vector3(1.04,.08,.2),"bronze",0.,0)

func bk_lobby_ceiling(ix:float,iz:float,hz:float,kind:int):
	match kind:
		0:
			var x:=maxf(ix*.46,BK_LIFT_HALF+.7)
			for s in [-1.,1.]:bk_cove(s*x,0.,iz*2.-2.2,false,hz)
		1:
			var rows:=maxi(2,roundi(iz*2./13.))
			for i in rows:
				var z:=(float(i+.5)/rows-.5)*(iz*2.-1.6)
				bk_cove(0.,z,minf(ix*1.5,ix*2.-2.4),true,hz)
		2:
			var x:=maxf(ix*.6,BK_LIFT_HALF+.7)
			var z:=iz*.6
			for s in [-1.,1.]:
				bk_cove(s*x,0.,z*2.+1.,false,hz)
				bk_cove(0.,s*z,x*2.-1.04,true,hz,4.40)

## Stone field with angled metal joints and raised wear strips; nothing above 2.2 cm.
func bk_lobby_floor(w:float,d:float,ix:float,iz:float,hz:float,kind:int):
	box(Vector3(0,-.014,0),Vector3(w-.8,.05,d-.8),"basalt",0.,0)
	var near:=hz+BK_LIFT_REACH       # joints stop short of the lift
	var far:=iz-.35
	var run:=far-near
	for s in [-1.,1.]:
		# wear strips framing the walk from the door to the lift
		box(Vector3(s*1.5,.015,(near+far)*.5),Vector3(.34,.012,run),"gunmetal",0.,0)
		box(Vector3(s*1.76,.016,(near+far)*.5),Vector3(.05,.012,run),"brass",0.,0)
		# border following the walls
		box(Vector3(s*(ix-.75),.013,0),Vector3(.55,.01,iz*2.-1.2),"gunmetal",0.,0)
	box(Vector3(0,.013,-iz+.75),Vector3(ix*2.-2.05,.01,.55),"gunmetal",0.,0)
	var edge:=ix-1.1
	var rows:=maxi(2,roundi(run/8.))
	for i in rows:
		var z:=near+run*(i+.5)/rows
		for s in [-1.,1.]:
			var bend:=0. if kind==0 else (run/rows*.34 if kind==1 else -run/rows*.28)
			var from:=Vector3(s*1.82,.012,z)
			var to:=Vector3(s*edge,.012,clampf(z+bend,near,far))
			if edge>2.4:stick(from,to,.075,.012,"brass" if i%2==0 else "steel",0,Y)
			if kind==2 and edge>4. and i<rows-1:
				box(Vector3(s*(1.82+edge)*.5,.012,z+run/rows*.5),Vector3(.075,.01,run/rows*.7),"steel",0.,0)

func bk_lobby_lift(loc:Vector3):
	for s in [-1.,1.]:
		box(loc+Vector3(s*1.89,2.58,0.),Vector3(.22,5.16,3.942),"steel")
		box(loc+Vector3(s*1.78,2.39,1.94),Vector3(.33,4.78,.23),"oxide")
		box(loc+Vector3(s*1.698,2.17,2.075),Vector3(.052,3.91,.046),"bk_warm",0.,0)
		stick(loc+Vector3(s*1.606,3.06,1.96),loc+Vector3(s*1.21,3.541,1.96),.187,.3,"brass",0)
	box(loc+Vector3(0,2.59,-1.87),Vector3(3.61,5.18,.18),"bk_pewter",0.,0)
	box(loc+Vector3(0,4.35,1.88),Vector3(3.59,1.46,.26),"bk_dark",0.,0)
	box(loc+Vector3(0,3.601,1.91),Vector3(3.56,.16,.26),"bronze",0.,0)
	box(loc+Vector3(0,3.74,2.027),Vector3(1.824,.054,.04),"bk_lamp",0.,0)

func bk_collide(b:Dictionary):
	var w:float=b.w
	var d:float=b.d
	var front=(w-BK_DOOR)*.5
	if b.id==CORE_ID:
		for row in Core009.walls(b)+Core009Glass.blocks(b):barrier(row[0],row[1],row[2],0.,false,row[3])
		for row in Core009Mess.blocks(b):barrier(row[0],row[1],row[2],row[4],false,row[3])
		core_frame=stage.global_transform*pose
		core_door=Core009.door(b)
	else:
		barrier(Vector3(0,0,-d*.5+BK_WALL*.5),w,BK_WALL,0.,false,BK_LOBBY)
		for s in [-1.,1.]:
			barrier(Vector3(s*(w*.5-BK_WALL*.5),0,0),BK_WALL,d,0.,false,BK_LOBBY)
			barrier(Vector3(s*(BK_DOOR*.5+front*.5),0,d*.5-BK_WALL*.5),front,BK_WALL,0.,false,BK_LOBBY)

	var c=Z*bk_hoist(d)
	for i in [-1.,1.]:
		barrier(c+X*(i*1.817),.428,4.117,0.,false,4.82)
	barrier(c-Z*1.817,3.79,.373,0.,false,4.82)
	var own=BkVariant.of(b.id)
	if own!=null:
		for p in own.ground_pieces(self,b):
			if BkVariant.solid(p):barrier(p.at,p.size.x,p.size.z,p.yaw,false,p.size.y)

func bk_register(b:Dictionary):
	shell_entries[b.id]={
		"at":here(O),
		"outside":Vector3(b.approach.x,0.,b.approach.z),
		"inside":here(Vector3(0,0,b.d*.5-2.4)),
		"yaw":b.a,
		"half":Vector2(b.w,b.d)*.5,
		"hoist":bk_hoist(b.d),"count":bk_count(b),"code":b.id, "style":b.style, "h":b.h,
		"tier":b.tier,"sections":bk_sections(b),
		"pier":-1 if b.pier==null else ["SE","E","NE","NW","W","SW"].find(b.pier)}
	# Spatial buckets keep the directory at the original 64 named destinations.
	# Entries below describe unfinished construction, not invented room names.
	var c=xx(here(O))
	var radius=Vector2(b.w,b.d).length()*.5
	for ix in range(floori((c.x-radius)/32.),floori((c.x+radius)/32.)+1):
		for iz in range(floori((c.y-radius)/32.),floori((c.y+radius)/32.)+1):
			var key=Vector2i(ix,iz)
			if not shell_cells.has(key):shell_cells[key]=[]
			shell_cells[key].append(b.id)
	ground_light(here(Vector3(.0,0.,b.d*.5-.28)),9.31,int(b.m)%3!=1)

func lobby_at(p:Vector3)->String:
	if p.y<-.3 or p.y>BK_LOBBY:return ""
	var cell=Vector2i(floori(p.x/32.),floori(p.z/32.))
	for id in shell_cells.get(cell,[]):
		var entry=shell_entries[id]
		var point=xx(p-entry.at).rotated(entry.yaw).abs()
		if point.x<entry.half.x and point.y<entry.half.y-.121:return id
	return ""


# Merge only matching mesh, district and shadow/range classes. Keep individual
# transforms, UVs, and material IDs so the real openings and recesses survive.
func bk_pack_alloys():
	var palette=["bk_titanium","bk_pewter","bk_patina","bk_bronze"]
	var groups={}
	for key:String in batches:
		if key.get_slice(":",1) not in palette:continue
		var target=key.get_slice(":",0)+":bk_packed:"+key.get_slice(":",2)
		if not groups.has(target):groups[target]=[]
		groups[target].append(key)
	for target in groups:
		var keys=groups[target]
		if keys.size()<2:continue
		var combined=[]
		var codes=PackedByteArray()
		for key in keys:
			var code=palette.find(key.get_slice(":",1))
			combined.append_array(batches[key])
			for i in batches[key].size():codes.append(code)
			batches.erase(key)
		batches[target]=combined
		packed_codes[target]=codes
