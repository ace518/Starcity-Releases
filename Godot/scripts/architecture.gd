extends "res://scripts/waterfront.gd"
## One frame of reference for each city lot, its footprint, entries and lift.
const RESEARCH_TITLES={0:["Canopy laboratory","Bioscience lift","canopy"],2:["Stellar observatory","Astronomy lift","stars"],4:["Flight control","Flight lift","traffic"]}
const PIER_FLOOR=["tile","plate","granite","gunmetal","granite","mist_stone"]
const PIER_FACE=["oxide","steel","alloy","gunmetal","steel","verdigris"]
var all_lots=[]
var lot_by_key={}
var marker_scan=[]
func read_districts():
	var lots=JSON.parse_string(FileAccess.get_file_as_string("res://data/districts.json"))
	for item in lots:
		var i=int(item.i)
		var angle=sector_angle(i)
		var b=angle+(-PI*.5 if item.x>0. else PI*.5)
		item["at"]=polar_to_world(i,item.x,item.z)
		item["b"]=b
		item["i"]=i
		item["style"]=int(item.style)
		item["tint"]=PIER_COLOUR[i]
		item["cut"]=minf(item.d*.163,3.151)
		item["entry"]=item.at+face(b)*item.d*.5
		if item.style==3:
			item["shaft"]=item.at-face(b)*item.d*.198
			var info=RESEARCH_TITLES[i]
			item["lift_name"]=info[1]
			var up={"i":i,"id":info[2],"title":info[0],"tint":item.tint,"style":5,"cut":2.741,"w":19.84,"d":12.464,"h":7.72,"b":b+PI}
			up["at"]=item.shaft+Y*CROWN+face(b)*(3.+up.d*.5)
			up["entry"]=up.at+face(up.b)*up.d*.5
			item["upper"]=up
			lot_by_key[up.id]=up
		all_lots.append(item)
		lot_by_key[item.id]=item
func register_hall(lot:Dictionary):
	var is_top=lot.style==5
	location(lot.id,lot.title,lot.at,maxf(lot.w,lot.d)*.56,PIER_NAMES[lot.i]+" pier  •  "+PIER_TITLE[lot.i]+" district",8)
	var room=map_nodes[lot.id]
	room["axis"]=lot.b
	room["half_extent"]=Vector2(lot.w,lot.d)*.5
	room["bevel"]=lot.cut
	room["pier"]=lot.i
	room["entry"]=lot.entry
	if lot.has("shaft"):room["lift_center"]=xx(lot.shaft)
	if not is_top:outside_link(lot.id,"pier_"+PIER_IDS[lot.i])

func prism(p:Vector3,w:float,h:float,d:float,bevel:float,mat:String,sh=1):
	var cut_x=bevel/w
	var cut_z=bevel/d
	var key="block%04d_%04d"%[int(cut_x*5000.),int(cut_z*5000.)]
	if not meshes.has(key):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corners=[Vector2(-.5+cut_x,-.5),Vector2(.5-cut_x,-.5),Vector2(.5,-.5+cut_z),Vector2(.5,.5-cut_z),Vector2(.5-cut_x,.5),Vector2(-.5+cut_x,.5),Vector2(-.5,.5-cut_z),Vector2(-.5,-.5+cut_z)]
		var top=[]
		var bottom=[]
		for v in corners:
			top.append(Vector3(v.x,.5,v.y))
			bottom.append(Vector3(v.x,-.5,v.y))
		for j in 8:
			var k=(j+1)%8
			add_face(tool,[top[j],bottom[j],bottom[k],top[k]],Y.cross(top[k]-top[j]))
		add_face(tool,top,Y)
		add_face(tool,bottom,-Y)
		tool.index()
		meshes[key]=tool.commit()
	shape(key,p,Vector3(w,h,d),mat,0.,sh)

func segmented_lamp(p:Vector3,n:int,len_m:float,accent="honey",w=.126):
	box(p,Vector3(w*1.68,len_m+.039,.104),"void",0.,2)
	for k in n:
		var y=((k+.5)/n-.5)*len_m
		box(p+Vector3(0.,y,.06),Vector3(w,len_m*.491/n,.028),accent,0.,2)
func glazed_bay(lot:Dictionary,k:int,full:bool)->bool:
	if lot.id=="hangar":return false
	return full or lot.style==5 or lot.id in ["botany","cafe","study","stellar2","tissue"] or (k+lot.i)%3==0
func side_window(w:float,h:float,k:int,lot:Dictionary,full=false):
	var t=lot.tint
	var mat=PIER_FACE[lot.i]
	var glazed=glazed_bay(lot,k,full)
	var low=.624 if full else 1.03
	var high=minf(h-.761,maxf(4.633,h*.73))
	var middle=(low+high)*.5
	var full_h=high-low
	barrier(O,w+.051,.524,0.,false,h)
	box(Y*(low*.5),Vector3(w,low,.626),"gunmetal")
	box(Y*(low-.115)+Z*.327,Vector3(w,.144,.141),"bronze",0.,4)
	box(Y*low,Vector3(w,.141,.843),"alloy")
	box(Y*(h+high)*.5,Vector3(w,h-high,.512),mat)
	box(Y*high,Vector3(w,.129,.732),"steel")
	if glazed:
		box(Y*middle,Vector3(w,full_h,.075),"hallit" if (k+lot.i)%4!=1 else "hallblue",0.,0)
		spill(Y*minf(middle,3.831)+Z*1.28,(k+lot.i)%4!=1,7.66)
		for s in [-1.,1.]:
			box(Vector3(s*w*.393,middle,0),Vector3(.134,full_h,.267),"steel")
			box(Vector3(s*w*.342,middle,.009),Vector3(w*.072,full_h,.043),"aqua" if lot.i!=5 else "topaz",0.,0)
			stick(Vector3(s*w*.392,high-.89,.083),Vector3(s*w*.25,high,.083),.091,.193,"brass",0)
			if full_h>4.:stick(Vector3(s*w*.39,low+.751,.083),Vector3(s*w*.275,low,.083),.088,.185,"bronze",0)
		if w>5.:
			box(Y*middle,Vector3(.112,full_h,.221),"silver")
		box(Y*(high-.35),Vector3(w,.089,.155),"steel")
		box(Y*(high+.116)+Z*.255,Vector3(w*.85,.045,.061),"honey",0.,4)
	else:
		box(Y*middle,Vector3(w,full_h,.432),mat)
		slab(Y*middle+Z*.249,Vector3(w*.928,full_h-.089,.162),"gunmetal")
		for s in [-1.,1.]:
			box(Vector3(s*w*.355,middle,.338),Vector3(.075,full_h*.91,.081),"bronze",0.,4)
			stick(Vector3(s*w*.344,high-.35,.375),Vector3(s*w*.21,high-.96,.375),.16,.149,"oxide",0)
			box(Vector3(s*w*.246,middle,-.269),Vector3(w*.397,full_h-.12,.169),"alloy")
			box(Vector3(s*w*.444,middle,-.416),Vector3(.122,full_h-.15,.222),"steel",0.,0)
		if lot.id=="hangar":
			for level in [3.9,7.3,10.7]:
				box(Y*level+Z*.359,Vector3(w,.135,.118),"steel")
				box(Y*(level-.069)+Z*.38,Vector3(w*.48,.051,.086),"honey",0.,4)
			return
		if k%2==0:
			shape("panel",Y*middle+Z*.349,Vector3(w*.633,full_h*.817,1.),"blueglass" if lot.i in [1,2,3] else "greenlight",0.,0)
		else:
			for n in 5:
				box(Vector3(0,middle+(n-2)*.257,.376),Vector3(w*.471,.073,.16),"alloy",0.,2)
			box(Y*(high-.841)+Z*.379,Vector3(w*.322,.093,.093),t,0.,4)
		segmented_lamp(Y*middle+Z*.391,11,full_h*.481,"honey")
func field_jamb(h:float,j:int,tint:String):
	box(Y*h*.5,Vector3(.391,h,.934),"steel")
	box(Y*h*.524+Z*.459,Vector3(.298,h*.914,.122),"silver")
	box(Y*h*.52-Z*.576,Vector3(.23,h*.94,.327),"alloy")
	barrier(O,.424,1.093,0.,false,h)
	for y in [.23,h-.311]:
		box(Y*y,Vector3(.604,.321,1.254),"bronze")
	if j%2==0:
		segmented_lamp(Y*2.391+Z*.592,12,2.136,"honey")
		box(Y*2.703-Z*.76,Vector3(.126,3.994,.069),tint,0.,4)
		light(Y*2.892+Z*.97,"ffcc91",1.746,4.84)
	else:
		box(Y*h*.52+Z*.538,Vector3(.134,h*.721,.094),"gunmetal",0.,4)
		box(Y*h*.52+Z*.596,Vector3(.039,h*.722,.038),tint,0.,4)
func loading_door(half:float,h:float,title:String):
	var head=8.24
	box(Y*(head+h)*.5,Vector3(half*2.,h-head,.694),"gunmetal")
	for sign_x in [-1.,1.]:
		push(X*half*sign_x)
		slab(Y*(head*.5),Vector3(.547,head,1.12),"silver")
		barrier(O,.58,1.136,0.,false,head)
		stick(Y*(head-1.845),Y*head-X*sign_x*2.112,.61,1.23,"brass")
		for k in 9:box(Vector3(0.,.72+k*.712,-.582),Vector3(.312,.119,.053),"amber",0.,0)
		pop()
	slab(Y*head,Vector3(half*2.,.438,1.62),"alloy")
	signboard(Vector3(0.,head+.81,-.638),title,PI,5.1)
	for j in 5:
		box(Vector3(0.,head+1.558+j*.27,-.41),Vector3(half*1.82,.093,.172),"bronze",0.,0)
	box(Y*.021,Vector3(half*2.,.022,1.24),"plate",0.,0)
func building_edge(width:float,h:float,lot:Dictionary,front:bool,side:int):
	var pad_door=7.32 if lot.style==4 else 2.821
	var gate_box=pad_door*2. if front else 0.
	var avail=(width-gate_box)*.5
	var ideal=6.122 if lot.style==4 else 5.164
	var count=maxi(1,roundi(avail/ideal))
	var step=avail/count
	if front:
		if lot.style==4:loading_door(pad_door,h,lot.title)
		else:
			var dest=PIER_NAMES[lot.i]+" pier" if lot.style!=5 else "Lift to pier"
			door(gate_box,h,dest,lot.title,lot.tint)
			if lot.style!=5:
				box(Vector3(0.,5.41,-1.23),Vector3(6.812,.331,2.81),"steel")
				box(Vector3(0.,5.381,-2.669),Vector3(6.926,.123,.109),"brass")
				box(Vector3(0.,5.223,-2.294),Vector3(5.52,.089,.178),"honey",0.,4)
				for s in [-1.,1.]:
					stick(Vector3(s*2.922,5.464,-2.436),Vector3(s*2.922,6.91,0.),.149,.219,"alloy",1,X)
				light(Vector3(0.,4.917,-1.489),"ffc589",2.367,6.65)
	for sign_x in [-1.,1.]:
		for n in count:
			var pos=sign_x*(gate_box*.5+(n+.5)*step)
			push(X*pos)
			side_window(step,h,n+side+int(sign_x+1.),lot,(front and n==0) or (side==2 and lot.id=="guest"))
			pop()
			if not front and n==0 and sign_x==1.:continue
			push(X*sign_x*(gate_box*.5+n*step))
			field_jamb(h,n+side,lot.tint)
			pop()
func cover_plate(lot:Dictionary,y:float,height:float,expand_by:float,mat:String):
	var w=lot.w+expand_by
	var d=lot.d+expand_by
	if lot.style!=3:
		prism(Y*y,w,height,d,lot.cut+expand_by*.33,mat)
	else:
		var z=-lot.d*.198
		var gap=3.231
		for s in [-1.,1.]:
			var side=w*.5-gap
			var end=d*.5-gap-s*z
			box(Vector3(s*(gap+side*.5),y,0.),Vector3(side,height,d),mat)
			box(Vector3(0,y,z+s*(gap+end*.5)),Vector3(2.*gap,height,end),mat)
func hall_interior(lot:Dictionary):
	var w=lot.w
	var h=lot.h
	var d=lot.d
	var c=lot.cut
	var tint=lot.tint
	# s10: always drawn and always solid. Cross-fading it with a second shell made both see-through.
	start(lot.title+" interior",lot.at,lot.b)
	var ground=PIER_FLOOR[lot.i] if lot.style!=5 else "granite"
	if lot.id=="hangar":ground="bay_deck"
	elif lot.id in ["guest","cafe","study","ready","sentry","traffic"]:ground="hall_paving"
	elif lot.id in ["tissue","botany","canopy","stellar2","shield"]:ground="gallery_paving"
	prism(-Y*.14,w+.26,.29,d+.26,c+.044,ground)
	skin_on=true
	skin_hall=true
	skin_seam="s4_tint_"+str(tint)
	skin_room=room_of(lot.id)
	skin_dim=lot.id
	for j in 4:
		var a=j*PI*.5
		var width=w if j%2==0 else d
		var depth=d if j%2==0 else w
		push(face(a)*depth*.5,a+PI)
		wall_begin()
		building_edge(width-2.*c,h,lot,j==0,j)
		for k in [1.01,1.18]:
			box(Vector3(0.,.013,k),Vector3(width-2.*c,.014,.046),"brass" if k<1.1 else "ebony",0.,0)
		wall_end()
		pop()
		var corner=Vector3((w-c)*.5*(1 if j<2 else -1),0.,(d-c)*.5*(1 if j in [0,3] else -1))
		push(corner,a+PI*1.25)
		wall_begin()
		var run=c*sqrt(2.)
		box(Y*h*.5,Vector3(run+.14,h,.612),PIER_FACE[lot.i])
		slab(Y*h*.521+Z*.326,Vector3(run*.942,h*.921,.27),"gunmetal")
		barrier(O,run+.172,.984,0.,false,h)
		for s in [-1.,1.]:
			push(X*s*run*.487)
			field_jamb(h,j+1,tint)
			pop()
			box(Vector3(s*run*.297,h*.54,.441),Vector3(.154,h*.845,.143),"brass")
			box(Vector3(s*run*.228,h*.54,.436),Vector3(.053,h*.845,.129),"dim",0.,4)
		shape("panel",Y*h*.534+Z*.47,Vector3(run*.419,h*.706,1.),"amberglass" if lot.i%2 else "blueglass",0.,0)
		crest(Y*2.602+Z*.54,.661,"gold",tint)
		marks(Y*1.038+Z*.479,.159,5,j,"ice")
		wall_end()
		pop()
	skin_dim=""
	skin_on=false # slice 4: the interior ceiling and its lights keep their old look
	skin_hall=false
	# Broken ceiling trusses and light coves run perpendicular to the view on entry.
	for s in [-1.,1.]:
		box(Vector3(1.98*s,.012,0),Vector3(.129,.014,d-.75),"gunmetal",0.,0)
		box(Vector3(1.976*s,.023,0),Vector3(.029,.011,d-.76),"bronze",0.,0)
		var n=maxi(2,int(w/9.))
		for j in n:
			var x=(j+.5)*(w*.5-c*.418)/n
			if lot.style==3 and x<3.84:continue
			var y=h-.27
			var rz=d*.5-(1.294 if j==n-1 else .42)
			box(Vector3(x*s,y,0),Vector3(.474,.47,rz*2.),"steel")
			box(Vector3(x*s,y-.252,0),Vector3(.112,.094,rz*1.673),"honey",0.,4)
			for k in [-1.,1.]:
				stick(Vector3(x*s,h-1.799,rz*k),Vector3(x*s,h-.341,(rz-2.33)*k),.22,.302,"bronze",1,X)
			if lot.id=="hangar":continue
			# s8: the hall ceiling lamps stay lit as long as the interior is drawn (to 126 m), so no window shows an unlit room
			light(Vector3(s*x,minf(5.44,h-.984),0.),"ffd89d" if j%2==0 else "afddff",3.4,9.85,false,HALL_LAMP_FADE).light_cull_mask&=~(HALL_OUTSIDE|HALL_ARMOUR)
			for k in [-1.,1.]:
				light(Vector3(s*x,minf(4.3,h-.808),k*d*.31),"f7ca97",2.45,7.92,false,HALL_LAMP_FADE).light_cull_mask&=~(HALL_OUTSIDE|HALL_ARMOUR)
	cover_plate(lot,h+.18,.441,.19,"gunmetal") # ceiling slab: unchanged, the roof plates cover it outside
	flush()
	skin_hall=false
func hall_distance(lot:Dictionary):
	# s10: only lit panes over the near hall's glazing and doorway. They fade in with distance (ring shader,
	# 103..116 m, night only), so the district keeps its light across the bay. The wall behind is the near hall.
	var h=lot.h
	var high=minf(h-.761,maxf(4.633,h*.73))
	start(lot.title+" silhouette",lot.at,lot.b)
	skin_far=true
	skin_on=true
	skin_hall=true
	skin_room=room_of(lot.id)
	show_between(86.,15000.)
	for j in 4:
		var a=j*PI*.5
		var width=lot.w if j%2==0 else lot.d
		var depth=lot.d if j%2==0 else lot.w
		var front=j==0
		var pad_door=7.32 if lot.style==4 else 2.821
		var gate_box=pad_door*2. if front else 0.
		var avail=(width-2.*lot.cut-gate_box)*.5
		var ideal=6.122 if lot.style==4 else 5.164
		var count=maxi(1,roundi(avail/ideal))
		var step=avail/count
		push(face(a)*depth*.5,a)
		if front and lot.style!=4:box(Vector3(0.,2.357,.31),Vector3(4.36,4.716,.162),"hallit",0.,0)
		for sign_x in [-1.,1.]:
			for n in count:
				var pos=-sign_x*(gate_box*.5+(n+.5)*step)
				var k=n+j+int(sign_x+1.)
				var full=(front and n==0) or (j==2 and lot.id=="guest")
				if not glazed_bay(lot,k,full):continue
				var low=.624 if full else 1.03
				box(Vector3(pos,(low+high)*.5,.05),Vector3(step*.94,high-low,.075),"hallit" if (k+lot.i)%4!=1 else "hallblue",0.,0)
		pop()
	flush()
	skin_on=false
	skin_hall=false
	skin_far=false

func antenna(p:Vector3,h:float,weight=.21):
	taper(p+Y*(h*.216),weight*1.17,weight*.644,h*.441,"gunmetal",8)
	taper(p+Y*(h*.526),weight*.728,weight*.227,h*.411,"alloy",8)
	taper(p+Y*(h*.844),weight*.309,weight*.093,h*.325,"bronze",6)
	for y in [.23,.422,.579]:
		disk(p+Y*(h*y),weight*(1.61-y),h*.013,"brass",8)
	disk(p+Y*h,weight*.28,.139,"rose_light",8,0.,0)
func roof_armour(lot:Dictionary):
	# Slice 4b: angled armour plates that run down from the roof deck to the cornice on every side and corner,
	# so the roof reads as a faceted mass and not as a flat box. Highest point is lot.h+2.6, inside the footprint.
	var w=lot.w
	var d=lot.d
	var h=lot.h
	var c=lot.cut
	var y0=h+.62
	for j in 4:
		var a=PI*.5*j
		var width=w if j%2==0 else d
		var depth=d if j%2==0 else w
		var run=minf(4.4,depth*.3)
		if lot.style==3:run=minf(run,3.)
		var span=width*.5-c
		push(face(a)*depth*.5,a)
		stick(Vector3(0,y0,.55),Vector3(0,y0+run*.42,.55-run),span*2.,.3,"steel",1,Z)
		box(Vector3(0,y0+run*.42+.12,.55-run),Vector3(span*1.8,.05,.07),"dim",0.,0)
		pop()
		var corner=Vector3((w-c)*.5*(1 if j<2 else -1),0.,(d-c)*.5*(1 if j in [0,3] else -1))
		var crun=minf(run,3.)
		push(corner,a+PI*.25)
		stick(Vector3(0,y0,.5),Vector3(0,y0+crun*.42,.5-crun),c*sqrt(2.)*1.02,.3,"steel",1,Z)
		pop()
## Height variety for the low East, Southwest and Northwest halls: setback masses above the roof.
func hall_mass(lot:Dictionary):
	var table:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/hall_profiles.json"))
	if not table.has(lot.id) or lot.style==3:return
	var row:Dictionary=table[lot.id]
	var rise:float=row.rise
	var w:float=lot.w*.62
	var d:float=lot.d*.58
	var base:float=lot.h+1.2
	start(lot.title+" upper mass",lot.at,lot.b)
	var parts=[] # x offset, width, depth, height
	match str(row.profile):
		"terrace":parts=[[0.,w,d,rise*.55],[-w*.12,w*.62,d*.7,rise]]
		"paired":parts=[[-w*.3,w*.36,d,rise],[w*.3,w*.36,d,rise*.72]]
		_:parts=[[w*.08,w*.78,d*.86,rise*.8],[w*.2,w*.4,d*.5,rise]]
	for p in parts:
		var cut=minf(p[1],p[2])*.16
		var x=p[1]*.5
		var z=p[2]*.5
		var plan=PackedVector2Array([Vector2(p[0]-x+cut,-z),Vector2(p[0]+x-cut,-z),Vector2(p[0]+x,-z+cut),Vector2(p[0]+x,z-cut),Vector2(p[0]+x-cut,z),Vector2(p[0]-x+cut,z),Vector2(p[0]-x,z-cut),Vector2(p[0]-x,-z+cut)])
		plan_mass(plan,base,base+p[3],1.,1.,"old")
		box(Vector3(p[0],base+p[3]+.12,0),Vector3(p[1]-cut*2.,.24,p[2]-cut*2.),"steel")
		for s in [-1.,1.]:
			box(Vector3(p[0],base+p[3]*.68,s*(z+.03)),Vector3(p[1]-cut*2.6,.5,.06),"dim",0.,0)
			box(Vector3(p[0],base+p[3]*.68-.34,s*(z+.12)),Vector3(p[1]-cut*2.4,.12,.3),"brass")
	flush()

## Haiku hall batches 1-3 (2026-12-20): upper masses from data/hall_profiles_v2.json.
## Isolated module. Not wired in. Sonnet integrates by replacing the call to hall_mass() in architecture.gd.
## Each mass is centred in its own local frame, so the taper scales about its own centre.
func hall_mass_v2(lot:Dictionary):
	var table:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/hall_profiles_v2.json"))
	if not table.has(lot.id) or lot.style==3:return
	var row:Dictionary=table[lot.id]
	var rise:float=float(row.rise)
	var w:float=lot.w*.62
	var d:float=lot.d*.58
	var base:float=lot.h+1.2
	start(lot.title+" upper mass",lot.at,lot.b)
	for m in row.masses:
		var r:Array=m.rect
		var pw:float=(float(r[2])-float(r[0]))*w
		var pd:float=(float(r[3])-float(r[1]))*d
		var cx:float=(float(r[0])+float(r[2]))*.5*w
		var cz:float=(float(r[1])+float(r[3]))*.5*d
		var cut:float=minf(pw,pd)*float(m.get("chamfer",.16))
		var hx:float=pw*.5
		var hz:float=pd*.5
		var top:float=base+rise*float(m.top)
		var plan=PackedVector2Array([Vector2(-hx+cut,-hz),Vector2(hx-cut,-hz),Vector2(hx,-hz+cut),Vector2(hx,hz-cut),Vector2(hx-cut,hz),Vector2(-hx+cut,hz),Vector2(-hx,hz-cut),Vector2(-hx,-hz+cut)])
		push(Vector3(cx,0.,cz))
		plan_mass(plan,base,top,1.,float(m.get("taper",1.)),"old")
		box(Vector3(0.,top+.12,0.),Vector3(pw-cut*2.,.24,pd-cut*2.),"steel")
		pop()
	flush()

func roofline(lot:Dictionary):
	var w=lot.w
	var d=lot.d
	var h=lot.h
	var c=lot.cut
	var tint=lot.tint
	var style=lot.style
	start(lot.title+" roof",lot.at,lot.b)
	skin_on=true
	skin_hall=true
	skin_seam="s4_tint_"+str(tint)
	cover_plate(lot,h+.352,.681,1.373,"steel")
	cover_plate(lot,h+.728,.127,1.471,"silver")
	cover_plate(lot,h+1.106,.613,.163,"oxide" if lot.i%2==1 else "alloy")
	cover_plate(lot,h+1.531,.289,-1.872,"gunmetal")
	if lot.id!="hangar":
		# Stepped roof edge: a honey seam under the second step, flush with its face, so the step reads as lit.
		cover_plate(lot,h+.64,.03,1.471,"honey")
	# s10: the sloped armour is its own batch, so the moon can skip it (see HALL_ARMOUR in hull.gd)
	flush()
	var before=stage.get_child_count()
	roof_armour(lot)
	flush()
	var armour=stage.get_children().slice(before)
	for j in 4:
		var a=PI*.5*j
		var width=w if j%2==0 else d
		var depth=d if j%2==0 else w
		push(face(a)*depth*.5,a)
		var span=width*.5-c
		for q in range(maxi(2,roundi(span/3.44))):
			var n=maxi(2,roundi(span/3.44))
			var p=Vector3(span*((q+.5)*2./n-1.),h+.896,.116)
			box(p,Vector3(span*1.873/n,.202,.234),"gunmetal",.0,0)
			box(p+Z*.122,Vector3(span*(.344 if q%3==2 else 1.214)/n,.118,.091),"honey" if (q+lot.i)%5 else "dim",.0,0)
		for side in [-1.,1.]:
			var x=span*side
			box(Vector3(x,h*.518,.444),Vector3(.934,h*1.043,.785),"steel")
			box(Vector3(x,h*.473,.878),Vector3(.351,h*.923,.26),"silver")
			box(Vector3(x,h*.423,1.021),Vector3(.101,h*.732,.073),tint,0.,0)
			stick(Vector3(x,0.,1.756),Vector3(x,h*.741,.481),1.064,1.262,"alloy",1,X)
			barrier(Vector3(x,0.,1.136),1.23,2.32,0.,false,h)
			box(Vector3(x,h*.538,.927),Vector3(.559,1.511,.43),"bronze",0.,0)
			for k in range(1,3):box(Vector3(x*.58,h+1.711,-.662*k),Vector3(maxf(1.,span*.733),.163,.376),"silver",0.,0)
		pop()
	var roof_y=h+1.661
	if style in [0,1,2,4,5]:
		var m=clampi(int(w/7.),3,7)
		for i in m:
			var x=(i-(m-1)*.5)*(w-4.62)/m
			var depth=d*.53
			prism(Vector3(x,roof_y+.35,0.),2.617,.772,depth,.551,"basalt")
			for k in [-1.,1.]:
				box(Vector3(x+k*.972,roof_y+.83,0.),Vector3(.222,.196,depth-.63),"alloy",0.,0)
			for k in 6:
				box(Vector3(x,roof_y+.823,depth*(k-2.5)*.149),Vector3(1.452,.207,.296),"steel",0.,0)
	if style==0:
		for s in [-1.,1.]:
			vane(Vector3(s*w*.273,roof_y,-d*.31),PI*.5*s,1.11,4.633,2.26,"alloy","silver","dim")
	elif style in [1,2,5]:
		var top=(10.81 if style==1 else (23.11 if style==5 else 18.71))+(lot.i*3+len(lot.id))%5*1.713
		var span=minf(w*.206,5.77)
		var at=Vector3(w*.132,roof_y,-.163*d)
		if style==5:at=Vector3(0.,roof_y,-.023*d)
		vane(at,PI*.5,span,top,span*1.211,"verdigris" if lot.i%2==0 else "alloy","silver","dim",2)
		vane(at+X*span*.817,PI,.41*span,top*.773,.69*span,"steel","silver",tint,1)
		vane(at-X*span*.713,0.,span*.483,top*.832,span*.62,"oxide","brilliant","dim",1)
		if style>1:antenna(at+Vector3(.23,top*.738,-.41),top*.687,.239)
		for i in 4:
			var x=w*(-.392+.234*i)
			var bottom=Vector3(x,roof_y,d*.237)
			var height=top*[.84,.391,.237,.571][i]
			vane(bottom,PI*(i%2),1.43,height,2.042,"gunmetal" if i%2 else "silver","alloy","dim")
			if i==0:antenna(bottom+Y*height*.811,height*.634,.116)
	if style==4:
		for s in [-1,1]:
			for k in [-1,1]:
				var base=Vector3(s*w*.352,roof_y,k*d*.294)
				vane(base,s*1.571,4.09,8.75,3.1,"oxide","brilliant","sun",1)
				antenna(base+Y*6.51,13.27,.176)
	flush()
	for part in stage.find_children("*","GeometryInstance3D",true,false):part.layers=HALL_OUTSIDE
	for part in armour:part.layers=HALL_ARMOUR
	skin_on=false
	skin_hall=false
func shaft_casing(lot:Dictionary):
	var tall=CROWN-lot.h
	start(lot.title+" uprights",lot.shaft,lot.b)
	skin_on=true
	skin_hall=true
	skin_seam="s4_tint_"+str(lot.tint)
	for j in 4:
		push(O,j*PI*.5)
		for s in [-1.,1.]:
			var foot=Vector3(s*3.824,lot.h,3.466)
			var delta=(.6 if s>0. else 1.)*(4.7 if j%2==0 else 7.43)
			vane(foot,PI*(j%2),1.32,tall+delta,1.402,"steel","silver","dim",1)
			box(foot+Vector3(-s*.381,tall*.5,.934),Vector3(.119,tall-.267,.133),"silver")
		for n in 5:
			var y=lot.h+2.64+n*(tall-4.6)*.2
			box(Vector3(0,y,3.253),Vector3(7.391,.325,.361),"gunmetal")
			box(Vector3(0,y-.157,3.423),Vector3(7.387,.086,.129),"bronze",0.,0)
		if j!=0:
			var high=tall+13.27+2.33*j
			vane(Vector3(-.487,lot.h,5.166),PI*(j%2),3.744,high,2.831,"verdigris" if j!=2 else "alloy","silver","dim",2)
			antenna(Vector3(0.,lot.h+.72*high,5.21),high*.534,.19)
		pop()
	for s in [-1.,1.]:
		stick(Vector3(s*3.11,lot.h+.651,3.56),Vector3(s*6.21,CROWN-.15,12.251),1.549,1.928,"steel")
		stick(Vector3(s*2.911,lot.h+13.13,3.051),Vector3(s*6.32,CROWN-.14,12.328),.69,.62,"bronze",1,X)
		stick(Vector3(s*3.09,CROWN-13.21,3.37),Vector3(s*6.77,CROWN-.98,13.781),.764,.61,"alloy",1,X)
	prism(Vector3(0,CROWN-.731,9.334),20.291,1.193,13.013,2.79,"steel")
	prism(Vector3(0,CROWN-1.414,9.334),19.653,.273,12.74,2.692,"brass")
	flush()
	skin_on=true
	start(lot.title+" lift silhouette",lot.shaft,lot.b)
	show_between(121.,15000.)
	prism(Y*(lot.h+tall*.5),6.317,tall,6.317,.313,"ebony")
	flush()
	skin_on=false
	skin_hall=false
func make_shell(lot:Dictionary):
	register_hall(lot)
	hall_interior(lot)
	hall_distance(lot)
	hall_mass_v2(lot)
	roofline(lot)
	if lot.style==3:
		shaft_casing(lot)
		make_shell(lot.upper)
		make_lift(true,lot)
