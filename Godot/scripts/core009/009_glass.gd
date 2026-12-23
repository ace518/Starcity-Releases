extends RefCounted
## Building 009: recessed pale windows in the street wall either side of the entry (SC-009-GLASS, Sonnet 3).
## Draws the front wall from |x| SPLIT to the side walls, so 009_mass.shell() must stop there.
## Building-local metres, +z out through the door. openings(b) | draw(g,b) | blocks(b) -> ground boxes as walls(b).
## The glass is covered by 009_mass.walls(), which stays solid along the whole front.

const LOW:=5.2
const SPLIT:=5.6
const SILL:=.75         # hole at the glass plane
const HEAD:=4.4
const MOUTH_SILL:=.55   # splayed mouth in the outer face
const MOUTH_HEAD:=4.65
const SPLAY:=.3
# glass hole left, right, mullion x (none = equal to left). Unequal on purpose: no office grid.
const HOLES:=[[-20.8,-17.2,-18.45],[-15.4,-10.6,-12.3],[-8.6,-6.2,-8.6],[6.2,7.9,6.2],[9.4,15.2,13.1],[16.8,20.8,18.1]]
# screen wall behind the left windows: it closes the unfitted left bay at a readable depth
const SCREEN_Z:=11.8
const SCREEN_X0:=-21.96
const SCREEN_X1:=-5.2

static func openings(b:Dictionary)->Array:
	var outer:float=b.d*.5-.3
	var out:=[]
	for h in HOLES:
		out.append({"left":h[0],"right":h[1],"sill":SILL,"head":HEAD,"outer":outer,"glass":outer-.5,
			"mouth_left":h[0]-SPLAY,"mouth_right":h[1]+SPLAY,"mouth_sill":MOUTH_SILL,"mouth_head":MOUTH_HEAD})
	return out

static func draw(g,b:Dictionary)->void:
	if not g.mats.has("c9_pane"):
		g.plain("c9_pane","dcefee",.08,0.)
		g.mats["c9_pane"].transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		g.mats["c9_pane"].albedo_color.a=.13
		g.plain("c9_reveal","273036",.6,.15)
		g.plain("c9_bronze","8d6c47",.35,.7)
		g.plain("c9_screen","75685a",.7,.05)
	var wall:String=g.BK_TONES[(int(b.s*997.)+int(b.m)+4)%g.BK_TONES.size()]
	var zo:float=b.d*.5-.3
	var zg:=zo-.5
	var zi:=zo-.6
	var end:float=b.w*.5-.3
	for side in [-1.,1.]:
		var holes:=[]
		for o in openings(b):
			if o.left*side>0.:holes.append(o)
		var lo:float=SPLIT if side>0. else -end
		var hi:float=end if side>0. else -SPLIT
		var faces:=[]
		_face(faces,holes,"mouth_",lo,hi,zo,Vector3.BACK)
		_face(faces,holes,"",lo,hi,zi,Vector3.FORWARD)
		_mesh(g,"core009_glass_wall_%d"%int(side),faces,wall)
	var returns:=[]
	for o in openings(b):
		var a:=_rect(o.mouth_left,o.mouth_right,o.mouth_sill,o.mouth_head,zo)
		var c:=_rect(o.left,o.right,o.sill,o.head,zg)
		var e:=_rect(o.left,o.right,o.sill,o.head,zi)
		var normals:=[Vector3(0,1,.4),Vector3(-1,0,.6),Vector3(0,-1,.5),Vector3(1,0,.6)]     # sill, right, head, left
		for j in 4:
			var n:=(j+1)%4
			returns.append([[a[j],a[n],c[n],c[j]],normals[j].normalized()])
			returns.append([[c[j],c[n],e[n],e[j]],[Vector3.UP,Vector3.LEFT,Vector3.DOWN,Vector3.RIGHT][j]])
	_mesh(g,"core009_glass_returns",returns,"c9_reveal")
	_doorway(g,zo)
	var i:=0
	for o in openings(b):
		var x:float=(o.left+o.right)*.5
		var w:float=o.right-o.left
		var y:=(SILL+HEAD)*.5
		g.box(Vector3(x,y,zg),Vector3(w,HEAD-SILL,.02),"c9_pane",0.,0)
		# slim frame in the glass plane
		for s in [SILL+.035,HEAD-.035]:g.box(Vector3(x,s,zg),Vector3(w,.09,.1),"c9_bronze",0.,0)
		for s in [o.left+.035,o.right-.035]:g.box(Vector3(s,y,zg),Vector3(.09,HEAD-SILL,.08),"c9_bronze",0.,0)
		var m:float=HOLES[i][2]
		if m>o.left:g.box(Vector3(m,y,zg),Vector3(.09,HEAD-SILL,.1),"c9_bronze",0.,0)
		g.box(Vector3(x,MOUTH_SILL-.04,zo+.06),Vector3(o.mouth_right-o.mouth_left+.1,.08,.12),"c9_bronze",0.,0)   # sill ledge
		_hood(g,o,zo,i)
		if o.left>0.:
			# small bronze hood, wall-fixed at zo and tucked under the sill ledge; no emissive parts
			g.box(Vector3(x,MOUTH_SILL-.12,zo+.08),Vector3(.32,.08,.16),"c9_bronze",0.,0)
			var lamp_pos:=Vector3(x,MOUTH_SILL-.18,zo+.14)
			var spot:=SpotLight3D.new()
			# 42 deg down with a 38 deg half-angle: every ray travels down and out, never up to the panes
			var aim:=Basis.looking_at(Vector3(0.,-.9,1.).normalized(),Vector3.UP)
			spot.transform=g.pose*g.local_frame(lamp_pos)*Transform3D(aim,Vector3.ZERO)
			spot.light_color=Color("ffb56b")
			spot.light_energy=1.4
			spot.light_specular=0.
			spot.spot_range=3.2
			spot.spot_angle=38.
			spot.spot_attenuation=1.
			spot.spot_angle_attenuation=1.8
			spot.shadow_enabled=false
			spot.distance_fade_enabled=true
			spot.distance_fade_begin=45.
			spot.distance_fade_length=12.
			g.stage.add_child(spot)
			g.lamps.append(spot)
		i+=1
	# left bay screen: pilasters and a low shelf give the eye something at depth
	var span:=SCREEN_X1-SCREEN_X0
	g.box(Vector3(SCREEN_X0+span*.5,4.96*.5,SCREEN_Z),Vector3(span,4.96,.3),"c9_screen")
	for x in [-19.6,-15.9,-13.4,-8.2]:
		g.box(Vector3(x,4.96*.5,SCREEN_Z+.4),Vector3(.5,4.96,.5),"bk_pewter")
	g.box(Vector3(SCREEN_X0+span*.5,.95,SCREEN_Z+.35),Vector3(span,.1,.4),"bk_edge",0.,0)
	g.box(Vector3(SCREEN_X0+span*.5,3.9,SCREEN_Z+.45),Vector3(span,.35,.6),"bk_dark")

static func blocks(_b:Dictionary)->Array:
	return [[Vector3((SCREEN_X0+SCREEN_X1)*.5,0,SCREEN_Z+.2),SCREEN_X1-SCREEN_X0,.9,4.96]]

## Angled dark hood standing .28 m proud of the wall (inside the lot, inside walls()), bronze at its lip.
static func _hood(g,o:Dictionary,zo:float,i:int)->void:
	var deep_left:bool=i%2==0
	var left_depth:float=.28 if deep_left else .08
	var right_depth:float=.08 if deep_left else .28
	var left:float=o.mouth_left
	var right:float=o.mouth_right
	var sill:float=o.mouth_sill
	var head:float=o.mouth_head
	var a:Array=_rect(left,right,sill,head,zo)
	# Constant slopes keep every hood face planar while its depth changes from end to end.
	var c:Array=[
		Vector3(left-left_depth*.6,sill-left_depth*.35,zo+left_depth),
		Vector3(right+right_depth*.6,sill-right_depth*.35,zo+right_depth),
		Vector3(right+right_depth*.6,head+right_depth,zo+right_depth),
		Vector3(left-left_depth*.6,head+left_depth,zo+left_depth)]
	var normals:Array[Vector3]=[Vector3(0,1,.35),Vector3(-1,0,.6),Vector3(0,-1,1),Vector3(1,0,.6)]
	var faces:Array=[]
	for j:int in 4:
		var n:int=(j+1)%4
		var normal:Vector3=normals[j].normalized()
		faces.append([[a[j],a[n],c[n],c[j]],normal])
		faces.append([[a[j],a[n],c[n],c[j]],-normal])
	_mesh(g,"core009_glass_hood_%d"%i,faces,"c9_reveal")
	var bottom:int=0 if deep_left else 1
	var top:int=3 if deep_left else 2
	var toe:Vector3=c[bottom]
	# Bronze follows the head and deep end, then lands on the pier's foot.
	g.stick(c[3],c[2],.07,.04,"c9_bronze",0,Vector3.BACK)
	g.stick(c[top],toe,.07,.04,"c9_bronze",0,Vector3.BACK)
	g.stick(toe,Vector3(toe.x,.02,zo+.02),.07,.04,"c9_bronze",0,Vector3.BACK)
# corners in order: bottom left, bottom right, top right, top left
static func _rect(x0:float,x1:float,y0:float,y1:float,z:float)->Array:
	return [Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z)]

## One wall face from lo to hi with the holes left open. pre = "mouth_" or "".
static func _face(faces:Array,holes:Array,pre:String,lo:float,hi:float,z:float,n:Vector3)->void:
	var y0:float=MOUTH_SILL if pre!="" else SILL
	var y1:float=MOUTH_HEAD if pre!="" else HEAD
	faces.append([_rect(lo,hi,0.,y0,z),n])
	faces.append([_rect(lo,hi,y1,LOW,z),n])
	var x:=lo
	for o in holes:
		faces.append([_rect(x,o[pre+"left"],y0,y1,z),n])
		x=o[pre+"right"]
	faces.append([_rect(x,hi,y0,y1,z),n])

static func _mesh(g,key:String,faces:Array,mat:String)->void:
	if not g.meshes.has(key):
		var t:=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in faces:g.add_face(t,f[0],f[1])
		t.index()
		g.meshes[key]=t.commit()
	g.shape(key,Vector3.ZERO,Vector3.ONE,mat)

## Splayed angular arch round the entry: flared feet, oblique haunches, crown lintel, bronze seam in the reveal.
## All relief stays in zo..zo+.30 and clear of |x| 3.45 below the canopy top (4.68).
static func _doorway(g,zo:float)->void:
	var face_mat:String="bk_titanium"
	var zf:float=zo+.30
	# reveal: front edge, bronze ledge, then the inner splay dying into the plated field
	var front:Array=_ring(zo,0.,.30)
	var ledge_out:Array=_ring(zo,.32,.20)
	var ledge_in:Array=_ring(zo,.54,.18)
	var back:Array=_ring(zo,1.,0.)
	var reveal:Array=[]
	var seam:Array=[]
	for band:Array in [[front,ledge_out,reveal],[ledge_out,ledge_in,seam],[ledge_in,back,reveal]]:
		var a:Array=band[0]
		var c:Array=band[1]
		var target:Array=band[2]
		for j:int in a.size()-1:
			var normal:Vector3=(a[j+1]-a[j]).cross(c[j]-a[j]).normalized()
			if normal.z<0.:normal=-normal     # every splayed face looks out to the street
			target.append([[a[j],a[j+1],c[j+1],c[j]],normal])
	_mesh(g,"core009_glass_arch_reveal",reveal,"c9_reveal")
	_mesh(g,"core009_glass_arch_seam",seam,"c9_bronze")

	# front: a flat band parallel to the opening, then a shoulder facet folding back over the plate corner
	var crown:float=5.56
	var fold_y:float=3.36
	var fold_x:float=5.66-(crown-fold_y)*1.40/1.84     # keeps the fold parallel to the haunch
	var out:Vector2=Vector2(1.84,1.40).normalized()
	var fall:float=.28
	var k0:float=zf-fall*Vector2(0.,4.72-fold_y).dot(out)
	var k1:float=zf-fall*Vector2(4.72-5.66,crown-fold_y).dot(out)
	var stone:Array=[]
	for s:float in [-1.,1.]:
		var foot:Vector3=Vector3(s*5.84,0.,zf)
		var ankle:Vector3=Vector3(s*5.66,.72,zf)
		var fold_low:Vector3=Vector3(s*5.66,fold_y,zf)
		var fold_top:Vector3=Vector3(s*fold_x,crown,zf)
		var corner_low:Vector3=Vector3(s*5.66,4.72,k0)
		var corner_top:Vector3=Vector3(s*4.72,crown,k1)
		var i0:Vector3=Vector3(s*4.90,0.,zf)
		var i1:Vector3=Vector3(s*5.14,.72,zf)
		var i2:Vector3=Vector3(s*5.14,3.12,zf)
		var i3:Vector3=Vector3(s*3.74,4.96,zf)
		stone.append([[i0,foot,ankle,i1],Vector3.BACK])
		stone.append([[i1,ankle,fold_low,i2],Vector3.BACK])
		stone.append([[i2,fold_low,fold_top,i3],Vector3.BACK])
		stone.append([[fold_low,corner_low,corner_top,fold_top],Vector3(s*out.x*fall,out.y*fall,1.).normalized()])
		# outer returns to the wall
		stone.append([[Vector3(foot.x,0.,zo),foot,ankle,Vector3(ankle.x,.72,zo)],Vector3(s*.72,.18,0.).normalized()])
		stone.append([[Vector3(ankle.x,.72,zo),ankle,fold_low,corner_low,Vector3(ankle.x,4.72,zo)],Vector3(s,0.,0.)])
		stone.append([[Vector3(corner_low.x,4.72,zo),corner_low,corner_top,Vector3(corner_top.x,crown,zo)],
			Vector3(s*(crown-4.72),5.66-4.72,0.).normalized()])
	# lintel, its top, and the back of the part that rises above the lobby wall
	stone.append([[Vector3(-3.74,4.96,zf),Vector3(3.74,4.96,zf),Vector3(fold_x,crown,zf),Vector3(-fold_x,crown,zf)],Vector3.BACK])
	stone.append([[Vector3(-4.72,crown,zo),Vector3(-4.72,crown,k1),Vector3(-fold_x,crown,zf),
		Vector3(fold_x,crown,zf),Vector3(4.72,crown,k1),Vector3(4.72,crown,zo)],Vector3.UP])
	var low_x:float=5.66-(LOW-4.72)*(5.66-4.72)/(crown-4.72)
	stone.append([[Vector3(-low_x,LOW,zo),Vector3(low_x,LOW,zo),Vector3(4.72,crown,zo),Vector3(-4.72,crown,zo)],Vector3.FORWARD])
	_mesh(g,"core009_glass_arch_front",stone,face_mat)

## One contour of the opening, left foot over the lintel to right foot. t: 0 = front edge, 1 = wall edge.
## Matching segments of both edges are parallel, so every quad between two contours is planar.
static func _ring(zo:float,t:float,proud:float)->Array:
	var front:Array[Vector2]=[Vector2(4.90,0.),Vector2(5.14,.72),Vector2(5.14,3.12),Vector2(3.74,4.96)]
	var back:Array[Vector2]=[Vector2(4.46,0.),Vector2(4.70,.72),Vector2(4.70,3.08),Vector2(4.70-(4.74-3.08)*1.40/1.84,4.74)]
	var left:Array=[]
	var right:Array=[]
	for i:int in front.size():
		var p:Vector2=front[i].lerp(back[i],t)
		left.append(Vector3(-p.x,p.y,zo+proud))
		right.push_front(Vector3(p.x,p.y,zo+proud))
	return left+right
