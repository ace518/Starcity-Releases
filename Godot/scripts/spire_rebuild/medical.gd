extends RefCounted
## Gate-level medical: reception, triage and recovery, east of the gate hall (SC spire rebuild, Sonnet 4).
## World metres. The room floor is the gate floor; the hall is west of it. The deck infirmary ward is left as it is.

const Y:=291.3
const X0:=23.0
const X1:=37.0
const Z0:=-32.0
const Z1:=-17.0
const H:=4.2
const DOOR_Z:=-25.0
const DOOR_W:=2.4
const DOOR_H:=2.8

static func room()->Dictionary:
	return {"y":Y,"height":H,
		"poly":PackedVector2Array([Vector2(X0,Z0),Vector2(X1,Z0),Vector2(X1,Z1),Vector2(X0,Z1)]),
		"doors":[{"at":Vector3(X0,Y,DOOR_Z),"yaw":-PI*.5,"width":DOOR_W}]}

static func replaces()->Array:
	return []      # the deck ward ("infirmary", habitat.medical) keeps its beds and its scan

## Walking height inside the room, NAN elsewhere (same shape as circulation.surface).
static func surface(p:Vector3)->float:
	if p.x>=X0 and p.x<=X1 and p.z>=Z0 and p.z<=Z1 and p.y>Y-1.5 and p.y<Y+H:return Y
	return NAN

static func build(g)->void:
	var w:=X1-X0
	var d:=Z1-Z0
	g.start("Gate medical • reception and recovery",Vector3((X0+X1)*.5,Y,(Z0+Z1)*.5))
	var hx:=w*.5
	var hz:=d*.5
	var door:=DOOR_Z-(Z0+Z1)*.5
	# warm brown matte metal deck, with a darker tone of it for the border and plate seams
	if not g.mats.has("med_deck"):g.plain("med_deck","5c4333",.68,.35)
	if not g.mats.has("med_deck_edge"):g.plain("med_deck_edge","3b2b21",.72,.35)
	if not g.mats.has("med_trace"):g.glow("med_trace","9fe0cc",.75)
	if not g.mats.has("med_scale"):g.glow("med_scale","8aa6a8",.4)
	if not g.mats.has("med_warm"):g.glow("med_warm","ffd08a",.9)
	if not g.mats.has("j_smoke"):g.glass("j_smoke","242e36",.231,.253)
	_shell(g,hx,hz,door)
	_reception(g,hx,hz,door)
	_triage(g,hx,hz)
	_recovery(g,hx,hz)
	_stores(g,hx,hz)
	_screen(g)
	_ceiling(g)
	_lamps(g)
	g.location("gatemed","Gate medical",Vector3((X0+X1)*.5,Y,(Z0+Z1)*.5),7.4,"Reception, triage and recovery beside the gate hall",4)
	g.flush()

static func _box(g,x0:float,y0:float,z0:float,x1:float,y1:float,z1:float,mat:String)->void:
	g.box(Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),mat,0.,0)

## A solid wall piece that blocks exactly what it shows.
static func _wall(g,x0:float,z0:float,x1:float,z1:float,y1:float,mat:String)->void:
	_box(g,x0,0,z0,x1,y1,z1,mat)
	g.barrier(Vector3((x0+x1)*.5,0,(z0+z1)*.5),x1-x0,z1-z0,0.,false,y1)

static func _shell(g,hx:float,hz:float,door:float)->void:
	var t:=.3
	_box(g,-hx,-.3,-hz,hx,0,hz,"med_deck")
	# the darker deck tone only as a border
	var i0:=hx-t
	var j0:=hz-t
	for z in [[-j0,-j0+.45],[j0-.45,j0]]:_box(g,-i0,0,z[0],i0,.003,z[1],"med_deck_edge")
	for x in [[-i0,-i0+.45],[i0-.45,i0]]:_box(g,x[0],0,-j0+.45,x[1],.003,j0-.45,"med_deck_edge")
	# four plate seams across the deck, inside the border
	for z in [-5.6,-2.2,1.9,5.6]:_box(g,-i0+.45,0,z-.008,i0-.45,.002,z+.008,"med_deck_edge")
	_box(g,-hx,H,-hz,hx,H+.25,hz,"a_plinth")
	# west wall with the door from the hall
	var a:=door-DOOR_W*.5
	var e:=door+DOOR_W*.5
	_wall(g,-hx,-hz,-hx+t,a,H,"a_wall")
	_wall(g,-hx,e,-hx+t,hz,H,"a_wall")
	_box(g,-hx,DOOR_H,a,-hx+t,H,e,"a_wall")
	for z in [a-.09,e+.09]:_box(g,-hx-.06,0,z-.09,-hx+t+.06,DOOR_H+.1,z+.09,"a_column")
	_box(g,-hx-.06,DOOR_H,a-.18,-hx+t+.06,DOOR_H+.2,e+.18,"a_column")
	for f in [-hx-.07,-hx+t+.07]:_box(g,f-.012,DOOR_H+.28,door-.5,f+.012,DOOR_H+.36,door+.5,"mint")
	# north wall solid; east and south look out to the sky between deep piers
	_wall(g,-hx+t,-hz,hx-t,-hz+t,H,"a_wall")
	_glazed(g,Vector3(hx-t*.5,0,-hz),Vector3(hx-t*.5,0,hz),5,Vector3.LEFT)
	_glazed(g,Vector3(-hx+t,0,hz-t*.5),Vector3(hx-t,0,hz-t*.5),4,Vector3.FORWARD)
	# ribs and a low lit band give the two solid walls their depth
	var n:=-hz+t
	for x in [-6.45,-4.3,-2.15,0.]:
		_box(g,x-.09,0,n,x+.09,H,n+.14,"a_column")
		if x<0.:
			_box(g,x+.3,1.15,n,x+1.85,2.75,n+.04,"a_plinth")
			_box(g,x+.3,2.75,n,x+1.85,2.79,n+.07,"a_frost")
	var west:=-hx+t
	for z in [-7.05,-4.6,.95,4.85,6.95]:_box(g,west,0,z-.09,west+.14,H,z+.09,"a_column")
	_box(g,west,3.15,-hz+t,west+.04,3.27,hz-t,"bronze")
	# skirting, head rail and floor guide from the door to the triage and recovery aisle
	for z in [-hz+t+.02]:
		_box(g,-hx+t,0,z-.02,hx-t,.16,z+.02,"ebony")
		_box(g,-hx+t,3.15,z-.02,hx-t,3.27,z+.04,"bronze")
	# thin unlit inlays: door to the aisle, a spur to the desk and one to the foot of each bed
	_box(g,-hx+t,.003,door-.025,1.4,.006,door+.025,"sage")
	_box(g,-3.425,.003,-3.86,-3.375,.006,door,"sage")
	_box(g,1.375,.003,-4.6,1.425,.006,3.2,"sage")
	for z in [-4.6,-.7,3.2]:_box(g,1.4,.003,z-.025,3.36,.006,z+.025,"sage")

static func _glazed(g,a:Vector3,e:Vector3,n:int,into:Vector3)->void:
	var along:=(e-a)/float(n)
	var across:=into*.15
	var alongx:=absf(along.x)>absf(along.z)
	var size:=func(length:float,high:float,thick:float)->Vector3:
		return Vector3(length,high,thick) if alongx else Vector3(thick,high,length)
	var mid:=(a+e)*.5
	var span:=a.distance_to(e)
	g.box(mid+Vector3.UP*.45,size.call(span,.9,.3),"a_wall",0.,0)
	g.box(mid+Vector3.UP*.93+across*.3,size.call(span,.07,.42),"ivory",0.,0)
	g.box(mid+Vector3.UP*(H+3.3)*.5,size.call(span,H-3.3,.3),"a_wall",0.,0)
	g.box(mid+Vector3.UP*2.1,size.call(span,2.4,.025),"a_clear",0.,0)
	g.barrier(mid,size.call(span,1.,.3).x,size.call(span,1.,.3).z,0.,false,H)
	for i in n+1:
		var p:=a+along*float(i)
		p=a+(e-a).normalized()*clampf(a.distance_to(p),.12,span-.12)
		g.box(p+Vector3.UP*H*.5+across*.6,size.call(.24,H,.48),"a_column",0.,0)

static func _reception(g,hx:float,hz:float,door:float)->void:
	# desk north of the way in, facing the door
	var x:=-3.4
	var z:=-4.3
	_box(g,x-1.6,0,z-.4,x+1.6,1.02,z+.4,"alloy")
	g.slab(Vector3(x,1.07,z),Vector3(3.36,.1,.98),"ivory")
	for i in 4:_box(g,x-1.45+i*.76,.18,z+.4,x-.86+i*.76,.88,z+.425,"oxide")
	_box(g,x-1.6,.93,z+.425,x+1.6,.97,z+.445,"mint")
	g.barrier(Vector3(x,0,z),3.36,.98,0.,false,1.12)
	# two instruments read by staff (-z); the visitor side (+z) is a finished, recessed back
	for s in [-.75,.45]:
		var l:float=x+s
		_box(g,l,1.14,z-.13,l+.56,1.18,z-.07,"alloy")
		_box(g,l,1.46,z-.13,l+.56,1.5,z-.07,"alloy")
		for u in [0.,.525]:_box(g,l+u,1.18,z-.13,l+u+.035,1.46,z-.07,"alloy")
		_box(g,l+.035,1.18,z-.1,l+.525,1.46,z-.088,"ebony")
		_box(g,l+.035,1.18,z-.088,l+.525,1.46,z-.082,"alloy")
		for y in [1.36,1.395]:_box(g,l+.16,y,z-.082,l+.4,y+.012,z-.08,"ebony")
		_box(g,l+.07,1.205,z-.082,l+.082,1.217,z-.08,"med_scale")
		_box(g,l+.035,1.18,z-.116,l+.525,1.46,z-.114,"j_smoke")
		_box(g,l+.2,1.12,z-.15,l+.36,1.14,z-.08,"steel")
	# origins are at the reader's lower left: the reader faces +z, so u runs towards smaller x
	# west: one trend trace over an indexed time scale
	var a:=Vector3(x-.75+.525,1.18,z-.1025)
	_ink(g,a,[Vector2(.05,.11),Vector2(.15,.135),Vector2(.23,.105),Vector2(.33,.19),Vector2(.43,.205)])
	for i in 5:
		var u:float=a.x-.05-i*.095
		_box(g,u-.0025,a.y+.035,z-.105,u+.0025,a.y+(.071 if i==2 else .053),z-.1,"med_scale")
	_box(g,a.x-.436,a.y+.229,z-.105,a.x-.424,a.y+.241,z-.1,"med_warm")
	# east: two crossing traces read against an upright scale
	var b:=Vector3(x+.45+.525,1.18,z-.1025)
	_ink(g,b,[Vector2(.12,.07),Vector2(.27,.15),Vector2(.43,.175)])
	_ink(g,b,[Vector2(.12,.21),Vector2(.27,.185),Vector2(.43,.115)])
	for i in 5:
		var y:float=b.y+.05+i*.045
		_box(g,b.x-(.074 if i==2 else .052),y-.0025,z-.105,b.x-.03,y+.0025,z-.1,"med_scale")
	_box(g,b.x-.47,b.y+.172,z-.105,b.x-.452,b.y+.178,z-.1,"med_warm")
	g.stool(Vector3(x,0,z-1.25),0.,true,"navy")
	# the stool's foot ring hangs 7 cm clear of its base: two spokes carry it from the column
	_box(g,x-.212,.209,z-1.259,x+.212,.227,z-1.241,"brass")
	_box(g,x-.009,.209,z-1.462,x+.009,.227,z-1.038,"brass")
	# waiting bench along the west wall, south of the door
	var bx:=-hx+.75
	_box(g,bx-.34,0,1.2,bx+.34,.4,4.6,"a_column")
	for i in 4:
		g.pad(Vector3(bx+.02,.48,1.62+i*.85),Vector3(.62,.14,.8),"sage")
		g.pad(Vector3(bx-.3,.86,1.62+i*.85),Vector3(.14,.56,.8),"sage")
	g.barrier(Vector3(bx,0,2.9),.72,3.4,0.,false,1.14)
	g.foliage(Vector3(-hx+.9,0,6.4),.34)

## Scanner couch under a ring, its console beside it.

static func _triage(g,hx:float,hz:float)->void:
	var c:=Vector3(-2.3,0,4.2)
	_box(g,c.x-.45,0,c.z-1.0,c.x+.45,.585,c.z+1.0,"alloy")
	g.slab(c+Vector3(0,.66,0),Vector3(1.0,.16,2.7),"ivory")
	g.pad(c+Vector3(0,.8,0),Vector3(.9,.14,2.55),"linen")
	g.pad(c+Vector3(0,.93,-1.02),Vector3(.7,.14,.42),"quilt")
	g.torus(c+Vector3(0,1.16,.15),.98,.15,"ivory",Basis(Vector3.RIGHT,PI*.5),1,48)
	g.torus(c+Vector3(0,1.16,.29),.93,.033,"mint",Basis(Vector3.RIGHT,PI*.5),0,48)
	for s in [-1.,1.]:_box(g,c.x+s*.9-.16,0,c.z-.12,c.x+s*.9+.16,.55,c.z+.42,"steel")
	g.barrier(c,2.3,2.75,0.,false,2.3)
	# console
	var k:=Vector3(-3.9,0,6.75)
	_box(g,k.x-.5,0,k.z-.3,k.x+.5,.92,k.z+.3,"gunmetal")
	g.slab(k+Vector3(0,.98,-.02),Vector3(1.12,.1,.68),"ivory")
	# recessed instrument, face to the couch side (-z)
	_box(g,k.x-.42,1.03,k.z+.195,k.x+.42,1.46,k.z+.22,"ebony")
	_box(g,k.x-.42,1.03,k.z+.16,k.x+.42,1.075,k.z+.195,"ebony")
	_box(g,k.x-.42,1.42,k.z+.16,k.x+.42,1.46,k.z+.195,"ebony")
	for u in [-.42,.38]:_box(g,k.x+u,1.075,k.z+.16,k.x+u+.04,1.42,k.z+.195,"ebony")
	# two separate channels over one indexed scale, behind dim glass
	var o:=Vector3(k.x+.38,1.075,k.z+.1925)
	_ink(g,o,[Vector2(.09,.22),Vector2(.22,.25),Vector2(.31,.215),Vector2(.48,.29),Vector2(.68,.265)])
	_ink(g,o,[Vector2(.09,.1),Vector2(.27,.155),Vector2(.43,.125),Vector2(.68,.17)])
	for i in 5:
		var u:float=o.x-.09-i*.1475
		_box(g,u-.0025,o.y+.03,k.z+.19,u+.0025,o.y+(.066 if i==2 else .048),k.z+.195,"med_scale")
	_box(g,o.x-.721,o.y+.259,k.z+.19,o.x-.709,o.y+.271,k.z+.195,"med_warm")
	_box(g,k.x-.38,1.075,k.z+.177,k.x+.38,1.42,k.z+.179,"j_smoke")
	g.barrier(k,1.12,.68,0.,false,1.46)
	# instrument trolley
	var q:=Vector3(-1.2,0,6.75)
	for y in [.25,.62,.99]:g.slab(q+Vector3(0,y,0),Vector3(.9,.05,.62),"silver")
	for s in [-.4,.4]:
		for r in [-.27,.27]:_box(g,q.x+s-.02,.08,q.z+r-.02,q.x+s+.02,.99,q.z+r+.02,"alloy")
	for i in 4:g.disk(q+Vector3(-.2+.13*i,1.09,0),.04,.16,"mint" if i%2 else "azure",10,0.,2)
	g.barrier(q,.94,.66,0.,false,1.2)

## Makes the instrument materials once and draws one fine trace; pts are (right, up) as the reader sees them.

static func _recovery(g,hx:float,hz:float)->void:
	var x:=hx-2.15
	for i in 3:
		var z:float=-4.6+i*3.9
		g.push(Vector3(x,0,z),-PI*.5)
		g.clinic_bed(Vector3.ZERO,i+1)
		g.pop()
		# bedside: drug stand with a lamp, drip pole
		_box(g,x+1.0,0,z-1.35,x+1.5,.78,z-.85,"oxide")
		g.slab(Vector3(x+1.25,.81,z-1.1),Vector3(.56,.06,.56),"ivory")
		g.disk(Vector3(x+1.25,.99,z-1.1),.09,.3,"a_frost",12,0.,0)
		g.barrier(Vector3(x+1.25,0,z-1.1),.56,.56,0.,false,1.14)
		g.rod(Vector3(x+1.2,0,z+1.0),Vector3(x+1.2,2.1,z+1.0),.022,"alloy")
		g.pad(Vector3(x+1.2,1.86,z+1.0),Vector3(.14,.34,.2),"aqua",0.,0)
	for z in [-2.65,1.25]:
		g.rod(Vector3(hx-3.2,3.0,z),Vector3(hx-.45,3.0,z),.03,"silver")
		for i in 9:_box(g,hx-1.65+i*.14,.3,z-.035+(.03 if i%2 else -.03),hx-1.52+i*.14,2.97,z+.035+(.03 if i%2 else -.03),"linen")
		g.barrier(Vector3(hx-1.03,0,z),1.28,.14,0.,false,2.97)
		for s in [hx-3.2,hx-.45]:g.rod(Vector3(s,3.0,z),Vector3(s,H,z),.02,"silver")

## Drawer wall with glass-fronted cabinets and a wash basin on the north side.
static func _stores(g,hx:float,hz:float)->void:
	var z:=-hz+.3
	for i in 6:
		var x:=.2+i*.95
		_box(g,x,0,z,x+.9,.92,z+.55,"ivory")
		for y in [.3,.6]:
			_box(g,x+.06,y,z+.55,x+.84,y+.015,z+.562,"gunmetal")
			_box(g,x+.33,y+.12,z+.55,x+.57,y+.15,z+.575,"silver")
		_box(g,x,1.65,z,x+.9,2.65,z+.34,"alloy")
		_box(g,x+.06,1.71,z+.34,x+.84,2.59,z+.352,"a_clear")
		for k in 5:g.disk(Vector3(x+.17+.14*k,1.83,z+.2),.05,.18,"mint" if (k+i)%2 else "azure",10,0.,2)
	g.slab(Vector3(3.05,.95,z+.29),Vector3(5.75,.06,.6),"chalk")
	_box(g,1.3,.981,z+.12,1.9,.99,z+.46,"ebony")
	g.rod(Vector3(1.6,.98,z+.06),Vector3(1.6,1.3,z+.06),.022,"silver")
	g.rod(Vector3(1.6,1.3,z+.06),Vector3(1.6,1.28,z+.28),.018,"silver")
	g.barrier(Vector3(3.05,0,z+.29),5.75,.6,0.,false,.98)

## A folding privacy screen between the scanner and the beds.
static func _screen(g)->void:
	var x:=.7
	for i in 3:
		var z0:=2.4+i*1.07
		var z1:=z0+1.02
		_box(g,x-.02,.35,z0+.05,x+.02,1.25,z1-.05,"sage")
		_box(g,x-.015,1.29,z0+.05,x+.015,1.86,z1-.05,"linen")
		for z in [z0+.025,z1-.025]:_box(g,x-.035,.08,z-.025,x+.035,1.9,z+.025,"alloy")
		for y in [.33,1.27,1.88]:_box(g,x-.03,y-.02,z0,x+.03,y+.02,z1,"alloy")
		for z in [z0+.025,z1-.025]:_box(g,x-.22,0,z-.03,x+.22,.06,z+.03,"alloy")
	g.barrier(Vector3(x,0,4.0),.44,3.22,0.,false,1.9)

## A shallow ceiling frame that carries the four fittings.
static func _ceiling(g)->void:
	for z in [-3.0,3.2]:
		_box(g,-4.55,H-.07,z-.62,5.95,H,z-.48,"ivory")
		_box(g,-4.55,H-.07,z+.48,5.95,H,z+.62,"ivory")
	for x in [-4.55,-1.99,3.25,5.81]:
		_box(g,x,H-.07,-3.62,x+.14,H,3.82,"ivory")
		_box(g,x+.055,H-.085,-3.62,x+.085,H-.07,3.82,"bronze")

## Every light sits under a drawn fitting.
static func _lamps(g)->void:
	for p in [Vector3(-3.2,0,-3.0),Vector3(-3.2,0,3.2),Vector3(4.6,0,-3.0),Vector3(4.6,0,3.2)]:
		_box(g,p.x-.9,H-.09,p.z-.45,p.x+.9,H,p.z+.45,"a_column")
		_box(g,p.x-.76,H-.11,p.z-.33,p.x+.76,H-.09,p.z+.33,"a_frost")
		g.light(Vector3(p.x,H-.45,p.z),"cfe4ff",1.6,6.5)

static func _ink(g,o:Vector3,pts:Array)->void:
	for i in pts.size()-1:
		var p:Vector2=pts[i]
		var e:Vector2=pts[i+1]
		g.stick(o+Vector3(-p.x,p.y,0),o+Vector3(-e.x,e.y,0),.006,.005,"med_trace",0)
