extends RefCounted
## Shared upper-mass loader for skyline shells (contract: CONTRACT.md). Geometry only, no barriers.
const FILES=["res://data/profiles_core.json","res://data/profiles_piers.json"]
static var table:Dictionary={}
static var loaded:=false

## Draws the profile for this shell in place of the standard crown. False = keep the original.
static func build(city,id:String,w:float,d:float,cap:float,tip:float,skin:String,alt:String)->bool:
	if not loaded:
		loaded=true
		for f in FILES:
			if FileAccess.file_exists(f):table.merge(JSON.parse_string(FileAccess.get_file_as_string(f)))
	var base=cap+.2 # top of the deck rim already drawn by bk_shaft
	if not table.has(id) or tip-base<.8:return false
	if id=="shell_027":
		preload("res://scripts/annex027.gd").draw(city,w,d,base,tip,skin,alt)
		return true
	for p in table[id].parts:
		var y0=lerpf(base,tip,p[3])
		var y1=lerpf(base,tip,p[4])
		var mat:String=alt if p[7]=="alt" else skin
		# bronze coping on the top of each mass; it splits the height, so the envelope is unchanged
		var cope=.18 if y1-y0>.6 else 0.
		var layers=[[y0,y1-cope,mat]]
		if cope>0.:layers.append([y1-cope,y1,"bk_bronze"])
		for l in layers:
			var at=Vector3(p[1]*w,(l[0]+l[1])*.5,p[2]*d)
			var size=Vector3(p[5]*w,l[1]-l[0],p[6]*d)
			if p[0]=="oct":city.shape("bk_oct",at,size,l[2],0.,1)
			else:city.box(at,size,l[2])
	for k in table[id].get("ribs",[]):ribs(city,table[id].parts[int(k)],w,d,base,tip)
	for a in table[id].get("aerials",[]):
		var p=table[id].parts[int(a[0])]
		var foot=lerpf(base,tip,p[4])
		# never higher than the shortest aerial the replaced crown could have carried
		var head=tip+minf((tip-cap)*.886,tip*.21)*.42*float(a[3])
		var x=float(a[1])*w
		var z=float(a[2])*d
		city.box(Vector3(x,(foot+head)*.5,z),Vector3(.24,head-foot,.24),"steel",0.,0)
		city.box(Vector3(x,lerpf(foot,head,.82),z),Vector3(.55,.3,.55),"bk_edge",0.,0)
		city.box(Vector3(x,lerpf(foot,head,.6),z),Vector3(1.3,.12,.12),"bk_bronze",0.,0)
	return true

## Bronze buttress ribs standing 12 cm proud of the two longer faces of one part.
static func ribs(city,p:Array,w:float,d:float,base:float,tip:float):
	var y0=lerpf(base,tip,p[3])
	var y1=lerpf(base,tip,p[4])-.18
	var along_x=float(p[5])*w>=float(p[6])*d
	var length=float(p[5])*w if along_x else float(p[6])*d
	var half=(float(p[6])*d if along_x else float(p[5])*w)*.5
	if length<4. or y1-y0<3. or p[0]=="oct":return
	for u in [-.3,0.,.3]:
		for side in [-1.,1.]:
			var along=u*length
			var out=side*(half+.06)
			var at=Vector3(p[1]*w+(along if along_x else out),(y0+y1)*.5,p[2]*d+(out if along_x else along))
			city.box(at,Vector3(.34 if along_x else .12,y1-y0,.12 if along_x else .34),"bk_bronze",0.,0)
