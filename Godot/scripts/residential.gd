extends "res://scripts/wing_assets.gd"
# Southwest. Low metal chairs, linen covers and a wall of coloured glazing face the sea.
func cafe_window(z:float,w:float,h:float):
	push(Vector3(0.,0.,z))
	var ht=h*.746
	var width=w*.194
	var n=8
	for j in n:
		var x=((j+.5)/n-.5)*width
		var top=ht-absf(x)*.306
		box(Vector3(x,top*.5,.018),Vector3(width/n-.028,top,.067),"aqua",0.,0)
		box(Vector3(x-width/n*.5,top*.5,.061),Vector3(.043,top,.071),"ebony",0.,4)
		box(Vector3(x,top-.037,.061),Vector3(width/n+.05,.072,.076),"steel",Basis(Z,.297 if x<0. else -.297))
		for y in range(1,int(top)):
			box(Vector3(x,y,.074),Vector3(width/n,.037,.043),"steel",0.,4)
	for side in [-1.,1.]:
		var x=side*width*.505
		post(X*x,.226,h,"steel")
		rib_lamp(Vector3(x,0.,.176),h*.631,.135,"ice",false)
	light(Vector3(0.,3.,.511),"70ffdb",7.149,7.5)
	pop()
func refectory(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	cafe_window(-d+.923,lot.w,lot.h)
	disk(Y*.018,6.901,.021,"wood",64,0.,0)
	for r in [6.413,6.523,4.01,3.962]:torus(Y*.025,r,.017,"gunmetal",0.,0,96)
	for s in [-1.,1.]:
		coach(Vector3(2.16*s,0.,-d+2.231),0.,"linen",4)
		coach(Vector3(4.956*s,0.,-d+2.487),-.564*s,"linen",2)
		table(Vector3(2.167*s,0.,-d+3.984),2.127,.92,0.,.423,"steel")
		mug(Vector3(2.403*s,.425,-d+3.857))
		foliage(Vector3(6.424*s,0.,-d+1.746),.562)
		for j in 3:
			for k in 2:
				var x=(3.289+k*4.071)*s
				var z=-3.65+j*4.418
				arc_table(Vector3(x,0.,z),2.526,1.338,2,0.,true)
		for j in 4:
			var z=-5.848+3.686*j
			arc_table(Vector3((w-2.776)*s,0.,z),2.541,1.259,2,s*PI*.5,true)
		for z in [-6.275,1.528,6.841]:
			rib_lamp(Vector3(10.551*s,0.,z),2.631)
			light(Vector3(10.554*s,2.115,z),"ffda97",2.661,5.48)
	# Hot pass and service counter.
	var x=11.794
	for j in 8:
		var z=-4.612+j*1.173
		slab(Vector3(x,.455,z),Vector3(1.035,.873,1.158),"oxide")
		slab(Vector3(x,.915,z),Vector3(1.186,.096,1.166),"silver")
		slab(Vector3(x,.964,z),Vector3(.729,.032,.942),"steel")
		if j%3==0:
			for k in 7:disk(Vector3(x,1.+k*.036,z),.237,.043,"ivory",16,0.,2)
		else:
			for k in 8:
				ball(Vector3(x-.162+k%2*.281,1.045,z-.32+.202*floor(k*.5)),Vector3(.216,.182,.191),["tangerine","leaf","red","gold"][posmod(j+k,4)],.43*k,2)
		if j%2==0:rod(Vector3(x+.319,.912,z),Vector3(x+.319,1.76,z),.037,"alloy")
	barrier(Vector3(x,0.,-.496),1.242,9.473,0.,false,1.855)
	box(Vector3(x,1.79,-.496),Vector3(1.113,.132,9.495),"steel")
	box(Vector3(x-.281,1.701,-.496),Vector3(.051,.051,9.26),"honey",0.,0)
	box(Vector3(x+.304,1.406,-.496),Vector3(.043,.728,9.19),"glass",0.,0)
	for s in [-1.,1.]:
		tie_light(lot.id,Vector3(x-.156,1.537,s*2.504),"ffc488",3.273,3.682)
	instrument_station(lot,Vector3(x,0.,5.858),-PI*.28,"Switch the serving lamps","Hot counter illuminated","Night service",true)
	for j in 3:
		var z=-4.+4.*j
		coach(Vector3(-11.368,0.,z),PI*.5,"navy",3)
		table(Vector3(-9.885,0.,z),1.518,.67,PI*.5,.544,"wood")
		mug(Vector3(-9.87,.546,z+.441))
func archive_floor(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var study=lot.id=="study"
	for s in [-1.,1.]:
		for j in 3:
			var x=(3.614+j*(w-6.78)*.495)*s
			server_shelf(Vector3(x,0.,-d+1.269),0.,minf((w-6.876)*.466,3.052),0 if study or j<2 else 2,6)
			var z=-1.922+j*2.341
			server_shelf(Vector3(s*(w-1.182),0.,z),-s*PI*.5,2.187,0 if j!=1 else 1,5)
		rib_lamp(Vector3(2.01*s,0.,-d+1.311),2.587)
		for j in 2:
			study_desk(Vector3(s*w*.644,0.,-2.272+4.136*j),-PI*.5*s,1)
			study_desk(Vector3(s*w*.34,0.,-2.026+3.975*j),.0,j)
			box(Vector3(s*w*.534,1.114,-2.131+j*4.16),Vector3(.068,2.223,3.43),"tint",0.,0)
			barrier(Vector3(s*w*.534,0.,-2.131+j*4.16),.125,3.419)
	if study:
		coach(Vector3(0.,0.,-d+1.85),0.,"hide",3)
		table(Vector3(0.,0.,-d+3.274),1.94,.71,0.,.424,"wood")
		bookstack(Vector3(.39,.431,-d+3.276),3,.311)
		terminal(Vector3(-3.749,0.,d-2.464),.72*PI,"archive","Read an archive entry")
	else:
		wall_screen(Vector3(0.,0.,-d+1.15))
		terminal(Vector3(0.,0.,-d+4.037),0.,"archive","Open the translation records",2.27,"ice")
		for j in 6:
			slab(Vector3(0.,3.31+j*.544,-d+.968),Vector3(4.093,.417,.096),"brass")
			marks(Vector3(0.,3.352+j*.544,-d+1.057),.206,11,j,"ice" if j%2 else "honey")
# Visitor quarters. The paired reveals, plain platform,
# low pale cabinet and pin lights set the look. The repeated plan is inferred.
func visitor_room(x:float,side:float):
	if not mats.has("visitor_jade"):
		surface("visitor_jade","calcite","426560",3.81,2.36,.416,.58,.142,.086,.93)
		surface("guest_timber","burl","573d39",2.627,9.164,.66,.476,.093,.14,.682)
	push(Vector3(x,0.,-9.31))
	var trim="alloy"
	# The two windows share the exterior glazing behind the reveal.
	for sign0 in [-1.,1.]:
		var cx=sign0*.919
		box(Vector3(sign0*1.861,1.824,0.),Vector3(.746,3.648,.164),"visitor_jade")
		box(Vector3(cx,.313,0.),Vector3(1.147,.626,.164),"visitor_jade")
		box(Vector3(cx,3.382,0.),Vector3(1.147,.54,.164),"visitor_jade")
		for wing in [-1.,1.]:
			var sx=cx+wing*.553
			box(Vector3(sx,1.883,.009),Vector3(.086,2.545,.218),trim)
			stick(Vector3(sx,.985,.114),Vector3(cx+wing*.195,.654,.114),.088,.112,trim)
			stick(Vector3(sx,2.862,.114),Vector3(cx+wing*.26,3.094,.114),.074,.112,trim)
		for y in [.635,1.391,3.106]:
			box(Vector3(cx,y,.026),Vector3(1.124,.071,.213),trim)
	box(Y*1.825,Vector3(.739,3.65,.164),"visitor_jade")
	barrier(O,4.48,.18,0.,false,3.66)
	for col in [0.,1.69,-1.69]:
		box(Vector3(col,1.78,.126),Vector3(.187,3.559,.171),"ebony")
		for slot in 18:
			var y=.359+slot*.173
			if slot in [4,5,11,12]:continue
			box(Vector3(col,y,.218),Vector3(.106,.036,.019),"mint",0.,2)
	# A separate ceiling and a short return screen the bed from the hall.
	slab(Vector3(0.,3.687,4.147),Vector3(4.542,.17,8.461),"gunmetal")
	for s in [-1.,1.]:
		if s==side or absf(x)<5.:
			slab(Vector3(s*2.269,1.817,4.133),Vector3(.134,3.634,8.396),"visitor_jade")
			barrier(Vector3(s*2.269,0.,4.133),.143,8.396,0.,false,3.64)
	for edge in [[-1.08,2.382],[1.994,.55]]:
		var doorpost=Vector3(edge[0],0.,8.273)
		slab(doorpost+Y*1.805,Vector3(edge[1],3.61,.168),"visitor_jade")
		barrier(doorpost,edge[1],.184,0.,false,3.61)
	box(Vector3(.916,3.178,8.273),Vector3(1.635,.873,.166),"bronze")
	for jamb in [.094,1.74]:
		box(Vector3(jamb,1.374,8.281),Vector3(.094,2.748,.298),"steel")
		for k in 10:box(Vector3(jamb,.689+.151*k,8.439),Vector3(.063,.034,.025),"honey",0.,2)
	stick(Vector3(-1.85,3.565,5.2),Vector3(1.85,3.565,5.2),.078,.051,"honey",0)
	# Inset amber transom behind the door frame, dark rails and a shared cornice.
	for z in [8.168,8.384]:
		box(Vector3(.918,3.166,z),Vector3(1.52,.608,.083),"steel",0.,4)
		for j in 6:
			box(Vector3(.379+.216*j,3.166,z),Vector3(.158,.429,.094),"amberglass",0.,4)
			box(Vector3(.379+.216*j,3.166,z),Vector3(.048,.327,.098),"honey",0.,4)
	for h in [.132,3.476]:
		for s in [-1.,1.]:
			box(Vector3(2.161*s,h,4.16),Vector3(.109,.201,8.27),"steel")
			box(Vector3(2.102*s,h,4.16),Vector3(.021,.027,8.27),"bronze",0.,4)
	box(Vector3(0.,3.704,8.35),Vector3(4.538,.241,.537),"steel")
	box(Vector3(0.,3.579,8.47),Vector3(4.538,.038,.098),"honey",0.,4)
	box(Vector3(0.,3.865,8.311),Vector3(4.538,.099,.362),"bronze")
	for s in [-1.,1.]:
		var u=s*2.116
		box(Vector3(u,1.815,8.416),Vector3(.223,3.538,.201),"steel")
		for i in 4:
			var h=.682+.751*i
			box(Vector3(u,h,8.523),Vector3(.139,.671,.033),"bronze",0.,4)
		stick(Vector3(u,2.97,8.484),Vector3(u-s*.608,3.561,8.484),.114,.102,"alloy",0)
	# Timber deck, a shallow writing recess and an upright bank of slot lights.
	box(Vector3(0.,.021,4.126),Vector3(4.408,.025,8.141),"guest_timber",0.,0)
	for s in [-1.,1.]:
		for z in [2.647,6.825]:
			var u=s*2.146
			box(Vector3(u,1.79,z),Vector3(.13,3.319,.206),"steel")
			for i in 14:
				if i in [4,9]:continue
				box(Vector3(u-s*.069,.487+.198*i,z),Vector3(.019,.048,.124),"mint",0.,2)
	for k in 3:
		var h=1.767+k*.427
		box(Vector3(-2.016,h,4.658),Vector3(.396,.06,1.913),"guest_timber",0.,4)
		box(Vector3(-1.819,h,4.658),Vector3(.026,.052,1.924),"bronze",0.,4)
	bookstack(Vector3(-1.993,1.803,4.637),3,.06)
	# The foot is clear of the wall, with the pillow at the cabinet end.
	push(Vector3(-.528,0.,1.143))
	barrier(O,2.474,1.467,0.,false,.72)
	shade(O,3.015,2.21)
	for s in [-1.,1.]:
		for corner in [-1.,1.]:
			box(Vector3(corner*1.109,.131,s*.596),Vector3(.065,.241,.065),"steel")
	slab(Y*.321,Vector3(2.464,.232,1.445),"ivory")
	pad(Y*.528,Vector3(2.433,.186,1.406),"linen")
	pad(Vector3(.901,.693,-.011),Vector3(.533,.173,.887),"linen",Basis(Z,.116))
	pop()
	var cab=Vector3(1.529,0.,1.351)
	slab(cab+Y*.37,Vector3(1.239,.72,1.807),"ivory")
	barrier(cab,1.246,1.812,0.,false,.75)
	for h in [.26,.491]:box(cab+Vector3(-.624,h,0.),Vector3(.014,.014,1.713),"steel",0.,4)
	var base=cab+Vector3(-.269,.734,.264)
	disk(base+Y*.022,.139,.044,"steel",12)
	var bend=base+Vector3(.021,.47,0.)
	var tip=base+Vector3(-.199,.532,0.)
	rod(base,bend,.018,"alloy",0,8)
	rod(bend,tip,.021,"alloy",0,8)
	taper(tip,.111,.045,.115,"steel",10)
	disk(tip-Y*.057,.092,.009,"honey",10,0.,0)
	bookstack(cab+Vector3(.142,.734,-.35),2,.14)
	light(tip-Y*.095,"ffeccd",.52,2.33)
	# Short wall return and writing desk.
	study_desk(Vector3(-1.521,0.,4.791),PI*.5)
	slab(Vector3(.23,.05,4.23),Vector3(1.474,.028,3.598),"navy",0.,0)
	for k in 6:
		var at=Vector3(2.164,1.606,.62+.398*k)
		box(at,Vector3(.061,3.193,.359),"oxide")
		for j in 5:
			box(at+Vector3(-.044,(j-2)*.6,0.),Vector3(.037,.491,.275),"ebony",0.,4)
	pop()

func sleeping_hall(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var n=3 if lot.id=="suite" else 2
	var spacing=(w-3.271)/n
	for side in [-1.,1.]:
		for j in n:
			if lot.id=="guest":
				visitor_room((4.386+4.538*j)*side,side)
				continue
			var x=(1.961+spacing*(j+.5))*side
			push(Vector3(x,0.,-d+3.472))
			hammock(j+(1 if side>0. else 4))
			box(Vector3(0.,1.601,-2.157),Vector3(3.484,3.101,.121),"oxide")
			barrier(-Z*2.151,3.481,.181)
			for col in 7:
				var xx0=(col-3)*.461
				pad(Vector3(xx0,1.93,-2.037),Vector3(.483,2.392,.113+sin(float(col))*.074),"quilt" if side>0. else "linen",0.,4)
			var wall=(spacing-.134)*.5
			slab(Vector3(-wall,1.806,1.567),Vector3(.181,3.621,7.796),"steel")
			barrier(Vector3(-wall,0.,1.589),.214,7.754)
			for m in 7:box(Vector3(-wall+.122,.68+.414*m,1.564),Vector3(.066,.082,7.615),"wood",0.,2)
			slab(Vector3(wall,1.793,1.56),Vector3(.165,3.607,7.778),"oxide")
			barrier(Vector3(wall,0.,1.568),.176,7.742)
			rib_lamp(Vector3(wall-.152,0.,4.977),2.568,.072,"honey")
			study_desk(Vector3(wall-.93,0.,3.141),-PI*.5)
			if spacing>5.:foliage(Vector3(-wall+.627,0.,3.539),.335)
			slab(Vector3(0.,.045,2.624),Vector3(1.35,.043,2.291),"navy" if j%2 else "red",0.,0)
			pop()
		coach(Vector3(w*.422*side,0.,d-3.417),PI,"linen",4)
		table(Vector3(w*.433*side,0.,d-4.711),2.17,.989,0.,.382)
		mug(Vector3(w*.45*side,.384,d-4.677))
		bookstack(Vector3(w*.422*side-.433,.384,d-4.672),2,.317)
		server_shelf(Vector3((w-1.538)*side,0.,d-5.276),-PI*.5*side,2.88,0,4)
		foliage(Vector3((w-2.645)*side,0.,d-3.166),.484)
		tie_light(lot.id,Vector3(w*.439*side,3.17,-d+4.),"ffc67e",7.17,9.76)
	instrument_station(lot,Vector3(0.,0.,-d+2.054),0.,"Switch berth lighting","Cabin lights on","Sleep cycle",true)
func weights(p:Vector3,a:float):
	push(p,a)
	shade(O,4.45,2.11)
	barrier(O,3.139,1.091,0.,false,1.388)
	for s in [-1.,1.]:
		slab(Vector3(s*1.249,.064,0.),Vector3(.161,.121,.967),"charcoal")
		stick(Vector3(s*1.249,.072,.271),Vector3(s*1.249,1.261,-.227),.115,.132,"steel")
	for j in 3:
		var ctr=Vector3(0.,.371+j*.411,.289-.161*j)
		slab(ctr,Vector3(3.058,.093,.377),"alloy")
		for k in 6:
			var v=ctr+Vector3((k-2.5)*.493,.172,0.)
			rod(v-X*.182,v+X*.182,.029,"silver",2)
			for s in [-1.,1.]:disk(v+X*s*.132,.131-j*.015,.078,"rubber",8,Basis(Z,PI*.5),2)
	pop()
func exercise(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var gym=lot.id=="gym"
	for s in [-1.,1.]:
		for j in 2:
			var x=s*(4.15+j*5.076)
			weights(Vector3(x,0.,-d+1.424),0.)
			station_mat(Vector3(x,0.,.891),3.912,5.71,"navy" if gym else "hide")
			if gym and j==0:
				slab(Vector3(x,.329,.211),Vector3(.251,.567,2.417),"steel")
				pad(Vector3(x,.617,.211),Vector3(.617,.158,2.484),"red")
				barrier(Vector3(x,0.,.15),2.27,2.499,0.,false,1.62)
				for k in [-1.,1.]:
					var v=Vector3(x+k*.674,0.,-.72)
					slab(v+Y*.771,Vector3(.123,1.56,.153),"steel")
					disk(v+Vector3(.181*k,1.407,0.),.312,.161,"rubber",24,Basis(Z,PI*.5))
				rod(Vector3(x-1.119,1.424,-.72),Vector3(x+1.119,1.424,-.72),.051,"silver")
			else:
				var z=.674
				var h=3.161
				rod(Vector3(x,h,z),Vector3(x,lot.h,z),.043,"alloy")
				round_stop(Vector3(x,0.,z),.594,3.497)
				mount(lot.id,"spar",Vector3(x,h,z))
				for a in [0.,PI*.6667,PI*1.3333]:
					rod(-Y*.016,face(a)*.259-Y*.797,.026,"steel")
				disk(-Y*1.545,.36,1.579,"red" if j else "hide",24)
				for n in [-1.,1.]:
					disk(-Y*(1.546+n*.69),.369,.175,"charcoal",24)
					disk(-Y*(1.546+n*.516),.362,.041,"linen",24,0.,4)
				end_child()
		for j in 2:
			var z=(j-.5)*4.474
			server_shelf(Vector3(s*(w-1.264),0.,z),-s*PI*.5,3.452,1,4)
			if not gym:
				for t in 6:
					var pt=Vector3(s*(w-2.731),0.,z+(t-2.5)*.257)
					rod(pt,pt+Vector3(-s*.381,2.064,.112),.053,"wood")
				slab(Vector3(s*(w-2.551),.177,z),Vector3(.742,.362,1.832),"bronze")
				barrier(Vector3(s*(w-2.551),0.,z),.765,1.912)
		if not gym:
			station_mat(Vector3(6.457*s,0.,6.761),9.47,4.693,"quilt")
			coach(Vector3(s*11.754,0.,6.772),-s*PI*.5,"navy",3)
	instrument_station(lot,Vector3(0.,0.,-d+2.47),0.,"Toggle sparring drill","Pendulum drill running","Training paused")
	wall_screen(Vector3(0.,0.,-d+1.026))
func station_mat(p:Vector3,w:float,d:float,color:String):
	pad(p+Y*.037,Vector3(w,.061,d),color,0.,0)
	for s in [-1.,1.]:
		box(p+Vector3(s*(w*.5-.128),.069,0.),Vector3(.049,.009,d-.241),"linen",0.,4)
		box(p+Vector3(0.,.069,s*(d*.5-.128)),Vector3(w-.242,.009,.049),"linen",0.,4)
