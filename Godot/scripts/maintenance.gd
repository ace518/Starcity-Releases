extends "res://scripts/habitat.gd"

var pump_rotors=[]
var crate_marks=[]
var floor_beacons=[]
var library_nodes=[]
var wave_scanners=[]
var projector:Node3D
var specimen_index=0

func crate(p:Vector3,a:float,size_var=1.,color="cargo",tall=1):
	push(p,a)
	if p.y<.096:shade(O,2.569*size_var,2.063*size_var)
	barrier(O,1.648*size_var,1.128*size_var,0.,false,1.02*size_var*tall)
	for layer in tall:
		push(Y*layer*1.02*size_var)
		slab(Vector3(0,.499,0)*size_var,Vector3(1.569,.868,1.011)*size_var,color)
		for k in [-1.,1.]:
			slab(Y*(.511+.412*k)*size_var,Vector3(1.64,.156,1.071)*size_var,"steel")
			for d in [-1.,1.]:
				slab(Vector3(k*.678,.493,d*.51)*size_var,Vector3(.19,1.004,.132)*size_var,"alloy")
				box(Vector3(k*.469,.511,d*.52)*size_var,Vector3(.074,.723,.032)*size_var,"charcoal",0.,2)
				slab(Vector3(k*.347,.824,d*.55)*size_var,Vector3(.184,.172,.067)*size_var,"tangerine",0.,2)
				slab(Vector3(k*.347,.824,d*.591)*size_var,Vector3(.122,.051,.018)*size_var,"steel",0.,2)
			box(Vector3(0,.514,k*.521)*size_var,Vector3(.593,.318,.027)*size_var,"ivory",0.,2)
			for j in 9:
				box(Vector3((j-4)*.046,.516,k*.539)*size_var,Vector3(.013+(j%3)*.009,.214,.011)*size_var,"charcoal",0.,2)
		pop()
	pop()

func pump(p:Vector3,a:float,k:int):
	push(p,a)
	round_stop(O,1.592,5.18)
	disk(Y*.17,1.673,.334,"steel",12)
	taper(Y*.605,1.361,1.124,.55,"oxide",12)
	disk(Y*2.47,1.036,3.278,"alloy",16)
	for j in 9:
		disk(Y*(.918+.413*j),1.136,.143,"copper" if j%2 else "steel",16)
	for j in 12:
		var angle=j*PI/6.
		box(face(angle)*1.083+Y*2.594,Vector3(.17,2.93,.105),"brass",angle)
		box(face(angle)*1.148+Y*2.591,Vector3(.051,2.826,.051),"mint" if j%4 else "dim",angle,0)
	taper(Y*4.543,1.22,.65,.571,"oxide",16)
	disk(Y*5.831,.563,2.27,"steel",12)
	rod(Vector3(0,6.934,0),Vector3(0,6.934,-3.927),.56,"alloy")
	rod(Vector3(0,6.91,-3.62),Vector3(0,.37,-3.62),.49,"steel")
	round_stop(Vector3(0,0,-3.62),.63,7.5)
	for j in 7:
		disk(Vector3(0,1.+.893*j,-3.62),.565,.131,"brass",12)
	slab(Vector3(0,1.99,1.241),Vector3(1.891,1.894,.354),"steel")
	push(Vector3(0,2.01,1.452))
	disk(O,.92,.177,"void",32,Basis(X,PI*.5))
	torus(Z*.097,.844,.077,"brass",Basis(X,PI*.5))
	var fan=child("Impeller "+str(k),Z*.126)
	fans.append(fan)
	for j in 9:
		var q=Basis(Z,j*TAU/9.)
		pad(q*Y*.441,Vector3(.203,.716,.081),"alloy",q*Basis(Y,.413)*Basis(Z,.224))
		disk(Z*.071,.19,.114,"copper",12,Basis(X,PI/2))
	end_child()
	torus(Z*.257,.494,.026,"alloy",Basis(X,PI/2.),2,32)
	for j in 6:
		var q=Basis(Z,j*PI/6.)*Y*.806
		rod(Z*.267+q,Z*.267-q,.021,"steel",2)
	pop()
	site("pump",Vector3(0,2.,1.597),"Regulate cooling pumps",1.19,3.79)
	pop()
func utilities():
	start("Utilities • desalination and repair",EAST)
	for j in [2,4,6]:
		var a=j*PI/8.
		pump(face(a)*7.191,a+PI,j/2)
	for i in [1,3,5]:
		var a=i*PI/8.
		push(face(a)*9.577,a+PI)
		for s in [-1.,1.]:
			rod(Vector3(s*.676,.01,.06),Vector3(s*.676,6.067,.06),.272,"copper")
			for y in [.68,1.37,2.66,4.91,5.74]:
				disk(Vector3(s*.676,y,.06),.341,.157,"steel",12)
			round_stop(Vector3(s*.676,0,.06),.351)
		pop()
	for s in [-1.,1.]:
		push(Vector3(-4.41,0,s*6.078),2.626 if s>0 else .419)
		table(O,4.208,1.346,0.,1.011,"plate")
		slab(Vector3(0,1.618,-.571),Vector3(4.081,1.29,.187),"oxide")
		for j in 11:
			var p=Vector3(-1.813+.356*j,1.731,-.42)
			stick(p,p-Y*(.239+.067*(j%4)),.081,.098,"alloy",2)
			rod(p,p+Y*.216,.047,"tangerine" if j%3 else "rubber",2)
			torus(p-Y*(.239+.067*(j%4)),.069,.029,"alloy",Basis(X,PI*.5),2,16)
		for j in 5:
			var q=Vector3(-1.3+j*.62,1.011,.09)
			taper(q+Y*.19,.185,.131,.37,"steel",12)
			disk(q+Y*.372,.132,.086,"copper",12)
			disk(q+Y*.446,.071,.087,"ivory",12)
		stool(Vector3(.71,0,1.177),.316,false)
		light(Vector3(0,2.318,.08),"ffc38a",2.92,4.)
		pop()
	crate(Vector3(-7.439,0,5.351),.33,.91,"cargo",2)
	crate(Vector3(-6.832,0,7.19),-.27,.79,"tangerine")
	crate(Vector3(-7.81,0,-4.63),.29,1.09,"steel",2)
	terminal(Vector3(2.19,0,.79),-1.61,"pump","Regulate cooling pumps",2.38,"mint")
	for s in [-1.,1.]:
		box(Vector3(s*1.401,.023,0),Vector3(.102,.031,21.8),"copper",0.,0)
		for j in 24:
			box(Vector3(s*1.621,.022,-10.21+j*.886),Vector3(.25,.03,.113),"brass",.57*s,0)
	flush()

func command():
	start("Fathom • operations",COMMAND)
	round_stop(O,2.416,1.5)
	disk(Y*.079,2.476,.153,"steel",12)
	taper(Y*.53,1.664,1.329,.779,"oxide",12)
	disk(Y*.994,2.318,.21,"alloy",12)
	disk(Y*1.122,2.21,.087,"ebony",12)
	for j in [1.,1.47,1.936]:
		trim_ring(j,1.187,.017,"dim")
	for j in 12:
		box(face(j*PI/6.)*1.636+Y*1.186,Vector3(.045,.016,.653),"azure",j*PI/6.,0)
	# Depth plotter with a rotating sweep and a live network overlay.
	projector=child("Bathymetric return",Y*1.18)
	stick(Y*.021,Z*1.936+Y*.021,.038,.028,"mint",0,Y)
	for j in 39:
		var a=j*2.39996
		var d=rnd.randf_range(.1,1.71)
		var h=.19+(1.7-d)*rnd.randf_range(.12,.68)
		taper(face(a)*d+Y*h*.5,.077,.044,h,"dim" if j%4 else "ice",6,0.,0)
		taper(face(a)*d+Y*(h+.088),.041,.006,.183,"ice",6,0.,0)
	end_child()
	site("plotter",Y*1.61,"Inspect sonar contacts",2.1,4.934)
	light(Y*2.23,"4ac9ff",2.7,6.4)
	for j in [2,6,10,12,14]:
		var a=j*PI/8.
		wall_bank(face(a)*10.93,a+PI,3.326)
		terminal(face(a)*7.91,a+PI,"sensor","Open base telemetry",2.049)
		stool(face(a)*6.453,a,true,"navy")
	for s in [-1.,1.]:
		crate(Vector3(-6.01,0,3.481*s),s*.33,.71,"steel",2)
		crate(Vector3(3.12,0,8.59*s),s*.17,.87,"cargo")
	for j in [0.,PI/2.,PI]:
		push(O,j)
		for s in [-1.,1.]:
			box(Vector3(s*1.491,.022,6.799),Vector3(.118,.024,7.811),"brass",0.,0)
		pop()
	flush()

func storehouse():
	start("Fathom • quartermaster",STORAGE)
	for s in [-1.,1.]:
		for row in [0,1]:
			push(Vector3(s*(4.13+3.73*row),0,-.61),-s*PI*.5)
			var width=10.56 if row==0 else 8.5
			var cells=5 if row==0 else 4
			barrier(O,width,1.54,0.,false,4.97)
			for j in range(cells+1):
				var x=width*(float(j)/cells-.5)
				for k in [-1.,1.]:
					slab(Vector3(x,2.52,k*.708),Vector3(.114,5.05,.151),"alloy")
					slab(Vector3(x,.149,k*.708),Vector3(.217,.29,.229),"tangerine")
			for j in 4:
				var y=.198+j*1.389
				slab(Y*y,Vector3(width+.03,.124,1.56),"steel")
				box(Vector3(0,y,.783),Vector3(width,.077,.049),"tangerine",0.,2)
				for k in cells:
					if (j*4+k+row*3)%7==0:continue
					var x=width*((k+.5)/cells-.5)
					push(Vector3(x,y+.063,0))
					crate(O,0.,1.04,["cargo","steel","oxide","cargo","tangerine"][(k+j*3+row)%5])
					pop()
			for h in [1.04,2.51,4.04]:
				slab(Vector3(width*.477,h,.78),Vector3(.252,.49,.07),"brass")
			pop()
		crate(Vector3(s*3.44,0,6.14),s*.27,.843,"tangerine",2)
		crate(Vector3(s*4.51,0,7.839),s*.37,1.07,"cargo",2)
		crate(Vector3(s*5.193,0,5.97),s*.16,.93,"steel")
		for j in 18:
			box(Vector3(s*2.001,.022,j-8.5),Vector3(.251,.027,.221),"brass",.66*s,0)
	terminal(Vector3(0.,0.,4.292),PI,"cargo","Check cargo and open the supply case",2.81,"sun")
	push(Vector3(0,0,8.32))
	barrier(O,3.489,1.66,0.,false,1.69)
	slab(Y*.107,Vector3(3.471,.21,1.652),"steel")
	for s in [-1.,1.]:
		slab(Vector3(1.66*s,.718,0),Vector3(.14,1.041,1.58),"cargo")
		slab(Vector3(0,.662,.741*s),Vector3(3.474,.902,.12),"cargo")
	for j in 8:
		disk(Vector3(-1.34+.381*j,.707,0),.158,.973,"alloy",12)
		disk(Vector3(-1.34+.381*j,1.135,0),.16,.074,"mint",12,0.,0)
	cargo_shutter=child("Supply case",Vector3(0,1.271,.796))
	slab(Vector3(0,0,-.816),Vector3(3.563,.146,1.71),"oxide")
	for s in [-1.,1.]:
		slab(Vector3(1.36*s,0,-.831),Vector3(.165,.221,1.779),"brass")
	end_child()
	site("cargo",Vector3(0,1.22,-.529),"Inspect supply case",1.67,4.)
	pop()
	flush()
