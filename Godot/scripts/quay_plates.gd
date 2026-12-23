extends "res://scripts/pier_edges.gd"
## Stationary deck panels, laid out and checked by tools/bake_quays.gd.
func build_quay_plates():
	var decks=load("res://assets/quays.res").get_meta("decks")
	for pier in decks.size():
		start("Quay plates "+PIER_NAMES[pier])
		for mat in decks[pier]:
			var panel=unique(quay_on_deck(decks[pier][mat]),O,mats[mat],0.,false)
			panel.name="quay_"+mat

var quay_cut_triangles=0
## The panels were baked for the old outline: drop any triangle that is no longer on the deck.
func quay_on_deck(mesh:Mesh)->ArrayMesh:
	var out=ArrayMesh.new()
	for surface_id in mesh.get_surface_count():
		var arrays=mesh.surface_get_arrays(surface_id)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var index=arrays[Mesh.ARRAY_INDEX]
		if index==null or index.is_empty():index=PackedInt32Array(range(v.size()))
		var keep=PackedInt32Array()
		for i in range(0,index.size(),3):
			var a=v[index[i]]
			var b=v[index[i+1]]
			var c=v[index[i+2]]
			if inside_deck(xx(a)) and inside_deck(xx(b)) and inside_deck(xx(c)) and inside_deck(xx((a+b+c)/3.)):
				keep.append(index[i]);keep.append(index[i+1]);keep.append(index[i+2])
			else:quay_cut_triangles+=1
		if keep.is_empty():continue
		arrays[Mesh.ARRAY_INDEX]=keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out
