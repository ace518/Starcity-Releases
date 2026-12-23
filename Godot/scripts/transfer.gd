extends "res://scripts/walkway.gd"
## Local transporter network. Each stop is a physical site on a walkable deck.
var stations=[]
var origin_station=0
var target_station=1
var transfer_left=0.
var transfer_done=false
var transfer_count=0
var transfer_veil=0.
func harbour():
	super.harbour()
	stations=[{"id":"transit","at":TRANSIT,"a":0.,"name":"Central spire","doors":[],"entry":TRANSIT+Z*1.051}]
	for i in 6:transporter_cabinet(i)
	station_booth("east_terrace","Gate Room east",a_world(22.18,0.,14.),-PI*.5)
	station_booth("transfer","Tower concourse",t_ground(-10.41,0.,5.36),0.)
func draw_circuit(p:Vector3,scale_factor:float):
	push(p)
	var r=scale_factor/1656.
	for j in range(top_rings.size()-1):
		var loop=top_rings[j]
		for h in loop.size():
			var a=loop[h]*r
			var b=loop[(h+1)%loop.size()]*r
			stick(Vector3(a.x,-a.y,0.),Vector3(b.x,-b.y,0.),.0034,.003,"ice",2)
	for j in 9:
		var q=Vector3(0.,0.,.004)
		if j>=7:q+=Vector3(.053 if j==7 else -.053,.036,0.)
		if j<6:
			var v=polar_to_world(j,8.85,420.64)
			q+=Vector3(v.x,-v.z,0.)*r
			stick(Vector3(.0,.0,.003),q,.002,.002,"dim",2)
		ball(q,Vector3(.032,.032,.014),"rose_light",0.,2)
	for s in [-1.,1.]:
		for j in 6:
			var y=.166-.062*j
			box(Vector3(.442*s,y,0.),Vector3(.083+.031*(j%3),.005,.003),"ice",0.,2)
			box(Vector3(.517*s,y+.009,0.),Vector3(.021,.003,.003),"dim",0.,2)
	pop()
func transporter_cabinet(i:int):
	var a=sector_angle(i)-PI*.5
	var at=polar_to_world(i,8.85,420.64)
	var district=PIER_NAMES[i]+" pier"
	station_booth("pier_"+PIER_IDS[i],district,at,a)
func station_booth(id:String,district:String,at:Vector3,a:float):
	var station={"id":id,"at":at,"name":district,"a":a,"doors":[],"entry":at+face(a)*.157,"open":0.}
	stations.append(station)
	start(district+" transporter",at,a)
	prism(Y*.003,3.724,.081,3.538,.322,"gunmetal")
	prism(Y*.051,2.848,.031,2.928,.214,"bronze")
	prism(Y*.071,2.632,.029,2.795,.181,"plate")
	prism(Y*3.217,3.798,.389,3.782,.291,"steel")
	prism(Y*3.425,3.666,.086,3.543,.232,"copper")
	prism(Y*3.589,3.431,.273,3.256,.184,"bronze")
	prism(Y*3.792,3.184,.141,2.813,.155,"gunmetal")
	box(Vector3(0.,1.571,-1.521),Vector3(3.464,3.123,.231),"bronze")
	barrier(-Z*1.521,3.464,.231,0.,false,3.435)
	for s in [-1.,1.]:
		var x=1.623*s
		box(Vector3(x,1.62,0.),Vector3(.289,3.24,3.27),"bronze")
		barrier(X*x,.311,3.27,0.,false,3.391)
		for j in 3:
			var z=(j-1)*.974
			slab(Vector3(1.809*s,1.625,z),Vector3(.116,2.988,.892),"gunmetal")
			slab(Vector3(1.403*s,1.625,z),Vector3(.18,2.988,.954),"copper")
			slab(Vector3(1.311*s,1.621,z),Vector3(.086,2.588,.831),"bronze")
			box(Vector3(1.874*s,1.611,z),Vector3(.051,2.742,.081),"alloy",0.,0)
		for z in [-1.333,1.261]:
			slab(Vector3(1.344*s,1.521,z),Vector3(.354,3.025,.192),"gunmetal")
			box(Vector3(1.157*s,1.526,z),Vector3(.028,2.311,.074),"honey",0.,0)
		box(Vector3(1.368*s,1.534,1.534),Vector3(.804,3.032,.259),"copper")
		barrier(Vector3(1.373*s,.0,1.421),.826,.531,0.,false,3.12)
		slab(Vector3(1.394*s,1.542,1.712),Vector3(.519,3.089,.168),"alloy")
		for y in [.089,.319,2.632,2.891]:
			box(Vector3(1.398*s,y,1.827),Vector3(.621,.117,.148),"steel")
		box(Vector3(1.412*s,1.54,1.818),Vector3(.247,.962,.111),"gunmetal")
		slab(Vector3(1.412*s,1.54,1.894),Vector3(.086,.794,.067),"honey",0.,0)
		var door_part=child("Transporter leaf",Vector3(.468*s,.071,1.316))
		station.doors.append(door_part)
		box(Y*1.482,Vector3(.936,2.968,.138),"bronze")
		for facing in [-1.,1.]:
			push(O,0. if facing>0. else PI)
			slab(Vector3(0,1.471,.086),Vector3(.85,2.721,.056),"gunmetal")
			for j in 5:
				var arrow=Vector3(-.418*s*facing,1.024+.251*j,.133)
				stick(arrow,arrow+Vector3(.724*s*facing,-.359,0.),.161,.033,"copper",0)
				stick(arrow+Z*.021,arrow+Vector3(.719*s*facing,-.361,.021),.044,.009,"rose_light",0)
			pop()
		end_child()
	box(Vector3(0,2.821,1.596),Vector3(2.027,.426,.299),"steel")
	text3("TRANSPORTER",Vector3(0,2.831,1.764),.174,Color("f4d5ad"),0.,UI_FONT,31.)
	box(Y*2.996,Vector3(2.349,.067,1.789),"brass")
	for j in 7:
		box(Vector3(.272*(j-3),2.951,0),Vector3(.085,.059,1.607),"honey",0.,2)
	slab(Vector3(0.,1.573,-1.289),Vector3(1.844,2.872,.243),"bronze")
	slab(Vector3(0.,1.584,-1.141),Vector3(1.478,1.238,.111),"gunmetal")
	box(Vector3(0.,1.581,-1.071),Vector3(1.291,.957,.062),"void")
	draw_circuit(Vector3(0.,1.587,-1.031),.882)
	for y in [.317,.571,.821,2.286,2.543,2.793]:
		for s in [-1.,1.]:
			stick(Vector3(0.,y,-1.134),Vector3(s*.236,y,-1.134),.054,.077,"steel",0)
			stick(Vector3(s*.236,y,-1.134),Vector3(s*.356,y+.102,-1.134),.054,.077,"steel",0)
			stick(Vector3(s*.356,y+.102,-1.134),Vector3(s*.823,y+.102,-1.134),.054,.077,"steel",0)
	var hatch=child("Concealed destination screen",Vector3(0.,1.59,-.968))
	station["hatch"]=hatch
	slab(O,Vector3(1.421,1.069,.068),"bronze")
	slab(Z*.047,Vector3(1.212,.894,.034),"copper")
	box(Z*.065,Vector3(1.184,.819,.039),"bronze")
	for z in [-.26,-.08,.08,.26]:
		box(Vector3(0.,z,.089),Vector3(.832,.023,.028),"brass")
	end_child()
	var ring=child("Local phase field")
	taper(Y*1.51,1.11,.934,2.896,"beam",24,0.,0)
	for k in 20:
		rod(face(k*PI/10.)*.994+Y*.093,face(k*PI/10.)*.918+Y*2.947,.008,"ice",0)
	end_child()
	ring.visible=false
	station["beam"]=ring
	light(Y*2.566,"ffd6a2",1.954,4.74)
	light(Vector3(0.,2.628,2.42),"ffdcac",2.321,5.31)
	ground_light(here(Z*2.311),5.,true)
	var panel=site("beam",Vector3(0.,1.569,-.927),"Choose a transporter station",.756,2.385,Z)
	panel["station"]=stations.size()-1
	station["panel"]=panel
	flush()
func nearby_station()->Dictionary:
	if away or active_shell!="" or riding!=null:return {}
	var best={}
	var dist=300.
	for s in stations:
		var delta:Vector3=feet-s.entry
		if absf(delta.y)>7.:continue
		var r=delta.length()
		if r>=dist:continue
		best=s
		dist=r
	return best
func find_target():
	# Entering the booth should work even when facing its doors.
	for j in range(1,stations.size()):
		var s=stations[j]
		var v=rot(-s.a)*(feet-s.at)
		if absf(v.y)<.26 and absf(v.x)<.97 and v.z>-.97 and v.z<.98:
			hover_row=-1
			return s.panel
	return super.find_target()
func update_stations(delta:float):
	for n in range(1,stations.size()):
		var s=stations[n]
		var d=feet-s.at
		var nearby_me=absf(d.y)<2.3 and xx(d).length()<4.541
		if s.open==0. and not nearby_me and transfer_left==0. and not s.beam.visible:continue
		var local=rot(-s.a)*d
		var show=nearby_me and local.z> -1.4 and absf(local.x)<2.056
		var locked=transfer_left>0. and n in [origin_station,target_station] and transfer_left>.574
		var threshold=nearby_me and absf(local.x)<1.078 and local.z>.67 and local.z<1.98
		s.open=move_toward(s.open,1. if (show and not locked) or threshold else 0.,delta*2.69)
		var opening=smoothstep(.0,1.,s.open)
		for j in 2:s.doors[j].position.x=(1 if j else -1)*(.468+opening*.967)
		s.hatch.position.y=move_toward(s.hatch.position.y,2.733 if show and local.z<1.889 else 1.59,delta*2.148)
		s.beam.visible=transfer_left>.36 and n in [origin_station,target_station]
func choose_station(k:int):
	var n=stations.size()
	if n<2:return
	target_station=posmod(k,n)
	if target_station==origin_station:target_station=posmod(target_station+1,n)
func step_station(step_value:int):
	var k=posmod(target_station+step_value,stations.size())
	if k==origin_station:k=posmod(k+step_value,stations.size())
	target_station=k
func station_map(activated:Dictionary):
	origin_station=activated.get("station",0)
	choose_station(0 if origin_station!=0 else 5)
	if origin_station==0:pad_timer=4.31
	sound.cue("signal",-14.,1.17)
	open_overlay("transporter")
func depart():
	if transfer_left>0. or overlay!="transporter" or target_station==origin_station:return
	var s=stations[target_station]
	if not legal(s.entry):
		notify("Station obstructed",s.name)
		return
	open_overlay("")
	transfer_left=1.96
	transfer_done=false
	if origin_station==0 or target_station==0:pad_timer=2.459
	sound.cue("beam",-9.71,1.13)
func transfer_step(dt:float):
	if transfer_left<=0.:return
	transfer_left=maxf(0.,transfer_left-dt)
	transfer_veil=smoothstep(.16,.924,transfer_left)*smoothstep(1.921,1.081,transfer_left)
	if transfer_left<.986 and not transfer_done:
		var s=stations[target_station]
		transfer_done=true
		if place_player(s.entry,rot(s.a+PI)*Basis(X,-.05)):
			transfer_count+=1
			notify(s.name,"Transport complete",2.26)
			done_task("beam")
		else:notify("Destination unavailable",s.name)
func frame(delta:float,manual=false):
	update_stations(delta)
	if transfer_left>0.:
		transfer_step(delta)
		super.frame(delta,true)
	else:super.frame(delta,manual)
