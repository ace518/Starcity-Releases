extends Node
var model
var streams:Dictionary={}
var audio_nodes:Dictionary={}
var mute=false
var silent=false
var stride=0
var listener_tone=0.
func setup(sim):
	model=sim
	silent=model.test or OS.get_cmdline_user_args().has("--no-sound")
	if silent:return
	for key in ["air","swell","hum","deep","vortex","step0","step1","step2","step3","spin","engage","clamp","beam","travel","signal","ignite"]:
		var clip=load("res://assets/"+key+".ogg")
		streams[key]=clip
		if key in ["air","swell","deep","vortex","hum"]:
			clip.loop=true
			var voice=AudioStreamPlayer.new()
			voice.stream=clip
			voice.volume_db=-66.
			add_child(voice)
			voice.play()
			audio_nodes[key]=voice
func cue(key:String,volume=-12.,speed=1.,pos=null):
	if silent or mute:return
	var voice
	if pos==null:
		voice=AudioStreamPlayer.new()
		add_child(voice)
	else:
		voice=AudioStreamPlayer3D.new()
		add_child(voice)
		voice.position=pos
		voice.unit_size=7.5
		voice.attenuation_filter_cutoff_hz=9900.
		voice.max_distance=49.
	voice.stream=streams[key]
	voice.volume_db=volume
	voice.pitch_scale=speed
	voice.finished.connect(voice.queue_free)
	voice.play()
# Keep the continuous fade in the mixer. A web player gain write fans
# out to six AudioParams, including channels with no signal.
var web_fades={}
func fade(name_tag:String,volume:float,delta:float,rate=3.):
	var node=audio_nodes[name_tag]
	var target=-70. if mute else volume
	var alpha=1.-exp(-delta*rate)
	if not OS.has_feature("web"):
		node.volume_db=lerpf(node.volume_db,target,alpha)
		return
	var current:float=node.volume_db
	var next=lerpf(web_fades.get(name_tag,current),target,alpha)
	web_fades[name_tag]=next
	if absf(next-current)>=.08 or (absf(next-target)<.001 and absf(target-current)>.001):
		node.volume_db=next
func foot():
	stride=(stride+1)%4
	var outside=model.active_room in ["gallery","plaza","terrace"] or model.active_room.begins_with("pier_")
	cue("step"+str(stride),-15.5 if outside else -17.6,randf_range(.87,1.07)*(1.07 if model.speed_now>4. else 1.))
func update(dt:float):
	if silent:return
	var p:Vector3=model.cam.position if model.tour_far else model.feet
	var sea_distance=clampf((-p.y-5.)/6.,0.,1.)
	var outside=model.active_room in ["gallery","plaza","terrace"] or model.active_room.begins_with("pier_")
	if model.tour_far:
		var zone=model.zone_of(p) if p.y<6. else ""
		outside=zone in ["","gallery","plaza","terrace"] or zone.begins_with("pier_")
	var broad=0. if outside or model.aerial else 1.
	var reactor=clampf(1.-p.distance_to(model.CORE)/19.,0.,1.)
	var gate=clampf(1.-p.distance_to(model.GATE_POINT)/34.,0.,1.)
	fade("swell",-16.4-16.*broad-33.*sea_distance,dt)
	fade("deep",-54.+36.*sea_distance,dt)
	fade("air",-33.+10.*broad-15.*sea_distance,dt)
	fade("hum",-59.+reactor*(43.+4.*model.core_blend),dt,5.)
	var pitch=.89+model.core_blend*.344+.017*sin(model.tick*1.7)
	if not OS.has_feature("web") or absf(pitch-audio_nodes.hum.pitch_scale)>=.001:
		audio_nodes.hum.pitch_scale=pitch
	fade("vortex",-58.+49.*gate if model.gate_phase in ["open","forming"] else -64.,dt,3.)
