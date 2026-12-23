extends SceneTree
## 실내 걷기 검사. 문에서 걸어 들어가 갈 자리마다 닿는지, 가구를 뚫지 않는지, 나온 뒤 아무것도 남지 않는지 본다.
## --headless --script res://tests/CheckRoom.gd
const Walk := preload("res://player/Walk.gd")

# 마을 대신 실내가 쓰는 것만 갖춘 자리
class Stand extends Node3D:
	var camera := Camera3D.new()
	var walker := Walk.new()
	var previous_eye := Vector3.ZERO
	var air_index := 0

var town := Stand.new()
var rooms := HareRooms.new()
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,text: String) -> void:
	print("[room] ","통과 " if ok else "실패 ",text)
	failed += int(not ok)

# 격자에서 길을 찾아 실제 걷기 함수로 따라간다.
func path(from: Vector2,to: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-10,-2,170,95)
	grid.cell_size = Vector2(.1,.1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			grid.set_point_solid(Vector2i(x,y),rooms.blocked(Vector2(x,y)*.1))
	return grid.get_point_path(Vector2i((from*10).round()),Vector2i((to*10).round()))

func flat() -> Vector2:
	var p := rooms.local_eye()
	return Vector2(p.x,p.z)

func walk(to: Vector2,label: String) -> void:
	var points := path(flat(),to)
	var steps := 0
	for p in points:
		while flat().distance_to(p)>.09 and steps<4000:
			var way := (p-flat()).normalized()
			rooms.move(rooms.room.basis*Vector3(way.x,0,way.y),1./60.)
			steps += 1
			if rooms.blocked(flat()):
				check(false,label+" 가구 속으로 들어감 "+str(flat()))
				return
	var foot: float = town.walker.foot_y-rooms.room.position.y
	check(not points.is_empty() and flat().distance_to(to)<.2 and absf(foot-rooms.floor_at(flat()))<.001,label+" %.1f초 발 %.2f" % [steps/60.,foot])

func run() -> void:
	root.add_child(town)
	town.add_child(town.camera)
	town.add_child(rooms)
	rooms.build(town)
	var before := get_node_count()
	var gate: Vector3 = HareRooms.PLACES.science.gate
	town.walker.eye = gate+Vector3(0,Walk.EYE,0)
	town.walker.foot_y = gate.y
	check(rooms.action()=="enter:science","현관 앞에서 들어가기")
	var start := Time.get_ticks_msec()
	await rooms.enter("science")
	check(rooms.inside(),"방 만들기 %d ms(가림막 포함)" % (Time.get_ticks_msec()-start))
	var home := flat()
	walk(Vector2(.9,6.4),"뒷문")
	walk(Vector2(1.6,2.2),"사진부 자리")
	walk(Vector2(2.1,.5),"시오리의 창가")
	walk(Vector2(4.6,3.3),"실험대 사이")
	walk(Vector2(10.5,1.2),"교단")
	walk(Vector2(10.7,5.7),"준비실 문 앞")
	var blocked := path(flat(),Vector2(12.4,4.4)).is_empty()
	check(blocked,"닫힌 준비실 문은 막힘")
	town.camera.global_basis = Basis.looking_at(rooms.room.basis*Vector3(1,0,0))
	check(rooms.action()=="door","준비실 문 열기")
	rooms.room.slide_door(true,true)
	walk(Vector2(12.4,4.4),"준비실")
	walk(Vector2(13.7,2.1),"인화 작업대")
	walk(Vector2(10.7,5.7),"다시 지학실")
	walk(Vector2(.9,6.4),"다시 뒷문")
	walk(Vector2(14.2,7.9),"복도 끝")
	walk(home,"방화문")
	# 모든 방향으로 밀어 밖으로 새지 않는지 본다.
	var leaked := false
	for spot: Vector2 in [Vector2(2.1,.5),Vector2(10.5,1.2),Vector2(12.4,4.4),Vector2(14.2,7.9),Vector2(.9,6.4)]:
		for i in 16:
			rooms.stand(Vector3(spot.x,0,spot.y),Vector3(1,0,0))
			for k in 240:
				rooms.move(Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16.),1./60.)
			var p := flat()
			leaked = leaked or p.x< -.8 or p.x>15.1 or p.y<0. or p.y>9.
	check(not leaked,"벽 밖으로 새지 않음")
	rooms.stand(Vector3(home.x,0,home.y),Vector3(-1,0,0))
	check(rooms.action()=="leave","방화문에서 나가기")
	await rooms.leave()
	await process_frame
	check(not rooms.inside() and get_node_count()==before and town.walker.eye==gate+Vector3(0,Walk.EYE,0),"나오면 실내 노드 0개, 들어간 자리로 돌아옴")
	quit(1 if failed else 0)
