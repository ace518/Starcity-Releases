extends RefCounted
## Reparameterize a closed, nonuniform Hermite path in time so that entering small rooms
## or grazing a corner does not inherit the speed of the preceding open-water run.
var count=0
var seconds=0.
var step=0.
var times=PackedFloat32Array()
var points=PackedVector3Array()
var aims=PackedVector3Array()
var lens=PackedFloat32Array()
var tilts=PackedFloat32Array()
var place_ids=PackedStringArray()
var index_at=PackedInt32Array()
var guides=PackedStringArray()
var course=PackedVector3Array()
var speeds=PackedFloat32Array()
var timestamps={}
## 1 = calmer camera (less bank, longer gaze filter outdoors); 0 keeps the earlier values for comparison.
var calm:=1.
## When each knot is reached, so laps of different length can be compared leg by leg.
var knot_times=PackedFloat32Array()
func bake(anchors:Array):
	var p=PackedVector3Array()
	var v=PackedFloat32Array()
	var d=PackedVector3Array()
	var blends=PackedFloat32Array()
	var ids=PackedInt32Array()
	var n=anchors.size()
	for i in n:
		place_ids.append(anchors[i][2])
		var a=anchors[posmod(i-1,n)]
		var b=anchors[i]
		var c=anchors[(i+1)%n]
		var e=anchors[(i+2)%n]
		var v1=b[0]-a[0]
		var v2=c[0]-b[0]
		var v3=e[0]-c[0]
		var r=v2.length()
		var m0=(v1.normalized()+v2.normalized()).normalized()*minf(r,sqrt(r*v1.length())*1.19)
		var m1=(v2.normalized()+v3.normalized()).normalized()*minf(r,sqrt(r*v3.length())*1.19)
		var divisions=clampi(ceili(r/.243),19,400)
		for j in divisions:
			var u=float(j)/divisions
			var s=u*u*(3.-2.*u)
			var q=b[0].lerp(c[0],s)+m0*(u*(1.-u)*(1.-u))-m1*(u*u*(1.-u))
			var mps=lerpf(b[1],c[1],s)
			var aim=b[3].lerp(c[3],s) if b[4]>.0 and c[4]>.0 else (b[3] if b[4]>0. else c[3])
			if p.size()>0:seconds+=q.distance_to(p[-1])*2./(mps+v[-1])
			if j==0:
				knot_times.append(seconds)
				if not timestamps.has(b[2]):timestamps[b[2]]=seconds
			times.append(seconds)
			ids.append(i)
			blends.append(lerpf(b[4],c[4],s))
			p.append(q)
			v.append(mps)
			d.append(aim)
	seconds+=p[0].distance_to(p[-1])*2./(v[0]+v[-1])
	count=ceili(seconds*25.)
	step=seconds/count
	# Resample at a constant temporal rate for an even, periodic look-ahead.
	var h=0
	var target=PackedVector3Array()
	var weights=PackedFloat32Array()
	for j in count:
		var t=j*step
		while h+1<times.size() and times[h+1]<=t:h+=1
		var hi=(h+1)%p.size()
		var f=(t-times[h])/maxf(.000001,(times[hi] if hi else seconds)-times[h])
		points.append(p[h].lerp(p[hi],f))
		target.append(d[h].lerp(d[hi],f))
		weights.append(lerpf(blends[h],blends[hi],f))
		speeds.append(lerpf(v[h],v[hi],f))
		index_at.append(ids[h])
		guides.append(place_ids[ids[h]])
		var offshore=Vector2(points[j].x,points[j].z).length()
		var wide=smoothstep(976.,1535.,offshore)
		var profile=smoothstep(1290.,1780.,offshore)
		lens.append(59.7+smoothstep(6.,27.,speeds[j])*6.79-15.41*smoothstep(47.,124.,points[j].y)*smoothstep(9.,24.,speeds[j])-8.38*wide-10.9*profile)
	var unfiltered=PackedVector3Array()
	for j in count:
		var before=points[posmod(j-9,count)]
		var after=points[(j+18)%count]
		var direction=(after-before).normalized()
		course.append(direction)
		var aim=(target[j]-points[j]).normalized()
		if weights[j]>.001 and aim.length_squared()>.5:
			var angle=direction.angle_to(aim)
			var avoid=1.-smoothstep(1.832,2.762,angle)
			var mix_value=lerpf(minf(weights[j],1.387/maxf(.05,angle))*avoid,weights[j],smoothstep(.785,.966,weights[j]))
			direction=direction.slerp(aim,mix_value).normalized()
		unfiltered.append(direction)
	for j in count:
		var soft=Vector3.ZERO
		# wider outdoors (fast legs); indoor approaches keep the earlier window
		var half=33+2*roundi(14.*calm*smoothstep(6.,20.,speeds[j]))
		for k in range(-half,half+1,2):
			var w=(.5+.5*cos(PI*k/(half+1.)))
			soft+=unfiltered[posmod(j+k,count)]*w
		aims.append(soft.normalized())
	var raw=PackedFloat32Array()
	for j in count:
		var a=course[posmod(j-12,count)]
		var b=course[(j+16)%count]
		var turn=a.cross(b).y
		var bank=(.115+.095*smoothstep(4.,36.,speeds[j]))*(1.-.93*smoothstep(965.,1475.,points[j].length()))
		raw.append(bank*tanh(turn*1.773)*(1.-.62*calm))
	for j in count:
		var mean=0.
		var wsum=0.
		var half=25+2*roundi(14.*calm)
		for k in range(-half,half+1,2):
			var w=1.+cos(PI*k/(half+1.))
			mean+=raw[posmod(j+k,count)]*w
			wsum+=w
		tilts.append(mean/wsum)
func pose(t:float)->Array:
	var u=fposmod(t,seconds)/step
	var i=floori(u)%count
	var f=u-floor(u)
	var j=(i+1)%count
	var eye=points[i].cubic_interpolate(points[j],points[posmod(i-1,count)],points[(i+2)%count],f)
	var direction=aims[i].lerp(aims[j],f).normalized()
	var roll=lerpf(tilts[i],tilts[j],f)
	var basis=Basis.looking_at(direction,Vector3.UP)*Basis(Vector3.BACK,roll)
	return [Transform3D(basis,eye),lerpf(lens[i],lens[j],f),guides[i],lerpf(speeds[i],speeds[j],f),roll]
