extends SceneTree
## Godot --path v12 --script res://Bench12.gd (실제 화면, 가져오기·셰이더 준비 시간 제외)
const Town := preload("res://Town12.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := Town.new()
	root.add_child(scene)
	scene.preview = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name() == "headless" or not is_instance_valid(scene.get_node_or_null("Districts")):
		push_error("[town12] 전체 마을과 그래픽 화면이 필요합니다")
		quit(1)
		return
	print("[town12] 화면 ",root.size, " / ",RenderingServer.get_video_adapter_name())
	var views := [0,3,5,6,7,8,9,10,11,12,13,14,15]
	if "--summit" in OS.get_cmdline_user_args():
		views = [16,17,18,19]
	if "--north-garden" in OS.get_cmdline_user_args():
		views = [20,21,22,23,24]
	if "--overlook" in OS.get_cmdline_user_args():
		views = [7,25,26]
	for i: int in views:
		if i==25 or i==26:
			# 마루에 서 있는 7번과 구분해 착석이 끝난 두 자리의 실제 화각을 쓴다.
			scene.camera.position = Town.Overlook.REST if i==25 else Town.Overlook.LEMON_REST
			scene.camera.look_at(Town.Overlook.SEA if i==25 else Town.Overlook.HARBOR)
			scene.camera.fov = scene.walking_fov*.84
		elif i>=20:
			var feet: Vector2 = [Vector2(313.6,-321.17),Vector2(323.14,-317.13),Vector2(353.4,-303.26),
				Vector2(343.51,-301.6),Vector2(321.52,-319.69)][i-20]
			var target: Vector3 = [Vector3(313,-1,-311),Vector3(320,1.4,-320),Vector3(346,-1,-302.5),
				Vector3(344,3.4,-304),Vector3(323.14,-1.47,-317.13)][i-20]
			var floor_y := scene.walker.height_at(feet)
			if not is_finite(floor_y):
				push_error("[town12] 북쪽 밭길 보행면 누락")
				quit(1)
				return
			scene.camera.position = Vector3(feet.x,floor_y+scene.walker.EYE,feet.y)
			scene.camera.look_at(target+Vector3.UP*floor_y)
		elif i>=16:
			# 정상 층계참, 첫 굽이, 수국 옆 나무 그늘, 임도 쪽 숲.
			var feet: Vector2 = [Vector2(74.3,-254.12),Vector2(75.375,-252.625),
				Vector2(71.625,-202),Vector2(75,-255)][i-16]
			var target: Vector3 = [Vector3(75,-5.2,-233),Vector3(83.375,-4.5,-233.625),
				Vector3(79.625,-4.5,-183),Vector3(73,3,-261)][i-16]
			var floor_y := scene.walker.height_at(feet)
			if not is_finite(floor_y):
				push_error("[town12] 정상 시점 보행면 누락")
				quit(1)
				return
			scene.camera.position = Vector3(feet.x,floor_y+1.56,feet.y)
			scene.camera.look_at(target+Vector3.UP*floor_y)
		elif i == 15:
			var dock := scene.walker.hill.get_node("Quay") as Node3D
			scene.camera.position = dock.to_global(Vector3(-15,scene.walker.EYE,14))
			scene.camera.look_at(dock.to_global(Vector3(-47,1,38)))
		elif i == 14:
			var base := scene.walker.height_at(Vector2(265,-67))
			if not is_finite(base):
				push_error("[town12] 측정 시점 %d 보행면 누락"%i)
				quit(1)
				return
			scene.camera.position = Vector3(265,base+scene.walker.EYE,-67)
			scene.camera.look_at(Vector3(266.5,4.36,-66))
		elif i == 13:
			var dock := scene.walker.hill.get_node("Quay") as Node3D
			scene.camera.position = dock.to_global(Vector3(0,scene.walker.EYE,14.65))
			scene.camera.look_at(dock.to_global(Vector3(2.4,-.93,17.93)))
		elif i == 12:
			var base := scene.walker.height_at(Vector2(263.5,-85.875))
			if not is_finite(base):
				push_error("[town12] 측정 시점 %d 보행면 누락"%i)
				quit(1)
				return
			scene.camera.position = Vector3(263.5,base+scene.walker.EYE,-85.875)
			scene.camera.look_at(Vector3(262.48,5.4,-81.68))
		elif i == 11:
			var base := scene.walker.height_at(Vector2(242,-141))
			if not is_finite(base):
				push_error("[town12] 측정 시점 %d 보행면 누락"%i)
				quit(1)
				return
			scene.camera.position = Vector3(242,base+scene.walker.EYE,-141)
			scene.camera.look_at(Vector3(243,11.7,-130))
		elif i == 10:
			scene.camera.position = Vector3(241,14.72+scene.walker.EYE,-154)
			scene.camera.look_at(Vector3(241,20.4,-164))
		elif i == 9:
			scene.camera.position = Vector3(239,26.0+scene.walker.EYE,-226)
			scene.camera.look_at(Vector3(228,29,-216))
		elif i == 8:
			scene.camera.position = Vector3(293,25.21+scene.walker.EYE,-215)
			scene.camera.look_at(Vector3(286,27.7,-231))
		elif i == 7:
			scene.camera.position = Vector3(94,69.11,-174.875)
			scene.camera.look_at(Vector3(105,46,-75))
		elif i == 6:
			scene.camera.position = Vector3(194,15,-62)
			scene.camera.look_at(Vector3(153,8,-87))
		else:
			scene.show_view(i)
		for warmup in range(18):
			await RenderingServer.frame_post_draw
		var times: Array[float] = []
		var start := Time.get_ticks_usec()
		var prev := start
		for frame in range(90):
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append(float(now-prev)/1000.0)
			prev = now
		times.sort()
		var fps := times.size()*1e6/float(prev-start)
		print("[town12] 시점 %d 평균 %.1f fps, 95백분위 %.1f ms, 그리기 %d, 기본 도형 %d" % [i,fps,times[85],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
