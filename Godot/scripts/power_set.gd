extends "res://scripts/pcrystal_pedestal.gd"
## Power crystal room around the table assembly.
## Stage frame = CORE, yaw 0. +Z is the viewer/south entry, -Z is behind the V workstation.
## No per-frame work of its own: the host drives core_light and update_pcrystal_pedestal().
const ZR_OUTLINE=[Vector2(.16,5.43),Vector2(-3.02,3.60),Vector2(-3.01,-.07),Vector2(-3.06,-3.65),Vector2(.04,-5.44),Vector2(3.22,-3.61),Vector2(3.21,-.05),Vector2(3.25,3.6)]
const ZR_APEX=Vector2(.04,-1.69)                       # where the two screens meet
const ZR_ENDS=[Vector2(-1.33,-2.48),Vector2(1.40,-2.48)]
const ZR_WALL=.30                                      # thickness, grows outward from the outline
const ZR_HIGH=4.4
const ZR_GRATE=4.46
var zr_gauges:Array[Label3D]=[]
var zr_last_sample=-1

func furnish_core():
	start("Power • Power crystal room",CORE)
	zr_materials()
	zr_shell()
	zr_lamps()
	zr_workstation()
	zr_column()
	zr_grate()
	pcrystal_prism(PackedVector2Array(ZR_OUTLINE),-.04,.012,"zr_deck")
	build_pcrystal_pedestal()
	for k in 3:
		site("pcrystal_seat",pcrystal_at(PCRYSTAL_LOBES[k],.76,0.,PCRYSTAL_TOP+.05),Naming.POWER_TITLE+" socket "+str(k+1),.2,2.6,O,k)
	zr_shield_panel()
	zr_lights()
	zr_stations()
	flush()

func zr_materials():
	if mats.has("zr_lamp"):return
	glow("zr_lamp","fff6f0",3.12)
	surface("zr_deck","brushed","34323e",2.8,9.,.61,.42,.46,.19,.95)
	surface("zr_wall","patina","453437",1.83,2.52,.38,.45,.58,.20,.87)
	surface("zr_base","patina","363139",2.14,2.11,.48,.35,.72,.25,.84)
	glow("zr_yellow","ffc81e",2.14)
	glow("zr_red","ff3010",2.3)
	glow("zr_key","ff7a14",.54)

## Point of an outline edge, t from its first to its second vertex.
func zr_on(i:int,t:float)->Vector2:
	return ZR_OUTLINE[i].lerp(ZR_OUTLINE[(i+1)%8],t)

func zr_out(a:Vector2,b:Vector2)->Vector2:
	var n=Vector2(b.y-a.y,a.x-b.x).normalized()
	return -n if n.dot((a+b)*.5)<0. else n

## Enter a frame on the a-b line: +Z faces into the room, X runs along the wall.
func zr_edge(a:Vector2,b:Vector2)->float:
	var n=zr_out(a,b)
	var m=(a+b)*.5
	push(Vector3(m.x,0.,m.y),atan2(-n.x,-n.y))
	return a.distance_to(b)

func zr_shell():
	# solid runs; the gaps are the east/west traversal (|z|<=1.6) and south entry (|x|<=1.48)
	var runs=[
		[zr_on(0,(.16+1.48)/3.18),zr_on(0,1.),0],
		[zr_on(1,0.),zr_on(1,(3.60-1.6)/3.67),1],
		[zr_on(2,(-.07+1.6)/3.58),zr_on(2,1.),2],
		[zr_on(3,0.),zr_on(3,1.),3],
		[zr_on(4,0.),zr_on(4,1.),3],
		[zr_on(5,0.),zr_on(5,(3.61-1.6)/3.56),2],
		[zr_on(6,(1.6+.05)/3.65),zr_on(6,1.),1],
		[zr_on(7,0.),zr_on(7,(3.25-1.48)/3.09),0]]
	for r in runs:zr_wall_run(r[0],r[1],r[2])
	# Backing posts cover the mitres where the two skins diverge.
	for j in [1,3,4,5,7]:
		var v:Vector2=ZR_OUTLINE[j]+ZR_OUTLINE[j].normalized()*.19
		disk(Vector3(v.x,ZR_HIGH*.5,v.y),.254,ZR_HIGH,"zr_base",6)
	# lintels only: nothing below 3.3 m in any opening
	for gap in [[zr_on(1,(3.60-1.6)/3.67),zr_on(2,(-.07+1.6)/3.58)],[zr_on(5,(3.61-1.6)/3.56),zr_on(6,(1.6+.05)/3.65)],
			[zr_on(7,(3.25-1.48)/3.09),zr_on(7,1.)],[zr_on(0,0.),zr_on(0,(.16+1.48)/3.18)]]:
		var w=zr_edge(gap[0],gap[1])
		box(Vector3(0,3.92,-.16),Vector3(w,.96,.24),"atrium_pier")
		box(Vector3(0,3.38,-.13),Vector3(w,.14,.32),"bronze")
		box(Vector3(0,4.15,-.02),Vector3(w,.05,.05),"gold",0.,0)
		pop()

## One solid run of wall, recessed bays between proud pilasters.
func zr_wall_run(a:Vector2,b:Vector2,kind:int):
	var w=zr_edge(a,b)
	barrier(Vector3(0,0,-ZR_WALL*.5),w,ZR_WALL,0.,false,ZR_HIGH)
	box(Vector3(0,ZR_HIGH*.5,-.24),Vector3(w,ZR_HIGH,.12),"atrium_pier")
	box(Vector3(0,.19,-.13),Vector3(w,.38,.25),"basalt")
	box(Vector3(0,4.14,-.13),Vector3(w,.52,.25),"oxide")
	for y in [.40,3.86]:
		box(Vector3(0,y,-.005),Vector3(w,.045,.035),"brass",0.,0)
	var bays=maxi(1,roundi(w/1.15))
	for j in bays+1:
		var x=clampf((float(j)/bays-.5)*w,-w*.5+.11,w*.5-.11)
		box(Vector3(x,ZR_HIGH*.5,-.11),Vector3(.20,ZR_HIGH,.22),"steel")
		box(Vector3(x,2.12,.004),Vector3(.07,3.1,.02),"bronze",0.,0)
		for y in [.62,1.02,3.24,3.64]:
			box(Vector3(x,y,.006),Vector3(.22,.14,.03),"gunmetal",0.,2)
	for j in bays:
		var x=((j+.5)/bays-.5)*w
		var pw=w/bays-.34
		if pw<.2:continue
		# warm copper door recess on the rear walls, dull metal elsewhere
		var face_mat="zr_wall" if kind==3 else "zr_base"
		box(Vector3(x,2.10,-.165),Vector3(pw,2.86,.05),face_mat)
		for s in [-1.,1.]:
			box(Vector3(x+s*(pw*.5-.035),2.10,-.12),Vector3(.07,2.98,.08),"bronze")
		box(Vector3(x,3.56,-.12),Vector3(pw,.09,.08),"bronze")
		for k in 4:
			box(Vector3(x,.72+k*.82,-.125),Vector3(pw-.16,.05,.04),"gunmetal",0.,2)
		if kind==2:zr_greeble(x,pw,j)
	pop()

## Flat panel on the east wall beside the pedestal (no barrier, so saved walking routes stay valid).
## Three module lamps, the three links that join them, a shield lamp and a readout.
func zr_shield_panel():
	sw_mats.clear()
	for k in 3:sw_mats.append(glow("sw_mod%d"%k,"ffb13c",1.5))
	for k in 3:sw_mats.append(glow("sw_link%d"%k,"6fe6ff",1.5))
	sw_mats.append(glow("sw_shield","58ff9a",1.5))
	push(Vector3(3.13,1.52,2.42),-PI*.5)
	box(Vector3(0,0,-.03),Vector3(1.04,1.18,.06),"gunmetal")
	for x in [-.53,.53]:box(Vector3(x,0,.0),Vector3(.03,1.2,.06),"bronze")
	for y in [-.6,.6]:box(Vector3(0,y,.0),Vector3(1.08,.03,.06),"bronze")
	var at=[Vector3(0,.43,.02),Vector3(.27,.08,.02),Vector3(-.27,.08,.02)]
	for k in 3:
		stick(at[k],at[(k+1)%3],.035,.012,"sw_link%d"%k,0,Z)
		disk(at[k]+Z*.02,.085,.03,"sw_mod%d"%k,16,Basis(X,PI/2.),0)
		text3(str(k+1),at[k]+Z*.045,.07,Color("1a1206"),0.,UI_FONT,6.)
	sw_text=text3("",Vector3(0,-.2,.03),.066,Color("bfefff"),0.,UI_FONT,8.)
	box(Vector3(0,-.47,.02),Vector3(.5,.14,.05),"brass")
	box(Vector3(0,-.47,.05),Vector3(.4,.075,.02),"sw_shield",0.,0)
	site("shield_switch",Vector3(0,-.4,.08),"City shield",.34,3.2,Z)
	pop()
	sw_shown=-1

## Blocky gold/brown machinery stacked in the recesses beside the workstation.
func zr_greeble(x:float,pw:float,seed_i:int):
	var r=RandomNumberGenerator.new()
	r.seed=313+seed_i
	var y=.55
	while y<3.25:
		var h=r.randf_range(.16,.34)
		var cut=r.randf_range(-.18,.18)*pw
		for part in [[-pw*.5,cut-.02],[cut+.02,pw*.5]]:
			var d=r.randf_range(.07,.17)
			var wide:float=part[1]-part[0]
			box(Vector3(x+(part[0]+part[1])*.5,y+h*.5,-.14+d*.5),Vector3(wide,h-.04,d),["brass","bronze","gold","gunmetal"][r.randi()%4])
			for k in 3:
				box(Vector3(x+part[0]+wide*(k+1)/4.,y+h*.5,-.137+d),Vector3(.025,h*.55,.01),"void",0.,2)
		y+=h

## Tall vented column lamp, facing +Z of the current frame.
func zr_vent_lamp(mat:String):
	box(Vector3(0,2.1,-.02),Vector3(.46,3.6,.10),"gunmetal")
	box(Vector3(0,2.1,.045),Vector3(.20,3.16,.03),mat,0.,0)
	for j in 27:
		box(Vector3(0,.55+j*.119,.085),Vector3(.34,.038,.05),mat,0.,0)
		box(Vector3(0,.61+j*.119,.085),Vector3(.40,.034,.07),"steel",0.,2)
	for s in [-1.,1.]:
		box(Vector3(s*.215,2.1,.07),Vector3(.045,3.4,.13),"steel")
	for y in [.30,3.90]:
		box(Vector3(0,y,.05),Vector3(.52,.22,.19),"bronze")

func zr_dot_strip():
	box(Vector3(0,2.05,0),Vector3(.14,3.0,.05),"gunmetal")
	for j in 20:
		box(Vector3(0,.72+j*.14,.035),Vector3(.095,.05,.03),"zr_lamp",0.,0)

func zr_lamps():
	# corner columns, set just inside the four side corners
	for i in [1,3,5,7]:
		var v:Vector2=ZR_OUTLINE[i]
		var n=v.normalized()
		var p=v-n*.24
		push(Vector3(p.x,0,p.y),atan2(-n.x,-n.y))
		zr_vent_lamp("zr_lamp")
		barrier(Vector3(0,0,.02),.52,.20,0.,false,4.)
		pop()
	# behind the operator, one on each rear wall
	for i in [3,4]:
		zr_edge(zr_on(i,0.),zr_on(i,1.))
		push(Vector3(0,0,.04))
		zr_vent_lamp("zr_yellow" if i==4 else "zr_lamp")
		barrier(Vector3(0,0,.03),.52,.14,0.,false,4.)
		pop()
		pop()
	# dotted strips on the jambs of the east and west openings
	for s in [-1.,1.]:
		for e in [-1.,1.]:
			push(Vector3(s*2.98,0,e*1.74),-s*PI*.5)
			zr_dot_strip()
			pop()

func zr_workstation():
	for k in 2:
		var end:Vector2=ZR_ENDS[k]
		var s=-1. if k==0 else 1.     # outer end along local X
		var d=(end-ZR_APEX).normalized()
		var n=Vector2(-d.y,d.x)
		if n.y<0.:n=-n
		var w=ZR_APEX.distance_to(end)
		var m=(ZR_APEX+end)*.5
		push(Vector3(m.x,0,m.y),atan2(n.x,n.y))
		barrier(Vector3(0,0,-.25),w,.50,0.,false,1.18)
		# red screen fascia, facing the table
		box(Vector3(0,.99,-.05),Vector3(w,.27,.09),"ebony")
		box(Vector3(0,1.132,-.02),Vector3(w,.022,.05),"bronze",0.,0)
		for j in 4:
			var x=(j-1.5)*w*.235
			box(Vector3(x,.995,-.001),Vector3(.29,.135,.012),"void",0.,0)
			for row in 2:
				for c in 7:
					var bits=(k*5+j*7+row*3+c*11)%9
					box(Vector3(x-.111+c*.037,1.025-row*.06,.008),Vector3(.027,.020+.008*(bits%3),.006),"zr_red",0.,2)
					if bits&1:box(Vector3(x-.111+c*.037,1.000-row*.06,.008),Vector3(.014,.010,.006),"zr_red",0.,2)
		# keyboard bed sloping down to the operator
		push(Vector3(0,1.075+.003*k,-.29),Basis(X,-.17))
		box(O,Vector3(w,.055,.44),"gunmetal")
		box(Vector3(0,.022,-.225),Vector3(w,.045,.035),"bronze")
		for row in 4:
			for c in 16:
				var bits=(k*3+row*5+c*7)%11
				var mat="zr_key" if bits<2 else ("zr_red" if bits==4 else ("bronze" if bits<7 else "steel"))
				box(Vector3((c-7.5)*w*.047+s*.139,.038,-.13+row*.082),Vector3(w*.038,.020,.052),mat,0.,2)
		pop()
		# Instruments on the operator side stay clear of the silhouette from the table.
		push(Vector3(s*.184,1.006,-.588),Basis(Y,PI)*Basis(X,-1.095))
		box(Vector3(0,0,-.042),Vector3(w*.741,.207,.083),"steel")
		box(Vector3(0,0,-.012),Vector3(w*.714,.134,.032),"void",0.,0)
		for sgn in [-1.,1.]:
			box(Vector3(0,sgn*.083,.001),Vector3(w*.734,.016,.016),"brass",0.,0)
		var screen=text3("",Z*.015,.058,Color(1.94,.63,.18),0.,UI_FONT,8.)
		zr_gauges.append(screen)
		var gauge=site("sensor",Z*.035,"Expand "+("output and charge" if k==0 else "shield and efficiency"),.292,2.26,Z,k)
		gauge["reading"]=0 if k==0 else 2
		pop()
		# recessed dark body, green outer cheek
		box(Vector3(0,.79,-.27),Vector3(w*.96,.16,.36),"zr_base")
		box(Vector3(s*(w*.5-.035),.93,-.26),Vector3(.07,.36,.48),"verdigris")
		# blocky gold slotted supports
		for x in [-w*.30,w*.30]:
			shade(Vector3(x,0.,-.26),1.27,1.13)
			box(Vector3(x,.055,-.26),Vector3(.34,.11,.46),"zr_base")
			for e in [-1.,1.]:
				box(Vector3(x+e*.095,.41,-.26),Vector3(.085,.62,.30),"bronze")
				box(Vector3(x+e*.095,.66,-.26),Vector3(.11,.12,.36),"alloy")
			for y in [.20,.39,.58]:
				box(Vector3(x,y,-.26),Vector3(.11,.055,.24),"zr_base",0.,2)
		pop()
	box(Vector3(ZR_APEX.x,1.076,ZR_APEX.y-.31),Vector3(.146,.106,.571),"steel",Basis(X,-.17))
	for j in 4:
		box(Vector3(ZR_APEX.x,1.167-.019*j,ZR_APEX.y-.125-.11*j),Vector3(.085,.012,.049),"zr_key",Basis(X,-.17),0)
	site("core",Vector3(ZR_APEX.x,1.16,ZR_APEX.y-.36),"Run coupler from the workstation",.55,3.2)

func sample_zr_meters():
	if cam.position.distance_squared_to(CORE)>144. or zr_gauges.size()!=2:return
	var sample=floori(tick*5.)
	if sample==zr_last_sample:return
	zr_last_sample=sample
	var v=metrics()
	zr_gauges[0].text="OUT   %s     /     %s   %s"%[v[0],Naming.POWER_CAPS,v[1]]
	zr_gauges[1].text="SHIELD   %s     /     EFF   %s"%[v[2],v[4]]

## Secondary core glow in the rear corner, behind the V.
func zr_column():
	push(Vector3(-2.402,0,-3.284))
	round_stop(O,.30,4.)
	disk(Y*.14,.30,.28,"bronze",12)
	disk(Y*2.05,.082,3.6,"core_power",8,0.,0)
	for y in [.34,1.05,1.76,2.47,3.18,3.86]:
		disk(Y*y,.19,.10,"bronze",12)
		disk(Y*(y+.075),.155,.035,"gunmetal",16)
	for j in 4:
		var a=j*PI*.5+PI*.25
		stick(face(a)*.175+Y*.3,face(a)*.175+Y*3.9,.028,.028,"copper")
	disk(Y*4.12,.27,.42,"oxide",12)
	light(Vector3(0,2.1,.45),"ffa432",.61,2.42)
	pop()

## Open grated roof, clipped to the room outline.
func zr_grate():
	for j in 13:
		var z=(j-6)*.8
		var half=3.12*clampf((5.43-absf(z))/1.83,0.,1.)
		if half>.2:box(Vector3(.03,ZR_GRATE,z),Vector3(half*2.,.10,.11),"gunmetal")
	for j in 9:
		var x=(j-4)*.72
		var half=minf(5.43-absf(x)*1.83/3.12,5.3)
		box(Vector3(x+.03,ZR_GRATE+.09,0),Vector3(.09,.09,half*2.),"steel")
	for i in 8:
		var w=zr_edge(zr_on(i,0.),zr_on(i,1.))
		box(Vector3(0,ZR_GRATE+.05,-.14),Vector3(w+.14,.22,.34),"oxide")
		pop()

func zr_lights():
	# systems.gd writes core_light.light_energy every frame: it must exist
	core_light=light(Vector3(0,3.45,.55),"ff9e6a",1.3,5.2)
	for p in [Vector3(-2.3,2.5,-3.1),Vector3(2.3,2.5,-3.1),Vector3(0,3.2,3.4)]:
		light(p,"cdd7ef",.72,3.8)

## Distribution stations in the adjoining service aisle.
func zr_stations():
	for j in 3:
		var a=j*TAU/3.+PI/3.
		# the rear terminal moves out so there is room between it and the apex
		terminal(face(a)*(7.4 if j==1 else 6.6),a+PI,"sensor","Inspect "+Naming.POWER+" distribution",2.54,"sun")
	for j in [2,6,10,11,14]:
		var a=j*PI/8.
		wall_bank(face(a)*11.41,a+PI,3.281)
	trim_ring(8.67,.02,.048,"sun")
