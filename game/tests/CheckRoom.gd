extends SceneTree
## 실내 걷기 검사. 문에서 걸어 들어가 갈 자리마다 닿는지, 가구를 뚫지 않는지, 나온 뒤 아무것도 남지 않는지 본다.
## --headless --script res://tests/CheckRoom.gd
const Walk := preload("res://player/Walk.gd")

# 마을 대신 실내가 쓰는 것만 갖춘 자리
class Stand extends Node3D:
	var camera := Camera3D.new()
	var walker := Walk.new()
	var previous_eye := Vector3.ZERO
	# 실내는 하늘 번호만 묻는다. 트리에 넣지 않아 스스로 움직이지 않는다.
	var sky := HareSky.new()

	func _exit_tree() -> void:
		sky.free()

var town := Stand.new()
var rooms := HareRooms.new()
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,text: String) -> void:
	print("[room] ","통과 " if ok else "실패 ",text)
	failed += int(not ok)

# 길을 찾을 넓이. 10cm 칸으로 적는다.
var region := Rect2i(-80,-2,240,97)

# 격자에서 길을 찾아 실제 걷기 함수로 따라간다.
func path(from: Vector2,to: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = region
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
	# 재질을 미리 준비하는 조각이 치워진 뒤부터 센다.
	for i in 8:
		await process_frame
	await school()
	await kiriya()
	await gym()
	await boiler()
	await akiya()
	town.free()
	quit(1 if failed else 0)

# 바깥 문 앞에 세우고 그 문으로 들어간다.
func come(key: String,index: int,label: String) -> void:
	var gate: Dictionary = HareRooms.PLACES[key].gates[index]
	town.walker.eye = gate.at+Vector3(0,Walk.EYE,0)
	town.walker.foot_y = gate.at.y
	check(rooms.action()==["enter",key,index],label+" 앞에서 들어가기")
	var start := Time.get_ticks_msec()
	await rooms.enter(key,index)
	check(rooms.inside() and rooms.action().is_empty(),"방 만들기 %d ms(가림막 포함)" % (Time.get_ticks_msec()-start))

# 방 안에서 그 문을 보고 나간다.
func go(index: int,before: int,label: String) -> void:
	var gate: Dictionary = HareRooms.PLACES[rooms.place].gates[index]
	rooms.stand(Vector3(flat().x,rooms.foot_in(),flat().y),-(gate.face as Vector3))
	check(rooms.action()==["leave",index],label+"에서 나가기")
	await rooms.leave(index)
	await process_frame
	check(not rooms.inside() and get_node_count()==before and town.walker.eye==gate.at+Vector3(0,Walk.EYE,0),"나오면 실내 노드 0개, "+label+" 밖에 섬")

# 모든 방향으로 밀어 밖으로 새지 않는지 본다.
func push(spots: Array[Vector2],bounds: Rect2,height := 0.) -> void:
	var leaked := false
	for spot in spots:
		for i in 16:
			rooms.stand(Vector3(spot.x,height,spot.y),Vector3(1,0,0))
			for k in 240:
				rooms.move(Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16.),1./60.)
			leaked = leaked or not bounds.has_point(flat())
	check(not leaked,"벽 밖으로 새지 않음")

# 현관에서 신발장을 지나 4층까지 올라 지학실에 갔다가 되돌아 나온다.
func school() -> void:
	var before := get_node_count()
	await come("stairs",0,"학교 현관")
	var porch := flat()
	walk(Vector2(-6.8,2.6),"안쪽 신발장")
	walk(Vector2(-4.7,3.6),"발판")
	walk(Vector2(-4.7,4.6),"마루")
	walk(Vector2(-6.4,7.4),"안내판 앞")
	for floor_index in 3:
		walk(Vector2(-1.,4.7),"%d층 계단 앞" % (floor_index+1))
		walk(Vector2(-1.,1.9),"오르는 중")
		walk(Vector2(-1.,.75),"%d층 위 계단참" % (floor_index+1))
		walk(Vector2(-2.7,.75),"돌아서기")
		walk(Vector2(-2.7,4.8),"%d층" % (floor_index+2))
		check(absf(rooms.foot_in()-[3.04,6.64,10.24][floor_index])<.01,"%d층 마루 높이 %.2f" % [floor_index+2,rooms.foot_in()])
		walk(Vector2(-5.2,2.9),"%d층 창가" % (floor_index+2))
	push([Vector2(-5.2,2.9),Vector2(-1.2,5.0),Vector2(-3.,6.),Vector2(-1.5,7.9)],Rect2(-7.9,0,7.8,9.05),10.24)
	check(absf(rooms.foot_in()-10.24)<.01,"4층 난간을 넘지 않음")
	walk(Vector2(-1.45,7.9),"4층 방화문")
	var gate: Dictionary = HareRooms.PLACES.stairs.gates[1]
	rooms.stand(Vector3(flat().x,10.24,flat().y),-(gate.face as Vector3))
	check(rooms.action()==["leave",1],"방화문으로 지학실 복도에 가기")
	await rooms.leave(1)
	check(rooms.place=="science" and rooms.action().is_empty(),"지학실 복도에 섬")
	science()
	rooms.stand(Vector3(flat().x,0,flat().y),Vector3(-1,0,0))
	check(rooms.action()==["leave",0],"방화문으로 계단에 가기")
	await rooms.leave(0)
	check(rooms.place=="stairs" and absf(rooms.foot_in()-10.24)<.01,"4층 계단 홀에 섬")
	for floor_index in [2,1,0]:
		walk(Vector2(-2.7,4.7),"내려가는 계단 앞")
		walk(Vector2(-2.7,.75),"계단참")
		walk(Vector2(-1.,.75),"돌아서기")
		walk(Vector2(-1.,4.8),"%d층" % (floor_index+1))
	walk(porch,"현관문")
	await go(0,before,"현관문")

func science() -> void:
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
	check(rooms.action()==["door"],"준비실 문 열기")
	rooms.room.slide_door(true,true)
	walk(Vector2(12.4,4.4),"준비실")
	walk(Vector2(13.7,2.1),"인화 작업대")
	walk(Vector2(10.7,5.7),"다시 지학실")
	walk(Vector2(.9,6.4),"다시 뒷문")
	walk(Vector2(14.2,7.9),"복도 끝")
	walk(home,"방화문")
	push([Vector2(2.1,.5),Vector2(10.5,1.2),Vector2(12.4,4.4),Vector2(14.2,7.9),Vector2(.9,6.4)],Rect2(-.8,0,15.9,9.))
	walk(home,"다시 방화문")

func kiriya() -> void:
	var before := get_node_count()
	# 이야기처럼 뒷문으로 들어가 앞문으로 나간다.
	await come("kiriya",1,"霧屋 뒷문")
	var store := flat()
	walk(Vector2(3.6,7.0),"볶는 기계 앞")
	walk(Vector2(4.2,5.5),"가게로 가는 통로")
	walk(Vector2(3.75,2.75),"장부 앞")
	walk(Vector2(5.0,3.6),"필름 냉장고 앞")
	walk(Vector2(1.95,3.0),"카운터 안쪽")
	walk(Vector2(3.9,.62),"앞문")
	push([Vector2(3.9,.62),Vector2(5.0,3.6),Vector2(1.95,3.0),Vector2(4.2,5.5),store],Rect2(.8,0,5.2,9.5))
	rooms.stand(Vector3(store.x,0,store.y),Vector3(0,0,-1))
	walk(Vector2(3.9,.62),"다시 앞문")
	await go(0,before,"앞문")
	await come("kiriya",0,"霧屋 앞문")
	walk(store,"앞문에서 뒷문까지")
	await go(1,before,"뒷문")

# 앞마당 유리문으로 들어가 경기장을 돌고 창고까지 본 뒤 나온다.
func gym() -> void:
	region = Rect2i(-38,-2,295,188)
	var before := get_node_count()
	await come("gym",0,"체육관 유리문")
	var porch := flat()
	check(absf(rooms.foot_in()+.15)<.01,"신 신는 바닥 높이 %.2f" % rooms.foot_in())
	walk(Vector2(-1.0,10.0),"우산 통 앞")
	walk(Vector2(-1.6,12.2),"게시판 앞")
	walk(Vector2(1.2,12.),"경기장")
	walk(Vector2(12.65,9.1),"가운데")
	walk(Vector2(24.6,8.2),"비상문")
	walk(Vector2(15.6,15.6),"식탁 앞")
	walk(Vector2(.8,14.9),"창고 앞")
	walk(Vector2(-1.4,15.8),"창고 안")
	push([Vector2(-1.4,15.8),Vector2(12.65,9.1),Vector2(24.6,8.2),Vector2(1.2,3.),porch],Rect2(-3.5,0,28.8,18.25))
	rooms.stand(Vector3(-1.4,0,15.8),Vector3(1,0,0))
	walk(porch,"다시 유리문")
	await go(0,before,"유리문")

# 뒤채 박공의 철문으로 들어가 뒷문, 뒷계단, 아래 길까지 나갔다가 되돌아 올라온다.
func boiler() -> void:
	region = Rect2i(-2,-2,42,58)
	var before := get_node_count()
	await come("boiler",0,"보일러실 철문")
	check(absf(rooms.foot_in()-2.9)<.01,"위 참 높이 %.2f" % rooms.foot_in())
	push([Vector2(1.81,.45)],Rect2(1.1,0,2.7,5.4),2.9)
	rooms.stand(Vector3(1.81,2.9,.45),Vector3(0,0,1))
	walk(Vector2(3.31,.5),"계단 위")
	walk(Vector2(3.31,4.45),"계단 아래")
	check(absf(rooms.foot_in())<.01,"바닥 높이 %.2f" % rooms.foot_in())
	walk(Vector2(1.7,3.55),"가마 앞")
	walk(Vector2(2.36,.6),"뒷문 앞")
	push([Vector2(2.36,.6),Vector2(1.7,3.55)],Rect2(0,0,3.75,5.4))
	rooms.stand(Vector3(2.36,0,.6),Vector3(0,0,-1))
	check(rooms.action()==["leave",1],"뒷문으로 뒷계단에 가기")
	await rooms.leave(1)
	check(rooms.place=="backstairs" and absf(rooms.foot_in()-8.95)<.01,"뒷계단 위 참에 섬")
	region = Rect2i(-2,-2,20,200)
	backstairs()
	await go(1,before,"아래 길 철문")
	await come("backstairs",1,"아래 길 철문")
	walk(Vector2(.60,6.9),"첫 계단참")
	walk(Vector2(.60,12.5),"둘째 계단참")
	walk(Vector2(.60,18.9),"다시 위 참")
	rooms.stand(Vector3(flat().x,8.95,flat().y),Vector3(0,0,1))
	check(rooms.action()==["leave",0],"위 문으로 보일러실에 가기")
	await rooms.leave(0)
	check(rooms.place=="boiler" and absf(rooms.foot_in())<.01,"보일러실 뒷문 앞에 섬")
	region = Rect2i(-2,-2,42,58)
	walk(Vector2(3.31,4.45),"다시 계단 아래")
	walk(Vector2(3.31,3.95),"첫 단")
	walk(Vector2(3.31,.5),"다시 계단 위")
	walk(Vector2(1.81,.45),"위 문")
	check(absf(rooms.foot_in()-2.9)<.01,"위 참으로 돌아옴")
	await go(0,before,"철문")

# 위 참에서 아래 문까지 한 단씩 내려간다.
func backstairs() -> void:
	push([Vector2(.6,18.9)],Rect2(0,0,1.36,19.5),8.95)
	rooms.stand(Vector3(.6,8.95,18.9),Vector3(0,0,-1))
	walk(Vector2(.60,12.5),"둘째 계단참")
	check(absf(rooms.foot_in()-5.907)<.01,"둘째 계단참 높이 %.2f" % rooms.foot_in())
	walk(Vector2(.60,6.9),"첫 계단참")
	check(absf(rooms.foot_in()-3.043)<.01,"첫 계단참 높이 %.2f" % rooms.foot_in())
	walk(Vector2(.62,.55),"아래 문 앞")
	check(absf(rooms.foot_in())<.01,"아래 바닥 높이 %.2f" % rooms.foot_in())
	push([Vector2(.6,.55)],Rect2(0,0,1.36,19.5))
	rooms.stand(Vector3(.62,0,.55),Vector3(0,0,-1))

# 빈집: 덧문이 떨어진 툇마루로 들어가 두 방을 지나 부엌문으로 나간다.
func akiya() -> void:
	region = Rect2i(-2,-2,104,58)
	var before := get_node_count()
	await come("akiya",0,"빈집 툇마루")
	check(absf(rooms.foot_in()-.42)<.01,"툇마루 높이 %.2f" % rooms.foot_in())
	walk(Vector2(5.0,.55),"툇마루 끝")
	walk(Vector2(1.8,2.6),"여덟 장 방")
	walk(Vector2(5.0,2.7),"여섯 장 방")
	walk(Vector2(7.6,2.8),"부엌 흙바닥")
	check(absf(rooms.foot_in())<.01,"부엌 바닥 높이 %.2f" % rooms.foot_in())
	push([Vector2(7.6,2.8),Vector2(8.73,.6)],Rect2(-.2,-.1,10.2,5.5))
	push([Vector2(1.8,2.6),Vector2(5.0,.55)],Rect2(-.2,-.1,10.2,5.5),.46)
	rooms.stand(Vector3(7.6,0,2.8),Vector3(0,0,-1))
	walk(Vector2(8.73,.5),"부엌문")
	await go(1,before,"부엌문")
	await come("akiya",1,"빈집 부엌문")
	walk(Vector2(1.8,.45),"부엌에서 툇마루까지")
	await go(0,before,"툇마루")
