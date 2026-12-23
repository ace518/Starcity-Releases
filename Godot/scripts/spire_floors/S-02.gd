# New file scripts/spire_floors/S-02.gd. Replaces call_use() furniture on S-02 only.
extends RefCounted
## Security ready room (west) and a light corridor fit-out. Boxes only, no rotation,
## nine material:sh pairs. The room shell is in spire_rooms.gd _s02_room().

static func furnish(g, _d: Dictionary, _i: int) -> void:
	_lockers(g)
	_bench(g)
	_briefing(g)
	_board(g)
	_charging(g)
	_cases(g)
	_corridor(g)

## Ten deep bays on the outer wall: four closed, six with hung kit.
static func _lockers(g) -> void:
	for k: int in 11:
		g.box(Vector3(-12.045, 1.37, 6.3 + 1.2 * float(k)), Vector3(0.73, 2.46, 0.1), "a_column")
	g.box(Vector3(-12.115, 0.0675, 12.3), Vector3(0.59, 0.155, 12.06), "a_portal")
	g.box(Vector3(-12.055, 0.178, 12.3), Vector3(0.71, 0.064, 12.0), "a_column")
	g.box(Vector3(-12.035, 2.71, 12.3), Vector3(0.75, 0.3, 12.14), "a_column")
	g.box(Vector3(-12.3875, 1.385, 12.3), Vector3(0.035, 2.37, 12.0), "a_recess", 0.0, 4)
	g.box(Vector3(-12.075, 1.945, 12.3), Vector3(0.67, 0.05, 12.0), "a_column")
	g.box(Vector3(-11.735, 2.555, 12.3), Vector3(0.03, 0.02, 11.9), "a_amber", 0.0, 4)
	for k: int in 10:
		var z: float = 6.9 + 1.2 * float(k)
		if k % 3 == 0:
			for side: float in [-1.0, 1.0]:
				g.box(Vector3(-11.775, 1.065, z + side * 0.2775), Vector3(0.05, 1.72, 0.53), "a_keys")
				g.box(Vector3(-11.7425, 1.18, z + side * 0.06), Vector3(0.025, 0.35, 0.03), "a_trim", 0.0, 4)
			g.box(Vector3(-11.775, 2.265, z), Vector3(0.05, 0.6, 1.07), "a_keys")
		else:
			g.box(Vector3(-12.08, 1.74, z), Vector3(0.04, 0.04, 1.12), "a_trim", 0.0, 4)
			g.box(Vector3(-12.08, 1.345, z), Vector3(0.16, 0.79, 0.52), "a_leather")
			g.box(Vector3(-11.9775, 1.35, z), Vector3(0.055, 0.4, 0.36), "a_keys")
			for side: float in [-1.0, 1.0]:
				g.box(Vector3(-12.025, 0.3275, z + side * 0.15), Vector3(0.35, 0.245, 0.18), "a_leather")
			g.box(Vector3(-12.0, 2.0825, z), Vector3(0.3, 0.235, 0.32), "a_keys")
			g.box(Vector3(-11.846, 2.08, z), Vector3(0.016, 0.08, 0.26), "a_recess", 0.0, 4)
	g.barrier(Vector3(-12.02, 0.0, 12.3), 0.76, 12.1)

static func _bench(g) -> void:
	g.box(Vector3(-10.5, 0.47, 15.3), Vector3(0.5, 0.1, 4.6), "a_leather")
	g.box(Vector3(-10.5, 0.3975, 15.3), Vector3(0.46, 0.055, 4.56), "a_table")
	for z: float in [13.2, 15.3, 17.4]:
		g.box(Vector3(-10.5, 0.1855, z), Vector3(0.36, 0.379, 0.1), "a_portal")
	g.box(Vector3(-10.264, 0.3975, 15.3), Vector3(0.018, 0.025, 4.5), "a_trim", 0.0, 4)
	g.barrier(Vector3(-10.5, 0.0, 15.3), 0.5, 4.6)

## Small table with five seats. The north end stays open toward the board.
static func _briefing(g) -> void:
	g.box(Vector3(-7.7, 0.835, 7.7), Vector3(1.2, 0.07, 2.2), "a_table")
	g.box(Vector3(-7.7, 0.7675, 7.7), Vector3(1.04, 0.075, 2.0), "a_portal")
	for z: float in [7.0, 8.4]:
		g.box(Vector3(-7.7, 0.3655, z), Vector3(0.6, 0.739, 0.14), "a_portal")
	g.box(Vector3(-7.7, 0.871, 7.7), Vector3(0.8, 0.01, 1.6), "a_recess", 0.0, 4)
	g.box(Vector3(-7.85, 0.8775, 7.35), Vector3(0.3, 0.007, 0.04), "a_teal", 0.0, 4)
	g.box(Vector3(-7.7, 0.8775, 7.75), Vector3(0.04, 0.007, 0.7), "a_teal", 0.0, 4)
	g.box(Vector3(-7.5, 0.8775, 8.2), Vector3(0.22, 0.007, 0.22), "a_teal", 0.0, 4)
	g.barrier(Vector3(-7.7, 0.0, 7.7), 1.2, 2.2)
	for z: float in [7.15, 8.25]:
		_seat(g, Vector3(-8.65, 0.0, z), Vector3(-1.0, 0.0, 0.0))
		_seat(g, Vector3(-6.75, 0.0, z), Vector3(1.0, 0.0, 0.0))
	_seat(g, Vector3(-7.7, 0.0, 9.15), Vector3(0.0, 0.0, 1.0))

## out points from the table to the chair back.
static func _seat(g, p: Vector3, out: Vector3) -> void:
	g.box(p + Vector3(0.0, 0.213, 0.0), Vector3(0.3, 0.434, 0.3), "a_portal")
	g.box(p + Vector3(0.0, 0.47, 0.0), Vector3(0.5, 0.1, 0.5), "a_leather")
	var back: Vector3 = Vector3(0.08, 0.52, 0.46) if absf(out.x) > 0.5 else Vector3(0.46, 0.52, 0.08)
	g.box(p + out * 0.205 + Vector3(0.0, 0.76, 0.0), back, "a_leather")
	g.barrier(p, 0.5, 0.5)

## Status board on the north end wall: a level stack, two links, sector blocks.
static func _board(g) -> void:
	g.box(Vector3(-7.7, 2.1, 4.33), Vector3(3.78, 1.68, 0.08), "a_column")
	g.box(Vector3(-7.7, 2.1, 4.376), Vector3(3.6, 1.5, 0.02), "a_recess", 0.0, 4)
	for y: float in [1.3, 2.9]:
		g.box(Vector3(-7.7, y, 4.4), Vector3(3.8, 0.1, 0.08), "a_portal")
	for x: float in [-9.55, -5.85]:
		g.box(Vector3(x, 2.1, 4.4), Vector3(0.1, 1.5, 0.08), "a_portal")
	var widths: Array[float] = [0.9, 0.72, 0.72, 0.5, 0.64, 0.36]
	for k: int in widths.size():
		g.box(Vector3(-8.75, 1.55 + 0.22 * float(k), 4.387), Vector3(widths[k], 0.08, 0.014), "a_teal", 0.0, 4)
	g.box(Vector3(-7.75, 2.21, 4.387), Vector3(0.7, 0.025, 0.014), "a_teal", 0.0, 4)
	g.box(Vector3(-7.4, 1.9275, 4.387), Vector3(0.025, 0.54, 0.014), "a_teal", 0.0, 4)
	for x: float in [-6.85, -6.35]:
		for y: float in [1.7, 2.45]:
			g.box(Vector3(x, y, 4.387), Vector3(0.32, 0.26, 0.014), "a_teal", 0.0, 4)
	g.box(Vector3(-6.6, 2.08, 4.387), Vector3(0.22, 0.14, 0.014), "a_amber", 0.0, 4)
	g.box(Vector3(-7.4, 1.58, 4.387), Vector3(0.12, 0.12, 0.014), "a_amber", 0.0, 4)
	g.box(Vector3(-7.7, 1.055, 4.455), Vector3(3.9, 0.07, 0.33), "a_table")
	g.barrier(Vector3(-7.7, 0.0, 4.45), 3.9, 0.34)

## Open charging shelves on the inner wall, between the two openings.
static func _charging(g) -> void:
	g.box(Vector3(-3.81, 1.1, 14.5), Vector3(0.04, 2.18, 1.7), "a_recess", 0.0, 4)
	for z: float in [13.64, 15.36]:
		g.box(Vector3(-3.96, 1.125, z), Vector3(0.34, 2.25, 0.08), "a_column")
	g.box(Vector3(-3.95, 0.273, 14.5), Vector3(0.32, 0.554, 1.68), "a_column")
	for y: float in [1.0, 1.52]:
		g.box(Vector3(-3.95, y, 14.5), Vector3(0.32, 0.04, 1.68), "a_column")
	g.box(Vector3(-3.97, 2.225, 14.5), Vector3(0.36, 0.09, 1.84), "a_column")
	for top: float in [0.55, 1.02, 1.54]:
		for z: float in [14.05, 14.9]:
			g.box(Vector3(-3.95, top + 0.12, z), Vector3(0.22, 0.25, 0.5), "a_keys")
			g.box(Vector3(-4.062, top + 0.17, z), Vector3(0.012, 0.03, 0.14), "a_amber", 0.0, 4)
	g.barrier(Vector3(-3.97, 0.0, 14.5), 0.36, 1.84)

## Sealed kit cases on a low stand at the south end.
static func _cases(g) -> void:
	g.box(Vector3(-8.0, 0.058, 19.905), Vector3(3.0, 0.124, 0.81), "a_portal")
	# centre x, bottom, height, width, depth
	var cases: Array = [[-8.9, 0.115, 0.5, 0.8, 0.6], [-8.0, 0.115, 0.7, 0.8, 0.6], [-7.1, 0.115, 0.45, 0.8, 0.6], [-8.9, 0.61, 0.35, 0.6, 0.5]]
	for k: int in cases.size():
		var row: Array = cases[k]
		var x: float = row[0]
		var y: float = row[1] + row[2] * 0.5
		var depth: float = row[4]
		g.box(Vector3(x, y, 19.95), Vector3(row[3], row[2], depth), "a_keys" if k % 2 == 0 else "a_column")
		g.box(Vector3(x, y, 19.95 - depth * 0.5 - 0.004), Vector3(0.2, 0.07, 0.016), "a_trim", 0.0, 4)
	g.barrier(Vector3(-8.0, 0.0, 19.9), 3.0, 0.82)
	# Warm lines under the hung frame over the table.
	for x: float in [-8.25, -7.15]:
		g.box(Vector3(x, 3.343, 7.7), Vector3(0.05, 0.022, 1.9), "a_amber", 0.0, 4)

## Two locker pairs on the east wall and one bench on the west wall, outside |x| < .95.
static func _corridor(g) -> void:
	for z: float in [8.3, 15.7]:
		g.box(Vector3(2.355, 1.098, z), Vector3(0.55, 2.204, 1.4), "a_column")
		for side: float in [-1.0, 1.0]:
			g.box(Vector3(2.07, 1.15, z + side * 0.34), Vector3(0.03, 1.9, 0.62), "a_keys")
			g.box(Vector3(2.047, 1.25, z + side * 0.1), Vector3(0.025, 0.3, 0.03), "a_trim", 0.0, 4)
		g.barrier(Vector3(2.33, 0.0, z), 0.62, 1.4)
	g.box(Vector3(-2.37, 0.47, 20.2), Vector3(0.52, 0.1, 2.0), "a_leather")
	g.box(Vector3(-2.4, 0.208, 20.2), Vector3(0.46, 0.424, 1.8), "a_table")
	g.box(Vector3(-2.585, 0.95, 20.2), Vector3(0.09, 0.5, 2.0), "a_leather")
	g.barrier(Vector3(-2.365, 0.0, 20.2), 0.53, 2.0)
