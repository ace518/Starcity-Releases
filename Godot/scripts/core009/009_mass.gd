extends RefCounted
## Building 009: stepped mass (SC-178), offset crown (SC-023), supports and recessed street entrance.
## Built to ..\INTERFACE.md (Sonnet 5 integrates). Building-local metres, +z out through the door.
## sections(b) -> [[first,last,Vector2(half_x,half_z),Vector2(centre_x,centre_z)],...]  levels 1..29
## shaft(g,b) everything above y 5.2 | shell(g,b) lobby walls, door frame, leaf pockets | walls(b) ground boxes
## door(b) -> {z,width,height,leaf,travel} | leaf(g,b,side) one closed leaf | tip(b) highest solid point
## Opening 3.0 x 3.7; leaves 1.50 x 3.70 x 0.06; pockets 1.56 x 0.14 inside the 0.60 wall.
## Overhang 7.76 m at y 143.8 (levels 23-25), carried by three raked braces from the y 124.9 terrace.
## shell() needs 009_glass.gd draw() for the front wall beyond |x| 5.6; walls() still blocks the whole face.
## Extents from BRIEF-009 r4 for lot 45.72 x 37.31; they are not rescaled for another lot.

const LOW:=5.2
const PITCH:=6.3
const TIP:=230.0
# first level, last level, x left, x right, half depth
const BODIES:=[[1,9,-20.345,20.345,16.603],[10,19,-20.345,13.345,14.603],[20,22,-10.998,8.398,11.655],
	[23,25,-18.758,8.398,12.2],[26,29,-14.898,7.0,11.52]]
const HEAD_X0:=-13.878
const HEAD_X1:=2.798
const HEAD_HZ:=7.395
const HEAD_FOOT:=188.1
const DOOR_W:=3.0
const DOOR_H:=3.7
const WALL:=.6          # solid lobby wall, ending .3 m inside the lot face
const LEAF_T:=.06
const POCKET_L:=1.56
const POCKET_W:=.14
const GLASS_FROM:=5.6     # front wall beyond |x| 5.6 is drawn, with its windows, by 009_glass.gd

static func _y(level:int)->float:
	return LOW+(level-1)*PITCH

static func sections(_b:Dictionary)->Array:
	var out:=[]
	for r in BODIES:
		out.append([r[0],r[1],Vector2((r[3]-r[2])*.5,r[4]),Vector2((r[2]+r[3])*.5,0.)])
	return out

static func tip(_b:Dictionary)->float:
	return TIP

# ------------------------------------------------------------------ exterior
static func shaft(g,b:Dictionary)->void:
	var k:=int(b.s*997.)+int(b.m)
	var skin:String=g.BK_TONES[k%g.BK_TONES.size()]
	var alt:String=g.BK_TONES[(k+1+int(b.s*31.)%3)%g.BK_TONES.size()]
	var rows:=sections(b)
	for i in rows.size():
		var half:Vector2=rows[i][2]
		var c:Vector2=rows[i][3]
		var y0:=_y(rows[i][0])
		var y1:=_y(rows[i][1]+1)
		g.push(Vector3(c.x,0.,c.y))
		g.bk_oct(0,0,y0,y1,half.x*2.,half.y*2.,skin,_well(g))
		g.pop()
		_stern(g,i,half,c,y0,y1)
		_prow(g,i,half,c,y0,y1)
		# each body ends in a dark shadow gap; the blade, not bright copings, carries the outline
		_band(g,half*1.006,c,y1-.86,y1-.35,"bk_dark")
	# terraces and the soffit of the overhang close the open shells without crossing the lift
	_ring(g,"a",rows[0],rows[1],_y(10)-.03,Vector3.UP,_roof(g))
	_ring(g,"b",rows[1],rows[2],_y(20)-.03,Vector3.UP,_roof(g))
	_ring(g,"c",rows[3],rows[2],_y(23)-.05,Vector3.DOWN,"bk_dark")
	_ring(g,"d",rows[3],rows[4],_y(26)-.03,Vector3.UP,_roof(g))
	_blade(g)
	_supports(g,alt)
	_crown(g,rows[4],skin,alt)
	_plates(g,b)
	_panes(g,b)
	_reveals(g,b)
	_backs(g,b)
	_corners(g,b)
	_lining(g,b)
	_lintels(g,b)

static func _outline(g,half:Vector2,c:Vector2,y:float)->Array:
	var path:Array=g.landing_polygon(half,g.BK_CHAMFER)
	for j in 8:path[j]+=Vector3(c.x,y,c.y)
	return path

static func _rail(g,half:Vector2,c:Vector2,y:float,size:float,mat:String)->void:
	var p:=_outline(g,half,c,y)
	for j in 8:g.stick(p[j],p[(j+1)%8],size,size,mat,0,Vector3.UP)

static func _band(g,half:Vector2,c:Vector2,y0:float,y1:float,mat:String)->void:
	var lo:=_outline(g,half,c,y0)
	var hi:=_outline(g,half,c,y1)
	var mid:=Vector3(c.x,(y0+y1)*.5,c.y)
	var faces:=[]
	for j in 8:
		var n:=(j+1)%8
		var out:Vector3=(lo[j]+lo[n])*.5-Vector3(c.x,y0,c.y)
		faces.append([[lo[j],lo[n],hi[n],hi[j]],out.normalized()])
	_mesh(g,"core009_band_%d"%int(mid.y),faces,mat)

static func _ring(g,tag:String,outer:Array,inner:Array,y:float,normal:Vector3,mat:String)->void:
	var a:=_outline(g,outer[2],outer[3],y)
	var c:=_outline(g,inner[2],inner[3],y)
	var faces:=[]
	for j in 8:
		var n:=(j+1)%8
		faces.append([[a[j],a[n],c[n]],normal])
		faces.append([[a[j],c[n],c[j]],normal])
	_mesh(g,"core009_ring_"+tag,faces,mat)

static func _mesh(g,key:String,faces:Array,mat:String)->void:
	if not g.meshes.has(key):
		var t:=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in faces:g.add_face(t,f[0],f[1])
		t.index()
		g.meshes[key]=t.commit()
	g.shape(key,Vector3.ZERO,Vector3.ONE,mat)

static func _roof(g)->String:
	if not g.mats.has("c9_roof"):g.plain("c9_roof","343e44",.8,.1)
	return "c9_roof"

## One structural blade on the -x flank, from the lobby wall into the major chisel peak. Its inner edge meets each
## body face exactly at the floor transitions, then dies into the peak's raked outer plane.
## Rows: y0, y1, outer x at y0, inner x at y0, outer x at y1, inner x at y1. Stays outside every floor plate.
const BLADE_Z0:=-8.05
const BLADE_Z1:=-5.45
const BLADE:=[
	[5.2,143.8,-22.55,-20.345,-22.55,-20.345,0.,0.],
	[143.8,162.7,-22.55,-18.758,-22.55,-18.758,0.,.25],
	[162.7,176.0,-22.55,-14.898,-22.55,-14.898,.25,.25],
	[176.0,188.06,-22.55,-14.898,-19.9,-14.898,.25,.25],
	[188.06,202.0,-19.9,-14.898,-13.334,-13.314,.25,1.95]]
# shoulder webs that tie the free spar back into the mass: x from, x to, y from, y to
const TIES:=[[-20.345,-10.998,124.9,127.3],[-20.345,-18.758,141.6,143.8]]

static func _blade(g)->void:
	for i in BLADE.size():
		var r:Array=BLADE[i]
		var faces:Array=[]
		var p:Array=[]
		for z:float in [BLADE_Z0,BLADE_Z1]:
			var bottom_z:float=z+float(r[6])
			var top_z:float=z+float(r[7])
			p.append_array([Vector3(r[2],r[0],bottom_z),Vector3(r[3],r[0],bottom_z),Vector3(r[5],r[1],top_z),Vector3(r[4],r[1],top_z)])
		faces.append([[p[0],p[1],p[2],p[3]],Vector3.FORWARD])
		faces.append([[p[4],p[5],p[6],p[7]],Vector3.BACK])
		faces.append([[p[0],p[3],p[7],p[4]],Vector3(-(r[1]-r[0]),r[4]-r[2],0).normalized()])      # outer edge
		faces.append([[p[1],p[2],p[6],p[5]],Vector3(r[1]-r[0],r[3]-r[5],0).normalized()])         # inner edge
		faces.append([[p[0],p[1],p[5],p[4]],Vector3.DOWN])
		faces.append([[p[3],p[2],p[6],p[7]],Vector3.UP])
		_mesh(g,"core009_r4_blade_%d"%i,faces,"bk_titanium")
	for t:Array in TIES:
		g.box(Vector3((t[0]+t[1])*.5,(t[2]+t[3])*.5,(BLADE_Z0+BLADE_Z1)*.5),Vector3(t[1]-t[0],t[3]-t[2],BLADE_Z1-BLADE_Z0),"bk_titanium")

const RIB_X:=-9.6          # the street pier between two windows (lobby only)
const RIB_W:=2.4

## The rib's foot, in the .3 m between the lobby wall and the lot face (inside walls(): no new collision),
## and the haunch over the lobby roof that joins it to the first body.
static func _rib_foot(g,d:float)->void:
	var face:=d*.5-.3
	g.box(Vector3(RIB_X,2.7,face+.135),Vector3(1.2,5.4,.27),"bk_titanium")
	g.box(Vector3(RIB_X,.55,face+.15),Vector3(1.3,1.1,.3),"bk_dark")
	g.box(Vector3(RIB_X,2.9,face+.28),Vector3(.3,3.6,.02),"bk_dark",0.,0)
	var back:float=BODIES[0][4]-.2
	g.box(Vector3(RIB_X,6.0,(back+face+.3)*.5),Vector3(RIB_W,1.6,face+.3-back),"bk_titanium")

## Three braces and a transfer girder under the 7.76 m overhang. Visual support, not engineered.
static func _supports(g,alt:String)->void:
	var neck:float=BODIES[2][2]
	var edge:float=BODIES[3][2]
	var foot:=_y(20)
	var top:=_y(23)
	for z in [-6.4,0.,6.4]:
		var from:=Vector3(neck-.45,foot+.3,z)
		var to:=Vector3(edge+1.0,top-1.0,z)
		g.stick(from,to,2.3,1.9,"bk_titanium")
		g.stick(from+Vector3(-1.0,.5,0),to+Vector3(-1.0,.5,0),.45,.8,"bk_dark",0)
		# a gusset plate between strut, neck and soffit, so the brace reads as one heavy haunch
		var a:=Vector3(neck,foot+5.5,z-.3)
		var c:=Vector3(neck,top-1.2,z-.3)
		var e:=Vector3(edge+3.2,top-1.2,z-.3)
		var t:=Vector3(0,0,.6)
		_mesh(g,"core009_gusset_%d"%roundi(z*10.),[[[a,c,e],Vector3.FORWARD],[[a+t,c+t,e+t],Vector3.BACK],
			[[a,e,e+t,a+t],Vector3(-.8,-.6,0)]],"bk_pewter")
		g.box(Vector3((neck+edge)*.5+.3,top-.75,z),Vector3(neck-edge-.4,1.3,1.5),alt)          # tie beam
		g.box(Vector3(neck-.42,(foot+top)*.5,z),Vector3(.85,top-foot,1.9),"bk_pewter")        # pilaster on the neck
		g.box(Vector3(neck-1.0,foot+.55,z),Vector3(2.2,1.1,2.4),"bk_dark")                    # shoe on the terrace
		g.box(Vector3(edge+1.0,top-1.5,z),Vector3(1.9,.6,2.0),"bk_pewter")                    # bearing pad
	# the two shoulders the props stand in: one on the terrace against the neck, one under the soffit
	g.box(Vector3(neck-1.05,foot+.32,0),Vector3(2.2,.64,15.8),"bk_titanium")
	g.box(Vector3(edge+1.5,top-1.1,0),Vector3(3.0,2.2,15.8),"bk_titanium")
	g.box(Vector3(edge-.02,top-1.5,0),Vector3(.06,.18,14.6),"bk_warm",0.,0)

## A solid head set off to one side of the top body, cut at 50 degrees.
static func _crown(g,top_row:Array,skin:String,_alt:String)->void:
	var half:Vector2=top_row[2]
	var c:Vector2=top_row[3]
	var cap:float=_y(30)
	g.bk_oct(c.x,c.y,cap-.3,cap+.16,half.x*2.,half.y*2.,_roof(g))
	# raked shoulder: rooted across the y 61.9 terrace, touching each setback face on its way to the minor peak
	var shoulder:Array=[
		[_y(10)-.03,_y(20),20.345,13.345,15.6,13.345],
		[_y(20),_y(26),15.6,8.398,11.8,8.398],
		[_y(26),cap+.16,11.8,7.0,8.8,7.0]]
	for i:int in shoulder.size():
		var r:Array=shoulder[i]
		var p:Array=[]
		for z:float in [3.5,7.8]:
			p.append_array([Vector3(r[2],r[0],z),Vector3(r[3],r[0],z),Vector3(r[5],r[1],z),Vector3(r[4],r[1],z)])
		var sides:Array=[]
		sides.append([[p[0],p[1],p[2],p[3]],Vector3.FORWARD])
		sides.append([[p[4],p[5],p[6],p[7]],Vector3.BACK])
		sides.append([[p[0],p[3],p[7],p[4]],Vector3(r[1]-r[0],r[2]-r[4],0).normalized()])
		sides.append([[p[1],p[2],p[6],p[5]],Vector3.LEFT])
		sides.append([[p[0],p[1],p[5],p[4]],Vector3.DOWN])
		sides.append([[p[3],p[2],p[6],p[7]],Vector3.UP])
		_mesh(g,"core009_r4_shoulder_%d"%i,sides,"bk_titanium")
	var t:String="bk_titanium"
	var d:String="bk_pewter"
	var fold:String="bk_dark"
	var pat:String="bk_patina"
	# One split crest on a common haunch: tall blade tip, off-centre sky notch, short horn, slope to the +x edge.
	# Section order: back eave, back knee, back ridge, front ridge, front knee, front eave. x rises station by station.
	var base:float=cap+.1
	var eave_back:Vector3=Vector3(-14.2,base,-9.)
	var eave_front:Vector3=Vector3(-14.2,base,6.)
	var tip_back:Vector3=Vector3(-13.,TIP,-.9)
	var tip_front:Vector3=Vector3(-13.,229.,.9)
	# the first knees lie on the straight blade-side edges, so the flank seating the blade is unchanged
	var rows:Array=[
		[eave_back,eave_back.lerp(tip_back,1./3.),tip_back,tip_front,eave_front.lerp(tip_front,1./3.),eave_front],
		[Vector3(-8.5,base,-10.2),Vector3(-9.7,202.,-7.1),Vector3(-10.,218.,-1.3),Vector3(-10.,217.,1.3),Vector3(-9.5,201.,5.6),Vector3(-8.5,base,8.)],
		[Vector3(-.8,base,-10.2),Vector3(-.8,192.,-7.),Vector3(-.8,196.,-1.8),Vector3(-.8,196.,1.8),Vector3(-.8,192.,5.2),Vector3(-.8,base,8.)],
		[Vector3(3.2,base,-9.6),Vector3(2.8,196.,-6.6),Vector3(2.4,209.,-1.),Vector3(2.4,207.,1.),Vector3(2.8,196.,5.4),Vector3(3.2,base,7.6)],
		[Vector3(7.4,base,-6.2),Vector3(7.4,189.,-4.4),Vector3(7.4,189.8,-1.5),Vector3(7.4,189.8,1.5),Vector3(7.4,189.,3.6),Vector3(7.4,base,5.)]]
	# materials per span, in section order
	var mats:Array=[
		[t,pat,d,skin,t],
		[d,t,fold,t,d],
		[d,pat,fold,skin,d],
		[t,d,t,d,t]]
	var groups:Dictionary={t:[],d:[]}
	# loft: with x rising and the section running back to front, (b-a)x(c-a) points outward
	for i:int in rows.size()-1:
		var here:Array=rows[i]
		var next:Array=rows[i+1]
		for j:int in 5:
			var mat:String=mats[i][j]
			# the lower back facet under the notch mirrors the sun as titanium: matte oxidised plate instead
			var second:String=_oxide(g) if i==1 and j==1 else mat
			if not groups.has(mat):groups[mat]=[]
			if not groups.has(second):groups[second]=[]
			var a:Vector3=here[j]
			var b:Vector3=here[j+1]
			var e:Vector3=next[j+1]
			var f:Vector3=next[j]
			groups[mat].append([[a,b,e],(b-a).cross(e-a).normalized()])
			groups[second].append([[a,e,f],(e-a).cross(f-a).normalized()])
	# blade-side end: fan from the left crease foot, folded as before
	var crease:Vector3=Vector3(-14.9,base,-1.)
	var rim:Array=[rows[0][0],rows[0][1],rows[0][2],rows[0][3],rows[0][4],rows[0][5]]
	for k:int in rim.size()-1:
		var u:Vector3=rim[k]
		var v:Vector3=rim[k+1]
		var normal:Vector3=(u-crease).cross(v-crease).normalized()
		if normal.x>0.:normal=-normal
		groups[t].append([[crease,u,v],normal])
	# +x end: planar and convex
	var end:Array=rows[rows.size()-1]
	for k:int in range(1,end.size()-1):
		groups[d].append([[end[0],end[k],end[k+1]],Vector3.RIGHT])
	for mat:String in groups:
		_mesh(g,"core009_r7_crest_%s_%s"%[skin,mat],groups[mat],mat)

static func shell(g,b:Dictionary)->void:
	var w:float=b.w
	var d:float=b.d
	var k:=int(b.s*997.)+int(b.m)
	var mat:String=g.BK_TONES[(k+4)%g.BK_TONES.size()]
	var front:=GLASS_FROM-DOOR_W*.5          # shell() draws the front wall only this far out
	var mid:=d*.5-.3-WALL*.5
	g.box(Vector3(0,LOW*.5,-d*.5+.3+WALL*.5),Vector3(w-.6,LOW,WALL),mat)
	for s in [-1.,1.]:
		g.box(Vector3(s*(w*.5-.3-WALL*.5),LOW*.5,0),Vector3(WALL,LOW,d-.6),mat)
		# beside the opening the wall is two skins with the leaf pocket between them
		var skin:=(WALL-POCKET_W)*.5
		var px:float=s*(DOOR_W*.5+POCKET_L*.5)
		for z in [mid-POCKET_W*.5-skin*.5,mid+POCKET_W*.5+skin*.5]:
			g.box(Vector3(px,DOOR_H*.5,z),Vector3(POCKET_L,DOOR_H,skin),mat)
		g.box(Vector3(px,(DOOR_H+LOW)*.5,mid),Vector3(POCKET_L,LOW-DOOR_H,WALL),mat)
		var rest:=front-POCKET_L
		g.box(Vector3(s*(DOOR_W*.5+POCKET_L+rest*.5),LOW*.5,mid),Vector3(rest,LOW,WALL),mat)
	g.box(Vector3(0,(DOOR_H+LOW)*.5,mid),Vector3(DOOR_W,LOW-DOOR_H,WALL),mat)
	_portal(g,d)
	_rib_foot(g,d)
	# soffit, as bk_lobby_shell: clear of the lift
	var z:float=g.bk_hoist(d)
	for s in [-1.,1.]:
		var rx:=(w-.6)*.5
		var rz:=(d-.6)*.5
		var gap:float=rz-z*s-g.BK_BAY
		g.box(Vector3(s*(rx+g.BK_BAY)*.5,LOW-.15,0),Vector3(rx-g.BK_BAY,.18,d-.6),"bk_pewter",0.,0)
		g.box(Vector3(0,LOW-.15,z+s*(g.BK_BAY+gap*.5)),Vector3(g.BK_BAY*2.,.18,gap),"bk_pewter",0.,0)

## A stepped, lit recess in the .3 m between the wall and the lot face. Nothing passes the lot.
static func _portal(g,d:float)->void:
	var face:=d*.5-.3          # outer face of the solid wall
	for s in [-1.,1.]:
		# three frames, each further out and wider than the one inside it
		for step in [[1.56,.28,.08,3.82],[1.95,.34,.18,4.05],[2.42,.9,.27,4.55]]:
			var inner:float=step[0]
			var wide:float=step[1]
			var proud:float=step[2]
			var high:float=step[3]
			g.box(Vector3(s*(inner+wide*.5),high*.5,face+proud*.5),Vector3(wide,high,proud),"bk_dark" if wide>.8 else "bk_edge",0.,0)
		g.box(Vector3(s*1.9,1.95,face+.11),Vector3(.05,3.5,.02),"bk_warm",0.,0)
		g.box(Vector3(s*2.36,2.05,face+.21),Vector3(.06,3.7,.02),"bk_warm",0.,0)
		g.box(Vector3(s*2.87,1.45,face+.285),Vector3(.12,.62,.03),"bk_lamp",0.,0)              # hand-height lamp
		g.box(Vector3(s*4.4,2.45,face+.03),Vector3(2.0,4.9,.06),"bk_pewter",0.,0)              # plated field round the door
		for y in [.9,2.2,3.5]:g.box(Vector3(s*4.45,y,face+.07),Vector3(1.75,.07,.02),"bk_dark",0.,0)
		g.box(Vector3(s*4.45,.22,face+.09),Vector3(1.9,.44,.06),"bk_dark",0.,0)                # kick plinth
		g.box(Vector3(s*4.45,4.1,face+.09),Vector3(1.5,.07,.03),"bk_warm",0.,0)
		g.box(Vector3(s*3.5,2.45,face+.08),Vector3(.14,4.9,.1),"bk_pewter",0.,0)
	g.box(Vector3(0,3.76,face+.04),Vector3(3.12,.12,.08),"bk_edge",0.,0)
	g.box(Vector3(0,3.94,face+.09),Vector3(3.9,.22,.18),"bk_pewter",0.,0)
	g.box(Vector3(0,4.33,face+.15),Vector3(6.64,.5,.3),"bk_dark",0.,0)                         # canopy head
	g.box(Vector3(0,4.63,face+.15),Vector3(6.9,.1,.3),"bk_edge",0.,0)
	g.box(Vector3(0,4.06,face+.24),Vector3(4.6,.04,.1),"bk_lamp",0.,0)                         # light on the threshold
	g.box(Vector3(0,.006,face+.15),Vector3(3.0,.012,.3),"bk_edge",0.,0)

static func walls(b:Dictionary)->Array:
	var w:float=b.w
	var d:float=b.d
	var front:=(w-DOOR_W)*.5
	var out:=[[Vector3(0,0,-d*.5+.45),w,.9,LOW]]
	for s in [-1.,1.]:
		out.append([Vector3(s*(w*.5-.45),0,0),.9,d,LOW])
		out.append([Vector3(s*(DOOR_W*.5+front*.5),0,d*.5-.45),front,.9,LOW])
	return out

static func door(b:Dictionary)->Dictionary:
	return {"z":b.d*.5-.3-WALL*.5,"width":DOOR_W,"height":DOOR_H,"leaf":Vector3(DOOR_W*.5,DOOR_H,LEAF_T),"travel":DOOR_W*.5}

static func leaf(g,b:Dictionary,side:float)->void:
	var z:float=door(b).z
	var x:=side*DOOR_W*.25
	g.box(Vector3(x,DOOR_H*.5,z),Vector3(DOOR_W*.5,DOOR_H,LEAF_T),"bk_pewter")
	for f in [-1.,1.]:                                                        # both faces, inside the pocket width
		var face:float=z+f*(LEAF_T*.5+.006)
		g.box(Vector3(x,1.95,face),Vector3(1.14,3.0,.012),"bk_dark",0.,0)
		g.box(Vector3(side*.3,1.95,face+f*.008),Vector3(.12,2.5,.008),"bk_warm",0.,0)     # lit slot
		g.box(Vector3(side*.1,1.1,face+f*.012),Vector3(.05,.7,.016),"bk_edge",0.,0)        # pull
		g.box(Vector3(x,.24,face+f*.008),Vector3(1.38,.3,.008),"bk_edge",0.,0)

static func _well(g)->String:
	var key: String = "core009_well"
	if g.meshes.has(key):
		return key
	var c: float = g.BK_CHAMFER
	var plan: Array[Vector2] = [Vector2(-0.5 + c, -0.5), Vector2(0.5 - c, -0.5), Vector2(0.5, -0.5 + c), Vector2(0.5, 0.5 - c), Vector2(0.5 - c, 0.5), Vector2(-0.5 + c, 0.5), Vector2(-0.5, 0.5 - c), Vector2(-0.5, -0.5 + c)]
	var t: SurfaceTool = SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_uv(Vector2(3.0, 0.0))
	for i: int in 8:
		var j: int = (i + 1) % 8
		var a: Vector3 = Vector3(plan[i].x, -0.5, plan[i].y)
		var b: Vector3 = Vector3(plan[j].x, -0.5, plan[j].y)
		var top_b: Vector3 = Vector3(plan[j].x, 0.5, plan[j].y)
		var top_a: Vector3 = Vector3(plan[i].x, 0.5, plan[i].y)
		var out: Vector3 = Vector3(plan[j].y - plan[i].y, 0.0, plan[i].x - plan[j].x)
		var n: Vector3 = (top_a - a).cross(b - a).normalized()
		if n.dot(out) < 0.0:
			n = -n
		g.add_face(t, [a, b, top_b, top_a], n)
	t.index()
	var mesh: ArrayMesh = t.commit()
	g.meshes[key] = mesh
	return key

static func _stern(g,i:int,_half:Vector2,_c:Vector2,_y0:float,_y1:float)->void:
	# Whole-height piers, emitted once. Replaces the per-section teeth.
	if i!=0:
		return
	# ring: y, inner x, outer x, back z, ridge z, shoulder z
	# Paired rings step the back onto each setback, and under the level 23 overhang.
	var main:Array=[
		[24.0,-7.0,-9.2,-16.63,-16.9,-16.75],
		[40.0,-7.9,-11.0,-16.63,-18.1,-17.4],
		[61.87,-9.1,-12.9,-16.63,-18.5,-17.7],
		[62.0,-9.1,-12.9,-14.62,-18.5,-17.7],
		[124.87,-9.7,-14.2,-14.62,-17.6,-16.4],
		[125.0,-9.7,-14.2,-11.68,-17.6,-16.4],
		[131.5,-7.4,-10.95,-11.68,-17.2,-16.0],
		[143.7,-8.6,-10.95,-11.68,-16.6,-15.3],
		[143.74,-9.6,-12.2,-12.22,-16.6,-15.3],
		[151.0,-10.0,-14.5,-12.22,-16.4,-15.2],
		[162.67,-10.2,-14.6,-12.22,-15.6,-14.5],
		[162.8,-10.2,-14.6,-11.54,-15.6,-14.5],
		[187.9,-7.6,-10.4,-11.54,-13.0,-12.3]]
	var stem:Array=[
		[18.0,10.2,12.8,-16.63,-16.85,-16.75],
		[36.0,8.2,12.0,-16.63,-17.9,-17.3],
		[61.87,4.9,9.0,-16.63,-18.3,-17.5],
		[62.0,4.9,9.0,-14.62,-18.3,-17.5],
		[90.0,2.5,5.6,-14.62,-17.6,-16.5],
		[124.87,1.5,4.0,-14.62,-16.2,-15.4],
		[125.0,1.5,4.0,-11.68,-16.2,-15.4],
		[142.6,1.3,3.0,-11.68,-11.95,-11.85]]
	var branch:Array=[
		[70.0,5.2,7.6,-14.64,-16.6,-16.0],
		[88.0,5.6,8.2,-14.64,-17.3,-16.4],
		[108.0,6.2,7.9,-14.64,-15.1,-14.9]]
	var piers:Array=[main,stem,branch]
	# ridge and shoulder position across each pier's width
	var folds:Array[Vector2]=[Vector2(0.34,0.82),Vector2(0.22,0.70),Vector2(0.40,0.75)]
	var titanium:Array=[]
	var patina:Array=[]
	var bronze:Array=[]
	var by_edge:Array=[bronze,titanium,patina,patina]
	for n:int in piers.size():
		var fold:Vector2=folds[n]
		var rings:Array=[]
		for r:Array in piers[n]:
			var y:float=r[0]
			var xi:float=r[1]
			var xo:float=r[2]
			var back:float=r[3]+0.075
			var ridge:float=r[4]
			var shoulder:float=r[5]
			var ring:Array[Vector3]=[
				Vector3(xi,y,back),
				Vector3(lerpf(xi,xo,fold.x),y,ridge),
				Vector3(lerpf(xi,xo,fold.y),y,shoulder),
				Vector3(xo,y,back)]
			rings.append(ring)
		var last:int=rings.size()-1
		for k:int in last:
			var a:Array[Vector3]=rings[k]
			var b:Array[Vector3]=rings[k+1]
			var mid:Vector3=Vector3.ZERO
			for e:int in 4:
				mid+=(a[e]+b[e])/8.0
			var tris:Array=[]
			for e:int in 4:
				var j:int=(e+1)%4
				tris.append([a[e],a[j],b[j],by_edge[e]])
				tris.append([a[e],b[j],b[e],by_edge[e]])
			if k==0:
				tris.append([a[0],a[1],a[2],patina])
				tris.append([a[0],a[2],a[3],patina])
			if k==last-1:
				tris.append([b[0],b[1],b[2],patina])
				tris.append([b[0],b[2],b[3],patina])
			for tri:Array in tris:
				var p:Vector3=tri[0]
				var q:Vector3=tri[1]
				var s:Vector3=tri[2]
				var target:Array=tri[3]
				var normal:Vector3=(q-p).cross(s-p).normalized()
				if normal.dot((p+q+s)/3.0-mid)<0.0:
					normal=-normal
				target.append([[p,q,s],normal])
	_mesh(g,"c9_stern_titanium",titanium,"bk_titanium")
	_mesh(g,"c9_stern_patina",patina,"bk_patina")
	_mesh(g,"c9_stern_bronze",bronze,"bk_bronze")

static func _prow(g,i:int,half:Vector2,c:Vector2,y0:float,y1:float)->void:
	var relief:Array[float]=[1.8,3.4,4.5,3.2,3.4]
	var drop:Array[float]=[2.1,1.7,1.9,2.6,1.5]
	var rise:Array[float]=[.72,.58,.66,.5,.43]
	var face:float=c.y+half.y
	var back:float=face-.02
	var inner:float=c.x-.4*half.x-.2
	var left:float=maxf(c.x-.68*half.x,inner-2.4)
	var right:float=c.x+.4*half.x+.9
	var stone:Array=[]
	var soffit:Array=[]
	var bronze:Array=[]
	var ring:Callable=func(xa:float,xb:float,y:float,z:float,ch:float)->Array:
		return [Vector3(xa,y,back),Vector3(xb,y,back),Vector3(xb,y,z-ch),Vector3(xb-ch,y,z),Vector3(xa+ch,y,z),Vector3(xa,y,z-ch)]
	var loft:Callable=func(out:Array,a:Array,b:Array,low:bool,high:bool)->void:
		var mid:Vector3=Vector3.ZERO
		for j:int in a.size():
			var va:Vector3=a[j]
			var vb:Vector3=b[j]
			mid+=(va+vb)/float(a.size()*2)
		for j:int in range(1,a.size()):
			var k:int=(j+1)%a.size()
			var p:Vector3=a[j]
			var q:Vector3=a[k]
			var r:Vector3=b[j]
			var n:Vector3=(q-p).cross(r-p).normalized()
			if n.dot((p+q+r+b[k])*.25-mid)<0.:
				n=-n
			out.append([[a[j],a[k],b[k],b[j]],n])
		if low:
			out.append([[a[0],a[1],a[2],a[3]],Vector3.DOWN])
			out.append([[a[0],a[3],a[4],a[5]],Vector3.DOWN])
		if high:
			out.append([[b[0],b[1],b[2],b[3]],Vector3.UP])
			out.append([[b[0],b[3],b[4],b[5]],Vector3.UP])
	for s:int in 2:
		var xa:float=left if s==0 else right
		var xb:float=inner-.45 if s==0 else minf(c.x+.68*half.x,right+1.5)
		var depth:float=relief[i]*(1. if s==0 else .74)
		var foot:float=y0+(1.8 if i==0 else .05)
		var yb:float=foot+(2. if s==0 else 1.4)
		var yt:float=y1-drop[i] if s==0 else y0+(y1-y0)*rise[i]
		var lower:Array=ring.call(xa,xb,yb,minf(face+depth,18.55),.5)
		var toe:Array=ring.call(xa,xb,foot,face+.14,.06)
		var tip:Array=ring.call(xa,xb,yt,face+.2,.08)
		loft.call(soffit,toe,lower,true,false)
		loft.call(stone,lower,tip,false,true)
	var rings:Array=[]
	for e:Array in [[y0+(3.87 if i==0 else 2.12),minf(face+relief[i]*.55,18.3)],[y1-drop[i]-.6,face+.1]]:
		var y:float=e[0]
		var z:float=e[1]
		rings.append([Vector3(inner-.47,y,face-.01),Vector3(inner,y,face-.01),Vector3(inner,y,z),Vector3(inner-.47,y,z)])
	var a:Array=rings[0]
	var b:Array=rings[1]
	for j:int in range(1,4):
		var k:int=(j+1)%4
		var p:Vector3=a[j]
		var n:Vector3=(a[k]-p).cross(b[j]-p).normalized()
		var want:Vector3=Vector3.RIGHT if j==1 else (Vector3.BACK if j==2 else Vector3.LEFT)
		if n.dot(want)<0.:
			n=-n
		bronze.append([[a[j],a[k],b[k],b[j]],n])
	bronze.append([a,Vector3.DOWN])
	bronze.append([b,Vector3.UP])
	_mesh(g,"c9_prow_%d_0"%i,stone,"bk_titanium")
	_mesh(g,"c9_prow_%d_1"%i,soffit,"bk_dark")
	_mesh(g,"c9_prow_%d_2"%i,bronze,"bk_bronze")

static func _plates(g,b:Dictionary)->void:
	var tops:Array=[]
	var unders:Array=[]
	var hoist:float=g.bk_hoist(b.d)
	var shift:Vector3=Vector3(0.0,0.0,hoist)
	var mid:Array=Array(g.landing_polygon(Vector2.ONE*g.BK_BAY,0.01))
	for section:Array in sections(b):
		var first:int=section[0]
		var last:int=section[1]
		var half:Vector2=section[2]
		var center:Vector2=section[3]
		var offset:Vector3=Vector3(center.x,0.0,center.y)
		var rim:Array=Array(g.landing_polygon(half,g.BK_CHAMFER))
		for level:int in range(first,last+1):
			var floor_y:float=_y(level)
			var floor_up:Vector3=Vector3(0.0,floor_y,0.0)
			var ceiling_up:Vector3=Vector3(0.0,floor_y+6.12,0.0)
			for i:int in range(8):
				var j:int=(i+1)%8
				var outer_a:Vector3=rim[i]+offset
				var outer_b:Vector3=rim[j]+offset
				var inner_a:Vector3=mid[i]+shift
				var inner_b:Vector3=mid[j]+shift
				tops.append([[outer_a+floor_up,outer_b+floor_up,inner_b+floor_up,inner_a+floor_up],Vector3.UP])
				unders.append([[outer_a+ceiling_up,outer_b+ceiling_up,inner_b+ceiling_up,inner_a+ceiling_up],Vector3.DOWN])
	_mesh(g,"c9_08__plates_top",tops,"gallery_paving")
	_mesh(g,"c9_08__plates_under",unders,"steel")

static func _panes(g,b:Dictionary)->void:
	var mat:String="c9_glass"
	if not g.mats.has(mat):
		var pane_mat:ShaderMaterial=(g.mats["glass"] as ShaderMaterial).duplicate() as ShaderMaterial
		pane_mat.shader=preload("res://shaders/c9_glass.gdshader")
		pane_mat.set_shader_parameter("tint",Color("6cbbca"))
		pane_mat.set_shader_parameter("density",0.115)
		pane_mat.set_shader_parameter("edge",0.32)
		g.mats[mat]=pane_mat
	var key:String="c9_08_panes"
	if not g.meshes.has(key):
		var t:SurfaceTool=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		var normals:Array[Vector3]=[Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]
		for s:Array in sections(b):
			var half:Vector2=s[2]
			var center:Vector2=s[3]
			for level:int in range(int(s[0]),int(s[1])+1):
				var y0:float=_y(level)+0.11*PITCH-0.04
				var y1:float=_y(level)+0.86*PITCH+0.04
				for n:Vector3 in normals:
					var on_z:bool=absf(n.z)>0.5
					var axis:Vector3=Vector3.RIGHT if on_z else Vector3.BACK
					var width:float=2.0*(half.x if on_z else half.y)
					var depth:float=(half.y if on_z else half.x)-0.075
					var origin:Vector3=Vector3(center.x,0.0,center.y)+n*depth
					var left:Vector3=origin+axis*(-0.158*width-0.04)
					var right:Vector3=origin+axis*(0.112*width+0.04)
					# Godot front faces wind clockwise as seen from outside.
					if axis.dot(Vector3.UP.cross(n))<0.0:
						var swap:Vector3=left
						left=right
						right=swap
					var p0:Vector3=Vector3(left.x,y0,left.z)
					var p1:Vector3=Vector3(left.x,y1,left.z)
					var p2:Vector3=Vector3(right.x,y1,right.z)
					var p3:Vector3=Vector3(right.x,y0,right.z)
					for p:Vector3 in [p0,p1,p2,p0,p2,p3]:
						t.set_normal(n)
						t.add_vertex(p)
		t.index()
		g.meshes[key]=t.commit()
	g.shape(key,Vector3.ZERO,Vector3.ONE,mat)

static func _reveals(g,b:Dictionary)->void:
	# Assumes g.add_face(tool,four_corners:Array,normal:Vector3).
	var faces:Array=[]
	var depth:float=0.328
	var bevel:float=0.03
	for section:Array in sections(b):
		var half:Vector2=section[2]
		var center:Vector2=section[3]
		for level:int in range(int(section[0]),int(section[1])+1):
			var y0:float=_y(level)+0.11*PITCH
			var y1:float=_y(level)+0.86*PITCH
			for side:int in range(4):
				var along_x:bool=side<2
				var direction:float=1.0 if side%2==0 else -1.0
				var u_axis:Vector3=Vector3.RIGHT if along_x else Vector3.BACK
				var outward:Vector3=(Vector3.BACK if along_x else Vector3.RIGHT)*direction
				var width:float=2.0*(half.x if along_x else half.y)
				var offset:float=half.y if along_x else half.x
				var origin:Vector3=Vector3(center.x,0.0,center.y)+outward*offset
				var frame:Basis=Basis(u_axis,Vector3.UP,outward)
				var edges:Array[float]=[-0.158*width,-0.030*width,0.030*width,0.112*width]
				var local_faces:Array=[]
				for i:int in range(4):
					var u:float=edges[i]
					var sign_u:float=1.0 if i%2==0 else -1.0
					var inner_u:float=u+sign_u*bevel
					local_faces.append([[Vector3(u,y0,0.008),Vector3(u,y1,0.008),Vector3(inner_u,y1-bevel,-0.32),Vector3(inner_u,y0+bevel,-0.32)],Vector3(sign_u*depth,0.0,bevel).normalized()])
				for j:int in range(2):
					var h:float=y0 if j==0 else y1
					var sign_y:float=1.0 if j==0 else -1.0
					var inner_y:float=h+sign_y*bevel
					local_faces.append([[Vector3(edges[0],h,0.008),Vector3(edges[3],h,0.008),Vector3(edges[3]-bevel,inner_y,-0.32),Vector3(edges[0]+bevel,inner_y,-0.32)],Vector3(0.0,sign_y*depth,bevel).normalized()])
				for local_face:Array in local_faces:
					var points:Array=[]
					for p:Vector3 in local_face[0]:
						points.append(origin+frame*p)
					var local_normal:Vector3=local_face[1]
					var normal:Vector3=frame*local_normal
					var a:Vector3=points[0]
					var second:Vector3=points[1]
					var third:Vector3=points[2]
					# Godot front faces wind clockwise.
					if (second-a).cross(third-a).dot(normal)>0.0:
						points.reverse()
					faces.append([points,normal])
	_mesh(g,"c9_08_reveals",faces,"gunmetal")

static func _backs(g,b:Dictionary)->void:
	var faces:Array=[]
	for section:Array in sections(b):
		var half:Vector2=section[2]
		var center:Vector2=section[3]
		for level:int in range(int(section[0]),int(section[1])+1):
			var floor_y:float=_y(level)
			var sill:float=floor_y+0.11*PITCH+0.03
			var head:float=floor_y+0.86*PITCH-0.03
			var top:float=floor_y+6.12
			for side:int in range(4):
				var along_x:bool=side<2
				var direction:float=1.0 if side%2==0 else -1.0
				var u_axis:Vector3=Vector3.RIGHT if along_x else Vector3.BACK
				var outward:Vector3=(Vector3.BACK if along_x else Vector3.RIGHT)*direction
				var width:float=2.0*(half.x if along_x else half.y)
				var offset:float=half.y if along_x else half.x
				var origin:Vector3=Vector3(center.x,0.0,center.y)+outward*(offset-0.32)
				var edge:float=0.34*width+0.09
				var normal:Vector3=-outward
				for r:Array in [
					[-edge,-0.158*width+0.03,sill,head],
					[-0.030*width-0.03,0.030*width+0.03,sill,head],
					[0.112*width-0.03,edge,sill,head],
					[-edge,edge,floor_y,sill],
					[-edge,edge,head,top]]:
					var x0:float=r[0]
					var x1:float=r[1]
					var y0:float=r[2]
					var y1:float=r[3]
					var a:Vector3=origin+u_axis*x0+Vector3.UP*y0
					var c:Vector3=origin+u_axis*x1+Vector3.UP*y1
					var second:Vector3=origin+u_axis*x1+Vector3.UP*y0
					var fourth:Vector3=origin+u_axis*x0+Vector3.UP*y1
					var points:Array=[a,second,c,fourth]
					# Godot front faces wind clockwise.
					if (second-a).cross(c-a).dot(normal)>0.0:
						points.reverse()
					faces.append([points,normal])
	_mesh(g,"c9_08_backs",faces,"steel")

static func _corners(g,b:Dictionary)->void:
	var panels:Array=[]
	var bands:Array=[]
	for section:Array in sections(b):
		var first:int=section[0]
		var last:int=section[1]
		var half:Vector2=section[2]
		var center:Vector2=section[3]
		for level:int in range(first,last+1):
			var bottom:float=_y(level)
			var rise:Vector3=Vector3(0.0,6.12,0.0)
			for sx:float in [-1.0,1.0]:
				for sz:float in [-1.0,1.0]:
					var start:Vector3=Vector3(center.x+sx*(half.x*0.68+0.09),bottom,center.y+sz*(half.y-0.32))
					var finish:Vector3=Vector3(center.x+sx*(half.x-0.32),bottom,center.y+sz*(half.y*0.68+0.09))
					var along:Vector3=finish-start
					var normal:Vector3=Vector3(-sx*absf(along.z),0.0,-sz*absf(along.x)).normalized()
					panels.append([[start,finish,finish+rise,start+rise],normal])
					var width:float=0.14/along.length()
					var inlay:Vector3=normal*0.012
					var low_left:Vector3=start.lerp(finish,0.14)+inlay
					var low_right:Vector3=start.lerp(finish,0.14+width)+inlay
					var high_right:Vector3=start.lerp(finish,0.86)+rise+inlay
					var high_left:Vector3=start.lerp(finish,0.86-width)+rise+inlay
					bands.append([[low_left,low_right,high_right,high_left],normal])
	_mesh(g,"core009_corner_steel",panels,"steel")
	_mesh(g,"core009_corner_bronze",bands,"bronze")

static func _lining(g,b:Dictionary)->void:
	var hoist:float=g.bk_hoist(b.d)
	var bottom:float=_y(1)
	var top:float=_y(30)
	var height:float=top-bottom
	var middle:float=(bottom+top)*.5
	for side:float in [-1.0,1.0]:
		g.box(Vector3(side*1.88,middle,hoist),Vector3(.14,height,3.84),"oxide")
		g.box(Vector3(side*1.9325,middle,hoist-1.9225),Vector3(.085,height-.04,.085),"bronze")
	g.box(Vector3(0.0,middle,hoist-1.87),Vector3(3.80,height-.02,.14),"oxide")
	var face:float=hoist-1.94
	var low:float=bottom+.03
	var high:float=top-.03
	var oxide:Array=[]
	var bronze:Array=[]
	var shoulder:Array[Vector2]=[Vector2(-1.62,0.0),Vector2(-1.42,.12),Vector2(-.92,.12),Vector2(-.78,.055),Vector2(-.58,.055),Vector2(-.46,0.0)]
	var mirrored:Array[Vector2]=[]
	for i:int in range(shoulder.size()-1,-1,-1):
		mirrored.append(Vector2(-shoulder[i].x,shoulder[i].y))
	var insert:Array[Vector2]=[Vector2(-.17,0.0),Vector2(-.09,.07),Vector2(.09,.07),Vector2(.17,0.0)]
	for profile:Array[Vector2] in [shoulder,mirrored,insert]:
		for i:int in range(profile.size()-1):
			var p:Vector2=profile[i]
			var q:Vector2=profile[i+1]
			var quad:Array=[Vector3(p.x,low,face-p.y),Vector3(q.x,low,face-q.y),Vector3(q.x,high,face-q.y),Vector3(p.x,high,face-p.y)]
			var normal:Vector3=Vector3(p.y-q.y,0.0,p.x-q.x).normalized()
			if profile==insert:
				bronze.append([quad,normal])
			else:
				oxide.append([quad,normal])
	_mesh(g,"core009_lining_relief",oxide,"oxide")
	_mesh(g,"core009_lining_insert",bronze,"bronze")

static func _lintels(g,b:Dictionary)->void:
	var bronze:Array=[]
	var warm:Array=[]
	for section:Array in sections(b):
		var first:int=section[0]
		var last:int=section[1]
		var half:Vector2=section[2]
		var centre:Vector2=section[3]
		for level:int in range(first,last+1):
			for side:float in [-1.0,1.0]:
				var width:float=0.64 if side<0.0 else 0.48
				var x:float=centre.x+side*half.x*0.49
				if absf(x)<2.8:
					x=2.8 if x>=0.0 else -2.8
				if absf(x-centre.x)+width*0.5>half.x*0.68:
					continue
				var z0:float=centre.y-half.y+0.82
				var z1:float=centre.y+half.y-0.82
				var low:float=_y(level)+5.8
				var high:float=_y(level)+6.12
				var fold:float=0.11 if side<0.0 else 0.07
				var x0:float=x-width*0.5
				var x1:float=x+width*0.5
				var a:float=x0+fold
				var d:float=x1-fold
				var s0:float=x+side*0.055-0.035
				var s1:float=s0+0.07
				bronze.append([[Vector3(x0,high,z0),Vector3(x0,high,z1),Vector3(a,low,z1),Vector3(a,low,z0)],Vector3(low-high,-fold,0.0).normalized()])
				bronze.append([[Vector3(x1,high,z1),Vector3(x1,high,z0),Vector3(d,low,z0),Vector3(d,low,z1)],Vector3(high-low,-fold,0.0).normalized()])
				for strip:Vector2 in [Vector2(a,s0),Vector2(s1,d)]:
					bronze.append([[Vector3(strip.x,low,z1),Vector3(strip.y,low,z1),Vector3(strip.y,low,z0),Vector3(strip.x,low,z0)],Vector3.DOWN])
				warm.append([[Vector3(s0,low,z1),Vector3(s1,low,z1),Vector3(s1,low,z0),Vector3(s0,low,z0)],Vector3.DOWN])
	_mesh(g,"core009_lintel_bronze",bronze,"bk_bronze")
	_mesh(g,"core009_lintel_warm",warm,"bk_warm")

static func _oxide(g)->String:
	if not g.mats.has("c9_oxide"):g.plain("c9_oxide","67665d",.85,.1)
	return "c9_oxide"

## A solid head set off to one side of the top body, cut at 50 degrees.
