extends RefCounted
## Room-specific silhouette pieces from data/chamber_forms.json, chamber-local. Visual only: no
## barriers, sites or lamps, so doors, walking, saves and interlocks are untouched.
static var table:Dictionary={}

static func v(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

static func build(city,id:String):
	if table.is_empty():table=JSON.parse_string(FileAccess.get_file_as_string("res://data/chamber_forms.json"))
	for p in table.get(id,[]):
		match p[0]:
			"box":city.box(v(p[1]),v(p[2]),p[3],p[4],int(p[5]))
			"beam":city.stick(v(p[1]),v(p[2]),p[3],p[4],p[5],int(p[6]),v(p[7]))
			"drum":city.taper(v(p[1]),p[2],p[3],p[4],p[5],int(p[6]))
