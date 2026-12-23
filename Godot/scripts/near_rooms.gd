extends RefCounted
const BkVariant=preload("res://scripts/building_variant.gd")
## Furnished rooms behind the glass of the few tower floors nearest a camera that is
## OUTSIDE them. View only: no collision, no landing state, no change to flight_level.
## The facade shader cuts its glass ribbon open on exactly these floors, so every
## opening has a closed room behind it.
const LOBBY=5.2
const PITCH=6.3
const ENTER=95.      # horizontal metres from a tower wall where rooms start to appear
const FULL=72.       # and where they are complete
const TOWERS=3
const SLICES=16      # must match the shader arrays
const LIGHTS=12
const VARIANTS=6     # 0..3 lit, 4..5 unlit
const TINTS=["ffb463","ffd9a0","bfe2ff","8fe8d2","2b3442","31302f"]

var stage:Node3D
var rooms:Array=[]
var room_mat:StandardMaterial3D
var ledges:MultiMeshInstance3D
var lights:Array=[]
var key=""
var sent=PackedVector4Array()
var slices:Array=[]
## Walkway doors (walkway.gd). openings: id -> {level, face (index in faces()), t (metres along it)}.
## live: "id:level" of the really loaded floor, which gets no stand-ins at all.
var openings:={}
var live:=""

## Pure choice, used by the frame update and by the static check.
static func pick(cam:Vector3,entries:Dictionary)->Array:
	var out=[]
	if cam.y<LOBBY:return out
	var at_level=1+floori((cam.y-LOBBY)/PITCH)
	var near=[]
	for id in entries:
		var e=entries[id]
		var d:Vector3=cam-e.at
		if absf(d.x)>ENTER+40. or absf(d.z)>ENTER+40.:continue
		var level=clampi(at_level,1,int(e.count))
		var half=extent(e,level)
		var q=(Vector2(d.x,d.z).rotated(e.yaw)-centre(e,level)).abs()
		var inside=at_level<=int(e.count) and q.x<=half.x and q.y<=half.y and q.x/half.x+q.y/half.y<=2.-.32
		if inside:continue
		var over=maxf(0.,cam.y-(LOBBY+int(e.count)*PITCH))
		if over>15.:continue
		var gap=Vector2((q-half).max(Vector2.ZERO).length(),over).length()
		if gap<ENTER:near.append([gap,str(id),e])
	near.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
	# the whole height of each near tower, one entry per width section: no camera height band
	for row in near.slice(0,TOWERS):
		var e=row[2]
		var fade=1.-smoothstep(FULL,ENTER,row[0])
		if fade<=.004:continue
		for part in e.sections:
			if out.size()>=SLICES:break
			out.append({"id":row[1],"from":int(part[0]),"to":int(part[1]),"base":LOBBY+(part[0]-1)*PITCH,"top":LOBBY+part[1]*PITCH,"half":part[2],"at":e.at+off(e,part),"yaw":e.yaw,"fade":fade,"gap":row[0]})
	return out

## Off-centre sections (building 009) carry a 4th entry: local x and z.
static func centre(e:Dictionary,level:int)->Vector2:
	for part in e.sections:
		if level<=part[1]:return part[3] if part.size()>3 else Vector2.ZERO
	return Vector2.ZERO

static func off(e:Dictionary,part:Array)->Vector3:
	if part.size()<4:return Vector3.ZERO
	return Basis(Vector3.UP,e.yaw)*Vector3(part[3].x,0.,part[3].y)

static func extent(e:Dictionary,level:int)->Vector2:
	for part in e.sections:
		if level<=part[1]:return part[2]
	return e.sections.back()[2]

## Same integer pattern as the facade shader, so painted windows agree with the real rooms.
static func roll(at:Vector3,level:int,face:int,bay:int)->int:
	var seed_n=posmod(int(floor(at.x))*73+int(floor(at.z))*179,9973)
	var n=(seed_n+level*7919+face*1237+bay*613)%9973
	return ((n*n)%9973*31+n*17+5)%9973

func setup(parent:Node3D):
	stage=Node3D.new()
	stage.name="Near rooms"
	parent.add_child(stage)
	room_mat=StandardMaterial3D.new()
	room_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	room_mat.vertex_color_use_as_albedo=true
	room_mat.vertex_color_is_srgb=true
	room_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	for v in VARIANTS:rooms.append(instances(room_mesh(v),room_mat))
	var metal=StandardMaterial3D.new()
	metal.albedo_color=Color("8d8f86")
	metal.metallic=.45
	metal.roughness=.45
	var unit=BoxMesh.new()
	unit.size=Vector3.ONE
	ledges=instances(unit,metal)
	for i in LIGHTS:
		var f=OmniLight3D.new()
		f.omni_range=6.5
		f.omni_attenuation=1.2
		f.light_specular=0.
		f.shadow_enabled=false
		f.visible=false
		stage.add_child(f)
		lights.append(f)

func instances(mesh:Mesh,mat:Material)->MultiMeshInstance3D:
	var node=MultiMeshInstance3D.new()
	var many=MultiMesh.new()
	many.transform_format=MultiMesh.TRANSFORM_3D
	many.mesh=mesh
	node.multimesh=many
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)
	return node

# ---- one bay: x -0.5..0.5 (scaled to the bay), y 0..5.6, z 0 at the glass to -1 at the back wall
func quad(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,near:Color,far:Color):
	for row in [[a,near],[b,near],[c,far],[a,near],[c,far],[d,far]]:
		t.set_color(row[1])
		t.add_vertex(row[0])

func block(t:SurfaceTool,p:Vector3,s:Vector3,col:Color):
	var h=s*.5
	var x=Vector3(h.x,0,0)
	var y=Vector3(0,h.y,0)
	var z=Vector3(0,0,h.z)
	quad(t,p+z-x-y,p+z+x-y,p+z+x+y,p+z-x+y,col,col)
	quad(t,p+y-x+z,p+y+x+z,p+y+x-z,p+y-x-z,col.lightened(.18),col.lightened(.18))
	quad(t,p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col.darkened(.35),col.darkened(.35))
	quad(t,p-x-y+z,p-x-y-z,p-x+y-z,p-x+y+z,col.darkened(.35),col.darkened(.35))

func room_mesh(v:int)->ArrayMesh:
	var t=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint=Color(TINTS[v])
	var lit=v<4
	var wall=tint.darkened(.52 if lit else .35)
	var w=.492
	quad(t,Vector3(-w,0,-1),Vector3(w,0,-1),Vector3(w,5.6,-1),Vector3(-w,5.6,-1),wall.darkened(.45),wall.lightened(.12 if lit else .0))
	quad(t,Vector3(-w,0,0),Vector3(w,0,0),Vector3(w,0,-1),Vector3(-w,0,-1),wall.darkened(.62),wall.darkened(.45))
	quad(t,Vector3(-w,5.6,0),Vector3(w,5.6,0),Vector3(w,5.6,-1),Vector3(-w,5.6,-1),wall.darkened(.15),wall.darkened(.05))
	for s in [-w,w]:
		quad(t,Vector3(s,0,0),Vector3(s,0,-1),Vector3(s,5.6,-1),Vector3(s,5.6,0),wall.darkened(.62),wall.darkened(.1))
	var lamp=tint.lightened(.45) if lit else tint.lightened(.08)
	block(t,Vector3(0,5.52,-.55),Vector3(.5,.07,.3),lamp)
	if lit:
		# fixture spill on the sill and under the head ledge, just outside the glass
		quad(t,Vector3(-w*.8,.32,.02),Vector3(w*.8,.32,.02),Vector3(w*.8,.32,.11),Vector3(-w*.8,.32,.11),tint.darkened(.3),tint.darkened(.72))
		quad(t,Vector3(-w*.8,5.23,.02),Vector3(w*.8,5.23,.02),Vector3(w*.8,5.23,.11),Vector3(-w*.8,5.23,.11),tint.darkened(.45),tint.darkened(.8))
	var wood=Color("6a4128") if lit else Color("1d1714")
	var cloth=(tint.darkened(.62).lerp(Color("365a78"),.55)) if lit else Color("17202a")
	var leaf=Color("2f7a3c") if lit else Color("12261a")
	block(t,Vector3(0,.2,-.985),Vector3(.98,.4,.02),wall.darkened(.45))
	match v%4:
		0: # sofa, low table, picture
			block(t,Vector3(-.08,.55,-.82),Vector3(.55,.7,.2),cloth)
			block(t,Vector3(-.08,1.15,-.93),Vector3(.55,.62,.08),cloth.lightened(.12))
			block(t,Vector3(.02,.5,-.45),Vector3(.3,.12,.2),wood)
			block(t,Vector3(-.08,2.9,-.975),Vector3(.42,1.3,.02),tint.lightened(.25) if lit else wood)
			block(t,Vector3(.36,.5,-.75),Vector3(.09,.95,.14),wood)
			block(t,Vector3(.36,1.45,-.75),Vector3(.17,.95,.22),leaf)
		1: # desk and screen, chair, shelf
			block(t,Vector3(.14,1.05,-.82),Vector3(.55,.1,.24),wood)
			block(t,Vector3(.14,.52,-.86),Vector3(.5,1.02,.04),wood.darkened(.4))
			block(t,Vector3(.14,1.55,-.9),Vector3(.3,.72,.03),Color("6fd6ee") if lit else Color("1b4652"))
			block(t,Vector3(.08,.8,-.55),Vector3(.18,.9,.14),cloth)
			for k in 3:
				block(t,Vector3(-.3,1.4+k*.9,-.93),Vector3(.3,.08,.12),wood)
				for i in 4:
					block(t,Vector3(-.41+i*.075,1.72+k*.9,-.93),Vector3(.045,.5-.07*((i+k)%3),.08),Color.from_hsv(fmod(.09+i*.17+k*.31,1.),.55,.75 if lit else .16))
		2: # table with chairs and hanging lamp (shared meal)
			block(t,Vector3(0,.98,-.55),Vector3(.5,.1,.38),wood)
			block(t,Vector3(0,.48,-.55),Vector3(.08,.95,.08),wood.darkened(.3))
			for s in [-.34,.34]:
				block(t,Vector3(s,.55,-.55),Vector3(.13,.7,.2),cloth)
				block(t,Vector3(s*1.22,1.3,-.55),Vector3(.04,.9,.2),cloth)
			block(t,Vector3(0,3.6,-.55),Vector3(.16,.22,.14),lamp)
			block(t,Vector3(0,4.55,-.55),Vector3(.012,1.9,.012),wood.darkened(.5))
			block(t,Vector3(.2,2.0,-.975),Vector3(.3,1.1,.02),wood)
		_: # bed, cabinet, plant
			block(t,Vector3(-.14,.42,-.72),Vector3(.55,.55,.5),cloth)
			block(t,Vector3(-.14,.85,-.93),Vector3(.55,1.1,.07),wood)
			block(t,Vector3(-.14,.76,-.85),Vector3(.3,.18,.15),tint.lightened(.3) if lit else cloth)
			block(t,Vector3(.32,1.1,-.9),Vector3(.24,2.1,.16),wood.lightened(.08))
			block(t,Vector3(.36,.4,-.3),Vector3(.09,.75,.12),wood)
			block(t,Vector3(.36,1.1,-.3),Vector3(.17,.75,.18),leaf)
	return t.commit()

func update(cam:Vector3,entries:Dictionary,facades:Array,night:float):
	slices=pick(cam,entries)
	var next=live+"|"
	for s in slices:next+="%s:%d;"%[s.id,s.from]
	if next!=key:
		key=next
		fill()
	var a=PackedVector4Array()
	var b=PackedVector4Array()
	a.resize(SLICES)
	b.resize(SLICES)
	var tops=PackedFloat32Array()
	tops.resize(SLICES)
	for i in slices.size():
		var s=slices[i]
		a[i]=Vector4(s.at.x,s.at.z,cos(s.yaw),sin(s.yaw))
		b[i]=Vector4(s.half.x,s.half.y,s.base,s.fade)
		tops[i]=s.top
	if b!=sent:
		sent=b
		for m in facades:
			m.set_shader_parameter("near_count",slices.size())
			m.set_shader_parameter("near_a",a)
			m.set_shader_parameter("near_b",b)
			m.set_shader_parameter("near_top",tops)
	var k=lerpf(.82,1.05,night)
	room_mat.albedo_color=Color(k,k,k)
	light(cam,night)

## Four faces per floor: outward angle, half distance to that face, face width.
static func faces(half:Vector2)->Array:
	return [[0.,half.y,half.x*2.],[PI,half.y,half.x*2.],[PI*.5,half.x,half.y*2.],[-PI*.5,half.x,half.y*2.]]

func world(s:Dictionary,level:int)->Transform3D:
	return Transform3D(Basis(Vector3.UP,s.yaw),s.at+Vector3.UP*(LOBBY+(level-1)*PITCH))

func fill():
	var lists=[]
	for v in VARIANTS:lists.append([])
	var bars=[]
	for s in slices:
		var depth=clampf(minf(s.half.x,s.half.y)*.42,1.6,3.2)
		for level in range(s.from,s.to+1):
			if s.id=="shell_009" or live=="%s:%d"%[s.id,level]:continue
			var f=0
			for face in faces(s.half):
				var turn=world(s,level)*Transform3D(Basis(Vector3.UP,face[0]),Vector3.ZERO)
				var width=face[2]*.54
				var n=maxi(1,roundi(width/3.6))
				var bay=width/n
				for i in n:
					var h=roll(s.at,level,f,i)
					var v=(4+h%2) if h%100<38 else (h/100)%4
					var mid=-width*.5+bay*(i+.5)
					var runs:=clear_of(s.id,level,f,mid-bay*.5,mid+bay*.5,1.42)
					if f==0 and s.id=="shell_010":runs=BkVariant.clear_openings(s.id,level,LOBBY+(level-1)*PITCH,runs)
					for run in runs:
						lists[v].append(turn*Transform3D(Basis.from_scale(Vector3(run.y-run.x,1.,depth)),Vector3((run.x+run.y)*.5,.34,face[1]-.06)))
				for y in [.56,5.66]:
					# only the sill crosses a doorway; it stops at the door pockets
					var half:float=face[2]*.26
					for run in (clear_of(s.id,level,f,-half,half,2.68) if y<1. else [Vector2(-half,half)]):
						bars.append(turn*Transform3D(Basis.from_scale(Vector3(run.y-run.x,.16,.42)),Vector3((run.x+run.y)*.5,y,face[1]+.17)))
				f+=1
	for v in VARIANTS:place(rooms[v],lists[v])
	place(ledges,bars)

func place(node:MultiMeshInstance3D,list:Array):
	node.multimesh.instance_count=list.size()
	for i in list.size():node.multimesh.set_instance_transform(i,list[i])
	node.visible=not list.is_empty()

## [from,to] along a face, less any walkway doorway on it, as up to two runs.
func clear_of(id:String,level:int,face:int,from:float,to:float,keep:float)->Array:
	var gate=openings.get(id)
	if gate==null or gate.level!=level or gate.face!=face:return [Vector2(from,to)]
	var out=[]
	if minf(to,gate.t-keep)-from>.25:out.append(Vector2(from,minf(to,gate.t-keep)))
	if to-maxf(from,gate.t+keep)>.25:out.append(Vector2(maxf(from,gate.t+keep),to))
	return out

## Spill: the nearest lit middle bays throw their colour onto the ledges and reveals.
func light(cam:Vector3,night:float):
	var spots=[]
	for s in slices:
		var here=1+floori((cam.y-LOBBY)/PITCH)
		for level in range(maxi(s.from,here-3),mini(s.to,here+3)+1):
			if s.id=="shell_009" or live=="%s:%d"%[s.id,level]:continue
			var f=0
			for face in faces(s.half):
				var width=face[2]*.54
				var n=maxi(1,roundi(width/3.6))
				# the lit bay nearest the middle of this face, if any
				var at_bay=-1
				var chosen=0
				for step in n:
					var i:int=n/2+((step+1)/2)*(1 if step%2 else -1)
					if i<0 or i>=n:continue
					var r=roll(s.at,level,f,i)
					if r%100>=38:
						at_bay=i
						chosen=r
						break
				f+=1
				if at_bay<0:continue
				var turn=world(s,level)*Transform3D(Basis(Vector3.UP,face[0]),Vector3.ZERO)
				var p=turn*Vector3(-width*.5+width/n*(at_bay+.5),1.9,face[1]+.6)
				if turn.basis.z.dot(cam-p)<0.:continue
				spots.append([cam.distance_squared_to(p),p,TINTS[(chosen/100)%4],s.fade])
	spots.sort_custom(func(a,b):return a[0]<b[0])
	for i in LIGHTS:
		var f:OmniLight3D=lights[i]
		f.visible=i<spots.size()
		if f.visible:
			f.position=spots[i][1]
			f.light_color=Color(spots[i][2])
			f.light_energy=lerpf(1.8,5.5,night)*spots[i][3]
