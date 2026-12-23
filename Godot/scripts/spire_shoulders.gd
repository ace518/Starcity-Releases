extends "res://scripts/command_decks.gd"
## Folded buttresses that join the command tower shaft to the city around the gate.
## Call build_shoulders() once, after harbour(). Geometry only: no obstacles, sites or routes.
## Local frame: origin on the ground at the gate (0,0,-38), +Z towards the lift.
const SC_GATE=Vector3(0.,0.,-38.)
const SC_Y0=32.3     # roots, buried in the podium (top y=39)
var sc_built=false

func build_shoulders():
	if sc_built or T_H<1.:return
	sc_built=true
	a_flush()
	start("Command spire shoulders",SC_GATE)
	for sx in [-1.,1.]:
		sc_wing(sx)
		sc_shoulder(sx)
		sc_blade(sx,1.)
		sc_blade(sx,-1.)
	a_flush()

## One chamfered solid through the sections. u is "outward", n is thickness.
## Section: [y at r0, y at r1, r0, r1, half thickness, offset along n]
func sc_solid(at:Vector3,u:Vector3,n:Vector3,sections:Array,skin:String,face:String):
	var rings=[]
	for s in sections:
		var w:float=s[3]-s[2]
		var c=minf(w*.22,1.1)
		var t:float=s[4]
		var ring=[]
		for q in [[0.,-1.],[w-c,-1.],[w,-.45],[w,.45],[w-c,1.],[0.,1.]]:
			var k=q[0]/maxf(w,.001)
			ring.append(at+u*(s[2]+q[0])+n*(s[5]+q[1]*t)+Y*lerpf(s[0],s[1],k))
		rings.append(ring)
	for j in rings.size()-1:
		var mid=Vector3.ZERO
		for i in 6:mid+=rings[j][i]+rings[j+1][i]
		mid/=12.
		for i in 6:
			var k=(i+1)%6
			var quad=[rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]]
			var normal=(quad[2]-quad[0]).cross(quad[3]-quad[1]).normalized()
			if normal.dot((quad[0]+quad[1]+quad[2]+quad[3])*.25-mid)<0.:normal=-normal
			a_face(quad,normal,face if i in [0,4] else skin)
	for end in [0,rings.size()-1]:
		var r=rings[end]
		var normal=(r[1]-r[0]).cross(r[5]-r[0]).normalized()
		if normal.y*(1. if end else -1.)<0.:normal=-normal
		a_face(r,normal,skin)

## A blade with a deep channel down both faces: two spars around a recessed dark web.
func sc_slotted(at:Vector3,u:Vector3,n:Vector3,sections:Array,face:String,rim:="t_lode",lit=true):
	var inner=[]
	var web=[]
	var outer=[]
	for s in sections:
		var w:float=s[3]-s[2]
		inner.append([s[0],lerpf(s[0],s[1],.34),s[2],s[2]+w*.34,s[4]*.86,s[5]])
		web.append([lerpf(s[0],s[1],.30),lerpf(s[0],s[1],.64),s[2]+w*.30,s[2]+w*.64,s[4]*.34,s[5]])
		outer.append([lerpf(s[0],s[1],.60),s[1],s[2]+w*.60,s[3],s[4],s[5]])
	sc_solid(at,u,n,inner,"t_seam",face)
	sc_solid(at,u,n,web,"t_vault","t_vault")
	sc_solid(at,u,n,outer,"t_seam",face)
	for j in sections.size()-1:
		var a:Array=outer[j]
		var b:Array=outer[j+1]
		for side in [-1.,1.]:
			# bright fold where each face meets the raked edge
			var c=minf((a[3]-a[2])*.22,1.1)
			var d=minf((b[3]-b[2])*.22,1.1)
			t_line(at+u*(a[3]-c)+n*(a[5]+side*(a[4]+.08))+Y*a[1],at+u*(b[3]-d)+n*(b[5]+side*(b[4]+.08))+Y*b[1],.42,.34,rim)
	# interrupted ties and small apertures inside the channel
	var low:float=web[0][0]
	var high:float=web[web.size()-1][0]
	var y=low+11.
	var i=0
	while y<high-5.:
		var j=0
		while j<web.size()-2 and web[j+1][0]<y:j+=1
		var f=clampf((y-web[j][0])/maxf(web[j+1][0]-web[j][0],.001),0.,1.)
		var r0=lerpf(web[j][2],web[j+1][2],f)
		var r1=lerpf(web[j][3],web[j+1][3],f)
		var t=lerpf(web[j][4],web[j+1][4],f)
		var off=lerpf(web[j][5],web[j+1][5],f)
		for side in [-1.,1.]:
			var z=n*(off+side*(t+.2))+Y*y
			if i%3==2:t_line(at+u*r0+z,at+u*r1+z,1.3,.55,"t_clad")
			elif lit and i%3==0:t_line(at+u*lerpf(r0,r1,.3)+z,at+u*lerpf(r0,r1,.72)+z,.5,.2,"t_pin",false)
			else:t_line(at+u*r0+z,at+u*r1+z,.38,.34,"t_seam")
		y+=7.5
		i+=1

## Main facade: curved wings either side of the open lift slot, drawing in as they rise.
func sc_wing(sx:float):
	var s=[]
	#        y    inner outer front
	for q in [[SC_Y0,5.0,17.4,18.6],[52.,4.9,15.6,17.4],[76.,4.8,13.7,16.3],[104.,4.7,12.2,15.3],
			[136.,4.7,11.2,14.4],[164.,4.7,10.2,13.7]]:
		s.append([q[0],q[0],q[1],q[2],(q[3]-8.)*.5,(q[3]+8.)*.5])
	var tip=188. if sx<0. else 202.
	s.append([tip,tip-17.,4.7,8.4,2.3,10.])
	sc_slotted(O,X*sx,Z,s,"t_clad" if sx<0. else "t_ivory")
	# a second, shorter leaf layered outboard of the wing
	var top=118. if sx<0. else 96.
	sc_solid(O,X*sx,Z,[[SC_Y0,SC_Y0,11.,21.6,1.1,12.6],[70.,62.,10.4,17.,1.,12.4],[top,top-24.,9.6,12.6,.8,11.6]],"t_seam","t_ivory")

## Tall shoulders beside the tower, staggered in height, with a slot on the outer face.
func sc_shoulder(sx:float):
	var rise=1. if sx>0. else .89
	for fin in [[-10.2,1.,"t_clad"],[-1.2,.91,"t_ivory"]]:
		var k:float=rise*fin[1]
		# broad at the gate, then a horn that stands clear of the shaft with sky behind it
		var s=[[SC_Y0,SC_Y0,8.,24.6,1.7,fin[0]],[78.,70.,8.,23.4,1.7,fin[0]],
			[140.*k,124.*k,7.5,22.6,1.55,fin[0]],[158.*k,146.*k,13.6,22.2,1.4,fin[0]],[208.*k,176.*k,15.4,18.6,.9,fin[0]]]
		sc_solid(O,X*sx,Z,s,"t_seam",fin[2])
		for j in s.size()-1:
			var a:Array=s[j]
			var b:Array=s[j+1]
			for side in [-1.,1.]:
				t_line(Vector3(sx*(a[3]-minf((a[3]-a[2])*.22,1.1)),a[1],a[5]+side*(a[4]+.08)),Vector3(sx*(b[3]-minf((b[3]-b[2])*.22,1.1)),b[1],b[5]+side*(b[4]+.08)),.45,.34,"t_lode")
	# recessed web between the two fins, broken by stepped ledges
	sc_solid(O,X*sx,Z,[[SC_Y0,SC_Y0,8.,21.4,3.,-5.7],[78.,74.,8.,20.4,3.,-5.7],[124.*rise,118.*rise,7.5,19.8,3.,-5.7],[142.*rise,134.*rise,7.,16.,3.,-5.7]],"t_vault","t_vault")
	var y=47.
	var i=0
	while y<124.*rise:
		var r=lerpf(21.4,20.4,clampf((y-32.)/46.,0.,1.)) if y<78. else lerpf(20.4,19.8,clampf((y-78.)/46.,0.,1.))
		if i%3==1:box(Vector3(sx*(r-.2),y,-5.7),Vector3(1.3,1.5,6.2),"t_seam")
		else:
			box(Vector3(sx*(r+.06),y,-5.7),Vector3(.2,.5,3.4),"t_lode")
			if i%3==0:box(Vector3(sx*(r+.1),y+3.6,-5.7),Vector3(.2,1.8,.5),"t_pin",0.,0)
		y+=9.
		i+=1

## Sharply raked diagonal buttress from a tower corner: each one a different height.
func sc_blade(sx:float,sz:float):
	var front=sz>0.
	var at=Vector3(sx*9.,0.,5. if front else -9.)
	var u=Vector3(sx,0.,sz).normalized()
	var n=Vector3(-u.z,0.,u.x)
	var peak:float=[[150.,176.],[126.,206.]][0 if front else 1][0 if sx<0. else 1]
	var reach=18.6 if front else 17.6
	var y1=SC_Y0+(peak-SC_Y0)*.30
	var y2=SC_Y0+(peak-SC_Y0)*.66
	var s=[[SC_Y0,SC_Y0,0.,reach,1.45,0.],[y1+6.,y1,0.,reach*.84,1.4,0.],
		[y2+8.,y2,0.,reach*.76,1.2,0.],[peak,peak-19.,reach*.44,reach*.68,.75,0.]]
	sc_slotted(at,u,n,s,"t_clad" if front else "t_ivory","t_lode" if front else "t_mint",front)
