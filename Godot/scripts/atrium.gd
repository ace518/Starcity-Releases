extends "res://scripts/terrace.gd"
## Navigation chamber and expedition operations.
## Coordinates in the construction routines are relative to the gate's centreline on the deck.
## Positive d goes from the gate toward the illuminated staircase. X runs toward the infirmary.
const A_ROOT=Vector3(0.,291.3,-52.)
const A_GATE=A_ROOT+Vector3(0.,3.035,.0)
const A_DIAL=A_ROOT+Vector3(-6.794,4.704,14.121)
const A_FLIGHT=12.20
const A_DECK=.68
const A_HIGH=3.56
const A_MEET=4.10
const A_RUN=13.68
const A_TOP=17.76
const A_HATCH=Vector2(3.65,5.9)
const A_OFFICE=Vector2(-10.78,6.94)
const A_STAIR=Vector2(-15.45,22.)
const A_GLASS_FRONT=20.72
const A_OUTER=[0.,-4.84,5.12,-1.84,9.,-3.65,13.57,-3.65,19.,.61,19.,29.15,10.4,33.,-10.4,33.,-19.,29.15,-19.,.61,-13.57,-3.65,-9.,-3.65,-5.12,-1.84]
const A_OPS=[-17.65,12.65,-16.45,10.38,-7.94,10.38,-6.64,12.62,-5.02,12.61,-4.49,13.46,-5.39,14.97,-4.26,16.92,-2.25,17.76,-2.25,20.86,-6.07,22.39,-9.75,22.26,-12.34,22.89,-12.34,16.,-15.57,16.]
const A_OFFICE_POLY=[-14.83,3.73,-10.2,-.36,-6.34,3.53,-8.13,6.94,-13.,6.94]
const A_CONFERENCE=[2.25,17.76,4.26,16.92,5.39,14.97,4.51,13.45,5.02,12.57,6.64,12.62,7.94,10.38,14.71,10.38,17.25,14.7,15.5,18.24,10.47,22.3,6.07,22.39,2.25,20.86]
const A_BALCONY=[-6.07,22.39,-2.25,20.86,2.25,20.86,6.07,22.39,6.07,27.98,3.1,32.699,-3.1,32.699,-6.07,27.98]
const A_WEDGE=[2.49,6.34,9.78,12.57,13.68]
const A_HALF=[5.12,2.73,2.73,4.36,4.36]
const A_BANDS=[-1.,1.]
var a_rooms={}
var a_faces={}
var a_palette_ready=false
var a_window_shader:ShaderMaterial
var a_outline=PackedVector2Array()
var a_reflections=[]
var a_diffusers=[]
var a_daylight=1.
var a_chamber_ready=false
var a_label_locs={}

func a_poly(flat:Array)->PackedVector2Array:
	var out=PackedVector2Array()
	for i in range(0,flat.size()-1,2):out.append(Vector2(flat[i],flat[i+1]))
	return out
func a_world(x:float,h:float,d:float)->Vector3:
	return Vector3(x,h,d)+A_ROOT
func a_flat(p:Vector2,h=0.)->Vector3:
	return Vector3(p.x,h,p.y)
func a_local(p:Vector3)->Vector2:
	return Vector2(p.x-A_ROOT.x,p.z-A_ROOT.z)
func a_atrium_limits(p:Vector3)->bool:
	var v=p-A_ROOT
	return absf(v.x)<19.2 and v.z<33.235 and v.z> -5.12 and v.y> -2.51 and v.y<15.5
func a_in_stair(v:Vector2)->bool:
	return v.x<= -12.29 and v.x>= -18.62 and v.y>=15.98 and v.y<=28.02
func a_stair_height(v:Vector2,last_y:float)->float:
	var z=v.y-52.
	if v.x>=-15.47:
		if z< -31.91:
			if last_y>8.:return A_FLIGHT
			return lerpf(A_HIGH,5.36,clampf((-z-31.91)/2.58,0.,1.))
		if z> -28.09:
			if last_y<8.:return A_HIGH
			return lerpf(A_FLIGHT,10.4,clampf((z+28.09)/2.58,0.,1.))
		return A_HIGH if last_y<8. else A_FLIGHT
	if z< -30.93:return lerpf(5.36,7.88,clampf((z+34.49)/3.56,0.,1.))
	if z> -29.07:return lerpf(7.88,10.4,clampf((z+29.07)/3.56,0.,1.))
	return 7.88
func a_walk_width(d:float,margin=0.)->float:
	# Each tread is an offset of the three original B6 floor-plan edges.
	var f=2.73+margin
	var nudge=margin*.271
	if d<6.34-nudge:f+=(6.34-nudge-d)*.62078
	if d>9.78+nudge:f+=(d-9.78-nudge)*.58423
	return minf(f,5.12 if d<6.34 else 4.36+margin)
func a_ground_height(v:Vector2)->float:
	var x=absf(v.x)
	var d=v.y
	if d<2.49:
		if x<5.12 and d> -4.84+.58594*x:return A_DECK
		return 0.
	if d<12.57:
		var edge=a_walk_width(d)
		var t=maxf(0.,x-edge)
		if d<6.34 or d>9.78:t*=.863
		return A_DECK*clampf(1.-t/1.02,0.,1.)
	if x<2.27 and d<=A_TOP:
		return A_DECK+(A_HIGH-A_DECK)*clampf((d-A_RUN)/(A_TOP-A_RUN),0.,1.)
	if x<4.36 and d<17.83:
		return A_DECK*clampf((17.83-d)/5.26,0.,1.)
	return 0.
func a_upper_height(v:Vector2)->float:
	if v.x>=2.25 and v.y<22.4 and not Geometry2D.is_point_in_polygon(v,a_rooms["balcony"]):
		return lerpf(A_HIGH,A_MEET,clampf((v.x-2.25)/.868,0.,1.))
	return A_HIGH
func a_upper_zone(v:Vector2)->String:
	if v.y>=17.7 and v.y<=20.98 and absf(v.x)<=2.36:return "gate"
	if v.y>=20.76 and v.y<=32.711 and absf(v.x)<6.2 and Geometry2D.is_point_in_polygon(v,a_rooms["balcony"]):return "balcony"
	if v.x< -4.:
		if v.y<=7.04 and Geometry2D.is_point_in_polygon(v,a_rooms["director"]):return "director"
		if v.y>=6.86 and v.y<=10.49 and v.x>= -11.87 and v.x<= -9.69:return "ops"
	if v.x< -2.16 and Geometry2D.is_point_in_polygon(v,a_rooms["ops"]):return "ops"
	if v.x>2.16 and Geometry2D.is_point_in_polygon(v,a_rooms["briefing"]):return "briefing"
	return ""
func atrium_height(p:Vector3)->float:
	return A_ROOT.y+a_stage_height(p-A_ROOT)
func a_stage_height(pos:Vector3)->float:
	var v=xx(pos)
	if a_in_stair(v) and pos.y>2.4:return a_stair_height(v,pos.y)
	if pos.y>10.89:return A_FLIGHT
	if absf(v.x)<2.27 and v.y>A_RUN-.16 and v.y<A_TOP:return a_ground_height(v)
	if pos.y>2.41:return a_upper_height(v)
	return a_ground_height(v)
func atrium_zone(p:Vector3)->String:
	var pos=p-A_ROOT
	var v=xx(pos)
	if a_in_stair(v) and pos.y>2.4:return "skiff_stair"
	if pos.y>10.89:return "skiff" if map_nodes.has("skiff") else ""
	if absf(v.x)<2.27 and v.y>=A_RUN-.12 and v.y<=A_TOP+.06:return "gate"
	if pos.y>2.41:return a_upper_zone(v)
	if Geometry2D.is_point_in_polygon(v,a_outline):return "gate"
	return ""
func terrain(p:Vector3)->float:
	if a_chamber_ready and a_atrium_limits(p):
		if p.y-A_ROOT.y<=10.89 or a_in_stair(a_local(p)):return atrium_height(p)
	return super.terrain(p)
func zone_of(pos:Vector3)->String:
	if a_chamber_ready and a_atrium_limits(pos):
		if pos.y-A_ROOT.y<=10.89 or a_in_stair(a_local(pos)):
			var room=atrium_zone(pos)
			if room!="" or pos.y-A_ROOT.y>2.41:return room
	return super.zone_of(pos)
func a_register():
	a_outline=a_poly(A_OUTER)
	for pair in [["director",A_OFFICE_POLY],["ops",A_OPS],["briefing",A_CONFERENCE],["balcony",A_BALCONY]]:
		a_rooms[pair[0]]=a_poly(pair[1])
	location("gate","Navigation chamber",a_world(0.,.0,14.),19.,"Climb the illuminated stairs to gate operations.",4)
	map_nodes["gate"]["atrium"]=true
	for spec in [
			["ops","Gate operations",a_world(-7.334,A_HIGH,15.285),5.41,"Dial at the forward console. The catwalk leads to the office."],
			["director","Director’s office",a_world(-10.72,A_HIGH,5.845),3.46,"Command desk • west observation gallery"],
			["briefing","Briefing room",a_world(10.52,A_MEET,15.89),5.82,"Expedition conference room • gate overlook"],
			["balcony","Command balcony",a_world(0.,A_HIGH,25.66),3.42,"Twin glass doors • open city view"],
			["skiff_stair","Skiff bay stairs",a_world(-16.99,7.88,22.),2.21,"Operations below • flight deck above"]]:
		location(spec[0],spec[1],spec[2],spec[3],spec[4])
		map_nodes[spec[0]]["atrium"]=true
	outside_link("gate","ops")
	outside_link("gate","briefing")
	outside_link("ops","balcony")
	outside_link("ops","director")
	outside_link("ops","skiff_stair")
	a_chamber_ready=true

# The shaped slabs are batched by material so that structural geometry casts continuous shadows.
func a_flush():
	# a_face vertices have already been transformed from local coordinates.
	var saved=pose
	pose=Transform3D.IDENTITY
	for key in a_faces:
		var t:SurfaceTool=a_faces[key]
		t.index()
		unique(t.commit(),O,mats[key.get_slice(":",0)],0.,key.ends_with(":1"))
	pose=saved
	a_faces.clear()
	a_pack_trim()
	flush()
func a_stage(title:String):
	a_flush()
	start(title,A_ROOT)
	if a_hidden_details:a_capture_detail_band()
func a_face(v:Array,n:Vector3,mat:String,casts=true,uv:Array=[]):
	if v.size()<3:return
	var key=mat+(":1" if casts else ":0")
	if not a_faces.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		a_faces[key]=st
	var t:SurfaceTool=a_faces[key]
	var normal=(pose.basis*n).normalized()
	var flip=(v[1]-v[0]).cross(v[2]-v[0]).dot(n)>0.
	for i in range(1,v.size()-1):
		for j in ([0,i+1,i] if flip else [0,i,i+1]):
			t.set_normal(normal)
			t.set_uv(uv[j] if uv.size()>j else Vector2(v[j].x,v[j].z))
			t.add_vertex(pose*v[j])
func a_plate(poly:PackedVector2Array,high:float,low:float,mat:String,edge="",shadow=true):
	var ids=Geometry2D.triangulate_polygon(poly)
	assert(ids.size()>0)
	for j in range(0,ids.size(),3):
		var up=[]
		var down=[]
		for k in 3:
			up.append(a_flat(poly[ids[j+k]],high))
			down.append(a_flat(poly[ids[j+k]],low))
		a_face(up,Y,mat,shadow)
		if low!=high:a_face(down,-Y,edge if edge!="" else mat,shadow)
	if low!=high:
		var dir=-1. if Geometry2D.is_polygon_clockwise(poly) else 1.
		for j in poly.size():
			var a=a_flat(poly[j],high)
			var b=a_flat(poly[(j+1)%poly.size()],high)
			if a.distance_squared_to(b)<.00001:continue
			var d=Y*(high-low)
			a_face([a,b,b-d,a-d],Y.cross(b-a).normalized()*dir,edge if edge!="" else mat,shadow)
func a_panel(poly:PackedVector2Array,z:float,mat:String,casts=true,offset=Vector2.ZERO,uv_scale=Vector2.ONE):
	var ids=Geometry2D.triangulate_polygon(poly)
	assert(ids.size()>0)
	for j in range(0,ids.size(),3):
		var v=[]
		var tex=[]
		for k in 3:
			var p=poly[ids[j+k]]
			v.append(Vector3(p.x,p.y,z))
			tex.append(p*uv_scale+offset)
		a_face(v,Z,mat,casts,tex)
func a_span(a:Vector2,b:Vector2,y=0.)->float:
	var q=b-a
	push(a_flat((a+b)*.5,y),atan2(-q.y,q.x))
	return q.length()
func a_beam(a:Vector2,b:Vector2,y:float,w:float,h:float,mat:String,sh=1):
	var l=a_span(a,b,y)
	box(O,Vector3(l+.005,h,w),mat,0.,sh)
	pop()
func a_fence(a:Vector2,b:Vector2,y:float,h:float,w=.166):
	var span=a_span(a,b,y)
	barrier(O,span+.042,w,0.,false,h)
	pop()
func a_strip(a:Vector2,b:Vector2,y:float,width:float,mat:String):
	if a.distance_squared_to(b)<.0001:return
	var dir=(b-a).normalized().orthogonal()*width*.5
	a_face([a_flat(a-dir,y),a_flat(b-dir,y),a_flat(b+dir,y),a_flat(a+dir,y)],Y,mat,false)
func a_frame(points:PackedVector2Array,depth:float,width:float,mat:String,loop=true,sh=2):
	for j in range(points.size() if loop else points.size()-1):
		var p=points[j]
		var q=points[(j+1)%points.size()]
		stick(Vector3(p.x,p.y,depth),Vector3(q.x,q.y,depth),width,width*.68,mat,sh)

# The traceries are continuous in metre coordinates across the folded panes.
const A_GLAZING_CODE="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float daylight=1.;
uniform float room_gain=1.;
float sd_segment(vec2 p,vec2 a,vec2 b){
	vec2 q=p-a;
	vec2 d=b-a;
	float t=clamp(dot(q,d)/max(dot(d,d),.0001),0.,1.);
	return length(q-t*d);
}
float bar(float x,float pitch) { return abs(mod(x+pitch*.5,pitch)-pitch*.5); }
float hsh(float n){return fract(sin(n*1.45+16.8)*6181.17);}
void fragment(){
	vec2 s=UV;
	bool plain=s.y<-10.;
	if(plain){s.y+=40.;}
	vec2 bubbles=texture(grain_tex,s*.27).gr-.5;
	vec2 a=s+vec2(.0015,-.002)*bubbles;
	float u=a.x;
	float v=a.y;
	float line=1.;
	float fine=1.;
	float county=floor((u+.33)/.66);
	float x=abs(mod(u+.33,.66)-.33);
	float seam=abs(x-.33);
	float zig=(x-.165)*.59;
	float amber=0.;
	float pale=0.;
	float grain=0.;
	vec3 c;
	if(!plain){
		float offset=.095*mod(abs(county),2.)+.048*mod(abs(county),3.);
		float V=v+offset;
		float Y=V+zig;
		float y=mod(V+.385,.77)-.385;
		float plainBand=1.-smoothstep(.71,1.79,V);
		float m=max(abs(y)-.204+x*.577,x-.132);
		line=min(line,min(x,seam));
		line=min(line,abs(x-.182));
		line=min(line,abs(x-.235));
		line=min(line,bar(Y,.77));
		if(V>1.41){
			line=min(line,abs(m));
			float dy=mod(y+.342,.77);
			if(dy<.271)fine=min(fine,abs(x-.097));
			fine=min(fine,bar(Y-.083,.77));
			if(x>.193)fine=min(fine,bar(V-zig+.151,.385));
		}
		if(V>2.7){
			line=min(line,bar(V-zig+.29,.77));
			line=min(line,abs(x-.053));
			fine=min(fine,bar(V-zig+.261,.77));
			fine=min(fine,bar(Y-.195,.77));
		}
		float cell=floor(Y/.77)*37.+county*117.+step(.184,x)*271.+step(.235,x)*45.;
		float n=hsh(cell);
		amber=smoothstep(2.62,3.891,V-abs(u)*.077)*(.15+.83*step(.391,n));
		amber=max(amber,step(m,-.006)*smoothstep(2.32,3.65,V)*.95);
		amber=max(amber,step(.235,x)*smoothstep(2.515,3.772,V)*.862);
		float secondary=(1.-step(.40,n))*smoothstep(1.38,2.31,V);
		pale=.85+.16*n;
		grain=.78+.22*hsh(floor(Y*2.59)*14.+county);
		vec3 neutral=mix(vec3(.862,.78,.858),vec3(.96,.818,.659),V*.14);
		c=mix(neutral,vec3(.593,.395,.504),secondary*.43);
		c=mix(c,mix(vec3(1.,.723,.138),vec3(.827,.227,.046),.48*n),amber);
		c*=pale*grain;
	}else{
		line=min(bar(u,.528),bar(v,.699));
		fine=min(bar(v-.039,.699),bar(u+.043,.528));
		float n=hsh(floor(u/.528)+13.*floor(v/.699));
		c=mix(vec3(.615,.739,.866),vec3(.974,.764,.511),.35+.48*n);
	}
	float base=texture(grain_tex,.037*s+vec2(.27,.38)).b;
	float grain1=texture(grain_tex,.961*s).r;
	float aa=max(.0005,max(fwidth(u),fwidth(v))*.59);
	float leading=smoothstep(.009-aa,.009+aa,line)*smoothstep(.004-aa,.004+aa,fine);
	float rim=smoothstep(.018-aa,.018+aa,line);
	c*=.827+base*.24+grain1*.118+.052*bubbles.x;
	c*=.85+.15*rim;
	float hue=clamp(grain1-.24,0.,1.);
	c*=mix(vec3(.085,.183,.318),vec3(1.416,1.387,1.283),daylight);
	c+=vec3(.168,.073,.014)*amber;
	ALBEDO=mix(vec3(.014,.009,.008)+.014*hue,c,leading)*room_gain;
}
"""
const A_ALPHABET="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 lamp:source_color=vec3(.761,1.,.979);
uniform vec2 lit=vec2(-2.,17.);
varying float intensity;
void vertex(){
	intensity=1.84;
	// Only the main inscription rises above the 68 cm gate platform.
	if(VERTEX.y>.68 && VERTEX.y<3.56 && VERTEX.z>13.64 && VERTEX.z<17.76) {
		float row=floor((VERTEX.y-.68)/.18);
		intensity=mix(.14,2.35,smoothstep(-1.,1.,min(row-lit.x,lit.y-row)));
	}
}
float block(vec2 p,vec2 center,vec2 half_size){
	vec2 a=abs(p-center)-half_size;
	return length(max(a,vec2(0.)))+min(max(a.x,a.y),0.);
}
float bit(float n,float k){return mod(floor(n/exp2(k)),2.);}
void fragment(){
	vec2 p=UV;
	vec2 local=vec2(fract(p.x),p.y);
	float idx=floor(p.x);
	float glyph=floor(3985.*fract(sin(idx*17.721+.4)*56.71));
	float limit=fwidth(p.x)*.56;
	float d=1.;
	float x=.22+bit(glyph,1.)*.52;
	float y=.181+bit(glyph,2.)*.633;
	d=min(d,block(local,vec2(x,.499),vec2(.09,.442)));
	d=min(d,block(local,vec2(.478,y),vec2(.327,.108)));
	if(bit(glyph,3.)>.5){d=min(d,block(local,vec2(.497,.499),vec2(.085,.406)));}
	if(bit(glyph,4.)>.5){d=min(d,block(local,vec2(.514,.497),vec2(.34,.077)));}
	if(bit(glyph,5.)>.5){d=min(d,block(local,vec2(.957-x,.228),vec2(.101,.182)));}
	if(bit(glyph,6.)>.5){d=min(d,block(local,vec2(.961-x,.736),vec2(.101,.192)));}
	if(bit(glyph,7.)>.5){d=min(d,block(local,vec2(.479,.98-y),vec2(.143,.081)));}
	float ink=1.-smoothstep(-limit-.003,limit+.003,d);
	if(mod(idx,11.)<1. || mod(idx+3.,19.)<1.)ink*=.07;
	ALBEDO=vec3(.031,.034,.046)+ink*lamp*intensity;
}
"""
const A_GRATE="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool lamp = true;
void fragment(){
	float row=fract(UV.y);
	float df=max(.002,fwidth(UV.y));
	float from_center=abs(row-.5);
	float half_step=lamp?.204:.057;
	float side=abs(UV.x-.5);
	float limit=fwidth(UV.x)*.51;
	float slit=1.-smoothstep(half_step-df*.44,half_step+df*.44,from_center);
	float lips=smoothstep(.26-df,.26+df,from_center)*(1.-smoothstep(.294-df,.294+df,from_center));
	vec3 albedo=mix(vec3(.25,.194,.132),vec3(.036,.029,.038),slit);
	if(lamp){
		slit*=1.-smoothstep(.312-limit,.412+limit,side);
		albedo=vec3(.011,.009,.012)+vec3(.023,.019,.017)*lips;
		EMISSION=slit*vec3(2.84,2.436,2.041);
	}else{
		float wash=sin(UV.x*4.771+UV.y*7.133)*.043;
		albedo*=.858+.113*lips+wash;
	}
	ALBEDO=albedo;
	METALLIC=lamp?.269:.631;
	ROUGHNESS=lamp?.522:.346;
}
"""
func a_catalog():
	if a_palette_ready:return
	a_palette_ready=true
	surface("a_wall","calcite","435e60",4.68,2.57,.579,.68,.119,.08,.942)
	surface("a_plinth","calcite","556867",3.241,2.64,.52,.448,.278,.089,.943)
	surface("a_column","patina","534f52",2.61,2.63,.291,.412,.481,.171,.823)
	surface("a_portal","patina","56483e",2.37,2.93,.331,.386,.519,.238,.788)
	surface("a_glint","patina","ad9782",1.94,2.83,.29,.308,.592,.159,.949)
	surface("a_mullion","patina","302123",1.529,2.79,.329,.415,.477,.127,.823)
	surface("a_floor","calcite","7d422f",3.41,2.34,.638,.245,.249,.142,.79)
	surface("a_dark_floor","calcite","643929",4.24,2.696,.399,.207,.247,.067,.814)
	surface("a_lower","calcite","503321",4.41,2.518,.381,.268,.136,.053,.816)
	surface("a_line","calcite","402c29",4.11,2.596,.479,.381,.271,.119,.852)
	surface("a_trim","patina","996348",2.68,2.845,.349,.337,.408,.188,.811)
	surface("a_table","patina","563127",2.38,2.79,.356,.421,.243,.149,.787)
	surface("a_porcelain","calcite","e6d7ba",2.31,2.4,.317,.366,.205,.043,.82)
	surface("a_ring","patina","504b50",1.24,2.748,.56,.338,.728,.264,.859)
	surface("a_rim","patina","9a8d83",1.01,2.92,.261,.242,.736,.246,.94)
	surface("a_band","aggregate","454657",5.4,6.22,.46,.286,.573,.126,.887)
	surface("a_stair","calcite","7d4534",3.34,2.523,.294,.374,.146,.061,.872)
	surface("a_scala","calcite","2f3844",3.31,2.55,.408,.29,.102,.087,.851)
	surface("a_leather","hide","231c20",.561,18.31,.587,.632,.04,.261,.74)
	surface("a_keys","aggregate","524446",2.831,6.47,.38,.263,.41,.135,.733)
	surface("a_gun","patina","2a2527",.91,2.93,.27,.374,.68,.161,.799)
	surface("a_cabinet","burl","6c3325",1.45,14.649,.81,.366,.149,.31,.534)
	plain("a_recess","18171e",.568,.27)
	glow("a_amber","ffdfac",1.74)
	glow("a_orange","ee7838",1.48)
	glow("a_light","ffefde",2.842)
	glow("a_soft","c7f8fb",2.65)
	glow("a_teal","44e9ec",1.58)
	glow("a_azul","387af7",1.421)
	glow("a_const","a8baff",2.15)
	glow("a_dark","3d679c",.546)
	glow("a_jade","83c7ab",.67)
	glow("a_frost","cbeeff",.529)
	glow("a_cinnabar","c92b0e",1.655)
	glow("gv_warm","ffb366",1.15)
	glow("gv_cool","9fd6ea",.8)
	glow("gv_path","ffc987",.62)
	glow("a_keys_lit","ffebcc",1.3)
	glow("a_nixie","f96c25",.968)
	glow("a_indigo","667af5",.691)
	glass("a_clear","8fa8a4",.053,.213)
	glass("a_crystal","e7ecf4",.639,.66)
	var glazing=Shader.new()
	glazing.code=A_GLAZING_CODE
	a_window_shader=ShaderMaterial.new()
	a_window_shader.shader=glazing
	a_window_shader.set_shader_parameter("grain_tex",load("res://assets/swell.res"))
	mats["a_window"]=a_window_shader
	var script=Shader.new()
	script.code=A_ALPHABET
	var letters=ShaderMaterial.new()
	letters.shader=script
	mats["a_writing"]=letters
	var cinnabar=letters.duplicate()
	cinnabar.set_shader_parameter("lamp",Color("ed4a17"))
	mats["a_numerals"]=cinnabar
	letters.set_shader_parameter("lit",a_lit_steps)
	var grill=Shader.new()
	grill.code=A_GRATE
	for j in 2:
		var fine=ShaderMaterial.new()
		fine.shader=grill
		fine.set_shader_parameter("lamp",j==0)
		mats["a_slots" if j==0 else "a_flutes"]=fine
func atrium_daylight(value:float):
	if absf(a_daylight-value)<.008:return
	a_daylight=value
	if a_window_shader:a_window_shader.set_shader_parameter("daylight",value)
	for row in a_diffusers:row[0].light_energy=row[1]*(value*.82+.18)
func a_bounce(p:Vector3,color:String,power:float,r:float,source_size=.42,window=false):
	var bulb=light(p,color,power*.795,r,false,35.)
	bulb.light_size=clampf(source_size*.042,.009,.03)
	bulb.light_specular=.135 if window else .072
	if window:a_diffusers.append([bulb,power*.795])
	return bulb
func a_leds(p:Vector3,n:int,pitch:float,s:Vector3,mat="a_light",dir=Y):
	for j in n:box(p+dir*(j-.5*(n-1))*pitch,s,mat,0.,2)
func a_grate(p:Vector3,w:float,h:float,n:int,lit:bool):
	var dx=X*w*.5
	var dy=Y*h*.5
	a_face([p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy],Z,"a_slots" if lit else "a_flutes",false,[Vector2(.0,.0),Vector2(1.,.0),Vector2(1.,n),Vector2(.0,n)])
func a_louver(p:Vector3,height:float,a:float=0.,s=.195,steps=7):
	push(p,a)
	box(Y*height*.5,Vector3(s,height,s*.794),"a_column")
	for sign0 in A_BANDS:
		box(Vector3(sign0*s*.448,height*.5,s*.42),Vector3(.022,height,.031),"a_mullion",0.,4)
	var n=maxi(1,int(height/1.533))
	for j in n:
		var y=height*(j+.5)/float(n)
		box(Y*y+Z*s*.403,Vector3(.872*s,.087*(steps+.86),s*.273),"a_recess",0.,4)
		a_grate(Y*y+Z*s*.546,s*.848,.087*steps,steps,true)
		for k in A_BANDS:
			box(Vector3(0.,y+k*.046*(steps+1),s*.438),Vector3(s,.018,s*.195),"a_glint",0.,2)
	pop()
func a_lantern(p:Vector3,h=10.96,r=.291):
	push(p)
	disk(Y*h*.5,r,h,"a_column",12,PI/12.)
	for j in 4:
		push(O,j*PI*.5)
		box(Y*h*.5+Z*r,Vector3(r*.812,h,.106),"a_mullion")
		a_louver(Z*(r+.041),h,0.,r*.66)
		for k in A_BANDS:
			box(Vector3(k*r*.564,h*.5,r*.874),Vector3(.056,h,.074),"a_glint",0.,4)
			var count=roundi(h/.202)
			a_grate(Vector3(k*r*.564,h*.5,r*.874+.039),.056,h,count,false)
		pop()
	disk(Y*.075,r*1.24,.15,"a_mullion",12)
	disk(Y*(h-.091),r*1.21,.182,"a_mullion",12)
	round_stop(O,r+.122,h)
	pop()
func a_underlights(a:Vector2,b:Vector2,h:float,offset=.25,lamp="a_soft"):
	var l=a_span(a,b,h)
	var number=maxi(1,roundi(l/1.22))
	var scale0=l/number
	var pattern=[.0,.227,.25,.441,.483,.545,.573,.899,.941,.986]
	for j in number:
		for k in range(0,pattern.size()-1,2):
			var u=pattern[k]
			var v=pattern[k+1]
			var q=(j+(u+v)*.5)*scale0-l*.5
			box(Vector3(q,.0,offset),Vector3(scale0*(v-u),.129,.048),lamp,0.,4)
	pop()
func a_glyph_tread(center:Vector3,width:float,cells:int,seed_num:int,angle:float):
	push(center,angle)
	var l=width*.5
	var h=.054
	var t=float(seed_num*73+12)
	a_face([Vector3(-l,-h,0.),Vector3(l,-h,0.),Vector3(l,h,0.),Vector3(-l,h,0.)],Z,"a_writing",false,[Vector2(t,0.),Vector2(t+cells,0.),Vector2(t+cells,1.),Vector2(t,1.)])
	pop()


func a_airlock(a:Vector2,b:Vector2,caption:String,open_above=false,reverse="Gate room"):
	var l=a_span(a,b)
	var w=4.48
	var h=3.282
	var side=(l-w)*.5
	for sign0 in A_BANDS:
		box(Vector3((w+side)*.5*sign0,h*.5,0.),Vector3(side+.012,h,.56),"a_wall")
		barrier(X*((w+side)*.5*sign0),side+.031,.568,0.,false,h)
		push(X*w*.5*sign0)
		box(Y*h*.5,Vector3(.176,h,.793),"a_portal")
		for k in A_BANDS:
			a_louver(Z*k*.424,3.211,0. if k>0. else PI,.128,5)
			stick(Vector3(.069*sign0,2.63,k*.41),Vector3(-.519*sign0,3.24,k*.41),.152,.148,"a_trim")
		barrier(O,.223,.859,0.,false,h)
		pop()
	if open_above:
		box(Y*((3.55+h)*.5),Vector3(l+.03,3.55-h,.598),"a_wall")
		box(Y*10.274,Vector3(l+.03,2.912,.598),"a_wall")
		barrier(Y*h,l,.595,0.,false,3.55-h)
	else:
		box(Y*((11.73+h)*.5),Vector3(l+.03,11.73-h,.598),"a_wall")
		barrier(Y*h,l,.595,0.,false,11.73-h)
	box(Y*h,Vector3(w+.378,.185,.982),"a_portal")
	for k in A_BANDS:
		push(Z*.471*k+Y*(h-.085),PI if k<0. else 0.)
		box(O,Vector3(3.079,.385,.047),"a_mullion",0.,0)
		text3(caption.to_upper() if k>0. else reverse.to_upper(),Z*.032,.215,AMBER,0.,TYPE,26.)
		pop()
	box(Y*.008,Vector3(w,.021,.52),"a_portal")
	for k in A_BANDS:box(Y*.023+Z*.21*k,Vector3(w,.014,.023),"a_glint",0.,0)
	a_bounce(Vector3(0.,2.802,1.082),"f2b575",2.346,5.46)
	pop()
func a_modular_wall(a:Vector2,b:Vector2,section:int):
	var l=a_span(a,b)
	var h=11.73
	var n=maxi(1,roundi(l/3.308))
	var pitch=l/n
	for j in n:
		var x=pitch*(j+.5)-l*.5
		push(X*x)
		var has_pane=(j+section)%3!=0 and pitch>1.87
		var wide=pitch*.668
		var wid=wide*.5
		if has_pane:
			var low=.736
			var top=3.434 if section not in [5,6] else 3.04
			var gap=(pitch-wide)*.5
			box(Y*low*.5,Vector3(pitch+.008,low,.481),"a_plinth")
			for s in A_BANDS:
				box(Vector3(s*(gap+wide)*.5,(low+top)*.5,0),Vector3(gap+.008,top-low,.48),"a_wall")
			box(Y*(h+top)*.5,Vector3(pitch+.008,h-top,.48),"a_wall")
			box(Y*(low+top)*.5,Vector3(wide,top-low,.043),"a_clear",0.,0)
			for s in A_BANDS:
				box(Vector3(wid*s,(low+top)*.5,0.),Vector3(.142,top-low+.124,.586),"a_mullion")
				box(Vector3(wid*.56*s,(low+top)*.5,0.),Vector3(.04,top-low,.075),"a_glint",0.,4)
			for y in [low,top]:
				box(Y*y,Vector3(wide,.114,.58),"a_mullion")
			for dy in [.75,.85]:
				box(Y*lerpf(low,top,dy),Vector3(wide,.044,.149),"a_portal",0.,4)
		else:
			box(Y*h*.5,Vector3(pitch+.004,h,.482),"a_wall")
			slab(Vector3(0.,1.687,.249),Vector3(pitch*.591,2.71,.132),"a_plinth")
			for s in A_BANDS:
				box(Vector3(pitch*.24*s,1.693,.325),Vector3(.042,2.613,.047),"a_trim",0.,2)
		box(Vector3(0.,.101,.268),Vector3(pitch,.191,.132),"a_mullion")
		box(Vector3(0.,3.57,.282),Vector3(pitch,.173,.172),"a_plinth")
		box(Vector3(0.,7.849,.289),Vector3(pitch,.155,.142),"a_column")
		box(Vector3(0.,7.937,.316),Vector3(pitch,.036,.111),"a_glint",0.,4)
		push(Vector3(pitch*.5,0.,.313))
		a_louver(O,h-.28,0.,.162,6)
		pop()
		# External raised seam and rain cap. The visible envelope is also the playable boundary.
		box(Vector3(pitch*.5,h*.5,-.322),Vector3(.224,h,.32),"steel")
		box(Vector3(pitch*.5,h*.5,-.489),Vector3(.061,h,.049),"a_trim",0.,0)
		pop()
	barrier(O,l+.278,.59,0.,false,h)
	for y in [.265,3.68,7.85,11.46]:
		box(Vector3(0.,y,-.318),Vector3(l+.126,.289,.256),"gunmetal")
		box(Vector3(0.,y,-.452),Vector3(l+.09,.067,.049),"a_glint",0.,0)
	pop()
func a_cut_pieces(poly:PackedVector2Array,openings:Array)->Array:
	var pieces=[poly]
	for opening in openings:
		var next=[]
		for shape0 in pieces:
			# Intersect a slab with a set of rectangles, avoiding a hole in a triangulated polygon.
			var low=opening[0]
			var high=opening[2]
			for q in [
				[-23.,-10.,23.,low.y],
				[-23.,high.y,23.,39.],
				[-23.,low.y,low.x,high.y],
				[high.x,low.y,23.,high.y]]:
				var tile=a_poly([q[0],q[1],q[2],q[1],q[2],q[3],q[0],q[3]])
				for part in Geometry2D.intersect_polygons(shape0,tile):
					if part.size()>=3:next.append(part)
		pieces=next
	return pieces
func a_cut_roof(poly:PackedVector2Array):
	var pieces=a_cut_pieces(poly,[a_poly([-3.65,.90,3.65,.90,3.65,12.70,-3.65,12.70]),a_poly([-18.6,16.,-12.3,16.,-12.3,28.,-18.6,28.])])
	for part in pieces:a_plate(part,A_FLIGHT-.019,11.65,"a_scala","a_plinth")
func a_floor_slab():
	a_plate(a_outline,0.,-.97,"a_lower","gunmetal")
func a_south():
	a_airlock(Vector2(3.214,33.),Vector2(-3.214,33.),"Control room",true)
func a_side_label(east:bool)->String:
	return "Infirmary" if east else "Archives"
func a_structure():
	a_stage("Navigation hull")
	a_floor_slab()
	a_cut_roof(a_outline)
	for j in range(2,a_outline.size()-1):
		var a=a_outline[j]
		var b=a_outline[(j+1)%a_outline.size()]
		match j:
			4:
				a_modular_wall(a,Vector2(19.,10.761),j)
				a_airlock(Vector2(19.,10.761),Vector2(19.,17.239),a_side_label(true))
				a_modular_wall(Vector2(19.,17.239),Vector2(19.,23.8),j)
				a_modular_wall(Vector2(19.,26.4),b,j)
			6:
				a_modular_wall(a,Vector2(3.214,33.),j)
				a_south()
				a_modular_wall(Vector2(-3.214,33.),b,j)
			8:
				a_modular_wall(a,Vector2(-19.,17.239),j)
				a_airlock(Vector2(-19.,17.239),Vector2(-19.,10.761),a_side_label(false))
				a_modular_wall(Vector2(-19.,10.761),b,j)
			_:a_modular_wall(a,b,j)
	a_modular_wall(a_outline[1],a_outline[2],1)
	# Northern end and southern deck terminus share the same stepped support courses.
	for j in a_outline.size():
		var p=a_outline[j]
		var q=a_outline[(j+1)%a_outline.size()]
		for y in [-.233,-.915,11.72]:
			a_beam(p,q,y,.856,.131,"bronze")
	for j in range(-2,3):
		a_strip(Vector2(j*1.81,29.312 if A_ROOT.y>1. else 28.88),Vector2(j*1.81,32.82),.007,.053,"a_trim")
	for s in A_BANDS:
		a_strip(Vector2(s*2.444,31.74),Vector2(s*5.76,25.168),.009,.096,"a_line")
		a_strip(Vector2(s*5.76,25.168),Vector2(s*5.76,16.17 if s>0. else 14.25),.009,.096,"a_line")
		a_strip(Vector2(7.77 if s>0. else -5.76,14.25),Vector2(s*18.88,14.25),.009,.118,"a_line")
		a_strip(Vector2(s*2.061,32.91),Vector2(s*2.061,28.997),.013,.036,"a_glint")
		a_strip(Vector2(s*2.061,28.997),Vector2(s*4.983,23.282),.011,.036,"a_glint")
		a_strip(Vector2(s*4.983,23.282),Vector2(s*4.983,13.47),.011,.036,"a_glint")
		a_strip(Vector2(7.77 if s>0. else -4.983,13.47),Vector2(s*18.88,13.47),.011,.036,"a_glint")
		for d in [3.,8.,14.,26.,30.]:
			if s<0. and d==26.:continue
			a_bounce(Vector3(14.34*s,2.41,d),"e9c7a9",3.71,7.27,.642)
	a_flush()

const REAR_EDGE=-13.25
var apse_open=false
var apse_slide=0.
var apse_leaves=[]
var apse_outline=PackedVector2Array()
func apse_balcony():
	a_stage("Seaward balcony")
	apse_outline=a_poly([-4.724,-2.072,0.,-4.84,4.724,-2.072,4.724,-9.587,2.54,REAR_EDGE,-2.54,REAR_EDGE,-4.724,-9.587])
	a_plate(apse_outline,A_DECK,-.14,"a_dark_floor","a_column")
	for i in range(2,7):
		var a=apse_outline[i]
		var b=apse_outline[(i+1)%7]
		var n=ceili(a.distance_to(b)/1.46)
		a_beam(a,b,-.079,.31,.394,"a_portal")
		a_beam(a,b,.56,.189,.23,"a_glint")
		a_beam(a,b,1.697,.103,.084,"a_trim")
		a_beam(a,b,1.626,.051,.036,"a_soft",0)
		for j in n:
			var p=a_flat(a.lerp(b,float(j)/n),A_DECK)
			slab(p+Y*.529,Vector3(.136,1.089,.136),"a_column")
			box(p+Y*.997,Vector3(.154,.041,.154),"a_glint")
		var span=a_span(a,b,1.145)
		box(O,Vector3(span,.829,.049),"a_clear",0.,0)
		pop()
		if i!=4:a_fence(a,b,A_DECK,.99,.148)
		for height in [.714,.731]:
			a_beam(a.lerp(Vector2(0.,-8.),.08),b.lerp(Vector2(0.,-8.),.08),height,.056,.02,"a_trim" if height<.72 else "a_glint",0)
	for s in A_BANDS:
		stick(Vector3(2.36*s,-.213,-12.921),Vector3(3.69*s,-4.718,-2.615),.511,.484,"a_column")
		stick(Vector3(2.36*s,-.157,-12.921),Vector3(2.36*s,-.157,-4.093),.266,.273,"a_portal")
		for x in [1.937,2.067]:
			a_strip(Vector2(s*x,-4.092),Vector2(s*x,-12.47),.69,.044,"a_glint")
		a_strip(Vector2(.0,-7.322),Vector2(s*3.71,-9.168),.694,.063,"a_line")
		a_bounce(Vector3(3.72*s,1.56,-8.281),"ffd49f",1.23,4.66)
	a_flush()
func slide_glass(dt:float):
	var local=feet-A_ROOT
	if not apse_open and absf(local.x)<2.08 and absf(local.z+5.25-.586*absf(local.x))<.92 and absf(local.y)<3.5:
		apse_open=true
	apse_slide=move_toward(apse_slide,1. if apse_open else 0.,dt*.826)
	for leaf in apse_leaves:leaf[0].position=leaf[1]+leaf[2]*2.24*smoothstep(0.,1.,apse_slide)
func a_rear_glass():
	a_stage("Gate apse")
	for s in A_BANDS:
		var a=Vector2(5.12*s,-1.84)
		var b=Vector2(0.,-4.84)
		var wide=(b-a).length()
		var half=wide*.5
		var turn=atan2(-3.*s,5.12)
		push(a_flat(b),turn)
		var form=[0.,0.,2.12,0.,2.12,3.52,1.844,3.797,1.844,4.5,1.413,4.931,1.413,5.297,.822,5.886,.822,6.062,0.,6.884]
		var pane=a_poly(form)
		for j in pane.size():pane[j]=Vector2(pane[j].x*s,pane[j].y+A_DECK)
		var cut=pane.slice(1)
		cut.append(Vector2(0.,11.697))
		cut.append(Vector2(s*wide,11.697))
		cut.append(Vector2(s*wide,A_DECK))
		a_panel(cut,.046,"a_wall")
		push(O,PI)
		var back=PackedVector2Array()
		for u in cut:back.append(Vector2(-u.x,u.y))
		a_panel(back,.28,"a_plinth")
		pop()
		a_flush()
		var leaf=child("Seaward glass",Vector3(0.,0.,-.366))
		apse_leaves.append([leaf,leaf.position,leaf.basis.x*s])
		a_panel(pane,-.013,"a_window",false,Vector2(0.,-A_DECK))
		a_frame(pane,.028,.091,"a_mullion",true,0)
		for j in range(1,pane.size()-1):
			var u=pane[j]
			var v=pane[j+1]
			var u3=Vector3(u.x,u.y,0.)
			var v3=Vector3(v.x,v.y,0.)
			stick(u3-Z*.131,v3-Z*.131,.103,.319,"a_column")
		for row in [[.65,5.66],[1.299,2.6],[1.981,.53]]:
			if s<0. and row[0]<1.6 and row[0]>1.1:row=[1.218,2.34]
			var q=Vector3(s*row[0],A_DECK,.048)
			box(q+Y*row[1]*.5,Vector3(.047,row[1],.068),"a_mullion",0.,4)
		box(Vector3(s*.637,A_DECK+2.71,.071),Vector3(1.316,.071,.081),"a_mullion",0.,0)
		for i in 2:
			var x=s*(1.647+i*.744)
			var y0=3.213-i*1.71
			var y1=9.598-i*.971
			a_panel(a_poly([x,y0,x+s*.173,y0-.203,x+s*.173,y1-.165,x,y1]),.084,"a_plinth",false)
			box(Vector3(x,(y0+y1)*.5,.098),Vector3(.033,y1-y0,.076),"a_column",0.,4)
		for z in [-.19,.12]:
			slab(Vector3(.228*s,A_DECK+1.198,z),Vector3(.114,.75,.142),"a_trim")
			box(Vector3(.228*s,A_DECK+1.198,z+signf(z)*.079),Vector3(.047,.566,.024),"a_teal",0.,0)
		a_flush()
		end_child()
		for x in [3.299,4.274,5.278]:
			box(Vector3(x*s,6.192,.103),Vector3(.062,10.948,.168),"a_plinth")
		push(Vector3(4.873*s,0.,.12))
		a_louver(O,10.826,0.,.176)
		pop()
		box(Vector3(half*s,A_DECK*.5,-.064),Vector3(wide,A_DECK,.484),"a_plinth")
		barrier(X*(half+1.06)*s,wide-2.12,.361,0.,false,11.6)
		pop()
		# Side lantern windows follow the triangular intrusion of the gate supports.
		push(Vector3(5.12*s,0.,.325),-PI*.5*s)
		var w=4.33
		var pts=a_poly([-2.165,1.118,2.165,1.118,2.165,3.602,1.066,4.711,1.066,5.497,-.765,7.341,-.765,7.763,-2.165,9.165])
		for j in pts.size():pts[j]=Vector2(s*pts[j].x,pts[j].y)
		var gap=pts.slice(2)
		gap.append(Vector2(-s*2.165,11.721))
		gap.append(Vector2(s*2.165,11.721))
		a_panel(gap,.053,"a_wall")
		a_panel(pts,0.,"a_window",false,Vector2(0.,-40.))
		push(O,PI)
		var other=PackedVector2Array()
		for u in gap:other.append(Vector2(-u.x,u.y))
		a_panel(other,.196,"a_plinth")
		pop()
		a_frame(pts,.065,.101,"a_column",true,0)
		for j in range(2,pts.size()-1):
			var v=pts[j]
			var q=pts[j+1]
			stick(Vector3(v.x,v.y,-.068),Vector3(q.x,q.y,-.068),.126,.278,"a_column")
		box(Y*.559,Vector3(w,1.118,.323),"a_plinth")
		box(Y*1.107,Vector3(w,.087,.482),"a_portal")
		barrier(O,w,.383,0.,false,11.6)
		for x in [-1.,1.]:a_louver(X*2.101*x+Z*.194,10.926,0.,.164)
		a_bounce(Vector3(0.,4.216,1.293),"fff0d0",5.751,7.6,.641,true)
		pop()
	box(Vector3(0.,7.581,-4.817),Vector3(.119,.248,.174),"a_mullion")
	box(Vector3(0.,9.497,-4.83),Vector3(.1,4.31,.136),"a_plinth")
	a_bounce(Vector3(0.,3.512,-3.38),"ffcc8a",6.713,8.417,.719,true)
	a_bounce(Vector3(0.,6.642,-.357),"dfecff",4.432,8.616,.762,true)
	a_flush()


func a_buttress_pair():
	a_stage("Portal • raking columns")
	for s in A_BANDS:
		for j in 2:
			var sign0=1. if j==1 else -1.
			var toe=Vector3(s*4.536,.703,sign0*1.669+.218)
			var knee=Vector3(s*3.325,6.627,sign0*1.204+.157)
			var head=Vector3(s*2.156,8.742,-1.871 if j==0 else .114)
			var foot=Vector3(s*4.63,.937,toe.z)
			push(foot)
			var w=.816
			var l=.499
			var points=[Vector3(-s*w*.5,.087,-l),Vector3(s*w*.5,.39,-l),Vector3(s*w*.5,.39,l),Vector3(-s*w*.5,.087,l)]
			a_face(points,Vector3(-.372*s,1.,0.),"a_plinth")
			for k in 4:
				var p=points[k]
				var q=points[(k+1)%4]
				var mid=(p+q)*.5
				a_face([p,q,Vector3(q.x,-.317,q.z),Vector3(p.x,-.317,p.z)],Vector3(mid.x,0.,mid.z),"a_column")
			barrier(-Y*.347,.947,1.065,0.,false,2.76)
			pop()
			for pair in [[toe,knee],[knee,head]]:
				var a:Vector3=pair[0]
				var b:Vector3=pair[1]
				stick(a,b,.718,.79,"a_portal")
				var dir=axis_line(a,b)
				for k in A_BANDS:
					var trim=dir.z*.377*k
					stick(a+trim,b+trim,.592,.097,"a_column",4)
					var fl=dir.x*.267+trim
					for sign1 in A_BANDS:
						var line=dir.x*.235*sign1+dir.z*.441*k
						stick(a+line,b+line,.036,.037,"a_glint",4)
					for m in range(1,maxi(2,roundi(a.distance_to(b)/.437))):
						var point=a.move_toward(b,m*.437)+dir.z*.438*k
						box(point,Vector3(.498,.021,.018),"a_recess",dir,2)
				for m in range(1,5):
					var t=float(m)/5.
					box(a.lerp(b,t),Vector3(.745,.05,.823),"a_mullion",dir,4)
			var anchor=Vector3(s*3.897,11.661,head.z-.759)
			stick(head,anchor,.917,.907,"a_column")
			stick(head+Z*.49,anchor+Z*.49,.332,.172,"a_glint",4)
			stick(head,-head*Vector3(1.,0.,0.)+Vector3(0.,head.y,head.z),.71,.776,"a_portal")
		for y in [7.84,8.049]:
			stick(Vector3(4.581*s,y,-.28),Vector3(3.682*s,y,-.376),.213,2.03,"a_column",1,Z)
		# A recessed B6 light channel runs vertically up the jamb into the ceiling beams.
		a_lantern(Vector3(s*5.299,0.,2.493),11.621,.237)
		a_louver(Vector3(s*5.61,0.,2.611),10.754,0.,.171)
	a_flush()
## Angular vault behind the ring. It springs from the raking struts above head height,
## so nothing new stands on the deck and no collision changes. Static, packed once.
func a_gate_vault():
	a_stage("Gate • vault")
	var z=-.76
	var half=[Vector2(4.02,3.22),Vector2(3.74,4.86),Vector2(2.56,6.82),Vector2(1.14,7.6),Vector2(0.,7.98)]
	var deep=[-1.12,-1.06,z,z,z]
	for s in A_BANDS:
		for j in half.size()-1:
			var a=Vector3(half[j].x*s,half[j].y,deep[j])
			var b=Vector3(half[j+1].x*s,half[j+1].y,deep[j+1])
			var dir=(b-a).normalized()
			var inward=Vector3(-dir.y,dir.x,0.)*s
			if inward.dot(Vector3(0.,3.035,z)-(a+b)*.5)<0.:inward=-inward
			# Main bronze rib, a darker back course outside it and a thin polished lip inside it.
			stick(a,b,.34,.28,"a_portal")
			stick(a-inward*.27,b-inward*.27,.13,.2,"a_column")
			stick(a+inward*.21+Z*.09,b+inward*.21+Z*.09,.05,.08,"a_rim",4)
			stick(a+inward*.172+Z*.02,b+inward*.172+Z*.02,.014,.1,"gv_cool",0)
			for k in A_BANDS:
				stick(a+inward*.085*k+Z*.147,b+inward*.085*k+Z*.147,.022,.022,"a_glint",4)
			# Recessed lamp housing in the face of each span.
			var mid=(a+b)*.5
			var run=minf(a.distance_to(b)*.46,.78)
			var turn=axis_line(a,b)
			box(mid+Z*.165,Vector3(.21,run,.06),"a_recess",turn,2)
			box(mid+Z*.2,Vector3(.052,run-.14,.018),"gv_warm",turn,0)
			for k in A_BANDS:
				box(mid+inward*.098*k+Z*.215,Vector3(.028,run+.03,.075),"a_rim",turn,2)
				box(mid+dir*(run*.5)*k+Z*.215,Vector3(.224,.036,.075),"a_ring",turn,2)
		# Articulated joint at every fold: pin drum, face plate, bolts and collars.
		for j in half.size()-1:
			var p=Vector3(half[j].x*s,half[j].y,deep[j])
			disk(p,.245,.4,"a_column",8,Basis(X,PI/2.),1)
			disk(p+Z*.215,.165,.05,"a_rim",8,Basis(X,PI/2.),2)
			disk(p+Z*.25,.062,.035,"a_ring",8,Basis(X,PI/2.),2)
			for k in 4:
				var q=Vector3(cos(PI*.25+PI*.5*k),sin(PI*.25+PI*.5*k),0.)*.115
				box(p+q+Z*.247,Vector3(.03,.03,.02),"a_glint",0.,4)
		# Corbel tying the springing into the strut.
		stick(Vector3(4.02*s,3.22,deep[0]),Vector3(4.16*s,2.62,-1.26),.24,.26,"a_column")
		a_bounce(Vector3(3.05*s,5.35,-.3),"ffbd78",1.9,3.4,.4)
		a_bounce(Vector3(2.95*s,2.5,1.05),"ffc48e",.62,2.7,.4)
	# Keystone and its single cool lens.
	var top=Vector3(0.,7.98,z)
	box(top,Vector3(.42,.42,.36),"a_portal",Basis(Z,PI*.25),1)
	box(top+Z*.195,Vector3(.24,.24,.04),"a_recess",Basis(Z,PI*.25),2)
	box(top+Z*.222,Vector3(.11,.11,.02),"gv_cool",Basis(Z,PI*.25),0)
	a_bounce(Vector3(0.,7.15,-.25),"b9d4ff",3.2,3.8,.45)
	a_flush()
## Engraved approach from the stair landing to the bearing circle: a dark inlay, brass rails,
## chevrons that point at the ring and small low lamps along both edges.
func a_gate_path():
	a_stage("Gate • approach inlay")
	var y=A_DECK
	for s in A_BANDS:
		a_strip(Vector2(.79*s,5.42),Vector2(.79*s,12.48),y+.011,.066,"a_rim")
		a_strip(Vector2(.745*s,5.5),Vector2(.745*s,12.4),y+.012,.02,"gv_path")
		a_strip(Vector2(.69*s,5.55),Vector2(.69*s,12.35),y+.011,.014,"a_glint")
		for i in 16:
			var d=5.66+i*.43
			a_strip(Vector2(.815*s,d),Vector2((.96 if i%4==0 else .89)*s,d),y+.011,.022,"a_glint")
		for i in 4:
			box(Vector3(.91*s,y+.012,6.3+i*1.72),Vector3(.075,.01,.34),"gv_path",0.,0)
	for i in 8:
		var d=5.7+i*.86
		for s in A_BANDS:
			a_strip(Vector2(0.,d),Vector2(.52*s,d+.3),y+.013,.062,"a_trim")
			a_strip(Vector2(0.,d+.17),Vector2(.4*s,d+.4),y+.013,.018,"a_glint")
	a_strip(Vector2(-.79,12.48),Vector2(.79,12.48),y+.012,.046,"a_rim")
	a_strip(Vector2(-.79,5.42),Vector2(.79,5.42),y+.012,.046,"a_rim")
	a_flush()
func a_band(r_in:float,r_out:float,h:float,material:String,n=128):
	var step0=TAU/n
	for j in n:
		var a=step0*j
		var b=a+step0
		var va=Vector3(sin(a),cos(a),0.)
		var vb=Vector3(sin(b),cos(b),0.)
		var n0=(va+vb).normalized()
		for s in A_BANDS:
			var dz=Z*h*s
			a_face([va*r_in+dz,va*r_out+dz,vb*r_out+dz,vb*r_in+dz],Z*s,material)
		for r in [r_in,r_out]:
			var d=Z*h
			a_face([va*r-d,va*r+d,vb*r+d,vb*r-d],n0*(1. if r==r_out else -1.),material)
func a_chevron(index:int,turn:float):
	var right=Basis(Z,-turn)
	var housing=child("Chevron housing "+str(index+1),O,right)
	var lamp="lock"+str(index)
	for side in A_BANDS:
		push(Z*.167*side,0. if side>0. else PI)
		var bezel=a_poly([-.393,3.098,.393,3.098,.139,2.581,-.139,2.581])
		var pane=a_poly([-.154,3.046,.154,3.046,.057,2.711,-.057,2.711])
		a_panel(bezel,.094,"a_recess",false)
		a_panel(pane,.126,lamp,false)
		a_frame(bezel,.101,.049,"a_rim",true,0)
		a_frame(pane,.136,.023,"a_rim",true,0)
		box(Vector3(0.,3.086,.057),Vector3(.766,.074,.171),"a_ring")
		box(Vector3(0.,2.633,.048),Vector3(.301,.11,.121),"a_rim")
		for s in A_BANDS:
			stick(Vector3(.14*s,2.608,.056),Vector3(.39*s,3.095,.056),.071,.126,"a_ring")
			stick(Vector3(.094*s,2.689,.113),Vector3(.196*s,3.054,.113),.023,.042,"a_glint",0)
			for k in 7:
				var q=Vector3((.12+k*.022)*s,2.73+k*.048,.119)
				box(q,Vector3(.038+.01*k,.032,.023),lamp,Basis(Z,-s*.348),0)
		pop()
	a_flush()
	end_child()
	var shoe=child("Chevron slide "+str(index+1),O,right)
	slab(Y*2.63,Vector3(.224,.131,.598),"a_ring",0.,0)
	for s in A_BANDS:
		box(Y*2.613+Z*.303*s,Vector3(.152,.069,.019),lamp,0.,0)
		box(Y*2.568+Z*.299*s,Vector3(.175,.018,.018),"a_rim",0.,0)
	end_child()
	gate_locks.append([housing,shoe,face(0.),turn])
func a_gate_ring():
	# Independent rotating symbol track, articulated lock shoes and a front and back bezel.
	a_flush()
	start("Gate • Meridian",A_GATE)
	a_capture_detail_band()
	gate_outer=stage
	var b=Basis(X,PI/2.)
	a_band(2.299,2.362,.163,"a_rim",144)
	a_band(2.376,2.73,.123,"a_recess",144)
	a_band(2.736,3.037,.169,"a_ring",144)
	a_band(3.039,3.087,.164,"a_rim",144)
	a_band(2.727,2.749,.183,"a_rim",144)
	for side in A_BANDS:
		for band in [[2.32,.014],[2.36,.019],[2.742,.019],[2.801,.018],[2.977,.013],[3.027,.012]]:
			torus(Z*side*.16,band[0],band[1],"a_rim",b,0,144)
		for k in 3:torus(Z*side*.182,2.82+k*.048,.012,"a_glint",b,0,144)
	for k in 288:
		var ang=TAU*k/288.
		push(O,Basis(Z,-ang))
		for side in A_BANDS:
			box(Vector3(0.,2.34,side*.162),Vector3(.014,.077,.033),"a_ring",0.,4)
			box(Vector3(0.,2.893,side*.176),Vector3(.025,.189,.036),"a_rim",0.,4)
			if k%2==0:box(Vector3(.01,2.77,side*.179),Vector3(.068,.058,.059),"a_rim",Basis(Z,PI*.25),4)
			if k%4==0:box(Vector3(-.018,3.017,side*.176),Vector3(.091,.043,.019),"a_recess",0.,4)
		box(Y*3.073,Vector3(.023,.047,.333),"a_ring",0.,4)
		pop()
	a_flush()
	rotor=child("Moving Meridian track")
	a_band(2.359,2.726,.149,"a_band",144)
	var stars=RandomNumberGenerator.new()
	stars.seed=403113
	for k in 36:
		var angle=k*TAU/36.
		var field=[]
		for j in 6+k%5:
			var x=stars.randf_range(-.124,.124)
			var y=stars.randf_range(-.111,.111)
			field.append(Vector3(x,2.546+y,stars.randf_range(.018,.034)))
		push(O,Basis(Z,-angle))
		for s in A_BANDS:
			push(Z*.153*s,PI if s<0. else 0.)
			box(Y*2.548,Vector3(.336,.271,.016),"a_band",0.,0)
			for p in field:
				var q=Vector3(p.x,p.y,.012)
				disk(q,p.z*.503,.011,"a_const",6,b,0)
				if p.z>.029:box(q+Z*.007,Vector3(.013,.014,.008),"a_soft",0.,2)
			if k%4==0:
				for q in A_BANDS:
					box(Vector3(q*.167,2.544,.013),Vector3(.017,.308,.016),"a_ring",0.,2)
			pop()
		pop()
		push(O,Basis(Z,-angle-PI/36.))
		box(Y*2.543,Vector3(.019,.356,.348),"a_rim",0.,0)
		for s in A_BANDS:box(Vector3(0.,2.553,.177*s),Vector3(.009,.249,.011),"a_glint",0.,4)
		pop()
	a_flush()
	end_child()
	for i in 8:a_chevron(i,TAU*[0.,1.,2.,3.,6.,7.,8.,4.][i]/9.)
	var circle=QuadMesh.new()
	circle.size=Vector2.ONE*4.65
	circle.subdivide_depth=76
	circle.subdivide_width=76
	var field_material=ShaderMaterial.new()
	field_material.shader=preload("res://shaders/iris.gdshader")
	field_material.set_shader_parameter("water",load("res://assets/swell.res"))
	aperture=unique(circle,O,field_material)
	aperture.extra_cull_margin=3.4
	aperture.visible=false
	gate_glow=light(Z*.96,"56ceff",0.,11.)
	gate_glow.light_specular=.038
	barrier(-Y*2.357,6.032,.651,0.,false,5.418)
	a_flush()
func a_promenade():
	a_stage("Navigation • B6 court")
	# Four folded side flights rising to the long gate platform.
	var deck=a_poly([0.,-4.84,5.12,-1.84,5.12,2.49,2.73,6.34,2.73,9.78,4.36,12.57,2.25,12.57,2.25,A_RUN,-2.25,A_RUN,-2.25,12.57,-4.36,12.57,-2.73,9.78,-2.73,6.34,-5.12,2.49,-5.12,-1.84])
	a_plate(deck,A_DECK,-.017,"a_floor","a_dark_floor")
	for s in A_BANDS:
		var ramp=[Vector3(2.19*s,.68,12.57),Vector3(4.36*s,.68,12.57),Vector3(4.36*s,.003,17.83),Vector3(2.19*s,.003,17.83)]
		a_face(ramp,Vector3(0.,1.,.129),"a_floor")
		for k in [0,1]:
			var v=ramp[k]
			var q=ramp[3-k]
			a_face([v,q,Vector3(v.x,0.,v.z)],X*s*(1. if k else -1.),"a_dark_floor")
			stick(v+Y*.007,q+Y*.007,.052,.019,"a_glint",0,Y)
		# Low cheek wall outside the ramp.
		var high=Vector3(4.414*s,1.247,12.57)
		var low=Vector3(4.414*s,.564,17.83)
		stick(high,low,.173,.115,"a_column",1,Y)
		stick(high+Y*.061,low+Y*.061,.187,.023,"a_glint",4,Y)
		for edge in A_BANDS:
			var h=high+X*edge*.068
			var l=low+X*edge*.068
			a_face([h,l,Vector3(l.x,0.,l.z),Vector3(h.x,0.,h.z)],X*edge,"a_plinth")
		barrier(Vector3(4.408*s,0.,15.2),.152,5.29,0.,false,1.31)
		for j in 4:
			var aoff=.255*j
			var boff=.255*(j+1)
			var u0=a_poly([5.12,2.49+aoff*1.897,2.73+aoff,6.34-aoff*.277,2.73+aoff,9.78+aoff*.266,4.36+aoff*1.142,12.57])
			var u1=a_poly([5.12,2.49+boff*1.897,2.73+boff,6.34-boff*.277,2.73+boff,9.78+boff*.266,4.36+boff*1.142,12.57])
			# Structural treads are solid at their outside edge, with a glyph panel on every riser.
			for k in 3:
				var p=u0[k]*Vector2(s,1.)
				var q=u0[k+1]*Vector2(s,1.)
				var r=u1[k+1]*Vector2(s,1.)
				var t=u1[k]*Vector2(s,1.)
				var y=A_DECK-j*.17
				a_plate(PackedVector2Array([p,q,r,t]),y-.001,-.013,"a_floor","a_dark_floor")
				var startp=t if s<0. else r
				var endp=r if s<0. else t
				var l=a_span(startp,endp,y)
				box(Y*-.027+Z*.009,Vector3(l+.016,.031,.042),"a_glint",0.,4)
				a_glyph_tread(Vector3(0.,-.103,.006),l-.111,roundi((l-.111)/.072),j*3+k,0.)
				pop()
		for dd in [[6.34,-.276],[9.78,.265]]:
			for i in 4:
				var mid=Vector3((2.73+.255*(i+.5))*s,A_DECK-.17*i+.011,dd[0]+dd[1]*.255*(i+.5))
				box(mid,Vector3(.273,.035,.094),"a_glint",-.261*s*signf(dd[1]),4)
			var a=Vector3(2.73*s,.87,dd[0])
			var b=Vector3(3.754*s,.173,dd[0]+dd[1]*1.02)
			stick(a,b,.087,.143,"a_column",1,Y)
			stick(a+Y*.063,b+Y*.063,.077,.106,"a_amber",0,Y)
		# Scribed lines converge on the ring's centreline at the head of the floor medallion.
		for pair in [[[.021,2.31],[4.928,-.714]],[[.021,2.31],[3.926,4.322]],[[0.,5.829],[2.67,9.63]],[[0.,5.829],[2.65,8.912]],[[0.,5.829],[2.668,7.871]],[[2.66,9.846],[2.231,13.657]],[[2.593,10.231],[4.302,12.563]]]:
			var x=pair[0]
			var y=pair[1]
			a_strip(Vector2(x[0]*s,x[1]),Vector2(y[0]*s,y[1]),A_DECK+.007,.038,"a_line")
		for i in [0.,.152]:
			for j in 3:
				var v0=Vector2((A_HALF[j]-.111-i)*s,A_WEDGE[j])
				var v1=Vector2((A_HALF[j+1]-.111-i)*s,A_WEDGE[j+1])
				a_strip(v0,v1,A_DECK+.008,.024,"a_glint")
	a_strip(Vector2(0.,-4.628),Vector2(0.,A_RUN),A_DECK+.009,.043,"a_line")
	a_strip(Vector2(-5.06,2.31),Vector2(5.06,2.31),A_DECK+.008,.041,"a_line")
	a_flush()
	platform_group=child("Gate deck • azimuth bearing",Vector3(0.,A_DECK+.006,2.31))
	for radius in [2.816,2.936,3.002]:
		torus(O,radius,.018,"a_line",0.,0,96)
	for k in 72:
		var b=k*TAU/72.
		box(face(b)*2.886+Y*.003,Vector3(.032,.006,.096),"a_trim" if k%6 else "a_glint",b,4)
	for k in 8:
		push(O,k*PI*.25)
		box(Z*1.401+Y*.008,Vector3(.023,.006,2.747),"a_trim",0.,4)
		pop()
	end_child()
	a_flush()


func a_jade_coffer(p:Vector3,a:float,w:float,h:float,lit=true):
	push(p,a)
	slab(Y*h*.5,Vector3(w,h,.18),"a_mullion")
	for s in A_BANDS:
		box(Vector3(.453*w*s,h*.5,.123),Vector3(.079,h-.134,.077),"a_table",0.,4)
		box(Vector3(.37*w*s,h*.5,.127),Vector3(.028,h-.285,.034),"a_glint",0.,4)
		var count=maxi(1,roundi((h-.426)/.525))
		var step0=(h-.427)/count
		for j in count:
			var q=Vector3(s*w*.171,.214+step0*(j+.5),.116)
			box(q,Vector3(w*.269,step0*.852,.12),"a_table",0.,4)
			if lit:
				box(q+Z*.072,Vector3(w*.225,step0*.763,.051),"a_orange" if j%2==0 else "a_amber",0.,4)
				for d in [-1.,1.]:
					box(q+Z*.1+X*(w*.087*d),Vector3(.023,step0*.776,.025),"a_mullion",0.,2)
					box(q+Z*.1+Y*(step0*.288*d),Vector3(w*.226,.022,.026),"a_mullion",0.,2)
				box(q+Z*.093,Vector3(w*.124,step0*.452,.019),"topaz",0.,2)
			else:
				slab(q+Z*.061,Vector3(w*.168,step0*.39,.041),"a_portal",0.,2)
	box(Y*h*.5+Z*.165,Vector3(w*.071,h-.041,.141),"a_mullion")
	pop()
func a_nave():
	a_stage("Gate hall • side galleries")
	for s in A_BANDS:
		var first=5.12
		var break1=11.436
		var break2=14.354
		var last=18.91
		var d=2.48
		for pair in [[first,break1],[break2,last]]:
			var low=pair[0]
			var high=pair[1]
			var w=high-low
			var p=Vector3(s*(low+high)*.5,0.,d)
			box(p+Y*1.584,Vector3(w,3.169,.394),"a_wall")
			barrier(p,w+.041,.426,0.,false,3.186)
			box(p+Y*.127+Z*.196,Vector3(w,.237,.132),"a_portal",0.,4)
			box(p+Y*2.936+Z*.196,Vector3(w,.162,.17),"a_column")
			a_underlights(Vector2(s*low,d),Vector2(s*high,d),2.97,.296)
		for x in [5.899,6.566,10.618,11.302,14.469,17.873]:
			a_louver(Vector3(x*s,0.,d+.254),3.114,0.,.149,6)
		a_jade_coffer(Vector3(s*8.32,0.,d+.224),0.,2.393,2.995)
		a_jade_coffer(Vector3(s*16.12,0.,d+.224),0.,1.833,2.87,false)
		box(Vector3(s*12.891,3.062,d),Vector3(3.001,.209,.663),"a_column")
		for x in [break1,break2]:
			box(Vector3(s*x,1.458,d),Vector3(.185,2.941,.672),"a_portal")
		for x in [6.121,15.721]:
			a_bounce(Vector3(s*x,2.31,d+.843),"ffd9aa",2.179,4.692)
		if s>0.:
			box(Vector3(12.01,7.411,d),Vector3(13.829,8.546,.435),"a_wall")
			box(Vector3(12.01,3.41,d+.151),Vector3(13.806,.637,.408),"a_plinth")
			var x=8.351
			var q=Vector3(x,6.813,d+.224)
			box(q,Vector3(1.078,6.761,.287),"a_mullion")
			for j in range(8):
				var y=4.791+j*.583
				box(Vector3(x,y,d+.382),Vector3(.69,.39,.081),"a_light" if j<3 else "a_amber",0.,4)
			for x1 in [5.23,6.041,10.378,12.819,16.891]:
				a_louver(Vector3(x1,3.19,d+.282),8.38,0.,.179,7)
		else:
			box(Vector3(-5.692,7.43,d),Vector3(1.2,8.541,.435),"a_wall")
			a_louver(Vector3(-6.153,3.286,d+.282),8.32,0.,.179,7)
			box(Vector3(-16.323,7.43,d),Vector3(5.108,8.541,.438),"a_wall")
		# Roof trusses tie the gallery pavilions into the four portal struts.
		for y0 in [10.837,11.279]:
			box(Vector3(s*3.992,y0,6.876),Vector3(.66,.391,12.743),"a_column")
			box(Vector3(s*4.361,y0-.133,6.876),Vector3(.091,.266,12.698),"a_glint",0.,4)
		for q in range(14):
			var x0=s*3.839
			var z=.95+q*.893
			box(Vector3(x0,10.746,z),Vector3(.411,.193,.137),"a_mullion")
			box(Vector3(s*3.685,10.676,z),Vector3(.102,.046,.117),"a_soft",0.,4)
		for z in [2.629,5.792,9.359,12.553]:
			var low=Vector3(s*10.941,8.73,z)
			var upper=Vector3(s*4.413,11.321,z)
			stick(low,upper,.761,.789,"a_plinth")
			stick(low-Y*.324,upper-Y*.334,.193,.471,"a_column",4)
			box(Vector3(s*14.851,8.797,z),Vector3(8.109,.764,.896),"a_plinth")
			box(Vector3(s*14.929,8.399,z),Vector3(8.201,.114,.633),"a_column")
		for z in [5.108,9.684]:
			a_bounce(Vector3(s*5.283,6.369,z),"c3ddf9",4.206,7.99,.631)
	for z in [.59,12.983]:
		box(Vector3(0.,11.209,z),Vector3(8.446,.928,.578),"a_column")
		box(Vector3(0.,10.727,z),Vector3(7.124,.083,.249),"a_glint")
		a_underlights(Vector2(-3.43,z),Vector2(3.43,z),10.857,.304)
	var awning=a_poly([-4.1,17.43,-1.927,16.17,-1.214,16.84,1.214,16.84,1.927,16.17,4.1,17.43,4.1,21.774,-4.1,21.774])
	a_plate(awning,7.721,7.131,"a_plinth","a_wall")
	for j in range(5):
		a_beam(awning[j],awning[j+1],7.22,.142,.113,"a_column",4)
	a_bounce(Vector3(0.,7.061,10.121),"d9eafa",6.294,10.731,.754)
	a_bounce(Vector3(0.,5.737,15.161),"ffdfbd",4.591,6.821,.439)
	a_flush()
func a_newel(p:Vector3,side:float,ht:float,depth:float):
	push(p,PI)
	var w=.731
	var top=ht
	box(Y*ht*.5-Z*depth*.5,Vector3(w,ht,depth+.046),"a_dark_floor")
	box(Y*(ht-.047)-Z*depth*.5,Vector3(w+.041,.093,depth+.118),"a_portal")
	var h=.739
	var n=maxi(1,roundi(ht/.409))
	for j in range(1,n):
		var y=j*ht/n
		box(Y*y-Z*depth*.5,Vector3(w+.008,.021,depth+.062),"a_column",0.,4)
		for k in A_BANDS:
			box(Vector3(w*.5*k,y,.013),Vector3(.048,.048,.036),"a_glint",0.,2)
	var lens=a_poly([-.35,top-.084,.35,top-.084,.22,top-.315,.119,top-h,-.119,top-h,-.22,top-.315])
	a_panel(lens,.048,"a_amber",false)
	a_frame(lens,.071,.048,"a_glint",true,4)
	for j in [1.,2.]:
		var y=top-.076-j*(h-.076)/3.
		box(Vector3(0.,y,.077),Vector3(.693-.157*j,.019,.019),"a_column",0.,4)
	for k in 6:
		var d=(k+.5)*depth/6.
		box(Vector3(0.,top+.004,-d),Vector3(w*.83,.019,depth*.074),"a_mullion",0.,2)
	var lamp=a_bounce(Vector3(0.,top-.419,.345),"ffd6a8",.21/.795,2.716,.167)
	a_step_lamps.append([lamp,(p.z-A_RUN)*16./(A_TOP-A_RUN)+.88])
	pop()
func a_main_stair():
	a_stage("Gate hall • inscribed stair")
	var run=(A_TOP-A_RUN)/16.
	var rise=(A_HIGH-A_DECK)/16.
	for j in 16:
		var z=A_RUN+j*run
		var y=A_DECK+rise*(j+1)
		box(Vector3(0.,y*.5,z+run*.5),Vector3(4.369,y,run+.004),"a_stair")
		box(Vector3(0.,y-.013,z+.013),Vector3(4.375,.024,.065),"a_glint",0.,4)
		box(Vector3(0.,y-.028,z-.01),Vector3(4.351,.024,.019),"a_portal",0.,4)
		var widths=[4.228,4.049,4.02,3.812,3.619,3.314,3.189,3.19,2.986,2.832,2.499,2.283,2.131,2.016,1.644,1.112]
		var span=widths[j]
		var count=roundi(span/.0678)
		a_glyph_tread(Vector3(0.,y-.103,z-.008),span,count,j+3,PI)
		if j in [1,5,9,13]:
			for s in A_BANDS:
				push(Vector3(2.082*s,y-.061,z-.013),PI)
				a_panel(a_poly([-.077,-.097,.077,-.097,.077,.052]),0.,"a_soft",false)
				pop()
	for s in A_BANDS:
		for n in 4:
			var h=.977+n*.719
			var z=A_RUN+.158+1.02*n
			# Lamp housings climb in four independent stepped cheek blocks.
			a_newel(Vector3(s*2.498,A_DECK,z),s,h,.991)
			box(Vector3(2.476*s,A_DECK*.5,z+.464),Vector3(.724,A_DECK,.984),"a_dark_floor")
			barrier(Vector3(s*2.481,0.,z+.487),.73,1.05,0.,false,A_DECK+h+.061)
		a_lantern(Vector3(s*2.764,0.,18.02),7.218,.184)
		var foot=Vector3(s*2.882,0.,A_RUN-.38)
		var chin=Vector3(s*2.882,.119,A_RUN-.38)
		box(chin,Vector3(.1,.239,.096),"a_glint")
	# A walled back below the landing keeps the lower corridor separate from the stair.
	barrier(Vector3(0.,0.,A_TOP-.044),4.449,.093,0.,false,2.626)
	box(Vector3(0.,1.546,A_TOP+.029),Vector3(4.537,3.096,.127),"a_plinth")
	for s in A_BANDS:
		a_louver(Vector3(s*1.971,0.,A_TOP+.142),3.081,0.,.143,6)
	a_jade_coffer(Vector3(0.,0.,A_TOP+.102),0.,3.002,2.79,false)
	var landing=a_poly([-2.26,A_TOP,2.26,A_TOP,2.26,20.893,-2.26,20.893])
	a_plate(landing,A_HIGH,A_HIGH-.438,"a_floor","a_plinth")
	for j in range(4):
		var a=landing[j]
		var b=landing[(j+1)%4]
		a_strip(a.lerp(Vector2(0.,19.318),.071),b.lerp(Vector2(0.,19.318),.071),A_HIGH+.008,.024,"a_trim")
	a_flush()


# Short outriggers kick the upper rail outward by 160 mm, as on the operations catwalk.
func a_rail(a:Vector2,b:Vector2,y:float,outward=-1.,height=1.019,collision_shape=true):
	var l=a_span(a,b,y)
	var n=maxi(1,ceili(l/.826))
	for j in range(n+1):
		var x=(j/float(n)-.5)*l
		var low=Vector3(x,-.114,0.)
		var bend=Vector3(x,height*.616,0.)
		var up=Vector3(x,height,.159*outward)
		stick(low,bend,.038,.067,"a_column")
		stick(bend,up,.039,.069,"a_column")
		box(low+Y*.065,Vector3(.065,.223,.096),"a_portal",0.,4)
		box(bend,Vector3(.052,.083,.079),"a_glint",0.,4)
		if j==0 or j==n:
			box(up,Vector3(.036,.059,.112),"a_glint",0.,4)
	for h in [.127,.302,.482,.659,.834]:
		var z=maxf(0.,(h-.616)/.384)*.159*outward
		box(Vector3(0.,height*h,z),Vector3(l+.026,.019,.021),"a_column",0.,4)
	box(Vector3(0.,height,.159*outward),Vector3(l+.068,.049,.103),"a_glint")
	box(Vector3(0.,height-.033,.159*outward),Vector3(l+.071,.021,.069),"a_mullion",0.,4)
	if collision_shape:barrier(O,l+.12,.119,0.,false,height+.052)
	pop()
func a_glass_edge(a:Vector2,b:Vector2,y:float,high:float=3.068,bottom=.083,width=1.74):
	var l=a_span(a,b,y)
	var n=maxi(1,roundi(l/width))
	var pitch=l/n
	var h=high-bottom
	box(Y*(high+bottom)*.5,Vector3(l,h,.022),"a_clear",0.,0)
	barrier(O,l+.084,.13,0.,false,high)
	for j in n+1:
		var x=(j/float(n)-.5)*l
		var w=.139 if j==0 or j==n else .09
		box(Vector3(x,high*.5,0.),Vector3(w,high+.07,.193),"a_plinth")
		for s in A_BANDS:
			box(Vector3(x,high*.5,.084*s),Vector3(w*.373,high,.044),"a_column",0.,4)
	for q in [bottom,high]:
		box(Y*q,Vector3(l,.094,.206),"a_column")
	if bottom>.12:
		box(Y*bottom*.5,Vector3(l,bottom,.146),"a_plinth")
		for j in range(0,n):
			var p=Vector3((j+.5)*pitch-l*.5,bottom+.195,.021)
			box(p,Vector3(pitch*.811,.014,.017),"silver",0.,2)
	pop()
func a_fascia(a:Vector2,b:Vector2,y:float,c="a_teal",flared=true):
	var v=a_span(a,b,y)
	var l=v+.038
	box(Vector3(0.,-.082,.0),Vector3(l,.309,.148),"a_plinth")
	var slope=Basis(X,-.811)
	box(Vector3(0.,-.428,.178),Vector3(l,.541,.141),"a_plinth",slope)
	box(Vector3(0.,-.579,.306),Vector3(l,.233,.131),"a_column",slope)
	if flared:
		box(Vector3(0.,.155,.048),Vector3(l,.342,.149),"a_wall",Basis(X,.731))
	else:
		box(Vector3(0.,.064,0.),Vector3(l,.164,.131),"a_wall")
	var n=maxi(2,ceili(l/.799))
	var scale0=(l-.018)/n
	for j in n:
		var x=(j+.5)*scale0-(l-.018)*.5
		for piece in [[-.338,.239],[-.038,.278],[.268,.247],[.431,.044]]:
			box(Vector3(x+scale0*piece[0],-.078,-.071),Vector3(scale0*piece[1],.133,.042),c,0.,4)
		for k in 2:
			var w=(.296+.076*((k+j*5)%3))*scale0
			box(Vector3(x+(-.194+.436*k)*scale0,-.534-.046*k,.146+.051*k),Vector3(w,.054,.067),"a_light",slope,4)
	pop()
func a_parapet(poly:PackedVector2Array,edges:Array,y:float):
	for k in edges:
		var p=poly[k]
		var q=poly[(k+1)%poly.size()]
		a_fascia(p,q,y)
		a_rail(p,q,y)
func a_talon(p:Vector2,top:float,a=0.):
	push(a_flat(p),a)
	shade(O,3.226,3.214)
	var points=a_poly([-1.127,-.592,-.367,-1.092,.367,-1.092,1.127,-.592,1.127,.662,.461,1.153,-.461,1.153,-1.127,.662])
	a_plate(points,.622,.0,"a_line","a_dark_floor")
	var crown=PackedVector2Array()
	for v in points:crown.append(v*.814)
	for j in points.size():
		var a0=points[j]
		var b=points[(j+1)%points.size()]
		var m=(a0+b)*.5
		a_face([a_flat(a0,.622),a_flat(b,.622),a_flat(b*.814,.966),a_flat(a0*.814,.966)],a_flat(m,.673),"a_floor")
		a_face([a_flat(a0*.814,top-.984),a_flat(b*.814,top-.984),a_flat(b*1.19,top-.489),a_flat(a0*1.19,top-.489)],a_flat(m,-.694),"a_column")
	a_plate(crown,top-.979,.966,"a_line","a_dark_floor")
	barrier(O,2.302,2.236,0.,false,top-.375)
	pop()
func a_cove(a:Vector2,b:Vector2,y:float,top:float=7.813):
	if y>=top:return
	var l=a_span(a,b,y)
	var h=top-y
	box(Y*h*.5,Vector3(l+.031,h,.293),"a_wall")
	box(Y*.107,Vector3(l+.071,.226,.381),"a_plinth",0.,4)
	box(Y*.068+Z*.166,Vector3(l-.072,.066,.059),"a_azul",0.,4)
	var count=maxi(1,int(l/1.338))
	for j in count:
		var x=(j+.5)*l/count-l*.5
		a_louver(Vector3(x,.193,-.176),h-.223,PI,.134,6)
	pop()


func a_overlooks():
	a_stage("Gate hall • command gallery")
	var ops=a_rooms.ops
	var east=a_rooms.briefing
	var office=a_rooms.director
	var side=a_rooms.balcony
	var bridge=a_poly([-11.734,6.913,-9.826,6.913,-9.826,10.423,-11.734,10.423])
	a_plate(ops,A_HIGH,A_HIGH-.451,"a_dark_floor","a_plinth")
	a_plate(office,A_HIGH,A_HIGH-.443,"a_dark_floor","a_plinth")
	a_plate(bridge,A_HIGH,A_HIGH-.285,"a_dark_floor","a_column")
	a_plate(side,A_HIGH,A_HIGH-.391,"a_floor","a_column")
	a_plate(east,A_HIGH-.008,A_HIGH-.438,"a_dark_floor","a_plinth")
	var meeting_plan=Geometry2D.intersect_polygons(east,a_poly([3.118,7.,18.,7.,18.,23.,3.118,23.]))
	for piece in meeting_plan:a_plate(piece,A_MEET,A_HIGH-.012,"a_dark_floor","a_plinth")
	a_plate(ops,7.83,7.504,"a_column","a_plinth")
	a_plate(office,7.652,7.191,"a_column","a_plinth")
	a_plate(east,8.417,8.104,"a_column","a_plinth")
	# Plan B6 uses two projecting rail bays directly over tapered piers.
	for s in A_BANDS:a_talon(Vector2(9.547 if s>0. else -5.911,13.991),A_HIGH,.521*s)
	for idx in [2,6,7]:
		a_fascia(ops[idx],ops[idx+1],A_HIGH)
		a_glass_edge(ops[idx],ops[idx+1],A_HIGH,3.97,.477,1.483)
		a_cove(ops[idx],ops[idx+1],6.708,7.85)
	for idx in [3,4,5]:
		a_fascia(ops[idx],ops[idx+1],A_HIGH,"a_teal",false)
		a_rail(ops[idx],ops[idx+1],A_HIGH)
	for idx in [0,1,4,5]:
		a_fascia(east[idx],east[idx+1],A_MEET,"a_soft")
		a_rail(east[idx],east[idx+1],A_MEET)
	for idx in [2,3]:
		a_fascia(east[idx],east[idx+1],A_MEET,"a_soft",false)
		a_rail(east[idx],east[idx+1],A_MEET)
	for p in [ops[2],ops[3],ops[6],ops[7],east[1],east[2],east[5],east[6]]:
		var ht=3.911
		box(a_flat(p,A_HIGH+ht*.5),Vector3(.167,ht,.169),"a_plinth")
	# The short final stair climbs toward the east conference room.
	for j in 3:
		var x=2.25+.289333*j
		var y=A_HIGH+.18*(j+1)
		box(Vector3(x+.146,y-.111,19.315),Vector3(.295,.224,3.172),"a_stair")
		box(Vector3(x,y-.021,19.315),Vector3(.045,.031,3.183),"a_glint",0.,4)
	for p in [[Vector2(2.25,17.761),Vector2(3.132,17.287)],[Vector2(2.25,20.841),Vector2(3.116,21.19)]]:
		a_fence(p[0],p[1],A_HIGH,1.32)
	for idx in [6,7,8,9,10,11]:
		a_fascia(east[idx],east[idx+1],A_MEET,"a_soft")
		a_glass_edge(east[idx],east[idx+1],A_MEET,3.983,.211)
		a_cove(east[idx],east[idx+1],7.189,8.441)
	for idx in [10,11,13,14]:
		a_fascia(ops[idx],ops[(idx+1)%ops.size()],A_HIGH)
		a_glass_edge(ops[idx],ops[(idx+1)%ops.size()],A_HIGH,3.975,.16)
		a_cove(ops[idx],ops[(idx+1)%ops.size()],6.838,7.91)
	a_glass_edge(ops[0],ops[1],A_HIGH,3.941,.19)
	a_fascia(ops[0],ops[1],A_HIGH)
	for pair in [[ops[1],bridge[3]],[bridge[2],ops[2]]]:
		var a=pair[0]
		var b=pair[1]
		a_fascia(a,b,A_HIGH)
		a_glass_edge(a,b,A_HIGH,3.942,.176)
		a_cove(a,b,6.78,7.813)
	for idx in [4,2]:
		a_fascia(office[idx],office[(idx+1)%office.size()],A_HIGH)
		a_glass_edge(office[idx],office[(idx+1)%office.size()],A_HIGH,3.622,.136,1.479)
		a_cove(office[idx],office[(idx+1)%office.size()],6.446,7.663)
	for idx in [1,0]:
		var a=office[idx]
		var b=office[(idx+1)%office.size()]
		a_fascia(a,b,A_HIGH)
		a_beam(a,b,5.363,.283,3.626,"a_plinth")
		a_fence(a,b,A_HIGH,3.723,.28)
		a_cove(a,b,6.454,7.675)
	for pair in [[office[3],bridge[1]],[bridge[0],office[4]]]:
		a_fascia(pair[0],pair[1],A_HIGH)
		a_glass_edge(pair[0],pair[1],A_HIGH,3.641,.106,1.313)
		a_cove(pair[0],pair[1],6.443,7.677)
	for idx in [1,3]:
		a_rail(bridge[idx],bridge[(idx+1)%4],A_HIGH)
		a_beam(bridge[idx],bridge[(idx+1)%4],A_HIGH-.201,.164,.193,"a_column")
	for pt in [office[0],office[2],office[3],office[4],ops[0],ops[1],ops[2],east[6],east[7],east[8],east[9]]:
		a_lantern(a_flat(pt),7.78,.145)
	a_louver(Vector3(-10.77,A_HIGH+2.846,10.402),1.364,.0,.14,5)
	a_flush()


func a_switchback(x:float,low:float,high:float,start_d:float,end_d:float,count:int,width:float):
	var step0=(end_d-start_d)/count
	var rise=(high-low)/count
	for j in count:
		var top=low+(j+1)*rise
		var d=start_d+(j+.5)*step0
		var edge=start_d+j*step0
		slab(Vector3(x,top-.049,d),Vector3(width,.089,absf(step0)+.036),"a_stair")
		box(Vector3(x,top-.045,edge-.021*signf(step0)),Vector3(width+.01,.058,.034),"a_trim",0.,4)
		box(Vector3(x,top-.09,edge+.034*signf(step0)),Vector3(width-.259,.018,.089),"a_mullion",0.,4)
		for s in A_BANDS:
			box(Vector3(x+s*(width*.5-.109),top+.001,edge+.013*signf(step0)),Vector3(.137,.009,.052),"a_glint",0.,2)
	var n=maxi(2,ceili(absf(end_d-start_d)/.884))
	for sign0 in A_BANDS:
		var p0=Vector3(x+sign0*(width*.5-.084),low,start_d)
		var p1=Vector3(p0.x,high,end_d)
		stick(p0-Y*.056,p1-Y*.056,.147,.247,"a_column",1,X)
		stick(p0+Y*1.021,p1+Y*1.021,.057,.093,"a_glint",1,X)
		stick(p0+Y*.563,p1+Y*.563,.022,.031,"a_column",4,X)
		for j in n+1:
			var p=p0.lerp(p1,float(j)/n)
			box(p+Y*.45,Vector3(.053,1.144,.055),"a_column")
			box(p+Y*.162,Vector3(.061,.112,.083),"a_trim")
	# Sight through the open backs of the treads is deliberate.
func a_stair_core():
	a_stage("Flight • four return flights")
	var h=15.321
	var low=A_HIGH
	var slab_height=A_HIGH-.078
	var x0=-18.6
	var x1=-12.3
	var x=(x0+x1)*.5
	var z0=16.
	var z1=28.
	# The stair shaft is open on the service deck underneath.
	box(Vector3(x,slab_height-.18,22.),Vector3(6.297,.36,11.962),"a_plinth")
	box(Vector3(x,h,22.),Vector3(6.337,.259,12.078),"a_column")
	for d in [z0,z1]:
		box(Vector3(x,(h+slab_height)*.5,d),Vector3(6.292,h-slab_height+.174,.125),"a_wall")
		barrier(Vector3(x,slab_height,d),6.37,.138,0.,false,h-slab_height)
		for xx0 in [x0+.524,x-.45,x+.45,x1-.524]:
			a_louver(Vector3(xx0,slab_height,d+.102*(1 if d<22. else -1)),h-slab_height,.0 if d<22. else PI,.136,7)
		for y in [4.813,7.21,10.32,12.629]:
			box(Vector3(x,y,d),Vector3(6.274,.117,.226),"a_plinth")
	for x2 in [x0,x1]:
		var sg=1. if x2==x0 else -1.
		if x2==x0:
			box(Vector3(x2,(h+slab_height)*.5,22.),Vector3(.149,h-slab_height+.014,12.),"a_wall")
			barrier(Vector3(x2,slab_height,22.),.151,12.056,0.,false,h-slab_height)
		else:
			for pair in [[16.,20.1],[22.7,28.]]:
				var d=(pair[0]+pair[1])*.5
				var width=pair[1]-pair[0]
				box(Vector3(x2,(h+slab_height)*.5,d),Vector3(.174,h-slab_height+.017,width),"a_wall")
				barrier(Vector3(x2,slab_height,d),.169,width+.034,0.,false,h-slab_height)
			box(Vector3(x2,9.334,21.4),Vector3(.176,5.661,2.601),"a_plinth")
			barrier(Vector3(x2,6.491,21.4),.174,2.604,0.,false,5.431)
			for d in [20.1,22.7]:
				box(Vector3(x2,(h+slab_height)*.5,d),Vector3(.258,h-slab_height,.089),"a_column")
			for y in [A_HIGH,A_FLIGHT]:
				var title="Skiff bay" if y<A_FLIGHT else "Gate operations"
				push(Vector3(x2,y+2.751,21.4),PI/2.)
				box(O,Vector3(2.638,.372,.399),"a_mullion")
				text3(title.to_upper(),Z*.218,.157,AMBER,0.,TYPE,16.)
				a_leds(Vector3(0.,-.192,.047),16,.138,Vector3(.094,.029,.084),"a_soft",X)
				pop()
		for d in [16.881,18.541,19.964,22.821,24.648,27.114]:
			a_louver(Vector3(x2+sg*.143,slab_height,d),h-slab_height-.122,sg*PI*.5,.162,6)
	for d in [16.24,27.63]:
		for x2 in [x0+.289,x1-.247]:
			if d<18. and x2>x:continue
			a_lantern(Vector3(x2,0.,d),3.419,.147)
	for landing in [[x,16.734,5.36,6.138,1.564],[x,27.26,10.4,6.138,1.55],[-17.063,22.,7.88,2.627,1.867],[-13.832,22.,A_HIGH,2.718,3.88],[-13.832,22.,A_FLIGHT,2.718,3.88]]:
		var p=Vector3(landing[0],landing[2],landing[1])
		var span=Vector3(landing[3],.174,landing[4])
		box(p-Y*.098,span,"a_portal")
		box(p-Y*.016,Vector3(span.x-.068,.031,span.z-.03),"a_dark_floor")
		for s in A_BANDS:
			box(p+Z*(span.z*.5-.113)*s+Y*.006,Vector3(span.x-.28,.016,.032),"a_glint",0.,4)
	var east=-13.867
	var west=-17.042
	a_switchback(east,A_HIGH,5.36,20.09,17.51,10,2.618)
	a_switchback(west,5.36,7.88,17.51,21.07,14,2.605)
	a_switchback(west,7.88,10.4,22.93,26.49,14,2.605)
	a_switchback(east,10.4,A_FLIGHT,26.49,23.91,10,2.618)
	# The lower and upper arrivals coincide in plan, with a real central return landing.
	a_rail(Vector2(-15.239,23.873),Vector2(-12.46,23.873),A_HIGH,1.)
	a_rail(Vector2(-15.237,20.117),Vector2(-12.457,20.117),A_FLIGHT,-1.)
	a_rail(Vector2(-15.219,20.084),Vector2(-15.219,23.907),A_HIGH,1.)
	a_rail(Vector2(-15.219,20.084),Vector2(-15.219,23.907),A_FLIGHT,1.)
	a_rail(Vector2(-15.731,21.078),Vector2(-15.731,22.937),7.88,-1.)
	a_rail(Vector2(-15.736,17.457),Vector2(-15.235,17.457),5.36,1.)
	a_rail(Vector2(-15.736,26.513),Vector2(-15.235,26.513),10.4,-1.)
	barrier(Vector3(x,slab_height,22.),.607,8.974,0.,false,h-slab_height)
	barrier(Vector3(-13.872,A_HIGH,25.817),2.721,3.776,0.,false,2.991)
	barrier(Vector3(-13.872,A_FLIGHT,18.152),2.721,3.873,0.,false,2.806)
	barrier(Vector3(-17.066,A_HIGH,22.),2.872,7.91,0.,false,1.304)
	for j in 4:
		var y=A_HIGH+1.55+2.82*j
		for s in A_BANDS:
			a_bounce(Vector3(-15.467,y,22.+3.737*s),"d9eef9" if j%2 else "ffd4a6",2.384,5.179,.39)
	# Soft fill for the bay stairs and the operations floor. No highlight, so no lamp blobs on the dark walls.
	for q in [Vector3(-11.4,A_HIGH+2.5,21.),Vector3(-9.,A_HIGH+2.5,17.5),Vector3(-13.,A_HIGH+2.5,17.5),Vector3(-7.,A_HIGH+2.5,13.5),Vector3(-4.,A_HIGH+2.5,18.5),Vector3(-12.4,9.9,22.)]:
		a_bounce(q,"cfdcec",4.5,8.5,.7).light_specular=0.
	for j in 9:
		var q=Vector3(-15.469,A_HIGH+.656+j*1.317,22.)
		box(q,Vector3(.163,.111,8.119),"a_glint",0.,2)
	for d in [18.806,21.931,25.012]:
		a_louver(Vector3(-15.501,A_HIGH,d),h-A_HIGH,.5*PI,.197)
		a_louver(Vector3(-15.493,A_HIGH,d),h-A_HIGH,-.5*PI,.197)
	a_flush()


func a_mosaic_bay(a:Vector2,b:Vector2,y:float,center=false):
	var w=a_span(a,b,y)
	var level=.938 if center else .691
	var upper=4.172
	box(Y*level*.5,Vector3(w+.021,level,.225),"a_wall")
	var polygon=a_poly([-w*.5,level,w*.5,level,w*.5,upper,-w*.5,upper])
	a_panel(polygon,.011,"a_window",false,Vector2(0.,-.442),Vector2(1.13,1.358))
	barrier(O,w+.063,.237,0.,false,4.22)
	for s in A_BANDS:
		box(Vector3(s*w*.5,(upper+level)*.5,0.),Vector3(.101,upper-level+.103,.203),"a_mullion")
		for z in A_BANDS:
			box(Vector3(s*w*.5,(upper+level)*.5,.106*z),Vector3(.041,upper-level+.011,.034),"a_glint",0.,4)
	for h in [level,2.676 if not center else 3.021,2.876 if not center else 3.224,upper]:
		box(Y*h,Vector3(w+.042,.091,.227),"a_mullion")
		box(Y*(h-.015)+Z*.109,Vector3(w+.042,.017,.035),"a_glint",0.,4)
		box(Y*(h-.015)-Z*.109,Vector3(w+.042,.017,.035),"a_glint",0.,4)
	if w>1.138:
		for x in [-.261,.261]:
			box(Vector3(w*x,(level+upper)*.5,.024),Vector3(.024,upper-level,.074),"a_mullion",0.,4)
	box(Y*(upper+.147),Vector3(w,.284,.221),"a_plinth")
	if center:
		push(Vector3(0.,.487,-.139),PI)
		var border=a_poly([-.863,-.17,-.733,-.297,.733,-.297,.863,-.17,.863,.171,.733,.297,-.733,.297,-.863,.171])
		a_panel(border,0.,"a_glint",false)
		a_frame(border,.036,.069,"a_mullion",true,0)
		var keys=border.duplicate()
		for j in keys.size():keys[j]*=.846
		a_panel(keys,.049,"a_porcelain",false)
		marks(Vector3(0.,.032,.061),.11,9,12,"a_column")
		pop()
	pop()
func a_glass_bridge():
	a_stage("Command • folded window and outer balcony")
	var bay=a_poly([-2.231,20.89,-1.853,21.06,-1.061,21.06,-.831,21.668,.831,21.668,1.061,21.06,1.853,21.06,2.231,20.89])
	for j in range(7):a_mosaic_bay(bay[j],bay[j+1],A_HIGH,j==3)
	a_bounce(Vector3(0.,5.741,19.509),"ffdc9d",3.404,5.181,.346,true)
	# Access the outer balcony from the passage on the operations side.
	var poly=a_rooms.ops
	var a=poly[9]
	var b=poly[10]
	var inner=a.lerp(b,.165)
	var outer=a.lerp(b,.625)
	a_glass_edge(a,inner,A_HIGH,3.917,.144)
	a_glass_edge(outer,b,A_HIGH,3.917,.144)
	a_cove(a,b,6.411,7.938)
	for c in [inner,outer]:
		var p=a_flat(c,A_HIGH)
		box(p+Y*1.45,Vector3(.149,2.914,.249),"a_mullion")
		a_louver(p+Z*.141,2.833,.0,.134,5)
		a_louver(p-Z*.137,2.833,PI,.134,5)
	a_beam(inner,outer,6.336,.346,.142,"a_trim")
	a_beam(inner,outer,A_HIGH+.015,.241,.026,"a_mullion",4)
	var porch=a_rooms.balcony
	for j in [3,4,5,6,7]:
		var p=porch[j]
		var q=porch[(j+1)%porch.size()]
		a_fascia(p,q,A_HIGH,"a_soft",false)
		if j==3:
			# gap for the catwalk from the east wall
			a_rail(p,Vector2(p.x,23.9),A_HIGH)
			a_rail(Vector2(p.x,25.7),q,A_HIGH)
		else:a_rail(p,q,A_HIGH)
		a_strip(p.lerp(Vector2(0.,24.7),.037),q.lerp(Vector2(0.,24.7),.037),A_HIGH+.007,.048,"a_trim")
	for s in A_BANDS:
		var o=Vector2(0.,24.97)
		var near=Vector2(2.873*s,22.91)
		a_strip(near,Vector2(-4.933*s,27.117),A_HIGH+.009,.077,"a_trim")
		a_strip(near,Vector2(4.95*s,27.126),A_HIGH+.009,.078,"a_trim")
		a_strip(o,Vector2(s*3.0,32.613),A_HIGH+.009,.109,"a_trim")
		var p=Vector3(4.946*s,0.,27.012)
		var tip=Vector3(3.909*s,7.557,24.711)
		stick(p+Y*A_HIGH,tip,.247,.411,"a_plinth",1,X)
		stick(p+Y*A_HIGH-Z*.186,tip-Z*.213,.174,.076,"a_column",4,X)
		barrier(p+Y*A_HIGH,.686,1.713,0.,false,2.31)
		a_lantern(p-Y*.021,A_HIGH+.021,.182)
		var f=Vector3(3.064*s,0.,32.717)
		a_lantern(f,8.707,.119)
		var q=Vector3(s*3.872,A_HIGH,22.836)
		if s>0.:foliage(q,.483)
		a_bounce(q+Y*2.1,"f6b77e",2.356,6.432,.697)
	var roof=a_poly([-6.24,22.437,-2.265,20.752,2.265,20.752,6.237,22.44,6.24,25.346,-6.24,25.346])
	a_plate(roof,7.921,7.527,"a_column","a_plinth")
	for j in 10:
		var x=(j-4.5)*.776
		box(Vector3(x,7.426,23.601),Vector3(.157,.228,3.51),"a_column")
	a_underlights(Vector2(6.229,25.371),Vector2(-6.229,25.371),7.692,-.018,"a_light")
	for s in A_BANDS:
		a_rail(Vector2(2.247*s,17.69),Vector2(2.247*s,17.721),A_HIGH,s,1.,false)
	a_flush()


# The expedition brought ordinary task chairs, field computers and comms racks.
# Keep the human hardware distinct from the dark pentagonal consoles.
func a_task_chair(p:Vector3,a=0.,high_back=false,leather="a_leather"):
	push(p,a)
	shade(O,1.013,1.061)
	round_stop(O,.302,1.148 if high_back else .936)
	for j in 5:
		push(O,.32+j*TAU*.2)
		stick(Y*.153,Vector3(.0,.103,.28),.053,.038,"a_gun",2,X)
		disk(Z*.281+Y*.087,.021,.057,"silver",8,0.,2)
		disk(Z*.278+Y*.037,.034,.046,"rubber",8,Basis(Z,PI*.5),2)
		pop()
	disk(Y*.211,.051,.192,"a_gun",8,0.,4)
	disk(Y*.342,.033,.173,"silver",8,0.,4)
	slab(Y*.409,Vector3(.275,.066,.327),"a_gun",0.,4)
	pad(Vector3(0.,.469,.033),Vector3(.498,.101,.489),leather)
	var h=.669 if high_back else .489
	var slope=Basis(X,-.193)
	push(Vector3(0.,.525,-.222),slope)
	pad(Y*h*.5,Vector3(.431,h,.092),leather)
	pad(Y*h*.51+Z*.036,Vector3(.361,h*.93,.062),leather,0.,4)
	slab(Y*h*.36-Z*.051,Vector3(.11,h*.684,.035),"a_gun",0.,4)
	for s in A_BANDS:
		var p0=Vector3(s*.18,h*.184,.032)
		var p1=Vector3(s*.18,h*.845,.032)
		stick(p0,p1,.007,.017,"a_column",2,Z)
	if high_back:
		slab(Y*(h+.011),Vector3(.138,.122,.028),"a_gun",0.,4)
		pad(Y*(h+.051)+Z*.061,Vector3(.421,.168,.113),leather)
	pop()
	for s in A_BANDS:
		var q=Vector3(.264*s,.67,.031)
		stick(Vector3(s*.192,.4,.012),q,.032,.057,"a_gun",4)
		pad(q,Vector3(.068,.041,.266),leather,0.,4)
	pop()
func a_papers(p:Vector3,a:float=0.,stack=4):
	push(p,a)
	slab(Y*.009,Vector3(.244,.017,.322),"a_cabinet",0.,2)
	for j in stack:
		var b=.08*sin(1.24*j)
		slab(Y*(.0195+.002*j)+Z*.006*j,Vector3(.217,.002,.28),"ivory",b,2)
	push(Vector3(-.013,.02+.002*stack,.006*(stack-1)-.063),.08*sin(1.24*(stack-1)))
	for j in range(14):
		box(Vector3(.008*sin(3.011*j),.001,.011*j),Vector3(.155+.027*cos(j*1.711),.0012,.003),"a_column",0.,2)
	var l=Vector3(.078,.008,.048)
	stick(l+Vector3(.054,0.,-.103),l-Vector3(.036,0.,.067),.009,.009,"rubber",2,Y)
	box(l+Vector3(.051,0.,-.095),Vector3(.013,.013,.038),"silver",-.483,2)
	pop()
	pop()
func a_field_laptop(p:Vector3,angle:float,caption:String,tag="sensor",w=.458):
	push(p,angle)
	var d=w*.691
	var screen_h=w*4./7.
	slab(Y*.018,Vector3(w+.028,.027,d+.024),"silver",0.,4)
	slab(Y*.03,Vector3(w+.018,.011,d+.012),"a_column",0.,4)
	slab(Y*.039-Z*.031,Vector3(.921*w,.012,d*.539),"a_recess",0.,4)
	for j in 5:
		var zz=-d*.304+j*d*.104
		for k in 11:
			box(Vector3((k-5.1+.181*(j%2))*.079*w,.046,zz),Vector3(.068*w,.004,.086*d),"a_plinth" if k==10 else "a_column",.0,2)
	box(Vector3(0.,.036,d*.328),Vector3(.31*w,.004,d*.198),"a_plinth",0.,2)
	for s in A_BANDS:
		disk(Vector3(w*.362*s,.051,-d*.477),.018,w*.165,"a_gun",8,Basis(Z,PI/2.),2)
		box(Vector3(w*.364*s,.044,d*.302),Vector3(.061*w,.005,.018),"a_teal" if s>0. else "a_soft",.0,2)
	push(Vector3(.0,.048,-d*.474),Basis(X,-.21))
	push(Vector3(0.,screen_h*.5+.02,0.))
	slab(O,Vector3(w+.036,screen_h+.047,.025),"silver",0.,4)
	box(Z*.014,Vector3(w+.023,screen_h+.024,.007),"a_recess",0.,4)
	shape("panel",Z*.019,Vector3(w,screen_h,1.),"screen",0.,0)
	var i=site(tag,.022*Z,caption,maxf(.411,w*.68),3.11,Z)
	i["screen_tr"]=stage.global_transform*pose
	i["size"]=Vector2(w,screen_h)
	for s in A_BANDS:
		stick(Vector3(.0,-.046,-.015),Vector3(s*.047,.051,-.015),.009,.006,"a_column",2,Z)
		stick(Vector3(.0,-.027,-.016),Vector3(s*.049,.047,-.016),.006,.005,"a_gun",2,Z)
	box(Vector3(0.,.049,-.016),Vector3(.099,.009,.005),"a_column",0.,2)
	disk(-Z*.018+Y*.019,.011,.004,"a_gun",8,Basis(X,PI*.5),2)
	pop()
	pop()
	pop()

func a_crystal_button(p:Vector3,variant:int,wide=false):
	var w=.132 if wide else .091
	var d=.093
	var h=.034+.011*float(variant%3)
	push(p,.0)
	box(Y*.005,Vector3(w+.024,.009,d+.021),"a_keys_lit",.0,2)
	slab(Y*h*.562,Vector3(w,h,d),"a_crystal",.0,0)
	for s in A_BANDS:
		box(Vector3(s*(w*.5-.007),h*.5,0.),Vector3(.005,h+.004,d-.007),"a_keys_lit",0.,2)
		box(Vector3(.0,h+.003,s*d*.39),Vector3(w-.024,.004,.006),"a_frost",0.,2)
	var slots=2+variant%3
	for i in slots:
		var x=w*.158*(i-(slots-1)*.5)
		var z=(1. if i%2 else -1.)*.011
		box(Vector3(x,h+.003,z),Vector3(.005,.004,d*.424),"a_glint" if variant%2 else "a_ring",0.,2)
	pop()
func a_keypanel(p:Vector3,mode:int):
	push(p)
	var n1=4 if mode==1 else 8
	var n2=4 if mode==1 else 7
	for row in range(2):
		var count=n1 if row==0 else n2
		var origin=(count-1)*-.072
		if mode==1:origin-=.315
		if mode==2:origin+=.08
		for k in count:
			a_crystal_button(Vector3(origin+.144*k,.102-.054*row,-.253+.134*row),k+row*11+mode,k%4==1)
		slab(Vector3(origin+.072*(count-1),.066-.054*row,-.253+.134*row),Vector3(count*.144,.069,.133),"a_keys",0.,4)
		slab(Vector3(origin+.072*(count-1),.031-.032*row,-.253+.134*row),Vector3(count*.145,.057,.132),"a_mullion",0.,2)
	if mode==0:
		for j in 2:
			var count=5-j
			for k in count:
				a_crystal_button(Vector3((k-.5*(count-1))*.149,.019,.075+.137*j),j*5+k,false)
			slab(Vector3(0.,.009,.075+.137*j),Vector3(count*.151,.015,.118),"a_mullion",0.,4)
	if mode==1:
		var polygon=a_poly([-.012,-.176,.487,-.176,.605,-.039,.434,.291,-.016,.291,-.219,.114])
		a_plate(polygon,.065,.002,"a_keys","a_mullion")
		for row in 3:
			for col in 5:
				var q=Vector2(.001+.094*col,-.122+.131*row)
				var tri=PackedVector2Array()
				var f=PI if (row+col)%2 else .0
				for j in 3:tri.append(q+Vector2(0.,.071).rotated(f+j*TAU/3.))
				var mat="a_glint" if (row+col)%3 else "a_porcelain"
				a_plate(tri,.076,.065,mat,"a_ring",false)
				disk(Vector3(q.x,.078,q.y),.014,.005,"a_amber" if (row+col)%3 else "a_soft",8,0.,2)
		for k in range(7):
			var a=PI*(k/6.-.5)
			var x=-.323+.115*sin(a)
			var z=.14-.128*cos(a)
			slab(Vector3(x,.021,z),Vector3(.063,.039,.067),"a_glint",a,2)
			box(Vector3(x,.043,z),Vector3(.052,.009,.044),"lock"+str(LOCK_ORDER[k]),a,0)
	pop()


func a_piano(p:Vector3,angle:float,role:String,standing=false):
	push(p,angle)
	var height=1.018 if standing else .811
	var w=.907
	var lip=-.381
	shade(O,2.223,1.762)
	barrier(Vector3(0.,0.,-.145),1.791,.524,.0,false,height+.244)
	barrier(Vector3(0.,0.,.223),1.231,.423,.0,false,height+.244)
	for s in A_BANDS:
		var foot=Vector3(s*.529,.049,-.039)
		slab(foot,Vector3(.271,.094,.741),"a_gun")
		slab(foot+Y*.041,Vector3(.218,.048,.682),"a_column",.0,4)
		slab(foot+Y*.081,Vector3(.163,.084,.331),"a_table",.0,4)
		var knee=Vector3(s*.612,height*.546,.145)
		var upper=Vector3(s*.716,height-.095,-.258)
		stick(foot+Y*.113,knee,.143,.163,"a_column",1,X)
		stick(knee,upper,.151,.175,"a_table",1,X)
		stick(knee+X*s*.062,upper+X*s*.062,.027,.137,"a_glint",4,X)
		stick(knee,Vector3(s*.41,height-.041,.294),.094,.091,"a_gun",4,X)
		box(knee,Vector3(.203,.102,.212),"a_column",0.,4)
		var z=.31
		for index in 2:
			var q=foot+Z*((z-.61*index))+Y*.049
			box(q,Vector3(.177,.026,.038),"a_glint",.0,2)
	push(Y*height)
	var silhouette=a_poly([-w,lip-.058,w,lip-.058,w,.0,.433,.431,-.433,.431,-w,.0])
	var inner=a_poly([-.79,lip+.013,.79,lip+.013,.79,-.027,.391,.349,-.391,.349,-.79,-.027])
	a_plate(silhouette,-.017,-.181,"a_table","a_gun")
	a_plate(silhouette,.0,-.026,"a_trim","a_table")
	a_plate(inner,.004,.0,"a_table","a_keys")
	var slope=Basis(X,-.294)
	box(Vector3(0.,.113,lip-.009),Vector3(1.784,.274,.081),"a_mullion",slope,1)
	box(Vector3(0.,.142,lip+.029),Vector3(1.286,.113,.034),"a_soft",slope,0)
	for s in A_BANDS:
		box(Vector3(.745*s,.143,lip+.032),Vector3(.174,.113,.04),"a_gun",slope,4)
		box(Vector3(.747*s,.143,lip+.056),Vector3(.131,.059,.012),"a_portal",slope,2)
		var outer=Vector2(.871*s,-.029)
		var shoulder=Vector2(.421*s,.401)
		var inner1=Vector2(.728*s,-.117)
		var lower=Vector2(.319*s,.321)
		a_plate(PackedVector2Array([outer,shoulder,lower,inner1]),.043,.0,"a_table","a_gun")
		a_beam(outer,shoulder,.047,.022,.011,"a_glint",2)
		for j in 9:
			var q=outer.lerp(shoulder,.14+.086*j).lerp(inner1.lerp(lower,.14+.086*j),.592)
			box(a_flat(q,.051),Vector3(.019+.019*(j%3),.014,.028),"a_trim",0.,2)
			if j%2:
				q+=Vector2(-s*.028,-.027)
				box(a_flat(q,.052),Vector3(.025,.016,.021),"a_column",0.,2)
	box(Vector3(0.,.248,lip-.043),Vector3(1.799,.028,.089),"a_glint",slope,4)
	# The amber script is inset on the outer face, visible from the gate and the lower gallery.
	push(Vector3(.0,.09,-.464),Basis(Y,PI)*Basis(X,.325))
	for j in range(6):
		var x=(j-2.5)*.269
		var q=Vector3(x,.0,.002)
		box(q,Vector3(.252,.132,.021),"a_table",0.,4)
		box(q+Z*.014,Vector3(.224,.106,.014),"a_mullion",0.,4)
		if j==2 or j==4:continue
		for k in 2:
			push(q+Vector3(0.,.043*k-.022,.024))
			var uv=Vector2(127.*j+45.*k,.5)
			a_panel(a_poly([-.097,-.019,.097,-.019,.097,.019,-.097,.019]),.0,"a_numerals",false,uv,Vector2(39.,24.21))
			pop()
		box(q+Y*.019-Z*.008,Vector3(.238,.119,.021),"a_cinnabar",.0,2)
	for j in range(7):
		slab(Vector3(.219*(j-3),-.163,-.032),Vector3(.187,.117,.041),"a_column",0.,2)
	pop()
	if role=="dial":
		a_keypanel(O,1)
		box(Vector3(.247,.149,lip+.051),Vector3(.763,.106,.018),"a_recess",slope,0)
		gate_state=text3("MERIDIAN   /   TR4-118",Vector3(.247,.148,lip+.066),.054,FACE,slope,TYPE,11.)
		site("dial",Y*.126,"Dial the gate",.812,3.27,Y*.571+Z*.718)
	elif role=="course":
		a_keypanel(O,2)
		taper(Vector3(.053,.042,.172),.209,.155,.063,"a_ring",12)
		disk(Vector3(.053,.084,.172),.156,.027,"a_gun",16)
		torus(Vector3(.053,.097,.172),.127,.0045,"a_teal",0.,2,24)
		disk(Vector3(.053,.099,.172),.042,.012,"a_soft",12,0.,0)
		taper(Vector3(.053,.231,.172),.042,.161,.252,"mist",16,0.,0)
		site("chart",Vector3(.053,.387,.172),"Cycle destination",.663,3.627,Y*.281+Z*.814)
		a_flush()
		star_chart=starfield(Vector3(.053,.588,.172),.507,-.141,176,"a_const")
	elif role=="read":
		a_keypanel(O,0)
		site("sensor",Vector3(0.,.129,.011),"Read gate power",.779,3.13,Y*.41+Z*.768)
	else:
		a_keypanel(O,2)
		a_field_laptop(Vector3(.161,.008,.151),-.074,role)
		for j in 3:a_crystal_button(Vector3(-.251-.119*j,.013,.064),j,false)
	pop()
	a_bounce(Vector3(.0,height+.219,-.156),"ffe0bc",.432,1.791,.125)
	pop()
func a_skytray(p:Vector3,a:float,w:float,d:float,lamp="a_frost"):
	push(p,a)
	var stem=.165
	var halfd=.5*d
	var halfw=.5*w
	box(Y*.065,Vector3(w,.147,d),"a_mullion")
	for s in A_BANDS:
		slab(Vector3(halfw*s,-.021,0.),Vector3(.123,.172,d+.21),"a_column")
		slab(Vector3(0.,-.021,halfd*s),Vector3(w+.141,.157,.118),"a_column")
		box(Vector3(halfw*s,-.103,0.),Vector3(.044,.019,d),"a_glint",0.,4)
		box(Vector3(0.,-.105,halfd*s),Vector3(w,.019,.044),"a_glint",0.,4)
	var cols=maxi(1,roundi(w/.786))
	var rows=maxi(1,roundi(d/.711))
	for j in cols:
		for k in rows:
			var q=Vector3(w*(j+.5)/cols-halfw,-.034,d*(k+.5)/rows-halfd)
			var dw=w/cols
			var dd=d/rows
			box(q,Vector3(dw-.062,.073,dd-.064),lamp,.0,0)
			box(q+Y*.017+Z*.5*dd,Vector3(dw-.011,.114,.047),"a_portal",.0,4)
			box(q+Y*.017+X*.5*dw,Vector3(.047,.114,dd-.011),"a_portal",.0,4)
	pop()
func a_deck_stripe(poly:PackedVector2Array,center:Vector2,height:float,count:int,theme:String):
	for j in poly.size():
		for k in count:
			var margin=.091+.013*k
			var a=poly[j].lerp(center,margin)
			var b=poly[(j+1)%poly.size()].lerp(center,margin)
			a_strip(a,b,height+.007,.026,theme if k==0 else "a_trim")
func a_mezzanine():
	a_stage("Operations • dialing console and auxiliary stations")
	var h=A_HIGH
	a_deck_stripe(a_rooms.ops,Vector2(-8.415,16.685),h,2,"a_mullion")
	var inlay=a_poly([-9.617,14.509,-7.976,13.147,-5.947,14.232,-5.431,17.334,-6.641,18.691,-8.911,19.038,-10.979,17.901,-11.19,15.48])
	a_plate(inlay,h+.013,h+.009,"a_keys","a_mullion")
	var center=Vector2(-8.25,16.01)
	for j in inlay.size():
		var a=inlay[j]
		var b=inlay[(j+1)%inlay.size()]
		a_strip(a,b,h+.017,.067,"a_trim")
		a_strip(a.lerp(center,.062),b.lerp(center,.062),h+.017,.018,"a_line")
	# Six stations centred on the operations plan. Keep the dialing console sight line clear.
	a_piano(Vector3(-6.794,h,14.121),-.451,"dial",true)
	a_piano(Vector3(-8.981,h,13.011),-.139,"course",true)
	a_piano(Vector3(-6.688,h,16.67),-1.076,"Read shield integrity")
	a_piano(Vector3(-10.292,h,15.012),-.076,"Read reactor load")
	a_piano(Vector3(-9.037,h,17.312),-.613,"read")
	a_piano(Vector3(-7.985,h,20.801),-3.057,"Read subspace telemetry",true)
	for chair in [[-7.311,17.171,2.56],[-10.357,15.832,3.261],[-9.678,18.023,2.591]]:
		a_task_chair(Vector3(chair[0],h+.014,chair[1]),chair[2])
	for row in [[-9.12,14.711],[-8.061,17.781],[-6.737,19.634]]:
		var p=Vector3(row[0],7.391,row[1])
		a_skytray(p,-.457,2.185,.971,"a_indigo")
		a_bounce(p-Y*.326,"9bb8ff",1.182,4.724,.367)
	for row in [[-14.21,11.768],[-14.365,14.619],[-8.13,11.718],[-10.731,19.179],[-4.452,19.121]]:
		var p=Vector3(row[0],7.397,row[1])
		a_skytray(p,.0,1.994,.871,"a_frost")
		a_bounce(p-Y*.541,"ccdffe",1.359,4.123,.482)
	a_flush()


func a_beaker(p:Vector3,liquid=true):
	push(p)
	taper(Y*.069,.034,.047,.138,"brilliant",12,0.,2)
	torus(Y*.138,.047,.002,"a_rim",0.,2,16)
	disk(Y*.139,.043,.001,"a_table" if liquid else "a_gun",12,.0,2)
	disk(Y*.011,.038,.021,"a_column",12,0.,2)
	pop()
func a_urne(p:Vector3,h:float,style:int):
	push(p)
	var mat=["a_gun","bronze","a_table","a_column","a_glint"][style%5]
	var r=h*(.201+.047*(style%3))
	disk(Y*h*.053,r*.883,h*.106,mat,10,0.,2)
	taper(Y*h*.186,r*.652,r*.42,h*.159,"a_glint",10,0.,2)
	taper(Y*h*.335,r*.416,r*1.112,h*.145,mat,10,0.,2)
	taper(Y*h*.546,r*1.112,r*.699,h*.282,mat,10,0.,2)
	disk(Y*h*.69,r*.761,h*.048,"brass",10,0.,2)
	taper(Y*h*.781,r*.62,r*.36,h*.155,mat,10,0.,2)
	taper(Y*h*.922,r*.391,r*.671,h*.111,"a_glint",10,0.,2)
	disk(Y*h*.989,r*.563,h*.029,"a_recess",10,0.,2)
	if style%2:
		for s in A_BANDS:
			stick(Vector3(s*.79*r,h*.405,.0),Vector3(s*1.312*r,h*.721,.0),r*.132,r*.133,"brass",2)
			stick(Vector3(s*1.312*r,h*.721,.0),Vector3(s*.428*r,h*.81,.0),r*.128,r*.133,"brass",2)
	pop()
func a_landscape(p:Vector3,a:float,w:float,h:float):
	# Inlaid coast with a bronze sun.
	push(p,a)
	slab(O,Vector3(w+.051,h+.051,.059),"a_cabinet",.0,4)
	slab(Z*.028,Vector3(w+.042,h+.042,.018),"a_glint",.0,4)
	box(Z*.042,Vector3(w+.03,h+.03,.024),"a_mullion",.0,4)
	box(Z*.053,Vector3(w,h,.014),"a_plinth",.0,2)
	disk(Vector3(.207*w,.214*h,.064),.119*h,.005,"a_amber",24,Basis(X,PI*.5),2)
	for j in 4:
		var path=PackedVector2Array()
		for k in 15:
			var q=k/14.-.5
			var y=.18-.107*j+.121*sin(q*11.127+j*3.043)+.046*sin(q*31.041-j*2.7)
			path.append(Vector2(w*q,h*y))
		path.append(Vector2(w*.5,-h*.5))
		path.append(Vector2(-w*.5,-h*.5))
		a_panel(path,.068+.004*j,["a_glint","a_trim","a_ring","a_mullion"][j],false)
	pop()
func a_collection(a:Vector2,b:Vector2,base:float):
	var span=a_span(a,b,base)
	var xoffset=-.381
	push(X*xoffset+Z*.259)
	var w=3.148
	barrier(Z*.133,w,.537,0.,false,2.458)
	shade(Z*.245,w*1.338,1.138)
	slab(Y*1.208,Vector3(w,2.416,.481),"a_porcelain")
	slab(Y*1.459+Z*.237,Vector3(w-.137,1.752,.061),"a_mullion",.0,4)
	for j in 4:
		var x=(j-1.5)*.731
		pad(Vector3(x,.322,.247),Vector3(.714,.531,.042),"a_plinth",.0,4)
		box(Vector3(x,.493,.267),Vector3(.293,.019,.027),"a_glint",.0,2)
		for k in 3:
			var y=.628+.562*k
			var mat="a_portal" if k%2 else "a_column"
			box(Vector3(x,y+.271,.269),Vector3(.687,.531,.015),mat,0.,4)
			box(Vector3(x,y+.521,.354),Vector3(.313,.007,.054),"a_amber",0.,2)
			var index=j+4*k
			if index in [2,4,7]:
				a_landscape(Vector3(x,y+.193,.357),.0,.451,.302)
			elif index in [5,11]:
				bookstack(Vector3(x,y+.015,.412),3,.093)
			else:
				a_urne(Vector3(x,y+.009,.39),.271+.078*(index%3),index)
		var q=Vector3(x,2.279,.492)
		a_bounce(q,"ffca92",.151,1.177,.096)
	for k in 5:
		var x=(k-2.)*.731
		box(Vector3(x,1.456,.388),Vector3(.042,1.73,.281),"a_glint",.0,4)
	for k in 4:
		box(Vector3(0.,.618+.561*k,.381),Vector3(2.973,.027,.276),"a_rim",.0,4)
	for row in [[.582,3.227],[2.333,3.257],[2.398,3.362]]:
		box(Vector3(.0,row[0],.191),Vector3(row[1],.061,.711),"a_porcelain",0.,4)
	for s in A_BANDS:
		box(Vector3(1.579*s,1.473,.238),Vector3(.109,1.757,.524),"a_porcelain")
		var q=Vector3(1.948*s,1.572,-.102)
		slab(q,Vector3(.211,.99,.183),"a_mullion",0.,4)
		for d in A_BANDS:
			var pos=q+Vector3(.034*d*s,.0,.102)
			box(pos,Vector3(.024,.794,.017),"a_azul",.0,4)
			for k in A_BANDS:
				stick(pos+Y*.391*k,pos+Vector3(.073*s,.477*k,0.),.023,.019,"a_azul",4)
	pop()
	for j in 6:
		var x=(j-2.5)*.947
		push(Vector3(x,2.996,.183))
		box(O,Vector3(.931,.239,.057),"a_mullion",0.,4)
		for k in 3:
			var q=Vector3((k-1)*.27,.0,.039)
			box(q+Y*.051,Vector3(.241,.061,.017),"a_azul",.0,4)
			box(q-X*.045-Y*.046,Vector3(.153,.081,.017),"a_azul",.0,4)
			box(q+X*.092-Y*.046,Vector3(.048,.081,.017),"a_teal",.0,4)
		pop()
	pop()
func a_office():
	a_stage("Command • observation office")
	var y=A_HIGH
	var poly=a_rooms.director
	var o=Vector2(-10.751,3.683)
	a_deck_stripe(poly,o,y,2,"a_trim")
	a_collection(poly[0],poly[1],y)
	var l=a_span(poly[1],poly[2],y)
	for s in A_BANDS:
		a_louver(Vector3(s*2.214,.0,.157),3.519,.0,.195,7)
		a_jade_coffer(Vector3(s*1.674,.121,.19),.0,.81,2.733)
	a_landscape(Vector3(.0,1.633,.176),.0,2.041,1.237)
	a_bounce(Vector3(.173,2.674,1.093),"ffc580",1.641,4.127)
	pop()
	push(a_flat(A_OFFICE,y))
	var p=Vector3(-.064,.0,-3.308)
	push(p,.742)
	shade(O,3.153,1.879)
	barrier(O,2.15,1.103,.0,false,.916)
	var body=a_poly([-1.051,-.561,-.691,-.421,.693,-.421,1.051,-.561,1.104,.317,.782,.531,.0,.589,-.782,.531,-1.104,.317])
	a_plate(body,.771,.673,"brilliant","a_rim")
	for j in body.size():
		a_beam(body[j],body[(j+1)%body.size()],.701,.018,.013,"a_gun",2)
	for s in A_BANDS:
		var q=Vector3(s*.844,.316,-.011)
		slab(q,Vector3(.39,.639,.753),"a_column",0.,4)
		slab(q+Y*.296,Vector3(.442,.115,.839),"a_rim")
		box(q-Y*.293,Vector3(.438,.064,.728),"a_recess",.0,4)
		for j in 3:
			slab(Vector3(.841*s,.146+.177*j,-.395),Vector3(.353,.161,.042),"a_plinth",0.,4)
			slab(Vector3(.84*s,.173+.177*j,-.42),Vector3(.197,.023,.021),"a_glint",0.,2)
		box(q+Z*.386,Vector3(.017,.531,.018),"a_azul",.0,2)
	box(Vector3(.0,.387,.289),Vector3(1.581,.614,.067),"a_plinth")
	box(Vector3(.0,.54,.332),Vector3(1.403,.013,.018),"a_rim",.0,4)
	a_field_laptop(Vector3(.028,.771,-.141),PI+.047,"Open command telemetry")
	a_papers(Vector3(-.462,.771,-.094),PI+.066)
	bookstack(Vector3(.813,.771,.128),2,.078)
	a_beaker(Vector3(.413,.771,-.193))
	a_urne(Vector3(-.861,.772,.188),.271,4)
	var photo=Vector3(.632,.887,-.123)
	a_landscape(photo,PI+.391,.24,.153)
	slab(Vector3(.632,.797,-.123),Vector3(.216,.057,.109),"a_gun",.391,4)
	pop()
	a_task_chair(Vector3(-.672,.0,-3.938),.781,true)
	a_task_chair(Vector3(.116,.0,-2.247),-2.472,true)
	a_task_chair(Vector3(1.024,.0,-2.951),-1.923,true)
	coach(Vector3(2.014,.0,-.701),-2.416,"a_leather",1)
	a_urne(Vector3(-2.867,.0,-2.551),.791,2)
	round_stop(Vector3(-2.867,.0,-2.551),.261,.833)
	push(Vector3(2.274,.0,-4.235),-.813)
	table(O,1.102,.653,.0,.737,"a_keys")
	bookstack(Vector3(.19,.737,-.094),4,.017)
	a_urne(Vector3(-.307,.737,.011),.313,2)
	site("archive",Vector3(.146,.976,-.031),"Read an expedition journal",.391,2.461)
	pop()
	foliage(Vector3(.484,.0,-6.042),.386)
	foliage(Vector3(-1.762,.0,-.749),.312)
	a_skytray(Vector3(.0,3.511,-3.339),.731,3.111,2.234,"a_light")
	a_bounce(Vector3(.0,3.093,-3.234),"ffdaa7",2.921,5.288,.736)
	a_bounce(Vector3(-1.671,2.424,-1.117),"b4cfff",1.057,4.211,.326)
	pop()
	a_flush()


# In Rising the tall copper dividers rotate independently to reveal the briefing room.
# Two pairs of adjoining leaves pivot about their own centres. Their OBBs follow the hinges.
const A_COUNCIL=Vector3(11.18,A_MEET,15.608)
const A_OPENING=2.633
var a_brief_leaves=[]
var a_leaf_progress=1.
func a_brief_sync(u:float):
	for leaf in a_brief_leaves:
		var node:Node3D=leaf[0]
		var occluder=leaf[1]
		node.rotation.y=leaf[2]+leaf[3]*(PI*.5625)*u
		occluder[1]=xx(node.global_basis.x).normalized()
		occluder[2]=xx(node.global_basis.z).normalized()
# Rising shows the stairs waking underfoot. The interval runs from the
# entrance in either direction and lingers so the next person can follow.
var a_step_lamps=[]
var a_lit_steps=Vector2(17.,-2.)
var a_stair_hold=0.
func a_stair_lights(dt:float,at:Vector3,arrival:bool):
	var p=at-A_ROOT
	var progress=(p.z-A_RUN)/(A_TOP-A_RUN)
	var on_steps=absf(p.x)<2.23 and progress>-.27 and progress<1.25 and absf(p.y-lerpf(A_DECK,A_HIGH,clampf(progress,0.,1.)))<.45
	var previous=a_lit_steps
	if arrival or on_steps:
		var row=clampf(progress*16.-.5,0.,15.)
		if a_stair_hold<=0.:
			# Start just outside the first lamp so even a fast approach fades in.
			var start=-2. if arrival or row<.5 else (17. if row>14.5 else row)
			a_lit_steps=Vector2(start,start)
		var low=-2. if arrival else maxf(-2.,row-3.)
		var high=17. if arrival else minf(17.,row+3.)
		a_lit_steps.x=move_toward(a_lit_steps.x,minf(low,a_lit_steps.x),66.*dt)
		a_lit_steps.y=move_toward(a_lit_steps.y,maxf(high,a_lit_steps.y),66.*dt)
		a_stair_hold=5.
	elif a_stair_hold>0.:
		a_stair_hold=maxf(0.,a_stair_hold-dt)
	elif a_lit_steps.y>=a_lit_steps.x:
		a_lit_steps.x+=12.*dt
		if a_lit_steps.x>a_lit_steps.y:a_lit_steps=Vector2(17.,-2.)
	if previous==a_lit_steps:return
	mats["a_writing"].set_shader_parameter("lit",a_lit_steps)
	for pair in a_step_lamps:
		var row=pair[1]
		var strength=smoothstep(-1.,1.,minf(row-a_lit_steps.x,a_lit_steps.y-row))
		pair[0].light_energy=lerpf(.21,1.18,strength)
func atrium_tick(dt:float):
	slide_glass(dt)
	if a_brief_leaves.is_empty():return
	var dist=feet-(A_ROOT+A_COUNCIL)
	var open=dist.length_squared()<8.921*8.921 and absf(dist.y)<2.17
	var next=move_toward(a_leaf_progress,1. if open else .0,dt*.784)
	if absf(next-a_leaf_progress)>.00001:
		a_leaf_progress=next
		a_brief_sync(smoothstep(.0,1.,a_leaf_progress))
func a_screen_leaf(span:float,j:int):
	var w=span-.054
	var h=3.673
	var k=1. if j%2 else -1.
	for s in A_BANDS:
		box(Vector3(s*w*.471,h*.5,.0),Vector3(.093,h,.119),"a_cabinet")
		box(Vector3(s*w*.472,h*.5,.061),Vector3(.017,h,.016),"a_table",.0,4)
	for y in [.054,h-.062,1.654]:
		box(Y*y,Vector3(w,.103,.116),"a_cabinet")
	box(Vector3(-.241*k,2.689,.0),Vector3(.652,1.963,.093),"a_cabinet")
	box(Vector3(.303*k,.793,.0),Vector3(.523,1.529,.087),"a_cabinet")
	box(Vector3(-.059*k,1.671,.0),Vector3(.101,1.074,.112),"a_table",.0,4)
	var panes=[[.51,2.402,.388,1.3,3],[-.42,.816,.428,1.32,3],[-.073,.578,.157,.968,6],[-.671,2.361,.136,1.263,8],[.187,2.599,.162,1.697,2],[.471,3.292,.41,.343,1],[.662,.828,.152,1.357,7]]
	for z0 in panes.size():
		var it=panes[z0]
		var x=it[0]*k
		var yp=it[1]
		var width=it[2]
		var height=it[3]
		var n=it[4]
		for edge in A_BANDS:
			box(Vector3(x+edge*width*.5,yp,.0),Vector3(.047,height+.057,.081),"a_table",0.,4)
		for q in n+1:
			box(Vector3(x,yp+(q/float(n)-.5)*height,.0),Vector3(width+.068,.045,.104),"a_cabinet",.0,4)
		for q in n:
			var y=yp+((q+.5)/n-.5)*height
			var mat="a_jade" if (j+z0+q*3)%13==1 else "a_plinth" if z0 in [0,1,2] else "a_clear"
			box(Vector3(x,y,.0),Vector3(width-.038,height/n-.033,.019),mat,.0,0)
	for y in [.006,3.652]:
		disk(Y*y,.126,.177,"a_column",12,.0,4)
		disk(Y*y,.088,.317,"a_trim",12,.0,4)
func a_projector(a:Vector2,b:Vector2,base:float,caption:String,w=1.787):
	var l=a_span(a,b,base)
	var p=Vector3(0.,1.666,.076)
	for s in A_BANDS:
		var x=s*(w*.5+.154)
		box(Vector3(x,1.44,.052),Vector3(.073,2.883,.104),"a_plinth")
		box(Vector3(x,1.619,.102),Vector3(.035,1.832,.063),"a_glint",.0,4)
		slab(Vector3(x,.074,.059),Vector3(.199,.127,.391),"a_column")
		barrier(Vector3(x,0.,.059),.222,.377,.0,false,2.713)
	box(p,Vector3(w+.313,w*.593+.219,.042),"a_clear",.0,0)
	readout(p+Z*.141,w,.0,caption,"sensor",4.21)
	barrier(Vector3(0.,.961,.082),w+.353,.193,.0,false,1.411)
	box(p-Y*(w*.29+.14),Vector3(w+.396,.113,.112),"a_portal")
	box(p+Y*(w*.29+.153),Vector3(w+.396,.115,.131),"a_portal")
	pop()
func a_board_table(poly:PackedVector2Array):
	var n=poly.size()
	var dist=poly[0].length()
	var pivot=Vector2.ZERO
	for j in range(1,n):
		var a=poly[j]
		var b=poly[(j+1)%n]
		var c=b.normalized()*(dist-.823)
		var d=a.normalized()*(dist-.823)
		var panel=PackedVector2Array([a,b,c,d])
		a_plate(panel,.763,.684,"brilliant","a_keys")
		var matte=PackedVector2Array([a.lerp(b,.052).lerp(d,.105),b.lerp(a,.052).lerp(c,.105),c.lerp(d,.052).lerp(b,.161),d.lerp(c,.052).lerp(a,.161)])
		a_plate(matte,.766,.764,"a_porcelain","a_rim",false)
		a_beam(a,b,.703,.032,.027,"a_rim")
		a_beam(a,b,.748,.02,.012,"a_rim")
		a_beam(d,c,.719,.019,.019,"a_frost",4)
		a_beam(b,c,.767,.014,.009,"a_rim",4)
		var center=(a+b+c+d)*.25
		var width=a.distance_to(b)
		var angle=atan2(a.y-b.y,b.x-a.x)
		push(a_flat(center),angle)
		barrier(O,width-.037,.804,.0,false,.79)
		shade(O,width*1.568,1.381)
		for s in A_BANDS:
			var q=Vector3(s*width*.269,.343,.0)
			slab(q,Vector3(.104,.687,.348),"a_plinth")
			slab(q+Y*.281,Vector3(.178,.103,.595),"a_rim")
			slab(q-Y*.309,Vector3(.198,.064,.627),"a_column")
			box(q+Z*.179,Vector3(.033,.511,.027),"a_glint",.0,4)
		if j in [1,3,4,7,9]:
			a_papers(Vector3(-.076,.768,-.097),PI+.145*sin(j*1.87),1+j%4)
		if j in [2,4,5,7,10]:
			a_beaker(Vector3(.362,.768,-.111),j%3==2)
		if j in [6,8]:
			slab(Vector3(.0,.786,-.13),Vector3(.311,.031,.267),"a_leather",.178,2)
			box(Vector3(.0,.804,-.13),Vector3(.147,.014,.07),"a_column",.178,2)
		if j not in [1,3,4,9,11]:
			a_task_chair(Vector3(.079*sin(j*1.412),.0,-.848-.034*sin(j*.992)),.19*sin(j*1.27),true)
		pop()
func a_briefing():
	a_stage("Briefing • rotating screens")
	var y=A_MEET
	var r=4.394
	var n=16
	var poly=PackedVector2Array()
	a_deck_stripe(a_rooms.briefing,xx(A_COUNCIL),y,2,"a_line")
	push(A_COUNCIL)
	for j in n:poly.append(Vector2.RIGHT.rotated(A_OPENING+j*TAU/n)*r)
	var inside=PackedVector2Array()
	for j in n:inside.append(poly[j]*.962)
	a_plate(inside,.012,.003,"a_scala","a_column")
	for j in n:
		var a=poly[j]
		var b=poly[(j+1)%n]
		var moving=j in [0,15,7,8]
		var l=a.distance_to(b)
		var q=(a+b)*.5
		var yaw0=atan2(a.y-b.y,b.x-a.x)
		a_beam(a,b,.023,.137,.041,"a_ring",4)
		a_beam(a,b,3.881,.261,.21,"a_mullion")
		a_beam(a*.971,b*.971,3.801,.097,.066,"a_trim",4)
		for scale0 in [.941,.956,.713]:
			a_strip(a*scale0,b*scale0,.021,.021,"a_trim")
		if j in [3,4]:
			a_fence(a,b,.0,3.716,.137)
			a_beam(a,b,1.913,.149,3.723,"a_cabinet")
			continue
		if moving:
			a_flush()
			var hinge=child("Pivot screen "+str(j+1),a_flat(q,.075),yaw0)
			a_screen_leaf(l,j)
			barrier(O,l-.05,.126,.0,false,3.631)
			a_brief_leaves.append([hinge,obstacles.back(),yaw0,-1. if j%2 else 1.])
			end_child()
		else:
			push(a_flat(q,.075),yaw0)
			a_screen_leaf(l,j)
			barrier(O,l-.028,.132,.0,false,3.644)
			pop()
	a_brief_sync(a_leaf_progress)
	var toward=poly[4].normalized()
	a_projector(poly[3]*.956,poly[5]*.956,.0,"Review expedition systems",2.059)
	var table0=PackedVector2Array()
	for j in 12:
		var angle0=-.556 if j==0 else .556+(j-1)*(TAU-1.112)/11.
		table0.append(Vector2.RIGHT.rotated(A_OPENING+angle0)*2.481)
	a_board_table(table0)
	var roof=PackedVector2Array()
	for j in 8:
		var p=Vector2.RIGHT.rotated(A_OPENING+TAU*j/8.)*3.069
		roof.append(p)
		a_beam(p,p*.206,3.697,.083,.139,"a_column")
	a_plate(roof,3.951,3.772,"a_table","a_column")
	for j in 8:
		var a=roof[j]
		var b=roof[(j+1)%8]
		a_beam(a,b,3.741,.182,.131,"a_portal")
		var q=(a+b)*.332
		var angle=atan2(a.y-b.y,b.x-a.x)
		a_skytray(a_flat(q,3.643),angle,1.168,.824,"a_amber")
		if j%2:a_bounce(a_flat(q,3.354),"ffd59d",1.236,4.17,.551)
	disk(Y*3.627,.721,.124,"a_column",16)
	disk(Y*3.541,.601,.065,"a_light",16,0.,0)
	a_bounce(Y*3.221,"faecd5",2.351,4.571,.65)
	pop()
	# Console at the public overlook and the waiting alcove between the dividers and stair.
	a_piano(Vector3(5.923,y,13.687),.451,"Check expedition power",true)
	coach(Vector3(7.379,y,21.488),PI-.232,"a_leather",2)
	foliage(Vector3(9.534,y,21.463),.394)
	foliage(Vector3(15.299,y,12.942),.343)
	a_skytray(Vector3(5.784,7.973,17.491),.476,2.613,1.234,"a_amber")
	a_bounce(Vector3(5.341,7.322,17.737),"ffc898",2.641,5.976,.391)
	a_flush()


func a_comms_rack(p:Vector3,a:float,style:int):
	push(p,a)
	var w=.677
	var h=2.072
	var mat="a_gun" if style%2==1 else "steel"
	shade(O,1.052,1.471)
	barrier(O,w,.807,.0,false,h)
	slab(Y*h*.5,Vector3(w,h,.769),mat)
	box(Y*h*.5+Z*.384,Vector3(w-.063,h-.144,.034),"a_recess",.0,4)
	for s in A_BANDS:
		box(Vector3(s*(w*.5-.051),1.032,.397),Vector3(.028,h-.19,.049),"a_rim",.0,4)
		slab(Vector3(s*.253,.048,.0),Vector3(.126,.094,.709),"rubber",.0,4)
	var slots=[.239,.19,.07,.078,.079,.211,.117,.175,.074,.078,.094,.147,.131,.137]
	var y=.102
	for j in slots.size():
		var height=slots[j]
		y+=height*.5
		var q=Vector3(.0,y,.413)
		box(q,Vector3(.49,height-.013,.061),["a_column",mat,"a_ring",mat][(j+style)%4],.0,4)
		var active=(j+style)%3!=1
		if height>.137:
			box(q+Z*.036,Vector3(.426,height-.039,.021),"a_recess",.0,4)
			for s in A_BANDS:
				var b=q+Z*.051+X*.217*s
				box(b,Vector3(.014,height-.058,.027),"a_glint",.0,2)
			var w0=.351 if j==0 else .189
			var color="a_azul" if active else "a_dark"
			box(q+Vector3(-.194+w0*.5,.006,.05),Vector3(w0,.038,.013),color,.0,2)
			if j:
				for k in 5:
					box(q+Vector3(.032+.031*k,.013,.053),Vector3(.011,.013,.007),"a_jade" if k%2 else "a_light",.0,2)
		else:
			for k in 5:
				box(q+Vector3(-.216+.047*k,.003,.031),Vector3(.035,height-.041,.017),"rubber",0.,2)
			for k in 7:
				box(q+Vector3(.043+.024*k,.0,.035),Vector3(.017,.009,.006),["a_teal","a_const","a_indigo","a_mullion","a_orange"][(j*5+style+k)%5],.0,2)
		y+=height*.5
	for y1 in [.551,1.179,1.794]:
		var bend=Vector3(.297,y1-.097,.51)
		rod(Vector3(.216,y1,.43),bend,.009,"rubber",2,6)
		rod(bend,Vector3(.316,y1-.156,.302),.009,"rubber",2,6)
	pop()
func a_glass_column(p:Vector3,a:float,h:float,style:int):
	push(p,a)
	barrier(O,.71,.579,.0,false,h)
	var lamp="a_jade" if style==1 else "a_frost"
	var half=.263
	var step_h=(h-.363)/4.
	slab(Y*h*.5,Vector3(.683,h,.471),"a_mullion")
	for j in 4:
		var y=.181+step_h*(j+.5)
		var q=Vector3(.0,y,.252)
		box(q,Vector3(half*2.,step_h-.041,.071),lamp,.0,4)
		box(q+Z*.04,Vector3(half*1.759,step_h-.102,.087),"a_column",.0,4)
		var piece=Vector3(.0,step_h*.163,.059)
		box(q+piece+Z*.051,Vector3(half*.914,step_h*.549,.083),"a_gun",.0,2)
		box(q-piece+Z*.141,Vector3(half*.611,step_h*.47,.067),"a_gun",.0,2)
		for s in A_BANDS:
			var p1=q+X*half*.617*s+Z*.092
			a_leds(p1,5,.047,Vector3(.037,.016,.015),lamp)
	for s in A_BANDS:
		box(Vector3(half*1.175*s,h*.5,.257),Vector3(.038,h,.054),"a_glint",.0,4)
	pop()
func a_cabling(path:Array,width=.009,mat="rubber"):
	for j in range(1,path.size()):
		rod(path[j-1],path[j],width,mat,2,6)
func a_machines():
	a_stage("Operations • telemetry wall")
	var h=A_HIGH
	push(Y*h)
	for j in 3:
		a_comms_rack(Vector3(-11.758,.0,17.119+.788*j),1.571,1+j)
	a_glass_column(Vector3(-11.876,.0,19.563),1.571,3.748,1)
	a_louver(Vector3(-12.073,.0,16.359),3.732,PI*.5,.169,8)
	# Sensor projection between the field hardware and the door to the skiff bay.
	a_projector(Vector2(-12.903,15.318),Vector2(-15.426,15.318),.0,"Inspect reactor efficiency",1.984)
	for x in [-15.816,-12.551]:
		a_glass_column(Vector3(x,.0,15.14 if x> -15. else 14.533),PI,3.679,0)
	var glass=Vector3(-14.663,.0,11.073)
	push(glass,.0)
	table(O,2.612,.923,.0,.797,"a_column")
	a_field_laptop(Vector3(.631,.801,.104),-.203,"Read gate status")
	a_papers(Vector3(-.237,.801,.006),.127,5)
	a_beaker(Vector3(.174,.803,.118))
	slab(Vector3(-.858,.916,-.116),Vector3(.514,.238,.339),"a_gun")
	a_leds(Vector3(-.854,.915,.067),9,.043,Vector3(.018,.024,.016),"a_azul",X)
	a_cabling([Vector3(-.862,.872,.052),Vector3(-1.168,.837,.141),Vector3(-1.335,.765,.211),Vector3(-1.368,.234,.221),Vector3(-1.313,.021,.214),Vector3(-.574,.022,.132)],.013)
	a_task_chair(Vector3(.321,.0,.951),PI-.209)
	pop()
	a_comms_rack(Vector3(-13.01,.0,11.269),.0,4)
	for d in [11.871,12.688]:
		a_louver(Vector3(-16.44,.0,d),3.872,PI*.5,.184,7)
	a_jade_coffer(Vector3(-8.936,.0,10.502),.0,1.079,3.641)
	foliage(Vector3(-5.66,.0,21.372),.373)
	a_glass_column(Vector3(-10.773,.0,21.884),PI,3.722,0)
	a_bounce(Vector3(-11.113,1.761,17.997),"6b9fff",1.337,3.615,.127)
	a_bounce(Vector3(-14.181,2.651,14.147),"78bbff",1.358,3.201,.274)
	# A continuous service track and sockets for the expedition power leads.
	for group in [[-9.97,15.11,.0],[-6.731,16.728,-1.071],[-7.987,20.812,-3.05]]:
		push(Vector3(group[0],.016,group[1]),group[2])
		a_cabling([Vector3(-.476,.658,-.138),Vector3(-.568,.267,-.124),Vector3(-.631,.024,-.163),Vector3(-.502,.011,-.243),Vector3(-.238,.012,-.252),Vector3(-.179,.014,-.175),Vector3(-.105,.017,-.12)],.011)
		slab(Vector3(-.107,.013,-.116),Vector3(.185,.024,.161),"a_column",.0,2)
		pop()
	pop()
	# Short lamp headers along the catwalk.
	for d in [7.198,10.007]:
		for s in A_BANDS:
			var x=-10.78+s*.871
			var y=5.373
			box(Vector3(x,y,d),Vector3(.149,3.634,.127),"a_plinth")
			a_louver(Vector3(x,A_HIGH+.106,d+.092),3.217,.0,.148,6)
		box(Vector3(-10.78,6.846,d),Vector3(1.857,.434,.202),"a_plinth")
		box(Vector3(-10.78,6.611,d),Vector3(1.611,.051,.223),"a_column",.0,4)
		a_leds(Vector3(-10.78,6.574,d-.015),11,.115,Vector3(.097,.033,.058),"a_jade",X)
	a_bounce(Vector3(-10.767,6.176,8.799),"bdeaff",1.112,3.419,.327)
	a_flush()


func a_field_case(p:Vector3,a:float,mat:String,levels=1):
	push(p,a)
	shade(O,1.247,.934)
	barrier(O,.812,.529,.0,false,levels*.362)
	for level in levels:
		push(Y*float(level)*.362)
		pad(Y*.171,Vector3(.781,.332,.521),mat)
		slab(Y*.26,Vector3(.792,.032,.524),"a_gun",0.,4)
		slab(Y*.312,Vector3(.787,.087,.521),mat,0.,4)
		for s in A_BANDS:
			var q=Vector3(s*.354,.16,.0)
			slab(q,Vector3(.059,.317,.536),mat,0.,4)
			slab(Vector3(s*.227,.261,.266),Vector3(.064,.089,.027),"a_gun",.0,4)
			slab(Vector3(s*.227,.238,.281),Vector3(.051,.048,.015),"a_ring",.0,2)
			slab(Vector3(s*.067,.152,.273),Vector3(.043,.073,.044),"a_column",.0,2)
			slab(Vector3(s*.278,.351,.0),Vector3(.081,.021,.477),mat,0.,4)
		slab(Vector3(.0,.147,.307),Vector3(.169,.034,.039),"rubber",.0,4)
		box(Vector3(-.209,.16,.266),Vector3(.123,.065,.011),"a_porcelain",.0,2)
		for j in 6:box(Vector3(-.246+.013*j,.16,.274),Vector3(.006+.002*(j%3),.039,.007),"a_column",.0,2)
		pop()
	pop()
func a_holdall(p:Vector3,a:float):
	push(p,a)
	shade(O,.984,.672)
	barrier(O,.741,.453,.0,false,.363)
	pad(Y*.147,Vector3(.714,.288,.391),"cargo")
	pad(Y*.298,Vector3(.627,.116,.329),"cargo")
	for s in A_BANDS:
		pad(Vector3(.323*s,.162,.0),Vector3(.127,.27,.353),"a_leather",.0,4)
		for k in A_BANDS:
			slab(Vector3(.183*s,.167,k*.171),Vector3(.044,.316,.081),"rubber",.0,4)
			slab(Vector3(.181*s,.176,k*.212),Vector3(.061,.063,.024),"a_column",.0,2)
		pad(Vector3(.183*s,.346,.0),Vector3(.046,.041,.34),"rubber",.0,4)
		stick(Vector3(.174*s,.352,.0),Vector3(.077*s,.436,.0),.033,.04,"rubber",4)
	stick(Vector3(-.077,.436,.0),Vector3(.077,.436,.0),.031,.039,"a_gun",4)
	pop()
func a_travel_cart(p:Vector3,a:float,style:int):
	push(p,a)
	shade(O,1.639,2.812)
	barrier(O,1.011,1.839,.0,false,1.283)
	slab(Y*.193,Vector3(1.025,.079,1.75),"a_column")
	slab(Y*.224,Vector3(1.027,.019,1.747),"rubber",.0,4)
	for side in A_BANDS:
		for end in A_BANDS:
			var q=Vector3(side*.373,.073,end*.748)
			disk(q,.073,.061,"rubber",12,Basis(Z,.5*PI),4)
			disk(q,.032,.078,"a_rim",12,Basis(Z,.5*PI),4)
			box(q+Y*.059,Vector3(.043,.091,.077),"steel",.0,4)
		rod(Vector3(.439*side,.177,.809),Vector3(.439*side,1.164,.877),.027,"a_rim",4)
		rod(Vector3(.439*side,.234,.541),Vector3(.439*side,.677,.83),.019,"a_column",4)
	rod(Vector3(-.438,1.166,.877),Vector3(.438,1.166,.877),.031,"a_rim",4)
	rod(Vector3(-.244,1.166,.877),Vector3(.244,1.166,.877),.036,"rubber",4)
	if style:
		a_field_case(Vector3(.0,.234,-.517),.0,"cargo",3)
		a_field_case(Vector3(.0,.234,.042),-.032,"steel",2)
		a_holdall(Vector3(.023,.236,.578),-.041)
	else:
		crate(Vector3(.0,.234,-.261),PI/2.,.665,"cargo")
		a_field_case(Vector3(.0,.234,.54),.0,"tangerine",2)
		a_holdall(Vector3(.063,.909,-.226),1.619)
	pop()
func a_sign(p:Vector3,a:float,label:String,small:String,w=2.56):
	push(p,a)
	slab(O,Vector3(w,.421,.123),"a_mullion")
	box(Z*.074,Vector3(w-.071,.332,.034),"a_column",.0,4)
	for s in A_BANDS:
		box(Vector3(s*(w*.5-.09),.0,.094),Vector3(.027,.283,.017),"a_amber",.0,2)
	text3(label.to_upper(),Vector3(.0,.061,.099),.106,FACE,.0,TYPE,22.)
	text3(small.to_upper(),Vector3(.0,-.092,.098),.061,AMBER,.0,TYPE,12.)
	pop()
func a_flying_header(a:Vector2,b:Vector2,h:float,free:float):
	var len=a_span(a,b,.0)
	var rise=h-free
	box(Y*(h-rise*.5),Vector3(len,rise,.269),"a_wall")
	box(Y*(free+.055),Vector3(len,.112,.332),"a_column")
	box(Y*(free-.004),Vector3(len-.017,.024,.131),"a_rim",.0,4)
	var rows=maxi(2,ceili(len/1.623))
	for j in range(rows):
		var x=((j+.5)/rows-.5)*len
		a_leds(Vector3(x,free+.082,.153),5,.147,Vector3(.104,.039,.049),"a_soft",X)
		a_leds(Vector3(x,free+.082,-.153),5,.147,Vector3(.104,.039,.049),"a_soft",X)
	for side in A_BANDS:
		var q=Vector3(side*(len*.5-.13),.0,.0)
		box(q+Y*free*.5,Vector3(.293,free,.319),"a_plinth")
		barrier(q,.384,.551,.0,false,free+.142)
		a_louver(q+Z*.212,free,.0,.168,7)
		a_louver(q-Z*.212,free,PI,.168,7)
	pop()
func a_cloakroom(startp:Vector2,finish:Vector2,h:float,cases:bool):
	var len=a_span(startp,finish)
	var n=maxi(2,floori(len/.753))
	var pitch=len/n
	var y=h*.5
	barrier(O,len+.073,.689,.0,false,h)
	shade(O,len*1.267,1.411)
	box(Y*y,Vector3(len,h,.646),"a_column")
	for j in n:
		var q=Vector3((j+.5)*pitch-len*.5,.0,.0)
		push(q)
		var mat="a_plinth" if j%4!=1 else "a_portal"
		if cases:
			slab(Vector3(.0,y,.344),Vector3(pitch-.031,h-.18,.067),mat,.0,4)
			for s in A_BANDS:
				a_leds(Vector3(.0,y+s*(y-.307),.391),4,.041,Vector3(pitch*.587,.017,.033),"a_gun")
			var loc=Vector3(pitch*.331,1.211,.403)
			slab(loc,Vector3(.092,.294,.061),"a_gun",.0,4)
			box(loc+Y*.08+Z*.036,Vector3(.044,.036,.023),"a_nixie" if j%3 else "a_jade",.0,2)
			slab(loc-Y*.054+Z*.032,Vector3(.029,.124,.029),"a_rim",.0,2)
		else:
			box(Vector3(.0,y,.336),Vector3(pitch-.053,h-.097,.069),"a_mullion",.0,4)
			for k in 4:
				var c=Vector3(.0,(k+.5)*h*.247,.404)
				box(c,Vector3(pitch-.172,h*.193,.124),mat,.0,4)
				box(c+Y*h*.044+Z*.067,Vector3(pitch*.534,.053,.093),"a_table",.0,2)
				a_leds(c-Y*.079+Z*.071,6,.036,Vector3(.018,.043,.017),"a_jade" if j%2 else "a_orange",X)
			for k in A_BANDS:
				box(Vector3(.452*pitch*k,y,.401),Vector3(.034,h-.127,.071),"a_glint",.0,4)
		pop()
	for y0 in [.094,h-.107]:
		box(Y*y0,Vector3(len+.027,.157,.932),"a_ring",.0,4)
		box(Y*y0+Z*.464,Vector3(len,.039,.016),"a_glint",.0,4)
	pop()
# Capped light channels on the two posts that frame the passage under the gallery (finding 094).
func a_passage_jambs(s:float):
	# post x, depth, channel offset from the post axis, depth direction into the opening
	for jamb in [[7.218,22.694,.25,-1.],[8.293,18.44,.27,1.]]:
		var post=Vector3(s*jamb[0],.0,jamb[1])
		var into:float=jamb[3]
		# One face looks across the opening, one back toward the hall.
		for angle in [0. if into>0. else PI,-s*PI*.5]:
			push(post,angle)
			var z:float=jamb[2]
			box(Vector3(0.,1.3,z),Vector3(.13,1.76,.024),"a_recess")
			for k in A_BANDS:box(Vector3(.074*k,1.3,z+.014),Vector3(.022,1.76,.052),"a_mullion",0.,4)
			for y in [.39,2.21]:box(Vector3(0.,y,z+.02),Vector3(.18,.06,.064),"a_column")
			for j in 8:box(Vector3(0.,.56+j*.212,z+.02),Vector3(.09,.085,.016),"a_soft",0.,4)
			pop()
		a_bounce(post+Vector3(-s*.46,1.3,into*.46),"cfe8ff",.55,2.6,.2)
func a_gear_bay(side:float):
	var s=side
	var west=s<0.
	var roof=a_poly([7.271*s,18.25,17.44*s,18.25,17.44*s,27.611,11.04*s,30.222,7.271*s,28.235])
	for j in range(roof.size()):
		var p=roof[j]
		var q=roof[(j+1)%roof.size()]
		a_strip(p,q,.011,.139,"a_line")
		a_strip(p.lerp(Vector2(12.*s,23.4),.057),q.lerp(Vector2(12.*s,23.4),.057),.013,.036,"a_glint")
	for d0 in [18.44,26.494]:
		for x in [8.293,11.066]:
			var q=Vector3(s*x,.0,d0)
			a_lantern(q,3.118,.164)
		a_beam(Vector2(s*8.293,d0),Vector2(s*11.066,d0),2.954,.278,.311,"a_wall")
		a_underlights(Vector2(s*11.066,d0),Vector2(s*8.293,d0),2.879,.206)
	# A low bank of counters faces the open lane to the stairs.
	if west:
		a_cloakroom(Vector2(-17.773,18.66),Vector2(-13.448,18.66),2.562,true)
		a_cloakroom(Vector2(-9.058,27.121),Vector2(-13.374,27.121),2.522,true)
		a_travel_cart(Vector3(-15.827,.0,21.729),.384,1)
		a_travel_cart(Vector3(-14.798,.0,21.146),.214,0)
		a_field_case(Vector3(-17.587,.0,24.157),.193,"a_column",3)
		crate(Vector3(-17.112,.0,26.883),-.091,.911,"cargo",2)
		crate(Vector3(-14.788,.0,26.87),.0,.812,"a_plinth")
		a_holdall(Vector3(-11.438,.0,26.216),.261)
		a_holdall(Vector3(-10.371,.0,26.324),-.211)
		a_sign(Vector3(-9.659,2.652,26.691),.0,"Expedition","Field equipment",2.438)
	else:
		a_cloakroom(Vector2(17.293,23.6),Vector2(17.293,21.97),2.571,false)
		coach(Vector3(14.656,.0,27.557),PI-.312,"a_leather",3)
		coach(Vector3(10.901,.0,27.887),-2.883,"linen",2)
		a_sign(Vector3(9.716,2.668,26.703),.0,"Gate medical","Side door, to your right",2.398)
		foliage(Vector3(15.357,.0,21.832),.487)
		foliage(Vector3(16.428,.0,27.537),.344)
		crate(Vector3(15.773,.0,19.319),.0,.739,"a_plinth")
		a_field_case(Vector3(17.151,.0,19.561),-.197,"silver",2)
		a_field_case(Vector3(17.312,.0,20.183),-.188,"a_column")
		a_holdall(Vector3(15.729,.754,19.398),.096)
	var p=Vector3(10.715*s,.0,22.733)
	push(p,-s*.5*PI)
	table(O,3.143,1.003,.0,.873,"a_keys")
	for s0 in A_BANDS:
		box(Vector3(s0*1.211,.731,.334),Vector3(.342,.054,.136),"a_glint",.0,4)
	a_field_laptop(Vector3(.525,.876,-.016),-.187,"Review gate readiness" if west else "Read shield telemetry")
	a_papers(Vector3(-.202,.876,.081),.071,5)
	a_beaker(Vector3(.057,.876,-.212))
	if west:
		slab(Vector3(-.902,.965,-.027),Vector3(.729,.176,.481),"cargo")
		for j in 4:
			box(Vector3(-1.112+.137*j,1.063,-.027),Vector3(.038,.018,.433),"a_column",.0,4)
	else:bookstack(Vector3(-.913,.876,-.092),3,.126)
	a_task_chair(Vector3(.449,.0,1.123),PI+.28)
	pop()
	for d0 in [20.446,24.771]:
		for x0 in [9.622,14.317]:
			var q=Vector3(s*x0,3.061 if west and x0>10. else 2.981,d0)
			a_skytray(q,.0,1.919,.828,"a_amber" if x0<10. else "a_frost")
			a_bounce(q-Y*.346,"fdd7a9" if x0<10. else "a2ceea",1.561,4.832,.371)
	# Coverage over the side aisles is independent of the occupied deck volumes.
	var deck0=[7.092*s,22.549,12.242*s,22.549,12.242*s,28.158,7.092*s,28.158]
	a_plate(a_poly(deck0),3.484,3.091,"a_plinth","a_column")
	for edge in [22.574,28.111]:
		a_beam(Vector2(7.102*s,edge),Vector2(12.176*s,edge),3.051,.207,.209,"a_column")
	for q0 in [[7.218,27.977],[12.117,27.976],[7.218,22.694],[12.117,22.694]]:
		var q=Vector3(s*q0[0],.0,q0[1])
		a_lantern(q,3.185,.146)
	a_passage_jambs(s)
	if not west:
		var p1=a_poly([12.225,18.117,17.856,18.117,17.856,28.151,12.225,28.151])
		a_plate(p1,3.454,3.104,"a_column","a_plinth")
		for d0 in [18.338,22.078,27.926]:
			for x in [12.369,17.642]:
				var q=Vector3(x,.0,d0)
				a_lantern(q,3.197,.141)


func a_pilaster_screen(p:Vector3,angle:float,w:float,h:float):
	push(p,angle)
	barrier(O,w,.398,.0,false,h)
	var count=maxi(2,roundi(w/.831))
	box(Y*h*.5,Vector3(w,h,.166),"a_wall")
	for i in count:
		var width=w/count
		var x=(i+.5)*width-w*.5
		for side in A_BANDS:
			var q=Vector3(x,h*.5,.093*side)
			box(q,Vector3(width-.094,h-.287,.083),"a_column",.0,4)
			box(q+Z*side*.056,Vector3(width-.166,h-.341,.057),"a_plinth",.0,4)
			box(q+Z*side*.081,Vector3(width*.492,h-.433,.025),"a_wall",.0,2)
			if i%3==0:
				var p0=Vector3(x,.183,.185*side)
				a_louver(p0,h-.389,.0 if side>0. else PI,.135,7)
	for s in A_BANDS:
		box(Vector3(w*s*.5,h*.5,.0),Vector3(.081,h,.401),"a_column")
	for y in [.091,h-.149]:
		box(Y*y,Vector3(w+.046,.166,.397),"a_mullion")
		box(Y*(y+.063),Vector3(w,.021,.413),"a_glint",.0,2)
	pop()
func a_antechamber(s:float):
	var west=s<0.
	# Recessed electronics rooms on the outer sides of the gate buttresses.
	var poly=a_poly([5.351*s,-1.583,9.061*s,-3.289,13.272*s,-3.289,18.66*s,.778,18.66*s,2.331,5.351*s,2.331])
	a_plate(poly,3.069,2.844,"a_plinth","a_column")
	for x in [7.124,10.677,15.437]:
		var pos=Vector3(x*s,2.729,-.104 if x<14. else 1.024)
		a_skytray(pos,.0,1.524,.744,"a_frost")
		a_bounce(pos-Y*.287,"7ab2dc",1.824,3.993,.319)
	a_flying_header(Vector2(11.419*s,2.387),Vector2(14.377*s,2.387),2.894,2.522)
	a_pilaster_screen(Vector3(s*5.353,.0,.318),PI*.5,3.913,2.892)
	a_jade_coffer(Vector3(6.281*s,.0,1.979),PI,1.302,2.773)
	a_glass_column(Vector3(s*6.551,.0,-.831),.898 if s>0. else -.898,2.821,1)
	if west:
		for j in 4:a_comms_rack(Vector3(-9.08-.75*j,.0,1.828),PI,2+j)
		a_projector(Vector2(-12.294,-2.724),Vector2(-9.258,-2.724),.0,"Review gate energy",1.86)
		a_field_case(Vector3(-15.74,.0,1.361),.057,"cargo",2)
		a_field_case(Vector3(-16.639,.0,1.425),.037,"a_column")
		a_holdall(Vector3(-15.191,.0,.887),-.31)
	else:
		a_cloakroom(Vector2(11.116,1.786),Vector2(7.418,1.786),2.474,false)
		table(Vector3(10.973,.0,-2.072),2.761,.831,.0,.849,"a_table")
		a_papers(Vector3(10.747,.851,-2.128),.119)
		bookstack(Vector3(11.784,.852,-2.141),4,.123)
		a_urne(Vector3(10.01,.853,-2.071),.399,3)
		site("archive",Vector3(11.688,1.021,-2.079),"Read an expedition log",.538,2.913,Z)
		a_field_case(Vector3(15.411,.0,1.544),.037,"a_column",3)
		crate(Vector3(16.443,.0,1.351),-.083,.581,"cargo",2)
	a_glass_column(Vector3(s*14.453,.0,1.964),PI,2.793,0)
	for x in [12.14,13.721]:
		a_strip(Vector2(x*s,2.194),Vector2(x*s,5.073),.009,.053,"a_trim")
		a_strip(Vector2(x*s,5.073),Vector2((x-.241)*s,5.367),.009,.048,"a_trim")
func a_rest_gallery(s:float):
	var west=s<0.
	if west:
		a_pilaster_screen(Vector3(-15.479,.0,7.464),PI/2.,4.128,3.174)
		coach(Vector3(-14.706,.0,7.503),PI*.5,"linen",3)
		coach(Vector3(-12.786,.0,9.688),2.71,"linen",2)
		table(Vector3(-13.342,.0,7.413),1.528,.751,PI*.5,.491,"a_cabinet")
		a_beaker(Vector3(-13.265,.492,7.869))
		bookstack(Vector3(-13.483,.493,7.167),2,1.409)
		foliage(Vector3(-14.342,.0,5.384),.391)
		a_gear_kit(Vector3(-8.331,.0,5.683),.262,true)
	else:
		foliage(Vector3(14.694,.0,5.276),.483)
		coach(Vector3(16.392,.0,7.589),-1.503,"linen",3)
		coach(Vector3(14.376,.0,9.536),-2.801,"a_leather",2)
		table(Vector3(14.939,.0,7.393),1.423,.762,1.623,.48,"a_keys")
		a_beaker(Vector3(14.986,.481,7.034))
		a_papers(Vector3(15.013,.482,7.698),.167)
		a_pilaster_screen(Vector3(17.153,.0,7.523),PI/2.,4.271,3.22)
		a_gear_kit(Vector3(8.481,.0,5.473),-.216,false)
	var x=14.531 if not west else -13.237
	var canopy=a_poly([11.924*s,4.769,17.496*s,4.769,17.496*s,10.061,11.924*s,10.061])
	a_plate(canopy,3.231,3.047,"a_plinth","a_column")
	for p in canopy:
		a_lantern(a_flat(p),3.187,.137)
	for j in 3:
		var p=Vector3(14.492*s,2.948,5.988+j*1.502)
		a_skytray(p,.0,3.584,.684,"a_amber")
	a_bounce(Vector3(x,2.463,7.537),"ffdaa8",1.713,4.654,.461)
	for x0 in [7.729,9.899]:
		var p=Vector3(x0*s,.0,10.896)
		if x0<8.:foliage(p,.392)
		else:a_lantern(p,3.132,.161)
func a_gear_kit(p:Vector3,angle:float,west:bool):
	push(p,angle)
	if west:
		a_travel_cart(Vector3(.127,.0,.427),.346,0)
		a_field_case(Vector3(.811,.0,-.553),.038,"cargo",2)
		a_field_case(Vector3(-.887,.0,-.459),.212,"steel",3)
		a_holdall(Vector3(-1.051,.0,.436),-.419)
	else:
		crate(Vector3(-.796,.0,-.147),.151,.782,"cargo")
		a_field_case(Vector3(-.813,.797,-.142),-.026,"a_column")
		crate(Vector3(.634,.0,-.286),.114,.708,"a_plinth",2)
		a_field_case(Vector3(-.237,.0,.574),-.218,"tangerine")
		a_holdall(Vector3(.661,.0,.427),.424)
	pop()
func a_underpass():
	a_stage("Ground floor • central gallery")
	var desk=Vector3(0.,.0,18.431)
	push(desk)
	table(O,2.761,.682,.0,.886,"a_keys")
	a_field_laptop(Vector3(.441,.891,.089),-.221,"Expand gate telemetry")
	a_papers(Vector3(-.457,.89,.062),.044,4)
	a_beaker(Vector3(.0,.89,-.01))
	a_urne(Vector3(-1.039,.89,.014),.414,2)
	pop()
	a_sign(Vector3(.0,2.364,18.279),.0,"Gate operations","Left or right  /  stairs beyond",2.846)
	for s in A_BANDS:
		var p=Vector3(s*1.234,2.36,18.375)
		for k in A_BANDS:
			stick(p-X*s*.05+Y*.065*k,p+X*s*.048,.024,.024,"a_soft",2)
		var q=Vector3(s*2.416,.0,19.212)
		foliage(q,.411)
	for d in [20.41,23.35,26.34,29.201]:
		var q=Vector3(.0,3.026,d)
		a_skytray(q,.0,3.442,1.029,"a_amber")
		a_bounce(q-Y*.493,"ffdfa8",1.452,5.143,.323)
	for s in A_BANDS:
		var d=21.917
		a_flying_header(Vector2(2.491*s,d),Vector2(5.214*s,d),3.199,2.629)
		var p=Vector3(s*5.316,.0,24.61)
		a_pilaster_screen(p,.5*PI,4.266,3.188)
		a_jade_coffer(p-X*.188*s,-.5*PI*s,1.341,2.984)
		for d0 in [22.971,25.983]:
			var q=Vector3(s*5.081,.0,d0)
			a_louver(q,3.098,-s*.5*PI,.174,8)
		foliage(Vector3(s*4.108,.0,27.987),.389)
		# Ramp guides echo the white stair script without occupying the main sightline.
		for j in 4:
			var z=21.018-j*.453
			var r=Vector2(s*3.593,z)
			for k in A_BANDS:a_strip(r+Vector2(k*.328,.209),r,.018,.048,"a_glint")
		a_bounce(Vector3(3.541*s,2.121,19.124),"88c8df",1.431,3.634,.234)
		for d0 in [18.993,21.176]:
			var q=Vector3(3.62*s,3.003,d0)
			a_skytray(q,.0,1.432,.614,"a_frost")
		if A_ROOT.y>1.:
			a_strip(Vector2(1.19*s,31.784),Vector2(1.19*s,29.344),.017,.036,"a_trim")
			a_strip(Vector2(1.19*s,24.652),Vector2(1.19*s,22.314),.017,.036,"a_trim")
		else:a_strip(Vector2(1.19*s,31.784),Vector2(1.19*s,22.314),.017,.036,"a_trim")
		a_strip(Vector2(1.19*s,22.314),Vector2(2.97*s,20.547),.016,.037,"a_trim")
		a_strip(Vector2(2.97*s,20.547),Vector2(2.97*s,17.942),.016,.037,"a_trim")
	var c=Vector3(0.,2.318,18.793)
	a_bounce(c,"f0ba8c",1.176,3.357,.371)
	a_flush()
func a_foyer():
	a_underpass()
	for s in A_BANDS:
		a_stage("Gate hall • "+("west" if s<0. else "east")+" gallery")
		a_antechamber(s)
		a_rest_gallery(s)
		a_gear_bay(s)
		a_flush()


# Consolidate detailed non-shadowed trim before the kit builds MultiMeshes.
# Keep railings, walls, door leaves and control surfaces in their own shadow passes.
func a_pack_trim():
	if batches.is_empty():return
	var compact={}
	for k in batches:
		var pieces=String(k).split(":")
		var kind=pieces[0]
		var mat=pieces[1]
		var mode=pieces[2]
		if mode in ["2","4"]:
			mode="4"
			if kind=="edge":kind="box"
			if kind in ["c6","c10","c12"]:kind="c8"
			if mat in ["a_amber","a_light","a_soft","a_jade","a_teal","a_frost","a_azul","a_const","a_orange","a_dark","a_clear","a_keys_lit"]:mode="0"
		var short_key=kind+":"+mat+":"+mode
		if not compact.has(short_key):
			compact[short_key]=batches[k]
		else:
			compact[short_key].append_array(batches[k])
	batches=compact
func a_probe(p:Vector3,size:Vector3,strength:float):
	var probe=ReflectionProbe.new()
	probe.position=p
	probe.size=size
	probe.box_projection=true
	probe.interior=true
	probe.intensity=strength
	probe.max_distance=size.length()
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.enable_shadows=false
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	if OS.has_feature("web"):
		if web_probe_rig==null:
			web_probe_rig=Node3D.new()
			web_probe_rig.name="Gate reflections"
			web_probe_rig.transform=stage.transform
			web_probe_rig.visible=false
			add_child(web_probe_rig)
		web_probe_rig.add_child(probe)
	else:
		stage.add_child(probe)
	a_reflections.append(probe)
	return probe
# Keep the three once-captured gate reflections independent from the
# 68 m light-well visibility band. Only expose them after the room is
# present so a distant camera cannot cache an empty room at startup.
var web_probe_rig:Node3D
func a_finish():
	a_stage("Navigation • light wells")
	if not headless:
		a_probe(Vector3(.0,4.333,7.191),Vector3(17.992,10.573,24.816),.862)
		a_probe(Vector3(-10.623,5.526,15.471),Vector3(17.364,4.739,15.267),.782)
		a_probe(Vector3(.0,1.731,20.014),Vector3(37.945,3.932,25.291),.589)
	for s in A_BANDS:
		for j in [1.,-1.]:
			var x=s*3.737
			var d=1.244*j+2.861
			if j<0.:continue
			a_bounce(Vector3(x,5.213,d),"ffd098",2.164,7.751,.392,true)
		a_bounce(Vector3(s*2.861,4.683,16.741),"ffb777",2.413,5.121,.361)
	a_flush()
func index_space():
	super.index_space()
	if not a_chamber_ready:return
	# The stage has irregular linked polygons at several heights. Do not let the
	# radial floor fallback reintroduce a second copy of them outside their walls.
	for cell in occupancy:
		var occupants:Array=occupancy[cell]
		for j in range(occupants.size()-1,-1,-1):
			if occupants[j].get("atrium",false):occupants.remove_at(j)
func shell_gate():
	a_catalog()
	a_register()
	a_structure()
	a_rear_glass()
	apse_balcony()
	a_hidden_details=true
	a_buttress_pair()
	a_gate_vault()
	a_promenade()
	a_gate_path()
	a_nave()
	a_main_stair()
	a_overlooks()
	a_hidden_details=false
	a_stair_core()
	a_glass_bridge()
	a_flush()
func navigate():
	a_hidden_details=true
	a_gate_ring()
	a_mezzanine()
	a_office()
	a_briefing()
	a_machines()
	a_foyer()
	a_hidden_details=false
	a_finish()

# The closed launch deck blocks the gate room and its fittings from the bay.
# Keep the return stairs visible and leave the exterior skin in all views.
var a_hidden_details=false
var a_detail_bands=[]
func a_bay_sealed()->bool:return false
func a_capture_detail_band():
	if not cull_bands.is_empty() and cull_bands[-1][0]==stage:
		a_detail_bands.append(cull_bands.pop_back())
func update_culling():
	super.update_culling()
	if web_probe_rig and not web_probe_rig.visible and cam.position.distance_squared_to(A_ROOT)<60.*60.:
		web_probe_rig.visible=true
	if a_detail_bands.is_empty():return
	var v=cam.position-A_ROOT
	var sealed=v.y>A_FLIGHT+.06 and a_bay_sealed() and Geometry2D.is_point_in_polygon(xx(v),a_outline)
	if sealed and v.x< -8.97 and v.z>14.26 and v.z<29.54 and v.y<A_FLIGHT+4.1:sealed=false
	for band in a_detail_bands:
		var visible0=not sealed and cam.position.distance_squared_to(band[1])<band[3]
		if band[0].visible!=visible0:band[0].visible=visible0
