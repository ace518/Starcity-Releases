extends "res://scripts/pier_spines.gd"
## Carve the hollow storeys out of the shoulder armour at build time.
## This keeps the actual connection on the outside, including at a chamfer,
## without drawing a slab across a lift or a middle floor.
const CUT_STEP=42.
var cut_cells={}
var cutting=false
var cut_hits=0

func cut_prepare():
	cut_cells.clear()
	for e in shell_entries.values():
		var frame=rot(e.yaw)
		var half:Vector2=e.half*BK_SPAN-Vector2.ONE*.049
		var radius=half.length()
		var high=BK_LOBBY+e.count*BK_PITCH
		var planes=[Plane(Y,high),Plane(-Y,-BK_LOBBY+.01)]
		for sx in [-1.,1.]:
			var nx=frame.x*sx
			var nz=frame.z*sx
			planes.append(Plane(nx,e.at.dot(nx)+half.x))
			planes.append(Plane(nz,e.at.dot(nz)+half.y))
			for sz in [-1.,1.]:
				var corner=frame.x*sx/half.x+frame.z*sz/half.y
				var val=corner.length()
				corner/=val
				planes.append(Plane(corner,e.at.dot(corner)+(2.-2.*BK_CHAMFER)/val))
		var ext=Vector3(radius,high*.5,radius)
		var bb=AABB(e.at+Y*high*.5-ext,2.*ext)
		var record=[bb,planes]
		for i in range(floori(bb.position.x/CUT_STEP),floori(bb.end.x/CUT_STEP)+1):
			for j in range(floori(bb.position.z/CUT_STEP),floori(bb.end.z/CUT_STEP)+1):
				var key=Vector2i(i,j)
				if not cut_cells.has(key):cut_cells[key]=[]
				cut_cells[key].append(record)

func cutters(bb:AABB)->Array:
	var found=[]
	if bb.end.y<BK_LOBBY-.01:return found
	for i in range(floori(bb.position.x/CUT_STEP),floori(bb.end.x/CUT_STEP)+1):
		for j in range(floori(bb.position.z/CUT_STEP),floori(bb.end.z/CUT_STEP)+1):
			for record in cut_cells.get(Vector2i(i,j),[]):
				if record[0].intersects(bb) and record[1] not in found:found.append(record[1])
	return found

func cut_polygon(original:Array,planes:Array,left:Array):
	# A common separating plane leaves this entire convex face untouched.
	for plane in planes:
		var all_out=true
		for p in original:
			if plane.distance_to(p)<=0.:
				all_out=false
				break
		if all_out:
			left.append(original)
			return
	var rest=original
	for plane in planes:
		var inside=[]
		var exterior=[]
		var a:Vector3=rest.back()
		var da:float=plane.distance_to(a)
		for b in rest:
			var db:float=plane.distance_to(b)
			if (da>0.)!=(db>0.):
				var edge=a.lerp(b,da/(da-db))
				inside.append(edge)
				exterior.append(edge)
			if db>0.:exterior.append(b)
			else:inside.append(b)
			a=b
			da=db
		if exterior.size()>=3:left.append(exterior)
		if inside.size()<3:return
		rest=inside
	cut_hits+=1

func cut_submit(world:Array,n:Vector3,mat:String,casts:bool,volumes:Array):
	var pieces=[world]
	for volume in volumes:
		var saved=[]
		for polygon in pieces:cut_polygon(polygon,volume,saved)
		pieces=saved
		if pieces.is_empty():return
	for piece in pieces:
		for i in range(1,piece.size()-1):
			var area:Vector3=(piece[i]-piece[0]).cross(piece[i+1]-piece[0])
			if area.length_squared()>.0000000001:super.a_face([piece[0],piece[i],piece[i+1]],n,mat,casts)

func a_face(v:Array,n:Vector3,mat:String,casts=true,uv:Array=[]):
	if not cutting:
		super.a_face(v,n,mat,casts,uv)
		return
	var verts=[]
	var bb=AABB(pose*v[0],Vector3.ZERO)
	for p in v:
		var point:Vector3=pose*p
		verts.append(point)
		bb=bb.expand(point)
	var volumes=cutters(bb)
	if volumes.is_empty():
		super.a_face(v,n,mat,casts,uv)
		return
	var saved=pose
	pose=Transform3D.IDENTITY
	cut_submit(verts,(saved.basis*n).normalized(),mat,casts,volumes)
	pose=saved

func a_flush():
	if cutting:
		var saved=pose
		pose=Transform3D.IDENTITY
		for key in batches.keys():
			var retain=[]
			var m:Mesh=meshes[key.get_slice(":",0)]
			var aabb=m.get_aabb()
			var tris=PackedVector3Array()
			for tr in batches[key]:
				var volumes=cutters(tr*aabb)
				if volumes.is_empty():
					retain.append(tr)
					continue
				if tris.is_empty():tris=m.get_faces()
				for j in range(0,tris.size(),3):
					var a:Vector3=tr*tris[j]
					var b:Vector3=tr*tris[j+1]
					var c:Vector3=tr*tris[j+2]
					var normal=(c-a).cross(b-a).normalized()
					cut_submit([a,b,c],normal,key.get_slice(":",1),key.ends_with(":1"),volumes)
			if retain.is_empty():batches.erase(key)
			else:batches[key]=retain
		pose=saved
	super.a_flush()
