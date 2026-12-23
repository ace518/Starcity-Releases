extends "res://scripts/lifts.gd"

var fans=[]
var aux=[]
var deck_fixtures=[]
var hydro_lamps=[]
var bed_lamps=[]
var laboratory_lamps=[]
var index_arm:Node3D
var cargo_shutter:Node3D
var gurney_scanner:Node3D
var focus_charts=[]
var gallery_rings=[]

func stool(p:Vector3,a=0.,with_back=true,cloth="navy"):
	push(p,a)
	shade(O,1.124,1.124)
	round_stop(O,.361,.98 if with_back else .59)
	taper(Y*.061,.339,.207,.119,"steel",12)
	disk(Y*.295,.079,.393,"alloy",12)
	torus(Y*.218,.212,.026,"brass",0.,2,24)
	disk(Y*.494,.343,.1,"oxide",12)
	pad(Y*.567,Vector3(.693,.158,.59),cloth)
	if with_back:
		for s in [-1,1]:
			stick(Vector3(.238*s,.42,-.2),Vector3(.238*s,1.09,-.412),.074,.069,"alloy",0)
		pad(Vector3(0,.96,-.354),Vector3(.652,.428,.139),cloth,Basis(X,-.247))
		slab(Vector3(0,1.15,-.404),Vector3(.691,.062,.123),"brass",Basis(X,-.24))
	pop()
func mug(p:Vector3,mat="ivory",a=0.):
	push(p,a)
	disk(Y*.075,.076,.148,mat,12,0.,2)
	disk(Y*.151,.066,.008,"void",12,0.,2)
	torus(Vector3(.081,.083,0),.045,.012,mat,Basis(X,PI*.5),2,16)
	pop()
func bookstack(p:Vector3,n=4,a=0.):
	push(p,a)
	for j in n:
		var q=Y*(j*.066+.031)
		var b=.12*sin(j*2.1)
		slab(q,Vector3(.376,.063,.257),["quilt","brass","red","hide","steel"][j%5],b,2)
		box(q+rot(b)*Z*.013,Vector3(.366,.044,.251),"linen",b,2)
	pop()
func plant_library():
	if meshes.has("lance"):return
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Both leaf halves are ruled surfaces. The middle fold and outer edges
	# define the profile exactly. Concentrate stations at the tapered tip.
	const ROWS=[0.,.172,.319,.54,.753,.92,1.]
	for i in ROWS.size()-1:
		for j in 2:
			for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var u=(j+corner.x)*.5
				var v:float=ROWS[i+corner.y]
				var x=2.*u-1.
				var w=.02+.46*pow(maxf(.0,sin(PI*v)),.77)*smoothstep(.014,.277,v)
				var veer=v*v*(.123+.088*sin(v*3.3))
				var depth=.131*v+.719*v*v
				var height=v*(1.41-v*v*.752)
				var fold=.078*absf(x)*w
				var n=Vector3(-signf(x)*.148,.131+1.438*v,2.256*v*v-1.41).normalized()
				tool.set_normal(n)
				tool.set_uv(Vector2(u,v))
				tool.add_vertex(Vector3(x*w+veer,height+fold,depth+fold*.72))
	tool.index()
	meshes.lance=tool.commit()
	for spec in [["frond","204133","619150"],["verdant","182e20","498848"],["limeleaf","354822","b1c750"]]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://shaders/botanic.gdshader")
		m.set_shader_parameter("stem_color",Color(spec[1]))
		m.set_shader_parameter("tips",Color(spec[2]))
		mats[spec[0]]=m
func foliage(p:Vector3,r=.38,table=false):
	plant_library()
	push(p)
	shade(O,r*2.93,r*2.93)
	if not table:round_stop(O,r*1.08,r*2.6)
	taper(Y*r*.67,r*.73,r,r*1.35,"oxide",10)
	taper(Y*r*1.34,r,r*1.06,r*.18,"brass",10)
	disk(Y*r*1.45,r*.96,.062,"coal",12)
	for i in 23:
		var a=i*2.39996
		var maturity=i/22.
		var tilt=lerpf(-.62,.433,maturity)+rnd.randf_range(-.172,.172)
		var d=rot(a)*Basis(X,tilt)
		var l=r*rnd.randf_range(1.76,3.751)
		var base=Y*r*1.438+face(a)*r*(.08+.329*maturity)
		var size_var=Vector3(r*(.721+.23*sin(a*4.)),l,l*.843)
		shape("lance",base,size_var,"limeleaf" if i%5==0 else ("frond" if i%2==0 else "verdant"),d,1)
	pop()
func table(p:Vector3,w:float,d:float,a=0.,h=.872,mat="wood"):
	push(p,a)
	shade(O,w*1.68,d*2.23)
	barrier(O,w,d,0.,false,h)
	for s in [-1.,1.]:
		shade(X*s*w*.38,.88,d*1.53)
		slab(Vector3(s*w*.38,h*.45,0),Vector3(.158,h*.92,d*.72),"steel")
		slab(Vector3(s*w*.38,.069,0),Vector3(.342,.128,d*.91),"brass")
	slab(Y*(h-.139),Vector3(w-.06,.123,d-.058),"oxide")
	slab(Y*(h-.055),Vector3(w,.108,d),mat)
	pop()
func lamp_stand(p:Vector3,standing=true):
	push(p)
	var h=1.663 if standing else .52
	if standing:round_stop(O,.241,2.07)
	disk(Y*.045,.243,.09,"ebony",16)
	disk(Y*h*.5,.044,h,"brass",10)
	taper(Y*h,.192,.334,.447,"honey",8,0.,0)
	for y in [-.211,0.,.214]:
		disk(Y*(h+y),.292+.331*y,.034,"copper",8)
	var f=light(Y*(h+.066),"ffbf73",2.48 if standing else 1.54,4.38)
	bed_lamps.append(f)
	pop()
func dresser(p:Vector3,a=0.,tall=true,linen="quilt"):
	push(p,a)
	var h=2.29 if tall else .89
	var rows=4 if tall else 2
	barrier(O,1.462,.816,0.,false,h)
	slab(Y*h*.5,Vector3(1.45,h,.763),"wood")
	for k in rows:
		var y=.107+((h-.197)/rows)*(k+.5)
		slab(Vector3(0,y,.384),Vector3(1.29,(h-.23)/rows-.031,.082),"hide")
		slab(Vector3(0,y+.043,.448),Vector3(.366,.048,.076),"brass",0.,2)
		box(Vector3(.474,y,.437),Vector3(.107,.068,.029),linen,0.,2)
	pop()
func hammock(id:int):
	# Each recessed bunk has a reading light, locker, linens, and personal effects.
	barrier(Vector3(-.57,0,-.37),1.657,2.756,0.,false,1.25)
	push(Vector3(-.57,0,-.37))
	shade(O,2.85,4.04)
	slab(Y*.155,Vector3(1.32,.28,2.34),"steel")
	slab(Y*.326,Vector3(1.649,.211,2.741),"wood")
	slab(Vector3(0,.706,-1.304),Vector3(1.651,1.348,.124),"hide")
	pad(Y*.538,Vector3(1.541,.281,2.57),"linen")
	pad(Vector3(0,.689,.401),Vector3(1.577,.093,1.832),"quilt" if id%2 else "red")
	for s in [-1,1]:
		pad(Vector3(.335*s,.772,-.854),Vector3(.642,.209,.52),"linen",.087*s)
		pad(Vector3(.762*s,.584,.394),Vector3(.139,.287,1.696),"quilt" if id%2 else "red")
	for j in range(3):
		box(Vector3(0,.741,.897+j*.079),Vector3(1.519,.013,.031),"linen",0.,2)
	pad(Vector3(.049,.764,-.365),Vector3(1.512,.115,.26),"linen",.013)
	pop()
	dresser(Vector3(.992,0,-1.256),0.,false)
	lamp_stand(Vector3(1.25,.89,-1.42),false)
	if id%2==0:bookstack(Vector3(.676,.89,-1.21),3,-.3)
	else:mug(Vector3(.737,.89,-1.19),"oxide")
	dresser(Vector3(1.332,0,.415),-PI/2.)
	slab(Vector3(-1.713,1.537,-.42),Vector3(.139,3.07,3.761),"oxide")
	barrier(Vector3(-1.713,0,-.42),.163,3.751)
	for j in 12:
		box(Vector3(-1.621,1.68,-1.914+j*.274),Vector3(.047,2.549,.063),"brass",0.,2)
	slab(Vector3(0,2.954,-1.72),Vector3(3.518,.147,1.146),"steel")
	stick(Vector3(-1.54,2.78,-1.73),Vector3(1.41,2.78,-1.73),.068,.081,"honey",0)
	slab(Vector3(.015,2.461,-2.013),Vector3(1.43,.406,.075),"ebony")
	text3("EXP  /  %02d"%(id+1),Vector3(.015,2.44,-1.943),.172,AMBER,0.,TYPE)
func set_meal(p:Vector3,b=0.):
	push(p,b)
	disk(Y*.019,.197,.034,"ivory",24,0.,2)
	disk(Y*.042,.158,.012,"chalk",16,0.,2)
	for j in 3:
		ball(Vector3(.079*cos(j*2.094),.096,.073*sin(j*2.094)),Vector3(.112,.089,.091),["tangerine","fern","red"][j],.59*j,2)
	mug(Vector3(.237,0,-.149),"oxide",.413)
	box(Vector3(-.242,.027,.01),Vector3(.022,.021,.224),"alloy",0.,2)
	pop()

func quarters():
	start("Habitat • wardroom",WEST)
	for j in [2,10,12,14]:
		var a=j*PI/8.
		push(face(a)*9.19,a+PI)
		hammock(j/2)
		# Sleeping bay: a low carved screen closes the alcove mouth, with a 1.4 m gap on the bed axis.
		# Returns meet the existing locker and dresser, so the bay opens only through that gap.
		# Bed 2's left front corner is the cabin switch console (terminal at 5.791, 3.721), so it stays
		# as that bay's corner post and gets no screen or return there.
		for s in [-1.,1.]:
			if j==2 and s<0.:continue
			slab(Vector3(s*1.16,.62,2.35),Vector3(.92,1.24,.12),"atrium_pier")
			barrier(Vector3(s*1.16,0,2.35),.92,.12,0.,false,1.24)
			slab(Vector3(s*1.58,.62,1.75),Vector3(.12,1.24,1.08),"atrium_pier")
			barrier(Vector3(s*1.58,0,1.75),.12,1.08,0.,false,1.24)
			slab(Vector3(s*1.16,1.28,2.35),Vector3(.96,.07,.2),"brass")
			slab(Vector3(s*1.16,1.33,2.35),Vector3(.76,.05,.26),"oxide")
			for k in 5:
				box(Vector3(s*.9,.3+k*.2,2.42),Vector3(.16,.03,.03),"honey",0.,0)
		pop()
	for j in [1,3,9,13,15]:
		var a=j*PI/8.
		foliage(face(a)*7.652,.34)
	for s in [-1.,1.]:
		push(Vector3(-.51,0,2.27*s),.11*s)
		table(O,4.16,1.314)
		for i in [-1.,0.,1.]:
			for k in [-1.,1.]:
				stool(Vector3(i*1.27,0,1.166*k),PI if k>0 else 0.,true,"hide")
				if i*s+k>.2:
					set_meal(Vector3(i*1.27,.875,.346*k),0. if k>0 else PI)
		foliage(Vector3(-1.684,.878,-.09),.131,true)
		bookstack(Vector3(.067,.875,.073),2)
		pop()
	push(Vector3(6.24,0,-6.74),-.71)
	slab(Vector3(0,.682,-.56),Vector3(4.19,1.36,.989),"wood")
	barrier(Vector3(0,0,-.56),4.19,1.)
	slab(Vector3(0,1.389,-.524),Vector3(4.363,.115,1.182),"chalk")
	for i in 8:
		mug(Vector3(-1.48+.432*i,1.451,-.47),"ivory" if i%2 else "oxide")
	slab(Vector3(0,2.36,-.967),Vector3(4.21,1.89,.21),"basalt")
	for j in 3:
		slab(Vector3(0,1.776+j*.483,-.69),Vector3(4.2,.069,.47),"brass")
		for i in 7:
			disk(Vector3(-1.723+i*.564,1.979+j*.483,-.65),.153,.316,"ivory" if i%3 else "copper",12,0.,2)
			disk(Vector3(-1.723+i*.564,2.148+j*.483,-.65),.155,.049,"steel",12,0.,2)
	pop()
	terminal(Vector3(5.791,0,3.721),-.89,"cabin","Switch cabin lighting",1.91,"sun")
	lamp_stand(Vector3(-5.389,0,2.37))
	lamp_stand(Vector3(4.771,0,-3.441))
	flush()

func hospital_bed(p:Vector3,a:float,number:int):
	push(p,a)
	shade(O,2.43,3.92)
	barrier(O,1.427,2.981,0.,false,1.41)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			disk(Vector3(s*.447,.142,k*1.01),.133,.097,"rubber",12,Basis(Z,PI*.5))
			rod(Vector3(s*.447,.153,k*1.01),Vector3(s*.447,.409,k*1.01),.044,"alloy")
	slab(Y*.359,Vector3(1.144,.139,2.399),"ivory")
	taper(Y*.508,.424,.329,.268,"alloy",8)
	slab(Y*.714,Vector3(1.299,.199,2.694),"ivory")
	pad(Y*.871,Vector3(1.211,.233,2.547),"linen")
	pad(Vector3(0,1.12,-.892),Vector3(1.193,.22,.788),"linen",Basis(X,-.29))
	pad(Vector3(0,1.269,-.916),Vector3(.81,.151,.472),"quilt",Basis(X,-.29))
	pad(Vector3(0,.997,.408),Vector3(1.233,.086,1.687),"quilt")
	for s in [-1.,1.]:
		rod(Vector3(s*.663,1.212,-1.16),Vector3(s*.663,1.212,.738),.038,"alloy")
		for j in 4:
			rod(Vector3(s*.663,1.212,j*.61-1.14),Vector3(s*.663,.701,j*.61-1.14),.027,"alloy")
	rod(Vector3(.61,.541,-1.27),Vector3(.61,2.442,-1.27),.031,"alloy")
	rod(Vector3(.61,2.442,-1.27),Vector3(.319,2.442,-1.27),.026,"alloy")
	pad(Vector3(.381,2.182,-1.27),Vector3(.218,.423,.147),"aqua",0.,0)
	rod(Vector3(.39,2.,-1.27),Vector3(.55,1.14,-.9),.012,"ivory",2)
	slab(Vector3(0,.947,1.374),Vector3(1.387,.466,.106),"oxide")
	text3("MED   /   0%d"%number,Vector3(0,1.,1.441),.133,Color.WHITE,0.,TYPE)
	for j in [0.,PI/2.]:
		box(Vector3(-.504,.876,1.439),Vector3(.193,.051,.025),"mint",Basis(Z,j),0)
	pop()
func medical():
	start("Infirmary • examination ward",MED)
	for j in [1,3,5,7]:
		var a=j*PI/8.
		hospital_bed(face(a)*8.12,a+PI,int(j/2)+1)
		push(face(a)*10.34,a+PI)
		table(O,2.831,.813,0.,1.05,"ivory")
		for k in 6:
			disk(Vector3(-1.07+.199*k,1.178,0.),.074,.244,"ivory",10,0.,2)
			disk(Vector3(-1.07+.199*k,1.31,0.),.076,.057,"mint" if k%2 else "azure",10,0.,2)
		slab(Vector3(.59,1.246,0),Vector3(.961,.391,.606),"oxide")
		slab(Vector3(.59,1.461,0),Vector3(.989,.085,.622),"ivory")
		light(Vector3(0,2.63,1.),"9cd4ff",2.6,4.)
		pop()
	for j in [2,4,6]:
		var a=j*PI/8.
		push(face(a)*8.94,a+PI)
		barrier(O,.23,4.09)
		slab(Y*1.514,Vector3(.136,3.019,4.048),"alloy")
		for s in [-1.,1.]:
			slab(Vector3(s*.072,1.484,0),Vector3(.042,2.78,3.861),"quilt")
		pop()
	hospital_bed(O,0.,5)
	gurney_scanner=child("Tomography carriage")
	torus(Y*1.164,.966,.143,"ivory",Basis(X,PI/2.),1,48)
	torus(Y*1.164+Z*.123,.936,.033,"mint",Basis(X,PI/2.),0,48)
	laboratory_lamps.append(light(Y*1.81,"5bffc3",1.4,2.7))
	end_child()
	barrier(O,2.29,2.891,0.,false,2.3)
	terminal(Vector3(-3.81,0,.32),.52,"scan","Run a diagnostic sweep",2.31,"mint")
	wall_bank(Vector3(-7.47,0,-7.51),PI/4.)
	table(Vector3(-6.,0,6.11),3.172,1.061,PI*-.256,.943,"ivory")
	for j in 4:
		var q=Vector3(-6.,.944,6.11)+rot(-.804)*X*(j-1.5)*.701
		disk(q+Y*.161,.218,.316,"alloy",16)
		disk(q+Y*.36,.189,.157,"aqua",16,0.,0)
		disk(q+Y*.47,.197,.066,"brass",16)
	foliage(Vector3(-8.96,0,4.31))
	flush()
