extends "res://scripts/operations.gd"
## Outdoor district work. All markings are flush with the walking plane.
const LANDING_POS=[Vector3(296.,0.,3.),Vector3(-142.,0.,-250.),Vector3(-141.,0.,257.)]
func pier_light(p:Vector3,id:int,side:float,j:int):
	push(p)
	shade(O,1.328,1.394)
	round_stop(O,.354,3.953)
	taper(Y*.37,.386,.202,.802,"steel",8)
	disk(Y*.772,.226,.093,"brass",8)
	taper(Y*2.138,.138,.096,2.771,"alloy",8)
	var q=Vector3(-.343*side,3.316,0.)
	rod(Y*2.735,q,.093,"steel")
	rod(Y*3.347,q,.065,"silver")
	rod(q-Y*.245,q+Y*.502,.13,"honey",0)
	for k in 4:disk(q+Y*(.149*k-.227),.149,.029,"bronze",8,0.,2)
	taper(q+Y*.592,.216,.093,.244,"steel",8)
	ground_light(here(q),9.12,true)
	if j%4==0:
		watch_marker(PIER_IDS[id].to_upper()+"  "+("%02d"%j),Vector3(0.,1.451,0.),-PI*.5*side)
		light(q,"ffe0ab",3.642,6.874,false,33.)
	pop()
func watch_marker(label:String,p:Vector3,a:float):
	push(p,a)
	slab(O,Vector3(.491,.901,.291),"steel")
	text3(label,Z*.167,.098,FACE,0.,TYPE,16.)
	box(Vector3(0.,-.277,.158),Vector3(.299,.056,.014),"ice",0.,2)
	pop()
func landing(pos:Vector3,wing:int):
	var a=sector_angle(wing)
	start(PIER_NAMES[wing]+" landing",pos,a)
	push(O,Basis.from_scale(Vector3(2.4,1.,2.4)))
	# The apron lies below the soles of the pilot and over the deck tiles.
	disk(Y*.013,15.072,.086,"gunmetal",12,PI/12.,0)
	disk(Y*.067,13.717,.029,"steel",48,.0,0)
	disk(Y*.089,10.197,.026,"plate",32,.0,0)
	disk(Y*.109,6.918,.021,"oxide",24,.0,0)
	disk(Y*.129,4.226,.024,"ebony",12,PI/12.,0)
	for ring in [[14.482,.071,.071],[13.382,.085,.084],[12.873,.084,.031],[10.128,.112,.097],[8.79,.114,.033],[6.88,.126,.072],[4.103,.164,.083],[2.076,.147,.043]]:
		torus(Y*ring[1],ring[0],ring[2],"brass",0.,0,96)
	for j in 24:
		push(O,j*TAU/24.)
		var col="brass" if j%2 else "alloy"
		box(Vector3(0.,.087,11.42),Vector3(.17,.017,2.386),col,0.,0)
		box(Vector3(0.,.111,8.607),Vector3(.091,.014,2.663),"gunmetal",0.,0)
		if j%3==0:
			box(Vector3(0.,.116,11.471),Vector3(2.063,.056,1.489),"gunmetal",0.,0)
			for k in range(-2,3):box(Vector3(k*.326,.151,11.476),Vector3(.164,.042,1.162),"silver",.18,0)
		for k in [-1.,1.]:
			box(Vector3(.672*k,.132,13.748),Vector3(.972,.068,.167),"ice" if j%6 else "honey",0.,0)
		pop()
	pop()
	for j in [2,5,7,10,13,16,19,22]:
		push(face(j*TAU/24.)*14.113*2.4,j*TAU/24.)
		ground_light(here(O),6.86,wing==1)
		round_stop(O,.583,1.32)
		prism(Y*.357,.967,.628,1.224,.231,"steel")
		taper(Y*.781,.454,.346,.294,"brass",8)
		disk(Y*1.09,.314,.368,"amber" if wing==1 else "ice",8,0.,0)
		disk(Y*1.32,.381,.149,"alloy",8)
		pop()
	text3("%02d"%(wing+1),Y*.154,4.253,Color("c1d4ce"),rot(PI)*Basis(X,-PI*.5),TYPE,101.)
	flush()
func grounding_station(wing:int,number:int,x:float,d:float):
	var a=sector_angle(wing)+PI
	var title="Grounding station "+str(number)
	var pos=polar_to_world(wing,x*2.4,d*2.4)
	var id="ground_"+str(number)
	var marker={"title":title,"id":id,"tint":"sun"}
	start(title,pos,a)
	disk(Y*.021,6.418,.08,"steel",12,PI/12.,0)
	disk(Y*.067,5.871,.018,"plate",12,PI/12.,0)
	torus(Y*.084,5.483,.064,"brass",.0,0,48)
	barrier(Vector3(0.,0.,-.953),5.717,3.111,0.,false,4.884)
	prism(Vector3(0.,.421,-.946),5.651,.834,3.278,.333,"gunmetal")
	prism(Vector3(0.,.868,-.946),5.763,.131,3.331,.337,"bronze")
	for j in range(-1,2):
		var q=Vector3(j*1.819,.901,-1.015)
		push(q)
		disk(Y*.186,.742,.347,"steel",12)
		taper(Y*.569,.638,.352,.491,"brass",12)
		for k in 7:
			taper(Y*(.847+k*.156),.487,.321,.154,"ivory",12)
		disk(Y*1.945,.433,.167,"copper",12)
		disk(Y*2.144,.289,.283,"silver",12)
		disk(Y*2.655,.184,.796,"steel",12)
		taper(Y*3.433,.162,.314,.865,"brass",12)
		for s in [-1.,1.]:
			rod(Vector3(s*.628,.047,-.34),Vector3(s*.628,4.531,-.34),.107,"steel")
			stick(Vector3(s*.629,3.97,-.34),Vector3(.0,4.485,-.34),.232,.153,"bronze")
		rod(Y*4.394-Z*.339,Y*4.394,.187,"alloy")
		rod(Y*4.455,Y*4.079,.206,"silver")
		stick(Y*4.647,Y*4.494,.493,.584,"oxide")
		mount(id,"light",Y*3.991)
		disk(O,.292,.301,"honey",16,.0,0)
		light(Z*.41,"ffc164",1.306,3.672)
		end_child()
		pop()
	rod(Vector3(-1.83,5.539,-1.015),Vector3(1.83,5.539,-1.015),.122,"silver")
	antenna(Vector3(0.,5.443,-1.015),16.174,.306)
	for side in [-1.,1.]:
		rod(Vector3(side*1.834,5.489,-1.015),Vector3(.0,9.362,-1.015),.078,"bronze")
		for k in 4:
			var q=Vector3(side*(2.287-.137*k),0.,.466)
			rod(q+Y*.751,q+Z*.672+Y*.152,.082,"copper")
			rod(q+Z*.672+Y*.152,q+Z*.919+Y*.082,.081,"brass")
	signboard(Vector3(0.,.53,.748),title,.0,3.721)
	instrument_station(marker,Vector3(0.,.083,2.138),0.,"Switch the grounding contact","Conductor coupled to the ocean","Conductor isolated",true)
	flush()
func pier_street(i:int):
	var angle=sector_angle(i)
	var id=PIER_IDS[i]
	var tint=PIER_COLOUR[i]
	var end=[270.,277.,301.,267.,265.,271.][i]*2.4
	var center=face(angle)*(end+84.)*.5
	start(PIER_NAMES[i]+" promenade",center,angle)
	push(-Z*(end+84.)*.5)
	for k in 4:
		var z=83.+k*5.7
		for s in [-1.,1.]:
			var x=7.342*s
			box(Vector3(x,.035,z),Vector3(1.463,.026,5.193),"oxide",0.,0)
			for q in 3:
				box(Vector3(x,.053,z+.194*q),Vector3(.954,.022,.081),"brass" if q!=1 else tint,.0,0)
	# Open street pylon with lit blade and brass destination sign at the neck of each pier.
	for s in [-1.,1.]:
		push(Vector3(7.613*s,0.,89.12),PI if s==1 else 0.)
		barrier(O,1.814,1.776,0.,false,7.851)
		prism(Y*.382,1.854,.812,1.776,.404,"steel")
		taper(Y*3.261,.707,.446,5.124,"alloy",8)
		taper(Y*6.331,.481,.179,1.391,"oxide",8)
		antenna(Y*6.842,4.502,.127)
		for j in [0.,PI]:
			push(O,j)
			box(Y*3.482+Z*.563,Vector3(.163,4.319,.146),tint,0.,0)
			box(Y*3.263+Z*.677,Vector3(1.133,1.353,.216),"gunmetal")
			text3(id.to_upper(),Y*3.265+Z*.804,.338,FACE,0.,TYPE,60.)
			signboard(Y*2.026+Z*.696,PIER_TITLE[i] if (s==1.)==(j==0.) else "Spire",0.,3.311)
			pop()
		pop()
	for j in floori((end-100.)/19.72)+1:
		var z=100.+j*19.72
		if absf(z-420.64)<8.:continue
		if z>end:break
		for s in [-1.,1.]:
			var q=Vector3(6.263*s,0.,z)
			var clear=true
			for lot in all_lots:
				if lot.i!=i:continue
				var dist=absf(lot.z-z)
				if dist<4.393 or (absf(lot.x-q.x)<lot.d*.5+3.648 and dist<lot.w*.5+3.4):
					clear=false
					break
			if not clear:continue
			pier_light(q,i,s,j)
			if j%4==1 and absf(q.z-end)>8.:
				push(q+Z*2.764,-s*PI*.5)
				if i in [2,5,0]:
					barrier(O,3.227,.683,0.,false,.681)
					slab(Y*.439,Vector3(3.212,.199,.648),"wood")
					for sign0 in [-1.,1.]:box(Vector3(sign0*1.093,.219,.0),Vector3(.192,.439,.609),"steel")
				else:crate(O,0.,.861,"alloy")
				pop()
	pop()
	flush()
func harbour():
	for i in 6:pier_street(i)
	for j in 3:landing(LANDING_POS[j]*2.4,j*2+1)
	grounding_station(0,1,0.,282.)
	grounding_station(2,2,0.,306.)
	grounding_station(4,3,0.,274.)
	grounding_station(3,4,-20.751,273.42)
