extends RefCounted
## Browser play only: stop drawing small pieces once they are too far away to see well.
## Preserve authored ranges and use a camera layer for the underside of the hub.
const BIG=30. # projected face size above which details remain visible
const REACH=10. # metres of draw distance per metre of piece size
const NEAREST=20.

# A long thin highlight occupies much less screen space than a wall with
# the same length. Use the two largest local extents, independent of yaw.
static func face_size(b:Basis,sz:Vector3)->float:
	var x=b.x.length()*sz.x
	var y=b.y.length()*sz.y
	var z=b.z.length()*sz.z
	# Tall frames carry shorter crosspieces and fixtures. Keep their vertical
	# reach even when the projected face area of a narrow column is small.
	var height=absf(b.x.y)*sz.x+absf(b.y.y)*sz.y+absf(b.z.y)*sz.z
	return maxf(height,sqrt(maxf(x*y,maxf(y*z,x*z))))

static func piece_size(node:GeometryInstance3D)->float:
	if node is MultiMeshInstance3D:
		var mm:MultiMesh=node.multimesh
		if mm==null or mm.mesh==null:return INF
		var sz=mm.mesh.get_aabb().size
		var best=0.
		for i in mm.instance_count:
			best=maxf(best,face_size(node.global_transform.basis*mm.get_instance_transform(i).basis,sz))
			if best>=BIG:break
		return best
	return face_size(node.global_transform.basis,node.get_aabb().size)

static func glows(node:GeometryInstance3D)->bool:
	var m=node.material_override
	return m is StandardMaterial3D and m.emission_enabled

# From the open well, the navigation floor is an opaque slab. Its inner
# rectangle is convex. Project each fixed mesh's whole box from the highest
# eye in the camera volume. Lower eyes only pull those rays inward.
static func behind_slab(box:AABB,height:float)->bool:
	var t=height/(height-box.end.y)
	var left=lerpf(-4.5,box.position.x,t)
	var right=lerpf(4.5,box.end.x,t)
	var front=lerpf(2.,box.position.z,t)
	var back=lerpf(11.6,box.end.z,t)
	if front< -1.7 or back>32.8 or left< -18.8 or right>18.8:return false
	var side=maxf(-left,right)
	return side<minf(18.8-maxf(.0,.81-front)*1.4,18.8-maxf(0.,back-28.9)*2.3)

static func apply(root:Node)->int:
	var changed=0
	var fixed={}
	for stage in root.assemblies:fixed[stage]=true
	var todo=[root]
	while todo:
		var node=todo.pop_back()
		todo.append_array(node.get_children())
		if node is OmniLight3D and node.distance_fade_enabled:
			node.distance_fade_begin=minf(node.distance_fade_begin,maxf(12.,node.omni_range*2.))
			node.distance_fade_length=8.
		if not (node is MultiMeshInstance3D or node is MeshInstance3D):continue
		var name=String(node.get_parent().name)
		var world:AABB=node.global_transform*node.get_aabb()
		# The solid central deck blocks the view of the underside while on foot.
		# Keep straddling batches and all movable parts on their original layer.
		var centre=world.get_center().abs()
		var inside_hub=centre.x<65. and centre.z<65. and world.size.length()<125.
		if node.layers==1 and world.end.y<-.18 and node.get_parent().get_parent()==root and (world.end.y<root.SEA or inside_hub):
			if not ("shaft" in name.to_lower() or "lift" in name.to_lower() or "car" in name.to_lower()):
				node.layers=1<<15
		if node.layers==1 and world.end.y<root.A_ROOT.y-1.1 and node.get_parent().get_parent()==root and fixed.has(node.get_parent()):
			var tag=name.to_lower()
			if not ("shaft" in tag or "lift" in tag or "car" in tag or "door" in tag or "boat" in tag):
				var box=world
				box.position-=root.A_ROOT
				if behind_slab(box,34.):node.layers=1<<11
				elif behind_slab(box,24.):node.layers=1<<12
		if node.visibility_range_end>0.:continue
		var size=piece_size(node)
		if size<=0. or size>=BIG:continue
		var spread=world.size.length()*.5
		var reach=maxf(NEAREST,size*REACH)*(2. if glows(node) else 1.)
		if name=="Control room" and glows(node):reach=maxf(reach,58.)
		if name in ["Transporter","Utilities","Expedition quarters","Power core","Control room","Infirmary","Builder archives"]:
			if String(node.name).begins_with("s4_ti_") or String(node.name).begins_with("s4_pewter_") or String(node.name).begins_with("atrium_pier_"):reach=maxf(reach,78.)
		# Avoid dropping structural lighting, glass, hulls, or tower silhouettes.
		if " — " in name and ("steel" in String(node.name) or "pewter" in String(node.name) or "honey" in String(node.name)):
			# Keep the lamp shades and supporting posts in the same gallery
			# assembly. Existing stage culling controls the full connector.
			continue
		if name.begins_with("Blocks ") or name.begins_with("Pier ") or name.begins_with("Hull ") or "glass" in String(node.name):
			continue
		node.visibility_range_end=reach+spread
		changed+=1
	return changed
