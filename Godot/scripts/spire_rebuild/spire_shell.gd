extends RefCounted
## Outside of the central spire above the podium (Sonnet 2). Geometry only: no
## obstacles, places or links. World metres, x,z; north = negative z.
## Twin spine halves round the lift slot |x|<SLOT, two stepped wings north and two
## south of an open waist, four horns. Nothing below Y0, nothing above TOP: the
## existing head (t_wings, t_mast, sm_crown) stands on it unchanged.

const Y0:=44.      # underside of the closed skin; below it only narrow legs and ribs
const TOP:=290.4   # just under the gate floor (291.3)
const SLOT:=3.5    # half width of the lift and spire-floor slot, open north and south
const CZ:=-38.     # spire axis

# spine half: y, half width, depth north of CZ, depth south of CZ. Short rises are
# the steps: shoulder, recessed neck, then the long blocky head under the hall.
const EAST:=[[44.,15.,14.,12.],[68.,19.,17.5,15.5],[84.,19.,17.5,15.5],[150.,14.5,16.,13.5],[170.,14.,15.,13.],[175.,19.,17.,15.],
	[196.,17.5,16.5,14.5],[201.,9.,11.5,9.5],[228.,9.,11.5,9.5],[234.,18.5,19.,13.5],[257.,19.5,19.5,13.5],
	[261.,13.,14.,9.6],[268.,13.,14.,9.6],[272.,17.6,18.,10.4],[284.,17.2,17.,10.4],[290.4,16.8,17.,10.4]]
const WEST:=[[44.,15.,14.,12.],[68.,19.,17.5,15.5],[84.,19.,17.5,15.5],[140.,15.,16.,13.5],[160.,14.,15.,13.],[165.,18.,17.,14.5],
	[182.,16.5,16.,14.],[187.,8.5,11.,9.],[214.,8.5,11.,9.],[220.,16.,17.5,13.],[244.,18.,18.5,13.],
	[249.,11.5,13.,9.6],[265.,11.5,13.,9.6],[271.,17.2,17.5,10.4],[284.,17.2,17.,10.4],[290.4,16.8,17.,10.4]]

const DRUM_FOOT:=[[23.45,-33.],[37.,-33.],[37.,-16.],[23.45,-16.]]
const DRUM_HEAD:=[[23.45,-32.6],[37.4,-32.6],[37.4,-16.4],[23.45,-16.4]]
# pod ribs: top x,z; bowl edge x,z; lower x,z; 0 on the east face, 1 on the north and south
const RIBS_POD:=[[37.5,-30.,37.2,-30.,19.,-31.,0],[37.5,-24.5,37.2,-24.5,18.,-25.,0],[37.5,-19.,37.2,-18.6,18.,-21.,0],
	[30.,-32.9,30.,-33.2,15.,-34.2,1],[35.,-32.8,35.,-33.2,17.,-34.2,1],[31.,-16.2,31.,-15.8,16.,-18.,1]]

# free split blades standing off the narrow necks: x in, x out, z north, z south, foot, top
const BLADES:=[[13.5,17.5,-37.,-31.,150.,256.],[-16.,-13.,-46.,-40.,165.,238.]]

# structures carrying medical and the side gallery (east) and a lighter shoulder (west):
# foot y, head y, foot plan, head plan
const PODS:=[
	[252.,283.4,[[12,-34],[17,-34],[17,-26],[15,-20],[12,-22]],[[14,-33],[37,-33],[37,-16],[24,-10],[15,-12]]],
	[252.,281.,[[-16,-46],[-12,-46],[-12,-30],[-14,-28],[-16,-30]],[[-23,-48],[-14,-50],[-14,-28],[-19,-24],[-23,-32]]]]

# upper clusters (east side, mirrored): name, foot y, roof y, roof fall outward, plan.
# All high and close to the spine: the podium and the plaza keep open sky.
const WINGS:=[
	["south mid",76.,122.,14.,[[20,-25],[25,-25],[29,-21],[29,-14],[23,-9],[20,-9]]],
	["south high",116.,156.,14.,[[17,-25],[22,-25],[25,-22],[25,-16],[22,-14],[17,-14]]],
	["north mid",84.,134.,14.,[[19,-62],[24,-62],[31,-58],[31,-55],[26,-51],[19,-50]]],
	["north high",128.,168.,14.,[[15,-58],[20,-58],[24,-55],[24,-52],[22,-50],[15,-50]]]]

# ribs down to the podium terraces (east side): foot x,z; knee, head and tip as x,y,z
const RIBS:=[
	[[47.,-24.],[33.,58.,-24.],[28.,118.,-23.],[26.,178.,-23.]],
	[[48.,-6.],[34.,50.,-9.],[28.,92.,-12.],[24.,138.,-15.]],
	[[45.,13.],[33.,42.,8.],[27.,70.,0.],[23.,104.,-6.]],
	[[41.,35.],[32.,30.,27.],[26.,50.,13.],[21.,80.,2.]],
	[[44.,-52.],[33.,60.,-56.],[29.,124.,-56.],[26.,188.,-55.]],
	[[28.,-56.],[25.,70.,-62.],[21.,132.,-58.],[17.,214.,-53.]],
	[[50.,-40.],[39.,40.,-46.],[32.,78.,-52.],[27.,124.,-54.]]]
# half width in x, half depth in z at foot, knee, head, tip
const RIB_W:=[[2.6,1.1],[2.2,1.],[1.7,.8],[.25,.2]]

# Height of each foot's underside, ribs 0-6 then legs 1-4 (1. east, -1. west). Fixed
# numbers, exactly what a5c06bc1 drew: the podium's roof list no longer moves them.
const FOOT_Y:={1.:[7.2,9.9,6.4,9.4,7.2,7.2,9.4,11.4,7.2,7.2,11.4],
	-1.:[7.2,10.9,6.4,8.9,7.2,7.2,10.4,11.4,7.2,7.2,11.4]}

# slim tapered shoes under the eight feet that hung over the drawn roof:
# side, member (index as in FOOT_Y), sole x0, x1, z0, z1, drawn roof under the sole
const SHOES:=[
	[1.,1,46.,47.7,-6.7,-5.3,9.5],[-1.,1,-47.7,-46.,-6.7,-5.3,10.5],
	[1.,6,49.5,50.7,-40.7,-39.3,8.5],[-1.,6,-50.6,-49.6,-40.7,-39.3,9.5],
	[1.,7,14.6,15.8,-54.3,-53.5,10.5],[-1.,7,-15.8,-14.6,-54.3,-53.5,10.5],
	[1.,10,14.5,15.9,-23.7,-22.3,10.5],[-1.,10,-15.9,-14.5,-23.7,-22.3,10.5]]
const SINK:=.03    # a sole goes this far into its roof, so no two faces coincide

static func _shoes(g):
	for q in SHOES:
		var s:float=q[0]
		var ring:Dictionary=(_rib_rings(RIBS[q[1]],s) if q[1]<7 else _leg_rings(q[1]-6,s))[0]
		var top:PackedVector2Array=ring.poly
		var sole:=PackedVector2Array([Vector2(q[2],q[4]),Vector2(q[3],q[4]),Vector2(q[3],q[5]),Vector2(q[2],q[5])])
		var y0:float=q[6]-SINK
		for j in 4:
			var k=(j+1)%4
			var out=_out(top[j],top[k],top)
			g.a_face([_v(sole[j],y0),_v(sole[k],y0),_v(top[k],ring.y),_v(top[j],ring.y)],Vector3(out.x,0,out.y),"t_seam" if j%2==0 else "t_clad")
		_cap(g,sole,[y0,y0,y0,y0],Vector3.DOWN,"t_seam")

## Do two boxes (centre, three unit axes, three half sizes) overlap?
static func _boxes_meet(c:Vector3,u:Array,h:Array,d:Vector3,v:Array,k:Array)->bool:
	var axes:Array=u+v
	for i in u:
		for j in v:axes.append(i.cross(j))
	for n in axes:
		if n.length_squared()<.000001:continue
		var reach:=0.
		for i in 3:reach+=absf(n.dot(u[i]))*h[i]+absf(n.dot(v[i]))*k[i]
		if absf(n.dot(d-c))>reach:return false
	return true

## Foot of an upright lamp (size x size x tall) moved along dir until it bites BITE
## into the t_line rib from ra to rb (w by d). Unmoved if it already does.
const BITE:=.02
static func _seat(at:Vector3,tall:float,size:float,dir:Vector3,ra:Vector3,rb:Vector3,w:float,d:float)->Vector3:
	var axis=(rb-ra).normalized()
	var front:=Vector3.BACK if absf(axis.z)<.948 else Vector3.UP
	var side=axis.cross(front).normalized()
	var deep=side.cross(axis).normalized()
	var v:=[side,axis,deep]
	var k:=[w*.5-BITE,ra.distance_to(rb)*.5,d*.5-BITE]
	for i in 121:
		var p=at+dir*(i*.005)
		if _boxes_meet(p+Vector3.UP*tall*.5,[Vector3.RIGHT,Vector3.UP,Vector3.BACK],[size*.5,tall*.5,size*.5],(ra+rb)*.5,v,k):return p
	push_warning("lamp not seated at %s"%at)
	return at

static func replaces()->Array:
	# head (t_wings, t_mast, sm_crown) is kept
	return ["t_shaft_spans","t_low_armour","t_neck","t_adapter","build_shoulders","sm_neck","sm_jaws"]

static func _spine_at(y:float,s:float)->Array:
	var table:Array=EAST if s>0. else WEST
	for i in table.size()-1:
		var a:Array=table[i]
		var b:Array=table[i+1]
		if y<=b[0]:
			var t=clampf((y-a[0])/(b[0]-a[0]),0.,1.)
			return [lerpf(a[1],b[1],t),lerpf(a[2],b[2],t),lerpf(a[3],b[3],t)]
	return table[-1].slice(1)

static func _spine_poly(y:float,s:float)->PackedVector2Array:
	var q=_spine_at(y,s)
	var w:float=q[0]
	var cut=w*.68
	return PackedVector2Array([Vector2(s*SLOT,CZ-q[1]),Vector2(s*cut,CZ-q[1]),Vector2(s*w,CZ-q[1]*.55),
		Vector2(s*w,CZ+q[2]*.55),Vector2(s*cut,CZ+q[2]),Vector2(s*SLOT,CZ+q[2])])

static func _plan(rows:Array)->PackedVector2Array:
	var p=PackedVector2Array()
	for q in rows:p.append(Vector2(q[0],q[1]))
	return p

static func _mix(a:PackedVector2Array,b:PackedVector2Array,t:float)->PackedVector2Array:
	var p=PackedVector2Array()
	for i in a.size():p.append(a[i].lerp(b[i],t))
	return p

static func _wing_poly(row:Array,s:float)->PackedVector2Array:
	var p=PackedVector2Array()
	for q in row[4]:p.append(Vector2(s*q[0],q[1]))
	return p

## The four cross sections of one rib, lowest first. West ribs stand a little lower.
static func _rib_rings(row:Array,s:float)->Array:
	var k=1. if s>0. else .9
	var deck:float=FOOT_Y[s][RIBS.find(row)]
	var out=[{"c":Vector2(s*row[0][0],row[0][1]),"y":deck}]
	for i in [1,2,3]:out.append({"c":Vector2(s*row[i][0],row[i][2]),"y":row[i][1]*k})
	for i in 4:
		var c:Vector2=out[i].c
		var w:Array=RIB_W[i]
		out[i].poly=PackedVector2Array([c+Vector2(-w[0],-w[1]),c+Vector2(w[0],-w[1]),c+Vector2(w[0],w[1]),c+Vector2(-w[0],w[1])])
	return out

## Four narrow splayed legs under each spine half, down to the terraces.
static func _leg_rings(j:int,s:float)->Array:
	var top=_spine_poly(Y0,s)[j]
	var out_dir=Vector2(s*5.,-1.5 if j<3 else 3.)
	var foot=top+out_dir
	var w=func(c:Vector2,h:float)->PackedVector2Array:
		return PackedVector2Array([c+Vector2(-h,-h),c+Vector2(h,-h),c+Vector2(h,h),c+Vector2(-h,h)])
	return [{"y":FOOT_Y[s][6+j],"poly":w.call(foot,1.3),"c":foot},{"y":Y0+1.,"poly":w.call(top-Vector2(s*.8,0),1.1),"c":top}]

static func _rings_at(rings:Array,y:float)->PackedVector2Array:
	for i in rings.size()-1:
		if y>=rings[i].y and y<=rings[i+1].y:
			return _mix(rings[i].poly,rings[i+1].poly,(y-rings[i].y)/maxf(rings[i+1].y-rings[i].y,.01))
	return PackedVector2Array()

static func _blade_poly(row:Array)->PackedVector2Array:
	return PackedVector2Array([Vector2(row[0],row[2]),Vector2(row[1],row[2]),Vector2(row[1],row[3]),Vector2(row[0],row[3])])

# Sonnet 1's way to S-01 passes through the east half of the skin here
const PASS_Y0:=285.6
const PASS_Y1:=289.2
const PASS_Z0:=-30.2
const PASS_Z1:=-27.8

## Outer polygons of the shell at height y (holes excluded). Empty below Y0 and above TOP.
static func section(y:float)->Array:
	var out=[]
	if y<5. or y>TOP:return out
	for s in [1.,-1.]:
		if y>=Y0:out.append(_spine_poly(y,s))
		for row in WINGS:
			if y>=row[1] and y<=row[2]:out.append(_wing_poly(row,s))
		var chains=[]
		for row in RIBS:chains.append(_rib_rings(row,s))
		for j in [1,2,3,4]:chains.append(_leg_rings(j,s))
		for c in chains:
			var p=_rings_at(c,y)
			if not p.is_empty():out.append(p)
	for row in PODS:
		if y>=row[0] and y<=row[1]:out.append(_mix(_plan(row[2]),_plan(row[3]),(y-row[0])/(row[1]-row[0])))
	for row in BLADES:
		if y>=row[4] and y<=row[5]:out.append(_blade_poly(row))
	if y>=283.4 and y<=290.9:out.append(_mix(_plan(DRUM_FOOT),_plan(DRUM_HEAD),(y-283.4)/7.5))
	return out

## Every opening left in the skin: the lift slot, both faces, full height.
static func openings()->Array:
	var out=[]
	for z in [[CZ+17.,"lift slot, south"],[CZ-19.,"spire floor slot, north"]]:
		out.append({"y0":Y0,"y1":TOP,"a":Vector2(-SLOT,z[0]),"b":Vector2(SLOT,z[0]),"use":z[1]})
	for x in [SLOT,13.]:
		out.append({"y0":PASS_Y0,"y1":PASS_Y1,"a":Vector2(x,PASS_Z0),"b":Vector2(x,PASS_Z1),"use":"S-01 passage"})
	return out

static func _v(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)

static func _hash(a:int,b:int)->float:
	return float(posmod(a*7349+b*9151+a*b*131,997))/997.

static func _out(a:Vector2,b:Vector2,poly:PackedVector2Array)->Vector2:
	var c=Vector2.ZERO
	for p in poly:c+=p
	c/=poly.size()
	var d=(b-a).normalized()
	var n=Vector2(d.y,-d.x)
	# winding decides the side; mirrored polygons turn the other way
	var area=0.
	for i in poly.size():area+=poly[i].cross(poly[(i+1)%poly.size()])
	return n if area>0. else -n

## One wall panel a0-b0 (foot) to a1-b1 (head) with recessed room bands.
static func _wall(g,a0:Vector2,b0:Vector2,a1:Vector2,b1:Vector2,y0:float,y1a:float,y1b:float,n:Vector2,skin:String,key:int,bands:bool):
	var nn=Vector3(n.x,0,n.y)
	var wide=a0.distance_to(b0)
	var low=minf(y1a,y1b)
	var at=func(u:float,y:float,deep:float)->Vector3:
		var ta=clampf((y-y0)/(y1a-y0),0.,1.)
		var tb=clampf((y-y0)/(y1b-y0),0.,1.)
		var p=a0.lerp(a1,ta).lerp(b0.lerp(b1,tb),u)-n*deep
		return Vector3(p.x,y,p.y)
	var y=y0
	var i=0
	if bands and wide>6.:
		while true:
			var lo=y+5.+9.*_hash(key,i)
			var hi=lo+2.2+(2.6 if _hash(key,i+40)>.72 else 0.)
			if hi>low-3.:break
			g.a_face([at.call(0.,y,0.),at.call(1.,y,0.),at.call(1.,lo,0.),at.call(0.,lo,0.)],nn,skin)
			var u0=1.1/wide
			var u1=1.-u0
			for side in [[0.,u0],[u1,1.]]:
				g.a_face([at.call(side[0],lo,0.),at.call(side[1],lo,0.),at.call(side[1],hi,0.),at.call(side[0],hi,0.)],nn,skin)
			var deep:=1.1
			g.a_face([at.call(u0,lo,deep),at.call(u1,lo,deep),at.call(u1,hi,deep),at.call(u0,hi,deep)],nn,"t_vault")
			g.a_face([at.call(u0,lo,0.),at.call(u1,lo,0.),at.call(u1,lo,deep),at.call(u0,lo,deep)],Vector3.UP,"t_lode",false)
			g.a_face([at.call(u0,hi,0.),at.call(u1,hi,0.),at.call(u1,hi,deep),at.call(u0,hi,deep)],Vector3.DOWN,"t_vein",false)
			var t=(b0-a0).normalized()
			g.a_face([at.call(u0,lo,0.),at.call(u0,hi,0.),at.call(u0,hi,deep),at.call(u0,lo,deep)],Vector3(t.x,0,t.y),"t_seam",false)
			g.a_face([at.call(u1,lo,0.),at.call(u1,hi,0.),at.call(u1,hi,deep),at.call(u1,lo,deep)],Vector3(-t.x,0,-t.y),"t_seam",false)
			# a few long lamps of unequal length, never a grid
			var u=u0+.04+.2*_hash(key,i+7)
			var k=0
			while u<u1-.1:
				var len=minf((1.2+5.*_hash(key+k,i+3))/wide,u1-.03-u)
				var h=lo+.55
				g.a_face([at.call(u,h,deep-.025),at.call(u+len,h,deep-.025),at.call(u+len,h+.42,deep-.025),at.call(u,h+.42,deep-.025)],nn,"t_forge" if _hash(key,i+k)>.8 else "t_pin",false)
				u+=len+(2.+7.*_hash(key+i,k+11))/wide
				k+=1
			y=hi
			i+=1
	g.a_face([at.call(0.,y,0.),at.call(1.,y,0.),_v(b1,y1b),_v(a1,y1a)],nn,skin)

static func _cap(g,poly:PackedVector2Array,ys:Array,up:Vector3,mat:String):
	var ids=Geometry2D.triangulate_polygon(poly)
	for j in range(0,ids.size(),3):
		var v=[]
		for k in 3:v.append(_v(poly[ids[j+k]],ys[ids[j+k]]))
		g.a_face(v,up,mat)

static func _spine(g,s:float):
	var levels=[54.,116.]
	for row in (EAST if s>0. else WEST):levels.append(row[0])
	if s>0.:levels.append_array([PASS_Y0,PASS_Y1])
	levels.sort()
	for l in levels.size()-1:
		var y0:float=levels[l]
		var y1:float=levels[l+1]
		var p=_spine_poly(y0,s)
		var q=_spine_poly(y1,s)
		for j in p.size():
			var k=(j+1)%p.size()
			var inner=j==5  # the slot wall
			var skin="t_seam" if inner else ("t_ivory" if j in [1,3] else "t_clad")
			if inner and s<0.:
				_spine_west_slot(g,p[j],p[k],q[j],q[k],y0,y1,_out(p[j],p[k],p),skin,l*17+j+200)
				continue
			var runs=[[0.,1.]]
			var dz=p[k].y-p[j].y
			if s>0. and is_equal_approx(y0,PASS_Y0) and absf(dz)>.1:
				var u0=(PASS_Z0-p[j].y)/dz
				var u1=(PASS_Z1-p[j].y)/dz
				runs=[[0.,clampf(minf(u0,u1),0.,1.)],[clampf(maxf(u0,u1),0.,1.),1.]]
			for r in runs:
				if r[1]-r[0]<.001:continue
				_wall(g,p[j].lerp(p[k],r[0]),p[j].lerp(p[k],r[1]),q[j].lerp(q[k],r[0]),q[j].lerp(q[k],r[1]),y0,y1,y1,_out(p[j],p[k],p),skin,l*17+j+(100 if s>0. else 200),not inner)
		# a ledge at every break, so the long faces read as stacked armour
		for j in 5:
			if s>0. and j>=3 and y1>=PASS_Y0 and y1<=PASS_Y1:continue
			g.t_line(_v(q[j],y1),_v(q[j+1],y1),.9,1.1,"t_lode",false)
	var foot=_spine_poly(Y0,s)
	_cap(g,foot,[Y0,Y0,Y0,Y0,Y0,Y0],Vector3.DOWN,"t_seam")
	for j in 5:g.t_line(_v(foot[j],Y0),_v(foot[j+1],Y0),1.4,1.2,"t_vein")
	# long projecting dark ribs on every outer corner, and one down the broad side
	for j in [1,2,3,4,0,5]:
		for l in levels.size()-1:
			var a=_spine_poly(levels[l],s)[j]
			var b=_spine_poly(levels[l+1],s)[j]
			var o=Vector2(signf(a.x)*(1.25 if j in [0,5] else .55),(-.55 if j<2 else (.55 if j>3 else 0.)))
			g.t_line(_v(a+o,levels[l]),_v(b+o,levels[l+1]),1.5,1.9,"t_vein")
			# small lamps strung up the rib edges, unevenly, as in the night views
			if j in [1,2,3,4] and levels[l]<260. and levels[l+1]-levels[l]>8.:
				var y:float=levels[l]+3.+8.*_hash(j,l)
				var k=0
				while y<levels[l+1]-1.:
					var t=(y-levels[l])/(levels[l+1]-levels[l])
					var at=a.lerp(b,t)+o*3.1
					var p=_seat(_v(at,y),.7,.45,-Vector3(o.x,0,o.y).normalized(),_v(a+o,levels[l]),_v(b+o,levels[l+1]),1.5,1.9)
					g.t_line(p,p+Vector3.UP*.7,.45,.45,"t_forge",false)
					y+=7.+9.*_hash(j+k,l+int(s)+2)
					k+=1
	for l in levels.size()-1:
		var a=_spine_poly(levels[l],s)
		var b=_spine_poly(levels[l+1],s)
		var o=Vector2(s*.9,0)
		g.t_line(_v(a[2].lerp(a[3],.5)+o,levels[l]),_v(b[2].lerp(b[3],.5)+o,levels[l+1]),2.4,1.8,"t_vein")

# West slot wall with the two hidden S-01 openings. a0-b0 is the bottom edge, running south to north; a1-b1 is the top edge.
static func _spine_west_slot(g,a0:Vector2,b0:Vector2,a1:Vector2,b1:Vector2,y0:float,y1:float,outward,skin:String,id:int):
	var hole_y0:float=285.515
	var hole_y1:float=288.795
	if y0<283.29 and y1>280.01:
		hole_y0=280.01
		hole_y1=283.29
	var cut_y0:float=maxf(y0,hole_y0)
	var cut_y1:float=minf(y1,hole_y1)
	if cut_y1-cut_y0<.001:
		_wall(g,a0,b0,a1,b1,y0,y1,y1,outward,skin,id,false)
		return
	var breaks:Array[float]=[y0,cut_y0,cut_y1,y1]
	for band in 3:
		var low:float=breaks[band]
		var high:float=breaks[band+1]
		if high-low<.001:continue
		var t_low:float=(low-y0)/(y1-y0)
		var t_high:float=(high-y0)/(y1-y0)
		var south_low:Vector2=a0.lerp(a1,t_low)
		var north_low:Vector2=b0.lerp(b1,t_low)
		var south_high:Vector2=a0.lerp(a1,t_high)
		var north_high:Vector2=b0.lerp(b1,t_high)
		if band!=1:
			_wall(g,south_low,north_low,south_high,north_high,low,high,high,outward,skin,id,false)
			continue
		var x:float=a0.x
		var o2_south:Vector2=Vector2(x,-34.45)
		var o2_north:Vector2=Vector2(x,-36.25)
		var o1_south:Vector2=Vector2(x,-38.70)
		var o1_north:Vector2=Vector2(x,-41.50)
		_wall(g,south_low,o2_south,south_high,o2_south,low,high,high,outward,skin,id,false)
		_wall(g,o2_north,o1_south,o2_north,o1_south,low,high,high,outward,skin,id,false)
		_wall(g,o1_north,north_low,o1_north,north_high,low,high,high,outward,skin,id,false)

static func _quad(g,a:Vector2,b:Vector2,y0:float,y1:float,ya:float,yb:float,n:Vector3,mat:String,cast=true):
	g.a_face([_v(a,y0),_v(b,y1),_v(b,yb),_v(a,ya)],n,mat,cast)

## Wing wall: solid piers, narrow lit columns set back between them, ribs sweeping out to the foot.
static func _flank(g,a:Vector2,b:Vector2,y0:float,ya:float,yb:float,n:Vector2,skin:String,key:int):
	var nn:Vector3=Vector3(n.x,0.,n.y)
	var wide:float=a.distance_to(b)
	if wide<.05:return
	var t:Vector2=(b-a)/wide
	var head:Callable=func(d:float)->float:return lerpf(ya,yb,d/wide)
	# face space: x along the wall, y height, o outward offset
	var at:Callable=func(q:Vector2,o:float)->Vector3:
		var p:Vector2=a+t*q.x+n*o
		if o>0.:p=Vector2(clampf(p.x,-66.,66.),clampf(p.y,-76.,62.))
		return _v(p,q.y)
	# side 1 faces away from ref, side -1 faces toward it
	var facet:Callable=func(pts:Array,ref:Vector3,side:float,mat:String)->void:
		var o:Vector3=pts[0]
		var m:Vector3=((pts[1]-o) as Vector3).cross(pts[2]-o).normalized()
		if m.dot(o-ref)*side<0.:m=-m
		g.a_face(pts,m,mat,true)
	var cuts:Array[float]=[0.,wide]
	if wide>=10.:
		var s:float=.38+.05*_hash(key,3)
		cuts.insert(1,wide*(s if _hash(key,5)>.5 else 1.-s))
	var lean:bool=_hash(key,9)>.5
	for i:int in cuts.size()-1:
		var s0:float=cuts[i]
		var s1:float=cuts[i+1]
		var w:float=s1-s0
		var flip:bool=lean!=(i==1)
		var tall:float=minf(head.call(s0),head.call(s1))-y0
		var f:Array[float]=[.24,.80,.70,.40]
		if flip:f=[.20,.76,.60,.30]
		var low:float=.07+.07*_hash(key,i+20)+.10*i
		var drop:float=.10+.06*_hash(key,i+40)
		var x:Array[float]=[]
		for e:float in f:x.append(s0+w*e)
		var c:Array[Vector2]=[Vector2(s0,y0),Vector2(s1,y0),Vector2(s1,head.call(s1)),Vector2(s0,head.call(s0))]
		var o:Array[Vector2]=[
			Vector2(x[0],y0+tall*(low+(.10 if flip else 0.))),
			Vector2(x[1],y0+tall*(low+(0. if flip else .10))),
			Vector2(x[2],head.call(x[2])-tall*(drop+(0. if flip else .11))),
			Vector2(x[3],head.call(x[3])-tall*(drop+(.11 if flip else 0.)))]
		# scaling about one point keeps every battered reveal planar
		var hub:Vector2=o[0].lerp(o[1],.35 if flip else .65).lerp(o[3].lerp(o[2],.35 if flip else .65),.72)
		var r:Array[Vector2]=[]
		for q:Vector2 in o:r.append(hub+(q-hub)*.78)
		var mid:Vector3=at.call(hub,-.3)
		for j:int in 4:
			var k:int=(j+1)%4
			g.a_face([at.call(c[j],0.),at.call(c[k],0.),at.call(o[k],0.),at.call(o[j],0.)],nn,skin,true)
			var lit:bool=j==0 or j==(1 if flip else 3)
			facet.call([at.call(o[j],0.),at.call(o[k],0.),at.call(r[k],-1.2),at.call(r[j],-1.2)],mid,-1.,skin if lit else "t_seam")
		g.a_face([at.call(r[0],-1.2),at.call(r[1],-1.2),at.call(r[2],-1.2),at.call(r[3],-1.2)],nn,"t_vault",true)
		# fine bronze seams, closed at both ends
		var seams:Array[float]=[.58]
		if i==0 and w>4.5:seams=[.38,.70]
		for e:float in seams:
			var u:Vector2=r[0].lerp(r[1],e)
			var v:Vector2=r[3].lerp(r[2],e)
			var h:Vector2=Vector2(.09,0.)
			var core:Vector3=at.call(u.lerp(v,.5),-1.13)
			var p:Array[Vector3]=[at.call(u-h,-1.2),at.call(u,-.96),at.call(u+h,-1.2),at.call(v-h,-1.2),at.call(v,-.96),at.call(v+h,-1.2)]
			facet.call([p[0],p[1],p[4],p[3]],core,1.,"t_vein")
			facet.call([p[1],p[2],p[5],p[4]],core,1.,"t_vein")
			facet.call([p[0],p[1],p[2]],core,1.,"t_vein")
			facet.call([p[3],p[4],p[5]],core,1.,"t_vein")
		if w>6.:
			var z:Vector2=r[0].lerp(r[1],.18).lerp(r[3].lerp(r[2],.18),.25+.4*_hash(key,i+60))
			g.a_face([at.call(z+Vector2(-.08,-.25),-1.19),at.call(z+Vector2(.08,-.25),-1.19),at.call(z+Vector2(.08,.25),-1.19),at.call(z+Vector2(-.08,.25),-1.19)],nn,"t_pin",false)
		# faceted flanges: foot left, foot right, tip, knee, tip drop, knee height, reach
		var fins:Array=[[.03,.21,.22,.15,.04,.17,1.],[.84,.98,.86,.90,.26,.29,.55]]
		if flip:fins=[[.79,.97,.78,.85,.04,.17,1.],[.02,.16,.14,.10,.26,.29,.55]]
		for q:Array in fins:
			var tip:float=s0+w*float(q[2])
			var l:Vector3=at.call(Vector2(s0+w*float(q[0]),y0),0.)
			var m:Vector3=at.call(Vector2(s0+w*float(q[1]),y0),0.)
			var e:Vector3=at.call(Vector2(tip,head.call(tip)-tall*float(q[4])),0.)
			var knee:Vector3=at.call(Vector2(s0+w*float(q[3]),y0+tall*float(q[5])),minf(2.4,.6+w*.3)*float(q[6]))
			var core:Vector3=(l+m+e+knee)*.25
			facet.call([l,knee,e],core,1.,skin)
			facet.call([m,knee,e],core,1.,skin)
			facet.call([l,m,knee],core,1.,"t_lode")

static func _wing(g,row:Array,s:float,n:int):
	var p=_wing_poly(row,s)
	var y0:float=row[1]
	var top:float=row[2]-(0. if s>0. else 4.)
	var inner=1.e9
	var outer=0.
	for q in p:
		inner=minf(inner,absf(q.x))
		outer=maxf(outer,absf(q.x))
	var roof=func(q:Vector2)->float:return top-row[3]*clampf((absf(q.x)-inner)/maxf(outer-inner,1.),0.,1.)
	var ys=[]
	for q in p:ys.append(roof.call(q))
	for j in p.size():
		var k=(j+1)%p.size()
		_flank(g,p[j],p[k],y0,ys[j],ys[k],_out(p[j],p[k],p),"t_clad" if (j+n)%3 else "t_ivory",n*31+j+(300 if s>0. else 500))
		g.t_line(_v(p[j],ys[j]),_v(p[k],ys[k]),.8,1.,"t_lode",false)
	_cap(g,p,ys,Vector3.UP,"t_seam")
	var under=[]
	for q in p:under.append(y0)
	_cap(g,p,under,Vector3.DOWN,"t_seam")
	# one raised roof slab, pitched down toward the outboard edge
	var base:PackedVector2Array=p
	var lift=0.
	for step:int in 1:
		var shrunk=Geometry2D.offset_polygon(base,-2.2-1.2*_hash(n,step))
		if shrunk.is_empty() or shrunk[0].size()<3:break
		var q:PackedVector2Array=shrunk[0]
		var rise=2.6+2.6*_hash(n+int(s),step+4)
		var roofs=[]
		for v:Vector2 in q:roofs.append(roof.call(v)+rise*1.4-.15*(absf(v.x)-inner))
		for j in q.size():
			var k=(j+1)%q.size()
			var out=_out(q[j],q[k],q)
			var nn=Vector3(out.x,0,out.y)
			_quad(g,q[j],q[k],roof.call(q[j])+lift,roof.call(q[k])+lift,roofs[j],roofs[k],nn,"t_clad")
			if j%2==0:g.t_line(_v(q[j],roofs[j]),_v(q[k],roofs[k]),.6,.7,"t_vein")
		_cap(g,q,roofs,Vector3.UP,"t_seam" if step%2==0 else "t_ivory")
		base=q
		lift+=rise
	_bearing(g,row,s,n)

## Call once at the end of _wing: _bearing(g,row,s,n)
## Sculpted haunch from the spine's chamfered corner out to the wing's outer third.
## High wings keep the haunch inside the gap behind the lower wing and add a saddle
## bearing on that wing's roof. At most 70 triangles per wing.
static func _bearing(g,row:Array,s:float,n:int)->void:
	var north:bool=n>=2
	var high:bool=n%2==1
	var y0:float=row[1]
	var box:Array[float]=_bearing_box(_wing_poly(row,s),north)
	var x0:float=box[0]
	var x1:float=box[1]
	var near:float=box[2]
	var far:float=box[3]
	var low:Array[float]=[]
	if high:
		low=_bearing_box(_wing_poly(WINGS[n-1],s),north)
		x1=minf(x1,low[0]-.3)
	# cap outline: near side, two outer corners with a deep groove between, far side
	var cap:Array[Vector2]=[
		Vector2(s*lerpf(x0,x1,.8),lerpf(near,far,.25)),
		Vector2(s*lerpf(x0,x1,.86),lerpf(near,far,.7)),
		Vector2.ZERO,
		Vector2(s*lerpf(x0,x1,.35),lerpf(near,far,.86)),
		Vector2(s*lerpf(x0,x1,.05),lerpf(near,far,.75))]
	var along:Array[float]=[0.,.3,.5,.7,1.]
	# height share, reach share: out, back into the notch, then the broad cap
	var steps:Array[Vector2]=[Vector2(0.,.03),Vector2(.42,.42),Vector2(.5,.28),Vector2(.86,1.),Vector2(1.,1.)]
	var mats:Array[String]=["t_clad","t_seam","t_clad","t_ivory"]
	if high:
		steps=[Vector2(0.,.03),Vector2(.46,.55),Vector2(.56,.32),Vector2(1.,1.)]
		mats=["t_clad","t_seam","t_ivory"]
	var foot:float=maxf(46.5,y0-(16. if high else 26.))
	var rings:Array[PackedVector2Array]=[]
	var ys:Array[float]=[]
	for i:int in steps.size():
		var y:float=lerpf(foot,y0+.2,steps[i].x)
		var spine:PackedVector2Array=_spine_poly(y,s)
		var a:Vector2=spine[2] if north else spine[3]
		var b:Vector2=spine[1] if north else spine[4]
		var into:Vector2=(b-a).orthogonal().normalized()
		if into.dot(Vector2(s*8.,CZ)-(a+b)*.5)<0.:into=-into
		var edge:float=.35 if i==0 else .2
		var ia:Vector2=a.lerp(b,edge)+into*.42
		var ib:Vector2=a.lerp(b,1.-edge)+into*.42
		cap[2]=((cap[1]+cap[3])*.5).lerp((ia+ib)*.5,.28)
		var ring:PackedVector2Array=PackedVector2Array([ia])
		for j:int in cap.size():
			var root:Vector2=ia.lerp(ib,along[j])-into*1.2
			ring.append(root.lerp(cap[j],steps[i].y))
		ring.append(ib)
		rings.append(ring)
		ys.append(y)
	_bearing_loft(g,rings,ys,mats,6,true)
	if not high:return
	# saddle: its foot is sunk below the lower roof at the roof's lowest contact
	var sx0:float=lerpf(maxf(x0,low[0]),box[1],.3)
	var sx1:float=lerpf(maxf(x0,low[0]),box[1],.92)
	var below:Array=WINGS[n-1]
	var roof:float=float(below[2])-(0. if s>0. else 4.)
	roof-=float(below[3])*clampf((sx1-low[0])/maxf(low[1]-low[0],1.),0.,1.)
	var base:float=roof-.6
	if base>y0-.3:return # the wing already sits inside the lower roof
	var mid:Vector2=Vector2(s*(sx0+sx1)*.5,lerpf(near,far,.525))
	var half:Vector2=Vector2((sx1-sx0)*.5,absf(far-near)*.325)
	var blocks:Array[PackedVector2Array]=[]
	for scale:float in [.78,.5,1.]:
		var h:Vector2=half*scale
		blocks.append(PackedVector2Array([mid+Vector2(-h.x,-h.y),mid+Vector2(h.x,-h.y),mid+Vector2(h.x,h.y),mid+Vector2(-h.x,h.y)]))
	var levels:Array[float]=[base,lerpf(base,y0+.2,.55),y0+.2]
	var skins:Array[String]=["t_seam","t_ivory"]
	_bearing_loft(g,blocks,levels,skins,-1,false)

## Inner |x|, outer |x|, z nearest the spine axis, z farthest from it.
static func _bearing_box(p:PackedVector2Array,north:bool)->Array[float]:
	var x0:float=1.e9
	var x1:float=0.
	var z0:float=1.e9
	var z1:float=-1.e9
	for q:Vector2 in p:
		x0=minf(x0,absf(q.x))
		x1=maxf(x1,absf(q.x))
		z0=minf(z0,q.y)
		z1=maxf(z1,q.y)
	var box:Array[float]=[x0,x1,z1 if north else z0,z0 if north else z1]
	return box

## Faceted skin through matching rings. Edge `buried` lies inside the spine: not drawn.
static func _bearing_loft(g,rings:Array[PackedVector2Array],ys:Array[float],mats:Array[String],buried:int,bottom:bool)->void:
	var cores:Array[Vector3]=[]
	for i:int in rings.size():
		var sum:Vector2=Vector2.ZERO
		for q:Vector2 in rings[i]:sum+=q
		cores.append(_v(sum/float(rings[i].size()),ys[i]))
	for i:int in rings.size()-1:
		var core:Vector3=(cores[i]+cores[i+1])*.5
		var count:int=rings[i].size()
		for j:int in count:
			if j==buried:continue
			var k:int=(j+1)%count
			var a:Vector3=_v(rings[i][j],ys[i])
			var b:Vector3=_v(rings[i][k],ys[i])
			var c:Vector3=_v(rings[i+1][k],ys[i+1])
			var d:Vector3=_v(rings[i+1][j],ys[i+1])
			_bearing_tri(g,a,b,c,core,mats[i])
			_bearing_tri(g,a,c,d,core,mats[i])
	var last:int=rings.size()-1
	var ends:Array[int]=[last]
	if bottom:ends.append(0)
	for e:int in ends:
		var inside:Vector3=(cores[0]+cores[last])*.5
		var count:int=rings[e].size()
		for j:int in count:
			_bearing_tri(g,cores[e],_v(rings[e][j],ys[e]),_v(rings[e][(j+1)%count],ys[e]),inside,"t_seam")

static func _bearing_tri(g,a:Vector3,b:Vector3,c:Vector3,core:Vector3,mat:String)->void:
	var normal:Vector3=(b-a).cross(c-a)
	if normal.length_squared()<.000001:return
	normal=normal.normalized()
	if normal.dot((a+b+c)/3.-core)<0.:normal=-normal
	g.a_face([a,b,c],normal,mat,true)

## One tapering member through its cross sections, with a dark outer rib line and lamps.
static func _member(g,rings:Array,s:float,key:int,lamps:bool):
	for i in rings.size()-1:
		var a:PackedVector2Array=rings[i].poly
		var b:PackedVector2Array=rings[i+1].poly
		for j in 4:
			var k=(j+1)%4
			var out=_out(a[j],a[k],a)
			g.a_face([_v(a[j],rings[i].y),_v(a[k],rings[i].y),_v(b[k],rings[i+1].y),_v(b[j],rings[i+1].y)],Vector3(out.x,0,out.y),"t_seam" if j%2==0 else ("t_ivory" if key%3==0 else "t_clad"))
		var j0=1 if s>0. else 0
		for j in [j0,j0+1 if s>0. else 3]:
			g.t_line(_v(a[j],rings[i].y),_v(b[j],rings[i+1].y),.55,.55,"t_vein")
		if lamps:
			var t=.1+.15*_hash(key,i)
			while t<.95 and i<2:
				var c=_v(rings[i].c,rings[i].y).lerp(_v(rings[i+1].c,rings[i+1].y),t)
				var x=s*(lerpf(RIB_W[i][0],RIB_W[i+1][0],t)+.12)
				g.t_line(c+Vector3(x,0,0),c+Vector3(x,.8,0),.35,.35,"t_forge" if _hash(i,key+int(t*40.))>.7 else "t_pin",false)
				t+=.13+.2*_hash(key+i,int(t*60.))
	var first:PackedVector2Array=rings[0].poly
	var y0:float=rings[0].y
	_cap(g,first,[y0,y0,y0,y0],Vector3.DOWN,"t_seam")

static func _ribs(g):
	for s in [1.,-1.]:
		for i in RIBS.size():
			var rings=_rib_rings(RIBS[i],s)
			_member(g,rings,s,i*11+(1 if s>0. else 5),true)
			g.t_line(_v(rings[0].c,rings[0].y+.3),_v(rings[0].c,rings[0].y+.9),6.,3.,"t_lode",false)
			# two thin ties hold each rib to the shaft
			for n in [1,2]:
				var at:Vector2=rings[n].c
				var y:float=rings[n].y
				if y<Y0:continue
				var root_y:float=maxf(y-5.,Y0+.5)
				var q:Array=_spine_at(root_y,s)
				var z:float=clampf(at.y,CZ-q[1]*.55,CZ+q[2]*.55)
				g.t_line(Vector3(s*(q[0]-.6),root_y,z),Vector3(at.x,y,at.y),.8,1.,"t_seam")
		for j in [1,2,3,4]:
			_member(g,_leg_rings(j,s),s,j,false)

static func _pods(g):
	for i in PODS.size():
		var row:Array=PODS[i]
		var a=_plan(row[2])
		var b=_plan(row[3])
		for j in a.size():
			var k=(j+1)%a.size()
			_wall(g,a[j],a[k],b[j],b[k],row[0],row[1],row[1],_out(b[j],b[k],b),"t_clad" if j%2 else "t_ivory",900+i*7+j,true)
			g.t_line(_v(a[j],row[0]),_v(b[j],row[1]),1.1,1.1,"t_vein")
			g.t_line(_v(b[j],row[1]),_v(b[k],row[1]),.7,.6,"t_lode",false)
		var ya=[]
		var yb=[]
		for q in a:ya.append(row[0])
		for q in b:yb.append(row[1])
		_cap(g,a,ya,Vector3.DOWN,"t_seam")
		_cap(g,b,yb,Vector3.UP,"t_seam")
	# the drum: closes the level between the bowl and the medical room's floor edge
	var low=_plan(DRUM_FOOT)
	var high=_plan(DRUM_HEAD)
	for j in 4:
		var k=(j+1)%4
		var out=_out(high[j],high[k],high)
		g.a_face([_v(low[j],283.4),_v(low[k],283.4),_v(high[k],290.9),_v(high[j],290.9)],Vector3(out.x,0,out.y),"t_seam")
		g.t_line(_v(high[j],290.7),_v(high[k],290.7),.45,.4,"t_lode",false)
		g.t_line(_v(low[j],283.5),_v(low[k],283.5),.4,.35,"t_lode",false)
	_cap(g,high,[290.9,290.9,290.9,290.9],Vector3.UP,"t_seam")
	# ribs like the head's fins: pale plate between bevelled edges, from the floor edge
	# down the drum and on down the bowl, so the cut fin runs on into the pod
	for r in RIBS_POD:
		var top=Vector3(r[0],290.9,r[1])
		var mid=Vector3(r[2],283.4,r[3])
		var foot=Vector3(r[4],252.+(283.4-252.)*.12,r[5])
		var side:Vector3=Vector3(0,0,1) if r[6]==0 else Vector3(1,0,0)
		for part in [[top,mid],[mid,foot]]:
			g.t_line(part[0],part[1],1.5,.7,"t_clad" if r[6]==0 else "t_ivory")
			for e in [-.85,.85]:
				g.t_line(part[0]+side*e,part[1]+side*e,.25,.95,"t_lode",false)
	# long curved brackets from the shaft up into the pod
	for z in [-33.,-23.]:
		g.t_line(Vector3(9.,216.,z),Vector3(16.,246.,z),2.,1.8,"t_vein")
		g.t_line(Vector3(16.,246.,z),Vector3(30.,283.,z),1.6,1.5,"t_vein")

## Cladding round the notch in the kept head's east vane, over the gallery and the
## stair, in the head's panel rhythm. All of it stays outside Sonnet 1's walls.
static func _panels(g,z0:float,z1:float,y0:float,y1:float):
	var x:=23.45
	var n=maxi(1,roundi((z1-z0)/2.6))
	for i in n:
		var a=lerpf(z0,z1,i/float(n))
		var b=lerpf(z0,z1,(i+1)/float(n))
		# solid, glazed band, solid: the glazing is a dark pane with a lit sill
		var rows=[[y0,lerpf(y0,y1,.34),"t_clad",0.],[lerpf(y0,y1,.34),lerpf(y0,y1,.72),"t_vault",-.18],[lerpf(y0,y1,.72),y1,"t_clad",0.]]
		for row in rows:
			g.a_face([Vector3(x+row[3],row[0],a),Vector3(x+row[3],row[0],b),Vector3(x+row[3],row[1],b),Vector3(x+row[3],row[1],a)],Vector3.RIGHT,row[2])
		g.t_line(Vector3(x,lerpf(y0,y1,.34),a),Vector3(x,lerpf(y0,y1,.34),b),.25,.3,"t_lode",false)
		g.t_line(Vector3(x,lerpf(y0,y1,.72),a),Vector3(x,lerpf(y0,y1,.72),b),.25,.3,"t_lode",false)
		if i%2==0:g.t_line(Vector3(x-.08,lerpf(y0,y1,.4),a+.4),Vector3(x-.08,lerpf(y0,y1,.4),b-.4),.18,.1,"t_pin",false)
	for i in n+1:
		var z=lerpf(z0,z1,i/float(n))
		g.t_line(Vector3(x+.1,y0,z),Vector3(x+.1,y1,z),.5,.55,"t_seam")

static func _socket(g):
	_panels(g,-16.4,-10.4,283.4,298.4)      # the stair tower, outside the room
	_panels(g,-32.8,-16.4,295.9,298.4)      # over the room's roof
	# end walls back to the vane, and a roof edge
	for z in [-32.8,-10.4]:
		var y0:float=295.9 if z<-20. else 283.4
		g.a_face([Vector3(21.,y0,z),Vector3(23.45,y0,z),Vector3(23.45,298.4,z),Vector3(21.,298.4,z)],Vector3(0,0,-1 if z<-20. else 1),"t_seam")
		g.t_line(Vector3(23.55,y0,z),Vector3(23.55,298.4,z),.45,.5,"t_lode",false)
	g.a_face([Vector3(21.,298.4,-32.8),Vector3(23.45,298.4,-32.8),Vector3(23.45,298.4,-10.4),Vector3(21.,298.4,-10.4)],Vector3.UP,"t_seam")
	g.t_line(Vector3(23.55,298.6,-32.8),Vector3(23.55,298.6,-10.4),.55,.6,"t_lode",false)

static func _blades(g):
	for i in BLADES.size():
		var row:Array=BLADES[i]
		var p=_blade_poly(row)
		var y0:float=row[4]
		var y1:float=row[5]
		var head=[]
		for q in p:head.append(y1-(0. if absf(q.x)<absf((row[0]+row[1])*.5) else 12.))
		for j in 4:
			var k=(j+1)%4
			_wall(g,p[j],p[k],p[j],p[k],y0,head[j],head[k],_out(p[j],p[k],p),"t_ivory" if j%2 else "t_clad",950+i*5+j,false)
			g.t_line(_v(p[j],y0-6.),_v(p[j],head[j]),.7,.7,"t_vein")
			g.t_line(_v(p[j],head[j]),_v(p[k],head[k]),.5,.5,"t_lode",false)
		_cap(g,p,head,Vector3.UP,"t_seam")
		_cap(g,p,[y0,y0,y0,y0],Vector3.DOWN,"t_seam")
		# ties back to the shaft, clear of the slot
		var side=signf(row[0]+row[1])
		var z=(row[2]+row[3])*.5
		var near=minf(absf(row[0]),absf(row[1]))
		for y in [y0+4.,y0+38.,y1-22.]:
			g.t_line(Vector3(side*(_spine_at(y,side)[0]-.6),y-4.,z),Vector3(side*(near+.4),y,z),1.3,1.6,"t_seam")
		var y=y0+9.
		while y<y1-16.:
			var x=side*(maxf(absf(row[0]),absf(row[1]))+.15)
			g.t_line(Vector3(x,y,z-1.),Vector3(x,y+2.2,z-1.),.35,.2,"t_pin",false)
			y+=7.+9.*_hash(i,int(y))

static func _ties(g):
	# one dense bright band low down, broken into unequal pieces
	for s in [1.,-1.]:
		var p=_spine_poly(50.,s)
		for j in [1,2,3]:
			var n=_out(p[j],p[j+1],p)*.25
			var u=.04
			var k=0
			while u<.9:
				var len=.06+.16*_hash(j,k)
				g.t_line(_v(p[j].lerp(p[j+1],u)+n,50.),_v(p[j].lerp(p[j+1],minf(u+len,.97))+n,50.),1.4,.3,"t_forge",false)
				u+=len+.04
				k+=1
	# north of every spire floor (they end at z -51); nothing crosses the lift side
	for y in [46.,104.,166.,226.]:
		var z=CZ-minf(_spine_at(y,1.)[1],_spine_at(y,-1.)[1])+1.
		g.t_line(Vector3(-SLOT,y,z),Vector3(SLOT,y,z),1.1,1.6,"t_seam")

static func build(g)->void:
	if not g.mats.has("t_clad"):g.t_materials()
	g.a_flush()
	g.start("Spire shell")
	for s in [1.,-1.]:
		_spine(g,s)
	g.a_flush()
	g.start("Spire shell wings")
	for s in [1.,-1.]:
		for i in WINGS.size():_wing(g,WINGS[i],s,i)
	_ties(g)
	_ribs(g)
	_shoes(g)
	g.a_flush()
	g.start("Spire shell pods")
	_pods(g)
	_blades(g)
	_socket(g)
	g.a_flush()
	# the floor under the gate hall, open wherever circulation needs a way through
	g.start("Spire shell crown floor")
	var holes=[]
	var path="res://scripts/spire_rebuild/circulation.gd"
	if ResourceLoader.exists(path):holes=load(path).voids(TOP)
	elif g.has_method("t_stair_void"):
		var v=PackedVector2Array()
		for q in g.t_stair_void():v.append(q+Vector2(g.T_GROUND.x,g.T_GROUND.z))
		holes=[v]
	for s in [1.,-1.]:
		var parts=[_spine_poly(TOP,s)]
		for hole in holes:
			var next=[]
			for part in parts:next.append_array(Geometry2D.clip_polygons(part,hole))
			parts=next
		for part in parts:
			var ys=[]
			for q in part:ys.append(TOP)
			_cap(g,part,ys,Vector3.UP,"t_clad")
	g.a_flush()
