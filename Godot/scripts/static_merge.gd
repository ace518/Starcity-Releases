extends RefCounted
## Folds the many tiny instanced batches of one assembly into one mesh per material and shadow
## setting. Same triangles, same places, same materials; only the number of draw calls changes.
## Call from kit.flush(), before it turns the remaining batches into nodes.
const MAX_TRIS=1500 # larger batches stay instanced: merging them would cost memory for little gain
static var units={} # unit mesh -> [vertices, normals, indices]

static func unit_arrays(mesh:Mesh)->Array:
	if not units.has(mesh):
		var a=mesh.surface_get_arrays(0)
		var indices=a[Mesh.ARRAY_INDEX]
		if indices==null or indices.is_empty():indices=PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
		units[mesh]=[a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_NORMAL],indices]
	return units[mesh]

static func mergeable(material:Material)->bool:
	if material is StandardMaterial3D:return material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_texture==null and not material.normal_enabled
	return material is ShaderMaterial and material.shader.resource_path=="res://shaders/surface.gdshader"

static func run(kit):
	# pier_spines gives draw ranges to individual batches after flushing, so it is left alone.
	if kit.batches.size()<2 or kit.stage==null or str(kit.stage.name).begins_with("Service ribs"):return
	var buckets={}
	for k in kit.batches:
		var mesh_key:String=k.get_slice(":",0)
		var mat_key:String=k.get_slice(":",1)
		var shadow:String=k.get_slice(":",2)
		# 2 and 4 carry draw ranges. j_ meshes are swapped for simpler ones by the flight bay.
		var finish=kit.web_finish.get(mat_key)
		if shadow!="0" and shadow!="1" and (finish==null or shadow not in ["2","4"]):continue
		if (mesh_key.begins_with("j_") and (finish==null or mesh_key.begins_with("j_set_"))) or not mergeable(kit.mats[mat_key]):continue
		var mesh:Mesh=kit.meshes[mesh_key]
		if mesh.get_surface_count()!=1:continue
		var tris=unit_arrays(mesh)[2].size()/3*kit.batches[k].size()
		if tris>(4400 if finish!=null else MAX_TRIS):continue
		if finish!=null:mat_key=finish[0]
		var bucket=mat_key+":"+shadow
		if not buckets.has(bucket):buckets[bucket]=[]
		buckets[bucket].append(k)
	for bucket in buckets:
		var keys:Array=buckets[bucket]
		if keys.size()<2:continue
		var mat_key:String=bucket.get_slice(":",0)
		var coords=PackedVector2Array()
		var stacked=mat_key.begins_with("web_stack_")
		var vertices=PackedVector3Array()
		var normals=PackedVector3Array()
		var indices=PackedInt32Array()
		var pieces=0
		for k in keys:
			var unit=unit_arrays(kit.meshes[k.get_slice(":",0)])
			var rows:Array=kit.batches[k]
			# Match what is drawn today: instanced rows use the instance basis for normals and
			# winding as it is; a lone MeshInstance3D is corrected for scale and mirroring.
			var lone=rows.size()==1
			if stacked:
				var block=PackedVector2Array()
				block.resize(unit[0].size()*rows.size())
				block.fill(Vector2(kit.web_finish[k.get_slice(":",1)][1],0.))
				coords.append_array(block)
			for t:Transform3D in rows:
				var first=vertices.size()
				vertices.append_array(t*unit[0])
				var basis=t.basis.inverse().transposed() if lone else t.basis
				# Stored normals keep direction only, so their length does not matter.
				normals.append_array(Transform3D(basis,Vector3.ZERO)*unit[1])
				var source:PackedInt32Array=unit[2]
				var flip=lone and t.basis.determinant()<0.
				var at=indices.size()
				indices.resize(at+source.size())
				for i in range(0,source.size(),3):
					indices[at+i]=first+source[i]
					indices[at+i+1]=first+source[i+2 if flip else i+1]
					indices[at+i+2]=first+source[i+1 if flip else i+2]
			pieces+=rows.size()
			kit.batches.erase(k)
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		if stacked:arrays[Mesh.ARRAY_TEX_UV]=coords
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_INDEX]=indices
		var combined=ArrayMesh.new()
		combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var node=MeshInstance3D.new()
		node.mesh=combined
		node.set_meta("detail_parts",pieces)
		node.material_override=kit.mats[mat_key]
		node.name=mat_key+"_merged_"+str(kit.item_count)
		if bucket.ends_with(":0"):node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if bucket.ends_with(":4") or bucket.ends_with(":2"):
			var large=bucket.ends_with(":4")
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end=76. if large else 37.
			node.visibility_range_end_margin=6. if large else 5.
		kit.item_count+=pieces
		kit.stage.add_child(node)
