extends "res://scripts/power_set.gd"

var platform_group:Node3D
var star_chart:Node3D
var lift_cabs=[]
var beam_column:Node3D

func starfield(p:Vector3,r:float,tilt:float,sites_n:int,primary="ice"):
	# A rotating three-dimensional orrery with inclined orbital paths and a linked course.
	var system=child("Stellar chart",p,Basis(Z,tilt))
	orreries.append(system)
	ball(O,Vector3.ONE*r*.169,"honey",0.,0)
	for j in 4:
		var a=(j+1.)*.22*r
		var b=rot(j*1.42)*Basis(X,.11+.307*j)
		torus(O,a,r*.0058,"dim" if j%2 else primary,b,0,48)
		var q=b*face(1.+j*.61)*a
		ball(q,Vector3.ONE*r*(.051+j*.017),"azure" if j%2 else "sun",0.,0)
		if j==3:torus(q,r*.088,.009,primary,b,0,24)
	for j in sites_n:
		var d=rnd.randf_range(.13,.97)*r
		var a=j*TAU/float(sites_n)+d*4.2
		var s=rnd.randf_range(.009,.022)*r
		var v=Vector3(sin(a)*d,rnd.randfn(0.,r*.078),cos(a)*d)
		box(v,Vector3.ONE*s,primary if j%6 else "sun",.72,0)
	var last=Vector3.ZERO
	for j in 7:
		var q=face(1.3+j*.88)*r*(.95-j*.062)+Y*r*sin(j*1.37)*.35
		ball(q,Vector3.ONE*.046*r,"citrine",0.,0)
		rod(last,q,r*.004,"sun",0,6)
		last=q
	end_child()
	return system

func transporter_deck():
	start("Transporter • phase array",TRANSIT)
	stepped(O,3.81,3,.294,.13,"basalt","gold","azure")
	disk(Y*.402,3.107,.044,"alloy",32)
	for j in 7:
		trim_ring(.47+.354*j,.436,.034,"azure" if j%2 else "steel")
	for j in 6:
		var a=j*TAU/6.+PI/6.
		push(face(a)*3.12,a+PI)
		round_stop(O,.38,5.)
		post(O,.556,5.22,"oxide")
		stick(Y*4.288,Vector3(0,5.64,1.72),.31,.32,"gold",1,X)
		stick(Y*4.22+Z*.186,Vector3(0,5.54,1.78),.059,.08,"ice",0,X)
		light(Vector3(0,2.39,.5),"77d7ff",1.41,4.05)
		pop()
	disk(Y*5.634,2.176,.33,"ebony",32)
	taper(Y*5.974,1.818,.91,.43,"brass",24)
	disk(Y*5.43,1.541,.1,"azure",32,0.,0)
	for r in [2.99,2.59,2.13]:
		trim_ring(r,5.27,.083,"copper")
		trim_ring(r,5.16,.024,"ice")
	beam_column=child("Phase coils")
	for i in 34:
		var a=i*TAU/34.
		rod(face(a)*1.86+Y*.44,face(a)*1.33+Y*5.41,.018,"beam",0,6)
	taper(Y*2.913,2.01,1.37,4.96,"beam",48,0.,0)
	disk(Y*2.912,1.174,4.96,"mist",32,0.,0)
	end_child()
	beam_column.visible=false
	disk(Y*2.914,.94,4.91,"mist",24,0.,0)
	lift_fx=light(Y*2.91,"6feeff",2.52,6.)
	terminal(Vector3(0,0,6.53),0.,"beam","Choose a transporter station",2.42)
	site("beam",Y*1.152,"Choose a transporter station",2.67,3.47)
	for s in [-1.,1.]:
		terminal(Vector3(s*6.771,0,-5.46),-s*.863)
	flush()
