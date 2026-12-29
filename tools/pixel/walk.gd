extends SceneTree
# 자판을 실제로 눌러 가게에 걸어 들어갔다가 되돌아 나온다. python3 tools/pixel/shoot.py walk 가게이름
# 가게 파일의 const WALK := [Vector2(세계 x, z), …] 를 차례로 밟는다. 첫 점은 거리, 마지막 점은 다시 거리.
func key(down: bool,code := KEY_W) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

# 영상 길(FILM)이 사람이 설 수 없는 곳, 곧 책장이나 벽 속을 지나는지 미리 본다. 카메라는 막히지 않으므로 여기서만 드러난다.
func path(town: Control,shop: Node3D,title: String) -> int:
	var own: Dictionary = shop.get_script().get_script_constant_map().get("FILM",{})
	if own.is_empty():
		return 0
	var film = load("res://pixel/Film.gd").new()
	var gap: float = shop.gap
	var take: Array = film.moved(own.take,town.drift(shop.get_script()))
	shop.gap = 1.
	shop.near = true
	var from := -1.
	var bad := 0
	for i in int(own.take[-1][0]*15.)+1:
		var t := i/15.
		film.place(town,take,t)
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

# 마을 뼈대의 길(village.json 의 routes). 이름을 주지 않으면 모두
func hills(town: Control) -> int:
	var ways: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/village.json")).routes
	var list := []
	for title: String in ways:
		if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a in ways) and title not in OS.get_cmdline_user_args():
			continue
		for turned: bool in [false,true]:
			if ("go" if turned else "back") in OS.get_cmdline_user_args():      # go 나 back 을 붙이면 한쪽으로만
				continue
			var way: Array = ways[title].duplicate()
			if turned:
				way.reverse()
			list.append([way[0][2]]+way.map(func(p: Array) -> Vector2: return Vector2(p[0],p[1])))
	return await alleys(town,list,true)

# 골목, 육교, 마당(Lanes.gd 의 ROUTES)
func alleys(town: Control,list: Array,quiet := false) -> int:
	var bad := 0
	if quiet:      # 먼 길은 뛰어서
		key(true,KEY_SHIFT)
	for route: Array in list:
		town.eye.position = Vector3(route[1].x,1.6+route[0],route[1].y)
		for to: Vector2 in route.slice(2):
			var n := 0
			var stuck := 0
			key(true)
			while stuck<90:
				var d := to-Vector2(town.eye.position.x,town.eye.position.z)
				if d.length()<(.35 if quiet else .12):
					break
				town.turn = Vector2(atan2(-d.x,-d.y),0.)
				var was: Vector3 = town.eye.position
				await process_frame
				stuck = stuck+1 if town.eye.position.distance_to(was)<.012 else 0
				n += 1
			key(false)
			bad += int(stuck>=90)
			if quiet and stuck<90:
				continue
			print("%s 골목 (%.1f, %.1f) 까지  %.2f %.2f %.2f"%["BAD" if stuck>=90 else "ok ",to.x,to.y,town.eye.position.x,town.eye.position.y,town.eye.position.z])
	return bad

func _init() -> void:
	var town = load("res://pixel/Street.tscn").instantiate()
	root.add_child(town)
	await process_frame
	var bad := 0
	for title: String in OS.get_cmdline_user_args():
		if title.begins_with("--"):
			continue
		if title=="lanes":
			bad += await alleys(town,town.lanes.routes())
			continue
		if title=="homes":      # 진짜로 지은 집(homes/)을 드나든다
			for shop in town.shops:
				if "WAY" in shop:
					var way: Array = shop.WAY
					bad += await alleys(town,[[way[0]+shop.position.y]+way.slice(1).map(func(p: Vector2) -> Vector2:
						var q: Vector3 = shop.to_global(Vector3(p.x,0,p.y))
						return Vector2(q.x,q.z))])
			continue
		if title=="village":
			bad += await hills(town)
			continue
		if title in ["up","west","east","sea","go","back"]:      # village 뒤에 붙여 그 길만
			continue
		var shop = town.shop_of(title)
		var way: Array = shop.get_script().get_script_constant_map().get("WALK",[]) if shop else []
		if way.is_empty():
			print("BAD %s: 가게나 WALK 가 없다"%title)
			bad += 1
			continue
		way = way.map(func(v: Vector2) -> Vector2: return v+Vector2(town.drift(shop.get_script()),0))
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
