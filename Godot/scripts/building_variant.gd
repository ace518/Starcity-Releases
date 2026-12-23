extends RefCounted
## One building, one file: res://buildings/<id>.gd extends this script and replaces only what it needs.
## A building with no file is built exactly as before. See OVERRIDES.md for the limits.
## `city` is the city builder: use city.box(), city.shape(), city.stick(), city.bk_oct(), city.cr_rake() and so on.
## Positions are building-local: origin at ground centre, +Z out through the door.

const DIR="res://buildings/"
const ALLOYS=["bk_titanium","bk_pewter","bk_patina","bk_bronze"]
static var cache:={}
static var broken:={}    # id -> why the file is not used
static var trap:Trap
var id:=""
var keeps_props:=false   # default_props(), asked once in vet()
var holes:Array=[]       # openings(), asked once in vet()

## Counts every engine and script error, so a failing hook can be noticed (GDScript has no try).
class Trap extends Logger:
	var errors:=0
	var first:=""
	func _log_error(_function:String,file:String,line:int,code:String,rationale:String,_editor:bool,type:int,_back:Array[ScriptBacktrace])->void:
		if type==ERROR_TYPE_WARNING:return
		errors+=1
		if first=="":first="%s (%s:%d)"%[rationale if rationale!="" else code,file,line]

static func watch()->Trap:
	if trap==null:
		trap=Trap.new()
		OS.add_logger(trap)
	return trap

## The override for this building, or null when it has none or its file failed.
static func of(key:String):
	if broken.has(key):return null
	if not cache.has(key):
		cache[key]=null
		var path=DIR+key+".gd"
		if ResourceLoader.exists(path):
			var before:=watch().errors
			trap.first=""
			var script=load(path)
			var made=script.new() if script!=null and script.can_instantiate() else null
			if made==null or not made.has_method("floor_pieces"):fail(key,"load","does not load or does not extend building_variant.gd "+trap.first)
			elif trap.errors>before:fail(key,"_init","error while the file was loaded or created: "+trap.first)
			else:
				made.id=key
				cache[key]=made
	return cache[key]

static func fail(key:String,hook:String,why:String)->void:
	if not broken.has(key):
		broken[key]=hook+": "+why
		push_warning("Building %s keeps today's version. %s%s.gd %s"%[key,DIR,key,broken[key]])
	cache[key]=null

# ---- isolation. A hook never draws into the city. It gets a scratch builder with copies of the
# materials and the shared primitive meshes; only a clean run is copied over. Push/pop, pose, stage,
# batches, obstacles and lights that it leaves behind are thrown away with the scratch builder.
const SKIN=["skin_on","skin_walk","skin_hall","skin_far","skin_room","skin_seam","skin_dim","skin_wall","skin_glyph","skin_wall_pose"]

static var spare:={}   # city resource -> its scratch copy, made once: copying ~300 per hook call is slow

static func spare_copy(original:Resource)->Resource:
	if not spare.has(original):spare[original]=original.duplicate()
	return spare[original]

## Runs call(scratch). Returns {why, value, scratch, stage, back}; why is "" for a clean run.
static func trial(city,key:String,what:Callable)->Dictionary:
	watch()
	var scratch=load("res://scripts/storeys.gd").new()
	var stage:=Node3D.new()
	scratch.add_child(stage)
	scratch.stage=stage
	var back:={}
	for name in city.mats:
		var copy=spare_copy(city.mats[name])
		scratch.mats[name]=copy
		back[copy]=name
	for name in city.meshes:
		var mesh=city.meshes[name]
		scratch.meshes[name]=spare_copy(mesh) if mesh is PrimitiveMesh else mesh
	for name in SKIN:
		if name in city:scratch.set(name,city.get(name))
	scratch.bk_crowns=city.bk_crowns.duplicate(true)
	scratch.shell_entries=city.shell_entries.duplicate(true)
	var before:=trap.errors
	trap.first=""
	var value=what.call(scratch)
	var why:=""
	if trap.errors>before:why=trap.first
	elif scratch.stage!=stage or not scratch.frames.is_empty() or not scratch.parents.is_empty() or scratch.pose!=Transform3D.IDENTITY:
		why="left push/pop, pose or stage unbalanced, or called start()/flush()"
	else:
		for batch in scratch.batches:
			var mesh_key:String=batch.get_slice(":",0)
			var mat_key:String=batch.get_slice(":",1)
			if not scratch.meshes.has(mesh_key):why="unknown shape "+mesh_key
			elif not city.mats.has(mat_key) and not (mat_key.begins_with("v_"+key+"_") and scratch.mats.has(mat_key)):why="unknown material "+mat_key
	return {"why":why,"value":value,"scratch":scratch,"stage":stage,"back":back}

static func discard(t:Dictionary)->void:
	t.scratch.free()

## Keeps the materials the file made. With draw, also its geometry, lights and labels at city.pose.
static func keep(city,key:String,t:Dictionary,draw_it:bool)->void:
	var scratch=t.scratch
	for name in scratch.mats:
		if name.begins_with("v_"+key+"_") and not city.mats.has(name):city.mats[name]=scratch.mats[name]
	if draw_it:
		for name in scratch.meshes:
			if not city.meshes.has(name):city.meshes[name]=scratch.meshes[name]
		for batch in scratch.batches:
			if not city.batches.has(batch):city.batches[batch]=[]
			for row in scratch.batches[batch]:city.batches[batch].append(city.pose*row)
		for node in t.stage.get_children():
			t.stage.remove_child(node)
			if node is Node3D:node.transform=city.pose*node.transform
			if node is GeometryInstance3D and t.back.has(node.material_override):node.material_override=city.mats[t.back[node.material_override]]
			city.stage.add_child(node)
			if node is OmniLight3D:city.lamps.append(node)
	discard(t)

## One drawing hook (dress, crown, lobby, storey). True when the file drew the part itself.
func drew(city,hook:String,args:Array)->bool:
	var t:=trial(city,id,func(scratch):return callv(hook,[scratch]+args.duplicate(true)))
	if t.why!="":
		fail(id,hook,t.why)
		discard(t)
		return false
	var mine:bool=t.value==true
	keep(city,id,t,true)
	return mine

func apply_tones(city,b:Dictionary,picked:Dictionary)->void:
	var out:=picked.duplicate()
	var t:=trial(city,id,func(_scratch):tones(b.duplicate(true),out))
	discard(t)
	var why:String=t.why
	for name in picked:
		if why=="" and not ALLOYS.has(out.get(name)):why="%s is not one of the four alloys: %s"%[name,out.get(name)]
	if why!="":fail(id,"tones",why)
	else:picked.merge(out,true)

func pieces_from(city,hook:String,args:Array)->Array:
	var t:=trial(city,id,func(scratch):return callv(hook,[scratch]+args.duplicate(true)))
	var why:String=t.why
	if why=="" and not t.value is Array:why="must return a list of piece()"
	if why=="":
		for p in t.value:
			if not (p is Dictionary and p.get("at") is Vector3 and p.get("size") is Vector3 and p.get("mat") is String and typeof(p.get("yaw")) in [TYPE_FLOAT,TYPE_INT]):why="a list entry is not a piece()"
			elif not (p.at.is_finite() and p.size.is_finite() and is_finite(p.yaw) and p.size[p.size.min_axis_index()]>0.):why="a piece has a zero, negative or endless size"
			elif not t.scratch.mats.has(p.mat):why="unknown material "+p.mat
			if why!="":break
	if why!="":
		fail(id,hook,why)
		discard(t)
		return []
	var list:Array=t.value
	keep(city,id,t,false)
	return list

## Runs every hook of every building file once, before anything is drawn. A file that fails here
## is dropped, so its building is built exactly as today, whole.
static func vet_all(city,buildings:Array)->void:
	for b in buildings:
		var own=of(b.id)
		if own!=null:own.vet(city,b)

func vet(city,b:Dictionary)->void:
	var asked:=trial(city,id,func(_scratch):return default_props())
	discard(asked)
	if asked.why!="":fail(id,"default_props",asked.why)
	elif not asked.value is bool:fail(id,"default_props","must return true or false, not %s"%var_to_str(asked.value))
	else:keeps_props=asked.value
	if broken.has(id):return
	var cut:=trial(city,id,func(_scratch):return openings(b.duplicate(true)))
	discard(cut)
	if cut.why!="":fail(id,"openings",cut.why)
	elif not cut.value is Array:fail(id,"openings","must return a list of [x0,x1,y0,y1]")
	else:
		for h in cut.value:
			if not (h is Array and h.size()==4 and h[0]<h[1] and h[2]<h[3]):fail(id,"openings","bad row %s"%var_to_str(h))
		if not broken.has(id):holes=cut.value
	if broken.has(id):return
	var k:=int(b.s*997.)+int(b.m)
	var dir:=1. if int(b.s*100.)%2==0 else -1.
	var tones_:={"skin":city.BK_TONES[k%city.BK_TONES.size()],"alt":city.BK_TONES[(k+1+int(b.s*31.)%3)%city.BK_TONES.size()]}
	apply_tones(city,b,tones_)
	if broken.has(id):return
	var lobby_tone:={"lobby":city.BK_TONES[(k+4)%city.BK_TONES.size()]}
	apply_tones(city,b,lobby_tone)
	var sections:Array=city.bk_sections(b)
	var count:int=city.bk_count(b)
	for part in sections:
		var w:float=2.*part[2].x
		var d:float=2.*part[2].y
		var bottom:float=city.BK_LOBBY+(part[0]-1)*city.BK_PITCH
		var cap:float=city.BK_LOBBY+part[1]*city.BK_PITCH
		if broken.has(id):return
		discard_run(city,"dress",[b,{"index":part[0],"w":w,"d":d,"bottom":bottom,"cap":cap,"k":k+part[0]-1,"dir":dir,"skin":tones_.skin,"alt":tones_.alt}])
		if part[1]==count and not broken.has(id):discard_run(city,"crown",[b,{"w":w,"d":d,"cap":cap,"tip":city.bk_tip_height(b),"dir":dir,"k":k,"skin":tones_.skin,"alt":tones_.alt}])
	var hz:float=city.bk_hoist(b.d)
	if broken.has(id):return
	ground_pieces(city,b)
	if broken.has(id):return
	discard_run(city,"lobby",[b,{"ix":b.w*.5-city.BK_WALL,"iz":b.d*.5-city.BK_WALL,"hz":hz,"kind":city.bk_lobby_kind(b.style),"seed":k}])
	var entry:={"at":Vector3(b.x,0.,b.z),"outside":Vector3(b.approach.x,0.,b.approach.z),
		"inside":Vector3(b.x,0.,b.z)+city.rot(b.a)*Vector3(0,0,b.d*.5-2.4),"yaw":b.a,"half":Vector2(b.w,b.d)*.5,
		"hoist":hz,"count":count,"code":b.id,"style":b.style,"h":b.h,"tier":b.tier,"sections":sections,
		"pier":-1 if b.pier==null else ["SE","E","NE","NW","W","SW"].find(b.pier)}
	for level in range(1,count+1):
		if broken.has(id):return
		var half:Vector2=city.floor_extent(entry,level)
		upper_pieces(city,entry,level,half)
		if not broken.has(id):discard_run(city,"storey",[entry,level,half,city.landing_polygon(half,city.BK_CHAMFER)])

func discard_run(city,hook:String,args:Array)->void:
	var t:=trial(city,id,func(scratch):return callv(hook,[scratch]+args.duplicate(true)))
	if t.why!="":fail(id,hook,t.why)
	discard(t)

## Name of the shaft mesh for one width section: the shared one, or a copy with the front face cut
## round the file's opening. One opening per section. Unit sized like bk_shell, so the facade
## shader and the transform stay the same.
func shaft_mesh(city,w:float,d:float,bottom:float,cap:float)->String:
	for h in holes:
		if h[2]<=bottom or h[3]>=cap or absf(h[0])>w*.34 or absf(h[1])>w*.34:continue
		var key:="bk_shell_%s_%d"%[id,int(bottom)]
		if not city.meshes.has(key):city.meshes[key]=cut_prism(city,h[0]/w,h[1]/w,(h[2]-(bottom+cap)*.5)/(cap-bottom),(h[3]-(bottom+cap)*.5)/(cap-bottom))
		return key
	return "bk_shell"

## The open bk_prism with a rectangle left out of its +Z face. All values are unit coordinates.
static func cut_prism(city,x0:float,x1:float,y0:float,y1:float)->ArrayMesh:
	var c:float=city.BK_CHAMFER
	var plan:=[Vector2(-.5+c,-.5),Vector2(.5-c,-.5),Vector2(.5,-.5+c),Vector2(.5,.5-c),Vector2(.5-c,.5),Vector2(-.5+c,.5),Vector2(-.5,.5-c),Vector2(-.5,-.5+c)]
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_uv(Vector2(2.,0.))
	for i in 8:
		var a:Vector2=plan[i]
		var z:Vector2=plan[(i+1)%8]
		if i==4:
			for r in [[-.5+c,x0,-.5,.5],[x1,.5-c,-.5,.5],[x0,x1,-.5,y0],[x0,x1,y1,.5]]:
				city.add_face(t,[Vector3(r[1],r[2],.5),Vector3(r[0],r[2],.5),Vector3(r[0],r[3],.5),Vector3(r[1],r[3],.5)],Vector3.BACK)
		else:
			var n:=Vector3(z.y-a.y,0.,a.x-z.x).normalized()
			city.add_face(t,[Vector3(a.x,-.5,a.y),Vector3(z.x,-.5,z.y),Vector3(z.x,.5,z.y),Vector3(a.x,.5,a.y)],n)
	t.index()
	return t.commit()

## near_rooms.gd stand-ins on the front face, less any real opening of this building on this floor.
static func clear_openings(key:String,level:int,floor_y:float,runs:Array)->Array:
	var own=of(key)
	if own==null:return runs
	for h in own.holes:
		if h[2]<floor_y or h[2]>=floor_y+6.3:continue
		var out:=[]
		for r in runs:
			if minf(r.y,h[0]-.4)-r.x>.25:out.append(Vector2(r.x,minf(r.y,h[0]-.4)))
			if r.y-maxf(r.x,h[1]+.4)>.25:out.append(Vector2(maxf(r.x,h[1]+.4),r.y))
		runs=out
	return runs

# ---- hooks. A bool hook returns true when it has drawn the part itself; false keeps the original.

## Change the alloys. t = {"skin","alt","lobby"}, each one of bk_titanium, bk_pewter, bk_patina, bk_bronze.
func tones(_b:Dictionary,_t:Dictionary)->void:pass

## Exterior armour of one width section. s = {index,w,d,bottom,cap,k,dir,skin,alt}
func dress(_city,_b:Dictionary,_s:Dictionary)->bool:return false

## Everything above the last deck. top = {w,d,cap,tip,dir,k,skin,alt}. Stay at or below `tip`.
func crown(_city,_b:Dictionary,_top:Dictionary)->bool:return false

## Lobby walls and ceiling. Floor, lift, shell and door stay. room = {ix,iz,hz,kind,seed}
func lobby(_city,_b:Dictionary,_room:Dictionary)->bool:return false

## Window walls of one upper floor. Floor, ceiling and lift stay. path = the eight floor corners.
func storey(_city,_entry:Dictionary,_level:int,_half:Vector2,_path:Array)->bool:return false

## A building with a file has none of the generic decoration (lobby wall bays and floor strips,
## upper-floor beams, floor lines and path markers). Return true to keep it. Lights and structure stay.
func default_props():return false

## Real openings in the front of the shaft: rows [x0,x1,y0,y1], building-local metres. The file
## must show a room behind each one and open its own storey wall at the same place.
func openings(_b:Dictionary)->Array:return []

# ---- rooms. Return a list of piece(); what you see is what you bump into (see solid()).
## Ground floor furniture and inner walls. Keep clear: the 3 m lane from door to lift, and the lift.
func ground(_city,_b:Dictionary)->Array:return []

## Inner walls, ledges and floor pattern of upper floor `level` (1 upwards). Keep the lift landing clear.
func floor_pieces(_city,_entry:Dictionary,_level:int,_half:Vector2)->Array:return []

## A box standing on the floor at (x,z): w wide, h high, d deep, its underside y above the floor.
static func piece(x:float,z:float,w:float,h:float,d:float,material:String,y:=0.,yaw:=0.)->Dictionary:
	return {"at":Vector3(x,y,z),"size":Vector3(w,h,d),"mat":material,"yaw":yaw}

## Anything between shin and head height is solid. Floor inlays and high overhead work are not.
static func solid(p:Dictionary)->bool:
	return p.at.y<2. and p.at.y+p.size.y>.15

static func draw(city,pieces:Array)->void:
	for p in pieces:city.box(p.at+Vector3.UP*p.size.y*.5,p.size,p.mat,p.yaw,1 if solid(p) else 0)

var memo:={}
func ground_pieces(city,b:Dictionary)->Array:
	if broken.has(id):return []
	if not memo.has(0):memo[0]=pieces_from(city,"ground",[b])
	return memo[0]
func upper_pieces(city,entry:Dictionary,level:int,half:Vector2)->Array:
	if broken.has(id):return []
	if not memo.has(level):memo[level]=pieces_from(city,"floor_pieces",[entry,level,half])
	return memo[level]

## True if a walker of this radius at building-local v touches a solid upper-floor piece.
func upper_hit(city,entry:Dictionary,level:int,half:Vector2,v:Vector3,radius:float)->bool:
	for p in upper_pieces(city,entry,level,half):
		if not solid(p):continue
		var d:=Vector2(v.x-p.at.x,v.z-p.at.z)
		var dx:=maxf(0.,absf(d.dot(Vector2(cos(p.yaw),-sin(p.yaw))))-p.size.x*.5)
		var dz:=maxf(0.,absf(d.dot(Vector2(sin(p.yaw),cos(p.yaw))))-p.size.z*.5)
		if dx*dx+dz*dz<radius*radius:return true
	return false

# ---- helpers. Names are prefixed with the building id so two files can never collide.

func mat(city,name:String,color:String,rough:=.5,metal:=0.)->String:
	var key="v_"+id+"_"+name
	if not city.mats.has(key):city.plain(key,color,rough,metal)
	return key

func lamp(city,name:String,color:String,energy:float)->String:
	var key="v_"+id+"_"+name
	if not city.mats.has(key):city.glow(key,color,energy)
	return key
