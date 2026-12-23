extends "res://scripts/quay_plates.gd"
## Command precinct webs: paired, flared haunches that stand on the pier-root
## armour decks and bear on the solid strip of a core tower, clear of its glazing.
## Static geometry only: no colliders, zones, sites or per-frame work.
## Measured on the current armour. Verify again if the lot positions change.

# base x, base z, yaw, foot y, plinth y, height, projection, rib width, gap,
# then the head's distance from the shaft plane at the four rib edges, and tower ID.
const CW_ROWS=[
	[127.670,32.000,2.61799,20.03,17.79,17,11.5,1.21,1.03,0.00,-0.01,-1.12,-2.43,"shell_010"], # x- avenue 0+
	[106.088,30.602,2.61799,17.64,17.79,16,11.5,1.16,0.98,-2.57,-1.20,-0.04,-0.00,"shell_001"], # x- avenue 0+
	[111.382,113.487,1.04720,9.68,9.73,36,8.5,1.25,1.06,-0.14,0.88,1.67,1.67,"shell_009"], # z- avenue 1-
	[29.498,127.888,1.57080,17.60,15.36,14,11.5,1.13,0.96,-0.00,-0.05,-1.15,-2.44,"shell_023"], # x- avenue 1+
	[17.669,116.052,0.00000,15.21,15.36,36,4.5,0.98,0.83,0.70,0.59,-0.64,-1.48,"shell_008"], # z- avenue 1+
	[-48.090,123.617,-1.57080,21.24,19.00,18,4.5,1.17,1.00,-2.50,-1.17,-0.03,-0.00,"shell_022"], # x+ avenue 2-
	[-176.802,39.411,-2.61799,9.58,9.73,20,7.0,1.20,1.02,-2.46,-1.14,-0.02,-0.00,"shell_041"], # x+ avenue 3-
	[-138.070,24.993,-2.61799,18.82,16.57,20,10.0,1.25,1.06,-2.38,-1.09,0.00,0.09,"shell_019"], # x+ avenue 3-
	[-108.478,-32.621,-0.52360,15.21,15.36,36,11.5,1.25,1.06,-2.65,-1.17,0.00,0.00,"shell_006"], # x- avenue 3+
	[-158.024,-33.198,-0.52360,17.60,16.45,36,11.5,1.25,1.06,-2.45,-1.05,-0.00,-0.00,"shell_018"], # x- avenue 3+
	[-25.603,-127.260,-1.57080,20.03,17.79,36,11.5,1.20,1.02,0.00,-0.01,-1.03,-2.22,"shell_014"], # x- avenue 4+
	[22.538,-108.831,-3.14159,16.42,16.57,29,7.0,1.24,1.05,-1.85,-0.85,-0.00,-0.00,"shell_004"], # z- avenue 5-
	[96.049,-87.528,2.09440,15.21,15.36,36,11.5,1.25,1.06,0.09,-0.00,-1.01,-2.30,"shell_003"], # z- avenue 5+
	[66.919,-76.506,-2.61799,15.28,15.36,11,4.5,1.25,1.06,1.72,1.61,0.40,-0.79,"shell_003"], # x- avenue 5+
]
# outline in (share of projection, share of height); px 0 is the bearing face
const CW_PROFILE=[[1.,0.],[1.,.17],[.76,.22],[.54,.50],[.62,.55],[.36,.72],[.22,1.],[0.,1.],[0.,.70],[.16,.58],[.30,.36],[.37,0.]]
const CW_WEB=[[.84,0.],[.84,.14],[.44,.50],[.14,.90],[0.,.90],[0.,.74],[.18,.57],[.34,.36],[.43,0.]]
const CW_FLARE=.55

var cw_row:Array
var cw_us:Array
var cw_ns:Array

func build_central_webs():
	start("Command precinct webs")
	for pattern in CW_ROWS:
		var row=pattern.duplicate()
		var shoulder:float=BK_LOBBY+BK_PITCH*shell_entries[row[13]].sections[0][1]
		row[5]=minf(row[5],shoulder-1.-row[3])
		if row[5]>=10.:cw_haunch(row)
	a_flush()

## Local point: u across the face, px of the projection, f of the height.
func cw_at(u:float,px:float,f:float,proud:=0.)->Vector3:
	var bear:float=cw_ns[0]
	for i in 3:
		if u>=cw_us[i]:bear=lerpf(cw_ns[i],cw_ns[i+1],clampf((u-cw_us[i])/(cw_us[i+1]-cw_us[i]),0.,1.))
	var n:float=px*cw_row[6]+bear*maxf(0.,1.-px)+proud
	if px<.000001:n-=.1
	return Vector3(u,cw_row[3]+f*cw_row[5],n)

## A folded plate between two (possibly splayed) side planes.
func cw_prism(profile:Array,ua:float,ub:float,flare_a:float,flare_b:float,skin:String,edge:String):
	var poly=PackedVector2Array()
	for p in profile:poly.append(Vector2(p[0],p[1]))
	var a=[]
	var b=[]
	for p in profile:
		a.append(cw_at(ua+flare_a*(1.-p[1]),p[0],p[1]))
		b.append(cw_at(ub+flare_b*(1.-p[1]),p[0],p[1]))
	var ids=Geometry2D.triangulate_polygon(poly)
	assert(ids.size()>=3)
	for j in range(0,ids.size(),3):
		for side in [a,b]:
			var tri=[side[ids[j]],side[ids[j+1]],side[ids[j+2]]]
			var n:Vector3=(tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
			if n.x*signf(ub-ua)*(-1. if side==a else 1.)<0.:n=-n
			a_face(tri,n,edge)
	var turn=-1. if Geometry2D.is_polygon_clockwise(poly) else 1.
	for j in profile.size():
		var k=(j+1)%profile.size()
		var d:Vector2=poly[k]-poly[j]
		# outward direction in the (n, y) plane
		var want=Vector3(0.,-d.x*cw_row[5],d.y*cw_row[6])*turn
		for tri in [[a[j],a[k],b[k]],[a[j],b[k],b[j]]]:
			var n:Vector3=(tri[1]-tri[0]).cross(tri[2]-tri[0])
			if n.length_squared()<.000001:continue
			n=n.normalized()
			if n.dot(want)<0.:n=-n
			a_face(tri,n,skin)

## Outer front share of projection at height share f.
func cw_front(f:float)->float:
	for i in 6:
		var p=CW_PROFILE[i]
		var q=CW_PROFILE[i+1]
		if f>=p[1] and f<=q[1] and q[1]>p[1]:return lerpf(p[0],q[0],(f-p[1])/(q[1]-p[1]))
	return CW_PROFILE[6][0]

func cw_haunch(row:Array):
	cw_row=row
	var rib:float=row[7]
	var gap:float=row[8]
	var inner:float=gap*.5
	var outer:float=gap*.5+rib
	cw_us=[-outer,-inner,inner,outer]
	cw_ns=[row[9],row[10],row[11],row[12]]
	var proj:float=row[6]
	push(Vector3(row[0],0.,row[1]),row[2])
	for s in [-1.,1.]:
		cw_prism(CW_PROFILE,s*inner,s*outer,0.,s*CW_FLARE,"t_clad","t_seam")
		# lapped armour: proud strips down the loaded diagonal, with a lit seam
		for j in [1,2,4,5]:
			var p=CW_PROFILE[j]
			var q=CW_PROFILE[j+1]
			var um:float=s*(inner+rib*.55)
			var from:=cw_at(um+s*CW_FLARE*.5*(1.-p[1]),p[0],p[1],.06).lerp(cw_at(um+s*CW_FLARE*.5*(1.-q[1]),q[0],q[1],.06),.04)
			var to:=cw_at(um+s*CW_FLARE*.5*(1.-q[1]),q[0],q[1],.06).lerp(from,.04)
			stick(from,to,.16,rib*.62,"t_lode" if j==4 else "t_seam",1,X)
			stick(from+Z*.1,to+Z*.1,.05,.14,"t_vein",0,X)
		# stepped plinth down to the lower armour level
		var drop:float=row[3]-row[4]+.2
		var um:float=s*(inner+rib*.5+CW_FLARE*.5)
		var deep:float=proj*.56
		box(Vector3(um,row[3]-drop*.5+.04,proj*.70),Vector3(rib+CW_FLARE*.6,drop,deep),"t_seam")
		box(Vector3(um,row[3]+.22,proj*.71),Vector3(rib+CW_FLARE*.9,.44,deep*.9),"t_clad")
		box(Vector3(um,row[3]+.60,proj*.76),Vector3(rib+CW_FLARE*.6,.34,deep*.62),"t_lode")
	# the recessed web leaves a dark vertical void between the two load paths
	cw_prism(CW_WEB,-inner+.02,inner-.02,0.,0.,"t_vault","t_vault")
	# layered yokes tie the pair at the step, the shoulder and the head
	for y in [[.215,1.],[.535,1.25],[.90,.8]]:
		var f:float=y[0]
		var px:=cw_front(f)
		var thick:float=y[1]
		var c:=cw_at(0.,px,f)
		box(c-Z*(.55),Vector3(2.*inner+rib*.9,thick,.7),"t_seam")
		box(c-Z*(.17),Vector3(2.*inner+rib*.45,thick*.55,.26),"t_clad")
		box(c-Z*(.02),Vector3(gap*.8,thick*.16,.08),"t_lode",0.,0)
	pop()
