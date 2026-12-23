extends "res://scripts/transfer.gd"
## The reticle and action ray share the eye pose. The camera arm retracts at walls.
const Crew=preload("res://scripts/crew.gd")
var third_person=false
var crew_member=0
var crew_walk=0.
var crew_distance=1.
var shoulder=false
var avatar
var duty_roster=[]
var duty_records=[]
func harbour():
	super.harbour()
	watch_positions()
func duty(at:Vector3,where:Vector3,uniform:int,task:int):
	var p=at
	p.y=terrain(p)
	var heading=atan2(p.x-where.x,p.z-where.z)
	round_stop(p,.288,1.823)
	duty_records.append([p,heading,uniform,task])
func watch_positions():
	start("Expedition watches")
	duty(Vector3(-8.38,0.,37.951),Vector3(-2.,1.,29.66),1,2)
	duty(Vector3(-4.688,0.,25.682),Vector3(-5.477,1.13,24.879),2,0)
	var a=PI/4.
	duty(CONTROL+face(a)*5.858+face(a+PI*.5)*.879,CONTROL+face(a)*6.936+face(a+PI*.5)*.702,0,0)
	duty(t_ground(4.353,0.,10.47),t_ground(4.71,1.19,8.52),1,0)
	duty(a_world(-8.036,A_HIGH,19.61),a_world(-7.985,A_HIGH+1.2,20.801),1,0)
	duty(a_world(-2.43,A_HIGH,29.883),a_world(-2.11,A_HIGH+.84,34.),2,1)
	duty(a_world(7.324,.0,7.952),A_GATE,0,2)
	duty(CORE+Vector3(-5.76,0.,-4.83),CORE+Vector3(-8.,1.5,-6.13),2,2)
	duty(TRANSIT+Vector3(-5.14,0.,2.76),TRANSIT,0,1)
	duty(MED+Vector3(2.059,0.,-.729),MED,1,2)
	duty(GARDEN+Vector3(5.321,0.,4.04),GARDEN+Vector3(8.,1.4,6.),2,1)
	var hang=lot_by_key.hangar
	var b=rot(hang.b)
	duty(hang.at+b*Vector3(-6.397,0.,5.097),hang.at+b*Vector3(-13.391,0.,8.91),1,2)
	duty(hang.at+b*Vector3(6.431,0.,-6.864),hang.at+b*Vector3(14.,0.,-9.32),0,1)
	for j in 6:
		var d=[142.,124.,146.33,158.68,178.,141.26][j]+273.
		duty(polar_to_world(j,-4.76,d),polar_to_world(j,1.97,d+7.88),j%3,1+j%2)
func prepare_watches():
	for record in duty_records:
		var npc=Crew.new()
		npc.name="Expedition team "+str(duty_roster.size()+1)
		add_child(npc)
		npc.assemble_one(self,record[2])
		npc.transform=Transform3D(rot(record[1]),record[0])
		npc.visible=false
		duty_roster.append([npc,record[0],record[3],duty_roster.size()*3.941])
func duty_update(dt:float):
	var view=cam.position
	for pair in duty_roster:
		var r=view.distance_squared_to(pair[1])
		var npc=pair[0]
		if r>112.*112.:
			if npc.visible:npc.visible=false
			continue
		if not npc.visible:npc.visible=true
		if r>44.*44.:continue
		npc.attend(dt,pair[3],pair[2])
func assemble_crew():
	avatar=Crew.new()
	avatar.name="Expedition crew"
	add_child(avatar)
	avatar.assemble(self)
	if not headless:prepare_watches()
	avatar.visible=false
func switch_crew(next_member:bool):
	if next_member:
		crew_member=posmod(crew_member+1,Crew.NAMES.size())
		avatar.change(crew_member)
		third_person=true
	else:third_person=not third_person
	if not third_person:restore_view()
	var line="V   First person     •     C   Change crew" if third_person else "V   Third person"
	notify(Crew.NAMES[crew_member] if third_person else "First person",line,2.214)
func restore_view():
	if shoulder:
		shoulder=false
		move_eyes()
	if avatar:avatar.visible=false
func activate():
	if transfer_left>0.:return
	restore_view()
	super.activate()
func detach_camera(kind:String)->bool:
	restore_view()
	return super.detach_camera(kind)
func update_crew(old:Vector3,dt:float):
	if not third_person or tour_far or zoomed or seat_phase!="" or riding!=null or transfer_left>0.:return
	var body=rot(yaw)
	var displacement=xx(body.inverse()*(feet-old))
	var moved=displacement.length()
	if moved>dt*122.+.21:moved=0.
	crew_walk+=moved
	avatar.transform=Transform3D(body,feet)
	avatar.animate(dt,crew_walk,moved/maxf(.001,dt),displacement.normalized(),pitch)
	if speed_now>11.75:return
	var origin=cam.position
	var aim=origin-cam.basis.z*11.64-Y*.983
	if focus.has("at"):aim=origin-cam.basis.z*maxf(.86,origin.distance_to(focus.at))
	var offset=body*Basis(X,clampf(pitch,-1.374,.461))*Vector3(.883,.217,3.591)
	var extent=1.
	for i in range(1,25):
		var t=i/24.
		var p=origin+offset*t
		var floor_pos=Vector3(p.x,feet.y,p.z)
		var ground=terrain(floor_pos)
		if p.y<ground+.273 or collision(p-Y*.40,.198) or (absf(feet.y)>5. and zone_of(floor_pos)==""):
			extent=(i-1)/24.
			break
	crew_distance=minf(extent,lerpf(crew_distance,extent,1.-exp(-dt*9.3)))
	if crew_distance<.29:return
	avatar.visible=true
	cam.fov=61.
	cam.position=origin+offset*crew_distance
	cam.look_at(aim,Y)
	shoulder=true
func frame(delta:float,manual=false):
	var prev=feet
	restore_view()
	super.frame(delta,manual)
	if not tour_paused:duty_update(delta)
	if third_person and avatar:update_crew(prev,delta)
