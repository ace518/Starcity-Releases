extends "res://scripts/expedition.gd"
## Spire and city centre rebuild (integration, Sonnet 5). Calls the modules in spire_rebuild/ and switches off what they replace.
const Podium=preload("res://scripts/spire_rebuild/podium.gd")
const Shell=preload("res://scripts/spire_rebuild/spire_shell.gd")
const Circ=preload("res://scripts/spire_rebuild/circulation.gd")
const Medical=preload("res://scripts/spire_rebuild/medical.gd")

func stages()->Array:
	var out:=[]
	for job in super.stages():
		match str(job[1].get_method()):
			"open_plaza":out.append(["Opening the plaza",Podium.build.bind(self)])
			"connectors":out.append(["Connecting galleries",Podium.connect_places.bind(self)])
			"shell_control","shell_power","shell_transit","shells_districts","build_shoulders":pass
			"build_lightmap":
				out.append(["Raising the spire shell",Shell.build.bind(self)])
				out.append(["Preparing gate medical",Medical.build.bind(self)])
				out.append(["Fitting the spire routes",Circ.build.bind(self)])
				out.append(job)
			_:out.append(job)
	return out

# replaced by podium.gd and spire_shell.gd (their replaces() lists)
func t_transfer_envelope():pass
func t_transfer_gallery():pass
func t_shaft_spans():pass
func t_low_armour():pass
func t_neck():pass
func t_adapter():pass
func sm_neck():pass
func sm_jaws():pass
func keel_approach():pass
func keel_flank(_s:float):pass

func circ_nav(on:bool):
	Circ.nav(self,on)
## Holds S-01 while someone is on its stair or inside; opens its side door (S-01 room only).
func circ_holds_floor()->bool:
	return Circ.holds_floor(self,feet)
func circ_side_door()->bool:
	return true
func _medical(p:Vector3)->bool:
	return not is_nan(Medical.surface(p))
func zone_of(p:Vector3)->String:
	if is_nan(Circ.surface(p)) and _medical(p):return "gatemed"
	var mine:String=Circ.zone(p)
	if mine!="":return mine
	return super.zone_of(p)
func terrain(p:Vector3)->float:
	var h:float=Circ.surface(p)
	if not is_nan(h):return h
	h=Medical.surface(p)
	if not is_nan(h):return h
	return super.terrain(p)
func collision(p:Vector3,rad=PLAYER_RADIUS):
	if not is_nan(Circ.surface(p)):
		if Circ.blocked(self,p,rad):return true
		# hall side of the two doors: the hall's own furniture still counts
		return p.x<18.4 and p.y>T_H-1. and p.y<T_H+2. and super.collision(p,rad)
	if _medical(p):return _solid(p,rad)
	return super.collision(p,rad)
## Plain obstacle test (as motion.gd), for rooms outside the gate hall's own bounds.
func _solid(p:Vector3,rad:float)->bool:
	var v=xx(p)
	for ob in nearby.get(Vector2i(floori(p.x/5.),floori(p.z/5.)),[]):
		if p.y+1.84<ob[5] or p.y>ob[5]+ob[7]+.16:continue
		var d:Vector2=v-ob[0]
		if ob[6]:
			if d.length_squared()<(ob[3]+rad)*(ob[3]+rad):return true
		else:
			var dx=maxf(0.,absf(d.dot(ob[1]))-ob[3])
			var dz=maxf(0.,absf(d.dot(ob[2]))-ob[4])
			if dx*dx+dz*dz<rad*rad:return true
	return false
func atrium_tick(delta:float):
	super.atrium_tick(delta)
	Circ.tick(self,delta)
func activate():
	if ready_to_walk and overlay=="" and riding==null and seat_phase=="" and not zoomed:
		var found=find_target()
		if found.has("circ") and Circ.use(self,found):
			focus=found
			return
	super.activate()
