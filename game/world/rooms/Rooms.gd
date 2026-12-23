class_name HareRooms extends Node3D
## 실내 드나들기. 밖에 있을 때는 실내 모형이 하나도 없다.
const Walk := preload("res://player/Walk.gd")
# 방 기준틀의 원점과 x 쪽, 드나드는 문들: 밖에 서는 자리와 닿는 거리, 안에 서는 자리와 바라보는 쪽(방 좌표)
const PLACES := {
	science={origin=Vector3(230.821,34.3,-211.700),along=Vector3(.27319,0,.96196),gates=[
		{at=Vector3(230.6,23.94,-217.22),reach=1.3,enter=Vector3(-.15,0,7.95),face=Vector3(1,0,-.12)},
	]},
	# 앞문은 육교 계단 쪽, 뒷문은 큰길 쪽 골함석 문
	kiriya={origin=Vector3(261.22,3.50,-83.70),along=Vector3(.52867,0,.84883),gates=[
		{at=Vector3(263.95,3.45,-80.81),reach=.95,enter=Vector3(3.9,0,.62),face=Vector3(-.15,0,1)},
		{at=Vector3(254.55,3.11,-74.02),reach=.95,enter=Vector3(4.55,0,9.05),face=Vector3(-.1,0,-1)},
	]},
}
const RADIUS := .21
const STEP := .3
const ANGLES := [0.,.4,-.4,.8,-.8,1.2,-1.2]
var town: Node3D
var room: HareRoom
var place := ""
var outside_mask := 0
var busy := false
var veil: ColorRect

func build(target: Node3D) -> void:
	town = target
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	veil = ColorRect.new()
	veil.color = Color(.015,.017,.018,1)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.hide()
	layer.add_child(veil)

func inside() -> bool:
	return room!=null

# 방의 x·z 를 마을 좌표로 옮기는 틀
static func frame(key: String) -> Transform3D:
	var p: Dictionary = PLACES[key]
	var x: Vector3 = p.along
	return Transform3D(Basis(x.normalized(),Vector3.UP,x.cross(Vector3.UP).normalized()),p.origin)

func load_room(key: String) -> bool:
	room = HareRoom.new()
	room.transform = frame(key)
	add_child(room)
	if not room.build(key):
		room.queue_free()
		room = null
		return false
	place = key
	room.set_air(town.air_index)
	# 화면 전체에 씌우는 그늘 판은 실내의 구운 빛을 다시 어둡게 한다.
	outside_mask = town.camera.cull_mask
	town.camera.cull_mask &= ~HareCover.SCREEN
	# 창이 모두 젖빛인 방은 밖이 안 보이므로 마을을 아예 그리지 않는다. 겹쳐 선 바깥 건물의 벽과 지붕도 함께 빠진다.
	if room.facts.get("closed",false):
		town.camera.cull_mask = HareRoom.INSIDE
	# 가는 창살과 가구 모서리가 가까이 있어 방 안에서만 가장자리를 더 곱게 그린다.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	return true

func drop_room() -> void:
	if room:
		room.queue_free()
		room = null
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		town.camera.cull_mask = outside_mask
	place = ""

func shade(alpha: float) -> void:
	veil.show()
	var tween := create_tween()
	tween.tween_property(veil,"modulate:a",alpha,.28)
	await tween.finished
	veil.visible = alpha>0.

func enter(key: String,index := 0) -> void:
	busy = true
	veil.modulate.a = 0.
	await shade(1.)
	if load_room(key):
		var gate: Dictionary = PLACES[key].gates[index]
		stand(gate.enter,gate.face)
		# 셰이더와 그림이 준비될 때까지 어둡게 둔다.
		for i in 3:
			await get_tree().process_frame
	busy = false
	await shade(0.)

## 고른 문으로 나간다. 들어온 문과 달라도 된다.
func leave(index := 0) -> void:
	busy = true
	veil.modulate.a = 0.
	await shade(1.)
	var gate: Dictionary = PLACES[place].gates[index]
	var out: Vector3 = room.basis*-(gate.face as Vector3)
	drop_room()
	var walker: Walk = town.walker
	walker.foot_y = gate.at.y
	walker.eye = gate.at+Vector3(0,Walk.EYE,0)
	walker.speed = Vector2.ZERO
	town.previous_eye = walker.eye
	town.camera.position = walker.eye
	# 문을 등지고 선다.
	town.camera.rotation = Vector3(0,atan2(-out.x,-out.z),0)
	busy = false
	await shade(0.)

## 방 좌표의 자리에 세운다.
func stand(at: Vector3,face: Vector3) -> void:
	var walker: Walk = town.walker
	walker.foot_y = room.position.y+floor_at(Vector2(at.x,at.z))
	var spot := room.transform*at
	walker.eye = Vector3(spot.x,walker.foot_y+Walk.EYE,spot.z)
	walker.speed = Vector2.ZERO
	town.previous_eye = walker.eye
	town.camera.position = walker.eye
	town.camera.rotation = Basis.looking_at(room.basis*face).get_euler()
	room.look_from(walker.eye)

func local_eye() -> Vector3:
	return room.transform.affine_inverse()*town.walker.eye

func floor_at(flat: Vector2) -> float:
	if not room.facts.has("step"):
		return 0.
	var s: Array = room.facts.step
	return float(s[4]) if flat.x>s[0] and flat.x<s[2] and flat.y>s[1] and flat.y<s[3] else 0.

func blocked(flat: Vector2) -> bool:
	for list: Array in [room.facts.solids,room.facts.walls,[room.facts.door] if room.door and not room.opened else []]:
		for r: Array in list:
			var near := Vector2(clampf(flat.x,r[0],r[2]),clampf(flat.y,r[1],r[3]))
			if near.distance_squared_to(flat)<RADIUS*RADIUS:
				return true
	return false

func move(direction: Vector3,dt: float) -> void:
	var walker: Walk = town.walker
	if walker.railway:
		walker.railway.advance(dt,walker.eye)
	if busy:
		direction = Vector3.ZERO
	var way := room.basis.inverse()*direction
	walker.speed = walker.speed.move_toward(Vector2(way.x,way.z)*1.55,dt*12.)
	var here := local_eye()
	var flat := Vector2(here.x,here.z)
	var steps := maxi(1,ceili(walker.speed.length()*dt/.04))
	var advance: Vector2 = walker.speed*(dt/steps)
	if not walker.speed.is_zero_approx():
		for n in steps:
			for turn: float in ANGLES:
				var next := flat+advance.rotated(turn)*cos(turn)
				var height := room.position.y+floor_at(next)
				if blocked(next) or absf(height-walker.foot_y)>STEP:
					continue
				flat = next
				walker.foot_y = height
				break
	var spot := room.transform*Vector3(flat.x,0,flat.y)
	walker.eye = Vector3(spot.x,lerpf(walker.eye.y,walker.foot_y+Walk.EYE,1.-exp(-14.*dt)),spot.z)

# 지금 E 로 할 수 있는 일과 그 번호
func action() -> Array:
	if busy:
		return []
	var walker: Walk = town.walker
	if not room:
		for key: String in PLACES:
			var gates: Array = PLACES[key].gates
			for i in gates.size():
				var at: Vector3 = gates[i].at
				if absf(walker.foot_y-at.y)<.6 and Vector2(walker.eye.x-at.x,walker.eye.z-at.z).length()<gates[i].reach:
					return ["enter",key,i]
		return []
	var here := local_eye()
	var flat := Vector2(here.x,here.z)
	var ahead: Vector3 = room.basis.inverse()*-town.camera.global_basis.z
	var doors: Array = PLACES[place].gates
	for i in doors.size():
		var enter_at: Vector3 = doors[i].enter
		if flat.distance_to(Vector2(enter_at.x,enter_at.z))<.8 and ahead.dot(doors[i].face)<.2:
			return ["leave",i]
	for s: Array in room.facts.switches:
		var way := Vector2(s[3],s[4])
		var to := Vector2(s[0],s[1])-flat
		# 바라보는 쪽을 적지 않은 것(여닫는 문)은 그 자리를 보고 있으면 된다.
		if way==Vector2.ZERO:
			way = to.normalized()
		if to.length()<s[2] and Vector2(ahead.x,ahead.z).dot(way)>.5:
			return [s[5]]
	return []

func use() -> bool:
	var what := action()
	if what.is_empty():
		return busy or inside()
	match what[0]:
		"enter":
			enter(what[1],what[2])
		"leave":
			leave(what[1])
		"door":
			room.slide_door(not room.opened)
		"light":
			room.lights = not room.lights
			room.refresh()
		"dark":
			room.dark_lamp = not room.dark_lamp
			room.refresh()
	return true

func _process(_delta: float) -> void:
	if not room:
		return
	if room.air!=town.air_index:
		room.set_air(town.air_index)
	room.look_from(town.camera.global_position)
