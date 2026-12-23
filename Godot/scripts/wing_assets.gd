extends "res://scripts/architecture.gd"
# Equipment only draws in the occupied district. Moving assemblies keep their initial local frame.
var pier_controls={}
var mechanisms=[]
func instrument_station(lot,p:Vector3,a:float,verb:String,text_a:String,text_b:String,on=false,key="",width=2.141):
	var id=key if key!="" else lot.id
	terminal(p,a,"machine",verb,width,lot.tint)
	var s=sites.back()
	s["device"]=id
	pier_controls[id]={"name":lot.title,"on":on,"yes":text_a,"no":text_b,"at":s.at,"k":1. if on else 0.,"timer":0.}
	push(p,a)
	var node=child("Status strip",Y*.947+Z*.523)
	box(O,Vector3(width*.869,.054,.022),"mint",0.,0)
	end_child()
	node.visible=on
	mechanisms.append([id,"light",node,null])
	pop()
func mount(id:String,kind:String,p:Vector3,b=0.):
	var m=child(kind,p,b)
	mechanisms.append([id,kind,m,m.transform])
	return m
func tie_light(id:String,p:Vector3,c:String,power:float,d:float):
	var f=light(p,c,power,d)
	mechanisms.append([id,"light",f,null])
func service_devices(dt:float,t:float):
	for id in pier_controls:
		var data=pier_controls[id]
		data.k=move_toward(data.k,1. if data.on else 0.,dt*.752)
		data.timer+=dt*data.k
	for item in mechanisms:
		var m=item[2]
		if not m.get_parent().is_visible_in_tree():continue
		var info=pier_controls[item[0]]
		var k=info.k
		var elapsed=info.timer
		var orig=item[3]
		match item[1]:
			"light":m.visible=k>.14
			"off":m.visible=k<.5
			"rotor":m.basis=orig.basis*rot(elapsed*2.4)
			"impeller":m.basis=orig.basis*Basis(Z,elapsed*2.19)
			"sweep":m.basis=orig.basis*rot(elapsed*.461)
			"arm":m.basis=orig.basis*Basis(X,.82*k)
			"door":m.position=orig.origin+Y*2.564*smoothstep(0.,1.,k)
			"hoist":m.position=orig.origin+Y*2.387*smoothstep(0.,1.,k)
			"liftout":m.position=orig.origin+Y*.914*smoothstep(0.,1.,k)
			"shutter":m.position=orig.origin+Y*1.53*smoothstep(0.,1.,k)
			"spar":m.basis=orig.basis*Basis(X,.312*k*sin(3.127*elapsed+orig.origin.x))
			"scanner":
				m.position=orig.origin+orig.basis.z*1.22*sin(elapsed*1.759)
				m.visible=k>.05
			"pulse":
				m.visible=k>.05
				m.scale=Vector3.ONE*(.977+.023*sin(t*1.71))*maxf(k,.001)
			"tide":m.position=orig.origin+Y*(.467*k+sin(t*1.47+orig.origin.z)*.043)

func rib_lamp(p:Vector3,h=2.142,r=.097,accent="honey",freestanding=true):
	push(p)
	if freestanding:
		round_stop(O,r*2.23,h)
		disk(Y*.057,r*2.24,.116,"steel",12)
		disk(Y*.166,r*1.268,.129,"bronze",12)
		disk(Y*h*.313,r*.414,h*.544,"steel",8)
	var n=roundi(h*.484/.083)
	disk(Y*h*.755,r*.861,h*.482,accent,12,0.,0)
	for j in n+1:
		var y=h*.513+h*.487*j/n
		disk(Y*y,r,.031,"steel" if j%5 else "brass",12,0.,2)
	for a in [0.,PI]:
		box(face(a)*r*.81+Y*h*.75,Vector3(.021,h*.507,.028),"alloy",.0,2)
	disk(Y*h,r*1.109,.072,"oxide",12)
	pop()
func coach(p:Vector3,a=0.,cushion="linen",n=3):
	push(p,a)
	var w=n*.786
	barrier(O,w+.16,.982,0.,false,1.)
	shade(O,w*1.45,1.687)
	for s in [-1.,1.]:
		slab(Vector3(s*w*.44,.12,0.),Vector3(.102,.24,.755),"steel")
		pad(Vector3(s*w*.5,.493,0.),Vector3(.14,.433,.912),"hide")
	slab(Y*.263,Vector3(w,.189,.914),"hide")
	for j in n:
		var x=(j-(n-1)*.5)*.759
		pad(Vector3(x,.406,.082),Vector3(.745,.185,.731),cushion)
		pad(Vector3(x,.732,-.304),Vector3(.747,.749,.245),cushion,Basis(X,-.154))
		box(Vector3(x,.54,-.217),Vector3(.699,.016,.073),"hide",0.,2)
	pop()
func steel_chair(p:Vector3,a:float,trim="charcoal"):
	push(p,a)
	shade(O,.943,.928)
	round_stop(O,.314,.982)
	for side in [-1.,1.]:
		for f in [-1.,1.]:
			rod(Vector3(side*.244,.021,f*.229),Vector3(side*.175,.444,f*.164),.019,"alloy",1,8)
		rod(Vector3(side*.188,.417,-.151),Vector3(side*.198,.877,-.271),.019,"alloy",1,8)
	pad(Y*.461,Vector3(.488,.087,.462),trim)
	pad(Vector3(0.,.809,-.244),Vector3(.469,.276,.073),trim,Basis(X,-.24))
	pop()
func server_shelf(p:Vector3,a:float,w:float,style:int,rows=5):
	push(p,a)
	shade(O,1.329*w,1.751)
	var h=rows*.534+.195
	barrier(O,w,.756,0.,false,h)
	for s in [-1.,1.]:
		slab(Vector3(s*w*.472,h*.5,0),Vector3(.126,h,.683),"steel" if style else "wood")
		box(Vector3(s*w*.472,h*.5,.341),Vector3(.037,h-.073,.021),"bronze",0.,2)
	slab(Vector3(0.,h*.516,-.287),Vector3(w-.199,h-.208,.065),"ebony")
	for j in rows+1:
		var y=.143+.534*j
		box(Y*(y-.043),Vector3(w,.086,.687),"alloy" if style else "wood")
		if j==rows:continue
		if style==0:
			var count=int(w*9.7)
			for k in count:
				if (k+3*j)%13 in [1,2]:continue
				var x=((k+.5)/count-.5)*(w-.272)
				var book_h=rnd.randf_range(.261,.417)
				box(Vector3(x,y+book_h*.5,.095),Vector3(.08,book_h,.322),["red","navy","linen","quilt","hide","cargo"][rnd.randi_range(0,5)],0.,2)
				box(Vector3(x,y+book_h*.779,.261),Vector3(.068,.028,.013),"gold",0.,2)
		elif style==1:
			var count=int(w/.63)
			for k in count:
				var x=((k+.5)/count-.5)*(w-.342)
				var color=["cargo","oxide","alloy","steel"][posmod(k+j*2,4)]
				slab(Vector3(x,y+.199,.037),Vector3(.537,.39,.551),color,0.,4)
				box(Vector3(x,y+.303,.32),Vector3(.544,.051,.041),"charcoal",0.,2)
				box(Vector3(x,y+.152,.321),Vector3(.236,.089,.019),"linen",0.,2)
				for s in [-1.,1.]:box(Vector3(x+s*.213,y+.124,.321),Vector3(.039,.197,.033),"rubber",0.,2)
		else:
			var count=int(w/.254)
			for k in count:
				var x=((k+.5)/count-.5)*(w-.283)
				box(Vector3(x,y+.225,.017),Vector3(.204,.442,.553),"gunmetal",0.,4)
				for z in 3:
					box(Vector3(x,y+.16+.088*z,.305),Vector3(.146,.038,.026),"alloy",0.,2)
				box(Vector3(x,y+.078,.303),Vector3(.081,.035,.022),"dim" if (k+j)%5 else "sun",0.,2)
	pop()
func wall_screen(p:Vector3,b:float=0.,w=3.241,tag="sensor"):
	push(p,b)
	barrier(O,w+.226,.617,0.,false,2.985)
	for s in [-1.,1.]:
		slab(Vector3(s*w*.317,.945,-.185),Vector3(.137,1.87,.198),"oxide")
		slab(Vector3(s*w*.317,.059,-.116),Vector3(.618,.121,.709),"steel")
	slab(Vector3(0.,1.978,-.143),Vector3(w+.146,w*.61,.227),"steel")
	readout(Vector3(0.,1.978,-.014),w,0.,"View live data",tag,5.676)
	pop()
func arc_table(p:Vector3,w:float,d:float,count:int,a=0.,food=false):
	push(p,a)
	table(O,w,d,0.,.761,"ivory" if food else "wood")
	for s in [-1.,1.]:
		for j in count:
			var x=((j+.5)/count-.5)*w
			var z=s*(d*.5+.413)
			var b=PI if s>0. else 0.
			steel_chair(Vector3(x,0,z+rnd.randf_range(-.08,.143)),b+rnd.randf_range(-.183,.177),"navy" if food else "hide")
			if food:
				if rnd.randf()>.38:set_meal(Vector3(x,.762,s*(d*.5-.301)),b+PI)
				elif rnd.randf()>.56:mug(Vector3(x-.23,.763,s*.287),"ivory")
			elif (j+int(s))%2==0:
				slab(Vector3(x,.781,s*.304),Vector3(.361,.031,.247),"steel",.065,2)
				box(Vector3(x,.798,s*.304),Vector3(.322,.014,.214),"cobalt",.065,2)
			elif food==false:mug(Vector3(x,.762,s*.311),"linen")
	if not food:
		box(Y*.774,Vector3(w*.776,.029,.15),"brass",0.,4)
		box(Y*.792,Vector3(w*.761,.009,.036),"dim",0.,4)
	pop()
func specimen_flask(p:Vector3,c:String,h=.412):
	push(p)
	disk(Y*.021,.106,.038,"steel",12,0.,2)
	disk(Y*h*.466,.097,h*.821,"glass",12,0.,2)
	disk(Y*h*.346,.093,h*.608,c,12,0.,2)
	taper(Y*h*.888,.097,.049,.045,"brilliant",12,0.,2)
	disk(Y*h*.964,.041,h*.118,"oxide",12,0.,2)
	pop()
func lab_bench(p:Vector3,a:float,type:int=0):
	push(p,a)
	table(O,3.853,1.31,0.,.911,"brilliant" if type<2 else "alloy")
	slab(Vector3(-1.189,.427,0),Vector3(1.294,.73,1.25),"ivory" if type<2 else "steel")
	for j in 3:
		slab(Vector3(-1.172,.211+j*.212,.636),Vector3(1.199,.192,.044),"alloy")
		box(Vector3(-1.17,.235+j*.212,.671),Vector3(.489,.033,.052),"steel",0.,2)
	slab(Vector3(.156,.939,-.094),Vector3(1.269,.056,.951),"void")
	stool(Vector3(.637,0.,1.087),PI+.149,false,"navy")
	if type<2:
		for j in 6:
			specimen_flask(Vector3(-1.631+.249*(j%3),.912,-.249+.279*floor(j/3.)),["mint","topaz","aqua","cobalt","red","amber"][j],.371+.033*(j%4))
		rod(Vector3(.494,.911,-.41),Vector3(.494,1.604,-.41),.061,"steel")
		stick(Vector3(.493,1.61,-.41),Vector3(.155,1.432,.001),.153,.134,"ivory")
		disk(Vector3(.153,1.356,0.),.083,.249,"alloy",12)
		disk(Vector3(.153,1.,0.),.119,.063,"tint",12,0.,2)
		if type==1:foliage(Vector3(1.416,.913,-.162),.208,true)
		else:bookstack(Vector3(1.372,.914,.043),3,-.161)
	else:
		for j in 4:
			disk(Vector3(-1.42+j*.221,1.027,-.233),.079,.219,"silver",8,0.,2)
			disk(Vector3(-1.42+j*.221,1.134,-.233),.041,.074,"brass",8,0.,2)
		for j in 3:
			rod(Vector3(-.296,.999,-.329+j*.206),Vector3(.436,.999,-.329+j*.206),.039,"copper",2)
		crate(Vector3(1.321,.913,.021),0.,.57,"cargo")
		for j in 3:
			stick(Vector3(-1.359,.95,.187+j*.112),Vector3(-.711,.95,.187+j*.112),.069,.044,"silver",2,Y)
	pop()
func study_desk(p:Vector3,a:float,style=0):
	push(p,a)
	table(O,2.194,1.202,0.,.744,"wood")
	steel_chair(Vector3(.212,0.,.898),PI-.148,"hide")
	bookstack(Vector3(-.714,.745,-.033),3+style,-.012)
	mug(Vector3(.744,.748,.062),"oxide")
	slab(Vector3(.086,.754,.012),Vector3(.413,.021,.294),"linen",.29,2)
	box(Vector3(.109,.771,.044),Vector3(.212,.015,.022),"steel",-.91,2)
	lamp_stand(Vector3(.67,.745,-.346),false)
	pop()
