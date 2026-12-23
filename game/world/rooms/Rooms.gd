class_name HareRooms extends Node3D
## 실내 드나들기. 밖에 있을 때는 실내 모형이 하나도 없다.
const Walk := preload("res://player/Walk.gd")
# 문 앞 자리(밖), 방 기준틀의 원점과 칠판 쪽 방향, 들어섰을 때 자리와 바라보는 쪽(방 좌표)
const PLACES := {
	science={gate=Vector3(229.54,23.94,-217.22),reach=1.7,origin=Vector3(230.821,34.3,-211.700),south=Vector3(.27319,0,.96196),enter=Vector3(-.15,0,7.95),face=Vector3(1,0,-.12)},
}
const RADIUS := .21
const STEP := .3
const ANGLES := [0.,.4,-.4,.8,-.8,1.2,-1.2]
var town: Node3D
var room: HareRoom
var place := ""
var busy := false
var veil: ColorRect
var back_eye := Vector3.ZERO
var back_foot := 0.
var back_turn := Vector3.ZERO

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
	var x: Vector3 = p.south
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
	town.camera.cull_mask &= ~HareCover.SCREEN
	# 가는 창살과 가구 모서리가 가까이 있어 방 안에서만 가장자리를 더 곱게 그린다.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	return true

func drop_room() -> void:
	if room:
		room.queue_free()
		room = null
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	place = ""
	town.camera.cull_mask |= HareCover.SCREEN

func shade(alpha: float) -> void:
	veil.show()
	var tween := create_tween()
	tween.tween_property(veil,"modulate:a",alpha,.28)
	await tween.finished
	veil.visible = alpha>0.

func enter(key: String) -> void:
	busy = true
	veil.modulate.a = 0.
	await shade(1.)
	if load_room(key):
		var walker: Walk = town.walker
		back_eye = walker.eye
		back_foot = walker.foot_y
		back_turn = town.camera.rotation
		stand(PLACES[key].enter,PLACES[key].face)
		# 셰이더와 그림이 준비될 때까지 어둡게 둔다.
		for i in 3:
			await get_tree().process_frame
	busy = false
	await shade(0.)

func leave() -> void:
	busy = true
	veil.modulate.a = 0.
	await shade(1.)
	drop_room()
	var walker: Walk = town.walker
	walker.eye = back_eye
	walker.foot_y = back_foot
	walker.speed = Vector2.ZERO
	town.previous_eye = back_eye
	# 나올 때는 들어간 문을 등진다.
	town.camera.rotation = Vector3(0,back_turn.y+PI,0)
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
	var s: Array = room.facts.step
	return float(s[4]) if flat.x>s[0] and flat.x<s[2] and flat.y>s[1] and flat.y<s[3] else 0.

func blocked(flat: Vector2) -> bool:
	for list: Array in [room.facts.solids,room.facts.walls,[] if room.opened else [room.facts.door]]:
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

# 지금 E 로 할 수 있는 일
func action() -> String:
	if busy:
		return ""
	var walker: Walk = town.walker
	if not room:
		for key: String in PLACES:
			var gate: Vector3 = PLACES[key].gate
			if absf(walker.foot_y-gate.y)<.6 and Vector2(walker.eye.x-gate.x,walker.eye.z-gate.z).length()<PLACES[key].reach:
				return "enter:"+key
		return ""
	var here := local_eye()
	var ahead: Vector3 = room.basis.inverse()*-town.camera.global_basis.z
	if here.x<.15 and here.z>room.facts.deep and ahead.x<.2:
		return "leave"
	var d: Array = room.facts.door
	if Vector2(here.x-d[2],here.z-(d[1]+d[3])*.5).length()<1.35 and ahead.x*signf(d[2]-here.x)>.25:
		return "door"
	if here.x<2.6 and here.x>1. and here.z>room.facts.deep-1. and here.z<room.facts.deep and ahead.z>.55:
		return "light"
	if here.x>room.facts.prep[0] and here.z>4.2 and here.z<room.facts.deep and ahead.x<-.55:
		return "dark"
	return ""

func use() -> bool:
	var what := action()
	if what=="":
		return busy or inside()
	if what.begins_with("enter:"):
		enter(what.trim_prefix("enter:"))
	elif what=="leave":
		leave()
	elif what=="door":
		room.slide_door(not room.opened)
	elif what=="light":
		room.lights = not room.lights
		room.refresh()
	elif what=="dark":
		room.dark_lamp = not room.dark_lamp
		room.refresh()
	return true

func _process(_delta: float) -> void:
	if not room:
		return
	if room.air!=town.air_index:
		room.set_air(town.air_index)
	room.look_from(town.camera.global_position)
