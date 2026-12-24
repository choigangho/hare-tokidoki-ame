class_name HareRooms extends Node3D
## 실내 드나들기. 밖에 있을 때는 실내 모형이 하나도 없다.
const Walk := preload("res://player/Walk.gd")
# 방 기준틀의 원점과 x 쪽, 드나드는 문들: 밖에 서는 자리와 닿는 거리, 안에 서는 자리와 바라보는 쪽(방 좌표).
# 밖이 아니라 다른 방으로 이어지는 문은 to 에 방과 그 방의 문 번호를 적는다.
const PLACES := {
	science={origin=Vector3(230.821,34.3,-211.700),along=Vector3(.27319,0,.96196),gates=[
		{to=["stairs",1],enter=Vector3(-.15,0,7.95),face=Vector3(1,0,-.12)},
	]},
	# 1층 현관과 4층 방화문
	stairs={origin=Vector3(230.821,24.06,-211.700),along=Vector3(.27319,0,.96196),gates=[
		{at=Vector3(230.6,23.94,-217.22),reach=1.3,enter=Vector3(-5.05,-.12,.72),face=Vector3(.02,0,1)},
		{to=["science",0],enter=Vector3(-1.45,10.24,7.9),face=Vector3(-1,0,-.1)},
	]},
	# 앞문은 육교 계단 쪽, 뒷문은 큰길 쪽 골함석 문
	kiriya={origin=Vector3(261.22,3.50,-83.70),along=Vector3(.52867,0,.84883),gates=[
		{at=Vector3(263.95,3.45,-80.81),reach=.95,enter=Vector3(3.9,0,.62),face=Vector3(-.15,0,1)},
		{at=Vector3(254.55,3.11,-74.02),reach=.95,enter=Vector3(4.55,0,9.05),face=Vector3(-.1,0,-1)},
	]},
	# 목욕탕 뒤채 동쪽 박공의 낮은 철문. 바깥 모양은 BoilerDoor.gd
	boiler={origin=Vector3(178.813,15.99,-103.782),along=Vector3(.30759,0,.95152),gates=[
		{at=Vector3(180.03,18.86,-102.27),reach=.8,enter=Vector3(1.81,2.9,.45),face=Vector3(0,0,1)},
		{to=["backstairs",0],enter=Vector3(2.36,0,.5),face=Vector3(0,0,1)},
	]},
	# 보일러실 뒷문에서 아래 길로 내려가는 계단
	backstairs={origin=Vector3(180.878,7.06,-85.137),along=Vector3(-.9661,0,.2584),gates=[
		{to=["boiler",1],enter=Vector3(.74,8.95,18.95),face=Vector3(0,0,-1)},
		{at=Vector3(180.42,7.05,-84.33),reach=.75,enter=Vector3(.62,0,.55),face=Vector3(0,0,1)},
	]},
	# 돌담 위 빈집. 툇마루의 트인 자리와 부엌문
	akiya={origin=Vector3(27.44,30.7,-108.33),along=Vector3(-.8111,0,-.5849),gates=[
		{at=Vector3(26.4,30.7,-108.6),reach=1.0,enter=Vector3(1.8,.42,.45),face=Vector3(0,0,1)},
		{at=Vector3(20.8,30.7,-112.9),reach=.9,enter=Vector3(8.73,0,.45),face=Vector3(0,0,1)},
	]},
	# 학교 밑 통로 옆 앞마당의 유리문
	gym={origin=Vector3(245.085,18.85,-178.399),along=Vector3(.9660,0,-.2585),gates=[
		{at=Vector3(245.12,18.70,-170.95),reach=1.0,enter=Vector3(-1.89,-.15,8.95),face=Vector3(0,0,1)},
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
# 미리 준비한 재질. 놓으면 셰이더를 다시 준비해야 하므로 계속 들고 있는다.
var kept: Array[Material] = []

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
	add_child(preload("res://world/rooms/BoilerDoor.gd").lower())
	warm_up()

## 방 재질을 눈에 안 보이는 크기로 몇 장 그려 셰이더를 미리 준비한다. 처음 들어갈 때 멈추지 않게 한다.
func warm_up() -> void:
	var cards: Array[MeshInstance3D] = []
	for key: String in ["wood","pane","tube0"]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO,Vector3(0,.0004,0),Vector3(.0004,0,0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
		arrays[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
		arrays[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
		var mesh := ArrayMesh.new()
		# 방 모형(glTF)과 꼭짓점 형식이 같아야 같은 셰이더를 쓴다.
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},HareRoom.FORMAT)
		var mat := HareRoom.material(key)
		mesh.surface_set_material(0,mat)
		kept.append(mat)
		var card := MeshInstance3D.new()
		card.mesh = mesh
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.position = Vector3(0,0,-.5)
		town.camera.add_child(card)
		cards.append(card)
	# 햇살 줄기와 먼지, 김도 처음 그릴 때 멈추지 않게 한다
	var beam := HareBeam.new()
	beam.build({at=[0,0,-.5],u=[.0004,0,0],v=[0,.0004,0],way=[0,0,.0004],dust=1})
	beam.shine(Vector3.ONE*.02)
	town.camera.add_child(beam)
	kept.append_array(beam.skins)
	var steam := ShaderMaterial.new()
	steam.shader = HareRoom.STEAM
	kept.append(steam)
	var puff := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.0004,.0004)
	puff.mesh = sheet
	puff.material_override = steam
	puff.position = Vector3(0,0,-.5)
	town.camera.add_child(puff)
	cards.append(puff)
	for i in 4:
		await get_tree().process_frame
	beam.queue_free()
	for card in cards:
		if is_instance_valid(card):
			card.queue_free()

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
	outer_shell(false)
	room.set_air(town.sky.indoors())
	# 화면 전체에 씌우는 그늘 판은 실내의 구운 빛을 다시 어둡게 한다.
	outside_mask = town.camera.cull_mask
	town.camera.cull_mask &= ~HareCover.SCREEN
	# 창이 모두 젖빛인 방은 밖이 안 보이므로 마을을 아예 그리지 않는다. 겹쳐 선 바깥 건물의 벽과 지붕도 함께 빠진다.
	if room.facts.get("closed",false):
		town.camera.cull_mask = HareRoom.INSIDE
	return true

# 방 모형이 바깥 모습까지 갖춘 집은 들어가 있는 동안 바깥 모형을 숨긴다. facts 의 shell 이 그 노드 이름이다.
func outer_shell(shown: bool) -> void:
	# 방만 놓고 하는 검사에는 바깥 집이 없다.
	if room.facts.has("shell") and town.has_node(NodePath(room.facts.shell)):
		var house := town.get_node(NodePath(room.facts.shell))
		for part: Node3D in house.shell:
			part.visible = shown

func drop_room() -> void:
	if room:
		outer_shell(true)
		room.queue_free()
		room = null
		town.camera.cull_mask = outside_mask
	place = ""

func shade(alpha: float) -> void:
	veil.show()
	var tween := create_tween()
	tween.tween_property(veil,"modulate:a",alpha,.28)
	await tween.finished
	veil.visible = alpha>0.

# 화면을 어둡게 하는 동안 다음 방을 읽어 둔다.
func darken(key: String) -> void:
	var fade := {}
	var dim := func() -> void:
		await shade(1.)
		fade.done = true
	dim.call()
	await HareRoom.prepare(key,get_tree())
	while not fade.has("done"):
		await get_tree().process_frame

func enter(key: String,index := 0) -> void:
	busy = true
	veil.modulate.a = 0.
	await darken(key)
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
	var gate: Dictionary = PLACES[place].gates[index]
	if gate.has("to"):
		await darken(gate.to[0])
		drop_room()
		if load_room(gate.to[0]):
			var next: Dictionary = PLACES[gate.to[0]].gates[gate.to[1]]
			stand(next.enter,next.face)
		busy = false
		await shade(0.)
		return
	await shade(1.)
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
	walker.foot_y = room.position.y+floor_at(Vector2(at.x,at.z),at.y)
	var spot := room.transform*at
	walker.eye = Vector3(spot.x,walker.foot_y+Walk.EYE,spot.z)
	walker.speed = Vector2.ZERO
	town.previous_eye = walker.eye
	town.camera.position = walker.eye
	town.camera.rotation = Basis.looking_at(room.basis*face).get_euler()
	room.look_from(walker.eye)

func local_eye() -> Vector3:
	return room.transform.affine_inverse()*town.walker.eye

# 그 자리의 바닥 높이. 여러 층이 겹친 방에서는 지금 발 높이에서 한 단 안쪽으로 오를 수 있는 가장 높은 바닥이다.
func floor_at(flat: Vector2,foot := foot_in()) -> float:
	if room.facts.has("floors"):
		var best := -INF
		for r: Array in room.facts.floors:
			if r[4]<=foot+STEP and r[4]>best and flat.x>=r[0] and flat.x<=r[2] and flat.y>=r[1] and flat.y<=r[3]:
				best = r[4]
		return best
	if not room.facts.has("step"):
		return 0.
	var s: Array = room.facts.step
	return float(s[4]) if flat.x>s[0] and flat.x<s[2] and flat.y>s[1] and flat.y<s[3] else 0.

func foot_in() -> float:
	return town.walker.foot_y-room.position.y

func blocked(flat: Vector2) -> bool:
	var foot := foot_in()
	for list: Array in [room.facts.solids,room.facts.walls,[room.facts.door] if room.door and not room.opened else []]:
		for r: Array in list:
			# 뒤에 높이를 적은 것은 그 층에서만 막는다.
			if r.size()>4 and (foot+STEP>r[5] or foot+1.6<r[4]):
				continue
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
				if not gates[i].has("at"):
					continue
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
		if absf(foot_in()-enter_at.y)<.6 and flat.distance_to(Vector2(enter_at.x,enter_at.z))<.8 and ahead.dot(doors[i].face)<.2:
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
	if room.air!=town.sky.indoors():
		room.set_air(town.sky.indoors())
	room.look_from(town.camera.global_position)
