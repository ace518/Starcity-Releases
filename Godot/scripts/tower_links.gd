extends "res://scripts/interlock.gd"
## Shoulder armour joining neighbouring tower shafts outside radius 80 m.
## Call build_tower_links() once, after build_skyline_blocks() and build_spines().
## Visual only: no barriers, sites or routes; nothing is drawn below TL_FLOOR.
const TL_FLOOR := 5.2        # lobby roof; corner struts start here, plates start at 7 m
const TL_MIN_R := 80.0
const TL_STREET := 11.0      # clear half-width along each pier centre line (ribs reach 10.7)
const TL_REACH := 30.0       # longest gap bridged, beyond the two footprint radii
const TL_OVER_UNDER := 16.4  # underside of the overhead crossing
const TL_WALKED := ["shell_037>shell_038"]

var tl_log: Array = []       # one row per plate: poly, low, high, kind, a, b
var tl_links: Array = []
var tl_data: Dictionary = {}

func build_tower_links() -> void:
	tl_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/massing.json"))
	bk_library()
	cut_prepare()
	cutting=true
	tl_log.clear()
	tl_links = tl_plan()
	for sector in 6:
		start("Shoulder group " + str(sector))
		var done := {}
		for link in tl_links:
			if link.group != sector:
				continue
			tl_bridge(link)
			for b in [link.a, link.b]:
				if not done.has(b.id):
					done[b.id] = true
					tl_collar(b, tl_collar_top(b))
		a_flush()
	cutting=false
	tl_log.clear()
	tl_links.clear()
	tl_data={}

func tl_anchor(b: Dictionary) -> Vector2:
	var p := Vector2(b.x, b.z)
	if b.style == "twin":  # the footprint centre of a twin is open; use the tall column
		var dir := 1.0 if int(b.s * 100.0) % 2 == 0 else -1.0
		p += Vector2(cos(b.a), -sin(b.a)) * (-dir * b.w * 0.22)
	return p

func tl_collar_top(b: Dictionary) -> float:
	return clampf(b.h * 0.3, 8.6, 9.4 + float(int(b.s * 997.0) % 4) * 0.7)

func tl_collar_poly(b: Dictionary) -> PackedVector2Array:
	var c := Vector2(b.x, b.z)
	var out := PackedVector2Array()
	for i in 4:
		var p := Vector2(b.footprint[i][0], b.footprint[i][1])
		var prev := Vector2(b.footprint[(i + 3) % 4][0], b.footprint[(i + 3) % 4][1])
		var next := Vector2(b.footprint[(i + 1) % 4][0], b.footprint[(i + 1) % 4][1])
		out.append(c + (p.lerp(prev, 0.18) - c) * 1.07)
		out.append(c + (p.lerp(next, 0.18) - c) * 1.07)
	return out

## Faceted deck between two points: unequal shoulders and one angled prow.
func tl_deck(p: Vector2, q: Vector2, h0: float, h1: float, prow: float) -> PackedVector2Array:
	var n := (q - p).normalized().orthogonal()
	var hm := (h0 + h1) * 0.5
	return PackedVector2Array([
		p + n * h0, p.lerp(q, 0.32) + n * hm * 0.78, p.lerp(q, 0.68) + n * hm * 0.78, q + n * h1,
		q - n * h1, p.lerp(q, 0.6) - n * hm * (1.0 + prow), p.lerp(q, 0.4) - n * hm * 0.8, p - n * h0])

func tl_clear(poly: PackedVector2Array, low: float, overhead := false) -> bool:
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var steps := maxi(1, ceili(a.distance_to(b) / 2.0))
		for k in steps:
			var v := a.lerp(b, float(k) / steps)
			var r := v.length()
			if r < TL_MIN_R:
				return false
			if overhead:
				if r < 190.0 or r > 410.0:
					return false
				continue
			for j in 6:
				var u := Vector2(sin(sector_angle(j)), cos(sector_angle(j)))
				if v.dot(u) > 0.0 and absf(v.cross(u)) < TL_STREET:
					return false
	for room in tl_data.rooms:
		if low > room.h + 1.0:
			continue
		var c := Vector2(room.x, room.z)
		var ux: Vector2 = Vector2(cos(room.a), -sin(room.a)) * (room.w * 0.5 + 1.0)
		var uz: Vector2 = Vector2(sin(room.a), cos(room.a)) * (room.d * 0.5 + 1.0)
		var rect := PackedVector2Array([c - ux - uz, c + ux - uz, c + ux + uz, c - ux + uz])
		if not Geometry2D.intersect_polygons(poly, rect).is_empty():
			return false
	return true

func tl_link(a: Dictionary, b: Dictionary, overhead: bool) -> Dictionary:
	var p := tl_anchor(a)
	var q := tl_anchor(b)
	var low_h := minf(a.h, b.h)
	var key := int(a.s * 997.0) + int(b.s * 991.0)
	var top: float = [9.6, 12.4, 15.6, 19.5, 24.0][key % 5]
	top = minf(top, maxf(9.0, low_h * 0.42))
	if overhead:
		top = TL_OVER_UNDER + 2.0
		if low_h < 32.0:
			return {}
	var h0: float = clampf(minf(a.w, a.d) * (0.27 + 0.035 * (key % 4)), 3.0, 8.5)
	var h1: float = clampf(minf(b.w, b.d) * (0.27 + 0.035 * (key % 3)), 3.0, 8.5)
	var poly := tl_deck(p, q, h0, h1, 0.18 + 0.1 * (key % 4))
	if not tl_clear(poly, TL_OVER_UNDER if overhead else 7.0, overhead):
		return {}
	var mid := (p + q) * 0.5
	var sector := int(fposmod(atan2(mid.x, mid.y), TAU) / (PI / 3.0)) % 6
	return {"a": a, "b": b, "p": p, "q": q, "h0": h0, "h1": h1, "top": top, "poly": poly,
		"key": key, "group": sector, "over": overhead}

func tl_find(parent: Dictionary, k: String) -> String:
	while parent[k] != k:
		parent[k] = parent[parent[k]]
		k = parent[k]
	return k

## Shortest-first spanning forest, then one overhead crossing per pier street.
func tl_plan() -> Array:
	var list: Array = []
	for b in tl_data.buildings:
		if Vector2(b.x, b.z).length() > TL_MIN_R and b.h >= 16.0:
			list.append(b)
	var cand: Array = []
	var parent := {}
	for i in list.size():
		var a: Dictionary = list[i]
		parent[a.id] = a.id
		for j in range(i + 1, list.size()):
			var b: Dictionary = list[j]
			var d := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
			if d < (Vector2(a.w, a.d).length() + Vector2(b.w, b.d).length()) * 0.3 + TL_REACH:
				cand.append([d, i, j])
	cand.sort_custom(func(x, y): return x[0] < y[0])
	var links: Array = []
	for c in cand:
		var a: Dictionary = list[c[1]]
		var b: Dictionary = list[c[2]]
		if tl_find(parent, a.id) == tl_find(parent, b.id):
			continue
		var link := tl_link(a, b, false)
		if link.is_empty():
			continue
		parent[tl_find(parent, a.id)] = tl_find(parent, b.id)
		links.append(link)
	for j in 6:
		var u := Vector2(sin(sector_angle(j)), cos(sector_angle(j)))
		var best := {}
		var best_d := 120.0
		for a in list:
			var pa := tl_anchor(a)
			if pa.dot(u) < 0.0 or pa.cross(u) <= 0.0 or pa.cross(u) > 70.0:
				continue
			for b in list:
				var pb := tl_anchor(b)
				if pb.dot(u) < 0.0 or pb.cross(u) >= 0.0 or pa.distance_to(pb) >= best_d:
					continue
				var link := tl_link(a, b, true)
				if not link.is_empty():
					best = link
					best_d = pa.distance_to(pb)
		# Leave the west axis open. This decorative link hides the spire.
		if not best.is_empty() and best.a.id in ["shell_207", "shell_215"] and best.b.id in ["shell_207", "shell_215"]:
			print("S12 west causeway sightline clear")
			continue
		if not best.is_empty():
			links.append(best)
	return links

func tl_note(poly: PackedVector2Array, high: float, low: float, mat: String, kind: String, a: String, b: String) -> void:
	a_plate(poly, high, low, mat)
	tl_log.append({"poly": poly, "low": low, "high": high, "kind": kind, "a": a, "b": b})

## Vertical panel on the outer face of the edge a-b.
func tl_panel(a: Vector2, b: Vector2, out: Vector2, y0: float, y1: float, mat: String, proud: float) -> void:
	var o := out * proud
	a_face([a_flat(a + o, y1), a_flat(b + o, y1), a_flat(b + o, y0), a_flat(a + o, y0)],
		Vector3(out.x, 0.0, out.y), mat, false)

## Dark inset glazing with warm slots along one edge.
func tl_glass(a: Vector2, b: Vector2, inside: Vector2, y0: float, y1: float, slots: int) -> void:
	var out := (b - a).normalized().orthogonal()
	if out.dot((a + b) * 0.5 - inside) < 0.0:
		out = -out
	tl_panel(a.lerp(b, 0.08), a.lerp(b, 0.92), out, y0, y1, "bk_dark", 0.05)
	for i in slots:
		var t := 0.14 + 0.72 * (i + 0.5) / slots
		var half := 0.32 / maxf(1.0, a.distance_to(b))
		tl_panel(a.lerp(b, t - half), a.lerp(b, t + half), out, y0 + 0.12, y1 - 0.12, "t_forge", 0.09)

func tl_bridge(link: Dictionary) -> void:
	var p: Vector2 = link.p
	var q: Vector2 = link.q
	var top: float = link.top
	var poly: PackedVector2Array = link.poly
	var ida: String = link.a.id
	var idb: String = link.b.id
	var length := p.distance_to(q)
	var u := (q - p) / length
	var n := u.orthogonal()
	var h0: float = link.h0
	var h1: float = link.h1
	var hm := (h0 + h1) * 0.5
	var kind := "overhead" if link.over else "deck"
	# thick overhanging deck, recessed keel below (the undercut)
	tl_note(poly, top, top - 1.15, "t_clad" if link.key % 3 != 0 else "t_seam", kind, ida, idb)
	tl_note(tl_deck(p, q, h0 * 0.55, h1 * 0.55, 0.0), top - 1.15, top - 2.0, "t_vein", kind, ida, idb)
	# stepped armour leaves an open service channel; wide ones get two rails
	# A walked link (walkway.gd) keeps a flat top: no raised strips or ribs.
	var walked := ida + ">" + idb in TL_WALKED
	for s in ([] if walked else [-1.0, 1.0]):
		var strip := PackedVector2Array([
			p + n * s * h0 * 0.8, p.lerp(q, 0.3) + n * s * hm * 0.62, q + n * s * h1 * 0.8,
			q + n * s * h1 * 0.3, p + n * s * h0 * 0.3])
		tl_note(strip, top + (0.75 if s > 0.0 else 0.45), top, "t_seam" if link.key % 3 != 0 else "t_clad", kind, ida, idb)
	var ribs := clampi(int(length / 9.0), 1, 4)
	for i in (0 if walked else ribs):
		var t := (i + 1.0) / (ribs + 1.0)
		var c := p.lerp(q, t)
		var w := lerpf(h0, h1, t) * 0.36
		a_face([a_flat(c - n * w - u * 0.28, top + 0.22), a_flat(c + n * w - u * 0.28, top + 0.22),
			a_flat(c + n * w + u * 0.28, top + 0.22), a_flat(c - n * w + u * 0.28, top + 0.22)], Vector3.UP, "t_lode", false)
		tl_panel(c - n * w - u * 0.28, c + n * w - u * 0.28, -u, top, top + 0.22, "t_lode", 0.0)
	var slots := clampi(int(length / 6.0), 2, 6)
	var mid := (p + q) * 0.5
	for e in [[0, 1], [1, 2], [2, 3]]:
		tl_glass(poly[e[0]], poly[e[1]], mid, top - 0.85, top - 0.3, maxi(1, slots / 3))
	for e in [[4, 5], [5, 6], [6, 7]]:
		tl_glass(poly[e[0]], poly[e[1]], mid, top - 0.85, top - 0.3, maxi(1, slots / 3))

func tl_collar(b: Dictionary, top: float) -> void:
	var poly := tl_collar_poly(b)
	if not tl_clear(poly, top - 1.5):
		return
	tl_note(poly, top, top - 1.5, "t_clad" if int(b.s * 100.0) % 3 != 0 else "t_seam", "collar", b.id, "")
	var c := Vector2(b.x, b.z)
	for i in [1, 3, 5, 7]:  # long faces
		tl_glass(poly[i], poly[(i + 1) % 8], c, top - 1.1, top - 0.45, 2)
	for i in [0, 2, 4, 6]:  # corner struts off the lobby roof carry the overhang
		var mid := poly[i].lerp(poly[(i + 1) % 8], 0.5)
		var foot := c.lerp(mid, 0.82)
		var head := c.lerp(mid, 0.96)
		var side := (mid - c).normalized().orthogonal() * 0.45
		a_face([a_flat(foot - side, TL_FLOOR), a_flat(foot + side, TL_FLOOR), a_flat(head + side, top - 1.5), a_flat(head - side, top - 1.5)],
			Vector3((mid - c).x, -0.3, (mid - c).y).normalized(), "t_vein", false)
