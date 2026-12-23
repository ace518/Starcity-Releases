extends Control
const Naming=preload("res://scripts/naming.gd")
const TITLE=preload("res://assets/display.tres")
const LABEL=preload("res://assets/ui.tres")
const MONO=preload("res://assets/mono.tres")
const WHITE=Color("f0f7fa")
const PAPER=Color("d0e7ed")
const BLUE=Color("71dafa")
const LIGHT=Color("c3f4ff")
const GOLD=Color("f5ca89")
const DARK=Color("061421")
const SLATE=Color("0b2435")
const DIM=Color("84a6b4")
const GRID=Color("285465")
const AQUA=Color("91f1d1")
const TOAST=Color(.013,.046,.081,.878)
const LENS=Color(.009,.027,.045,.963)
const SHORT={"transfer":"Concourse","gate_lift":"Gate lift","med":"Infirmary","archive":"Archives","gate":"Navigation","transit":"Transporter","core":"Power core","control":"Control","west":"Quarters","east":"Utilities","plaza":"Spire plaza","rise":"Crown lift","drop":"Fathom lift","drop_lower":"City lift","command":"Command","storage":"Storage","reef":"Reef lab","sky":"Observatory","rise_top":"City lift"}
const SENSOR_LABEL=["OUTPUT","CRYSTALS","SHIELD","GATE","REACTOR"]
const DIRECTIONS=["N","NE","E","SE","S","SW","W","NW"]
var game
var zones=[]
var pointer=Vector2(-5,-5)
var loading_progress=0.
var loading_caption="Connecting to the city"
var w=1600.
var h=900.
var center=Vector2(800,450)
var rng=RandomNumberGenerator.new()
var dust=[]
var clock=0.

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rng.seed=637
	for i in 290:
		dust.append(Vector3(rng.randf(),rng.randf(),rng.randf_range(.17,1.76)))
func vec(x:float,y:float)->Vector2:return Vector2(x,y)
func line(p:Vector2,q:Vector2,c:Color,wid=1.):
	draw_line(p,q,c,wid,true)
func arc(p:Vector2,r:float,c:Color,wid=1.,u=.0,v=TAU):
	draw_arc(p,r,u,v,100,c,wid,true)
func rect(r:Rect2,c:Color):draw_rect(r,c)
func word(s:String,x:float,y:float,sz:int,c=WHITE,f=LABEL,align=-1,shadow=false):
	var p=vec(x,y)
	if align>=0:p.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*(.5 if align==0 else 1.)
	if shadow:draw_string_outline(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color(.007,.019,.033,.89))
	draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func centerword(s:String,y:float,sz:int,c=WHITE,f=LABEL,shadow=false):
	word(s,w*.5,y,sz,c,f,0,shadow)
func diamond(p:Vector2,r:float,c:Color,solid=false,stretch=1.):
	var poly=PackedVector2Array([p-vec(0,r*stretch),p+vec(r,0),p+vec(0,r*stretch),p-vec(r,0),p-vec(0,r*stretch)])
	if solid:draw_colored_polygon(poly,c)
	else:draw_polyline(poly,c,1.65,true)
func filigree(p:Vector2,r:float,lit=false):
	var c=BLUE if lit else GOLD
	diamond(p,r,c,false,1.48)
	diamond(p,r*.47,BLUE if not lit else GOLD,true,1.42)
	for s in [-1.,1.]:
		line(p+vec(s*r*1.39,0),p+vec(s*r*.56,r*1.41),c,1.6)
		line(p+vec(s*r*1.39,0),p+vec(s*r*.56,-r*1.41),c,1.6)
		line(p+vec(s*r*1.36,0),p+vec(s*r*1.76,0),c,1.8)
func plaque(x,y,width,height,fill=TOAST,edge=GRID,cut=11.):
	var p=PackedVector2Array([vec(x+cut,y),vec(x+width,y),vec(x+width,y+height-cut),vec(x+width-cut,y+height),vec(x,y+height),vec(x,y+cut),vec(x+cut,y)])
	draw_colored_polygon(p,fill)
	draw_polyline(p,edge,1.32,true)
func action(at:Rect2,name_tag:String,s:String,selected=false,sz=19):
	var hot=at.has_point(pointer)
	var c=LIGHT if hot else (GOLD if selected else PAPER)
	plaque(at.position.x,at.position.y,at.size.x,at.size.y,Color("16475a") if hot or selected else SLATE,c if hot or selected else GRID,6.)
	word(s,at.get_center().x,at.get_center().y+sz*.34,sz,c,LABEL,0)
	zones.append([at,name_tag])
func detect(p:Vector2):
	for zone in zones:
		if zone[0].has_point(p):return zone[1]
	return ""
func _draw():
	if not is_instance_valid(game):return
	w=size.x
	h=size.y
	center=size*.5
	zones.clear()
	clock=Time.get_ticks_msec()*.001
	if not game.ready_to_walk:
		loading()
		return
	self_modulate.a=smoothstep(.0,.573,game.offer_input) if game.circling and game.overlay=="" and not game.tour_paused else 1.
	if game.labels_visible and game.overlay=="":
		if game.circling:
			if not game.guide_hidden:
				if game.controls_shown:soaring()
				draw_controls()
		else:
			if game.tour_kind!="":tour_panel()
			else:flight()
			draw_controls()
	if game.tour_fade>0. and game.overlay=="":rect(Rect2(0.,0.,w,h),Color(.012,.023,.048,game.tour_fade))
	if game.overlay!="":
		rect(Rect2(0,0,w,h),Color(.003,.012,.025,.61))
		match game.overlay:
			"journal":journal_panel()
			"guide":handbook()
			"feedback":game.feedback.draw_form(self)
			"map":deck_map()
			"transporter":station_dial()
			"storeys":tower_selector()
	if game.transit_flash>0.:rect(Rect2(0.,0.,w,h),Color(.57,.887,1.,game.transit_flash))
	if game.transfer_veil>0.:rect(Rect2(0.,0.,w,h),Color(.602,.935,1.,game.transfer_veil))
	if game.fade_cover>.0:rect(Rect2(0,0,w,h),Color(.012,.085,.13,game.fade_cover))
func soaring():
	var n=game.fly_track
	var title=game.map_title(n)
	if n=="terrace":title=game.product_name()
	if n=="sky":title="Central spire"
	var wide=maxf(387.,LABEL.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+109.)
	plaque(34.,34.,wide,88.,Color(.013,.034,.056,.79))
	var state="PAUSED" if game.tour_paused else "CONTINUOUS FLIGHT"
	word(state,56,65,15,BLUE,MONO)
	word("%.2f×"%game.fly_pace,wide+13,65,16,GOLD,MONO,1)
	word(title,56,101,26,WHITE)
	line(vec(56,117),vec(wide+12,117),GRID,1.8)
	line(vec(56,117),vec(56+(wide-44)*game.glide_clock/game.flyway.seconds,117),GOLD,1.9)
	if game.is_construction(n) and n!="terrace":word("Under construction",55.,149.,17,GOLD,LABEL,-1,true)
	if game.fps_on:word("%.0f FPS"%game.draw_fps,w-42,65,16,WHITE,MONO,1,true)
func tour_panel():
	var kind=game.tour_kind
	if kind=="free":
		plaque(34,32,291,79)
		word("FREE FLIGHT",52,59,16,BLUE,MONO)
		if game.flight_level>0:
			plaque(34,117,291,74)
			word("Tower %03d    /    %s"%[int(game.flight_shell.entry.code.right(3))+1,game.storey_name(game.flight_level)],52,144,20,WHITE)
			word("Under construction",52,173,17,GOLD,LABEL)
		word("%d m altitude    /    %d m/s"%[game.cam.position.y,game.free_velocity.length()],52,91,21,WHITE)
		if game.controls_shown:centerword("WASD    Fly        Space / Q    Up / down        Space x2    Land        Shift    Boost        Alt    Slow & cursor",h-99,19,PAPER,LABEL,true)
		if game.note_timeout>0.:
			centerword(game.message,h-173,23,GOLD,LABEL,true)
			centerword(game.message_detail,h-142,18,PAPER,LABEL,true)
		return
	var stop=game.current_stop()
	if stop.is_empty():return
	var moving=kind=="walk" and not game.tour_holding
	var left=45.
	var title=stop.title
	var head=game.programme_title().to_upper()
	var paused=game.tour_paused
	if paused:head="PAUSED    /    "+head
	var n=game.tour_list.size()
	var count="%02d   /   %02d"%[game.tour_idx+1,n]
	var wid=561.
	plaque(left,36,wid,89,Color(.013,.037,.057,.84))
	word(head,left+26,66,15,BLUE,MONO)
	word(count,left+wid-23,66,15,GOLD,MONO,1)
	word(("To " if moving else "")+title,left+25,102,25,WHITE)
	var duration=maxf(.1,stop.dwell)
	var px=left+24.
	var width=(wid-49.)/n
	for j in n:
		var at=vec(px+j*width,119.)
		var l=width-3.
		line(at,at+vec(l,0.),GRID,2.1)
		if j<=game.tour_idx:
			var part=1. if j<game.tour_idx else (.06 if moving else clampf(game.tour_elapsed/duration,.02,1.))
			line(at,at+vec(l*part,0.),GOLD,2.1)
	if not moving and game.is_construction(stop.id):
		word("Under construction",left+23.,152.,18,GOLD,LABEL,-1,true)
	if moving:
		var state=game.route_phase
		var dest=game.map_nodes[stop.id]
		var meters=game.feet.distance_to(dest.at)
		if game.riding!=null:state="Lift in transit"
		elif game.active_room in game.map_nodes:state=game.map_title(game.active_room)
		centerword(state+"    /    %d m to destination"%meters,h-94.,21,PAPER,LABEL,true)
	else:
		var message=stop.copy
		var sz=23
		while LABEL.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w-152 and sz>16:sz-=1
		centerword(message,h-97.,sz,WHITE,LABEL,true)
	if game.fps_on:word("%.0f FPS"%game.draw_fps,w-34,185,16,WHITE,MONO,1,true)
func draw_controls():
	var kind=game.tour_kind
	var shown=game.controls_shown
	var guided=kind in ["walk","cinema"]
	if not shown:
		action(Rect2(w-199,h-62,169,40),"controls","Show controls   F2",false,17)
		return
	var buttons=[]
	if game.circling:
		buttons=[["pace-","−    Slower",124],["tourpause","P    Resume" if game.tour_paused else "P    Pause",137],["pace+","+    Faster",115],["explore","E    Explore here",164],["daynight","F9    Day" if game.is_dim else "F9    Night",125],["chapters","F5    Chapters",159],["tourstop","Esc    End flight",162]]
	elif guided:
		buttons=[["tourback","‹   Previous",132],["tourpause","P    Resume" if game.tour_paused else "P    Pause",135],["tournext","Next   ›",112],["explore","E    Explore here",163],["daynight","F9    Day" if game.is_dim else "F9    Night",135],["tourstop","Esc    End tour",146]]
	elif kind=="free":
		buttons=[["explore","E    Land",128],["pace-","−",55],["pace+","+",55],["daynight","F9    Day" if game.is_dim else "F9    Night",132],["tourstop","Esc    Return",154]]
	elif game.touch_active:
		touch()
		action(Rect2(31.,h*.39+56,174,49),"journal","Journal",false,19)
		action(Rect2(31.,h*.39,174,49),"controls","Hide controls",false,19)
		return
	else:
		buttons=[["journal","J   Journal",117],["map","M   Travel",114],["tour","F6   Auto-tour",149],["tourfly","F7   Fly-through",159],["free","F8 / Space x2   Fly",190],["daynight","F9   Day" if game.is_dim else "F9   Night",114],["guide","Esc   Guide",124]]
	if game.can_see_apse():
		buttons.insert(0,["perch","B   Outlook",121])
		buttons.insert(1,["glass","K   Glass",104])
	if game.away:buttons=[["journal","J   Journal",117]]
	buttons.append(["controls","Hide controls   F2",171])
	var total=0.
	for b in buttons:total+=float(b[2])+9.
	var x=(w-total+9.)*.5
	if not guided:
		var desc="Hold Alt to click" if kind=="free" else "WASD   Move     Shift   Run     Space   Jump (x2 Fly)     E   Use     Alt   Cursor"
		var side=LABEL.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		if side+total<w-68.:
			x=(w-total-side-42.)*.5
			plaque(x,h-66,side+32.,45.,TOAST,GRID,7.)
			word(desc,x+16,h-38.,16,PAPER)
			x+=side+41.
	for b in buttons:
		action(Rect2(x,h-66,b[2],45),b[0],b[1],b[0]=="tourpause" or b[0]=="tour",18)
		x+=b[2]+9.
var hud_warmed=false
func loading():
	# Populate dynamic HUD glyphs once beneath the opaque loading screen.
	if OS.has_feature("web") and not hud_warmed:
		hud_warmed=true
		var letters="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 /.-•"
		# Cover quarter-pixel variants for distance counters and entry prompts.
		for j in 4:
			var x=10.+j*.25
			word("0123456789",x,36,17,AQUA,MONO)
			# Compass headings move across subpixel boundaries while turning.
			word("".join(DIRECTIONS),x,36,17,AQUA,MONO,-1,true)
			word("CONTINUOUS FLIGHT PAUSED",x,36,15,BLUE,MONO)
			word("0123456789.×",x,36,16,GOLD,MONO)
			word("− Slower P Resume Pause + Faster E Explore here F9 Day Night F5 Chapters Esc End flight",x,36,18,WHITE)
			word("Under construction",x,36,17,GOLD,LABEL,-1,true)
			word("0123456789.% TW",x,36,17,BLUE)
			word(letters.to_upper(),x,36,13,GOLD,MONO)
			word(letters,x,36,26,WHITE)
			word(letters,x,36,24,WHITE)
			word(letters,x,36,20,WHITE)
			word(letters,x,36,19,PAPER,LABEL,-1,true)
	rect(Rect2(0,0,w,h),DARK)
	var p=center-vec(0,78)
	for v in dust:
		draw_circle(vec(v.x*w,v.y*h),v.z,Color(.47,.84,.97,.27+.11*sin(v.y*63.+clock)))
	for j in 7:
		var r=j*15.+124.
		arc(p,r,Color(.051,.154,.213,.79),1.)
		var u=j*.897+.07
		arc(p,r,Color("345368"),2.,u,u+.65)
	arc(p,105,GRID,2.)
	arc(p,98,BLUE,2.,clock*.5,clock*.5+PI)
	arc(p,84,GOLD,1.7,-clock*.2,4.81-clock*.2)
	for i in 72:
		var tr=Vector2.from_angle(TAU*i/72.)
		line(p+tr*109,p+tr*(121 if i%6==0 else 113),GOLD if i%6==0 else DIM,1.75)
	filigree(p,32.)
	centerword(" ".join(game.product_name().to_upper().split("")),center.y+135,53,WHITE,TITLE)
	centerword("T H E    F I R S T    E X P E D I T I O N",center.y+174,16,GOLD,MONO)
	var bar=vec(w*.5-244,h-129.)
	line(bar,bar+vec(488,0),GRID,2.)
	line(bar,bar+vec(488.*loading_progress,0),BLUE,2.)
	diamond(bar+vec(488.*loading_progress,0),4.,WHITE,true)
	word(loading_caption,bar.x,h-92.,20,PAPER)
	word("%02d %%"%roundi(loading_progress*100),bar.x+488,h-92.,16,BLUE,MONO,1)
func compass():
	var mid=w*.5
	var degs=fposmod(-rad_to_deg(game.yaw),360.)
	for j in range(-9,10):
		var value=floori(degs/5.)*5+j*5
		var x=(value-degs)*3.097
		if absf(x)>129:continue
		var c=Color(.84,.96,1.,1.-smoothstep(86.,136.,absf(x)))
		if posmod(value,45)==0:
			word(DIRECTIONS[posmod(int(value/45),8)],mid+x,43,17,c,MONO,0,true)
		else:
			var span=10. if value%15==0 else 5.
			line(vec(mid+x,36),vec(mid+x,36+span),Color(0.,.071,.093,.72),3.)
			line(vec(mid+x,36),vec(mid+x,36+span),c,1.37)
	diamond(vec(mid,53),3.5,GOLD,true)
func flight():
	var v=game.metrics()
	var main=game.active_room
	var caption="Connecting gallery"
	if main in game.map_nodes:caption=game.map_nodes[main].title
	if game.riding!=null:caption="Lift in transit"
	var deck="CITY DECK" if game.feet.y>-7 else "FATHOM BASE"
	if game.feet.y>23.:deck="CROWN"
	if game.map_nodes.get(main,{}).get("pier",-1)>=0:
		var i=game.map_nodes[main].pier
		deck=game.PIER_IDS[i].to_upper()+"  /  "+game.PIER_TITLE[i].to_upper()+("  /  UPPER" if game.feet.y>23. else "")
	if game.can_see_apse():
		if game.on_porch(game.feet):caption="Sea balcony"
		if game.perch:caption=["Down the spire","Through the glass","Upper overlook"][game.perch-1]
		deck="GATE ROOM   /   B  VIEW   K  GLASS"
	if game.away:
		caption="Earth Command"
		deck="EARTH   /   LEVEL 28"
	var service=game.service_stop(game.feet) if game.riding==null else -1
	if service>=0:
		deck="COMMAND TOWER"
		caption="East stair" if game.in_crossing(game.feet-game.T_GROUND) else game.stop_name(service)
	var unfinished=game.active_shell!=""
	if unfinished:
		var entry=game.shell_entries[game.active_shell]
		deck="SPIRE PRECINCT" if entry.pier<0 else game.PIER_NAMES[entry.pier].to_upper()+" PIER"
		caption="Tower %03d    /    %s"%[1+int(game.active_shell.get_slice("_",1)),game.storey_name(game.tower_level)]
		if game.riding!=null:caption="Lift to "+game.riding.to_title
	if game.aerial:
		deck="CONTROL CHAIR   /   LIVE"
		caption="City overview"
	var label_width=maxf(267.,82.+LABEL.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x)
	plaque(33,30,label_width,74)
	filigree(vec(66,67),10.4)
	word(deck,94,56,13,GOLD,MONO)
	word(caption,94,85,26,WHITE)
	if (service>=0 or unfinished or game.is_construction(main)) and not game.aerial:
		word("Under construction",38.,244. if game.room_time>0. and not game.touch_active else 133.,18,GOLD,LABEL,-1,true)
	if game.room_time>0. and main in game.map_nodes and not game.aerial and not game.touch_active:
		var wid=475.
		plaque(33,112,wid,71)
		for j in 5:
			var x=48.+j*92.
			word(SENSOR_LABEL[j],x,137,12,DIM,MONO)
			word(v[j],x,162,17,BLUE if j!=3 else GOLD,LABEL)
		word(("Board the lift to explore %d upper floors"%game.tower_unit.count if game.tower_level==0 and not game.tower_unit.is_empty() else "Unassigned floor   /   Use the lift to return") if unfinished else ("Return to the lift to select another deck" if service>=0 else game.map_nodes[main].blurb),38,213,19,PAPER,LABEL,-1,true)
	if game.seat_phase=="" and game.riding==null:compass()
	if game.controls_shown and not game.touch_active and game.seat_phase=="" and not game.aerial and game.guide_visible:
		var stop=game.nearby_station()
		if not stop.is_empty():
			var delta=stop.entry-game.feet
			var angle=atan2(delta.x,-delta.z)+game.yaw-PI*.5
			var middle=vec(w-319,184)
			plaque(w-345.,161.,312.,46.)
			var tip=Vector2.from_angle(angle)
			draw_colored_polygon(PackedVector2Array([middle+tip*12.,middle+tip.rotated(2.38)*9.,middle-tip*3.,middle+tip.rotated(-2.38)*9.]),AQUA)
			word("TRANSPORTER    %d m"%roundi(delta.length()) if game.focus.get("tag","")!="beam" else "E   /   TRANSPORTER",w-290,190,17,AQUA,MONO)
	if game.journal.tracking!="":
		var book=game.journal.current()
		var objective=book.steps[game.journal.progress[book.id]].text
		plaque(w-407.,31.,374.,115.)
		word("J    /    "+book.title,w-384.,62.,17,GOLD)
		draw_multiline_string(LABEL,vec(w-384.,91.),objective,HORIZONTAL_ALIGNMENT_LEFT,336.,18,3,PAPER)
	elif game.guide_visible and not game.aerial and game.riding==null and not game.away:
		var s=game.objective()
		if s!="" and game.gate_phase!="dial":
			var pos=game.navigation_point()
			var d=pos-game.feet
			var a=atan2(d.x,-d.z)+game.yaw
			var x=w-367
			plaque(x,31.,334,72.)
			var mid=vec(x+35,67)
			arc(mid,18.,GRID,1.5)
			var v1=Vector2.from_angle(a-PI*.5)
			draw_colored_polygon(PackedVector2Array([mid+v1*13.,mid+v1.rotated(2.36)*11.,mid-v1*3.,mid+v1.rotated(-2.36)*11.]),GOLD)
			var hop=SHORT.get(game.goal(),"%d M"%game.feet.distance_to(game.map_nodes[game.goal()].at))
			word("ROUTE   /   "+hop.to_upper(),x+68,58,13,BLUE,MONO)
			word(s if game.route_label=="" else game.route_label,x+68,85,20,WHITE)
	if game.seat_phase=="" and game.riding==null:
		var lit=not game.focus.is_empty()
		arc(center,6.7 if lit else 3.1,Color(.013,.07,.1,.81),3.)
		arc(center,6.7 if lit else 3.1,LIGHT,1.42)
		if lit:
			arc(center,13.9,BLUE,1.9,.49,PI-.49)
			arc(center,13.9,BLUE,1.9,PI+.49,TAU-.49)
		if game.zoomed:
			var r=minf(w,h)*.293
			var lens_ink=Color(.49,.886,.98,.691)
			arc(center,r,lens_ink,1.47)
			for tick in 48:
				var ray=Vector2.UP.rotated(tick*TAU/48.)
				var span=17. if tick%12==0 else (9. if tick%3==0 else 4.)
				line(center+ray*(r-span),center+ray*(r+2.),lens_ink,1.7 if tick%12==0 else 1.1)
			word("3.3×" if game.optics.is_empty() else "5×",center.x+r*.755,center.y+r*.789,20,GOLD,MONO,-1,true)
	if game.in_command_car() and game.overlay=="" and not game.assisted:
		for i in 4:
			var index=game.COMMAND_KEYS[i]
			var pos=vec(w*.5-393.+i*198.,h-288.)
			var label=str(i+1)+"   "+game.COMMAND_STOPS[index]
			if index==game.t_lift.stopped:
				plaque(pos.x,pos.y,192.,47.,SLATE,BLUE,6.)
				word(label,pos.x+96.,pos.y+31.,19,BLUE,LABEL,0)
			else:action(Rect2(pos,vec(192.,47.)),"commandstop"+str(index),label,true,19)
		if not game.spire.is_empty():
			var y=h-343.
			var x=w*.5-393.
			action(Rect2(vec(x,y),vec(90.,47.)),"spirestep-10","-10",true,19)
			action(Rect2(vec(x+96.,y),vec(110.,47.)),"spirestep-1","6  Up",true,19)
			action(Rect2(vec(x+212.,y),vec(362.,47.)),"spirego","7   Go to "+game.stop_name(4+game.spire_pick),true,19)
			action(Rect2(vec(x+580.,y),vec(110.,47.)),"spirestep1","5  Down",true,19)
			action(Rect2(vec(x+696.,y),vec(90.,47.)),"spirestep10","+10",true,19)
	var hint=game.interact_label()
	if game.riding!=null:
		hint=""
		plaque(w*.5-173,h-134,346,75)
		var dst=game.riding.to_title if game.riding.stopped==0 else game.riding.from_title
		if game.riding.get("tower",false):dst=game.stop_name(game.riding.arrival)
		centerword(dst,h-99,25,WHITE)
		var a=vec(w*.5-148,h-78)
		line(a,a+vec(296,0),GRID,2.)
		line(a,a+vec(296.*game.riding.time/game.riding.duration,0),BLUE,2.8)
	elif hint!="":
		var span=maxf(LABEL.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+107.,254.)
		var x=(w-span)*.5
		plaque(x,h-140,span,58,TOAST,BLUE)
		action(Rect2(x+13,h-130,46,37),"act","E",true,20)
		word(hint,x+76,h-103,24,WHITE)
	if game.gate_phase in ["dial","forming","open"] and game.feet.distance_to(game.GATE_POINT)<20.:
		plaque(w*.5-175,68,350,80)
		var title="CONNECTING"
		if game.gate_phase=="open":title="LOCKED"
		if game.gate_phase=="dial":title="DIALING"
		centerword("%s    /    %s"%[title,game.gate_address()],96,16,GOLD,MONO)
		for i in game.address_length:
			var p=vec(w*.5+(i-(game.address_length-1)*.5)*37,122)
			for s in [-1.,1.]:
				line(p+vec(s*9,-6),p+vec(0,7),BLUE if i<game.lock_count else GRID,4.6)
	if game.note_timeout>0.:
		centerword(game.message,h-218.,29,GOLD,LABEL,true)
		centerword(game.message_detail,h-191.,20,WHITE,LABEL,true)
	if game.assisted and game.riding==null:
		var line1="Auto-walk paused" if game.walk_pause else "Auto-walk   /   "+game.map_title(game.assisted_goal)
		centerword(line1,h-113.,19,LIGHT,LABEL,true)
		centerword("P    Pause or resume      •      WASD    Take over",h-87.,15,PAPER,LABEL,true)
	if game.stride_index>0:
		word("SPEED   ×%d"%game.STRIDE_MULTIPLIER[game.stride_index],36,h-68,15,GOLD,MONO,-1,true)
	if game.fps_on:word("%.0f FPS"%game.draw_fps,w-34,143,16,WHITE,MONO,1,true)
func touch():
	var p=vec(155,h-164)
	draw_circle(p,99.,Color(.023,.083,.113,.52))
	arc(p,99.,BLUE,1.8)
	arc(p,71.,GRID,1.4)
	draw_circle(p+game.move_stick*71.,28.,LIGHT)
	action(Rect2(w-210,h-239,158,53),"jump","JUMP")
	if game.can_see_apse():
		action(Rect2(31,h*.39+118,174,49),"perch","Outlook")
		action(Rect2(31,h*.39+174,174,49),"glass","Glass")
	action(Rect2(w-210,h-177,158,88),"act","USE",true,25)
	action(Rect2(w-210,h-77,158,54),"run","RUN",game.run_toggle)
	action(Rect2(w-185,h*.41,145,53),"map","DECK MAP")
	action(Rect2(w-185,h*.41+64,145,53),"guide","GUIDE")
	action(Rect2(w-185,h*.41+128,145,53),"takeover","STOP" if game.assisted else "AUTO-WALK")
	action(Rect2(w-185,h*.41-62,69,51),"pace-","−",false,24)
	action(Rect2(w-110,h*.41-62,69,51),"pace+","+",false,24)

func shell(header:String,subtitle:String,width=1110.,height=688.):
	var p=center-vec(width,height)*.5
	plaque(p.x,p.y,width,height,LENS,GRID,19.)
	filigree(p+vec(55,55),14.)
	word(header,p.x+98,p.y+58,35,WHITE,TITLE)
	word(subtitle,p.x+99,p.y+86,15,BLUE,MONO)
	action(Rect2(p.x+width-156,p.y+34,121,43),"close","CLOSE    ESC",false,17)
	line(p+vec(34,109),p+vec(width-34,109),GRID,1.4)
	line(p+vec(34,109),p+vec(168,109),GOLD,2.1)
	return p
func journal_panel():
	var logbook=game.journal
	var book=logbook.books[logbook.index]
	var n=logbook.progress[book.id]
	var total=book.steps.size()
	var active=book.id==logbook.tracking
	var p=shell("Mission journal","EXPEDITION    /    %02d OF %02d"%[logbook.index+1,logbook.books.size()],912.,554.)
	word(book.title,p.x+49,p.y+163,29,GOLD)
	draw_multiline_string(LABEL,p+vec(49,205),book.brief,HORIZONTAL_ALIGNMENT_LEFT,810.,21,3,PAPER)
	line(p+vec(49,289),p+vec(859,289),GRID,1.)
	word("COMPLETE" if n==total else "OBJECTIVE    /    %02d OF %02d"%[n+1,total],p.x+49,p.y+329,16,BLUE,MONO)
	draw_multiline_string(LABEL,p+vec(49,371),"Mission complete. Replay to start again." if n==total else book.steps[n].text,HORIZONTAL_ALIGNMENT_LEFT,810.,23,3,WHITE)
	if logbook.books.size()>1:
		action(Rect2(p.x+48,p.y+465,86,48),"previous_book","‹",false,28)
		action(Rect2(p.x+145,p.y+465,86,48),"next_book","›",false,28)
	if game.away or game.gate_phase!="idle":
		word("Return to the mission    /    J",p.x+361,p.y+495,19,BLUE)
	else:
		if active and (book.steps[n].has("room") or book.steps[n].event=="dial"):
			action(Rect2(p.x+337,p.y+465,245,48),"quest_walk","G    Auto-walk",false,19)
		var label="Pause" if active else ("Replay" if n==total else ("Resume" if n>0 else "Start"))
		action(Rect2(p.x+601,p.y+465,256,48),"track","Enter    "+label,true,19)
func tower_selector():
	var entry=game.tower_unit
	if entry.is_empty():return
	var highest=int(entry.count)
	var current=game.tower_level
	var pick=clampi(game.tower_selection,0,highest)
	var count=highest+1
	var cols=8
	var rows=ceili(float(count)/cols)
	var box_h=371.+rows*64.
	var p=shell("Tower lift","TOWER %03d    /    %s    /    UNDER CONSTRUCTION"%[int(entry.code.right(3))+1,game.storey_name(current).to_upper()],890.,box_h)
	word("Select a floor",p.x+41,p.y+159,25,WHITE,LABEL)
	word("%d UPPER FLOORS"%highest,p.x+849,p.y+157,16,GOLD,MONO,1)
	for j in count:
		var x=p.x+42+(j%cols)*102.
		var y=p.y+185+floori(float(j)/cols)*64.
		action(Rect2(x,y,92.,51.),"floor"+str(j),"Lobby" if j==0 else "%02d"%j,pick==j,21)
		if current==j:line(vec(x+21.,y+44.),vec(x+71.,y+44.),AQUA,2.2)
	var y=p.y+box_h-148.
	word(game.storey_name(pick),p.x+43,y+32,29,WHITE,LABEL)
	word("CITY DECK" if pick==0 else "%0.1f M ABOVE DECK"%game.storey_height(pick),p.x+44,y+63,17,BLUE,MONO)
	action(Rect2(p.x+606,y,237,65),"ridefloor","Stay here" if current==pick else "Travel    E",true,21)
	word("Arrows select     /     Enter to travel     /     Esc closes the panel",p.x+43,y+115,17,PAPER,LABEL)

func station_dial():
	var p=shell("Transporter","CURRENT STATION   /   "+game.stations[game.origin_station].name.to_upper(),1180.,782.)
	var dial=p+vec(334.,435.)
	rect(Rect2(p+vec(36.,136.),vec(610.,601.)),Color("020510"))
	var t=game.target_station
	var coast=game.top_rings
	for j in range(coast.size()-1):
		var path=PackedVector2Array()
		for q in coast[j]:path.append(dial+q*.3454)
		path.append(path[0])
		if j==0:draw_colored_polygon(path,Color("0c172c"))
		draw_polyline(path,Color("2a5d83"),4.,true)
		draw_polyline(path,Color("d4e5ff"),1.33,true)
	terrace_outline(Rect2(p+vec(36.,136.),vec(610.,601.)),dial,Vector2.ZERO,.3454,0.)
	for j in 6:
		var a=game.sector_angle(j)
		var b=Vector2(sin(a),cos(a))
		var c=Vector2(b.y,-b.x)
		for s in [1.,-1.]:
			line(dial+b*33.+c*s*6.,dial+b*205.+c*s*6.,Color("557199"),1.)
		for n in 7:
			var q=dial+b*(83.+n*24.)+c*(8.+(n*7)%16)*(1 if n%2 else -1)
			draw_circle(q,2.7,Color("96c7ff"))
			line(q,q+c*7.5,Color("5b9adc"),1.)
	word("SELECT A DESTINATION",p.x+701,p.y+170,17,GOLD,MONO)
	for j in game.stations.size():
		var s=game.stations[j]
		var q=dial if j==0 else dial+game.xx(s.at)*.3454
		if j>=7:
			# The command tower and ground concourse overlap in plan.
			q=dial+vec(57.*(1 if j==7 else -1),-37.)
			line(dial,q,DIM,1.4)
		var rect_hit=Rect2(q-vec(25.,25.),vec(50,50))
		var entry=Rect2(p.x+696,p.y+180+47*j,421.,42.)
		var hot=rect_hit.has_point(pointer) or entry.has_point(pointer)
		var col=AQUA if j==game.origin_station else (GOLD if j==t or hot else Color("ff574e"))
		for k in 3:draw_circle(q,13.+k*4.,Color(col,.12-.028*k))
		draw_circle(q,7.8,col)
		draw_circle(q,3.3,WHITE)
		if j==t or hot:arc(q,16.+1.3*sin(clock*3.),col,2.)
		word(str(j+1),q.x+18,q.y-13,17,WHITE,MONO,-1,true)
		if j==t or hot:plaque(entry.position.x,entry.position.y,421.,42.,SLATE,col,6.)
		word("%02d"%(j+1),entry.position.x+18,entry.position.y+30,16,col,MONO)
		word(s.name,entry.position.x+75,entry.position.y+31,22,col if j==t else PAPER)
		if j==game.origin_station:word("HERE",entry.end.x-13,entry.position.y+29,14,AQUA,MONO,1)
		else:
			zones.append([rect_hit,"station"+str(j)])
			zones.append([entry,"station"+str(j)])
	word("Arrows or 1–9 to select a station",p.x+702,p.y+624,18,PAPER)
	action(Rect2(p.x+695,p.y+658,423,59),"travelstation","Enter    /    Travel to "+game.stations[t].name,true,21)
func handbook():
	var p=shell("Field guide","EXPEDITION  /  PERSONAL SETTINGS",1100,816)
	action(Rect2(p.x+535,p.y+33,385,46),"feedback","F4   Report a bug / Request a feature",false,19)
	var x=p.x+49
	var y=p.y+161.
	word("ON FOOT",x,y,17,GOLD,MONO)
	var rows=[["W A S D","Walk"],["CLICK   /   MOUSE" if OS.has_feature("web") else "MOUSE   /   ARROWS","Look around"],["SHIFT   /   SPACE","Run   /   Jump"],["SPACE   TWICE","Fly   /   Land"],["E   /   CLICK","Use a control or exit"],["M","Choose a destination"],["V   /   C","Camera   /   change crew"],["H   /   F2","Hide display   /   controls"],["F3   /   F11","Frame rate   /   Fullscreen"],["F12","Save a clean photograph"]]
	for j in rows.size():
		var yi=y+48+j*37
		word(rows[j][0],x,yi,17,BLUE,MONO)
		word(rows[j][1],x+207,yi,20,PAPER)
	line(p+vec(503,143),p+vec(503,534),GRID)
	word("OPTIONS",x+495,y,17,GOLD,MONO)
	var keys=["Quality","Look speed","Head movement","Audio","Touch controls","Lighting"]
	var val=[game.GUIDE_QUALITY[game.quality],"%d %%"%roundi(game.sensitivity/.00208*100.),"Off" if game.no_bob else "On","Off" if game.sound.mute else "On","On" if game.touch_active else "Off","Night" if game.is_dim else "Day"]
	for j in keys.size():
		var yi=y+48+j*54
		word(keys[j],x+496,yi,21,PAPER)
		action(Rect2(x+690,yi-30,200,42),"option"+str(j),val[j],game.options_index==j,20)
	word("Up / down to select     •     Left / right to adjust",x+495,y+375,17,DIM)
	line(p+vec(36,561),p+vec(1064,561),GRID)
	action(Rect2(x,p.y+586,289,49),"tour","F6   Auto-tour",true,19)
	action(Rect2(x+302,p.y+586,216,49),"tourpiers","Six piers by foot",false,19)
	action(Rect2(x+532,p.y+586,217,49),"tourquiet","Quiet places",false,19)
	action(Rect2(x+763,p.y+586,237,49),"tourfly","F7   Fly-through",false,19)
	action(Rect2(x,p.y+646,204,46),"free","F8   Free flight",false,18)
	action(Rect2(x+217,p.y+646,218,46),"daynight","F9   Day / night",false,18)
	action(Rect2(x+450,p.y+646,223,46),"camera","V   First person" if game.third_person else "V   Third person",false,18)
	action(Rect2(x+690,p.y+646,309,46),"crew","C   Crew    /    "+game.Crew.NAMES[game.crew_member],false,18)
	action(Rect2(x,p.y+724,194,59),"close","RESUME",true,21)
	action(Rect2(x+207,p.y+724,206,59),"map","CITY DIRECTORY",false,19)
	action(Rect2(x+428,p.y+724,201,59),"route","MAIN ROUTE",false,19)
	action(Rect2(x+641,p.y+724,169,59),"chapters","F5   Chapters",false,19)
	# A browser tab cannot quit; quitting would leave a dead frame.
	if not OS.has_feature("web"):action(Rect2(x+827,p.y+724,172,59),"quit","EXIT GAME",false,19)

func city_outline(area:Rect2,origin:Vector2,offset:Vector2,sc:float,angle:float):
	var boundary=PackedVector2Array([area.position,vec(area.end.x,area.position.y),area.end,vec(area.position.x,area.end.y)])
	for ring in game.top_rings.size():
		var outline=PackedVector2Array()
		for pt in game.top_rings[ring]:
			outline.append(origin+(pt.rotated(angle)-offset)*sc)
		var parts=Geometry2D.intersect_polygons(outline,boundary)
		for poly in parts:
			if poly.size()<3:continue
			draw_colored_polygon(poly,Color("123445") if ring==0 else Color("081e2c"))
			poly.append(poly[0])
			draw_polyline(poly,Color("498398"),1.3,true)
	terrace_outline(area,origin,offset,sc,angle)
## The lower terrace and its stairs, drawn under the same transform as the city outline.
func terrace_outline(area:Rect2,origin:Vector2,offset:Vector2,sc:float,angle:float):
	if game.terrace.is_empty():return
	var boundary=PackedVector2Array([area.position,vec(area.end.x,area.position.y),area.end,vec(area.position.x,area.end.y)])
	var outline=PackedVector2Array()
	for pt in game.terrace_ring:outline.append(origin+(pt.rotated(angle)-offset)*sc)
	for poly in Geometry2D.intersect_polygons(outline,boundary):
		if poly.size()<3:continue
		draw_colored_polygon(poly,Color("2a3f3a"))
		poly.append(poly[0])
		draw_polyline(poly,Color("8aa68a"),1.3,true)
	for s in game.terrace.stairs:
		var top=Vector2(s.top[0],s.top[1])
		var foot=top+Vector2(s.out[0],s.out[1])*float(s.run)
		var a=origin+(top.rotated(angle)-offset)*sc
		var b=origin+(foot.rotated(angle)-offset)*sc
		if area.has_point(a) and area.has_point(b):line(a,b,GOLD,maxf(2.,float(s.width)*sc))
func deck_map():
	var p=shell("City directory","DEVELOPMENT MODE    /    "+str(game.regions.size())+" LOCATIONS    /    TELEPORT ENABLED",1210,766)
	var v=game.nav_map_floor
	var tabs=["Spire","Fathom","Crown","City"]+game.PIER_TITLE+["Gate Room","Flight Decks"]
	for j in tabs.size():
		action(Rect2(p.x+43+j*94,p.y+132,88,45),"level"+str(j),tabs[j],j==v,16)
	var spots=game.deck_locations()
	var area=Rect2(p+vec(43,197),vec(696,514))
	rect(area,Color("081e2c"))
	var chosen=spots[clampi(game.panel_focus,0,spots.size()-1)]
	var where=game.closest_room()
	if v==10:gate_directory(area,spots,chosen,where)
	elif v==11:flight_directory(area,spots,chosen,where)
	else:city_directory(area,spots,chosen,where,v)
	word("↑  ↓   Select       ←  →   Change deck      •      Green diamonds mark visited places",p.x+47,p.y+742,16,DIM)
	word("DESTINATIONS",p.x+791,p.y+212,15,GOLD,MONO)
	for j in spots.size():
		var id=spots[j]
		var row_height=minf(38.,418./maxi(1,spots.size()))
		var slot=Rect2(p+vec(779,222+j*row_height),vec(382,row_height-2.))
		var hot=slot.has_point(pointer)
		var active=chosen==id
		if hot or active:rect(slot,Color("184052"))
		var col=GOLD if active else (WHITE if hot else PAPER)
		word("%02d"%(j+1),slot.position.x+12,slot.position.y+24,15,BLUE,MONO)
		var title=game.map_title(id)
		if game.deck_wings.has(id):title+="   /   "+game.PIER_TITLE[game.deck_wings[id]]
		word(title,slot.position.x+54,slot.position.y+24,20,col)
		if id in game.entered:diamond(slot.position+vec(356,18),5.,AQUA,true)
		zones.append([slot,"map"+str(j)])
	var status="Under construction" if game.is_construction(chosen) else "Available"
	word(status,p.x+785,p.y+664,17,GOLD if game.is_construction(chosen) else AQUA)
	word("%d m"%game.feet.distance_to(game.map_nodes[chosen].at),p.x+1153,p.y+664,15,DIM,MONO,1)
	action(Rect2(p+vec(779,679),vec(106,58)),"goto","R  Route",false,18)
	action(Rect2(p+vec(892,679),vec(117,58)),"autowalk","G  Auto-walk",false,18)
	action(Rect2(p+vec(1016,679),vec(145,58)),"teleport","Enter  Teleport",true,18)

func city_directory(area:Rect2,spots:Array,chosen:String,where:String,v:int):
	var origin=area.get_center()
	var offset=vec(479.,0.) if v>=4 else [vec(6.,-2.),vec(45.,0.),vec(-6.,-7.),vec(-5.,0.)][v]
	var sc=2.08 if v>=4 else [5.13,6.08,13.7,.32417][v]
	var angle=game.sector_angle(v-4)-PI*.5 if v>=4 else 0.
	var trail=game.path_between(where,chosen)
	if v>=3:city_outline(area,origin,offset,sc,angle)
	for j in range(-7,8):
		line(origin+vec(j*43,-255),origin+vec(j*43,255),Color(.25,.46,.55,.136))
	for j in range(-5,6):
		line(origin+vec(-344,j*43),origin+vec(344,j*43),Color(.25,.46,.55,.136))
	var loc={}
	for id in spots:
		loc[id]=origin+(game.xx(game.map_nodes[id].at).rotated(angle)-offset)*sc
	if v>=4:
		line(origin-vec(287,0),origin+vec(119,0),SLATE,16.)
		line(origin-vec(287,0),origin+vec(119,0),BLUE,1.25)
		word("SPIRE",origin.x-295,origin.y+5,15,BLUE,MONO,1)
		word(game.PIER_NAMES[v-4].to_upper()+"    /    "+game.PIER_TITLE[v-4].to_upper(),area.position.x+12,area.position.y+27,15,BLUE,MONO,-1,true)
		for id in spots:
			if game.map_nodes[id].has("auxiliary"):
				var marker=loc[id]
				var right=area.end.x-128
				var down=area.end.y-(45. if game.map_nodes[id].at.y==0. else 79.)
				loc[id]=vec(right,down)
				word("LIFT   /   "+("CITY" if game.map_nodes[id].at.y==0. else "UPPER"),right+24,down+5,13,LIGHT,MONO,-1,true)
				if chosen==id:
					line(marker,loc[id],GOLD,1.082)
					diamond(marker,5.,GOLD,true)
				continue
			var lot=game.lot_by_key[id]
			var at=loc[id]
			if lot.style==5:
				var parent_pos=at
				at+=vec(9.,-1.*signf(at.y-origin.y)*(-77.))
				if absf(at.y-origin.y)>210.:at.y=origin.y+signf(at.y-origin.y)*210.
				line(parent_pos,at,DIM,1.7)
				loc[id]=at
				word("UPPER",at.x+24,at.y+5,14,LIGHT,MONO,-1,true)
				continue
			var front=origin+(game.xx(lot.entry).rotated(angle)-offset)*sc
			var col=GOLD if id==chosen else DIM
			var ext=vec(lot.w,lot.d)*sc
			plaque(at.x-ext.x*.5,at.y-ext.y*.5,ext.x,ext.y,SLATE,col,lot.cut*sc)
			diamond(front,4.,col,true)
	else:
		for pair in game.map_edges:
			if not (loc.has(pair[0]) and loc.has(pair[1])):continue
			if v==3 and pair[0]!="terrace" and pair[1]!="terrace":continue
			var a=loc[pair[0]]
			var b=loc[pair[1]]
			if v==3:
				if pair[0]=="terrace":a=origin-offset*sc
				if pair[1]=="terrace":b=origin-offset*sc
			var in_path=pair[0] in trail and pair[1] in trail and abs(trail.find(pair[0])-trail.find(pair[1]))==1
			line(a,b,Color("195064"),13.)
			line(a,b,GOLD if in_path else BLUE,2.41 if in_path else .76)
	for j in spots.size():
		var id=spots[j]
		var at=loc[id]
		var r=clampf(game.map_nodes[id].r*sc*.759,22.,51.) if v<4 else 14.
		if id=="transfer":r=30.
		if id=="gate_lift":r=16.
		var lit=chosen==id
		var col=GOLD if lit else (LIGHT if id==where else DIM)
		draw_circle(at,r,Color("124355") if lit else SLATE)
		arc(at,r,col,2.2 if lit else 1.45)
		if r>16.:arc(at,r*.82,GRID,1.)
		if lit:arc(at,r+4.,GOLD,1.5,clock*.7,clock*.7+2.21)
		word("%02d"%(j+1),at.x,at.y+6,16,col,MONO,0,true)
		if v<4 and not id in ["rise","drop","rise_top","drop_lower"]:
			var label=SHORT.get(id,"Terrace")
			if game.deck_wings.has(id):label=game.PIER_TITLE[game.deck_wings[id]]
			if id=="gate_lift":word(label,at.x+27,at.y+6,16,PAPER,LABEL,-1,true)
			else:word(label,at.x,at.y+29,17,PAPER,LABEL,0,true)
		zones.append([Rect2(at-vec(r,r),vec(2*r,2*r)),"map"+str(j)])
	var me=origin+(game.xx(game.feet).rotated(angle)-offset)*sc
	if (where in spots or (v>=3 and not game.t_at_level(game.feet)) or game.active_room=="gallery") and area.grow(-12.).has_point(me):
		var dir=Vector2.from_angle(-game.yaw-PI*.5+angle)
		draw_circle(me,11.,DARK)
		draw_colored_polygon(PackedVector2Array([me+dir*11.,me+dir.rotated(2.44)*9.,me+dir.rotated(-2.44)*9.]),BLUE)
	var north=area.position+vec(area.size.x-38,39)
	var arrow=Vector2.from_angle(-PI*.5+angle)
	arc(north,18.,GRID,1.5)
	line(north,north+arrow*13.,GOLD,2.)
	word("N",north.x+arrow.x*25.,north.y+arrow.y*25.+5.,14,GOLD,MONO,0,true)

func plan_outline(points:PackedVector2Array,origin:Vector2,sc:float,fill:Color,edge=GRID,width=1.2):
	if points.size()<3:return
	var poly=PackedVector2Array()
	for v in points:poly.append(origin+v*sc)
	draw_colored_polygon(poly,fill)
	poly.append(poly[0])
	draw_polyline(poly,edge,width,true)
func plan_grid(area:Rect2):
	var o=area.get_center()
	for i in range(-8,9):line(o+vec(i*40,-255),o+vec(i*40,255),Color(.25,.46,.55,.116))
	for i in range(-6,7):line(o+vec(-344,i*40),o+vec(344,i*40),Color(.25,.46,.55,.116))
	var north=area.end-vec(35,476)
	arc(north,14.,GRID,1.3)
	line(north,north-vec(0,11),GOLD,1.7)
	word("N",north.x,north.y+5,13,LIGHT,MONO,0,true)
func plan_marker(p:Vector2,j:int,chosen:int,current:bool,caption="",dy=34):
	var lit=j==chosen
	var c=GOLD if lit else (LIGHT if current else BLUE)
	draw_circle(p,17.,Color("173e50") if lit else SLATE)
	arc(p,17.,c,1.85 if lit else 1.15)
	if lit:arc(p,21.,GOLD,1.4,clock*.68,clock*.68+3.13)
	word("%02d"%(j+1),p.x,p.y+5.5,15,c,MONO,0,true)
	if caption!="":word(caption,p.x,p.y+dy,16,PAPER,LABEL,0,true)
	zones.append([Rect2(p-vec(21,21),vec(42,42)),"map"+str(j)])
func plan_person(p:Vector2):
	var d=Vector2.from_angle(-game.yaw-PI*.5)
	draw_circle(p,8.,DARK)
	draw_colored_polygon(PackedVector2Array([p+d*8.,p+d.rotated(2.44)*7.,p+d.rotated(-2.44)*7.]),AQUA)
func gate_directory(area:Rect2,spots:Array,chosen:String,where:String):
	plan_grid(area)
	var sc=11.11
	var o=area.get_center()-vec(.0,14.)*sc
	word("COMMAND LEVEL",area.position.x+15,area.position.y+24,14,BLUE,MONO)
	word("298.7 m",area.position.x+15,area.position.y+45,14,DIM,MONO)
	plan_outline(game.a_outline,o,sc,Color("0e2c3d"),Color("559db1"),1.6)
	for p in game.t_terraces:plan_outline(p,o,sc,Color("153e4f"),Color("559db1"))
	for id in ["briefing","ops","director","balcony"]:plan_outline(game.a_rooms[id],o,sc,Color("184452"),Color("4d90a0"))
	plan_outline(game.a_poly([-12.22,6.94,-9.34,6.94,-9.34,10.39,-12.22,10.39]),o,sc,Color("184452"),Color("4d90a0"))
	plan_outline(game.a_poly([-18.47,15.01,-12.31,15.01,-12.31,28.24,-18.47,28.24]),o,sc,Color("112331"),Color("406478"))
	for j in 19:
		var z=15.49+.669*j
		for k in [-17.06,-13.94]:line(o+vec(k-1.22,z)*sc,o+vec(k+1.22,z)*sc,GRID)
	var deck=PackedVector2Array([vec(0,-4.84),vec(5.12,-1.84)])
	for j in game.A_WEDGE.size():deck.append(vec(game.A_HALF[j],game.A_WEDGE[j]))
	for j in range(game.A_WEDGE.size()-1,-1,-1):deck.append(vec(-game.A_HALF[j],game.A_WEDGE[j]))
	deck.append(vec(-5.12,-1.84))
	plan_outline(deck,o,sc,Color("1e4552"),Color("577e8d"))
	arc(o+vec(0,2.31)*sc,2.96*sc,Color("76a1aa"),1.044)
	line(o-vec(3.03,0)*sc,o+vec(3.03,0)*sc,BLUE,3.)
	for j in 17:
		var z=game.A_RUN+j*.255
		line(o+vec(-2.18,z)*sc,o+vec(2.18,z)*sc,Color("6c95a1"))
	plan_outline(game.t_cutout(),o,sc,SLATE,Color("70b7c5"))
	var labels=["Lift","Gate room","Operations","Office","Briefing","Balcony","West terrace","East terrace","Bay stairs","Side gallery","Catwalk","Spire floor","Medical"]
	var pos={}
	for id in spots:pos[id]=game.xx(game.access_point(id)-game.A_ROOT)
	# The lift is beneath the balcony. Offset the pin and indicate the exact landing.
	pos["gate_lift_up"]=vec(-7.63,28.77)
	pos["balcony"]=vec(.0,23.77)
	# The floor below and the medical room sit close to other pins: offset them.
	pos["circ_s01"]=vec(.0,4.)
	pos["gatemed"]=vec(26.6,19.)
	line(o+pos["circ_s01"]*sc,o+vec(0,12)*sc,DIM,1.1)
	line(o+pos["gate_lift_up"]*sc,o+vec(0,27)*sc,DIM,1.1)
	diamond(o+vec(0,27)*sc,4.,BLUE,true)
	var trail=game.path_between(where,chosen)
	var links={
		"gate_lift_up":[vec(0,27),vec(0,21.24),vec(3.566,19.47),vec(3.566,12.41),pos["gate"]],
		"ops":[vec(-3.64,18.73),vec(0,18.73),pos["gate"]],
		"briefing":[vec(4.19,18.73),vec(0,18.73),pos["gate"]],
		"balcony":[vec(-3.91,23.77),vec(-3.91,18.73),pos["ops"]],
		"director":[vec(-10.78,12.27),pos["ops"]],
		"skiff_stair":[vec(-10.87,21.41),pos["ops"]],
		"west_terrace":[vec(-6.,14.),pos["gate"]],
		"east_terrace":[vec(6.,14.),pos["gate"]]}
	for id in links:
		var active=id in trail and ("gate" in trail if id in ["ops","briefing","east_terrace","west_terrace","gate_lift_up"] else "ops" in trail)
		var a=pos[id]
		for b in links[id]:
			line(o+a*sc,o+b*sc,GOLD if active else Color(.41,.79,.87,.34),1.81 if active else 1.16)
			a=b
	for j in spots.size():
		var id=spots[j]
		plan_marker(o+pos[id]*sc,j,spots.find(chosen),id==where,labels[j],-23 if id=="balcony" else 34)
	if where in spots:plan_person(o+game.xx(game.feet-game.A_ROOT)*sc)
func flight_directory(area:Rect2,spots:Array,chosen:String,where:String):
	plan_grid(area)
	var sc=4.719
	var p=area.position
	var center=area.get_center()
	var stair=center+vec(.0,-8.)
	var origin=[]
	var floor_ids=game.J_ZONES
	line(p+vec(24,257),p+vec(672,257),GRID)
	line(p+vec(348,18),p+vec(348,496),GRID)
	for j in 4:
		var id=floor_ids[j]
		var at=p+vec(167.+362.*(j%2),119.+243.*floori(j*.5))
		var o=at-vec(.0,14.)*sc
		origin.append(o)
		var c=GOLD if chosen==id else Color("548da0")
		plan_outline(game.j_tower,o,sc,Color("133b4a"),c,1.46)
		var slot=[game.j_slot,game.j_hole,game.j_sunwell,game.j_sunwell][j]
		plan_outline(slot,o,sc,Color("071d2b"),BLUE if j==0 else Color("527e91"))
		if j>1:
			for k in 8:
				var d=Vector2.from_angle(TAU*k/8.)
				line(o+(game.J_AXIS+3.14*d)*sc,o+(game.J_AXIS+6.18*d.rotated(.28))*sc,GRID,1.34)
		for s in [-1.,1.]:
			if j<2:
				for k in 2:
					var b=o+vec(s*12.6,3.14+k*7.22)*sc
					plaque(b.x-20,b.y-10,40,20,Color("0c2736"),Color("46778a"),4.)
			elif j==2:
				var b=o+vec(s*12.6,5.5)*sc
				arc(b,13.,GRID,1.7)
				arc(b,9.,DIM,1.2)
		var shaft=o+vec(game.J_STAIR_M,21.432)*sc
		for k in 8:line(shaft+vec(-12,k*4.-14.),shaft+vec(12,k*4.-14.),Color("668699"))
		var bend=vec(stair.x+(32. if j%2 else -32.),shaft.y)
		var route=GOLD if chosen in [id,"skiff_stairs"] else Color(.47,.82,.94,.36)
		var exit=shaft+vec(18.,0.)
		if j%2:
			var outside=o+vec(-21.97,27.94)*sc
			line(shaft,vec(shaft.x,outside.y),route,1.23)
			line(vec(shaft.x,outside.y),outside,route,1.23)
			exit=outside
			bend.y=outside.y
		else:line(shaft,exit,route,1.23)
		line(exit,bend,route,1.23)
		line(bend,stair,route,1.23)
		word(game.map_title(id),at.x,at.y+112,17,GOLD if chosen==id else WHITE,LABEL,0,true)
		word("%.1f m"%(game.map_nodes[id].at.y-game.SEA),at.x-106,at.y-74,12,DIM,MONO,1,true)
		var mark=o+game.xx(game.access_point(id)-game.A_ROOT)*sc
		plan_marker(mark,spots.find(id),spots.find(chosen),id==where)
	plan_marker(stair,spots.find("skiff_stairs"),spots.find(chosen),where=="skiff_stairs","Stairs",35)
	if where in spots:
		var j=floor_ids.find(where)
		if j<0:j=clampi(roundi((game.feet.y-game.A_ROOT.y-game.J_DECK)/game.J_LEVEL),0,3)
		plan_person(origin[j]+game.xx(game.feet-game.A_ROOT)*sc)
