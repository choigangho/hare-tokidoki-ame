extends SceneTree
# 자판을 실제로 눌러 가게에 걸어 들어갔다가 되돌아 나온다. python3 tools/pixel/shoot.py walk 가게이름
# 가게 파일의 const WALK := [Vector2(세계 x, z), …] 를 차례로 밟는다. 첫 점은 거리, 마지막 점은 다시 거리.
func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

# 영상 길(FILM)이 사람이 설 수 없는 곳, 곧 책장이나 벽 속을 지나는지 미리 본다. 카메라는 막히지 않으므로 여기서만 드러난다.
func path(town: Control,shop: Node3D,title: String) -> int:
	var own: Dictionary = shop.get_script().get_script_constant_map().get("FILM",{})
	if own.is_empty():
		return 0
	var film = load("res://pixel/Film.gd").new()
	var gap: float = shop.gap
	shop.gap = 1.
	shop.near = true
	var from := -1.
	var bad := 0
	for i in int(own.take[-1][0]*15.)+1:
		var t := i/15.
		film.place(town,own.take,t)
		var out: bool = not town.open(town.eye.position)
		if out and from<0.:
			from = t
		if from>=0. and not out:
			if t-from>.25:
				print("BAD %s 영상 길이 막힌 곳을 지난다 %.1f~%.1f초"%[title,from,t])
				bad += 1
			from = -1.
	shop.gap = gap
	return bad

func _init() -> void:
	var town = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	var bad := 0
	for title: String in OS.get_cmdline_user_args():
		var shop = town.shop_of(title)
		var way: Array = shop.get_script().get_script_constant_map().get("WALK",[]) if shop else []
		if way.is_empty():
			print("BAD %s: 가게나 WALK 가 없다"%title)
			bad += 1
			continue
		bad += path(town,shop,title)
		town.eye.position = Vector3(way[0].x,1.6,way[0].y)
		var widest := 0.
		for to: Vector2 in way.slice(1):
			var n := 0
			key(true)
			while n<700:       # 문이 열리기를 기다리는 시간까지 넉넉히
				var d := to-Vector2(town.eye.position.x,town.eye.position.z)
				if d.length()<.12:
					break
				town.turn = Vector2(atan2(-d.x,-d.y),0.)
				widest = maxf(widest,shop.gap)
				n += 1
				await process_frame
			key(false)
			bad += int(n>=700)
			print("%s %s  %.2f %.2f %.2f  문 %.2f"%["ok " if n<700 else "BAD",title,town.eye.position.x,town.eye.position.y,town.eye.position.z,shop.gap])
		for i in 300:
			await process_frame
		var shut: bool = widest>.9 and shop.gap<.01
		bad += int(not shut)
		print("%s %s 문이 열렸다 닫힘 %.2f>%.2f"%["ok " if shut else "BAD",title,widest,shop.gap])
	print("걸린 곳 ",bad)
	quit(mini(bad,1))
