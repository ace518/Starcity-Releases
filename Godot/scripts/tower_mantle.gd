extends "res://scripts/spire_shoulders.gd"
## Outer cladding for the main spire above y=80: thicker neck, jaw plates under the
## head, and a spindle crown that carries the antenna slab up into a signal mast.
## Call build_mantle() once, after build_shoulders(). Geometry only: no obstacles,
## sites or routes. Local frame = the shoulders' frame: origin on the ground at the
## gate (0,0,-38), +Z towards the lift, y is world height.
## Fixed limits: front faces keep |x|>4.9 (lift slot); nothing wider than the head
## (|x| 23); roof deck y 320.3 and the iris stay uncovered; above the roof only the
## antenna slab (z 7.8..11.4) is clad.
var sm_built=false

func build_mantle():
	if sm_built or T_H<1.:return
	sm_built=true
	a_flush()
	start("Command mantle",SC_GATE)
	sm_neck()
	sm_throat09()
	sm_jaws()
	sm_crown()
	a_flush()

## Sections are [y inner, y outer, inner reach, outer reach, half thickness], all at offset o.
func sm_plate(u:Vector3,n:Vector3,o:float,rows:Array,skin:String,face:String,rim:="t_lode"):
	var s=[]
	for q in rows:s.append([q[0],q[1],q[2],q[3],q[4],o])
	sc_solid(O,u,n,s,skin,face)
	if rim=="":return
	# bright fold along both faces of the raked outer edge
	for j in s.size()-1:
		var a:Array=s[j]
		var b:Array=s[j+1]
		var c=minf((a[3]-a[2])*.22,1.1)
		var d=minf((b[3]-b[2])*.22,1.1)
		for side in [-1.,1.]:
			t_line(u*(a[3]-c)+n*(o+side*(a[4]+.08))+Y*a[1],u*(b[3]-d)+n*(o+side*(b[4]+.08))+Y*b[1],.45,.34,rim)

## A short dark reveal holding one thin light, on the face of a plate.
func sm_slot(u:Vector3,n:Vector3,offset:float,r0:float,r1:float,y:float,rise:float):
	var a=u*r0+n*offset+Y*y
	var b=u*r1+n*offset+Y*(y+rise)
	var out=n*signf(offset)*.1
	t_line(a,b,.9,.3,"t_vault")
	t_line(a.lerp(b,.12)+out+out,a.lerp(b,.88)+out+out,.3,.22,"t_pin")

## The throat, y 172..262: unequal folded walls, then stepped ledges between them.
func sm_neck():
	for sx in [-1.,1.]:
		var u=X*sx
		var west=sx<0.
		var lift=0. if west else 7.
		# two leaves per side with a shadow gap; roots sit on the shoulder horns
		for leaf in [[-7.6,2.1,15.8,"t_clad" if west else "t_ivory",0.],[4.4,1.7,15.1,"t_seam",-9. if west else 5.]]:
			var o:float=leaf[0]
			var t:float=leaf[1]
			var r:float=leaf[2]
			var h:float=leaf[4]
			sm_plate(u,Z,o,[[174.+lift,174.+lift,9.4,17.6,t],[204.+lift,196.+lift,9.6,r,t],
				[232.+h,224.+h,9.8,r-1.1,t*.92],[244.+h,240.+h,9.8,r+.4,t*.92],[266.+h,252.+h,10.,13.2,t*.6]],"t_seam",leaf[3])
			for side in [-1.,1.]:
				for y in [199.,217.,238.]:
					sm_slot(u,Z,o+side*(t+.1),11.9,r-2.2,y+h*.5+(3. if side>0. else 0.),2.6)
		# recessed web joining the two leaves
		sm_plate(u,Z,-1.6,[[182.,182.,9.4,13.2,4.6],[248.,246.,9.6,13.,4.6]],"t_vault","t_vault","")
		# folding ledges: each steps out and droops, none mirrored
		var ledges=[[212.,17.2,-6.],[229.,16.3,3.],[247.,17.6,-3.]] if west else [[206.,16.6,2.],[223.,17.4,-5.],[240.,15.9,4.]]
		for l in ledges:
			var y:float=l[0]
			var r:float=l[1]
			var o:float=l[2]
			sm_plate(u,Z,o,[[y,y-3.4,10.,r,4.6],[y+1.7,y-2.,10.,r,4.2]],"t_seam","t_lode","")
			sm_plate(u,Z,o+.7,[[y+1.7,y-1.9,10.,r-1.6,3.1],[y+4.6,y-.2,10.,r-3.6,2.4]],"t_clad","t_clad","")
	# rear spine: two tall blades of different heights with rungs between
	for q in [[-7.3,16.8,258.,"t_clad"],[6.1,15.4,246.,"t_ivory"]]:
		var o:float=q[0]
		var r:float=q[1]
		var top:float=q[2]
		sm_plate(-Z,X,o,[[180.,180.,9.,r+.8,1.5],[214.,206.,9.,r,1.5],[top-14.,top-24.,9.,r-1.,1.3],[top+10.,top-4.,9.,13.4,.8]],"t_seam",q[3])
		for y in [196.,221.,233.]:
			sm_slot(-Z,X,o+signf(o)*1.6,11.6,r-2.6,y,3.)
	for y in [209.,227.,243.]:
		# stubs beside the lift slot, not through the spire decks
		for q in [[-4.9,1.5],[4.3,.9]]:
			sm_plate(-Z,X,q[0],[[y,y-1.6,9.,14.2,q[1]],[y+1.5,y-.1,9.,14.2,q[1]]],"t_seam","t_lode","")
	# front fins either side of the lift slot
	for sx in [-1.,1.]:
		var top=254. if sx<0. else 240.
		sm_plate(Z,X,sx*7.6,[[186.,186.,7.,18.,1.4],[216.,206.,7.,16.8,1.4],[top,top-13.,7.,16.2,1.2],[top+15.,top+4.,7.,13.,.8]],"t_seam","t_ivory" if sx<0. else "t_clad")
		sm_slot(Z,X,sx*9.1,9.5,14.6,221.,3.)

## Jaw plates: hung under the head, narrowing all the way down into the neck.
func sm_jaws():
	for sx in [-1.,1.]:
		var u=X*sx
		var west=sx<0.
		for q in [[-11.6,218. if west else 226.,276.,22.7,"t_ivory" if west else "t_clad"],
				[1.2,234. if west else 221.,282. if west else 275.,22.9,"t_clad" if west else "t_ivory"],
				[11.4,230. if west else 238.,268.,21.4,"t_seam"]]:
			var o:float=q[0]
			var low:float=q[1]
			var top:float=q[2]
			var r:float=q[3]
			sm_plate(u,Z,o,[[low,low,9.8,13.6,1.],[low+17.,low+10.,9.8,17.4,1.7],
				[top-13.,top-25.,10.,r-1.4,2.],[top,top-8.,10.,r,1.8]],"t_seam",q[4])
			for side in [-1.,1.]:
				sm_slot(u,Z,o+side*2.05,12.8,r-4.8,top-21.,5.5)
				sm_slot(u,Z,o+side*2.05,13.2,r-6.8,top-28.,4.5)
		# a dark throat liner behind the three plates
		sm_plate(u,Z,-.4,[[246.,244.,9.6,13.8,10.4],[276.,270.,9.6,17.2,10.4]],"t_vault","t_vault","")
	# Offset the middle rib onto the east web. Its original centreline crossed
	# both service decks at z=-47 and blocked the laboratory window.
	for q in [[-10.6,231.,"t_clad"],[5.28,222.,"t_seam"],[10.2,238.,"t_ivory"]]:
		var o:float=q[0]
		var low:float=q[1]
		sm_plate(-Z,X,o,[[low,low,9.,13.8,1.2],[low+18.,low+9.,9.,16.6,1.9],[275.,262.,9.,19.6,1.9]],"t_seam",q[2])
		sm_slot(-Z,X,o+(2.15 if o>0. else -2.15),11.,15.6,256.,4.)
	for sx in [-1.,1.]:
		var low=228. if sx<0. else 236.
		sm_plate(Z,X,sx*10.6,[[low,low,8.,14.2,1.5],[low+19.,low+10.,8.,17.,2.],[276.,263.,8.,20.6,2.]],"t_seam","t_clad" if sx<0. else "t_ivory")
		sm_slot(Z,X,sx*12.8,10.,16.4,255.,4.5)

## Spindle around the antenna slab. Nothing starts below y 323.6, clear of the deck walk.
# Replaces: sm_crown() in scripts/tower_mantle.gd
func sm_crown() -> void:
	const Z0: float = 9.63 # antenna slab centre plane
	# Two tapering plates lean together around a dark folded channel.
	# The high east plate sits 0.3 towards the lift, the low west plate 0.3 towards the gate.
	# The west tip passes into the east plate near y 361 and closes the channel.
	# Both feet start thin inside the sm_saddle() main mass and flare out of it.
	# Channel floors are t_vault, the west broad faces t_seam, and pale ribs frame both lips.
	# Not yet run or rendered.
	# Rows: [y inner, y outer, inner reach, outer reach, half thickness]
	# dominant east plate: inner edge is the channel wall, high corner at x 9.8, y 375.6
	var east_plate: Array = [
		[323.8, 323.8, .2, 13.2, 4.],
		[328., 328., .4, 13.6, 5.8],
		[338., 341., 1.1, 12.6, 5.2],
		[356., 360., 3., 11.2, 4.1],
		[374., 375.6, 6., 9.8, 1.6]]
	sm_plate(X, Z, Z0 + .3, east_plate, "t_seam", "t_clad", "t_ivory")
	# lower west plate, measured towards -X: outer edge keeps the old 2:1 shear,
	# inner edge is the channel wall; the negative reach is the tip crossing east
	# split at y 325 (that row lies on the old surface) so the foot keeps its old material
	var west_foot: Array = [
		[323.8, 323.8, 3.6, 13.6, 4.],
		[325., 325., 3.542857, 13.828571, 4.514286]]
	sm_plate(-X, Z, Z0 - .3, west_foot, "t_seam", "t_clad", "")
	var west_plate: Array = [
		[325., 325., 3.542857, 13.828571, 4.514286],
		[328., 328., 3.4, 14.4, 5.8],
		[336., 334., 3., 14., 5.6],
		[350., 346., 1.4, 8., 4.8],
		[363., 357.5, -4.2, 2.2, 2.2]]
	# matte local skin for the sloping outer edge, bevels and tip: no grazing-sun glare
	# darker than t_seam because lower metal gives more diffuse light
	if not mats.has("t_crown_matte"):
		plain("t_crown_matte", "404543", .88, .08)
	sm_plate(-X, Z, Z0 - .3, west_plate, "t_crown_matte", "t_seam", "")
	# foot lock: crosses the channel mouth and laps both plates on the saddle
	var foot_lock: Array = [
		[323.9, 323.9, -4.6, 2.6, 4.2],
		[326., 326., -4.6, 2.6, 5.15],
		[330.5, 328.5, -4.4, 2.4, 4.9]]
	sm_plate(X, Z, Z0, foot_lock, "t_seam", "t_clad", "")
	# lower channel floor: stays just proud of the saddle mass so the channel is dark
	var floor_low: Array = [
		[326., 326., -5., 3., 4.95],
		[330., 330., -5., 3., 4.7],
		[343.5, 343.5, -5., 3.6, 3.15]]
	sm_plate(X, Z, Z0, floor_low, "t_vault", "t_vault", "")
	# upper channel floor: two leaves whose bevelled edges meet in a V-shaped fold
	var fold_west: Array = [
		[343., 343., -5.3, -.3, 3.1],
		[351., 351., -4.3, .7, 2.5],
		[356.8, 360.6, -1.2, 2.9, 1.6]]
	sm_plate(X, Z, Z0, fold_west, "t_vault", "t_vault", "")
	var fold_east: Array = [
		[343., 343., -4.7, .3, 3.1],
		[351., 351., -5.7, -.7, 2.5],
		[361., 360.6, -7.9, -2.9, 1.6]]
	sm_plate(-X, Z, Z0, fold_east, "t_vault", "t_vault", "")
	# pale ribs on the channel lips, lift side (+Z) and gate side (-Z)
	# each point is [x, y, z from Z0] on the inner arris of its plate (reach s[2], o +- t)
	# y 326 is the seat in foot_lock; every plate row above it is a bend
	# the west ribs run on past the tip row to y 364.4, ending inside the east plate
	var lips: Array = [
		[[.304762, 326., 5.242857], [.4, 328., 6.1], [1.1, 338., 5.5], [3., 356., 4.4], [6., 374., 1.9]], # east, +Z
		[[.304762, 326., -4.642857], [.4, 328., -5.5], [1.1, 338., -4.9], [3., 356., -3.8], [6., 374., -1.3]], # east, -Z
		[[-3.495238, 326., 4.642857], [-3.4, 328., 5.5], [-3., 336., 5.3], [-1.4, 350., 4.5], [4.803077, 364.4, 1.62]], # west, +Z
		[[-3.495238, 326., -5.242857], [-3.4, 328., -6.1], [-3., 336., -5.9], [-1.4, 350., -5.1], [4.803077, 364.4, -2.22]]] # west, -Z
	for lip: Array in lips:
		for j: int in lip.size() - 1:
			var p: Array = lip[j]
			var q: Array = lip[j + 1]
			var a: Vector3 = Vector3(p[0], p[1], Z0 + p[2])
			var b: Vector3 = Vector3(q[0], q[1], Z0 + q[2])
			var lap: Vector3 = (b - a).normalized() * .2
			# overlap at bends only; the seat and the top end stay exact
			if j > 0:
				a -= lap
			if j < lip.size() - 2:
				b += lap
			t_line(a, b, .65, .4, "t_ivory")
	# collars and the needle mast
	var c=Z*Z0
	t_line(c+Y*340.,c+Y*368.,1.7,1.7,"t_lode")
	t_line(c+Y*367.,c+Y*377.,.8,.8,"t_seam")
	t_line(c+Y*376.,c+Y*386.,.3,.3,"t_lode")
	for q in [[353.,3.4],[362.,2.6],[371.,1.8]]:
		var y:float=q[0]
		var w:float=q[1]
		t_line(c+Vector3(-w,y,0.),c+Vector3(w,y+.6,0.),.45,.9,"t_clad")
		t_line(c+Vector3(0.,y-.9,-w),c+Vector3(0.,y-.3,w),.9,.45,"t_seam")
		t_line(c+Vector3(-.5,y+1.4,0.),c+Vector3(.5,y+1.4,0.),.35,1.25,"t_pin")
	sm_saddle()
	sm_arch09()

func sm_saddle() -> void:
	# Grounded root mass: small foot, hard flare, long shoulders sinking into the blade.
	# Call once, as the last line of sm_crown(). Six plates in total.
	# Below y 322.65: |x| <= 6.4, |z - Z0| <= 1.68. Above: |x| <= 17.9, |z - Z0| <= 5.75.
	const Z0: float = 9.63 # antenna slab centre plane
	for sx: float in [-1., 1.]:
		var u: Vector3 = X * sx
		var east: bool = sx > 0.
		# main mass: inner heights and thicknesses match on both sides, so the halves close at x 0
		# west side: low, broad shoulder
		var mass: Array = [
			[320.9, 320.9, 0., 6.4, 1.68],
			[322.66, 322.66, 0., 6.4, 1.68],
			[324.2, 323.9, 0., 16.3, 4.9],
			[329., 328., 0., 13.4, 4.5],
			[342., 337., 0., 8., 2.7]]
		# inner buttress: rises out of the foot, stands proud, dies inside the blade
		var buttress: Array = [
			[322.72, 322.72, 1.4, 5.2, 1.6],
			[324.6, 324.4, 3.6, 7.4, 5.55],
			[330., 329., 3.2, 6.4, 4.95],
			[341., 339., 1.8, 4.2, 2.5]]
		# outer fold: the gap to the buttress reads as a deep inset bay
		var wing: Array = [
			[323.5, 323.5, 7.4, 9.6, 2.6],
			[325., 324.8, 8.8, 12.6, 5.2],
			[330., 329., 7.6, 10.8, 4.7],
			[337., 335.5, 5.4, 7.4, 2.6]]
		if east:
			# east side: wider and climbing, following the raked cut of the crown
			mass = [
				[320.9, 320.9, 0., 6.4, 1.68],
				[322.66, 322.66, 0., 6.4, 1.68],
				[324.2, 324.9, 0., 17.9, 4.9],
				[329., 333., 0., 15.6, 4.5],
				[342., 347., 0., 9.2, 2.7]]
			buttress = [
				[322.72, 322.72, .9, 5.6, 1.6],
				[324.5, 324.8, 3., 8.8, 5.75],
				[331., 333., 2.8, 7.6, 5.05],
				[346., 348., 1.8, 5., 2.5]]
			wing = [
				[323.7, 323.7, 8.4, 11., 2.6],
				[325.2, 325.8, 10.6, 14.6, 5.35],
				[332., 335., 9.2, 12.6, 4.75],
				[341., 344., 6.4, 8.6, 2.5]]
		sm_plate(u, Z, Z0, mass, "t_seam", "t_ivory" if east else "t_clad", "")
		sm_plate(u, Z, Z0, buttress, "t_clad" if east else "t_seam", "t_clad", "")
		sm_plate(u, Z, Z0, wing, "t_seam" if east else "t_clad", "t_clad", "")

func sm_arch09() -> void:
	# Two raked knees: rooted in the +Z outer ribs, rising outside the parapet, then
	# leaning in over the roof walk to die inside the crown. Six solids in total.
	# Call once, directly after sm_saddle(). Not yet run or rendered.
	# Below y 322.9 everything stays at |x| 19.55..21.05, z 9.95..11.55.
	# Nothing reaches inside |x| 19.45 below y 322.9; widest point is |x| 21.6.
	# Upper ends are sized to sink into the sm_saddle() main mass.
	# The existing rib-tip mast (|x| 19.73, z 11.70) passes up through the knee.
	const RIB_Z: float = 10.75 # centre of the solid rib zone
	for sx: float in [-1., 1.]:
		var u: Vector3 = X * sx
		var east: bool = sx > 0.
		# west side: lower knee, meeting the low broad shoulder
		var knee: Array = [
			[320.5, 320.5, 19.55, 21.05, .8],
			[322.9, 322.9, 19.55, 21.05, .8],
			[324.5, 324.9, 17., 21.3, 1.6],
			[326.6, 328., 13.2, 16.8, 2.1],
			[327.5, 330., 9., 12., 1.5]]
		# lit keel: narrow diagonal web hanging below the knee's inner edge
		var keel: Array = [
			[322.95, 323.15, 19.2, 19.9, .5],
			[323.6, 324.6, 16.8, 18., .9],
			[325.8, 327., 13., 14.6, .9]]
		# cheek: raised spine, proud of both faces, buried at each end
		var cheek: Array = [
			[322.95, 323., 19.9, 20.7, .6],
			[324.75, 324.85, 18.2, 20.3, 1.9],
			[327., 327.7, 14.2, 15.9, 2.35],
			[328.3, 329.3, 10.2, 11.5, 1.2]]
		if east:
			# east side: taller knee, following the raked cut of the crown
			knee = [
				[320.5, 320.5, 19.55, 21.05, .8],
				[322.9, 322.9, 19.55, 21.05, .8],
				[324.6, 325.4, 17.4, 21.6, 1.6],
				[328., 330.2, 13.8, 18.4, 2.1],
				[331., 334., 10., 14.5, 1.5]]
			keel = [
				[322.95, 323.15, 19.2, 19.9, .5],
				[323.7, 324.6, 17., 18.2, .9],
				[327., 328.8, 13.4, 15., .9]]
			cheek = [
				[322.95, 323., 19.9, 20.7, .6],
				[325., 325.3, 18.6, 20.6, 1.95],
				[328.9, 329.9, 15., 17.2, 2.4],
				[331.6, 333., 11.4, 13.4, 1.3]]
		sm_plate(u, Z, RIB_Z, knee, "t_seam", "t_ivory" if east else "t_clad", "")
		sm_plate(u, Z, RIB_Z, keel, "t_lode", "t_seam", "")
		sm_plate(u, Z, RIB_Z, cheek, "t_clad" if east else "t_seam", "t_clad", "")

# Unrendered and untested: check shoulder_oblique, water_south and northeast_high, plus lift and deck clearance, after integration.
func sm_throat09() -> void:
	for sx: float in [-1.0, 1.0]:
		var u: Vector3 = X * sx
		var face: String = "t_clad" if sx < 0.0 else "t_ivory"
		# Broad bearing pier, z -8.0..5.0, rooted through the side leaves and throat liner.
		var core: Array = [
			[182.0, 182.0, 12.0, 15.4, 5.9],
			[207.0, 200.0, 12.0, 16.8, 6.5],
			[243.0, 234.0, 12.0, 17.2, 6.4],
			[262.0, 262.0, 12.0, 20.2, 5.8]]
		sm_plate(u, Z, -1.5, core, "t_seam", face, "")
		# Proud faceted buttress, flaring into the jaw underside.
		var buttress: Array = [
			[185.0, 184.0, 13.5, 16.4, 2.4],
			[213.0, 205.0, 14.0, 18.7, 3.9],
			[240.0, 231.0, 14.0, 18.2, 3.5],
			[261.8, 258.0, 14.2, 21.8, 4.3]]
		sm_plate(u, Z, -1.8, buttress, "t_seam", face, "")
