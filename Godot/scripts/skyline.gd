extends "res://scripts/atlantic.gd"
## Exterior structural kit. A bank of heat exchangers has no habitable floors or implied windows.
## Coordinates for each blade run from the foot at 0 to the high corner of the bevel at 1.
func blade_mesh():
	if meshes.has("blade"):return
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot=[Vector2(-.31,-.5),Vector2(.31,-.5),Vector2(.5,-.31),Vector2(.5,.31),Vector2(.31,.5),Vector2(-.31,.5),Vector2(-.5,.31),Vector2(-.5,-.31)]
	var base=[]
	var top=[]
	for p in foot:
		base.append(Vector3(p.x,0.,p.y))
		top.append(Vector3(p.x,.91-p.x*.18,p.y))
	for j in 8:
		var k=(j+1)%8
		var n=(base[k]-base[j]).cross(Y)
		add_face(tool,[base[j],top[j],top[k],base[k]],n)
	add_face(tool,base,-Y)
	add_face(tool,top,Vector3(.18,1.,0.))
	tool.index()
	meshes.blade=tool.commit()

func vane(p:Vector3,angle:float,w:float,h:float,d:float,panel:String,trim:String,lights:String,kind:int=0):
	blade_mesh()
	push(p,angle)
	shape("blade",O,Vector3(w,h,d),panel)
	# Raised polished lip around the raked end, with a narrow break just below.
	var rake=Basis(X,Y,Z)
	rake.x=Vector3(1.,-h*.18/w,0.)
	for s in [-1.,1.]:
		var e=w*s
		var f=d*s
		var bevel_y=h*(.91-.09*s)
		box(Vector3(e*.497,bevel_y*.49,.014*d),Vector3(w*.047,bevel_y*.98,d*.476),trim,0.,0)
		box(Vector3(e*.521,bevel_y*.53,.017*d),Vector3(w*.022,bevel_y*.79,d*.241),"gunmetal",0.,0)
		box(Vector3(e*.533,bevel_y*.548,.033*d),Vector3(w*.015,bevel_y*.53,d*.054),lights,0.,0)
		box(Vector3(0,.888*h,.501*f),Vector3(w*.64,.028*h,d*.079),trim,rake,0)
		box(Vector3(0,.868*h,.502*f),Vector3(w*.621,.009*h,d*.044),"void",rake,0)
		box(Vector3(-w*.04,.471*h,.504*f),Vector3(w*.323,.727*h,d*.041),"steel",0.,0)
		box(Vector3(-w*.066,.47*h,.526*f),Vector3(w*.108,.73*h,d*.014),"void",0.,0)
		box(Vector3(-w*.083,.481*h,.537*f),Vector3(w*.016,.707*h,d*.018),lights,0.,0)
		box(Vector3(w*.224,.391*h,.528*f),Vector3(w*.065,.782*h,d*.085),trim,0.,0)
		if kind>0:
			var short_side=bevel_y*.76
			shape("blade",Vector3(e*.506,0.,-.196*d),Vector3(w*.344,short_side,.79*d),"verdigris" if kind==1 else "oxide")
			box(Vector3(e*.585,.39*short_side,.206*d),Vector3(w*.057,.76*short_side,.074*d),"silver",0.,0)
			for k in 5:
				var y=h*(.22+.019*k)
				box(Vector3(0.,y,.549*f),Vector3(w*.468,h*.005,d*.019),trim,0.,0)
			for y in [.066,.349,.542,.671]:
				box(Vector3(0.,y*h,.549*f),Vector3(w*.64,h*.008,d*.063),"bronze",0.,0)
	shape("blade",Vector3(0.,0.,d*.318),Vector3(w*.174,h*.702,d*.551),"verdigris")
	if kind>1:
		shape("blade",Vector3(-w*.14,.524*h,0.),Vector3(.669*w,.496*h,.924*d),"silver")
		box(Vector3(-.451*w,h*.668,0.),Vector3(.092*w,.606*h,.405*d),"alloy")
		for j in 6:
			box(Vector3(-.14*w,h*(.823+.013*j),.473*d),Vector3(.288*w,.004*h,.036*d),"steel",0.,0)
	pop()

func radiator_bank(r:float,h:float,style:int,anchor:Vector3):
	var primary=anchor.y>40.
	var gate=anchor.z< -35. and absf(anchor.x)<1.
	var high:float=39.4 if primary else (22.3 if gate else (17.9 if anchor==Vector3(-38,0,0) else 8.7+style*1.85))
	var orientation=atan2(anchor.x,anchor.z)+.61
	var scale_rad=r*.34
	if primary:orientation=-.467
	push(Y*(h+2.53),orientation)
	# Angled metallic spine, laterally offset shoulders and earth straps.
	vane(O,.0,scale_rad*1.176,high,scale_rad*1.18,"verdigris" if primary else "oxide","silver","dim",2 if primary else 1)
	vane(Vector3(-.76*scale_rad,0.,.027),PI,.465*scale_rad,high*.828,.722*scale_rad,"brilliant","alloy","ice",1)
	vane(Vector3(.79*scale_rad,0.,-.55),.0,.476*scale_rad,high*.613,.611*scale_rad,"alloy","silver","dim",0)
	vane(Vector3(.168*scale_rad,0.,-.749*scale_rad),PI*.5,.424*scale_rad,high*.857,.946*scale_rad,"gunmetal","brilliant","dim",0)
	for j in 9:
		var a=TAU*j/9.+.4
		var t=[.77,.32,.38,.67,.18,.59,.36,.48,.24][j]
		var u=high*t
		var width=scale_rad*(.226 if j%3 else .415)
		var q=face(a)*r*(.635 if j%2 else .522)-Y*1.31
		vane(q,a+PI*(j%2),width,u+.859,width*1.484,["steel","alloy","verdigris","oxide"][j%4],"silver","dim",0)
		var m=face(a)*r*.254
		stick(m+Y*minf(2.53,u*.4),q+Y*(.1+u*.51),.32,.65,"basalt",1,face(a+PI*.5))
	pop()

func mast_plates():
	# Cantilevered shoulder pieces tie into the cage below the observation deck.
	for j in 12:
		var a=TAU*j/12.+.187
		var h:float=[19.,26.,11.,33.,16.,23.,35.,19.,24.,14.,30.,14.][j]
		# Clear the NW lift and its glazed landing.
		if j in [7,8]:h=15.
		var d=10.97 if j%2 else 12.1
		var p=face(a)*d+Y*19.83
		vane(p,a+PI*(j%2),1.51 if j%2 else 2.83,h,2.549,["alloy","steel","verdigris"][j%3],"silver","dim",1 if j%2==0 else 0)
		push(p,a)
		stick(Vector3(0,h*.586,-.54),Vector3(0,1.17,-5.1),.65,.9,"gunmetal",1,X)
		stick(Vector3(.41,h*.473,-.54),Vector3(.41,.91,-5.1),.071,.126,"silver",0,X)
		pop()
	for j in [1,3,5,9,11,13,15]:
		var a=j*TAU/16.
		push(face(a)*15.92,a)
		var ht=21.+cos(a*6.2)*4.21
		vane(-Y*1.96,0.,1.42,ht,1.77,"verdigris","brilliant","dim",0)
		pop()


