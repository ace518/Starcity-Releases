extends "res://scripts/sciences.gd"
# The communications, shield and expedition rooms use distinct physical instruments.
func radar_dish(p:Vector3,id:String,s:float):
	push(p)
	shade(O,3.5*s,3.5*s)
	round_stop(O,1.276*s,4.4*s)
	disk(Y*.144*s,1.27*s,.272*s,"steel",12)
	disk(Y*.283*s,1.19*s,.052*s,"azure",12,0.,0)
	taper(Y*.671*s,.897*s,.467*s,.723*s,"oxide",12)
	disk(Y*1.121*s,.696*s,.241*s,"alloy",12)
	mount(id,"sweep",Y*1.24*s)
	for k in [-1.,1.]:
		stick(Vector3(k*.39,0.,0)*s,Vector3(k*.588,1.409,0)*s,.181*s,.178*s,"bronze")
		disk(Vector3(k*.597,1.41,0.)*s,.221*s,.151*s,"silver",12,Basis(Z,PI*.5))
	push(Y*1.423*s,Basis(X,-.528))
	disk(O,.634*s,.191*s,"ebony",16,Basis(X,PI*.5))
	for j in 4:
		var r=(.322+j*.367)*s
		var z=pow(r/s,2.)*.19*s
		torus(Z*z,r,.041*s,"brass",Basis(X,PI*.5),1,32)
	for j in 20:
		var a=j*TAU/20.
		var v=Vector3(sin(a),cos(a),0.)
		stick(v*.208*s,v*1.445*s+Z*.404*s,.159*s,.082*s,"alloy",1,Z)
		push(v*.988*s+Z*.267*s,Basis(Z,-a)*Basis(X,.367))
		slab(O,Vector3(.285,1.037,.065)*s,"silver" if j%2 else "alloy",0.,4)
		pop()
		if j%5==0:rod(v*1.386*s+Z*.399*s,Z*1.129*s,.027*s,"steel",2)
	disk(Z*1.118*s,.117*s,.342*s,"brass",12,Basis(X,PI*.5))
	disk(Z*1.316*s,.097*s,.061*s,"ice",12,Basis(X,PI*.5),0)
	pop()
	end_child()
	pop()
func signals_hall(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var radar=lot.id=="radar"
	for s in [-1.,1.]:
		for j in 3:
			server_shelf(Vector3(s*(w-1.421),0.,(j-1)*4.631),-s*PI*.5,3.823,2,7)
			box(Vector3(s*(w-2.102),.13,(j-1)*4.631),Vector3(.128,.214,3.742),"bronze")
			wall_screen(Vector3(s*(3.432+j*3.466),0.,-d+1.164),0.,2.946)
		if radar:
			radar_dish(Vector3(s*6.521,0.,-3.919),lot.id,1.583)
			terminal(Vector3(s*6.51,0.,.195),.0)
			study_desk(Vector3(s*4.59,0.,5.21),-.361*s)
			study_desk(Vector3(s*8.46,0.,4.81),-.261*s)
		else:
			for j in 2:
				radar_dish(Vector3(s*(3.979+j*5.729),0.,-3.873),lot.id,1.221)
				terminal(Vector3(s*(3.832+j*5.46),0.,1.378),-.158*s)
				steel_chair(Vector3(s*(3.832+j*5.46),0.,2.631),PI)
			coach(Vector3(s*6.471,0.,6.204),PI,"navy",4)
	instrument_station(lot,Vector3(0.,0.,-3.464),.0,"Toggle antenna tracking","Tracking pass in progress","Antenna azimuth held",true)
	wall_screen(Vector3(0.,0.,-d+1.484),0.,2.867)
	if radar:starfield(Vector3(0.,3.053,-d+3.94),2.044,.274,119,"mint")
func depot(lot):
	var large=lot.id=="stores"
	var w=lot.w*.5
	var d=lot.d*.5
	var rows=4 if large else 2
	for s in [-1.,1.]:
		for j in rows:
			var x=(3.21+j*(w-7.119)/(rows-1))*s
			server_shelf(Vector3(x,0.,-d+1.198),0.,3.147 if large else 3.12,1,6 if large else 4)
			crate(Vector3(x,0.,-d+3.216),0.,1.114,"steel" if j%2 else "cargo",2 if large else 1)
			if large:
				for k in 3:
					var v=Vector3(x+s*.141,0.,.327+k*1.55)
					crate(v,PI,1.079,["steel","cargo","oxide"][posmod(j+k,3)],1+posmod(3*j+k,3))
					box(v+Vector3(s*1.154,.036,.0),Vector3(.086,.017,1.384),"tangerine",0.,0)
			else:
				study_desk(Vector3(x,0.,2.926),PI,j)
		for j in 2:
			server_shelf(Vector3(s*(w-1.321),0.,(j-.5)*4.652),-s*PI*.5,4.167,1 if large else 2,5)
		box(Vector3(s*2.124,.038,0.),Vector3(.084,.025,d*1.626),"bronze",0.,0)
	var at=Vector3(0.,0.,-d+3.219)
	# Store the test load in a guarded cradle, operable from the aisle.
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			var base=at+Vector3(s*1.267,0.,k*1.037)
			slab(base+Y*2.643,Vector3(.167,5.277,.163),"alloy")
			box(base+Y*2.361,Vector3(.047,4.479,.176),"sun",0.,4)
		slab(at+Vector3(0.,5.198,s*1.043),Vector3(2.761,.264,.238),"steel")
		slab(at+Vector3(s*1.259,5.128,0.),Vector3(.267,.287,2.143),"steel")
	barrier(at,2.77,2.34,0.,false,5.321)
	for s in [-1.,1.]:
		barrier(at+Z*s*1.076,2.472,.157,0.,false,1.164)
		box(at+Vector3(0.,.594,s*1.067),Vector3(2.392,1.164,.039),"glass",0.,0)
		box(at+Vector3(0.,1.153,s*1.071),Vector3(2.461,.063,.109),"brass")
	mount(lot.id,"hoist",at)
	slab(Y*.131,Vector3(2.391,.196,1.891),"steel")
	crate(Y*.23,0.,1.277,"oxide",1 if not large else 2)
	end_child()
	instrument_station(lot,Vector3(0.,0.,-d+5.844),.0,"Raise or lower the freight cradle","Cradle raised","Cradle at deck level")
func tactical_drone(p:Vector3,a:float,size_var=1.):
	push(p,a)
	var f=size_var
	ball(Vector3(0.,0.,-.16)*f,Vector3(.451,.48,.695)*f,"gold")
	ball(Vector3(0.,0.,-.396)*f,Vector3(.333,.346,.323)*f,"sun",0.,0)
	for j in 7:
		var v=Vector3(sin(j*TAU/7.),cos(j*TAU/7.),0.)
		var prev=(v*.191-Z*.156)*f
		for k in 4:
			var r=.199+.048*sin(.7*j+k*.71)
			var at=(v*r+Z*(.079+k*.231))*f
			rod(prev,at,(.053-.01*k)*f,"brass",1)
			prev=at
		ball(prev,Vector3(.031,.031,.073)*f,"honey",0.,2)
	pop()
func drone_hall(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	for s in [-1.,1.]:
		for j in 2:
			var x=s*(3.583+j*4.462)
			var z=-d+2.126
			push(Vector3(x,0.,z))
			barrier(O,3.322,1.736,0.,false,3.44)
			for k in [-1.,1.]:slab(Vector3(k*1.598,1.671,0.),Vector3(.171,3.312,1.693),"steel")
			for k in 5:
				var y=.118+k*.789
				slab(Y*y,Vector3(3.21,.089,1.696),"oxide")
				box(Vector3(0.,y,.856),Vector3(3.,.037,.043),"honey" if k else "ice",0.,2)
				if k<4:
					for n in 4:
						slab(Vector3((n-1.5)*.744,y+.091,0.),Vector3(.473,.097,1.221),"ebony")
						tactical_drone(Vector3((n-1.5)*.744,y+.351,0.),PI,.915)
			pop()
			lab_bench(Vector3(x,0.,3.526),PI,2)
		server_shelf(Vector3(s*(w-1.682),0.,0.),-s*PI*.5,4.61,1,6)
	barrier(Vector3(.0,0.,-3.46),2.181,3.042,0.,false,3.21)
	prism(Vector3(0.,.346,-3.46),2.103,.719,3.053,.391,"steel")
	prism(Vector3(0.,.742,-3.46),1.847,.092,2.796,.352,"brass")
	mount(lot.id,"liftout",Vector3(0.,.841,-3.46))
	slab(O,Vector3(1.151,.145,2.373),"silver")
	disk(-Y*.595,.243,1.251,"steel",12)
	tactical_drone(Y*.514,PI,1.835)
	end_child()
	instrument_station(lot,Vector3(.0,0.,-.631),0.,"Move the inspection cradle","Drone inspection height","Cradle stowed")
func projector_table(p:Vector3,r:float,id:String,kind="stars"):
	push(p)
	shade(O,r*3.03,r*3.041)
	round_stop(O,r,1.171)
	disk(Y*.104,r*.928,.164,"steel",12)
	taper(Y*.436,r*.641,r*.803,.622,"oxide",12)
	taper(Y*.791,r*.728,r,.146,"brass",12)
	disk(Y*.912,r,.128,"ebony",12)
	disk(Y*.986,r*.903,.037,"tint",32,0.,0)
	torus(Y*.988,r*.849,.031,"azure",.0,0,48)
	for j in 12:
		push(face(j*PI/6.)*r*.888+Y*.861,j*PI/6.)
		box(O,Vector3(r*.292,.196,r*.183),"bronze")
		box(Y*.098,Vector3(r*.235,.025,r*.081),"honey",0.,0)
		pop()
	if kind=="stars":
		starfield(Y*(1.34+r),r*1.171,.29,264)
		light(Y*1.928,"7fbbff",2.891,6.77)
	else:
		# Six relief arms and a central peak are fixed. A shield envelope can be projected over them.
		for j in 6:
			push(Y*1.074,sector_angle(j))
			prism(Z*r*.458,r*.134,.133,r*.821,.096,"alloy")
			prism(Z*r*.687,r*.346,.188,r*.33,.111,"oxide")
			for n in 6:
				var h=.116+sin(j+n)*.077
				box(Vector3(cos(n)*r*.08,h*.5+.077,r*(.52+n*.054)),Vector3(.097,h,.098),"silver")
			pop()
		for j in 11:
			var h=.411+sin(j)*.181
			taper(face(j*.572)*r*.128+Y*(1.047+h*.5),.093,.057,h,"silver",6)
		taper(Y*1.598,.151,.051,1.194,"gold",8)
		mount(id,"pulse",Y*1.05)
		ball(O,Vector3(r*1.96,r*1.287,r*1.96),"mist",0.,0)
		for j in 5:
			var a=j*PI/5.
			torus(O,r*.915,.009,"dim",rot(a)*Basis(X,PI*.5),0,48)
		light(Y*1.311,"45caff",3.318,6.74)
		end_child()
	pop()
func watch_room(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var large=lot.id=="shield"
	var r=2.616 if large else 1.695
	# The shield room carries a suspended emitter array above its relief map.
	# The observation room has a lower, warm work canopy over its console bank.
	if large:
		var hub=Vector3(0.,5.18,-1.76)
		for j in 6:
			push(hub,sector_angle(j))
			var mid=Z*3.21
			slab(mid,Vector3(1.09,.463,1.243),"gunmetal")
			for s in [-1.,1.]:
				stick(mid+X*.41*s,mid+X*.41*s+Y*(lot.h-5.18)+Z*1.644,.182,.281,"aged_trim")
				stick(mid+X*.41*s,mid+X*.41*s-Y*.391-Z*.677,.11,.182,"silver")
			for i in 5:
				box(mid+Vector3((i-2)*.146,-.241,.04),Vector3(.088,.041,.865),"ice",0.,0)
			pop()
		for rad in [2.87,3.42]:
			torus(hub,rad,.114,"bronze",0.,1,48)
			torus(hub-Y*.109,rad,.027,"azure",0.,0,48)
		light(hub-Y*.496,"6fc5ff",4.13,7.32)
	else:
		for s in [-1.,1.]:
			slab(Vector3(s*6.33,3.92,-d+3.145),Vector3(10.887,.361,5.069),"gunmetal")
			for x in [2.18,6.318,10.456]:
				for z in [1.34,4.64]:
					rod(Vector3(s*x,4.,-d+z),Vector3(s*x,lot.h,-d+z),.086,"aged_trim")
				box(Vector3(s*x,3.708,-d+3.07),Vector3(1.921,.084,.276),"a_amber",0.,0)
			light(Vector3(s*6.318,3.566,-d+3.525),"ffc187",2.62,5.27)
	projector_table(Vector3(0.,0.,-1.76),r,lot.id,"shield")
	instrument_station(lot,Vector3(0.,0.,-1.036+r),0.,"Project city defence field","Envelope synchronized","Projection off",true)
	for s in [-1.,1.]:
		for j in (3 if large else 2):
			var x=(4.414+j*4.371)*s
			wall_screen(Vector3(x,0.,-d+1.239),0.,3.561)
			terminal(Vector3(x,0.,-d+4.137),0.,"sensor","Inspect shield readings",2.94,"violet")
			steel_chair(Vector3(x+.35*s,0.,-d+5.573),PI+.146)
			if large:
				server_shelf(Vector3((w-1.539)*s,0.,(j-1)*5.73),-s*PI*.5,4.704,2,7)
				arc_table(Vector3(x,0.,4.257),3.119,1.43,2)
		if not large:coach(Vector3(6.432*s,0.,2.677),PI,"navy",3)
		rib_lamp(Vector3(2.118*s,0.,-d+1.239),2.969)
	terminal(Vector3(0.,0.,-d+1.174),0.,"shield","Pulse the outer shield",2.314,"violet")
func research_pod(p:Vector3,a:float,id:String):
	push(p,a)
	barrier(O,3.551,3.231,0.,false,3.477)
	prism(Y*.197,3.447,.385,3.187,.476,"oxide")
	disk(Y*.419,1.348,.096,"copper",24)
	disk(Y*.553,1.169,.213,"steel",24)
	disk(Y*.693,.936,.104,"ice",24,0.,0)
	for side in [-1.,1.]:
		slab(Vector3(side*1.42,1.381,0.),Vector3(.172,2.347,.298),"silver")
		rod(Vector3(side*.614,2.327,0.),Vector3(side*1.391,2.327,0.),.167,"brass")
	mount(id,"impeller",Y*2.323,Basis(Y,PI*.5))
	ball(O,Vector3(1.531,1.514,1.489),"alloy")
	disk(Z*.686,.365,.266,"void",16,Basis(X,PI*.5))
	disk(Z*.826,.279,.023,"aqua",16,Basis(X,PI*.5),0)
	for i in 8:
		push(O,Basis(Z,i*PI*.25))
		box(Y*.747,Vector3(.217,.116,.531),"steel")
		box(Y*.809,Vector3(.063,.022,.379),"ice" if i%2 else "amber",0.,2)
		pop()
	end_child()
	pop()
func exploration(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	match lot.id:
		"library":archive_floor(lot)
		"probe":
			for s in [-1.,1.]:
				for j in 2:
					var x=(3.732+5.086*j)*s
					research_pod(Vector3(x,0.,-3.75),.0,lot.id)
					lab_bench(Vector3(x,0.,2.713),.0,2)
					server_shelf(Vector3(x,0.,-d+1.294),0.,3.902,1,4)
					server_shelf(Vector3(s*(w-1.236),0.,(j-.5)*5.62),-s*PI*.5,4.38,2,6)
			instrument_station(lot,Vector3(0.,0.,-2.858),.0,"Run the probe gimbals","Bearing test underway","Bearings held in position")
			wall_screen(Vector3(0.,0.,-d+1.216))
		"council":
			# Horseshoe-shaped chamber and two continuous observer benches.
			disk(Y*.037,7.869,.038,"wood",48,.0,0)
			for r in [2.,5.953,6.14,7.777]:torus(Y*.058,r,.021,"bronze",0.,0,64)
			for j in range(2,13):
				var a=TAU*j/14.
				push(face(a)*4.172+Y*.073,a+PI)
				table(O,1.647,1.013,0.,.781,"wood")
				stool(Vector3(0.,0.,-.991),.0,true,"hide")
				box(Vector3(0.,.796,.355),Vector3(1.481,.025,.048),"brass",.0,2)
				if j%3==0:bookstack(Vector3(.154,.781,.0),1,.121)
				else:mug(Vector3(-.415,.784,-.121))
				pop()
			projector_table(O,1.57,lot.id)
			for s in [-1.,1.]:
				wall_screen(Vector3(s*4.52,0.,-d+1.286),0.,4.364)
				for j in 3:
					coach(Vector3(s*11.34,0.,(j-1)*4.724),-s*PI*.5,"linen",4)
					coach(Vector3(s*14.562,0.,(j-1)*4.724),-s*PI*.5,"hide",4)
					rib_lamp(Vector3(s*9.871,0.,(j-1)*5.342),2.27)
				foliage(Vector3(s*8.232,0.,-d+1.648),.674)
			terminal(Vector3(0.,0.,2.31),.0,"chart","Cycle the council star chart",2.261,"ice")
		"mission","stellar2":
			var astro=lot.id=="stellar2"
			var r=3.851 if astro else 2.617
			projector_table(Vector3(0.,0.,-2.57),r,lot.id)
			terminal(Vector3(0.,0.,r-1.784),0.,"chart","Change plotted route",2.479)
			for s in [-1.,1.]:
				for j in 2:
					wall_screen(Vector3(s*(3.373+j*5.761),0.,-d+1.159),0.,3.988)
					if astro:
						var loc=Vector3(s*9.682,0.,(j-.5)*10.739)
						projector_table(loc,2.391,lot.id)
						terminal(loc+Z*3.139,.0)
					else:
						arc_table(Vector3(s*8.723,0.,(j-.51)*8.772),6.616,1.56,5)
						server_shelf(Vector3(s*(w-1.356),0.,(j-.5)*8.079),-s*PI*.5,4.881,0,5)
				coach(Vector3(s*4.506,0.,d-3.361),PI,"navy",3)
				terminal(Vector3(s*4.969,0.,-d+3.651),.0)
		"stellar":
			for s in [-1.,1.]:
				for j in 2:
					radar_dish(Vector3(s*12.894,0.,j*13.371-8.031),lot.id,2.158)
					terminal(Vector3(s*12.757,0.,j*13.371-3.312),.0)
					server_shelf(Vector3(s*(w-1.614),0.,-6.822+j*12.864),-s*PI*.5,5.814,2,6)
				projector_table(Vector3(s*6.736,0.,5.481),2.233,lot.id)
				study_desk(Vector3(s*6.992,0.,-9.872),-s*PI*.5)
				terminal(Vector3(s*6.788,0.,8.462),0.,"chart","Select stellar course")
			instrument_station(lot,Vector3(5.842,0.,-.123),-PI*.5,"Switch stellar tracking","Parallax survey started","Rotation suspended",true)
		"stars":
			projector_table(Vector3(-3.677,0.,-.174),1.921,lot.id)
			terminal(Vector3(-3.616,0.,2.487),0.,"chart","Set stellar course")
			study_desk(Vector3(4.231,0.,2.688),PI)
			push(Vector3(3.997,0.,-2.973),.421)
			for j in 3:
				rod(face(j*TAU/3.)*.874,Y*1.279,.053,"bronze")
			round_stop(O,.866,2.221)
			var axis=Vector3(0.,.36,-1.)
			rod(Y*1.519-axis*.511,Y*1.519+axis*1.612,.213,"alloy",1,12)
			rod(Y*1.519-axis*.793,Y*1.519,.109,"steel")
			for z in [.278,1.462]:rod(Y*1.519+axis*z,Y*1.519+axis*(z+.153),.282,"brass",1,12)
			site("scope",Y*1.519-axis*.761,"Use the telescope",.987,3.69)
			pop()
func technology_interior(lot):
	match lot.id:
		"post","stores":depot(lot)
		"com","radar":signals_hall(lot)
		"armory":drone_hall(lot)
		"shield","sentry":watch_room(lot)
		"training","gym":exercise(lot)
		"study":archive_floor(lot)
		"cafe":refectory(lot)
		"guest","suite":sleeping_hall(lot)
		_:exploration(lot)
