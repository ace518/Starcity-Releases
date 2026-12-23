extends RefCounted
## Building 009 ground floor: the mess (SC-009-MESS, Sonnet 4), from BRIEF-009 r4.
## Building-local metres, +z out through the door, floor y 0, the game's ceiling slab underside 4.96.
## draw(g,b) geometry and lamp bodies | lights(g,b) one real light per listed lamp | blocks(b) ground boxes as walls(b).
## Nothing here is drawn above 0.75 m in front of the windows (z > 16.6) except thin lamp posts between holes.

const CEIL:=4.96
const SOFFIT:=3.0
const X0:=7.2            # west face of the dining room
const RX:=20.96          # east lining face
const ZB:=3.0            # back face of the dining room
const ZA:=-2.1           # back wall of the servery
const NEAR:=16.6         # nothing tall beyond this z
# nine dining groups on a square grid: 1.7 m clear between columns, 1.6 m between rows
const COLS:=[10.9,14.1,17.3]
const ROWS:=[7.2,10.5,13.8]
const TL:=1.5
const TW:=.8
const SEAT_D:=.45
const COUNTER_X:=[7.4,15.8]
const COUNTER_Z:=[.05,.85]
# [position, colour, energy, range]: each sits just under or beside a drawn lamp
const LIGHTS:=[
	[Vector3(12.3,4.62,8.85),"ffd3a0",1.7,6.8],[Vector3(15.9,4.62,8.6),"ffdcb0",1.45,6.5],
	[Vector3(12.2,4.62,11.65),"ffcf99",1.4,4.95],[Vector3(16.1,4.62,11.6),"ffd6a6",1.15,4.95],
	[Vector3(9.6,2.62,.4),"ffd29c",1.25,4.6],[Vector3(13.6,2.62,.4),"ffcc92",.95,4.3],
	[Vector3(20.6,2.6,12.4),"ffc486",.9,4.2],[Vector3(6.55,2.75,7.0),"ffd9b0",.55,4.0]]
static func _mats(g)->void:
	if g.mats.has("c9m_wall"):return
	for m in [["c9m_wall","657a78",.72,.05],["c9m_wall2","4b5e60",.7,.08],["c9m_frame","43302a",.45,.25],
			["c9m_bronze","8d6c47",.35,.7],["c9m_metal","58626a",.32,.8],["c9m_top","ddd6c6",.28,.1],
			["c9m_seat","8a432c",.62,.0],["c9m_dark","171c21",.4,.3],["c9m_inlay","a4865c",.4,.55],
			["c9m_ware","eef0ec",.2,.0],["c9m_green","55704c",.8,.0],["c9m_ceil","3d4a4d",.85,.0]]:
		g.plain(m[0],m[1],m[2],m[3])
	g.glow("c9m_lamp","ffd7a2",1.7)
	g.glow("c9m_panel","ffeed2",1.25)
	g.glow("c9m_screen","b9d9d2",.45)

## Axis box from two opposite corners.
static func _b(g,x0:float,y0:float,z0:float,x1:float,y1:float,z1:float,mat:String)->void:
	g.box(Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),mat,0.,0)

static func _bev(g,x0:float,y0:float,z0:float,x1:float,y1:float,z1:float,mat:String)->void:
	g.slab(Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),mat)

static func draw(g,_b_data:Dictionary)->void:
	_mats(g)
	_floor(g)
	_walls(g)
	_dining(g)
	_banquette(g)
	_servery(g)
	_lamps(g)

static func lights(g,_b_data:Dictionary)->void:
	for l in LIGHTS:g.light(l[0],l[1],l[2],l[3])

# ------------------------------------------------------------------ floor inlay
static func _floor(g)->void:
	var c:=Vector3(14.1,.013,10.5)
	for ring in [[2.35,.07],[5.75,.1],[6.05,.04]]:
		var n:=48
		for j in n:
			var a:=TAU*j/n
			var e:=TAU*(j+1)/n
			var p:Vector3=c+Vector3(cos(a),0,sin(a))*float(ring[0])
			var q:Vector3=c+Vector3(cos(e),0,sin(e))*float(ring[0])
			g.stick(p,q,ring[1],.008,"c9m_inlay",0,Vector3.UP)
	for j in 8:
		var a:=TAU*(j+.5)/8.
		var d:=Vector3(cos(a),0,sin(a))
		g.stick(c+d*2.4,c+d*5.7,.05,.008,"c9m_inlay",0,Vector3.UP)
	g.stick(Vector3(1.9,.013,13.0),Vector3(8.3,.013,13.0),.12,.008,"c9m_inlay",0,Vector3.UP)     # one line from the foyer

# ------------------------------------------------------------------ partitions
## A wall panel run with plinth, rail, cap and posts. a to e along the floor, facing +out.
static func _panelled(g,a:Vector3,e:Vector3,out:Vector3,high:float)->void:
	var span:=a.distance_to(e)
	var along:=(e-a)/span
	var n:=maxi(1,roundi(span/1.6))
	for y in [[.08,.16,.05,"c9m_dark"],[1.05,.06,.045,"c9m_bronze"],[high-.12,.14,.05,"c9m_frame"]]:
		if y[0]<high:g.stick(a+Vector3.UP*y[0]+out*y[2]*.5,e+Vector3.UP*y[0]+out*y[2]*.5,y[1],y[2],y[3],0,out)
	for i in n+1:
		var p:=a+along*clampf(span*i/n,.06,span-.06)+out*.03
		g.stick(p,p+Vector3.UP*high,.1,.06,"c9m_frame",0,out)

static func _walls(g)->void:
	# west side: two piers either side of the 6.7 m opening, a header over it, and the foyer ceiling
	for z in [[4.6,9.2],[15.9,NEAR]]:
		_b(g,6.9,0,z[0],X0,CEIL,z[1],"c9m_wall")
		if z[1]-z[0]>1.:
			_panelled(g,Vector3(X0,0,z[0]),Vector3(X0,0,z[1]),Vector3.RIGHT,CEIL)
			_panelled(g,Vector3(6.9,0,z[0]),Vector3(6.9,0,z[1]),Vector3.LEFT,SOFFIT)
	_b(g,6.9,SOFFIT,9.2,X0,CEIL,15.9,"c9m_wall2")
	_b(g,7.18,SOFFIT-.03,9.2,7.24,SOFFIT+.09,15.9,"c9m_bronze")
	for z in [9.2,15.9]:_b(g,6.86,0,z-.06,7.24,SOFFIT,z+.06,"c9m_frame")
	_b(g,2.4,SOFFIT,3.0,6.9,SOFFIT+.04,NEAR,"c9m_ceil")
	_b(g,2.4,SOFFIT+.04,3.0,2.45,CEIL,NEAR,"c9m_wall2")
	# chamfer at the back corner of the dining room
	g.box(Vector3(X0+.71,CEIL*.5,3.71),Vector3(2.263,CEIL,.25),"c9m_wall",PI*.25,0)
	_b(g,6.8,0,2.7,8.8,SOFFIT,ZB,"c9m_wall")
	# back face: waist wall with a counter ledge, open above to the servery, header over everything
	_b(g,8.8,0,2.7,15.2,1.05,ZB,"c9m_wall")
	_bev(g,8.75,1.05,2.66,15.25,1.11,3.06,"c9m_top")
	_panelled(g,Vector3(8.8,0,ZB),Vector3(15.2,0,ZB),Vector3.BACK,1.05)
	_b(g,6.8,SOFFIT,2.7,18.8,CEIL,ZB,"c9m_wall2")
	_b(g,8.8,SOFFIT-.04,2.96,18.8,SOFFIT+.1,3.04,"c9m_bronze")
	for x in [8.8,15.2,18.4]:_b(g,x-.07,0,2.68,x+.07,SOFFIT,3.05,"c9m_frame")
	_b(g,18.4,0,2.7,18.8,SOFFIT,ZB,"c9m_wall")
	# tray return facet, 1.6 m hatch in the middle of the 3.05 m face
	var ha:=Vector3(18.8,0,3.0)
	var hb:=Vector3(RX,0,5.16)
	var t:=(hb-ha).normalized()
	var back:=Vector3(1,0,-1).normalized()*.12
	var span:=ha.distance_to(hb)
	var side:=(span-1.6)*.5
	for s in [[0.,side,0.,CEIL],[span-side,span,0.,CEIL],[side,span-side,0.,.95],[side,span-side,1.55,CEIL]]:
		var mid:Vector3=ha+t*((float(s[0])+float(s[1]))*.5)+back+Vector3.UP*((float(s[2])+float(s[3]))*.5)
		g.box(mid,Vector3(s[1]-s[0],s[3]-s[2],.24),"c9m_wall",-PI*.25,0)
	var hm:=ha+t*(span*.5)
	for y in [.95,1.55]:g.box(hm+Vector3.UP*y,Vector3(1.7,.06,.3),"c9m_bronze",-PI*.25,0)
	for s in [-.82,.82]:g.box(hm+t*s+Vector3.UP*1.25,Vector3(.07,.62,.3),"c9m_bronze",-PI*.25,0)
	g.box(hm+back*2.4+Vector3.UP*1.25,Vector3(1.6,.6,.04),"c9m_dark",-PI*.25,0)
	g.box(hm+back*.3+Vector3.UP*1.01,Vector3(.5,.04,.34),"c9m_ware",-PI*.25,0)       # a returned tray
	g.box(hm+Vector3.UP*1.66-back*.15,Vector3(1.3,.05,.06),"c9m_lamp",-PI*.25,0)     # strip so the hatch is not a black hole
	# east lining and its lit lattice screen
	_b(g,RX,0,5.16,RX+.12,CEIL,NEAR,"c9m_wall")
	_b(g,RX,0,5.1,21.96,CEIL,5.2,"c9m_wall2")
	_panelled(g,Vector3(RX,0,12.3),Vector3(RX,0,NEAR),Vector3.LEFT,CEIL)
	_b(g,RX-.02,.9,6.0,RX,4.6,12.2,"c9m_screen")
	for i in 7:
		var z:=6.0+6.2*i/6.
		var y:=.9+3.7*i/6.
		_b(g,RX-.1,.86,z-.04,RX-.02,4.64,z+.04,"c9m_frame")
		_b(g,RX-.09,y-.035,6.0,RX-.02,y+.035,12.2,"c9m_frame")
	_bev(g,RX-.24,.62,5.9,RX,.86,12.3,"c9m_wall2")
	# servery side and back walls
	_b(g,4.35,0,ZA,4.6,SOFFIT,2.7,"c9m_wall")
	_b(g,4.35,0,2.7,4.6,SOFFIT,ZB,"c9m_frame")
	_b(g,18.8,0,ZA,19.05,SOFFIT,2.7,"c9m_wall")
	_b(g,4.35,0,ZA-.25,19.05,SOFFIT,ZA,"c9m_wall2")
	_b(g,4.35,SOFFIT,ZA-.25,19.05,SOFFIT+.04,2.7,"c9m_ceil")
	# lift side: a wall with the 1.6 m staff door, and the foyer's left bay wall
	for z in [[-4.9,-4.1],[-2.5,2.7]]:_b(g,2.4,0,z[0],2.65,CEIL,z[1],"c9m_wall")
	_b(g,2.4,2.4,-4.1,2.65,CEIL,-2.5,"c9m_wall2")
	_panelled(g,Vector3(2.4,0,-2.4),Vector3(2.4,0,2.7),Vector3.LEFT,SOFFIT)
	for z in [-4.16,-2.44]:_b(g,2.36,0,z-.06,2.69,2.46,z+.06,"c9m_frame")
	_b(g,2.36,2.4,-4.22,2.69,2.52,-2.38,"c9m_bronze")
	_b(g,2.0,0,-5.2,2.4,CEIL,-4.9,"c9m_wall2")
	_b(g,-2.4,0,-5.2,-2.0,CEIL,-4.9,"c9m_wall2")
	_b(g,-2.7,0,-5.2,-2.4,CEIL,NEAR,"c9m_wall")
	_panelled(g,Vector3(-2.4,0,-4.9),Vector3(-2.4,0,NEAR),Vector3.RIGHT,CEIL)

# ------------------------------------------------------------------ dining
static func _dining(g)->void:
	for i in COLS.size():
		for j in ROWS.size():
			_table(g,COLS[i],ROWS[j],i*3+j)

static func _table(g,x:float,z:float,n:int)->void:
	_bev(g,x-TL*.5,.71,z-TW*.5,x+TL*.5,.765,z+TW*.5,"c9m_top")
	_b(g,x-TL*.5+.05,.66,z-TW*.5+.05,x+TL*.5-.05,.71,z+TW*.5-.05,"c9m_bronze")
	for s in [-1.,1.]:
		_b(g,x+s*.52-.045,.04,z-.09,x+s*.52+.045,.66,z+.09,"c9m_metal")
		_bev(g,x+s*.52-.08,0,z-.3,x+s*.52+.08,.05,z+.3,"c9m_dark")
	_b(g,x-.52,.2,z-.025,x+.52,.25,z+.025,"c9m_metal")
	for a in [-.38,.38]:
		for c in [-1.,1.]:
			_chair(g,x+a,z+c*(TW*.5+SEAT_D*.5),c)
			# a place setting in front of every other chair
			if (n+int(a>0)+int(c>0))%2==0:
				_b(g,x+a-.17,.765,z+c*.21-.11,x+a+.17,.777,z+c*.21+.11,"c9m_metal")
				g.box(Vector3(x+a-.04,.787,z+c*.21),Vector3(.17,.02,.17),"c9m_ware",PI*.25,0)
				_b(g,x+a+.09,.777,z+c*.18-.035,x+a+.16,.87,z+c*.18+.035,"c9m_ware")
	_b(g,x-.09,.765,z-.09,x+.09,.9,z+.09,"c9m_bronze")          # condiment caddy
	_b(g,x-.05,.9,z-.05,x+.05,.99,z+.05,"c9m_green")

## A chair at (x,z) whose back is on the `back` side (-1 or 1 in z).
static func _chair(g,x:float,z:float,back:float)->void:
	_bev(g,x-.22,.42,z-.21,x+.22,.475,z+.21,"c9m_frame")
	g.pad(Vector3(x,.495,z-back*.01),Vector3(.38,.05,.36),"c9m_seat")
	for sx in [-.18,.18]:
		_b(g,x+sx-.02,0,z-back*.17-.02,x+sx+.02,.42,z-back*.17+.02,"c9m_metal")
		g.stick(Vector3(x+sx,0,z+back*.17),Vector3(x+sx,.9,z+back*.23),.04,.04,"c9m_metal",0)
	g.pad(Vector3(x,.72,z+back*.205),Vector3(.38,.2,.05),"c9m_seat")
	_bev(g,x-.21,.84,z+back*.225-.025,x+.21,.9,z+back*.225+.025,"c9m_bronze")

static func _banquette(g)->void:
	var z0:=12.7
	var z1:=16.3
	_b(g,20.2,0,z0,RX,.14,z1,"c9m_dark")
	_bev(g,20.16,.14,z0,RX,.34,z1,"c9m_frame")
	for k in 3:
		var a:=z0+.04+k*(z1-z0-.08)/3.
		var e:=a+(z1-z0-.08)/3.-.04
		g.pad(Vector3(20.49,.41,(a+e)*.5),Vector3(.62,.14,e-a),"c9m_seat")
		g.pad(Vector3(20.82,.76,(a+e)*.5),Vector3(.2,.5,e-a),"c9m_seat")
	_b(g,20.82,1.0,z0,RX,1.08,z1,"c9m_bronze")
	for z in [z0,z1]:_bev(g,20.16,0,z-.05,RX,.62,z+.05,"c9m_frame")

# ------------------------------------------------------------------ servery
static func _servery(g)->void:
	var x0:float=COUNTER_X[0]
	var x1:float=COUNTER_X[1]
	var z0:float=COUNTER_Z[0]
	var z1:float=COUNTER_Z[1]
	_b(g,x0+.06,0,z0+.12,x1-.06,.1,z1-.12,"c9m_dark")                       # toe space
	_b(g,x0,.1,z0+.04,x1,.86,z1-.06,"c9m_frame")
	_bev(g,x0-.08,.86,z0-.02,x1+.08,.92,z1,"c9m_top")
	var n:=5
	var w:=(x1-x0)/n
	for i in n:
		var a:=x0+i*w
		_b(g,a+.1,.22,z1-.06,a+w-.1,.74,z1-.035,"c9m_wall2")              # front panel
		_b(g,a+.16,.46,z1-.035,a+w-.16,.5,z1-.02,"c9m_bronze")
		_b(g,a+w*.5-.025,.22,z0+.015,a+w*.5+.025,.8,z0+.04,"c9m_metal")    # staff-side doors
	# tray slide on the queue side
	for dz in [.04,.1,.16]:_b(g,x0,.8,z1+dz-.012,x1,.824,z1+dz+.012,"c9m_metal")
	for i in 7:
		var x:=x0+.1+i*(x1-x0-.2)/6.
		_b(g,x-.015,.78,z1-.06,x+.015,.8,z1+.17,"c9m_metal")
	# trays, hot wells with lids, a drinks urn, cups, bread
	for i in 5:_b(g,x0+.15,.92+i*.022,.2,x0+.6,.936+i*.022,.55,"c9m_metal")
	for i in 4:
		var x:=9.0+i*.95
		_b(g,x-.36,.92,.14,x+.36,.98,.62,"c9m_metal")
		_b(g,x-.31,.965,.19,x+.31,.99,.57,["c9m_green","c9m_seat","c9m_inlay","c9m_top"][i])
		g.stick(Vector3(x-.4,1.42,.38),Vector3(x+.4,1.42,.38),.05,.2,"c9m_bronze",0)
		for s in [-.38,.38]:_b(g,x+s-.012,.92,.37,x+s+.012,1.42,.39,"c9m_metal")
	for x in [13.3,13.75]:
		_b(g,x-.15,.92,.2,x+.15,1.42,.5,"c9m_metal")
		_b(g,x-.11,1.42,.24,x+.11,1.48,.46,"c9m_dark")
		_b(g,x-.02,1.02,.5,x+.02,1.07,.58,"c9m_bronze")
	for i in 6:
		for k in 2:_b(g,14.3+i*.13-.04,.92,.3+k*.18-.04,14.3+i*.13+.04,1.02,.3+k*.18+.04,"c9m_ware")
	_bev(g,15.15,.92,.16,15.7,1.02,.6,"c9m_inlay")
	# back line against the wall: cold store, range with hood, sink, shelves of ware
	var bz:=ZA+.55
	for r in [[5.0,6.2,2.2,"c9m_metal"],[6.3,7.5,2.2,"c9m_metal"],[7.7,9.6,.9,"c9m_frame"],
			[9.7,11.7,.9,"c9m_dark"],[11.8,13.8,.9,"c9m_frame"],[13.9,16.4,.9,"c9m_frame"],[16.5,18.6,1.9,"c9m_wall"]]:
		_bev(g,r[0],.08,ZA,r[1],r[2],bz,r[3])
		_b(g,r[0]+.05,0,ZA+.05,r[1]-.05,.08,bz-.08,"c9m_dark")
		if r[2]<1.:_bev(g,r[0]-.02,.9,ZA,r[1]+.02,.94,bz,"c9m_top")
		_b(g,(r[0]+r[1])*.5-.012,.14,bz,(r[0]+r[1])*.5+.012,r[2]-.08,bz+.008,"c9m_dark")
		for s in [-.09,.09]:_b(g,(r[0]+r[1])*.5+s-.015,r[2]*.55,bz,(r[0]+r[1])*.5+s+.015,r[2]*.55+.22,bz+.03,"c9m_bronze")
	for x in [10.05,10.55,11.05]:
		_b(g,x-.18,.94,ZA+.1,x+.18,.955,ZA+.46,"c9m_metal")
		_b(g,x-.11,.955,ZA+.17,x+.11,1.14,ZA+.39,"c9m_metal")
	_bev(g,9.7,2.05,ZA,11.7,2.3,bz,"c9m_metal")
	_b(g,10.45,2.3,ZA,10.95,SOFFIT,ZA+.3,"c9m_metal")
	_b(g,12.3,.945,ZA+.08,13.3,.955,ZA+.48,"c9m_dark")                        # sink
	g.stick(Vector3(12.8,.94,ZA+.06),Vector3(12.8,1.3,ZA+.06),.04,.04,"c9m_metal",0)
	g.stick(Vector3(12.8,1.3,ZA+.06),Vector3(12.8,1.28,ZA+.3),.035,.035,"c9m_metal",0)
	for y in [1.45,1.95]:
		_b(g,13.9,y,ZA,16.4,y+.04,ZA+.3,"c9m_bronze")
		for i in 9:_b(g,14.02+i*.27,y+.04,ZA+.06,14.2+i*.27,y+(.1 if i%3 else .26),ZA+.24,"c9m_ware")
		_b(g,7.7,y,ZA,9.6,y+.04,ZA+.3,"c9m_bronze")
		for i in 5:_b(g,7.8+i*.37,y+.04,ZA+.05,8.06+i*.37,y+.3,ZA+.26,["c9m_metal","c9m_inlay"][i%2])
	_b(g,7.7,1.02,ZA,16.4,1.4,ZA+.015,"c9m_wall")                              # splash panel

# ------------------------------------------------------------------ lamp bodies
static func _lamps(g)->void:
	# four shaped ceiling panels, one over each light in the dining room
	for x in [12.5,15.7]:
		for z in [8.85,12.15]:
			_b(g,x-.95,CEIL-.09,z-.6,x+.95,CEIL,z+.6,"c9m_frame")
			_b(g,x-.8,CEIL-.115,z-.45,x+.8,CEIL-.09,z+.45,"c9m_panel")
			for s in [-.27,.27]:_b(g,x+s-.015,CEIL-.125,z-.45,x+s+.015,CEIL-.115,z+.45,"c9m_frame")
	# trough over the counter, hung from the servery soffit
	_b(g,7.6,2.9,.3,15.6,3.0,.5,"c9m_bronze")
	_b(g,7.68,2.875,.33,15.52,2.9,.47,"c9m_lamp")
	# columns at the opening and by the screen
	for z in [9.28,15.82]:_column(g,X0+.08,z,.4,2.9,Vector3.RIGHT)
	for z in [5.8,12.4]:_column(g,RX-.07,z,.9,4.4,Vector3.LEFT)
	_column(g,RX-.07,14.5,2.2,2.9,Vector3.LEFT)
	# glow line under the foyer ceiling, both sides of the opening
	for z in [[4.6,9.2],[15.9,16.5]]:_b(g,6.84,2.9,z[0],6.9,2.97,z[1],"c9m_lamp")

static func _column(g,x:float,z:float,y0:float,y1:float,face:Vector3)->void:
	g.box(Vector3(x,(y0+y1)*.5,z),Vector3(.09,y1-y0,.16),"c9m_frame",0.,0)
	g.box(Vector3(x,(y0+y1)*.5,z)+face*.05,Vector3(.025,y1-y0-.14,.08),"c9m_lamp",0.,0)

# ------------------------------------------------------------------ collision
static func _r(x0:float,z0:float,x1:float,z1:float,h:float,a:=0.)->Array:
	return [Vector3((x0+x1)*.5,0,(z0+z1)*.5),x1-x0,z1-z0,h,a]

## Rows are [centre, size_x, size_z, height, angle]; pass the angle to barrier().
static func blocks(_b_data:Dictionary)->Array:
	var out:=[
		_r(6.9,4.6,X0,9.2,CEIL),_r(6.9,15.9,X0,NEAR,CEIL),_r(6.8,2.7,8.8,ZB,SOFFIT),_r(8.8,2.66,15.25,3.06,1.11),
		_r(18.4,2.7,18.8,ZB,SOFFIT),_r(RX-.24,5.1,21.96,NEAR,CEIL),
		_r(4.35,ZA,4.6,ZB,SOFFIT),_r(18.8,ZA,19.05,2.7,SOFFIT),_r(4.35,ZA-.25,19.05,ZA,SOFFIT),
		_r(2.4,-4.9,2.65,-4.1,CEIL),_r(2.4,-2.5,2.65,2.7,CEIL),_r(2.0,-5.2,2.4,-4.9,CEIL),_r(-2.4,-5.2,-2.0,-4.9,CEIL),_r(-2.7,-5.2,-2.4,NEAR,CEIL),
		_r(COUNTER_X[0]-.08,COUNTER_Z[0]-.02,COUNTER_X[1]+.08,COUNTER_Z[1]+.17,1.5),
		_r(5.0,ZA,18.6,ZA+.55,2.2),_r(20.16,12.65,RX,16.35,1.1)]
	out.append([Vector3(X0+.71,0,3.71),2.263,.25,CEIL,PI*.25])                     # back corner chamfer
	out.append([Vector3(19.96,0,4.16),3.05,.3,CEIL,-PI*.25])                        # tray return facet
	for x in COLS:
		for z in ROWS:out.append(_r(x-TL*.5,z-TW*.5-SEAT_D-.05,x+TL*.5,z+TW*.5+SEAT_D+.05,.92))
	return out
