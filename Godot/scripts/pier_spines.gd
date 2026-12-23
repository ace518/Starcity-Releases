extends "res://scripts/skyline_blocks.gd"
## Outer-arm pier ribs (Sonnet worker). Drop-in for game/scripts/pier_spines.gd.
## Contract: build_spines() is called from stages(), after harbour and before index_space.
## Four assemblies: 0 blade buttress, 1 setback shelves with lift shaft, 2 split pylon, 3 utility gallery.
## Nothing comes within 8.5 m of an arm's centre line except a few overhead trusses (underside 14.1 m).
## Lots come from districts.json (all_lots): w runs along the arm, d across it (harbour.gd).
## West arm (index 4) is clear from d=453 to 547 m.
## Far mesh: one per material per arm. Fine detail: two range-limited chunks per arm.

const SPINE_D0 := 104.0
const SPINE_D1 := 610.0
const RIB_X := 9.5
const RIB_W := 2.0
const SEG_LEN := 14.0
const SEG_STEP := 24.0
const LOW_H := 4.0
const TALL_H := 16.0
const DUCT_Y := 14.5
const DUCT_THICK := 0.8
const SKIP_ARMS := []
const WEST_GAP := Vector2(453.0, 547.0)
const NO_DUCT := Vector2(196.0, 410.0)
const KEEP_MARGIN := 7.0
const DOOR_RADIUS := 4.5

const RIB_IN := 8.5            # nearest face to the arm centre line
const RIB_OUT := 12.7          # widest canted foot
const ROOM_BAND := 12.0        # a room face inside this half-width clears both flanks
const DOORWAY := 4.5           # no rib within lot.z +/- this on the lot's side
const BAY_MIN := 8.0
const BAY_LEN := [15.0, 12.5, 17.0, 13.0, 14.0, 16.0]
const BAY_GAP := [8.0, 10.0, 7.5, 9.0, 8.5]
const BAY_KIND := [0, 2, 1, 3, 0, 1, 2, 3]
const CROSS_PER_SIDE := 2      # trusses per arm on each side of the open window
const CROSS_APART := 40.0
const DETAIL_CHUNK := 260.0
const DETAIL_RANGE := 205.0

var spine_log := []
var spine_keep := []
var spine_skips := {}
var spine_polys := []          # building and room footprints, world x/z
var spine_access := []         # [from, to] ground lines from building doors to the pier road
var spine_shut := {}           # Vector2i(arm, side) -> Array[Vector2] of closed d ranges
var sp_fine := {}              # detail faces waiting, per chunk
var sp_side := 1.0

func load_spine_keep() -> void:
	spine_keep = []
	spine_polys = []
	spine_access = []
	spine_shut = {}
	for arm in 6:
		for s in [-1, 1]:
			spine_shut[Vector2i(arm, s)] = []
	for lot in all_lots:
		_sp_shut_lot(lot)
	for s in [-1, 1]:
		spine_shut[Vector2i(4, s)].append(WEST_GAP)
	if not FileAccess.file_exists("res://data/massing.json"):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/massing.json"))
	if data == null or not data.has("keep_clear"):
		return
	var entries := []
	for c in data["keep_clear"]:
		var at := Vector2(float(c["x"]), float(c["z"]))
		spine_keep.append(Vector3(at.x, float(c["radius"]), at.y))
		# transporters and pier stops open onto the road from both flanks
		if c.get("kind", "") in ["transporter", "pier_stop"]:
			for arm in 6:
				var v := _sp_arm_xz(arm, at)
				if v.y > SPINE_D0 and v.y < SPINE_D1 and absf(v.x) < 20.0:
					var half := float(c["radius"]) + 2.0
					for s in [-1, 1]:
						spine_shut[Vector2i(arm, s)].append(Vector2(v.y - half, v.y + half))
	# Building doors and approaches also stay clear (radius 4.5 m).
	for b in data.get("buildings", []):
		if b.has("door"):
			spine_keep.append(Vector3(float(b["door"]["x"]), DOOR_RADIUS, float(b["door"]["z"])))
		if b.has("approach"):
			spine_keep.append(Vector3(float(b["approach"]["x"]), DOOR_RADIUS, float(b["approach"]["z"])))
			entries.append(Vector2(float(b["approach"]["x"]), float(b["approach"]["z"])))
		var poly := PackedVector2Array()
		for q in b.get("footprint", []):
			poly.append(Vector2(float(q[0]), float(q[1])))
		if poly.size() > 2:
			spine_polys.append(poly)
	# A straight 3 m side access from each nearby door to the pier road.
	for e: Vector2 in entries:
		for arm in 6:
			var v := _sp_arm_xz(arm, e)
			if v.y > SPINE_D0 - 10.0 and v.y < SPINE_D1 + 10.0 and absf(v.x) < 45.0:
				spine_access.append([e, _sp_world(arm, 0.0, v.y)])

## Doorway span on the lot's side, its footprint, and both flanks if its face is near the road.
func _sp_shut_lot(lot: Dictionary) -> void:
	var arm := int(lot.i)
	var side := 1 if float(lot.x) > 0.0 else -1
	var z := float(lot.z)
	var half := float(lot.w) * 0.5
	var face_u := absf(float(lot.x)) - float(lot.d) * 0.5
	spine_shut[Vector2i(arm, side)].append(Vector2(z - DOORWAY, z + DOORWAY))
	if face_u < RIB_OUT + 0.3:
		spine_shut[Vector2i(arm, side)].append(Vector2(z - half - 0.5, z + half + 0.5))
	if face_u < ROOM_BAND:
		spine_shut[Vector2i(arm, -side)].append(Vector2(z - half - 0.5, z + half + 0.5))

func _sp_world(arm: int, lateral: float, d: float) -> Vector2:
	var p := rot(sector_angle(arm)) * Vector3(lateral, 0.0, d)
	return Vector2(p.x, p.z)

func _sp_arm_xz(arm: int, w: Vector2) -> Vector2:
	var p := rot(sector_angle(arm)).inverse() * Vector3(w.x, 0.0, w.y)
	return Vector2(p.x, p.z)

func spine_blocked(arm: int, lateral: float, zc: float) -> bool:
	for band: Vector2 in spine_shut.get(Vector2i(arm, int(signf(lateral))), []):
		if zc > band.x and zc < band.y:
			return true
	var p := rot(sector_angle(arm)) * Vector3(lateral, 0.0, zc)
	for k: Vector3 in spine_keep:
		var dx: float = p.x - k.x
		var dz: float = p.z - k.z
		if sqrt(dx * dx + dz * dz) < k.y + KEEP_MARGIN:
			return true
	return false

## Parts of [d0, d1] on one flank that lots, transporters and the west gap leave open.
func spine_open_spans(arm: int, s: float, d0: float, d1: float) -> Array:
	var spans := [Vector2(d0, d1)]
	for band: Vector2 in spine_shut[Vector2i(arm, int(s))]:
		var next := []
		for p: Vector2 in spans:
			if band.y <= p.x or band.x >= p.y:
				next.append(p)
				continue
			if band.x > p.x:
				next.append(Vector2(p.x, band.x))
			if band.y < p.y:
				next.append(Vector2(band.y, p.y))
		spans = next
	return spans.filter(func(p: Vector2): return p.y - p.x >= BAY_MIN)

## Why a span on one flank may not be built ("" when it may).
func spine_bay_block(arm: int, s: float, d0: float, d1: float) -> String:
	var rect := PackedVector2Array([_sp_world(arm, s * RIB_IN, d0), _sp_world(arm, s * RIB_OUT, d0), _sp_world(arm, s * RIB_OUT, d1), _sp_world(arm, s * RIB_IN, d1)])
	for k: Vector3 in spine_keep:
		var local := _sp_arm_xz(arm, Vector2(k.x, k.z))
		var near := Vector2(clampf(s * local.x, RIB_IN, RIB_OUT), clampf(local.y, d0, d1))
		if near.distance_to(Vector2(s * local.x, local.y)) < k.y + 0.6:
			return "door or keep clear"
	for poly: PackedVector2Array in spine_polys:
		if not Geometry2D.intersect_polygons(rect, poly).is_empty():
			return "building"
	for line: Array in spine_access:
		for part: PackedVector2Array in Geometry2D.offset_polyline(PackedVector2Array([line[0], line[1]]), 1.5):
			if not Geometry2D.intersect_polygons(rect, part).is_empty():
				return "side access"
	var mid := (rect[0] + rect[2]) * 0.5
	var ax := (rect[1] - rect[0]).normalized()
	var az := (rect[3] - rect[0]).normalized()
	var half := Vector2((RIB_OUT - RIB_IN) * 0.5, (d1 - d0) * 0.5)
	for o: Array in obstacles:
		if o[5] > 16.0 or o[5] + o[7] < 0.2:
			continue
		if _sp_overlap(mid, ax, az, half, o):
			return "existing solid"
	for q: Dictionary in sites:
		var at: Vector3 = q.at
		if at.y > -1.0 and at.y < 4.0 and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), rect):
			return "interaction point"
	return ""

func _sp_overlap(mid: Vector2, ax: Vector2, az: Vector2, half: Vector2, o: Array) -> bool:
	var c: Vector2 = o[0]
	var bx: Vector2 = o[1]
	var bz: Vector2 = o[2]
	var gap := c - mid
	if gap.length() > half.length() + Vector2(o[3], o[4]).length() + 0.4:
		return false
	for axis: Vector2 in [ax, az, bx, bz]:
		var ra := half.x * absf(ax.dot(axis)) + half.y * absf(az.dot(axis))
		var rb: float = o[3] * absf(bx.dot(axis)) + o[4] * absf(bz.dot(axis))
		if absf(gap.dot(axis)) > ra + rb + 0.3:
			return false
	return true

# ---- geometry. Profiles are (u, y): u is metres out from the arm centre line.

func _sp_face(pts: Array, n: Vector3, mat: String, casts: bool, chunk: int) -> void:
	if chunk < 0:
		a_face(pts, n, mat, casts)
		return
	if not sp_fine.has(chunk):
		sp_fine[chunk] = []
	sp_fine[chunk].append([pts, n, mat])

func _sp_outward(face_pts: Array, core: Vector3) -> Vector3:
	var normal: Vector3 = (face_pts[2] - face_pts[0]).cross(face_pts[face_pts.size() - 1] - face_pts[1]).normalized()
	var mid := Vector3.ZERO
	for p: Vector3 in face_pts:
		mid += p
	return -normal if normal.dot(mid / face_pts.size() - core) < 0.0 else normal

func _sp_loft(rings: Array, mat: String, casts: bool, chunk: int) -> void:
	var core := Vector3.ZERO
	var total := 0
	for ring: Array in rings:
		for p: Vector3 in ring:
			core += p
			total += 1
	core /= total
	var n: int = rings[0].size()
	for r in rings.size() - 1:
		for j in n:
			var k := (j + 1) % n
			var quad := [rings[r][j], rings[r][k], rings[r + 1][k], rings[r + 1][j]]
			_sp_face(quad, _sp_outward(quad, core), mat, casts, chunk)
	for cap: Array in [rings[0], rings[rings.size() - 1]]:
		_sp_face(cap, _sp_outward(cap, core), mat, casts, chunk)

## Extrude a profile from d=z0 to z1. chamfer > 0 bevels both end edges.
func _sp_solid(prof: Array, z0: float, z1: float, mat: String, chamfer := 0.0, chunk := -1) -> void:
	if z1 - z0 < 0.1:
		return
	var mid := Vector2.ZERO
	for q: Vector2 in prof:
		mid += q
	mid /= prof.size()
	var full := []
	var small := []
	for q: Vector2 in prof:
		full.append(q)
		small.append(q + (mid - q).limit_length(chamfer))
	var bevel := minf(chamfer, (z1 - z0) * 0.3)
	var stations := [[full, z0], [full, z1]]
	if chamfer > 0.0:
		stations = [[small, z0], [full, z0 + bevel], [full, z1 - bevel], [small, z1]]
	var rings := []
	for st: Array in stations:
		var ring := []
		for q: Vector2 in st[0]:
			ring.append(Vector3(sp_side * q.x, q.y, st[1]))
		rings.append(ring)
	_sp_loft(rings, mat, chunk < 0, chunk)

func _sp_rect(u0: float, u1: float, y0: float, y1: float) -> Array:
	return [Vector2(u0, y0), Vector2(u1, y0), Vector2(u1, y1), Vector2(u0, y1)]

func _sp_chunk(d: float) -> int:
	return int((d - SPINE_D0) / DETAIL_CHUNK)

## Road-facing lit quad at u.
func _sp_glow(u: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var x := sp_side * u
	a_face([Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0)], Vector3(-sp_side, 0.0, 0.0), "t_forge", false)

## Warm slot set into a road-facing wall at u: lit strip, deep lips, dark dividers.
func _sp_slot(u: float, y: float, z0: float, z1: float, h := 0.22) -> void:
	if z1 - z0 < 1.0:
		return
	_sp_glow(u - 0.025, y - h * 0.5, y + h * 0.5, z0, z1)
	var c := _sp_chunk(z0)
	_sp_solid(_sp_rect(u - 0.24, u + 0.05, y + h * 0.5 + 0.02, y + h * 0.5 + 0.2), z0 - 0.15, z1 + 0.15, "t_seam", 0.0, c)
	_sp_solid(_sp_rect(u - 0.18, u + 0.05, y - h * 0.5 - 0.14, y - h * 0.5 - 0.02), z0 - 0.15, z1 + 0.15, "t_lode", 0.0, c)
	var z := z0 + 1.6
	while z < z1 - 0.8:
		_sp_solid(_sp_rect(u - 0.12, u + 0.02, y - h * 0.5, y + h * 0.5), z, z + 0.22, "t_seam", 0.0, c)
		z += 2.6

## Bundle of three channels on a road-facing wall, on stanchions, with a drop to the deck.
func _sp_conduits(u: float, y: float, z0: float, z1: float) -> void:
	if z1 - z0 < 2.5:
		return
	var c := _sp_chunk(z0)
	var mats3 := ["t_mint", "t_vein", "t_lode"]
	for i in 3:
		var py := y + i * 0.34
		var r := 0.11 if i != 1 else 0.14
		_sp_solid(_sp_rect(u - 0.22, u - 0.22 + r * 1.8, py - r, py + r), z0 + i * 0.3, z1 - i * 0.5, mats3[i], 0.0, c)
		_sp_solid(_sp_rect(u - 0.2, u - 0.04, 0.0, py), z1 - i * 0.5 - 0.22, z1 - i * 0.5, mats3[i], 0.0, c)
	var z := z0 + 1.2
	while z < z1 - 1.8:
		_sp_solid(_sp_rect(maxf(RIB_IN, u - 0.3), maxf(RIB_IN, u - 0.3) + 0.14, 0.0, y + 0.95), z, z + 0.16, "t_seam", 0.0, c)
		z += 3.8

## Eight-sided lift shaft with a lit car window and a dark guide slot facing the road.
func _sp_shaft(u: float, z: float, h: float) -> void:
	var rings := []
	for level: Array in [[0.0, 1.15], [1.0, 0.95], [h - 0.7, 0.9], [h, 0.55]]:
		var ring := []
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			ring.append(Vector3(sp_side * (u + cos(a) * level[1]), level[0], z + sin(a) * level[1]))
		rings.append(ring)
	_sp_loft(rings, "t_lode", true, -1)
	var face_u := u - 0.99
	_sp_glow(face_u, h * 0.55, h * 0.55 + 1.1, z - 0.24, z + 0.24)
	for dz: float in [-0.36, 0.3]:
		_sp_solid(_sp_rect(face_u - 0.1, face_u + 0.12, 0.2, h - 0.9), z + dz, z + dz + 0.07, "t_vein", 0.0, _sp_chunk(z))

func _sp_blade(z0: float, z1: float, h: float) -> void:
	_sp_solid([Vector2(8.6, 0), Vector2(12.6, 0), Vector2(11.3, 3.2), Vector2(8.9, 3.2)], z0, z1, "t_clad", 0.55)
	var blade := [Vector2(8.8, 3.2), Vector2(11.7, 3.2), Vector2(10.7, h - 3.4), Vector2(10.0, h), Vector2(8.8, h - 1.9)]
	_sp_solid(blade, z0 + 0.5, z0 + 2.3, "t_clad")
	_sp_solid(blade, z1 - 1.9, z1 - 0.6, "t_lode")
	_sp_solid([Vector2(9.4, 3.2), Vector2(10.5, 3.2), Vector2(10.3, h - 4.6), Vector2(9.4, h - 4.6)], z0 + 2.3, z1 - 1.9, "t_seam")
	_sp_solid([Vector2(8.9, h - 4.6), Vector2(10.9, h - 4.6), Vector2(10.4, h - 3.3), Vector2(9.3, h - 3.3)], z0 + 1.7, z1 - 1.3, "t_vein", 0.6)
	# ledges break up the back of the web, seen from the outer deck
	for f: float in [0.3, 0.68]:
		var y := 3.2 + (h - 7.8) * f
		_sp_solid([Vector2(10.3, y), Vector2(10.85, y + 0.1), Vector2(10.6, y + 0.55), Vector2(10.3, y + 0.55)], z0 + 2.3, z1 - 1.9, "t_lode")
	for j in 3:
		_sp_slot(9.4, 4.7 + j * 2.2, z0 + 2.7 + j * 0.3, z1 - 2.3 - (2 - j) * 0.5)
	_sp_conduits(8.9, 1.2, z0 + 0.8, z1 - 0.8)

func _sp_shelves(z0: float, z1: float, h: float) -> void:
	_sp_solid([Vector2(8.8, 0), Vector2(12.3, 0), Vector2(11.8, 4.2), Vector2(8.8, 4.2)], z0, z1 - 2.4, "t_clad", 0.45)
	_sp_solid([Vector2(9.4, 4.2), Vector2(11.6, 4.2), Vector2(11.2, 6.6), Vector2(9.4, 6.6)], z0 + 1.2, z1 - 2.8, "t_seam")
	_sp_solid([Vector2(8.6, 6.6), Vector2(11.1, 6.6), Vector2(10.4, 7.7), Vector2(9.1, 7.7)], z0 + 0.5, z0 + (z1 - z0) * 0.62, "t_lode", 0.8)
	_sp_shaft(10.7, z1 - 1.25, h + 1.6)
	_sp_slot(9.4, 5.3, z0 + 1.8, z1 - 3.4, 0.34)
	_sp_slot(8.8, 1.1, z0 + 1.0, z0 + (z1 - z0) * 0.45, 0.16)
	_sp_conduits(8.8, 2.4, z0 + 0.5, z1 - 2.8)

func _sp_split(z0: float, z1: float, h: float) -> void:
	var span := z1 - z0
	var a := z0 + span * 0.34
	var b := z1 - span * 0.27
	_sp_solid([Vector2(8.8, 0), Vector2(12.6, 0), Vector2(11.1, 3.0), Vector2(10.4, h), Vector2(8.8, h - 2.2)], z0, a, "t_clad", 0.4)
	var low := h * 0.62
	_sp_solid([Vector2(8.8, 0), Vector2(12.1, 0), Vector2(11.0, 2.4), Vector2(10.5, low), Vector2(8.8, low - 1.1)], b, z1, "t_lode", 0.4)
	_sp_solid([Vector2(9.2, 0), Vector2(11.5, 0), Vector2(11.0, 2.2), Vector2(9.2, 2.2)], a, b, "t_seam")
	_sp_solid(_sp_rect(10.3, 10.9, 2.2, 7.4), a, b, "t_vein")
	_sp_solid([Vector2(8.8, 7.4), Vector2(11.1, 7.4), Vector2(10.7, 8.5), Vector2(9.2, 8.5)], a - 0.5, b + 0.5, "t_lode", 0.4)
	# deep vertical lights at the back of the split
	var z := a + 0.6
	while z < b - 0.5:
		_sp_glow(10.27, 2.9, 6.6, z, z + 0.24)
		_sp_solid(_sp_rect(9.9, 10.32, 2.2, 7.4), z + 0.6, z + 0.86, "t_seam", 0.0, _sp_chunk(z0))
		z += 2.1
	_sp_slot(8.8, 5.0, z0 + 0.6, a - 0.6, 0.18)
	_sp_conduits(9.2, 0.8, a, b)

func _sp_gallery(z0: float, z1: float, _h: float) -> void:
	_sp_solid([Vector2(8.8, 0), Vector2(12.5, 0), Vector2(11.7, 3.0), Vector2(10.3, 5.6), Vector2(8.8, 4.5)], z0, z1, "t_clad", 0.7)
	var span := z1 - z0
	for f in [0.14, 0.47, 0.84]:
		var z: float = z0 + span * f
		_sp_solid([Vector2(8.55, 0), Vector2(9.0, 0), Vector2(10.0, 6.4), Vector2(8.55, 5.0)], z, z + 0.45, "t_vein")
	_sp_slot(8.8, 2.3, z0 + span * 0.2, z0 + span * 0.45, 0.3)
	_sp_slot(8.8, 3.3, z0 + span * 0.53, z0 + span * 0.82, 0.3)
	_sp_conduits(8.8, 0.7, z0 + 0.9, z1 - 0.9)
	var c := _sp_chunk(z0)
	for i in 3:
		var u := 9.7 + i * 0.42
		var y := 5.2 + i * 0.12
		_sp_solid(_sp_rect(u, u + 0.24, y, y + 0.26), z0 + 0.8 + i * 0.4, z1 - 1.0 - i * 0.3, ["t_mint", "t_lode", "t_vein"][i], 0.0, c)

## Column and bearing block that carry one end of an overhead truss.
func _sp_bearing(zc: float) -> void:
	_sp_solid([Vector2(9.0, 0), Vector2(10.7, 0), Vector2(10.0, 13.6), Vector2(9.0, 13.6)], zc - 1.0, zc + 1.0, "t_seam")
	_sp_solid([Vector2(8.5, 13.6), Vector2(10.2, 13.6), Vector2(10.5, 16.8), Vector2(8.5, 16.8)], zc - 1.3, zc + 1.3, "t_lode", 0.3)

func _sp_bar(a: Vector2, b: Vector2, z0: float, z1: float, t: float, mat: String) -> void:
	# Straight member in the cross-section plane, from a to b (x, y).
	var n := (b - a).orthogonal().normalized() * t * 0.5
	var rings := []
	for z: float in [z0, z1]:
		rings.append([Vector3(a.x + n.x, a.y + n.y, z), Vector3(b.x + n.x, b.y + n.y, z), Vector3(b.x - n.x, b.y - n.y, z), Vector3(a.x - n.x, a.y - n.y, z)])
	_sp_loft(rings, mat, true, -1)

func _sp_truss(zc: float, bridge: bool) -> void:
	var reach := RIB_IN + 0.2
	var bottom := DUCT_Y - DUCT_THICK * 0.5
	for dz: float in [-0.75, 0.75]:
		_sp_bar(Vector2(-reach, bottom + 0.2), Vector2(reach, bottom + 0.2), zc + dz - 0.2, zc + dz + 0.2, 0.4, "t_clad")
		_sp_bar(Vector2(-reach, 16.2), Vector2(reach, 16.2), zc + dz - 0.18, zc + dz + 0.18, 0.34, "t_lode")
		for j in 6:
			var x0 := -reach + j * reach / 3.0
			var x1 := x0 + reach / 3.0
			var up := j % 2 == 0
			_sp_bar(Vector2(x0, bottom + 0.35 if up else 16.1), Vector2(x1, 16.1 if up else bottom + 0.35), zc + dz - 0.1, zc + dz + 0.1, 0.22, "t_vein")
	_sp_bar(Vector2(-reach, 15.0), Vector2(reach, 15.0), zc - 0.2, zc + 0.2, 0.3, "t_mint")
	if bridge:
		_sp_bar(Vector2(-reach, 16.55), Vector2(reach, 16.55), zc - 1.3, zc + 1.3, 0.36, "t_seam")
		for dz: float in [-1.31, 1.31]:
			a_face([Vector3(-reach, 16.48, zc + dz), Vector3(reach, 16.48, zc + dz), Vector3(reach, 16.62, zc + dz), Vector3(-reach, 16.62, zc + dz)], Z * signf(dz), "t_forge", false)

func _sp_emit_fine() -> void:
	for chunk in sp_fine:
		var first := stage.get_child_count()
		for f: Array in sp_fine[chunk]:
			a_face(f[0], f[1], f[2], false)
		a_flush()
		for i in range(first, stage.get_child_count()):
			var v := stage.get_child(i) as GeometryInstance3D
			v.name = "fine%d_%s" % [chunk, v.name]
			v.visibility_range_end = DETAIL_RANGE
			v.visibility_range_end_margin = 8.0
	sp_fine.clear()

## Open spans of one arm that also pass the doorway, building and solid checks.
func _sp_plan(arm: int) -> Array:
	var pieces := []
	var d := SPINE_D0 + arm * 0.7
	var bay := 0
	while d + BAY_MIN <= SPINE_D1:
		var d1 := minf(d + BAY_LEN[(bay + arm) % BAY_LEN.size()], SPINE_D1)
		for s: float in [-1.0, 1.0]:
			var spans := spine_open_spans(arm, s, d, d1)
			if spans.is_empty():
				spine_skips["lot, transporter or west gap"] = spine_skips.get("lot, transporter or west gap", 0) + 1
			for span: Vector2 in spans:
				var why := spine_bay_block(arm, s, span.x, span.y)
				if why == "":
					pieces.append({"s": s, "d0": span.x, "d1": span.y, "bay": bay})
				else:
					spine_skips[why] = spine_skips.get(why, 0) + 1
		d = d1 + BAY_GAP[(bay + arm) % BAY_GAP.size()]
		bay += 1
	return pieces

## A few truss positions where both flanks have something to stand on.
func _sp_crossings(arm: int, pieces: Array) -> Array:
	var chosen := []
	var windows := [Vector2(SPINE_D0, NO_DUCT.x), Vector2(NO_DUCT.y, SPINE_D1)]
	if arm == 4:
		windows[1].x = WEST_GAP.y    # nothing overhead on the hangar approach
	for window: Vector2 in windows:
		var count := 0
		var zc := window.x + 1.5
		while zc < window.y - 1.5 and count < CROSS_PER_SIDE:
			var held := {}
			for p: Dictionary in pieces:
				if p.d0 <= zc - 1.35 and p.d1 >= zc + 1.35:
					held[p.s] = true
			if held.size() == 2:
				chosen.append(zc)
				count += 1
				zc += CROSS_APART
			else:
				zc += 1.0
	return chosen

func build_spines() -> void:
	load_spine_keep()
	spine_log = []
	spine_skips = {}
	if not mats.has("t_clad"):
		t_materials()
	a_flush()
	for arm in 6:
		if SKIP_ARMS.has(arm):
			continue
		start("Service ribs arm " + str(arm), O, sector_angle(arm))
		sp_fine.clear()
		var pieces := _sp_plan(arm)
		var crossings := _sp_crossings(arm, pieces)
		for p: Dictionary in pieces:
			var s: float = p.s
			var d0: float = p.d0
			var d1: float = p.d1
			var bay: int = p.bay
			sp_side = s
			var kind: int = BAY_KIND[(bay + arm + (0 if s < 0.0 else 3)) % BAY_KIND.size()]
			var h: float = [16.0, 9.6, 15.0, 6.4][kind] + [0.0, 1.3, -0.9, 0.6, -0.4][(bay * 3 + arm + int(s > 0.0)) % 5]
			match kind:
				0: _sp_blade(d0, d1, h)
				1: _sp_shelves(d0, d1, h)
				2: _sp_split(d0, d1, h)
				3: _sp_gallery(d0, d1, h)
			var top: float = [h, maxf(h + 1.6, 7.7), maxf(h, 8.5), 6.4][kind]
			for zc: float in crossings:
				if d0 <= zc - 1.35 and d1 >= zc + 1.35:
					_sp_bearing(zc)
					top = maxf(top, 16.8)
			barrier(Vector3(s * (RIB_IN + RIB_OUT) * 0.5, 0.0, (d0 + d1) * 0.5), RIB_OUT - RIB_IN, d1 - d0, 0.0, false, top)
			spine_log.append({"arm": arm, "x": s * RIB_X, "ymin": 0.0, "ymax": top, "z": (d0 + d1) * 0.5, "z0": d0, "z1": d1, "side": s, "variant": kind, "kind": "rib"})
		for i in crossings.size():
			var zc: float = crossings[i]
			var bridge := i % 3 == 1
			_sp_truss(zc, bridge)
			spine_log.append({"arm": arm, "x": 0.0, "ymin": DUCT_Y - DUCT_THICK * 0.5, "ymax": 16.8 if bridge else 16.4, "z": zc, "z0": zc - 1.35, "z1": zc + 1.35, "kind": "duct", "bridge": bridge})
		a_flush()
		_sp_emit_fine()

func spine_report() -> Dictionary:
	var min_flight_x: float = INF
	var min_duct_y: float = INF
	var ribs := 0
	var ducts := 0
	for r in spine_log:
		if r.kind == "rib":
			ribs += 1
			if r.ymin < 10.0:
				min_flight_x = min(min_flight_x, abs(r.x))
		else:
			ducts += 1
			min_duct_y = min(min_duct_y, r.ymin)
	return {"ribs": ribs, "ducts": ducts, "min_abs_x_below_10m": min_flight_x, "min_duct_bottom_y": min_duct_y}
