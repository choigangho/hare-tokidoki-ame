class_name Tracks12 extends "res://Structure12.gd"
## 선로 옆길 조각 바깥의 침목, 도상, 레일. 선로 원자료의 진행 방향과 높이를 그대로 따른다.
const HALF_GAUGE := 0.5335
const BED := "736c60"
const STEEL := "514035"
const CROWN := "92918b"
const CLIP := Rect2(-36,-329,492,366)
const FIRST := Rect2(150,-90,50,50)
const SPACING := 0.60

var gravel: Texture2D
var edge := PackedVector2Array()

func part_material(tint: String) -> Material:
	if tint==BED and gravel:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://TrackBed12.gdshader")
		mat.set_shader_parameter("stones",gravel)
		return mat
	return super.part_material(tint)

func build(track: Dictionary,crossing: Vector2,texture: Texture2D) -> void:
	gravel = texture
	var pts := PackedVector3Array()
	var lengths := PackedFloat32Array([0.0])
	for pt: Array in track.pts:
		var p := Vector3(pt[0],pt[2],-float(pt[1]))
		if not pts.is_empty():
			lengths.append(lengths[-1]+pts[-1].distance_to(p))
		pts.append(p)
	var idx := 1
	var last := Vector3.ZERO
	var valid := false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track.id)
	for i in range(floori(lengths[-1]/SPACING)):
		var distance := (i+0.5)*SPACING
		while idx<lengths.size()-1 and lengths[idx]<distance:
			idx += 1
		var p := pts[idx-1].lerp(pts[idx],inverse_lerp(lengths[idx-1],lengths[idx],distance))
		var flat := Vector2(p.x,p.z)
		if not CLIP.has_point(flat) or FIRST.has_point(flat):
			valid = false
			continue
		var axis := (pts[idx]-pts[idx-1]).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		var basis_track := Basis(axis,side.cross(axis),side)
		var across := Geometry2D.get_closest_point_to_segment(flat,crossing+Vector2(-2.15,-2.24),crossing+Vector2(1.09,4.15)).distance_to(flat)<1.58
		if not across:
			piece(p+Vector3.UP*0.067,Vector3(0.62,0.254,2.91),BED,basis_track)
			piece(p+Vector3.UP*0.218,Vector3(0.213,0.083,2.08),"968b79" if rng.randf()<0.65 else "837c70",basis_track)
		else:
			piece(p+Vector3.UP*0.246,Vector3(0.61,0.016,2.58),"4c4743",basis_track)
		if valid:
			for sign_x: float in [-1,1]:
				var off := side*HALF_GAUGE*sign_x
				if not across:
					var mid := off+Vector3.UP*0.322
					span(last+mid,p+mid,0.05,0.137,STEEL)
					piece(p+off+Vector3.UP*0.265,Vector3(0.205,0.026,0.19),STEEL,basis_track)
				var top := off+Vector3.UP*(0.394 if not across else 0.26)
				span(last+top,p+top,0.075,0.032,CROWN)
		last = p
		valid = true
	if track.id in ["w741234082","w679824249"]:
		embankment(pts,track.id=="w741234082")
	if track.id=="w741234082":
		boundary(pts)
		boundary(pts,true)
	finish_parts()

func gantry(world: Dictionary) -> void:
	# 본선 두 줄을 가로지르는 전선 지지대. 육교 부근에서는 전선이 상판 밑을 지난다.
	var pair := PackedVector3Array()
	var north := PackedVector3Array()
	for line: Dictionary in world.rails:
		if line.id not in ["w679824249","w741234082"]:
			continue
		for pt: Array in line.pts:
			var pos := Vector3(pt[0],pt[2],-float(pt[1]))
			if line.id == "w679824249":
				north.append(pos)
			else:
				pair.append(pos)
	var spans := preload("res://WireSpan12.gd").new()
	var last_wires := PackedVector3Array([Vector3(201.64,9.04,-70.2),Vector3(201.93,9.01,-63.58)])
	var last_pole := Vector3.ZERO
	for i in range(1,north.size()):
		var p := north[i]
		if p.x<204 or p.x>CLIP.end.x or absf(p.x-254)<6 or absf(p.x-304)<6 or p.distance_to(last_pole)<25:
			continue
		var q := pair[0]
		for j in range(1,pair.size()):
			var v := Geometry3D.get_closest_point_to_segment(p,pair[j-1],pair[j])
			if v.distance_squared_to(p)<q.distance_squared_to(p):
				q = v
		var side := p.direction_to(q)
		var low := p.x>220 and p.x<284
		var h := 4.41 if low else 5.28
		var a := p-side*1.86
		var b := q+side*1.86
		var tint := "585754"
		for foot: Vector3 in [a,b]:
			piece(foot+Vector3.UP*(h/2+0.34),Vector3(0.15,h+1.47,0.15),tint)
			piece(foot+Vector3.UP*0.22,Vector3(0.41,0.88,0.41),"827c70")
		for y: float in [h+0.38,h+0.81]:
			span(a+Vector3.UP*y,b+Vector3.UP*y,0.097,0.077,tint)
		var count := ceili(a.distance_to(b)/0.49)
		for j in range(count):
			var base := a.lerp(b,float(j)/count)
			var tip := a.lerp(b,float(j+1)/count)
			span(base+Vector3.UP*(0.38+h+0.43*(j%2)),tip+Vector3.UP*(0.81+h-0.43*(j%2)),0.03,0.033,tint)
		var wires := PackedVector3Array([p+Vector3.UP*h,q+Vector3.UP*h])
		for j in range(2):
			var contact := wires[j]
			piece(contact+Vector3.UP*0.19,Vector3(0.055,0.41,0.055),DARK_WIRE)
			for ring in range(3):
				piece(contact+Vector3.UP*(0.12+ring*0.08),Vector3(0.14,0.04,0.14),"c8c5ae")
			spans.segment(last_wires[j],contact,.017)
		last_pole = p
		last_wires = wires
	spans.finish(self)
	finish_parts()

const DARK_WIRE := "383b3b"

# 두 건널목 사이의 낮은 철망. 선로를 기준으로 도로 쪽에만 놓는다.
func boundary(pts: PackedVector3Array,east := false) -> void:
	var panels: Array[Transform3D] = []
	var last := Vector3.ZERO
	for i in range(1,pts.size()-1):
		var p := pts[i]
		if east and (p.x<324 or p.x>454):
			continue
		if not east and (p.x<198.8 or p.x>297):
			continue
		var outward := (pts[i+1]-pts[i-1]).cross(Vector3.UP).normalized()
		if outward.z<0:
			outward = -outward
		var at := p+outward*2.27
		if not east:
			edge.append(Vector2(at.x,at.z))
		piece(at+Vector3.UP*.51,Vector3(.06,1.36,.06),"52766b")
		piece(at+Vector3.UP*1.197,Vector3(.076,.035,.076),"63867c")
		if not last.is_zero_approx():
			span(last-Vector3.UP*.16,at-Vector3.UP*.16,.16,.54,"868279")
			for y: float in [.148,1.132]:
				span(last+Vector3.UP*y,at+Vector3.UP*y,.037,.037,"52766b")
			var along := at-last
			var back := along.cross(Vector3.UP).normalized()
			panels.append(Transform3D(Basis(along,Vector3.UP*.985,back),(at+last)*.5+Vector3.UP*.64))
		last = at
	if panels.is_empty():
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://LineMesh12.gdshader")
	var panel := QuadMesh.new()
	panel.material = mat
	var batch := MultiMesh.new()
	batch.mesh = panel
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = panels.size()
	for i in panels.size():
		batch.set_instance_transform(i,panels[i])
	var wire := MultiMeshInstance3D.new()
	wire.multimesh = batch
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)

# 철길 두 줄의 높이가 달라지는 동쪽 경계. 양쪽 노반이 각자의 레일 높이를 따른다.
func embankment(pts: PackedVector3Array,front: bool) -> void:
	for i in range(1,pts.size()):
		var a := pts[i-1]
		var b := pts[i]
		if minf(a.x,b.x)>456. or maxf(a.x,b.x)<361.:
			continue
		var face := (b-a).cross(Vector3.UP).normalized()
		if face.z<0.:
			face = -face
		# 두꺼운 기초를 비스듬히 기울이면 앞뒤가 어긋나므로 얇은 윗판과 수직 몸통을 나눈다.
		var axis := Vector3(b.x-a.x,0,b.z-a.z)
		var depth := maxf(a.y,b.y)-.6
		var base := (a+b)*.5
		base.y = minf(a.y,b.y)-depth*.5-.13
		piece(base,Vector3(4.37,depth,axis.length()+.035),"726e65",Basis.looking_at(axis))
		span(a-Vector3.UP*.31,b-Vector3.UP*.31,4.4,.55,"817b71")
		if not front:
			continue
		var left := a+face*2.265
		var right := b+face*2.265
		span(left-Vector3.UP*.025,right-Vector3.UP*.025,.35,.143,"afa899")
		var post := Vector3(a.x,base.y,a.z)+face*2.213
		piece(post,Vector3(.116,depth,.079),"595952",Basis.looking_at(axis))
		for j in range(1,ceili(minf(a.y,b.y)-4.55)):
			var down := Vector3.UP*(j-.22)
			span(left-down-face*.067,right-down-face*.067,.04,.039,"595952")
