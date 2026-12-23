extends Control
## A player-authored report. No automatic upload, identifiers, crash dumps or email address.
var editor=TextEdit.new()
var category=0
var notes=["",""]
var status=""
var context=""
var previous=""
const TYPES=["Bug report","Feature request"]
const HINTS=["What happened? What did you expect? How can we repeat it?","What would you like to do? Where would it help?"]
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(editor)
	editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	editor.add_theme_font_override("font",preload("res://assets/ui.tres"))
	editor.add_theme_font_size_override("font_size",23)
	editor.add_theme_color_override("font_color",Color("e4f5ff"))
	editor.add_theme_color_override("font_placeholder_color",Color("9fbcd1"))
	editor.add_theme_color_override("caret_color",Color("ffca7f"))
	var panel=StyleBoxFlat.new()
	panel.bg_color=Color("0b2335")
	panel.border_color=Color("38708c")
	panel.set_border_width_all(1)
	panel.set_content_margin_all(17.)
	editor.add_theme_stylebox_override("normal",panel)
	editor.add_theme_stylebox_override("focus",panel)
	editor.set_anchors_preset(Control.PRESET_CENTER)
	editor.offset_left=-450
	editor.offset_right=450
	editor.offset_top=-91
	editor.offset_bottom=99
	editor.text_changed.connect(func():status="")
	hide()

func enter(game):
	previous=game.overlay
	var room=game.map_title(game.closest_room())
	var stop=game.service_stop(game.feet)
	if stop>=0:room="East stair" if game.in_crossing(game.feet-game.T_GROUND) else game.COMMAND_STOPS[stop]
	if game.active_shell!="":room="Tower %03d / %s"%[1+int(game.active_shell.get_slice("_",1)),game.storey_name(game.tower_level)]
	if game.away:room="Earth Command"
	var at=game.cam.position if game.tour_far else game.feet
	context="%s  /  %s  /  %s  /  %.1f, %.1f, %.1f"%[ProjectSettings.get_setting("application/config/version","dev"),room,"Night" if game.is_dim else "Day",at.x,at.y,at.z]
	game.open_overlay("feedback")
	show()
	select_kind(category)

func select_kind(index:int):
	notes[category]=editor.text
	category=index
	editor.text=notes[index]
	editor.placeholder_text=HINTS[index]
	status=""
	editor.grab_focus()
	editor.set_caret_line(editor.get_line_count()-1)
	editor.set_caret_column(editor.get_line(editor.get_caret_line()).length())

func report_text()->String:
	return "%s / %s\n%s\n\n%s"%[ProjectSettings.get_setting("application/config/name"),TYPES[category],context,editor.text.strip_edges()]

func draft_url()->String:
	var subject="%s / %s"%[ProjectSettings.get_setting("application/config/name"),TYPES[category]]
	return "mailto:?subject="+subject.uri_encode()+"&body="+report_text().uri_encode()

func save_report(folder:String)->String:
	var path=folder.path_join("City-report-"+Time.get_datetime_string_from_system().replace(":","-")+"-"+str(Time.get_ticks_msec())+".txt")
	if FileAccess.file_exists(path):return ""
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:return ""
	f.store_string(report_text()+"\n")
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return path if ok else ""

func act(game,tag:String):
	if tag=="close":
		editor.release_focus()
		hide()
		game.open_overlay(previous)
		return
	if tag in ["bug","feature"]:
		select_kind(0 if tag=="bug" else 1)
		return
	if editor.text.strip_edges()=="":
		status="Write a few details first."
		return
	if tag=="copyreport":
		DisplayServer.clipboard_set(report_text())
		status="Copied. Paste it into a message to the person who shared the build."
	elif tag=="savereport":
		var path=save_report(OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS))
		status="Saved in Downloads / "+path.get_file() if path!="" else "Could not save to Downloads. Use Copy instead."
	elif tag=="emailreport":
		if draft_url().length()>1900:
			status="Too long for an email link. Copy your report into an email instead."
		elif OS.shell_open(draft_url())==OK:
			status="Choose the recipient in your mail app. If it did not open, use Copy."
		else:status="No email app found. Use Copy or Save instead."

func draw_form(hud):
	var p=hud.shell("Feedback","BUILD   /   LOCATION   /   LIGHTING   /   POSITION",1000,650)
	var x=p.x+50
	hud.word(context,x,p.y+148,19,hud.BLUE,hud.MONO)
	hud.action(Rect2(x,p.y+170,230,46),"bug","Report a bug",category==0)
	hud.action(Rect2(x+244,p.y+170,251,46),"feature","Request a feature",category==1)
	hud.word("Only the details above and your message are included. No logs or screenshots.",x,p.y+462,20,hud.PAPER)
	hud.word("Send it to the person who shared this preview. You choose the recipient.",x,p.y+492,20,hud.PAPER)
	hud.action(Rect2(x,p.y+516,267,55),"copyreport","Copy report",true,21)
	hud.action(Rect2(x+285,p.y+516,280,55),"savereport","Save to Downloads",false,21)
	hud.action(Rect2(x+583,p.y+516,317,55),"emailreport","Open email draft",false,21)
	hud.word(status,x,p.y+611,20,hud.GOLD)

