extends "res://scripts/building_variant.gd"
## shell_010, walk-in clinic: pale stepped prow with one light seam, deep vertical bays,
## glass set far back, three-step asymmetric shoulder crown. Building-local, +Z is the door.

const DEEP:=1.6            # pier depth in front of the shaft
const FLAT:=.68            # share of the half size that is a flat face of the octagon shaft
const WEB_TOP:=36.7        # the city web bears on the -X/+Z corner below this
const PROW:=2.9
# the one real window: level 1, front face, first bay to the +X of the prow
const WIN:=[3.75,6.25,6.4,9.6]
# one colour per furnishing, used by the floor and by its distant copy
const PAINT:={"bay":"b9c4c0","couch":"3f7f80","linen":"d9ded8","bench":"8a6a4a","steel":"2b3438","screen":"9fe8ff","slot":"ffe2b8"}

func openings(_b:Dictionary)->Array:return [WIN.duplicate()]

func tones(_b:Dictionary,t:Dictionary)->void:
	if t.has("skin"):
		t.skin="bk_titanium"
		t.alt="bk_pewter"
	if t.has("lobby"):t.lobby="bk_titanium"

## One-sided pane: seen from the street, not from the floor behind it.
func pane(city,at:Vector3,w:float,h:float,yaw:float,material:String)->void:
	var key:="v_"+id+"_quad"
	if not city.meshes.has(key):
		var q:=QuadMesh.new()
		q.size=Vector2.ONE
		city.meshes[key]=q
	city.shape(key,at,Vector3(w,h,1.),material,yaw,0)

## Box standing on face f (0 front, 1 +X, 2 back, 3 -X): u along it, from..to metres off the shaft.
func on_face(city,f:int,hx:float,hz:float,u:float,y0:float,y1:float,wide:float,from:float,to:float,material:String)->void:
	var yaw:float=f*PI*.5
	var out:=Vector3(sin(yaw),0,cos(yaw))
	var along:=Vector3(cos(yaw),0,-sin(yaw))
	var face:float=hz if f%2==0 else hx
	city.box(out*(face+(from+to)*.5)+along*u+Vector3.UP*(y0+y1)*.5,Vector3(wide,y1-y0,to-from),material,yaw)

## Pier centres along a face; front leaves the middle to the prow.
func piers(f:int,hx:float,hz:float)->Array:
	var edge:float=(hx if f%2==0 else hz)*FLAT-.45
	if f==0:return [-edge,-(edge+PROW)*.5,-PROW,PROW,(edge+PROW)*.5,edge]
	return [-edge,-edge/3.,edge/3.,edge]

## True where the web stands: nothing of ours goes there.
func web(f:int,u:float,y0:float)->bool:
	return f==3 and y0<WEB_TOP and u>8.    # along -X face, +u is local +Z

func dress(city,_b:Dictionary,s:Dictionary)->bool:
	var hx:float=s.w*.5
	var hz:float=s.d*.5
	var first:bool=s.index==1
	var y0:float=5.8 if first else s.bottom+.64
	var y1:float=s.cap
	var glass:=mat(city,"glass","0d1921",.1,.7)
	var plate:=mat(city,"plate","39444a",.45,.55)
	var pale:=mat(city,"pale","cdd1c9",.5,.25)
	var warm:=lamp(city,"warm","ffd9a4",1.3)
	var seam:=lamp(city,"seam","bfeaff",2.2)
	for f in 4:
		var yaw:float=f*PI*.5
		var out:=Vector3(sin(yaw),0,cos(yaw))
		var face:float=hz if f%2==0 else hx
		var half:float=(hx if f%2==0 else hz)*FLAT
		if f==0 and first:
			# four panes round the real window, not one across it
			for r in [[-half,WIN[0],s.bottom,y1],[WIN[1],half,s.bottom,y1],[WIN[0],WIN[1],s.bottom,WIN[2]],[WIN[0],WIN[1],WIN[3],y1]]:
				pane(city,Vector3((r[0]+r[1])*.5,(r[2]+r[3])*.5,face+.06),r[1]-r[0],r[3]-r[2],0.,glass)
		else:pane(city,out*(face+.06)+Vector3.UP*(s.bottom+y1)*.5,half*2.,y1-s.bottom,yaw,glass)
		var list:=piers(f,hx,hz)
		for i in list.size():
			var u:float=list[i]
			if web(f,u,y0):continue
			on_face(city,f,hx,hz,u,y0,y1,.9,0.,DEEP,s.skin)
			on_face(city,f,hx,hz,u,y0,y1,.34,DEEP-.02,DEEP+.14,s.alt)
			# shoulder stone where the pier stops at the setback
			on_face(city,f,hx,hz,u,y1-.7,y1+.45,1.25,0.,DEEP+.2,s.alt)
		for i in list.size()-1:
			var a:float=list[i]
			var z:float=list[i+1]
			if f==0 and i==2:continue      # the prow stands here
			if web(f,z,y0):continue
			# off-centre mid fin, so the reveal changes as you walk past
			# the fin starts above the real window
			on_face(city,f,hx,hz,lerpf(a,z,.36),11.5 if first and f==0 and i==3 else y0,y1,.16,0.,.75,s.alt)
			var y:float=y0+2.6
			var level:int=s.index
			while y<y1-2.:
				if (level*2+i+f)%5==0:on_face(city,f,hx,hz,lerpf(a,z,.66),y+2.,y+2.12,(z-a)*.42,.08,.3,warm)
				y+=6.3
				level+=1
		# recessed floor lines, well behind the pier faces
		var at:float=5.2+(s.index-1)*6.3+6.3
		while at<y1-1.:
			var left:float=-half
			var right:float=minf(half,8.) if f==3 and at<WEB_TOP else half
			on_face(city,f,hx,hz,(left+right)*.5,at-.3,at+.25,right-left,0.,.45,plate)
			at+=6.3
	# the four chamfered corners: armour over the painted windows and one raked-back rib
	for cx in [-1.,1.]:
		for cz in [-1.,1.]:
			if first and cx<0. and cz>0.:continue     # web corner
			var yaw:float=atan2(cx/hx,cz/hz)
			var out:=Vector3(sin(yaw),0,cos(yaw))
			var mid:=Vector3(cx*hx*.84,(s.bottom+y1)*.5,cz*hz*.84)
			var wide:=Vector2(hx,hz).length()*.32
			pane(city,mid+out*.06,wide,y1-s.bottom,yaw,plate)
			city.box(Vector3(mid.x,(y0+y1)*.5,mid.z)+out*.35,Vector3(1.1,y1-y0,.75),s.skin,yaw)
	# pale prow: two raked cheeks meeting in one light seam
	var run:=Vector2(PROW,1.7)
	var lean:=atan2(run.y,run.x)
	for side in [-1.,1.]:
		city.box(Vector3(side*run.x*.5,(y0+y1)*.5,hz+.05+run.y*.5),Vector3(run.length(),y1-y0,.34),pale,side*lean)
		city.box(Vector3(side*run.x*.5,y1+.1,hz+.05+run.y*.5),Vector3(run.length()+.3,.5,.3),s.alt,side*lean)
	city.box(Vector3(0,(y0+y1)*.5,hz+run.y+.17),Vector3(.2,y1-y0,.12),seam,0.,0)
	if first:
		street(city,hx,hz,_b,s,pale,seam)
		window(city,hz)
		room(city,hz)
	return true

## Dark inset, thin bronze lip and a clear pane round the real opening (009 r2 method).
func window(city,hz:float)->void:
	var dark:=mat(city,"reveal","273036",.6,.15)
	var bronze:=mat(city,"bronze","8d6c47",.35,.7)
	var clear:=mat(city,"clear","dcefee",.08,0.)
	city.mats[clear].transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	city.mats[clear].albedo_color.a=.13
	var x:float=(WIN[0]+WIN[1])*.5
	var y:float=(WIN[2]+WIN[3])*.5
	var w:float=WIN[1]-WIN[0]
	var h:float=WIN[3]-WIN[2]
	pane(city,Vector3(x,y,hz+.04),w,h,0.,clear)
	for side in [-1.,1.]:
		city.box(Vector3(x+side*(w*.5+.1),y,hz+.21),Vector3(.2,h+.4,.46),dark,0.,0)
		city.box(Vector3(x,y+side*(h*.5+.1),hz+.21),Vector3(w,.2,.46),dark,0.,0)
		city.box(Vector3(x+side*(w*.5+.02),y,hz+.45),Vector3(.05,h+.09,.05),bronze,0.,0)
		city.box(Vector3(x,y+side*(h*.5+.02),hz+.45),Vector3(w+.09,.05,.05),bronze,0.,0)
	city.box(Vector3(x+.4,y,hz+.06),Vector3(.06,h,.06),bronze,0.,0)
	# inner jambs, mullions, sill and head are permanent, so nothing appears when floor 1 mounts
	for edge in [WIN[0],WIN[1]]:
		city.box(Vector3(edge,y,hz-.16),Vector3(.09,h,.3),bronze,0.,0)
		city.box(Vector3(edge,y,hz-.1),Vector3(.12,h,.22),"bronze",0.,0)
	for rail in [WIN[2],WIN[3]]:
		city.box(Vector3(x,rail,hz-.16),Vector3(w,.09,.3),bronze,0.,0)

## One persistent real bay. The floor streams around it.
func bay(city,front:float)->Array:
	var m:={}
	for key in PAINT:m[key]=lamp(city,key,PAINT[key],1.2) if key in ["screen","slot"] else mat(city,key,PAINT[key],.7,.05)
	var out:Array=[]
	# exam couch: pedestal, mattress, raised back rest and pillow
	out.append(piece(4.55,front-.85,1.2,.8,.6,m.steel))
	out.append(piece(4.55,front-.85,1.9,.22,.8,m.couch,.8))
	out.append(piece(3.82,front-.85,.34,.75,.8,m.couch,1.02))
	out.append(piece(4.2,front-.85,.42,.16,.6,m.linen,1.02))
	# monitor on its post
	out.append(piece(5.75,front-1.05,.09,2.0,.09,m.steel))
	out.append(piece(5.75,front-1.0,.8,.55,.08,m.screen,2.0))
	# curtain post by the glass, supply cabinet and the partition that closes the bay
	out.append(piece(6.3,front-.55,.09,3.3,.09,m.bay))
	out.append(piece(6.05,front-2.3,.7,3.0,.45,m.bench))
	out.append(piece(4.8,front-2.65,3.2,3.5,.2,m.bay))
	out.append(piece(4.5,front-2.52,2.3,.6,.06,m.couch,2.35))
	out.append(piece(4.5,front-2.51,1.4,.12,.08,m.slot,3.15))
	out.append(piece(5.75,front-1.065,.86,.58,.05,m.steel,2.0))
	out.append(piece(5.75,front-1.11,.6,.4,.04,m.bench,2.08))
	out.append(piece(5.75,front-.95,.8,.045,.02,m.steel,2.0))
	out.append(piece(5.75,front-.95,.8,.045,.02,m.steel,2.505))
	out.append(piece(5.3675,front-.95,.035,.46,.02,m.steel,2.045))
	out.append(piece(6.1325,front-.95,.035,.46,.02,m.steel,2.045))
	out.append(piece(4.5,front-2.47,2.3,.06,.16,m.bench,2.23))
	out.append(piece(4.25,front-2.46,.3,.3,.06,m.steel,2.29))
	out.append(piece(4.25,front-2.42,.21,.21,.02,m.linen,2.335))
	out.append(piece(4.75,front-2.46,.3,.3,.06,m.steel,2.29))
	out.append(piece(4.75,front-2.42,.21,.21,.02,m.linen,2.335))
	return out

func room(city,hz:float)->void:
	room_bay=bay(city,hz)
	for p in room_bay:
		# Test solidity before lifting the piece from floor-relative height.
		city.box(p.at+Vector3.UP*(city.BK_LOBBY+p.size.y*.5),p.size,p.mat,p.yaw,1 if solid(p) else 0)
	# Bay-only liners seal the unloaded level. Sides stay open, and no face shares the landing planes.
	var x0:float=WIN[0]-.55
	var x1:float=WIN[1]+.55
	var centre:=Vector3((x0+x1)*.5,city.BK_LOBBY,hz-1.44)
	var size:=Vector3(x1-x0,.04,2.82)
	city.box(centre,size,mat(city,"bench",PAINT.bench,.7,.05),0.,0)
	city.box(centre+Vector3.UP*5.3,size,mat(city,"bay",PAINT.bay,.7,.05),0.,0)
	clinic_fit(city,hz)

var room_bay:Array=[]

func upper_hit(city,entry:Dictionary,level:int,half:Vector2,v:Vector3,radius:float)->bool:
	if super.upper_hit(city,entry,level,half,v,radius):return true
	if level!=1 or broken.has(id):return false
	if room_bay.is_empty():room_bay=bay(city,half.y)
	for p in room_bay:
		if not solid(p):continue
		var dx:=maxf(0.,absf(v.x-p.at.x)-p.size.x*.5)
		var dz:=maxf(0.,absf(v.z-p.at.z)-p.size.z*.5)
		if dx*dx+dz*dz<radius*radius:return true
	return false

## Floor 1: the usual window walls, but the front one is open at the same place as the shaft.
func storey(city,entry:Dictionary,level:int,half:Vector2,path:Array)->bool:
	if level!=1:return false
	for k in 8:
		if k!=4:city.landing_skin(k,path[k],path[(k+1)%8],"bronze")
	var deck:float=city.BK_LOBBY
	var sill:float=WIN[2]-deck
	var head:float=WIN[3]-deck
	var top:float=city.LAND_H
	var edge:float=half.x*FLAT
	var z:float=half.y-.1
	city.box(Vector3(0,sill*.5,z),Vector3(edge*2.,sill,.2),"gunmetal",0.,0)
	city.box(Vector3(0,(head+top)*.5,z),Vector3(edge*2.,top-head,.2),"steel",0.,0)
	for r in [[-edge,WIN[0]],[WIN[1],edge]]:
		city.shape("panel",Vector3((r[0]+r[1])*.5,(sill+head)*.5,half.y),Vector3(r[1]-r[0],head-sill,1.),"glass",PI,0)
		var n:int=maxi(1,ceili((r[1]-r[0])/4.22))
		for i in n+1:
			var x:float=lerpf(r[0],r[1],float(i)/n)
			# the two mullions at the real window are permanent, see window()
			if is_equal_approx(x,WIN[0]) or is_equal_approx(x,WIN[1]):continue
			city.box(Vector3(x,(sill+head)*.5,z),Vector3(.12,head-sill,.22),"bronze",0.,0)
	return true

## Transfer girder and ground pilasters: the piers reach the street. Door kept free.
func street(city,hx:float,hz:float,b:Dictionary,s:Dictionary,pale:String,seam:String)->void:
	var lx:float=b.w*.5
	var lz:float=b.d*.5
	var cross:=lamp(city,"cross","8ff0c0",1.8)
	for side in [-1.,1.]:
		city.box(Vector3(side*(hx+lx-.02)*.5,5.48,0),Vector3(lx-.02-hx,.64,hz*2.*FLAT+1.),s.alt)
	# the front girder stops at the two piers of the window bay, so it does not hide the glass
	var reach:float=hx*FLAT+.5
	for r in [[-reach,WIN[0]-.4],[WIN[1]+.37,reach]]:
		city.box(Vector3((r[0]+r[1])*.5,5.48,(hz+lz-.02)*.5),Vector3(r[1]-r[0],.64,lz-.02-hz),s.alt)
	city.box(Vector3(0,5.48,-(hz+lz-.02)*.5),Vector3(hx*2.*FLAT+1.,.64,lz-.02-hz),s.alt)
	for f in 4:
		for u in piers(f,hx,hz):
			if web(f,u,0.):continue
			var yaw:float=f*PI*.5
			var out:=Vector3(sin(yaw),0,cos(yaw))
			var along:=Vector3(cos(yaw),0,-sin(yaw))
			var edge:float=(lz if f%2==0 else lx)
			var at:Vector3=out*(edge-.17)+along*u
			city.box(at+Vector3.UP*2.6,Vector3(.8,5.2,.3),s.skin,yaw)
			city.box(at+Vector3.UP*.3,Vector3(1.15,.6,.32),s.alt,yaw)
			city.box(at+Vector3.UP*4.9,Vector3(1.15,.5,.32),s.alt,yaw)
	# door: thin canopy, lit reveals at hand height and the clinic mark
	city.box(Vector3(0,3.98,lz-.16),Vector3(4.6,.16,.3),pale,0.,0)
	for side in [-1.,1.]:city.box(Vector3(side*1.72,1.55,lz-.02),Vector3(.07,2.5,.04),seam,0.,0)
	city.box(Vector3(0,4.76,lz-.16),Vector3(.8,.24,.3),cross,0.,0)
	city.box(Vector3(0,4.76,lz-.16),Vector3(.24,.8,.3),cross,0.,0)

## Three masses stepping down towards +X: blade, step, shoulder.
func crown(city,_b:Dictionary,top:Dictionary)->bool:
	var w:float=top.w
	var d:float=top.d
	var tip:float=top.tip
	var base:float=top.cap+.24
	var span:float=tip-base
	var glass:=mat(city,"glass","0d1921",.1,.7)
	var pale:=mat(city,"pale","cdd1c9",.5,.25)
	var seam:=lamp(city,"seam","bfeaff",2.2)
	city.bk_oct(0,0,base,base+2.,w*.97,d*.97,"bk_dark")
	var low:float=base+2.
	# x centre, width, depth, wall top, roof top (shares of w, d, span)
	for m in [[-.2,.46,.82,.8,1.],[.13,.24,.74,.46,.6],[.35,.24,.66,.2,.32]]:
		var x:float=m[0]*w
		var mw:float=m[1]*w
		var md:float=m[2]*d
		var shoulder:float=base+m[3]*span
		var roof:float=tip if m[4]==1. else base+m[4]*span
		city.bk_oct(x,0,low-.1,shoulder,mw,md,top.skin)
		city.bk_oct(x,0,shoulder-.2,shoulder+.25,mw*1.05,md*1.05,top.alt)
		city.cr_rake(x,0,shoulder+.2,roof,mw*.9,md*.9,top.skin,1.)
		for side in [-1.,1.]:
			var z:float=side*md*.5
			city.box(Vector3(x,(low+shoulder)*.5,z+side*.04),Vector3(mw*.62,shoulder-low-1.2,.08),glass,0.,0)
			for u in [-.31,0.,.31]:
				city.box(Vector3(x+u*mw,(low+shoulder)*.5,z+side*.36),Vector3(.45,shoulder-low,.75),top.alt if u==0. else top.skin)
	var front:float=d*.82*.5
	city.box(Vector3(-.2*w,(low+base+.8*span)*.5,front+.82),Vector3(.5,base+.8*span-low,.2),pale,0.,0)
	city.box(Vector3(-.2*w,(low+base+.8*span)*.5,front+.94),Vector3(.16,base+.8*span-low-.6,.06),seam,0.,0)
	return true

## Six open bays, three a side, and a waiting nook beside the door. Door to lift stays 4 m+ clear.
func ground(city,b:Dictionary)->Array:
	var wall:=mat(city,"bay","b9c4c0",.6,.1)
	var bed:=mat(city,"bed","3f7f80",.8,0.)
	var wood:=mat(city,"bench","8a6a4a",.7,0.)
	var screen:=lamp(city,"screen","9fe8ff",1.2)
	var out:Array=[]
	var ix:float=b.w*.5-.9
	var iz:float=b.d*.5-.9
	for side in [-1.,1.]:
		for z in [-9.,-3.,3.,9.]:
			out.append(piece(side*(ix-3.),z,6.,2.2,.18,wall))
		for z in [-6.,0.,6.]:
			out.append(piece(side*(ix-2.),z,2.1,.55,.95,bed))
			out.append(piece(side*(ix-.12),z,.1,.6,1.1,screen,1.25))
	# waiting nook, left of the door
	out.append(piece(-9.,iz-.4,6.,.48,.6,wood))
	out.append(piece(-12.3,iz-2.,.6,.48,2.6,wood))
	out.append(piece(-9.,iz-2.3,1.4,.4,.8,wall))
	# reception, where the view through the door from the street lands (left of the lane)
	out.append(piece(-6.2,10.5,3.6,1.05,.8,wall))
	out.append(piece(-6.2,10.5,3.75,.07,.95,wood,1.05))
	out.append(piece(-6.2,10.92,3.0,.5,.05,bed,.3))
	out.append(piece(-5.4,9.4,.5,.55,.5,bed))
	# its backdrop: a screen wall with timber fins, records cabinet, sign and lit mark
	out.append(piece(-6.3,8.2,6.2,3.4,.25,wall))
	out.append(piece(-5.6,8.36,4.2,1.5,.06,bed,1.3))
	out.append(piece(-4.9,8.41,1.6,.7,.04,screen,1.7))
	for x in [-9.15,-8.75,-3.45]:out.append(piece(x,8.42,.16,3.4,.18,wood))
	out.append(piece(-8.1,8.65,1.0,2.2,.5,wood))
	var mark:=lamp(city,"cross","8ff0c0",1.8)
	out.append(piece(-6.9,8.41,.7,.22,.06,mark,2.45))
	out.append(piece(-6.9,8.41,.22,.7,.06,mark,2.21))
	# panels on the side and back walls, so the far end has depth
	for i in 6:
		var z:float=-12.5+i*5.
		var tone:String=bed if i%2==0 else wood
		for side in [-1.,1.]:out.append(piece(side*(ix-.05),z,.1,2.6,3.6,tone,.4))
		out.append(piece(-12.5+i*5.,-(iz-.05),3.6,2.6,.1,tone,.4))
	return out

## A diagonal wall broken in the middle, side walls that close in with height, a lit slot by the lift.
func floor_pieces(city,entry:Dictionary,level:int,half:Vector2)->Array:
	var wall:=mat(city,"inner","a9b0ad",.65,.15)
	var slot:=lamp(city,"slot","ffe2b8",2.)
	var out:Array=[]
	var reach:float=half.length()*.72
	var gap:=5.5
	var yaw:float=atan2(half.y,half.x)
	var dir:=Vector2(half.x,-half.y).normalized()
	for side in [-1.,1.]:
		var c:Vector2=dir*side*(gap+reach)*.5
		out.append(piece(c.x,c.y,reach-gap,3.1,.25,wall,0.,yaw))
	var inset:float=.4+level*.2
	for side in [-1.,1.]:
		out.append(piece(side*(half.x-.3-inset*.5),half.y*.12,inset,3.1,1.,wall))
	var hz:float=entry.hoist
	for dz in [-.75,.75]:
		out.append(piece(5.2,hz+dz,.3,3.1,1.25,wall))
	out.append(piece(5.2,hz,.08,2.8,.22,slot,.2))
	return out

# Pax adds as the last line of room():	clinic_fit(city,hz)
## Permanent, non-colliding dressing: instrument console, shaped panel, monitor signal. 298 triangles.
func clinic_fit(city, hz: float) -> void:
	var sage: String = mat(city, "fit_sage", "7f9a86", .75, .05)
	var brass: String = mat(city, "fit_brass", "b48a5a", .38, .65)
	var shade: String = mat(city, "fit_shade", "111b1e", .85, 0.)
	var trace: String = lamp(city, "fit_trace", "7fe0b0", .9)
	var amber: String = lamp(city, "fit_amber", "ffbd72", .7)
	var lift: float = city.BK_LOBBY - 5.2
	var up: Vector3 = Vector3.UP * lift
	var zp: float = hz - 2.55 # partition room face, 13.35
	var zm: float = hz - .96 # monitor screen face, 14.94

	# Recessed console. One dark pane is both the recess back and the shadow edge round it.
	fit_rect(city, 3.46, 5.54, 6.30 + lift, 7.42 + lift, zp + .006, shade)
	city.box(Vector3(4.5, 7.34, zp + .045) + up, Vector3(2.0, .08, .11), sage, 0., 0)
	for x: float in [3.565, 5.435]:
		city.box(Vector3(x, 6.91, zp + .04) + up, Vector3(.11, .80, .10), sage, 0., 0)
	for side: float in [-1., 1.]:
		city.box(Vector3(4.5 + side * .83, 7.25, zp + .04) + up, Vector3(.2, .07, .09), sage, Basis(Vector3.BACK, -side * PI * .25), 0)
	city.box(Vector3(4.5, 7.3975, zp + .051) + up, Vector3(1.9, .025, .122), brass, 0., 0)
	# sloped control deck over a narrower apron
	var tilt: Basis = Basis(Vector3.RIGHT, .6)
	var deck: Vector3 = Vector3(4.5, 6.50, zp + .05) + up
	city.box(deck, Vector3(1.96, .06, .14), brass, tilt, 0)
	city.box(Vector3(4.5, 6.395, zp + .025) + up, Vector3(1.68, .11, .07), sage, 0., 0)
	city.box(deck + tilt * Vector3(-.2, .036, 0.), Vector3(.09, .02, .05), shade, tilt, 0)
	city.box(deck + tilt * Vector3(-.05, .036, 0.), Vector3(.09, .02, .05), shade, tilt, 0)
	city.box(deck + tilt * Vector3(.35, .036, 0.), Vector3(.2, .02, .05), amber, tilt, 0)
	# pulse line, divider and level bars
	fit_pulse(city, 3.76, 6.90 + lift, zp + .018, 1., trace)
	fit_rect(city, 4.66, 4.685, 6.66 + lift, 7.14 + lift, zp + .018, brass)
	var heights: Array[float] = [.14, .26, .20, .34]
	for i: int in heights.size():
		var x: float = 4.78 + i * .12
		fit_rect(city, x, x + .07, 6.70 + lift, 6.70 + heights[i] + lift, zp + .018, amber if i == 3 else trace)

	# Shaped upper panel: cut corners and a brass cap on the teal, a hood over the light slot.
	city.box(Vector3(4.5, 8.1675, zp + .0425) + up, Vector3(2.1, .035, .105), brass, 0., 0)
	for side: float in [-1., 1.]:
		city.box(Vector3(4.5 + side * 1.07, 8.12, zp + .035) + up, Vector3(.24, .09, .09), sage, Basis(Vector3.BACK, -side * PI * .25), 0)
	city.box(Vector3(4.5, 8.50, zp + .055) + up, Vector3(1.5, .04, .13), brass, 0., 0)

	# The two blank switches become small readouts.
	for x: float in [4.25, 4.75]:
		fit_rect(city, x - .095, x + .095, 7.545 + lift, 7.735 + lift, zp + .146, shade)
	for i: int in 3:
		var left: float = 4.19 + i * .045
		fit_rect(city, left, left + .03, 7.58 + lift, 7.62 + i * .04 + lift, zp + .152, trace)
		var low: float = 7.585 + i * .05 + lift
		fit_rect(city, 4.69, 4.77 + i * .02, low, low + .022, zp + .152, amber if i == 0 else trace)

	# Monitor: dark rim round the glowing slab, dark face with a pulse and bars.
	for x: float in [5.335, 6.165]:
		city.box(Vector3(x, 7.475, hz - 1.0) + up, Vector3(.02, .60, .07), shade, 0., 0)
	for y: float in [7.185, 7.765]:
		city.box(Vector3(5.75, y, hz - 1.0) + up, Vector3(.81, .02, .07), shade, 0., 0)
	fit_rect(city, 5.385, 6.115, 7.245 + lift, 7.705 + lift, zm + .006, shade)
	fit_pulse(city, 5.43, 7.52 + lift, zm + .012, .8, trace)
	for i: int in 3:
		var x: float = 5.45 + i * .07
		fit_rect(city, x, x + .045, 7.27 + lift, 7.31 + i * .03 + lift, zm + .012, amber)

	# Partition back: plain sage field, dark skirting, one brass rail.
	var back: float = hz - 2.756 # 13.144
	fit_rect(city, 3.35, 6.25, 5.45 + lift, 8.45 + lift, back, sage, PI)
	fit_rect(city, 3.2, 6.4, 5.2 + lift, 5.38 + lift, back, shade, PI)
	fit_rect(city, 3.35, 6.25, 7.40 + lift, 7.45 + lift, back - .006, brass, PI)

## One-sided rectangle from its edges; faces +Z at yaw 0.
func fit_rect(city, x0: float, x1: float, y0: float, y1: float, z: float, material: String, yaw: float = 0.) -> void:
	pane(city, Vector3((x0 + x1) * .5, (y0 + y1) * .5, z), x1 - x0, y1 - y0, yaw, material)

## Heartbeat trace from seven abutting strips, .80 * s wide, baseline at y.
func fit_pulse(city, x: float, y: float, z: float, s: float, material: String) -> void:
	var strips: Array[Rect2] = [
		Rect2(0., -.009, .32, .018),
		Rect2(.32, -.009, .018, .219),
		Rect2(.338, .192, .072, .018),
		Rect2(.41, -.14, .018, .35),
		Rect2(.428, -.14, .072, .018),
		Rect2(.50, -.14, .018, .149),
		Rect2(.518, -.009, .282, .018),
	]
	for r: Rect2 in strips:
		fit_rect(city, x + r.position.x * s, x + r.end.x * s, y + r.position.y * s, y + r.end.y * s, z, material)
