extends "res://scripts/gateroom.gd"

func make_lift(upper:bool,custom:Dictionary={}):
	var door_angle=PI/4. if upper else -PI/2.
	var base=RISE if upper else DROP
	var key="rise" if upper else "drop"
	var title="Spire lift" if upper else "Fathom lift"
	var other="rise_top" if upper else "drop_lower"
	var levels=[0.,CROWN if upper else DEEP]
	var top=maxf(levels[0],levels[1])
	var low=minf(levels[0],levels[1])
	var height=top-low+5.36
	var lift_center=low+height*.5
	var to_title="Crown observatory" if upper else "Fathom command"
	var from_title="Control room" if upper else "Transporter"
	if not custom.is_empty():
		base=custom.shaft
		door_angle=custom.b
		key=custom.id+"_lift"
		other=key+"_up"
		title=custom.lift_name
		to_title=custom.upper.title
		from_title=custom.title
	start(title+" • shaft",base,door_angle)
	if not custom.is_empty():show_between(0.,121.)
	location(key,title,base,3.,"Board the car and use the lift.",4)
	location(other,title,base+Y*levels[1],3.,"Return to the city deck.",4)
	link(key,other)
	for lift_id in [key,other]:
		map_nodes[lift_id]["axis"]=door_angle
	if not custom.is_empty():
		for lift_id in [key,other]:
			map_nodes[lift_id]["pier"]=custom.i
			map_nodes[lift_id]["auxiliary"]=true
		outside_link(key,custom.id)
		outside_link(other,custom.upper.id)
	disk(Y*(low-.49),4.29,.78,"basalt",8,PI/8)
	disk(Y*(low-.96),4.14,.22,"brass",8,PI/8)
	disk(Y*(top+5.58),4.12,.52,"steel",8,PI/8)
	taper(Y*(top+6.3),4.03,2.77,.97,"oxide",8,PI/8)
	disk(Y*(top+6.81),2.79,.16,"gold",8,PI/8)
	taper(Y*(top+7.84),2.71,.36,2.1,"basalt",8,PI/8)
	for i in 4:
		var a=i*PI/2.
		push(O,a)
		if i!=0:
			box(Vector3(0.,lift_center,3.01),Vector3(6.06,height,.055),"glass",0.,0)
			for lev in levels:
				barrier(Vector3(0,lev,2.96),6.12,.24,0.,false,4.1)
		else:
			box(Vector3(0.,(top+low+4.9)*.5,3.01),Vector3(6.04,top-low-4.9,.061),"tint",0.,0)
		post(Vector3(3.,low,3.),.51,height,"oxide")
		for j in [-1,1]:
			box(Vector3(j*2.71,lift_center,3.018),Vector3(.17,height,.23),"brass")
			box(Vector3(j*2.61,lift_center,3.018),Vector3(.043,height,.087),"azure",0.,0)
		var y=low+.08
		while y<top+5.4:
			if i!=0 or (y>low+4.2 and not (y>top-.3 and y<top+4.27)):
				slab(Vector3(0,y,3.164),Vector3(6.38,.16,.25),"brass")
			y+=4.76 if not upper else 4.78
		pop()
	for lev in levels:
		push(Vector3(0,lev,3.04),PI)
		door(6.,5.26,from_title if lev==0. else to_title,title)
		pop()
	var cab=child(title+" • car")
	slab(-Y*.124,Vector3(5.977,.254,6.129),"alloy")
	slab(Y*.014,Vector3(5.711,.038,5.882),"ebony")
	disk(Y*.041,2.41,.036,"oxide",12,PI/12)
	trim_ring(2.23,.059,.054,"ice")
	trim_ring(2.09,.056,.028,"gold")
	trim_ring(1.03,.061,.033,"brass")
	for j in 12:
		push(face(j*PI/6.)*1.62+Y*.067,rot(j*PI/6.)*Basis(X,-PI/2))
		marks(O,.23,2,j,"ice")
		pop()
	for i in [1,2,3]:
		var a=i*PI*.5
		rail_line(face(a)*2.73,a,5.46,1.12,false)
		for lev in levels:
			barrier(face(a)*2.72+Y*lev,5.58,.269,a,false,1.26)
	for s in [-1,1]:
		for z in [-2.556,2.562]:
			post(Vector3(2.521*s,0,z),.287,4.086,"steel")
			for lev in levels:barrier(Vector3(2.521*s,lev,z),.36,.36)
		slab(Vector3(s*2.59,4.048,0),Vector3(.26,.176,5.44),"brass")
		slab(Vector3(s*2.41,3.99,0),Vector3(.064,.055,5.14),"ice",0.,0)
	slab(Y*4.21,Vector3(5.68,.169,5.74),"oxide")
	disk(Y*4.049,1.29,.09,"honey",24,0.,0)
	light(Y*3.59,"93e3ff",4.44,5.65)
	slab(Vector3(0,1.67,-2.576),Vector3(1.87,2.38,.21),"brass")
	slab(Vector3(0,1.69,-2.456),Vector3(1.726,2.188,.112),"steel")
	crest(Vector3(0,1.523,-2.367),.417,"gold","ice")
	var sign=text3(to_title.to_upper(),Vector3(0,2.274,-2.375),.183,AMBER)
	text3("LIFT    /    "+("01" if upper else "02") if custom.is_empty() else "PIER    /    0"+str(custom.i+1),Vector3(0,.946,-2.375),.138,FACE,0.,TYPE)
	var doors=[]
	for s in [-1.,1.]:
		var panel=child("Sliding guard",Vector3(0,0,2.839))
		slab(Y*1.72,Vector3(2.434,3.47,.109),"tint",0.,0)
		for k in [-1.,1.]:
			slab(Vector3(k*1.167,1.744,0.),Vector3(.111,3.453,.167),"brass")
			slab(Vector3(0.,1.711+k*1.557,0.),Vector3(2.33,.097,.144),"oxide")
		crest(Vector3(0,1.71,-.084),.518,"gold","azure")
		end_child()
		panel.visible=false
		doors.append(panel)
	end_child()
	var lift={"upper":upper,"id":key,"alt":other,"at":base,"levels":levels,"angle":door_angle,"cab":cab,"stopped":0,"time":0.0,"ride":false,"duration":7.7 if upper else 5.3,"doors":doors,"sign":sign,"to_title":to_title,"from_title":from_title,"origin":base,"end":base}
	lift_cabs.append(lift)
	flush()

func lift_here(p:Vector3,margin=.0):
	for lift in lift_cabs:
		var d:Vector3=rot(-lift.angle)*(p-lift.at)
		if absf(d.x)<2.6+margin and d.z<2.33+margin and d.z> -2.63-margin and absf(lift.cab.position.y-d.y)<1.:
			return lift
	return null
func board_lift(lift:Dictionary,p:Vector3):
	lift.ride=true
	lift.time=0.
	lift.origin=p
	lift.end=p
	lift.end.y=lift.levels[1-lift.stopped]
	for panel in lift.doors:panel.visible=true
func move_lift(lift:Dictionary,delta:float)->Vector3:
	lift.time+=delta
	var travel:float=lift.duration
	var f=clampf((lift.time-.69)/(travel-1.38),0.,1.)
	var q=smoothstep(0.,1.,f)
	var gap=1.-smoothstep(0.,.54,minf(lift.time,travel-lift.time))
	for j in 2:
		lift.doors[j].position.x=(1.214+gap*1.22)*(j*2.-1.)
		lift.doors[j].scale.x=maxf(.025,1.-gap)
		lift.doors[j].visible=gap<.97
	var p:Vector3=lift.origin.lerp(lift.end,q)
	lift.cab.position.y=p.y
	if lift.time>=travel:
		lift.stopped=1-lift.stopped
		lift.ride=false
		lift.sign.text=(lift.to_title if lift.stopped==0 else lift.from_title).to_upper()
	return p
