extends "res://scripts/central_armour.gd"
## One continuous, stepped hull band around the outer coast and both water
## openings. It is a single profile swept along the layer 0 deck edge, buried in
## the hull at both ends, with panel seams and dock slots cut into the same mesh.
## Visual only: no barriers, no obstacles, nothing on or above the deck.

# Profile: x = metres outward from the deck edge (negative is inside the hull),
# y = height. The hull face steps back to -4.3 m at the waterline.
const HS_PROFILE=[Vector2(-.30,-.28),Vector2(.60,-.48),Vector2(1.30,-1.10),
	Vector2(1.30,-1.55),Vector2(.45,-1.95),Vector2(.45,-2.75),Vector2(1.85,-3.05),
	Vector2(2.50,-3.90),Vector2(2.50,-5.65),Vector2(1.75,-6.20),Vector2(1.75,-6.55),
	Vector2(2.62,-7.50),Vector2(2.00,-8.50),Vector2(.60,-9.20),Vector2(-4.60,-7.90)]
const HS_SKINS=["t_clad","t_clad","t_vein","t_seam","t_vault","t_vault","t_clad",
	"t_seam","t_vein","t_vault","t_vein","t_vein","t_vault","t_vault"]
const HS_PANEL_M=55.
const HS_PROUD=0
const HS_FLUSH=1
const HS_SEAM=2
const HS_SLOT=3
var hs_sectors:Array=[]
var hs_slot_count=0

func hs_area(ring:PackedVector2Array)->float:
	var total=0.
	for k in ring.size():
		total+=ring[k].cross(ring[(k+1)%ring.size()])
	return total*.5

func hs_depth(j:int,kind:int)->float:
	var o:float=HS_PROFILE[j].x
	if kind==HS_FLUSH and j>=6 and j<=9:return o-.28
	if kind==HS_SEAM and j>=5 and j<=11:return minf(o,1.45)
	if kind==HS_SLOT and j>=5 and j<=11:return minf(o,.55)
	return o

# A station is one cross-section of the band: a point per profile entry.
func hs_cut(at:Vector2,n:Vector2,kind:int)->Dictionary:
	var pts=PackedVector3Array()
	for j in HS_PROFILE.size():
		var p=at+n*hs_depth(j,kind)
		pts.append(Vector3(p.x,HS_PROFILE[j].y,p.y))
	return {"p":pts,"kind":kind}

# Convex corners are chamfered outside the deck line, so no mitre ever reaches
# farther than the profile itself. Concave and buried points are mitred.
func hs_corner(c:Vector2,n0:Vector2,n1:Vector2,convex:bool,leaving:bool)->Dictionary:
	var pts=PackedVector3Array()
	var mitre=(n0+n1)/maxf(1.+n0.dot(n1),.25)
	for j in HS_PROFILE.size():
		var o:float=HS_PROFILE[j].x
		var p=c+(n1 if leaving else n0)*o if convex and o>0. else c+mitre*o
		pts.append(Vector3(p.x,HS_PROFILE[j].y,p.y))
	return {"p":pts,"kind":HS_PROUD}

func hs_quadrant(p:Vector3)->int:
	return int(fposmod(atan2(p.x,p.z),TAU)*3./PI)%6

# side is -1 or 1: which hand of the ring direction is open water.
func hs_bridge(u:Dictionary,v:Dictionary,side:float):
	var a:PackedVector3Array=u.p
	var b:PackedVector3Array=v.p
	var dark=u.kind>=HS_SEAM or v.kind>=HS_SEAM
	var bucket:Array=hs_sectors[hs_quadrant((a[0]+b[0])*.5)]
	for j in HS_SKINS.size():
		var skin:String=HS_SKINS[j]
		if dark and j>=4 and j<=10:skin="t_vault"
		for tri in [[a[j],b[j],b[j+1]],[a[j],b[j+1],a[j+1]]]:
			var cross:Vector3=(tri[1]-tri[0]).cross(tri[2]-tri[0])
			if cross.length_squared()<.000001:continue
			# Orientation follows the sweep topology, so slot jambs stay right.
			bucket.append([tri,cross.normalized()*side,skin,true])

func hs_lamp(at:Vector2,t:Vector2,n:Vector2):
	var face_at=at+n*(hs_depth(7,HS_SLOT)+.04)
	var p=Vector3(face_at.x,-3.45,face_at.y)
	var w=Vector3(t.x,0.,t.y)*.42
	var h=Y*.09
	hs_sectors[hs_quadrant(p)].append([[p-w-h,p+w-h,p+w+h,p-w+h],Vector3(n.x,0.,n.y),"t_forge",false])

func hs_ring(ring:PackedVector2Array,hole:bool):
	var count=ring.size()
	var turn=signf(hs_area(ring))
	var out=-turn if hole else turn
	# With n = (t.y,-t.x)*out the triangle cross points to water when out > 0.
	var side=out
	var tangents=PackedVector2Array()
	var normals=PackedVector2Array()
	for i in count:
		var t=(ring[(i+1)%count]-ring[i]).normalized()
		tangents.append(t)
		normals.append(Vector2(t.y,-t.x)*out)
	var cuts=[]
	var panel=0
	var shared:Array[bool]=[]
	for i in count:shared.append(not hole and shared_edge(ring[i],ring[(i+1)%count]))
	for i in count:
		var before=(i+count-1)%count
		var after=(i+1)%count
		var a=ring[i]
		var b=ring[after]
		var t=tangents[i]
		var n=normals[i]
		var convex=tangents[before].dot(n)>0.
		cuts.append(hs_corner(a,normals[before],n,convex,false))
		cuts[-1]["e"]=before
		cuts.append(hs_corner(a,normals[before],n,convex,true))
		cuts[-1]["e"]=i
		var first=cuts.size()
		var length=a.distance_to(b)
		var lead=4.6*tan(minf(absf(tangents[before].angle_to(t)),2.2)*.5)+.7
		var tail=4.6*tan(minf(absf(t.angle_to(tangents[after])),2.2)*.5)+.7
		var room=length-lead-tail
		if room<7.:continue
		var parts=maxi(1,roundi(room/HS_PANEL_M))
		var span=room/parts
		for k in parts:
			var from=lead+k*span
			var kind=HS_FLUSH if panel%3==1 else HS_PROUD
			cuts.append(hs_cut(a+t*(from+.6),n,kind))
			if span>=18. and panel%2==0:
				var mid=from+span*.5
				var half=minf(span*.17,5.5)
				cuts.append(hs_cut(a+t*(mid-half-.45),n,kind))
				cuts.append(hs_cut(a+t*(mid-half),n,HS_SLOT))
				cuts.append(hs_cut(a+t*(mid+half),n,HS_SLOT))
				cuts.append(hs_cut(a+t*(mid+half+.45),n,kind))
				if not shared[i]:
					for s in [-.55,.55]:hs_lamp(a+t*(mid+half*s),t,n)
				hs_slot_count+=1
			cuts.append(hs_cut(a+t*(from+span-.6),n,kind))
			if k<parts-1:
				cuts.append(hs_cut(a+t*(from+span-.25),n,HS_SEAM))
				cuts.append(hs_cut(a+t*(from+span+.25),n,HS_SEAM))
			panel+=1
		for c in range(first,cuts.size()):cuts[c]["e"]=i
	var total=cuts.size()
	var drawn:Array[bool]=[]
	for i in total:
		drawn.append(not (shared[cuts[i].e] or shared[cuts[(i+1)%total].e]))
	for i in total:
		var next=(i+1)%total
		if not drawn[i]:continue
		hs_bridge(cuts[i],cuts[next],side)
		# Cap the open end of the band where the terrace takes over.
		if not drawn[(i+total-1)%total]:hs_cap(cuts[i],tangents[cuts[i].e],-1.)
		if not drawn[next]:hs_cap(cuts[next],tangents[cuts[next].e],1.)

func hs_cap(cut:Dictionary,t:Vector2,dir:float):
	var pts:PackedVector3Array=cut.p
	var tris=Geometry2D.triangulate_polygon(PackedVector2Array(HS_PROFILE))
	var n=Vector3(t.x,0.,t.y)*dir
	var bucket:Array=hs_sectors[hs_quadrant(pts[0])]
	for k in range(0,tris.size(),3):
		bucket.append([[pts[tris[k]],pts[tris[k+1]],pts[tris[k+2]]],n,"t_clad",true])

func build_hull_strakes():
	if not mats.has("t_clad"):t_materials()
	a_flush()
	hs_slot_count=0
	hs_sectors=[]
	for i in 6:hs_sectors.append([])
	# top_rings is filled by waterfront(): outer coast first, then the openings.
	for r in top_rings.size():
		var ring:PackedVector2Array=top_rings[r]
		# The small Fathom shaft ring stays as it is.
		if absf(hs_area(ring))<1000.:continue
		hs_ring(ring,r>0)
	for i in 6:
		if hs_sectors[i].is_empty():continue
		start("Hull strakes sector "+str(i))
		for f in hs_sectors[i]:a_face(f[0],f[1],f[2],f[3])
		a_flush()
	hs_sectors=[]
