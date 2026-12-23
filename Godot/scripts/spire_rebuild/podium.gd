extends RefCounted
## Angular podium and new ground plan round the gate lift (Sonnet 3). World metres, deck y 0, north = -z.
## build(g) draws halls and passages (run it where open_plaza ran); connect(g) runs where connectors() ran.

const DOOR_W:=6.0
const PASS_W:=7.0
const WALL:=.6
# id -> title, centre x, centre z, half x, half z, chamfer, height, blurb. The plaza is open sky.
const ROOMS:={
	"control":["Control room",0.,0.,15.,15.,6.,11.,"Chair on the central dais • core west • tower lift north"],
	"core":["Power core",-38.,0.,12.6,12.6,5.,9.5,"Harmonics and shield diagnostics"],
	"transit":["Transporter",38.,0.,12.6,12.6,5.,8.5,"Platform controls • east gallery to Fathom base"],
	"west":["Expedition quarters",-38.,32.,12.6,12.6,4.,7.5,"Habitat • bunks, mess and ocean lounge"],
	"east":["Utilities",38.,32.,12.6,12.6,4.,8.,"Fabrication shop and water reclamation"],
	"archive":["Builder archives",-38.,-38.,12.6,12.6,5.,9.,"Crystal index and planetary records"],
	"med":["Infirmary",38.,-38.,12.6,12.6,5.,8.,"Medical laboratory and recovery ward"]}
const PLAZA_HALF:=15.5
# ground hall round the gate lift (the old antechamber outline, squared to angled facets)
const HALL:=[Vector2(-10.4,-19),Vector2(-19,-22.9),Vector2(-19,-51.4),Vector2(-13.6,-56.8),Vector2(13.6,-56.8),Vector2(19,-51.4),Vector2(19,-22.9),Vector2(10.4,-19)]
const HALL_H:=10.
# the roofed north part of the ground hall
const RING:=[Vector2(-19,-33),Vector2(-19,-51.4),Vector2(-13.6,-56.8),Vector2(13.6,-56.8),Vector2(19,-51.4),Vector2(19,-33)]
# the three steps of a hall roof: foot and head above the wall top, plan scale at foot and head
const ROOF_STEPS:=[[0.,.5,1.04,1.02],[.5,1.,.9,.84],[1.,1.4,.66,.6]]
# passages: from, to, start, end
const PASSAGES:=[
	["control","transfer",Vector2(0,-15),Vector2(0,-19)],
	["control","core",Vector2(-15,0),Vector2(-25.4,0)],
	["control","transit",Vector2(15,0),Vector2(25.4,0)],
	["core","west",Vector2(-38,12.6),Vector2(-38,19.4)],
	["core","archive",Vector2(-38,-12.6),Vector2(-38,-25.4)],
	["transit","east",Vector2(38,12.6),Vector2(38,19.4)],
	["transit","med",Vector2(38,-12.6),Vector2(38,-25.4)],
	["archive","transfer",Vector2(-25.4,-38),Vector2(-19,-38)],
	["med","transfer",Vector2(25.4,-38),Vector2(19,-38)],
	["west","plaza",Vector2(-25.4,31.5),Vector2(-15.5,31.5)],
	["east","plaza",Vector2(25.4,31.5),Vector2(15.5,31.5)],
	["control","plaza",Vector2(0,15),Vector2(0,16)]]
# the one mass the halls rise out of: long straight edges, plaza slot cut in from the south
const EDGE:=[Vector2(-22,-60),Vector2(22,-60),Vector2(54,-52),Vector2(54,46),Vector2(48,48),Vector2(17,48),Vector2(17,16),
	Vector2(-17,16),Vector2(-17,48),Vector2(-48,48),Vector2(-54,46),Vector2(-54,-52)]
# daylight courts; the north-west one also serves the crown lift
const COURTS:=[Rect2(-21,-21,12,12),Rect2(9,-21,12,12)]
# roof terrace heights: z from, z to, height
const TIERS:=[[-61.,-19.,7.2],[-19.,19.,6.4],[19.,49.,5.8]]
# pier, gate point, outward bearing in degrees from +z toward +x, clear width, the room it serves
const GATES:=[
	["se",Vector2(41,70),30.,7.,"east"],["e",Vector2(78,0),90.,9.,"transit"],["ne",Vector2(40,-69),150.,6.,"med"],
	["nw",Vector2(-40,-69),210.,5.,"archive"],["w",Vector2(-76,0),270.,8.,"core"],["sw",Vector2(-41,70),330.,6.5,"west"]]

## The one short way from the Transporter door to the east gate runs north of Fathom (-z): a gap in the covered
## gallery's north rail (world x), a wider north end of the wall cut at x 54 and a north gate wall set further out.
const EAST_RAIL_GAP:=[51.35,53.5]
const EAST_CUT:=4.4          # half width of the outer wall cut, north side (south stays 3.6)
const EAST_TIE:=5.4          # where the north wall of the east gate starts, off the axis (others 4.2)
## sign beams of that way: x, z of the two things they hang from
const EAST_SIGNS:=[[53.8,-2.45,-4.45],[66.,-3.2,-5.6]]
## Body-height collision on the wall ribs a walker can reach. These 70 cannot be reached (sealed
## pockets between the halls, or behind the outer wall) and keep none. Positions are the rib lines (x, z).
const RIB_SEALED:=[
	Vector2(-6,-15.6), Vector2(6,-15.6), Vector2(10.92,-13.92), Vector2(13.92,-10.92),
	Vector2(15.6,-6), Vector2(15.6,6), Vector2(13.92,10.92), Vector2(10.92,13.92),
	Vector2(6,15.6), Vector2(-6,15.6), Vector2(-10.92,13.92), Vector2(-13.92,10.92),
	Vector2(-15.6,6), Vector2(-15.6,-6), Vector2(-27.48,-10.52), Vector2(-24.8,-5.3),
	Vector2(-24.8,5.3), Vector2(-27.48,10.52), Vector2(27.48,10.52), Vector2(24.8,5.3),
	Vector2(24.8,-5.3), Vector2(27.48,-10.52), Vector2(-31.95,18.8), Vector2(-26.98,20.98),
	Vector2(-24.8,25.7), Vector2(31.95,18.8), Vector2(24.8,25.7), Vector2(26.98,20.98),
	Vector2(-27.48,-27.48), Vector2(27.48,-27.48), Vector2(-17.91,-20.4), Vector2(-18,-9.6),
	Vector2(-20.4,-11.5), Vector2(-20.4,-16.5), Vector2(17.91,-20.4), Vector2(20.4,-16.5),
	Vector2(20.4,-11.5), Vector2(18,-9.6), Vector2(-12.8,-19.43), Vector2(-17.1,-21.38),
	Vector2(-19.6,-25.8), Vector2(-19.6,-31.6), Vector2(19.6,-31.6), Vector2(19.6,-25.8),
	Vector2(17.1,-21.38), Vector2(12.8,-19.43), Vector2(6.7,-18.4), Vector2(-6.7,-18.4),
	Vector2(-17.6,3.9), Vector2(-22.8,3.9), Vector2(-17.6,-3.9), Vector2(-22.8,-3.9),
	Vector2(17.6,-3.9), Vector2(22.8,-3.9), Vector2(17.6,3.9), Vector2(22.8,3.9),
	Vector2(-33.6,16), Vector2(-33.6,-14.73), Vector2(-33.6,-19), Vector2(-33.6,-23.27),
	Vector2(33.6,16), Vector2(33.6,-14.73), Vector2(33.6,-19), Vector2(33.6,-23.27),
	Vector2(-22.2,-33.6), Vector2(22.2,-33.6), Vector2(-22.92,27.1), Vector2(-17.98,27.1),
	Vector2(22.92,27.1), Vector2(17.98,27.1)]

static func replaces()->Array:
	return ["open_plaza","shell_control","shell_power","shell_transit","shells_districts","connectors","t_transfer_envelope","t_transfer_gallery","keel_approach","keel_flank"]

static func outline()->PackedVector2Array:
	return PackedVector2Array(EDGE)

static func _tier(z:float)->float:
	for row in TIERS:
		if z<row[1]:return row[2]
	return TIERS[2][2]

static func top(_p:Vector2)->float:
	return 0.

## What is drawn overhead, for the shell: {id,poly,height}. One entry per flat roof step at its drawn
## height. A sloped side is its own entry, kind "slope", listed over its outer outline at the LOW edge
## (height) with the high edge in "top": a reader that takes the highest entry never ends up above the roof.
## Where entries overlap, the highest one is the drawn surface. No entry = open sky (courts, plaza, lift void).
static func roofs()->Array:
	var out:=[]
	for id in ROOMS:_roof_entries(out,id,_room(id),ROOMS[id][6])
	_roof_entries(out,"transfer",PackedVector2Array(RING),HALL_H)
	for s in [-1.,1.]:out.append({"id":"transfer","kind":"flat","poly":_rect(Rect2(s*11.5-7.5,-33.,15.,14.)),"height":HALL_H+.5})
	# tops of the ground hall's own walls (its south part has no roof over it)
	for i in HALL.size():
		var u:Vector2=HALL[i]
		var v:Vector2=HALL[(i+1)%HALL.size()]
		var m:=(v-u).normalized().orthogonal()*(WALL+.1)*.5
		out.append({"id":"transfer","kind":"flat","poly":PackedVector2Array([u+m,v+m,v-m,u-m]),"height":HALL_H})
	for piece in _base_slabs():out.append({"id":"base","kind":"flat","poly":piece[0],"height":piece[1]})
	for r in _edge_runs():
		var t:Vector2=(r[1]-r[0]).normalized()
		var n:=Vector2(-t.y,t.x)*(WALL+.1)*.5
		out.append({"id":"base","kind":"flat","poly":PackedVector2Array([r[0]+n,r[1]+n,r[1]-n,r[0]-n]),"height":r[2]})
	for i in 2:
		for run in _step_runs(i):
			var u:Vector2=run[0]
			var v:Vector2=run[run.size()-1]
			out.append({"id":"base","kind":"flat","poly":_rect(Rect2(minf(u.x,v.x),u.y-.25,absf(v.x-u.x),.5)),"height":[7.2,6.4][i]+.05})
	for p in PASSAGES:
		if p[2].distance_to(p[3])<2.:continue
		out.append({"id":"passage","kind":"flat","poly":_passage_cap(p),"height":5.45})
	return out

static func _roof_entries(out:Array,id:String,poly:PackedVector2Array,h:float)->void:
	var c:=Vector2.ZERO
	for p in poly:c+=p/poly.size()
	for step in ROOF_STEPS:
		for row in [["slope",step[2],h+step[0],h+step[1]],["flat",step[3],h+step[1],h+step[1]]]:
			var q:=PackedVector2Array()
			for p in poly:q.append(c+(p-c)*row[1])
			var e:={"id":id,"kind":row[0],"poly":q,"height":row[2]}
			if row[0]=="slope":e["top"]=row[3]
			out.append(e)

static func _passage_cap(p:Array)->PackedVector2Array:
	var a:Vector2=p[2]
	var b:Vector2=p[3]
	var w:=DOOR_W if p[0]=="control" else PASS_W
	var t:=(b-a).normalized()
	var n:=Vector2(-t.y,t.x)
	return PackedVector2Array([a+n*(w*.5+.9),b+n*(w*.5+.9),b-n*(w*.5+.9),a-n*(w*.5+.9)])

static func thresholds()->Array:
	var out:=[]
	for t in GATES:out.append({"pier":t[0],"at":Vector3(t[1].x,0,t[1].y),"yaw":deg_to_rad(t[2]),"width":t[3]})
	return out

static func junction()->Dictionary:
	var doors:=[]
	for p in PASSAGES:
		if p[1]=="transfer":
			var at:Vector2=p[3]
			var n:Vector2=(p[3]-p[2]).normalized()
			doors.append({"at":Vector3(at.x,0,at.y),"yaw":atan2(n.x,n.y),"width":PASS_W if p[0]!="control" else DOOR_W,"to":p[0]})
	return {"poly":PackedVector2Array(HALL),"height":HALL_H,"doors":doors}

static func _room(id:String)->PackedVector2Array:
	var r:Array=ROOMS[id]
	var c:=Vector2(r[1],r[2])
	var x:float=r[3]
	var z:float=r[4]
	var k:float=r[5]
	var out:=PackedVector2Array()
	for p in [Vector2(-x+k,-z),Vector2(x-k,-z),Vector2(x,-z+k),Vector2(x,z-k),Vector2(x-k,z),Vector2(-x+k,z),Vector2(-x,z-k),Vector2(-x,-z+k)]:out.append(c+p)
	return out

# ------------------------------------------------------------------ building
static func build(g)->void:
	g.skin_on=false
	g.start("Podium plaza",Vector3.ZERO)
	_plaza(g)
	for id in ROOMS:
		g.start(ROOMS[id][0],Vector3.ZERO)
		_hall(g,id)
	g.start("Podium base",Vector3.ZERO)
	_base(g)
	g.start("Observatory support",Vector3.ZERO)
	_observatory_support(g)
	g.start("Gate lift junction",Vector3.ZERO)
	_junction(g)
	g.start("Podium passages",Vector3.ZERO)
	for p in PASSAGES:_passage(g,p)
	for t in GATES:
		g.start("Pier gate "+t[0],Vector3.ZERO)
		_gate(g,t)
		_ties(g,t)
		_head(g,t)
	g.flush()

## walkway links that need the lifts and the lower levels to exist
static func connect_places(g)->void:
	for p in PASSAGES:
		g.link(p[0],"gate" if p[1]=="transfer" and not g.map_nodes.has("transfer") else p[1])
	for pair in [["transit","drop"],["drop_lower","command"],["command","storage"],["command","reef"],["control","rise"],["rise_top","sky"]]:
		if pair[0]=="transit" and pair[1]=="drop":_east_gallery(g)
		else:g.gallery(pair[0],pair[1],pair[0] in ["drop_lower","command","rise_top","transit"] or pair[1] in ["rise","control"])
	g.skin_on=false
	g.start("Podium signs",Vector3.ZERO)
	_signs(g)
	g.flush()

## hull.gallery("transit","drop",true) with one gap in the north rail and its glass (EAST_RAIL_GAP).
static func _east_gallery(g)->void:
	g.link("transit","drop")
	var src=g.map_nodes["transit"]
	var dest=g.map_nodes["drop"]
	var f:Vector3=(dest.at-src.at).normalized()
	var start_at:Vector3=src.at+f*src.r
	var end_at:Vector3=dest.at-f*dest.r
	var length:float=start_at.distance_to(end_at)+.16
	var yaw:=atan2(f.x,f.z)
	var centre:Vector3=(start_at+end_at)*.5
	g.start(src.title+" — "+dest.title,centre,yaw)
	g.skin_on=true
	g.skin_walk=true
	g.skin_seam="s4_seam_ice"
	var x:=Vector3.RIGHT
	var y:=Vector3.UP
	var z:=Vector3.BACK
	g.box(-y*.35,Vector3(5.23,.7,length),"basalt")
	g.box(-y*.051,Vector3(4.93,.108,length),"gallery_paving")
	g.box(-y*.74,Vector3(5.38,.17,length),"copper")
	g.box(-y*.945,Vector3(4.83,.26,length),"steel")
	for s in [-1.,1.]:
		g.box(Vector3(1.54*s,.012,0),Vector3(.32,.017,length),"ebony",0.,0)
		g.box(Vector3(1.45*s,.027,0),Vector3(.062,.019,length),"brass",0.,0)
		g.box(Vector3(1.62*s,.027,0),Vector3(.042,.019,length),"dim",0.,0)
		# local +x is world north here; local z runs along world +x
		var runs:=[[-length*.5,length*.5]]
		if s>0.:runs=[[-length*.5,EAST_RAIL_GAP[0]-centre.x],[EAST_RAIL_GAP[1]-centre.x,length*.5]]
		for run in runs:
			var n:float=run[1]-run[0]
			var mid:float=(run[0]+run[1])*.5
			g.rail_line(x*2.41*s+z*mid,PI/2,n)
			g.box(Vector3(2.43*s,2.66,mid),Vector3(.037,3.39,n),"glass",0.,0)
			g.barrier(2.43*s*x+z*mid,.19,n,0.,false,4.5)
		g.box(Vector3(2.32*s,4.31,0),Vector3(.13,.18,length),"sun",0.,0)
	var steps:=maxi(1,roundi(length/3.))
	for i in range(steps+1):
		var p:Vector3=z*length*(float(i)/steps-.5)
		g.box(p+y*.012,Vector3(2.8,.021,.037),"brass",0.,0)
		if i<steps and i>0:
			for s in [-1,1]:
				g.slab(p+Vector3(s*2.44,1.81,0),Vector3(.28,5.4,.4),"steel")
				g.slab(p+Vector3(s*2.44,4.4,0),Vector3(.35,.16,.49),"honey",0.,0)
				g.stick(p+Vector3(s*2.35,3.27,0),p+Vector3(s*1.22,4.47,0),.23,.24,"brass")
		g.box(p+4.45*y,Vector3(4.94,.21,.35),"brass")
		g.light(p+3.8*y,"d6e4f0",1.7,5.)
	for row in [[-1.1,-3.5,7.6]]:
		g.box(y*(row[0]+row[1])*.5,Vector3(row[2],row[0]-row[1],length*.98),"old")
		g.box(y*row[1],Vector3(row[2]+.25,.16,length*.99),"steel")
	g.box(y*4.65,Vector3(5.24,.31,length),"basalt")

static func _register(g,id:String,title:String,c:Vector2,poly:PackedVector2Array,blurb:String,r:float)->void:
	g.location(id,title,Vector3(c.x,0,c.y),r,blurb,8)
	var rel:=PackedVector2Array()
	for p in poly:rel.append(p-c)
	g.regions.back()["outline"]=rel

static func _plaza(g)->void:
	var c:=Vector2(0,31.5)
	var h:=PLAZA_HALF
	var poly:=PackedVector2Array([c+Vector2(-h,-h),c+Vector2(h,-h),c+Vector2(h,h-5),c+Vector2(h-5,h),c+Vector2(-h+5,h),c+Vector2(-h,h-5)])
	_register(g,"plaza","Central spire plaza",c,poly,"North to control • west to quarters • east to utilities",PLAZA_HALF)
	g.push(Vector3(c.x,0,c.y))
	g.obelisk()
	g.pop()
	# inlaid rays run from the monolith to the open south slot
	for x in [-9.,-4.5,4.5,9.]:
		g.box(Vector3(x*.8,.008,c.y+9.),Vector3(.18,.012,13.),"brass",x*-.03,0)
	for s in [-1.,1.]:
		for z in [20.,28.,36.]:
			g.box(Vector3(s*14.6,.45,z),Vector3(1.1,.9,3.6),"basalt")
			g.box(Vector3(s*14.6,.93,z),Vector3(1.2,.07,3.7),"brass",0.,0)
			g.barrier(Vector3(s*14.6,0,z),1.2,3.7,0.,false,.95)

## one wall run from a to b with door gaps [[distance along, width],...]; out = unit normal away from the room
static func _wall(g,a:Vector2,b:Vector2,h:float,gaps:Array,out:Vector2,accent:String)->void:
	var len:=a.distance_to(b)
	var t:=(b-a)/len
	var yaw:=atan2(-t.y,t.x)
	gaps.sort_custom(func(x,y):return x[0]<y[0])
	var from:=0.
	var runs:=[]
	for gap in gaps:
		runs.append([from,gap[0]-gap[1]*.5])
		from=gap[0]+gap[1]*.5
	runs.append([from,len])
	for run in runs:
		var n:float=run[1]-run[0]
		if n<.3:continue
		var m:Vector2=a+t*(run[0]+n*.5)
		var at:=Vector3(m.x,0,m.y)
		g.barrier(at,n,WALL,yaw,false,h)
		g.box(at+Vector3(0,.55,0),Vector3(n,1.1,WALL+.25),"basalt",yaw)                    # plinth
		g.box(at+Vector3(0,(1.1+3.4)*.5,0),Vector3(n,2.3,WALL),"s4_pewter",yaw)
		g.box(at+Vector3(0,3.95,0),Vector3(n,1.1,WALL*.45),"dim",yaw,0)                     # recessed lit band
		g.box(at+Vector3(0,3.44,0),Vector3(n,.09,WALL+.2),"brass",yaw,0)
		g.box(at+Vector3(0,(4.5+h)*.5,0),Vector3(n,h-4.5,WALL+.1),"s4_pewter",yaw)
		# projecting dark ribs, leaning in as they rise
		var count:=int(n/4.2)
		for i in count:
			var q:Vector2=a+t*(run[0]+n*(i+.5)/count)+out*(WALL*.5+.3)
			var foot:=Vector3(q.x,0,q.y)
			var lean:=Vector3(out.x,0,out.y)
			g.stick(foot+lean*.75,foot+Vector3(0,h+.7,0)-lean*.15,.55,.75,"ebony",1,Vector3(t.x,0,t.y))
			_rib_guard(g,q,t,out,h,yaw)
			g.box(Vector3(q.x,h*.62,q.y)+lean*.34,Vector3(.09,h*.34,.09),accent,yaw,0)
	for gap in gaps:
		if gap[1]==0.:continue
		var m:Vector2=a+t*gap[0]
		var w:float=gap[1]
		var at:=Vector3(m.x,0,m.y)
		# deep reveal and lintel: 4 m clear under it
		g.box(at+Vector3(0,(4.+h)*.5,0),Vector3(w,h-4.,WALL),"s4_pewter",yaw)
		g.box(at+Vector3(0,4.15,0),Vector3(w+.7,.34,WALL+.7),"ebony",yaw)
		g.box(at+Vector3(0,3.96,0),Vector3(w-.2,.05,WALL+.3),accent,yaw,0)
		for s in [-1.,1.]:
			var j:Vector2=m+t*s*(w*.5+.18)
			g.box(Vector3(j.x,2.,j.y),Vector3(.36,4.,WALL+.8),"ebony",yaw)
			g.barrier(Vector3(j.x,0,j.y),.36,WALL+.8,yaw,false,4.)

## What a body (0 to 1.84 m) can touch of one leaning rib: from its inner face at head height to its outer
## edge at the foot, across its own width.
static func _rib_guard(g,q:Vector2,t:Vector2,out:Vector2,h:float,yaw:float)->void:
	var lean:=.9/(h+.7)                     # metres inward per metre up
	var half:=.375*sqrt(1.+lean*lean)       # half depth on a level cut
	var near:=.75-lean*1.84-half
	var far:=.75+half
	var sealed:=false
	for p in RIB_SEALED:
		if q.distance_to(p)<.05:sealed=true
	var ribs:Array=g.get_meta("podium_ribs",[])
	ribs.append([q,t,out,h,sealed,near,far])
	g.set_meta("podium_ribs",ribs)
	if sealed:return
	var c:=q+out*(near+far)*.5
	g.barrier(Vector3(c.x,0,c.y),.55,far-near,yaw,false,1.84)

## walls of a polygon room, with gaps where a passage or gate door meets an edge
static func _shell(g,poly:PackedVector2Array,h:float,doors:Array,accent:String)->void:
	var centre:=Vector2.ZERO
	for p in poly:centre+=p/poly.size()
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var t:=(b-a).normalized()
		var out:=Vector2(t.y,-t.x)
		if out.dot((a+b)*.5-centre)<0:out=-out
		var gaps:=[]
		for d in doors:
			if Geometry2D.get_closest_point_to_segment(d[0],a,b).distance_to(d[0])<.45:gaps.append([(d[0]-a).dot(t),d[1]])
		if gaps.size()==1 and gaps[0][1]==0.:continue
		_wall(g,a,b,h,gaps,out,accent)

static func _roof(g,poly:PackedVector2Array,h:float)->void:
	# plan_mass scales about the pose origin, so build each cap round its own centre
	var c:=Vector2.ZERO
	for p in poly:c+=p/poly.size()
	var rel:=PackedVector2Array()
	for p in poly:rel.append(p-c)
	g.push(Vector3(c.x,0,c.y))
	for i in ROOF_STEPS.size():
		var step:Array=ROOF_STEPS[i]
		g.plan_mass(rel,h+step[0],h+step[1],step[2],step[3],["s4_pewter","ebony","s4_pewter"][i])
	g.pop()

static func _doors(id:String)->Array:
	var out:=[]
	for p in PASSAGES:
		if p[0]==id:out.append([p[2],PASS_W if id!="control" else DOOR_W])
		if p[1]==id:out.append([p[3],PASS_W if p[0]!="control" else DOOR_W])
	for t in GATES:
		if t[4]==id:out.append([_gate_door(t),DOOR_W])
	if id=="control":out.append([Vector2(-12,-12),4.6])     # to the crown lift
	return out

static func _gate_door(t:Array)->Vector2:
	var c:=Vector2(ROOMS[t[4]][1],ROOMS[t[4]][2])
	var half:float=ROOMS[t[4]][3]
	match t[0]:
		"se":return Vector2(c.x,c.y+half)
		"sw":return Vector2(c.x,c.y+half)
		"ne":return Vector2(c.x,c.y-half)
		"nw":return Vector2(c.x,c.y-half)
		"e":return Vector2(c.x+half,c.y)
	return Vector2(c.x-half,c.y)

## plan_mass fans its caps from the pose origin, so it has to be given a convex polygon round its own centre
static func _mass(g,poly:PackedVector2Array,y0:float,y1:float,mat:String)->void:
	var c:=Vector2.ZERO
	for p in poly:c+=p/poly.size()
	var rel:=PackedVector2Array()
	for p in poly:rel.append(p-c)
	g.push(Vector3(c.x,0,c.y))
	g.plan_mass(rel,y0,y1,1.,1.,mat)
	g.pop()

static func _floor(g,poly:PackedVector2Array,mat:String)->void:
	_mass(g,poly,-.035,.004,mat)

static func _hall(g,id:String)->void:
	var r:Array=ROOMS[id]
	var c:=Vector2(r[1],r[2])
	var poly:=_room(id)
	var h:float=r[6]
	_register(g,id,r[0],c,poly,r[7],maxf(r[3],r[4]))
	_floor(g,poly,"hall_paving" if id in ["control","west","archive"] else "gallery_paving")
	_shell(g,poly,h,_doors(id),{"core":"sun","transit":"ice","med":"mint","archive":"violet","east":"mint","west":"sun"}.get(id,"azure"))
	_roof(g,poly,h)
	for s in [-1.,1.]:
		g.light(Vector3(c.x+s*r[3]*.45,3.9,c.y),"ffd6a7",2.6,11.)

# ------------------------------------------------------------------ the continuous base
static func _rect(r:Rect2)->PackedVector2Array:
	return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])

## the way through the filling from a hall's pier door to the outer edge
static func _corridor(t:Array)->PackedVector2Array:
	var door:=_gate_door(t)
	var n:=(door-Vector2(ROOMS[t[4]][1],ROOMS[t[4]][2])).normalized()
	var s:=Vector2(-n.y,n.x)*(DOOR_W*.5+.6)
	var north:=s*(EAST_CUT/(DOOR_W*.5+.6)) if t[0]=="e" else s
	return PackedVector2Array([door-north,door+s,door+n*16.+s,door+n*16.-north])

static func _halls()->Array:
	var out:=[PackedVector2Array(HALL)]
	for id in ROOMS:out.append(_room(id))
	return out

## parts of segment a-b outside every cut polygon
static func _outside(a:Vector2,b:Vector2,cuts:Array)->Array:
	var runs:=[PackedVector2Array([a,b])]
	for c in cuts:
		var next:=[]
		for r in runs:next.append_array(Geometry2D.clip_polyline_with_polygon(r,c))
		runs=next
	return runs

## the straight wall runs along one outline: [from, to, roof height, outward normal]
static func _runs(poly:PackedVector2Array,cuts:Array,inward_open:bool)->Array:
	var out_runs:=[]
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var t:=(b-a).normalized()
		var out:=Vector2(t.y,-t.x)
		# ribs stand on the open side: outside the mass, or inside a court
		if Geometry2D.is_point_in_polygon((a+b)*.5+out*.3,poly)!=inward_open:out=-out
		for run in _outside(a,b,cuts):
			# split where the roof height changes
			var p:Vector2=run[0]
			var q:Vector2=run[run.size()-1]
			var marks:=[0.,1.]
			for z in [-19.,19.]:
				if (p.y-z)*(q.y-z)<0.:marks.append((z-p.y)/(q.y-p.y))
			marks.sort()
			for k in marks.size()-1:
				var u:Vector2=p.lerp(q,marks[k])
				var v:Vector2=p.lerp(q,marks[k+1])
				if u.distance_to(v)<.8:continue
				out_runs.append([u,v,_tier((u.y+v.y)*.5),out])
	return out_runs

static func _courts()->Array:
	var out:=[]
	for r in COURTS:out.append(_rect(r))
	return out

## the ways cut through the outer and court walls
static func _ways()->Array:
	var ways:=[]
	for t in GATES:ways.append(_corridor(t))
	for p in PASSAGES:
		var a:Vector2=p[2]
		var b:Vector2=p[3]
		var n:Vector2=(b-a).normalized()
		var s:=Vector2(-n.y,n.x)*((DOOR_W if p[0]=="control" else PASS_W)*.5+WALL)
		ways.append(PackedVector2Array([a-n-s,b+n-s,b+n+s,a-n+s]))
	return ways

static func _edge_runs()->Array:
	var halls:=_halls()
	var ways:=_ways()
	var out:=_runs(PackedVector2Array(EDGE),ways+halls,false)
	for c in _courts():out.append_array(_runs(c,halls+ways,true))
	return out

static func _step_runs(i:int)->Array:
	var z:float=[-19.,19.][i]
	return _outside(Vector2(-54,z),Vector2(54,z),_halls()+_courts()+[_rect(Rect2(-17,16,34,32))])

## the flat roof of the base, [outline, height]: tiers cut into strips at every hall centre, so no piece has a hole
static func _base_slabs()->Array:
	var out:=[]
	var halls:=_halls()
	var courts:=_courts()
	var xs:=[-55.,-44.,-38.,-32.,-21.,-15.,-9.,0.,9.,15.,21.,32.,38.,44.,55.]
	for row in TIERS:
		for i in xs.size()-1:
			var strip:=_rect(Rect2(xs[i],row[0],xs[i+1]-xs[i],row[1]-row[0]))
			var pieces:Array=[]
			pieces.append_array(Geometry2D.intersect_polygons(strip,PackedVector2Array(EDGE)))
			for cut in halls+courts:
				var next:=[]
				for piece in pieces:
					for left in Geometry2D.clip_polygons(piece,cut):
						if not Geometry2D.is_polygon_clockwise(left):next.append(left)
				pieces=next
			for piece in pieces:out.append([piece,row[2]])
	return out

static func _slab(g,key:String,poly:PackedVector2Array,y0:float,y1:float,mat:String)->void:
	var tri:=Geometry2D.triangulate_polygon(poly)
	if tri.is_empty():return
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,tri.size(),3):
		for side in [[y1,Vector3.UP],[y0,Vector3.DOWN]]:
			var pts:=[]
			for k in 3:pts.append(Vector3(poly[tri[i+k]].x,side[0],poly[tri[i+k]].y))
			g.add_face(tool,pts,side[1])
	tool.index()
	g.meshes[key]=tool.commit()
	g.shape(key,Vector3.ZERO,Vector3.ONE,mat)

static func _base(g)->void:
	var count:=0
	for piece in _base_slabs():
		_slab(g,"podium_roof_%d"%count,piece[0],piece[1]-.4,piece[1],"s4_pewter")
		count+=1
	# outer walls, court walls, and the short faces where one terrace steps to the next
	for r in _edge_runs():_wall(g,r[0],r[1],r[2],[],r[3],"azure")
	for i in 2:
		for run in _step_runs(i):
			var u:Vector2=run[0]
			var v:Vector2=run[run.size()-1]
			var z:float=[-19.,19.][i]
			var lo:float=[6.4,5.8][i]
			var hi:float=[7.2,6.4][i]
			g.box(Vector3((u.x+v.x)*.5,(lo+hi)*.5,z),Vector3(u.distance_to(v),hi-lo+.1,.5),"ebony")

## a wall ramping down from the podium face to the gate: bevelled coping, a dark band on both faces
static func _flank(g,from:Vector2,to:Vector2,h0:float,h1:float,key:String)->void:
	var t:=(to-from).normalized()
	var side:=Vector3(-t.y,0,t.x)
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section:=func(p:Vector2,h:float)->Array:
		var o:=Vector3(p.x,0,p.y)
		return [o+side*.6,o+side*.6+Vector3(0,h-.4,0),o+side*.25+Vector3(0,h,0),o-side*.25+Vector3(0,h,0),o-side*.6+Vector3(0,h-.4,0),o-side*.6]
	var a:Array=section.call(from,h0)
	var b:Array=section.call(to,h1)
	var normals:=[side,(side+Vector3.UP).normalized(),Vector3.UP,(Vector3.UP-side).normalized(),-side]
	for i in 5:g.add_face(tool,[a[i],b[i],b[i+1],a[i+1]],normals[i])
	g.add_face(tool,b,Vector3(t.x,0,t.y))
	tool.index()
	g.meshes[key]=tool.commit()
	g.shape(key,Vector3.ZERO,Vector3.ONE,"s4_pewter")
	for s in [-1.,1.]:
		var lift:=Vector3(0,.55,0)
		g.stick(Vector3(from.x,0,from.y)+side*s*.6+lift*h0*.9,Vector3(to.x,0,to.y)+side*s*.6+lift*h1*.9,.07,.34,"ebony",0,side)
	g.stick(a[2].lerp(a[3],.5),b[2].lerp(b[3],.5),.16,.3,"brass",0,side)
	var m:=(from+to)*.5
	g.barrier(Vector3(m.x,0,m.y),from.distance_to(to),1.2,atan2(-t.y,t.x),false,h1)

static func _tie_from(t:Array,k:float)->float:
	return EAST_TIE if t[0]=="e" and k<0. else DOOR_W*.5+1.2

static func _ties(g,t:Array)->void:
	var door:=_gate_door(t)
	var n:=(door-Vector2(ROOMS[t[4]][1],ROOMS[t[4]][2])).normalized()
	var s:=Vector2(-n.y,n.x)
	var yaw:=deg_to_rad(t[2])
	var side:=Vector2(cos(yaw),-sin(yaw))
	if side.dot(s)<0.:side=-side
	for k in [-1.,1.]:
		# walk out from the door until the mass ends
		var from:Vector2=door+s*k*_tie_from(t,k)
		while Geometry2D.is_point_in_polygon(from+n*.25,PackedVector2Array(EDGE)):from+=n*.25
		var to:Vector2=t[1]+side*k*(t[3]*.5+2.4)
		var h:Array=WALLS_AT_GATE[t[0]]
		_flank(g,from,to,h[0],h[1],"podium_tie_%s_%d"%[t[0],int(k)])

# side wall height per gate: at the base wall, at the gate
const WALLS_AT_GATE:={"se":[3.6,2.6],"e":[4.6,3.4],"ne":[5.,3.],"nw":[5.4,4.6],"w":[3.8,2.6],"sw":[3.2,2.4]}
# how far the sign stands out from the gate line, and its height
const GATE_SIGN:={"se":[1.75,4.8],"e":[1.57,6.2],"ne":[1.9,4.85],"nw":[2.07,4.9],"w":[1.37,5.3],"sw":[2.95,4.8]}

## where the two side walls of a gate leave the base mass, and where they end
static func _tie_ends(t:Array)->Array:
	var door:=_gate_door(t)
	var n:=(door-Vector2(ROOMS[t[4]][1],ROOMS[t[4]][2])).normalized()
	var s:=Vector2(-n.y,n.x)
	var yaw:=deg_to_rad(t[2])
	var side:=Vector2(cos(yaw),-sin(yaw))
	if side.dot(s)<0.:side=-side
	var out:=[]
	for k in [-1.,1.]:
		var from:Vector2=door+s*k*_tie_from(t,k)
		while Geometry2D.is_point_in_polygon(from+n*.25,PackedVector2Array(EDGE)):from+=n*.25
		out.append([from,t[1]+side*k*(t[3]*.5+2.4),k])
	return out

## what stands on the two side walls, one profile per gate. Nothing reaches over the middle: the sky stays open.
static func _head(g,t:Array)->void:
	var ends:=_tie_ends(t)
	var h:Array=WALLS_AT_GATE[t[0]]
	for e in ends:
		var from:Vector2=e[0]
		var to:Vector2=e[1]
		var k:float=e[2]
		var run:=(to-from).normalized()
		var along:=Vector3(run.x,0,run.y)
		var away:=Vector2(-run.y,run.x)
		if away.dot(to-ends[0 if k>0. else 1][1])<0.:away=-away
		var o:=Vector3(away.x,0,away.y)
		var yaw:=atan2(-run.y,run.x)
		var at:=func(u:float,off:float,y:float)->Vector3:
			var q:=from.lerp(to,u)
			return Vector3(q.x,y,q.y)+o*off
		var top:=func(u:float)->float:return lerpf(h[0],h[1],u)
		match t[0]:
			"se": # three raked fins a side, fanning outward
				for i in 3:
					var u:=.2+i*.3
					g.stick(at.call(u,.75,0.),at.call(u,1.5,6.4-i*.8),.35,.9,"s4_pewter",1,along)
					g.stick(at.call(u,.98,0.),at.call(u,1.73,6.4-i*.8),.12,.4,"ebony",1,along)
			"e": # two broad buttresses with a dark slot and a bevelled cap
				for u in [.25,.75]:
					var y:float=top.call(u)+.5
					g.box(at.call(u,.95,y*.5),Vector3(2.4,y,.7),"s4_pewter",yaw)
					g.box(at.call(u,1.31,y*.5),Vector3(.3,y-1.,.06),"ebony",yaw,0)
					g.stick(at.call(u,.6,y),at.call(u,1.3,y-.45),2.4,.3,"ebony",1,along)
			"ne": # stepped buttresses, echoing the three frames
				for i in 3:
					var y:float=6.2-i*1.2
					g.box(at.call(.18+i*.3,1.,y*.5),Vector3(2.,y,.8),["ebony","s4_pewter","basalt"][i],yaw)
					g.box(at.call(.18+i*.3,1.,y+.08),Vector3(2.2,.16,1.),"brass",yaw,0)
			"nw": # deep vertical ribs on the outer face, coping leaning inward
				for i in 5:
					var u:=.1+i*.2
					g.box(at.call(u,.85,top.call(u)*.5),Vector3(.45,top.call(u)+.3,.5),"ebony",yaw)
				g.stick(at.call(0.,-.2,h[0]+.1),at.call(1.,-.2,h[1]+.1),.7,.22,"ebony",1,along)
			"w": # thin blades leaning out
				for i in 4:
					var u:=.14+i*.24
					g.stick(at.call(u,.2,top.call(u)-.2),at.call(u,2.1,7.2-i*.5),.2,.8,"s4_pewter",1,along)
			"sw": # ribs that bend in and stop well short of the middle
				for i in 4:
					var u:=.14+i*.24
					g.stick(at.call(u,0.,top.call(u)-.2),at.call(u,.15,4.8),.3,.4,"copper",1,along)
					g.stick(at.call(u,.15,4.8),at.call(u,-1.,5.9),.26,.34,"copper",1,along)
				g.stick(at.call(.11,-1.,5.9),at.call(.89,-1.,5.9),.45,.42,"copper",1,Vector3.UP)
	# a slim beam across the gate face carries the signs
	var sign:Array=GATE_SIGN[t[0]]
	var yaw:=deg_to_rad(t[2])
	var out:=Vector2(sin(yaw),cos(yaw))
	for f in [-1.,1.]:
		var c:Vector2=t[1]+out*f*(sign[0]-.16)
		g.box(Vector3(c.x,sign[1],c.y),Vector3(t[3]+.4,.6,.22),"ebony",yaw)

## every door: {c: middle of the wall, n: out of the hall, hall: its name (shown outside),
## to: where it leads (shown inside), y: sign height, off: how far the sign face stands from c}
static func _door_list(g)->Array:
	var names:=func(id:String)->String:return g.map_nodes[id].title
	var piers:={"se":"Southeast pier","e":"East pier","ne":"Northeast pier","nw":"Northwest pier","w":"West pier","sw":"Southwest pier"}
	var out:=[]
	for p in PASSAGES:
		for end in [[p[0],p[2],p[3],p[1]],[p[1],p[3],p[2],p[0]]]:
			if end[0]=="plaza":continue     # the plaza is open: no door at that end
			var n:Vector2=(end[2]-end[1]).normalized()
			out.append({"c":end[1],"n":n,"hall":names.call(end[0]),"to":names.call(end[3]),"y":4.62,"off":.38})
	for t in GATES:
		var door:=_gate_door(t)
		var n:=(door-Vector2(ROOMS[t[4]][1],ROOMS[t[4]][2])).normalized()
		# the east way turns at the Transporter door (left, going east) and at the lift (right, coming back)
		out.append({"c":door,"n":n,"hall":names.call(t[4]),"to":("← " if t[0]=="e" else "")+piers[t[0]],"y":4.62,"off":.38})
		var yaw:=deg_to_rad(t[2])
		out.append({"c":t[1],"n":Vector2(sin(yaw),cos(yaw)),"hall":names.call(t[4])+(" →" if t[0]=="e" else ""),"to":piers[t[0]],"y":GATE_SIGN[t[0]][1],"off":GATE_SIGN[t[0]][0]})
	out.append({"c":Vector2(-12,-12),"n":Vector2(-1,-1).normalized(),"hall":names.call("control"),"to":names.call("rise"),"y":4.62,"off":.38})
	out.append({"c":Vector2(0,-21.95),"n":Vector2(0,1),"hall":names.call("gate_lift"),"to":names.call("transfer"),"y":3.,"off":.14})
	return out

static func _plate(g,at:Vector3,label:String,yaw:float,most:=3.85)->void:
	g.signboard(at,label,yaw,most)
	g.push(at,yaw)
	g.box(Vector3(0,0,.097),Vector3(clampf(.144*label.length()+.72,1.35,most)-.34,.34,.006),"ebony",0.,0)
	g.pop()

static func _signs(g)->void:
	g.box(Vector3(0,3.,-21.95),Vector3(3.6,.55,.16),"ebony")       # header over the ground lift, no collision
	for s in [-1.,1.]:g.box(Vector3(s*1.66,2.88,-22.26),Vector3(.16,.2,.5),"ebony")   # arms from the lift frame
	# the way round Fathom: a beam over it at each end; faces read "east pier" going east, "transporter" coming back
	for row in EAST_SIGNS:
		g.box(Vector3(row[0],2.78,(row[1]+row[2])*.5),Vector3(.16,.14,row[1]-row[2]),"ebony")
		var mid:float=(row[1]+row[2])*.5
		var turn_back:="← " if row[0]<60. else ""
		var turn_in:=" →" if row[0]>60. else ""
		if row[0]<60.:mid=-3.5
		var at:=Vector3(row[0],2.5,mid)
		_plate(g,at+Vector3(-.07,0,0),"East pier",-PI/2.,1.7)
		_plate(g,at+Vector3(.07,0,0),turn_back+g.map_nodes["transit"].title+turn_in,PI/2.,1.7)
	for d in _door_list(g):
		var at:=Vector3(d.c.x,d.y,d.c.y)
		var n:=Vector3(d.n.x,0,d.n.y)
		_plate(g,at+n*d.off,d.hall,atan2(n.x,n.z))
		_plate(g,at-n*d.off,d.to,atan2(-n.x,-n.z))

## the crown observatory (floor y 43, radius 10.6): four broad slanted piers off the control hall roof
static func _observatory_support(g)->void:
	var roof:float=ROOMS["control"][6]+1.
	for i in 4:
		var a:=TAU*i/4.
		var d:=Vector3(sin(a),0,cos(a))
		var s:=Vector3(d.z,0,-d.x)
		var lo:=d*12.5+Vector3(0,roof,0)
		var hi:=d*7.6+Vector3(0,41.6,0)
		var ring:=[lo-s*3.2-d*2.2,lo+s*3.2-d*2.2,lo+s*3.2+d*2.2,lo-s*3.2+d*2.2,hi-s*1.5-d*1.1,hi+s*1.5-d*1.1,hi+s*1.5+d*1.1,hi-s*1.5+d*1.1]
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in [[0,1,5,4,-d],[1,2,6,5,s],[2,3,7,6,d],[3,0,4,7,-s]]:
			g.add_face(tool,[ring[f[0]],ring[f[1]],ring[f[2]],ring[f[3]]],f[4])
		tool.index()
		g.meshes["obs_pier_%d"%i]=tool.commit()
		g.shape("obs_pier_%d"%i,Vector3.ZERO,Vector3.ONE,"s4_pewter")
		g.stick(lo+d*2.3,hi+d*1.2,.9,.3,"ebony",1,s)
		g.box(d*12.5+Vector3(0,roof-.3,0),Vector3(7.4,1.,5.),"ebony",a)
	g.disk(Vector3(0,41.6,0),10.,1.,"s4_pewter",8,PI/8.)

static func _junction(g)->void:
	var poly:=PackedVector2Array(HALL)
	_floor(g,poly,"hall_paving")
	var doors:=[]
	for p in PASSAGES:
		if p[1]=="transfer":doors.append([p[3],PASS_W if p[0]!="control" else DOOR_W])
	_shell(g,poly,HALL_H,doors+[[Vector2(0,-56.8),0.]],"azure")
	_clerestory(g)
	_roof_ring(g,HALL_H)
	for x in [-14.,14.]:
		for z in [-48.]:
			g.box(Vector3(x,HALL_H*.5,z),Vector3(1.1,HALL_H,1.1),"ebony",PI*.25)
			g.box(Vector3(x,3.4,z),Vector3(1.25,.1,1.25),"brass",PI*.25,0)
			g.barrier(Vector3(x,0,z),1.1,1.1,PI*.25,false,HALL_H)
	g.light(Vector3(-9,5,-38),"ffd6a7",3.,14.)
	g.light(Vector3(9,5,-38),"ffd6a7",3.,14.)

## north wall: solid below the base roof, then a row of tall openings to the sky
static func _clerestory(g)->void:
	var z:=-56.8
	g.barrier(Vector3(0,0,z),27.2,WALL,0.,false,HALL_H)
	g.box(Vector3(0,3.8,z),Vector3(27.2,7.6,WALL),"s4_pewter")
	g.box(Vector3(0,9.75,z),Vector3(27.2,.5,WALL),"s4_pewter")
	for i in 8:
		g.box(Vector3(-13.3+i*3.8,8.55,z),Vector3(.6,1.9,WALL+.4),"ebony")

## the hall ceiling is left open over the lift and its landing (z > -33) for circulation's voids
static func _roof_ring(g,h:float)->void:
	_roof(g,PackedVector2Array(RING),h)
	for s in [-1.,1.]:
		g.box(Vector3(s*11.5,h+.25,-26.),Vector3(15.,.5,14.),"s4_pewter")

static func _passage(g,p:Array)->void:
	var a:Vector2=p[2]
	var b:Vector2=p[3]
	var w:=DOOR_W if p[0]=="control" else PASS_W
	var len:=a.distance_to(b)
	var t:=(b-a)/len
	var n:=Vector2(-t.y,t.x)
	var poly:=PackedVector2Array([a-t*.6+n*w*.5,b+t*.6+n*w*.5,b+t*.6-n*w*.5,a-t*.6-n*w*.5])
	_register(g,"pass_%s_%s"%[p[0],p[1]],"Concourse",(a+b)*.5,poly,"Concourse",len*.5+w)
	_floor(g,poly,"gallery_paving")
	if len<2.:return
	for s in [-1.,1.]:
		_wall(g,a+n*s*(w*.5+WALL*.5),b+n*s*(w*.5+WALL*.5),5.,[],n*s,"sun")
	_mass(g,_passage_cap(p),5.,5.45,"ebony")
	var m:=(a+b)*.5
	g.light(Vector3(m.x,4.2,m.y),"ffd6a7",1.8,8.)

## six gates, one shape each. Built across the walking line; the clear width stays open to at least 4 m high.
static func _gate(g,t:Array)->void:
	var id:String=t[0]
	var at:Vector2=t[1]
	var w:float=t[3]
	var yaw:=deg_to_rad(t[2])
	var out:=Vector2(sin(yaw),cos(yaw))
	var side:=Vector2(cos(yaw),-sin(yaw))
	var v:=func(s:float,y:float,f:float=0.)->Vector3:
		var p:=at+side*s+out*f
		return Vector3(p.x,y,p.y)
	var post:=func(s:float,sx:float,sz:float,h:float,mat:String):
		g.box(v.call(s,h*.5),Vector3(sx,h,sz),mat,yaw)
		g.barrier(v.call(s,0.),sx,sz,yaw,false,h)
	var e:=w*.5
	var along:=Vector3(out.x,0,out.y)
	match id:
		"se": # two canted blades meeting under a high beam
			for s in [-1.,1.]:
				post.call(s*(e+.8),1.4,3.2,5.,"basalt")
				g.stick(v.call(s*(e+1.4),0.,1.),v.call(s*(e*.85),10.5),1.1,2.,"s4_pewter",1,along)
			g.box(v.call(0,10.6),Vector3(w*.9,.8,2.2),"ebony",yaw)
			g.box(v.call(0,10.1),Vector3(w*.7,.09,.3),"mint",yaw,0)
		"e": # one broad lintel on split piers with a tall off-centre fin
			for s in [-1.,1.]:
				for k in [0.,1.]:post.call(s*(e+.6+k*1.5),1.,2.6,5.6,"s4_pewter")
			g.box(v.call(0,6.2),Vector3(w+6.2,1.2,3.),"ebony",yaw)
			g.box(v.call(0,5.52),Vector3(w,.08,2.4),"ice",yaw,0)
			g.box(v.call(e+1.35,9.8),Vector3(.7,6.,2.),"basalt",yaw)
		"ne": # stepped arch, three receding frames
			for k in 3:
				var f:float=(k-1)*1.3
				var y:float=4.6+k*1.
				for s in [-1.,1.]:
					g.box(v.call(s*(e+.45+k*.5),y*.5,f),Vector3(.8,y,1.),["basalt","s4_pewter","ebony"][k],yaw)
					g.barrier(v.call(s*(e+.45+k*.5),0.,f),.8,1.,yaw,false,y)
				g.box(v.call(0,y+.35,f),Vector3(w+1.7+k,.7,1.),["basalt","s4_pewter","ebony"][k],yaw)
			g.box(v.call(0,4.55,-1.3),Vector3(w,.08,.25),"azure",yaw,0)
			# the outer sign beam stands clear of the last frame's posts: two hangers from its lintel
			for s in [-1.,1.]:g.box(v.call(s*2.4,5.875,1.74),Vector3(.12,1.49,.12),"brass",yaw)
		"nw": # a narrow defence gate: deep bastions and a low hood
			for s in [-1.,1.]:
				post.call(s*(e+1.3),2.4,6.,4.4,"basalt")
				g.stick(v.call(s*(e+2.4),4.3,-2.3),v.call(s*(e+.6),5.45,-.6),.8,.9,"ebony",1,along)
			g.box(v.call(0,4.9),Vector3(w+4.8,.9,4.),"s4_pewter",yaw)
			g.box(v.call(0,4.42),Vector3(w,.08,3.4),"violet",yaw,0)
		"w": # flight gate: twin masts leaning outward and a thin wing
			for s in [-1.,1.]:
				post.call(s*(e+.7),1.2,1.8,5.,"ebony")
				g.stick(v.call(s*(e+.7),4.8),v.call(s*(e+2.6),13.),.8,1.,"s4_pewter",1,along)
				g.stick(v.call(s*(e+1.2),7.),v.call(s*e*.7,5.45),.3,.5,"brass",1,along)
			g.box(v.call(0,5.3),Vector3(w+2.6,.45,2.6),"s4_pewter",yaw)
			g.box(v.call(0,5.04),Vector3(w,.07,.22),"sun",yaw,0)
		"sw": # habitat gate: a pergola of four ribs
			for k in 4:
				var f:float=(k-1.5)*1.6
				for s in [-1.,1.]:
					g.stick(v.call(s*(e+.9),0.,f),v.call(s*(e+.5),5.2,f),.4,.5,"copper",1,along)
					g.barrier(v.call(s*(e+.72),0.,f),.8,.6,yaw,false,5.)
					g.stick(v.call(s*(e+.5),5.2,f),v.call(s*e*.55,6.,f),.35,.45,"copper",1,along)
			for s in [-1.,1.]:g.box(v.call(s*e*.55,6.),Vector3(.55,.5,5.3),"copper",yaw)
			# brackets from the end ribs to the ends of the two sign beams
			for s in [-1.,1.]:
				for f in [-1.,1.]:g.stick(v.call(s*(e+.52),5.,f*2.4),v.call(s*e,5.,f*(GATE_SIGN.sw[0]-.16)),.16,.16,"copper",1,Vector3.UP)
	g.box(v.call(0,.012),Vector3(w,.016,.5),"brass",yaw,0)
	g.light(v.call(0,3.8,-1.),"ffd6a7",2.,9.)
