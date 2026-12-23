extends "res://scripts/earth.gd"
## Feet remain on the navigation surface during a jump. Ballistic height is
## independent of floor selection, so jumping never changes tower storeys.
var air_height=0.
var air_speed=0.
var falling=false
var perch=0
var perch_saved=Transform3D.IDENTITY
var perch_fov=70.
const OUTLOOKS=[
	[Vector3(.0,3.48,-14.8),Vector3(-7.,-72.,-41.),74.],
	[Vector3(.15,5.68,-10.66),Vector3(0.,2.646,.3),63.],
	[Vector3(4.65,8.071,11.51),Vector3(-.391,2.371,1.71),61.]
]
func on_porch(p:Vector3)->bool:
	if absf(p.y-A_ROOT.y-A_DECK)>1.2:return false
	var q=a_local(p)
	return q.y< -1.91 and q.y>=REAR_EDGE-.01 and absf(q.x)<=4.73 and Geometry2D.is_point_in_polygon(q,apse_outline)
func zone_of(p:Vector3)->String:
	if on_porch(p):return "gate"
	return super.zone_of(p)
func terrain(p:Vector3)->float:
	if on_porch(p):return A_ROOT.y+A_DECK
	return super.terrain(p)
func collision(p:Vector3,rad=PLAYER_RADIUS):
	var v=p-A_ROOT
	if absf(v.y-A_DECK)<2. and v.z< -1.86:
		var gap=2.24*smoothstep(0.,1.,apse_slide)*.863
		if absf(v.x)<rad+2.0 and absf(v.z+5.26-.586*absf(v.x))<.19+rad*1.16  and (gap<=rad or absf(v.x)>gap-rad):return true
		if v.z<REAR_EDGE+rad+.084 and air_height<1.074:return true
	return super.collision(p,rad)
func can_see_apse()->bool:
	var v=feet-A_ROOT
	return not in_crossing(feet-T_GROUND) and absf(v.x)<19. and v.z<33. and v.z> -14. and absf(v.y)<10. and not falling and tour_kind==""
func toggle_apse():
	if not can_see_apse():return
	var v=feet-A_ROOT
	if apse_open and absf(v.x)<2.08 and absf(v.z+5.25-.586*absf(v.x))<.93:
		notify("Step clear of the glass")
		return
	apse_open=not apse_open
	sound.cue("travel",-13.,1.6,A_ROOT-Z*4.83)
	notify("Sea balcony","Opening glass" if apse_open else "Closing glass")
func find_target():
	if can_see_apse():
		var v=feet-A_ROOT
		if absf(v.x)<3.81 and absf(v.z+5.)<4.34 and v.z< -1.:
			for s in A_BANDS:
				var at=A_ROOT+Vector3(s*(.22+1.93*smoothstep(0.,1.,apse_slide)),1.88,-5.02+1.13*smoothstep(0.,1.,apse_slide))
				var ray=at-cam.position
				if ray.length()<4.5 and ray.dot(-cam.basis.z)>.47 and ray.cross(cam.basis.z).length()<1.24:
					return {"tag":"apse","name":"Close balcony glass" if apse_open else "Slide open balcony glass","at":at}
	return super.find_target()
func activate():
	if falling:return
	if perch:
		change_perch(0)
		return
	if not away and overlay=="" and can_see_apse() and find_target().get("tag","")=="apse":toggle_apse()
	else:super.activate()
func change_perch(next:int):
	if next and not can_see_apse():return
	if perch==0:
		perch_saved=cam.transform
		perch_fov=cam.fov
	perch=next
	if perch==0:
		cam.transform=perch_saved
		cam.fov=perch_fov
		return
	if perch==2:apse_open=true
	if assisted:cancel_navigation(false)
	show_perch()
func show_perch():
	var view=OUTLOOKS[perch-1]
	cam.position=A_ROOT+view[0]
	cam.look_at(A_ROOT+view[1],Y)
	cam.fov=view[2]
	focus={}
	hover_ring.visible=false
	if avatar:avatar.visible=false
	update_culling()
func start_jump():
	if perch or falling or air_height>.0 or air_speed!=0. or overlay!="" or riding!=null or seat_phase!="" or zoomed or tour_kind!="" or transfer_left>0.:return
	if assisted:cancel_navigation(false)
	air_speed=5.32
	if active_room in ["skiff","skiff_stair","skiff_stairs"] or (away and feet.z>15.5):air_speed=2.56
func step(motion:Vector3):
	if falling:return
	if air_height>1.074 and on_porch(feet) and absf(feet.x)<2.12 and feet.z+motion.z<A_ROOT.z+REAR_EDGE:
		feet.z=A_ROOT.z+REAR_EDGE-.21
		feet.y+=air_height
		air_height=0.
		falling=true
		if avatar:avatar.visible=false
		return
	var was=feet.y
	super.step(motion)
	if air_height>0. or air_speed>0.:air_height=maxf(0.,air_height+was-feet.y)
func move_eyes():
	super.move_eyes()
	if air_height>0. and not zoomed:cam.position.y+=air_height
func fall_tick(dt:float):
	air_speed=maxf(-53.,air_speed-9.81*dt)
	feet.y+=dt*air_speed
	feet.z-=dt*3.21
	move_eyes()
	update_culling()
	# Recall above the lower roofs, before the player could intersect them.
	if feet.y<57.:
		falling=false
		air_speed=0.
		place_player(A_ROOT+Vector3(.0,A_DECK,-9.),Basis.IDENTITY)
		notify("Recovered on the sea balcony")
func frame(delta:float,manual=false):
	if falling:
		fall_tick(delta)
		return
	if air_speed!=0. or air_height>0.:
		air_height+=air_speed*delta-4.905*delta*delta
		air_speed-=9.81*delta
		if air_height<=0. or riding!=null or seat_phase!="" or tour_kind!="":
			air_speed=0.
			air_height=0.
	super.frame(delta,manual or perch!=0)
	if avatar and avatar.visible:avatar.position.y+=air_height
	if perch:show_perch()
