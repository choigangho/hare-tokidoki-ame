extends "res://world/buildings/Shop.gd"
## 상점가 서쪽 삼거리의 작은 공원. 녹나무 그늘에서 마을 쪽을 본다.
const SEAT := Vector3(-6,2.82,5)
const REST := SEAT+Vector3(0,1.26,-.079)
const VIEW := Vector3(-5,5.1,-20)
const CLOCK := Vector3(-8,2.68,-15)
const SWING := Vector3(-11,2.69,-8)
const SIGN := Vector3(-2,2.68,-15.4)
const PAINT := "41766b"
const RED := "ae4e36"
const RAIL := "d8c89e"
const STEEL := "767875"
var tubes := {}
var stone: Texture2D

static func by_seat(eye: Vector3) -> bool:
	var d := eye-SEAT
	return absf(d.x)<1.06 and d.z<-.47 and d.z> -1.45 and absf(d.y-1.56)<.26

static func blocked(at: Vector2) -> bool:
	if at.x< -16 or at.x>5 or at.y< -17 or at.y>6:
		return false
	var seat := (at-Vector2(SEAT.x,SEAT.z)).abs()
	if seat.x<1.04 and seat.y<.47:
		return true
	if at.distance_squared_to(Vector2(CLOCK.x,CLOCK.z))<.36*.36:
		return true
	var gate := (at-Vector2(SIGN.x,SIGN.z)).abs()
	if gate.x<1.1 and gate.y<.34:
		return true
	for segment: Vector2 in GATES:
		if absf(at.y+15.4)<.28 and at.x>segment.x-.26 and at.x<segment.y+.26:
			return true
	var frame := (at-Vector2(SWING.x,SWING.z)).abs()
	if absf(frame.x-1.79)<.28 and frame.y<1.4:
		return true
	return absf(frame.x-.79)<.49 and frame.y<.43

const GATES := [Vector2(-13.1,-9.25),Vector2(-7.36,-5.41),Vector2(-.68,3.83)]

func build(wood: Texture2D,height_at: Callable,concrete: Texture2D) -> void:
	stone = concrete
	timber = wood
	load_type()
	var seat := preload("res://world/districts/hillside/RidgeSeat.gd").new()
	add_child(seat)
	seat.build(wood)
	seat.transform = Transform3D(Basis(Vector3.UP,PI),SEAT)
	var dial := preload("res://world/districts/east/ClockShop.gd").new()
	add_child(dial)
	dial.position = CLOCK
	dial.rotation.y = PI*.5
	var center := Vector3.UP*3.45
	dial.tube(dial.tubes,center,.393,.206,PAINT,PI*.5)
	for side: float in [-1.,1.]:
		dial.dial(center,side)
	dial.finish_parts()
	dial.finish_tubes(dial.tubes,36)
	tube(tubes,CLOCK+Vector3.UP*1.5,.062,3.28,PAINT)
	tube(tubes,CLOCK+Vector3.UP*.12,.132,.53,STEEL)
	tube(tubes,CLOCK+Vector3.UP*3.06,.102,.17,PAINT)
	for x: float in [-.68,.68]:
		piece(SIGN+Vector3(x,.386,0),Vector3(.098,1.14,.092),"685342")
	piece(SIGN+Vector3.UP*.79,Vector3(1.76,.394,.12),"75533a")
	piece(SIGN+Vector3.UP*1.01,Vector3(1.89,.066,.216),PAINT)
	letter("夕 凪 公 園",SIGN+Vector3(0,.8,-.065),.214,PAPER,PI)
	for segment: Vector2 in GATES:
		rail(segment.x,segment.y)
	swings()
	entrance()
	finish_tubes(tubes)
	finish_parts()
	for root in [self,seat,dial]:
		for child in root.get_children():
			if child is MultiMeshInstance3D:
				child.visibility_range_end = 90.

	verge(height_at)

func verge(height_at: Callable) -> void:
	# 시계 아래와 그늘진 등받이 뒤는 키 큰 꽃, 길 가장자리는 낮은 풀만 남긴다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2267
	var beds := [Vector2(-8.1,-14.8),Vector2(-1.65,-14.89),Vector2(-7.58,5.36),Vector2(-4.52,5.36)]
	for k in 3:
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		if k==0:
			group.mesh = preload("res://world/nature/Understory.gd").new().meadow()
		else:
			group.mesh = preload("res://world/buildings/Border.gd").new().build(k==2,false)
		var transforms: Array[Transform3D] = []
		for i in [174,85,16][k]:
			var at: Vector2 = beds[i%4]
			var factor := rng.randf_range(.68,1.37)
			if k==0 and i<130:
				at = Vector2(rng.randf_range(-13.3,3.85),rng.randf_range(-15.58,-14.76))
				if at.x> -5.4 and at.x< -3.02:
					continue
				factor *= .72
			elif k==1 and i<48:
				var t := rng.randf()
				at = Vector2(-6.8+.8*t,-6.+10.*t)
				at.x += rng.randf_range(1.02,1.67)*(-1 if i%2 else 1)
				factor *= .6
			else:
				at += Vector2(rng.randf_range(-.52,.52),rng.randf_range(-.43,.43))
			var h: float = height_at.call(at)
			if is_finite(h):
				var basis_at := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*factor)
				transforms.append(Transform3D(basis_at,Vector3(at.x,h-.019,at.y)))
		group.instance_count = transforms.size()
		for i in transforms.size():
			group.set_instance_transform(i,transforms[i])
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = group
		patch.visibility_range_end = 39.
		add_child(patch)

func part_material(tint: String) -> Material:
	if tint in ["685342","75533a"]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in ["a89d88","a09581","867e70"]:
		mat.albedo_texture = stone
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.albedo_color *= Color(1.32,1.32,1.32)
	return mat

func rail(left: float,right: float) -> void:
	var start := Vector3(left,2.69,-15.4)
	var width := right-left
	var count := ceili(width/1.8)
	for i in count+1:
		var foot := start+Vector3.RIGHT*width*i/count
		tube(tubes,foot+Vector3.UP*.276,.035,.84,PAINT)
		tube(tubes,foot,.079,.23,STEEL)
		tube(tubes,foot+Vector3.UP*.7,.04,.03,PAINT)
	for h: float in [.34,.64]:
		tube(tubes,start+Vector3(width*.5,h,0),.026,width,PAINT,PI/2.)

func swings() -> void:
	# A형 지주의 벌어진 발은 네 곳 모두 흙에 묻고, 두 좌판은 따로 매단다.
	var top := SWING+Vector3.UP*2.43
	tube(tubes,top,.063,3.95,RAIL,PI*.5)
	for side: float in [-1.,1.]:
		var head := top+Vector3.RIGHT*1.79*side
		tube(tubes,head,.09,.19,RED,PI*.5)
		for face: float in [-1.,1.]:
			var foot := head+Vector3(0,-2.57,1.12*face)
			tube(tubes,(head+foot)*.5,.048,head.distance_to(foot),RED,0.,-face*atan2(1.12,2.57))
			tube(tubes,foot+Vector3(0,.149,-.065*face),.111,.29,STEEL)
		tube(tubes,head-Vector3.UP*1.52,.028,1.36,RAIL,0.,PI*.5)
		var seat := SWING+Vector3(.79*side,.452,0)
		piece(seat,Vector3(.478,.054,.206),"3e423e")
		for pin: float in [-.216,.216]:
			var hook := seat+Vector3.RIGHT*pin
			tube(tubes,hook+Vector3.UP*1.978,.078,.083,PAINT,PI*.5)
			tube(tubes,hook+Vector3.UP*.97,.011,1.94,STEEL)
			tube(tubes,hook+Vector3.UP*.34,.02,.654,PAINT)
			tube(tubes,hook,.029,.096,STEEL)

# 공원 흙길과 차도 사이 약 10 cm의 턱을 낮춘다. 점자블록은 길 쪽 평면에 놓인다.
const ENTRY := Rect2(-5.27,-17.03,2.08,1.87)
static func threshold(z: float) -> float:
	return lerpf(2.752,2.677,(z-ENTRY.position.y)/ENTRY.size.y)

func entrance() -> void:
	var axis := Vector3(0,(threshold(ENTRY.end.y)-threshold(ENTRY.position.y))/ENTRY.size.y,1.)
	var frame := Basis(Vector3.RIGHT,Vector3.UP,axis)
	for row in 4:
		var z := ENTRY.position.y+ENTRY.size.y*(row+.5)/4.
		for col in 4:
			var x := ENTRY.position.x+ENTRY.size.x*(col+.5)/4.
			piece(Vector3(x,threshold(z)-.11,z),Vector3(.516,.22,.464),"a89d88" if (col+row)%3 else "a09581",frame)
	for x: float in [ENTRY.position.x-.081,ENTRY.end.x+.081]:
		var z := ENTRY.get_center().y
		piece(Vector3(x,threshold(z)-.074,z),Vector3(.154,.186,ENTRY.size.y),"867e70",frame)
	# 아스팔트 절단면과 흙 사이의 작은 턱. 진입판 양쪽은 낮은 연석으로 받친다.
	for row: Vector3 in [Vector3(-7.59,-5.425,2.756),Vector3(-3.035,3.83,2.754)]:
		var count := ceili((row.y-row.x)/.72)
		var length := (row.y-row.x)/count
		for i in count:
			piece(Vector3(row.x+length*(i+.5),row.z-.121,-16.93),Vector3(length-.005,.252,.17),"867e70")
