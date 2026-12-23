extends "res://scripts/maintenance.gd"

func repository():
	start("Archives • crystal library",LIBRARY)
	for j in [2,5,6,7,9,10,11,12,13,14,15]:
		var a=j*PI/8.
		push(face(a)*10.632,a+PI)
		barrier(O,3.89,1.026,0.,false,4.3)
		slab(Vector3(0,2.094,-.298),Vector3(3.852,4.197,.432),"basalt")
		for i in 5:
			var level=.254+i*.791
			slab(Y*level,Vector3(3.9,.118,.948),"oxide")
			box(Y*(level+.024)+Z*.481,Vector3(3.81,.041,.018),"gold",0.,0)
			for k in 9:
				var x=(k-4)*.392
				var h=rnd.randf_range(.342,.642)
				var c=["alloy","copper","oxide","steel","brass","basalt","quilt","hide"][(j+i+3*k)%8]
				slab(Vector3(x,level+h*.5+.063,.129),Vector3(.315,h,.363),c)
				box(Vector3(x,level+.193,.324),Vector3(.267,.043,.029),["violet","azure","sun","mint"][(k+j+2*i)%4],0.,2)
				box(Vector3(x,level+.29,.324),Vector3(.124,.021,.027),"gold",0.,2)
		for s in [-1.,1.]:
			post(Vector3(1.827*s,0,.206),.261,4.381,"copper")
		crest(Vector3(0.,3.949,.423),.416,"brass","violet")
		pop()
	round_stop(O,2.277,4.)
	taper(Y*.449,2.307,1.776,.876,"ebony",8)
	disk(Y*.943,2.116,.189,"brass",8)
	disk(Y*1.112,1.925,.139,"steel",8)
	index_arm=child("Crystal memory")
	for j in 9:
		var a=j*TAU/9.
		var q=face(a)*1.149
		var h=1.23+.39*sin(a*3.)
		taper(q+Y*(1.21+h*.5),.266,.221,h,"cobalt",6,a,0)
		taper(q+Y*(1.21+h+.194),.219,.013,.394,"violet",6,a,0)
		taper(q+Y*(1.21+h*.5),.121,.084,h,"ice",6,a,0)
		disk(q+Y*1.254,.289,.154,"gold",8,a,0)
	for j in 4:
		torus(Y*(1.659+j*.532),1.671,.022,"violet",Basis(X,.086+j*.076),0,48)
	end_child()
	taper(Y*2.552,.58,.43,2.729,"aqua",8,0.,0)
	taper(Y*2.511,.19,.11,2.658,"violet",8,0.,0)
	taper(Y*4.237,.44,.019,.683,"ice",8,0.,0)
	light(Y*3.32,"9379ff",5.,7.)
	site("archive",Vector3(0,2.173,0),"Read a crystal record",2.15,5.12)
	for a in [.964,3.032,4.88]:
		terminal(face(a)*5.6,a+PI,"archive","Read a crystal record",2.33,"violet")
	trim_ring(3.862,.026,.06,"violet")
	flush()
func marine_lab():
	start("Reef lab • live specimens",GARDEN)
	for j in [2,4,6,8,10,12,14]:
		var a=j*PI/8.
		push(face(a)*7.95,a+PI)
		round_stop(O,1.26,3.32)
		disk(Y*.261,1.254,.506,"alloy",12)
		taper(Y*.657,1.109,.859,.319,"oxide",12)
		disk(Y*.842,.937,.118,"mint",16,0.,0)
		disk(Y*1.926,.967,2.034,"tint",32,0.,0)
		disk(Y*.992,.937,.167,"sand",16)
		for k in 4:
			var q=face(PI*k*.5)*.961
			rod(q+Y*.823,q+Y*2.963,.041,"brass")
			corallite(q*.52+Y*1.024,Y,.517,3,"rose" if (j+k)%2 else "reef")
		taper(Y*3.048,1.041,.867,.267,"alloy",16)
		trim_ring(.962,2.894,.059,"ice",32)
		light(Y*2.69,"4ffbdf",1.361,3.31)
		slab(Vector3(0,.515,1.097),Vector3(.878,.332,.128),"void")
		text3("R E E F   %02d"%int(j/2),Vector3(0,.516,1.176),.127,FACE)
		var s=site("specimen",Vector3(0,1.564,.931),"Examine coral culture",1.07,3.92)
		s["which"]=int(j/2)-1
		pop()
	table(O,5.87,1.342,0.,1.067,"ivory")
	for j in 8:
		push(Vector3(-2.479+.741*j,1.067,.07))
		disk(Y*.103,.278,.207,"oxide",12)
		disk(Y*.411,.193,.448,"aqua",12,0.,0)
		disk(Y*.661,.218,.089,"alloy",12)
		disk(Y*.313,.041,.167,"mint" if j%2 else "sun",8,0.,0)
		pop()
	terminal(Vector3(-3.65,0,3.991),1.127,"plotter","Inspect sonar contacts",2.041,"mint")
	terminal(Vector3(3.65,0,3.991),-1.127)
	flush()
func observatory():
	start("Crown • sidereal instrument",SKY)
	stepped(O,4.192,2,.291,.151,"ebony","gold","ice")
	round_stop(O,2.59,5.9)
	taper(Y*.624,2.359,1.93,.643,"steel",16)
	disk(Y*.949,2.183,.22,"brass",16)
	disk(Y*1.114,1.961,.148,"void",24)
	trim_ring(1.853,1.191,.033,"ice")
	var chart=starfield(Y*3.524,2.515,.177,730,"azure")
	focus_charts.append(chart)
	for j in 3:
		torus(Y*3.524,2.69+.058*j,.068,"gold",rot(j*2.17)*Basis(X,1.3+.315*j),0,80)
	light(Y*3.109,"60d6ff",4.169,7.217)
	site("chart",Y*2.782,"Change the chart destination",2.19,5.72)
	for j in [0,4,8,13]:
		var a=j*TAU/16.
		terminal(face(a)*6.714,a+PI,"sky","Change the sky lighting",2.189,"ice")
	for j in [2,5,11,14]:
		var a=j*PI/8.
		var bearing=deg_to_rad({2:29.95,5:85.0,11:275.0,14:330.05}[j])
		push(face(a)*8.817,bearing)
		round_stop(O,.682,2.012)
		disk(Y*.122,.629,.226,"basalt",12)
		disk(Y*.669,.139,1.119,"alloy",12)
		taper(Y*1.243,.371,.243,.301,"brass",12)
		rod(Vector3(0,1.511,-.671),Vector3(0,1.267,.861),.194,"steel",1,16)
		for z in [-.651,-.448,.227,.686]:
			rod(Vector3(0,1.409-z*.15,z),Vector3(0,1.396-z*.15,z+.076),.227,"brass",1,16)
		disk(Vector3(0,1.519,-.695),.149,.046,"cobalt",16,Basis(X,1.413),0)
		var scope=site("scope",Vector3(0,1.5,-.474),"Look through the telescope",.89,3.)
		scope["lens"]=here(Vector3(0.,1.268,1.147))
		scope["bearing"]=PI+bearing
		pop()
	flush()
func plaza_details():
	start("Plaza • watch stations",PLAZA)
	for s in [-1.,1.]:
		terminal(Vector3(5.477*s,0,-6.621),-.81*s,"shield","Send a shield pulse",2.314)
		# Suspended instruments flank the open approach. Keep the side passages clear.
		push(Vector3(9.31*s,0.,-9.274),-.615*s)
		barrier(O,3.541,1.162,0.,false,3.712)
		slab(Y*1.794,Vector3(3.495,3.621,1.079),"steel")
		slab(Y*1.793+Z*.548,Vector3(3.111,3.281,.096),"ebony")
		for k in 3:
			marks(Vector3((k-1)*.815,1.864,.624),.225,7,k+4,"honey" if k==1 else "dim",true)
		box(Y*3.632,Vector3(3.524,.117,1.116),"brass")
		pop()
	flush()
