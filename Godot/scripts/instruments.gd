extends "res://scripts/city.gd"

const Dash=preload("res://scripts/telemetry.gd")
const DAIS=1.05
const LOCK_ORDER=[1,4,2,5,3,6,0]
const GATE_POINT=Vector3(0.,294.335,-52.)
const GATE_R=2.325
var tick=0.
## Three sockets, each seated or removed. Socket 1 is the coupler the older controls already drive.
var module_seated:=[false,true,true]
var boost:bool:
	get:return module_seated[0]
	set(value):module_seated[0]=value
## Total output by number of seated modules. No module, no output; nothing else is drained.
const POWER_PCT=[0,20,50,100]
const POWER_MAX_TW=52.01
var shield_on:=true
var shield_field:=1.
var module_lift:=[0.,0.,0.]
var sw_mats:Array=[]
var sw_text:Label3D
var sw_shown:=-1
func module_count()->int:return module_seated.count(true)
func power_pct()->int:return POWER_PCT[module_count()]
func shield_up()->bool:return shield_on and module_count()>0
var core_blend=0.
var gate_phase="idle"
var gate_clock=0.
var lock_count=0
var address_length=7
const EARTH_ORDER=[1,4,2,5,3,6,7,0]
var seat_lights:StandardMaterial3D
var core_light:OmniLight3D
var core_power:StandardMaterial3D
var rotor:Node3D
var gate_outer:Node3D
var gate_locks:Array=[]
var aperture:MeshInstance3D
var gate_glow:OmniLight3D
var gate_state:Label3D
var orreries=[]
var motes=[]
var transporter:Node3D
var lift_fx:OmniLight3D
var pad_timer=0.
var stairways=[]
var shield_timer=0.
var sample_timer=0.
var periodic=0.
var practice=false

func metrics()->Array:
	var load_kw=0. if gate_phase=="idle" else (8.57 if gate_phase=="open" else .87*lock_count+1.)
	var live=module_count()>0
	var output=POWER_MAX_TW*power_pct()*.01+(.32*sin(tick*.87)+.09*sin(tick*2.3)+load_kw if live else 0.)
	var charge=96.42-.23*core_blend-.012*load_kw+.134*sin(tick*.43)+.046*cos(tick*.94)
	var shield=99.25+.133*cos(tick*.77)+.043*sin(tick*1.4)+.14*core_blend-.02*load_kw
	var efficiency=97.07+.72*core_blend-.06*load_kw+.18*sin(tick*.64)+.063*cos(tick*1.02)
	var lock="STANDBY"
	if gate_phase=="dial":lock="%d / %d"%[lock_count,address_length]
	if gate_phase=="open" or gate_phase=="forming":lock="LOCKED"
	if gate_phase=="close":lock="CLOSING"
	return ["%.2f TW"%output,"%.2f %%"%charge if live else "--","%.2f %%"%shield if shield_up() else "DOWN",lock,"%.2f %%"%efficiency if live else "--"]
func instrument_texture():
	screen_source=SubViewport.new()
	screen_source.size=Vector2i(840,480)
	screen_source.disable_3d=true
	screen_source.transparent_bg=false
	screen_source.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(screen_source)
	wall_display=Dash.new()
	wall_display.model=self
	wall_display.size=screen_source.size
	screen_source.add_child(wall_display)
	var screen=StandardMaterial3D.new()
	screen.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_texture=screen_source.get_texture()
	screen.albedo_color=Color(1.26,1.32,1.41)
	screen.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mats["screen"]=screen
	seat_lights=glow("chair_power","2bc5ff",.27)
	core_power=glow("core_power","ffad22",2.5)
	for j in 8:
		glow("lock"+str(j),"5edbff",.16)
func update_telemetry(delta:float):
	sample_timer-=delta
	if sample_timer<=0.:
		sample_timer=.125
		screen_source.render_target_update_mode=SubViewport.UPDATE_ONCE
		wall_display.queue_redraw()
func readout(p:Vector3,w:float,b=0.,name_text="Expand power readings",tag="sensor",reach=3.9):
	push(p,b)
	var h=w*4./7.
	slab(Z*-.082,Vector3(w+.154,h+.142,.148),"steel")
	slab(Z*-.036,Vector3(w+.085,h+.085,.071),"brass")
	box(O,Vector3(w+.012,h+.012,.023),"void",0.,0)
	shape("panel",Z*.013,Vector3(w,h,1.),"screen",0.,0)
	var i=site(tag,Z*.042,name_text,w*.53,reach,Z)
	i["screen_tr"]=stage.global_transform*pose
	i["size"]=Vector2(w,h)
	for s in [-1.,1.]:
		box(X*s*(w*.5+.057)+Y*(h*.24),Vector3(.025,h*.49,.038),"ice",0.,2)
	pop()
func keybank(p:Vector3,width:float,seed_i=1,lit="azure"):
	push(p)
	var dz=.043
	slab(O,Vector3(width,.042,.302),"void",0.,0)
	for k in 9:
		var x=(k-4.)*(width/9.6)
		var l=(k+seed_i)%4
		slab(Vector3(x,.026,-.071),Vector3(width*.089,.027,.083),["brass","oxide","alloy","dim"][l],0.,2)
		box(Vector3(x,.044,-.071),Vector3(width*.046,.012,.021),lit if k%3 else "sun",0.,2)
		for j in 2:
			box(Vector3(x,.031,dz+.061*j),Vector3(width*.074,.023,.033),["alloy","steel","brass","dim"][(l+j)%4],0.,2)
	pop()

func terminal(p:Vector3,b=0.,type="sensor",message="Expand power readings",width=2.24,glow_strip="azure"):
	push(p,b)
	shade(O,width*1.72,1.996)
	barrier(O,width+.16,1.02,0.,false,1.64)
	slab(Y*.082,Vector3(width-.08,.166,.98),"basalt")
	slab(Y*.183,Vector3(width-.21,.069,.824),"brass")
	slab(Vector3(0,.478,-.09),Vector3(width-.45,.66,.59),"steel",Basis(X,.153))
	for s in [-1.,1.]:
		stick(Vector3(s*width*.321,.16,.24),Vector3(s*width*.46,.95,-.21),.167,.42,"oxide")
		stick(Vector3(s*width*.327,.18,.399),Vector3(s*width*.46,.96,.009),.061,.076,"gold",0)
		stick(Vector3(s*width*.172,.24,.241),Vector3(s*width*.172,.91,.35),.041,.074,glow_strip,0)
	slab(Y*.874,Vector3(width+.1,.18,1.03),"copper")
	push(Vector3(0,.978,0),Basis(X,.103))
	slab(O,Vector3(width,.081,1.01),"ebony")
	keybank(Vector3(0,.05,.248),width*.54,3,glow_strip)
	for s in [-1.,1.]:
		disk(Vector3(s*width*.386,.075,.261),.146,.082,"brass",12,0.,0)
		disk(Vector3(s*width*.386,.122,.261),.107,.023,glow_strip,12,0.,0)
		disk(Vector3(s*width*.386,.14,.261),.063,.019,"void",12,0.,0)
		box(Vector3(s*width*.386,.15,.261),Vector3(.069,.012,.014),"gold",0.,2)
	pop()
	if type=="sensor":
		readout(Vector3(0,1.337,-.178),width*.68,Basis(X,-.507),message)
	else:
		slab(Vector3(0,1.19,-.184),Vector3(width*.81,.465,.12),"steel",Basis(X,-.53))
		crest(Vector3(0,1.201,-.095),.191,"gold",glow_strip)
		for s in [-1.,1.]:
			marks(Vector3(s*width*.229,1.178,-.093),.113,4,2+int(s),glow_strip)
		site(type,Vector3(0,1.19,.011),message,width*.54,4.)
	pop()
func wall_bank(p:Vector3,b=0.,width=3.08):
	push(p,b)
	barrier(O,width+.37,.69,0.,false,3.78)
	slab(Vector3(0.,1.73,-.116),Vector3(width+.32,3.46,.361),"oxide")
	slab(Vector3(0.,1.94,.056),Vector3(width+.21,2.471,.146),"steel")
	readout(Vector3(0.,1.96,.159),width,0.,"Inspect wall array","sensor",4.9)
	for s in [-1.,1.]:
		post(Vector3(s*(width*.5+.142),0.,.02),.212,3.47)
		slab(Vector3(s*.76,.48,.159),Vector3(1.22,.43,.173),"ebony")
		marks(Vector3(s*.76,.49,.264),.116,7,6+int(s),"sun")
	box(Y*3.39+Z*.183,Vector3(width,.039,.02),"ice",0.,0)
	light(Vector3(0,1.74,.55),"3caeff",1.25,3.3)
	pop()
func stepped(p:Vector3,outer:float,n:int,tread:float,rise:float,mat:String,rim="brass",light_trim="dim"):
	var at=here(p)
	stairways.append([xx(at),at.y,outer,n,tread,rise])
	push(p)
	shade(O,outer*2.78,outer*2.78)
	for i in n:
		var r=outer-i*tread
		var y=(i+.5)*rise
		disk(Y*y,r,rise+.003,mat,64)
		disk(Y*(y+rise*.27),r+.008,.038,rim,64,0.,0)
		if i%2==0:
			torus(Y*(y-rise*.21),r-.001,.021,light_trim,0.,0)
		for j in 12:
			var a=j*PI/6.
			box(face(a)*(r-.116)+Y*((i+1)*rise+.006),Vector3(.156,.014,.138),rim,a,0)
	pop()

func throne():
	push(Y*DAIS)
	round_stop(O,1.06,2.39)
	disk(Y*.063,1.21,.13,"ebony",32)
	disk(Y*.165,1.11,.082,"brass",32)
	disk(Y*.221,.96,.042,"chair_power",32,0.,0)
	taper(Y*.385,.88,.534,.30,"oxide",12,PI/12)
	slab(Vector3(0,.562,.043),Vector3(1.38,.255,1.19),"copper")
	pad(Vector3(0,.697,.12),Vector3(1.08,.198,.968),"navy",Basis(X,-.071))
	for j in 5:
		pad(Vector3(0,.787,.47-.178*j),Vector3(.99,.071,.136),"navy",0.,1)
	push(Vector3(0,1.45,-.497),Basis(X,-.246))
	pad(O,Vector3(1.243,1.93,.35),"oxide")
	pad(Vector3(0,0,.13),Vector3(1.131,1.681,.277),"brass")
	pad(Vector3(0,0,.249),Vector3(.951,1.514,.179),"navy")
	for i in 6:
		pad(Vector3(0,-.49+.167*i,.331),Vector3(.84-.033*i,.165,.099),"navy")
	pad(Vector3(0,.65,.351),Vector3(.72,.324,.175),"hide")
	crest(Vector3(0,.633,.458),.176,"brass","ice")
	for s in [-1,1]:
		stick(Vector3(s*.56,-.75,.164),Vector3(s*.74,.47,.159),.137,.18,"brass")
		stick(Vector3(s*.74,.47,.159),Vector3(s*.403,1.16,.159),.134,.197,"gold")
		stick(Vector3(s*.57,-.68,.27),Vector3(s*.73,.46,.272),.052,.041,"chair_power",0)
		stick(Vector3(s*.729,.46,.279),Vector3(s*.401,1.12,.276),.043,.036,"ice",0)
		stick(Vector3(s*.417,1.149,.16),Vector3(0,1.329,.16),.122,.181,"copper")
		marks(Vector3(s*.53,.129,-.182),.148,7,2+s,"azure",true)
	crest(Vector3(0,.56,-.211),.45,"gold","chair_power")
	pop()
	for s in [-1.,1.]:
		push(X*s*.741)
		slab(Vector3(0,.689,.138),Vector3(.296,.721,1.136),"oxide")
		slab(Vector3(0,1.057,.16),Vector3(.352,.16,1.32),"brass")
		pad(Vector3(0,1.156,.01),Vector3(.322,.131,.873),"navy")
		taper(Vector3(0,1.183,.597),.195,.147,.116,"gold",12)
		ball(Vector3(0,1.266,.597),Vector3(.253,.107,.253),"chair_power",0.,0)
		for j in 4:
			slab(Vector3(s*.149,.694,-.189+j*.218),Vector3(.039,.489,.084),"gold" if j%2 else "azure",Basis(X,.14),0)
		pop()
	slab(Vector3(0,.32,.86),Vector3(.98,.121,.58),"alloy",Basis(X,.32))
	site("chair",Vector3(0,1.18,.16),"Sit in the control chair",1.31,4.3)
	light(Vector3(0,1.6,.99),"4cbfff",2.,4.)
	pop()

func furnish_control():
	start("Control • two console rings",CONTROL)
	stepped(O,5.,7,.289,.15,"basalt","brass","chair_power")
	disk(Y*(DAIS+.014),2.968,.026,"ebony",64)
	for j in 6:
		var a=TAU*j/6.
		var q=face(a)*1.949+Y*(DAIS+.052)
		for k in 6:
			var u=k*TAU/6.+PI/6.
			stick(q+face(u)*.816,q+face(u+PI/3.)*.816,.056,.018,"chair_power",0,Y)
		stick(q+face(a)*.773,q+face(a)*1.034,.056,.018,"gold",0,Y)
		stick(q-face(a)*.734,q+face(a)*.706,.021,.019,"dim",0,Y)
	for r in [1.56,1.89,2.65,5.53,8.16,8.41,11.3]:
		trim_ring(r,(DAIS+.038 if r<3. else .026),.033,"chair_power" if r in [1.56,2.65,5.53,8.41] else "gold")
	for j in 32:
		var a=j*TAU/32.
		push(face(a)*2.19+Y*(DAIS+.041),rot(a)*Basis(X,-PI/2))
		marks(O,.177,1,j,"sun" if j%4 else "chair_power")
		pop()
	for j in [1,3,5,7]:
		var a=j*TAU/8.
		var p=face(a)*6.89
		terminal(p,a+PI,"sensor","Open inner sensor array",2.52,"chair_power")
		for s in [-1,1]:
			push(p,a+PI)
			slab(Vector3(s*1.43,.57,0),Vector3(.23,1.16,.95),"oxide")
			box(Vector3(s*1.433,1.16,0),Vector3(.187,.039,.84),"chair_power",0.,0)
			barrier(Vector3(s*1.44,0,0),.26,.96,0.,false,1.19)
			pop()
	for j in [1,3,5,7,9,11,13,15]:
		var a=j*TAU/16.
		terminal(face(a)*10.38,a+PI,"sensor","Open outer sensor array",2.15,"chair_power")
		light(face(a)*10.36+Y*1.42,"4dafff",1.09,2.72)
	for j in [1,7,9,15]:
		var a=j*TAU/16.
		wall_bank(face(a)*14.17,a+PI,3.66)
	throne()
	flush()

