extends "res://scripts/flight_pier.gd"
# Research pier. The benches and tanks share a service aisle. The lift is always on the centreline.
func crown_tree(p:Vector3,h:float,species=0):
	plant_library()
	push(p)
	shade(O,h*.819,h*.847)
	round_stop(O,h*.23,h)
	taper(Y*h*.057,h*.175,h*.219,h*.116,"oxide",12)
	taper(Y*h*.116,h*.214,h*.226,h*.028,"brass",12)
	disk(Y*h*.128,h*.206,.091,"coal",16)
	var prev=Y*h*.089
	for i in 6:
		var a=i*2.164
		var joint=(Y*(.206+i*.096)+face(a)*.026)*h
		rod(prev,joint,h*(.036-i*.0047),"wood")
		var last=joint
		if i>=1:
			for j in 3:
				var end=last+(face(a+.43*j)*(.061+.033*sin(i*3.2))+Y*.045)*h
				rod(last,end,h*(.012-.0034*j),"wood",1,6)
				for k in 7:
					var size_var=h*rnd.randf_range(.129,.284)
					var b=rot(a+k*2.394)*Basis(X,rnd.randf_range(-.681,.23))
					shape("lance",end,Vector3(size_var*.31,size_var*.88,size_var),["frond","verdant","limeleaf"][posmod(k+i+species,3)],b,1)
				if (i+j)%3==1:
					for n in 4:ball(end+face(n*1.57)*h*.016,Vector3.ONE*h*.027,"tangerine" if species else "rose",0.,2)
				last=end
		prev=joint
	for i in 15:
		var a=i*2.4
		var size_var=h*rnd.randf_range(.066,.168)
		shape("lance",face(a)*h*.114+Y*h*.131,Vector3(size_var*.39,size_var,size_var),["limeleaf","frond"][i%2],rot(a)*Basis(X,.101),4)
	pop()
func water_tray(p:Vector3,a:float,id:String,crops:bool,flowers=false):
	push(p,a)
	shade(O,5.847,2.968)
	barrier(O,4.353,1.893,0.,false,2.131)
	prism(Y*.319,4.113,.62,1.695,.193,"steel")
	prism(Y*.679,4.286,.124,1.822,.234,"silver")
	prism(Y*.764,4.187,.096,1.734,.217,"aqua")
	for s in [-1.,1.]:
		box(Vector3(s*1.826,.871,0),Vector3(.104,.241,1.69),"bronze")
		if crops:
			rod(Vector3(1.884*s,.385,0),Vector3(1.884*s,2.429,0),.054,"alloy")
			stick(Vector3(1.884*s,1.795,0),Vector3(1.411*s,2.435,0.),.044,.065,"brass",2)
		else:
			var corner=Vector3(1.948*s,1.322,0)
			box(corner,Vector3(.063,1.257,1.637),"tint",0.,0)
			box(Vector3(0.,1.31,.795*s),Vector3(3.972,1.257,.053),"glass",0.,0)
			box(Vector3(0.,1.936,.795*s),Vector3(4.011,.063,.109),"silver")
			box(Vector3(1.959*s,1.936,0.),Vector3(.084,.063,1.654),"silver")
			for k in [-1.,1.]:box(corner+Z*k*.785,Vector3(.076,1.291,.091),"alloy")
	for k in range(9):
		var x=(k-4)*.371
		if crops:
			var pos=Vector3(x,.793,-.214 if k%2 else .223)
			foliage(pos,.25,true)
			if flowers:
				rod(pos,pos+Y*.882,.023,"leaf",2)
				for j in 5:
					ball(pos+Y*.882+face(j*1.256)*.083,Vector3(.148,.143,.232),"rose" if k%2 else "reef",j*1.256,2)
		else:
			var pos=Vector3(x,.829,-.273 if k%2 else .223)
			corallite(pos,Y,.365,2,"rose" if k%3 else "reef")
			ball(pos,Vector3(.414,.289,.467),"cliff",.41*k)
	if crops:
		slab(Y*2.435,Vector3(4.026,.138,.46),"alloy")
		mount(id,"light",Y*2.351)
		box(O,Vector3(3.946,.056,.361),"mint" if not flowers else "honey",0.,0)
		light(-Y*.323,"bcffd0" if not flowers else "ffeeae",3.8,3.417)
		end_child()
	else:
		mount(id,"tide",Y*1.251)
		box(O,Vector3(3.86,.047,1.534),"aqua",0.,0)
		for l in range(19):
			var x=-1.627+l*.178
			box(Vector3(x,.01,.11*sin(l)),Vector3(.039,.021,.219+.13*sin(x*2.97)),"mint" if l%3==0 else "ice",0.,2)
		end_child()
		light(Y*1.139,"44daff",2.341,4.18)
	pop()
func climate_device(id:String,p:Vector3,h:float):
	push(p)
	shade(O,4.52,4.52)
	round_stop(O,1.824,h)
	prism(Y*.136,3.213,.236,3.213,.851,"gunmetal")
	disk(Y*.373,1.391,.238,"oxide",12)
	disk(Y*.503,1.23,.063,"ice",24,0.,0)
	disk(Y*h*.5,.143,h,"silver",12)
	for j in 3:
		var v=face(j*TAU/3.)
		stick(v*1.15+Y*.51,Y*h*.72,.145,.166,"alloy")
		disk(Y*h*(.319+j*.157),.232,.142,"brass",12)
	mount(id,"rotor",Y*h)
	disk(O,.215,.483,"bronze",16)
	disk(Y*.259,.115,.15,"honey",12,0.,0)
	for j in 4:
		push(O,j*PI*.5)
		rod(O,Z*1.466,.054,"steel")
		taper(Z*1.411,.321,.143,.417,"silver",12,Basis(Z,PI*.5))
		disk(Z*1.411+X*.215,.126,.031,"void",12,Basis(Z,PI*.5),0)
		pop()
	end_child()
	pop()
func greenhouse(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	var marine=lot.id=="tidal"
	var greenhouse_floor=lot.id=="botany"
	for s in [-1.,1.]:
		if greenhouse_floor:
			for j in 3:
				crown_tree(Vector3(s*(w-3.236),0.,-d+3.535+j*7.196),6.676-j*.453,j%2)
				crown_tree(Vector3(4.73*s,0.,(j-1)*5.71),5.491+j*.566,(j+1)%2)
				water_tray(Vector3(9.628*s,0.,(j-1)*5.816),s*PI*.5,lot.id,true,j%2==1)
				coach(Vector3(s*6.147,0.,(j-1)*5.727),s*PI*.5,"hide",2)
		else:
			for j in 3:
				water_tray(Vector3(s*w*.521,0.,(j-1)*5.938),PI*.5,lot.id,not marine,j%2==0)
				lab_bench(Vector3(s*(w-2.19),0.,(j-1)*5.847),-s*PI*.5,0 if marine else 1)
			for j in 2:
				var pos=Vector3(s*4.172,0.,-3.809+7.187*j)
				if marine:
					push(pos)
					round_stop(O,1.292,4.244)
					disk(Y*.266,1.279,.515,"alloy",12)
					disk(Y*2.238,1.176,3.604,"tint",32,0.,0)
					disk(Y*.574,1.141,.216,"sand",24)
					disk(Y*4.013,1.226,.307,"oxide",24)
					disk(Y*3.871,1.196,.153,"ice",24,0.,0)
					for k in 4:
						var v=face(k*PI*.5)
						rod(v*1.183+Y*.48,v*1.183+Y*3.995,.04,"brass")
						corallite(v*.53+Y*.699,Y,.82,3,"rose" if j!=0 else "reef")
					light(Y*2.991,"60ecf9",4.061,4.633)
					var obj=site("specimen",Y*1.831,"Identify reef sample",1.361,4.129)
					obj["which"]=j+(2 if s==1. else 0)
					pop()
				else:
					crown_tree(pos,4.984,j)
	if marine:
		instrument_station(lot,Vector3(0.,0.,-d+3.51),0.,"Change tide in sample flumes","Rising tide","Receding tide")
		wall_screen(Vector3(0.,0.,-d+1.073))
	else:
		instrument_station(lot,Vector3(0.,0.,-d+3.116),0.,"Cycle greenhouse lamps","Growing lights on","Natural light only",true)
		lab_bench(Vector3(-4.786,0.,-d+1.718),.0,1)
		lab_bench(Vector3(4.786,0.,-d+1.718),.0,1)
func weather_lab(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	for s in [-1.,1.]:
		for j in 2:
			climate_device(lot.id,Vector3(s*(4.061+j*5.316),0.,-3.62),5.471+j*1.069)
			terminal(Vector3(s*(4.063+j*5.317),0.,-.497),.0)
			study_desk(Vector3(s*(4.072+j*5.307),0.,6.239),PI,j)
			server_shelf(Vector3(s*(w-1.091),0.,(j-.5)*7.945),-s*PI*.5,4.429,2,7)
			wall_screen(Vector3(s*(4.113+j*4.547),0.,-d+1.392),0.,3.57)
		coach(Vector3(s*7.418,0.,2.818),.0,"hide",4)
	instrument_station(lot,Vector3(0.,0.,-d+3.181),0.,"Start or stop wind calibration","Anemometer self-test","Calibration stopped",true)
	climate_device(lot.id,Vector3(0.,0.,-d+1.695),7.592)
func ward(lot):
	if not mats.has("sage"):surface("sage","twill","b4c3a2",1.05,1.0,.42,.91,0.,.62)
	var w=lot.w*.5
	var d=lot.d*.5
	for side in [-1.,1.]:
		for j in 3:
			var x=side*(3.971+j*3.464)
			var z=-d+3.85
			clinic_bed(Vector3(x,0.,z),j+1+(3 if side==1. else 0))
			# Scanning head travels in a ceiling cradle over each bed.
			var pole=Vector3(x,3.489,z)
			slab(pole,Vector3(.389,.162,3.294),"silver")
			for s in [-1.,1.]:
				rod(pole+Z*s*1.33,pole+Z*s*1.33+Y*(lot.h-pole.y),.043,"steel")
			mount(lot.id,"scanner",pole-Y*.141)
			slab(O,Vector3(1.623,.161,.342),"alloy")
			box(-Y*.095,Vector3(1.526,.037,.211),"mint",0.,0)
			box(-Y*1.118,Vector3(1.303,2.061,.016),"mist",0.,0)
			light(-Y*.528,"71eaff",2.304,2.912)
			end_child()
			var x1=x+side*1.537
			slab(Vector3(x1,3.293,z),Vector3(.09,.088,4.042),"silver")
			rod(Vector3(x1,0.,z-1.812),Vector3(x1,3.319,z-1.812),.043,"alloy")
			for k in 8:pad(Vector3(x1+sin(k*2.719)*.049,1.821,z-1.774+k*.291),Vector3(.107,2.879,.389),"quilt" if j%2 else "linen",sin(k*1.73)*.36,4)
			barrier(Vector3(x1,0.,z-.688),.184,2.682)
			bedside_cabinet(Vector3(x+side*1.1,0.,z-1.13),j)
			monitor_stand(Vector3(x-side*1.02,0.,z-.95),side*.42)
			# Carts wait at the foot of the outer beds, clear of both side aisles.
			if j!=1:service_cart(Vector3(x,0.,z+2.15),j)
		for j in 3:ward_bay(Vector3(side*(3.971+j*3.464),0.,-d+.72),3.04,j)
		for j in 4:lamp_pier(Vector3(side*(2.239+j*3.464),0.,-d+.76))
		barrier(Vector3(side*7.435,0.,-d+.74),10.86,.46,0.,false,3.3)
		lab_bench(Vector3(8.783*side,0.,2.944),PI)
		coach(Vector3(4.926*side,0.,4.367),PI,"linen",3)
		server_shelf(Vector3((w-1.377)*side,0.,1.251),-side*PI*.5,3.425,1,4)
	instrument_station(lot,Vector3(0.,0.,-d+3.123),0.,"Run or pause bed diagnostics","Scanning six medical beds","Diagnostic beams suspended")
	wall_screen(Vector3(0.,0.,-d+1.188))

## Teal panel in a red-brown wood grid with a fine venetian blind.
func ward_bay(p:Vector3,width:float,j:int):
	push(p)
	slab(Y*1.62,Vector3(width,3.24,.1),"verdigris")
	for y in [.09,1.18,3.2]:box(Vector3(0.,y,.07),Vector3(width,.11,.05),"hide",0.,0)
	for x in [-.5,-.17,.17,.5]:box(Vector3(x*(width-.1),1.62,.07),Vector3(.09,3.24,.045),"hide",0.,0)
	# one slanted member per bay, mirrored between neighbours
	var t=-1. if j%2 else 1.
	stick(Vector3(-t*width*.47,.14,.075),Vector3(-t*width*.19,1.14,.075),.08,.035,"hide",0)
	var bw=width*.34-.14
	box(Vector3(0.,2.19,.062),Vector3(bw,1.66,.02),"standby",0.,0)
	for k in 17:box(Vector3(0.,1.43+k*.093,.09),Vector3(bw,.034,.038),"silver",Basis(X,.38),0)
	slab(Vector3(0.,3.05,.1),Vector3(bw+.09,.1,.11),"alloy")
	for s in [-1.,1.]:box(Vector3(s*bw*.3,2.2,.115),Vector3(.012,1.66,.008),"ivory",0.,0)
	pop()

## Ribbed pier of stacked blocks with a column of short lamp bars.
func lamp_pier(p:Vector3):
	push(p)
	for k in 7:
		slab(Vector3(0.,.24+k*.47,0.),Vector3(.42,.43,.34),"gunmetal")
		box(Vector3(0.,.475+k*.47,0.),Vector3(.3,.04,.25),"bronze",0.,0)
	box(Vector3(0.,1.95,.18),Vector3(.2,2.32,.03),"ebony",0.,0)
	for k in 14:box(Vector3(0.,.9+k*.162,.205),Vector3(.15,.048,.028),"honey",0.,0)
	pop()

## Articulated bed: dark frame, raised back, sage linen folded back, rails at both
## sides and raised steel ends. Collider is the one hospital_bed() used.
func clinic_bed(p:Vector3,number:int):
	push(p)
	shade(O,2.43,3.92)
	barrier(O,1.427,2.981,0.,false,1.41)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			disk(Vector3(s*.5,.11,k*1.13),.11,.08,"rubber",12,Basis(Z,PI*.5))
			rod(Vector3(s*.5,.12,k*1.13),Vector3(s*.5,.33,k*1.13),.036,"alloy")
		slab(Vector3(s*.5,.35,0.),Vector3(.09,.09,2.36),"steel")
		stick(Vector3(s*.42,.37,-.72),Vector3(s*.42,.66,.18),.07,.07,"alloy")
		stick(Vector3(s*.42,.37,.82),Vector3(s*.42,.66,-.08),.07,.07,"alloy")
	# seat and leg sections of the deck, then the raised back
	slab(Vector3(0.,.7,.43),Vector3(1.22,.12,1.86),"steel")
	pad(Vector3(0.,.86,.43),Vector3(1.15,.2,1.82),"sage")
	var back=Basis(X,.46)
	var hinge=Vector3(0.,.76,-.5)
	slab(hinge+back*Vector3(0.,-.06,-.44),Vector3(1.22,.1,.94),"steel",back)
	pad(hinge+back*Vector3(0.,.09,-.44),Vector3(1.15,.19,.92),"sage",back)
	pad(hinge+back*Vector3(0.,.25,-.6),Vector3(.82,.14,.44),"linen",back)
	# blanket with its top edge folded back
	pad(Vector3(0.,.99,.55),Vector3(1.19,.09,1.56),"sage")
	pad(Vector3(0.,1.045,-.18),Vector3(1.21,.07,.24),"linen")
	pad(Vector3(0.,1.02,.98),Vector3(.86,.07,.66),"sage")
	for s in [-1.,1.]:
		for y in [1.22,1.05]:rod(Vector3(s*.66,y,-.62),Vector3(s*.66,y,.72),.028 if y>1.1 else .018,"silver")
		for k in 5:rod(Vector3(s*.66,.72,-.62+k*.335),Vector3(s*.66,1.22,-.62+k*.335),.021,"silver")
		for e in [-1.,1.]:rod(Vector3(s*.64,.4,e*1.38),Vector3(s*.64,1.34 if e<0. else 1.17,e*1.38),.033,"silver")
	for e in [-1.,1.]:
		var top=1.34 if e<0. else 1.17
		for y in [top,top-.22]:rod(Vector3(-.64,y,e*1.38),Vector3(.64,y,e*1.38),.03,"silver")
		slab(Vector3(0.,.75,e*1.38),Vector3(1.24,.26,.07),"steel")
	# blue bedside instruments behind the pillow
	box(Vector3(-.32,1.5,-1.34),Vector3(.3,.17,.07),"ebony",0.,0)
	for k in 3:box(Vector3(-.4+k*.08,1.51,-1.3),Vector3(.045,.045,.012),"azure",0.,0)
	rod(Vector3(-.32,1.34,-1.38),Vector3(-.32,1.43,-1.38),.016,"silver")
	# drip stand
	rod(Vector3(.6,.4,-1.27),Vector3(.6,2.3,-1.27),.024,"silver")
	rod(Vector3(.6,2.3,-1.27),Vector3(.36,2.3,-1.27),.018,"silver")
	pad(Vector3(.39,2.04,-1.27),Vector3(.18,.36,.11),"aqua",0.,0)
	rod(Vector3(.4,1.86,-1.27),Vector3(.5,1.1,-.8),.009,"ivory",2)
	text3("MED   /   0%d"%number,Vector3(0,.75,1.425),.12,Color.WHITE,0.,TYPE)
	pop()

func bedside_cabinet(p:Vector3,j:int):
	push(p)
	barrier(O,.52,.52,0.,false,.92)
	shade(O,.82,.82)
	slab(Y*.46,Vector3(.5,.78,.48),"steel")
	slab(Y*.875,Vector3(.54,.05,.52),"silver")
	for k in 3:
		slab(Vector3(0.,.22+k*.23,.25),Vector3(.44,.2,.025),"alloy")
		box(Vector3(0.,.27+k*.23,.272),Vector3(.18,.025,.02),"silver",0.,0)
	for s in [-1.,1.]:
		for e in [-1.,1.]:disk(Vector3(s*.2,.045,e*.19),.045,.05,"rubber",8,Basis(Z,PI*.5))
	for k in 3:disk(Vector3(-.15+k*.11,.99+.015*((k+j)%2),-.1),.033,.17+.03*((k+j)%2),["aqua","ivory","amber"][(k+j)%3],8)
	for k in 2:pad(Vector3(.1,.93+k*.05,.11),Vector3(.24,.048,.19),"linen" if k else "sage",0.,0)
	pop()

## Wheeled stand with two flat screens (display only, no control).
func monitor_stand(p:Vector3,yaw:float):
	push(p,yaw)
	barrier(O,.44,.44,0.,false,1.75)
	for a in 4:
		var arm=Vector3(cos(a*PI*.5+.78),0.,sin(a*PI*.5+.78))*.26
		stick(Y*.09,arm+Y*.07,.05,.05,"steel",0)
		disk(arm+Y*.035,.033,.05,"rubber",8)
	rod(Y*.08,Y*1.42,.03,"silver")
	slab(Y*.92,Vector3(.36,.04,.3),"alloy")
	for k in 2:
		var at=Vector3(.02 if k else -.02,1.36+k*.3,.04)
		slab(at,Vector3(.46,.27,.055),"ebony")
		box(at+Z*.031,Vector3(.41,.22,.008),"standby",0.,0)
		for row in 3:box(at+Vector3(-.05+.03*((row+k)%3),.06-row*.06,.037),Vector3(.24,.009,.004),"mint" if (row+k)%3==0 else "azure",0.,0)
	pop()

## Steel drawer and supply cart.
func service_cart(p:Vector3,j:int):
	push(p)
	barrier(O,.82,.5,0.,false,1.05)
	shade(O,1.15,.82)
	for s in [-1.,1.]:
		for e in [-1.,1.]:
			disk(Vector3(s*.34,.07,e*.18),.07,.05,"rubber",8,Basis(Z,PI*.5))
			rod(Vector3(s*.37,.08,e*.21),Vector3(s*.37,.96,e*.21),.019,"silver")
	for y in [.23,.93]:
		slab(Y*y,Vector3(.78,.04,.46),"silver")
		for e in [-1.,1.]:rod(Vector3(-.37,y+.07,e*.21),Vector3(.37,y+.07,e*.21),.01,"silver")
	slab(Y*.62,Vector3(.7,.42,.42),"alloy")
	for k in 3:
		box(Vector3(0.,.49+k*.13,.216),Vector3(.62,.115,.012),"steel",0.,0)
		box(Vector3(0.,.52+k*.13,.228),Vector3(.22,.018,.014),"silver",0.,0)
	rod(Vector3(-.44,.98,-.18),Vector3(-.44,.98,.18),.017,"silver")
	for s in [-1.,1.]:rod(Vector3(-.37,.95,s*.18),Vector3(-.44,.98,s*.18),.012,"silver")
	for k in 4:disk(Vector3(-.24+k*.09,1.03,-.08),.028,.15,["ivory","aqua","amber","ivory"][k],8)
	slab(Vector3(.2,.965,.05),Vector3(.26,.025,.18),"steel")
	for k in 2:pad(Vector3(-.12+k*.3,.28,0.),Vector3(.26,.07,.32),"linen" if j else "sage",0.,0)
	pop()

func science_tower(lot):
	var w=lot.w*.5
	var d=lot.d*.5
	if lot.id=="canopy":
		for s in [-1.,1.]:
			# No tall specimen in the observation gallery blocks the view.
			water_tray(Vector3(s*5.664,0.,-.199),PI*.5,lot.id,true,true)
			study_desk(Vector3(s*2.832,0.,-d+1.827),0.)
			rib_lamp(Vector3(s*2.261,0.,1.962),2.23)
		instrument_station(lot,Vector3(2.931,0.,2.606),-.861,"Cycle canopy lighting","Blossom spectrum","Sunlight only",true)
		return
	for s in [-1.,1.]:
		for j in 3:
			crown_tree(Vector3(s*7.266,0.,(j-1)*8.141),8.012 if j==0 else 6.471,j%2)
			lab_bench(Vector3(s*(w-2.191),0.,(j-1)*7.967),-s*PI*.5,1)
			water_tray(Vector3(s*11.674,0.,(j-1)*7.451),PI*.5,lot.id,true,j==1)
		server_shelf(Vector3(s*7.788,0.,-d+1.447),0.,4.623,1,4)
		study_desk(Vector3(s*3.872,0.,d-6.437),s*PI*.5,1)
		instrument_station(lot,Vector3(s*4.64,0.,2.991),-s*PI*.5,"Cycle propagation lamps","Full spectrum restored","Dark cycle",true)
func science_interior(lot):
	match lot.id:
		"botany","tidal","tissue":greenhouse(lot)
		"weather":weather_lab(lot)
		"clinic":ward(lot)
		"xenolab","canopy":science_tower(lot)
