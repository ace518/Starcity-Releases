extends Node3D
## Expedition personnel. Metres, Y-up, faces -Z. The player controller owns this
## node's transform. Each uniform is built once, with one draw per joint.
const NAMES = ["Mara Voss", "Idris Cole", "Nadia Chen"]
const SIZES = [Vector3(0.925,1.004,0.978), Vector3(1.024,1.031,1.045), Vector3(0.89,0.986,0.94)]
const ACCENTS = [Color("364d70"),Color("963334"),Color("2a6a8e")]
const FABRICS = [Color("344153"),Color("393e49"),Color("343f4d")]
const EDGES = [Color("98aab9"),Color("d5aa8a"),Color("b0cccb")]
const THREAD = Color("616c72")
const BLACK = Color("151922")
const RUBBER = Color("22262b")
const BAND = Color("313a41")
const VEST = Color("262d33")
const PANEL = Color("414a50")
const SEAM = Color("1c2125")
const GUNMETAL = Color("5c686f")
const SILVER = Color("c2c5b9")
const BRASS = Color("ac8a59")
const LIGHT = Color("79e4ff")
const DIODE = Color("ffad50")
const FABRIC = 0
const HIDE = 1
const ALLOY = 2
const MATTE = 3
const VISOR = 4
const LAMP = 5
const SHELL = 6
const TWILL = 7
const WEB = 8
const THIGH = 0.436
const SHIN = 0.427
const HEEL = 0.106
const SHOULDER = 0.444
const ELBOW = 0.312

class Rig:
	var root: Node3D
	var trunk: Node3D
	var head: Node3D
	var pelvis: Node3D
	var thighs: Array[Node3D] = []
	var shins: Array[Node3D] = []
	var boots: Array[Node3D] = []
	var arms: Array[Node3D] = []
	var gloves: Array[Node3D] = []

# Scene instances share the immutable geometry and shader. Their joints and
# animation state remain independent.
static var _uniform: ShaderMaterial
static var _cache: Dictionary = {}
var _watch = 0.0
var _roster: Array[Rig] = [null, null, null]
var _rig: Rig
var _index = 0
var _accent: Color
var _edge: Color
var _cloth: Color
var _paint: ShaderMaterial
var _points: PackedVector3Array
var _normal: PackedVector3Array
var _uv: PackedVector2Array
var _kinds: PackedVector2Array
var _dyes: PackedColorArray
var _faces: PackedInt32Array
var _distance = -1.0
var _phase = 0.0
var _breath = 0.0
var _move = 0.0
var _pace = 0.0
var _bearing = Vector3.FORWARD
var _look = 0.0
var _turn = 0.0
var _reverse = false

func assemble(_game) -> void:
	if _rig != null:
		return
	_prepare_material()
	# Prepare the full roster behind the loading screen for instant swaps.
	for member in [1,2,0]:
		change(member)

func assemble_one(_game, index: int) -> void:
	_prepare_material()
	change(index)

func _prepare_material() -> void:
	if _uniform != null:
		_paint = _uniform
		return
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D linen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	float kind = UV2.x;
	vec3 dye = pow(max(COLOR.rgb, vec3(0.001)),vec3(2.13));
	float cloth = texture(linen, UV * 0.97).r;
	vec2 grain = texture(fibres, UV * 1.62).xy*2.0-1.0;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 du = dFdx(UV);
	vec2 dv = dFdy(UV);
	vec3 tx = cross(dy,NORMAL);
	vec3 ty = cross(NORMAL,dx);
	vec3 t = tx*du.x + ty*dv.x;
	vec3 b = tx*du.y + ty*dv.y;
	float safe_scale = inversesqrt(max(1e-18,max(dot(t,t),dot(b,b))));
	vec3 bumps = safe_scale*(t*grain.x+b*grain.y);
	float hide = texture(leather, UV * 2.2).g;
	float sheen = pow(1.0 - max(dot(VIEW, NORMAL),0.0), 3.0);
	ALBEDO = dye;
	ROUGHNESS = 0.7;
	SPECULAR = 0.30;
	if(kind < 0.5 || kind > 6.5){
		NORMAL = normalize(NORMAL+bumps*0.74);
		ALBEDO *= 0.54 + 1.45 * cloth;
		ALBEDO += vec3(0.022,0.026,0.031) * sheen;
		if(kind>6.5){
			// Double-stitched seams, with an antialiased broken top thread.
			float stitch_width = clamp(fwidth(UV.y),0.00015,0.004);
			float edge = abs(abs(UV2.y-0.5)-0.232);
			float piping = abs(abs(UV2.y-0.5)-0.162);
			float gap = min(edge,piping)*0.44;
			if(kind>7.5){
				gap = abs(abs(UV2.y)-0.77)*0.016;
			}
			float thread = 1.0-smoothstep(0.00044,0.00081+stitch_width,abs(gap-0.00195));
			float channel = 1.0-smoothstep(0.0005,0.0014+stitch_width,gap);
			float stitch = smoothstep(0.16,0.32,fract(UV.y*164.0));
			float lod = 1.0-smoothstep(0.0017,0.0074,fwidth(UV.y));
			ALBEDO *= 1.0-channel*0.45*lod;
			ALBEDO += vec3(0.022,0.026,0.031)*mix(0.56,stitch,lod)*thread*lod;
			if(kind>7.5){
				float welt = smoothstep(0.0,0.28,sin(UV.y*2800.0));
				ALBEDO *= 0.91 + 0.18*mix(0.5,welt,lod);
			}
		}
		ROUGHNESS = clamp(0.86 - cloth * 0.21,0.55,0.89);
	} else if(kind < 1.5){
		NORMAL = normalize(NORMAL+bumps*0.24);
		ALBEDO *= 0.8 + 2.0 * hide;
		ROUGHNESS = clamp(0.56 - 0.6*hide,0.34,0.6);
	} else if(kind < 2.5){
		METALLIC = 0.79;
		ROUGHNESS = clamp(0.25 + hide*0.57,0.23,0.39);
		SPECULAR = 0.48;
	} else if(kind < 3.5){
		ROUGHNESS = 0.81;
	} else if(kind < 4.5){
		METALLIC = 0.55;
		ROUGHNESS = 0.13;
		SPECULAR = 0.73;
		vec3 reflected = reflect(-VIEW,NORMAL);
		ALBEDO += vec3(0.09,0.23,0.29)*sheen;
		EMISSION = vec3(0.085,0.19,0.28) * smoothstep(0.03,0.4,reflected.y);
	} else if(kind < 5.5){
		EMISSION = dye * 1.72;
	} else {
		NORMAL = normalize(NORMAL+bumps*0.081);
		ROUGHNESS = 0.32+hide*0.48;
		METALLIC = 0.23;
	}
}
"""
	_paint = ShaderMaterial.new()
	_paint.shader = shader
	_paint.set_shader_parameter("linen",preload("res://assets/twill_color.jpg"))
	_paint.set_shader_parameter("leather",preload("res://assets/hide_color.jpg"))
	_paint.set_shader_parameter("fibres",preload("res://assets/twill_n.jpg"))
	_uniform = _paint

func change(index: int) -> void:
	_index = posmod(index,NAMES.size())
	if _rig != null:
		_rig.root.visible = false
	if _roster[_index] == null:
		_accent = ACCENTS[_index]
		_edge = EDGES[_index]
		_cloth = FABRICS[_index]
		_roster[_index] = _build()
	_rig = _roster[_index]
	_rig.root.visible = true
	_pose()

func _build() -> Rig:
	var rig = Rig.new()
	rig.root = Node3D.new()
	rig.root.name = NAMES[_index]
	rig.root.scale = SIZES[_index]
	add_child(rig.root)
	if _cache.has(_index):
		# Match the construction order below. A fresh node holds each pose.
		var parts: Array[Node3D] = []
		for shape in _cache[_index]:
			var joint = MeshInstance3D.new()
			joint.mesh = shape
			joint.name = shape.resource_name
			rig.root.add_child(joint)
			parts.append(joint)
		rig.trunk = parts[0]
		rig.head = parts[1]
		rig.pelvis = parts[2]
		for first in [3,8]:
			rig.thighs.append(parts[first])
			rig.shins.append(parts[first+1])
			rig.boots.append(parts[first+2])
			rig.arms.append(parts[first+3])
			rig.gloves.append(parts[first+4])
		return rig
	_clear()
	_jacket()
	rig.trunk = _joint(rig,"Jacket and load carrier")
	_helmet()
	rig.head = _joint(rig,"Helmet and comms")
	_belt()
	rig.pelvis = _joint(rig,"Utility belt")
	for s in [-1,1]:
		var side = "Left " if s == -1 else "Right "
		_pants(s)
		rig.thighs.append(_joint(rig,side+"cargo trousers"))
		_gaiter(s)
		rig.shins.append(_joint(rig,side+"knee guard"))
		_boot(s)
		rig.boots.append(_joint(rig,side+"boot"))
		_sleeve(s)
		rig.arms.append(_joint(rig,side+"sleeve"))
		_glove(s)
		rig.gloves.append(_joint(rig,side+"forearm and glove"))
	var shapes: Array[Mesh] = []
	for part in rig.root.get_children():
		shapes.append(part.mesh)
	_cache[_index] = shapes
	return rig

func _clear() -> void:
	_points = PackedVector3Array()
	_normal = PackedVector3Array()
	_dyes = PackedColorArray()
	_uv = PackedVector2Array()
	_kinds = PackedVector2Array()
	_faces = PackedInt32Array()

func _joint(rig: Rig, title: String) -> Node3D:
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normal
	data[Mesh.ARRAY_COLOR] = _dyes
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_TEX_UV2] = _kinds
	data[Mesh.ARRAY_INDEX] = _faces
	var surface = ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	surface.surface_set_material(0,_paint)
	surface.resource_name = title
	var joint = MeshInstance3D.new()
	joint.name = title
	joint.mesh = surface
	rig.root.add_child(joint)
	_clear()
	return joint

func _vertex(p: Vector3,n: Vector3,uv: Vector2,c: Color,m: int,panel_u: float=0.0) -> void:
	_points.append(p)
	_normal.append(n)
	_uv.append(uv)
	_dyes.append(c)
	_kinds.append(Vector2(m,panel_u))

func _quad(a: int,b: int,c: int,d: int) -> void:
	_faces.append(a)
	_faces.append(d)
	_faces.append(b)
	_faces.append(b)
	_faces.append(d)
	_faces.append(c)

func _pow_axis(v: float,degree: float) -> float:
	return signf(v)*pow(absf(v),degree)

## Cross-sections [height, half-width, half-depth, aft offset, lateral offset].
## Formed in local space so fabric weave follows each joint without sliding.
func _loft(rows: Array,c: Color,m: int=FABRIC,n: int=18,degree: float=0.93,origin: Vector3=Vector3.ZERO,rot: Basis=Basis.IDENTITY,fold: float=0.0) -> void:
	var grid = PackedVector3Array()
	var shades = PackedFloat32Array()
	if fold>0.0:
		var sections = []
		for i in rows.size()-1:
			var low = rows[i]
			var high = rows[i+1]
			sections.append(low)
			var cuts = clampi(ceili((high[0]-low[0])/0.016),1,5)
			for j in range(1,cuts):
				var part = float(j)/cuts
				sections.append([lerpf(low[0],high[0],part),lerpf(low[1],high[1],part),lerpf(low[2],high[2],part),lerpf(low[3] if low.size()>3 else 0.0,high[3] if high.size()>3 else 0.0,part)])
		sections.append(rows.back())
		rows = sections
	var count = rows.size()
	var perimeter = 0.0
	for k in count:
		var row = rows[k]
		var y: float = row[0]
		var center = Vector3(row[4] if row.size()>4 else 0.0,y,row[3] if row.size()>3 else 0.0)
		perimeter += PI*(row[1]+row[2])/count
		for j in n:
			var a = TAU*(float(j)/n-0.5)
			var u = _pow_axis(sin(a),degree)
			var v = _pow_axis(cos(a),degree)
			var w = 0.0
			var dark = 1.0
			if fold>0.0 and k>0 and k<count-1:
				var ang = sin(a*2.0+17.0*y)
				var valley = sin(112.0*y+ang*1.8+sin(a*3.0+y*4.0))
				var depth = (0.53+0.44*ang*ang)*(0.64+0.36*cos(19.0*y-1.4))
				w = fold*(0.5*sin(a*3.0+y*16.0)*sin(a*2.0-y*47.0)+valley*depth)
				dark = 1.0-0.135*depth*maxf(0.0,-valley)
			shades.append(dark)
			var p = center+Vector3(u*(row[1]+w),0.0,v*(row[2]+w))
			if k>0 and k<count-1:
				p.y += fold*1.09*sin(a*2.0-y*23.0)
			grid.append(origin+rot*p)
	var start = _points.size()
	for k in count:
		for j in (n+1):
			var col = j%n
			var p = grid[k*n+col]
			var du = grid[k*n+(col+1)%n]-grid[k*n+(col+n-1)%n]
			var dv = grid[mini(k+1,count-1)*n+col]-grid[maxi(k-1,0)*n+col]
			_vertex(p,du.cross(dv).normalized(),Vector2(perimeter*float(j)/n,rows[k][0]),c.darkened(1.0-shades[k*n+col]),m,float(j)/n)
			if j<n and k<count-1:
				var i = start+k*(n+1)+j
				_quad(i,i+1,i+n+2,i+n+1)
	for cap in [0,count-1]:
		var normal = rot.y*signf(cap-0.5)
		var first = _points.size()
		for j in n:
			var p = grid[cap*n+j]
			_vertex(p,normal,Vector2(p.x,p.z),c,m)
		for j in range(1,n-1):
			_faces.append(first)
			_faces.append(first+j+int(cap>0))
			_faces.append(first+j+int(cap==0))

func _oval(p: Vector3,r: Vector3,c: Color,m: int=FABRIC,b: Basis=Basis.IDENTITY,n: int=12) -> void:
	var rows = []
	for j in 9:
		var a = (float(j)/8-0.5)*3.04
		rows.append([r.y*sin(a),r.x*cos(a),r.z*cos(a)])
	_loft(rows,c,m,n,1.0,p,b)

## Flat faces for small hardware. Large soft pockets and pads use lofts.
func _box(p: Vector3,size: Vector3,c: Color,m: int=MATTE,b: Basis=Basis.IDENTITY) -> void:
	var axes = [b.x,b.y,b.z]
	for j in 3:
		var u: Vector3 = axes[(j+1)%3]*size[(j+1)%3]*0.5
		var v: Vector3 = axes[(j+2)%3]*size[(j+2)%3]*0.5
		for s in [-1,1]:
			var norm: Vector3 = axes[j]*s
			var h = p+norm*size[j]*0.5
			var i = _points.size()
			for k in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				_vertex(h+u*k.x*s+v*k.y,norm,Vector2(u.length()*k.x,v.length()*k.y),c,m,k.x)
			_quad(i,i+1,i+2,i+3)

func _rod(a: Vector3,b: Vector3,r: float,c: Color,m: int=MATTE,n: int=7) -> void:
	var y = (b-a).normalized()
	var z = (Vector3.BACK if absf(y.z)<0.9 else Vector3.RIGHT).slide(y).normalized()
	_loft([[0,r,r],[a.distance_to(b),r,r]],c,m,n,1,a,Basis(y.cross(z),y,z))


## Continuous cylindrical braid. A transported frame avoids kinks and broken
## segments at cable bends, even when the path passes through vertical.
func _cord(path: Array,r: float,c: Color,m: int=MATTE,segments: int=6) -> void:
	var start = _points.size()
	var length = 0.0
	var right = Vector3.RIGHT
	for i in path.size():
		var a: Vector3 = path[maxi(i-1,0)]
		var p: Vector3 = path[i]
		var q: Vector3 = path[mini(i+1,path.size()-1)]
		var tangent = (q-a).normalized()
		if absf(tangent.dot(right))>0.995:
			right = Vector3.UP if absf(tangent.y)<0.8 else Vector3.FORWARD
		right = right.slide(tangent).normalized()
		var facing = right.cross(tangent)
		length += p.distance_to(a)
		for j in segments+1:
			var u = float(j)/segments
			var n = right*sin(u*TAU)+facing*cos(u*TAU)
			_vertex(p+n*r,n,Vector2(TAU*r*u,length),c,m,u)
			if j<segments and i<path.size()-1:
				var idx = start+i*(segments+1)+j
				_quad(idx,idx+1,idx+segments+2,idx+segments+1)

func _snap_hook(p: Vector3,angle: float,metal: Color,size: float=1.0) -> void:
	var b = Basis(Vector3.BACK,angle)
	var path = []
	for uv in [Vector2(0.005,-0.023),Vector2(0.012,-0.024),Vector2(0.016,-0.017),Vector2(0.016,0.015),Vector2(0.011,0.026),Vector2(0.001,0.029),Vector2(-0.011,0.025),Vector2(-0.016,0.018),Vector2(-0.014,0.005),Vector2(-0.005,-0.019),Vector2(0.005,-0.023)]:
		path.append(p+b*Vector3(uv.x,uv.y,0)*size)
	_cord(path,0.0038*size,metal,ALLOY,8)
	_rod(path[7],path[9],0.0048*size,SILVER,ALLOY,8)
	_rod(path[8],path[8].lerp(path[9],0.51),0.006*size,BLACK,MATTE,8)

func _mission_equipment(rear: float) -> void:
	if _index==0:
		# Patrol radio. The antenna, breakaway cord and zipper clips are
		# rooted to the carrier so they follow its breathing and shoulder roll.
		_box(Vector3(-0.136,0.306,0.16),Vector3(0.05,0.127,0.063),BLACK,HIDE)
		for j in 2:
			_box(Vector3(-0.138,0.278+j*0.062,0.16),Vector3(0.054,0.019,0.069),PANEL,WEB)
		_box(Vector3(-0.138,0.327,0.194),Vector3(0.032,0.015,0.008),SEAM)
		_box(Vector3(-0.138,0.328,0.2),Vector3(0.022,0.005,0.004),LIGHT,LAMP)
		_cord([Vector3(-0.141,0.374,0.165),Vector3(-0.153,0.409,0.162),Vector3(-0.149,0.461,0.128),Vector3(-0.136,0.504,0.097),Vector3(-0.094,0.52,0.082),Vector3(-0.082,0.575,0.051)],0.0047,BLACK,HIDE)
		_box(Vector3(0.086,0.28,rear+0.022),Vector3(0.016,0.045,0.009),_cloth,WEB)
		_snap_hook(Vector3(0.093,0.237,rear+0.025),0.28,BRASS,1.18)
		_box(Vector3(-0.088,0.351,rear+0.017),Vector3(0.005,0.026,0.004),SILVER,ALLOY,Basis(Vector3.BACK,-0.213))
		for s in [-1,1]:
			var p = Vector3(s*0.052,0.264,rear+0.027)
			_rod(p,p+Vector3(0,0.031,0),0.003,SEAM,HIDE)
	elif _index==1:
		# Rope loops, aluminium snap links and regulator hoses on the
		# breaching team's dedicated harness.
		var cord = Color("ca7737")
		for i in 4:
			var path = []
			var b = Basis(Vector3.BACK,(i-1.5)*0.11)
			for j in 25:
				var a = TAU*j/24.0
				var offset = b*Vector3(0.044*sin(a),0.068*cos(a),0)
				path.append(Vector3(-0.035,0.247,rear+0.017+0.0082*i)+offset)
			_cord(path,0.0049,cord.darkened(i*0.047),FABRIC,7)
		_box(Vector3(-0.035,0.263,rear+0.036),Vector3(0.115,0.023,0.035),VEST,WEB,Basis(Vector3.BACK,-0.114))
		_box(Vector3(-0.036,0.263,rear+0.054),Vector3(0.023,0.017,0.008),GUNMETAL,ALLOY)
		_box(Vector3(-0.036,0.263,rear+0.06),Vector3(0.017,0.009,0.006),SEAM)
		_box(Vector3(0.048,0.305,rear+0.019),Vector3(0.019,0.027,0.029),VEST,WEB)
		_box(Vector3(0.067,0.254,rear+0.022),Vector3(0.016,0.025,0.031),SEAM,WEB)
		_snap_hook(Vector3(0.048,0.263,rear+0.028),-0.3,BRASS,1.33)
		_snap_hook(Vector3(0.071,0.222,rear+0.031),0.23,GUNMETAL,1.15)
		for s in [-1,1]:
			_cord([Vector3(s*0.137,0.406,0.187),Vector3(s*0.149,0.435,0.178),Vector3(s*0.151,0.457,0.15),Vector3(s*0.154,0.476,0.127),Vector3(s*0.132,0.499,0.085),Vector3(s*0.112,0.531,0.044),Vector3(s*0.112,0.531,0.014),Vector3(s*0.129,0.495,-0.073),Vector3(s*0.113,0.435,-0.12)],0.009,BAND,HIDE,9)
			_rod(Vector3(s*0.137,0.404,0.187),Vector3(s*0.145,0.426,0.181),0.012,SILVER,ALLOY,8)
	else:
		# Insulated sample flasks and a folded hood on the field science suit.
		for s in [-1,1]:
			var a = Vector3(s*0.127,0.196,0.178)
			_rod(a,a+Vector3.UP*0.151,0.024,BLACK,HIDE,12)
			_rod(a+Vector3.UP*0.03,a+Vector3.UP*0.119,0.026,Color("416b79"),SHELL,12)
			for y in [0.024,0.102,0.132]:
				_rod(a+Vector3.UP*y,a+Vector3.UP*(y+0.016),0.027,PANEL,ALLOY,12)
			_rod(a+Vector3.UP*0.149,a+Vector3.UP*0.166,0.017,SILVER,ALLOY)
			_rod(a+Vector3.UP*0.162,a+Vector3.UP*0.178,0.019,_accent,SHELL)
			_box(a+Vector3(0,0.07,0.026),Vector3(0.006,0.045,0.003),LIGHT if s==1 else DIODE,LAMP)
			for j in 4:
				_box(a+Vector3(0.007,0.053+j*0.009,0.026),Vector3(0.006,0.002,0.003),SILVER,SHELL)
		for j in 3:
			var path = []
			for k in 17:
				var a = (float(k)/16.0-0.5)*PI*1.35
				var z = cos(a)
				path.append(Vector3((0.122-0.01*j)*sin(a),0.516+0.018*j-0.044*z*z,0.003+(0.147-0.009*j)*z))
			_cord(path,0.022-0.002*j,_accent.darkened(0.17+0.064*j),FABRIC,12)

func _web(path: Array,width: float,depth: float,c: Color,m: int=FABRIC,across: Vector3=Vector3.RIGHT) -> void:
	for i in range(1,path.size()):
		var a: Vector3 = path[i-1]
		var b: Vector3 = path[i]
		var y = (b-a).normalized()
		var x = across.slide(y).normalized()
		_box((a+b)*0.5,Vector3(width,a.distance_to(b)+0.003,depth),c,WEB if m==FABRIC else m,Basis(x,y,x.cross(y)))

func _ruck(p: Vector3,w: float,h: float,d: float,c: Color,angle: float=0.0) -> void:
	var b = Basis(Vector3.UP,angle)
	_loft([[-h*0.5,w*0.4,d*0.38],[-h*0.43,w*0.49,d*0.48],[h*0.29,w*0.5,d*0.5],[h*0.48,w*0.44,d*0.44]],c,FABRIC,12,0.45,p,b)
	_loft([[h*0.07,w*0.44,d*0.49],[h*0.13,w*0.52,d*0.55],[h*0.44,w*0.51,d*0.53],[h*0.51,w*0.42,d*0.45]],c.lightened(0.045),FABRIC,12,0.43,p,b)
	_box(p+b*Vector3(0,h*0.06,d*0.536),Vector3(w*0.24,h*0.69,0.006),BAND,FABRIC,b)
	_box(p+b*Vector3(0,-h*0.038,d*0.575),Vector3(w*0.3,h*0.177,0.011),BLACK,MATTE,b)
	_box(p+b*Vector3(0,-h*0.019,d*0.608),Vector3(w*0.18,h*0.067,0.009),GUNMETAL,ALLOY,b)

func _emblem(p: Vector3,scale_factor: float,angle: float) -> void:
	var b = Basis(Vector3.UP,angle)
	var unit = scale_factor
	_rod(p,p+b.z*unit*0.07,unit*0.5,SEAM,FABRIC,12)
	var center = p+b.z*unit*0.096
	_rod(center-b.z*unit*0.03,center,unit*0.45,_accent,FABRIC,12)
	for j in 6:
		var ray = b.x*sin(j*PI/3.0)+b.y*cos(j*PI/3.0)
		var tip = center+ray*unit*0.37
		_rod(center+ray*unit*0.13,tip,unit*0.031,_edge,FABRIC,5)
		_rod(tip-ray*unit*0.086,tip+b.z.cross(ray)*unit*0.095,unit*0.024,SILVER,FABRIC,5)
	_rod(center,center+b.z*unit*0.021,unit*0.123,SILVER,ALLOY,6)

func _jacket() -> void:
	_loft([
		[0.025,0.147,0.098,0.007],[0.074,0.159,0.11,0.007],[0.117,0.15,0.098],
		[0.142,0.161,0.104],[0.17,0.15,0.097],[0.202,0.157,0.099],
		[0.255,0.161,0.113,-0.005],[0.345,0.186,0.125,-0.008],
		[0.412,0.187,0.108,-0.003],[0.449,0.209,0.093,0.007],
		[0.478,0.189,0.082,0.013],[0.496,0.165,0.074,0.012],
		[0.512,0.101,0.069,0.009],[0.529,0.064,0.059,0.003]],
		_cloth,FABRIC,26,0.87,Vector3.ZERO,Basis.IDENTITY,0.0041)
	# Raised soft-shell yoke and folded storm collar.
	_loft([[0.402,0.198,0.123],[0.443,0.241,0.116,0.006],[0.466,0.238,0.106,0.011],[0.492,0.204,0.094,0.011],[0.513,0.158,0.09,0.009],[0.534,0.107,0.084,0.006],[0.538,0.093,0.081,0.006]],_accent,FABRIC,24,0.86)
	_loft([[0.492,0.072,0.064,0.008],[0.523,0.086,0.081,0.006],[0.54,0.105,0.096,0.003],[0.563,0.101,0.096,0.003],[0.59,0.102,0.098,0.003]],_cloth,FABRIC,24)
	_loft([[0.577,0.102,0.098,0.003],[0.584,0.105,0.099,0.003],[0.591,0.102,0.098,0.003]],BAND,HIDE,24)
	_loft([[0.5,0.074,0.07],[0.593,0.064,0.068,-0.012],[0.632,0.068,0.076,-0.014]],BLACK,FABRIC,20)
	# Ballistic vest, elastic cummerbund and ribbed side straps.
	_loft([[0.145,0.154,0.105],[0.157,0.165,0.116],[0.204,0.167,0.113],[0.268,0.169,0.127,-0.005],[0.33,0.184,0.139,-0.009],[0.378,0.185,0.135,-0.007],[0.423,0.146,0.123,0.001],[0.445,0.124,0.116,0.005]],VEST,FABRIC,24,0.74)
	for j in 3:
		var y = 0.165+0.031*j
		_loft([[y,0.17,0.117+j*0.003],[y+0.004,0.174,0.12+j*0.003],[y+0.024,0.172,0.119+j*0.003]],BAND,FABRIC,20,0.71)
	for s in [-1,1]:
		var harness = [Vector3(s*0.12,0.25,0.113),Vector3(s*0.131,0.364,0.119),Vector3(s*0.118,0.445,0.117),Vector3(s*0.113,0.502,0.081),Vector3(s*0.116,0.526,0.024),Vector3(s*0.127,0.506,-0.052),Vector3(s*0.122,0.462,-0.097),Vector3(s*0.114,0.387,-0.128),Vector3(s*0.119,0.294,-0.138),Vector3(s*0.137,0.214,-0.091)]
		_web(harness,0.058,0.021,SEAM)
		var center = []
		for p in harness:
			var offset = Vector3(0,clampf((p.y-0.445)*0.12,0,0.012),clampf(p.z*0.12,-0.011,0.011))
			center.append(p+offset)
		_web(center,0.036,0.006,PANEL)
		_web(center,0.027,0.007,BAND)
		for j in 2:
			var z = [-0.151,0.141][j]
			_box(Vector3(s*0.119,0.378,z),Vector3(0.051,0.044,0.014),BLACK)
			for bar in [-1,1]:
				_box(Vector3(s*0.119,0.378+bar*0.015,z+signf(z)*0.007),Vector3(0.046,0.006,0.009),GUNMETAL,ALLOY)
			_box(Vector3(s*0.119,0.38,z+signf(z)*0.008),Vector3(0.022,0.031,0.006),BAND,FABRIC)
		_ruck(Vector3(s*0.126,0.226,-0.125),0.071,0.128,0.052,PANEL,PI-s*0.62)
		_ruck(Vector3(s*0.044,0.228,-0.154),0.073,0.137,0.052,BAND,PI-s*0.11)
		_web([Vector3(s*0.143,0.264,0.083),Vector3(s*0.17,0.284,0.02),Vector3(s*0.164,0.315,-0.067)],0.026,0.016,BAND,FABRIC,Vector3.UP)
	# Radio, cable, push-to-talk switch.
	_box(Vector3(-0.077,0.336,-0.158),Vector3(0.062,0.082,0.029),BLACK,SHELL,Basis(Vector3.BACK,-0.15))
	for j in 5:
		_box(Vector3(-0.077,0.314+j*0.008,-0.174),Vector3(0.037,0.003,0.005),GUNMETAL,MATTE)
	_box(Vector3(-0.072,0.359,-0.1735),Vector3(0.027,0.009,0.006),LIGHT,LAMP)
	_cord([Vector3(-0.069,0.38,-0.16),Vector3(-0.082,0.43,-0.154),Vector3(-0.131,0.46,-0.12),Vector3(-0.145,0.505,-0.079),Vector3(-0.134,0.535,-0.018),Vector3(-0.093,0.536,0.042),Vector3(-0.074,0.573,0.04)],0.005,BLACK)
	_box(Vector3(0.047,0.367,-0.145),Vector3(0.092,0.035,0.014),BLACK,FABRIC)
	_box(Vector3(0.047,0.367,-0.153),Vector3(0.083,0.024,0.004),_accent,FABRIC)
	_surname(Vector3(0.047,0.367,-0.156),0.015)
	_zipper()
	_pack()

func _surname(p: Vector3,h: float) -> void:
	# Condensed block lettering sewn to the front name tape. Open contours
	# are separate runs of thread, keeping the badge part of the torso mesh.
	var glyphs = {
		"V":[[Vector2(0,0),Vector2(0.32,1),Vector2(0.64,0)]],
		"O":[[Vector2(0.11,0),Vector2(0.53,0),Vector2(0.64,0.11),Vector2(0.64,0.89),Vector2(0.53,1),Vector2(0.11,1),Vector2(0,0.89),Vector2(0,0.11),Vector2(0.11,0)]],
		"S":[[Vector2(0.64,0),Vector2(0.1,0),Vector2(0,0.1),Vector2(0,0.39),Vector2(0.1,0.49),Vector2(0.53,0.49),Vector2(0.64,0.6),Vector2(0.64,0.9),Vector2(0.53,1),Vector2(0,1)]],
		"C":[[Vector2(0.64,0),Vector2(0.11,0),Vector2(0,0.11),Vector2(0,0.89),Vector2(0.11,1),Vector2(0.64,1)]],
		"L":[[Vector2(0,0),Vector2(0,1),Vector2(0.64,1)]],
		"E":[[Vector2(0.64,0),Vector2(0,0),Vector2(0,1),Vector2(0.64,1)],[Vector2(0,0.49),Vector2(0.57,0.49)]],
		"H":[[Vector2(0,0),Vector2(0,1)],[Vector2(0,0.49),Vector2(0.64,0.49)],[Vector2(0.64,0),Vector2(0.64,1)]],
		"N":[[Vector2(0,1),Vector2(0,0),Vector2(0.64,1),Vector2(0.64,0)]]}
	var text = NAMES[_index].get_slice(" ",1).to_upper()
	for j in text.length():
		var base = p+Vector3.LEFT*h*(j-1.5)*1.04
		for path in glyphs[text[j]]:
			for k in range(1,path.size()):
				var a: Vector2 = path[k-1]-Vector2(0.32,0.5)
				var b: Vector2 = path[k]-Vector2(0.32,0.5)
				var tip = base-Vector3(a.x,a.y,0)*h
				var tail = base-Vector3(b.x,b.y,0)*h
				var y = (tail-tip).normalized()
				_box((tail+tip)*0.5,Vector3(h*0.131,tip.distance_to(tail)+h*0.093,0.001),_edge,FABRIC,Basis(y.cross(Vector3.FORWARD),y,Vector3.FORWARD))

func _zipper() -> void:
	var zip = [Vector3(0,0.419,-0.123),Vector3(0,0.458,-0.113),Vector3(0,0.502,-0.09),Vector3(0,0.536,-0.083),Vector3(0,0.562,-0.094),Vector3(0,0.58,-0.095)]
	_web(zip,0.022,0.007,_cloth)
	_web(zip,0.01,0.008,SEAM,HIDE)
	for i in range(1,zip.size()):
		var p: Vector3 = zip[i-1]
		var q: Vector3 = zip[i]
		var steps = ceili(p.distance_to(q)/0.009)
		for j in steps:
			var pos = p.lerp(q,(j+0.5)/steps)
			_box(pos+Vector3(0,0,-0.004),Vector3(0.006,0.002,0.002),PANEL,ALLOY)
	_box(Vector3(0,0.535,-0.089),Vector3(0.013,0.021,0.007),GUNMETAL,ALLOY)
	_rod(Vector3(0,0.53,-0.089),Vector3(0.008,0.501,-0.102),0.004,SILVER,ALLOY)

## Raised embroidered unit code, rendered in mesh at any view distance.
func _id(p: Vector3,h: float,angle: float=0.0) -> void:
	var b = Basis(Vector3.UP,angle)
	var codes = ["706","218","342"]
	var strokes = ["012345","12","01643","01623","5612","05623","056432","012","0123456","012356"]
	var ends = [Vector2(0,0.48),Vector2(0.28,0.24),Vector2(0.28,-0.24),Vector2(0,-0.48),Vector2(-0.28,-0.24),Vector2(-0.28,0.24),Vector2(0,0)]
	for j in 3:
		for letter in strokes[int(codes[_index][j])]:
			var k = int(letter)
			var offset: Vector2 = ends[k]+Vector2((j-1)*0.937-(0.26 if codes[_index][j]=="1" else 0.0),0)
			var size = Vector3(0.66,0.115,0.065) if k in [0,3,6] else Vector3(0.127,0.49,0.065)
			_box(p+b*Vector3(offset.x,offset.y,0)*h,size*h,_edge,FABRIC,b)

func _pack() -> void:
	# Sculpted hydration / rescue pack on the dorsal carrier.
	var rear = [0.213,0.241,0.211][_index]
	_loft([[0.162,0.098,0.041,0.142],[0.181,0.131,0.053,0.146],[0.261,0.141,0.054,0.147],[0.393,0.137,0.054,0.152],[0.446,0.12,0.048,0.145],[0.468,0.089,0.036,0.139]],BLACK,FABRIC,20,0.5)
	_loft([[0.177,0.086,0.023,rear-0.047],[0.191,0.114,0.037,rear-0.045],[0.254,0.122,0.04,rear-0.043],[0.352,0.124,0.041,rear-0.042],[0.418,0.11,0.036,rear-0.039],[0.452,0.091,0.028,rear-0.044]],BAND,FABRIC,20,0.51)
	_loft([[0.329,0.11,0.035,rear-0.03],[0.349,0.121,0.036,rear-0.025],[0.416,0.111,0.036,rear-0.026],[0.439,0.093,0.029,rear-0.028]],_accent,FABRIC,20,0.43)
	_box(Vector3(0,0.387,rear+0.011),Vector3(0.122,0.048,0.007),SEAM,FABRIC)
	_id(Vector3(0,0.387,rear+0.015),0.027)
	_rod(Vector3(-0.051,0.455,0.184),Vector3(-0.04,0.485,0.178),0.009,BAND,FABRIC)
	_rod(Vector3(0.051,0.455,0.184),Vector3(0.04,0.485,0.178),0.009,BAND,FABRIC)
	_rod(Vector3(-0.042,0.484,0.178),Vector3(0.042,0.484,0.178),0.01,SEAM,HIDE)
	for s in [-1,1]:
		_cord([Vector3(s*0.09,0.185,rear-0.015),Vector3(s*0.113,0.22,rear-0.01),Vector3(s*0.113,0.307,rear-0.007),Vector3(s*0.109,0.362,rear+0.004),Vector3(s*0.099,0.421,rear+0.001),Vector3(s*0.067,0.44,rear-0.002)],0.0035,SEAM,HIDE)
		_web([Vector3(s*0.082,0.177,rear-0.012),Vector3(s*0.084,0.295,rear+0.004),Vector3(s*0.082,0.37,rear+0.013),Vector3(s*0.082,0.416,rear+0.011),Vector3(s*0.071,0.453,rear-0.009)],0.024,0.008,BLACK)
		_box(Vector3(s*0.083,0.311,rear+0.013),Vector3(0.034,0.045,0.013),GUNMETAL,ALLOY)
		_box(Vector3(s*0.083,0.31,rear+0.02),Vector3(0.024,0.034,0.008),BLACK)
		for k in 3:
			_box(Vector3(s*0.083,0.304+0.006*k,rear+0.024),Vector3(0.018,0.002,0.002),PANEL)
		_box(Vector3(s*0.084,0.406,rear+0.016),Vector3(0.021,0.009,0.004),_edge,SHELL)
	_mission_equipment(rear)
	# Each member carries different equipment.
	if _index == 0:
		_ruck(Vector3(0,0.252,rear+0.008),0.128,0.128,0.039,PANEL)
		_rod(Vector3(-0.143,0.298,0.162),Vector3(-0.143,0.41,0.162),0.021,BLACK)
		_rod(Vector3(-0.143,0.398,0.162),Vector3(-0.143,0.439,0.162),0.012,GUNMETAL,ALLOY)
		_rod(Vector3(-0.143,0.439,0.162),Vector3(-0.151,0.658,0.151),0.0036,BLACK)
		_rod(Vector3(-0.151,0.648,0.151),Vector3(-0.151,0.665,0.151),0.005,BAND)
	elif _index == 1:
		for s in [-1,1]:
			_rod(Vector3(s*0.137,0.21,0.187),Vector3(s*0.137,0.373,0.187),0.033,GUNMETAL,ALLOY,12)
			for y in [0.223,0.314,0.371]:
				_rod(Vector3(s*0.137,y,0.187),Vector3(s*0.137,y+0.021,0.187),0.036,BLACK,HIDE,12)
			_rod(Vector3(s*0.137,0.39,0.187),Vector3(s*0.137,0.416,0.187),0.018,BRASS,ALLOY)
		for j in 4:
			_box(Vector3(0,0.228+j*0.028,rear+0.002),Vector3(0.154,0.018,0.009),SEAM,FABRIC)
			for i in [-1,0,1]:
				_box(Vector3(i*0.043,0.228+j*0.028,rear+0.008),Vector3(0.036,0.018,0.006),PANEL,FABRIC)
	else:
		_box(Vector3(0,0.26,rear+0.004),Vector3(0.138,0.121,0.033),BLACK,SHELL)
		_box(Vector3(0,0.26,rear+0.023),Vector3(0.124,0.103,0.011),GUNMETAL,SHELL)
		_box(Vector3(0,0.265,rear+0.031),Vector3(0.102,0.084,0.006),BAND,HIDE)
		_emblem(Vector3(0,0.266,rear+0.033),0.067,0.0)
		for j in 4:
			_box(Vector3((j-1.5)*0.021,0.216,rear+0.031),Vector3(0.011,0.005,0.005),LIGHT if j<3 else DIODE,LAMP)

func _belt() -> void:
	_loft([[-0.086,0.114,0.078,0.014],[-0.058,0.147,0.105,0.015],[0.016,0.165,0.115,0.011],[0.073,0.162,0.107],[0.136,0.143,0.103]],_cloth,FABRIC,24,0.89,Vector3.ZERO,Basis.IDENTITY,0.003)
	_loft([[0.049,0.163,0.117,0.008],[0.054,0.174,0.121,0.01],[0.106,0.17,0.119,0.006],[0.11,0.162,0.112,0.006]],BLACK,HIDE,26,0.84)
	_loft([[0.068,0.176,0.126,0.009],[0.09,0.175,0.124,0.007]],BAND,FABRIC,26,0.84)
	_box(Vector3(0,0.079,-0.124),Vector3(0.083,0.057,0.015),GUNMETAL,ALLOY)
	_box(Vector3(0,0.079,-0.134),Vector3(0.059,0.036,0.012),BLACK)
	_box(Vector3(0.011,0.079,-0.142),Vector3(0.017,0.026,0.006),SILVER,ALLOY)
	for s in [-1,1]:
		_ruck(Vector3(s*0.063,0.072,0.134),0.104,0.113,0.046,VEST,s*0.25)
		_ruck(Vector3(s*0.146,0.063,0.092),0.074,0.122,0.053,BAND,s*0.93)
		_box(Vector3(s*0.088,0.079,-0.098),Vector3(0.027,0.074,0.017),BAND,HIDE,Basis(Vector3.UP,-s*0.49))
		_rod(Vector3(s*0.131,0.033,-0.078),Vector3(s*0.131,0.127,-0.078),0.019,BLACK,SHELL,10)
		_rod(Vector3(s*0.131,0.114,-0.078),Vector3(s*0.131,0.131,-0.078),0.02,BRASS,ALLOY,10)

func _helmet() -> void:
	# Head pivot below the jaw. The dark seal and wraparound visor follow
	# separate contours, leaving a continuous glint from either side.
	_loft([[0.012,0.047,0.049,0],[0.04,0.056,0.058,-0.002],[0.066,0.067,0.089,-0.025],[0.089,0.072,0.102,-0.023],[0.137,0.086,0.104,-0.015],[0.186,0.087,0.104,-0.019],[0.247,0.078,0.089,-0.008],[0.266,0.054,0.065]],BLACK,FABRIC,24)
	var cap = [Color("38485d"),Color("454952"),Color("90a8af")][_index]
	var trim = [GUNMETAL,Color("743334"),Color("476778")][_index]
	var height = [0.0,0.005,0.002][_index]
	_loft([[0.087,0.076,0.047,0.052],[0.099,0.092,0.058,0.055],[0.126,0.104,0.073,0.046],[0.17,0.109,0.093,0.029],[0.184,0.112,0.108,0.015],[0.191,0.109,0.102,0.014]],trim,SHELL,26,0.86)
	_loft([[0.069,0.072,0.054,0.05],[0.081,0.086,0.061,0.055],[0.097,0.096,0.065,0.053],[0.105,0.093,0.056,0.049]],BLACK,HIDE,24,0.82)
	_loft([[0.106,0.074,0.062,-0.079],[0.125,0.093,0.066,-0.077],[0.156,0.095,0.066,-0.073],[0.194,0.099,0.068,-0.067],[0.21,0.103,0.071,-0.069]],BLACK,HIDE,28,0.79)
	var visor_color = [Color("1d3e54"),Color("5f3f2d"),Color("1c4a53")][_index]
	_loft([[0.116,0.068,0.058,-0.077],[0.125,0.089,0.068,-0.08],[0.146,0.103,0.075,-0.079],[0.179,0.109,0.079,-0.075],[0.192,0.105,0.077,-0.07],[0.196,0.092,0.063,-0.064]],visor_color,VISOR,32,0.84)
	_loft([[0.169,0.105,0.104,-0.004],[0.184,0.108,0.106,-0.004],[0.193,0.121,0.145,-0.019],[0.208,0.119,0.145,-0.019],[0.214,0.116,0.123,-0.011]],BLACK,HIDE,32)
	var peak = 0.017 if _index == 1 else 0.0
	_loft([[0.2,0.12,0.14,-0.02],[0.207,0.124,0.146+peak*0.5,-0.024-peak*0.5],[0.221,0.115,0.134,-0.017],[0.241,0.108,0.12,-0.008],[0.263,0.099,0.11,-0.006],[0.282,0.08,0.089],[0.297,0.053,0.063],[0.303+height,0.024,0.035],[0.305+height,0.009,0.013]],cap,SHELL,32,0.96)
	# Jaw filter, contoured cheek plates and vent bars.
	_loft([[0.047,0.033,0.043,-0.077],[0.052,0.047,0.047,-0.078],[0.073,0.051,0.051,-0.088],[0.094,0.05,0.049,-0.097],[0.119,0.039,0.041,-0.108],[0.143,0.014,0.024,-0.121]],trim,SHELL,16,0.74)
	_loft([[0.061,0.026,0.017,-0.119],[0.073,0.032,0.021,-0.124],[0.101,0.033,0.021,-0.13],[0.119,0.021,0.016,-0.135]],BLACK,MATTE,14,0.72)
	for j in 4:
		_box(Vector3(0,0.073+j*0.011,-0.145-0.0026*j),Vector3(0.051-0.002*j,0.003,0.004),GUNMETAL,ALLOY)
	for s in [-1,1]:
		_web([Vector3(s*0.094,0.143,-0.018),Vector3(s*0.081,0.095,-0.057),Vector3(s*0.061,0.081,-0.088),Vector3(s*0.036,0.087,-0.117)],0.033,0.012,trim,SHELL,Vector3.UP)
		_cord([Vector3(s*0.035,0.093,-0.132),Vector3(s*0.067,0.102,-0.095),Vector3(s*0.085,0.109,-0.057),Vector3(s*0.101,0.121,-0.021)],0.004,GUNMETAL,ALLOY)
		_rod(Vector3(s*0.092,0.148,-0.007),Vector3(s*0.114,0.148,-0.007),0.057,BLACK,HIDE,16)
		_rod(Vector3(s*0.113,0.148,-0.007),Vector3(s*0.128,0.148,-0.007),0.046,cap,SHELL,12)
		_rod(Vector3(s*0.127,0.148,-0.007),Vector3(s*0.131,0.148,-0.007),0.035,trim,ALLOY,12)
		_rod(Vector3(s*0.13,0.148,-0.007),Vector3(s*0.133,0.148,-0.007),0.028,SEAM,MATTE,12)
		for j in [-1,0,1]:
			_box(Vector3(s*0.134,0.149+j*0.008,-0.007),Vector3(0.004,0.003,0.03-j*j*0.008),GUNMETAL,ALLOY)
		_rod(Vector3(s*0.12,0.174,0.012),Vector3(s*0.112,0.214,0.024),0.009,BAND,SHELL)
		_rod(Vector3(s*0.117,0.173,-0.026),Vector3(s*0.098,0.22,-0.07),0.007,BAND,SHELL)
		_rod(Vector3(s*0.125,0.184,0.001),Vector3(s*0.126,0.197,0.004),0.004,LIGHT,LAMP)
		# External crown ribs, reflective tape, four rear cooling vents.
		var rib = [Vector3(s*0.048,0.209,-0.152-peak*0.82),Vector3(s*0.047,0.237,-0.123),Vector3(s*0.046,0.271,-0.094),Vector3(s*0.043,0.294,-0.052),Vector3(s*0.041,0.302+height,0.0),Vector3(s*0.04,0.294,0.054),Vector3(s*0.043,0.268,0.093),Vector3(s*0.052,0.224,0.112),Vector3(s*0.055,0.195,0.11)]
		_web(rib,0.021,0.011,trim,SHELL)
		_web(rib.slice(5,8),0.009,0.013,_edge,SHELL)
		_cord([Vector3(s*0.112,0.167,0.033),Vector3(s*0.089,0.178,0.077),Vector3(s*0.044,0.175,0.113),Vector3(s*0.031,0.161,0.121)],0.005,BLACK)
		for j in 4:
			_box(Vector3(s*0.065,0.117+j*0.011,0.106),Vector3(0.036,0.006,0.011),BLACK,MATTE,Basis(Vector3.UP,s*0.52))
	_box(Vector3(0,0.144,0.117),Vector3(0.081,0.065,0.027),BLACK,SHELL)
	_box(Vector3(0,0.144,0.134),Vector3(0.068,0.05,0.013),PANEL,ALLOY)
	_box(Vector3(0,0.145,0.141),Vector3(0.056,0.02,0.004),SEAM)
	for j in 3:
		_box(Vector3((j-1)*0.016,0.145,0.144),Vector3(0.011,0.007,0.004),LIGHT if j<2 else DIODE,LAMP)
	_rod(Vector3(0,0.193,0.122),Vector3(0,0.241,0.114),0.007,_accent,SHELL)
	if _index == 0:
		# Side-mounted task light and helmet camera.
		_box(Vector3(0.107,0.218,-0.036),Vector3(0.032,0.031,0.074),BLACK,SHELL)
		_rod(Vector3(0.122,0.224,-0.076),Vector3(0.122,0.224,0.023),0.019,trim,ALLOY,10)
		_rod(Vector3(0.122,0.224,-0.084),Vector3(0.122,0.224,-0.07),0.022,BLACK,HIDE,10)
		_rod(Vector3(0.122,0.224,-0.086),Vector3(0.122,0.224,-0.084),0.015,SILVER,VISOR,10)
	elif _index == 1:
		# Rescue hard shell with ventilated axial ridge and warm identification bars.
		_web([Vector3(0,0.213,-0.17),Vector3(0,0.269,-0.115),Vector3(0,0.309,-0.052),Vector3(0,0.313,0.029),Vector3(0,0.284,0.093),Vector3(0,0.246,0.122),Vector3(0,0.187,0.129)],0.055,0.014,_accent,SHELL)
		for j in 4:
			_box(Vector3(0,0.202+0.011*j,0.135-j*0.0015),Vector3(0.038,0.005,0.006),BLACK)
	else:
		# Forward scanner and dual optical apertures.
		_box(Vector3(0,0.231,-0.146),Vector3(0.079,0.042,0.031),trim,SHELL)
		_box(Vector3(0,0.231,-0.164),Vector3(0.069,0.032,0.015),BLACK,SHELL)
		for s in [-1,1]:
			_rod(Vector3(s*0.017,0.231,-0.17),Vector3(s*0.017,0.231,-0.178),0.014,GUNMETAL,ALLOY,10)
			_rod(Vector3(s*0.017,0.231,-0.178),Vector3(s*0.017,0.231,-0.18),0.009,Color("208fd8"),VISOR,10)
		_web([Vector3(0,0.203,0.12),Vector3(0,0.252,0.111),Vector3(0,0.294,0.07),Vector3(0,0.307,0.017)],0.031,0.006,_accent,SHELL)

func _pants(s: int) -> void:
	var twill = _cloth.darkened(0.15)
	_loft([
		[-0.465,0.041,0.044],[-0.444,0.062,0.067],[-0.421,0.071,0.077],
		[-0.397,0.066,0.072,-0.004],[-0.369,0.074,0.077,-0.008],
		[-0.356,0.068,0.073,-0.006],[-0.326,0.074,0.078,-0.004],
		[-0.293,0.075,0.082,-0.003],[-0.237,0.082,0.09,-0.004],
		[-0.201,0.089,0.101,-0.002],[-0.171,0.091,0.098],
		[-0.148,0.095,0.099,0.007],[-0.134,0.087,0.094,0.003],
		[-0.112,0.096,0.1,0.003],[-0.082,0.098,0.108,0.008],
		[-0.021,0.094,0.109,0.011],[0.019,0.078,0.088,0.004],[0.045,0.046,0.05]],
		twill,TWILL,20,0.931,Vector3.ZERO,Basis.IDENTITY,0.0041)
	_loft([[-0.385,0.076,0.081,-0.006],[-0.375,0.081,0.085,-0.007],[-0.35,0.08,0.085,-0.007]],BLACK,HIDE,16)
	_ruck(Vector3(s*0.085,-0.234,0.01),0.126,0.162,0.044,twill.lightened(0.027),s*PI/2)
	for k in [-1,1]:
		_box(Vector3(s*0.111,-0.232,0.01+k*0.043),Vector3(0.004,0.094,0.005),VEST,FABRIC)
	# Reinforcement panel across the outer thigh, visible between pocket and knee.
	_web([Vector3(s*0.038,-0.346,-0.07),Vector3(s*0.069,-0.311,-0.042),Vector3(s*0.074,-0.293,0.021)],0.009,0.003,SEAM,FABRIC,Vector3.UP)

func _gaiter(s: int) -> void:
	var twill = _cloth.darkened(0.18)
	_loft([
		[-0.402,0.047,0.057,0.006],[-0.375,0.055,0.064,0.008],
		[-0.329,0.059,0.061,0.008],[-0.304,0.059,0.062,0.008],
		[-0.288,0.069,0.069,0.005],[-0.266,0.063,0.064,0.005],
		[-0.247,0.069,0.067,0.011],[-0.218,0.063,0.065,0.008],
		[-0.179,0.07,0.077,0.013],[-0.136,0.073,0.078,0.018],
		[-0.101,0.07,0.075,0.012],[-0.078,0.066,0.073,0.003],
		[-0.036,0.067,0.071],[-0.006,0.066,0.07],[0.022,0.06,0.06],[0.048,0.04,0.046],[0.054,0.03,0.031]],
		twill,TWILL,20,0.96,Vector3.ZERO,Basis.IDENTITY,0.0043)
	_loft([[-0.114,0.073,0.085,0.011],[-0.107,0.078,0.087,0.011],[-0.08,0.076,0.085,0.009]],BLACK,HIDE,16)
	_loft([[-0.102,0.036,0.018,-0.052],[-0.084,0.055,0.026,-0.058],[-0.039,0.066,0.032,-0.061],[0.019,0.068,0.03,-0.058],[0.052,0.055,0.024,-0.055],[0.066,0.039,0.018,-0.051]],SEAM,HIDE,14,0.72)
	_loft([[-0.083,0.032,0.016,-0.068],[-0.059,0.048,0.02,-0.073],[-0.019,0.055,0.025,-0.073],[0.02,0.057,0.022,-0.069],[0.041,0.039,0.016,-0.064]],PANEL,SHELL,14,0.72)
	for j in 3:
		_box(Vector3(0,-0.041+j*0.019,-0.096),Vector3(0.058+j*0.006,0.006,0.008),BAND,MATTE)
	_box(Vector3(s*0.068,-0.095,0.004),Vector3(0.015,0.03,0.038),GUNMETAL,ALLOY)
	# Flexible leather ankle bellows.
	_loft([[-0.444,0.054,0.059,0.005],[-0.404,0.06,0.071,0.008],[-0.38,0.064,0.069,0.009],[-0.348,0.068,0.073,0.007],[-0.321,0.066,0.072,0.008],[-0.307,0.063,0.069,0.007]],RUBBER,HIDE,16,0.88)
	for j in 3:
		var y = -0.39+j*0.031
		_loft([[y,0.065,0.072,0.008],[y+0.007,0.068,0.076,0.008],[y+0.019,0.066,0.073,0.008]],BLACK,HIDE,16)
	for j in 3:
		_rod(Vector3(-0.035,-0.388+0.028*j,-0.056),Vector3(0.036,-0.379+0.028*j,-0.058),0.003,PANEL,FABRIC)
		_rod(Vector3(0.035,-0.388+0.028*j,-0.056),Vector3(-0.036,-0.379+0.028*j,-0.058),0.003,PANEL,FABRIC)

func _boot(s: int) -> void:
	_loft([[-0.101,0.063,0.14,-0.067],[-0.094,0.068,0.149,-0.067],[-0.079,0.069,0.15,-0.066],[-0.069,0.065,0.144,-0.065]],BLACK,MATTE,20,0.67)
	_loft([[-0.08,0.065,0.144,-0.066],[-0.063,0.067,0.142,-0.066],[-0.043,0.064,0.137,-0.066],[-0.03,0.062,0.128,-0.06],[-0.022,0.062,0.112,-0.048],[0.005,0.062,0.085,-0.02],[0.032,0.06,0.072,-0.005],[0.064,0.06,0.07,0.003]],RUBBER,HIDE,18,0.73)
	_loft([[-0.076,0.066,0.056,-0.155],[-0.055,0.067,0.061,-0.154],[-0.031,0.059,0.056,-0.151],[-0.019,0.044,0.045,-0.143]],BLACK,HIDE,16,0.81)
	for j in 7:
		_box(Vector3(0,-0.102,0.054-j*0.039),Vector3(0.104 if j==0 or j==6 else 0.12,0.008,0.022),RUBBER)
	for t in [-1,1]:
		_cord([Vector3(t*0.061,-0.065,0.03),Vector3(t*0.064,-0.035,-0.028),Vector3(t*0.055,-0.018,-0.081),Vector3(t*0.034,-0.011,-0.13)],0.004,SEAM,HIDE)
	for j in 4:
		var p = Vector3(0,-0.01+j*0.013,-0.127+j*0.015)
		for d in [-1,1]:
			_rod(p+Vector3(-0.039,0,0),p+Vector3(0.039,0.007*d,0.008*d),0.0032,PANEL,FABRIC)
			_rod(p+Vector3(d*0.039,-0.004,0),p+Vector3(d*0.039,0.003,0),0.005,GUNMETAL,ALLOY)
	_box(Vector3(0,0.002,0.07),Vector3(0.04,0.07,0.012),BLACK,HIDE)
	_box(Vector3(0,0.014,0.077),Vector3(0.026,0.008,0.003),PANEL,HIDE)
	_box(Vector3(s*0.064,-0.056,0.007),Vector3(0.004,0.012,0.047),PANEL,HIDE)

func _sleeve(s: int) -> void:
	_loft([[-0.342,0.038,0.04],[-0.321,0.054,0.057],[-0.298,0.057,0.061],[-0.275,0.059,0.064],[-0.267,0.056,0.062],[-0.247,0.065,0.068],[-0.224,0.062,0.068],[-0.199,0.063,0.071],[-0.16,0.065,0.074],[-0.139,0.065,0.071],[-0.117,0.064,0.071],[-0.084,0.068,0.075],[-0.054,0.071,0.079],[-0.012,0.074,0.076],[0.027,0.064,0.07],[0.042,0.052,0.056],[0.054,0.032,0.033],[0.058,0.021,0.017]],_cloth,TWILL,20,0.96,Vector3.ZERO,Basis.IDENTITY,0.0041)
	_loft([[-0.136,0.071,0.077],[-0.103,0.076,0.08],[-0.077,0.079,0.086],[-0.046,0.084,0.092],[-0.01,0.086,0.092],[0.021,0.081,0.086],[0.043,0.065,0.07,0,-s*0.007],[0.056,0.055,0.05,0,-s*0.013],[0.062,0.032,0.032,0,-s*0.027]],_accent,FABRIC,20,0.96)
	_loft([[-0.124,0.073,0.079],[-0.115,0.076,0.082]],SEAM,HIDE,18)
	_loft([[-0.111,0.077,0.082],[-0.106,0.077,0.082]],_edge,FABRIC,18)
	var badge_offset = 0.082
	if _index==1:
		# Load-rated shoulder shell with a soft rolled edge above the sleeve.
		_loft([[-0.104,0.013,0.044,0,s*0.067],[-0.084,0.029,0.069,0,s*0.064],[-0.024,0.048,0.09,0,s*0.053],[0.024,0.066,0.085,0,s*0.026],[0.057,0.062,0.068,0,s*0.002],[0.072,0.042,0.057,0,-s*0.015]],BLACK,HIDE,18,0.863)
		_loft([[-0.094,0.012,0.043,0,s*0.074],[-0.068,0.027,0.076,0,s*0.071],[-0.022,0.038,0.093,0,s*0.066],[0.025,0.055,0.088,0,s*0.04],[0.057,0.06,0.074,0,s*0.01],[0.078,0.043,0.056,0,-s*0.012]],_accent.darkened(0.15),SHELL,18,0.858)
		badge_offset = 0.103
		for z in [-1,1]:
			_rod(Vector3(s*0.036,0.009,z*0.082),Vector3(s*0.036,0.009,z*0.092),0.006,GUNMETAL,ALLOY)
			_cord([Vector3(s*0.072,-0.066,z*0.076),Vector3(s*0.061,-0.021,z*0.094),Vector3(s*0.039,0.021,z*0.089),Vector3(s*0.012,0.058,z*0.074),Vector3(-s*0.016,0.076,z*0.052)],0.0034,SEAM,HIDE)
		_loft([[-0.203,0.066,0.077],[-0.2,0.07,0.081],[-0.181,0.071,0.08]],BAND,WEB,18)
	else:
		# Fabric epaulettes and matte fastener under the equipment straps.
		var fold = [Vector3(-s*0.08,0.052,0),Vector3(-s*0.015,0.066,0),Vector3(s*0.033,0.055,0),Vector3(s*0.068,0.033,0)]
		_web(fold,0.048,0.008,_cloth,FABRIC,Vector3.BACK)
		_rod(Vector3(s*0.035,0.049,0),Vector3(s*0.039,0.061,0),0.009,SEAM,SHELL,10)
		if _index==2:
			for k in 2:
				var y = -0.15-0.013*k
				_loft([[y,0.068,0.075],[y+0.006,0.069,0.076]],_edge.darkened(0.27),FABRIC,18)
	_oval(Vector3(s*(badge_offset-0.016),-0.049,0),Vector3(0.024,0.055,0.056),BAND,FABRIC)
	_emblem(Vector3(s*(badge_offset+0.003),-0.046,0),0.089,s*PI/2)
	if s == -1:
		_ruck(Vector3(s*0.063,-0.191,0),0.081,0.11,0.025,VEST,-PI/2)
	else:
		_box(Vector3(s*0.066,-0.17,0),Vector3(0.011,0.038,0.073),VEST,FABRIC)
		for j in 3:
			_box(Vector3(s*0.073,-0.163-j*0.008,0),Vector3(0.003,0.004,0.053-0.008*j),_edge,FABRIC)

func _glove(s: int) -> void:
	_loft([[-0.261,0.037,0.041],[-0.244,0.041,0.046],[-0.215,0.042,0.049],[-0.198,0.046,0.052],[-0.174,0.045,0.052],[-0.152,0.052,0.054],[-0.134,0.05,0.053],[-0.099,0.057,0.061],[-0.061,0.058,0.063],[-0.03,0.056,0.058],[-0.005,0.052,0.056],[0.022,0.046,0.05],[0.037,0.032,0.039]],_cloth,TWILL,20,0.91,Vector3.ZERO,Basis.IDENTITY,0.0041)
	# Three overlapping plates flex at the elbow.
	_loft([[-0.107,0.022,0.013,0.044],[-0.085,0.04,0.023,0.047],[-0.046,0.051,0.028,0.047],[0.004,0.052,0.03,0.042],[0.03,0.04,0.022,0.039],[0.035,0.029,0.018,0.036]],VEST,HIDE,16,0.79)
	_loft([[-0.086,0.026,0.011,0.062],[-0.06,0.044,0.017,0.064],[-0.014,0.045,0.019,0.063],[0.015,0.035,0.015,0.055],[0.023,0.022,0.011,0.055]],PANEL,SHELL,16,0.72)
	for k in range(3):
		_rod(Vector3(-0.026,-0.053+k*0.014,0.08),Vector3(0.026,-0.053+k*0.014,0.08),0.003,BAND,MATTE)
	for k in [-1,1]:
		_rod(Vector3(k*0.034,-0.004,0.068),Vector3(k*0.034,-0.004,0.076),0.004,GUNMETAL,ALLOY)
	if _index==1:
		_loft([[-0.219,0.048,0.056],[-0.207,0.055,0.06],[-0.156,0.057,0.063],[-0.09,0.064,0.068],[-0.081,0.06,0.065]],VEST,HIDE,16,0.91)
		_loft([[-0.178,0.056,0.061],[-0.17,0.06,0.066],[-0.155,0.061,0.067]],_accent,FABRIC,16)
		_loft([[-0.135,0.06,0.066],[-0.131,0.062,0.07],[-0.124,0.062,0.07]],_edge,FABRIC,16)
	_loft([[-0.244,0.046,0.054],[-0.232,0.049,0.055],[-0.205,0.052,0.058],[-0.19,0.052,0.058]],SEAM,HIDE,16)
	_loft([[-0.215,0.053,0.059],[-0.203,0.054,0.06]],BAND,FABRIC,16)
	if s == -1:
		_box(Vector3(-0.044,-0.191,0),Vector3(0.024,0.09,0.068),BLACK,SHELL)
		_box(Vector3(-0.058,-0.191,0),Vector3(0.007,0.077,0.054),GUNMETAL,ALLOY)
		_box(Vector3(-0.062,-0.191,0),Vector3(0.003,0.066,0.046),Color("162638"),VISOR)
		for j in 4:
			_box(Vector3(-0.064,-0.208+j*0.012,0),Vector3(0.003,0.005,0.036-0.005*j),LIGHT if j<3 else DIODE,LAMP)
	# Padded palm and individual curled fingers. Thumb faces forward.
	_loft([[-0.351,0.023,0.038,-0.005],[-0.334,0.029,0.049,-0.004],[-0.297,0.029,0.048,-0.005],[-0.271,0.033,0.041,-0.003],[-0.243,0.034,0.039],[-0.229,0.033,0.038]],RUBBER,HIDE,14,0.82)
	_oval(Vector3(s*0.022,-0.307,0),Vector3(0.011,0.032,0.04),BAND,HIDE)
	for j in 4:
		var p = Vector3(s*0.009,-0.333+maxf(j-1,0)*0.004,-0.037+j*0.023)
		var tip = p+Vector3(s*0.001,-0.037+(0.004 if j==3 else 0.0),-0.003)
		var bent = tip+Vector3(-s*0.023,-0.024,-0.002)
		_rod(p,tip,0.012,BLACK,HIDE)
		_oval(p+Vector3(s*0.011,0.001,0),Vector3(0.013,0.015,0.011),VEST,SHELL,Basis.IDENTITY,8)
		_rod(tip,bent,0.011,RUBBER,HIDE)
		_rod(bent,bent+Vector3(-s*0.015,0.007,0),0.009,BLACK,HIDE)
	_rod(Vector3(-s*0.012,-0.281,-0.028),Vector3(-s*0.026,-0.312,-0.055),0.017,RUBBER,HIDE)
	_rod(Vector3(-s*0.026,-0.312,-0.055),Vector3(-s*0.036,-0.348,-0.046),0.014,BLACK,HIDE)

## Walked is the controller's cumulative horizontal distance. Use distance, not
## key state, to advance the stride and avoid running in place against a wall.
func animate(dt: float,walked: float,speed: float,local_motion: Vector2,head_pitch: float) -> void:
	if _rig == null:
		return
	var delta = clampf(dt,0.0,0.2)
	var travel = 0.0 if _distance < 0.0 else maxf(0.0,walked-_distance)
	_distance = walked
	var moving = travel>0.00001 and speed>0.02
	var step_speed = minf(10.42,maxf(0.0,speed))
	var blend = 1.0-exp(-delta*14.0)
	_move = lerpf(_move,1.0 if moving else 0.0,blend)
	if moving:
		var dir = Vector3(local_motion.x,0,local_motion.y)
		if dir.length_squared()>0.001:
			dir = dir.normalized()
			if _pace<0.01:
				_bearing = dir
			else:
				# Keep the magnitude while reversing so the legs pass through
				# neutral instead of swapping sides in one frame.
				_bearing = _bearing.lerp(dir,blend)
		if _bearing.z>0.31:
			_reverse = true
		elif _bearing.z<0.08:
			_reverse = false
		if _bearing.length_squared()>0.032:
			var target = atan2(_bearing.x,_bearing.z) if _reverse else atan2(-_bearing.x,-_bearing.z)
			_turn = move_toward(_turn,clampf(target,-1.37,1.37),delta*8.55)
		_pace = step_speed if _pace<0.01 else lerpf(_pace,step_speed,blend)
		# Fast traversal multiplies world distance. Cap cadence at a sprint.
		var metres = minf(travel,10.42*delta)
		_phase = fposmod(_phase+metres/(_stride()*_rig.root.scale.y),1.0)
	elif _move<0.04:
		_pace = 0.0
		_phase = 0.0
		_turn = 0.0
		_reverse = false
	_look = lerpf(_look,clampf(head_pitch,-1.07,1.07),blend)
	_breath = fposmod(_breath+delta*(1.7+_move*1.85),TAU)
	_pose()

func _stride() -> float:
	return 1.37+1.17*smoothstep(1.5,3.72,_pace)+2.46*smoothstep(3.72,10.42,_pace)

func _leg_basis(top: Vector3,bottom: Vector3,lateral: Vector3) -> Basis:
	var y = (top-bottom).normalized()
	var x = lateral.slide(y).normalized()
	return Basis(x,y,x.cross(y))

func _pose(weight_shift: float=0.0,work_lean: float=0.0,work_twist: float=0.0) -> void:
	var stride = _stride()
	var jog = smoothstep(1.5,3.72,_pace)
	var sprint = smoothstep(3.72,10.42,_pace)
	var cadence = (0.74+0.11*jog+0.086*sprint)/stride
	var heading = _turn*_move
	var turn = Basis(Vector3.UP,heading)
	var direction = turn.transposed()*_bearing
	var ratio = Vector3.ONE*_rig.root.scale.y/_rig.root.scale
	var idle = 1.0-_move
	var breath = sin(_breath+_index*1.94)
	var bounce = sin(TAU*(_phase-cadence*0.5))
	var reach = cos(TAU*(_phase-cadence*0.5))
	var sway = turn.x*(weight_shift+(-0.024+0.012*jog)*_move*reach+idle*([0.011,-0.008,0.012][_index]+0.002*breath))
	var height = lerpf(0.956,0.924-0.039*jog-0.059*sprint+(0.017+0.041*jog+0.035*sprint)*bounce*bounce,_move)
	var pelvis_rotation = turn*Basis(Vector3.UP,-0.105*bounce*_move*direction.z+idle*[0.044,-0.024,0.064][_index])*Basis(Vector3.BACK,0.017*reach*_move)
	var ankles: Array[Vector3] = []
	var hips: Array[Vector3] = []
	# Flat stance occupies a constant fraction of the cycle. Each planted foot
	# travels one metre back in local space for every metre the player advances.
	for i in 2:
		var s = i*2-1
		var t = fposmod(_phase+i*0.5,1.0)
		var advance = (cadence*0.5-t)*stride
		var lift = 0.0
		var tilt = 0.0
		if t>cadence:
			var u = (t-cadence)/(1.0-cadence)
			var arc = sin(PI*u)
			advance = (smoothstep(0,1,u)-0.5)*stride*cadence
			# Match the ground velocity at toe-off and heel strike. The heel
			# tucks behind the leg during recovery, especially at a sprint.
			advance -= stride*(1.0-cadence)*u*(1-u)*(1-2*u)*exp(-4.9*u*(1-u)*stride)
			advance -= arc*arc*(0.051+0.068*jog+0.091*sprint)
			lift = pow(arc,1.31)*(0.081+0.122*jog+0.181*sprint)*(1.0+0.47*cos(PI*u))
			tilt = lerpf(-0.16,0.07,smoothstep(0.0,0.78,u))
			tilt += arc*(-0.198-0.245*jog-0.22*sprint-0.432*cos(PI*u))
		else:
			tilt = 0.07*(1.0-smoothstep(0,0.21,t/cadence))-0.16*smoothstep(0.82,1.0,t/cadence)
		# Fold the toe on the return stroke. A little clearance at the outer
		# edge protects against ground penetration during side-stepping.
		var pitch = -direction.z*tilt*_move
		var yaw = heading+s*(-0.098+0.063*_move)
		var contact = -0.191 if pitch<0.0 else 0.065
		var sole = HEEL*cos(pitch)+contact*sin(pitch)
		sole = maxf(sole,0.101*cos(pitch)+maxf(-0.207*sin(pitch),0.073*sin(pitch)))
		sole = maxf(sole,0.094*cos(pitch)+maxf(-0.216*sin(pitch),0.082*sin(pitch)))
		var pivot = HEEL*sin(pitch)+contact*(1.0-cos(pitch))
		var offset = turn.transposed()*(_bearing*advance*ratio)
		offset.x = clampf(offset.x,-0.126,0.126)
		var base = Vector3(s*lerpf([0.108,0.135,0.115][_index],0.095,_move),sole+lift*_move,s*[0.054,-0.028,0.072][_index]*idle)
		var boot = turn*(base+offset*_move)+Basis(Vector3.UP,yaw).z*pivot
		ankles.append(boot)
		var hip = sway+pelvis_rotation*Vector3(s*0.092,0,0)
		hips.append(hip)
		var span = Vector2(boot.x-hip.x,boot.z-hip.z).length_squared()
		height = minf(height,boot.y-hip.y+sqrt(maxf(0.0,pow(THIGH+SHIN-0.001,2)-span)))
		_rig.boots[i].transform = Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch),boot)
	var waist = sway+Vector3.UP*height
	_rig.pelvis.transform = Transform3D(pelvis_rotation,waist)
	for i in 2:
		var s = i*2-1
		var hip = hips[i]+Vector3.UP*height
		var foot = ankles[i]
		var axis = (foot-hip).normalized()
		var length = hip.distance_to(foot)
		var centre = (THIGH*THIGH-SHIN*SHIN+length*length)/(2*length)
		var knee_dir = (turn*Vector3(s*0.112+direction.x*0.21*_move,0,-1)).slide(axis).normalized()
		var knee = hip+axis*centre+knee_dir*sqrt(maxf(0.0,THIGH*THIGH-centre*centre))
		_rig.thighs[i].transform = Transform3D(_leg_basis(hip,knee,turn.x),hip)
		_rig.shins[i].transform = Transform3D(_leg_basis(knee,foot,turn.x),knee)
	var lean = _move*(0.059+0.084*jog+0.115*sprint)
	var twist = bounce*(0.1+0.051*jog+0.047*sprint)*_move
	var trunk = Basis(Vector3.BACK,-lean*_bearing.x)
	trunk *= Basis(Vector3.RIGHT,work_lean+lean*_bearing.z-0.013+breath*0.005+_look*0.078)
	trunk *= Basis(Vector3.UP,work_twist+heading*0.51-twist*direction.z+0.005*cos(_breath)-idle*[0.032,-0.025,0.041][_index])
	trunk *= Basis(Vector3.BACK,-0.033*reach*_move+0.003*breath)
	var spine = waist+Vector3.UP*(breath*0.003)
	_rig.trunk.transform = Transform3D(trunk,spine)
	var neck = spine+trunk*Vector3(0,0.514,-0.015)
	var gaze = Basis(Vector3.UP,twist*0.17-_bearing.x*0.11*_move+idle*0.038*sin(_breath+_index*1.46))
	gaze *= Basis(Vector3.RIGHT,_look*0.53-0.028-0.024*bounce*_move+0.006*breath)
	_rig.head.transform = Transform3D(gaze,neck)
	for i in 2:
		var s = i*2-1
		var shoulder = spine+trunk*Vector3(s*[0.207,0.221,0.203][_index],SHOULDER+0.004*breath+idle*s*0.004*cos(_index*2.2),0)
		var counter = s*bounce*_move*direction.z
		var bend = 0.225+_move*(0.136+jog*0.615+sprint*0.418)+counter*0.122+idle*s*[0.043,-0.026,0.032][_index]
		var swing = -0.092-0.325*(bend-0.215)+counter*(0.39+0.182*jog+0.288*sprint)+_move*(0.213*jog+0.321*sprint)+idle*s*0.037*cos(_index*1.87)
		var arm = trunk*Basis(Vector3.BACK,s*(0.142+0.052*_move))*Basis(Vector3.RIGHT,swing)
		var elbow = shoulder+arm*Vector3.DOWN*ELBOW
		var fore = arm*Basis(Vector3.RIGHT,bend)*Basis(Vector3.BACK,-s*(0.106+0.118*jog*_move+0.137*maxf(0.0,counter)))
		# A low passing hand swings outside the thigh and belt. Preserve the
		# elbow angle by steering the whole upper limb at the shoulder.
		var lateral = turn.x*s
		for pass_number in 3:
			var palm = elbow-fore.y*0.337
			var rel = palm-waist
			var height_limit = smoothstep(0.104,0.30,rel.y)
			var advance_limit = smoothstep(0.19,0.61,absf(turn.z.dot(rel)))
			var free = 0.058*advance_limit+0.096*height_limit
			var need = 0.279+_move*(0.011+(0.008+0.011*jog+0.017*sprint)*absf(_bearing.x))-free-rel.dot(lateral)
			if need<0.0002:
				break
			var axis = (palm-shoulder).cross(lateral)
			if axis.length_squared()<0.000001:
				break
			var correction = Basis(axis.normalized(),minf(0.31,need/maxf(0.25,axis.length())))
			arm = correction*arm
			fore = correction*fore
			elbow = shoulder-arm.y*ELBOW
		_rig.arms[i].transform = Transform3D(arm,shoulder)
		_rig.gloves[i].transform = Transform3D(fore,elbow)

## Standalone ambient crew. Phase is a stable per-person offset in radians.
## The host still owns position, facing, visibility and distance culling.
func attend(dt: float, phase: float, job: int) -> void:
	if _rig == null:
		return
	_watch += clampf(dt,0.0,0.25)
	var clock = _watch+phase*0.733
	_breath = fposmod(1.69*clock+phase,TAU)
	_move = 0.0
	_turn = 0.0
	_phase = 0.0
	_pace = 0.0
	_distance = -1.0
	_bearing = Vector3.FORWARD
	var shift = 0.018*sin(0.799*clock+phase)
	var lean = -0.011
	var twist = 0.042*cos(0.679*clock)
	var scan = 0.093*sin(0.864*clock)
	var tap = 0.0
	var cycle = fposmod(0.759*_watch+phase+1.656,TAU)
	var action = smoothstep(0.09,1.19,cycle)*(1.0-smoothstep(2.81,3.93,cycle))
	var seek = sin(clock*1.79+phase)
	match job:
		1:
			# Look from the horizon to a nearer tower and slowly back.
			scan = 0.45*sin(0.493*clock+phase)+0.093*sin(1.28*clock)
			twist += 0.24*scan
			_look = 0.1+0.185*sin(0.682*clock-0.75)+0.035*seek
		2:
			# Raise the left wrist computer, then bring the other hand to it.
			lean -= 0.061*action
			twist -= 0.078*action
			tap = smoothstep(1.11,1.69,cycle)*(1.0-smoothstep(2.36,2.852,cycle))
			_look = -0.15-0.698*action+0.033*seek
			scan += 0.077*action
		_:
			lean -= 0.064+0.071*action
			twist += 0.123*action
			scan += 0.142*seek-0.1*action
			shift += 0.014*action
			_look = -0.332-0.247*action+0.037*seek
			tap = pow(maxf(0.0,cos(clock*7.13+phase)),3)
	_pose(shift,lean,twist)
	_rig.head.basis = Basis(Vector3.UP,scan)*_rig.head.basis
	if job==0:
		var button = Vector3(0.084+0.071*seek,1.121+0.017*cos(clock*1.76)-0.041*tap,-0.569-0.024*seek)
		_reach(1,button,action,Vector3(0.55,0.83,0))
	elif job==2 and action>0.0:
		_reach(0,Vector3(0.096,1.224+0.016*seek,-0.37),action,Vector3(0.18,-0.98,0))
		var screen = _rig.gloves[0].transform*Vector3(-0.066,-0.196,0)
		_reach(1,screen+Vector3(-0.021,0.098+0.011*cos(clock*8.06),-0.038-0.197*sin(tap*PI)),tap,Vector3(0.5,0.866,0))

## Position the palm with a two-link arm. The elbow pole stays outboard, and
## eased joint rotations keep the limb lengths fixed through the approach.
func _reach(i: int,goal: Vector3,weight: float,wrist_axis: Vector3) -> void:
	if weight<0.001:
		return
	var upper = _rig.arms[i]
	var fore = _rig.gloves[i]
	var s = i*2-1
	var reach = goal-upper.position
	var axis = reach.normalized()
	var palm_length = 0.333
	var span = clampf(reach.length(),0.201,ELBOW+palm_length-0.003)
	var centre = (ELBOW*ELBOW-palm_length*palm_length+span*span)/(2.0*span)
	var pole = Vector3(s*0.68,-0.96,0.54).slide(axis).normalized()
	var elbow = upper.position+axis*centre+pole*sqrt(maxf(0.0,ELBOW*ELBOW-centre*centre))
	var palm = upper.position+axis*span
	var upper_basis = _leg_basis(upper.position,elbow,Vector3.RIGHT)
	var wrist_basis = _leg_basis(elbow,palm,wrist_axis)
	upper.basis = upper.basis.slerp(upper_basis,weight).orthonormalized()
	fore.transform = Transform3D(fore.basis.slerp(wrist_basis,weight).orthonormalized(),upper.position-upper.basis.y*ELBOW)
