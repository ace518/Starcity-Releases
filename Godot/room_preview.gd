# SPDX-License-Identifier: MIT
# Sample entry: one still, lit view of the S-02 briefing room.
extends "res://scripts/kit.gd"

const ROOMS := preload("res://scripts/spire_rooms.gd")
const S02 := preload("res://scripts/spire_floors/S-02.gd")

const EYE: Vector3 = Vector3(-4.8, 1.695, 12.2)
const TARGET: Vector3 = Vector3(-10.0, 0.95, 7.9)


func _ready() -> void:
	primitive_library()
	_sample_materials()
	# The kit expects the camera to exist before start().
	_sample_camera()
	_sample_environment()
	start("Briefing sample", Vector3.ZERO)
	ROOMS._s02_room(self, "a_lower")
	S02.furnish(self, {}, 5)
	flush()
	_sample_lights()


# The twelve materials the room and furniture use, with the values from atrium.gd.
func _sample_materials() -> void:
	surface("a_wall", "calcite", "435e60", 4.68, 2.57, .579, .68, .119, .08, .942)
	surface("a_column", "patina", "534f52", 2.61, 2.63, .291, .412, .481, .171, .823)
	surface("a_portal", "patina", "56483e", 2.37, 2.93, .331, .386, .519, .238, .788)
	surface("a_glint", "patina", "ad9782", 1.94, 2.83, .29, .308, .592, .159, .949)
	surface("a_lower", "calcite", "503321", 4.41, 2.518, .381, .268, .136, .053, .816)
	surface("a_trim", "patina", "996348", 2.68, 2.845, .349, .337, .408, .188, .811)
	surface("a_table", "patina", "563127", 2.38, 2.79, .356, .421, .243, .149, .787)
	surface("a_leather", "hide", "231c20", .561, 18.31, .587, .632, .04, .261, .74)
	surface("a_keys", "aggregate", "524446", 2.831, 6.47, .38, .263, .41, .135, .733)
	plain("a_recess", "18171e", .568, .27)
	glow("a_amber", "ffdfac", 1.74)
	glow("a_teal", "44e9ec", 1.58)


func _sample_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.look_at_from_position(to_global(EYE), to_global(TARGET))
	cam.current = true


# Plain settings that work in both Forward+ and Compatibility.
func _sample_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b1116")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa6ad")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _sample_lights() -> void:
	# Warm key over the table, below the hung frame. This is the only shadow.
	light(Vector3(-7.4, 3.05, 8.5), "ffce96", 2.6, 8.5, true)
	# Cool wash for the status board.
	light(Vector3(-8.4, 2.9, 5.7), "c5edff", 1.8, 6.5)
	# Cool light along the locker wall.
	light(Vector3(-10.4, 3.2, 10.8), "c5edff", 2.0, 7.0)
	# Soft warm fill near the viewer.
	light(Vector3(-6.0, 3.4, 13.4), "ffce96", 1.4, 8.0)
