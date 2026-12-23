extends "res://scripts/glider.gd"
## Mission-only site. Kept out of the city travel graph and built on first transit.
const EARTH_COMMAND=Vector3(3900.,0.,0.)
const RECEIVER=Vector3(0.,1.47,18.8)
var bunker:Node3D
var earth_pool:MeshInstance3D
var earth_lamp:OmniLight3D
var earth_panel:Label3D
var return_time=-1.
var transit_flash=0.
func earth_build():
	if bunker:return
	start("Earth Command",EARTH_COMMAND)
	bunker=stage
	surface("concrete","ashlar","8a8e91",5.72,1.7,.59,.81,.012,.18,.94)
	surface("sg_floor","aggregate","68737a",4.96,5.88,.72,.392,.24,.211,.93)
	plain("caution","edac38",.41,.26)
	plain("service","9d2e23",.43,.31)
	plain("military","465849",.48,.48)
	glow("alert","ff4319",3.8)
	glow("work","e4f6ff",3.41)
	glow("terminal","0c394a",.54)
	glass("observation","acb6b9",.074,.073)
	box(Vector3(0,-.16,9),Vector3(19,.32,27),"sg_floor")
	box(Vector3(0,11.82,9),Vector3(19,.57,27),"concrete")
	for z in [-4.25,22.25]:
		box(Vector3(0.,5.75,z),Vector3(19,11.5,.5),"concrete")
	for s in [-1.,1.]:
		box(Vector3(s*9.25,5.75,9),Vector3(.5,11.5,27),"concrete")
		for i in 7:
			var z=-3.42+i*4.1
			slab(Vector3(8.84*s,5.62,z),Vector3(.34,11.24,.58),"concrete")
			stick(Vector3(s*8.73,7.6,z),Vector3(s*6.,11.,z),.59,.67,"alloy")
			box(Vector3(s*4.49,11.08,z),Vector3(9.,.61,.589),"steel")
			if i==0:
				for y in [2.06,2.34,5.373]:
					rod(Vector3(8.513*s,y,-4.),Vector3(8.513*s,y,22.),.084,"service" if y<2.1 else "alloy")
			for y in [2.21,5.373]:
				box(Vector3(s*8.488,y,z),Vector3(.299,.538,.125),"steel")
			if i<5:
				for y in [6.28,6.51,6.74]:
					rod(Vector3(s*8.32,y,z),Vector3(s*8.32,y,z+4.1),.089,"steel")
				stick(Vector3(s*8.33,6.14,z),Vector3(s*8.77,5.89,z),.12,.14,"alloy")
			if i<5:
				slab(Vector3(8.437*s,4.711,z),Vector3(.41,.661,.995),"steel")
				box(Vector3(8.211*s,4.642,z),Vector3(.066,.417,.839),"work",0.,0)
				light(Vector3(7.81*s,4.36,z),"cce5ff",4.3,7.4)
			if i%2==0:
				slab(Vector3(s*3.88,10.58,z),Vector3(2.81,.359,1.332),"steel")
				for k in 3:box(Vector3(s*3.88,10.376,z+(k-1)*.389),Vector3(2.49,.068,.19),"work",0.,0)
				light(Vector3(s*3.88,9.88,z),"edf6ff",8.21,12.1)
		for z in [2.83,11.04]:
			push(Vector3(8.695*s,0.,z),-s*PI*.5)
			box(Y*1.889,Vector3(3.889,3.778,.295),"steel")
			for k in [-1.,1.]:
				slab(Vector3(.801*k,1.758,.196),Vector3(1.548,3.473,.184),"military")
				for n in 4:box(Vector3(.801*k,.47+n*.807,.321),Vector3(1.528,.115,.147),"steel")
			box(Y*3.88,Vector3(1.128,.154,.18),"alert",0.,0)
			text3("BLAST DOOR   /   SEALED",Vector3(0.,3.212,.371),.167)
			pop()
		box(Vector3(s*3.61,.008,5.61),Vector3(.096,.012,17.1),"caution",0.,0)
		for k in 2:
			rod(Vector3(4.9*s+k*.31,0.,-3.64),Vector3(4.9*s+k*.31,11.5,-3.64),.126,"service" if k else "steel")
	# Walkable steel ramp. The handrails follow the same grade as terrain().
	box(Vector3(0.,.758,.5),Vector3(3.65,.184,3.),"plate")
	box(Vector3(0.,.333,5.),Vector3(3.65,.184,6.06),"plate",Basis(X,atan(.85/6.)))
	for s in [-1.,1.]:
		for i in 10:
			var z=-1.+i
			var rise=ramp_y(z)
			rod(Vector3(1.788*s,0.,z),Vector3(1.788*s,rise+1.04,z),.048,"alloy")
			if i==9:continue
			for height in [.04,.489,1.04]:
				rod(Vector3(1.788*s,rise+height,z),Vector3(1.788*s,ramp_y(z+1.)+height,z+1.),.048,"caution" if height>1. else "steel")
		for k in 12:
			box(Vector3(s*1.48,ramp_y(2.25+k*.5)+.009,2.25+k*.5),Vector3(.19,.016,.291),"caution",Basis(X,atan(.85/6.)),0)
		stick(Vector3(2.38*s,.06,-1.86),Vector3(2.38*s,2.37,0.),.729,.81,"steel")
	for s in [-1.,1.]:
		for k in 3:
			var rail=Vector3(s*(4.12+k*.219),0.,-1.47)
			rod(rail,rail+Y*10.98,.088,"alloy" if k!=1 else "service")
			for y in [1.52,4.27,7.02,9.77]:
				box(rail+Y*y,Vector3(.224,.129,.286),"steel")
		for j in 13:
			var z=-1.1+j*1.08
			box(Vector3(3.317*s,.009,z),Vector3(.31,.014,.549),"caution",.48*s,0)
	for y in [7.57,8.92]:
		box(Vector3(0.,y,-1.55),Vector3(17.86,.211,.292),"steel")
	for j in 16:
		var x=-8.8+1.1*j
		stick(Vector3(x,7.57,-1.55),Vector3(x+.55,8.92,-1.55),.116,.119,"alloy")
		stick(Vector3(x+.55,8.92,-1.55),Vector3(x+1.1,7.57,-1.55),.116,.119,"alloy")
	var hub=Y*3.49
	for j in 108:
		push(hub,Basis(Z,j*TAU/108.))
		box(Y*3.055,Vector3(.18,.837,.574),"steel")
		box(Y*3.085+Z*.311,Vector3(.169,.478,.114),"alloy")
		for r in [2.704,2.822,3.378]:
			box(Y*r+Z*.312,Vector3(r*.06,.071,.184),"silver")
		if j%3==0:
			for s in [-1.,1.]:stick(Vector3(0.,3.26,.399),Vector3(.147*s,2.973,.399),.034,.041,"ebony",0)
			box(Vector3(.0,3.04,.398),Vector3(.205,.021,.029),"ebony",0.,0)
		pop()
	for j in 9:
		glow("earth_lock"+str(j),"ff5019",.13)
		push(hub,Basis(Z,TAU*j/9.))
		slab(Vector3(0.,3.401,.24),Vector3(.839,.68,.67),"steel")
		for s in [-1.,1.]:
			stick(Vector3(0.,2.818,.537),Vector3(.464*s,3.611,.537),.217,.258,"alloy")
			stick(Vector3(0.,2.912,.687),Vector3(.321*s,3.493,.687),.084,.042,"earth_lock"+str(j),0)
		box(Vector3(.0,3.501,.609),Vector3(.448,.209,.081),"earth_lock"+str(j),0.,0)
		pop()
	earth_pool=unique(aperture.mesh,hub,aperture.material_override.duplicate())
	earth_pool.scale=Vector3.ONE*(2.68/2.325)
	earth_lamp=light(hub+Z*.84,"55baff",9.,11.)
	# Operations behind blast glass. A clear passage on the right connects both rooms.
	box(Vector3(0,7.611,16.),Vector3(18,7.222,.54),"concrete")
	box(Vector3(0,4.18,19.),Vector3(18,.359,6),"concrete")
	box(Vector3(-1.81,.47,16.),Vector3(14.38,.94,.51),"concrete")
	box(Vector3(-1.81,2.487,16.),Vector3(14.38,3.112,.071),"observation",0.,0)
	for x in [-8.87,-6.03,-3.21,-.39,2.48,5.32]:
		slab(Vector3(x,2.052,16.),Vector3(.18,4.1,.67),"steel")
	for y in [.96,3.96]:box(Vector3(-1.81,y,16.),Vector3(14.38,.15,.58),"alloy")
	text3("EARTH   COMMAND",Vector3(0.,5.47,15.697),.761,Color("f4f3de"),PI)
	text3("CONTROL    /    28",Vector3(7.19,4.377,15.697),.288,Color("ecc884"),PI)
	text3("LEVEL   28",Vector3(0.,8.61,-3.71),.75)
	for x in [-4.,0.,4.]:
		slab(Vector3(x,.507,18.71),Vector3(2.378,1.014,.92),"military")
		slab(Vector3(x,1.025,18.823),Vector3(2.472,.095,1.129),"alloy")
		for s in [-1.,1.]:
			if x==0 and s>0:continue
			var v=Vector3(x+(.579*s if x!=0 else .0),1.476,18.724)
			box(v-Y*.392,Vector3(.214,.061,.136),"steel")
			slab(v,Vector3(1.074,.789,.218),"ebony")
			box(v+Z*.116,Vector3(.979,.668,.026),"terminal",0.,0)
			if x!=0:
				for j in 9:box(v+Vector3(-.334+j*.084,-.062,.134),Vector3(.055,.119+.203*sin(j*1.16+x)*.5,.016),"a_soft",0.,0)
				text3("BUFFER   /   0"+str(int(absf(x))),v+Vector3(0.,.211,.149),.078)
			slab(v+Vector3(0.,-.38,.382),Vector3(.719,.031,.249),"steel",0.,0)
			for k in 4:box(v+Vector3(0.,-.359,.314+k*.044),Vector3(.66,.013,.024),"alloy",0.,0)
		if x==0:
			for side in [-1.,1.]:
				var pod=Vector3(side*.922,1.293,18.8)
				slab(pod,Vector3(.45,.427,.443),"ebony")
				for k in 4:
					box(pod+Vector3(.0,k*.076-.118,.228),Vector3(.383,.043,.02),"alloy")
					box(pod+Vector3(.124,k*.076-.118,.241),Vector3(.052,.021,.016),"alert" if k==1 else "ice",0.,0)
		box(Vector3(x,3.895,19.01),Vector3(1.88,.106,.641),"work",0.,0)
		light(Vector3(x,3.55,19.),"fff0d3",2.832,5.81)
	earth_panel=text3("SHIELD DATA\nAWAITING TRANSFER",RECEIVER+Z*.068,.087,Color("74fcfc"))
	flush()

func ramp_y(z:float)->float:
	return clampf((8.-z)/6.,0.,1.)*.85
func terrain(p:Vector3)->float:
	if p.x>3800.:return ramp_y(p.z) if absf(p.x-EARTH_COMMAND.x)<1.81 and p.z>=-1. else 0.
	return super.terrain(p)
func zone_of(p:Vector3)->String:
	if p.x>3800.:return "earth_command" if bunker and away else ""
	return super.zone_of(p)
func collision(p:Vector3,rad=PLAYER_RADIUS):
	if p.x<3800.:return super.collision(p,rad)
	var x=absf(p.x-EARTH_COMMAND.x)
	var z=p.z
	if x>8.14-rad or z>22.-rad or z< -3.47+rad:return true
	if absf(z-16.)<.34+rad and p.x-EARTH_COMMAND.x<5.43+rad:return true
	if absf(z-18.8)<.597+rad and minf(x,absf(x-4.))<1.245+rad:return true
	if z<8.+rad and z> -1.1-rad and absf(x-1.788)<.05+rad:return true
	if z<.77+rad and z> -2.14-rad and x<3.57+rad:return true
	return false

func find_target():
	if not away:return super.find_target()
	var v=EARTH_COMMAND+RECEIVER-cam.position
	if v.length()<3.01 and v.dot(-cam.basis.z)>0. and v.cross(cam.basis.z).length()<.85 and cam.position.z>19.1:
		return {"at":EARTH_COMMAND+RECEIVER,"tag":"handoff","name":"Deliver shield data" if return_time<0. else "Check return link"}
	return {}
func activate():
	if not away or overlay!="":
		super.activate()
		return
	if find_target().is_empty():return
	if return_time>=0.:
		notify("Earth Command connection","Gate open" if return_time>5. else "Dialing Star City")
		return
	return_time=0.
	quest_event("handoff")
	sound.cue("signal",-12.,1.)
	earth_panel.text="TRANSFER VERIFIED\nDIALING STAR CITY"

func transit(to_earth:bool):
	if assisted:cancel_navigation(false)
	away=to_earth
	transit_flash=1.
	if away:
		earth_build()
		bunker.visible=true
		return_time=-1.
		earth_panel.text="SHIELD DATA\nAWAITING TRANSFER"
		feet=EARTH_COMMAND+Vector3(0.,.85,1.32)
		toggle_gate()
	else:
		bunker.visible=false
		feet=A_ROOT+Vector3(0.,A_DECK,3.74)
	yaw=PI
	pitch=0.
	dial_focus=0.
	move_eyes()
	update_zone()
	update_culling()
	if not away:quest_event("returned")
	else:notify("Earth Command","Follow the ramp. Enter control through the side door on your left.",6.)
	sound.cue("engage",-12.,1.21)
func frame(delta:float,manual=false):
	super.frame(delta,manual)
	transit_flash=maxf(0.,transit_flash-delta*1.59)
	if not away:
		if gate_phase=="open" and address_length==8 and tour_kind=="" and overlay=="" and active_room=="gate":
			var v=feet-A_ROOT
			if absf(v.x)<1.54 and v.z>.0 and v.z<1.21:transit(true)
		return
	if return_time>=0. and return_time<=5.:
		var locks=mini(8,int(return_time/.55))
		return_time+=delta
		if mini(8,int(return_time/.55))!=locks:
			sound.cue("clamp",-10.,1.,EARTH_COMMAND+Y*3.)
		if return_time>5.:earth_panel.text="TRANSFER VERIFIED\nLINK OPEN"
	earth_pool.visible=gate_phase=="close" or return_time>4.4
	var radius=smoothstep(4.4,5.,return_time) if return_time>=0. else (1.-smoothstep(.0,.91,gate_clock) if gate_phase=="close" else 0.)
	earth_pool.material_override.set_shader_parameter("iris",radius)
	earth_lamp.light_energy=radius*11.
	var count=mini(8,int(return_time/.55)) if return_time>=0. else (8 if gate_phase=="close" else 0)
	for i in 9:
		mats["earth_lock"+str([1,8,2,7,3,6,4,0,5][i])].emission_energy_multiplier=4.1 if i<count else .13
	if return_time>5. and feet.z<1.27 and feet.z>.5 and absf(feet.x-EARTH_COMMAND.x)<1.57:transit(false)
