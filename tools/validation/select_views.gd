extends SceneTree
## 본편 측량 카메라 중 요청한 시점만 별도 폴더에 저장한다.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path():
		push_error("새 출력 폴더의 절대 경로와 시점 이름이 필요합니다.")
		quit(2)
		return
	var folder := args[0]
	var village = load("res://main.tscn").instantiate()
	root.add_child(village)
	village.reviewing = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	village.cam.fov = 90.
	var views := {}
	for row in village.east.views(village) + village.west_views():
		views[row[3]] = [row[0], row[1], row[2], -25]
	for row in village.VIEWS:
		var point: Vector2 = village.at(row[1], row[2])
		for h in [45, 225, 315]:
			views["N%d_%03d" % [row[0], h]] = [point, h, village.floor_at(point, row[3]), -25]
	for h in range(0, 360, 45):
		for p in [-25, 0]:
			if p == 0 or h in [45, 315]:
				views["F6_%03d_%d" % [h, p]] = [village.foot, h, village.level, p]
	var chosen := {}
	for name in args.slice(1):
		if not views.has(name):
			push_error("등록되지 않은 시점 " + name)
			quit(2)
			return
		chosen[name] = views[name]
	if DirAccess.make_dir_absolute(folder) != OK:
		push_error("상위 폴더가 존재하고 출력 폴더는 새 경로여야 합니다.")
		quit(2)
		return
	# 첫 프레임의 그림자가 다음 프레임과 달라 한 번 더 그린 후 저장한다.
	var first := true
	for name in chosen:
		var shot: Array = chosen[name]
		village.foot = shot[0]
		village.yaw = shot[1]
		village.level = shot[2]
		village.pitch = shot[3]
		village.pose()
		await RenderingServer.frame_post_draw
		if first:
			await RenderingServer.frame_post_draw
			first = false
		var image := root.get_texture().get_image()
		if image == null or image.get_size() != Vector2i(640, 640) or image.save_png(folder.path_join(name + ".png")) != OK:
			push_error("640×640 저장 실패 " + name)
			quit(1)
			return
	print("선택 촬영 %d장" % chosen.size())
	quit()
