extends "res://scripts/residential.gd"

# Local coordinates of each Skiff are aligned with the ship, stern at +Z.
# The skin is a pair of continuous lofts with an open aft ramp, a separate
# front windscreen, and a plated crown. The player walks on the hangar datum.
const CRAFT_MIDSIDE=1.61
const CRAFT_NOSE=-5.041
const CRAFT_AFT=5.681
var shuttle_surfaces={}
var shuttle_parts=[]
func flight_interior(lot):
	if not mats.has("hull_sage"):
		surface("hull_sage","patina","9da591",2.502,2.492,.355,.366,.561,.216,.89)
		surface("hull_olive","patina","707665",1.521,2.487,.439,.41,.579,.239,.94)
		surface("hull_silver","patina","b6b5a4",2.149,2.446,.416,.314,.599,.22,.79)
		glass("windscreen","495f65",.368,.512)
		glow("cabin_white","e9f7ee",2.146)
		glow("cockpit_green","97e9c8",1.897)
	match lot.id:
		"hangar":launch_bay(lot)
		"hangar2":engine_hall(lot)
		"fighter":pilot_school(lot)
		"flight":flight_lobby(lot)
		"traffic":traffic_watch(lot)
		"repair":field_workshop(lot)
		"ready":crew_room(lot)

func flight_panel(material:String,points:Array,normal:Vector3):
	if not shuttle_surfaces.has(material):
		var surface_tool=SurfaceTool.new()
		surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		shuttle_surfaces[material]=surface_tool
	add_face(shuttle_surfaces[material],points,normal)

func cabin_outline(angle:float,z:float,thick=0.):
	# Oval vault above a broad, near-flat bed. Ends neck down into the two rings.
	var c=cos(angle)
	var s=sin(angle)
	var u=1.-.09*smoothstep(4.37,CRAFT_AFT,z)-.075*smoothstep(3.814,-CRAFT_NOSE,-z)
	var w=(2.495*u+thick)
	var rise=(2.247*u+thick if c>0. else 1.985+thick)
	var h=maxf(.032,CRAFT_MIDSIDE+rise*c)
	return Vector3(w*s,h,z)

func cabin_strip(a0:float,a1:float,z0:float,z1:float,mat:String,thick:float,inside=false,edge=false):
	var p=cabin_outline(a0,z0,thick)
	var q=cabin_outline(a1,z0,thick)
	var u=cabin_outline(a1,z1,thick)
	var v=cabin_outline(a0,z1,thick)
	var n=(v-p).cross(q-p).normalized()
	if n.length_squared()<.01:return
	flight_panel(mat,[p,q,u,v],-n if inside else n)
	if not edge:return
	var points=[p,q,u,v]
	var lower=[cabin_outline(a0,z0),cabin_outline(a1,z0),cabin_outline(a1,z1),cabin_outline(a0,z1)]
	for j in 4:
		var t=(j+1)%4
		if points[j].distance_squared_to(lower[j])<.0000001:continue
		var side=(points[t]-points[j]).cross(n).normalized()
		# Side walls fall away from the plate into the recessed seam.
		if side.length_squared()>.01:flight_panel("hull_olive",[points[j],points[t],lower[t],lower[j]],-side)

func nose_course(a:float,k:int)->float:
	# Shift individual inlay courses across the lower cheek. These breaks span
	# both sides of the bow and form the stepped keyways in the panel skin.
	var side=absf(a-PI)
	var steps=.051*smoothstep(.15,.215,side)-.049*smoothstep(.57,.639,side)+.072*smoothstep(.899,.954,side)
	var u=[0.,.065,.119,.183,.205,.321,.347,.421,.546,.593,.767,.955,1.][k]
	if k in [3,4]:return u+steps
	if k in [5,6]:return u+steps*.68
	if k in [8,9]:return u+.055*smoothstep(.547,.796,side)
	return u
func visor_point(t:float,r:float):
	# Squared-off corners with a wraparound top edge on the continuous canopy.
	var u=sin(t)
	var v=cos(t)
	var x=signf(u)*pow(absf(u),.648)*(1.953-.118*v)*r
	var y=(signf(v)*pow(absf(v),.683)*.849+.182*absf(v))*r+1.973
	var d=(x*x/5.388+pow((y-1.789)/2.14,2.))
	return Vector3(x,y,CRAFT_NOSE-1.752+d*1.361+(y-1.931)*.129)

func canopy_outer(t:float):
	return cabin_outline(t,CRAFT_NOSE)
func canopy_inner(t:float):
	return cabin_outline(t,CRAFT_NOSE,-.174)
func stem_mesh():
	var steps=40
	for j in steps:
		var t=TAU*j/steps
		var s=TAU*(j+1)/steps
		var p=visor_point(t,1.)
		var q=visor_point(s,1.)
		var a=canopy_outer(t)
		var b=canopy_outer(s)
		var x=canopy_inner(t)
		var y=canopy_inner(s)
		var f=(t+s)*.5
		var dir=Vector3(sin(f),cos(f),0.)
		var p0=p
		var p1=q
		var x0=p+Z*.142
		var x1=q+Z*.142
		for k in 12:
			var u=nose_course(t,k+1)
			var v=nose_course(s,k+1)
			var recess=.039 if k in [3,5,8] else 0.
			var v0=p.lerp(a,u)-Z*(.257*sin(u*PI)-recess)
			var v1=q.lerp(b,v)-Z*(.257*sin(v*PI)-recess)
			var y0=(p+Z*.142).lerp(x,u)-Z*.257*sin(u*PI)
			var y1=(q+Z*.142).lerp(y,v)-Z*.257*sin(v*PI)
			var n=((v1-p0).cross(v0-p0)).normalized()
			if n.dot(dir-Z)<0.:n=-n
			var plate="hull_sage" if k<8 else "hull_olive"
			if k in [0,8]:plate="steel"
			if k in [3,5]:plate="charcoal"
			if k in [1,11]:plate="hull_silver"
			flight_panel(plate,[p0,p1,v1,v0],n)
			flight_panel("hull_olive" if k!=0 else "charcoal",[x0,y0,y1,x1],-n)
			p0=v0
			p1=v1
			x0=y0
			x1=y1
		flight_panel("steel",[p,p+Z*.142,q+Z*.142,q],-dir)
		for k in range(6):
			var u=k/6.
			var w=(k+1.)/6.
			var glass_p=visor_point(t,u)+Z*.066
			var glass_q=visor_point(s,u)+Z*.066
			var glass_b=visor_point(s,w)+Z*.066
			var glass_a=visor_point(t,w)+Z*.066
			var n=(glass_b-glass_p).cross(glass_a-glass_p).normalized()
			if n.dot(-Z)<0.:n=-n
			flight_panel("windscreen",[glass_p,glass_b,glass_a] if k==0 else [glass_p,glass_q,glass_b,glass_a],n)

func skiff_shell():
	if not shuttle_parts.is_empty():
		for row in shuttle_parts:shape(row[0],O,Vector3.ONE,row[1],0.,row[2])
		return
	var n=40
	var stations=[CRAFT_NOSE,-4.727,-4.232,-3.67,-2.491,-.641,.19,1.79,3.76,4.36,4.91,5.428,CRAFT_AFT]
	for k in n:
		var a0=TAU*k/n
		var a1=TAU*(k+1)/n
		for j in stations.size()-1:
			var z0=stations[j]
			var z1=stations[j+1]
			cabin_strip(a0,a1,z0,z1,"charcoal",0.)
			cabin_strip(a0,a1,z0,z1,"hull_olive" if j%3 else "alloy",-.174,true)
		for j in [0,1,4,5,7,10]:
			var z=stations[j]
			cabin_strip(a0,a1,z+.012,z+.076,"steel",-.192,true)
		var r=cabin_outline(a0,CRAFT_AFT)
		var s=cabin_outline(a1,CRAFT_AFT)
		flight_panel("hull_silver",[r,s,cabin_outline(a1,CRAFT_AFT,-.174),cabin_outline(a0,CRAFT_AFT,-.174)],Z)
		# The hatch rim follows the aft silhouette at the four sides of a broad passage.
		var m=Vector3(0.,1.061,CRAFT_AFT)
		var hatch=[]
		for a in [a0,a1]:
			var v=Vector3(sin(a),cos(a),0.)
			var dist=1./maxf(absf(v.x)/1.137,absf(v.y)/(1.357 if v.y>0. else 1.036))
			hatch.append(m+v*dist)
		var d=Vector3(sin((a0+a1)*.5),cos((a0+a1)*.5),0.)
		# Coaming and radial latches frame the aft cargo passage.
		for b in 4:
			var lo=[.0,.099,.138,.219][b]
			var hi=[.069,.114,.192,.258][b]
			var out=Z*[.057,.048,.064,.042][b]
			var mat=["steel","charcoal","hull_silver","hull_olive"][b]
			var p0=r.lerp(hatch[0],lo)
			var q0=s.lerp(hatch[1],lo)
			var p1=r.lerp(hatch[0],hi)
			var q1=s.lerp(hatch[1],hi)
			flight_panel(mat,[p0+out,q0+out,q1+out,p1+out],Z)
			flight_panel("hull_olive",[p0,q0,q0+out,p0+out],d)
			flight_panel("steel",[p1,q1,q1+out,p1+out],-d)
		for layer in 2:
			var q=Z*(.015 if layer==0 else -.143)
			flight_panel("hull_sage",[r+q,s+q,hatch[1]+q,hatch[0]+q],Z if layer==0 else -Z)
		flight_panel("steel",[hatch[0]+Z*.015,hatch[1]+Z*.015,hatch[1]-Z*.143,hatch[0]-Z*.143],-d)
	# Long, unevenly interlocked longitudinal panels. The gutter beneath them is visible.
	for s in [-1.,1.]:
		for row in 12:
			var t=row*PI/12.
			if t>2.478:continue
			var parts=[CRAFT_NOSE+.024,-4.345,-2.2+.146*(row%5),.11+.189*(row%4),2.734-.154*(row%3),4.353,5.218,CRAFT_AFT-.02]
			for j in parts.size()-1:
				var start=parts[j]+.015
				var end=parts[j+1]-.015
				var thick=.047+.01*(row%3)
				for k in 2:
					var a=t+.131*k+(.004 if k==0 else 0.)
					var b=t+.131*(k+1)-(.005 if k==1 else 0.)
					var mat="hull_olive" if row>7 or (row*2+j*3)%9==0 else "hull_sage"
					if j==0 or j==6:mat="hull_silver"
					cabin_strip(a if s>0. else -b,b if s>0. else -a,start,end,mat,thick,false,true)
	stem_mesh()
	for mat in shuttle_surfaces:
		var tool=shuttle_surfaces[mat]
		tool.index()
		var key="skiff_"+mat
		meshes[key]=tool.commit()
		var sh=0 if mat=="windscreen" else 1
		shuttle_parts.append([key,mat,sh])
		shape(key,O,Vector3.ONE,mat,0.,sh)
	shuttle_surfaces.clear()

func helm_chair(at:Vector3,angle=0.,hide_mat="navy"):
	push(at,angle)
	shade(O,1.189,1.372)
	barrier(O,.825,.985,0.,false,1.363)
	taper(Y*.082,.418,.317,.151,"steel",10)
	disk(Y*.237,.151,.274,"silver",12)
	slab(Y*.395,Vector3(.653,.147,.721),"hull_olive")
	pad(Y*.519,Vector3(.635,.156,.674),hide_mat)
	pad(Vector3(0.,.957,.332),Vector3(.673,.969,.182),hide_mat,Basis(X,.13))
	pad(Vector3(0.,1.372,.425),Vector3(.519,.271,.171),"charcoal",Basis(X,.133))
	slab(Vector3(0.,.94,.425),Vector3(.564,.786,.079),"hull_olive",Basis(X,.129))
	for s in [-1.,1.]:
		pad(Vector3(.249*s,.568,.013),Vector3(.122,.107,.623),"charcoal")
		stick(Vector3(.318*s,.317,-.096),Vector3(.362*s,.76,.191),.063,.074,"alloy")
		pad(Vector3(.362*s,.791,-.031),Vector3(.112,.08,.518),"hide")
		box(Vector3(.236*s,1.021,.481),Vector3(.034,.521,.037),"hull_silver",Basis(X,.128),2)
	pop()
func windscreen_display(id:String,p:Vector3,r:float):
	mount(id,"light",p)
	for i in [1.,.871,.452]:
		torus(O,i*r,.009,"cockpit_green" if i>.6 else "honey",Basis(X,PI/2.),0,48)
	for j in 24:
		var a=j*TAU/24.
		var v=Vector3(sin(a),cos(a),0.)
		rod(v*.772*r,v*.938*r,.008,"ice" if j%4 else "sun",0,6)
	for s in [-1.,1.]:
		box(X*.583*s*r,Vector3(.831*r,.015,.012),"ice",0.,0)
		box(Y*.282*s*r,Vector3(.011,.189*r,.015),"honey",0.,0)
		marks(Vector3(s*1.54*r,-.245*r,.0),.085,4,3+int(s),"cockpit_green")
	end_child()
	mount(id,"impeller",p+.014*Z)
	for j in 3:
		var a=j*TAU/3.
		var v=Vector3(sin(a),cos(a),0.)
		box(.607*v*r,Vector3(.142*r,.056*r,.013),"honey",Basis(Z,-a),0)
	end_child()
func helm_station(lot,key:String,number:int,in_flight_school=false):
	var center=Vector3(0.,0.,-4.384)
	var name="Simulator %02d"%number if in_flight_school else "Skiff %02d"%number
	instrument_station(lot,center,0.,"Toggle "+name.to_lower()+" head-up display",name+"   /   Overlay active",name+"   /   Overlay off",in_flight_school and number%2==0,key,1.826)
	sites.back()["normal"]=stage.global_basis*pose.basis*Z
	windscreen_display(key,Vector3(0.,1.973,-5.493),.571)
	tie_light(key,Vector3(0.,1.749,-5.113),"79efdb",2.053,3.673)
	lamps.back().light_specular=.019
	for s in [-1.,1.]:
		helm_chair(Vector3(1.051*s,0.,-3.21),.178*s)
		push(Vector3(1.296*s,0.,-4.314),-.29*s)
		slab(Y*.558,Vector3(.671,1.031,.694),"hull_olive",Basis(X,.069))
		slab(Y*.968,Vector3(.843,.161,.87),"silver",Basis(X,.195))
		slab(Y*1.037,Vector3(.781,.067,.804),"steel",Basis(X,.195))
		barrier(O,.826,.931,0.,false,1.179)
		disk(Vector3(0.,1.149,-.113),.134,.097,"hull_sage",12,Basis(X,.195))
		torus(Vector3(0.,1.202,-.104),.077,.019,"ice",Basis(X,.195),0,16)
		for j in 6:
			box(Vector3(.218*s,1.093+.022*j,.247-.111*j),Vector3(.081,.029,.075),"cabin_white" if j!=2 else "standby",Basis(X,.195),0)
		pop()
func skiff_bay_seating(s:float):
	push(Vector3(s*1.531,0.,2.64),-s*PI*.5)
	slab(Y*.267,Vector3(3.416,.479,.672),"hull_olive")
	for j in 4:
		var x=(j-1.5)*.802
		pad(Vector3(x,.525,.066),Vector3(.783,.147,.587),"charcoal")
		pad(Vector3(x,.941,-.241),Vector3(.767,.817,.151),"hide",Basis(X,-.102))
		slab(Vector3(x,.261,.354),Vector3(.712,.296,.043),"steel",0.,4)
		box(Vector3(x,.31,.379),Vector3(.186,.057,.033),"silver",0.,2)
		for k in [-1.,1.]:
			stick(Vector3(x+.17*k,1.295,-.191),Vector3(x+.245*k,.598,-.108),.044,.031,"rubber",2)
			box(Vector3(x+.246*k,.613,-.096),Vector3(.086,.064,.049),"brass",0.,2)
	for j in 5:
		var x=(j-2.)*.806
		stick(Vector3(x,.538,-.219),Vector3(x,.647,.316),.039,.043,"silver",2)
	barrier(O,3.411,.812,0.,false,1.428)
	# Storage above the jump seats and a continuous cabin work light.
	slab(Vector3(0.,1.973,-.488),Vector3(3.984,.841,.49),"hull_olive")
	for j in 6:
		var x=(j-2.5)*.636
		slab(Vector3(x,1.982,-.228),Vector3(.603,.762,.068),"alloy",0.,4)
		box(Vector3(x,1.836,-.179),Vector3(.218,.056,.043),"steel",0.,2)
		box(Vector3(x,2.221,-.183),Vector3(.173,.036,.039),"sun" if j==3 else "standby",0.,2)
	box(Vector3(0.,1.513,-.309),Vector3(3.783,.04,.084),"cabin_white",0.,0)
	pop()
func kitted_skiff(lot,p:Vector3,a:float,index:int):
	var id="runabout"+str(index)
	push(p,a)
	shade(O,9.877,18.432)
	for j in 4:
		shade(Z*(j-1.546)*2.681,8.079,7.564)
	skiff_shell()
	# The canopy and cockpit walls follow the projection of the curved hull.
	barrier(Vector3(0.,0.,-5.794),3.552,1.878,0.,false,3.587)
	for s in [-1.,1.]:
		barrier(Vector3(s*2.198,0.,.184),.849,10.918,0.,false,3.618)
		barrier(Vector3(s*1.784,0.,-5.518),.923,1.86,.492*s, false,3.291)
		barrier(Vector3(s*1.776,0.,5.578),1.349,.285,0.,false,3.186)
		barrier(Vector3(s*1.459,0.,.095),1.221,.273,0.,false,3.257)
		barrier(Vector3(s*2.645,0.,.32),.784,5.699,0.,false,3.056)
		# Stowed drive nacelles follow the hull. The dark inset separates the
		# drum from the interlocking green armour panels.
		push(Vector3(2.469*s,1.641,.304),PI*.5*s)
		pad(O,Vector3(5.86,1.81,.531),"charcoal")
		pad(Z*.183,Vector3(5.663,1.643,.559),"hull_olive")
		for j in 3:
			slab(Vector3(.023*j,.513*(j-1.),.44),Vector3(5.153-.038*j,.469,.117),"hull_sage")
		for offset in [-1.,1.]:
			var u=offset*2.102
			slab(Vector3(u,.0,.516),Vector3(.163,1.44,.087),"hull_olive",Basis(Z,s*.361*offset),4)
			for j in 4:
				box(Vector3(offset*(1.193+.162*j),-.549,.511),Vector3(.068,.31,.031),"charcoal",Basis(Z,s*.19),2)
		slab(Vector3(.0,.046,.527),Vector3(2.485,.19,.072),"steel",0.,4)
		for j in 11:
			box(Vector3((j-5)*.209,.045,.572),Vector3(.173,.062,.026),"standby",0.,2)
		pop()
		# Engraved side recesses, locating bosses and latch flanges frame the ramp.
		push(Vector3(s*1.493,1.629,5.736))
		slab(O,Vector3(.446,1.169,.104),"hull_olive",0.,4)
		slab(Z*.068,Vector3(.363,.847,.042),"steel",0.,4)
		for j in 8:
			var y=(j-3.5)*.096
			box(Vector3(0.,y,.097),Vector3(.312,.044,.036),"hull_silver",Basis(X,.287),2)
		for w in [-1.,1.]:
			disk(Vector3(0.,.679*w,.036),.097,.159,"steel",12,Basis(X,PI*.5),4)
			disk(Vector3(0.,.679*w,.121),.058,.032,"silver",8,Basis(X,PI*.5),2)
		slab(Vector3(s*.247,.008,-.003),Vector3(.061,1.409,.097),"hull_silver",0.,4)
		pop()
		for n in 5:
			var az=(.23*n+.091)*s
			var r=cabin_outline(az,CRAFT_AFT).lerp(Vector3(0.,1.943,CRAFT_AFT),.079)
			disk(r+Z*.06,.036,.046,"steel",8,Basis(X,PI*.5),2)
		# Rail and safety interlock at the stern.
		stick(Vector3(1.126*s,.14,5.724),Vector3(1.126*s,2.102,5.724),.118,.16,"steel")
		stick(Vector3(1.126*s,2.101,5.724),Vector3(.867*s,2.443,5.724),.125,.16,"steel")
		for j in 5:
			box(Vector3(1.14*s,.309+.363*j,5.822),Vector3(.063,.251,.043),"cabin_white",0.,4)
		skiff_bay_seating(s)
		# Armoured inter-compartment partition, matching tapered upper corners.
		slab(Vector3(s*1.447,1.139,.058),Vector3(1.052,2.32,.174),"hull_olive")
		stick(Vector3(.907*s,.043,.179),Vector3(.907*s,2.012,.179),.176,.352,"alloy")
		stick(Vector3(.907*s,2.001,.179),Vector3(.521*s,2.512,.179),.176,.351,"alloy")
		box(Vector3(1.118*s,1.311,.156),Vector3(.182,.582,.093),"steel")
		for j in 6:
			box(Vector3(1.118*s,1.077+j*.081,.208),Vector3(.123,.041,.029),"ice" if j%3 else "sun",0.,2)
		box(Vector3(1.01*s,1.243,-.063),Vector3(.082,1.623,.088),"cabin_white",0.,4)
		# Lower wear strips continue over the ramp lip.
		box(Vector3(.681*s,.077,.418),Vector3(.063,.028,10.767),"silver",0.,4)
		for j in 24:
			box(Vector3(.476*s,.073,-4.679+j*.437),Vector3(.108,.018,.046),"hull_olive",0.,2)
		for j in 5:
			var pos=Vector3(1.986*s,1.748,-1.863+j*.237)
			box(pos,Vector3(.446,.791,.179),"hull_sage")
			box(pos-X*s*.231,Vector3(.03,.531,.102),"steel",0.,2)
			box(pos-X*s*.253+Y*.139,Vector3(.025,.168,.04),"dim",0.,2)
		# Tapered longitudinal landing skids.
		pad(Vector3(s*1.246,.105,.199),Vector3(.443,.213,9.411),"rubber")
	slab(Vector3(0.,2.726,.057),Vector3(2.834,.664,.186),"hull_olive")
	slab(Vector3(0.,3.081,.057),Vector3(2.321,.409,.174),"hull_olive")
	slab(Vector3(0.,2.86,.153),Vector3(1.59,.245,.055),"steel",0.,4)
	marks(Vector3(0.,2.858,.194),.125,7,4,"cabin_white")
	for s in [-1.,1.]:
		stick(Vector3(1.338*s,3.092,.112),Vector3(1.981*s,2.271,.112),.314,.233,"hull_olive")
		slab(Vector3(s*1.795,1.238,.076),Vector3(.477,2.22,.214),"hull_olive")
		for j in 4:
			var z=-3.29+.198*j
			stick(Vector3(2.168*s,1.249,z),Vector3(2.208*s,2.276,z),.027,.034,"silver",2,Z)
			stick(Vector3(2.206*s,2.253,z),Vector3(2.377*s,2.209,z),.035,.032,"steel",2,Z)
		slab(Vector3(2.11*s,1.221,-3.678),Vector3(.543,.343,2.276),"hull_olive",0.,4)
		stick(Vector3(s*2.016,.616,-3.373),Vector3(1.91*s,1.291,-3.766),.187,.226,"steel",4)
		stick(Vector3(s*1.726,.487,-4.524),Vector3(1.866*s,1.241,-4.536),.204,.237,"steel",4)
		stick(Vector3(s*.777,3.415,-4.81),Vector3(s*2.181,2.062,-4.81),.068,.077,"steel",4)
		slab(Vector3(s*1.527,1.749,.186),Vector3(.412,.934,.104),"steel",0.,4)
		for k in 3:
			slab(Vector3(s*1.528,1.444+k*.307,.239),Vector3(.352,.266,.058),"hull_sage",0.,2)
			box(Vector3(s*1.523,1.415+k*.307,.279),Vector3(.186,.023,.027),"charcoal",0.,2)
		box(Vector3(s*1.178,2.349,.049),Vector3(.513,.377,.183),"hull_olive",0.,4)
		stick(Vector3(s*1.272,3.142,-.019),Vector3(s*2.197,2.127,-.019),.221,.203,"hull_olive",4)
		slab(Vector3(s*1.793,1.297,-3.842),Vector3(.318,.307,1.614),"steel",0.,4)
		box(Vector3(s*1.621,1.355,-3.842),Vector3(.043,.064,1.334),"dim",0.,4)
	slab(Vector3(0.,2.482,.175),Vector3(1.217,.162,.347),"alloy")
	slab(Vector3(0.,2.508,5.706),Vector3(1.848,.167,.229),"steel")
	text3("J   /   %02d"%index,Vector3(0.,2.836,5.738),.207,AMBER,0.,TYPE)
	box(Vector3(0.,.045,.316),Vector3(2.608,.031,10.721),"plate")
	box(Vector3(0.,.044,6.177),Vector3(2.314,.054,1.038),"hull_olive",Basis(X,.042))
	for j in 4:box(Vector3(0.,.075-j*.01,5.795+.213*j),Vector3(2.071,.028,.061),"alloy",0.,2)
	for j in range(6):
		var z=-4.23+j*1.764
		var y=3.361-.087*absf(z)*.25
		slab(Vector3(0.,y,z),Vector3(1.317,.17,1.544),"hull_olive")
		box(Vector3(0.,y+.21,z),Vector3(.761,.441,1.328),"steel",0.,4)
		box(Vector3(0.,y-.099,z),Vector3(.429,.031,1.224),"cabin_white" if j%2 else "steel",0.,0)
		for s in [-1.,1.]:
			stick(Vector3(2.169*s,2.367,z),Vector3(.593*s,y,z),.091,.105,"silver",1,X)
			stick(Vector3(2.169*s,2.392,z),Vector3(.619*s,y+.123,z),.125,.127,"steel",1,X)
			box(Vector3(s*.602,y-.062,z),Vector3(.049,.058,1.49),"alloy",0.,2)
	for z in [-3.031,1.417,4.04]:
		var cabin_light=light(Vector3(0.,2.699,z),"efe9ce" if z>0. else "c3d5df",1.589,3.436)
		cabin_light.light_specular=.036
	helm_station(lot,id,index)
	pop()

# An open-frame cradle stores a spare drive overhead in lieu of inaccessible
# passenger cabins. The triangular luminaires are recessed into the frame.
func triangular_light(p:Vector3,r:float,angle=0.):
	if not meshes.has("flight_cell"):
		var t=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		add_face(t,[Vector3(-.5,0.,.353),Vector3(.5,0.,.353),Vector3(0.,0.,-.511)],-Y)
		t.index()
		meshes["flight_cell"]=t.commit()
	push(p,angle)
	shape("flight_cell",O,Vector3(r,1.,r),"cabin_white",0.,0)
	stick(Vector3(-.512,-.014,.369)*r,Vector3(.512,-.014,.369)*r,.072*r,.087*r,"steel",0,Y)
	for s in [-1.,1.]:
		stick(Vector3(s*.512,-.014,.369)*r,Vector3(0.,-.014,-.533)*r,.072*r,.087*r,"steel",0,Y)
	pop()

func drive_cell(p:Vector3,a:float,live=""):
	push(p,a)
	var axis=Basis(X,PI*.5)
	disk(O,.883,4.677,"hull_olive",24,axis)
	for s in [-1.,1.]:
		var z=s*2.241
		disk(Z*z,.993,.281,"steel",24,axis)
		disk(Z*(z+.123*s),.845,.164,"alloy",24,axis)
		disk(Z*(z+.176*s),.703,.167,"void",24,axis)
		torus(Z*(z+.282*s),.606,.04,"dim" if live!="" else "hull_silver",axis,0,32)
		for j in 10:
			var place=Vector3(sin(j*TAU/10.),cos(j*TAU/10.),0.)
			disk(Z*(z+.148*s)+place*.92,.049,.066,"brilliant",8,axis,2)
		var cap=Z*(z+.286*s)
		if live!="":mount(live,"impeller",cap)
		else:push(cap)
		for j in 12:
			var b=TAU*j/12.
			var u=Vector3(sin(b),cos(b),0.)
			slab(u*.357,Vector3(.111,.457,.113),"alloy" if j%3 else "hull_silver",Basis(Z,.243-b),4)
		disk(O,.248,.201,"steel",16,axis)
		disk(Z*.104*s,.167,.064,"copper",16,axis,4)
		if live!="":end_child()
		else:pop()
	for i in 12:
		var a1=i*TAU/12.
		var radial=Vector3(sin(a1),cos(a1),0.)
		slab(radial*.893,Vector3(.393,.106,3.742),"hull_sage" if i%3 else "steel",Basis(Z,-a1),4)
		if i%3==0:
			rod(radial*.971+Z*1.963,radial*.971-Z*1.963,.065,"copper",4)
	for z in [-1.946,-.823,.819,1.946]:
		torus(Z*z,.947,.061,"silver" if absf(z)>1. else "steel",axis,1,32)
	pop()
func bay_gantry(p:Vector3,a:float):
	# In the gantry frame +Z points toward the central launch drum.
	push(p,a)
	for s in [-1.,1.]:
		var x=s*4.892
		for z in [-6.572,5.483]:
			var v=Vector3(x,0.,z)
			barrier(v,.859,.956,0.,false,14.758)
			shade(v,2.768,2.962)
			slab(v+Y*.083,Vector3(.997,.166,1.078),"steel")
			slab(v+Y*8.198,Vector3(.694,16.396,.881),"steel")
			for y in [.536,6.349,12.879]:
				slab(v+Y*y,Vector3(.927,.927,1.053),"hull_olive")
				slab(v+Y*(y+.334),Vector3(.961,.047,1.099),"silver")
			for k in [-1.,1.]:
				box(v+Vector3(.328*k,7.992,.421),Vector3(.128,15.981,.178),"alloy")
			for j in 27:
				box(v+Vector3(.176*s,1.303+.47*j,.456),Vector3(.091,.248,.041),"cabin_white" if j%3 else "standby",0.,4)
		# The overhead lifting frame carries the service deck.
		for y in [6.126,7.472,13.412]:
			slab(Vector3(x,y,-.491),Vector3(.41,.318,13.266),"steel")
		for j in 8:
			var z0=-6.671+1.547*j
			stick(Vector3(x,6.13 if j%2==0 else 7.434,z0),Vector3(x,7.47 if j%2==0 else 6.13,z0+1.552),.147,.148,"alloy",1,X)
	# Recess each maintenance cradle below a deep, strip-lit service deck.
	# Leave the rear hatches and the aircraft boarding lanes unobstructed.
	slab(Vector3(0.,6.998,-.531),Vector3(9.686,.716,12.93),"gunmetal")
	for side in [-1.,1.]:
		box(Vector3(4.885*side,6.732,-.541),Vector3(.212,.836,13.12),"steel")
		box(Vector3(4.886*side,6.304,-.541),Vector3(.231,.073,12.85),"alloy")
		for k in 8:
			box(Vector3(4.999*side,6.605,-6.21+1.603*k),Vector3(.046,.082,1.513),"cabin_white",0.,4)
		var key=light(Vector3(side*3.42,5.89,1.163),"d7e4ff",5.84,8.02)
		key.light_size=.44
		key.light_specular=.38
	# White guidance lights across both faces, aligned with the stacked bay reference.
	for z in [-7.026,5.972]:
		slab(Vector3(0.,6.852,z),Vector3(10.31,.796,.275),"steel")
		for j in 18:
			box(Vector3((j-8.5)*.556,6.711,z+signf(z)*.146),Vector3(.498,.124,.066),"cabin_white",0.,4)
	for z in [-5.717,-2.461,1.742,5.506]:
		slab(Vector3(0.,6.563,z),Vector3(9.725,.298,.514),"steel")
		for s in [-1.,1.]:
			stick(Vector3(s*4.803,7.429,z),Vector3(s*2.341,6.579,z),.227,.311,"alloy")
			stick(Vector3(s*1.437,6.611,z),Vector3(s*.691,7.198,z),.271,.38,"hull_olive")
			box(Vector3(s*3.166,6.392,z),Vector3(1.578,.053,.207),"cabin_white",0.,0)
	for s in [-1.,1.]:
		slab(Vector3(.748*s,7.087,-.249),Vector3(.269,.335,11.298),"charcoal")
	drive_cell(Vector3(0.,7.869,2.172),0.)
	drive_cell(Vector3(0.,7.869,-3.196),0.)
	# Twin suspended launch rails are level with the ledges.
	for s in [-1.,1.]:
		var x=s*3.013
		slab(Vector3(x,6.473,1.117),Vector3(.414,.666,13.901),"hull_olive")
		stick(Vector3(x,6.509,7.821),Vector3(x,7.734,5.318),.323,.335,"steel",1,X)
		slab(Vector3(x,6.282,7.799),Vector3(.477,.381,.989),"steel")
	slab(Vector3(0.,6.519,8.048),Vector3(6.387,.404,.526),"steel")
	for j in 29:
		box(Vector3((j-14)*.216,6.533,8.318),Vector3(.188 if j%4 else .109,.151,.026),"cabin_white",0.,0)
	for row in 3:
		for col in 2:
			var z=(row-1)*4.031
			var x=(col-.5)*4.653
			slab(Vector3(x,14.981,z),Vector3(4.371,.421,3.771),"gunmetal")
			for k in 4:
				var b=k*PI*.5
				triangular_light(Vector3(x,14.722,z)+face(b)*.863,1.482,b)
			rod(Vector3(x,15.078,z),Vector3(x,16.67,z),.14,"alloy")
	for y in [3.092,8.994]:
		light(Vector3(0.,y,5.913),"bed6df",5.861,8.093)
	pop()
func bay_floor(p:Vector3,index:int):
	push(p)
	for s in [-1.,1.]:
		box(Vector3(0.,.018,3.691*s),Vector3(15.502,.012,.138),"hull_silver",0.,0)
		box(Vector3(0.,.019,3.363*s),Vector3(14.321,.011,.067),"steel",0.,0)
		for j in 17:
			box(Vector3((j-8.)*.893,.029,3.617*s),Vector3(.457,.009,.162),"honey" if j%2 else "hull_olive",0.,4)
		box(Vector3(s*7.751,.018,0.),Vector3(.122,.013,7.532),"alloy",0.,0)
		for z in [-2.783,2.783]:
			disk(Vector3(s*6.814,.035,z),.199,.038,"hull_olive",12,0.,0)
			disk(Vector3(s*6.814,.064,z),.078,.022,"dim",12,0.,0)
	text3("%02d"%index,Vector3(0.,.035,3.099),.461,AMBER,Basis(X,-PI*.5),TYPE)
	pop()
func launch_bay(lot):
	# Four functional aircraft. The empty strip behind each tail is the boarding aisle.
	wall_bank(Vector3(-11.691,0.,20.517),PI,3.495)
	wall_bank(Vector3(11.691,0.,20.517),PI,3.495)
	for s in [-1.,1.]:
		for j in 2:
			var z=-9.136+18.112*j
			var p=Vector3(s*14.416,0.,z)
			var a=s*PI*.5
			var n=j+1+(2 if s>0. else 0)
			bay_gantry(p,a+PI)
			bay_floor(p,n)
			kitted_skiff(lot,p,a,n)
		for n in 3:
			crate(Vector3(s*(11.611+n*2.039),0.,-17.951),.051*s,1.095,"cargo",n+1)
		for k in 2:
			server_shelf(Vector3(s*(17.067+3.331*k),0.,19.899),PI,3.161,1,5)
		for k in 3:
			var z=(k-1.)*4.23
			server_shelf(Vector3(24.966*s,0.,z),-PI*.5*s,3.512,2 if k%2 else 1,6)
		# Engine tug and inspection bed beside each wing.
		drive_trailer(Vector3(s*16.597,0.,0.),PI*.5)
		lab_bench(Vector3(s*9.831,0.,-.617),-s*PI*.5,2)
		lab_bench(Vector3(s*18.644,0.,-16.751),0.,2)
		for j in 3:
			var p=Vector3(s*5.828,0.,-14.+14.*j)
			for k in 15:box(p+Vector3(0.,.021,(k-7)*.934),Vector3(.093,.018,.632),"brass",0.,0)
	var drum=Vector3(0.,0.,-3.214)
	disk(drum+Y*.03,5.019,.023,"gunmetal",64,0.,0)
	disk(drum+Y*.045,4.79,.024,"plate",64,0.,0)
	for r in [3.289,3.442,4.126,4.711,5.127]:
		torus(drum+Y*.054,r,.031,"hull_silver" if r<4. else "steel",0.,0,64)
	for j in 16:
		var a=j*TAU/16.
		box(drum+face(a)*4.476+Y*.073,Vector3(.612,.024,.127),"cabin_white" if j%2 else "amber",a,0)
		if j%2==0:
			box(drum+face(a)*3.708+Y*.071,Vector3(.107,.022,.359),"silver",a,0)
	for s in [-1.,1.]:
		var x=s*5.183
		slab(Vector3(x,15.528,0.),Vector3(.633,.747,39.098),"hull_olive")
		for j in 6:
			var z=-17.726+j*7.112
			stick(Vector3(x,15.364,z),Vector3(s*9.653,16.621,z),.361,.347,"alloy")
			rod(Vector3(x,15.581,z),Vector3(x,16.629,z),.16,"steel")
	var crown=drum+Y*13.114
	torus(crown,4.526,.322,"steel",0.,1,64)
	torus(crown-Y*.149,4.777,.079,"alloy",0.,0,64)
	for j in 8:
		var a=j*PI*.25
		var pt=crown+face(a)*4.551
		rod(pt,pt+Y*3.549,.127,"alloy")
		triangular_light(pt-Y*.287,1.028,a)
	instrument_station(lot,Vector3(.0,0.,-15.264),0.,"Toggle approach lights","Landing sequence lit","Guidance lamps off",true,"bay_lights",2.741)
	mount("bay_lights","light",drum)
	for j in 10:
		for s in [-1.,1.]:
			var z=6.441+j*1.639
			stick(Vector3(s*1.114,.029,z+.484),Vector3(s*.02,.029,z),.102,.031,"azure",0,Y)
	for j in 24:
		var a=j*TAU/24.
		box(face(a)*4.196+Y*.084,Vector3(.34,.028,.074),"ice",a,0)
	end_child()
	mount("bay_lights","rotor",crown)
	for j in 8:
		var a=j*TAU/8.
		box(face(a)*4.391-Y*.306,Vector3(.774,.098,.217),"ice",a,0)
	end_child()
	tie_light("bay_lights",drum+Y*4.881,"75c8fa",5.531,9.613)
	for j in 2:
		server_shelf(Vector3((j-.5)*7.426,0.,-19.921),0.,4.821,2,7)
	wall_screen(Vector3(0.,0.,-19.846),0.,4.191)
func drive_trailer(p:Vector3,a:float):
	push(p,a)
	shade(O,3.954,7.732)
	barrier(O,2.378,5.871,0.,false,2.773)
	slab(Y*.426,Vector3(2.321,.357,5.67),"steel")
	slab(Y*.676,Vector3(2.186,.174,5.366),"hull_olive")
	for s in [-1.,1.]:
		for z in [-1.717,1.717]:
			var b=Vector3(.998*s,.324,z)
			disk(b,.319,.227,"rubber",12,Basis(Z,PI*.5))
			disk(b+X*.108*s,.198,.086,"alloy",12,Basis(Z,PI*.5))
			stick(Vector3(.977*s,.699,z),Vector3(.707*s,1.631,z),.198,.192,"bronze")
		for j in 11:
			box(Vector3(s*1.169,.492,-2.522+j*.499),Vector3(.033,.21,.306),"tangerine" if j%2 else "charcoal",Basis(X,.381),4)
	drive_cell(Y*1.703,0.)
	pop()

func drive_rig(lot,p:Vector3,index:int):
	var key="drive_rig_"+str(index)
	push(p)
	shade(O,6.972,10.037)
	barrier(O,4.061,6.169,0.,false,3.622)
	prism(Y*.147,4.129,.28,6.38,.705,"gunmetal")
	prism(Y*.312,3.983,.087,6.121,.728,"hull_silver")
	for s in [-1.,1.]:
		box(Vector3(s*1.661,.36,0.),Vector3(.142,.042,5.182),"honey",0.,4)
		for j in 2:
			var z=(j-.5)*3.309
			slab(Vector3(s*1.443,.978,z),Vector3(.411,1.332,.467),"alloy")
			stick(Vector3(s*1.341,1.334,z),Vector3(s*.784,1.959,z),.279,.462,"hull_olive")
			slab(Vector3(s*1.436,.771,z),Vector3(.501,.142,.557),"tangerine",0.,4)
			box(Vector3(s*1.37,2.179,z),Vector3(.321,1.567,.314),"steel")
			stick(Vector3(s*1.347,2.861,z),Vector3(s*.55,3.484,z),.207,.27,"silver")
			box(Vector3(0.,3.466,z),Vector3(1.162,.215,.236),"alloy")
			slab(Vector3(s*1.838,.73,z),Vector3(.193,.72,.198),"hull_olive")
			for k in 4:
				rod(Vector3(s*1.686,.416,z+.111*k),Vector3(s*1.652,1.851,z+.05*k),.052,"copper",4)
		for j in 8:
			var z=(j-3.5)*.342
			box(Vector3(s*1.859,1.051,z),Vector3(.219,1.425,.18),"steel",0.,4)
			box(Vector3(s*1.991,1.15,z),Vector3(.073,.696,.067),"standby",0.,4)
	instrument_station(lot,Vector3(0.,0.,4.241),0.,"Test drive pod %02d"%index,"Drive running   /   Bearings nominal","Rotor winding down",false,key,2.362)
	drive_cell(Y*2.021,0.,key)
	mount(key,"light",Y*2.021)
	for s in [-1.,1.]:
		torus(Z*2.532*s,.588,.052,"ice",Basis(X,PI*.5),0,32)
		for j in 8:
			box(Vector3(s*2.037,-.861,(j-3.5)*.342),Vector3(.037,.633,.079),"azure",0.,0)
	end_child()
	tie_light(key,Vector3(0.,2.532,2.886),"6cdfff",3.44,4.59)
	pop()
func engine_hall(lot):
	for s in [-1.,1.]:
		drive_rig(lot,Vector3(6.431*s,0.,-.596),1 if s<0. else 2)
		lab_bench(Vector3(11.728*s,0.,-4.997),-s*PI*.5,2)
		for j in 2:
			server_shelf(Vector3(13.984*s,0.,1.157+3.873*j),-PI*.5*s,3.684,1 if j==0 else 2,6)
			crate(Vector3(s*(7.173+2.119*j),0.,-8.926),s*.076,.959,"steel",j+1)
		# Each drive is fuelled from a wall-mounted return manifold.
		for j in 3:
			var x=(3.112+j*.541)*s
			rod(Vector3(x,1.33,-9.671),Vector3(x,6.645,-9.671),.177,"copper")
			rod(Vector3(x,6.645,-9.671),Vector3(x,6.645,1.948),.177,"copper")
			for z in [-8.,-4.,0.]:
				rod(Vector3(x,6.645,z),Vector3(x,8.343,z),.043,"alloy")
			disk(Vector3(x,6.645,-9.671),.246,.528,"steel",12)
			rod(Vector3(x,6.645,1.948),Vector3(x,8.379,1.948),.177,"copper")
			disk(Vector3(x,6.645,1.948),.246,.502,"steel",12)
			disk(Vector3(x,.837,-9.671),.241,1.662,"alloy",12)
			round_stop(Vector3(x,0.,-9.671),.247,7.11)
	wall_screen(Vector3(0.,0.,-9.433),0.,3.447)
	drive_trailer(Vector3(.0,0.,-5.854),PI*.5)
func field_workshop(lot):
	for s in [-1.,1.]:
		server_shelf(Vector3(12.896*s,0.,-2.592),-PI*.5*s,3.609,1,7)
		server_shelf(Vector3(12.896*s,0.,1.687),-PI*.5*s,3.529,2,7)
		for j in 2:
			lab_bench(Vector3(s*(3.914+4.647*j),0.,-5.632),0.,2)
			crate(Vector3(s*(6.862+2.123*j),0.,4.047),.07*s,.856,"cargo",2-j)
		drive_trailer(Vector3(s*7.75,0.,.368),PI*.5)
	var key="field_lift"
	var anchor=Vector3(0.,0.,-.934)
	instrument_station(lot,Vector3(0.,0.,2.792),0.,"Run the loading hoist","Coupling raised for inspection","Coupling back on the cradle",false,key,1.971)
	wall_screen(Vector3(0.,0.,-6.738))
	push(anchor)
	barrier(O,4.754,4.449,0.,false,5.808)
	prism(Y*.154,4.659,.27,4.492,.531,"hull_olive")
	station_mat(Y*.299,4.413,4.249,"charcoal")
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var corner=Vector3(s*2.026,0.,t*1.794)
			slab(corner+Y*3.175,Vector3(.286,6.342,.368),"steel")
			box(corner+Y*2.716+Z*.212,Vector3(.198,4.662,.041),"silver",0.,4)
			slab(corner+Y*.437,Vector3(.494,.88,.618),"hull_olive")
			disk(corner+Y*5.881,.293,.243,"brass",12)
		slab(Vector3(s*2.02,6.184,0.),Vector3(.557,.467,4.092),"alloy")
		slab(Vector3(0.,6.182,s*1.788),Vector3(4.413,.461,.563),"steel")
		slab(Vector3(0.,6.107,s*.949),Vector3(4.057,.294,.241),"alloy")
		stick(Vector3(s*1.896,6.164,.949),Vector3(s*.417,6.164,-.949),.216,.199,"alloy",1,Y)
		for k in [-1.,1.]:
			rod(Vector3(s*1.181,.329,k*1.106),Vector3(s*1.181,6.119,k*1.106),.037,"steel")
			disk(Vector3(s*1.181,.391,k*1.106),.103,.118,"bronze",12)
			disk(Vector3(s*1.181,6.075,k*1.106),.141,.304,"bronze",12)
		tie_light(key,Vector3(s*1.863,3.834,1.752),"ffbd74",3.132,4.051)
	mount(key,"hoist",Y*.393)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			rod(Vector3(1.181*s,.268,t*1.106),Vector3(1.181*s,1.277,t*1.106),.075,"bronze")
			disk(Vector3(1.181*s,1.239,t*1.106),.119,.151,"alloy",12)
		slab(Vector3(1.162*s,.315,.0),Vector3(.241,.219,2.417),"brass")
		slab(Vector3(.006,.196,1.106*s),Vector3(2.486,.169,.246),"steel")
	disk(Y*.557,1.371,.649,"steel",16)
	disk(Y*1.007,1.438,.241,"alloy",16)
	disk(Y*1.237,1.293,.237,"hull_olive",16)
	disk(Y*1.442,.921,.261,"charcoal",16)
	for j in 16:
		var a=j*TAU/16.
		slab(face(a)*1.322+Y*.551,Vector3(.259,.597,.341),"hull_silver",a,4)
		box(face(a)*1.235+Y*1.357,Vector3(.19,.108,.286),"copper",a,4)
	end_child()
	pop()
func pilot_rig(lot,p:Vector3,a:float,index:int):
	var key="pilot_rig"+str(index)
	push(p,a)
	station_mat(Vector3(0.,0.,-2.319),6.669,7.977,"navy")
	for s in [-1.,1.]:
		barrier(Vector3(s*2.561,0.,-2.563),.411,5.664,0.,false,1.66)
		slab(Vector3(2.542*s,.526,-2.538),Vector3(.436,.989,5.657),"hull_olive")
		slab(Vector3(2.513*s,1.047,-2.539),Vector3(.386,.128,5.621),"alloy")
		for j in 3:
			var z=-5.387+j*2.591
			stick(Vector3(2.532*s,1.051,z),Vector3(s*1.887,3.071,z),.193,.198,"steel")
			stick(Vector3(1.883*s,3.066,z),Vector3(s*1.192,3.645,z),.159,.187,"silver")
			slab(Vector3(.599*s,3.632,z),Vector3(1.23,.194,.178),"steel")
		slab(Vector3(1.177*s,3.628,-2.772),Vector3(.214,.147,5.446),"steel")
		box(Vector3(1.171*s,3.536,-2.743),Vector3(.092,.052,5.298),"cabin_white",0.,0)
		barrier(Vector3(2.321*s,0.,-5.958),.449,1.184,-.341*s,false,3.144)
		slab(Vector3(2.29*s,1.642,-5.968),Vector3(.25,3.233,1.189),"steel",-.384*s)
		for j in 7:
			box(Vector3(s*2.813,.843,-4.831+.739*j),Vector3(.123,.202,.441),"hull_silver",0.,4)
	slab(Vector3(0.,1.782,-6.48),Vector3(4.431,3.457,.32),"hull_olive")
	slab(Vector3(0.,1.851,-6.31),Vector3(4.179,2.638,.129),"void")
	barrier(Vector3(0.,0.,-6.426),4.461,.43,0.,false,3.412)
	text3("SIM  /  %02d"%index,Vector3(0.,3.311,-6.271),.174,AMBER,0.,TYPE)
	helm_station(lot,key,index,true)
	mount(key,"light",Vector3(0.,1.818,-6.209))
	for j in 156:
		var q=Vector3(rnd.randf_range(-2.015,2.015),rnd.randf_range(-1.239,1.239),.021)
		box(q,Vector3.ONE*.018*rnd.randf_range(.61,1.83),"cabin_white" if j%5 else "sun",0.,0)
	ball(Vector3(-1.249,.489,.016),Vector3(.673,.673,.074),"aqua",0.,0)
	torus(Vector3(-1.249,.489,.052),.358,.018,"ice",Basis(X,PI*.5),0,32)
	end_child()
	light(Vector3(0.,2.929,-2.314),"dcecf5",2.113,5.542)
	pop()
func pilot_school(lot):
	for s in [-1.,1.]:
		for j in 2:
			var n=j+1+(2 if s>0. else 0)
			pilot_rig(lot,Vector3(s*6.639,0.,-.671+9.104*j),0.,n)
		for j in 3:
			study_desk(Vector3(14.912*s,0.,-5.087+4.562*j),-PI*.5*s,1)
			server_shelf(Vector3(16.617*s,0.,-5.087+4.562*j),-PI*.5*s,2.357,2,4)
		coach(Vector3(s*11.661,0.,8.916),PI,"navy",3)
		server_shelf(Vector3(s*7.531,0.,-11.497),0.,5.713,1,5)
		wall_screen(Vector3(s*12.613,0.,-11.094),0.,3.292)
	wall_screen(Vector3(0.,0.,-11.502),0.,4.858)
	terminal(Vector3(0.,0.,-8.976),0.,"chart","Choose a course",2.313,"ice")
	starfield(Vector3(0.,2.228,-10.059),1.057,.21,73)

func routing_beacon(p:Vector3,a:float,index:int):
	push(p,a)
	round_stop(O,1.669,2.491)
	shade(O,4.28,4.28)
	disk(Y*.113,1.713,.217,"hull_olive",12)
	taper(Y*.456,1.475,1.164,.551,"steel",12)
	disk(Y*.747,1.366,.172,"alloy",12)
	disk(Y*.85,1.234,.093,"ebony",24)
	torus(Y*.912,1.123,.024,"ice",0.,0,32)
	for j in 8:
		var v=face(j*PI*.25)
		box(v*1.017+Y*.913,Vector3(.206,.043,.047),"cabin_white",j*PI*.25,0)
		slab(v*.831+Y*.994,Vector3(.148,.183,.152),"silver",j*PI*.25,4)
	for j in 4:
		var a0=j*PI*.5
		var v=face(a0)*.362
		rod(Y*1.723+v,Y*.889+v,.082,"bronze")
	disk(Y*1.317,.245,.833,"mist",24,0.,0)
	disk(Y*1.711,.616,.243,"hull_olive",16)
	disk(Y*1.913,.419,.204,"silver",16)
	var z=2.124
	for j in 3:
		torus(Y*(z+j*.204),.764+j*.191,.029,"aqua" if j>0 else "dim",Basis(X,.113*index),0,48)
	site("chart",Y*1.721+Z*.781,"Advance stellar course",1.086,4.589)
	starfield(Y*2.672,1.372,PI*.093*index,113,"cabin_white")
	pop()

func flight_projection(key:String,p:Vector3,r:float):
	# The plate models all six piers and the cluster of towers at their centre.
	push(p)
	round_stop(O,r+.074,1.207)
	shade(O,r*2.84,r*2.84)
	disk(Y*.106,r+.076,.197,"steel",12)
	taper(Y*.471,r-.071,r*.772,.586,"hull_olive",12)
	disk(Y*.839,r,.214,"silver",24)
	disk(Y*.949,r*.938,.071,"ebony",48)
	for j in 12:
		push(face(j*PI/6.)*r*.894+Y*.979,rot(j*PI/6.)*Basis(X,-PI/2))
		marks(O,.112,3,j,"dim")
		pop()
	torus(Y*.983,r*.819,.019,"cabin_white",0.,0,48)
	mount(key,"light",Y*1.491)
	disk(Y*.011,r*.207,.11*r,"aqua",12,0.,0)
	box(Y*(.207*r),Vector3(.084*r,.371*r,.084*r),"ice",0.,0)
	for j in 6:
		var b=j*TAU/6.+PI*.166667
		push(O,b)
		box(Z*r*.422,Vector3(r*.123,r*.044,r*.519),"aqua",0.,0)
		box(Z*r*.419+Y*.036*r,Vector3(r*.009,r*.013,r*.523),"ice",0.,0)
		if j%2:
			box(Z*r*.681,Vector3(r*.289,r*.064,r*.113),"tint",0.,0)
			disk(Z*r*.742,.07*r,.04*r,"aqua",12,0.,0)
			torus(Z*r*.742+Y*r*.028,.063*r,.007*r,"honey",0.,0,16)
		else:
			box(Z*r*.624,Vector3(r*.328,r*.048,r*.214),"aqua",0.,0)
			for s in [-1.,1.]:
				box(Vector3(.115*s,0.,.771)*r,Vector3(.071,.049,.142)*r,"aqua",s*.322,0)
		for i in 7:
			var location=Vector3(.053 if i%2 else -.053,0.,.241+i*.071)*r
			var h=(.122+.052*sin(float(i*4+j*2)))*r
			box(location+Y*h*.5,Vector3(.036*r,h,.047*r),"ice" if i%2 else "dim",0.,0)
		for k in 3:
			var h=r*(.183+.067*cos(2.73*k+j))
			box(Vector3(k*.067-.074,h*.477/r,.141)*r,Vector3(r*.034,h,r*.043),"ice",0.,0)
		pop()
	for j in 3:torus(Y*.019*j,r*(.875+.073*j),r*.00471,"dim",0.,0,64)
	end_child()
	mount(key,"sweep",Y*1.892)
	for j in 3:
		var b=TAU*j/3.
		var pt=face(b)*r*.917+Y*.183*j
		torus(Y*.183*j,r*(.923-.037*j),.009,"dim",0.,0,64)
		ball(pt,Vector3.ONE*.093,"sun",0.,0)
		for i in 6:
			box(face(b-.051*i)*r*.917+Y*.183*j,Vector3(.043,.017,.024),"honey",b-.051*i,0)
	end_child()
	tie_light(key,Y*2.134,"5de0ff",4.97,4.977)
	pop()
func flight_lobby(lot):
	# The lift axis at x=0 is deliberately clear from the doorway to the tower.
	for s in [-1.,1.]:
		var key="dispatcher_"+("east" if s>0. else "west")
		var x=8.191*s
		var ctr=Vector3(x,0.,1.619)
		flight_projection(key,ctr,2.312)
		instrument_station(lot,ctr+Z*3.686,0.,"Toggle local flight plot","Traffic plot active","Plot in standby",true,key)
		for k in 2:
			server_shelf(Vector3(17.414*s,0.,-1.84+4.116*k),-s*PI*.5,3.889,2,7)
			terminal(Vector3(13.425*s,0.,-1.636+3.984*k),-s*PI*.5)
			steel_chair(Vector3(12.299*s,0.,-1.756+3.978*k),s*PI*.5,"navy")
			coach(Vector3(s*(6.817+k*5.063),0.,10.252),PI,"navy",3)
		arc_table(Vector3(s*10.056,0.,-9.168),5.442,1.479,4)
		wall_screen(Vector3(s*10.131,0.,-13.39),0.,4.117)
		# Twin swept control arches and track edge illumination.
		for zz in [-4.319,7.646]:
			for ux in [3.942,13.451]:
				var at=Vector3(ux*s,0.,zz)
				barrier(at,.627,.625,0.,false,6.338)
				shade(at,1.943,2.243)
				slab(at+Y*.172,Vector3(.741,.343,.762),"hull_olive")
				slab(at+Y*3.228,Vector3(.542,6.471,.522),"steel")
				box(at+Y*3.139+Z*.269,Vector3(.118,5.548,.069),"cabin_white",0.,0)
				var joint=Vector3((ux*.61+3.379)*s,8.772,zz)
				stick(at+Y*6.342,joint,.532,.531,"alloy")
				stick(joint,joint+Y*3.94,.215,.337,"steel")
			slab(Vector3(8.681*s,8.765,zz),Vector3(5.966,.421,.548),"alloy")
			triangular_light(Vector3(8.619*s,8.481,zz),1.12)
		light(Vector3(x,5.57,-8.),"fcdbac",3.281,8.271)
	for j in 19:
		for s in [-1.,1.]:
			var z=-1.596+.771*j
			box(Vector3(s*1.699,.031,z),Vector3(.081,.029,.526),"honey" if j%3==0 else "silver",0.,0)
func traffic_watch(lot):
	var key="tower_traffic"
	flight_projection(key,Vector3(0.,0.,-2.768),1.823)
	instrument_station(lot,Vector3(0.,0.,.121),0.,"Toggle approach radar","Tracking three aircraft","Tracking paused",true,key)
	for s in [-1.,1.]:
		terminal(Vector3(5.447*s,0.,-2.779),-.279*s,"sensor","Inspect city gauges",2.728,"ice")
		helm_chair(Vector3(5.237*s,0.,-1.579),-.279*s)
		server_shelf(Vector3(s*8.395,0.,.278),-PI*.5*s,2.815,2,5)
		coach(Vector3(4.993*s,0.,2.719),PI,"hide",2)
		rib_lamp(Vector3(6.276*s,0.,2.645),2.286,.086,"honey")
func crew_room(lot):
	# Paired briefing rows leave an uninterrupted sightline to the raised display.
	for s in [-1.,1.]:
		for j in 3:
			push(Vector3(s*5.014,0.,-1.323+3.126*j),-.151*s)
			table(O,5.698,1.046,0.,.761,"wood")
			for k in 4:
				var x=(k-1.5)*1.291
				steel_chair(Vector3(x,0.,.894),PI+rnd.randf_range(-.072,.072),"navy")
				slab(Vector3(x,.781,.016),Vector3(.438,.038,.298),"hull_olive",.05*k,2)
				box(Vector3(x,.802,.016),Vector3(.361,.011,.224),"tint",.05*k,2)
				if (j+k)%3==0:mug(Vector3(x+.447,.764,-.121),"ivory")
			pop()
		coach(Vector3(s*11.895,0.,7.792),PI,"hide",3)
		server_shelf(Vector3(s*15.76,0.,5.464),-PI*.5*s,3.317,1,4)
		server_shelf(Vector3(s*15.76,0.,1.666),-PI*.5*s,3.317,1,5)
		# Open helmet racks with smoked visors and tethers.
		push(Vector3(12.928*s,0.,-4.713),-PI*.5*s)
		barrier(O,6.479,1.014,0.,false,2.551)
		for k in range(6):
			var x=(k-2.5)*1.06
			slab(Vector3(x,1.148,-.35),Vector3(1.031,2.281,.217),"hull_olive")
			slab(Vector3(x,.206,0.),Vector3(1.054,.236,.771),"steel")
			slab(Vector3(x,1.761,0.),Vector3(1.052,.097,.742),"silver")
			pad(Vector3(x,1.067,-.013),Vector3(.588,1.024,.29),"cargo" if k%3 else "navy")
			for side in [-1.,1.]:
				stick(Vector3(x+.235*side,.883,.044),Vector3(x+.181*side,1.499,.18),.116,.081,"charcoal",4)
				slab(Vector3(x+.128*side,.955,.177),Vector3(.217,.251,.139),"charcoal",0.,4)
			ball(Vector3(x,2.056,.053),Vector3(.558,.531,.518),"hull_silver",0.,4)
			ball(Vector3(x,2.049,.156),Vector3(.551,.28,.464),"void",0.,4)
			slab(Vector3(x,.441,.118),Vector3(.717,.231,.511),"hide",0.,4)
		slab(Y*2.411,Vector3(6.455,.146,.921),"steel")
		box(Y*2.334+Z*.41,Vector3(6.19,.049,.061),"cabin_white",0.,0)
		pop()
		rib_lamp(Vector3(s*9.186,0.,-8.216),3.104,.132)
		wall_screen(Vector3(5.212*s,0.,-10.881),0.,4.142)
	routing_beacon(Vector3(0.,0.,-8.615),0.,1)
	terminal(Vector3(0.,0.,-5.668),0.,"chart","Change briefing course",2.35,"ice")
	# A narrow sideboard stays clear of the instructor's path behind the projector.
	table(Vector3(0.,0.,-11.294),3.678,.79,0.,.814,"hull_olive")
	bookstack(Vector3(1.036,.814,-11.367),3,.067)
	mug(Vector3(-1.214,.814,-11.236),"oxide")
