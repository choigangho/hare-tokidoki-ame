class_name Tracks12 extends "res://Structure12.gd"
## 선로 옆길 조각 바깥의 침목, 도상, 레일. 선로 원자료의 진행 방향과 높이를 그대로 따른다.
const HALF_GAUGE := 0.5335
const BED := "736c60"
const STEEL := "514035"
const CROWN := "92918b"
const CLIP := Rect2(-36,-329,408,366)
const FIRST := Rect2(150,-90,50,50)
const SPACING := 0.60

func build(track: Dictionary, crossing: Vector2) -> void:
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
	var last_wires := PackedVector3Array()
	var last_pole := Vector3.ZERO
	for i in range(1,north.size()):
		var p := north[i]
		if p.x<204 or p.x>372 or absf(p.x-254)<6 or absf(p.x-304)<6 or p.distance_to(last_pole)<25:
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
			if last_wires.size()==2:
				span(last_wires[j],contact,0.017,0.017,DARK_WIRE)
		last_pole = p
		last_wires = wires
	finish_parts()

const DARK_WIRE := "383b3b"
