extends RefCounted
## Data quests have no filesystem or scripting capabilities. Optional companion
## scripts are local code, loaded only by an explicit command line switch.
const SAVE="user://journal-v1.json"
var books=[]
var index=0
var progress={}
var hooks={}
var tracking=""
var persistent=false

func register_book(book,places:Dictionary)->bool:
	if not book is Dictionary or book.get("version")!=1:return false
	for field in ["id","title","brief"]:
		if not book.get(field) is String or book[field].strip_edges()=="":return false
	if not book.id.is_valid_identifier() or book.id.length()>48 or book.title.length()>44 or book.brief.length()>164:return false
	if progress.has(book.id) or not book.get("steps") is Array or book.steps.size() not in range(1,65):return false
	for step in book.steps:
		if not step is Dictionary:return false
		for field in ["event","text"]:
			if not step.get(field) is String or step[field].strip_edges()=="" or step[field].length()>86:return false
		if step.has("room") and (not step.room is String or (step.room!="earth_command" and not places.has(step.room))):return false
	progress[book.id]=0
	books.append(book)
	return true

func setup(places:Dictionary,testing:bool):
	register_book(JSON.parse_string(FileAccess.get_file_as_string("res://data/homecoming.json")),places)
	persistent=not testing
	if testing:return
	var base=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	var trusted=OS.get_cmdline_user_args().has("--trusted-quests")
	for folder in [base.path_join("Quests"),"user://Quests"]:
		if not DirAccess.dir_exists_absolute(folder):continue
		for name in DirAccess.get_files_at(folder):
			if name.get_extension().to_lower()!="json":continue
			var path=folder.path_join(name)
			var f=FileAccess.open(path,FileAccess.READ)
			if not f or f.get_length()>65536:continue
			var book=JSON.parse_string(f.get_as_text())
			if not register_book(book,places):
				push_warning("Skipping invalid or duplicate quest "+path)
				continue
			var code=path.get_basename()+".gd"
			if trusted and FileAccess.file_exists(code):
				var hook=GDScript.new()
				hook.source_code=FileAccess.get_file_as_string(code)
				if hook.reload()==OK and hook.get_instance_base_type()=="RefCounted" and hook.can_instantiate():
					var obj=hook.new()
					if obj and obj.has_method("on_event"):hooks[book.id]=obj
	if not FileAccess.file_exists(SAVE):return
	var saved=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not saved is Dictionary:return
	for i in books.size():
		var book=books[i]
		var n=saved.get(book.id,0)
		if typeof(n) in [TYPE_FLOAT,TYPE_INT]:progress[book.id]=clampi(int(n),0,book.steps.size())
		if saved.get("@active")==book.id and progress[book.id]<book.steps.size():
			index=i
			tracking=book.id
			# A fresh session always starts in Star City. Redial to resume the delivery.
			if tracking=="homecoming" and progress[tracking]>=2:progress[tracking]=1

func save():
	if not persistent:return
	var state=progress.duplicate()
	state["@active"]=tracking
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(state))
	else:push_warning("Unable to save journal")
func current():
	for book in books:
		if book.id==tracking:return book
	return {}
func track():
	var book=books[index]
	if tracking==book.id:tracking=""
	else:
		tracking=book.id
		if progress[tracking]==book.steps.size():progress[tracking]=0
	save()
func event(tag:String,room:String)->String:
	if tracking=="":return ""
	var book=current()
	var step=book.steps[progress[tracking]]
	var allowed=true
	if hooks.has(tracking):allowed=hooks[tracking].on_event(tag,room,progress[tracking])!=false
	if not allowed or tag!=step.event or room!=step.get("room",room):return ""
	progress[tracking]+=1
	var n=progress[tracking]
	if n==book.steps.size():
		tracking=""
		save()
		return book.title+" complete"
	save()
	return book.steps[n].text
