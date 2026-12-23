extends RefCounted
# shell_027 hospital annex crown. Folded mast seat and four grounded toes. 106 triangles.
# Every solid bears on base. Toes return inside the end planes.

static func draw(city,w:float,d:float,base:float,tip:float,skin:String,alt:String)->void:
	var h:float=tip-base
	var key:String="crown027_%.4f_%.4f_%.4f_%.4f" % [w,d,base,tip]
	# Station: z/d, left x/w, right x/w, height/h.
	var tall:Array[Vector4]=[Vector4(-0.46,-0.37,-0.17,0.46),Vector4(-0.10,-0.49,-0.13,0.78),Vector4(0.27,-0.43,-0.14,1.0),Vector4(0.47,-0.34,-0.15,0.70)]
	var low:Array[Vector4]=[Vector4(-0.41,0.20,0.42,0.30),Vector4(-0.06,0.17,0.49,0.52),Vector4(0.25,0.18,0.44,0.72),Vector4(0.44,0.19,0.35,0.48)]
	# Recessed from -Z, leaving the deep central cleft.
	var lantern:Array[Vector4]=[Vector4(-0.17,-0.09,0.11,0.58),Vector4(-0.86/d,-0.86/w,0.86/w,1.0),Vector4(0.86/d,-0.86/w,0.86/w,1.0),Vector4(0.30,-0.08,0.10,0.52)]
	_mesh(city,key+"_tall",tall,w,d,base,h,skin)
	_mesh(city,key+"_low",low,w,d,base,h,alt)
	_mesh(city,key+"_lantern",lantern,w,d,base,h,"bk_titanium")
	# Splayed pairs on both -Z ends; deep channels remain between legs.
	var tall_a:Array[Vector4]=[Vector4(-0.488,-0.350,-0.292,0.12),Vector4(-0.445,-0.322,-0.280,0.43)]
	var tall_b:Array[Vector4]=[Vector4(-0.486,-0.232,-0.170,0.10),Vector4(-0.443,-0.252,-0.210,0.40)]
	var low_a:Array[Vector4]=[Vector4(-0.485,0.180,0.250,0.07),Vector4(-0.395,0.224,0.272,0.27)]
	var low_b:Array[Vector4]=[Vector4(-0.483,0.290,0.354,0.06),Vector4(-0.393,0.338,0.386,0.25)]
	_mesh(city,key+"_buttress_tall_a",tall_a,w,d,base,h,"bk_bronze")
	_mesh(city,key+"_buttress_tall_b",tall_b,w,d,base,h,"bk_bronze")
	_mesh(city,key+"_buttress_low_a",low_a,w,d,base,h,"bk_titanium")
	_mesh(city,key+"_buttress_low_b",low_b,w,d,base,h,"bk_titanium")
	_folds(city,w,d,base,h,key,tall,low)

static func _folds(city,w:float,d:float,base:float,h:float,key:String,tall:Array[Vector4],low:Array[Vector4])->void:
	var seam_key:String=key+"_fold_seams"
	var spine_key:String=key+"_fold_spines"
	if not city.meshes.has(seam_key) or not city.meshes.has(spine_key):
		# Each group of four: triangle corners, then outward direction.
		var seams:PackedVector3Array=PackedVector3Array()
		var spines:PackedVector3Array=PackedVector3Array()
		for s:Array[Vector4] in [tall,low]:
			for i:int in range(s.size()-1):
				var a:Vector4=s[i]
				var b:Vector4=s[i+1]
				for u:float in [0.30,0.70]:
					var p:PackedVector3Array=PackedVector3Array()
					for end:int in range(2):
						var t:float=0.04 if end==0 else 0.96
						var lower:bool=(end==0)==(a.w<b.w)
						var half:float=0.060 if lower else 0.028
						var rise:float=0.48 if lower else 0.28
						var y:float=base+lerpf(a.w,b.w,t)*h
						var z:float=lerpf(a.x,b.x,t)*d
						var left:float=lerpf(a.y,b.y,t)
						var right:float=lerpf(a.z,b.z,t)
						p.append(Vector3(lerpf(left,right,u-half)*w,y-0.08,z))
						p.append(Vector3(lerpf(left,right,u)*w,minf(y+rise,base+h-0.01),z))
						p.append(Vector3(lerpf(left,right,u+half)*w,y-0.08,z))
					var center:Vector3=Vector3.ZERO
					for v:Vector3 in p:
						center+=v/6.0
					for ids:Vector3i in [Vector3i(0,1,4),Vector3i(0,4,3),Vector3i(1,2,5),Vector3i(1,5,4),Vector3i(0,2,1),Vector3i(3,4,5)]:
						var out:Vector3=(p[ids.x]+p[ids.y]+p[ids.z])/3.0-center
						seams.append_array(PackedVector3Array([p[ids.x],p[ids.y],p[ids.z],out]))
				var q:PackedVector3Array=PackedVector3Array()
				for t:float in [0.04,0.96]:
					var y:float=base+lerpf(a.w,b.w,t)*h
					var z:float=lerpf(a.x,b.x,t)*d
					var left:float=lerpf(a.y,b.y,t)
					var right:float=lerpf(a.z,b.z,t)
					for u:float in [0.30,0.70]:
						q.append(Vector3(lerpf(left,right,u)*w,minf(y+0.05,base+h-0.02),z))
						q.append(Vector3(lerpf(left,right,u)*w,y-0.08,z))
				spines.append_array(PackedVector3Array([q[0],q[2],q[6],Vector3.UP,q[0],q[6],q[4],Vector3.UP]))
				spines.append_array(PackedVector3Array([q[0],q[1],q[3],Vector3.FORWARD,q[0],q[3],q[2],Vector3.FORWARD]))
				spines.append_array(PackedVector3Array([q[4],q[6],q[7],Vector3.BACK,q[4],q[7],q[5],Vector3.BACK]))
		for group:int in range(2):
			var tris:PackedVector3Array=seams if group==0 else spines
			var tool:SurfaceTool=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j:int in range(0,tris.size(),4):
				var first:Vector3=tris[j]
				var second:Vector3=tris[j+1]
				var third:Vector3=tris[j+2]
				var n:Vector3=(third-first).cross(second-first).normalized()
				if n.dot(tris[j+3])<0.0:
					var swap:Vector3=second
					second=third
					third=swap
					n=-n
				for v:Vector3 in [first,second,third]:
					tool.set_normal(n)
					tool.set_uv(Vector2(v.x+v.z,v.y))
					tool.add_vertex(v)
			tool.index()
			city.meshes[seam_key if group==0 else spine_key]=tool.commit()
	city.shape(seam_key,Vector3.ZERO,Vector3.ONE,"bk_bronze")
	city.shape(spine_key,Vector3.ZERO,Vector3.ONE,"bk_dark")

static func _mesh(city,key:String,s:Array[Vector4],w:float,d:float,base:float,h:float,mat:String)->void:
	if not city.meshes.has(key):
		var t:SurfaceTool=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i:int in range(s.size()-1):
			var p:PackedVector3Array=PackedVector3Array()
			for q:Vector4 in [s[i],s[i+1]]:
				var z:float=q.x*d
				var y:float=base+q.w*h
				p.append_array(PackedVector3Array([Vector3(q.y*w,base,z),Vector3(q.z*w,base,z),Vector3(q.z*w,y,z),Vector3(q.y*w,y,z)]))
			var center:Vector3=Vector3.ZERO
			for v:Vector3 in p:
				center+=v/8.0
			# Sides and roof; no bottoms or internal partitions.
			var faces:Array[PackedInt32Array]=[PackedInt32Array([0,3,7,4]),PackedInt32Array([1,5,6,2]),PackedInt32Array([3,2,6,7])]
			if i==0:
				faces.append(PackedInt32Array([0,1,2,3]))
			if i==s.size()-2:
				faces.append(PackedInt32Array([4,7,6,5]))
			for ids:PackedInt32Array in faces:
				for c:int in range(2):
					var a:Vector3=p[ids[0]]
					var b:Vector3=p[ids[c+1]]
					var e:Vector3=p[ids[c+2]]
					var n:Vector3=(e-a).cross(b-a).normalized()
					if n.dot((a+b+e)/3.0-center)<0.0:
						var swap:Vector3=b
						b=e
						e=swap
						n=-n
					for v:Vector3 in [a,b,e]:
						t.set_normal(n)
						t.set_uv(Vector2(v.x+v.z,v.y))
						t.add_vertex(v)
		t.index()
		city.meshes[key]=t.commit()
	city.shape(key,Vector3.ZERO,Vector3.ONE,mat)
