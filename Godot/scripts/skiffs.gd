extends "res://scripts/tower_mantle.gd"
## Tower launch facilities, relative to the origin of the gate hall.
## X runs across the gate, local +Z points towards the command gallery.
## A_ROOT can be translated. Heights and collision frames remain co-located.
## Design features include the arched Skiff cabin, illuminated
## stacked berths and the daylight iris, and the four
## sculpted seats and wall inlays of the ship.

const J_LEVEL=5.60
const J_DECK=A_FLIGHT
const J_BERTH=J_DECK+J_LEVEL
const J_SERVICE=J_DECK+2.*J_LEVEL
const J_ROOF=J_DECK+3.*J_LEVEL
const J_AXIS=Vector2(0.,6.80)
const J_ZONES=["skiff","skiff_gallery","skiff_service","skywalk"]
const J_CAPTIONS=["Skiff Bay","Upper berths","Iris machinery","Tower skywalk"]
const J_STAGE_NAMES=["FLIGHT","BERTHS","IRIS","ROOF"]
const J_STAIR_L=12.20
const J_STAIR_R=18.04
const J_STAIR_M=(J_STAIR_L+J_STAIR_R)*.5
const J_STAIR_N=16.01
const J_STAIR_ENTRY=17.506
const J_STAIR_0=18.94
const J_STAIR_1=23.608
const J_STAIR_S=25.922
const J_APOTHEM=6.23
const J_PHASE_TIME=3.763
const J_BLADE_N=8
const J_BLADE_STEP=TAU/J_BLADE_N
const J_BLADE_TRAVEL=1.181
const J_SLOT_RADIUS=7.57
const J_BLADE_ORIGIN=Vector3(0.,J_SERVICE-.268,6.8)
const J_GALLERY_VOID=[-3.06,-.04,3.06,-.04,5.19,1.055,7.87,2.71,7.87,3.367,5.258,3.367,4.668,3.957,4.668,9.544,5.258,10.134,7.87,10.134,7.87,13.373,6.933,14.311,2.015,14.311,1.376,15.294,-1.376,15.294,-2.015,14.311,-6.933,14.311,-7.87,13.373,-7.87,10.134,-5.258,10.134,-4.668,9.544,-4.668,3.957,-5.258,3.367,-7.87,3.367,-7.87,2.71,-5.19,1.055]
const J_SHAFT_TITLE="Launch shaft"
const J_IRIS="tower_iris"
const J_SLOT="transfer_panels"
const J_PUMP="iris_actuator"
const J_HOIST="bay_recovery_hoist"
const J_STATION=Vector3(-14.637,J_BERTH,21.537)
# True while the player's presence is keeping a door from reaching its switch state.
var j_hatch_held=false
var j_iris_held=false
const J_ROOF_TEST="tower_traffic_guide"
var j_ready=false
var j_hull_node:Node3D
var j_far_node:Node3D
var j_roof_node:Node3D
var j_roof_trim=[]
var j_cushion_lods={}
var j_sunwell_node:Node3D
var j_iris_node:Node3D
var j_stairs_node:Node3D
var j_hatch_node:Node3D
var j_eye_planes=[]
var j_beacon_points=[]

var j_tower=PackedVector2Array()
var j_hole=PackedVector2Array()
var j_sunwell=PackedVector2Array()
var j_slot=PackedVector2Array()
var j_interior=[]
var j_private_layers=[]
var j_blades=[]
var j_floor_leaves=[]
var j_transfer_stop=[]
var j_suns=[]
var j_light_shafts=[]
var j_race=[]
var j_ticks=0.
var j_open_amount=0.
var j_floor_amount=0.
var j_fall_guard:Node3D
var j_slot_open=false
var j_previous_pose=0.
var j_previous_transfer=0.
var j_machine_state=0.
var j_spin=0.
var j_thermal_point=0.
var j_collision_box=Rect2(-19.15,-5.02,38.30,38.18)
var j_pilot_points={}
var j_access_points={}
var j_anims=[]
var j_signal={}
var j_projected=[]
var j_controls=[]
var j_belt=[]
var j_shell_parts={}
var j_module_parts={}
var j_cabin_data=[]
var j_probe:ReflectionProbe
var j_fore_parts={}
var j_aft_parts={}
const J_FORE=-4.19
const J_AFT=4.776
const J_CENTRE=1.384
const J_SCREEN=1.694
const J_CABIN_BULKHEAD=.123
const J_STATION_X=.898

func j_octagon(r:float,center=J_AXIS)->PackedVector2Array:
	var poly=PackedVector2Array()
	for k in J_BLADE_N:
		var angle=-J_BLADE_STEP*.5+J_BLADE_STEP*k
		poly.append(center+Vector2(sin(angle),cos(angle))*r/cos(J_BLADE_STEP*.5))
	return poly
func j_rectangle(x0:float,d0:float,x1:float,d1:float)->PackedVector2Array:
	return PackedVector2Array([Vector2(x0,d0),Vector2(x1,d0),Vector2(x1,d1),Vector2(x0,d1)])
func j_is_landing(v:Vector2)->bool:
	return v.x>=J_STAIR_L-.025 and v.x<=J_STAIR_R+.023 and v.y>=J_STAIR_N-.036 and v.y<=J_STAIR_S+.03
func j_stack_level(y:float)->int:
	return clampi(roundi((y-J_DECK)/J_LEVEL),0,3)
func j_elevation(v:Vector2,y:float)->float:
	var deck=j_stack_level(y)
	if not j_is_landing(v) or v.y<=J_STAIR_0:return J_DECK+deck*J_LEVEL
	var p=clampf(inverse_lerp(J_STAIR_0,J_STAIR_1,v.y),0.,1.)*.5
	if v.x>J_STAIR_M:p=1.-p
	var flight=clampi(roundi((y-J_DECK)/J_LEVEL-p),0,2)
	return J_DECK+(flight+p)*J_LEVEL
func j_location(v:Vector2,y:float)->String:
	if not Geometry2D.is_point_in_polygon(v,j_tower):return ""
	if j_is_landing(v):return "skiff_stairs"
	var layer=j_stack_level(y)
	if layer==0:
		if j_slot_open and Geometry2D.is_point_in_polygon(v,j_slot):return ""
	elif layer==1:
		if Geometry2D.is_point_in_polygon(v,j_hole):return ""
	elif Geometry2D.is_point_in_polygon(v,j_sunwell):return ""
	return J_ZONES[layer]
func j_test_floor(pos:Vector3)->bool:
	if not j_ready or pos.y<J_DECK-.58 or pos.y>J_ROOF+1.057:return false
	if not j_collision_box.has_point(xx(pos)):return false
	if pos.y<=J_DECK+.614 and a_in_stair(xx(pos)):return false
	return true
func terrain(p:Vector3)->float:
	var loc=p-A_ROOT
	if j_test_floor(loc):return A_ROOT.y+j_walking_plane(loc)
	return super.terrain(p)
func zone_of(p:Vector3)->String:
	var loc=p-A_ROOT
	if j_test_floor(loc):return j_location(xx(loc),loc.y)
	return super.zone_of(p)

func j_register():
	j_tower=a_poly(A_OUTER)
	j_sunwell=j_octagon(J_APOTHEM)
	j_hole=a_poly(J_GALLERY_VOID)
	j_slot=j_rectangle(-A_HATCH.x,J_AXIS.y-A_HATCH.y,A_HATCH.x,J_AXIS.y+A_HATCH.y)
	var points=[Vector2(-8.273,17.423),Vector2(9.747,17.591),Vector2(10.313,15.729),Vector2(9.541,13.762)]
	var captions=[
		"Board through the aft ramp • the transfer hatch looks down to the gate.",
		"Berths above the launch floor • stair on the eastern side.",
		"View the opening mechanism and the slatted daylight shaft.",
		"Follow the outer walk around the launch tower."]
	for j in J_ZONES.size():
		var id=J_ZONES[j]
		var pt=A_ROOT+a_flat(points[j],J_DECK+J_LEVEL*j)
		location(id,J_CAPTIONS[j],pt,3.928,captions[j])
		map_nodes[id]["atrium"]=true
		map_nodes[id]["skiff"]=true
		map_nodes[id]["bay_level"]=j
		map_nodes[id]["entry"]=A_ROOT+Vector3(J_STAIR_L-.82,J_DECK+j*J_LEVEL,J_STAIR_ENTRY)
		j_access_points[id]=pt
		outside_link(id,"skiff_stairs")
	var stair_entry=A_ROOT+Vector3(J_STAIR_M,J_DECK+J_LEVEL*1.5,J_STAIR_1+1.069)
	location("skiff_stairs","Launch tower stairs",stair_entry,2.127,"Follow the copper steps between flight decks.")
	map_nodes["skiff_stairs"]["atrium"]=true
	map_nodes["skiff_stairs"]["skiff"]=true
	map_nodes["skiff_stairs"]["auxiliary"]=true
	outside_link("skiff_stair","skiff")
	j_ready=true
func j_stage(title:String,layer=-1):
	a_flush()
	start(title,A_ROOT)
	if layer>=0:j_private_layers.append([stage,int(layer)])
	elif layer==-2:j_interior.append(stage)
func j_lighting(p:Vector3,tint:String,power:float,r:float,spec=.033,fade=43.)->OmniLight3D:
	var lamp=light(p,tint,power,r,false,fade)
	lamp.light_size=.36
	# Wide work lights share their spill between adjacent parking strips.
	# Cabin spots, roof strobes and machine indicators retain their ratings.
	var level=here(p).y-A_ROOT.y
	if r>4.8 and level>J_DECK and level<J_SERVICE and power>0.:
		lamp.omni_attenuation=1.083
		lamp.omni_range=r*1.137
		lamp.light_energy=power*1.97
	lamp.light_specular=spec*.367
	return lamp

func j_shell_piece(shape0:PackedVector2Array,cut:PackedVector2Array,hi:float,lo:float,mat:String,side:String,shadow=true):
	# Cut a single hole while preserving the material around all of its edges.
	# Slabs are split at horizontal vertices so no polygon with holes reaches ear clipping.
	var breaks=[-6.,34.]
	for v in cut:
		if not v.y in breaks:breaks.append(v.y)
	breaks.sort()
	for j in breaks.size()-1:
		if breaks[j+1]-breaks[j]<.0006:continue
		var band=j_rectangle(-22.,breaks[j],22.,breaks[j+1])
		for part in Geometry2D.intersect_polygons(band,shape0):
			for chunk in Geometry2D.clip_polygons(part,cut):
				if chunk.size()>2 and Geometry2D.triangulate_polygon(chunk).size()>0:
					a_plate(chunk,hi,lo,mat,side,shadow)
func j_cut_plate(cut:PackedVector2Array,hi:float,lo:float,mat:String,side:String,cut_stair=true):
	if not cut_stair:
		j_shell_piece(j_tower,cut,hi,lo,mat,side)
		return
	var left=j_rectangle(-21.,-6.,J_STAIR_L,34.)
	var right=j_rectangle(J_STAIR_R,-6.,21.,34.)
	var north=j_rectangle(J_STAIR_L,-6.,J_STAIR_R,J_STAIR_N)
	var south=j_rectangle(J_STAIR_L,J_STAIR_S,J_STAIR_R,34.)
	for box2 in [left,right,north,south]:
		for part in Geometry2D.intersect_polygons(j_tower,box2):
			if part.size()>=3:j_shell_piece(part,cut,hi,lo,mat,side)
func j_close_poly(poly:PackedVector2Array,y:float,h:float,depth=.204):
	for j in poly.size():
		a_fence(poly[j],poly[(j+1)%poly.size()],y,h,depth)
func j_edge_line(poly:PackedVector2Array,y:float,w:float,h:float,mat:String,sh=1):
	for j in poly.size():
		a_beam(poly[j],poly[(j+1)%poly.size()],y,w,h,mat,sh)

func j_catalog():
	# Muted enamel and rubbed-metal colours are specific to the launch decks.
	surface("j_iron","patina","21252d",4.28,2.854,.333,.358,.602,.148,.862)
	surface("j_rib","patina","3b4149",3.86,2.672,.519,.411,.594,.225,.834)
	surface("j_plate","patina","84817c",4.91,2.219,.463,.477,.42,.24,.858)
	surface("j_oiled","patina","545754",2.218,2.833,.416,.37,.624,.179,.91)
	surface("j_edge","patina","b1b1a2",2.568,2.633,.471,.31,.756,.19,.861)
	surface("j_seal","aggregate","262633",3.05,5.721,.783,.473,.254,.294,.94)
	surface("j_deck","aggregate","4d4546",5.118,5.182,.38,.111,.389,.101,.93)
	surface("j_grate","brushed","777678",1.462,13.792,.731,.469,.491,.156,.931)
	surface("j_concrete","ashlar","aaa192",5.802,2.314,.741,.6,.142,.213,.86)
	surface("j_wood","burl","b45034",1.862,14.262,.669,.384,.062,.381,.421)
	surface("j_bronze","patina","8a5b46",2.514,2.761,.441,.391,.624,.189,.784)
	surface("j_bright","patina","d8d4c5",2.395,2.487,.312,.4,.438,.139,.811)
	surface("j_olive","patina","787d68",1.945,2.383,.416,.47,.528,.12,.791)
	surface("j_armour","patina","92977c",3.731,2.589,.198,.365,.61,.064,.917)
	surface("j_oxide","patina","676853",2.953,2.754,.225,.431,.498,.071,.899)
	surface("j_tarnish","patina","534f40",2.116,2.469,.347,.457,.434,.121,.89)
	surface("j_piping","hide","605141",.843,13.776,.572,.556,.025,.281,.86)
	surface("j_cabin","patina","95866e",2.434,2.488,.279,.533,.357,.088,.938)
	surface("j_rescue","patina","a33221",.743,2.792,.289,.412,.38,.149,.928)
	var film=ShaderMaterial.new()
	var glass_source=Shader.new()
	glass_source.code=J_CANOPY_CODE
	film.shader=glass_source
	mats["j_windscreen"]=film
	surface("j_chair","hide","998e81",.653,15.061,.449,.449,.039,.283,.887)
	surface("j_taupe","hide","665d53",.687,15.08,.593,.474,.031,.237,.887)
	surface("j_shoe","patina","0e121a",1.682,2.527,.482,.384,.271,.178,.851)
	glow("j_warm","ffce92",2.019)
	glow("j_lamp","fff2d9",2.548)
	glow("j_led","d5edf6",2.433)
	glow("j_day","ffe2b1",1.229)
	glow("j_orange","f9944f",2.147)
	glow("j_guide","89cbd9",1.438)
	glow("j_flight_blue","92e3fa",2.299)
	glow("j_low","465d73",.631)
	if not mats.has("cockpit_green"):glow("cockpit_green","9ae6c8",1.865)
	glass("j_smoke","242e36",.231,.253)
	glass("j_lens","485447",.427,.382)
	var shield=StandardMaterial3D.new()
	shield.albedo_color=Color(.381,.687,.724,.093)
	shield.roughness=.56
	shield.metallic_specular=.043
	shield.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shield.cull_mode=BaseMaterial3D.CULL_DISABLED
	mats["j_guard"]=shield

func j_sign(p:Vector3,angle:float,caption:String,code:String,w=2.264):
	push(p,angle)
	slab(O,Vector3(w,.408,.083),"j_iron",0.,4)
	box(Vector3(-w*.302,0.,.049),Vector3(.037,.301,.025),"j_warm",0.,4)
	text3(code,Vector3(-w*.406,.003,.058),.164,AMBER,0.,TYPE,19.)
	text3(caption,Vector3(w*.097,.003,.058),.182,Color("e4e9eb"),0.,UI_FONT,22.)
	pop()

func j_perforated_post(p:Vector3,h:float,w=.099,color="j_lamp"):
	push(p)
	box(Y*h*.5,Vector3(w+.056,h,.191),"j_iron",0.,4)
	var n=maxi(1,floori(h/.164))
	for k in n:
		var y=(k+.5)*h/n
		box(Y*y+Z*.102,Vector3(w,.061,.038),color,0.,4)
	pop()

func j_stair_run(level:int,returning:bool):
	var sx=J_STAIR_R-J_STAIR_L
	var x=J_STAIR_M+sx*.25*(1. if returning else -1.)
	var d0=J_STAIR_1 if returning else J_STAIR_0
	var y0=J_DECK+level*J_LEVEL+(.5*J_LEVEL if returning else 0.)
	var width=sx*.5-.251
	var length=J_STAIR_1-J_STAIR_0
	var n=16
	var going=length/n
	var riser=J_LEVEL*.5/n
	var high=J_LEVEL*.5
	push(Vector3(x,y0,d0),PI if returning else 0.)
	for j in n:
		var y=(j+1)*riser
		var z=(j+.5)*going
		box(Vector3(0.,y-.113,z),Vector3(width+.032,.103,going+.015),"j_rib")
		slab(Vector3(0.,y-.039,z-.018),Vector3(width+.092,.076,going+.031),"j_wood")
		box(Vector3(0.,y-.093,z-going*.5-.016),Vector3(width+.049,.035,.031),"j_bronze",0.,4)
		if j%2==0:
			for s in [-1.,1.]:
				box(Vector3(s*.397*width,y-.059,z-going*.5-.038),Vector3(.196,.022,.044),"j_lamp",0.,4)
		# Open shafts between treads are backed by the angled stringers below.
		box(Vector3(0.,y-.143,z+going*.449),Vector3(width,.105,.044),"j_plate",0.,4)
	for s in [-1.,1.]:
		var ox=s*width*.424
		stick(Vector3(ox,-.276,0.),Vector3(ox,high-.276,length),.113,.313,"j_rib",1,X)
		stick(Vector3(ox,-.427,0.),Vector3(ox,high-.427,length),.083,.239,"j_edge",4,X)
		var rx=s*(width*.5-.061)
		stick(Vector3(rx,1.013,-.063),Vector3(rx,high+1.013,length+.045),.083,.087,"j_edge",1,X)
		stick(Vector3(rx,.558,0.),Vector3(rx,high+.558,length),.036,.032,"j_iron",4,X)
		for j in range(0,n,2):
			var y=(j+1)*riser
			var z=(j+.5)*going
			box(Vector3(rx,y+.443,z),Vector3(.047,1.044,.052),"j_rib",0.,4)
		barrier(Vector3(s*width*.5,.0,length*.5),.108,length+.085,0.,false,high+1.15)
	pop()

func j_stairwell():
	j_stage("Launch tower stairwell")
	j_stairs_node=stage
	var ww=J_STAIR_R-J_STAIR_L
	var dd=J_STAIR_S-J_STAIR_N
	var d=(J_STAIR_S+J_STAIR_N)*.5
	var last=J_ROOF+3.54
	var h=last-J_DECK
	var mid=last-h*.5
	# The outer wall, inner mullions and guarded landings carry the same dimensions
	# as the sloped walking planes. There is no switch in player position.
	for side in [-1.,1.]:
		var z=d+dd*.5*side
		box(Vector3(J_STAIR_M,mid,z),Vector3(ww+.186,h,.193),"j_rib")
		barrier(Vector3(J_STAIR_M,J_DECK,z),ww+.204,.205,0.,false,h)
		for k in 7:
			var x=J_STAIR_L+(.5+k)*ww/7.
			slab(Vector3(x,mid,z-side*.122),Vector3(ww/7.-.031,h-.073,.073),"j_oiled")
			box(Vector3(x,mid,z-side*.171),Vector3(.039,h-.276,.069),"j_iron",0.,4)
			if k%3==0:
				push(Vector3(x,J_DECK,z-side*.202),0. if side<0. else PI)
				j_perforated_post(Y*.06,h-.15,.077,"j_warm")
				pop()
	# East utility wall and west landings.
	box(Vector3(J_STAIR_R,mid,d),Vector3(.219,h,dd),"j_iron")
	barrier(Vector3(J_STAIR_R,J_DECK,d),.24,dd+.104,0.,false,h)
	for j in 8:
		var z=J_STAIR_N+(j+.5)*dd/8.
		slab(Vector3(J_STAIR_R-.103,mid,z),Vector3(.087,h-.123,dd/8.-.113),"j_plate")
		box(Vector3(J_STAIR_R-.162,mid,z),Vector3(.059,h-.136,.058),"j_rib",0.,4)
		var y=J_DECK+2.106+j*.292
		if j%3==0:
			push(Vector3(J_STAIR_R-.213,J_DECK,z),-PI*.5)
			j_perforated_post(Y*.213,h-.426,.111,"j_led")
			pop()
	var open_width=2.138
	for span in [[J_STAIR_N,J_STAIR_ENTRY-open_width*.5],[J_STAIR_ENTRY+open_width*.5,J_STAIR_S]]:
		var z=(span[0]+span[1])*.5
		var l=span[1]-span[0]
		box(Vector3(J_STAIR_L,mid,z),Vector3(.234,h,l),"j_rib")
		barrier(Vector3(J_STAIR_L,J_DECK,z),.25,l+.028,0.,false,h)
		if l<=3.:continue
		for j in 7:
			var dz=z+((j+.5)/7.-.5)*l
			slab(Vector3(J_STAIR_L+.142,mid,dz),Vector3(.062,h-.066,l/7.-.072),"j_plate",0.,4)
			box(Vector3(J_STAIR_L-.121,mid,dz),Vector3(.048,h,.073),"j_iron",0.,4)
			if j%2==0:
				push(Vector3(J_STAIR_L+.189,J_DECK,dz),PI*.5)
				j_perforated_post(Y*.25,h-.511,.068,"j_led")
				pop()
	for level in 4:
		var y=J_DECK+level*J_LEVEL
		var local_height=J_LEVEL if level<3 else 3.54
		var z=(J_STAIR_N+J_STAIR_0)*.5
		if level>0:
			box(Vector3(J_STAIR_M,y-.163,z),Vector3(ww,.316,J_STAIR_0-J_STAIR_N+.073),"j_rib")
			box(Vector3(J_STAIR_M,y-.019,z),Vector3(ww-.122,.032,J_STAIR_0-J_STAIR_N+.037),"j_deck")
		box(Vector3(J_STAIR_L,y+(local_height+2.823)*.5,J_STAIR_ENTRY),Vector3(.241,local_height-2.821,open_width+.112),"j_rib")
		for s in [-1.,1.]:
			var edge=Vector3(J_STAIR_L,y,J_STAIR_ENTRY+s*open_width*.5)
			box(edge+Y*1.434,Vector3(.383,2.881,.154),"j_edge")
			box(edge+Y*1.419-X*.191,Vector3(.05,2.431,.068),"j_led",0.,4)
			barrier(edge,.37,.145,0.,false,3.141)
		var entry=Vector3(J_STAIR_L,y,J_STAIR_ENTRY)
		box(entry+Y*2.847,Vector3(.452,.187,open_width+.321),"j_bronze")
		box(entry+Y*.019,Vector3(.437,.032,open_width+.069),"j_edge",0.,4)
		j_sign(entry+Vector3(-.147,3.137,0.),-PI*.5,"Tower stairs","%02d"%(level+1),2.28)
		j_sign(entry+Vector3(.148,3.107,0.),PI*.5,J_CAPTIONS[level],"%02d"%(level+1),2.324)
		for s in [-1.,1.]:
			var x=J_STAIR_M+s*ww*.239
			var cap=y+(J_LEVEL-.432 if level<3 else 3.313)
			box(Vector3(x,cap,z),Vector3(1.573,.277,.493),"j_rib")
			for k in [-1.,1.]:box(Vector3(x,cap-.146,z+k*.089),Vector3(1.417,.036,.066),"j_lamp",0.,4)
		j_lighting(Vector3(J_STAIR_M,y+2.784,z),"ffe2b9",3.68,5.287)
		# One illuminated landing board, visible on the turn.
		push(Vector3(J_STAIR_M,y,J_STAIR_N+.303),0.)
		slab(Y*1.603,Vector3(2.867,1.398,.106),"j_iron")
		for n in 4:
			var active=level==n
			var yy=1.213+n*.263
			box(Vector3(-1.19,yy,.082),Vector3(.129,.123,.041),"j_orange" if active else "j_low",0.,2)
			text3("%02d   %s"%[n+1,J_STAGE_NAMES[n]],Vector3(0.,yy,.086),.158,AMBER if active else FACE,.0,TYPE,10.637)
		pop()
		if level==3:break
		var turn_z=(J_STAIR_S+J_STAIR_1)*.5
		var turn_y=y+J_LEVEL*.5
		box(Vector3(J_STAIR_M,turn_y-.162,turn_z),Vector3(ww,.318,J_STAIR_S-J_STAIR_1+.127),"j_rib")
		box(Vector3(J_STAIR_M,turn_y-.019,turn_z),Vector3(ww-.109,.038,J_STAIR_S-J_STAIR_1+.061),"j_wood")
		j_lighting(Vector3(J_STAIR_M,turn_y+2.142,turn_z),"c4deee",3.057,5.284)
		j_stair_run(level,false)
		j_stair_run(level,true)
	# The slender vertical rods are visible from the access door, as in Suspicion.
	var z0=(J_STAIR_0+J_STAIR_1)*.5
	var dz0=J_STAIR_1-J_STAIR_0
	barrier(Vector3(J_STAIR_M,J_DECK,z0),.216,dz0+.251,0.,false,h)
	for n in 22:
		var z=J_STAIR_0+dz0*n/21.
		box(Vector3(J_STAIR_M,mid,z),Vector3(.082 if n%5==0 else .038,h,.054),"j_bronze" if n%4 else "j_rib",0.,4)
	for top in [false,true]:
		var y=J_ROOF if top else J_DECK
		var x=J_STAIR_M+(.25 if not top else -.25)*ww
		barrier(Vector3(x,y,J_STAIR_0),ww*.51,.161,0.,false,1.377)
		box(Vector3(x,y+.623,J_STAIR_0),Vector3(ww*.5,1.24,.173),"j_rib")
		box(Vector3(x,y+1.231,J_STAIR_0),Vector3(ww*.5,.114,.203),"j_edge")
		box(Vector3(x,y+1.089,J_STAIR_0-.097),Vector3(ww*.39,.061,.023),"j_orange",0.,4)
	# A shallow metal canopy seals the switchback hut.
	prism(Vector3(J_STAIR_M,last+.158,d),ww+.536,.331,dd+.493,.409,"j_iron")
	prism(Vector3(J_STAIR_M,last+.347,d),ww+.506,.112,dd+.479,.388,"j_edge")
	prism(Vector3(J_STAIR_M,last+.476,d),ww+.212,.177,dd+.202,.277,"j_oiled")
	for j in range(5):
		box(Vector3(J_STAIR_M-2.+j,last+.631,d),Vector3(.373,.142,dd-.945),"j_rib")

func j_lower_skin():
	var strips=[
		j_rectangle(-21.,-6.,-18.6,34.),
		j_rectangle(-12.3,-6.,21.,34.),
		j_rectangle(-18.6,-6.,-12.3,16.),
		j_rectangle(-18.6,28.,-12.3,34.)]
	for b in strips:
		for part in Geometry2D.intersect_polygons(j_tower,b):
			if part.size()>2:j_shell_piece(part,j_slot,J_DECK,J_DECK,"j_deck","j_rib")
	# Cladding over the enclosed stairwell from gate operations.
	var low=15.461
	var gap=J_BERTH-.39-low
	for d in [16.109,27.877]:
		slab(Vector3(-15.398,low+gap*.5,d),Vector3(6.039,gap,.258),"j_rib")
	for x in [-12.377,-18.497]:
		slab(Vector3(x,low+gap*.5,22.),Vector3(.26,gap,11.76),"j_rib")
	for j in 8:
		var z=16.901+1.441*j
		slab(Vector3(-12.216,low+gap*.5,z),Vector3(.082,gap-.081,1.374),"j_oiled")
		box(Vector3(-12.168,low+.492,z),Vector3(.031,.122,1.059),"j_seal",0.,4)

func j_pane(a:Vector2,b:Vector2,k:int):
	# Each bay of the tower is one wall, with a real opening wherever glass is used.
	var width=a_span(a,b,J_DECK)
	var full_height=J_ROOF-J_DECK
	var n=maxi(1,roundi(width/3.48))
	var sw=width/n
	barrier(O,width+.136,.548,0.,false,full_height-.02)
	for level in 3:
		var h=J_LEVEL
		var y=J_LEVEL*level
		var cap=.497
		var glazing=level==2 and k in [1,2,4,5,7,8,10,11]
		if level==1 and k in [5,6,7]:glazing=true
		for j in n:
			var x=(j+.5-n*.5)*sw
			push(Vector3(x,y,0.))
			var clear=glazing and not (k in [4,8] and j>=3 and j<=6)
			if clear:
				var foot=.862
				var head=h-1.06
				box(Y*foot*.5,Vector3(sw+.013,foot,.507),"j_iron")
				box(Y*(head+h)*.5,Vector3(sw+.013,h-head,.51),"j_iron")
				box(Y*(foot+head)*.5,Vector3(sw,head-foot,.081),"j_smoke",0.,0)
				for q in [foot,head]:
					slab(Y*q,Vector3(sw,.174,.757),"j_oiled")
					box(Y*(q+.078)+Z*.38,Vector3(sw,.033,.037),"j_edge",0.,4)
				for s in [-1.,1.]:
					box(Vector3(sw*.371*s,(foot+head)*.5,0.),Vector3(.057,head-foot,.211),"j_rib")
					stick(Vector3(s*sw*.372,head-.623,-.032),Vector3(s*sw*.219,head,-.032),.114,.143,"j_bronze")
					box(Vector3(s*sw*.414,(head+foot)*.5,-.061),Vector3(.181,head-foot,.062),"topaz",0.,0)
				box(Y*(head+.219)+Z*.31,Vector3(sw*.431,.077,.062),"j_warm",0.,4)
			else:
				box(Y*h*.5,Vector3(sw+.023,h,.401),"j_iron")
				slab(Vector3(0.,h*.5,.203),Vector3(sw-.145,h-.236,.163),"j_plate" if level!=2 else "j_oiled")
				slab(Vector3(0.,h*.223,.281),Vector3(sw-.387,h*.337,.072),"j_oiled")
				box(Vector3(0.,h*.407,.303),Vector3(sw-.203,.058,.072),"j_rib",0.,4)
				box(Vector3(0.,h*.458,.292),Vector3(sw*.477,.035,.065),"j_rib",0.,4)
				for q in [-1.,1.]:
					box(Vector3(q*sw*.401,1.273,.322),Vector3(.042,.991,.029),"j_rib",0.,4)
					stick(Vector3(q*sw*.333,h-.333,.308),Vector3(q*sw*.414,h-.684,.308),.036,.041,"j_edge",4)
				# The exterior uses vertical overlapping armour, without false windows.
				slab(Vector3(0.,h*.508,-.265),Vector3(sw-.188,h-.261,.237),"oxide" if (j+k)%3 else "j_oiled")
				for d in [1.37,2.963,4.479]:
					box(Vector3(0.,d,-.384),Vector3(sw-.164,.123,.057),"gunmetal",0.,0)
				var dx=.179*sw*(1. if j%2 else -1.)
				slab(Vector3(dx,h*.514,-.397),Vector3(sw*.469,h*.842,.168),"gunmetal")
				box(Vector3(dx,h*.423,-.491),Vector3(.063,h*.586,.04),"bronze",0.,0)
				if j%3==0:box(Vector3(dx,h*.76,-.494),Vector3(.061,h*.093,.054),"dim",0.,0)
			# Continuous breaks at floor level and uninterrupted vertical mullions.
			slab(Vector3(0.,h-cap*.5,0.),Vector3(sw+.036,cap,.872),"j_rib")
			box(Vector3(0.,h-.116,-.477),Vector3(sw+.038,.131,.169),"alloy")
			box(Vector3(0.,h-.271,-.471),Vector3(sw+.047,.074,.124),"bronze",0.,0)
			box(Vector3(0.,.183,.261),Vector3(sw,.239,.227),"j_seal")
			pop()
	for j in range(n+1):
		var x=(j-n*.5)*sw
		var wide=j in [0,n] or j%3==1
		slab(Vector3(x,full_height*.5,.091),Vector3(.243 if wide else .16,full_height,.671),"j_rib")
		slab(Vector3(x,full_height*.502,-.486),Vector3(.274 if wide else .186,full_height+.083,.599),"gunmetal")
		box(Vector3(x,full_height*.509,-.79),Vector3(.094,full_height-.712,.043),"j_edge",0.,0)
		if wide:
			for level in 3:
				push(Vector3(x,level*J_LEVEL+.468,.453))
				j_perforated_post(O,3.947,.119,"j_led" if j%2 else "j_lamp")
				pop()
		else:
			box(Vector3(x,full_height*.515,.438),Vector3(.061,full_height*.936,.056),"j_edge",0.,4)
	pop()
# The far facade follows every pressure-wall span, opening and mullion.
# Only the exterior metal, smoked glass and common floor breaks remain.
# The live roof beacons, rail and iris use the full geometry in both states.
func j_distant_pressure_skin():
	j_stage("Upper tower cladding")
	j_far_node=stage
	for k in j_tower.size():
		var a=j_tower[k]
		var b=j_tower[(k+1)%j_tower.size()]
		var width=a_span(a,b,J_DECK)
		var n=maxi(1,roundi(width/3.48))
		var sw=width/n
		for level in 3:
			var h=J_LEVEL
			var y=J_LEVEL*level
			var glazing=(level==2 and k in [1,2,4,5,7,8,10,11]) or (level==1 and k in [5,6,7])
			for j in n:
				var x=(j+.5-n*.5)*sw
				push(Vector3(x,y,.0))
				if glazing and not (k in [4,8] and j>=3 and j<=6):
					box(Y*.431,Vector3(sw+.014,.862,.507),"j_iron")
					box(Y*(h-.53),Vector3(sw+.014,1.06,.51),"j_iron")
					box(Y*(h-.198)*.5,Vector3(sw,h-1.922,.081),"j_smoke",.0,0)
					for s in [-1.,1.]:
						box(Vector3(s*sw*.414,(h-.198)*.5,-.061),Vector3(.181,h-1.922,.062),"topaz",.0,0)
				else:
					box(Vector3(.0,h*.5,-.093),Vector3(sw+.023,h,.578),"oxide" if (j+k)%3 else "j_oiled")
					var dx=.179*sw*(1. if j%2 else -1.)
					box(Vector3(dx,h*.514,-.397),Vector3(sw*.469,h*.842,.168),"gunmetal")
					box(Vector3(dx,h*.423,-.491),Vector3(.063,h*.586,.04),"bronze",.0,0)
					if j%3==0:box(Vector3(dx,h*.76,-.494),Vector3(.061,h*.093,.054),"dim",.0,0)
				pop()
			box(Vector3(.0,y+h-.116,-.477),Vector3(width+.038,.131,.169),"alloy")
			box(Vector3(.0,y+h-.271,-.471),Vector3(width+.047,.074,.124),"bronze",.0,0)
		for j in range(n+1):
			var wide=j in [0,n] or j%3==1
			var x=(j-n*.5)*sw
			box(Vector3(x,1.506*J_LEVEL,-.486),Vector3(.274 if wide else .186,3.*J_LEVEL+.083,.599),"gunmetal")
			box(Vector3(x,1.527*J_LEVEL,-.79),Vector3(.094,3.*J_LEVEL-.712,.043),"j_edge",.0,0)
		pop()
	var d=(J_STAIR_S+J_STAIR_N)*.5
	var ww=J_STAIR_R-J_STAIR_L
	var dd=J_STAIR_S-J_STAIR_N
	box(Vector3(J_STAIR_M,J_ROOF+1.77,d),Vector3(ww+.187,3.54,dd+.193),"j_rib")
	box(Vector3(J_STAIR_M,J_ROOF+3.812,d),Vector3(ww+.53,.55,dd+.48),"j_iron")
	a_flush()


func j_hangar_hull():
	j_stage("Launch plates and backbone")
	j_lower_skin()
	j_cut_plate(j_hole,J_BERTH,J_BERTH-.43,"j_deck","j_iron")
	j_cut_plate(j_sunwell,J_SERVICE,J_SERVICE-.473,"j_grate","j_rib")
	j_cut_plate(j_sunwell,J_ROOF,J_ROOF-.648,"granite","j_rib")
	# Raised seat for the wraparound rail and armoured lines that carry down the structure.
	for b in [[.193,1.051,.277,"j_iron"],[.047,.842,.119,"j_edge"],[-.618,1.276,.244,"gunmetal"]]:
		j_edge_line(j_tower,J_ROOF+b[0],b[1],b[2],b[3])
	for j in j_tower.size():
		var q=j_tower[j]
		var a=(q-Vector2(0.,14.)).normalized()
		var p=a_flat(q+a*.413,J_DECK)
		push(p,atan2(a.x,a.y))
		var hh=3.*J_LEVEL
		slab(Y*hh*.5,Vector3(1.07,hh+.29,1.023),"j_rib")
		slab(Y*hh*.532+Z*.541,Vector3(.562,hh-.704,.416),"oxide")
		box(Y*hh*.501+Z*.784,Vector3(.136,hh-.852,.122),"bronze")
		for level in 3:
			slab(Vector3(0.,level*J_LEVEL+.441,.371),Vector3(.972,.419,1.002),"alloy")
			box(Vector3(0.,level*J_LEVEL+.353,.895),Vector3(.683,.049,.06),"dim",0.,0)
		pop()
	j_stage("Launch tower pressure hull")
	j_hull_node=stage
	for j in j_tower.size():
		j_pane(j_tower[j],j_tower[(j+1)%j_tower.size()],j)
	j_distant_pressure_skin()

func j_gallery_railing(a:Vector2,b:Vector2,floor_y:float,top=false):
	var width=a_span(a,b,floor_y)
	barrier(O,width+.12,.221,0.,false,1.154)
	var post_spacing=1.375 if top else 1.082
	var n=maxi(1,roundi(width/post_spacing))
	for j in n:
		var x=(j*1./n-.5)*width
		stick(Vector3(x,.046,0.),Vector3(x,.976,.071),.067,.081,"j_iron")
		box(Vector3(x,.196,0.),Vector3(.157,.344,.172),"j_rib")
		box(Vector3(x,.997,.064),Vector3(.123,.121,.125),"j_edge")
	box(Y*.092,Vector3(width+.047,.169,.169),"j_rib")
	for y in [.371,.654,.943]:
		box(Y*y+Z*(y*.076),Vector3(width+.127,.043,.043),"j_iron",0.,4)
	box(Y*1.047+Z*.071,Vector3(width+.151,.084,.097),"j_edge")
	if top:
		box(Y*.516,Vector3(width,.837,.03),"j_guard",0.,0)
		box(Y*.216+Z*.063,Vector3(width,.036,.055),"j_low",0.,4)
	else:
		# Rectangular bands light the underside of each cantilever.
		slab(Vector3(0.,-.207,.013),Vector3(width+.051,.372,.253),"j_iron")
		var cells=maxi(2,int(width/.174))
		for k in cells:
			var x=((k+.5)/cells-.5)*width
			if k%14==12:continue
			var lamp="j_led" if k%5 else "j_lamp"
			box(Vector3(x,-.205,.013),Vector3(width/cells*.817,.104,.318),lamp,0.,0)
		box(Vector3(0.,-.415,0.),Vector3(width+.033,.084,.358),"j_edge")
	pop()
func j_on_rail(poly:PackedVector2Array,y:float,top=false):
	for j in poly.size():j_gallery_railing(poly[j],poly[(j+1)%poly.size()],y,top)

func j_bay_column(p:Vector2,a:float):
	push(a_flat(p,J_DECK),a)
	var h=2.*J_LEVEL-.43
	barrier(O,.594,.731,0.,false,h)
	slab(Y*h*.5,Vector3(.55,h,.639),"j_iron")
	for s in [-1.,1.]:
		slab(Vector3(.262*s,h*.5,0.),Vector3(.152,h,.736),"j_rib")
		box(Vector3(.244*s,h*.5,.373),Vector3(.061,h,.049),"j_edge",0.,4)
		box(Vector3(.226*s,h*.5,-.371),Vector3(.049,h,.041),"j_plate",0.,4)
	for j in 2:
		var y=j*J_LEVEL
		slab(Y*(y+.323),Vector3(.687,.64,.771),"j_rib")
		slab(Y*(y+.631),Vector3(.731,.094,.82),"j_plate")
		push(Vector3(0.,y+.698,.381))
		j_perforated_post(O,J_LEVEL-1.314,.104,"j_led")
		pop()
		stick(Vector3(0.,y+3.844,.259),Vector3(0.,y+5.146,1.442),.261,.248,"j_iron",1,X)
		stick(Vector3(0.,y+4.432,-.259),Vector3(0.,y+5.146,-1.25),.231,.352,"j_rib",1,X)
	pop()
func j_trilux(p:Vector3,angle:float,unit:float):
	# Three white triangles inset into one dark triangular coffer.
	push(p,angle)
	var z0=unit*.351
	var z1=-unit*.519
	var q0=Vector3(-.509*unit,.081,z0)
	var q1=Vector3(.509*unit,.081,z0)
	var q2=Vector3(0.,.081,z1)
	a_face([q0,q1,q2],-Y,"j_seal",true)
	var v=[q0,q1,q2]
	for j in 3:
		var q=v[j]
		var qn=v[(j+1)%3]
		stick(q,qn,.103,.169,"j_iron",0,Y)
		var mid=q.lerp(qn,.5)
		stick(Y*.014,mid-Y*.063,.023,.047,"j_edge",0,Y)
		var a=q.lerp(mid,.152)
		var b=q.lerp(v[(j+2)%3],.076)
		var c=q*.5
		var lamp_tri=[
			q*.751+Y*.005,
			(q*.43+qn*.392)+Y*.006,
			(q*.427+v[(j+2)%3]*.401)+Y*.005]
		for k in lamp_tri.size():lamp_tri[k].y=.026
		a_face(lamp_tri,-Y,"j_lamp",false)
	disk(Y*.012,.044,.044,"j_bronze",8,0.,0)
	pop()
func j_recess(p:Vector3,angle:float,w:float,d:float,side_lamps=true):
	push(p,angle)
	slab(Y*.13,Vector3(w,.233,d),"j_iron")
	slab(Y*.029,Vector3(w-.231,.094,d-.271),"j_rib")
	box(Y*.008,Vector3(w-.337,.042,d-.361),"j_seal",0.,0)
	var n=maxi(2,roundi(w/1.63))
	for s in [-1.,1.]:
		for j in n:
			var x=(j+.5-n*.5)*(w-.317)/n
			j_trilux(Vector3(x,-.134,s*(d*.5-.983)),PI if s<0. else 0.,1.421)
		if side_lamps:
			var count=maxi(1,roundi((d-3.591)/1.673))
			for j in count:
				var z=(j+.5-count*.5)*(d-3.591)/count
				j_trilux(Vector3(s*(w*.5-.941),-.134,z),PI*.5*s,1.482)
		box(Vector3(s*(w*.5-.113),-.074,0.),Vector3(.093,.103,d-.165),"j_oiled",0.,4)
		box(Vector3(0.,-.074,s*(d*.5-.11)),Vector3(w-.166,.103,.101),"j_oiled",0.,4)
	pop()
func j_deck_frames():
	j_stage("Stacked berths",-2)
	j_on_rail(j_hole,J_BERTH)
	for s in [-1.,1.]:
		for z in [2.679,10.908]:
			j_bay_column(Vector2(s*8.684,z),-s*PI*.5)
		j_bay_column(Vector2(s*8.785,15.276),PI)
		j_bay_column(Vector2(s*9.089,26.937),PI)
		for y in [J_BERTH-.613,J_SERVICE-.651]:
			var cut=.691 if y>J_BERTH else .0
			j_recess(Vector3((10.664+cut)*s,y,6.757),PI*.5,6.577,10.372-2.*cut)
			j_recess(Vector3(4.184*s,y,21.781),0.,7.773,12.622)
			slab(Vector3(s*13.364,y,2.69),Vector3(10.261,.442,.411),"j_rib")
			slab(Vector3(s*13.69,y,11.011),Vector3(10.017,.413,.437),"j_iron")
			slab(Vector3(s*8.848,y,21.12),Vector3(.573,.431,12.286),"j_iron")
		for level in 2:
			var base=J_DECK+level*J_LEVEL
			j_lighting(Vector3(s*9.044,base+3.336,3.712),"dfd8d0",1.745,6.188,.097)
			j_lighting(Vector3(s*12.265,base+3.972,9.487),"d4e1f0",2.016,6.892,.077)
			j_lighting(Vector3(s*16.846,base+3.951,6.314),"b7cce4",2.128,6.126)
			j_lighting(Vector3(s*4.633,base+4.073,17.296),"cbdcec",2.782,7.341,.134)
			j_lighting(Vector3(s*7.699,base+3.719,23.624),"f9c390",1.862,7.214)
			j_lighting(Vector3(s*3.574,base+3.029,29.736),"fff0ce",2.724,7.191)
			j_lighting(Vector3(s*10.556,base+3.558,17.641),"deebff",1.767,5.292)
			j_lighting(Vector3(s*6.472,base+3.658,.304),"f9d4a6",2.389,6.417)
	for j in 2:
		j_lighting(Vector3(0.,J_DECK+j*J_LEVEL+3.024,21.529),"a9bccf",2.022,7.746)
	a_flush()

# Each blade is a rigid triangular leaf with a physical pivot. The inner edge
# is tangent to the changing aperture, and the overlap is housed inside the ring.
const J_IRIS_CODE="""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D metal_tex:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D packed_tex:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 centre;
varying vec3 world_at;
varying vec3 blade_at;
void vertex() {
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	blade_at=VERTEX;
}
float stripe(float distance_,float width_) {
	return 1.-smoothstep(width_,width_+max(.002,fwidth(distance_)),abs(distance_));
}
void fragment() {
	vec2 world_delta=world_at.xz-centre.xz;
	if(dot(world_delta,world_delta)>49.21) discard;
	vec2 q=blade_at.xz;
	vec3 raw=texture(metal_tex,q*.481).rgb;
	vec3 data=texture(packed_tex,q*.481).rgb;
	float shade=dot(raw,vec3(.299,.587,.114));
	float rim=1.-smoothstep(.046,.061,q.x);
	float groove=max(stripe(q.x-.094,.015),stripe(q.x-.369,.011));
	float bars=max(stripe(q.x-.199,.028),stripe(q.x+.756*q.y+2.882,.029));
	float notch=stripe(q.x+.756*q.y+2.944,.059);
	float steel=.712+.529*shade+.118*data.x;
	vec3 c=mix(vec3(.142,.134,.122),vec3(.244,.225,.187),.13+.42*smoothstep(.261,.289,q.x));
	c=mix(c,vec3(.046,.051,.06),max(notch,groove));
	c=mix(c,vec3(.398,.321,.228),max(rim,bars));
	float inset=step(.048,mod(-q.y,.413))*stripe(q.x-.239,.023);
	c=mix(c,vec3(.033,.044,.057),inset);
	ALBEDO=steel*c;
	ROUGHNESS=.34+.27*data.g-.081*rim;
	METALLIC=.58+.14*bars;
	AO=.784+.195*data.r;
}
"""

const J_SHAFT_LIGHT_CODE="""
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform float flux=0.;
uniform vec3 warm:source_color=vec3(1.,.857,.619);
varying vec3 lp;
void vertex(){lp=VERTEX;}
void fragment() {
	float axial=smoothstep(-.5,.5,lp.y);
	float w=(.34+.65*axial)*.14;
	float a=atan(lp.x,lp.z);
	float angular=.58+.223*cos(8.*a)+.101*cos(23.*a-.061*TIME)+.047*cos(91.*a);
	float r=clamp(abs(dot(normalize(NORMAL),normalize(VIEW)))*1.344,.0,1.);
	ALBEDO=warm;
	ALPHA=flux*angular*w*r*axial*(1.-smoothstep(.43,.5,lp.y));
}
"""
func j_flight_switch(p:Vector3,a:float,id:String,caption:String,yes:String,no:String,on:bool,width=1.917):
	# Compact angled switches sit above a metal fascia. Their press targets point
	# away from the machinery, so no switch can be operated from the hatch itself.
	push(p,a)
	var lock_id=id
	var origin=Vector3(0.,1.134,.217)
	var s=site("machine",origin,caption,width*.499,3.546,Z)
	s["device"]=lock_id
	if not pier_controls.has(id):
		pier_controls[id]={"name":J_SHAFT_TITLE,"on":on,"yes":yes,"no":no,"at":s.at,"k":1. if on else 0.,"timer":0.}
	j_controls.append(s)
	barrier(O,width+.081,.858,0.,false,1.294)
	shade(O,width*1.463,1.953)
	prism(Y*.094,width+.084,.181,.857,.148,"j_iron")
	prism(Y*.247,width-.163,.123,.729,.203,"j_bronze")
	for side in [-1.,1.]:
		stick(Vector3(side*width*.211,.26,.056),Vector3(side*width*.389,1.102,-.171),.187,.441,"j_rib")
		stick(Vector3(side*width*.186,.33,.14),Vector3(side*width*.318,.966,.191),.062,.128,"j_edge",4)
	slab(Vector3(0.,.611,-.079),Vector3(width*.597,.769,.218),"j_iron")
	push(Vector3(0.,1.107,0.),Basis(X,.34))
	slab(O,Vector3(width,.196,.842),"j_bronze")
	slab(Y*.099,Vector3(width-.084,.077,.763),"j_iron")
	for k in 3:
		for j in 7:
			var x=(j-3.)*width*.088
			var z=.137*(k-1.)
			box(Vector3(x,.157,z),Vector3(width*.071,.06,.101),"j_edge" if k%2 else "j_plate",0.,4)
			if k!=2 or j%3==0:
				box(Vector3(x,.189,z),Vector3(width*.048,.012,.037),"j_warm" if (k+j)%4==0 else "j_led",0.,2)
	for side in [-1.,1.]:
		var x=side*width*.402
		disk(Vector3(x,.191,-.041),.128,.139,"j_rib",12,0.,4)
		disk(Vector3(x,.266,-.041),.098,.033,"j_orange" if side<0. else "j_flight_blue",12,0.,4)
		box(Vector3(x,.296,-.041),Vector3(.139,.063,.078),"j_edge",0.,4)
		for j in 3:box(Vector3(x+.07*(j-1.),.173,.186),Vector3(.058,.051,.118),"j_guide",0.,4)
	pop()
	slab(Vector3(0.,1.443,-.339),Vector3(width-.194,.384,.114),"j_rib",Basis(X,-.197))
	slab(Vector3(0.,1.447,-.263),Vector3(width-.263,.267,.062),"j_shoe",Basis(X,-.197))
	var short_label="ROOF IRIS"
	if id==J_SLOT:short_label="GATE TRANSFER"
	elif id==J_PUMP:short_label="ACTUATORS"
	elif id==J_HOIST:short_label="RECOVERY WINCH"
	elif id==J_ROOF_TEST:short_label="BEACONS"
	text3(short_label,Vector3(0.,1.471,-.222),.117,AMBER,Basis(X,-.197),TYPE,14.883)
	var panel=child("Status light",Vector3(0.,1.399,-.214))
	box(O,Vector3(width*.606,.023,.019),"mint",0.,0)
	end_child()
	mechanisms.append([id,"light",panel,null])
	panel.visible=on
	pop()

func j_iris_leaf_mesh()->ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners=[Vector3(-.045,0.,.14),Vector3(-.045,0.,-8.757),Vector3(5.53,.0,-2.358)]
	var dy=Y*.0155
	add_face(st,[corners[0]+dy,corners[1]+dy,corners[2]+dy],Y)
	add_face(st,[corners[0]-dy,corners[1]-dy,corners[2]-dy],-Y)
	for j in 3:
		var p=corners[j]
		var q=corners[(j+1)%3]
		add_face(st,[p+dy,q+dy,q-dy,p-dy],Y.cross(q-p))
	st.index()
	return st.commit()
func j_iris():
	j_stage("Rotor chamber and daylight iris")
	j_iris_node=stage
	var m=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code=J_IRIS_CODE
	m.shader=shader
	m.set_shader_parameter("metal_tex",load("res://assets/patina_color.jpg"))
	m.set_shader_parameter("packed_tex",load("res://assets/patina_arm.jpg"))
	m.set_shader_parameter("centre",here(J_BLADE_ORIGIN))
	mats["j_aperture"]=m
	var leaf_mesh=j_iris_leaf_mesh()
	for i in J_BLADE_N:
		var theta=J_BLADE_STEP*i
		var pivot=J_BLADE_ORIGIN+face(theta)*J_SLOT_RADIUS+Y*(i-3.5)*.0413
		var mesh=unique(leaf_mesh,pivot,m,theta,true)
		j_blades.append([mesh,theta])
	var bevel=j_octagon(J_APOTHEM-.061)
	var inner=j_octagon(J_APOTHEM+.123)
	var outer=j_octagon(J_APOTHEM+.871)
	j_edge_line(bevel,J_SERVICE-.505,.197,.135,"j_edge")
	j_edge_line(j_sunwell,J_SERVICE-.411,.214,.068,"j_iron")
	j_edge_line(inner,J_SERVICE-.028,.328,.149,"j_oiled")
	j_edge_line(inner,J_SERVICE+.127,.427,.16,"j_edge")
	# Deep lower ring. A wide break separates the paired light bars at every corner.
	for i in 8:
		var a=outer[i]
		var b=outer[(i+1)%8]
		var w=a_span(a,b,J_SERVICE)
		slab(Vector3(0.,-.763,0.),Vector3(w+.191,.711,1.146),"j_iron")
		slab(Vector3(0.,-.564,-.282),Vector3(w-.219,.212,.73),"j_oiled")
		slab(Vector3(0.,-.871,-.599),Vector3(w-.163,.293,.149),"j_shoe")
		for s in [-1.,1.]:
			var mid=.237*w*s
			slab(Vector3(mid,-.827,-.663),Vector3(.425*w,.263,.123),"j_rib")
			for k in 18:
				var x=mid+(k-8.5)*.022*w
				box(Vector3(x,-.812,-.741),Vector3(.01684*w,.16,.046),"j_led" if k%3 else "j_lamp",0.,0)
			box(Vector3(mid,-1.141,-.359),Vector3(w*.419,.09,.147),"j_oiled")
			for j in 3:
				var x=mid+(j-1.)*.0911*w
				box(Vector3(x,-1.154,-.423),Vector3(.0572*w,.064,.061),"j_guide",0.,4)
			# Massive hinge lug keyed to the stationary ring.
			slab(Vector3(w*.454*s,-.844,-.16),Vector3(.571,1.164,.988),"j_rib")
			slab(Vector3(w*.454*s,-1.212,-.305),Vector3(.499,.432,.975),"j_plate")
			box(Vector3(w*.454*s,-1.496,-.399),Vector3(.341,.094,.382),"j_iron")
			disk(Vector3(w*.454*s,-1.581,-.399),.151,.106,"j_edge",12)
		pop()
	# Diffuse ribbons in the daylight well. The beam reads as depth when the
	# slatted opening is lit, and fades with the effective area of the aperture.
	var ray_shader=Shader.new()
	ray_shader.code=J_SHAFT_LIGHT_CODE
	for j in 3:
		var glow_mat=ShaderMaterial.new()
		glow_mat.shader=ray_shader
		var frustum=CylinderMesh.new()
		frustum.top_radius=.5
		frustum.bottom_radius=.671
		frustum.height=1.
		frustum.cap_bottom=false
		frustum.cap_top=false
		frustum.radial_segments=32
		frustum.rings=0
		var beacon=unique(frustum,J_BLADE_ORIGIN-Y*5.313,glow_mat,0.,false)
		var wide=10.516-2.431*j
		beacon.scale=Vector3(wide,10.662,wide)
		j_light_shafts.append([glow_mat,beacon,wide])
	for n in 4:
		var p=J_BLADE_ORIGIN+face(n*PI*.5)*2.571-Y*1.443
		var beam=j_lighting(p,"ffe6b6",0.,11.889,.053)
		beam.light_size=.557
		beam.light_specular=.001
		j_suns.append([beam,8.002])
	var kick=j_lighting(J_BLADE_ORIGIN-Y*6.547,"ffe0af",.0,10.523,.071)
	kick.light_size=.454
	kick.light_specular=.001
	j_suns.append([kick,8.954])

func j_sunwell_shutters():
	j_stage("Louvred launch well")
	j_sunwell_node=stage
	var low=J_SERVICE+.17
	var high=J_ROOF-.42
	var h=high-low
	var rim=j_octagon(J_APOTHEM+.132)
	var outer=j_octagon(J_APOTHEM+.379)
	for j in 8:
		var a=rim[j]
		var b=rim[(j+1)%8]
		var w=a_span(a,b,low)
		# Flush safety glazing makes the maintenance gallery visible through the fins.
		box(Vector3(0.,h*.5,.027),Vector3(w+.039,h,.053),"j_guard",0.,0)
		for k in range(7):
			var x=(k-3.)*w/6.
			box(Vector3(x,h*.5,.0),Vector3(.092 if k%2 else .148,h,.296),"j_plate")
			box(Vector3(x,h*.5,-.157),Vector3(.064,h,.055),"j_edge",0.,4)
		for k in range(23):
			var y=(k+.5)*h/23.
			var cap=k%4==0
			var lit=k in [2,9,16,21] and j%2==0
			slab(Vector3(0.,y,-.132),Vector3(w-.017,.113 if cap else .044,.186),"j_edge" if cap else "j_plate",Basis(X,.24))
			if cap:
				box(Vector3(0.,y+.046,-.226),Vector3(w-.069,.033,.036),"j_bright",0.,4)
			if lit:
				box(Vector3(0.,y,.174),Vector3(w-.37,.091,.043),"j_day",0.,0)
		for s in [-1.,1.]:
			slab(Vector3(s*w*.485,h*.5,.128),Vector3(.236,h,.512),"j_rib")
			stick(Vector3(s*w*.45,.189,.142),Vector3(s*w*.31,.713,.176),.128,.164,"j_bronze")
		for z in [-.272,.281]:
			for y in [.214,h-.151]:
				box(Vector3(0.,y,z),Vector3(w+.106,.122,.286),"j_rib")
		pop()
		var lamp=j_lighting(a_flat((a+b)*.5,low+3.168)-Vector3((a.x+b.x)*.5,.0,(a.y+b.y)*.5-J_AXIS.y).normalized()*.746,"ffedbf",.0,6.532,.037)
		lamp.light_size=.674
		lamp.light_specular=.006
		j_suns.append([lamp,5.886])
	j_close_poly(outer,J_SERVICE,5.621,.169)
	j_edge_line(j_sunwell,J_ROOF-.093,.584,.369,"j_bronze")
	j_edge_line(rim,J_ROOF+.067,.4,.119,"j_edge")
	j_on_rail(outer,J_ROOF,true)

func j_transfer_hatch():
	j_stage("Gate and flight deck interlock")
	j_hatch_node=stage
	# The 7.3 by 11.8 m floor opening is cut through both the gate ceiling and
	# the polished flight deck. Leaves retract into the floor on the +/-X axis.
	var w=A_HATCH.x
	var d=A_HATCH.y
	var c=a_flat(J_AXIS,J_DECK)
	for s in [-1.,1.]:
		var q=c+X*s*w*.5
		var panel=child("Transfer hatch leaf",q)
		j_floor_leaves.append([panel,panel.position,s])
		box(-Y*.253,Vector3(w-.023,.441,2.*d-.056),"j_iron")
		for k in 7:
			var z=(k-3.)*(2.*d-.117)/7.
			slab(Vector3(.0,-.044,z),Vector3(w-.094,.072,(2.*d-.121)/7.-.037),"j_oiled")
			# Colour and segmented ribs visible on the ceiling of the gate room.
			slab(Vector3(.0,-.489,z),Vector3(w-.152,.079,2.*d/7.-.086),"a_column")
			box(Vector3(.0,-.543,z),Vector3(w-.469,.049,.062),"a_glint",0.,4)
			for edge in [-1.,1.]:
				slab(Vector3(edge*(w*.5-.364),-.008,z),Vector3(.143,.024,.693),"j_bronze",0.,4)
				box(Vector3(edge*(w*.5-.367),-.556,z+.427),Vector3(.043,.029,.362),"a_amber",0.,4)
				box(Vector3(edge*(w*.5-.365),.006,z),Vector3(.055,.028,.357),"j_edge",0.,4)
		for edge in [-1.,1.]:
			box(Vector3(edge*(w*.5-.068),-.039,.0),Vector3(.092,.088,2.*d-.138),"j_edge",0.,4)
			box(Vector3(edge*(w*.5-.091),-.54,.0),Vector3(.13,.061,2.*d-.163),"a_mullion",0.,4)
		for col in [-1.,1.]:
			var x=.519*col
			box(Vector3(x,.002,.0),Vector3(.067,.024,2.*d-.285),"j_seal",0.,4)
			for j in range(8):
				var z=(j-3.5)*1.381
				box(Vector3(x,.021,z),Vector3(.038,.017,.931),"j_edge",0.,4)
		end_child()
		var q1=c+X*s*(w+.112)
		box(q1-Y*.269,Vector3(.198,.591,2.*d+.424),"j_bronze")
		box(q1+Y*.028,Vector3(.147,.048,2.*d+.364),"j_edge")
		for j in 27:
			var z=(j-13.)*.422
			box(q1+Z*z+Y*.057,Vector3(.078,.023,.209),"j_orange" if j%3 else "j_iron",0.,4)
		var end=c+Z*s*(d+.122)
		box(end-Y*.269,Vector3(w*2.+.126,.586,.208),"j_bronze")
		box(end+Y*.031,Vector3(w*2.+.171,.047,.151),"j_edge")
		for k in 15:
			box(end+X*(k-7.)*.453+Y*.062,Vector3(.193,.023,.073),"j_orange" if k%3 else "j_iron",0.,4)
	# Rising perimeter interlock. While closed, the hatch is fully walkable.
	j_fall_guard=child("Retracting launch safety field",c)
	for j in j_slot.size():
		var a=j_slot[j]-J_AXIS
		var b=j_slot[(j+1)%j_slot.size()]-J_AXIS
		var length=a_span(a,b)
		box(Y*.572,Vector3(length+.079,1.117,.023),"j_guard",0.,0)
		for y in [.177,.553,1.074]:
			box(Y*y,Vector3(length+.044,.029,.042),"j_guide",0.,0)
		for k in range(ceili(length/.563)):
			var x=-length*.5+.531*k
			box(Vector3(x,1.168,.0),Vector3(.344,.036,.033),"j_warm",0.,0)
		barrier(O,length+.226,.187,0.,false,1.177)
		j_transfer_stop.append(obstacles.back())
		obstacles.back()[5]=-1400.
		pop()
	end_child()
	j_fall_guard.visible=false
	j_fall_guard.scale.y=.001
	# Paired working stations. Their faces turn away from the swept opening.
	j_flight_switch(Vector3(-2.379,J_DECK,14.271),-.23,J_SLOT,"Operate transfer hatch","Opening toward the Gate Room","Closing the transfer hatch",false,1.98)
	j_flight_switch(Vector3(2.379,J_DECK,14.271),.23,J_IRIS,"Operate roof iris","Retracting the iris","Closing the iris",false,1.98)
	j_lighting(Vector3(0.,J_DECK+2.751,14.741),"f0ca99",2.39,5.662,.061)

func skiff_hangar():
	if j_ready:return
	a_catalog()
	j_catalog()
	j_register()
	j_hangar_hull()
	j_stairwell()
	j_deck_frames()
	j_iris()
	j_sunwell_shutters()
	j_transfer_hatch()
	j_ships()
	j_landing_probe()
	j_launch_equipment()
	j_service_deck()
	j_roof_deck()
	a_flush()
	if OS.has_feature("web") or OS.get_cmdline_user_args().has("--camera-decks"):j_init_camera_decks()
	skiff_effects(0.)

func j_move_iris(dt:float):
	var current=1. if pier_controls[J_IRIS].on else 0.
	j_iris_held=j_in_iris_zone() and j_open_amount!=current
	if j_in_iris_zone():current=j_open_amount
	j_open_amount=move_toward(j_open_amount,current,dt/J_PHASE_TIME)
	var k=smoothstep(0.,1.,j_open_amount)
	var sun=clampf(a_daylight,0.,1.)
	if is_equal_approx(k,j_previous_pose) and is_equal_approx(sun,j_thermal_point):return
	j_previous_pose=k
	j_thermal_point=sun
	var exposure=k*(.118+.882*sun)
	for row in j_blades:
		row[0].basis=rot(row[1]-J_BLADE_TRAVEL*k)
	for row in j_suns:
		# Closed shutters reflect work light. Opening them adds direct daylight.
		var bounce=.333 if row[0].global_position.y<A_ROOT.y+J_SERVICE else .012
		row[0].light_energy=row[1]*lerpf(bounce,1.,exposure)
	for row in j_light_shafts:
		var size=maxf(.02,row[2]*sin(k*1.367))
		row[0].set_shader_parameter("flux",exposure)
		row[1].visible=exposure>.012
		row[1].scale=Vector3(size,10.662,size)

func on_transfer_plate()->bool:
	var v=feet-A_ROOT
	return absf(v.y-J_DECK)<.534 and absf(v.x)<A_HATCH.x+.504 and absf(v.z-J_AXIS.y)<A_HATCH.y+.504
# Stand-clear interlocks (Unreal Hangar.cpp), measured on the Godot openings plus a margin.
# A door holds its current position, either direction, while the player is in its zone.
func j_in_hatch_zone()->bool:
	var v=feet-A_ROOT
	return v.y>J_DECK-1.8 and v.y<J_DECK+2.7 and absf(v.x)<A_HATCH.x+.8 and absf(v.z-J_AXIS.y)<A_HATCH.y+.8
func j_in_iris_zone()->bool:
	var v=feet-A_ROOT
	return v.y>J_SERVICE-1.8 and v.y<J_SERVICE+2.3 and Vector2(v.x,v.z).distance_to(J_AXIS)<J_SLOT_RADIUS+.68
func j_in_pallet_zone()->bool:
	# The recovery gantry's own full-height barrier; on foot the player cannot get inside.
	var v=feet-A_ROOT-J_STATION
	return v.y>-.5 and v.y<2.5 and absf(v.x)<2.1 and absf(v.z)<1.5
func stand_clear(id:String)->String:
	if id==J_HOIST and j_in_pallet_zone():return "Stand clear of the pallet"
	if (id==J_SLOT and j_in_hatch_zone()) or (id==J_IRIS and j_in_iris_zone()):return "Stand clear of the opening"
	return ""
func service_devices(dt:float,t:float):
	var hold=pier_controls.has(J_HOIST) and j_in_pallet_zone()
	var k=pier_controls[J_HOIST].k if hold else 0.
	super.service_devices(dt,t)
	if hold:pier_controls[J_HOIST].k=k
func j_move_transfer(dt:float):
	var opening=pier_controls[J_SLOT].on
	j_hatch_held=j_in_hatch_zone() and j_floor_amount!=(1. if opening else 0.)
	if j_in_hatch_zone():return
	j_floor_amount=move_toward(j_floor_amount,1. if opening else 0.,dt/2.406)
	if is_equal_approx(j_previous_transfer,j_floor_amount):return
	j_previous_transfer=j_floor_amount
	j_slot_open=j_floor_amount>.004
	var k=smoothstep(.121,1.,j_floor_amount)
	var unlatch=smoothstep(.073,.189,j_floor_amount)
	j_fall_guard.visible=j_slot_open
	j_fall_guard.scale.y=maxf(.002,smoothstep(.001,.143,j_floor_amount))
	for ob in j_transfer_stop:ob[5]=A_ROOT.y+J_DECK if j_slot_open else -1400.
	for row in j_floor_leaves:
		row[0].position=row[1]+X*(row[2]*3.746*k)-Y*.061*unlatch
		row[0].scale.y=1.-.169*unlatch

func a_bay_sealed()->bool:
	return j_ready and j_floor_amount<.002 and not j_slot_open

# Project the target's enclosing box onto the relevant floor. Keep the
# conservative rectangle including extremal corners at both heights.
func j_aperture(p:Vector3,q:Vector3,h:Vector3,y:float,centre:Vector2,span:Vector2)->bool:
	if (p.y-y)*(q.y-y)>=.0 or absf(q.y-y)<=h.y+.073:return true
	var start=xx(p)
	var end=xx(q)
	var a=(y-p.y)/(q.y-h.y-p.y)
	var b=(y-p.y)/(q.y+h.y-p.y)
	var m=start.lerp(end,a)-centre
	var n=start.lerp(end,b)-centre
	var r=span+xx(h)*maxf(a,b)
	return minf(m.x,n.x)<=r.x and maxf(m.x,n.x)>=-r.x and minf(m.y,n.y)<=r.y and maxf(m.y,n.y)>=-r.y

func j_clear_line(p:Vector3,q:Vector3,h:Vector3)->bool:
	if not j_aperture(p,q,h,J_BERTH,Vector2(.0,7.6),Vector2(8.1,7.95)):return false
	if not j_aperture(p,q,h,J_DECK,J_AXIS,Vector2(3.79,6.07)):return false
	if not j_aperture(p,q,h,J_SERVICE,J_AXIS,Vector2(7.3,7.3)):return false
	return j_aperture(p,q,h,J_ROOF,J_AXIS,Vector2(7.3,7.3))

# Test the aperture rather than the whole joined cabin mesh. An eye in
# the ship or a moving door keeps the complete connected interior.
func j_can_see(p:Vector3,q:Vector3,h:Vector3)->bool:
	var d=q-p
	for n in j_eye_planes:
		if n.dot(d)+n.abs().dot(h)<-.18:return false
	return j_clear_line(p,q,h)

func j_eye_frustum():
	var f=-cam.global_basis.z
	var r=cam.global_basis.x
	var u=cam.global_basis.y
	var size=cam.get_viewport().get_visible_rect().size
	var ratio=size.x/maxf(size.y,1.)
	var hy=tan(deg_to_rad(cam.fov*.5))
	if cam.keep_aspect==Camera3D.KEEP_WIDTH:hy/=minf(1.,ratio)
	var hx=hy*maxf(ratio,16./9.)
	j_eye_planes=[f,f*hx+r,f*hx-r,f*hy+u,f*hy-u]


# On WebGL, removing and re-inserting the entire bay in the spatial
# index stalls the first view through the iris. Keep static geometry
# registered and select it on the main camera at the same thresholds.
const BAY_LAYER=14
const PLANT_LAYER=15
var j_camera_decks=false
var j_local_lights={BAY_LAYER:[],PLANT_LAYER:[]}
func j_assign_layer(deck:Node3D,layer:int):
	for part in deck.find_children("*","GeometryInstance3D",true,false):
		part.layers=1<<(layer-1)
	# Keep the lamps' own state independent from the camera. This also
	# preserves interaction-driven light changes while the bay is hidden.
	var rig=Node3D.new()
	deck.add_child(rig)
	for lamp in deck.get_children():
		if lamp is Light3D:lamp.reparent(rig,false)
	j_local_lights[layer].append(rig)
func j_init_camera_decks():
	for deck in j_interior:j_assign_layer(deck,BAY_LAYER)
	for row in j_private_layers:j_assign_layer(row[0],PLANT_LAYER if row[1]>=2 else BAY_LAYER)
	j_camera_decks=true
func j_select_layer(layer:int,enabled:bool):
	if cam.get_cull_mask_value(layer)==enabled:return
	cam.set_cull_mask_value(layer,enabled)
	for rig in j_local_lights[layer]:rig.visible=enabled

func j_visible_decks():
	if not cam:return
	var p=cam.position-A_ROOT
	var radial=xx(p)-Vector2(0.,14.)
	var nearby_bay=radial.length_squared()<4900. and p.y<J_ROOF+7.7
	var under=p.y<J_DECK-.301
	var over=p.y>J_SERVICE-.274
	var from_upper=over and j_open_amount>.005 and nearby_bay
	var from_lower=under and j_slot_open and nearby_bay
	var interior=nearby_bay and (not under and not over or from_upper or from_lower)
	var plant=nearby_bay and p.y>J_BERTH-.91
	if j_camera_decks:
		j_select_layer(BAY_LAYER,interior)
		j_select_layer(PLANT_LAYER,plant)
	else:
		for deck in j_interior:deck.visible=interior
		for row in j_private_layers:row[0].visible=plant if row[1]>=2 else interior
	var d=radial.length_squared()
	var core=absf(p.x)<12.014 and p.z>-.15 and p.z<28.712
	var below=under and core and p.y> -1. and a_bay_sealed()
	var outside=d>26.*26.
	var stair=not below and (not under or outside or p.y>J_DECK-2.7)
	var sealed_above=core and not under and p.y<J_SERVICE-.65 and j_open_amount<.002
	var closed_slot=(p.y>J_SERVICE+.18 and j_open_amount<.002 and core)
	var far=d+(p.y-20.)*(p.y-20.)>126.*126.
	j_hull_node.visible=not below and not far
	j_far_node.visible=not below and far
	j_stairs_node.visible=stair and not far
	j_hatch_node.visible=not closed_slot and (not far or p.y>J_DECK)
	j_roof_node.visible=not below and not sealed_above
	for node in j_roof_trim:node.visible=not far
	j_sunwell_node.visible=not below and not sealed_above and (not far or p.y>J_DECK)
	j_iris_node.visible=not below and (not far or p.y>J_DECK)
	if not interior:return
	j_eye_frustum()
	for item in j_cabin_data:
		var v=item.inv*p
		var aboard=absf(v.x)<2.219 and absf(v.y-1.641)<1.829 and v.z> -5.931 and v.z<5.037
		var connected=aboard or item.access>.0
		var bow=connected or (v.z< -3.843 and j_can_see(p,item.nose,item.nose_radius))
		var stern=connected or (v.z>4.207 and j_can_see(p,item.tail,item.tail_radius))
		item.fore.visible=bow
		item.aft.visible=stern
		item.inside.visible=bow or stern
		if not item.inside.visible:continue
		var distance=v.distance_squared_to(Vector3(.0,1.332,-1.931 if bow else 2.457))
		var use_lod=not connected and distance>(110.25 if item.lightweight else 144.)
		if item.lightweight!=use_lod:
			item.lightweight=use_lod
			for m in item.trim:m[0].mesh=m[2] if use_lod else m[1]


func skiff_effects(delta:float):
	if not j_ready or not j_fall_guard:return
	j_move_iris(delta)
	j_move_transfer(delta)
	j_open_doors(delta)
	j_working_parts(delta)
	j_cooling(delta)
	j_beacon_cycle(delta)
	j_visible_decks()

# The central fleet uses an eleven-metre projection. Its folded skin and
# pressure cabin are constructed in ship coordinates, facing local -Z.
# The bowed screen spans the full nose. Nothing caps the walkable hatch.
func j_body(t:float,z:float,out=.0)->Vector3:
	var c=cos(t)
	var tight=1.-.058*smoothstep(3.514,J_AFT,z)-.052*smoothstep(3.261,-J_FORE,-z)
	var h=(1.647*tight+out) if c>0. else 1.795+out
	return Vector3((2.023*tight+out)*sin(t),maxf(.021,J_CENTRE+h*c),z)

func j_skin(a:float,b:float,z0:float,z1:float,m:String,t:float,interior=false):
	var p=j_body(a,z0,t)
	var q=j_body(b,z0,t)
	var v=j_body(b,z1,t)
	var w=j_body(a,z1,t)
	var n=(w-p).cross(q-p)
	if n.length_squared()<.000000001:return
	flight_panel(m,[p,q,v,w],-n if interior else n)

func j_trim_plate(s:float,points:Array,height:float,paint:String):
	# Angle-space plating, segmented along the arc to retain a cylindrical
	# silhouette even when the slot cut into a panel is very long.
	var poly=PackedVector2Array()
	var start=PI
	var stop=.0
	for i in range(0,points.size(),2):
		var v=Vector2(points[i],points[i+1])
		poly.append(v)
		start=minf(start,v.y)
		stop=maxf(stop,v.y)
	var n=maxi(1,ceili((stop-start)/.088))
	for k in n:
		var floor_a=lerpf(start,stop,float(k)/n)-.000005
		var ceil_a=lerpf(start,stop,float(k+1)/n)+.000005
		var segments=[-4.27,-3.813,-3.251,3.533,4.134,4.523,4.841]
		for g in segments.size()-1:
			var window=j_rectangle(segments[g],floor_a,segments[g+1],ceil_a)
			for part in Geometry2D.intersect_polygons(poly,window):
				if part.size()<3:continue
				var triangles=Geometry2D.triangulate_polygon(part)
				for j in range(0,triangles.size(),3):
					var line=[]
					for i in 3:
						var v=part[triangles[j+i]]
						line.append(j_body(v.y*s,v.x,height))
					var normal=(line[1]-line[0]).cross(line[2]-line[0])
					var a=(floor_a+ceil_a)*.5
					if normal.dot(Vector3(sin(a)*s,cos(a),.0))<.0:normal=-normal
					if normal.length_squared()>.0000000001:flight_panel(paint,line,normal)
	var winding=-1. if Geometry2D.is_polygon_clockwise(poly) else 1.
	for j in poly.size():
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		var count=maxi(1,ceili(maxf(absf(a.y-b.y)/.083,absf(a.x-b.x)/.424)))
		for k in count:
			var v=a.lerp(b,k*1./count)
			var w=a.lerp(b,(k+1.)/count)
			var p=j_body(v.y*s,v.x,height)
			var q=j_body(w.y*s,w.x,height)
			var x=j_body(v.y*s,v.x,.0)
			var y=j_body(w.y*s,w.x,.0)
			var side=(x-p).cross(q-p)*s*winding
			if side.length_squared()>.0000000001:flight_panel("j_oxide",[p,q,y,x],side)

func j_hull_skin():
	var sections=[J_FORE,-3.82,-3.243,-2.679,-1.228,.0,1.741,3.093,3.584,4.138,4.521,J_AFT]
	var circle=64
	for k in circle:
		var a=TAU*k/circle
		var b=TAU*(k+1)/circle
		for j in sections.size()-1:
			var z=sections[j]
			j_skin(a,b,z,sections[j+1],"j_shoe",.0)
			j_skin(a,b,z,sections[j+1],"j_oxide" if j not in [3,4,6,7] else "j_tarnish",-.129,true)
		for row in [[J_FORE+.08,.063],[.027,.121],[4.452,.167],[-3.318,.106]]:
			j_skin(a,b,row[0],row[0]+row[1],"j_oiled",-.157,true)
		var t=(a+b)*.5
		var dir=Vector3(sin(t),cos(t),.0)
		var r=j_body(a,J_AFT)
		var q=j_body(b,J_AFT)
		var edge=[]
		for u in [a,b]:
			var v=Vector3(sin(u),cos(u),.0)
			var dist=1./maxf(absf(v.x)/.918,absf(v.y)/(1.064 if v.y>=.0 else 1.003))
			edge.append(Vector3(.0,1.077,J_AFT)+v*dist)
		flight_panel("j_armour",[r,q,edge[1],edge[0]],Z)
		flight_panel("j_oxide",[r-Z*.176,q-Z*.176,edge[1]-Z*.176,edge[0]-Z*.176],-Z)
		flight_panel("j_rib",[edge[0],edge[1],edge[1]-Z*.176,edge[0]-Z*.176],-dir)
		for h in [[.0,.114,.037,"j_edge"],[.151,.255,.054,"j_oxide"],[.288,.333,.042,"j_iron"],[.722,.869,.068,"j_olive"],[.904,.993,.051,"j_iron"]]:
			var p0=r.lerp(edge[0],h[0])
			var p1=r.lerp(edge[0],h[1])
			var q0=q.lerp(edge[1],h[0])
			var q1=q.lerp(edge[1],h[1])
			var thickness=h[2]*Z
			flight_panel(h[3],[p0+thickness,p1+thickness,q1+thickness,q0+thickness],Z)
			flight_panel("j_oxide",[p0,q0,q0+thickness,p0+thickness],dir)
			flight_panel("j_oxide",[p1,q1,q1+thickness,p1+thickness],-dir)
	# Jigsaw seams over the surface of the folded drive pods.
	for s in [-1.,1.]:
		for row in 3:
			var a=.007+.224*row
			var b=a+.208
			var cuts=[J_FORE+.013,-3.456+row*.174,-1.195-row*.111,1.519-row*.384,3.721-.136*row,4.549,J_AFT-.012]
			for j in cuts.size()-1:
				var left=cuts[j]+.019
				var right=cuts[j+1]-.019
				j_trim_plate(s,[left,a,right,a,right,b,left,b],.056+.009*row,"j_armour" if row!=0 or j%2 else "j_olive")
		j_trim_plate(s,[J_FORE+.018,.676,-3.169,.676,-2.913,.778,-1.206,.778,-.764,.93,-.901,1.051,-3.269,1.051,-3.47,1.108,J_FORE+.018,1.108],.064,"j_armour")
		j_trim_plate(s,[-3.108,.676,3.586,.676,3.747,.739,4.729,.739,4.729,.978,4.154,.978,4.026,.908,2.537,.908,2.346,.961,.316,.961,.155,.908,-.715,.908,-1.175,.752,-2.894,.752],.084,"j_armour")
		j_trim_plate(s,[J_FORE+.019,1.127,-3.45,1.127,-3.272,1.074,-.85,1.074,-.725,.933,.135,.933,.309,.983,.866,.983,1.208,1.168,.92,1.303,-1.635,1.303,-1.829,1.356,-3.406,1.356,-3.593,1.432,J_FORE+.019,1.432],.092,"j_olive")
		j_trim_plate(s,[.927,.983,2.377,.983,2.576,.933,4.001,.933,4.122,1.011,4.728,1.011,4.728,1.323,3.568,1.323,3.418,1.375,2.816,1.375,2.488,1.198,1.259,1.198],.083,"j_armour")
		j_trim_plate(s,[J_FORE+.019,1.457,-3.571,1.457,-3.368,1.381,-1.809,1.381,-1.631,1.332,.874,1.332,.691,1.44,-.222,1.44,-.644,1.658,-.255,1.862,-1.596,1.862,-1.919,1.708,-3.741,1.708,-3.902,1.795,J_FORE+.019,1.795],.074,"j_armour")
		j_trim_plate(s,[.724,1.461,.946,1.331,1.256,1.219,2.438,1.219,2.771,1.4,3.457,1.4,3.593,1.345,4.728,1.345,4.728,1.533,3.219,1.533,3.069,1.605,1.267,1.605,1.071,1.459],.095,"j_armour")
		j_trim_plate(s,[-.601,1.661,-.199,1.485,1.05,1.485,1.261,1.629,3.078,1.629,3.235,1.559,4.728,1.559,4.728,1.906,4.207,1.906,4.056,1.972,1.228,1.972,.973,1.824,-.219,1.824],.112,"j_olive")
		j_trim_plate(s,[J_FORE+.019,1.821,-3.864,1.821,-3.708,1.735,-1.967,1.735,-1.613,1.89,-.24,1.89,-.079,1.851,.936,1.851,1.19,1.995,.991,2.083,-2.016,2.083,-2.239,2.198,J_FORE+.019,2.198],.067,"j_oxide")
		j_trim_plate(s,[1.253,2.001,4.075,2.001,4.223,1.939,4.728,1.939,4.728,2.222,1.552,2.222,1.416,2.158,1.024,2.158,1.024,2.103],.083,"j_oxide")
		for i in 2:
			var d=.226*i
			j_trim_plate(s,[-2.176,2.221+d,-1.981,2.112+d,.955,2.112+d,.955,2.207+d,1.393,2.207+d,1.519,2.253+d,4.719,2.253+d,4.719,2.392+d,-4.161,2.392+d,-4.161,2.221+d],.044-i*.014,"j_tarnish" if i else "j_oxide")

func j_canopy(t:float,r:float)->Vector3:
	# The lower rim is nearly straight in elevation. The upper coaming and
	# sides wrap around into the body in three dimensions.
	var c=cos(t)
	var u=sin(t)
	var x=signf(u)*pow(absf(u),.686)*r*(1.481-.077*c)
	var y=J_SCREEN+(signf(c)*pow(absf(c),.697)*.695+.096*absf(c))*r
	var z=J_FORE-1.439+.412*x*x+.397*pow(y-1.55,2.)+.095*(y-1.663)
	return Vector3(x,y,z)

func j_forebody():
	var steps=64
	for k in steps:
		var a=TAU*k/steps
		var b=TAU*(k+1)/steps
		var dir=Vector3(sin((a+b)*.5),cos((a+b)*.5),.0)
		var start=j_canopy(a,1.)
		var stop=j_canopy(b,1.)
		var a0=j_body(a,J_FORE)
		var b0=j_body(b,J_FORE)
		var a1=j_body(a,J_FORE,-.129)
		var b1=j_body(b,J_FORE,-.129)
		var prev_a=start
		var prev_b=stop
		var prev_ai=start+Z*.117
		var prev_bi=stop+Z*.117
		for j in 12:
			var u=nose_course(a,j+1)
			var v=nose_course(b,j+1)
			var recess=.022 if j in [2,4,7] else .0
			var p=start.lerp(a0,u)-Z*(.268*sin(u*PI)-recess)
			var q=stop.lerp(b0,v)-Z*(.268*sin(v*PI)-recess)
			var x=(start+Z*.117).lerp(a1,u)-Z*.261*sin(u*PI)
			var y=(stop+Z*.117).lerp(b1,v)-Z*.261*sin(v*PI)
			var normal=(p-prev_a).cross(q-prev_a)
			if normal.dot(dir-Z)<0.:normal=-normal
			var paint="j_armour" if j<9 else "j_olive"
			if j in [0,7]:paint="j_rib"
			elif j in [2,4]:paint="j_shoe"
			elif j in [1,11]:paint="j_edge"
			flight_panel(paint,[prev_a,p,q,prev_b],normal)
			flight_panel("j_tarnish" if j>1 else "j_iron",[prev_ai,x,y,prev_bi],-normal)
			prev_a=p
			prev_b=q
			prev_ai=x
			prev_bi=y
		flight_panel("j_iron",[start,stop,stop+Z*.117,start+Z*.117],-dir)
		for j in 6:
			var u=j/6.
			var v=(j+1.)/6.
			var p=j_canopy(a,u)+Z*.055
			var q=j_canopy(b,u)+Z*.055
			var x=j_canopy(a,v)+Z*.055
			var y=j_canopy(b,v)+Z*.055
			var normal=(x-p).cross(y-p)
			if normal.dot(Z)>.0:normal=-normal
			var pane=[p,x,y] if not j else [p,x,y,q]
			var flip=(x-p).cross(y-p).dot(normal)>.0
			if not shuttle_surfaces.has("j_windscreen"):
				var film=SurfaceTool.new()
				film.begin(Mesh.PRIMITIVE_TRIANGLES)
				shuttle_surfaces["j_windscreen"]=film
			var glass_mesh=shuttle_surfaces["j_windscreen"]
			for k2 in range(1,pane.size()-1):
				for idx in ([0,k2+1,k2] if flip else [0,k2,k2+1]):
					var vertex=pane[idx]
					glass_mesh.set_normal(Vector3(.824*vertex.x,.794*(vertex.y-1.55)+.095,-1.).normalized())
					glass_mesh.add_vertex(vertex)
func j_ship_shell():
	j_hull_skin()
	j_forebody()
	for mat in shuttle_surfaces:
		var tool=shuttle_surfaces[mat]
		tool.index()
		var key="central_"+mat
		meshes[key]=tool.commit()
		shape(key,O,Vector3.ONE,mat,0.,0 if mat=="j_windscreen" else 1)
	shuttle_surfaces.clear()

func j_outer_fittings():
	# Segmented tail coaming, grounded steps and pivot fittings.
	for s in [-1.,1.]:
		var pole=s*.958
		slab(Vector3(pole,1.077,J_AFT-.071),Vector3(.134,2.092,.339),"j_iron")
		box(Vector3(pole,1.187,J_AFT+.104),Vector3(.074,1.686,.027),"j_olive",0.,4)
		for z in [-.235,.169]:
			for j in 3:
				slab(Vector3(pole,.641+j*.494,J_AFT+z),Vector3(.119,.287,.064),"j_edge",0.,4)
				box(Vector3(pole,.642+j*.494,J_AFT+z+signf(z)*.035),Vector3(.043,.201,.033),"j_iron",0.,4)
		for y in [.333,1.963]:
			slab(Vector3(s*1.132,y,J_AFT+.108),Vector3(.272,.158,.104),"j_iron",0.,4)
			box(Vector3(s*1.15,y,J_AFT+.16),Vector3(.137,.083,.022),"j_warm",0.,4)
		for k in 6:
			var angle=.775+.196*k
			var start=j_body(s*angle,J_AFT)-Vector3(.291*s*sin(angle),.237*cos(angle),-.048)
			var tilt=Basis(Z,-s*angle)
			slab(start,Vector3(.208,.336,.089),"j_oxide",tilt,4)
			box(start+Z*.055,Vector3(.143,.222,.032),"j_rib",tilt,4)
			for r in 3:
				box(start+Z*.071+tilt*Y*(r-1)*.064,Vector3(.116,.026,.019),"j_edge" if k%2==0 else "j_iron",tilt,4)
		rod(Vector3(s*1.12,.754,J_AFT+.12),Vector3(s*1.174,.109,J_AFT+.549),.043,"j_plate",4,8)
		rod(Vector3(s*1.174,.109,J_AFT+.549),Vector3(s*.938,.047,J_AFT+.839),.026,"j_bronze",4,8)
		# Folding drive panel catches and the recessed lateral vanes.
		for z in [-3.65,-2.782,1.395,2.921,4.325]:
			var y=1.562 if z<.0 else 1.06
			var wide=2.139 if z<3.79 else 2.06
			var r=Basis(Z,s*(.131 if z<.0 else -.182))
			var p=Vector3((wide-.069)*s,y,z)
			slab(p,Vector3(.079,.143,.257),"j_oxide",r,4)
			box(p+X*s*.043,Vector3(.027,.067,.173),"j_iron",r,4)
			box(p+X*s*.059,Vector3(.016,.045,.068),"j_edge",r,4)
		# Narrow light roots are recessed against the visor pillars.
		for j in range(6):
			var angle=(1.441+.067*j)*s
			var rim=j_canopy(angle,1.).lerp(j_body(angle,J_FORE),.419)-Z*.267
			var p=rim+Vector3(s*.032,.0,-.045)
			var tilt=rot(-s*.892)*Basis(Z,-angle)
			box(p,Vector3(.058,.104,.066),"j_iron",tilt,4)
			box(p-tilt*Z*.038,Vector3(.038,.068,.023),"j_day" if j<4 else "j_led",tilt,4)
		# Broad rocker shoes with a matte rubber line at the polished deck.
		for z in [-2.662,2.746]:
			prism(Vector3(s*1.082,.074,z),.413,.148,2.214,.112,"j_shoe")
			prism(Vector3(s*1.093,.178,z),.489,.164,1.985,.117,"j_tarnish")
			for j in range(4):
				box(Vector3(s*1.339,.193,z+(j-1.5)*.427),Vector3(.052,.062,.213),"j_iron",0.,4)
	# A lowered ramp passes through a deep, real opening in the aft end plate.
	slab(Vector3(.0,2.183,J_AFT-.064),Vector3(1.889,.164,.36),"j_iron")
	slab(Vector3(.0,2.253,J_AFT+.119),Vector3(1.834,.156,.105),"j_olive")
	for j in range(8):
		box(Vector3((j-3.5)*.142,2.174,J_AFT+.176),Vector3(.095,.041,.035),"j_led",0.,4)
	slab(Vector3(.0,.052,J_AFT-.08),Vector3(1.819,.109,.323),"j_edge")
	push(Vector3(0.,.114,J_AFT+.017),Basis(X,.112))
	prism(Vector3(.0,-.049,.49),1.921,.098,.993,.114,"j_iron")
	prism(Vector3(.0,-.012,.48),1.698,.041,.961,.11,"j_grate",4)
	for j in 12:
		box(Vector3(.0,.014,.067+j*.072),Vector3(1.671,.02,.021),"j_oiled",0.,4)
	for s in [-1.,1.]:
		slab(Vector3(.876*s,.021,.452),Vector3(.105,.106,.937),"j_edge",0.,4)
		for j in [0,1,3,4]:
			box(Vector3(.877*s,.076,.086+.169*j),Vector3(.06,.012,.133),"j_orange" if j==4 else "j_rib",0.,4)
	pop()
	# Flight bay cradle, narrow exchange strips and an inspection number mount.
	shade(O,5.472,11.953)
	for s in [-1.,1.]:
		slab(Vector3(s*1.836,.024,-.167),Vector3(.382,.066,8.561),"j_iron")
		box(Vector3(s*1.699,.063,-.168),Vector3(.051,.037,8.412),"j_bronze",0.,4)
		for j in 14:
			var z=(j-6.5)*.589-.161
			box(Vector3(s*1.876,.074,z),Vector3(.189,.031,.414),"j_plate" if j%4 else "j_day",0.,4)
	slab(Vector3(.0,2.457,J_AFT+.065),Vector3(1.63,.204,.138),"j_rib",0.,4)

func j_ship_stop():
	# Wall strips and the angled bow follow the visible shell. The middle
	# opening and the under-wing walk to the tail are intentionally clear.
	for s in [-1.,1.]:
		barrier(Vector3(1.815*s,.0,.152),.556,9.285,0.,false,2.718)
		a_fence(Vector2(s*1.814,-4.248),Vector2(s*1.181,-5.111),.0,2.693,.329)
		a_fence(Vector2(s*1.181,-5.111),Vector2(.0,-5.542),.0,2.438,.251)
		barrier(Vector3(s*1.293,.0,J_AFT-.032),.819,.311,0.,false,2.293)
		barrier(Vector3(s*1.29,.0,J_CABIN_BULKHEAD),1.055,.268,0.,false,2.721)
		barrier(Vector3(s*1.206,.0,2.509),.902,3.846,0.,false,1.681)
		for z in [-2.731,-1.346]:
			barrier(Vector3(s*J_STATION_X,.0,z),.801,.995,0.,false,1.714)
		barrier(Vector3(s*1.421,.0,-2.185),.351,3.103,0.,false,1.935)
	barrier(Vector3(.0,.0,-4.19),3.057,.931,0.,false,1.138)

func j_walking_plane(local_point:Vector3)->float:
	var y=j_elevation(xx(local_point),local_point.y)
	if y>J_BERTH+.208 or j_is_landing(xx(local_point)):return y
	for item in j_cabin_data:
		var u=item["inv"]*local_point
		if absf(u.y)>.574 or u.z< -4.19 or u.z>5.819:continue
		var threshold=1.568 if u.z<J_AFT else .936
		if absf(u.x)>threshold:continue
		return y+.119*clampf((5.819-u.z)/1.055,.0,1.)
	return y
func j_apply_parts(cache:Dictionary):
	for key in cache:
		if not batches.has(key):batches[key]=[]
		var band=batches[key]
		for tr in cache[key]:band.append(pose*tr)
# Collapse a cabin fitting's repeated per-shape materials once in local ship
# space. The eight ships share the result. Keep both shadow and range groups
# and the original indices, normals and scale-correct world-space shading.
# The offline cooker removes inaccessible faces. Compare the source geometry of
# every fitting (including possible occluders) before using its baked meshes.
const J_CABIN_FILE="res://assets/cabins.res"
var j_baked={}
var j_original_cabins=false

func j_cabin_digest(parts:Array)->String:
	var sources={}
	for group in parts:
		for key in group:
			var id=key.get_slice(":",0)
			for variant in [id,id+"_distant"]:
				if meshes.has(variant) and not sources.has(variant):
					sources[variant]=meshes[variant].surface_get_arrays(0)
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(var_to_bytes([parts,sources]))
	return digest.finish().hex_encode()

func j_prepare_cache(parts:Array):
	j_baked={}
	if j_original_cabins or not ResourceLoader.exists(J_CABIN_FILE):return
	var baked=load(J_CABIN_FILE)
	if baked!=null and baked.get_meta("digest","")==j_cabin_digest(parts):
		j_baked=baked.get_meta("fittings")
	else:
		print("Cabin source changed. Using complete meshes until tools/bake_cabins.gd runs.")

func j_cap_profile(_tag:String,_cap:PackedVector2Array,_half:float):
	pass

func j_merge_fittings(cache:Dictionary,keys:Array,id:String)->ArrayMesh:
	if j_baked.has(id):return j_baked[id]
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	for key in keys:
		var unit:Mesh=meshes[key.get_slice(":",0)]
		assert(unit.get_surface_count()==1)
		var source=unit.surface_get_arrays(0)
		var v:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
		var ids=source[Mesh.ARRAY_INDEX]
		for tr in cache[key]:
			var first=vertices.size()
			vertices.append_array(tr*v)
			var corrected=Transform3D(tr.basis.inverse().transposed(),O)*n
			for i in corrected.size():corrected[i]=corrected[i].normalized()
			normals.append_array(corrected)
			if ids==null or ids.size()==0:
				for i in v.size():indices.append(first+i)
			else:
				for i in ids:indices.append(first+i)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var combined=ArrayMesh.new()
	combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return combined

func j_pack_parts(cache:Dictionary,tag:String)->Dictionary:
	var groups={}
	var compact={}
	for key in cache:
		var mat=key.get_slice(":",1)
		if not mat.begins_with("j_") or mat in ["j_windscreen","j_lens","j_guard","j_smoke"]:
			compact[key]=cache[key]
			continue
		var suffix=mat+":"+key.get_slice(":",2)
		if not groups.has(suffix):groups[suffix]=[]
		groups[suffix].append(key)
	for suffix in groups:
		var keys=groups[suffix]
		if keys.size()==1:
			var key=keys[0]
			compact[key]=cache[key]
			continue
		var name="j_set_"+tag+"_"+suffix.replace(":","_")
		var combined=j_merge_fittings(cache,keys,name)
		meshes[name]=combined
		compact[name+":"+suffix]=[Transform3D.IDENTITY]
		if tag in ["fore","aft"]:
			var reduced={}
			var adjusted=false
			for key in keys:
				var low=key.get_slice(":",0)+"_distant"
				if meshes.has(low):
					reduced[low+":"+suffix]=cache[key]
					adjusted=true
				else:reduced[key]=cache[key]
			if adjusted:
				var alt=j_pack_parts(reduced,"small_"+tag)
				j_cushion_lods[combined]=meshes[alt.keys()[0].get_slice(":",0)]
	return compact


func j_ship_template():
	# Geometry is authored once. Reused transforms are batched by material.
	j_stage("Flight hulls",0)
	j_ship_shell()
	j_outer_fittings()
	j_shell_parts=batches
	batches={}
	j_seat_patterns()
	for s in [-1.,1.]:
		for z in [-2.731,-1.346]:j_pilot_chair(Vector3(s*J_STATION_X,.125,z))
	j_pilot_fascia()
	var fore=batches
	batches={}
	for s in [-1.,1.]:j_passengers(s)
	var aft=batches
	batches={}
	j_flight_grille()
	j_pressure_partition()
	j_cabin_ceiling()
	var module=batches
	batches={}
	j_prepare_cache([fore,aft,module])
	j_fore_parts=j_pack_parts(fore,"fore")
	j_aft_parts=j_pack_parts(aft,"aft")
	j_module_parts=j_pack_parts(module,"module")
	j_baked={}

func j_launch_station(key:String,number:int):
	var caption="Skiff %02d"%number
	var item=site("machine",Vector3(.0,1.129,-3.757),caption+" • canopy display",.888,3.301,Z)
	item["device"]=key
	var active=number in [2,5]
	pier_controls[key]={"name":caption,"on":active,"yes":"Flight projection active","no":"Flight projection off","at":item.at,"k":1. if active else 0.,"timer":.0}
	j_controls.append(item)
	j_pilot_points[key]=here(Vector3(.0,.121,-2.743))
	# The moving reticle and the static readout share the same power state.
	mount(key,"light",O)
	windscreen_display(key,Vector3(.0,1.813,-4.641),.396)
	end_child()
	tie_light(key,Vector3(0.,1.452,-3.945),"87e6cd",.442,2.593)
	text3(caption.to_upper(),Vector3(.0,2.462,J_AFT+.147),.137,Color("d9dfcd"),0.,TYPE,14.628)
func j_ships():
	j_ship_template()
	for level in 2:
		var y=J_DECK+level*J_LEVEL
		var which=level*4
		var aft=20.195 if level else 22.875
		var beam=4.086 if level else 4.197
		for s in [-1.,1.]:
			j_cabin_data.append({"frame":local_frame(Vector3(s*10.643,y,6.751),s*PI*.5),"level":level})
			j_cabin_data.append({"frame":local_frame(Vector3(s*beam,y,aft),.0),"level":level})
		if level:j_stage("High flight hulls",level)
		for i in range(which,which+4):
			var ship=j_cabin_data[i]
			var frame=ship.frame
			ship["inv"]=frame.affine_inverse()
			ship["nose"]=frame*Vector3(.0,1.717,-4.773)
			ship["tail"]=frame*Vector3(.0,1.146,J_AFT)
			ship["nose_radius"]=(frame.basis*Vector3(1.752,.959,1.159)).abs()
			ship["tail_radius"]=(frame.basis*Vector3(1.054,1.181,.347)).abs()
			ship["id"]="central_skiff_%02d"%(i+1)
			push(frame.origin,frame.basis)
			j_apply_parts(j_shell_parts)
			j_ship_stop()
			j_lighting(Vector3(.0,2.204,1.815),"ffda9f",1.476,3.499,.053,15.)
			j_lighting(Vector3(.0,2.318,-2.484),"ffdfb8",1.107,3.653,.065,15.)
			j_lighting(Vector3(.0,2.584,4.259),"dcdcb9",1.023,3.787,.039,16.)
			pop()
		# Defer child nodes until the static fittings of all four berths have
		# been collected. Both hulls and small details can then use instancing.
		for i in range(which,which+4):
			var ship=j_cabin_data[i]
			var frame=ship.frame
			push(frame.origin,frame.basis)
			j_launch_station(ship.id,i+1)
			pop()
			ship["inside"]=child("Pressure cabin")
			push(frame.origin,frame.basis)
			j_apply_parts(j_module_parts)
			ship["fore"]=child("Flight cabin")
			j_apply_parts(j_fore_parts)
			end_child()
			ship["aft"]=child("Cargo compartment")
			j_apply_parts(j_aft_parts)
			end_child()
			ship["lightweight"]=false
			ship["trim"]=[]
			for section in [ship.fore,ship.aft]:
				for unit in section.get_children():
					if unit is MeshInstance3D and j_cushion_lods.has(unit.mesh):
						ship.trim.append([unit,unit.mesh,j_cushion_lods[unit.mesh]])
			j_pressure_door(ship)
			pop()
			end_child()
	a_flush()
	j_shell_parts.clear()
	j_module_parts.clear()
	j_fore_parts.clear()
	j_aft_parts.clear()

# Upholstery profiles use curved, mitred edges. Stitching, the U-shaped
# headrest and paired bolster panels carry the four-seat cabin silhouette.
func j_upholstery(tag:String,points:Array,thickness:float,radius:float):
	j_seat_mesh(tag,points,thickness,radius,false)
	j_seat_mesh(tag+"_distant",points,thickness,radius,true)
func j_seat_mesh(tag:String,points:Array,thickness:float,radius:float,distant:bool):
	var seed=PackedVector2Array()
	for j in range(0,points.size(),2):seed.append(Vector2(points[j],points[j+1]))
	var path=PackedVector2Array()
	for k in seed.size():
		var p=seed[k]
		var a=p.lerp(seed[(k+seed.size()-1)%seed.size()],.185)
		var b=p.lerp(seed[(k+1)%seed.size()],.185)
		if not distant:path.append(a)
		path.append(a.lerp(p,.5).lerp(p.lerp(b,.5),.5))
		if not distant:path.append(b)
	var direction=-1. if Geometry2D.is_polygon_clockwise(path) else 1.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges=[]
	for j in path.size():
		var old=path[(j+path.size()-1)%path.size()]
		var here2=path[j]
		var next=path[(j+1)%path.size()]
		var edge=((here2-old).normalized()+(next-here2).normalized()).orthogonal().normalized()
		edges.append(edge*direction)
	var rings=[]
	var signs=[-.5,-.5,-.5,.5,.5,.5]
	for layer in ([0,2,3,5] if distant else [0,1,2,3,4,5]):
		var angle=[PI*.5,PI*.248,.0,.0,PI*.248,PI*.5][layer]
		var z=signs[layer]*(thickness-2.*radius*(1.-sin(angle)))
		var ring=PackedVector3Array()
		for i in path.size():
			var p=path[i]-edges[i]*(1.-cos(angle))*radius
			ring.append(Vector3(p.x,p.y,z))
		rings.append(ring)
		if layer>0:
			var prev=rings[-2]
			for j in path.size():
				var k=(j+1)%path.size()
				var n2=(edges[j]+edges[k]).normalized()
				var dir=[.0,-1.984,-.444,.0,.444,1.984][layer]
				var n=Vector3(n2.x,n2.y,dir).normalized()
				add_face(st,[prev[j],prev[k],ring[k],ring[j]],n)
		if layer in [0,5]:
			var flat=PackedVector2Array()
			for p in ring:flat.append(Vector2(p.x,p.y))
			if layer==0:j_cap_profile(tag,flat,thickness*.5)
			var faces=Geometry2D.triangulate_polygon(flat)
			assert(not faces.is_empty())
			for k in range(0,faces.size(),3):
				add_face(st,[ring[faces[k]],ring[faces[k+1]],ring[faces[k+2]]],Z*signs[layer])
	st.index()
	meshes[tag]=st.commit()

func j_seat_patterns():
	j_upholstery("j_head_pad",[-.238,-.108,-.224,.064,-.183,.144,-.101,.139,-.093,.045,-.041,.023,.041,.023,.093,.045,.101,.139,.183,.144,.224,.064,.238,-.108,.164,-.153,-.164,-.153],.206,.024)
	j_upholstery("j_spine",[-.135,-.452,-.287,-.311,-.311,.089,-.256,.374,-.171,.455,.171,.455,.256,.374,.311,.089,.287,-.311,.135,-.452],.151,.021)
	j_upholstery("j_shoulder",[-.088,-.158,-.082,.048,-.035,.159,.032,.147,.093,.092,.093,-.046,.057,-.149,.006,-.176],.136,.019)
	j_upholstery("j_lower_wing",[-.137,-.136,-.11,.059,.033,.167,.136,.099,.086,-.057,-.051,-.168],.137,.02)
	j_upholstery("j_lumbar",[-.079,.109,.049,.157,.111,.109,.105,-.052,.029,-.151,-.105,-.064],.122,.021)
	j_upholstery("j_seat_base",[-.254,-.328,-.309,-.211,-.311,.183,-.25,.321,.25,.321,.311,.183,.309,-.211,.254,-.328],.164,.043)
	j_upholstery("j_nape",[-.064,-.25,-.167,-.111,-.151,.123,-.159,.234,.159,.234,.151,.123,.167,-.111,.064,-.25],.112,.013)
	j_upholstery("j_crew_pad",[-.132,.0,-.124,.061,-.085,.094,-.034,.105,.058,.103,.088,.079,.095,.022,.095,-.054,.068,-.091,.033,-.103,-.056,-.1,-.101,-.072,-.125,-.036],.811,.024)

func j_pilot_chair(p:Vector3):
	push(p)
	shade(O,1.161,1.12)
	prism(Y*.066,.687,.131,.765,.119,"j_iron",4)
	prism(Y*.167,.515,.142,.603,.12,"j_oxide",4)
	disk(Y*.257,.171,.262,"j_edge",12,0.,4)
	prism(Y*.342,.644,.111,.681,.141,"j_iron",4)
	shape("j_seat_base",Y*.457,Vector3.ONE,"j_taupe",Basis(X,PI*.5),4)
	shape("j_seat_base",Y*.487,Vector3(.881,.974,.773),"j_chair",Basis(X,PI*.5),4)
	for s in [-1.,1.]:
		pad(Vector3(s*.277,.553,-.038),Vector3(.102,.087,.528),"j_chair",Basis(X,.068),4)
		stick(Vector3(s*.296,.363,.153),Vector3(s*.354,.663,.051),.067,.128,"j_oxide",4)
		stick(Vector3(s*.343,.652,.051),Vector3(s*.369,.696,-.234),.069,.076,"j_iron",4,X)
		slab(Vector3(s*.363,.714,-.044),Vector3(.081,.057,.452),"j_oxide",0.,4)
		pad(Vector3(s*.364,.755,-.057),Vector3(.097,.055,.477),"j_taupe",0.,4)
		box(Vector3(s*.364,.777,-.262),Vector3(.047,.034,.065),"j_rib",0.,2)
		slab(Vector3(s*.234,.285,.0),Vector3(.062,.201,.443),"j_tarnish",0.,4)
		for z in [-.123,.0,.123]:box(Vector3(s*.266,.284,z),Vector3(.018,.127,.057),"j_edge",0.,2)
	push(Vector3(.0,.952,.298),Basis(X,.129))
	shape("j_spine",Z*.042,Vector3(1.122,1.041,1.032),"j_iron",0.,4)
	shape("j_spine",O,Vector3.ONE,"j_taupe",0.,4)
	shape("j_nape",Vector3(.0,.123,-.084),Vector3(.983,1.044,1.),"j_chair",0.,4)
	shape("j_head_pad",Vector3(.0,.478,.0),Vector3(1.074,1.017,.927),"j_piping",0.,4)
	shape("j_head_pad",Vector3(.0,.492,-.044),Vector3.ONE,"j_chair",0.,4)
	for s in [-1.,1.]:
		var mirror=rot(.0 if s>0. else PI)
		var cant=rot(-s*.367)*Basis(Z,-s*.092)*mirror
		shape("j_shoulder",Vector3(s*.252,.239,-.096),Vector3.ONE,"j_piping",cant,4)
		shape("j_shoulder",Vector3(s*.247,.243,-.11),Vector3(.931,.929,.969),"j_chair",cant,4)
		shape("j_lower_wing",Vector3(s*.165,-.049,-.114),Vector3.ONE,"j_piping",cant,4)
		shape("j_lower_wing",Vector3(s*.166,-.042,-.131),Vector3(.927,.933,.931),"j_chair",cant,4)
		shape("j_lumbar",Vector3(s*.229,-.292,-.102),Vector3.ONE,"j_chair",rot(-s*.438)*mirror,4)
		pad(Vector3(s*.291,-.014,.037),Vector3(.122,.558,.197),"j_taupe",Basis(Z,s*.071),4)
		pad(Vector3(s*.098,-.323,-.121),Vector3(.164,.223,.103),"j_taupe",0.,4)
		slab(Vector3(s*.195,.398,.066),Vector3(.117,.174,.134),"j_rib",Basis(X,.098),4)
		box(Vector3(s*.232,.459,.051),Vector3(.061,.097,.177),"j_iron",0.,2)
		stick(Vector3(s*.221,.316,.125),Vector3(s*.161,-.331,.119),.024,.056,"j_olive",2)
		stick(Vector3(s*.159,-.332,.126),Vector3(s*.052,-.377,.118),.024,.052,"j_olive",2)
		pad(Vector3(s*.132,.194,.122),Vector3(.199,.151,.075),"j_oxide",Basis(Z,-s*.039),2)
	prism(Vector3(.0,-.101,.14),.331,.214,.082,.026,"j_oxide",2)
	for i in 5:box(Vector3(.0,-.173+i*.034,.184),Vector3(.258,.014,.012),"j_iron",0.,2)
	pop()
	pop()

func j_cabin_wall(span:float,forward=false):
	# Local +Z faces the aisle. Three nested courses form the stepped
	# shadow chevrons beneath the long, warm practical lamps.
	slab(Vector3(.0,1.121,-.405),Vector3(span,1.685,.169),"j_tarnish",0.,4)
	var seam=span*.249
	for k in 4:
		var x=(k-1.5)*seam
		slab(Vector3(x,1.341,-.321),Vector3(seam-.015,1.159,.099),"j_cabin",0.,4)
	for k in range(5):
		var x=(k-2.)*seam
		var broad=k in [0,2,4]
		slab(Vector3(x,1.301,-.272),Vector3(.117 if broad else .053,1.452,.129 if broad else .057),"j_oxide",0.,4)
		if broad:
			box(Vector3(x,1.673,-.198),Vector3(.042,.643,.022),"j_tarnish",0.,2)
			box(Vector3(x,1.936,-.187),Vector3(.052,.081,.022),"j_bright",0.,2)
	var wavelength=span/(5. if forward else 6.)
	var cycles=5 if forward else 6
	for k in cycles:
		var x=(k-cycles*.5)*wavelength
		var y=1.367
		var nodes=[Vector3(x,y,-.262),Vector3(x+wavelength*.207,y,-.262),Vector3(x+wavelength*.448,y+.207,-.262),Vector3(x+wavelength*.763,y+.207,-.262),Vector3(x+wavelength,y,-.262)]
		for n in 4:
			var a=nodes[n]
			var b=nodes[n+1]
			stick(a,b,.157,.047,"j_tarnish",4)
			stick(a+Vector3(.0,.013,.017),b+Vector3(.0,.013,.017),.121,.048,"j_olive",4)
	for s in [-1.,1.]:
		var x=s*span*.251
		var w=span*.408
		slab(Vector3(x,1.839,-.185),Vector3(w+.113,.173,.223),"j_iron",0.,4)
		pad(Vector3(x,1.829,-.098),Vector3(w,.106,.127),"j_warm",0.,4)
		box(Vector3(x,1.795,-.03),Vector3(w*.969,.018,.029),"j_day",0.,4)
		for k in [-1.,1.]:
			slab(Vector3(x+k*(w*.5+.017),1.844,-.106),Vector3(.059,.151,.191),"j_edge",0.,4)
		box(Vector3(x,1.998,-.249),Vector3(span*.497,.134,.201),"j_iron",0.,4)

func j_air_bottle(at:Vector3,red:bool):
	push(at)
	var mat="j_rescue" if red else "j_edge"
	prism(Y*.053,.274,.106,.274,.049,"j_iron",4)
	disk(Y*.361,.103,.592,mat,16,0.,4)
	taper(Y*.684,.101,.058,.076,mat,16,0.,4)
	disk(Y*.732,.042,.084,"j_plate",12,0.,4)
	disk(Y*.781,.056,.069,"j_bronze",8,0.,4)
	for y in [.161,.426,.592]:
		disk(Y*y,.108,.048 if y<.5 else .059,"j_iron" if y<.5 else "j_oiled",12,0.,4)
	slab(Vector3(.0,.358,.105),Vector3(.107,.069,.024),"j_edge" if red else "j_iron",0.,2)
	rod(Vector3(-.088,.788,.0),Vector3(.106,.788,.0),.023,"j_edge",2,8)
	rod(Vector3(.084,.788,.0),Vector3(.084,.834,.0),.011,"j_iron",2,8)
	disk(Vector3(.084,.844,.0),.053,.023,"j_rescue",8,0.,2)
	disk(Vector3(-.091,.787,.037),.037,.031,"j_bright",10,Basis(X,PI*.5),2)
	box(Vector3(-.091,.787,.056),Vector3(.036,.006,.008),"j_shoe",Basis(Z,-.687),2)
	var last=Vector3(-.101,.786,.0)
	for p in [Vector3(-.169,.752,.0),Vector3(-.173,.698,.013),Vector3(-.142,.456,.058),Vector3(-.116,.302,.038)]:
		rod(last,p,.011,"j_iron",2,6)
		last=p
	pop()

func j_cord_bundle(p:Vector3,s:float):
	push(p)
	slab(Vector3(.0,.0,-.052),Vector3(.207,.143,.124),"j_olive",0.,4)
	rod(Vector3(.0,.0,-.122),Vector3(.0,.0,.142),.032,"j_plate",2,8)
	for k in 4:
		var offset=Vector3(.016*(k-1.5),.0,.018*k)
		var last=Vector3(.0,.0,.0)
		for i in 17:
			var a=i*TAU/16.
			var pt=Vector3(s*sin(a)*(.061+k*.008)+.023*sin(a*3.),-(1.-cos(a))*(.321+.016*k)+.039,.01*sin(2.*a))
			if i:rod(offset+last,offset+pt,.011 if k%2 else .013,"j_iron" if k!=2 else "j_tarnish",2,6)
			last=pt
	pad(Vector3(.0,-.311,.042),Vector3(.196,.086,.131),"j_oxide",0.,2)
	pop()

func j_cargo_rack(s:float):
	var span=3.513
	# A strung wire cradle with transverse and longitudinal cables. The cargo
	# rests on the cradle. Taut tie-downs pick up the edges of each case.
	for z in [-.167,.143,.493]:
		for y in [2.009,2.365]:
			rod(Vector3(-span*.5,y,z),Vector3(span*.5,y,z),.017 if y<2.1 else .021,"j_iron",4,8)
	for k in 14:
		var x=span*(k/13.-.5)
		var line=[Vector3(x,2.432,-.187),Vector3(x,2.065,-.183),Vector3(x,2.009,-.143),Vector3(x,2.002,.466),Vector3(x,2.051,.493),Vector3(x,2.399,.493)]
		for j in 5:
			stick(line[j],line[j+1],.022,.032,"j_iron",2,X)
		if k%3==0 or k==13:
			stick(Vector3(x,2.364,.488),Vector3(x,2.493,.432),.036,.04,"j_tarnish",4,X)
			stick(Vector3(x,2.496,.431),Vector3(x,2.613,.293),.035,.041,"j_tarnish",4,X)
			box(Vector3(x,2.356,.491),Vector3(.059,.064,.067),"j_edge",0.,2)
	for y in [2.125,2.252]:
		rod(Vector3(-span*.5,y,.498),Vector3(span*.5,y,.498),.011,"j_shoe",2,6)
	for j in 5:
		var x=(j-2.)*.678
		var accent=(j+(1 if s>0. else 0))%5
		var paint=["j_oxide","j_tarnish","j_iron","j_plate","j_olive"][accent]
		var h=.263+.028*(j%3)
		prism(Vector3(x,2.027+.461*h,.177),.608,h,.443,.066,paint,4)
		prism(Vector3(x,2.023+h,.177),.62,.055,.456,.066,"j_iron",4)
		for t in [-1.,1.]:
			box(Vector3(x+t*.196,2.042+.5*h,.413),Vector3(.044,h+.064,.031),"j_shoe",0.,2)
			box(Vector3(x+t*.196,2.06+h,.172),Vector3(.044,.036,.513),"j_shoe",0.,2)
			box(Vector3(x+t*.196,2.056+h*.5,.438),Vector3(.053,.072,.029),"j_edge",0.,2)
		box(Vector3(x,2.091,.403),Vector3(.173,.066,.027),"j_bright" if j%3 else "j_rescue",0.,2)
		slab(Vector3(x,2.121+.341*h,.413),Vector3(.221,.061,.027),"j_iron",0.,2)
	for s1 in [-1.,1.]:
		slab(Vector3(s1*1.533,1.989,.493),Vector3(.298,.104,.105),"j_tarnish",0.,4)
		box(Vector3(s1*1.533,1.934,.493),Vector3(.233,.03,.067),"j_warm",0.,4)

func j_passengers(s:float):
	push(Vector3(s*1.214,.118,2.449),-s*PI*.5)
	j_cabin_wall(3.981)
	slab(Vector3(.0,.146,.005),Vector3(3.624,.287,.572),"j_oxide",0.,4)
	slab(Vector3(.0,.276,.062),Vector3(3.729,.115,.648),"j_tarnish",0.,4)
	box(Vector3(.0,.215,.338),Vector3(3.468,.045,.082),"j_plate",0.,4)
	for i in range(4):
		var x=(i-1.5)*.849
		var shift=.037 if i<2 else -.037
		pad(Vector3(x,.361,.023),Vector3(.829,.177,.677),"j_piping",0.,4)
		pad(Vector3(x,.422,.026),Vector3(.825,.142,.674),"j_taupe",0.,4)
		pad(Vector3(x,.478,.026),Vector3(.706,.057,.522),"j_chair",0.,4)
		for y in [.623,.852,1.079]:
			var z=-.133-.122*(y-.623)
			var width=.824 if i in [0,3] else .811
			pad(Vector3(x+shift*.22,y,z),Vector3(width,.213,.193),"j_taupe",Basis(X,-.142),4)
			shape("j_crew_pad",Vector3(x+shift*.22,y+.008,z+.042),Vector3(1.,.978,.979),"j_chair",Basis(X,-.105)*rot(PI*.5),4)
			box(Vector3(x+shift*.22,y-.092,z+.077),Vector3(width-.051,.012,.035),"j_piping",0.,2)
		if i in [0,2]:
			var v=Vector3(x+.193,.516,.134)
			stick(v-X*.234-Z*.203,v+X*.174+Z*.099,.065,.016,"j_iron",2,Y)
			slab(v+X*.174+Z*.099,Vector3(.104,.033,.072),"j_edge",.229,2)
	for x in [-1.72,.0,1.72]:
		slab(Vector3(x,.405,.0),Vector3(.053,.256,.681),"j_iron",0.,4)
		slab(Vector3(x,.561,.07),Vector3(.09,.053,.481),"j_oxide",0.,4)
		slab(Vector3(x,.883,-.174),Vector3(.041,.681,.177),"j_iron",0.,4)
	j_cord_bundle(Vector3(s*.047,1.748,.0),s)
	j_air_bottle(Vector3(1.898*s,.0,.186),s<0.)
	j_cargo_rack(s)
	pop()

func j_flight_grille():
	# Flush floor grating with open dark recesses between strips.
	box(Vector3(.0,.054,.292),Vector3(2.694,.101,8.948),"j_iron",0.,4)
	for s in [-1.,1.]:
		slab(Vector3(s*.997,.086,2.351),Vector3(.738,.068,4.401),"j_oxide",0.,4)
		slab(Vector3(s*.935,.086,-1.979),Vector3(.806,.062,4.15),"j_grate",0.,4)
		box(Vector3(s*.607,.107,2.311),Vector3(.057,.039,4.447),"j_edge",0.,4)
		box(Vector3(s*.502,.107,-2.024),Vector3(.059,.043,4.062),"j_edge",0.,4)
		for j in 5:box(Vector3(s*.588,.126,.682+.841*j),Vector3(.024,.018,.32),"j_bright",0.,2)
	for q in [[-1.957,3.966,1.008],[2.388,4.413,1.205]]:
		var n=roundi(q[2]/.055)
		for j in n:
			var x=(j+.5-n*.5)*(q[2]-.062)/n
			box(Vector3(x,.117,q[0]),Vector3(.024,.026,q[1]),"j_oiled",0.,2)
		for j in 19:
			var z=q[0]+(j-9.)*q[1]/18.
			box(Vector3(.0,.112,z),Vector3(q[2],.026,.023),"j_plate" if j%3 else "j_edge",0.,2)
	for z in [.066,4.586,-3.898,.219]:
		box(Vector3(.0,.103,z),Vector3(1.758,.044,.102),"j_edge",0.,4)

func j_pilot_fascia():
	slab(Vector3(.0,.632,-4.169),Vector3(2.797,.998,.563),"j_tarnish",0.,4)
	slab(Vector3(.0,.769,-4.107),Vector3(2.752,.674,.61),"j_oxide",0.,4)
	push(Vector3(.0,1.081,-4.114),Basis(X,.311))
	prism(O,2.738,.169,.701,.182,"j_armour",4)
	prism(Y*.087,2.608,.081,.645,.175,"j_tarnish",4)
	for s in [-1.,1.]:
		var p=Vector3(.848*s,.136,-.008)
		slab(p,Vector3(.801,.037,.486),"j_iron",0.,4)
		slab(p+Y*.026,Vector3(.753,.036,.458),"j_rib",0.,4)
		for k in 6:
			for i in 3:
				var l=p+Vector3((2.5-k)*.112,.066,(i-1)*.124)
				box(l,Vector3(.09,.051,.093),"j_olive" if k%3 else "j_edge",0.,2)
				box(l+Y*.026,Vector3(.052,.013,.031),"j_warm" if k%2!=i%2 else "j_guide",0.,2)
		slab(Vector3(.394*s,.149,.0),Vector3(.072,.139,.533),"j_oxide",0.,4)
		for j in range(3):
			var x=.183*s
			box(Vector3(x,.155,-.145+.104*j),Vector3(.221,.065,.068),"j_oiled",0.,4)
			box(Vector3(x,.191,-.145+.104*j),Vector3(.134-.027*j,.016,.033),"j_guide" if j%2 else "j_led",0.,4)
		rod(Vector3(.341*s,.166,.241),Vector3(.278*s,.296,.324),.035,"j_edge",4,10)
		pad(Vector3(.244*s,.314,.342),Vector3(.177,.091,.121),"j_iron",Basis(Z,s*-.158),4)
		box(Vector3(.248*s,.366,.35),Vector3(.086,.018,.046),"j_orange",0.,2)
	disk(Vector3(.0,.159,.067),.123,.127,"j_iron",16,0.,4)
	disk(Vector3(.0,.229,.067),.101,.061,"j_edge",16,0.,4)
	disk(Vector3(.0,.262,.067),.061,.027,"j_flight_blue",16,0.,4)
	pop()
	for s in [-1.,1.]:
		slab(Vector3(s*.889,.711,-3.761),Vector3(.673,.586,.172),"j_iron",0.,4)
		slab(Vector3(s*.889,.729,-3.664),Vector3(.587,.466,.071),"j_rib",0.,4)
		for j in range(6):
			box(Vector3(s*.889,.554+.067*j,-3.622),Vector3(.493,.023,.053),"j_oxide",0.,2)
		prism(Vector3(s*.895,.216,-3.654),.601,.097,.467,.067,"j_plate",4)
		for k in [-1.,1.]:
			slab(Vector3(s*.895+k*.139,.31,-3.606),Vector3(.195,.107,.273),"j_rib",Basis(X,.356),4)
	for q in [-.144,.144]:
		stick(Vector3(q,.257,-3.897),Vector3(q*2.228,.789,-3.761),.117,.126,"j_edge",4)
	slab(Vector3(.0,.932,-3.763),Vector3(.701,.261,.126),"j_iron",0.,4)
	marks(Vector3(.0,.942,-3.697),.124,5,113,"j_led")
func j_cabin_ceiling():
	# The luminous tray is segmented by the overhead working rails.
	for s in [-1.,1.]:
		slab(Vector3(s*.442,2.676,.203),Vector3(.156,.305,8.432),"j_oxide",0.,4)
		slab(Vector3(s*.436,2.536,.22),Vector3(.117,.113,8.503),"j_iron",0.,4)
		box(Vector3(s*.437,2.463,.228),Vector3(.053,.051,8.437),"j_edge",0.,4)
		for k in range(9):
			var z=(k-4)*.929+.169
			slab(Vector3(s*.439,2.502,z),Vector3(.197,.144,.102),"j_plate",0.,4)
			box(Vector3(s*.442,2.423,z),Vector3(.093,.021,.058),"j_iron",0.,2)
	for j in 6:
		var z=.157+(j-2.5)*1.343
		slab(Vector3(.0,2.729,z),Vector3(.832,.142,1.357),"j_iron",0.,4)
		slab(Vector3(.0,2.609,z),Vector3(.715,.126,1.201),"j_oxide",0.,4)
		for k in [-1.,1.]:
			var offset=z+k*.337
			slab(Vector3(.0,2.536,offset),Vector3(.711,.089,.132),"j_bronze",0.,4)
			box(Vector3(.0,2.485,offset),Vector3(.632,.039,.054),"j_warm" if j%3 else "j_guide",0.,4)
		for k in range(5):
			box(Vector3(.0,2.547,z+(k-2.)*.076),Vector3(.474,.034,.031),"j_iron",0.,2)
	for s in [-1.,1.]:
		push(Vector3(s*1.292,.121,-2.058),-s*PI*.5)
		j_cabin_wall(3.667,true)
		var w=3.662
		slab(Vector3(.0,.533,-.049),Vector3(w,.723,.383),"j_olive",0.,4)
		slab(Vector3(.0,.97,-.084),Vector3(w,.184,.309),"j_oxide",0.,4)
		for j in range(6):
			box(Vector3(.0,.793+j*.037,.084),Vector3(3.573,.016,.129),"j_iron" if j%2 else "j_armour",0.,2)
		for j in 3:
			var x=(j-1.)*1.184
			slab(Vector3(x,2.042,.072),Vector3(1.157,.298,.369),"j_oxide",Basis(X,.33),4)
			box(Vector3(x,1.967,.248),Vector3(.804,.031,.051),"j_day" if j==1 else "j_oiled",0.,4)
			stick(Vector3(x-.536,1.89,-.136),Vector3(x-.536,2.451,.672),.096,.116,"j_tarnish",4,X)
		pop()
func j_pressure_partition():
	var count=48
	var z=J_CABIN_BULKHEAD
	for j in count:
		var a=TAU*j/count
		var b=TAU*(j+1)/count
		var p=j_body(a,z,-.089)
		var q=j_body(b,z,-.089)
		var edge=[]
		for t in [a,b]:
			var v=Vector3(sin(t),cos(t),.0)
			var len0=1./maxf(absf(v.x)/.756,absf(v.y)/1.058)
			edge.append(Vector3(.0,1.173,z)+v*len0)
		for s in [-1.,1.]:
			var off=Z*s*.148
			flight_panel("j_tarnish",[p+off,q+off,edge[1]+off,edge[0]+off],Z*s)
			for k in 2:
				var start=.868-.127*k
				var stop=.961-.127*k
				var h=Z*(.027 if k==1 else .043)*s
				var p0=p.lerp(edge[0],start)
				var p1=p.lerp(edge[0],stop)
				var q0=q.lerp(edge[1],start)
				var q1=q.lerp(edge[1],stop)
				flight_panel("j_armour" if k==0 else "j_cabin",[p0+off+h,q0+off+h,q1+off+h,p1+off+h],Z*s)
				flight_panel("j_iron",[p1+off,q1+off,q1+off+h,p1+off+h],-Vector3(sin(a),cos(a),.0))
		var d=Z*.149
		flight_panel("j_iron",[edge[0]+d,edge[0]-d,edge[1]-d,edge[1]+d],-Vector3(sin(a),cos(a),.0))
	for mat in shuttle_surfaces:
		var tool=shuttle_surfaces[mat]
		tool.index()
		var key="central_bulkhead_"+mat
		meshes[key]=tool.commit()
		shape(key,O,Vector3.ONE,mat,0.,4)
	shuttle_surfaces.clear()
	for s in [-1.,1.]:
		slab(Vector3(s*.777,1.167,z),Vector3(.091,2.137,.372),"j_iron",0.,4)
		for dir in [-1.,1.]:
			var x=s*.809
			var d=z+dir*.207
			slab(Vector3(x,1.38,d),Vector3(.109,1.273,.073),"j_oxide",0.,4)
			for k in 7:
				box(Vector3(x,1.253+k*.084,d+dir*.037),Vector3(.038,.042,.025),"j_led" if k in [0,1,5] else "j_tarnish",0.,2)
		slab(Vector3(.0,2.303,z+s*.172),Vector3(1.63,.162,.125),"j_olive",0.,4)
		box(Vector3(.0,2.299,z+s*.238),Vector3(1.139,.046,.021),"j_day",0.,4)
func j_pressure_door(item:Dictionary):
	item["doors"]=[]
	item["access"]=.0
	for s in [-1.,1.]:
		var panel=child("Pressure bulkhead",Vector3(s*.381,1.166,J_CABIN_BULKHEAD))
		item.doors.append([panel,panel.position,s])
		slab(O,Vector3(.765,2.155,.16),"j_tarnish",0.,4)
		for dir in [-1.,1.]:
			var z=dir*.099
			slab(Vector3(.0,.0,z),Vector3(.665,2.033,.049),"j_oxide",0.,4)
			slab(Vector3(s*.147,-.039,z+dir*.037),Vector3(.296,1.886,.049),"j_olive",0.,4)
			slab(Vector3(-s*.349,.0,z),Vector3(.069,2.096,.077),"j_edge",0.,4)
			for j in 16:
				box(Vector3(-s*.293,.732-j*.1,z+dir*.029),Vector3(.069,.057,.041),"j_iron",0.,2)
			box(Vector3(-s*.206,.0,z+dir*.037),Vector3(.051,1.633,.037),"j_tarnish",0.,4)
			box(Vector3(-s*.207,.0,z+dir*.058),Vector3(.023,1.294,.014),"j_low",0.,2)
		end_child()
	barrier(Z*J_CABIN_BULKHEAD,1.535,.231,0.,false,2.237)
	item["seal"]=obstacles.back()
func j_open_doors(dt:float):
	var v=feet-A_ROOT
	if v.y<J_DECK-.5 or v.y>J_BERTH+.57:return
	for item in j_cabin_data:
		var u=item.inv*v
		var needed=absf(u.y)<.516 and absf(u.x)<1.47 and absf(u.z-J_CABIN_BULKHEAD)<2.863
		var next=move_toward(item.access,1. if needed else .0,dt*(4.031 if needed else 1.886))
		if is_equal_approx(next,item.access):continue
		item.access=next
		var f=smoothstep(.0,1.,next)
		for row in item.doors:
			row[0].position=row[1]+item.frame.basis.x*row[2]*(.755*f)
		item.seal[5]=-1400. if f>.684 else A_ROOT.y+item.frame.origin.y

const J_CANOPY_CODE="""
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
void fragment(){
	float angle=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float edge=pow(1.-angle,2.54);
	vec3 smoke=vec3(.012,.022,.024);
	ALBEDO=smoke+vec3(.016,.033,.027)*edge;
	METALLIC=.045;
	ROUGHNESS=.294;
	SPECULAR=.077;
	ALPHA=FRONT_FACING?.632+.235*edge:.128+.177*edge;
}
"""
func j_landing_probe():
	# A single parallax-corrected capture for the polished flight floor.
	# This probe only refreshes on initial entry, outside the steady-frame loop.
	if headless:return
	j_probe=ReflectionProbe.new()
	j_probe.name="Hangar floor reflections"
	j_probe.position=Vector3(.0,J_BERTH-.085,14.292)
	j_probe.origin_offset=Vector3(.0,-2.426,-6.134)
	j_probe.size=Vector3(39.2,16.724,39.86)
	j_probe.max_distance=45.
	j_probe.intensity=.79
	j_probe.box_projection=true
	j_probe.interior=false
	j_probe.enable_shadows=false
	j_probe.update_mode=ReflectionProbe.UPDATE_ONCE
	j_probe.ambient_mode=ReflectionProbe.AMBIENT_ENVIRONMENT
	stage.add_child(j_probe)

func j_approach_marks(frame:Transform3D,index:int):
	push(frame.origin,frame.basis)
	for s in [-1.,1.]:
		var x=s*2.269
		box(Vector3(x,.009,.052),Vector3(.036,.009,9.112),"j_bronze",0.,4)
		for z in [-4.479,-3.758,3.919,4.57]:
			box(Vector3(x,.014,z),Vector3(.174,.011,.057),"j_edge",0.,4)
		for j in 10:
			var z=(j-4.5)*.787+.046
			box(Vector3(x+s*.113,.012,z),Vector3(.025,.008,.413),"j_tarnish",0.,2)
		for z in [-4.614,4.704]:
			var p=Vector3(x,.014,z)
			box(p,Vector3(.216,.011,.093),"j_tarnish",0.,4)
			box(p-X*s*.243,Vector3(.334,.011,.053),"j_bronze",0.,4)
			box(p+X*s*.121,Vector3(.027,.011,.095),"j_edge",0.,4)
		if s>0.:
			text3("%02d"%index,Vector3(x-.404,.023,4.996),.346,Color("bca480"),Basis(X,-PI*.5),TYPE,16.24)
	pop()
func j_pit_cart(p:Vector3,angle:float,loaded=true):
	push(p,angle)
	shade(O,2.593,1.827)
	barrier(O,1.927,.978,0.,false,1.322)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var w=Vector3(s*.671,.132,t*.344)
			disk(w,.132,.116,"j_shoe",12,Basis(X,PI*.5),4)
			disk(w+Z*.059*t,.079,.032,"j_plate",12,Basis(X,PI*.5),4)
			disk(w+Z*.082*t,.033,.041,"j_oxide",10,Basis(X,PI*.5),4)
			stick(w+X*s*.114,w+Y*.172,.071,.033,"j_edge",4)
			slab(Vector3(s*.839,.599,t*.373),Vector3(.068,.919,.074),"j_rib",0.,4)
	for y in [.311,.789]:
		prism(Y*y,1.826,.079,.907,.086,"j_plate",4)
		prism(Y*(y+.044),1.747,.031,.855,.081,"j_shoe",4)
		for s in [-1.,1.]:
			slab(Vector3(.0,y+.048,s*.423),Vector3(1.676,.121,.06),"j_oxide",0.,4)
	for s in [-1.,1.]:
		rod(Vector3(s*.84,1.043,-.381),Vector3(s*.84,1.043,.38),.044,"j_edge",4,8)
		box(Vector3(s*.83,.632,.383),Vector3(.12,.163,.092),"j_rescue",0.,4)
	if loaded:
		j_air_bottle(Vector3(-.652,.844,-.011),true)
		for i in 3:
			slab(Vector3(.198+i*.023,.928+i*.147,.014),Vector3(.867,.139,.573),"j_oiled" if i<2 else "j_olive",0.,4)
			box(Vector3(.207+i*.023,.947+i*.147,.316),Vector3(.273,.066,.045),"j_iron",0.,4)
			for s in [-1.,1.]:
				box(Vector3(.199+i*.024+s*.273,.939+i*.147,.32),Vector3(.069,.086,.05),"j_bright",0.,2)
	else:
		for j in 4:
			var x=(j-1.5)*.411
			disk(Vector3(x,.995,.0),.154,.293,"j_bronze",12,0.,4)
			disk(Vector3(x,1.169,.0),.124,.071,"j_rib",12,0.,4)
			torus(Vector3(x,1.228,.0),.076,.017,"j_edge",0.,4,16)
	for j in range(5):
		var x=(j-2.)*.287
		pad(Vector3(x,.484,.0),Vector3(.282,.199,.493),"j_oxide",0.,4)
		box(Vector3(x,.492,.244),Vector3(.069,.101,.026),"j_bronze",0.,2)
	pop()

func j_recovery_station():
	var base=J_STATION
	push(base)
	shade(O,5.911,4.179)
	barrier(O,4.181,2.954,0.,false,4.612)
	prism(Y*.082,4.305,.164,2.961,.212,"j_iron")
	prism(Y*.182,4.018,.065,2.697,.183,"j_plate")
	for s in [-1.,1.]:
		var x=1.929*s
		for k in [-1.,1.]:
			var z=1.311*k
			slab(Vector3(x,2.229,z),Vector3(.242,4.474,.24),"j_oxide")
			slab(Vector3(x,2.571,z+.131*k),Vector3(.09,3.287,.061),"j_plate")
			slab(Vector3(x,.493,z),Vector3(.367,.841,.369),"j_rib")
			stick(Vector3(x,3.385,z),Vector3(x-s*.711,4.202,z),.241,.193,"j_oiled")
			for i in 5:box(Vector3(x,.33+i*.131,z+k*.193),Vector3(.206,.041,.03),"j_orange" if i%2==0 else "j_iron",0.,4)
		slab(Vector3(x,4.26,.0),Vector3(.299,.413,2.846),"j_iron")
		slab(Vector3(.0,4.339,1.311*s),Vector3(4.249,.372,.304),"j_rib")
		box(Vector3(.0,4.37,1.48*s),Vector3(2.791,.074,.083),"j_warm",0.,4)
		slab(Vector3(1.093*s,4.352,.0),Vector3(.284,.293,2.59),"j_iron")
		for k in [-1.,1.]:
			disk(Vector3(1.093*s,4.114,.712*k),.184,.319,"j_tarnish",16,Basis(Z,PI*.5),4)
			rod(Vector3(1.093*s,4.118,.472*k),Vector3(1.093*s,4.118,.965*k),.055,"j_plate",4,8)
	# The same drive controls the payload and changes the supporting cable lengths.
	var pallet=child("Suspended exchange pallet",Y*.218)
	j_anims.append([pallet,pallet.position,0])
	prism(Y*.082,2.596,.164,1.733,.117,"j_rib",4)
	prism(Y*.181,2.482,.076,1.654,.097,"j_olive",4)
	for s in [-1.,1.]:
		slab(Vector3(s*.576,.493,.0),Vector3(1.026,.551,1.277),"j_oxide" if s<.0 else "j_plate",0.,4)
		slab(Vector3(s*.576,.795,.0),Vector3(1.058,.076,1.318),"j_rib",0.,4)
		for k in [-1.,1.]:
			var x=s*.576+.292*k
			box(Vector3(x,.818,.0),Vector3(.087,.05,1.381),"j_bronze",0.,4)
			for q in [-1.,1.]:
				box(Vector3(x,.532,q*.674),Vector3(.084,.607,.048),"j_bronze",0.,4)
				box(Vector3(x,.51,q*.693),Vector3(.115,.136,.067),"j_edge",0.,4)
			torus(Vector3(s*1.093,.204,k*.712),.075,.026,"j_plate",Basis(X,PI*.5),4,16)
	end_child()
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			var line=child("Winch cable",Vector3(s*1.093,4.114,k*.712))
			j_anims.append([line,line.position,1])
			disk(-Y*.5,.023,1.,"j_edge",8,0.,4)
			end_child()
	pop()
	j_flight_switch(base+Vector3(2.824,.0,.542),PI*.5,J_HOIST,"Run recovery winch","Raising the exchange pallet","Lowering the exchange pallet",false,1.517)
	j_lighting(base+Vector3(.0,3.676,1.928),"f7cca1",2.798,6.497,.052)
func j_launch_equipment():
	j_stage("Maintenance carts and bay markings",-2)
	for j in j_cabin_data.size():j_approach_marks(j_cabin_data[j].frame,j+1)
	for level in 2:
		var y=J_DECK+level*J_LEVEL
		# Door identification is on both faces of the stair lintel.
		for s in [-1.,1.]:
			j_pit_cart(Vector3(12.652*s,y,1.237),-.312*s,level==0 and s>0. or level==1 and s<0.)
			crate(Vector3(s*14.69,y,13.086),s*.133,.928,"j_oxide",2 if level or s>0. else 1)
			crate(Vector3(s*16.161,y,12.709),-.203*s,.659,"j_plate",1)
			j_lighting(Vector3(s*14.374,y+3.287,12.437),"e2be8a",1.57,5.917,.119)
			slab(Vector3(s*12.234,y+4.911,1.329),Vector3(6.008,.283,.327),"j_rib")
			box(Vector3(s*12.234,y+4.751,1.329),Vector3(3.687,.093,.166),"j_day",0.,4)
			slab(Vector3(s*14.811,y+4.976,13.279),Vector3(6.087,.294,.346),"j_rib")
			box(Vector3(s*14.811,y+4.803,13.279),Vector3(3.948,.086,.157),"j_led",0.,4)
			slab(Vector3(s*4.455,y+4.977,30.367),Vector3(8.617,.284,.422),"j_iron")
			for j in range(3):
				box(Vector3(s*4.455+(j-1)*2.066,y+4.827,30.367),Vector3(1.973,.076,.212),"j_lamp",0.,4)
		if level:
			j_pit_cart(Vector3(10.387,y,25.666),PI*.395,false)
			wall_screen(Vector3(.0,y,32.22),PI,2.72)
		else:
			wall_screen(Vector3(-11.772,y,24.242),PI*.5,2.587)
			j_pit_cart(Vector3(11.066,y,23.263),-PI*.473,true)
			crate(Vector3(-8.947,y,30.489),.228,.949,"j_oiled",2)
			crate(Vector3(-7.467,y,30.815),-.126,.749,"j_plate",1)
	j_stage("Upper bay recovery",1)
	j_recovery_station()
func j_working_parts(delta:float):
	if not pier_controls.has(J_HOIST):return
	var winch=pier_controls[J_HOIST]
	var travel=smoothstep(.0,1.,winch.k)*2.397
	if not is_equal_approx(j_machine_state,travel) or j_ticks==.0:
		j_machine_state=travel
		for row in j_anims:
			if row[2]==0:row[0].position=row[1]+Y*travel
			else:row[0].scale.y=3.676-travel
	j_ticks+=delta

# The iris service gallery is physically separate from the occupied berths.
# Radial bearing housings meet the eight corners of the well. The drive
# motors can be exercised independently of the roof shutter.
func j_spindle(p:Vector3,angle:float,number:int):
	push(p,angle)
	barrier(O,1.109,1.291,0.,false,4.978)
	shade(O,1.817,1.73)
	prism(Y*.222,1.338,.473,1.381,.177,"j_iron")
	prism(Y*.522,1.15,.166,1.104,.148,"j_oiled")
	slab(Vector3(.0,2.714,-.433),Vector3(.851,4.711,.307),"j_iron")
	for s in [-1.,1.]:
		slab(Vector3(s*.413,2.997,-.1),Vector3(.213,4.158,.543),"j_plate")
		slab(Vector3(s*.446,2.944,.169),Vector3(.173,4.139,.163),"j_rib")
		box(Vector3(s*.438,3.331,.257),Vector3(.064,2.371,.027),"j_guide",0.,4)
		stick(Vector3(s*.484,.428,.511),Vector3(s*.436,1.508,.111),.125,.16,"j_edge",4,X)
		rod(Vector3(s*.243,1.629,.231),Vector3(s*.243,4.803,.231),.049,"j_bronze",4,8)
		for h in [2.18,3.17,4.16]:
			disk(Vector3(s*.243,h,.231),.081,.13,"j_plate",8,0.,4)
	slab(Vector3(.0,1.031,.182),Vector3(.81,1.134,.731),"j_rib")
	for h in [.714,1.532,4.361]:
		prism(Vector3(.0,h,.134),1.063,.193,.892,.159,"j_oxide",4)
	for h in [1.775,4.266]:
		disk(Vector3(.0,h,.178),.305,.169,"j_edge",16,0.,4)
		disk(Vector3(.0,h-.091,.178),.317,.062,"j_iron",16,0.,4)
	rod(Vector3(.0,1.864,.178),Vector3(.0,4.227,.178),.131,"j_bright",4,12)
	disk(Vector3(.0,1.112,.567),.326,.164,"j_iron",24,Basis(X,PI*.5),4)
	torus(Vector3(.0,1.112,.667),.284,.034,"j_edge",Basis(X,PI*.5),4,24)
	disk(Vector3(.0,1.112,.689),.246,.051,"j_tarnish",24,Basis(X,PI*.5),4)
	for k in 8:
		var r=rot(.0)*Basis(Z,TAU*k/8.)
		box(Vector3(.0,1.112,.737)+r*X*.173,Vector3(.075,.039,.043),"j_bronze" if k%2 else "j_edge",r,4)
	var head=child("Iris locking sleeve",Vector3(.0,1.917,.178))
	j_race.append([head,head.position,number])
	disk(Y*.462,.192,.857,"j_bronze",16,0.,4)
	for k in 6:
		var y=.091+k*.149
		disk(Y*y,.213,.058,"j_iron",16,0.,4)
		disk(Y*(y+.053),.221,.028,"j_edge",16,0.,4)
	disk(Y*.956,.198,.093,"j_plate",16,0.,4)
	disk(Y*.996,.159,.069,"j_day",16,0.,4)
	end_child()
	pop()

func j_fan_housing(p:Vector3,s:float):
	push(p)
	shade(O,6.002,5.97)
	barrier(O,4.737,5.638,0.,false,4.794)
	var axis=Basis(X,PI*.5)
	prism(Y*.296,4.906,.591,5.621,.374,"j_iron")
	prism(Y*.622,4.672,.236,5.546,.37,"j_oiled")
	prism(Y*.751,4.508,.093,5.38,.354,"j_edge")
	var mid=2.383
	var barrel=Vector3(.0,mid,.0)
	disk(barrel,1.821,4.936,"j_rib",32,axis)
	for z in [-2.31,-1.449,.0,1.449,2.31]:
		var far=absf(z)>2.
		disk(barrel+Z*z,1.859,.201,"j_iron",32,axis)
		torus(barrel+Z*z,1.857,.089,"j_bronze" if far else "j_oiled",axis,4,48)
		for j in 13:
			var a=(j-6)*PI/12.
			var r=Basis(Z,-a)
			slab(barrel+Z*z+r*Y*1.903,Vector3(.324,.089,.187),"j_edge" if far else "j_plate",r,4)
	for side in [-1.,1.]:
		var x=side*2.059
		for z in [-2.182,2.182]:
			slab(Vector3(x,2.292,z),Vector3(.41,3.551,.531),"j_iron")
			slab(Vector3(x+side*.184,2.452,z),Vector3(.164,3.461,.381),"j_oiled")
			stick(Vector3(x,3.376,z),Vector3(x*.607,4.443,z),.301,.409,"j_oxide")
			slab(Vector3(x,1.061,z),Vector3(.543,.734,.662),"j_plate")
			box(Vector3(x,1.073,z+signf(z)*.348),Vector3(.307,.129,.079),"j_day",0.,4)
		for y in [1.467,1.694,2.055,3.13]:
			var radius=.112 if y>2. else .071
			var point=Vector3(side*(2.034+radius),y,.0)
			rod(point-Z*2.109,point+Z*2.109,radius,"j_bronze" if y>1.6 else "j_plate",4,12)
			for z in [-1.63,.0,1.63]:
				disk(point+Z*z,radius+.03,.127,"j_rib",12,axis,4)
		for j in range(9):
			var z=(j-4.)*.409
			var tilt=Basis(Z,s*side*.528)
			slab(Vector3(side*1.617,3.371,z),Vector3(.862,.108,.301),"j_oiled",tilt,4)
		var z=side*2.498
		var hub=Vector3(.0,mid,z)
		disk(hub,1.749,.11,"j_shoe",32,axis,4)
		torus(hub+Z*side*.053,1.693,.122,"j_plate",axis,4,48)
		torus(hub+Z*side*.091,1.539,.043,"j_iron",axis,4,48)
		torus(hub+Z*side*.107,1.477,.024,"j_guide" if side<0. else "j_warm",axis,4,48)
		var spool=child("Drive impeller",hub+Z*.167*side)
		j_belt.append([spool,spool.basis,s*side*.977])
		for i in 16:
			var step=TAU*i/16.
			var r=Basis(Z,step)
			var a=r*Y*.369
			var b=r*(Y*1.391+X*.263)
			stick(a,b,.219,.106,"j_plate",4)
			stick(a+Z*.06*side,b-X*.036+Z*.046*side,.046,.06,"j_bronze" if i%4==0 else "j_oiled",4)
			slab(r*(Y*1.257+X*.188),Vector3(.329,.163,.112),"j_tarnish" if i%4 else "j_bright",r*Basis(Z,-.329),4)
		disk(O,.414,.301,"j_oxide",24,axis,4)
		disk(Z*.157*side,.344,.051,"j_edge",24,axis,4)
		disk(Z*.211*side,.227,.101,"j_iron",12,axis,4)
		end_child()
		# Fixed anti-contact guard and inspection marks.
		for r in [.541,.878,1.283,1.579]:
			torus(hub+Z*.316*side,r,.024,"j_rib",axis,4,48)
		for i in 8:
			var q=Basis(Z,TAU*i/8.)*Y
			rod(hub+Z*.327*side+q*.252,hub+Z*.327*side+q*1.759,.032,"j_iron",4,8)
		for i in 6:
			var dx=(i-2.5)*.539
			box(Vector3(dx,.354,2.825*side),Vector3(.371,.067,.056),"j_guide" if i%2 else "j_edge",0.,4)
		slab(Vector3(.0,4.495,side*2.198),Vector3(3.11,.271,.397),"j_rib")
		box(Vector3(.0,4.478,side*2.418),Vector3(2.199,.078,.069),"j_day",0.,4)
	# Four dedicated hot-return lines connect to the ceiling trunk.
	for j in 4:
		var z=(j-1.5)*.945
		rod(Vector3(.0,4.167,z),Vector3(.0,4.892,z),.208,"j_bronze",4,12)
		disk(Vector3(.0,4.306,z),.28,.139,"j_plate",12,0.,4)
		disk(Vector3(.0,4.719,z),.248,.124,"j_iron",12,0.,4)
	pop()

func j_engine_trunks():
	var y=J_SERVICE
	for s in [-1.,1.]:
		var x=s*6.788
		box(Vector3(x,y+4.898,21.334),Vector3(1.381,.431,16.78),"j_rib")
		for n in 10:
			var z=13.936+n*1.638
			slab(Vector3(x,y+4.729,z),Vector3(1.54,.263,.181),"j_oiled")
			if n%3==0:slab(Vector3(x,y+4.577,z),Vector3(.974,.144,.137),"j_edge")
		for j in 3:
			var cx=x+(j-1.)*.328
			var tube=Vector3(cx,y+4.617,13.057)
			rod(tube,tube+Z*16.434,.134 if j==1 else .084,"j_bronze" if j==1 else "j_oxide",4,12)
		for z in [3.413,9.021,15.197,29.621]:
			box(Vector3(s*12.734,y+4.724,z),Vector3(10.887,.426,.342),"j_iron")
			box(Vector3(s*12.521,y+4.553,z),Vector3(10.193,.187,.141),"j_oiled")
			for j in 3:
				box(Vector3(s*12.521+(j-1.)*2.758,y+4.451,z),Vector3(2.133,.093,.099),"j_lamp" if j%2==0 else "j_day",0.,4)
	for z in [15.776,19.271,29.297,31.558]:
		slab(Vector3(.0,y+4.807,z),Vector3(13.616,.395,.441),"j_iron")
		slab(Vector3(.0,y+4.623,z),Vector3(12.194,.172,.259),"j_bronze")
		for k in 3:
			box(Vector3((k-1.)*3.261,y+4.516,z),Vector3(2.839,.086,.145),"j_day",0.,4)
	for s in [-1.,1.]:
		var x=s*1.276
		rod(Vector3(x,y+4.638,14.886),Vector3(x,y+4.638,31.725),.105,"j_plate",4,12)
		for z in [16.11,19.66,29.685]:
			disk(Vector3(x,y+4.637,z),.155,.092,"j_rib",12,Basis(X,PI*.5),4)
func j_return_wall(x:float):
	push(Vector3(x,J_SERVICE,31.794),PI)
	barrier(O,2.315,1.217,0.,false,5.043)
	prism(Y*.293,2.316,.586,1.367,.187,"j_iron")
	prism(Y*.613,2.217,.178,1.219,.154,"j_edge")
	prism(Y*4.746,2.341,.641,1.346,.171,"j_iron")
	slab(Vector3(.0,2.597,-.318),Vector3(2.109,4.278,.491),"j_oxide")
	for k in 5:
		var u=(k-2.)*.393
		var p=Vector3(u,.583,.14)
		rod(p,p+Y*3.996,.135,"j_bronze" if k in [1,3] else "j_plate",4,12)
		for z in [.157,.674,2.854,3.59]:
			disk(p+Y*z,.166,.129,"j_iron",12,0.,4)
			disk(p+Y*(z+.093),.159,.064,"j_edge",12,0.,4)
	slab(Vector3(.0,1.867,.264),Vector3(2.181,.724,.427),"j_oiled")
	slab(Vector3(.0,1.828,.494),Vector3(1.937,.511,.096),"j_iron")
	for k in range(12):
		box(Vector3((k-5.5)*.148,1.867,.556),Vector3(.077,.207,.041),"j_guide" if k%5 else "j_orange",0.,4)
	pop()
func j_service_deck():
	j_stage("Iris bearings and cooling plant",2)
	var outer=j_octagon(J_APOTHEM+.379)
	j_edge_line(j_octagon(8.618),J_SERVICE+.014,.079,.029,"j_bronze",4)
	j_edge_line(j_octagon(8.747),J_SERVICE+.014,.04,.028,"j_rib",4)
	for k in outer.size():
		var q=outer[k]
		var v=(q-J_AXIS).normalized()
		j_spindle(a_flat(q+v*.533,J_SERVICE),atan2(v.x,v.y),k)
	for s in [-1.,1.]:
		var p=Vector3(s*6.788,J_SERVICE,24.164)
		j_fan_housing(p,s)
		j_return_wall(s*2.419)
		j_lighting(p+Vector3(.0,2.821,-4.215),"c3d5dd",3.872,7.193,.165)
		j_lighting(p+Vector3(.0,2.793,4.716),"f7ce96",3.456,6.277,.093)
		j_lighting(Vector3(s*12.138,J_SERVICE+3.104,5.326),"dfd9c5",3.469,8.621,.071)
		j_lighting(Vector3(s*10.512,J_SERVICE+2.534,14.011),"c7deee",3.024,7.813,.089)
		for z in [.057,7.311,14.188]:
			j_lighting(Vector3(s*4.039,J_SERVICE+3.214,z),"f5e2bd",2.632,6.342,.071)
	for z in [19.211,23.916,28.114]:
		j_lighting(Vector3(.0,J_SERVICE+3.41,z),"f1d4b4",2.547,6.063,.073)
	for x in [-3.167,3.167]:
		box(Vector3(x,J_SERVICE+.012,23.985),Vector3(.075,.02,10.327),"j_oxide",0.,4)
		for j in range(12):box(Vector3(x,J_SERVICE+.029,19.19+j*.871),Vector3(.051,.026,.479),"j_bright",0.,4)
	j_engine_trunks()
	j_flight_switch(Vector3(3.713,J_SERVICE,15.356),.314,J_IRIS,"Operate roof iris","Retracting the iris","Closing the iris",false,1.787)
	j_flight_switch(Vector3(-3.713,J_SERVICE,15.356),-.314,J_PUMP,"Cycle iris actuators","Running a drive test","Actuator test complete",false,1.787)
	wall_bank(Vector3(11.609,J_SERVICE,22.481),-PI*.5,2.929)
	# Service benches clear the path to the stair landing.
	j_pit_cart(Vector3(-13.714,J_SERVICE,24.758),.517,true)
	j_pit_cart(Vector3(-14.396,J_SERVICE,12.777),-1.433,false)
	crate(Vector3(-15.088,J_SERVICE,28.598),-.117,.984,"j_oiled",2)
	crate(Vector3(-13.536,J_SERVICE,28.738),.334,.776,"j_plate",1)
	wall_screen(Vector3(-16.696,J_SERVICE,19.471),PI*.5,2.946)
	j_lighting(Vector3(-14.294,J_SERVICE+3.35,23.521),"c1d7e4",3.268,7.123,.143)
	j_lighting(Vector3(-14.135,J_SERVICE+3.747,17.079),"f0d7b1",2.428,6.278,.138)
	j_lighting(Vector3(.0,J_SERVICE+2.517,16.07),"fcf1d3",3.197,6.886,.109)
	a_flush()
func j_cooling(delta:float):
	if not pier_controls.has(J_PUMP):return
	var pump=pier_controls[J_PUMP]
	var motion=sin(PI*j_open_amount)
	j_spin=fmod(j_spin+delta*(.151+2.913*pump.k+1.792*motion),TAU*1000.)
	for rotor in j_belt:
		rotor[0].basis=rotor[1]*Basis(Z,rotor[2]*j_spin)
	for row in j_race:
		var offset=row[2]*J_BLADE_STEP
		var lift=1.201*smoothstep(.0,1.,j_open_amount)
		var cycle=.521+.472*sin(pump.timer*1.747+offset)
		row[0].position=row[1]+Y*lerpf(lift,cycle,pump.k*(1.-motion))

# The roof is a real exterior walk. Perimeter beacons, prism scopes and
# cooling vents sit clear of the service and launch openings.
func j_viewer(p:Vector3,angle:float):
	push(p,angle)
	shade(O,1.923,1.706)
	barrier(O,1.099,1.482,0.,false,1.824)
	disk(Y*.119,.524,.239,"j_iron",16)
	disk(Y*.239,.478,.064,"j_edge",16)
	taper(Y*.329,.394,.271,.148,"j_oiled",12)
	disk(Y*.578,.206,.432,"j_bronze",12)
	disk(Y*.884,.236,.192,"j_oxide",12)
	for k in range(3):
		torus(Y*(.461+.119*k),.216,.021,"j_edge",0.,4,24)
	disk(Y*1.026,.324,.117,"j_rib",12)
	for s in [-1.,1.]:
		slab(Vector3(s*.197,1.286,-.113),Vector3(.084,.526,.292),"j_edge",Basis(X,-.286))
		disk(Vector3(s*.229,1.414,-.174),.129,.112,"j_iron",12,Basis(Z,PI*.5),4)
		disk(Vector3(s*.289,1.414,-.174),.093,.037,"j_bronze",12,Basis(Z,PI*.5),4)
	push(Vector3(.0,1.462,-.108),Basis(X,-.131))
	var axis=Basis(X,PI*.5)
	disk(O,.177,.858,"j_oxide",16,axis)
	for z in [-.347,-.211,.214,.387]:
		disk(Z*z,.201,.06,"j_iron",16,axis)
		disk(Z*(z+.034),.193,.037,"j_edge",16,axis,4)
	taper(-Z*.521,.234,.176,.229,"j_bronze",16,axis)
	disk(-Z*.653,.257,.134,"j_rib",16,axis)
	disk(-Z*.728,.222,.034,"j_guide",16,axis,4)
	disk(-Z*.755,.196,.026,"j_smoke",16,axis,0)
	taper(Z*.514,.162,.107,.258,"j_plate",16,axis)
	disk(Z*.677,.106,.106,"j_shoe",12,axis)
	disk(Z*.736,.063,.026,"j_guide",12,axis,4)
	for s in [-1.,1.]:
		stick(Vector3(s*.216,-.02,.283),Vector3(s*.271,-.116,.391),.047,.07,"j_edge",4)
		rod(Vector3(s*.271,-.139,.39),Vector3(s*.268,-.139,.555),.047,"j_shoe",4,10)
	pop()
	site("scope",Vector3(.0,1.398,.495),"Use the observation scope",.718,3.165,Z)
	pop()
func j_approach_beacon(p:Vector3,angle:float,height:float,index:int):
	push(p,angle)
	shade(O,2.294,2.219)
	round_stop(O,.864,height+.062)
	prism(Y*.23,1.388,.461,1.431,.278,"j_rib")
	prism(Y*.50,1.191,.151,1.309,.236,"j_edge")
	prism(Y*.724,1.083,.346,1.141,.21,"j_oiled")
	var stem=height-1.391
	taper(Y*(.868+stem*.5),.348,.165,stem,"j_plate",8,PI*.125)
	for i in 4:
		var a=PI*.5*i
		var v=face(a)
		stick(v*.426+Y*.653,v*.171+Y*(height-.651),.096,.083,"j_bronze",4,X if i%2==0 else Z)
		stick(v*.604+Y*.491,v*.284+Y*(height*.543),.154,.199,"j_rib",4,X if i%2==0 else Z)
		box(v*.643+Y*.315,Vector3(.169,.077,.177),"j_guide",a,4)
	for k in range(4):
		var y=.921+(stem-.213)*k/3.
		disk(Y*y,.43-k*.071,.105,"j_iron",8,PI*.125,4)
	disk(Y*(height-.571),.348,.133,"j_iron",12)
	disk(Y*(height-.481),.297,.071,"j_edge",12)
	disk(Y*(height-.301),.231,.311,"j_oxide",12)
	disk(Y*(height-.107),.327,.079,"j_iron",12)
	taper(Y*(height-.015),.314,.111,.114,"j_plate",12)
	for j in range(4):
		var a=TAU*j/4.
		box(Y*(height-.311)+face(a)*.279,Vector3(.069,.337,.074),"j_rib",a,4)
	j_beacon_points.append([pose*local_frame(Y*(height-.315)),index])
	pop()
func j_beacon_lamp(frame:Transform3D,index:int):
	var beacon=child("Signal lamp",frame.origin,frame.basis)
	disk(O,.254,.264,"j_signal_white" if index%2 else "j_signal_amber",12,0.,0)
	for t in [-1.,1.]:
		torus(Y*.177*t,.283,.034,"j_signal_amber",0.,0,24)
	var spot=j_lighting(O,"fff0c7" if index%2 else "ff9854",.0,5.714,.023,91.)
	j_projected.append([beacon,spot,index])
	end_child()
func j_roof_vents(p:Vector3,angle:float):
	push(p,angle)
	barrier(O,4.762,3.423,0.,false,1.356)
	shade(O,5.938,4.427)
	prism(Y*.201,4.896,.404,3.554,.418,"gunmetal")
	prism(Y*.432,4.829,.113,3.403,.388,"bronze")
	prism(Y*.73,4.674,.521,3.291,.332,"j_iron")
	prism(Y*1.011,4.71,.101,3.357,.376,"j_plate")
	for s in [-1.,1.]:
		var x=s*1.071
		disk(Vector3(x,1.071,.0),.951,.042,"j_shoe",32)
		torus(Vector3(x,1.13,.0),.906,.093,"j_oiled",0.,4,40)
		torus(Vector3(x,1.164,.0),.811,.036,"j_bronze",0.,4,40)
		torus(Vector3(x,1.189,.0),.758,.021,"j_edge",0.,4,40)
		for k in range(13):
			var z=(k-6.)*.116
			var w=sqrt(maxf(.0,.591-z*z))*2.
			slab(Vector3(x,1.116,z),Vector3(w,.077,.061),"j_rib",Basis(X,.314),4)
			box(Vector3(x,1.153,z+.018),Vector3(w,.019,.024),"j_edge",0.,4)
		for k in 6:
			var a=TAU*k/6.
			rod(Vector3(x,1.201,.0),Vector3(x,1.201,.0)+face(a)*.816,.029,"j_oiled",4,8)
		disk(Vector3(x,1.191,.0),.138,.137,"j_bronze",12)
		for j in range(6):
			var z=(j-2.5)*.402
			box(Vector3(s*2.344,.724,z),Vector3(.084,.377,.19),"j_plate",0.,4)
		for i in 4:
			slab(Vector3(.0,.574+i*.099,s*1.633),Vector3(3.903,.046,.178),"j_oiled",0.,4)
	for s in [-1.,1.]:
		for k in [-1.,1.]:
			disk(Vector3(s*1.873,1.131,k*1.247),.116,.219,"j_rib",10)
			disk(Vector3(s*1.873,1.239,k*1.247),.081,.061,"j_day",10,0.,4)
	pop()
func j_roof_walk():
	var rim=j_octagon(7.07)
	for band in [[6.876,.123,"j_iron"],[7.018,.074,"j_oiled"],[7.435,.182,"j_bronze"],[7.639,.064,"j_edge"],[8.064,.092,"j_rib"]]:
		j_edge_line(j_octagon(band[0]),J_ROOF+.019,band[1],.038,band[2],4)
	for k in rim.size():
		var v=(rim[k]-J_AXIS).normalized()
		var p=a_flat(rim[k]+v*.264,J_ROOF)
		push(p,atan2(v.x,v.y))
		prism(Y*.081,.931,.152,.754,.136,"j_rib",4)
		prism(Y*.169,.648,.092,.571,.098,"j_edge",4)
		box(Y*.214,Vector3(.446,.033,.371),"j_iron",0.,4)
		for j in 4:
			box(Vector3((j-1.5)*.101,.237,.0),Vector3(.067,.037,.299),"j_day",0.,4)
		pop()
		var a=rim[k]
		var b=rim[(k+1)%8]
		var width=a_span(a,b,J_ROOF)
		for j in 8:
			var x=(j-3.5)*width*.095
			slab(Vector3(x,.052,.169),Vector3(.291,.093,.126),"j_iron",0.,4)
		pop()
	for offset in [-.543,-.832,-1.327]:
		for poly in Geometry2D.offset_polygon(j_tower,offset,Geometry2D.JOIN_MITER):
			j_edge_line(poly,J_ROOF+.013,.064 if offset> -1. else .101,.027,"j_bronze" if offset<-.7 else "j_edge",4)
	for s in [-1.,1.]:
		# Flush radial deck joints and brass tie inserts.
		for z in [2.594,6.796,11.103,15.392,27.132,28.996]:
			var inner=8.043 if z<13. else 2.001
			var outer=17.267 if z<27. else 13.668
			var a=Vector2(s*inner,z)
			var b=Vector2(s*outer,z)
			a_strip(a,b,J_ROOF+.011,.117,"j_iron")
			for j in 6:
				var q=a.lerp(b,(j+.5)/6.)
				box(a_flat(q,J_ROOF+.017),Vector3(.367,.022,.058),"j_plate",0.,4)
		for d in [14.755,27.477]:
			for j in 3:
				var x=s*(8.591+j*.627)
				box(Vector3(x,J_ROOF+.02,d),Vector3(.11,.034,2.259),"j_bronze" if j%2 else "j_edge",0.,4)
	# Landing indications follow the octagonal housing. An off state leaves
	# the passive brass inserts visible on the same foundations.
	for k in range(4):
		var lamps=child("Perimeter sequence %d"%k,O)
		for i in 8:
			var a=rim[i]
			var b=rim[(i+1)%8]
			var width=a_span(a,b,J_ROOF)
			for j in [k,7-k]:
				var x=(j-3.5)*width*.095
				box(Vector3(x,.108,.169),Vector3(.234,.043,.101),"j_signal_white" if i%2 else "j_signal_amber",0.,0)
			pop()
		j_signal[k]=lamps
		end_child()
func j_roof_deck():
	j_stage("Tower skywalk")
	j_roof_node=stage
	glow("j_signal_white","d1f1fb",3.943)
	glow("j_signal_amber","ff9949",4.756)
	j_on_rail(j_tower,J_ROOF,true)
	j_roof_trim.append(child("Skywalk flight controls"))
	j_roof_walk()
	j_flight_switch(Vector3(1.943,J_ROOF,14.679),.175,J_IRIS,"Operate roof iris","Retracting the iris","Closing the iris",false,1.783)
	j_flight_switch(Vector3(-1.943,J_ROOF,14.679),-.175,J_ROOF_TEST,"Switch approach beacons","Guide lights enabled","Guide lights off",true,1.783)
	a_flush()
	end_child()
	j_approach_beacon(Vector3(14.964,J_ROOF,.674),.211,6.311,0)
	j_approach_beacon(Vector3(-14.964,J_ROOF,.674),-.211,6.311,1)
	j_approach_beacon(Vector3(10.618,J_ROOF,30.373),.535,4.819,2)
	j_approach_beacon(Vector3(-10.618,J_ROOF,30.373),-.535,4.819,3)
	j_approach_beacon(Vector3(17.091,J_ROOF,14.294),PI*.5,3.108,4)
	j_approach_beacon(Vector3(-17.091,J_ROOF,14.294),-PI*.5,3.108,5)
	for lamp in j_beacon_points:j_beacon_lamp(lamp[0],lamp[1])
	j_roof_trim.append(child("Vent banks and scopes"))
	j_viewer(Vector3(-17.289,J_ROOF,17.189),PI*.5)
	j_viewer(Vector3(11.72,J_ROOF,-1.862),.095)
	j_viewer(Vector3(17.334,J_ROOF,8.697),-PI*.5)
	j_roof_vents(Vector3(-14.039,J_ROOF,21.713),PI*.5)
	j_roof_vents(Vector3(-11.627,J_ROOF,26.358),.175)
	j_roof_vents(Vector3(12.314,J_ROOF,4.779),.0)
	j_roof_vents(Vector3(-12.314,J_ROOF,4.779),.0)
	# Recessed exhaust ribs on the roof-side face of the stair headhouse.
	for i in range(4):
		var z=19.624+1.447*i
		slab(Vector3(J_STAIR_L-.239,J_ROOF+1.634,z),Vector3(.257,2.779,1.233),"j_oiled")
		slab(Vector3(J_STAIR_L-.357,J_ROOF+1.636,z),Vector3(.108,2.423,1.066),"j_iron")
		for j in 14:
			slab(Vector3(J_STAIR_L-.421,J_ROOF+.569+j*.164,z),Vector3(.113,.091,.877),"j_plate",Basis(Z,-.213),4)
		barrier(Vector3(J_STAIR_L-.301,J_ROOF,z),.314,1.23,0.,false,2.874)
	a_flush()
	end_child()
func j_beacon_cycle(_delta:float):
	if not pier_controls.has(J_ROOF_TEST):return
	var tick0=pier_controls[J_ROOF_TEST].timer
	var on=pier_controls[J_ROOF_TEST].k>.123
	for row in j_projected:
		var t=fmod(tick0+row[2]*.298,2.277)
		var level=1. if t<.18 or t>.284 and t<.49 else .0
		row[0].visible=on and level>.5
		row[1].light_energy=level*3.471
	for k in j_signal:
		j_signal[k].visible=on and (int(tick0*4.426)+k)%4<2
