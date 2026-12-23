extends "res://scripts/atrium.gd"
## Optional command spine. Set A_ROOT.y to 291.3 to place the gate room 298.7 m above SEA.
## The initial ground junction remains the link between the spire, archives and infirmary.
const T_GROUND=Vector3(A_ROOT.x,.0,A_ROOT.z)
const T_CAR=T_GROUND+Vector3(0.,.0,27.)
const T_H=A_ROOT.y
# Travel indices 0 and 1 remain the original city and Gate Room endpoints.
# The two intermediate heights are inferred from the available structural bays.
const COMMAND_HEIGHTS=[0.,T_H,269.55,258.27]
const COMMAND_STOPS=["Concourse","Gate Room","Systems lab","Main power room"]
const COMMAND_KEYS=[0,3,2,1]
const T_OPENING=Vector2(2.137,2.237)
const T_FLOOR=Vector2(2.052,2.152)
const T_BEAM=Vector2(2.193,2.302)
const T_LEGEND=["West terrace","East terrace"]
const T_KEY=["west_terrace","east_terrace"]
const T_TURN=[1.,-1.]
const T_NORTH=-1.
const T_SOUTH=1.
const T_ROOF=11.697
var t_ready=false
var t_frame_maps={}
var t_lift={}
var spire:Array=[]
func stop_height(i:int)->float:
	return COMMAND_HEIGHTS[i] if i<4 else float(spire[i-4].y)
func stop_name(i:int)->String:
	return COMMAND_STOPS[i] if i<4 else str(spire[i-4].id)+" "+str(spire[i-4].use).capitalize()
var t_distance_reading=0
var t_terraces=[]
var t_faces=[]
var t_hinges=[]
var t_mast_mode=0
var t_last_car_level=-1
var t_last_car_height=-100.
var t_bands=[]
var t_trim={}
var t_lower_shell=[]
var t_heading=""
var t_safety=[]
var t_lift_lights=[]
var t_label:Label3D
var t_arrows=[]
var t_car_meters=[]
func t_cutout(margin=.0)->PackedVector2Array:
	var x=T_OPENING.x+margin
	var p=27.-T_OPENING.y-margin
	var q=27.+T_OPENING.y+margin
	return a_poly([-x,p,x,p,x,q,-x,q])
func t_stair_void():
	return a_poly([3.424,9.014,7.814,9.014,7.814,19.183,3.424,19.183])
func t_ground(x:float,h:float,d:float)->Vector3:
	return T_GROUND+Vector3(x,h,d)
func t_in_cabin(p:Vector3)->bool:
	var v=p-T_CAR
	return absf(v.x)<T_OPENING.x+.021 and absf(v.z)<T_OPENING.y+.076
func t_at_level(p:Vector3)->bool:
	if not t_ready:return false
	var v=p-A_ROOT
	return v.y> -1.811 and v.y<=36.46 and absf(v.x)<=25.07 and v.z> -6.391 and v.z<34.301
func t_in_transfer(v:Vector2)->bool:
	return absf(v.x)<=19.12 and v.y>= -5.11 and v.y<=33.09 and Geometry2D.is_point_in_polygon(v,a_outline)
func t_terrace(v:Vector2)->String:
	if absf(v.x)<18.968 or absf(v.x)>24.52 or v.y<7.181 or v.y>20.906:return ""
	var idx=1 if v.x>.0 else 0
	if Geometry2D.is_point_in_polygon(v,t_terraces[idx]):return T_KEY[idx]
	return ""
func terrain(p:Vector3)->float:
	if t_ready:
		var v=a_local(p)
		if absf(p.y)<2.413 and t_in_transfer(v):return 0.
		if absf(p.y-T_H)<2.413 and t_terrace(v)!="":return T_H
	return super.terrain(p)
func zone_of(p:Vector3)->String:
	if t_ready:
		var v=a_local(p)
		if absf(p.y)<2.413 and t_in_transfer(v):return "gate_lift" if t_in_cabin(p) else "transfer"
		if absf(p.y-T_H)<2.413:
			if t_in_cabin(p):return "gate_lift_up"
			var name0=t_terrace(v)
			if name0!="":return name0
	return super.zone_of(p)
func t_register():
	for loc in [
			["transfer","Tower concourse",t_ground(.0,.0,14.),19.,"The central lift rises to the navigation chamber."],
			["gate_lift","Gate room lift",T_CAR,2.138,"Board from the south and use the lift."],
			["gate_lift_up","Gate room lift",T_CAR+T_H*Y,2.138,"Exit toward the gate, or ride back to the concourse."]]:
		location(loc[0],loc[1],loc[2],loc[3],loc[4],4)
		map_nodes[loc[0]]["atrium"]=true
		map_nodes[loc[0]]["transfer"]=loc[0]!="gate_lift_up"
	outside_link("transfer","gate_lift")
	outside_link("gate_lift","gate_lift_up")
	outside_link("gate_lift_up","gate")
	for j in 2:
		var s=A_BANDS[j]
		var poly=a_poly([18.954*s,10.546,20.371*s,9.922,21.774*s,7.884,23.226*s,8.482,24.178*s,11.214,24.178*s,16.786,23.226*s,19.518,21.774*s,20.116,20.371*s,18.078,18.954*s,17.454])
		t_terraces.append(poly)
		location(T_KEY[j],T_LEGEND[j],a_world(s*21.693,.0,14.),2.341,"Observation deck • 298.7 m above sea level",8)
		map_nodes[T_KEY[j]]["atrium"]=true
		outside_link("gate",T_KEY[j])
	t_ready=true
func a_floor_slab():
	if T_H<1.:
		super.a_floor_slab()
		return
	# Preserve the ramp above the west flight. Only the last half-flight
	# opens into the Gate Room. The landing underneath gets a thin soffit.
	var throat=a_poly([5.623,10.363,7.662,10.363,7.662,16.09,5.623,16.09])
	for part in a_cut_pieces(a_outline,[t_cutout(),t_stair_void()]):a_plate(part,.0,-.97,"a_lower","gunmetal")
	for part in a_cut_pieces(t_stair_void(),[throat]):a_plate(part,.0,-.155,"a_lower","gunmetal")
	for edge in [[0,1],[1,2],[3,0]]:a_rail(throat[edge[0]],throat[edge[1]],0.,1.,1.04)
func a_south():
	if T_H<1.:
		super.a_south()
		return
	# Daylight behind the through-car. The open balcony above retains the three-sided mosaic.
	var w=6.411
	var d=33.
	var h=3.369
	var half=3.214
	box(Vector3(0.,.244,d),Vector3(w,.486,.529),"a_plinth")
	box(Vector3(0.,1.853,d),Vector3(w,2.742,.04),"a_clear",.0,0)
	barrier(Vector3(0.,0.,d),w+.071,.512,.0,false,3.42)
	for x in [-3.153,-2.238,-1.282,1.282,2.238,3.153]:
		box(Vector3(x,1.883,d),Vector3(.097,2.737,.398),"a_mullion")
		box(Vector3(x,1.883,d-.21),Vector3(.034,2.749,.041),"a_glint",.0,4)
	for y in [.498,2.689,2.874,3.187]:
		box(Vector3(.0,y,d),Vector3(w+.043,.108,.446),"a_portal")
	for s in A_BANDS:a_louver(Vector3(s*3.171,.0,d-.277),3.265,PI,.143,6)
	box(Vector3(.0,3.374,d),Vector3(w+.04,.41,.494),"a_column")
	box(Vector3(.0,10.262,d),Vector3(w+.04,2.971,.498),"a_wall")
	for s in A_BANDS:
		var x=s*3.037
		stick(Vector3(x,3.531,d+.176),Vector3(x*.87,8.77,d+.151),.187,.487,"a_portal")
func a_side_label(east:bool)->String:
	if T_H<1.:return super.a_side_label(east)
	return T_LEGEND[1 if east else 0]
func t_side_terraces():
	a_stage("Navigation terraces")
	for j in 2:
		var s=A_BANDS[j]
		var shape=t_terraces[j]
		a_plate(shape,-.007,-.689,"a_dark_floor","a_column")
		for k in shape.size()-1:
			var a=shape[k]
			var b=shape[k+1]
			var dw=Vector2(s*21.73,14.)
			var length=a.distance_to(b)
			a_rail(a,b,.0,-s,1.161)
			a_beam(a,b,-.071,.171,.168,"a_glint")
			a_beam(a,b,-.531,.252,.198,"a_mullion")
			a_beam(a,b,-.582,.278,.023,"a_amber",4)
			a_strip(a.lerp(dw,.127),b.lerp(dw,.127),.002,.048,"a_trim")
			a_strip(a.lerp(dw,.172),b.lerp(dw,.172),.003,.027,"a_glint")
			if k in [1,4,7]:
				var len=a_span(a,b)
				box(Y*.551,Vector3(len-.101,.831,.019),"a_clear",.0,0)
				pop()
		for d in [10.043,17.957]:
			var p=Vector3(s*22.881,.0,d)
			var top=Vector3(s*22.691,3.763,14.+(d-14.)*.927)
			slab(p+Y*.176,Vector3(.427,.331,.521),"a_column")
			stick(p,top,.143,.242,"a_glint")
			stick(top,Vector3(s*19.,5.311,d),.176,.262,"a_column")
			var q=Vector3(s*19.21,.0,d)
			stick(q+Y*3.879,top,.071,.147,"a_rim",4)
			round_stop(p,.267,3.541)
			a_louver(p+X*s*.093,2.632,s*.5*PI,.131,8)
			a_louver(q,4.681,-s*.5*PI,.171,6)
			a_bounce(p+Y*1.771,"edc797",.734,3.151,.221,true)
		for d in ([11.652,16.348] if j==0 else []):
			var q=Vector3(21.593*s,.0,d)
			push(q,PI*.5)
			shade(O,2.183,.949)
			barrier(O,1.632,.499,.0,false,.531)
			slab(Y*.442,Vector3(1.633,.128,.476),"a_portal")
			for k in A_BANDS:
				box(Vector3(.656*k,.193,.0),Vector3(.171,.374,.361),"a_column")
				box(Vector3(.654*k,.081,.0),Vector3(.274,.136,.434),"a_glint",.0,4)
			for k in range(4):
				box(Vector3(.0,.517,(k-1.5)*.111),Vector3(1.632,.019,.083),"a_cabinet",.0,4)
			pop()
		for q in [shape[2],shape[7]]:
			var p=a_flat(q,-.618)
			stick(p,Vector3(s*17.231,-8.616,q.y),.581,.71,"a_column")
			stick(p-Y*.217,Vector3(s*18.771,-6.492,q.y-.117),.169,.417,"a_glint",4)
	a_flush()


func t_transfer_envelope():
	a_flush()
	start("Command spine lower shell",T_GROUND)
	t_lower_shell.append(stage)
	a_plate(a_outline,.0,-.961,"a_lower","gunmetal")
	for part in a_cut_pieces(a_outline,[t_cutout(.198)]):a_plate(part,T_ROOF+.084,T_ROOF-.397,"a_column","a_plinth")
	for j in a_outline.size():
		var a=a_outline[j]
		var b=a_outline[(j+1)%a_outline.size()]
		match j:
			4:
				a_modular_wall(a,Vector2(19.,10.761),j)
				a_airlock(Vector2(19.,10.761),Vector2(19.,17.239),"Infirmary",false,"Tower lift")
				a_modular_wall(Vector2(19.,17.239),b,j)
			6:
				a_modular_wall(a,Vector2(3.214,33.),j)
				a_airlock(Vector2(3.214,33.),Vector2(-3.214,33.),"Control room",false,"Gate lift")
				a_modular_wall(Vector2(-3.214,33.),b,j)
			8:
				a_modular_wall(a,Vector2(-19.,17.239),j)
				a_airlock(Vector2(-19.,17.239),Vector2(-19.,10.761),"Archives",false,"Tower lift")
				a_modular_wall(Vector2(-19.,10.761),b,j)
			_:a_modular_wall(a,b,j)
		for h in [-.168,-.899,11.668]:
			a_beam(a,b,h,.791,.157,"a_portal")
	a_flush()
func t_pier(p:Vector3,a:float):
	push(p,a)
	shade(O,3.811,3.681)
	round_stop(O,1.007,11.22)
	for row in [[.132,.264,1.163,"a_column"],[.352,.207,1.057,"a_trim"],[.632,.403,.992,"a_portal"],[1.272,.939,.884,"a_plinth"],[5.265,7.128,.753,"a_wall"],[8.861,.176,.831,"a_trim"],[9.342,.804,.955,"a_column"],[10.266,1.178,1.071,"a_plinth"],[11.064,.611,1.36,"a_column"]]:
		disk(Y*row[0],row[2],row[1],row[3],8,PI*.125)
	for i in 4:
		push(O,i*PI*.5)
		box(Vector3(.0,5.264,.713),Vector3(.472,7.141,.126),"a_mullion")
		box(Vector3(.0,5.264,.788),Vector3(.414,7.133,.069),"a_portal",.0,4)
		a_louver(Vector3(.0,1.742,.844),7.067,.0,.188,9)
		for s in A_BANDS:
			var p0=Vector3(.249*s,1.667,.781)
			var p1=p0+Y*7.14
			stick(p0,p1,.041,.042,"a_glint",4)
			stick(p0,Vector3(.292*s,.706,.922),.082,.091,"a_glint",4)
			stick(p1,Vector3(.291*s,9.571,.996),.083,.093,"a_glint",4)
		pop()
	pop()
func t_route_inlay(a:Vector2,b:Vector2,w:float):
	var len=a_span(a,b)
	box(Y*.008,Vector3(len,.013,w),"a_dark_floor",.0,0)
	for s in A_BANDS:
		box(Vector3(.0,.019,w*s*.411),Vector3(len,.017,.052),"a_glint",.0,4)
		box(Vector3(.0,.019,w*s*.443),Vector3(len,.017,.081),"a_line",.0,4)
		var count=maxi(1,int(len/1.18))
		for j in count:
			var x=((j+.5)/count-.5)*len
			box(Vector3(x,.026,w*.444*s),Vector3(.517,.007,.024),"a_orange",.0,4)
	pop()
func t_reception():
	# Relief of the six radial piers and the expedition tower, mounted within a folded light well.
	push(Vector3(.0,.0,5.189))
	shade(O,7.382,7.382)
	round_stop(O,2.603,3.341)
	disk(Y*.126,2.649,.249,"a_column",12,PI/12.)
	disk(Y*.29,2.384,.167,"a_trim",12,PI/12.)
	taper(Y*.555,2.24,1.991,.413,"a_plinth",12,PI/12.)
	disk(Y*.776,2.31,.139,"a_ring",12,PI/12.)
	disk(Y*.885,2.402,.079,"a_glint",12,PI/12.)
	disk(Y*.938,2.261,.04,"a_keys",24)
	for i in [1.032,2.023,2.159]:
		torus(Y*.961,i,.01,"a_jade",.0,4,48)
	for i in 6:
		push(Y*.963,i*PI/3.)
		box(Z*.871+Y*.052,Vector3(.257,.108,1.312),"a_plinth",.0,4)
		box(Z*.891+Y*.114,Vector3(.031,.014,1.336),"a_amber",.0,4)
		var l=.907 if i%2==0 else .741
		var deck=a_poly([-.145,1.181,-l*.41,1.39,-l*.467,1.718,-.146,1.783,-.086,1.939,.071,1.941,.149,1.813,l*.43,1.749,l*.49,1.431,.201,1.262])
		a_plate(deck,.149,.006,"a_glint","a_column",false)
		for j in 6:
			var p=Vector3((j%3-1)*.093,.149,1.412+.112*(j/3))
			var h=.076+.031*((i+j*7)%6)
			disk(p+Y*h*.5,.043,h,"a_rim" if j%3 else "a_portal",6,.0,2)
			disk(p+Y*h,.018,.014,"a_amber",6,.0,2)
		var p=Vector3(.0,.0,1.831)
		disk(p+Y*.171,.116,.039,"a_column",12,.0,4)
		torus(p+Y*.193,.088,.011,"a_teal",.0,2,16)
		pop()
	disk(Y*1.057,.411,.184,"a_column",12)
	for j in 16:
		var a=TAU*j/16.
		var q=face(a)*.303
		var h=.322+.07*((j*13)%5)
		disk(q+Y*(1.15+h*.5),.056,h,"a_plinth" if j%2 else "a_glint",8,a,4)
		taper(q+Y*(1.176+h),.055,.011,.161,"a_glint",8,a,4)
	disk(Y*1.549,.094,.852,"a_rim",8)
	taper(Y*1.996,.082,.16,.178,"a_trim",8)
	disk(Y*2.121,.139,.18,"a_column",8)
	box(Vector3(.0,2.311,.017),Vector3(.106,.366,.095),"brilliant",.0,4)
	disk(Y*2.499,.029,.029,"a_teal",10,.0,4)
	push(Vector3(.0,1.214,2.233),Basis(X,-.328))
	slab(-Z*.063,Vector3(1.673,.501,.244),"a_column",.0,4)
	box(Z*.073,Vector3(1.548,.361,.029),"a_recess",.0,4)
	text3("STAR CITY",Vector3(.0,.062,.093),.136,FACE,.0,TYPE,19.)
	text3("TOWER   /   GATE   298.7 M",Vector3(.0,-.082,.093),.067,AMBER,.0,TYPE,16.)
	pop()
	site("sensor",Vector3(.0,1.234,2.263),"Check city systems",1.243,3.527,Z)
	a_bounce(Vector3(.0,3.468,.0),"9bd7f6",3.767,7.126,.321)
	pop()
func t_transfer_gallery():
	a_flush()
	start("Tower • lower concourse",T_GROUND)
	var left=Vector2(-2.112,14.)
	var right=Vector2(2.112,14.)
	t_route_inlay(Vector2(-18.916,14.),left,4.148)
	t_route_inlay(right,Vector2(18.916,14.),4.148)
	t_route_inlay(Vector2(.0,11.867),Vector2(.0,24.127),4.217)
	t_route_inlay(Vector2(.0,29.431),Vector2(.0,32.821),3.211)
	for s in A_BANDS:
		t_route_inlay(Vector2(s*1.774,20.11),Vector2(s*4.386,23.636),2.692)
		t_route_inlay(Vector2(s*4.416,23.411),Vector2(s*4.416,28.997),2.626)
		t_route_inlay(Vector2(s*4.439,28.896),Vector2(s*1.341,31.293),2.658)
		t_route_inlay(Vector2(s*2.003,14.581),Vector2(s*3.891,16.293),1.124)
		var q=Vector3(7.331*s,.0,8.331)
		t_pier(q,.392)
		t_pier(Vector3(7.331*s,.0,19.31),-.392)
		t_pier(Vector3(13.889*s,.0,26.266),.392)
		t_pier(Vector3(12.739*s,.0,4.687),-.392)
		for d in [8.331,19.31]:
			var p=Vector3(7.331*s,8.621,d)
			var r=Vector3(3.239*s,11.027,d)
			stick(p,r,.631,.541,"a_portal")
			stick(p+Y*.28,r+Y*.214,.139,.716,"a_rim",4)
			stick(p-Y*.168,r-Y*.24,.187,.712,"a_mullion",4)
			stick(p-Y*.279,r-Y*.351,.069,.659,"a_amber",4)
			stick(r,r-X*3.244*s,.509,.583,"a_column")
			var other=Vector3(18.763*s,11.048,d)
			stick(p,other,.471,.359,"a_column")
			stick(p-Y*.244,other-Y*.227,.119,.408,"a_rim",4)
		for d in [4.132,9.917,16.228,22.838,28.688]:
			var x=11.581 if d<24. else 8.141
			var p=Vector3(x*s,10.997,d)
			a_skytray(p,.0,4.191,1.83,"a_amber")
			a_bounce(p-Y*2.813,"ffddaf",5.222,10.037,.791)
		for d in [9.807,18.021]:
			coach(Vector3(s*12.792,.0,d),.0 if d<14. else PI,"linen",4)
			var planter=15.18 if s<0. and d<14. else 10.483
			foliage(Vector3(s*planter,.0,d),.421)
		t_route_inlay(Vector2(6.546*s,12.287),Vector2(6.546*s,15.613),.447)
		a_jade_coffer(Vector3(8.442*s,.0,1.632),-.472*s,2.883,4.732)
		foliage(Vector3(6.478*s,.0,2.617),.518)
		for k in 3:
			var x=13.742+s*.247+1.349*k
			var d=21.629+.317*k
			if k==0:a_field_case(Vector3(s*x,.0,d),.472,"cargo",2)
			elif k==1:a_holdall(Vector3(s*x,.0,d),-.112)
			else:a_travel_cart(Vector3(s*x,.0,d),.22*s,1 if s>0. else 0)
		var b=Vector3(8.881*s,.0,26.672)
		coach(b,PI-.279*s,"a_leather",3)
		table(b-Z*1.366,1.493,.747,-.243*s,.49,"a_portal")
		bookstack(b+Vector3(.016,.491,-1.401),2,-.282*s)
		a_beaker(b+Vector3(.421,.491,-1.452))
		foliage(b+Vector3(1.752*s,.0,-.401),.373)
		a_bounce(Vector3(s*3.113,3.926,28.141),"ffc892",3.981,6.318,.393)
		a_bounce(Vector3(s*9.656,2.537,12.683),"e7efe9",1.957,6.463,.197)
		a_bounce(Vector3(s*11.751,2.933,22.381),"d0dbef",1.931,6.197,.278)
	for d in [4.726,13.918,22.306]:
		a_skytray(Vector3(.0,11.071,d),.0,4.316,2.744,"a_frost")
		a_bounce(Vector3(.0,8.197,d),"c4dfef",5.827,11.19,.538)
	t_reception()
	for s in A_BANDS:
		var p=Vector3(s*4.707,.0,8.527)
		a_piano(p,-s*.411,"Tower telemetry",true)
		a_task_chair(p+Vector3(-s*.448,.0,.922),PI-.473*s)
	a_flush()


func t_car_hall(lev:float,south:bool):
	# Fixed steel entrance, independent of the translating car and its two sliding door pairs.
	var facing=1. if south else -1.
	push(Y*lev)
	for s in A_BANDS:
		var p=Vector3(s*T_BEAM.x,1.502,.0)
		box(p,Vector3(.109,2.981,4.61),"a_clear",.0,0)
		barrier(Vector3(s*2.141,.0,.0),.237,4.597,.0,false,3.151)
		box(p+Y*.978,Vector3(.243,.132,4.612),"a_ring")
		for k in A_BANDS:
			var q=Vector3(s*T_BEAM.x,.0,k*T_BEAM.y)
			box(q+Y*1.531,Vector3(.311,3.072,.318),"a_portal")
			a_louver(q+Z*.198*k,2.937,.0 if k>0. else PI,.146,7)
			barrier(q,.358,.407,.0,false,3.082)
		var inner=1.212
		var outer=2.152
		var width=outer-inner
		var x=(inner+outer)*.5*s
		var e=Vector3(x,.0,T_BEAM.y*facing)
		box(e+Y*1.422,Vector3(width,2.84,.147),"a_plinth")
		barrier(e,width,.195,.0,false,3.116)
		a_louver(e+Z*.119*facing,2.584,.0 if south else PI,.221,8)
		for k in A_BANDS:
			slab(e+Vector3(k*.311,1.352,.091*facing),Vector3(.041,2.547,.047),"a_glint",.0,4)
	var rear=Vector3(.0,.0,-T_BEAM.y*facing)
	barrier(rear,4.514,.211,.0,false,3.144)
	box(rear+Y*1.431,Vector3(4.382,2.784,.079),"a_clear",.0,0)
	for y in [.106,.271,1.061,2.621]:
		box(rear+Y*y,Vector3(4.45,.099,.214),"a_column")
	for x in [-1.378,1.378]:
		box(rear+Vector3(x,1.412,.0),Vector3(.116,2.812,.134),"a_ring")
	var entry=Vector3(0.,0.,T_BEAM.y*facing)
	box(entry+Y*2.877,Vector3(4.691,.488,.417),"a_column")
	box(entry+Y*2.583,Vector3(2.611,.108,.424),"a_trim")
	box(entry+Y*2.516,Vector3(2.298,.031,.298),"a_amber",.0,4)
	box(entry+Y*.013,Vector3(2.557,.022,.529),"a_glint",.0,4)
	for s in A_BANDS:
		var p=entry+Vector3(s*1.251,.0,.0)
		box(p+Y*1.31,Vector3(.104,2.625,.437),"a_glint")
		box(p+Y*1.297+Z*.218*facing,Vector3(.051,2.591,.028),"a_soft",.0,4)
	var title="Gate room lift" if south else ("Concourse lift" if lev==T_H else "Command lift")
	a_sign(entry+Y*2.858+Z*.238*facing,.0 if south else PI,title,"Gate room   /   concourse" if lev>0. and lev<T_H else ("Command level   /   298.7 m" if south else "Archives   /   infirmary"),3.077)
	a_bounce(entry+Y*2.172+Z*.682*facing,"ffe4c6",1.863,4.14,.331)
	pop()
func t_car_side(s:float):
	var x=1.996*s
	var p=Vector3(x,.0,.0)
	box(p+Y*1.309,Vector3(.033,2.554,4.191),"a_clear",.0,0)
	for y in [.139,.438,2.451,2.617]:
		box(p+Y*y,Vector3(.117,.112,4.232),"a_gun")
		box(p+Vector3(-s*.061,y+.016,.0),Vector3(.016,.029,4.239),"a_glint",.0,4)
	for z in [-1.94,-.687,.684,1.94]:
		var q=Vector3(x,1.282,z)
		box(q,Vector3(.104,2.528,.091),"a_ring")
		box(q+Vector3(-s*.058,.0,.0),Vector3(.018,2.529,.021),"a_glint",.0,4)
	for y in [.792,1.013]:
		var q=Vector3(1.831*s,y,.0)
		rod(q+Z*1.934,q-Z*1.935,.024,"a_ring",4)
		for z in [-1.763,1.773,-.696,.68]:
			rod(q+Z*z,Vector3(1.969*s,y-.044,z),.018,"a_glint",4)
	push(Vector3(s*1.869,1.626,.0),-s*.5*PI)
	slab(-Z*.064,Vector3(.922,.766,.152),"a_column")
	slab(Z*.027,Vector3(.872,.711,.037),"a_glint",.0,4)
	box(Z*.056,Vector3(.821,.663,.024),"a_recess",.0,4)
	if s>0.:
		t_label=text3("7.4 m",Vector3(.0,.079,.079),.119,FACE,.0,TYPE,8.)
		text3("ABOVE SEA LEVEL",Vector3(.0,-.095,.079),.057,AMBER,.0,TYPE,8.)
	else:
		text3("COMMAND",Vector3(.0,.093,.079),.088,FACE,.0,TYPE,8.)
		text3("298.7 M",Vector3(.0,-.072,.079),.068,AMBER,.0,TYPE,8.)
	for j in range(23):
		box(Vector3((j-11)*.033,-.244,.079),Vector3(.017,.036,.021),"a_jade" if j%3 else "a_teal",.0,2)
	pop()
func t_car_doors(s:float):
	var created=[]
	for k in A_BANDS:
		var leaf=child("Car apron",Vector3(k*.584,.0,s*2.067))
		slab(Y*1.271,Vector3(1.172,2.451,.042),"a_clear",.0,0)
		for j in A_BANDS:
			var p=Vector3(.567*j,1.267,.0)
			box(p,Vector3(.045,2.521,.058),"a_gun")
			box(p-X*.017*j,Vector3(.013,2.441,.073),"a_glint",.0,4)
		for y in [.074,.338,1.059,2.417]:
			box(Y*y,Vector3(1.171,.083,.064),"a_column")
		for y in [.125,2.367]:
			box(Y*y,Vector3(1.172,.026,.044),"a_amber",.0,4)
		for y in [1.043,1.467]:
			stick(Y*y+X*.38*k,Vector3(-.371*k,1.252,.0),.019,.038,"a_glint",4)
		a_flush()
		end_child()
		created.append(leaf)
	return created
func t_car():
	var cab=child("Command through-car")
	slab(-Y*.142,Vector3(4.103,.297,4.273),"a_column")
	slab(-Y*.237,Vector3(3.914,.238,4.004),"a_ring")
	box(Y*.012,Vector3(3.937,.023,4.143),"a_keys")
	for r in [1.112,1.193,1.556,1.661]:
		torus(Y*.028,r,.011,"a_trim" if r>1.122 else "a_teal",.0,4,48)
	for j in 24:
		var a=TAU*j/24.
		var p=face(a)*1.381+Y*.026
		box(p,Vector3(.036,.017,.282),"a_glint",a,4)
		box(p+Y*.006,Vector3(.022,.014,.144),"a_jade" if j%2 else "a_amber",a,4)
	for s in A_BANDS:
		t_car_side(s)
		for k in A_BANDS:
			var p=Vector3(s*1.622,1.269,k*2.068)
			box(p,Vector3(.822,2.514,.079),"a_clear",.0,0)
			box(p+Y*.993,Vector3(.899,.094,.117),"a_column")
			box(p-Y*.284,Vector3(.891,.097,.119),"a_ring")
			box(p-Y*.931,Vector3(.894,.123,.114),"a_column")
			var q=Vector3(s*1.171,1.271,k*2.071)
			box(q,Vector3(.064,2.542,.124),"a_mullion")
			box(q-Z*k*.071,Vector3(.031,2.412,.021),"a_amber",.0,4)
	slab(Y*2.614,Vector3(4.097,.169,4.247),"a_portal")
	disk(Y*2.493,1.246,.104,"a_gun",16)
	disk(Y*2.429,1.068,.042,"a_frost",16,.0,0)
	for j in 8:
		var a=TAU*j/8.
		box(face(a)*.564+Y*2.397,Vector3(.049,.059,1.126),"a_column",a,4)
	disk(Y*2.346,.331,.049,"a_trim",16,.0,4)
	a_bounce(Y*2.21,"f8d5b1",1.817,4.383,.219)
	var label=text3("GATE ROOM",Vector3(.0,2.26,-2.029),.103,AMBER,.0,TYPE,7.)
	slab(Vector3(.0,2.262,-2.077),Vector3(1.709,.256,.073),"a_recess",.0,4)
	text3("CONCOURSE",Vector3(.0,2.26,2.029),.098,AMBER,PI,TYPE,7.)
	slab(Vector3(.0,2.262,2.077),Vector3(1.706,.253,.076),"a_recess",.0,4)
	a_flush()
	var north=t_car_doors(T_NORTH)
	var south=t_car_doors(T_SOUTH)
	a_flush()
	end_child()
	t_lift={"upper":true,"id":"gate_lift","alt":"gate_lift_up","at":T_CAR,"levels":range(4+spire.size()).map(stop_height),"arrival":1,"angle":.0,"cab":cab,"stopped":0,"time":.0,"ride":false,"duration":16.7,"doors":north,"rear_doors":south,"sign":label,"to_title":"Gate room","from_title":"Concourse","origin":T_CAR,"end":T_CAR,"tower":true}
	lift_cabs.append(t_lift)
	t_refresh_car()
func t_slide(parts:Array,displacement:float):
	for j in 2:
		var panel:Node3D=parts[j]
		panel.position.x=(.584+displacement*.877)*(2.*j-1.)
		panel.scale.x=maxf(.034,1.-displacement*.726)
		panel.visible=displacement<.996
func t_refresh_car():
	if t_lift.is_empty():return
	var lev=int(t_lift.stopped)
	var south=1. if lev==0 else .0
	var north=1.-south
	if t_lift.ride:
		var initial=1.-smoothstep(.0,.725,t_lift.time)
		var final=smoothstep(t_lift.duration-.725,t_lift.duration,t_lift.time)
		south=(initial if lev==0 else 0.)+(final if t_lift.arrival==0 else 0.)
		north=(initial if lev!=0 else 0.)+(final if t_lift.arrival!=0 else 0.)
	t_slide(t_lift.doors,north)
	t_slide(t_lift.rear_doors,south)
	var metres=t_lift.cab.position.y-SEA
	if absf(metres-t_last_car_height)>.079 or lev!=t_last_car_level:
		t_last_car_height=metres
		t_last_car_level=lev
		t_label.text="%.1f m"%metres
		t_lift.sign.text=stop_name(t_lift.arrival if t_lift.ride else (1 if lev!=1 else 0)).to_upper()
func lift_here(p:Vector3,margin=.0):
	if t_ready and not t_lift.is_empty():
		var v=p-T_CAR
		if absf(v.x)<=2.791+margin and absf(v.z)<=2.877+margin and absf(v.y-t_lift.cab.position.y)<1.1:
			if absf(v.x)<=1.539+margin and absf(v.z)<=1.537+margin:return t_lift
			return null
	return super.lift_here(p,margin)
func board_lift(lift:Dictionary,p:Vector3):
	if not lift.get("tower",false):
		super.board_lift(lift,p)
		return
	t_depart(0 if lift.stopped==1 else 1,p)

func t_depart(index:int,p:Vector3):
	t_lift.arrival=index
	t_lift.origin=p
	t_lift.end=Vector3(p.x,stop_height(index),p.z)
	t_lift.time=0.
	t_lift.duration=2.32+14.38*absf(p.y-t_lift.end.y)/T_H
	t_lift.ride=true
	t_last_car_level=-1
	t_refresh_car()

func move_lift(lift:Dictionary,delta:float)->Vector3:
	if not lift.get("tower",false):return super.move_lift(lift,delta)
	lift.time+=delta
	var travel:float=lift.duration
	var t=clampf((lift.time-.766)/(travel-1.532),.0,1.)
	# Rounded acceleration and braking at the two landings, steady motion between them.
	var ramp=.221
	var norm=1.-ramp
	var q=(t-ramp*.5)/norm
	if t<ramp:
		var u=t/ramp
		q=(u*u*u-.5*u*u*u*u)*ramp/norm
	if t>1.-ramp:
		var u=(1.-t)/ramp
		q=1.-(u*u*u-.5*u*u*u*u)*ramp/norm
	var p:Vector3=lift.origin.lerp(lift.end,q)
	lift.cab.position.y=p.y
	if lift.time>=travel:
		lift.stopped=lift.arrival
		lift.ride=false
	t_refresh_car()
	return p
# Keep the car in its moving frame. The shaft, armoured silhouette and
# lit slots remain visible at range. Only shallow secondary trim drops
# from the geometry budget beyond the expanded bounds of the whole band.
func t_flush_armour():
	for key in t_trim:
		var trim=t_trim[key]
		trim.index()
		var near_mesh=trim.commit()
		var far_mesh=null
		if a_faces.has(key):
			var large=a_faces[key]
			large.index()
			far_mesh=large.commit()
			var full=SurfaceTool.new()
			full.begin(Mesh.PRIMITIVE_TRIANGLES)
			full.append_from(far_mesh,0,Transform3D.IDENTITY)
			full.append_from(near_mesh,0,Transform3D.IDENTITY)
			full.index()
			near_mesh=full.commit()
			a_faces.erase(key)
		var node=unique(near_mesh,O,mats[key.get_slice(":",0)],.0,false)
		var box=node.global_transform*node.get_aabb()
		t_bands.append([node,box.grow(134.),box.grow(140.),near_mesh,far_mesh,true])
	t_trim.clear()
	a_flush()

func t_cull_detail():
	if not cam or t_lift.is_empty():return
	var eye=cam.global_position
	var p=eye-A_ROOT
	# The central two storeys of the hangar have two opaque structural
	# floors beneath them. The gate transfer opens over the gate hall,
	# never through its lower floor into the tower below.
	var behind=p.y>A_FLIGHT+.11 and p.y<A_FLIGHT+10.79 and absf(p.x)<11.9 and p.z>.18 and p.z<28.52
	for node in t_lower_shell:
		if node.visible==behind:node.visible=not behind
	var car=t_lift.cab
	var close=eye.distance_squared_to(car.global_position)<(135.*135. if car.visible else 130.*130.)
	if car.visible!=close:car.visible=close
	for record in t_bands:
		var node=record[0]
		var nearby=record[2 if record[5] else 1].has_point(eye)
		if nearby==record[5]:continue
		record[5]=nearby
		if record[4]:node.mesh=record[3] if nearby else record[4]
		else:node.visible=nearby
func atrium_tick(delta:float):
	super.atrium_tick(delta)
	t_cull_detail()
	if not t_lift.is_empty() and not t_lift.ride and (t_last_car_level!=t_lift.stopped or absf(t_last_car_height-(t_lift.cab.position.y-SEA))>.08):
		t_refresh_car()
func t_shaft():
	a_flush()
	spire=JSON.parse_string(FileAccess.get_file_as_string("res://data/spire_floors.json")).floors
	var opens=range(2,4+spire.size()).map(stop_height)
	opens.sort()
	start("Command • shaft",T_CAR)
	t_lower_shell.append(stage)
	var cap=T_H+2.951
	for s in A_BANDS:
		for k in A_BANDS:
			var p=Vector3(s*T_BEAM.x,.0,k*T_BEAM.y)
			box(p+Y*(cap*.5),Vector3(.196,cap,.192),"a_column")
			box(p+Vector3(.119*s,cap*.5,.0),Vector3(.055,cap,.183),"a_trim")
			box(p+Vector3(-.074*s,cap*.5,.093*k),Vector3(.029,cap,.017),"a_glint",.0,0)
		for k in [-1.,1.]:
			var p=Vector3(s*2.221,.0,k*1.543)
			box(p+Y*(cap*.5),Vector3(.107,cap,.181),"a_column")
	# The north face of the glass shaft opens at both intermediate landings.
	for s in A_BANDS:
		box(Vector3(s*2.347,T_H*.5,0),Vector3(.024,T_H-6.2,4.764),"a_clear",.0,0)
	box(Vector3(0,T_H*.5,2.382),Vector3(4.694,T_H-6.2,.024),"a_clear",.0,0)
	var start_y=3.1
	for top in opens+[T_H-3.1]:
		if top>start_y:box(Vector3(0.,(start_y+top)*.5,-2.382),Vector3(4.694,top-start_y,.024),"a_clear",.0,0)
		start_y=maxf(start_y,top+3.1)
	for j in range(1,39):
		var y=j*(T_H-3.631)/39.+2.837
		var doorway=opens.any(func(h):return y>h-.2 and y<h+3.2)
		for side in A_BANDS:
			box(Vector3(2.437*side,y,.0),Vector3(.311,.187,4.997),"a_column")
			if not (doorway and side<0.):box(Vector3(.0,y,2.437*side),Vector3(4.997,.181,.299),"a_column")
			box(Vector3(2.283*side,y-.096,.0),Vector3(.046,.037,4.874),"a_amber" if j%5==0 else "a_glint",.0,0)
			if not (doorway and side<0.):box(Vector3(.0,y-.096,2.282*side),Vector3(4.869,.037,.046),"a_glint",.0,0)
	t_car_hall(.0,true)
	t_car_hall(T_H,false)
	for stop in [2,3]:t_car_hall(COMMAND_HEIGHTS[stop],false)
	t_car()
	a_flush()


func shell_gate():
	super.shell_gate()
	if T_H<1.:return
	t_materials()
	t_register()
	t_transfer_envelope()
	t_transfer_gallery()
	t_shaft()
	t_side_terraces()
	t_tower_armour()


func t_materials():
	surface("t_clad","patina","938a78",5.631,3.083,.427,.412,.498,.237,.794)
	surface("t_seam","patina","525755",4.142,2.891,.481,.391,.53,.177,.843)
	surface("t_lode","patina","c0ac90",3.391,2.783,.342,.319,.534,.147,.803)
	surface("t_vein","patina","524237",2.071,2.831,.586,.308,.642,.239,.788)
	surface("t_mint","patina","5c8f89",3.18,3.091,.573,.347,.512,.276,.731)
	surface("t_ivory","ashlar","aba497",8.123,2.579,.297,.421,.143,.083,.851)
	surface("t_vault","aggregate","2b3739",6.641,6.207,.347,.268,.525,.09,.881)
	glow("t_pin","c5e6ee",1.783)
	glow("t_slat","a9c3c6",.458)
	glow("t_forge","ffd9a8",1.173)
func t_facade(poly:PackedVector2Array,depth0:float,depth1:float,material:String,edge:String,cast=true):
	# A folded armour plate, with a finished back and individual side normals.
	var ids=Geometry2D.triangulate_polygon(poly)
	assert(ids.size()>=3)
	var sign0=-1. if Geometry2D.is_polygon_clockwise(poly) else 1.
	for j in range(0,ids.size(),3):
		var front=[]
		var rear=[]
		for k in 3:
			var uv=poly[ids[j+k]]
			front.append(Vector3(uv.x,uv.y,depth1))
			rear.append(Vector3(uv.x,uv.y,depth0))
		a_face(front,Z,material,cast)
		a_face(rear,-Z,edge,cast)
	for j in poly.size():
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		var normal=Vector3(b.y-a.y,a.x-b.x,.0)*sign0
		if normal.length_squared()<.000001:continue
		a_face([Vector3(a.x,a.y,depth0),Vector3(b.x,b.y,depth0),Vector3(b.x,b.y,depth1),Vector3(a.x,a.y,depth1)],normal,edge,cast)
func t_line(a:Vector3,b:Vector3,w:float,d:float,mat:String,cast=true):
	# Swept rectangular moulding with real end caps and production-scale bevel breaks.
	var v=b-a
	if v.length_squared()<.00001:return
	var axis=v.normalized()
	var front=Z if absf(axis.z)<.948 else Y
	var side=axis.cross(front).normalized()
	var z=side.cross(axis).normalized()
	var p=side*w*.5
	var q=z*d*.5
	var main=a_faces
	if not cast and maxf(w,d)<.261 and mat not in ["t_forge","t_pin","t_slat"]:a_faces=t_trim
	a_face([a-p-q,a+p-q,a+p+q,a-p+q],-axis,mat,cast)
	a_face([b-p-q,b+p-q,b+p+q,b-p+q],axis,mat,cast)
	for k in A_BANDS:
		a_face([a+p*k-q,b+p*k-q,b+p*k+q,a+p*k+q],side*k,mat,cast)
		a_face([a+q*k-p,b+q*k-p,b+q*k+p,a+q*k+p],z*k,mat,cast)
	a_faces=main
func t_cap_profile(poly:PackedVector2Array,z:float,w:float,d:float,mat:String,from_index=0,last=-1):
	if last<0:last=poly.size()-1
	for j in range(from_index,last+1):
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		t_line(Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),w,d,mat,false)
func t_trace_slots(p:Vector3,n:int,pitch:float,w:float,h:float,lighted=false,slope=.0):
	push(p,.0)
	for j in n:
		var y=(j-(n-1)*.5)*pitch
		var x=w*.5
		var a=Vector3(-x,y-slope*.5,.0)
		var b=Vector3(x,y+slope*.5,.0)
		t_line(a,b,h,.136,"t_vault",false)
		t_line(a+Y*h*.526,b+Y*h*.526,h*.146,.191,"t_lode",false)
		if lighted:
			for k in 3:
				var p0=a.lerp(b,.066+.299*k)
				var p1=p0.lerp(b,.193+(.168*k))
				t_line(p0+Z*.077,p1+Z*.077,h*.243,.047,"t_forge" if j%3==0 else "t_pin",false)
	pop()
func t_half_section(width:float,rear:float,front:float,s:float,neck:float)->PackedVector2Array:
	# The viewing slot between the twin ribs stays open along the car's entire ascent.
	var cut=width*.695
	var points=a_poly([neck,-rear,cut,-rear,width,-rear*.579,width,front*.546,cut,front,neck,front])
	if s<0.:
		for j in points.size():points[j].x=-points[j].x
		points.reverse()
	return points
func t_sweep(p:PackedVector2Array,q:PackedVector2Array,h0:float,h1:float,skin:Array):
	for j in p.size():
		var a=a_flat(p[j],h0)
		var b=a_flat(p[(j+1)%p.size()],h0)
		var c=a_flat(q[(j+1)%p.size()],h1)
		var d=a_flat(q[j],h1)
		var n=(d-a).cross(b-a)
		if n.length_squared()<.0001:continue
		if j==5 and a.x>0. and h1>=260.44 and h0<273.11:
			# Recess the inner east web behind the stair landing openings.
			var low=Vector3(a.x,h0,1.92)
			var high=Vector3(d.x,h1,1.92)
			var lip=Vector3(a.x,h0,5.16)
			var crown=Vector3(d.x,h1,5.16)
			a_face([a,lip,crown,d],n,skin[j])
			a_face([low,b,c,high],n,skin[j])
			for ends in [[h0,COMMAND_HEIGHTS[3]],[COMMAND_HEIGHTS[3]+3.1,COMMAND_HEIGHTS[2]],[COMMAND_HEIGHTS[2]+3.1,h1]]:
				var bot=maxf(h0,ends[0])
				var top=minf(h1,ends[1])
				if top<=bot:continue
				var t0=(bot-h0)/(h1-h0)
				var t1=(top-h0)/(h1-h0)
				a_face([lip.lerp(crown,t0),low.lerp(high,t0),low.lerp(high,t1),lip.lerp(crown,t1)],n,skin[j])
			continue
		a_face([a,b,c,d],n,skin[j%skin.size()])
func t_shaft_spans():
	var levels=[
		[T_ROOF-.013,18.371,17.912,10.344,3.487],
		[15.441,17.934,17.893,10.309,3.493],
		[34.457,16.081,16.115,10.101,3.306],
		[84.906,15.358,15.681,10.073,3.204],
		[101.33,13.941,14.113,9.431,3.15],
		[125.31,13.833,14.124,9.436,3.117],
		[134.42,11.278,12.188,8.924,3.001],
		[203.81,11.093,12.012,8.753,2.975],
		[207.61,10.636,11.375,8.116,2.824],
		[246.13,10.519,11.181,8.164,2.833],
		[260.44,12.372,13.164,9.037,3.097],
		[273.11,15.723,15.976,10.216,3.263],
		[284.54,18.631,17.811,10.336,3.461],
		[T_H-.903,18.832,17.831,10.338,3.469]]
	for s in A_BANDS:
		var previous=PackedVector2Array()
		var prior_y=.0
		for entry in levels:
			var h=entry[0]
			var current=t_half_section(entry[1],entry[2],entry[3],s,entry[4])
			if not previous.is_empty():
				t_sweep(previous,current,prior_y,h,["t_clad","t_seam","t_ivory","t_seam","t_clad","t_vault"])
				for k in previous.size():
					var a=a_flat(previous[k],prior_y)
					var b=a_flat(current[k],h)
					var p0=previous[(k+1)%previous.size()]
					var p1=current[(k+1)%current.size()]
					var n=((b-a).cross(a_flat(p0,prior_y)-a)).normalized()
					t_line(a,b,.397,.484,"t_vein")
					var ra=a.lerp(a_flat(p0,prior_y),.058)+n*.117
					var rb=b.lerp(a_flat(p1,h),.058)+n*.117
					t_line(ra,rb,.164,.179,"t_lode",false)
					if k!=5:
						t_line(ra+n*.1,rb+n*.1,.078,.068,"t_seam",false)
					if k in [0,2,4]:
						for v in [.189,.814]:
							var q0=a.lerp(a_flat(p0,prior_y),v)+n*.176
							var q1=b.lerp(a_flat(p1,h),v)+n*.176
							t_line(q0,q1,.222,.391,"t_seam",false)
							t_line(q0+n*.194,q1+n*.194,.094,.111,"t_mint",false)
					if k==5 and s>0. and h>=260.44 and prior_y<273.11:continue
					var panels=maxi(1,roundi((h-prior_y)/9.621))
					for j in panels:
						var t=(j+.071)/panels
						var c=a.lerp(b,t)+n*.044
						var d=a_flat(p0.lerp(p1,t),c.y)+n*.044
						t_line(c,d,.127,.118,"t_vein",false)
						t_line(c+Y*.169,d+Y*.169,.074,.078,"t_lode",false)
			previous=current
			prior_y=h
		if s>0.:
			var cut=t_stair_void()
			for j in cut.size():cut[j].y-=14.
			for part in Geometry2D.clip_polygons(previous,cut):
				a_plate(part,T_H-.889,T_H-.943,"t_clad","t_clad")
		else:a_plate(previous,T_H-.889,T_H-.943,"t_clad","t_clad")
	# Broad open gaps interrupt the bracing so the city is visible on the way up.
	for y in [17.661,48.195,91.193,128.849,175.055,209.873,242.98,278.723]:
		for s in A_BANDS:
			var d=7.381 if s>0. else -8.135
			for k in A_BANDS:
				t_line(Vector3(3.1*k,y,d),Vector3(4.961*k,y,d),1.034,2.216,"t_seam")
				t_line(Vector3(3.1*k,y+.611,d),Vector3(4.832*k,y+.611,d),.234,2.349,"t_lode")
				t_line(Vector3(3.1*k,y+2.828,d),Vector3(4.927*k,y+4.387,d),.711,1.842,"t_clad")
			t_line(Vector3(3.75*s,y,6.954),Vector3(3.6*s,y,10.791),1.084,.737,"t_seam")
	for y in [62.662,104.728,147.669,193.458,222.304,253.224]:
		for s in A_BANDS:
			var x=s*3.75
			var bend=Vector3(x,y,9.89)
			t_line(Vector3(6.474*s,y-4.761,3.891),bend,1.241,1.117,"t_seam")
			t_line(bend,Vector3(3.6*s,y,10.783),.747,.688,"t_lode")
func t_recessed_seal(at:Vector3,r:float,a:float=0.):
	push(at,a)
	var b=Basis(X,PI*.5)
	for ring in [[1.,.137,.0,"t_seam"],[.903,.141,.089,"t_lode"],[.804,.157,.17,"t_vein"],[.662,.099,.221,"t_vault"],[.316,.157,.266,"t_clad"],[.191,.079,.361,"t_mint"]]:
		disk(Z*r*ring[2],r*ring[0],r*ring[1],ring[3],12,b,4)
	for j in 12:
		var a0=TAU*j/12.
		var v=Vector3(sin(a0),cos(a0),.0)
		t_line((v*.359+Z*.282)*r,(v*.694+Z*.282)*r,.083*r,.071*r,"t_seam",false)
	pop()


func t_low_armour():
	# The broad roots taper in three overlapping stages, like the pair of pale blades
	# and dark slot visible below the crown.
	for k in 2:
		push(O,k*PI)
		var front=k==0
		var slot_depth=9.424 if front else 13.183
		for s in A_BANDS:
			var low=a_poly([s*4.369,11.538,s*15.828,11.538,s*14.611,29.886,s*13.713,89.682,s*9.673,97.46,s*7.353,103.883,s*4.411,103.883])
			var d=13.127 if front else 17.177
			t_facade(low,7.824,d,"t_clad","t_seam")
			t_cap_profile(low,d+.064,.237,.168,"t_lode")
			var slit=a_poly([s*5.012,14.711,s*8.111,18.19,s*8.111,94.479,s*7.239,101.148,s*5.012,101.148])
			t_facade(slit,d+.021,d+.199,"t_vault","t_vein",false)
			for i in 3:
				var x=s*(5.571+.917*i)
				t_line(Vector3(x,17.9,d+.224),Vector3(x,98.231,d+.224),.147,.132,"t_mint" if i==1 else "t_lode",false)
			var plate=a_poly([s*8.97,15.491,s*13.429,16.52,s*12.816,79.732,s*9.137,85.174])
			t_facade(plate,d+.064,d+.279,"t_ivory","t_seam",false)
			for h in [24.071,29.921,50.133,69.11,76.871]:
				t_trace_slots(Vector3(10.983*s,h,d+.318),3,.389,3.817,.229,false,.731*s)
			for h in [31.257,53.773,81.777]:
				t_trace_slots(Vector3(6.51*s,h,d+.309),5,.483,2.812,.231,true)
			var lower=Vector3(s*15.511,11.522,d-2.883)
			var upper=Vector3(s*10.071,62.944,d+.266)
			t_line(lower,upper,1.991,3.678,"t_seam")
			t_line(lower+Z*1.622,upper+Z*1.622,.798,.557,"t_lode",false)
			# Overlapping transition between the wider foot and the narrowed glazed shaft.
			var rise=a_poly([4.456*s,87.422,10.629*s,81.331,10.629*s,124.289,8.191*s,132.438,4.456*s,134.191])
			t_facade(rise,8.011,slot_depth+1.964,"t_clad","t_seam")
			t_trace_slots(Vector3(7.331*s,114.661,slot_depth+2.038),4,.836,4.613,.452)
			t_recessed_seal(Vector3(6.56*s,123.778,slot_depth+2.139),1.918)
			var h=112.376
			t_line(Vector3(s*12.44,h-11.253,7.278),Vector3(s*11.154,h+15.33,7.719),.613,1.247,"t_mint")
		pop()
	for s in A_BANDS:
		push(O,s*PI*.5)
		var flare=a_poly([-10.791,11.372,-10.164,75.812,-7.726,83.247,-7.726,119.313,-4.618,123.607,4.931,117.193,6.264,95.684,9.122,85.463,11.014,11.219])
		t_facade(flare,10.762,16.919,"t_seam","t_clad")
		t_cap_profile(flare,16.964,.284,.263,"t_lode")
		var lid=a_poly([-5.616,83.736,-5.616,115.644,-3.474,118.331,3.889,113.469,3.889,79.177])
		t_facade(lid,16.963,17.188,"t_ivory","t_lode")
		for i in 3:
			var offset=-3.67+2.849*i
			t_line(Vector3(offset,85.212,17.211),Vector3(offset,112.917,17.211),.217,.123,"t_vein",false)
		var rib=a_poly([-7.611,13.64,-6.477,71.371,-4.993,76.421,6.371,63.42,8.907,17.614])
		t_facade(rib,16.695,18.168,"t_clad","t_seam")
		for h in [23.545,37.49,48.713,63.71]:
			t_trace_slots(Vector3(.0,h,18.216),5,.711,9.574,.273,true,-7.912)
		for k in A_BANDS:
			t_line(Vector3(k*10.53,11.281,14.773),Vector3(k*6.681,87.882,16.182),1.273,2.873,"t_lode")
			t_line(Vector3(k*10.611,11.281,16.223),Vector3(k*6.77,87.882,17.629),.437,.351,"t_vein",false)
		pop()
func t_neck():
	for s in A_BANDS:
		push(O,s*.5*PI)
		var mask=a_poly([-7.296,101.689,-5.917,169.114,-5.917,194.13,-3.844,198.391,5.468,192.478,6.383,142.53,8.038,117.956])
		t_facade(mask,8.629,12.657,"t_ivory","t_seam")
		var pillar=a_poly([-5.003,111.687,-4.794,188.207,-2.947,191.913,4.337,187.222,4.337,123.091])
		t_facade(pillar,12.637,12.991,"t_clad","t_lode")
		t_cap_profile(pillar,13.077,.171,.104,"t_vein")
		for offset in [-3.289,3.141]:
			t_line(Vector3(offset,122.19,13.133),Vector3(offset,186.698,13.133),.248,.231,"t_lode",false)
		for h in [127.48,133.745,160.22,169.493,173.106,182.678]:
			t_trace_slots(Vector3(-.047,h,13.123),3,.559,5.293,.242,h>165.,-2.811)
		t_recessed_seal(Vector3(.0,146.163,13.137),2.872)
		var up=a_poly([-6.314,191.352,-4.137,247.995,4.441,251.944,6.613,207.119,4.344,195.803])
		t_facade(up,8.011,11.987,"t_clad","t_seam")
		for h in [212.86,221.171,232.781,237.683]:
			t_trace_slots(Vector3(.0,h,12.095),3,.529,7.114,.26,false,1.216)
		pop()
	for j in range(2):
		var front=j==0
		push(O,PI*j)
		var base=8.346 if front else 11.451
		for s in A_BANDS:
			var stays=a_poly([s*3.172,124.974,s*8.156,132.018,s*7.948,194.426,s*6.739,198.173,s*3.037,198.173])
			t_facade(stays,base-1.791,base+1.385,"t_seam","t_clad")
			var rib=a_poly([s*4.234,131.884,s*7.262,136.024,s*7.171,193.116,s*4.041,196.377])
			t_facade(rib,base+1.389,base+1.782,"t_ivory","t_lode")
			t_line(Vector3(3.418*s,127.343,base+1.733),Vector3(3.326*s,195.351,base+1.733),.324,.861,"t_lode")
			t_line(Vector3(3.422*s,127.338,base+2.174),Vector3(3.491*s,195.344,base+2.174),.171,.094,"t_mint",false)
			for h in [141.137,157.293,181.971]:
				t_trace_slots(Vector3(s*5.717,h,base+1.893),2,.411,2.572,.19,false,1.174*s)
			var cap=a_poly([s*3.268,197.311,s*7.74,193.416,s*7.859,249.411,s*3.211,250.494])
			t_facade(cap,base-1.137,base+.389,"t_clad","t_seam")
			for h in [211.251,218.316,232.473,241.621]:
				t_trace_slots(Vector3(s*5.516,h,base+.435),3,.614,3.632,.327,h<220.)
		pop()
	# The double cantilever on the north tower and the service braces at the narrow neck.
	for y in [198.318,205.271]:
		var profile=a_poly([-9.641,-13.881,-6.791,-16.951,6.791,-16.951,9.641,-13.881,12.596,-6.286,12.596,3.024,6.786,9.751,-6.786,9.751,-12.596,3.024,-12.596,-6.286])
		for part in Geometry2D.clip_polygons(profile,a_poly([-2.9,-13.4,2.9,-13.4,2.9,30.,-2.9,30.])):
			a_plate(part,y+.841,y-.698,"t_clad","t_seam")
		for k in profile.size():
			var a=profile[k]
			var b=profile[(k+1)%profile.size()]
			var runs=[[a,b]]
			if a.y>0. and a.y==b.y:runs=[[a,Vector2(2.9*signf(a.x),a.y)],[Vector2(2.9*signf(b.x),b.y),b]]
			for run in runs:
				a_beam(run[0],run[1],y+.414,.249,.374,"t_lode")
				a_beam(run[0],run[1],y+.013,.176,.126,"t_vault",4)
func t_adapter():
	# Interlock the roof-level slabs with the sloping lower armour and leave the moving car clear.
	for pos in [[T_H-4.328,T_H-2.531,"t_seam"],[T_H-2.485,T_H-.943,"t_clad"]]:
		for part in a_cut_pieces(a_outline,[t_cutout(.437),t_stair_void(),a_poly([-2.9,.6,2.9,.6,2.9,25.,-2.9,25.])]):
			a_plate(part,pos[1],pos[0],pos[2],"t_seam")
		for j in a_outline.size():
			a_beam(a_outline[j],a_outline[(j+1)%a_outline.size()],pos[0]+.337,.511,.237,"t_lode")
	push(Z*14.)
	for s in A_BANDS:
		var side=s*.5*PI
		push(O,side)
		var flare=a_poly([-7.189,235.628,5.287,240.347,9.001,253.83,14.73,264.172,14.73,287.451,-13.117,287.451,-13.117,252.894])
		t_facade(flare,8.271,13.23,"t_clad","t_vein")
		var hook=a_poly([-10.219,248.447,5.119,256.817,13.024,269.216,13.024,288.11,-11.792,288.11])
		t_facade(hook,12.809,16.337,"t_seam","t_clad")
		var v=a_poly([-10.148,254.128,2.893,260.419,10.746,272.922,10.746,288.891,-10.148,288.891])
		t_facade(v,15.916,18.246,"t_clad","t_seam")
		t_cap_profile(v,18.392,.413,.357,"t_lode")
		for y in [266.077,271.637,276.827,282.016]:
			t_trace_slots(Vector3(-3.771,y,18.514),3,.639,9.782,.237,y>280.,2.74)
		pop()
		for j in 2:
			push(O,PI*j)
			var front=j==0
			var d=10.211 if front else 14.087
			var rib=a_poly([3.142*s,233.618,8.27*s,235.873,10.791*s,248.147,12.171*s,265.134,12.171*s,287.802,3.141*s,287.802])
			t_facade(rib,6.419,d,"t_clad","t_vein")
			var bridge=a_poly([3.321*s,246.21,6.193*s,249.514,10.449*s,266.773,10.449*s,287.488,3.321*s,287.488])
			t_facade(bridge,d-.074,d+1.767,"t_seam","t_clad")
			for y in [261.897,270.654,276.493]:
				t_trace_slots(Vector3(5.773*s,y,d+1.882),3,.489,3.918,.221,true,1.827*s)
			var lower=Vector3(4.912*s,240.248,d-.783)
			var higher=Vector3(8.246*s,287.217,16.793)
			t_line(lower,higher,1.867,3.367,"t_clad")
			t_line(lower+Z*1.819,higher+Z*1.819,.474,.649,"t_lode")
			t_line(lower+Z*2.113,higher+Z*2.113,.146,.169,"t_vein",false)
			pop()
	pop()


## The east vane beside the gate hall is notched where the side gallery runs.
func t_side_gallery(poly:PackedVector2Array,s:float,k:float)->Array:
	if not (s>0. and k<0.):return [poly]
	return Geometry2D.clip_polygons(poly,a_poly([-20.,-5.9,0.,-5.9,0.,6.9,-20.,6.9]))

func t_wings():
	a_flush()
	start("Command crown",A_ROOT)
	for s in A_BANDS:
		# These vanes lie to either side of the inhabited transition decks.
		push(Vector3(.0,.0,14.),s*PI*.5)
		for k in A_BANDS:
			var x=k*10.873
			var high=30.981+(3.417 if k==s else .0)
			var name0="t_clad" if k>0. else "t_ivory"
			var primary=a_poly([x-3.023,-16.64,x+1.342,-19.977,x+2.891,-15.117,x+2.891,high-3.477,x+1.218,high,x-2.183,high+.373,x-3.023,high-1.994])
			if k==s:
				# The inner face of this vane stops outside the antechamber's end wall.
				var corner=a_poly([k*11.4,-.3,k*16.,-.3,k*16.,3.75,k*11.4,3.75])
				for part in Geometry2D.clip_polygons(primary,corner):t_facade(part,17.536,21.166,name0,"t_seam")
				for part in Geometry2D.intersect_polygons(primary,corner):t_facade(part,18.75,21.166,name0,"t_seam")
			else:
				for part in t_side_gallery(primary,s,k):t_facade(part,17.536,21.166,name0,"t_seam")
			var upper=a_poly([x-2.856,2.869,x-1.673,.483,x+2.636,2.653,x+2.616,high-4.877,x-2.856,high-5.614])
			for part in t_side_gallery(upper,s,k):
				t_facade(part,20.471,22.054,"t_clad","t_vein")
				t_cap_profile(part,22.217,.237,.319,"t_lode")
			for j in ([12.433,19.397] if s>0. and k<0. else [5.,8.641,12.433,19.397]):
				t_trace_slots(Vector3(x,j,22.174),3,.527,4.613,.254,j<13.,.704*k)
			t_recessed_seal(Vector3(x,-8.127,21.217),1.897)
			for i in A_BANDS:
				var p=Vector3(x+2.73*i,-14.317,21.271)
				var q=Vector3(x+2.665*i,high-3.665,21.271)
				for run in ([[p.y,-5.9],[6.9,q.y]] if s>0. and k<0. else [[p.y,q.y]]):
					var u=p.lerp(q,(run[0]-p.y)/(q.y-p.y))
					var v=p.lerp(q,(run[1]-p.y)/(q.y-p.y))
					t_line(u,v,.299,.37,"t_lode")
					t_line(u+Z*.217,v+Z*.217,.093,.112,"t_mint",false)
			var tip=Vector3(x+.83*k,high+.993,19.734)
			t_line(tip-Y*3.781,tip,.472,.579,"t_seam")
			t_line(tip,tip+Y*(7.27 if k*s>.0 else 2.133),.103,.111,"t_lode",false)
		# Deep chamfered apron below the occupied side gallery.
		var skirt=a_poly([-9.271,-19.659,-6.397,-23.667,-1.873,-25.126,5.229,-22.883,9.041,-17.411,9.041,-3.177,-9.271,-3.177])
		# east corner clear of the passage to the first spire floor
		for part in (Geometry2D.clip_polygons(skirt,a_poly([-10.5,-5.9,-7.8,-5.9,-7.8,-2.4,-10.5,-2.4])) if s>0. else [skirt]):
			t_facade(part,16.024,20.326,"t_seam","t_clad")
		var plate=a_poly([-6.18,-19.679,1.328,-22.072,6.693,-17.931,6.693,-4.346,-6.18,-4.346])
		t_facade(plate,20.179,21.928,"t_clad","t_lode")
		t_cap_profile(plate,21.991,.283,.137,"t_lode")
		t_recessed_seal(Vector3(.0,-14.021,22.017),3.374)
		for h in [-7.372,-8.872]:t_trace_slots(Vector3(.0,h,22.021),2,.483,10.993,.179,true)
		# The upper truss crosses above the accessible terrace, well above walking height.
		var hood=a_poly([-9.762,8.683,-4.316,6.194,3.147,7.296,9.448,10.793,9.448,29.347,-3.371,30.614,-9.762,26.716])
		t_facade(hood,19.496,21.387,"t_clad","t_seam")
		var recessed=a_poly([-7.113,13.132,-1.772,10.233,6.358,13.176,6.358,24.966,-1.826,27.631,-7.113,24.531])
		t_facade(recessed,21.338,21.866,"t_vault","t_vein")
		t_cap_profile(recessed,21.981,.429,.618,"t_lode")
		for h in [15.411,17.17,20.177,21.961]:
			t_trace_slots(Vector3(-.314,h,22.076),3,.419,11.022,.236,true,1.911)
		pop()
	# Rear structural ribs frame the stained balcony without entering the catwalk.
	for s in A_BANDS:
		var x=7.644*s
		var rise=a_poly([x-1.619,-11.131,x+1.867,-8.227,x+1.867,20.977,x+.711,32.129,x-1.619,30.462])
		t_facade(rise,32.891,35.529,"t_clad","t_vein")
		t_cap_profile(rise,35.649,.284,.227,"t_lode")
		for h in [4.981,15.45,23.731]:
			t_trace_slots(Vector3(x,h,35.611),4,.719,2.533,.316,h<10.)
		t_line(Vector3(8.121*s,-19.913,30.189),Vector3(8.191*s,-7.831,34.871),1.633,1.263,"t_seam")
		# Suspended ribs on the apse side leave the gate glass and both angular windows visible.
		push(Vector3(.0,.0,-3.576),PI)
		var plate=a_poly([s*5.281,-14.728,s*8.11,-18.513,s*13.597,-11.223,s*13.597,22.44,s*10.747,30.891,s*6.583,25.474])
		# The skin stops short of the antechamber behind it: its depth and its three windows.
		var opening=a_poly([s*4.,-.3,s*14.,-.3,s*14.,3.75,s*4.,3.75])
		for part in Geometry2D.clip_polygons(plate,opening):t_facade(part,-1.486,1.836,"t_clad","t_seam")
		# A narrow strip behind the outer wall face keeps the tower's outline.
		var x0=13.25*s
		var x1=13.597*s
		a_face([Vector3(x0,-.3,1.836),Vector3(x1,-.3,1.836),Vector3(x1,3.75,1.836),Vector3(x0,3.75,1.836)],Z,"t_clad",true)
		a_face([Vector3(x0,-.3,-.076),Vector3(x1,-.3,-.076),Vector3(x1,3.75,-.076),Vector3(x0,3.75,-.076)],-Z,"t_seam",true)
		a_face([Vector3(x0,-.3,-.076),Vector3(x0,-.3,1.836),Vector3(x0,3.75,1.836),Vector3(x0,3.75,-.076)],-X*s,"t_seam",true)
		a_face([Vector3(x1,-.3,-.076),Vector3(x1,-.3,1.836),Vector3(x1,3.75,1.836),Vector3(x1,3.75,-.076)],X*s,"t_seam",true)
		for j in plate.size():
			if j!=plate.size()-1:t_cap_profile(plate,1.993,.284,.374,"t_lode",j,j)
		# The last edge leans across the opening, so its moulding stops below and above it.
		var top=Vector3(plate[-1].x,plate[-1].y,1.993)
		var foot=Vector3(plate[0].x,plate[0].y,1.993)
		t_line(top,top.lerp(foot,inverse_lerp(top.y,foot.y,3.75)),.284,.374,"t_lode",false)
		t_line(top.lerp(foot,inverse_lerp(top.y,foot.y,-.3)),foot,.284,.374,"t_lode",false)
		var mark=a_poly([s*6.547,.223,s*11.997,-3.83,s*11.997,21.227,s*6.547,24.661])
		for part in Geometry2D.clip_polygons(mark,opening):t_facade(part,1.739,2.573,"t_seam","t_vein")
		for h in [5.75,11.571,17.427]:t_trace_slots(Vector3(9.238*s,h,2.646),4,.58,4.792,.26,h>9.,-1.979*s)
		pop()
	t_flush_armour()
func t_mast():
	a_flush()
	start("Command antenna",A_ROOT)
	# This is the narrow sloping crown, above the equipment platform and clear of the iris swept volume.
	push(Vector3(.0,29.,23.626))
	barrier(O,13.932,4.569,.0,false,7.77)
	var base=a_poly([-6.897,-2.373,6.897,-2.373,6.897,2.216,-6.897,2.216])
	a_plate(base,.653,-.193,"t_seam","t_vein")
	var spine=a_poly([-6.581,.528,6.609,.528,6.609,8.717,4.299,12.289,4.299,25.11,-5.258,21.181,-6.581,16.831])
	t_facade(spine,-1.818,1.834,"t_clad","t_seam")
	var cap=a_poly([-5.302,13.772,3.907,18.79,3.907,30.293,-5.302,24.729])
	t_facade(cap,-1.352,1.414,"t_ivory","t_clad")
	t_cap_profile(cap,1.503,.229,.317,"t_lode")
	var trim=a_poly([-5.326,2.918,4.437,3.773,4.437,10.21,2.949,14.513,-5.326,13.929])
	t_facade(trim,1.757,2.034,"t_vein","t_seam")
	t_cap_profile(trim,2.101,.209,.157,"t_lode")
	for i in [0,1]:
		push(O,PI*i)
		for h in [5.772,9.482,12.443]:
			t_trace_slots(Vector3(-.622,h,2.086),3,.473,7.342,.209,h==5.772)
		for h in [17.246,20.311]:
			t_trace_slots(Vector3(-.663,h,1.908),3,.517,8.299,.296,false,3.811 if i==0 else -3.812)
		pop()
	for row in [[-6.082,16.417,27.214],[-4.267,23.941,34.217],[3.386,29.128,41.246],[5.878,8.017,23.817]]:
		var x=row[0]
		var top=row[1]
		var peak=row[2]
		t_line(Vector3(x,.561,1.791),Vector3(x,top,1.796),.436,.494,"t_lode")
		t_line(Vector3(x,top-.137,1.796),Vector3(x,peak,1.796),.103,.112,"t_seam")
		disk(Vector3(x,peak+.017,1.796),.087,.197,"t_forge",8,.0,0)
		for y in [.0,.334,.731]:
			box(Vector3(x,top-y,1.795),Vector3(.666,.139,.644),"t_vein")
	# Low rib slots and inspection grips on both walkable sides.
	for side in A_BANDS:
		for j in [-5.793,-2.296,2.104,5.147]:
			var q=Vector3(j,1.881,side*1.883)
			box(q,Vector3(.62,2.296,.217),"t_seam")
			for k in range(9):
				box(q+Vector3(.0,(k-4)*.221,.124*side),Vector3(.434,.083,.124),"t_lode",.0,4)
	pop()
	t_flush_armour()
func t_tower_armour():
	a_flush()
	start("Tower base and shaft",T_GROUND)
	t_lower_shell.append(stage)
	push(Z*14.)
	t_shaft_spans()
	t_low_armour()
	pop()
	t_flush_armour()
	start("Tower neck",T_GROUND)
	t_lower_shell.append(stage)
	push(Z*14.)
	t_neck()
	pop()
	t_adapter()
	t_flush_armour()
	t_wings()
	t_mast()
	t_cull_detail()

