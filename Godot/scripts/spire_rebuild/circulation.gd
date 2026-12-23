extends RefCounted
## Routes through the spire: lift landings, hall side route, stairs (SC spire rebuild, Sonnet 1).
## Needs the shared-script edits in work/s1/route.patch and the hook use(g,focus) from activate().
## World metres. d below means hall depth: world z = d - 52.

const Y:=291.3          # gate floor
const UP:=294.86        # operations gallery and command balcony
const S01:=285.795      # first floor under the gate
## Side gallery outside the hall's east wall: x 19.35..22.95, d 20.3..34.4 (z -31.7..-17.6).
## Stair down is a switchback tower north of it, d 34.4..40.8 (z -17.6..-11.2).
const GX0:=19.35
const GX1:=22.95

static func replaces()->Array:
	return []

static func _rect(x0:float,z0:float,x1:float,z1:float)->PackedVector2Array:
	return PackedVector2Array([Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)])

static func voids(y:float)->Array:
	var out:=[]
	if y<Y+.1:out.append(_rect(-2.81,-28.,2.81,-22.))   # lift shaft, all levels up to the gate floor
	if y>S01-.3 and y<Y-.1:
		out.append(_rect(2.6,-30.,GX1,-28.4))           # S-01 passage, east from the floor's corridor
		out.append(_rect(19.55,-28.,GX1,-11.2))         # passage north and switchback stair
	return out

static func landings()->Array:
	var out:=[]
	for row in [["ground",0.],["gate",Y],["s01",S01]]:
		# The car opens south at the ground only; at the gate and at S-01 its north doors open.
		var north:bool=row[0]!="ground"
		out.append({"id":row[0],"y":row[1],"at":Vector3(0,row[1],-27.7 if north else -21.9),"yaw":PI if north else 0.,"width":2.4,"lift":true})
	return out

## Hall side door to the upper command gallery. Each point: {at, width, id}.
static func side_route()->Array:
	var p:=func(id:String,x:float,y:float,d:float,w:float)->Dictionary:
		return {"id":id,"at":Vector3(x,y,d-52.),"width":w}
	return [
		p.call("hall",17.8,Y,25.1,2.2),
		p.call("side_door",19.,Y,25.1,2.2),
		p.call("gallery",22.1,Y,25.1,1.6),
		p.call("medical",22.1,Y,27.,1.6),
		p.call("gallery_north",22.1,Y,33.5,1.6),
		p.call("stair_foot",20.3,Y,33.5,1.5),
		p.call("stair_head",20.3,UP,26.4,1.5),
		p.call("upper_door",19.,UP,25.,1.8),
		p.call("catwalk",6.07,UP,24.8,1.8),
		p.call("command",0.,UP,24.8,1.8)]

const HALF:=(Y+S01)*.5           # half landing of the stair down
const DOOR_Z0:=-28.2
const DOOR_Z1:=-25.6
## Doors in the hall's east wall: [id, floor, height].
const DOORS:=[["side",Y,2.6],["upper",UP,2.6]]

## Everything solid: [x0,x1,z0,z1,y0,y1]. build() draws the same boxes, so what blocks is what shows.
static func solids()->Array:
	var w:=[]
	# gallery walls (west side is the hall's own wall)
	w.append([19.3,GX1,-31.85,-31.7,Y,Y+6.6,"a_wall"])
	w.append([GX1,GX1+.15,-31.85,-17.6,Y+4.2,Y+6.6,"a_clear"])
	w.append([GX1,GX1+.04,-31.85,-26.2,Y,Y+4.2,"a_wall"])     # south of the medical door
	w.append([GX1,GX1+.04,-23.8,-17.6,Y,Y+4.2,"a_wall"])     # north of it
	# hall wall over and under the doors (the patch takes the whole bay out)
	w.append([18.76,19.24,DOOR_Z0,DOOR_Z1,Y+2.6,UP,"a_wall"])
	w.append([18.76,19.24,DOOR_Z0,DOOR_Z1,UP+2.6,Y+11.73,"a_wall"])
	# the hall wall turns away north of z -22.85: close the gallery's west side and north end
	w.append([19.2,19.35,-23.2,-17.6,Y-.3,Y+6.6,"a_wall"])
	w.append([19.3,GX1+.15,-17.6,-17.5,Y+3.4,Y+6.85,"a_wall"])
	w.append([19.55,GX1,-17.6,-17.5,S01+3.2,Y-.3,"a_wall"])
	# head of the doorway into the first spire floor
	w.append([2.82,2.98,-30.,-28.4,S01+2.8,S01+3.2,"a_wall"])
	# stair to the upper level: outer stringer rail, soffit end, landing rails
	for i in 8:
		var z0:float=-25.6+i*.775
		var h:float=(-19.4-z0)/6.2*(UP-Y)
		w.append([21.1,21.18,z0,z0+.775,Y,Y+h+1.05,"stringer"])
	w.append([19.3,21.1,-25.68,-25.6,Y+2.95,UP-.02,"a_plinth"])
	w.append([19.3,21.1,-22.95,-22.87,Y,Y+1.9,"a_plinth"])   # shuts the low space under the flight
	w.append([21.1,21.18,DOOR_Z0,DOOR_Z1,UP,UP+1.1,"rail"])
	w.append([19.3,21.18,DOOR_Z0-.08,DOOR_Z0,UP,UP+1.1,"rail"])
	# catwalk rails, from the hall wall to the balcony edge
	w.append([6.07,18.76,-28.18,-28.1,UP,UP+1.1,"rail"])
	w.append([6.07,18.76,-26.3,-26.22,UP,UP+1.1,"rail"])
	# stair down: tower walls, spine between the flights, rail at its head
	for x in [[19.3,19.55],[GX1,GX1+.15]]:
		w.append([x[0],x[1],-17.6,-11.05,S01-.3,Y+3.4,"a_wall"])
	w.append([19.55,GX1,-11.2,-11.05,S01-.3,Y+3.4,"a_wall"])
	w.append([21.05,21.25,-17.6,-12.8,S01,Y+1.1,"a_column"])
	w.append([21.25,GX1,-17.65,-17.55,Y,Y+1.1,"rail"])
	# passage under the gallery, then west to the S-01 corridor
	w.append([GX1,GX1+.15,-30.15,-17.6,S01,S01+3.2,"a_wall"])
	w.append([19.4,19.55,-28.4,-17.6,S01,S01+3.2,"a_wall"])
	w.append([2.82,GX1,-30.15,-30.,S01,S01+3.2,"a_wall"])
	w.append([2.82,19.55,-28.4,-28.25,S01,S01+3.2,"a_wall"])
	# pilasters on the gallery's outer wall, clear of the medical door
	for z in [-30.6,-27.6,-21.8,-18.6]:w.append([GX1-.09,GX1,z-.1,z+.1,Y,Y+4.2,"pilaster"])
	return w

static func _inside(p:Vector3,x0:float,x1:float,z0:float,z1:float)->bool:
	return p.x>=x0 and p.x<=x1 and p.z>=z0 and p.z<=z1

static func _near(p:Vector3,y:float)->bool:
	return absf(p.y-y)<1.2

## Walking height on my routes, NAN elsewhere. p.y picks the level where routes cross.
static func surface(p:Vector3)->float:
	var h:float
	if _inside(p,19.3,21.1,-25.6,-19.4):                  # stair up
		h=Y+(-19.4-p.z)/6.2*(UP-Y)
		if _near(p,h):return h
	if _inside(p,19.55,21.1,-17.6,-12.8):                 # first flight down
		h=Y-(p.z+17.6)/4.8*(Y-HALF)
		if _near(p,h):return h
	if _inside(p,21.1,GX1,-17.6,-12.8):                   # second flight down
		h=HALF-(-12.8-p.z)/4.8*(HALF-S01)
		if _near(p,h):return h
	if _inside(p,19.55,GX1,-12.8,-11.2) and _near(p,HALF):return HALF
	if _near(p,UP) and (_inside(p,18.4,21.1,DOOR_Z0,DOOR_Z1) or _inside(p,6.07,18.4,-28.1,-26.3)):return UP
	if _near(p,Y) and (_inside(p,19.,23.,-31.7,-17.6) or _inside(p,18.4,19.,DOOR_Z0,DOOR_Z1)):return Y
	if _near(p,S01) and (_inside(p,19.55,GX1,-30.,-17.6) or _inside(p,2.79,19.55,-30.,-28.4)):return S01
	return NAN

## True while the first spire floor has to exist: on the way down, in the passage, or inside it.
static func holds_floor(g,p:Vector3)->bool:
	if g.get_meta("circ_nav",false):return true          # routes are sampled with the floor there
	if g.riding!=null:return false
	if _inside(p,19.3,23.1,-23.,-10.9) and p.y>S01-1. and p.y<Y+1.5:return true   # stair head and stair
	if _inside(p,2.4,23.1,-30.3,-17.4) and absf(p.y-S01)<1.5:return true          # passage
	if _inside(p,-13.1,-2.8,-47.9,-31.5) and absf(p.y-S01)<2.4:return true        # west workroom and its links
	return _inside(p,-2.9,2.9,-51.5,-22.7) and absf(p.y-S01)<2.4                   # the floor itself

static func blocked(g,p:Vector3,r:float)->bool:
	if is_nan(surface(p)):return false
	var v:=Vector2(p.x,p.z)
	for q in solids():
		if p.y+1.7<=q[4] or p.y+.3>=q[5]:continue
		if v.distance_to(v.clamp(Vector2(q[0],q[2]),Vector2(q[1],q[3])))<r:return true
	if g.has_meta("circ"):
		for door in g.get_meta("circ").doors:
			if door.open>.9 or absf(p.y-door.y)>1.2:continue
			if absf(p.x-door.x)<.1+r and p.z>door.z0-r and p.z<door.z1+r:return true
	return false

static func _box(g,x0:float,x1:float,z0:float,z1:float,y0:float,y1:float,mat:String,sh:=1)->void:
	g.box(Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),mat,0.,sh)

static func _flight(g,x0:float,x1:float,z0:float,z1:float,y0:float,y1:float)->void:
	# z0 -> z1 climbs or drops from y0 to y1; each tread's top is on the walking line
	var n:=maxi(1,ceili(absf(y1-y0)/.18))
	for i in n:
		var a:=lerpf(z0,z1,float(i)/n)
		var b:=lerpf(z0,z1,float(i+1)/n)
		var top:=lerpf(y0,y1,(i+.5)/n)
		_box(g,x0,x1,minf(a,b),maxf(a,b),top-.24,top,"a_stair")
		_box(g,x0,x1,a-.02,a+.02,top-.012,top+.004,"a_glint",4)

## The hall's own open railing, on the lines that solids() blocks.
static func _rails(g)->void:
	for z in [-28.14,-26.26]:g.a_rail(Vector2(6.07,z),Vector2(18.76,z),UP,1.,1.1,false)
	g.a_rail(Vector2(21.14,DOOR_Z0),Vector2(21.14,DOOR_Z1),UP,-1.,1.1,false)
	g.a_rail(Vector2(19.3,DOOR_Z0-.04),Vector2(21.18,DOOR_Z0-.04),UP,1.,1.1,false)
	g.a_rail(Vector2(21.25,-17.6),Vector2(GX1,-17.6),Y,1.,1.1,false)
	# stair up: closed stringer under the pitch line, posts and a sloping handrail above it
	for i in 8:
		var z0:float=-25.6+i*.775
		var h:float=(-19.4-z0-.775)/6.2*(UP-Y)
		if h>.02:_box(g,21.11,21.17,z0,z0+.775,Y,Y+h,"a_plinth")
		var top:float=(-19.4-z0)/6.2*(UP-Y)
		g.stick(Vector3(21.14,Y+maxf(0.,h),z0),Vector3(21.14,Y+top+1.02,z0),.06,.07,"a_column")
		g.box(Vector3(21.14,Y+maxf(0.,h)+.07,z0),Vector3(.096,.22,.065),"a_portal",0.,4)
	for rise in [1.02,.55]:
		g.stick(Vector3(21.14,UP+rise,-25.6),Vector3(21.14,Y+rise,-19.4),.07 if rise>1. else .025,.07 if rise>1. else .025,"a_glint" if rise>1. else "a_column")
	# both flights down: a handrail on the wall side and on the spine
	for x in [19.62,20.98]:g.stick(Vector3(x,Y+.98,-17.6),Vector3(x,HALF+.98,-12.8),.05,.05,"a_glint")
	for x in [21.32,GX1-.07]:g.stick(Vector3(x,S01+.98,-17.6),Vector3(x,HALF+.98,-12.8),.05,.05,"a_glint")

## Arm's-length detail with the hall's parts: louvred pilasters and jambs, fascias, signs, ribs, lamps.
static func _dress(g)->void:
	# gallery: pilasters, skirting and head trim, ceiling ribs, floor inlay
	for z in [-30.6,-27.6,-21.8,-18.6]:
		g.a_louver(Vector3(GX1-.04,Y,z),3.4,-PI*.5,.2,6)
	for run in [[-31.7,-26.2],[-23.8,-17.6]]:
		_box(g,GX1-.035,GX1,run[0],run[1],Y,Y+.19,"a_mullion")
		_box(g,GX1-.05,GX1,run[0],run[1],Y+3.5,Y+3.66,"a_plinth")
		_box(g,GX1-.058,GX1-.05,run[0],run[1],Y+3.54,Y+3.575,"a_glint",4)
	# the hall's outer face inside the gallery was bare seams; panel it between the doors and the stair
	for run in [[-31.7,-28.4],[-19.3,-17.6]]:
		_box(g,19.5,19.56,run[0],run[1],Y,Y+.19,"a_mullion")
		_box(g,19.5,19.57,run[0],run[1],Y+3.5,Y+3.66,"a_plinth")
	for z in [-31.,-28.6,-24.8,-22.4,-20.,-17.9]:
		_box(g,19.5,GX1,z-.11,z+.11,Y+6.4,Y+6.6,"a_column")
		_box(g,19.6,GX1-.1,z-.04,z+.04,Y+6.375,Y+6.4,"a_glint",4)
	for x in [21.3,22.7]:_box(g,x-.015,x+.015,-31.6,-17.7,Y,Y+.008,"a_trim",4)
	# doors: louvred posts either side on both faces, a sign over each
	for d in DOORS:
		for side in [[18.7,-PI*.5,"Gate medical" if d[0]=="side" else "Operations","Also command balcony" if d[0]=="side" else "Command balcony"],
				[19.3,PI*.5,"Gate hall","Navigation chamber" if d[0]=="side" else "Command balcony"]]:
			for z in [DOOR_Z0-.2,DOOR_Z1+.2]:g.a_louver(Vector3(side[0],d[1],z),d[2]+.2,side[1],.19,6)
			if d[0]=="side" or side[0]>19.:g.a_sign(Vector3(side[0],d[1]+d[2]+.46,(DOOR_Z0+DOOR_Z1)*.5),side[1],side[2],side[3],2.3)
		_box(g,18.72,19.28,DOOR_Z0,DOOR_Z1,d[1],d[1]+.015,"a_portal")
		for z in [DOOR_Z0+.12,DOOR_Z1-.12]:_box(g,18.72,19.28,z-.012,z+.012,d[1]+.015,d[1]+.02,"a_glint",4)
	g.a_sign(Vector3(22.1,Y+2.9,-31.68),0.,"Gate medical","On the right going north",1.6)
	g.a_sign(Vector3(22.1,Y+2.7,-17.66),PI,"First spire floor","Stair down",1.6)
	# catwalk edges and the soffits
	for z in [-28.1,-26.3]:
		g.a_fascia(Vector2(6.07,z) if z<-27. else Vector2(18.76,z),Vector2(18.76,z) if z<-27. else Vector2(6.07,z),UP,"a_teal",false)
	g.a_underlights(Vector2(6.4,-27.2),Vector2(18.4,-27.2),UP-.57,.16)
	_box(g,19.5,21.1,-25.7,-25.66,UP-.3,UP-.24,"a_glint",4)
	# S-01 passage: ribs and a floor line, so the long run has a scale
	for x in [5.,8.5,12.,15.5,19.]:
		for z in [-29.97,-28.43]:_box(g,x-.08,x+.08,z-.03,z+.03,S01,S01+3.2,"a_portal")
		_box(g,x-.08,x+.08,-30.,-28.4,S01+3.05,S01+3.2,"a_column")
	_box(g,2.9,22.,-29.22,-29.18,S01,S01+.008,"mint")
	# lamps
	for row in [[21.4,Y+3.3,-29.6],[21.4,Y+3.3,-23.],[20.8,Y+5.6,-20.],[12.,UP+1.5,-27.2],[21.2,Y+2.6,-15.],[21.2,S01+2.6,-23.],[13.,S01+2.6,-29.2],[6.,S01+2.6,-29.2]]:
		g.a_bounce(Vector3(row[0],row[1],row[2]),"ffd2a0" if row[1]>Y-.1 else "c9e6ff",1.5,6.5,.4)

static func build(g)->void:
	g.start("Circulation • side gallery and stairs")
	for q in solids():
		if q[6] in ["rail","stringer","pilaster"]:continue
		_box(g,q[0],q[1],q[2],q[3],q[4],q[5],q[6],0 if q[6]=="a_clear" else 1)
	_rails(g)
	_dress(g)
	# floors and ceilings
	_box(g,19.24,GX1+.15,-31.85,-17.6,Y-.3,Y,"a_floor")
	_box(g,19.3,GX1+.15,-31.85,-17.6,Y+6.6,Y+6.85,"a_plinth")
	_box(g,19.55,GX1,-12.8,-11.2,HALF-.25,HALF,"a_floor")
	_box(g,19.55,GX1,-19.4,-17.6,S01-.3,S01,"a_floor")
	_box(g,19.55,GX1,-17.6,-11.2,S01-.3,S01,"a_floor")        # bottom of the tower, under the flights
	_box(g,19.3,GX1+.15,-17.6,-11.05,Y+3.4,Y+3.6,"a_plinth")
	_box(g,19.4,GX1+.15,-30.15,-19.4,S01-.3,S01,"a_floor")
	_box(g,2.82,19.4,-30.15,-28.25,S01-.3,S01,"a_floor")
	_box(g,19.4,GX1+.15,-30.15,-17.6,S01+3.2,S01+3.4,"a_column")
	_box(g,2.82,19.4,-30.15,-28.25,S01+3.2,S01+3.4,"a_column")
	_box(g,19.24,21.1,DOOR_Z0,DOOR_Z1,UP-.25,UP,"a_floor")
	_box(g,6.07,19.,-28.1,-26.3,UP-.25,UP,"a_floor")
	_box(g,6.07,18.76,-27.3,-27.1,UP-.55,UP-.25,"a_column")
	_flight(g,19.45,21.1,-19.4,-25.6,Y,UP)
	_flight(g,19.55,21.05,-17.6,-12.8,Y,HALF)
	_flight(g,21.25,GX1,-12.8,-17.6,HALF,S01)
	# guide lines from the hall door to the medical door and the stairs
	_box(g,19.2,22.2,-26.96,-26.84,Y,Y+.012,"mint")
	_box(g,22.08,22.2,-26.9,-18.5,Y,Y+.012,"mint")
	for z in [-30.,-25.,-20.,-14.5]:_box(g,GX1-.06,GX1,z-.8,z+.8,Y+2.95,Y+3.05,"a_glint",4)
	for z in [-27.,-21.]:_box(g,GX1-.06,GX1,z-.8,z+.8,S01+2.7,S01+2.8,"a_amber",4)
	for x in [8.,15.]:_box(g,x-.8,x+.8,-29.99,-29.95,S01+2.7,S01+2.8,"a_amber",4)
	# door frames, both faces
	for d in DOORS:
		for x in [18.72,19.28]:
			for z in [DOOR_Z0,DOOR_Z1]:_box(g,x-.05,x+.05,z-.09,z+.09,d[1],d[1]+d[2],"a_portal")
			_box(g,x-.05,x+.05,DOOR_Z0-.2,DOOR_Z1+.2,d[1]+d[2],d[1]+d[2]+.2,"a_portal")
	# lift landings: threshold, head light and a call panel
	var panels:=[]
	for l in landings():
		# Everything sits on the fixed lift entrance (shaft centre d=27), not on the car's face.
		var out:=-1. if l.id!="ground" else 1.
		var at:=func(n:float)->float:return -25.+out*n       # n metres out from the shaft centre
		var span:=func(x0:float,x1:float,n0:float,n1:float,y0:float,y1:float,mat:String,sh:=1):
			_box(g,x0,x1,minf(at.call(n0),at.call(n1)),maxf(at.call(n0),at.call(n1)),l.y+y0,l.y+y1,mat,sh)
		span.call(-1.2,1.2,2.36,2.44,.022,.032,"a_glint",4)    # threshold, on the sill
		span.call(-1.2,1.2,2.38,2.53,3.07,3.12,"a_glint",4)    # head light, on the door head
		span.call(-2.1,2.1,2.375,2.4,3.08,3.11,"ebony")       # its rail, hidden in the head, to the shaft posts
		span.call(1.55,1.85,2.375,2.61,1.05,1.45,"ebony")      # call panel, built out of the louvre
		span.call(1.68,1.72,2.375,2.4,0.,1.05,"ebony")         # its riser, behind the louvre
		span.call(1.64,1.76,2.605,2.625,1.2,1.32,"mint",4)
		panels.append([Vector3(1.7,l.y+1.25,at.call(2.64)),out,l.id])
	for p in panels:
		var s:Dictionary=g.site("circ",p[0],"Call the lift",.5,2.6,Vector3(0,0,p[1]))
		s["circ"]=["call",{"ground":0,"gate":1,"s01":4}[p[2]]]
	for d in DOORS:
		for side in [[18.7,-1.],[19.3,1.]]:
			var at:=Vector3(side[0],d[1]+1.25,DOOR_Z1+.45)
			_box(g,at.x-.04,at.x+.04,at.z-.12,at.z+.12,at.y-.18,at.y+.18,"ebony")
			_box(g,at.x+side[1]*.045-.008,at.x+side[1]*.045+.008,at.z-.05,at.z+.05,at.y-.05,at.y+.05,"mint",4)
			var s:Dictionary=g.site("circ",at+Vector3(side[1]*.06,0,0),"Open or close the "+d[0]+" door",.5,2.6,Vector3(side[1],0,0))
			s["circ"]=["door",d[0]]
	g.flush()
	# sliding leaves, each its own node so it can move
	var doors:=[]
	var mid:=(DOOR_Z0+DOOR_Z1)*.5
	var half:=(DOOR_Z1-DOOR_Z0)*.5
	for d in DOORS:
		var leaves:=[]
		for k in [-1.,1.]:
			g.start("Circulation • "+d[0]+" door leaf",Vector3(19.,d[1],mid+k*half*.5))
			g.box(Vector3(0,d[2]*.5,0),Vector3(.09,d[2],half),"a_column",0.,0)
			g.box(Vector3(0,d[2]*.55,-k*half*.3),Vector3(.11,d[2]*.6,.05),"a_glint",0.,4)
			leaves.append(g.stage)
			g.flush()
		doors.append({"id":d[0],"y":d[1],"open":0.,"want":0.,"x":19.,"z0":DOOR_Z0,"z1":DOOR_Z1,"leaves":leaves,"home":[mid-half*.5,mid+half*.5]})
	# The floor beyond is only built while the lift serves it, so its doorway stays shut until then.
	var floor_leaves:=[]
	for k in [-1.,1.]:
		g.start("Circulation • floor door leaf",Vector3(2.9,S01,-29.2+k*.4))
		g.box(Vector3(0,1.4,0),Vector3(.09,2.8,.8),"a_column",0.,0)
		g.box(Vector3(0,1.55,-k*.24),Vector3(.11,1.7,.05),"a_glint",0.,4)
		floor_leaves.append(g.stage)
		g.flush()
	doors.append({"id":"floor","y":S01,"open":0.,"want":0.,"x":2.9,"z0":-30.,"z1":-28.4,"leaves":floor_leaves,"home":[-29.6,-28.8]})
	g.set_meta("circ",{"doors":doors})
	for row in PLACES:
		g.location(row[0],row[1],row[2],row[3],row[4],4)
		g.map_nodes[row[0]]["atrium"]=true
	place_medical(g)
	for pair in [["gate","circ_gallery"],["circ_gallery","circ_catwalk"],["circ_catwalk","balcony"],["circ_gallery","circ_s01"]]:
		g.link(pair[0],pair[1])

## The guide leads to the front of medical.gd's reception desk. medical.gd may build
## before or after this module, so build(), nav() and tick() all call this; it acts once.
static func place_medical(g)->void:
	if g.has_meta("circ_med") or not g.map_nodes.has("gatemed"):return
	g.set_meta("circ_med",true)
	g.map_nodes["gatemed"]["at"]=Vector3(26.6,Y,-27.4)
	g.map_nodes["gatemed"]["atrium"]=true
	g.link("circ_gallery","gatemed")

## Map and guide places: [id, title, at, radius, blurb].
const PLACES:=[
	["circ_gallery","Side gallery",Vector3(22.,Y,-24.),3.,"Past the medical door to the stairs."],
	["circ_catwalk","Command catwalk",Vector3(12.,UP,-27.2),3.,"The side way up to the command balcony."],
	["circ_s01","First spire floor",Vector3(0,S01,-40.),2.2,"The floor under the gate hall, down the stair past medical."]]

## Which place a point on my routes belongs to, "" elsewhere.
static func zone(p:Vector3)->String:
	# The S-01 room as spire_rooms.blocked() walls it, up to the lift gate band (world z=local-52).
	if absf(p.y-S01)<1. and absf(p.x)<2.6 and p.z> -50.86 and p.z< -27.86:return "circ_s01"
	if absf(p.y-S01)<1. and _in_s01_west(p):return "circ_s01"
	if is_nan(surface(p)):return ""
	if p.y>Y+2.4 and p.x<18.4:return "circ_catwalk"
	if absf(p.y-Y)<.3:return "circ_gallery"
	# Stair and passage between levels: walkable, but no place, so no guide ends part way.
	return "circ_stair"

## The S-01 west workroom and its two openings, clear plan area in world x and z.
static func _in_s01_west(p:Vector3)->bool:
	if p.x> -2.6 or p.x< -12.9:return false
	if p.x> -3.8:
		var in_o1:bool=p.z> -41.4 and p.z< -38.8
		var in_o2:bool=p.z> -36.15 and p.z< -34.55
		return in_o1 or in_o2
	return p.z> -47.7 and p.z< -31.7

## For the route baker: every door and lift guard counts as open while it samples, then is put back.
static func nav(g,on:bool)->void:
	place_medical(g)
	g.set_meta("circ_nav",on)
	if g.has_method("circ_holds_floor"):g.spire_sync()
	if not g.has_meta("circ"):return
	for door in g.get_meta("circ").doors:
		if on:
			door["kept"]=door.open
			door.open=1.
		else:door.open=door.get("kept",door.open)

## Doors slide; a door never closes on the walker.
static func tick(g,dt:float)->void:
	if not g.has_meta("circ"):return
	place_medical(g)
	var hold:=holds_floor(g,g.feet)
	if hold!=bool(g.get_meta("circ_hold",false)) or (hold and not g.spire_rooms.has(4)):
		g.set_meta("circ_hold",hold)
		var began:=Time.get_ticks_usec()
		g.spire_sync()
		g.set_meta("circ_load_ms",maxf(g.get_meta("circ_load_ms",0.),(Time.get_ticks_usec()-began)*.001))
	for door in g.get_meta("circ").doors:
		var half:float=(door.z1-door.z0)*.5
		var f:Vector3=g.feet
		if door.id=="floor":
			var near:bool=absf(f.y-door.y)<1.2 and f.x<8. and f.x>1.5
			door.want=1. if near and g.spire_rooms.has(4) else 0.
		var want:float=door.want
		# a guided walk opens what lies in its way
		if door.id!="floor" and g.assisted and absf(f.y-door.y)<1.2 and Vector2(f.x-19.,f.z-(DOOR_Z0+DOOR_Z1)*.5).length()<2.6:door.want=1.
		if want<.5 and door.open>0. and absf(f.y-door.y)<1.2 and absf(f.x-door.x)<.75 and f.z>door.z0-.4 and f.z<door.z1+.4:want=1.
		door.open=move_toward(door.open,want,dt*1.6)
		for i in 2:door.leaves[i].position.z=door.home[i]+(-1. if i==0 else 1.)*half*.98*door.open

## Controls. Returns true when the site was one of mine.
static func use(g,site:Dictionary)->bool:
	if not site.has("circ"):return false
	var what:Array=site.circ
	if what[0]=="door":
		for door in g.get_meta("circ").doors:
			if door.id==what[1]:door.want=0. if door.want>.5 else 1.
	elif g.riding==null and not g.t_lift.is_empty() and not g.t_lift.ride and g.t_lift.stopped!=what[1]:
		g.t_depart(what[1],g.T_CAR+Vector3.UP*g.t_lift.cab.position.y)
	return true
