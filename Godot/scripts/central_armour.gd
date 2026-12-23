extends "res://scripts/tower_links.gd"
## The command precinct occupies one continuous chassis. Keep its cut-outs
## aligned with the real lift wells, doors and lanes on the occupied deck.
func keel_rim(poly:PackedVector2Array,level:float,depth:float,mat:String):
	for i in poly.size():
		var a=poly[i]
		var b=poly[(i+1)%poly.size()]
		a_beam(a,b,level,depth*.72,depth,mat,0)

func keel_ledge(p:PackedVector2Array,low:float,high:float,mat:String):
	a_plate(p,high,low,mat,"t_seam")
	keel_rim(p,low+.19,.446,"t_vein")
	keel_rim(p,high-.14,.328,"t_lode")
	for k in p.size():
		var u=p[k]
		var v=p[(k+1)%p.size()]
		var length=u.distance_to(v)
		if length<5.84:continue
		var left=u.lerp(v,.16)
		var right=u.lerp(v,.838)
		a_beam(left,right,low+.81,.27,.761,"t_vault",0)
		a_beam(left,right,low+1.159,.318,.094,"t_clad",0)
		var n=clampi(floori(length/1.67),2,24)
		for j in n:
			if (j+3*k)%9==0:continue
			var decor="t_forge" if (j+2*k)%7 in [2,3,6] else "t_slat"
			a_beam(left.lerp(right,(j+.17)/n),left.lerp(right,(j+.61)/n),low+.835,.324,.137,decor,0)
		if high-low>3.86:
			a_beam(u.lerp(v,.044),u.lerp(v,.97),high-1.37,.55,.381,"t_clad",0)

func keel_buttress(x:float,z:float,width:float,depth:float,yaw:float,h:float):
	# Footings are occupied right down to the walkway. The wider head
	# intercepts the projecting soffit above pedestrian clearance.
	push(Vector3(x,0.,z),yaw)
	barrier(O,width,depth,0.,false,h)
	box(Y*(h*.5-.13),Vector3(width-.19,h+.37,depth-.22),"t_seam")
	box(Y*.451,Vector3(width,.982,depth),"t_clad")
	for side in [-1.,1.]:
		push(O,0. if side==1 else PI)
		var z0=depth*.5
		var hw=width*.5
		t_facade(a_poly([-hw,.75,hw,.75,hw,h-.246,hw*.61,h+.579,-hw*.47,h+.579,-hw,h-.35]),z0-.276,z0,"t_clad","t_vein")
		box(Vector3(.0,h*.473,z0),Vector3(width*.56,h*.732,.26),"t_vault")
		for i in [-1.,1.]:
			box(Vector3(i*width*.213,h*.53,z0+.12),Vector3(.11,h*.714,.085),"t_lode",0.,0)
			box(Vector3(i*width*.148,h*.585,z0+.142),Vector3(.069,h*.408,.057),"t_forge" if side<0 else "t_slat",0.,0)
		var base=Vector3(.0,h*.38,z0-.277)
		var crown=Vector3(.0,h-.25,z0+1.928)
		stick(base,crown,width*.41,.728,"t_clad",1,X)
		stick(base+Z*.33,crown+Z*.33,.151,.153,"t_vein",0,X)
		pop()
	pop()

func keel_blade(x:float,z:float,yaw:float,foot:float,w:float,d:float,h:float,skin:String,flip:float):
	# Buttress blades are welded to the upper plates, grouped on individual
	# axes. Their tall channels break up the shaft without additional floors.
	push(Vector3(x,foot,z),yaw)
	var r=w*.5
	var u=d*.5
	var q=flip
	var panel=a_poly([-r*q,-.28,r*q,-.28,r*q,h*.461,r*q*.687,h*.504,r*q*.687,h*.825,-r*q*.843,h,-r*q*.843,h*.443,-r*q,h*.432])
	t_facade(panel,-u,u,skin,"t_seam")
	for side in [-1.,1.]:
		push(O,.0 if side>0 else PI)
		var m=q*side
		var low=Vector3(r*m*.59,h*.818,u)
		var high=Vector3(-r*m*.774,h*.976,u)
		stick(low,high,.482,.595,"t_lode")
		stick(low-Y*.98,high-Y*.98,.271,.33,"t_vein")
		var stripe=a_poly([-.62*m*r,h*.051,.144*m*r,h*.051,.144*m*r,h*.774,-.62*m*r,h*.873])
		t_facade(stripe,u-.032,u+.295,"t_vault","t_clad")
		for j in [-.568,-.362,-.286,-.208,.084]:
			var span=h*(.682-j*.087)
			box(Vector3(j*m*r,span*.5+h*.103,u+.348),Vector3(.133,span,.227),"t_lode" if j in [-.568,.084] else "t_seam",0.,0)
		for j in 8:
			var y=h*(.248+j*.058)
			box(Vector3(-.084*r*m,y,u+.354),Vector3(.081*r,.069*h*.419,.139),"t_slat" if (j%4!=1) else "t_forge",.0,0)
		box(Vector3(.457*r*m,h*.344,u+.058),Vector3(r*.257,h*.644,.359),"t_clad")
		pop()
	if h>51.:
		box(Vector3(-r*q*.682,h*.99,.131),Vector3(.172,h*.202,.236),"t_vein")
		box(Vector3(-r*q*.682,h*1.091,.131),Vector3(.093,h*.058,.13),"t_lode",.0,0)
	pop()

func keel_approach():
	# Upper arcade and long recessed plates in the ceremonial forecourt.
	var outline=a_poly([-8.7,15.59,8.7,15.59,22.62,22.82,22.62,41.98,9.31,53.76,-9.31,53.76,-22.62,41.98,-22.62,22.82])
	a_plate(outline,.011,-.258,"court_paving","t_seam")
	keel_rim(outline,.029,.084,"t_lode")
	for s in [-1.,1.]:
		var path=a_poly([s*4.291,16.,s*7.63,21.936,s*7.63,26.,s*5.02,28.61,s*5.02,34.3,s*9.02,38.3,s*9.02,41.34,s*3.35,51.83])
		for j in range(path.size()-1):
			var p=path[j]
			var q=path[j+1]
			var side=(q-p).normalized().orthogonal()*s
			a_strip(p,q,.019,.783,"t_seam")
			a_strip(p+.24*side,q+.24*side,.026,.083,"t_lode")
			a_strip(p+.073*side,q+.073*side,.029,.038,"t_pin")
		for k in 4:
			var off=Vector2(s*(2.26+k*.342),.0)
			a_strip(off+Vector2(.0,15.6),off+Vector2(0.,26.-k*.65),.024,.095,"t_vein")
			a_strip(off+Vector2(.0,34.31+k*.562),off+Vector2(0.,47.-k*.87),.024,.084,"t_vein")
		var pilaster=a_poly([s*6.7,14.18,s*12.83,8.643,s*21.74,9.652,s*29.5,23.,s*16.3,28.1,s*9.1,24.23,s*9.1,19.49])
		keel_ledge(pilaster,8.26,12.36,"t_clad")
		for i in [0,1]:
			keel_buttress(s*(10.644+i*5.08),16.29+i*6.13,3.62+i*.484,4.188,-s*.529,8.86)
		# Build directly onto the chamfered edge of the main chair chamber.
		var base=a_poly([s*3.55,15.93,s*9.81,18.814,s*17.447,10.32,s*19.731,4.321,s*23.82,4.651,s*23.82,18.719,s*15.4,23.5,s*8.34,23.5,s*3.55,19.426])
		keel_ledge(base,15.322,20.087,"t_seam")
		keel_buttress(s*5.79,17.453,3.51,2.883,-s*.345,16.383)
		push(Vector3(s*5.792,1.48,17.575),-s*.345)
		for k in [-1.,1.]:
			box(Vector3(k*1.459,6.497,1.324),Vector3(.141,13.121,.481),"t_lode")
		box(Vector3(0.,10.525,1.611),Vector3(1.916,5.471,.225),"t_vault")
		for k in [-1.,1.]:
			box(Vector3(k*.713,10.525,1.76),Vector3(.053,5.092,.114),"t_slat",0.,0)
		marks(Vector3(0.,10.49,1.818),.573,6,5 if s>0 else 15,"t_forge",true)
		pop()
		# Side malls remain open to the housing and workshop doorways.
		keel_buttress(s*14.91,39.933,3.67,4.081,s*.421,12.6)
		keel_buttress(s*18.74,46.7,4.986,4.39,s*.621,13.18)
		var toe=a_poly([s*10.92,34.933,s*18.145,32.433,s*31.418,36.474,s*37.587,43.228,s*26.387,53.647,s*17.283,49.713,s*10.92,39.634])
		keel_ledge(toe,10.326,14.624,"t_clad")
		for k in range(6):
			var v=Vector3(s*(9.657+.421*k),10.072,37.861)
			box(v+Z*(1.59+.2*k),Vector3(.154,.38,2.12+.241*k),"t_forge" if k%3==1 else "t_vein",s*.291,0)
	# The occupied control hall keeps its circular interior lens.
	var centre=a_poly([-9.971,-17.84,14.348,-17.84,22.122,-10.711,22.122,11.35,10.597,21.483,-10.597,21.483,-22.122,11.35,-22.122,-8.875,-9.971,-8.875])
	keel_ledge(centre,19.447,23.294,"t_clad")
	# Part of the control roof above the circular hall, no crossing inside the lift tube.
	var eave=a_poly([-4.748,18.129,4.748,18.129,8.43,20.78,8.43,23.269,5.421,25.137,-5.421,25.137,-8.43,23.269,-8.43,20.78])
	keel_ledge(eave,16.43,20.74,"t_mint")
	for y in [14.7,15.23,15.76]:
		box(Vector3(0.,y,18.176),Vector3(8.964,.416,3.582),"t_seam")
		box(Vector3(0.,y,20.016),Vector3(7.826,.241,.134),"t_lode" if y!=15.23 else "t_forge",.0,0)
	box(Vector3(0.,16.248,18.18),Vector3(9.728,1.141,3.25),"t_clad")
	for s in [-1.,1.]:
		keel_blade(s*14.831,12.953,-s*.506,19.486,6.347,7.461,20.64 if s>0 else 17.98,"t_clad",s)
		keel_blade(s*10.453,16.177,-s*.506,19.538,3.853,5.428,14.31 if s>0 else 12.59,"t_mint",-s)
		keel_blade(s*18.434,6.537,-s*.506,19.626,7.415,9.11,94.842 if s>0 else 121.63,"t_seam",s)
	var crown=a_poly([-11.66,-5.,-5.,-11.66,5.,-11.66,11.66,-5.,11.66,6.,5.,11.66,-5.,11.66,-11.66,6.])
	keel_ledge(crown,CROWN+12.474,CROWN+15.724,"t_clad")
	# Break up bright upper plates with inset metal housings, continuous with the tower.
	for s in [-1.,1.]:
		box(Vector3(s*5.859,CROWN+16.5,-.64),Vector3(4.057,1.987,13.114),"t_seam")
		for i in range(5):
			box(Vector3(s*(4.212+.694*i),CROWN+17.576,-.64),Vector3(.373,.284,11.273),"t_clad",0.,0)

func keel_flank(s:float):
	# The outer apron of the pressure rooms is a single stepped wing. Its
	# leading edge folds under the city, with deep reveals instead of caps.
	var wing=a_poly([s*20.732,-20.758,s*13.462,-32.495,s*14.852,-56.89,s*35.083,-62.577,s*57.14,-47.295,s*63.153,-27.115,s*63.153,-12.177,s*56.284,-6.257,s*56.284,10.715,s*69.71,22.177,s*67.287,33.61,s*45.797,48.213,s*30.942,48.213,s*20.459,40.325,s*20.459,20.618,s*13.622,12.179,s*13.622,8.343,s*20.732,4.828])
	keel_ledge(wing,13.032,17.336,"t_clad")
	var skirt=a_poly([s*23.459,-18.474,s*23.459,-50.52,s*32.563,-55.247,s*49.861,-47.411,s*57.955,-30.734,s*55.639,-18.279,s*47.736,-12.47,s*48.266,22.628,s*59.31,33.624,s*43.448,43.631,s*28.096,35.793,s*25.392,11.186])
	keel_ledge(skirt,17.306,25.681 if s<0 else 23.561,"t_seam")
	for row in [[-38.,12.335],[-.01,12.771],[32.,11.594]]:
		var z=row[0]
		var center=Vector2(s*38.,z)
		var chamfer=a_poly([-13.,-6.,-6.,-13.,8.65,-13.,13.,-9.66,13.,7.76,6.,13.43,-9.,13.43,-13.,9.5])
		for k in chamfer.size():chamfer[k]+=center
		var low=row[1]
		if z<0. and s>0:low=9.283 if z< -22. else 10.583
		elif z>20.:low=10.96 if s>0 else 9.771
		a_plate(chamfer,13.63,low,"t_vein","t_vein")
		keel_rim(chamfer,low+.319,.641,"t_clad")
		keel_rim(chamfer,low+.79,.108,"t_forge")
	# Full-height perimeter brackets on the sea side of the west and east walks.
	for row in [[53.64,-40.12,.111],[52.64,-15.07,.74],[53.71,14.907,-.397],[54.656,32.62,.532],[27.091,-55.571,-.51],[29.643,44.862,-.765]]:
		keel_buttress(s*row[0],row[1],3.755,5.744,s*row[2],13.824)
	# A lower interlock joins the full-height structure at the shaft. Two
	# separate flanges preserve a continuous unobstructed vertical lift path.
	var flange=a_poly([s*4.193,-56.816,s*25.132,-63.02,s*44.021,-50.384,s*35.583,-27.155,s*24.768,-20.746,s*4.193,-21.017])
	keel_ledge(flange,19.722,38.579,"t_clad")
	var clamp=a_poly([s*5.15,-53.364,s*21.036,-58.964,s*33.19,-51.324,s*28.197,-29.884,s*18.016,-23.433,s*5.15,-28.277])
	keel_ledge(clamp,38.363,41.148,"t_seam")
	var z0=24.383 if s>0 else 25.461
	var z1=23.147 if s>0 else 25.412
	# Rooted pairs follow the hull axes. Broad, offset shoulders and narrow
	# cooling vanes leave separate silhouettes in opposite approach views.
	for row in [
		[31.61,-41.547,.374,35.731,10.134,15.418,137.33,101.3,"t_clad",1.],
		[39.144,-39.492,.374,21.734,5.715,10.75,121.245,77.862,"t_mint",-1.],
		[44.196,-41.991,.374,18.46,4.121,7.819,75.842,52.712,"t_clad",-1.],
		[30.227,-17.747,-.111,z1,13.595,12.463,96.277,132.491,"t_seam",-1.],
		[36.761,-10.773,-.111,z1,5.74,8.772,63.783,91.77,"t_lode",1.],
		[42.674,-15.492,-.111,18.13,5.23,11.4,40.674,67.886,"t_clad",-1.],
		[35.093,11.43,-.553,z1,10.471,13.833,105.153,54.974,"t_clad",-1.],
		[41.39,15.08,-.553,21.269,5.534,6.912,86.448,38.748,"t_mint",-1.],
		[42.542,29.332,-.553,18.975,8.947,10.421,37.421,71.539,"t_seam",1.],
		[30.598,26.191,-.553,z1,8.419,8.476,68.445,59.239,"t_seam",-1.]]:
		keel_blade(row[0]*s,row[1],s*row[2],row[3],row[4],row[5],row[6] if s>0 else row[7],row[8],s*row[9])
	for row in [[-27.8,55.31,5.11,9.712],[-.41,52.,4.95,13.28],[26.99,53.26,6.249,14.318]]:
		var x=s*row[1]
		var len0=row[3]
		box(Vector3(x,17.976,row[0]),Vector3(row[2],1.456,len0),"t_vein")
		for k in 8:
			box(Vector3(x,18.712,row[0]+len0*(k-3.5)/8.835),Vector3(row[2]-.139,.379,.425),"t_lode" if k%4==1 else "t_seam",0.,0)
	# Structural fingers over the street shoulders reach into the outer clusters.
	for row in [[89.,-31.,55.,-25.,11.73],[86.,34.,56.,27.,13.2],[74.,64.,46.,35.,11.4]]:
		var start_v=Vector2(s*row[2],row[3])
		var end_v=Vector2(s*row[0],row[1])
		var n=(end_v-start_v).normalized().orthogonal()
		var tangent=end_v-start_v
		var width=row[4]
		var ends=PackedVector2Array([start_v-n*width,start_v+tangent*.42-n*width,start_v+tangent*.568-n*width*.562,end_v-n*width*.553,end_v+n*width*.42,start_v+tangent*.65+n*width*.47,start_v+tangent*.323+n*width*.951,start_v+n*width*.936])
		if row[0]==74. and s<0:continue
		var h=15.726+row[4]*.271
		keel_ledge(ends,h-3.667,h,"t_seam")
		for k in [-1.673,-.973,.837,1.488]:
			a_beam(start_v+n*k,end_v+n*k,h+.217,.512,.553,"t_vein" if k<0 else "t_clad",0)
	# Retain a view of the water through the narrow breaks between structural runs.
	var shelf=a_poly([s*15.774,23.794,s*26.492,17.469,s*38.525,27.579,s*33.377,39.938,s*18.284,42.381,s*15.774,38.753])
	keel_ledge(shelf,13.589,z0-5.27,"t_seam")

## The stepped arm roots follow the six axes of the scale drawing. Tall
## shell lobbies remain clear, as do all flight lanes in the centre.
func keel_branch(i:int,s:float):
	var k=2*i+int(s>0)
	var broad=i%2==0
	var reach:float=[258.,215.,197.,223.,254.,276.,231.,217.,262.,231.,227.,205.][k]
	var offset:float=[3.,-7.,-1.,2.,-4.,8.,2.,6.,-4.,6.,1.,-3.][k]
	var a=sector_angle(i)
	push(O,a)
	var l=12.271
	var r=55.764+offset
	var h=15.361+float(k%4)*1.213
	var x0=71.814+float(k%3)*4.28
	var base=a_poly([s*l,x0+18.,s*24.,x0,s*35.,x0,s*r,109.667,s*(r+6.),135.202,s*(r-4.),163.18,s*39.425,175.883,s*33.234,reach-16.,s*24.415,reach,s*(l+.29),reach-5.,s*(l+.29),reach-51.,s*l,reach-53.])
	# Recessed lip and horizontal baffles instead of another ring of towers.
	a_plate(base,9.73,7.584,"t_seam","t_vault")
	keel_rim(base,9.537,.593,"t_clad")
	keel_rim(base,7.891,.546,"t_vein")
	for j in [3,4,5,6,7,8,9,11]:
		var p=base[j]
		var q=base[(j+1)%base.size()]
		var n=int(p.distance_to(q)*.22)
		for u in n:
			var left=p.lerp(q,(u+.12)/n)
			var right=p.lerp(q,(u+.806)/n)
			a_beam(left,right,8.607,.136,.235,"t_forge" if (u+2*j)%7<2 else "t_slat",0)
	var apron=a_poly([s*14.773,91.336,s*21.39,x0+4.,s*34.,x0+4.,s*(r-5.),116.394,s*(r-2.),133.894,s*32.373,171.82,s*28.366,reach-32.,s*17.172,reach-27.,s*14.773,reach-43.3])
	a_plate(apron,h,9.36,"t_clad" if k%3 else "t_seam","t_seam")
	keel_rim(apron,h-.325,.787,"t_lode")
	for z in [124.12,147.13,165.42]:
		box(Vector3(s*24.911,h+.514,z),Vector3(19.442,1.157,14.75),"t_vein")
		for n in 7:
			box(Vector3(s*(16.77+n*2.683),h+1.662,z),Vector3(1.95,1.46,12.65),"t_clad" if n%3 else "t_seam")
	for line in range(5):
		var p=Vector2(s*(16.91+line*1.341),174.21)
		var q=Vector2(s*(18.91+line*1.183),reach-33.74)
		if q.y<=p.y:continue
		a_beam(p,q,h+.538,.937,1.226,"t_vein" if line%2 else "t_seam")
		a_beam(p,q,h+1.162,.135,.145,"t_lode" if line!=2 else "t_slat",0)
	for j in 2:
		var zz=reach-14.937 if j else 182.376
		if j>0 and zz-182.376<13.461:continue
		keel_buttress(s*(21.274 if j else 29.734),zz,7.607,10.462,s*(.089 if j else .215),8.173)
	# Structural fins continue the tapered inboard line onto each main pier.
	if broad:
		var width=8.722 if k%3==0 else 6.613
		var d0=minf(reach-46.,185.43)
		keel_blade(21.32*s,d0,-.033*s,h-.671,width,12.597,36.867+offset*1.251,"t_seam",s)
		keel_blade(26.46*s,d0-1.379,-.033*s,h-.811,width*.528,9.117,21.844+offset*.452,"t_clad",-s)
	pop()

# Outboard end of the southeast lobe. Four broad raked plates are visible
# against the water.
func keel_dock_head():
	start("Southeast outer vanes",O,sector_angle(0))
	var scale_h=[.882,1.,.947,1.058]
	for j in 4:
		var p=[Vector2(97.17,703.42),Vector2(144.18,700.18),Vector2(128.827,642.52),Vector2(186.88,641.54)][j]
		var turn=(.071 if j%2==0 else -.038)-.274
		var h=scale_h[j]*55.36
		var w=11.56 if j%2==0 else 14.873
		var d=16.36 if j%2==0 else 18.27
		push(Vector3(p.x,0.,p.y),turn)
		barrier(O,2.*w,2.*d,0.,false,h)
		var ring=a_poly([-w+2.27,-d,w-2.27,-d,w,-d+2.27,w,d-3.313,w-3.313,d,-w+3.313,d,-w,d-3.313,-w,-d+2.27])
		var previous=ring
		var y0=-.396
		var edge=1. if j%2==0 else -1.
		for k in [[.059,.993],[.072,.921],[.407,.701],[.422,.674],[.677,.611],[.716,.537],[.944,.438],[.966,.463],[1.,.43]]:
			var y1=h*k[0]
			var u=k[1]
			var target=PackedVector2Array()
			for v in ring:
				target.append(Vector2(v.x*u+edge*(1.-u)*1.73,v.y*(.414+u*.543)-(1.-u)*4.312))
			var face_mat="t_ivory" if j%2!=0 else "t_clad"
			var rim="t_lode" if y1>h*.7 else "t_seam"
			var skin=["t_seam",rim,"t_clad",rim,face_mat,"t_lode",face_mat,rim]
			if y1-y0<h*.051:skin=["t_vein" if y1<h*.9 else "t_lode"]
			t_sweep(previous,target,y0,y1,skin)
			previous=target
			y0=y1
		a_plate(previous,h+.035,h,"t_lode")
		# Recessed cap and narrow metallic seams. These are solid fins.
		box(Vector3(edge*1.028,h+.225,-2.811),Vector3(w*.719,.499,d*.94),"t_seam")
		for m in 5:
			box(Vector3(edge*1.028,h+.566,-2.811+(m-2)*d*.167),Vector3(w*.648,.27,d*.098),"t_clad",0.,0)
		for x0 in [-.345,.345]:
			var t=Vector3(w*x0,h*.093,d*.882)
			var q=Vector3(w*x0*.921+edge*.348,h*.398,d*.719)
			stick(t,q,.833,.794,"t_vein")
		pop()
	for side in [0,1]:
		var x1=97.17+47.01*side
		var x2=128.827+58.053*side
		var src=Vector2(x1,703.42-3.24*side)
		var dest=Vector2(x2,642.52-.98*side)
		for lev in [11.75,13.74,15.716]:
			a_beam(src,dest,lev,5.218,1.996,"t_clad" if lev!=13.74 else "t_seam")
		a_beam(src,dest,16.932,4.631,.676,"t_lode",0)
		a_beam(src,dest,10.794,5.401,.083,"t_forge",0)
	a_flush()

func build_keel():
	cutting=true
	start("Central spire undercroft")
	keel_approach()
	for side in [-1.,1.]:keel_flank(side)
	a_flush()
	start("Pier root plating")
	for i in 6:
		for s in [-1.,1.]:keel_branch(i,s)
	a_flush()
	cutting=false
	cut_cells.clear()
	keel_dock_head()
