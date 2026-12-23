extends "res://scripts/instruments.gd"
## Three-lobed power crystal table.
## Local frame: Y up, zero at floor, +Z toward the viewer. Lobes: 0 rear, 1 front-right, 2 front-left.
const PCRYSTAL_TOP=1.06                 # deck height
const PCRYSTAL_END=0.92                 # centre to lobe end face
const PCRYSTAL_HALF=0.36                # half width of a lobe
const PCRYSTAL_SOCKET=0.50              # centre to socket
const PCRYSTAL_TRAVEL=0.24              # module rise from seated to presented
const PCRYSTAL_LOBES=[PI,PI/3.,-PI/3.]
const PCRYSTAL_TINTS=["f2a312","e8820c","f6c62a","c4560a","9c2a08","e8820c","f2a312","6e2a06","3c6a22"]
const PCRYSTAL_CRYSTAL="""
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform float power=0.;
uniform float clock=0.;
varying vec3 local_at;
void vertex(){ local_at=VERTEX; }
void fragment(){
	vec3 tint=pow(COLOR.rgb,vec3(2.2));
	float cloud=.72+.28*sin(local_at.y*61.+local_at.x*97.)*sin(local_at.z*83.-local_at.y*29.);
	float heart=.55+.75*smoothstep(-.30,-.02,local_at.y);
	float pulse=1.+.07*sin(clock*3.7+local_at.y*20.);
	ALBEDO=tint*.156;
	ROUGHNESS=.11;
	METALLIC=.12;
	SPECULAR=.7;
	RIM=.085;
	EMISSION=tint*cloud*heart*pulse*(.345+1.32*power);
}
"""
## Lift of each module, 0 seated to 1 presented.
var pcrystal_lifts:Array=[1.,0.,0.]
var pcrystal_modules:Array=[]           # Node3D per socket, for the last table built
var pcrystal_crystal_mats:Array=[]
var pcrystal_socket_mats:Array=[]
var pcrystal_strip_mats:Array=[]
var pcrystal_lamp:OmniLight3D

func build_pcrystal_pedestal():
	pcrystal_materials()
	pcrystal_modules.clear()
	var outline=pcrystal_outline()
	shade(O,3.87,3.87)
	pcrystal_prism(pcrystal_scaled(outline,.90),0.,.11,"pcrystal_rib")
	pcrystal_prism(pcrystal_scaled(outline,.95),.11,.96,"pcrystal_body")
	pcrystal_prism(outline,.96,PCRYSTAL_TOP,"pcrystal_deck")
	pcrystal_ribs(outline)
	for k in 3:
		pcrystal_notch(TAU*k/3.)
		pcrystal_lobe(k)
	pcrystal_emblem()
	pcrystal_lamp=light(Y*(PCRYSTAL_TOP+.34),"ffa32c",.7,2.1)
	round_stop(O,.96,1.2)
	site("core",Y*(PCRYSTAL_TOP+.07),"Tune "+Naming.POWER+" coupler",.82,3.9)
	update_pcrystal_pedestal(0.,0.)

## Call each frame with the game's core_blend (0..1) and tick.
func update_pcrystal_pedestal(blend:float,time:float):
	if absf(pcrystal_lifts[0]-(1.-blend))>.00001:set_pcrystal_lift(0,1.-blend)
	for m in pcrystal_crystal_mats:
		m.set_shader_parameter("power",blend)
		m.set_shader_parameter("clock",time)
	for m in pcrystal_socket_mats:
		m.emission_energy_multiplier=1.1+2.6*blend+.18*sin(time*3.7)
	for m in pcrystal_strip_mats:
		m.emission_energy_multiplier=1.7+1.8*blend
	if is_instance_valid(pcrystal_lamp):
		pcrystal_lamp.light_energy=.7+1.6*blend+.08*sin(time*4.)

## Raise or lower one module (0..2). Safe to tween.
func set_pcrystal_lift(k:int,amount:float):
	pcrystal_lifts[k]=clampf(amount,0.,1.)
	if k<pcrystal_modules.size():
		pcrystal_modules[k].position.y=pcrystal_modules[k].get_meta("seat_y")+PCRYSTAL_TRAVEL*pcrystal_lifts[k]

func pcrystal_materials():
	if not mats.has("pcrystal_deck"):
		surface("pcrystal_deck","patina","66545c",1.3,1.57,.31,.46,.52,.18,.86)
		surface("pcrystal_relief","patina","867371",.9,1.82,.34,.4,.57,.2,.88)
		surface("pcrystal_body","patina","413940",1.6,2.3,.55,.52,.45,.35,.9)
		surface("pcrystal_rib","patina","342e39",1.1,2.4,.5,.46,.5,.3,.9)
		surface("pcrystal_ledge","patina","23353d",1.4,2.4,.5,.5,.4,.3,.93)
		plain("pcrystal_lead","120c08",.55,.4)
	if pcrystal_socket_mats.is_empty():
		pcrystal_socket_mats.append(glow("pcrystal_socket","ff9a14",1.1))
		pcrystal_strip_mats.append(glow("pcrystal_strip","c4e4ff",1.7))
		var code=Shader.new()
		code.code=PCRYSTAL_CRYSTAL
		var crystal=ShaderMaterial.new()
		crystal.shader=code
		mats["pcrystal_crystal"]=crystal
		pcrystal_crystal_mats.append(crystal)

## Point on a radial arm: angle from +Z, distance out, distance across.
func pcrystal_at(a:float,out:float,across:float,y:float)->Vector3:
	return face(a)*out+Vector3(cos(a),0.,-sin(a))*across+Y*y

func pcrystal_outline()->PackedVector2Array:
	var pts=PackedVector2Array()
	# increasing angle: rear is last so the polygon runs once around
	for a in [-PI/3.,PI/3.,PI]:
		for q in [Vector2(.36,-PCRYSTAL_HALF),Vector2(PCRYSTAL_END-.07,-PCRYSTAL_HALF),Vector2(PCRYSTAL_END,-PCRYSTAL_HALF+.07),Vector2(PCRYSTAL_END,PCRYSTAL_HALF-.07),Vector2(PCRYSTAL_END-.07,PCRYSTAL_HALF),Vector2(.36,PCRYSTAL_HALF)]:
			pts.append(xx(pcrystal_at(a,q.x,q.y,0.)))
	return pts

func pcrystal_scaled(pts:PackedVector2Array,s:float)->PackedVector2Array:
	var out=PackedVector2Array()
	for v in pts:out.append(v*s)
	return out

func pcrystal_prism(pts:PackedVector2Array,y0:float,y1:float,mat:String):
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris=Geometry2D.triangulate_polygon(pts)
	for i in range(0,tris.size(),3):
		for level in [y0,y1]:
			var f=[]
			for j in 3:f.append(Vector3(pts[tris[i+j]].x,level,pts[tris[i+j]].y))
			add_face(t,f,Y if level==y1 else -Y)
	for i in pts.size():
		var a=pts[i]
		var b=pts[(i+1)%pts.size()]
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if Geometry2D.is_point_in_polygon((a+b)*.5+n*.004,pts):n=-n
		add_face(t,[Vector3(a.x,y0,a.y),Vector3(b.x,y0,b.y),Vector3(b.x,y1,b.y),Vector3(a.x,y1,a.y)],Vector3(n.x,0.,n.y))
	unique(t.commit(),O,mats[mat],0.,true)

## Vertical fins on every lobe face; they stand proud of the deck.
func pcrystal_ribs(pts:PackedVector2Array):
	for i in pts.size():
		var a=pts[i]
		var b=pts[(i+1)%pts.size()]
		var run=a.distance_to(b)
		if i%6==5 or run<.12:continue     # notch walls and corner chamfers stay plain
		var dir=(b-a)/run
		var n=Vector2(dir.y,-dir.x)
		if Geometry2D.is_point_in_polygon((a+b)*.5+n*.004,pts):n=-n
		var count=int(run/.056)
		for j in count:
			var v=a+dir*(run*(j+.5)/count)-n*.006
			box(Vector3(v.x,.60,v.y),Vector3(.030,.945,.042),"pcrystal_rib",atan2(n.x,n.y))

## Recess between two lobes: low teal block, hexagon panel, lit V, glyph rows.
func pcrystal_notch(a:float):
	var block=PackedVector2Array()
	for q in [Vector2(.40,-.13),Vector2(.60,-.235),Vector2(.77,-.17),Vector2(.77,.17),Vector2(.60,.235),Vector2(.40,.13)]:
		block.append(xx(pcrystal_at(a,q.x,q.y,0.)))
	pcrystal_prism(block,0.,.83,"pcrystal_ledge")
	var hex=[Vector2(-.12,.48),Vector2(-.062,.62),Vector2(.062,.62),Vector2(.12,.48),Vector2(.062,.34),Vector2(-.062,.34)]
	for j in 6:
		var p=hex[j]
		var q=hex[(j+1)%6]
		stick(pcrystal_at(a,.774,p.x,p.y),pcrystal_at(a,.774,q.x,q.y),.011,.008,"pcrystal_rib",1,face(a))
	# lit sloped edge: back of the recess, then both sides running outward
	var path=[Vector2(.57,-.20),Vector2(.497,-.118),Vector2(.497,.118),Vector2(.57,.20)]
	for j in 3:
		var p:Vector2=path[j]
		var q:Vector2=path[j+1]
		var m=(p+q)*.5
		var from=pcrystal_at(a,p.x,p.y,.885).lerp(pcrystal_at(a,m.x,m.y,.885),.08)
		var to=pcrystal_at(a,q.x,q.y,.885).lerp(pcrystal_at(a,m.x,m.y,.885),.08)
		stick(from,to,.052,.016,"pcrystal_strip",0,(face(a)+Y).normalized())
	pcrystal_glyphs(a,.685,0.,.832,7,2,int(a*10.)+3)

## Blocky raised characters; an impression of lettering, not readable text.
func pcrystal_glyphs(a:float,out:float,across:float,y:float,cols:int,rows:int,seed_i:int):
	for r in rows:
		for c in cols:
			var x=across+(c-(cols-1)*.5)*.031
			var z=out+(r-(rows-1)*.5)*.038
			var bits=(seed_i+c*7+r*13)%8
			box(pcrystal_at(a,z,x,y+.004),Vector3(.022,.008,.006),"pcrystal_relief",a,2)
			box(pcrystal_at(a,z+.012,x-.008 if bits&1 else x+.008,y+.004),Vector3(.006,.008,.022),"pcrystal_relief",a,2)
			if bits&2:box(pcrystal_at(a,z-.012,x,y+.004),Vector3(.014,.008,.006),"pcrystal_relief",a,2)

## Raised bar across the deck between two (across,out) points of one lobe.
func pcrystal_bar(a:float,p:Vector2,q:Vector2,w:float):
	stick(pcrystal_at(a,p.y,p.x,PCRYSTAL_TOP+.009),pcrystal_at(a,q.y,q.x,PCRYSTAL_TOP+.009),w,.018,"pcrystal_relief",1,Y)

func pcrystal_lobe(k:int):
	var a:float=PCRYSTAL_LOBES[k]
	var s=-1. if k==2 else 1.
	var seat=pcrystal_at(a,PCRYSTAL_SOCKET,0.,PCRYSTAL_TOP)
	# socket: dark well, raised collar, amber ring
	disk(seat+Y*.002,.128,.004,"pcrystal_lead",24,0.,0)
	torus(seat+Y*.008,.130,.014,"pcrystal_rib",0.,1,32)
	torus(seat+Y*.008,.112,.004,"pcrystal_socket",0.,0,32)
	# angled bracket plate toward the lobe end
	for e in [[Vector2(-.23,.70),Vector2(-.15,.785),.052],[Vector2(-.15,.785),Vector2(.12,.785),.052],[Vector2(.12,.785),Vector2(.235,.67),.052],[Vector2(-.23,.70),Vector2(-.10,.70),.040],[Vector2(.235,.67),Vector2(.17,.605),.040],[Vector2(-.04,.785),Vector2(-.04,.70),.030],[Vector2(.04,.855),Vector2(.17,.855),.028]]:
		pcrystal_bar(a,Vector2(e[0].x*s,e[0].y),Vector2(e[1].x*s,e[1].y),e[2])
	# hexagon washer at one corner
	var hub=Vector2(-.262*s,.842)
	for j in 6:
		var u=TAU*j/6.
		var v=TAU*(j+1)/6.
		pcrystal_bar(a,hub+Vector2(sin(u),cos(u))*.040,hub+Vector2(sin(v),cos(v))*.040,.022)
	pcrystal_glyphs(a,.50,-.245*s,PCRYSTAL_TOP,4,3,k*5+1)
	# module: its own node so it can rise
	var node=Node3D.new()
	node.name="PCRYSTAL%d"%k
	node.set_meta("seat_y",(pose*(seat+Y*.022)).y)
	node.transform=pose*local_frame(seat+Y*.022,a)
	stage.add_child(node)
	pcrystal_modules.append(node)
	pcrystal_crystal(node,791+k*37)
	set_pcrystal_lift(k,pcrystal_lifts[k])

## Leaded amber crystal, origin at the centre of its top face, hanging downward.
func pcrystal_crystal(node:Node3D,seed_i:int):
	var r=RandomNumberGenerator.new()
	r.seed=seed_i
	var body=SurfaceTool.new()
	var lead=SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	lead.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=14
	# irregular shards: each column has its own breaks, so the facets step
	for i in n:
		var u=TAU*i/n
		var v=TAU*(i+1)/n
		var cuts=[-.300,-.102]
		cuts.insert(1,r.randf_range(-.255,-.150))
		if i%3==0:cuts.insert(2,r.randf_range(cuts[1]+.022,-.118))
		var skew=r.randf_range(-.018,.018)
		for c in cuts.size()-1:
			var lo:float=cuts[c]
			var hi:float=cuts[c+1]
			var rad=.087+r.randf_range(-.004,.006)
			var tilt_lo=skew if c>0 else 0.
			var tilt_hi=skew if c<cuts.size()-2 else 0.
			var q=[pcrystal_ring(u,rad,lo-tilt_lo),pcrystal_ring(v,rad,lo+tilt_lo),pcrystal_ring(v,rad,hi+tilt_hi),pcrystal_ring(u,rad,hi-tilt_hi)]
			var peak=pcrystal_ring((u+v)*.5,rad+.007,lerpf(lo,hi,r.randf_range(.3,.75)))
			var tint=Color(PCRYSTAL_TINTS[r.randi()%PCRYSTAL_TINTS.size()])
			for e in 4:
				pcrystal_facet(body,[q[e],q[(e+1)%4],peak],tint.darkened(r.randf()*.22))
				pcrystal_leading(lead,q[e],q[(e+1)%4],.0042)
		# flared shoulder and banded collar
		var low=[pcrystal_ring(u,.087,-.102),pcrystal_ring(v,.087,-.102),pcrystal_ring(v,.106,-.074),pcrystal_ring(u,.106,-.074)]
		pcrystal_facet(body,low,Color(PCRYSTAL_TINTS[(i*5)%7]).darkened(.25))
		var band=[low[3],low[2],pcrystal_ring(v,.106,0.),pcrystal_ring(u,.106,0.)]
		pcrystal_facet(body,band,Color(PCRYSTAL_TINTS[(i*3+seed_i)%4]))
		for pair in [[low[0],low[3]],[low[3],band[3]],[low[3],low[2]],[band[3],band[2]]]:
			pcrystal_leading(lead,pair[0],pair[1],.0048)
		# top: rosette of wedges inside a rim, the lit disc seen from above
		var mid_u=pcrystal_ring(u,.058,.004)
		var mid_v=pcrystal_ring(v,.058,.004)
		pcrystal_facet(body,[mid_u,mid_v,band[2],band[3]],Color("f6c62a" if i%2 else "e8820c"))
		pcrystal_facet(body,[Vector3(0,.007,0),mid_u,mid_v],Color("c4560a" if i%2 else "f2a312"))
		for pair in [[mid_u,mid_v],[mid_u,band[3]],[Vector3(0,.007,0),mid_u]]:
			pcrystal_leading(lead,pair[0],pair[1],.004,Y)
		pcrystal_facet(body,[Vector3(0,-.315,0),pcrystal_ring(u,.087,-.300),pcrystal_ring(v,.087,-.300)],Color("6e2a06"))
	for pair in [[body,"pcrystal_crystal"],[lead,"pcrystal_lead"]]:
		var m=MeshInstance3D.new()
		m.mesh=pair[0].commit()
		m.material_override=mats[pair[1]]
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end=60.
		node.add_child(m)

func pcrystal_ring(a:float,r:float,y:float)->Vector3:
	return Vector3(sin(a)*r,y,cos(a)*r)

func pcrystal_facet(t:SurfaceTool,pts:Array,tint:Color):
	var n:Vector3=(pts[1]-pts[0]).cross(pts[2]-pts[0]).normalized()
	var mid=Vector3.ZERO
	for p in pts:mid+=p
	mid/=pts.size()
	var outward=Vector3(mid.x,0.,mid.z)
	if mid.y>-.004:outward=Y
	elif mid.y<-.29:outward=-Y
	if n.dot(outward)<0.:n=-n
	t.set_color(tint)
	add_face(t,pts,n)

## Dark ribbon along a seam, lifted just off the crystal.
func pcrystal_leading(t:SurfaceTool,a:Vector3,b:Vector3,w:float,up=O):
	var m=(a+b)*.5
	var out:Vector3=up if up!=O else Vector3(m.x,0.,m.z).normalized()
	var side=(b-a).cross(out).normalized()*w*.5
	var lift=out*.0016
	add_face(t,[a-side+lift,a+side+lift,b+side+lift,b-side+lift],out)

## Centre emblem: three forked arms pointing into the notches.
func pcrystal_emblem():
	disk(Y*(PCRYSTAL_TOP+.010),.052,.020,"pcrystal_relief",6)
	for k in 3:
		var a=TAU*k/3.
		pcrystal_bar(a,Vector2(0,.03),Vector2(0,.34),.040)
		for s in [-1.,1.]:
			pcrystal_bar(a,Vector2(0,.25),Vector2(s*.095,.335),.028)
			pcrystal_bar(a,Vector2(0,.14),Vector2(s*.070,.14),.026)
			pcrystal_bar(a,Vector2(s*.070,.14),Vector2(s*.105,.19),.022)
