extends "res://scripts/exhibits.gd"
## A continuous deck, with floodable inlets and a through-opening for the Fathom shaft.
const PIER_IDS=["se","e","ne","nw","w","sw"]
const PIER_NAMES=["Southeast","East","Northeast","Northwest","West","Southwest"]
const PIER_TITLE=["Science","Operations","Exploration","Defence","Flight","Habitat"]
const PIER_GATE=["east","transit","med","archive","core","west"]
const PIER_COLOUR=["mint","ice","azure","violet","sun","honey"]
const DECK_Y=-.037
var top_rings=[]
var deck_cells={}
var deck_wings={}
var shore_segments=0
var occupancy={}
var quay_length=0.
var portal_bearings={}
var pier_markers={}
## Lower terrace (1B). Every number and footprint comes from data/terrace.json, written by tools/build.py.
var terrace={}
var terrace_ring=PackedVector2Array()
func load_terrace():
	if not FileAccess.file_exists("res://data/terrace.json"):return
	terrace=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrace.json"))
	terrace_ring=PackedVector2Array()
	for v in terrace.ring:terrace_ring.append(Vector2(v[0],v[1]))
func on_terrace(p:Vector2)->bool:
	return not terrace_ring.is_empty() and Geometry2D.is_point_in_polygon(p,terrace_ring)
## True where this stretch of the upper coast is the back wall of the terrace.
func shared_edge(a:Vector2,b:Vector2)->bool:
	var mid=(a+b)*.5
	for e in terrace.get("shared",[]):
		var p=Vector2(e[0][0],e[0][1])
		var q=Vector2(e[1][0],e[1][1])
		if Geometry2D.get_closest_point_to_segment(mid,p,q).distance_to(mid)<.05:return true
	return false
## The upper rail, left open where each stair goes down.
func upper_rail(a:Vector2,b:Vector2,k:int):
	var t=(b-a).normalized()
	var gaps=[]
	if not terrace.is_empty() and shared_edge(a,b):
		for s in terrace.stairs:
			var top=Vector2(s.top[0],s.top[1])
			if Geometry2D.get_closest_point_to_segment(top,a,b).distance_to(top)<.05:
				gaps.append([(top-a).dot(t),float(s.width)*.5+.1])
	gaps.sort_custom(func(x,y):return x[0]<y[0])
	var from=a
	for gap in gaps:
		var s=a+t*(gap[0]-gap[1])
		gunwale(Vector3(from.x,0.,from.y),Vector3(s.x,0.,s.y),k)
		from=a+t*(gap[0]+gap[1])
	gunwale(Vector3(from.x,0.,from.y),Vector3(b.x,0.,b.y),k)
func sector_angle(i:int)->float:
	return (float(i)+.5)*PI/3.
func polar_to_world(i:int,x:float,d:float,y:float=0.)->Vector3:
	return rot(sector_angle(i))*Vector3(x,y,d)
func berth(id:String,title:String,point:Vector3,blurb:String,pier=-1,apron=3.4):
	location(id,title,point,apron,blurb)
	map_nodes[id]["outdoor"]=true
	map_nodes[id]["pier"]=pier
func open_decks():
	berth("terrace","Spire terrace",Vector3(0.,0.,60.),"Six piers • city entrances and the sea wall")
	outside_link("plaza","terrace")
	for j in 6:
		var angle=sector_angle(j)
		var k="pier_"+PIER_IDS[j]
		deck_wings[k]=j
		berth(k,PIER_NAMES[j]+" pier",face(angle)*420.,PIER_TITLE[j]+" district • open concourse",j)
		outside_link(k,"terrace")
		outside_link(k,PIER_GATE[j])
		portal_bearings[PIER_GATE[j]]=PI/8.*[0,3,8,8,12,0][j]
		portal_bearings.plaza=0.
	outside_link("pier_sw","pier_se")
	outside_link("pier_w","pier_nw")

func inside_deck(p:Vector2)->bool:
	var id=Vector2i(floori(p.x*.1),floori(p.y*.1))
	match deck_cells.get(id,0):
		0:return false
		1:return true
	if not Geometry2D.is_point_in_polygon(p,top_rings[0]):return false
	for j in range(1,top_rings.size()):
		if Geometry2D.is_point_in_polygon(p,top_rings[j]):return false
	return true
func sea_deck(p:Vector2)->String:
	if not inside_deck(p):return ""
	if p.length_squared()<6988.96:return "terrace"
	var wing=int(fposmod(atan2(p.x,p.y),TAU)*3./PI)%6
	return "pier_"+PIER_IDS[wing]

func hull_slice(data:Array,y:float,base_y:float,ground:String,edge:String,surface_up=true):
	var face_tool=SurfaceTool.new()
	var skirt=SurfaceTool.new()
	face_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	skirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section in data:
		var v=PackedVector3Array()
		for q in section.points:
			v.append(Vector3(q[0],y,q[1]))
		for k in range(0,section.indices.size(),3):
			var a=int(section.indices[k])
			var b=int(section.indices[k+1])
			var c=int(section.indices[k+2])
			add_face(face_tool,[v[a],v[b],v[c]],Y if surface_up else -Y)
		if y==base_y:continue
		# Offsetting the deck inverts the outer winding of some layers.
		# Use the outer sign for every ring so the inlet walls face the sea.
		var area=0.0
		var outer=section.rings[0]
		for i in outer.size():
			var u=outer[i]
			var w=outer[(i+1)%outer.size()]
			area+=u[0]*w[1]-w[0]*u[1]
		var sign_winding=1.0 if area>=0. else -1.0
		for ring in section.rings:
			for j in ring.size():
				var from=ring[j]
				var to=ring[(j+1)%ring.size()]
				var p=Vector3(from[0],y,from[1])
				var q=Vector3(to[0],y,to[1])
				var a=Vector3(p.x,base_y,p.z)
				var b=Vector3(q.x,base_y,q.z)
				var n=Y.cross(q-p).normalized()*sign_winding
				add_face(skirt,[p,q,b,a],n)
	face_tool.index()
	unique(face_tool.commit(),O,mats[ground],0.,false)
	if y!=base_y:
		skirt.index()
		unique(skirt.commit(),O,mats[edge],0.,true)

# Ship-wide structural members stay visible at sea. The new armoured hull
# already encloses the old sea panels and submerged supports, down to the keel.
# Group the fine glass, stanchions and lamp cages by 84 m neighbourhood.
const RAIL_CELL=84.
var rail_cells:Dictionary={}

func rail_fixture(p:Vector3,sz:Vector3,mat:String):
	var at=pose*local_frame(p)
	var cell=Vector2i((xx(at.origin)/RAIL_CELL).floor())
	if not rail_cells.has(cell):rail_cells[cell]=[]
	rail_cells[cell].append([at,sz,mat])

func rail_finish():
	flush()
	for cell in rail_cells:
		var center=Vector3(cell.x+.5,0.,cell.y+.5)*RAIL_CELL
		var group=child("Windbreak",center)
		for row in rail_cells[cell]:
			var at:Transform3D=row[0]
			box(at.origin-center,row[1],row[2],at.basis,0)
		end_child()
		show_between(0.,137.,group)
	rail_cells.clear()

func gunwale(p:Vector3,q:Vector3,j:int):
	var dist=p.distance_to(q)
	if dist<.005:return
	shore_segments+=1
	quay_length+=dist
	var d=(p-q).normalized()
	var a=atan2(-d.z,d.x)
	push((p+q)*.5,a)
	# The repeated coping, glass windbreak and handhold share one collision line.
	barrier(O,dist+.19,.329,0.,false,1.176)
	box(Y*.124,Vector3(dist+.14,.321,.429),"gunmetal",0.,1)
	box(Y*.307,Vector3(dist+.132,.063,.376),"bronze",0.,0)
	box(Y*1.084,Vector3(dist+.084,.116,.161),"silver",0.,1)
	var spans=ceili(dist/36.)
	for jx in spans:
		var mid=Vector3(((jx+.5)/spans-.5)*dist,0,0)
		rail_fixture(mid+Y*.683,Vector3(dist/spans+.018,.716,.041),"tint")
		rail_fixture(mid+Y*.967,Vector3(dist/spans+.041,.042,.069),"dim")
	var count=ceili(dist/2.867)
	for i in count:
		var x=(float(i)/count-.5)*dist
		if i%4==0 and (dist>4. or j%3==0):
			# Every fourth post ties to a light and supports the far handrail.
			var warm=j%3!=0
			box(Vector3(x,.589,0),Vector3(.314,1.27,.315),"steel",0.,0)
			box(Vector3(x,1.263,0),Vector3(.274,.152,.268),"honey" if warm else "ice",0.,0)
			rail_fixture(Vector3(x,1.348,0),Vector3(.312,.081,.308),"alloy")
			ground_light(here(Vector3(x,0.,0.)),3.82,warm)
		else:
			rail_fixture(Vector3(x,.666,0),Vector3(.164,.816,.227),"oxide")
			rail_fixture(Vector3(x,.384,0),Vector3(.229,.264,.275),"brass")
	pop()

func waterfront():
	start("City hull")
	var material=ShaderMaterial.new()
	material.shader=preload("res://shaders/promenade.gdshader")
	for entry in [["paving","aggregate_color"],["grain","aggregate_arm"],["normal_map","aggregate_n"],["broad","breakwater_color"]]:
		material.set_shader_parameter(entry[0],load("res://assets/"+entry[1]+".jpg"))
	material.set_shader_parameter("branch_relief",load("res://assets/branch_relief.res"))
	mats["apron"]=material
	var source=JSON.parse_string(FileAccess.get_file_as_string("res://data/waterfront.json"))
	load_terrace()
	for entry in source.cells:deck_cells[Vector2i(int(entry[0]),int(entry[1]))]=int(entry[2])
	for ring in source.layers[0][0].rings:
		var chain=PackedVector2Array()
		for v in ring:chain.append(Vector2(v[0],v[1]))
		top_rings.append(chain)
	hull_slice(source.layers[0],DECK_Y,-1.74,"apron","gunmetal")
	hull_slice(source.layers[1],-1.745,-2.07,"steel","bronze")
	hull_slice(source.layers[2],-2.077,-4.91,"gunmetal","alloy")
	hull_slice(source.layers[3],-4.914,-5.43,"oxide","oxide")
	hull_slice(source.layers[4],-5.434,-6.11,"basalt","steel")
	hull_slice(source.layers[5],-6.112,-8.05,"gunmetal","old")
	hull_slice(source.layers[5],-8.057,-8.057,"gunmetal","old",false)
	for j in range(top_rings.size()-1):
		var ring=top_rings[j]
		start("Safety rail")
		for k in ring.size():
			var a:Vector2=ring[k]
			var b:Vector2=ring[(k+1)%ring.size()]
			if j==0:upper_rail(a,b,k)
			else:gunwale(Vector3(a.x,0.,a.y),Vector3(b.x,0.,b.y),k)
		rail_finish()
	flush()
	open_decks()
	print("Hull • ",shore_segments," perimeter spans • %.0f m of coping"%quay_length)
