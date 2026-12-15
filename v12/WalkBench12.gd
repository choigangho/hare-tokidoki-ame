extends SceneTree
## Godot --path v12 --script res://WalkBench12.gd -- --districts
## 키 입력만 고정하고 실제 물리 갱신과 그리기 사이에 멈춰 보이는 프레임을 센다.
class WalkTown extends "res://Town12.gd":
	var drive := Vector3.ZERO
	func walk_direction() -> Vector3:
		return drive

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var town := WalkTown.new()
	root.add_child(town)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name()=="headless" or not town.has_node("Districts"):
		push_error("[town12] 전체 마을과 그래픽 화면이 필요합니다")
		quit(1)
		return
	print("[town12] ",root.size," / ",RenderingServer.get_video_adapter_name()," / 물리 ",Engine.physics_ticks_per_second," Hz")
	var failed := false
	for row: Array in [
			["건널목 방향",Vector2(164.46,-55.1),Vector2(183.95,-67.32),.0],
			["수국 산책로",Vector2(137.9,-5.),Vector2(142.8,-9.76),-.12],
			["해협 계단 오르막",Vector2(135.684,-66.413),Vector2(130.101,-63.871),.54],
			["해협 계단 내리막",Vector2(123.126,-73.367),Vector2(121.495,-68.939),-.53],
			["기와 골목 오르막",Vector2(109.64,-88.64),Vector2(105.77,-93.26),.55],
			["기와 골목 내리막",Vector2(102.46,-97.52),Vector2(105.88,-93.11),-.52],
			["능선 돌계단",Vector2(96.94,-100.34),Vector2(91.38,-105.65),.28],
			["지하도 계단",Vector2(88.6,-20.85),Vector2(88.6,-12.85),-.39]]:
		var start: Vector2 = row[1]
		var along := start.direction_to(row[2])
		var direction := Vector3(along.x,0,along.y)
		var walker := town.walker
		town.reset()
		walker.foot_y = walker.height_at(start)
		if not is_finite(walker.foot_y):
			push_error("[town12] 측정 시작점 보행면 누락 "+str(start))
			quit(1)
			return
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.y)
		town.camera.position = walker.eye
		town.camera.look_at(walker.eye+direction+Vector3.UP*float(row[3]))
		for i in 24:
			await RenderingServer.frame_post_draw
		town.drive = direction
		for i in 15:
			await physics_frame
		await RenderingServer.frame_post_draw
		var first := town.camera.position
		var previous := first
		var last := Time.get_ticks_usec()
		var begin := last
		var times: Array[float] = []
		var distances: Array[float] = []
		var still := 0
		var train := walker.railway.cars[0]
		var car_at := train.position
		var train_still := 0
		var train_frames := 0
		while (town.camera.position-first).dot(direction)<4.6 and last-begin<5000000:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var step := (town.camera.position-previous).dot(direction)
			if step<.0001:
				still += 1
			if train.visible:
				train_frames += 1
				if car_at.distance_to(train.position)<.0001:
					train_still += 1
			car_at = train.position
			times.append((now-last)*.001)
			distances.append(step*100.)
			previous = town.camera.position
			last = now
		town.drive = Vector3.ZERO
		var travel := (town.camera.position-first).dot(direction)
		times.sort()
		distances.sort()
		var n := times.size()
		var p95 := floori(.95*(n-1))
		print("[town12] %s %.2fm %.1f fps, 95백분위 %.2fms, 정지 %d/%d, 이동 중앙값 %.2fcm 95백분위 %.2fcm" % [row[0],travel,n*1e6/(last-begin),times[p95],still,n,distances[n>>1],distances[p95]])
		if train_frames>0:
			print("[town12] 화면 갱신 사이 열차 위치 반복 %d/%d" % [train_still,train_frames])
		if travel<4.6 or still>n*.1:
			failed = true
	# 앉는 동안과 일어서는 동안에도 실제 화면에 표시된 시점을 검사한다.
	var seat := WalkTown.StationGarden
	var foot := seat.SEAT+seat.FACE*.87
	town.reset()
	town.walker.foot_y = town.walker.height_at(Vector2(foot.x,foot.z))
	town.walker.eye = Vector3(foot.x,town.walker.foot_y+town.walker.EYE,foot.z)
	for i in 4:
		await physics_frame
	for down: bool in [true,false]:
		town.toggle_seat()
		var previous_y := town.camera.position.y
		var previous_fov := town.camera.fov
		var until := Time.get_ticks_msec()+1100
		while Time.get_ticks_msec()<until:
			await RenderingServer.frame_post_draw
			var sign_y := 1. if down else -1.
			if (town.camera.position.y-previous_y)*sign_y>.0001 or (town.camera.fov-previous_fov)*sign_y>.0001:
				push_error("[town12] 벤치 전환 중 시점 역행")
				failed = true
				break
			previous_y = town.camera.position.y
			previous_fov = town.camera.fov
		var expected := seat.REST if down else town.walker.eye
		if town.camera.position.distance_to(expected)>.001 or absf(town.camera.fov-town.walking_fov*(.84 if down else 1.))>.001:
			push_error("[town12] 벤치 전환 후 시점·화각 불일치")
			failed = true
	if not failed:
		print("[town12] 보행과 착석·기립 화면 전환 통과")
	quit(1 if failed else 0)
