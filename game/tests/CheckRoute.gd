extends SceneTree
const Quay := preload("res://world/districts/harbor/Quay.gd")
const Ferry := preload("res://world/districts/harbor/Ferry.gd")
const EastAvenue := preload("res://world/roads/EastAvenue.gd")
const WestAvenue := preload("res://world/roads/WestAvenue.gd")
const Avenue := preload("res://world/roads/Avenue.gd")
const Town := preload("res://world/Town.gd")
var town: Town
var failed := false
var max_rise := 0.0

func _initialize() -> void:
	call_deferred("run")

# 교사 밑을 지나는 통로. 머리 위로 건물이 지나가므로 집 안으로 보지 않는다.
func under_school(pos: Vector3) -> bool:
	var foot := pos.y-town.walker.EYE
	return pos.x>240. and pos.x<243.6 and pos.z< -164.5 and pos.z> -178.5 and foot>16. and foot<20.2

func follow(path: PackedVector3Array) -> void:
	for point in path:
		for step in range(1800):
			var eye := town.walker.eye
			var direction := point-eye
			direction.y = 0
			if direction.length() < 0.07:
				break
			town.walker.move(direction.normalized(),1.0/60)
			var pos := town.walker.eye
			max_rise = maxf(max_rise,absf(pos.y-eye.y))
			for idx in range(town.house_polys.size()):
				var shape: PackedVector2Array = town.house_polys[idx]
				if not town.walker.bounds[idx].has_point(Vector2(pos.x,-pos.z)):
					continue
				if Geometry2D.is_point_in_polygon(Vector2(pos.x,-pos.z),shape):
					if under_school(pos):
						continue
					push_error("[town] 주택 진입 " + str(pos)+str(shape))
					failed = true
					return
			if step == 1799:
				push_error("[town] 이동 막힘 %s → %s" % [eye,point])
				failed = true
				return

# 모습을 껐다 켜도(F8, 켤 때 한 번) 고른 날씨와 그 흐름이 그대로여야 한다.
func check_weather() -> void:
	for kind: String in HareWeather.KINDS:
		town.set_weather(kind)
		town.weather.since = 61.
		for turn in 2:
			town.toggle_look()
			if town.weather.kind!=kind or town.weather.since<61. or town.air_index!=HareWeather.KINDS[kind].air:
				push_error("[town] 모습을 바꾸자 날씨가 바뀜 %s → %s" % [kind,town.weather.kind])
				failed = true
	town.set_weather("clear")

func run() -> void:
	town = Town.new()
	root.add_child(town)
	check_weather()
	check_wash_approach()
	if town.walker.hill:
		check_orchard_trail()
		check_rain_row()
	town.walker.reset()
	check_camera_motion()
	var route := PackedVector3Array([town.walker.spawn, Vector3(164.46,3.75,-55.1),Vector3(183.95,3.8,-67.32)])
	var crossing := PackedVector3Array([Vector3(191.6,3.62,-56.76),Vector3(196.89,3.23,-49.45)])
	follow(route)
	follow(crossing)
	crossing.reverse()
	follow(crossing)
	var alley := PackedVector3Array([route[-1],Vector3(186.4,3.91,-69),Vector3(186.5,4.01,-72.55)])
	alley.append_array(town.line)
	alley.append(Vector3(179.92,7.05,-83.71))
	follow(alley)
	if absf(town.walker.eye.y-8.61) > 0.1:
		push_error("[town] 현관 높이 불일치")
		failed = true
	alley.reverse()
	route.reverse()
	follow(alley)
	follow(route)
	if "--districts" in OS.get_cmdline_user_args():
		var path := ProjectSettings.globalize_path("res://generated/routes.json")
		if not FileAccess.file_exists(path) or town.walker.heightmap.is_empty():
			push_error("[town] 보행면과 검사 경로가 필요합니다")
			quit(1)
			return
		var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var errors := failed
		failed = false
		check_kites()
		check_cats()
		check_birds()
		check_swarm()
		check_voices()
		check_ferry()
		check_tug()
		check_train()
		check_corner()
		check_stair_porch()
		check_upper_entry()
		check_bindery()
		check_lane_porches()
		check_ridge_decks()
		check_shrine_rise()
		check_bridge()
		check_school_fence()
		check_bath_path()
		follow_three_lines(HareBath.Lane.chimney_route(),.135)
		follow_three_lines(HareBath.Lane.rear_route(),.125)
		follow_three_lines(HareBath.Lane.centerline(),.14)
		follow_three_lines(HareBath.Lane.stair_route(),.052)
		follow_three_lines(HareBath.Lane.lower_route(),.154)
		if not HareBath.Lane.edges_hold(town.walker):
			failed = true
		if not failed:
			print("[town] 목욕탕 굴뚝 뒤 N214 및 N208 돌계단 세 줄 왕복·경계·발 높이 통과")
		check_sweets_bend()
		check_bath_junction()
		check_west_park()
		check_rail_shade()
		check_chime_lane()
		check_park_stop()
		check_stone_court()
		check_quay_rise()
		check_music_window()
		check_view_junction()
		check_stone_lane()
		check_port_pass()
		check_port_terrace()
		check_harbor_turn()
		check_harbor_door()
		check_harbor_yard()
		check_port_steps()
		check_port_road()
		check_port_fork()
		check_eaves_walk()
		check_coffee_slope()
		check_boat_window()
		check_west_landing()
		check_west_verge()
		check_west_bend()
		check_east_branch("upper_bend","삼거리 위 지붕길","bend_walk",74,36,
			PackedVector2Array([Vector2(29.44,-99.51),Vector2(30.05,-100.34)]))
		check_bay_stairs()
		check_bay_lane()
		check_print_row()
		check_tide_cafe()
		check_bath_corner()
		check_rail_landing()
		check_inn_steps()
		check_tile_pass()
		check_ridge_link()
		check_west_descent_fork()
		check_west_loop()
		check_north_rest()
		check_east_branch("LN040","서쪽 항구 굽이부터 대숲 갈림길까지","descent",69,28,PackedVector2Array(),2)
		check_lemon_bend()
		check_piano_foot()
		check_east_branch("piano_lane","피아노 교실 옆 77단과 윗집 돌담길","walk",79,77,
			PackedVector2Array([Vector2(-5.43,-24),Vector2(-5.86,-30),Vector2(-6.32,-34.9)]),3)
		check_east_branch("port_link","항구 내리막에서 피아노 골목까지","walk",18,14,
			PackedVector2Array([Vector2(16.19,-59.93),Vector2(13.36,-56.99),Vector2(12.69,-56.79)]),2)
		check_grove()
		check_car_park()
		check_grove_steps()
		check_garden_turn()
		check_west_court()
		check_school_garden()
		check_playground()
		check_school_wash()
		check_hill()
		check_ridge()
		check_stone_ridge()
		check_stone_goods()
		check_bamboo_turn()
		check_empty_house()
		check_west_fork()
		check_upper_entries()
		check_west_avenue()
		check_park_approach()
		check_west_rise()
		check_underpass()
		check_station_garden()
		check_station_loop(routes["CHIKA"])
		check_avenue()
		check_avenue_shops()
		check_back_lane()
		check_east_avenue()
		check_rail_walk()
		check_sando()
		check_upper_lane()
		check_shrine_east()
		check_tea_lane()
		check_hill_end()
		# [구역 E01]
		check_stair_parking()
		check_street_goods()
		check_mouth_goods()
		check_mid_goods()
		check_east_goods()
		check_rear_goods()
		check_bridge_goods()
		check_ridge_goods()
		check_shop_backs()
		# [구역 E02]
		# [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
		check_school_road()
		# [구역 E11]
		check_shrine_corner()
		check_corner_east()
		# [구역 E14]
		check_east_street()
		# [구역 E15]
		check_plaza_front()
		# [구역 E25]
		# [구역 E35]
		check_shrine_fork()
		# [구역 E42]
		check_shrine_west()
		# [구역 끝]
		check_school_steps()
		check_tile_path()
		check_repair_shop()
		check_citrus_loop()
		check_sail_row()
		check_sail_lane()
		check_white_hall()
		check_tree_lane()
		check_bank_stairs(routes["BANK_ENTRY"])
		check_studio()
		check_studio_street()
		check_paper_toys()
		check_station_cases()
		check_kiriya()
		check_camera_lane()
		check_market()
		check_lane_shore()
		check_trackside()
		check_track_shops()
		check_port_windows()
		check_fish()
		check_loop(routes.get("HARBOR_LOOP",[]))
		check_lane_mouth()
		check_quay()
		check_port_stop()
		check_quay_seats()
		check_east_landing()
		check_market_pier()
		check_market_walk()
		check_market_fork()
		check_track_garden()
		check_market_pass()
		check_market_store()
		check_net_lane()
		check_entries()
		check_door_paths(routes.get("shop_steps",{}))
		check_garage_row()
		check_park_row()
		check_park_corner()
		check_step_corner()
		check_stoops(routes.get("stoops",[]))
		check_shrine()
		check_gym()
		check_side_gym()
		check_stationery()
		check_east_bridges()
		check_east_steps()
		check_east_climb()
		check_needle_lane()
		check_east_spur()
		check_twin_porch()
		check_north_loop()
		check_thread_row()
		check_school_line()
		check_ridge_forks()
		check_bank_entry()
		check_school_pass()
		check_hydrangea_stairs()
		check_fan_landing()
		check_school_landing()
		check_school_bridge()
		check_school_fork()
		check_lookout()
		check_roof_lane()
		errors = errors or failed
		for name: String in ["RIKKYO","GAKKO_ST","SHOTEN","CHIKA","B2371","B2372","HARBOR_VIEW","HARBOR_SHORT","NORTH_RIDGE","JINJA","HALL","STORE","GAKKO_ENTRY","GYM","LN094","QUAY"]:
			town.walker.reset()
			failed = false
			if not routes.has(name) or routes[name].size()<2:
				push_error("[town] 경로 없음 "+name)
				errors = true
				continue
			var points := PackedVector3Array()
			for xy: Array in routes[name]:
				points.append(Vector3(xy[0],0,-xy[1]))
			if name == "QUAY":
				# 돌 화단과 볼라드 사이를 지나 본통 어귀로 들어선다.
				for k in points.size():
					if points[k].is_equal_approx(Vector3(264,0,-68.5)):
						# 골목 어귀 기둥과 자전거의 동쪽으로 돌아 들어간다.
						points[k] = Vector3(264.8,0,-68.6)
						points.insert(k,Vector3(263.2,0,-70.4))
						points.insert(k,Vector3(246,0,-70.3))
						points.insert(k,Vector3(241.4,0,-68.7))
						break
			if name == "HALL":
				points.append(Vector3(262.27,0,-215.07))
			if name == "STORE":
				points.append(Vector3(281.28,0,-211.55))
			if name == "RIKKYO":
				var bridge := town.walker.bridge
				for location: Vector3 in [Vector3(bridge.length+3.6,0,1.55), Vector3(bridge.length+7.4,0,1.55),
						Vector3(bridge.length+bridge.END+2.6,0,1.55), Vector3(bridge.length+bridge.END+2.6,0,bridge.SHIFT),
						Vector3(bridge.length+bridge.LAND_B,0,bridge.SHIFT), Vector3(bridge.length+bridge.START,0,0), Vector3(17.2,0,1.2), Vector3(14.45,0,2.4), Vector3(11.7,0,1.2), Vector3(-1,0,0)]:
					points.append(bridge.to_global(location))
				# 육교 앞 차 막이 고리의 서쪽 틈으로 나온다.
				points.append(Vector3(249.04,0,-113.63))
				points.append(Vector3(245,0,-118))
				points.append(Vector3(239,0,-126.68))
			follow(points)
			if name in ["HARBOR_VIEW","HARBOR_SHORT"] and not failed:
				check_overlook()
			if name == "GAKKO_ENTRY" and (absf(town.walker.foot_y-23.94)>.01 or Vector2(town.walker.eye.x,-town.walker.eye.z).distance_to(Vector2(230.38,217.47))>.55):
				push_error("[town] 학교 현관 앞 타일에 도달하지 못함")
				failed = true
			if name=="NORTH_RIDGE" and (absf(town.walker.foot_y-100.43)>.31 or Vector2(town.walker.eye.x,-town.walker.eye.z).distance_to(Vector2(75.41,253.12))>.8):
				push_error("[town] 북서쪽 고갯길 정상에 도달하지 못함")
				failed = true
			if name=="NORTH_RIDGE" and not failed:
				check_north_turn(points[-1])
			if name=="LN094":
				check_rail_lane()
				# 계단 위에서 끝내지 않고 윗길의 첫 굽이까지 걸어 본다.
				for at: Vector3 in [Vector3(204.53,0,-108.16),Vector3(203.27,0,-112.21),Vector3(200.3,0,-120.15),Vector3(196.32,0,-119.52),Vector3(196.4,0,-118.34)]:
					points.append(at)
				if not failed:
					follow(points.slice(points.size()-5))
					if absf(town.walker.foot_y-18.508)>.012 or is_finite(town.walker.height_at(Vector2(196.4,-117.92))):
						push_error("[town] 목욕탕 현관 문턱 또는 문 경계 오류")
						failed = true
					if not failed:
						check_press()
			if name=="QUAY":
				var here := Vector2(town.walker.eye.x,-town.walker.eye.z)
				if here.distance_to(Vector2(288.31,1.803))>.34 or absf(town.walker.foot_y-2.32)>.012:
					push_error("[town] 상점길에서 바닷가 난간까지 닿지 않음")
					failed = true
			if name == "GYM" and (town.walker.foot_y<18.0 or town.walker.foot_y>18.72 or town.walker.eye.x<243.5):
				push_error("[town] 체육관 앞마당에 도달하지 못함")
				failed = true
			if name == "JINJA" and (town.walker.foot_y < 25.89 or points[-1].distance_to(Vector3(288.84,0,-225.66)) > 1.0):
				push_error("[town] 윗마당 돌길에 도달하지 못함")
				failed = true
			if (name == "HALL" and town.walker.foot_y < 26.26) or (name == "STORE" and town.walker.foot_y < 25.72):
				push_error("[town] 신사 부속 건물 문턱에 도달하지 못함 "+name)
				failed = true
			if name == "RIKKYO" and town.walker.foot_y<10.0:
				push_error("[town] 육교를 지나 학교 쪽 오르막에 도달하지 못함")
				failed = true
			if not failed:
				points.reverse()
				follow(points)
			print("[town] ",name, " 왕복 ", "실패" if failed else "통과")
			errors = errors or failed
		failed = errors
	# 경로의 시작점에 이미 표고가 있으면 시점에 높이를 두 번 더하지 않도록 확인한다.
	if max_rise>.3:
		push_error("[town] 한 프레임에 시점이 30 cm 넘게 이동함")
		failed = true
	print("[town] 건널목·계단 왕복 ", "실패" if failed else "통과", " 최대 프레임 높이 변화 ",max_rise)
	quit(1 if failed else 0)

# 전망길의 세 방향을 각기 다른 순서로 이어서 걸어 본다.
func check_fan_landing() -> void:
	var entry := PackedVector3Array([Vector3(123.28,0,-174.20),Vector3(122.92,0,-176.18),
		Vector3(122.87,0,-177.31),Vector3(123.04,0,-178.22)])
	var west := PackedVector3Array([Vector3(121.60,0,-178.16),Vector3(119.40,0,-177.29)])
	var east := PackedVector3Array([Vector3(124.73,0,-179.34),Vector3(127.62,0,-181.25)])
	check_three_arms(entry,west,east,"LN134·LN087·LN036 전망길")

func check_school_landing() -> void:
	var school := PackedVector3Array([Vector3(159,0,-216.625),Vector3(159.25,0,-212.75),
		Vector3(159.58,0,-210.4),Vector3(159.55,0,-208.6),Vector3(159.85,0,-207.2),Vector3(160.25,0,-206.125)])
	var west := PackedVector3Array([Vector3(159.25,0,-205.125),Vector3(156,0,-204.625)])
	var port := PackedVector3Array([Vector3(160.75,0,-205.375),Vector3(162,0,-204.25)])
	check_three_arms(school,west,port,"LN120·LN036·LN023 학교 위")
	if failed:
		return
	# 두 갈래가 만나는 N060에서 가로등을 가로지르지 않고 양쪽으로 지난다.
	const Landing := preload("res://world/districts/west/SchoolLanding.gd")
	# 전봇대는 둥근 턱 밖이라 턱과 돌계단 옆 바위가 막는지 본다.
	var edge := [Landing.CURB[3],Landing.ROCK_SIDE[1]].map(func(p: Vector2) -> Vector3: return Vector3(p.x,41.2,-p.y))
	for foot: Vector3 in [Landing.LAMP,Landing.BOARD]+edge:
		if not town.walker.hill.blocked(Vector2(foot.x,foot.z),foot.y):
			push_error("[town] 학교 위 가로등과 안내판 경계 누락 "+str(foot))
			failed = true
			return
	follow_three_lines(school+west,.145)
	if failed:
		return
	# N060. 계단의 널담을 지나 다리에서 꺾어 윗문까지 왕복한다.
	follow_three_lines(PackedVector3Array([Vector3(162.55,0,-204.79),Vector3(163.08,0,-205.12),
		Vector3(163.48,0,-205.43),Vector3(163.48,0,-206.83)]),.095)
	if failed:
		return
	for point: Vector2 in [Vector2(163.48,-205.67),Vector2(163.48,-206.83)]:
		if absf(town.walker.height_at(point)-39.81)>.015:
			push_error("[town] B1967 다리 높이 누락")
			failed = true
			return
	for point: Vector2 in [Vector2(163.01,-206.83),Vector2(164.015,-205.38),Vector2(163.49,-207.69)]:
		if not town.walker.hill.blocked(point,39.81):
			push_error("[town] B1967 윗문 다리 높이와 난간 확인")
			failed = true
			return
	# N061에서 촬영한 세 단 위 긴 참. 양 끝과 양옆에서 같은 디딤 높이인지 본다.
	for at: Vector2 in [Vector2(157.55,-204.72),Vector2(158.27,-204.82),Vector2(157.85,-205.23),Vector2(158.,-204.33)]:
		var level := town.walker.height_at(at)
		if not is_finite(level) or absf(level-41.704)>.025:
			push_error("[town] 전망 계단 참 단차 "+str(at)+" "+str(level))
			failed = true
			return
	# N067. 두 참의 앞뒤와 양옆에서 발이 한 단 위아래로 튀지 않아야 한다.
	for foot: Vector3 in [Vector3(167.20,34.38,-195.11),Vector3(167.46,34.38,-194.38),
			Vector3(166.94,34.38,-194.62),Vector3(167.74,34.38,-194.89),
			Vector3(166.05,35.38,-197.56),Vector3(166.27,35.38,-197.16),
			Vector3(165.85,35.38,-197.20),Vector3(166.47,35.38,-197.52)]:
		var h := town.walker.height_at(Vector2(foot.x,foot.z))
		if not is_finite(h) or absf(h-foot.y)>.025:
			push_error("[town] 학교 널담 옆 계단참 단차 %s %s"%[foot,h])
			failed = true
			return
	# N067 널담 안쪽부터 위 삼거리까지 양쪽 손잡이와 단 높이를 확인한다.
	var stairs := PackedVector3Array([Vector3(167.94,0,-192.36),Vector3(167.89,0,-193.37),
		Vector3(167.13,0,-195.4),Vector3(166.21,0,-197.22),Vector3(164.75,0,-199.73),
		Vector3(162.51,0,-203.29),Vector3(161.19,0,-205.31),Vector3(160.75,0,-205.375)])
	follow_three_lines(stairs,.16)
	for p: Vector3 in [Vector3(167.68,34.38,-195.62),Vector3(165.82,34.38,-195.19),
			Vector3(168.47,34.38,-195.21),Vector3(169.21,33.88,-193.18),Vector3(167.24,35.21,-197.41),
			Vector3(169.26,33.62,-192.11),Vector3(168.905,33.31,-191.82)]:
		if not town.walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 학교 윗계단 널담 경계 누락 "+str(p))
			failed = true
			return

func check_school_bridge() -> void:
	var walker := town.walker
	var path := PackedVector3Array([Vector3(177.75,0,-230.75),Vector3(177,0,-230.12),
		Vector3(175.875,0,-229.875),Vector3(173.5,0,-229.75),Vector3(172.5,0,-229.125),
		Vector3(171.5,0,-229.125),Vector3(170.5,0,-228.75),Vector3(170.25,0,-228.125),
		Vector3(170.25,0,-227.81)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	for i in range(10):
		var x := 171.1+i*.58
		if not walker.hill.blocked(Vector2(x,-228.47-(x-171.01)*.175),39.64-(x-171.01)*.08):
			push_error("[town] 학교 위 비탈 난간 누락 x=%s"%x)
			failed = true
			return
	if absf(walker.foot_y-39.74)>.015 or not walker.hill.blocked(Vector2(169.84,-227.61),39.74):
		push_error("[town] B1989 위층 현관 다리와 옆 난간 확인")
		failed = true
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 학교 위 B1989 현관 다리 왕복과 난간 통과")

func check_school_fork() -> void:
	var school := PackedVector3Array([Vector3(182.65,0,-232.17),Vector3(185.4,0,-235.4),
		Vector3(188.5,0,-238.875),Vector3(191.375,0,-242.75),Vector3(192.45,0,-243.77)])
	var upper := PackedVector3Array([Vector3(192.26,0,-245.4),Vector3(191.47,0,-246.34),
		Vector3(190.59,0,-247.59)])
	var lower := PackedVector3Array([Vector3(193.42,0,-244.58),Vector3(194.37,0,-245.05),
		Vector3(196.12,0,-246.1)])
	check_three_arms(school,upper,lower,"LN121·LN135·LN141 지붕 옆")

func check_thread_row() -> void:
	var shop := town.walker.hill.thread_row
	for point: Vector2 in [Vector2(5.61,.4),Vector2(10.42,.45),Vector2(4.82,1.56),
			Vector2(6.44,3.09),Vector2(12.19,2.57),Vector2(.63,2.2)]:
		var p := shop.to_global(Vector3(point.x,0.,point.y))
		var at := Vector2(p.x,p.z)
		if is_finite(town.walker.height_at(at)) and not town.walker.hill.blocked(at,p.y):
			push_error("[town] 실가게 진열창·화분·난간 통과 "+str(point))
			failed = true
			return
	for side in 2:
		var count := 6 if side==0 else 4
		for i in count+1:
			var p := shop.to_global(Vector3(-.06 if side==0 else 12.88,0.,1.63+(i+.5)*.298))
			var h := town.walker.height_at(Vector2(p.x,p.z))
			if not is_finite(h) or absf(h-lerpf(32.855,32.016 if side==0 else 32.173,float(i)/count))>.003:
				push_error("[town] 상점 골목 디딤면 "+str([side,i,h]))
				failed = true
				return
	for d: float in [0.,-.16,.16]:
		var loop := PackedVector3Array()
		for pt: Vector2 in [Vector2(-2.69,4.08),Vector2(-1.15,4.077+d),Vector2(-.06+d,4.077+d),
				Vector2(-.06+d,1.014+d),Vector2(12.88+d,1.014+d),Vector2(12.88+d,3.414+d),
				Vector2(11.46+d,3.36+d),Vector2(11.44+d,2.43+d),Vector2(1.49+d,2.43+d),
				Vector2(1.45+d,4.02+d),Vector2(-1.17,4.077+d),Vector2(-2.69,4.08)]:
			var pos := shop.to_global(Vector3(pt.x,0.,pt.y))
			var at := Vector2(pos.x,pos.z)
			if not is_finite(town.walker.height_at(at)) or shop.blocked(at):
				push_error("[town] 실가게 골목 폭 "+str([pt,at]))
				failed = true
				return
			loop.append(pos)
		lookout_round_trip(loop)
		if failed:
			return
	print("[town] LN065 실가게 두 계단·윗마루·아래 골목 세 줄 순환 왕복 통과")

func check_north_rest() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var walker := town.walker
	var trail: Array = []
	for record: Dictionary in records:
		if record.lane=="north_rest" and record.rails.size()==2:
			trail = record.trail
	if trail.size()!=105:
		push_error("[town] 북쪽 정자 산길 누락")
		failed = true
		return
	for offset: float in [0.,-.24,.24]:
		var path := PackedVector3Array([Vector3(.96,0,-197.17),Vector3(-.79,0,-196.32)])
		for i in trail.size():
			var row: Array = trail[i]
			var a: Array = trail[maxi(i-1,0)]
			var b: Array = trail[mini(i+1,trail.size()-1)]
			var d := Vector2(b[0]-a[0],a[1]-b[1]).normalized().orthogonal()*offset
			var p := Vector2(row[0],-row[1])+d
			var h := walker.height_at(p)
			if not is_finite(h) or absf(h-row[2])>.35:
				push_error("[town] 정자 산길 높이 "+str([i,h]))
				failed = true
				return
			path.append(Vector3(p.x,0,p.y))
		lookout_round_trip(path)
		if failed:
			return
	var seat := Town.NorthRest
	for side: float in [0.,-1.,1.]:
		var entry := PackedVector3Array([Vector3(-7.65,0,-288.55),Vector3(-9.96,0,-288.55),
			seat.BASE+Vector3(1.29,0,side*1.17),seat.BASE+Vector3(1.06,0,side*1.34),
			seat.BASE+Vector3(-.76,0,side*1.34),seat.CENTER+Vector3.LEFT*1.12])
		if side==0.:
			entry.resize(2)
			entry.append(seat.CENTER+Vector3.RIGHT*.83)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(entry[0].x,entry[0].z))
		walker.eye = entry[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(entry)
		if failed:
			return
		town.toggle_seat()
		for i in 60:
			town._physics_process(1./60.)
		if not town.sitting or town.camera.position.distance_to(seat.REST)>.01:
			push_error("[town] 정자 평상에 앉기 실패")
			failed = true
			return
		town.toggle_seat()
		for i in 60:
			town._physics_process(1./60.)
		for at: Vector3 in [seat.CENTER,seat.BASE+Vector3(1.55,0,1.61 if side>=0. else -1.61),seat.BASE+Vector3(-2.5,0,side*.33)]:
			if not walker.near_obstacle(Vector2(at.x,at.z)):
				push_error("[town] 정자 난간·기둥·평상 경계 "+str(at))
				failed = true
				return
		if town.sitting or town.camera.position.distance_to(walker.eye)>.01:
			push_error("[town] 정자 평상에서 일어서기 실패")
			failed = true
			return
		entry.reverse()
		follow(entry)
		if failed:
			return
	print("[town] 북쪽 산길 세 줄 왕복과 정자 세 방향 접근·착석·일어서기 통과")

func check_west_loop() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var points := PackedVector2Array([Vector2(4.3,-159.61),Vector2(3.12,-160.02),Vector2(2.39,-160.11)])
	for record: Dictionary in records:
		if record.lane!="west_loop":
			continue
		if record.lips.size()!=22 or record.rails.size()!=6:
			push_error("[town] 서쪽 가게 계단·굽이 난간 누락")
			failed = true
			return
		if record.get("lower",[]).size()!=13 or record.get("lower_rail",[]).size()!=14 or record.get("door",[]).size()!=2:
			push_error("[town] 서쪽 아랫길과 대문 누락")
			failed = true
			return
		for row: Array in record.lower_rail:
			if not town.walker.hill.blocked(Vector2(row[0],-row[1]),row[2]):
				push_error("[town] 아랫길 난간 경계 "+str(row))
				failed = true
				return
		for t: float in [.1,.5,.9]:
			var a: Array = record.door[0]
			var b: Array = record.door[1]
			var gate := Vector2(a[0],-a[1]).lerp(Vector2(b[0],-b[1]),t)
			if not town.walker.hill.blocked(gate,45.1):
				push_error("[town] 서쪽 대문 경계 "+str(gate))
				failed = true
				return
		for offset: float in [0.,.31,-.31]:
			var approach := PackedVector3Array()
			for row: Array in record.lower:
				var p := Vector2(row[0],-row[1])+Vector2(-.68,-.74)*offset
				var h := town.walker.height_at(p)
				if not is_finite(h) or absf(h-row[2])>.19:
					push_error("[town] 아랫길 포장 확인 "+str([p,h,row[2]]))
					failed = true
					return
				approach.append(Vector3(p.x,0,p.y))
			lookout_round_trip(approach)
			if failed:
				return
		print("[town] 서쪽 아랫길 세 줄 왕복과 대문·비탈 난간 통과")
		for key: String in ["walk","bend"]:
			for row: Array in record[key]:
				var p := Vector2(row[0],-row[1])
				var h := town.walker.height_at(p)
				# 원자료의 도로 중심선과 포장 삼각형의 보간 높이는 굽이에서 최대 14 cm 차이가 난다.
				var tolerance := .025 if key=="walk" else .15
				if not is_finite(h) or absf(h-row[2])>tolerance:
					push_error("[town] 서쪽 산길 디딤면 확인 "+str([p,h,row[2]]))
					failed = true
					return
				points.append(p)
	if points.size()!=130:
		push_error("[town] 서쪽 산길 누락")
		failed = true
		return
	points.append(Vector2(21.77,-193.49))
	points.append(Vector2(22.99,-195.04))
	for offset: float in [0.,.16,-.16]:
		var line := PackedVector3Array()
		for i in points.size():
			var tangent := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
			var p := points[i]+tangent.normalized().orthogonal()*offset
			line.append(Vector3(p.x,0,p.y))
		lookout_round_trip(line)
		if failed:
			return
	print("[town] 서쪽 가게 22단에서 항구 전망 굽이까지 세 줄 왕복 통과")

func check_west_descent_fork() -> void:
	var descent := PackedVector3Array([Vector3(42.5,0,-220.5),Vector3(44.85,0,-221.55),Vector3(45.87,0,-222.18)])
	var ridge := PackedVector3Array([Vector3(46.53,0,-222.48),Vector3(46.85,0,-223.57),
		Vector3(47.63,0,-224.84),Vector3(49.,0,-225.79)])
	var coast := PackedVector3Array([Vector3(46.73,0,-221.79),Vector3(47.73,0,-220.65),Vector3(48.4,0,-219.89)])
	check_three_arms(descent,ridge,coast,"LN040·LN058·LN095 서쪽 산길")

func check_three_arms(entry: PackedVector3Array,west: PackedVector3Array,east: PackedVector3Array,label: String) -> void:
	var walker := town.walker
	var arms := [entry,west.duplicate(),east.duplicate()]
	arms[1].reverse()
	arms[2].reverse()
	for i in range(3):
		var path: PackedVector3Array = arms[i].duplicate()
		var other: PackedVector3Array = arms[(i+1)%3].duplicate()
		other.reverse()
		path.append_array(other)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] ",label," 층계참 세 방향 왕복 통과")

func check_hydrangea_stairs() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var house := town.walker.hill.hydrangea_house
	var steps := PackedVector3Array()
	for record: Dictionary in records:
		if record.lane=="LN135":
			for xy: Array in record.walk:
				steps.append(Vector3(xy[0],0,-xy[1]))
	if not house or steps.size()!=39:
		push_error("[town] 학교 뒤 윗집과 39단 누락")
		failed = true
		return
	for shift: float in [0.,-.16,.16]:
		var path := PackedVector3Array([Vector3(192.26,0,-245.4),Vector3(190.59,0,-247.59),Vector3(189,0,-249.57)])
		for i in range(steps.size()-1,-1,-1):
			var axis := steps[maxi(i-1,0)].direction_to(steps[mini(i+1,steps.size()-1)])
			# 집 모서리 앞은 바깥쪽으로 반 발 물린다.
			var bias := .147*maxf(0.,1.-absf(i-26.)/3.)
			bias += .109*maxf(0.,1.-absf(i-13.)/12.)
			bias -= .188*smoothstep(27.,31.,i)*(1.-smoothstep(37.,39.,i))
			if i==0:
				bias = .105
			var pt := steps[i]+axis.cross(Vector3.UP)*(shift+bias)
			var flat := Vector2(pt.x,pt.z)
			var h := town.walker.height_at(flat)
			if not is_finite(h) or absf(h-(44.57-i*6.54/39.))>.018 or town.walker.hill.blocked(flat,h):
				push_error("[town] LN135 계단 높이·폭 "+str([i,shift,pt,h]))
				failed = true
				return
			path.append(pt)
		for d: float in [3.6,3.2,2.785,2.515,2.245,1.75,.62]:
			var point := house.to_global(Vector3(-shift,0,d))
			var surface := town.walker.height_at(Vector2(point.x,point.z))
			var expected := 45.167-.58/3.*clampi(roundi((d-2.245)/.27),0,3)
			if not is_finite(surface) or absf(surface-expected)>.005:
				push_error("[town] 윗집 현관 계단 높이 "+str([point,surface,expected]))
				failed = true
				return
			path.append(point)
		lookout_round_trip(path)
		if failed:
			return
	print("[town] LN135 비탈 39단·윗집 현관 세 단 세 줄 왕복 통과")

func check_school_pass() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var path := PackedVector3Array([Vector3(238.65,0,-259.42)])
	for record: Dictionary in records:
		if record.lane!="LN126":
			continue
		for xy: Array in record.walk:
			path.append(Vector3(xy[0],0,-xy[1]))
	if path.size()<97:
		push_error("[town] LN126 경로 누락")
		failed = true
		return
	path.append(Vector3(284.3,0,-268.31))
	for shift: float in [0.,-.25,.25]:
		var line := PackedVector3Array()
		for i in path.size():
			var axis := path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
			var at := path[i]+axis.cross(Vector3.UP)*shift
			var flat := Vector2(at.x,at.z)
			var h := town.walker.height_at(flat)
			if not is_finite(h) or town.walker.hill.blocked(flat,h):
				push_error("[town] 학교 뒤 고개 보행 폭 부족 "+str(at))
				failed = true
				return
			line.append(at)
		lookout_round_trip(line)
		if failed:
			return
	var house := town.walker.hill.pass_house
	for x: float in [6.36,6.665,6.97]:
		var line := PackedVector3Array()
		for z: float in [2.57,1.76,1.296]:
			var at := house.transform*Vector3(x,0,z)
			var h := town.walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or (line.size()>0 and absf(h-line[-1].y)>.232):
				push_error("[town] 고개 목조집 현관 단차 "+str(at))
				failed = true
				return
			at.y = h
			line.append(at)
		lookout_round_trip(line)
		if failed:
			return
	var bed := house.transform*Vector3(2.1,0,1.31)
	if is_finite(town.walker.height_at(Vector2(bed.x,bed.z))):
		push_error("[town] 고개 나팔꽃 화단 경계 누락")
		failed = true
		return
	print("[town] LN148에서 LN126 고개 비탈길을 넘어 신사 갈림길까지 세 줄 왕복 통과")

func check_bank_entry() -> void:
	var porch := town.walker.bank_entry
	var path := PackedVector3Array()
	for xy: Array in [[232.16,266.11],[234.15,266.42],[234.65,267.17],[235.15,268.17],
			[234.65,267.17],[234.15,266.42],[234.74,266.03],[235.41,265.24],
			[236.01,264.4],[237.35,261.03],[238.65,259.42]]:
		path.append(Vector3(xy[0],0,-xy[1]))
	lookout_round_trip(path)
	if failed:
		return
	for shift: float in [-.31,0.,.31]:
		var line := PackedVector3Array()
		for z: float in [2.328,1.417,1.11,.624]:
			var at := porch.transform*Vector3(porch.MID+shift,0,z)
			var h := town.walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or (line.size()>0 and absf(h-line[-1].y)>.26):
				push_error("[town] 학교 뒤 세 단의 높이차 "+str(at))
				failed = true
				return
			at.y = h
			line.append(at)
		lookout_round_trip(line)
		if failed:
			return
	for obstacle: Vector3 in [Vector3(1.965,0,1.24),Vector3(5.628,0,.964),Vector3(4.65,0,1.49)]:
		var at := porch.transform*obstacle
		if is_finite(town.walker.height_at(Vector2(at.x,at.z))):
			push_error("[town] 학교 뒤 화단·손잡이 경계 "+str(at))
			failed = true
			return
	print("[town] 학교 뒤 LN082·LN052·LN148 갈림길과 문 앞 세 단 왕복 통과")

func check_ridge_forks() -> void:
	var walker := town.walker
	var common := [[211.68,256.18],[212.63,257.96],[214.1,259.6],[215.9,260.85],[217.0,262.0]]
	var upper := [[216.95,262.9],[216.5,264.9],[214.55,268.1],[214.23,269.46]]
	var crest := upper+[[214.3,270.64],[215.11,272.57],[215.51,274.61],[215.94,275.84],[216.07,276.46]]
	var east := crest+[[218.69,278.46],[220.73,280.67],[224.65,285.25],[226.61,287.54],[229.13,288.92]]
	for branch: Array in [
		[[218.8,262.6],[220.7,263.2],[222.4,263.4],[226.4,264.8],[231.6,266.6],[234.15,266.42]],
		crest+[[214.58,277.71],[213.29,278.54],[211.22,280.83],[209.16,283.12],[207.09,285.41],[206.62,285.93]],
		east+[[232.4,289.17],[235.46,291.79]],
		east+[[231.97,288.83],[233.26,287.39],[234.20,286.18],[237.41,283.61],[237.72,283.23],[238.84,280.36],[239.26,279.29]],
		upper+[[211.64,269.51],[209.62,269.60],[208.4,269.68],[207.79,270.07],[206.42,271.55],[204.9,272.67]]
	]:
		var path := PackedVector3Array()
		for xy: Array in common+branch:
			path.append(Vector3(xy[0],0,-xy[1]))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	if not walker.hill.blocked(Vector2(239.28,-278.30),38.66) or walker.hill.blocked(Vector2(239.26,-279.29),38.66):
		push_error("[town] 수국길 끝 난간과 현관 통행 폭 확인")
		failed = true
		return
	print("[town] 능선 삼거리에서 동쪽 상점길과 북쪽 비탈 두 갈래·수국길 위층 현관 왕복 통과")

func check_rail_wires() -> void:
	var lines := town.get_node_or_null("RailWires") as MeshInstance3D
	if not lines or lines.get_meta("original_spans",0)!=339:
		push_error("[town] 건널목 전선 토막 누락 %d"%(lines.get_meta("original_spans",0) if lines else -1))
		failed = true
		return
	var data := lines.mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	for i in range(0,pts.size(),2):
		if pts[i]!=pts[i+1] or uv[i].x!=-1. or uv[i+1]!=Vector2(1.,uv[i].y) or uv[i].y<.005 or uv[i].y>.029:
			push_error("[town] 건널목 전선 중심 또는 폭 오류 "+str(pts[i]))
			failed = true
			return

func check_track_posts() -> void:
	check_rail_wires()
	var line := preload("res://world/districts/school/SchoolLine.gd")
	var before := town.walker.foot_y
	for foot: Vector3 in line.TRACK_POSTS:
		town.walker.foot_y = foot.y
		if not town.walker.lamp_posts.has(foot) or not town.walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 선로 옆 전봇대 충돌 누락 "+str(foot))
			failed = true
	town.walker.foot_y = before
	# 큰길 건널목의 경보기 넷과 차단기 넷은 railway/Crossing.gd 가 세운다.
	var crossing := town.has_node("Crossing")
	for at: Vector2 in [HareCrossing.MAST,HareCrossing.FAR_MAST]:
		var spot := HareCrossing.world_at(at.x,at.y)
		town.walker.foot_y = 3.5
		if not town.walker.near_obstacle(Vector2(spot.x,spot.z)):
			push_error("[town] 큰 건널목 전차선 기둥 충돌 누락 "+str(spot))
			failed = true
	town.walker.foot_y = before
	for item: Array in HareCrossing.LIGHTS+HareCrossing.GATES:
		var foot := HareCrossing.world_at(item[0].x,item[0].y,item[1])
		if not town.walker.lamp_posts.has(foot):
			crossing = false
	for node in town.get_children():
		if not node is MeshInstance3D or not node.mesh is ArrayMesh:
			continue
		var mesh: ArrayMesh = node.mesh
		for j in range(mesh.get_surface_count()):
			var mat := mesh.surface_get_material(j)
			if mat and mat.resource_name in ["X_wire~v","X_cable~v"]:
				push_error("[town] 옛 전선 중복")
				failed = true
			if not mat or mat.resource_name!="X_paint~v":
				continue
			var data := mesh.surface_get_arrays(j)
			var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			for i in range(0,ids.size(),3):
				var a := verts[ids[i]]
				if line.post_face(a,verts[ids[i+1]],verts[ids[i+2]],true):
					push_error("[town] 선로 옆 전봇대의 이전 도색 잔여 "+str(a))
					failed = true
					return
	if not crossing:
		push_error("[town] 건널목 경보기·차단기 충돌 누락")
		failed = true
	elif not failed:
		print("[town] 선로 옆 전봇대 3곳 충돌·도색과 건널목 표시 확인 통과")

func check_school_line() -> void:
	check_track_posts()
	# 굽이와 둥글게 말린 끝단까지 철판 바로 앞에 충돌선이 있어야 한다.
	var school_edge := PackedVector3Array()
	for edge in town.walker.hill.rails:
		if edge.size()>40 and edge[0].distance_to(Vector3(182.36,23.596,-152.97))<.35:
			school_edge = edge
			break
	if school_edge.is_empty() or school_edge[-1].distance_to(Vector3(215.868,26.77,-231.194))>.35:
		push_error("[town] 학교 서쪽 차도 난간 양 끝 확인")
		failed = true
		return
	for i in range(1,school_edge.size()):
		var p := school_edge[i-1].lerp(school_edge[i],.5)
		if not town.walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 학교 차도 난간 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 학교 서쪽 차도 난간 %d구간 충돌 통과"%(school_edge.size()-1))
	# 글자가 선로와 집을 향하면 갈림길에서 동네 이름을 읽을 수 없다.
	var line := preload("res://world/districts/school/SchoolLine.gd")
	var approaches := {line.TRACK_POSTS[1]:Vector3(180.05,0,-63.65),
		line.POSTS[2]:Vector3(176.64,0,-187.75),line.LOWER_POSTS[0]:Vector3(203.51,0,-122.67)}
	for node in town.get_children():
		if node.get_script()!=line:
			continue
		for label in node.get_children():
			if not label is Label3D or label.text!="朝霧町":
				continue
			for foot: Vector3 in approaches.keys():
				var delta: Vector3 = label.global_position-foot
				delta.y = 0.
				if delta.length()>.22 or delta.length()<.16:
					continue
				var eye: Vector3 = approaches[foot]
				var floor_h := town.walker.height_at(Vector2(eye.x,eye.z))
				eye.y = floor_h+town.walker.EYE
				if is_finite(floor_h) and label.global_basis.z.dot(label.global_position.direction_to(eye))>.75:
					approaches.erase(foot)
				break
	if not approaches.is_empty():
		push_error("[town] 골목에서 보이지 않는 주소판 "+str(approaches))
		failed = true
		return
	print("[town] 건널목·학교 서쪽·목욕탕 아래 주소판 방향 통과")
	var walker := town.walker
	for foot: Vector3 in preload("res://world/districts/school/SchoolLine.gd").POSTS:
		var at := Vector2(foot.x,foot.z)
		walker.foot_y = walker.height_at(at)
		if not is_finite(walker.foot_y) or absf(walker.foot_y-foot.y)>.045 or not walker.lamp_posts.has(foot) or not walker.near_obstacle(at):
			push_error("[town] 전봇대 접지 또는 충돌 확인 "+str(foot))
			failed = true
			return
	var stairs := PackedVector3Array()
	for i in range(-2,22):
		var step := Vector3(179.253,0,-202.482)+Vector3(-.19333,0,-.18845)*(i+.5)
		step.y = walker.height_at(Vector2(step.x,step.z))
		if not is_finite(step.y) or (i>=0 and i<19 and absf(step.y-(27.607+i*.1774))>.013):
			push_error("[town] 학교 서쪽 19단 높이 확인 "+str(step))
			failed = true
			return
		stairs.append(step)
	walker.reset()
	walker.foot_y = stairs[0].y
	walker.eye = stairs[0]+Vector3.UP*walker.EYE
	follow(stairs)
	stairs.reverse()
	follow(stairs)
	if failed:
		return
	var porch := PackedVector3Array([Vector3(177,26.12,-162.46),Vector3(175.53,26.12,-162.46)])
	for i in 7:
		var at := Vector3(175.53,0,-161.865+.27*i)
		at.y = walker.height_at(Vector2(at.x,at.z))
		if not is_finite(at.y) or absf(at.y-(26.286+.162*i))>.012:
			push_error("[town] B2345 계단 높이 "+str(at))
			failed = true
			return
		porch.append(at)
	porch.append(Vector3(175.53,27.26,-159.92))
	porch.append(Vector3(174.92,27.26,-159.92))
	walker.reset()
	walker.foot_y = porch[0].y
	walker.eye = porch[0]+Vector3.UP*walker.EYE
	follow(porch)
	porch.reverse()
	follow(porch)
	if failed:
		return
	print("[town] 학교 비탈 B2345 측구 옆 두 굽이와 현관 왕복 통과")
	print("[town] 학교 서쪽 기둥 난간부터 벽 손잡이까지 19단 왕복 통과")
	# 학교 쪽 좁은 입구에서도 같은 참까지 오르고 내려온다.
	var east := PackedVector3Array([Vector3(219.56,0,-233.41),Vector3(219.56,0,-235.13),Vector3(218.47,0,-235.24)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(east[0].x,east[0].z))
	walker.eye = east[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(east)
	if failed:
		return
	east.reverse()
	follow(east)
	if failed:
		return
	var path := PackedVector3Array()
	for xy: Array in [[178,153],[177.5,161],[176.87,173.8],[176.5,179.3],[176,184],
			[175.79,189],[176.55,196],[177.33,199],[178.7,201],[181.28,203.65],
			[185.2,207.7],[190.28,212.95],[196.85,219.64],[203.09,225.91],[207.02,229.05],
			[211.65,231.06],[216.47,232.63],[218.42,233.27],[218.42,235.27],
			[216.43,235.41],[216.44,237.34],[215.68,239.25],[214.9,242.64],[214.9,245.34]]:
		path.append(Vector3(xy[0],0,-xy[1]))
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 학교 서쪽 전봇대 5곳·비탈 차도·큰 나무 옆 계단 왕복 통과")

func check_lookout() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var path := PackedVector3Array()
	var walker := town.walker
	for record: Dictionary in records:
		if record.lane=="LN143" and record.lips.size()==11:
			for xy: Array in record.walk:
				path.append(Vector3(xy[0],0,-xy[1]))
	if not walker.hill.blocked(Vector2(147.6,-152.66),37.7) or not walker.hill.blocked(Vector2(151.24,-157.7),35.1):
		push_error("[town] 전망길 아래 흰 난간과 철망 경계 누락")
		failed = true
		return
	if path.size()<60:
		push_error("[town] 학교 전망길과 열한 단 누락")
		failed = true
		return
	for shift: float in [0.,-.24,.24]:
		var line := PackedVector3Array()
		for i in path.size():
			var axis := path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
			var at := path[i]+axis.cross(Vector3.UP)*shift
			var flat := Vector2(at.x,at.z)
			var h := walker.height_at(flat)
			if not is_finite(h) or walker.hill.blocked(flat,h):
				push_error("[town] 학교 전망길 너비 확인 "+str(at))
				failed = true
				return
			line.append(at)
		line.append(Vector3(144.4,0,-157.5))
		lookout_round_trip(line)
		if failed:
			return
	var porch := walker.lookout_porch
	for shift: float in [0.,-.23,.23]:
		var line := PackedVector3Array()
		for z: float in [2.22,1.55,1.26,.97,.52]:
			var at := porch.transform*Vector3(porch.CENTER+shift,0,z)
			var h := walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or (line.size()>0 and absf(h-line[-1].y-porch.RISE)>.081):
				push_error("[town] 전망길 현관 단차 "+str(at)+" "+str(h))
				failed = true
				return
			at.y = h
			line.append(at)
		lookout_round_trip(line)
		if failed:
			return
	var bend := walker.bend_entry
	for x: float in [.312,.46,.61]:
		var line := PackedVector3Array()
		for pt: Vector3 in [Vector3(x,0,1.48),Vector3(x,0,.472),Vector3(1.,0,.492),Vector3(1.812,0,.604)]:
			var at := bend.transform*pt
			var h := walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or (pt.z<.7 and absf(h-at.y-bend.LIP)>.003):
				push_error("[town] 고개 굽이집 문 앞 타일 높이 "+str(at))
				failed = true
				return
			line.append(at)
		lookout_round_trip(line)
		if failed:
			return
	var fork := walker.fork_porch
	for x: float in [.116,.28,.442]:
		var line := PackedVector3Array()
		for z: float in [3.865,3.195,2.925,2.655,2.385,2.115,1.845,1.575,1.305,1.035,.586]:
			var at := fork.transform*Vector3(x,0,z)
			var h := walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or (line.size()>0 and absf(h-line[-1].y)>.25):
				push_error("[town] 미닫이문 갈림계단 단차 "+str(at)+" "+str(h))
				failed = true
				return
			at.y = h
			line.append(at)
		line.append(fork.transform*Vector3(1.45,0,.586))
		lookout_round_trip(line)
		if failed:
			return
	for at: Vector3 in [Vector3(2.146,0,.57),Vector3(1.78,0,1.019),Vector3(.735,0,2.25)]:
		var post := fork.transform*at
		if is_finite(walker.height_at(Vector2(post.x,post.z))):
			push_error("[town] 미닫이문 난간 통과 "+str(post))
			failed = true
			return
	print("[town] 학교 전망길 현관 네 단·갈림계단 아홉 단·부채꼴 열한 단 세 줄 왕복 통과")

func lookout_round_trip(line: PackedVector3Array) -> void:
	var walker := town.walker
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(line[0].x,line[0].z))
	walker.eye = Vector3(line[0].x,walker.foot_y+walker.EYE,line[0].z)
	follow(line)
	if failed:
		return
	line.reverse()
	follow(line)

func check_rain_row() -> void:
	var shop := town.walker.hill.rain_row
	var walk := town.walker
	for delta: float in [0.,-.19,.19]:
		var path := PackedVector3Array()
		for at: Vector2 in [Vector2(3.71+delta,4.01),Vector2(3.71+delta,2.24),Vector2(3.71+delta,.81),
				Vector2(.74,.81+delta),Vector2(4.07,.81+delta),Vector2(7.61+delta,.81+delta),
				Vector2(7.61+delta,2.43),Vector2(7.61+delta,3.71)]:
			path.append(shop.to_global(Vector3(at.x,0,at.y)))
		lookout_round_trip(path)
		if failed:
			return
		# 가게에서 출발해 베란다 옆 굽이를 거쳐 아래 삼거리에서 서쪽 계단까지 간다.
		var descent := PackedVector3Array()
		for at: Vector2 in [Vector2(84.,135.98),Vector2(83.56,133.24),Vector2(83.67,130.5),
				Vector2(84.11,127.33),Vector2(84.09,125.82),Vector2(82.41,125.62),
				Vector2(81.27,124.74),Vector2(79.84,123.12),Vector2(78.,122.24)]:
			descent.append(Vector3(at.x+delta,0,-at.y+delta))
		lookout_round_trip(descent)
		if failed:
			return
	for probe: Vector2 in [Vector2(1.64,1.36),Vector2(5.71,1.88),Vector2(3.56,.21),Vector2(7.67,.21)]:
		var at := shop.to_global(Vector3(probe.x,.45,probe.y))
		if not walk.hill.blocked(Vector2(at.x,at.z),at.y):
			push_error("[town] 가게 난간·화단·쪽문 경계 누락 "+str(at))
			failed = true
			return
	for bed: Rect2 in walk.hill.ORCHARD_BEDS:
		if not walk.hill.blocked(bed.get_center(),47.):
			push_error("[town] 삼거리 수국 화단 경계 누락")
			failed = true
			return
	print("[town] LN047 두 가게·빨래 베란다에서 삼거리와 LN013까지 세 줄 왕복 통과")

func check_orchard_trail() -> void:
	var trail := town.walker.hill.orchard_trail
	if trail.stones.size()!=7:
		push_error("[town] 과수원 양쪽 디딤돌 누락")
		failed = true
		return
	var path := PackedVector3Array([Vector3(65.34,0,-159.56)])
	for offset: float in [0.,-.16,.16]:
		path.resize(1)
		for j in trail.LINE.size():
			var v: Vector2 = trail.LINE[j]
			path.append(Vector3(v.x,0,v.y+offset))
		path.append(Vector3(90.11,0,-147.45))
		lookout_round_trip(path.duplicate())
		if failed:
			return
	for row: Array in trail.LEMONS:
		if not town.walker.hill.blocked(Vector2(row[0],-row[1]),row[2]):
			push_error("[town] 과수원 나무 충돌 누락")
			failed = true
	if not failed:
		print("[town] LN064에서 과수원 흙길을 거쳐 LN047까지 왕복 통과")

func check_wash_approach() -> void:
	var path := PackedVector3Array([Vector3(184.41,0,-79.33),Vector3(183.99,0,-80.44),Vector3(185.26,0,-80.69)])
	lookout_round_trip(path)
	if not town.walker.near_obstacle(Vector2(185.43,-79.8)) or is_finite(town.walker.height_at(Vector2(185.2,-81.31))):
		push_error("[town] 수돗가 또는 화분 안으로 진입 가능")
		failed = true
	if not failed:
		print("[town] 첫 계단 수돗가 왕복과 화분 경계 통과")

func check_roof_lane() -> void:
	var walker := town.walker
	# 두 갈래 모두 차도에서 오르내린다. 함석담과 가운데 화단, 학교 난간은 통과하지 못한다.
	walker.foot_y = 27.65
	for probe: Vector2 in [Vector2(174.97,-182.20),Vector2(174.18,-183.78),
			Vector2(173.38,-183.34),Vector2(177.22,-185.5)]:
		if not walker.near_obstacle(probe):
			push_error("[town] 학교 갈림계단 경계 누락 "+str(probe))
			failed = true
			return
	for path: PackedVector3Array in [
			PackedVector3Array([Vector3(175.95,0,-184.97),Vector3(175.15,0,-185.72),Vector3(174.51,0,-186.31),Vector3(173.83,0,-186.97),
				Vector3(173.11,0,-187.67),Vector3(172.33,0,-188.37),Vector3(171.57,0,-189.04),Vector3(170.54,0,-189.87),
				Vector3(169.71,0,-190.53),Vector3(169.07,0,-191.03),Vector3(168.06,0,-191.20)]),
			PackedVector3Array([Vector3(175.65,0,-182.65),Vector3(172.48,0,-182.65)])]:
		follow_three_lines(path,.12)
		if failed:
			return
	# 흰 집 기단 앞에서 학교 담과 자전거 사이를 지나 갈림계단과 전봇대 너머까지 왕복한다.
	follow_three_lines(PackedVector3Array([Vector3(175.49,0,-178.16),Vector3(175.54,0,-180.6),
		Vector3(175.62,0,-182.82),Vector3(175.75,0,-184.5),
		Vector3(176.25,0,-186.3),Vector3(176.1,0,-187.75),Vector3(176.13,0,-190.4),Vector3(176.19,0,-191.49),
		Vector3(176.36,0,-194.1),Vector3(176.61,0,-196.63),Vector3(177.14,0,-198.84)]),.17)
	if failed:
		return
	for at: Vector3 in [Vector3(174.81,27.55,-181.38),Vector3(174.63,27.46,-180.53),Vector3(172.39,29.44,-181.96),
			Vector3(171.98,29.63,-180.94),Vector3(174.81,27.63,-189.54),Vector3(179.,24.81,-195.),Vector3(173.30,29.60,-188.68)]:
		if not walker.hill.blocked(Vector2(at.x,at.z),at.y):
			push_error("[town] 학교 흰 집과 격자창 집 기단 경계 "+str(at))
			failed = true
			return
	# N098 샛길의 함석담과 석축 사이 아홉 단을 확인한다.
	# 긴 발판과 아래쪽 사선을 가로질러 왼쪽·가운데·오른쪽에서 단 높이를 잰다.
	var tin := [172.76,172.99,173.21,173.46,173.91,174.15,174.42,174.68,174.97,175.19]
	var bank := [172.76,173.01,173.24,173.43,173.79,173.99,174.23,174.46,174.78,175.19]
	for i in 9:
		var y := 29.435-.181*(i+1)
		for t: float in [.34,.5,.66]:
			var x := lerpf((tin[i]+tin[i+1])*.5,(bank[i]+bank[i+1])*.5,t)
			var at := Vector2(x,-182.1-1.09*t)
			var floor_y := walker.height_at(at)
			if not is_finite(floor_y) or absf(floor_y-y)>.065:
				push_error("[town] 학교 샛길 단 높이 %s / %s" % [at,floor_y])
				failed = true
				return
	for at: Vector2 in [Vector2(172.45,-183.21),Vector2(172.87,-183.72),Vector2(173.3,-182.21)]:
		if not walker.hill.blocked(at,29.27):
			push_error("[town] 학교 샛길 함석담·석축 경계 "+str(at))
			failed = true
			return
	# 전봇대 쪽 여섯 단은 예전 화단 바로 아래다. 돌담이 남으면 발 높이를 읽지 못한다.
	for tread: Vector3 in [Vector3(174.136,28.9668,-186.681),
			Vector3(174.519,28.7506,-186.315),
			Vector3(174.673,28.5345,-186.169),
			Vector3(174.833,28.3184,-186.018),
			Vector3(174.996,28.1023,-185.866),
			Vector3(175.152,27.8861,-185.718)]:
		# 부채꼴 발판의 중심에서 높이와 통행을 확인한다.
		var pt := Vector2(tread.x,tread.z)
		var level := walker.height_at(pt)
		if not is_finite(level) or absf(level-tread.y)>.065 or walker.hill.blocked(pt,level):
			push_error("[town] 학교 화단 옆 디딤면 %s / %s" % [pt,level])
			failed = true
			return
	# LN114의 굽이 안쪽에서 옛 기단이나 아래 길로 발이 빠지지 않는다.
	for step: Vector3 in [Vector3(169.292,33.1463,-190.855),
			Vector3(169.921,32.5408,-190.357),
			Vector3(170.551,31.9353,-189.858),
			Vector3(171.182,31.3298,-189.358),
			Vector3(172.122,30.6958,-188.554),
			Vector3(172.647,30.0474,-188.088),
			Vector3(173.596,29.3990,-187.203)]:
		var level := walker.height_at(Vector2(step.x,step.z))
		if not is_finite(level) or absf(level-step.y)>.065:
			push_error("[town] 학교 굽은 계단 발 높이 %s / %s" % [step,level])
			failed = true
			return
	for rail: Vector3 in [Vector3(170.126,31.935,-189.135),Vector3(171.187,31.935,-190.414)]:
		if not walker.hill.blocked(Vector2(rail.x,rail.z),rail.y):
			push_error("[town] 학교 굽은 계단 난간 누락 "+str(rail))
			failed = true
			return
	# LN114 열두 번째 단에서 제본소 옆문까지 들어갔다 돌아온다.
	var porch := PackedVector3Array([Vector3(171.55,0,-188.80),Vector3(170.90,0,-188.26),Vector3(170.33,0,-188.52),
		Vector3(169.775,0,-188.415),Vector3(169.266,0,-189.357)])
	follow_three_lines(porch,.07)
	if failed:
		return
	for foot in porch:
		var pad_height := walker.height_at(Vector2(foot.x,foot.z))
		if not is_finite(pad_height) or absf(pad_height-31.128)>.05:
			push_error("[town] 제본소 옆문 발판 높이 %s / %s" % [foot,pad_height])
			failed = true
			return
	if not walker.hill.blocked(Vector2(170.110,-187.560),31.128):
		push_error("[town] 제본소 옆문 절벽 쪽 난간 누락")
		failed = true
		return
	# N067 제본소 뒤의 새 손잡이와 맞은편 석축 사이로 세 줄을 왕복한다.
	follow_three_lines(PackedVector3Array([Vector3(164.25,0,-190.22),Vector3(166,0,-191),
		Vector3(167.85,0,-191.74),Vector3(168.06,0,-191.20),Vector3(169.71,0,-190.53)]),.12)
	if failed:
		return
	for p: Vector3 in [Vector3(164.45,35.87,-189.64),Vector3(167.03,34.35,-191.01),
			Vector3(166.53,34.46,-192.62),Vector3(166.66,33.88,-192.97),Vector3(165.80,34.71,-195.24)]:
		if not walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 제본소 뒤 손잡이 또는 배수관 경계 누락 "+str(p))
			failed = true
			return
	# 층계참 접합부에 바닥 구멍이나 기초로 떨어지는 칸이 남지 않아야 한다.
	for ix in range(9):
		for iy in range(11):
			var at := Vector2(143.75+ix*.125,-157.125-iy*.125)
			var ground := walker.height_at(at)
			var dx := absf(ground-walker.height_at(at-Vector2(.125,0))) if ix>0 else 0.
			var dy := absf(ground-walker.height_at(at+Vector2(0,.125))) if iy>0 else 0.
			if not is_finite(ground) or ground<36.58 or maxf(dx,dy)>.215:
				push_error("[town] 지붕 골목 층계참 이음 확인 "+str(at))
				failed = true
				return
	# 옛 갈림길이 있던 자리는 N142 사진의 밭이다. 걸어 들어갈 수 없어야 한다.
	for at: Vector2 in [Vector2(149.1,-160.68),Vector2(148.5,-159.54)]:
		if is_finite(walker.height_at(at)) and not walker.hill.blocked(at,walker.height_at(at)):
			push_error("[town] 지붕 골목 밭 진입 "+str(at))
			failed = true
			return
	var upper: Array = [[145.4,154.8],[144.75,155.6],[144.45,156.6],[144.4,158.52],[144.4,160.33],[144.45,163.48],[144.6,166.46],
		 [145.72,169.89],[146.96,172.62],[148.25,175.33],[149.85,177.85],[153.62,182.52],
		 [154.05,183.04],[156.15,184.03],[157.7,184.71],[163.27,189.43]]
	var lower: Array = [[146.2,154.55],[147.5,154.46],[150.3,154.32],[151.1,154.35],[151.1,155.2],
		 [150.78,156.6],[150.65,157.8],[150.85,159.2],[151.35,160.75],[151.95,163.2],[153.51,165.48],
		 [155.69,167.54],[157.87,169.60],[160.05,171.66],[162.13,173.82],[167.61,180.63]]
	lower.reverse()
	var road: Array = [[164.25,190.22],[166,191],[167.85,191.74],[168.06,191.20],[169.07,191.03],[169.71,190.53],[170.54,189.87],[171.57,189.04],[172.33,188.37],[173.11,187.67],[173.83,186.97],[174.51,186.31],[174.95,186.20],[175.65,186.12],[175.43,182.65],
		[172.35,182.66],[170.65,182.42]]
	var loop := upper + road + lower + [upper[0]]
	var path := PackedVector3Array()
	for xy: Array in loop:
		path.append(Vector3(xy[0],0,-xy[1]))
	walker.reset()
	var start := path[0]
	walker.foot_y = walker.height_at(Vector2(start.x,start.z))
	walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
	follow(path)
	if failed:
		return
	path.reverse()
	follow(path)
	if failed:
		return
	print("[town] 지붕 옆 갈림길 위·아래 골목과 차도 순환 왕복 통과")

func check_twin_porch() -> void:
	var walker := town.walker
	var path := PackedVector3Array([Vector3(303.56,0,-283.70),Vector3(302.78,0,-283.37)])
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	for record: Dictionary in records:
		if record.lane!="twin_porch":
			continue
		for row: Array in record.porch_walk:
			var point := Vector3(row[0],row[2],-row[1])
			var h := walker.height_at(Vector2(point.x,point.z))
			if not is_finite(h) or absf(h-point.y)>.014:
				push_error("[town] 공동 계단 디딤 높이 "+str(point))
				failed = true
				return
			path.append(point)
	if path.size()!=34:
		push_error("[town] 두 현관으로 이어지는 30단과 참 누락")
		failed = true
		return
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	follow(PackedVector3Array([Vector3(296.30,40.31,-289.77),Vector3(298.31,40.31,-291.06),path[-1]]))
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 북쪽 고갯길에서 B2079·B2092 공동 계단 30단과 두 문 앞 왕복 통과")

func check_north_loop() -> void:
	# B2117과 B2232의 문 양 끝까지 발판이 같은 높이로 이어져야 한다.
	# B2232 북쪽 끝은 LN114의 옮긴 참이 z=-190부터 시작해 그 앞에서 잰다.
	for point: Vector3 in [Vector3(349.125,22.42,-249.5),Vector3(349.125,22.42,-250.5),
			Vector3(169.5,31.13,-189),Vector3(169,31.13,-189.8)]:
		var floor_y := town.walker.height_at(Vector2(point.x,point.z))
		if not is_finite(floor_y) or absf(floor_y-point.y)>.018:
			push_error("[town] 비탈집 미닫이 발판 높이 확인 %s"%point)
			failed = true
			return
	var edge := town.walker.hill
	# 난간은 발판의 절벽 쪽 변과 계단 옆 짧은 변에 있고, LN114 열두 번째 단에서 들어오는 쪽은 열려 있다.
	if not edge.blocked(Vector2(170.110,-187.560),31.13) or not edge.blocked(Vector2(170.720,-187.945),31.13) or edge.blocked(Vector2(170.45,-188.45),31.13):
		push_error("[town] 돌담 위 현관의 꺾인 난간과 층계참 입구 확인")
		failed = true
		return
	print("[town] 비탈집 두 채 발판과 돌담 위 난간 두 변 통과")
	var gate := Vector2(318.05,-300.19)
	if not town.walker.hill.blocked(gate,37.02) or town.walker.hill.blocked(gate+Vector2(0,.82),37.02):
		push_error("[town] 북쪽 단층집 쪽문과 골목 경계 확인")
		failed = true
		return
	var lanes := {}
	for r: Dictionary in town.world.lanes:
		lanes[r.id] = r.pts
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var records_by_lane := {}
	for r: Dictionary in records:
		records_by_lane[r.lane] = r
	if not records_by_lane.has("four_steps") or not records_by_lane.has("north_loop"):
		push_error("[town] 북쪽 순환길 사거리 누락")
		failed = true
		return
	var arms: Array = records_by_lane.four_steps.arms
	if arms.size()!=4 or records_by_lane.four_steps.lips.size()!=75:
		push_error("[town] 신사 뒤 사거리 단 수 확인")
		failed = true
		return
	var line := PackedVector3Array([Vector3(349.9,0,-258.7)])
	var incoming: Array = arms[1].duplicate()
	incoming.reverse()
	var back: Array = lanes.LN025.duplicate()
	back.reverse()
	# 신사 북동쪽은 낮춘 골목이라 열다섯 단으로 내려와 모퉁이를 돈다.
	var down: Array = lanes.LN004.slice(19).filter(func(row: Array) -> bool: return row[1]>250.6)
	down.append_array([[302.3,250.2],[302.5,249.6],[303.4,247.7],[303.95,245.9],[304.6,245.6],[306.0,246.5]])
	back = back.filter(func(row: Array) -> bool: return row[0]>307.5)
	for section: Array in [records_by_lane.east_upper.upper_walk,records_by_lane.north_loop.loop_walk,
			lanes.LN106.slice(10,26),incoming,[[296.65,264.22]],arms[0],down,back]:
		for row: Array in section:
			line.append(Vector3(row[0],0,-row[1]))
	line.append(line[0])
	var walker := town.walker
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(line[0].x,line[0].z))
	walker.eye = line[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	for direction in range(2):
		follow(line)
		if failed:
			return
		line.reverse()
	var length_m := 0.
	for i in range(1,line.size()):
		length_m += line[i-1].distance_to(line[i])
	print("[town] 동쪽 58단 위에서 신사 뒤 사거리로 북쪽 %.1fm 순환 양방향 통과"%length_m)
	var junction := Vector3(296.65,0,-264.22)
	for i in range(4):
		var branch := PackedVector3Array([junction])
		for p: Array in arms[i]:
			if absf(walker.height_at(Vector2(p[0],-p[1]))-p[2])>.025:
				push_error("[town] 신사 뒤 사거리 계단 높이 %s" % str(p))
				failed = true
				return
			branch.append(Vector3(p[0],0,-p[1]))
		if i==2:
			branch.append(Vector3(282.48,0,-268.17))
		elif i==3:
			branch.append(Vector3(295.4,0,-268.92))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(junction.x,junction.z))
		walker.eye = junction+Vector3.UP*(walker.foot_y+walker.EYE)
		for direction in range(2):
			follow(branch)
			if failed:
				return
			branch.reverse()
	print("[town] 신사 뒤 네 갈래 75단 왕복 통과")

func check_east_spur() -> void:
	check_east_branch("north_loop","북쪽 고갯길","loop_walk",194,97,
		PackedVector2Array([Vector2(349.08,-263.65),Vector2(348.88,-264.53)]),5)
	check_east_branch("LN098","고개 동쪽 참","loop_walk",31,20,
		PackedVector2Array([Vector2(339.96,-299.22),Vector2(340.55,-299.73)]))
	check_east_branch("LN029","북쪽 산등성이","loop_walk",66,47,
		PackedVector2Array([Vector2(336.07,-300.48),Vector2(336.18,-301.17)]))
	check_east_branch("east_spur","철길 굽이 52m","spur_walk",104,16,
		PackedVector2Array([Vector2(359.2,-188.36),Vector2(362.24,-188.91)]))
	check_east_branch("east_ridge","동쪽 능선","ridge_walk",100,17,
		PackedVector2Array([Vector2(349.91,-256.88),Vector2(349.9,-257.53)]))
	check_east_branch("east_upper","북쪽 윗계단","upper_walk",15,15,
		PackedVector2Array([Vector2(349.9,-257.54),Vector2(349.9,-259.18)]),1)

func check_ridge_seat() -> void:
	var seat := Town.RidgeSeat
	var center := seat.CENTER
	var approach := center+seat.FACE*1.05
	follow(PackedVector3Array([approach]))
	if failed:
		return
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(seat.REST)>.01 or not town.walker.near_obstacle(Vector2(center.x,center.z)):
		push_error("[town] 능선 벤치 앉기와 충돌 확인")
		failed = true
		return
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(town.walker.eye)>.01:
		push_error("[town] 능선 벤치 일어서기 확인")
		failed = true
		return
	print("[town] 능선 벤치 접근과 앉기·일어서기 통과")

func check_ridge_link() -> void:
	var line := preload("res://world/districts/hillside/RidgeLine.gd")
	var walker := town.walker
	# 중앙선에서 벗어나 윗집을 바짝 돌아도 포장 아래로 발이 빠지지 않는다.
	for p: Vector2 in [Vector2(98.75,-101.),Vector2(98.875,-101.25),Vector2(99.,-101.375)]:
		var h := walker.height_at(p)
		if not is_finite(h) or absf(h-39.941)>.025:
			push_error("[town] 기와 골목 윗참 포장 높이 불일치 "+str(p))
			failed = true
			return
	for base: Vector3 in line.BANK:
		walker.foot_y = base.y
		if not walker.lamp_posts.has(base) or not walker.near_obstacle(Vector2(base.x,base.z)):
			push_error("[town] 기와 골목 전봇대 충돌 누락 "+str(base))
			failed = true
			return
	check_east_branch("ridge_link","기와 골목 10단에서 능선 따라 서쪽 계단까지","walk",77,10,
		PackedVector2Array([Vector2(100.33,-99.94),Vector2(99.42,-100.47)]),2)

# LN136의 직선 중앙을 기준으로 삼아 옹벽을 피해 걷는 우회가 다시 생기지 않게 한다.
func check_inn_steps() -> void:
	var walker := town.walker
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	for record: Dictionary in records:
		if record.lane!="LN136" or record.walk.size()<50:
			continue
		for offset: float in [0.,-.26,.26]:
			var path := PackedVector3Array()
			for i in range(28,50):
				var pt: Array = record.walk[i]
				if absf(pt[0]+pt[1]-227.07)>.005:
					push_error("[town] 여관 중간 계단 중심선 이탈 "+str(pt))
					failed = true
					return
				var p := Vector2(pt[0],-pt[1])+Vector2(1,-1).normalized()*offset
				var h := walker.height_at(p)
				if not is_finite(h) or absf(h-(33.65+(i-28)*.169))>.035:
					push_error("[town] 여관 중간 계단 디딤 폭 부족 "+str(p))
					failed = true
					return
				path.append(Vector3(p.x,h,p.y))
			walker.reset()
			walker.foot_y = path[0].y
			walker.eye = path[0]+Vector3.UP*walker.EYE
			follow(path)
			path.reverse()
			follow(path)
			if failed:
				return
		print("[town] 여관 중간 계단 22단 중앙과 양쪽 왕복 통과")
		return
	push_error("[town] 여관 중간 계단 누락")
	failed = true

func check_inn_gate() -> void:
	var gate := preload("res://world/districts/hillside/InnGate.gd")
	var along := gate.START.direction_to(gate.END)
	var side := along.cross(Vector3.UP)
	var walker := town.walker
	for offset: float in [.51,.733,.94]:
		var path := PackedVector3Array([Vector3(98.54,39.95,-100.48)])
		for d: float in [1.21,2.24,4.7,6.3,7.86]:
			path.append(gate.START+along*d+side*offset)
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		if failed:
			return
		for i in 30:
			walker.move(along,1./60)
		var progress := along.dot(walker.eye-gate.START)
		if progress>gate.DIST-.21 or progress<gate.DIST-.46:
			push_error("[town] 옛 여관 뒷문 접근 또는 경계 확인 "+str(progress))
			failed = true
			return
		path.reverse()
		follow(path)
		if failed:
			return
	for i in 30:
		var p := gate.START+along*(1.44+.227*i)+side*gate.RAIL
		if not walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 옛 여관 난간 끊김 "+str(p))
			failed = true
			return
	print("[town] 옛 여관 뒷문 세 줄 왕복과 문·난간 경계 통과")

func check_tile_pass() -> void:
	check_inn_gate()
	if failed:
		return
	check_east_branch("tile_pass","해협 계단 윗길에서 붉은 기와 골목을 거쳐 능선까지 60단","walk",87,60,
		PackedVector2Array([Vector2(119.13,-83.36),Vector2(117.78,-83.38),Vector2(116.,-82.60)]),3)

# B2393. 낮은 쪽 현관과 높은 쪽 창을 돌아 학교 쪽으로 이어지는 길.
func check_rail_landing() -> void:
	# N285. 마을 게시판 안쪽에서 가게와 돌계단 앞을 거쳐 학교 진입로로.
	var cafe_path := PackedVector3Array([Vector3(190.5,0,-72.125),Vector3(193.75,0,-74.625),
		Vector3(195.,0,-75.25),Vector3(197.875,0,-77.75),Vector3(200.5,0,-79.625),
		Vector3(203.625,0,-81.125),Vector3(207.5,0,-81.75)])
	follow_three_lines(cafe_path,.32)
	if failed: return
	for mark: Vector2 in town.walker.fence:
		if mark.x>195. and mark.x<202. and not town.walker.near_obstacle(mark):
			push_error("[town] N285 선로 방호판 통과 "+str(mark))
			failed = true
			return
	print("[town] N285 찻집 앞 세 줄 왕복과 선로 방호판 충돌 통과")
	var bank := preload("res://world/railway/RailGarden.gd")
	var ramp := PackedVector3Array()
	for d: float in [1.61,1.,.74,.51]:
		var spot := bank.CAFE-bank.ALONG*2.99+bank.FRONT*d
		ramp.append(Vector3(spot.x,0,spot.y))
		if d<.9 and absf(town.walker.height_at(spot)-(4.621-(d-.607)*.445))>.02:
			push_error("[town] 찻집 셔터 경사판 발 높이 오류")
			failed = true
			return
	follow_three_lines(ramp,.18)
	if failed: return
	if not town.walker.near_obstacle(bank.CART) or not town.walker.near_obstacle(bank.CAFE+bank.ALONG*.56):
		push_error("[town] 찻집 별채 또는 전동차 통과")
		failed = true
		return
	print("[town] N285 셔터 경사판 왕복과 전동차·별채 충돌 통과")
	var side_path := PackedVector3Array([Vector3(204.61,0,-81.55),bank.FOOT+bank.EAST*.23])
	for i in bank.COUNT:
		var at := bank.FOOT-bank.EAST*((i+.5)*bank.RUN)
		var floor_y := town.walker.height_at(Vector2(at.x,at.z))
		if not is_finite(floor_y) or absf(floor_y-bank.FOOT.y-(i+1)*bank.RISE)>.015:
			push_error("[town] N274 돌계단 발 높이 "+str(i))
			failed = true
			return
		side_path.append(at)
	side_path.append(bank.FOOT-bank.EAST*3.53)
	follow_three_lines(side_path,.12)
	if failed: return
	for spot: Vector3 in [bank.POLE,bank.FOOT-bank.EAST+bank.OUT*.44,bank.FOOT+bank.EAST-bank.OUT*.48]:
		if not town.walker.near_obstacle(Vector2(spot.x,spot.z)):
			push_error("[town] N274 전봇대·난간·돌담 충돌 누락 "+str(spot))
			failed = true
			return
	print("[town] N274 돌계단 15단 세 줄 왕복·돌담과 전봇대 충돌 통과")
	var stair := town.get_node("RailLanding") as Node3D
	# N244~246. 양쪽 자전거와 돌담, 계량기 아래는 계단 보행면 밖이다.
	for probe: Vector2 in [Vector2(1.704,10.204),Vector2(1.461,14.435),Vector2(-.732,13.58),Vector2(.937,5.79)]:
		var point := stair.to_global(Vector3(probe.x,0,-probe.y))
		if is_finite(town.walker.height_at(Vector2(point.x,point.z))):
			push_error("[town] N244~246 계단 옆 경계 누락 "+str(probe))
			failed = true
			return
	# N224·225. 목욕탕 쪽 난간부터 대문과 블록담 사이를 지나 36단 위 참까지.
	var lane := PackedVector3Array()
	for t: float in [19.18,20.17,21.12,22.49,23.58,24.47]:
		lane.append(stair.to_global(Vector3(-.055*maxf(t-21.,0.),0,-t)))
	follow_three_lines(lane,.174)
	if failed: return
	for edge: Vector2 in [Vector2(-.665,21.33),Vector2(.665,21.62),Vector2(.785,23.25)]:
		var at := stair.to_global(Vector3(edge.x,0,-edge.y))
		if not town.walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] N224·225 대문·블록담·철문 경계 누락 "+str(edge))
			failed = true
			return
	print("[town] N224·225 대문 앞 세 줄 왕복과 담·철문 충돌 통과")
	# 목욕탕 뒤 내리막에서 삼거리를 돌아 선로 계단 아래까지 중간 초기화 없이 왕복한다.
	var through := HareBath.Lane.centerline()
	var lower := HareBath.Lane.lower_route()
	for point in lower:
		if (point-through[-1]).dot(HareBath.Lane.OUT)>.1 and (lane[-1]-point).dot(HareBath.Lane.OUT)>.1:
			through.append(point)
	lane.reverse()
	through.append_array(lane)
	for t: float in [13.76,12.55,10.02,9.5,8.12,7.69,6.9,2.41,.72]:
		through.append(stair.to_global(Vector3(0,0,-t)))
	follow_three_lines(through,.12)
	if failed: return
	print("[town] 목욕탕 뒤에서 삼거리·대문을 거쳐 선로 계단 아래까지 연속 세 줄 왕복 통과")
	# 보행 격자에 들어 있지 않은 집 장식도 실제 배치한 부재마다 확인한다.
	var pieces: Array[AABB] = []
	# 그래픽 장치가 없으면 MultiMesh가 단위 변환만 반환한다.
	if DisplayServer.get_name()!="headless":
		for batch: MultiMeshInstance3D in stair.find_children("*","MultiMeshInstance3D",true,false):
			var mesh := batch.multimesh
			var axes := stair.global_transform.affine_inverse()*batch.global_transform
			for i in mesh.instance_count:
				var box := (axes*mesh.get_instance_transform(i))*mesh.mesh.get_aabb()
				if box.position.x<.545 and box.end.x>-.545:
					pieces.append(box)
	for offset: float in [-.25,0.,.25]:
		var line := PackedVector3Array([stair.to_global(Vector3(offset,0,-.72))])
		for run: Array in [[.86,2.41,6.08,6.95,5],[6.9,7.69,6.95,7.15,1],[7.69,8.12,7.15,7.35,1],[8.12,9.5,7.35,8.7,6],[10.02,12.55,8.7,10.55,10],[13.76,18.69,10.55,12.81,13]]:
			var count: int = run[4]
			for j in count:
				var t := lerpf(run[0],run[1],(j+.5)/count)
				var step := stair.to_global(Vector3(offset,0,-t))
				var h := town.walker.height_at(Vector2(step.x,step.z))
				var target := lerpf(run[2],run[3],float(j+1)/count)
				if not is_finite(h) or absf(h-target)>.025:
					push_error("[town] 선로 계단 %.2fm 지점 높이 %s, 설계 %s" % [t,h,target])
					failed = true
					return
				if offset==0.:
					var depth := (float(run[1])-float(run[0]))/count
					var clear := AABB(Vector3(-.545,h+.03,-t-depth*.5),Vector3(1.09,1.95,depth))
					for box in pieces:
						if box.intersects(clear):
							push_error("[town] 선로 계단 %.2fm 지점 통행 폭 침범 %s" % [t,box])
							failed = true
							return
				line.append(step)
		for t: float in [2.53,3.52,4.42,5.03,5.73,6.25,6.81]:
			var landing := stair.to_global(Vector3(offset,0,-t))
			if absf(town.walker.height_at(Vector2(landing.x,landing.z))-6.95)>.025:
				push_error("[town] N256 긴 참 높이 오류")
				failed = true
				return
		for point: Vector2 in [Vector2(7.04,7.15),Vector2(7.54,7.15),Vector2(7.85,7.35),Vector2(9.79,8.7)]:
			var foot := stair.to_global(Vector3(offset,0,-point.x))
			var height := town.walker.height_at(Vector2(foot.x,foot.z))
			if not is_finite(height) or absf(height-point.y)>.025:
				push_error("[town] N257 문 앞 긴 두 단 또는 위 참 높이 오류 "+str(point))
				failed = true
				return
		line.append(stair.to_global(Vector3(offset,0,-20.18-offset)))
		line.append(stair.to_global(Vector3(-1.06,0,-20.18-offset)))
		lookout_round_trip(line)
		if failed:
			return
	for probe: Vector2 in [Vector2(-.50,5.908),Vector2(-.81,.18),Vector2(1.61,.42),Vector2(3.2,.52)]:
		var corner := stair.to_global(Vector3(probe.x,0,-probe.y))
		if not town.walker.near_obstacle(Vector2(corner.x,corner.z)):
			push_error("[town] N256·257 담 모서리 또는 안전콘 충돌 누락 "+str(probe))
			failed = true
			return
	for side: float in [-.8,.8]:
		for t: float in [1.05,2.65,3.9,4.92,5.76,6.8]:
			var wall := stair.to_global(Vector3(side,0,-t))
			if is_finite(town.walker.height_at(Vector2(wall.x,wall.z))):
				push_error("[town] N256 옹벽 통과 가능 "+str(wall))
				failed = true
				return
	print("[town] 선로 계단 36단 높이와 윗집 현관 세 줄 왕복 통과")

func check_bath_corner() -> void:
	var bend := PackedVector3Array([Vector3(202.53,0,-114.19),Vector3(201.41,0,-117.17),
			Vector3(200.67,0,-119.16),Vector3(200.94,0,-120.38),Vector3(202.99,0,-121.62),
			Vector3(206.59,0,-123.57),Vector3(211.08,0,-126.02),Vector3(212.7,0,-127.26)])
	for offset: float in [0.,-.33,.33]:
		var line := PackedVector3Array()
		for j in bend.size():
			var axis := bend[maxi(0,j-1)].direction_to(bend[mini(j+1,bend.size()-1)])
			line.append(bend[j]+axis.cross(Vector3.UP)*offset)
		lookout_round_trip(line)
		if failed:
			return
	print("[town] 목욕탕 삼거리 아래 현관에서 윗창을 돌아 학교 쪽으로 세 줄 왕복 통과")

func check_tide_cafe() -> void:
	var cafe := town.walker.tide_cafe
	if not cafe:
		push_error("[town] 목욕탕 위 찻집 누락")
		failed = true
		return
	for j in 41:
		var x := lerpf(.67,10.27,j/40.)
		var rail := cafe.to_global(Vector3(x,0,1.346))
		var foot := cafe.to_global(Vector3(x,0,.78))
		var top := town.walker.height_at(Vector2(foot.x,foot.z))
		if not town.walker.near_obstacle(Vector2(rail.x,rail.z)) or not is_finite(top) or absf(top-foot.y)>.02:
			push_error("[town] 찻집 난간 또는 툇마루 높이 불일치 "+str(x))
			failed = true
			return
	for x: float in [6.065,7.27,9.671]:
		var planter := cafe.to_global(Vector3(x,0,1.78))
		var curb := cafe.to_global(Vector3(x,0,1.96))
		if not cafe.blocked(Vector2(planter.x,planter.z)) or cafe.blocked(Vector2(curb.x,curb.z)):
			push_error("[town] 찻집 화분 아래 통행 폭 오류")
			failed = true
			return
	for j in 9:
		var end := cafe.to_global(Vector3(10.272,0,.16+j*.14))
		if not town.walker.near_obstacle(Vector2(end.x,end.z)):
			push_error("[town] 찻집 툇마루 끝 난간 누락")
			failed = true
			return
	for offset: float in [0.,-.21,.21]:
		var line := PackedVector3Array()
		for p: Vector2 in [Vector2(-.3,1.42),Vector2(.26,.889),Vector2(.89,.77),Vector2(9.73,.77)]:
			line.append(cafe.to_global(Vector3(p.x,0,p.y+offset)))
		lookout_round_trip(line)
		if failed:
			return
		var road := PackedVector3Array()
		for i in range(25,40):
			road.append(town.walker.press.road[i]+cafe.basis.z*offset)
		lookout_round_trip(road)
		if failed:
			return
	print("[town] 찻집 툇마루와 아래 비탈길 세 줄 왕복·바닥 높이·난간과 화분 경계 통과")

func check_print_row() -> void:
	const Corner := preload("res://world/districts/hillside/OrchardCorner.gd")
	var front := Corner.street()
	var press := town.walker.press
	for x: float in [3.6,4.55,5.51,8.67,9.11]:
		var pot := front*Vector3(x,0,.402)
		var pass_at := front*Vector3(x,0,1.04)
		if not press.blocked(Vector2(pot.x,pot.z)) or press.blocked(Vector2(pass_at.x,pass_at.z)):
			push_error("[town] 판화 공방 맞은편 화분 경계 오류 "+str(x))
			failed = true
			return
	for z: float in [1.42,1.98,2.59]:
		lookout_round_trip(PackedVector3Array([front*Vector3(.6,0,z),front*Vector3(10,0,z)]))
		if failed:
			return
	var step := Vector3(158.794,22.31,-107.512)
	var up := Vector3(-.05,0,-.999)
	var door := Corner.next_wall()*Vector3(.62,0,.579)
	for dx: float in [-.14,0.,.14]:
		var base := step+Vector3.RIGHT*dx
		lookout_round_trip(PackedVector3Array([base-up*.35,base+up*1.067,door]))
		if failed:
			return
	print("[town] 판화 공방 맞은편 화분과 옆집 세 단·꺾인 문 앞 왕복 통과")

func check_dye_lane() -> void:
	const Bend := preload("res://world/districts/shopping/DyeBend.gd")
	for test: Vector3 in [Bend.POST,Vector3(1.,0.,.84),Vector3(6.85,0.,.84)]:
		var base := Bend.frame()*test
		var side_at := Bend.frame()*(test+Vector3.BACK*.62)
		if not Bend.blocked(Vector2(base.x,base.z)) or Bend.blocked(Vector2(side_at.x,side_at.z)):
			push_error("[town] 염색집 맞은편 전봇대나 석축 경계 누락")
			failed = true
			return
	# 긴 순환길의 마지막 계단을 내려와 석축 모서리를 돌 때도 통과해야 한다.
	lookout_round_trip(PackedVector3Array([Vector3(131.266,0,-99.794),Vector3(131.843,0,-99.118)]))
	if failed:
		return
	var axis := HareDye.ALONG.normalized()
	var side := Vector2(-axis.y,axis.x)
	for shift: float in [-.24,0.,.24]:
		var path := PackedVector3Array()
		for e: Array in HareDye.EDGE:
			var rim := HareDye.START+axis*float(e[0])+side*float(e[2])
			var at := rim+side*(.87+shift)
			var h := town.walker.height_at(at)
			if not is_finite(h) or not HareDye.blocked(rim-side*HareDye.INSET) or HareDye.blocked(at):
				push_error("[town] 염색집 판담 경계 또는 보행면 누락 "+str(at))
				failed = true
				return
			path.append(Vector3(at.x,0,at.y))
		lookout_round_trip(path)
		if failed:
			return
	print("[town] 염색집 판담 경계와 윗길 세 줄 왕복 통과")

func check_bay_lane() -> void:
	check_dye_lane()
	if failed:
		return
	var hill := town.walker.hill
	var start := Vector3(118.54,0,-84.34)
	var end := Vector3(129.88,0,-97.09)
	var axis := (end-start).normalized()
	var side := axis.cross(Vector3.UP)
	for x: float in [1.06,3.4,6.8,10.64]:
		var p := start+axis*x-side*.08
		var at := Vector2(p.x,p.z)
		var height := town.walker.height_at(at+Vector2(side.x,side.z)*.4)
		if not is_finite(height) or not hill.blocked(at,height) or hill.blocked(at+Vector2(side.x,side.z)*.4,height):
			push_error("[town] 해협 갈림길 돌담 경계 오류 %s"%at)
			failed = true
			return
	for i in 19:
		var p := start+axis*(9.6+i*.1)+side*1.44
		var at := Vector2(p.x,p.z)
		if not hill.blocked(at,28.3) or hill.blocked(at-Vector2(side.x,side.z)*.42,28.3):
			push_error("[town] 염색집 옆 난간 또는 통로 확인 필요 %s"%at)
			failed = true
			return
	# 좁은 구간만 바다 쪽으로 비켜 걷고 염색집 앞에서 다시 펼친다.
	for offset: float in [-.7,0.,.7]:
		var narrow := side*(.68+offset*.51)
		lookout_round_trip(PackedVector3Array([start+axis*.6+side*(.55+offset*.25),start+axis*1.9+narrow,
			start+axis*10.95+narrow,
			start+axis*13.8+side*offset,end-axis*.6+side*offset]))
		if failed:
			return
	# 자동 경로가 다른 산길로 우회해도 두 담 사이 갈림길 통과는 직접 확인한다.
	lookout_round_trip(PackedVector3Array([Vector3(112.51,0,-77.92),Vector3(115.42,0,-80.05),
		Vector3(116.05,0,-81.43),Vector3(117.84,0,-83.62),start+side*.55,
		start+axis*2.+side*.68,start+axis*10.95+side*.68,end-axis*.6]))
	if not failed:
		print("[town] 해협 계단 위 염색집 내리막 세 줄과 나팔꽃 돌담부터 갈림길 왕복 통과")

func check_bay_stairs() -> void:
	var hill := town.walker.hill
	const BayEntry := preload("res://world/districts/hillside/BayEntry.gd")
	var entry := hill.get_node_or_null("BayEntry") as BayEntry
	if not entry:
		push_error("[town] 해협 계단 위층 현관 누락. 주택 자료를 다시 생성해 주세요.")
		failed = true
		return
	var span := entry.hinge.distance_to(entry.latch)
	if span<.95 or span>1.22 or absf(entry.position.y+.04-BayEntry.DOOR.y)>.001:
		push_error("[town] 해협 계단 현관 문턱과 쪽문 폭 확인 필요")
		failed = true
		return
	for i in 11:
		var p := entry.hinge.lerp(entry.latch,i*.1)
		if not hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 해협 계단 쪽문 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 해협 계단 위층 현관과 쪽문 경계 11곳 통과")
	check_east_branch("bay_stairs","역 뒤 종이등 거리에서 해협 계단 143단","walk",226,143,
		PackedVector2Array([Vector2(152.54,-50.44),Vector2(152.08,-51.8)]),2)

func check_east_branch(lane: String,title: String,key: String,count: int,rises: int,points: PackedVector2Array,rail_count := 3) -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var walker := town.walker
	var expected := points.size()+count
	for record: Dictionary in records:
		if record.lane != lane:
			continue
		if record.lips.size()!=rises or record.rails.size()!=rail_count:
			push_error("[town] %s 계단 또는 난간 누락" % title)
			failed = true
			return
		for row: Array in record[key]:
			var p := Vector2(row[0],-row[1])
			# 산길의 급한 굽이는 도로 중심선과 포장 삼각형 사이에 최대 7 cm 차이가 있다.
			var tolerance := .085 if lane=="LN040" and row[2]<69. else .035
			if absf(walker.height_at(p)-row[2])>tolerance:
				push_error("[town] %s 디딤 높이 %s" % [title,p])
				failed = true
				return
			points.append(p)
		for rail: Array in record.rails:
			for i in range(1,rail.size()):
				var a: Array = rail[i-1]
				var b: Array = rail[i]
				if lane=="piano_lane" and rail==record.rails[0] and i>HareHill.LemonBend.FIRST and i<=HareHill.LemonBend.LAST:
					# 이 구간은 레몬 전망터로 꺾어 들어간다. 입구 폭은 왕복으로 확인한다.
					continue
				var gate: Array = record.gates[record.rails.find(rail)] if lane=="upper_bend" and rail!=record.rails[-1] else []
				if gate and i>gate[0] and i<=gate[1]:
					var from: Array = rail[gate[0]]
					var to: Array = rail[gate[1]]
					if walker.hill.blocked(Vector2(from[0]+to[0],-from[1]-to[1])*.5,(from[2]+to[2])*.5):
						push_error("[town] 처마길 층계참이나 빈집 마당 입구 막힘")
						failed = true
						return
					continue
				if not walker.hill.blocked(Vector2(a[0]+b[0],-a[1]-b[1])*.5,(a[2]+b[2])*.5):
					push_error("[town] %s 난간 누락 %s" % [title,str(a)])
					failed = true
					return
	if points.size()!=expected:
		push_error("[town] %s 누락" % title)
		failed = true
		return
	if lane=="LN040":
		points.append(Vector2(46.21,-222.19))
		points.append(Vector2(47.52,-223.38))
	if lane=="ridge_link":
		points.append(Vector2(73.65,-112.02))
		points.append(Vector2(74.31,-113.10))
	if lane=="tile_pass":
		points.append(Vector2(98.5,-100.58))
		points.append(Vector2(97.48,-99.94))
	if lane=="bay_stairs":
		points.append(Vector2(119.05,-83.89))
		points.append(Vector2(121.71,-86.89))
	if lane=="port_link":
		points.append(Vector2(.62,-61.66))
		points.append(Vector2(-.06,-62.25))
		points.append(Vector2(2.65,-65.67))
	if lane=="piano_lane":
		# 마지막 단에서 돌담 끝까지 도로와 난간이 만나는 구간도 왕복한다.
		points.append(Vector2(4.03,-67.71))
		points.append(Vector2(9.09,-74.14))
		points.append(Vector2(16.69,-83.79))
		points.append(Vector2(28.85,-100.37))
	for offset: float in [0.,-.24,.24]:
		var path := PackedVector3Array()
		for i in range(points.size()):
			var tangent := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
			var p := points[i]+tangent.normalized().orthogonal()*offset
			path.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		for direction in range(2):
			follow(path)
			if failed:
				return
			if lane=="east_ridge" and direction==0 and offset==0.:
				check_ridge_seat()
				if failed:
					return
			path.reverse()
	print("[town] %s 세 줄 왕복과 난간 통과" % title)

func check_needle_lane() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var passage: Array = []
	for record: Dictionary in records:
		if record.lane=="needle_lane" and record.lips.size()==24:
			passage = record.passage
	if passage.size()!=39:
		push_error("[town] 동쪽 샛길 단면 누락")
		failed = true
		return
	for d: float in [0.,-.08,.08]:
		var line := PackedVector3Array([Vector3(344.27,0,-204.92),Vector3(345.27,0,-204.96),Vector3(346.68,0,-205.47)])
		for row: Array in passage:
			var at := Vector2(row[0],-row[1])
			if d==0. and absf(town.walker.height_at(at)-row[2])>.02:
				push_error("[town] 동쪽 샛길 디딤면 "+str(row))
				failed = true
				return
			line.append(Vector3(at.x,0,at.y+d))
		line.append(Vector3(360.7,0,-208.37))
		line.append(Vector3(361.07,0,-207.45) if d>0. else Vector3(360.54,0,-209.0))
		lookout_round_trip(line)
		if failed:
			return
	print("[town] 동쪽 샛길 24단·위아래 골목 왕복 통과")

func check_east_climb() -> void:
	var walker := town.walker
	var line := PackedVector2Array()
	var lanes := {}
	for lane: Dictionary in town.world.lanes:
		lanes[lane.id] = lane.pts
	var lower: Array = lanes.LN043.duplicate()
	lower.reverse()
	for p: Array in lower:
		line.append(Vector2(p[0],-p[1]))
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var count := 0
	for record: Dictionary in records:
		if record.lane != "east_climb":
			continue
		count = record.lips.size()
		for p: Array in record.walk:
			line.append(Vector2(p[0],-p[1]))
		for lip: Array in record.lips:
			var mid := Vector2(lip[0]+lip[3],-lip[1]-lip[4])*.5
			var tread := mid+Vector2(lip[6],-lip[7])*.15
			if absf(walker.height_at(tread)-lip[2])>.02:
				push_error("[town] 동쪽 계단 높이 불일치 %s" % tread)
				failed = true
				return
	if count != 58:
		push_error("[town] 동쪽 비탈 계단 수 %d" % count)
		failed = true
		return
	for p: Array in lanes.LN025:
		line.append(Vector2(p[0],-p[1]))
		if p[0]<341:
			break
	for offset: float in [0.,-.24,.24]:
		var route := PackedVector3Array()
		for i in range(line.size()):
			var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
			var p := line[i]+tangent.normalized().orthogonal()*offset
			route.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	# B2121의 낮은 쪽 길에서 돌담 위 문 앞까지 오른 뒤 같은 길로 돌아온다.
	var porch := PackedVector3Array([Vector3(358.19,16.40,-215.078),Vector3(357.906,16.52,-214.857),
		Vector3(357.669,16.69,-214.672),Vector3(357.515,16.86,-214.552)])
	for p in porch:
		var h := walker.height_at(Vector2(p.x,p.z))
		if not is_finite(h) or absf(h-p.y)>.02:
			push_error("[town] 동쪽 돌담 현관 단차 확인 %s"%p)
			failed = true
			return
	walker.reset()
	walker.foot_y = porch[0].y
	walker.eye = porch[0]+Vector3.UP*walker.EYE
	follow(porch)
	porch.reverse()
	follow(porch)
	if failed:
		return
	const Reed := preload("res://world/districts/hillside/ReedHouse.gd")
	var step := Reed.AT+Reed.FRONT*.946
	var road := Reed.AT+Reed.FRONT*1.6
	var landing := walker.height_at(Vector2(step.x,step.z))
	if not is_finite(landing) or absf(landing-20.94)>.015:
		push_error("[town] 갈대발 집 앞 디딤돌 확인")
		failed = true
		return
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(road.x,road.z))
	walker.eye = Vector3(road.x,walker.foot_y+walker.EYE,road.z)
	follow(PackedVector3Array([step,road]))
	if failed:
		return
	print("[town] 갈대발 집 문 앞 디딤돌 왕복 통과")
	print("[town] 동쪽 돌담 위 현관 세 단 왕복 통과")
	print("[town] 철길 전망길부터 윗골목까지 동쪽 58단 세 줄 왕복 통과")

func check_east_steps() -> void:
	var walker := town.walker
	var shop := preload("res://world/districts/east/ClockShop.gd")
	for u: float in [1.29,1.48,1.66]:
		var approach := PackedVector3Array([shop.location(u,2.13),shop.location(u,.55),shop.location(.55,.55)])
		walker.reset()
		walker.foot_y = shop.BASE.y
		walker.eye = approach[0]+Vector3.UP*walker.EYE
		for direction in range(2):
			follow(approach)
			if failed or absf(walker.foot_y-shop.BASE.y)>.015:
				push_error("[town] 시계점 쪽문과 계단 참 높이 또는 통로 확인")
				failed = true
				return
			approach.reverse()
	for post: Vector3 in [shop.location(.147,.53),Vector3(348.09,13.12,-180.48)]:
		if not walker.hill.blocked(Vector2(post.x,post.z),post.y):
			push_error("[town] 시계점 옆 단차 난간 누락")
			failed = true
			return
	for at: Vector3 in [shop.location(.55,0),shop.location(2.47,.33)]:
		if is_finite(walker.height_at(Vector2(at.x,at.z))):
			push_error("[town] 시계점 안쪽 또는 화분 통과")
			failed = true
			return
	print("[town] 시계점 쪽문 세 줄 왕복과 위아래 난간 통과")
	var line := PackedVector2Array([Vector2(341.43,-178.93),Vector2(344,-179.5),
		Vector2(346.22,-179.8),Vector2(346.73,-178.76),Vector2(349.49,-173.47),
		Vector2(352.25,-166.56),Vector2(352.88,-164.99)])
	for offset: float in [0.,-.44,.44]:
		var route := PackedVector3Array()
		for i in range(line.size()):
			var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
			var p := line[i]+tangent.normalized().orthogonal()*offset
			route.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	for j in range(11):
		var p := Vector2(353.215,-164.146)+Vector2(.928,-.371)*(-2.36+j*.42)
		if not walker.hill.blocked(p,7.8):
			push_error("[town] 동쪽 철길 전망 난간 누락 %s"%p)
			failed = true
			return
	var seat := Town.TrainSeat
	var center := seat.CENTER
	var approach := center+seat.FACE*.93
	follow(PackedVector3Array([Vector3(346.2,0,-179.8),Vector3(349.49,0,-173.47),
		Vector3(352.88,0,-164.99),approach]))
	if failed:
		return
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(seat.REST)>.01 or not walker.near_obstacle(Vector2(center.x,center.z)):
		push_error("[town] 철길 벤치 앉기와 몸통 충돌 확인")
		failed = true
		return
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(walker.eye)>.01:
		push_error("[town] 철길 벤치 일어서기 확인")
		failed = true
		return
	print("[town] 동쪽 굽이·LN017 32단 세 줄 왕복과 전망 난간 통과")

func check_east_bridges() -> void:
	var walker := town.walker
	var line := PackedVector2Array([Vector2(311.15,-190.17),Vector2(312.62,-187.72),
		Vector2(313.9,-184.2),Vector2(316.0,-181.2),Vector2(318.1,-178.55),Vector2(318.75,-176.7),
		Vector2(319.5,-174.2),Vector2(320.0,-172.4),Vector2(320.2,-170.4),
		Vector2(322.18,-169.68),Vector2(324.57,-170.55),Vector2(341.43,-178.93),Vector2(344,-179.5)])
	for offset: float in [0.,-.18,.18]:
		var route := PackedVector3Array()
		for i in range(line.size()):
			var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
			var p := line[i]+tangent.normalized().orthogonal()*offset
			route.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	for door: Array in [[319.86,16.22,-164.48,-.442,-.897,.73]]:
		var at := Vector3(door[0],door[1],door[2])
		var front := Vector3(door[3],0,door[4])
		var start := at+front*3.75
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		follow(PackedVector3Array([at+front*.55]))
		if failed:
			return
		for side: float in [-1.,1.]:
			var p := at+front*.54+Vector3.UP.cross(front)*side*float(door[5])
			if not walker.hill.blocked(Vector2(p.x,p.z),at.y) or absf(walker.foot_y-at.y)>.16:
				push_error("[town] 동쪽 현관 다리 난간·문턱 확인 %s"%p)
				failed = true
				return
		follow(PackedVector3Array([start]))
		if failed:
			return
	print("[town] LN112·LN048 내리막 세 줄과 아파트 현관 다리 왕복 통과")

# 참배 돌계단에서 집 앞길과 돌단 열한 개를 지나 아파트 현관 다리와 위 골목까지
func check_upper_lane() -> void:
	var walker := town.walker
	var origin := Vector2(297.5,156.4)
	var u := Vector2(.9024,.4309)
	var n := Vector2(.4309,-.9024)
	for shift: float in [-.2,0.,.2]:
		var route := PackedVector3Array()
		for item: Vector2 in [Vector2(-2.9,.80),Vector2(-1.1,.80),Vector2(.6,.90),Vector2(6.,.96),Vector2(12.,.96),Vector2(17.6,.92),Vector2(18.8,.82),Vector2(22.4,.82),Vector2(23.35,.80)]:
			var p := origin+u*item.x+n*(item.y+shift)
			route.append(Vector3(p.x,0,-p.y))
		route.append(Vector3(318.7,0,-167.7))
		route.append(Vector3(319.4,0,-169.4))
		for p: Vector3 in route:
			if not is_finite(walker.height_at(Vector2(p.x,p.z))):
				push_error("[town] 집 앞길 바닥 없음 "+str(p))
				failed = true
				return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in 2:
			follow(route)
			if failed:
				return
			route.reverse()
	print("[town] 돌계단 동쪽 집 앞길과 돌단, 위 골목 세 줄 왕복 통과")
	# 이야기에서 지나가는 아파트 공용 계단: 서쪽 빈터에서 외복도와 두 계단을 지나 집 앞길까지
	var foot := Vector2(314.3,-161.6)
	var down := Vector2(5.9,12.2).normalized()
	var out := Vector2(-down.y,down.x)
	# 빈터는 헐린 집 B2508의 터라서 주택 진입 검사에서 뺀다.
	for i in town.house_polys.size():
		if Geometry2D.is_point_in_polygon(Vector2(313.,155.),town.house_polys[i]):
			town.house_polys[i] = PackedVector2Array()
	for shift: float in [-.2,0.,.2]:
		var climb := PackedVector3Array()
		for item: Vector2 in [Vector2(12.1,8.4),Vector2(12.3,3.0),Vector2(13.8,2.2),Vector2(13.85,.66+shift),Vector2(9.4,.66+shift),Vector2(4.4,.66+shift),Vector2(.6,.66+shift),Vector2(-.6,.66+shift),Vector2(-1.5,.66+shift),Vector2(-1.55,2.6)]:
			var p := foot+down*item.x+out*item.y
			climb.append(Vector3(p.x,0,p.y))
		for p: Vector3 in climb:
			if not is_finite(walker.height_at(Vector2(p.x,p.z))):
				push_error("[town] 아파트 바깥 계단 바닥 없음 "+str(p))
				failed = true
				return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(climb[0].x,climb[0].z))
		walker.eye = Vector3(climb[0].x,walker.foot_y+walker.EYE,climb[0].z)
		for direction in 2:
			follow(climb)
			if failed:
				return
			climb.reverse()
	print("[town] 아파트 바깥 계단과 2층 복도, 집 앞길 세 줄 왕복 통과")

# 돌문에서 마당을 지나 동쪽 문의 돌계단으로 골목까지, 그리고 手水舎 바닥까지 걷는다.
func check_shrine_east() -> void:
	var walker := town.walker
	var ways := [[Vector2(275.2,193.2),Vector2(273.6,197.6),Vector2(272.0,202.0),Vector2(270.8,206.0),Vector2(276.4,210.9),Vector2(282.6,213.9),Vector2(287.8,216.1),Vector2(293.4,216.8),Vector2(300.4,218.35),Vector2(301.2,218.6),Vector2.ZERO,Vector2(307.35,223.35),Vector2(307.8,222.4),Vector2(307.8,221.0),Vector2(307.9,218.6)],
		[Vector2(307.2,224.2),Vector2(306.7,226.0),Vector2(305.6,230.0),Vector2(304.4,235.4),Vector2(303.7,238.6),Vector2(303.55,241.0),Vector2(303.55,243.6),Vector2(303.8,245.2)],
		[Vector2(297.4,217.3),Vector2(293.6,212.6),Vector2(292.5,210.9),Vector2(291.0,211.0)]]
	# 돌계단은 가운데 손잡이의 양쪽을 따로 오르내린다.
	var stair := preload("res://world/districts/east/GateStone.gd")
	var foot := stair.EXIT_AT+stair.EXIT_AXIS*(.7+stair.COUNT*stair.RUN)
	var across := stair.EXIT_AXIS.cross(Vector3.UP)
	var past := ways.pop_front() as Array
	var bend := past.find(Vector2.ZERO)
	for side: float in [-.57,.53]:
		var way := past.duplicate()
		way.remove_at(bend)
		for at: Vector3 in [foot+across*side,stair.EXIT_AT-stair.EXIT_AXIS*.4+across*side]:
			way.insert(bend,Vector2(at.x,-at.z))
		ways.append(way)
	if is_finite(walker.height_at(Vector2(stair.EXIT_AT.x,stair.EXIT_AT.z)+Vector2(stair.EXIT_AXIS.x,stair.EXIT_AXIS.z)*3.)):
		push_error("[town] 돌계단 손잡이를 뚫고 지나감")
		failed = true
		return
	for way: Array in ways:
		# 손잡이 옆은 한 사람 폭이라 덜 비켜 걷는다.
		var sway := .06 if way.size()>10 else .2
		for shift: float in [-sway,0.,sway]:
			var route := PackedVector3Array()
			for p: Vector2 in way:
				route.append(Vector3(p.x-shift*.35,0,-p.y-shift*.94))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 신사 동쪽 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	print("[town] 신사 돌문과 마당, 手水舎, 동쪽 돌계단 세 줄 왕복 통과")

# 신사 아래 자갈 공터를 윗마당 문에서 북동쪽 어귀까지, 찻집 문 앞 네 단까지 걷는다.
func check_tea_lane() -> void:
	var walker := town.walker
	var ways := [[Vector2(296.0,188.2),Vector2(295.9,189.4),Vector2(295.75,190.4),Vector2(297.5,192.0),Vector2(301.6,192.0),Vector2(303.0,196.0),Vector2(307.6,200.6),Vector2(309.4,200.9),Vector2(311.2,200.9),Vector2(311.4,196.0),Vector2(311.3,191.0)],
		[Vector2(311.9,189.3),Vector2(312.9,186.4),Vector2(314.0,182.4),Vector2(314.2,180.9),Vector2(313.2,180.65),Vector2(312.15,180.3)]]
	for way: Array in ways:
		for shift: float in [-.12,0.,.12]:
			var route := PackedVector3Array()
			for p: Vector2 in way:
				route.append(Vector3(p.x+shift,0,-p.y-shift))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 자갈 공터와 찻집 앞 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	print("[town] 신사 아래 자갈 공터와 찻집 문 앞 세 줄 왕복 통과")

# 위 골목 동쪽 끝에서 북쪽 집 마당으로 오르는 스물두 단
func check_hill_end() -> void:
	var walker := town.walker
	for shift: float in [-.15,0.,.15]:
		var route := PackedVector3Array()
		for p: Vector2 in [Vector2(346.6,180.6),Vector2(345.05,182.0),Vector2(343.4,187.5),Vector2(343.15,188.35)]:
			route.append(Vector3(p.x+shift,0,-p.y))
		for p: Vector3 in route:
			if not is_finite(walker.height_at(Vector2(p.x,p.z))):
				push_error("[town] 언덕 동쪽 끝 바닥 없음 "+str(p))
				failed = true
				return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in 2:
			follow(route)
			if failed:
				return
			route.reverse()
	print("[town] 언덕 동쪽 끝 스물두 단 세 줄 왕복 통과")
	# 어귀의 북쪽 비탈과 남쪽 계단을 따로 오르내리고, 사이의 턱도 넘어 본다.
	for way: Array in [[Vector2(341.6,180.0),Vector2(343.5,180.2),Vector2(345.6,180.5),Vector2(346.6,180.5)],
			[Vector2(341.8,178.3),Vector2(343.3,178.4),Vector2(345.2,178.8),Vector2(346.3,179.4)],
			[Vector2(341.6,180.0),Vector2(343.6,179.9),Vector2(344.3,178.7),Vector2(346.3,179.4)]]:
		var route := PackedVector3Array()
		for p: Vector2 in way:
			route.append(Vector3(p.x,0,-p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in 2:
			follow(route)
			if failed:
				return
			route.reverse()
	print("[town] 위 골목 어귀의 비탈과 계단 왕복 통과")

# [구역 E01]
# 본통 가게 앞에 내놓은 물건은 막고, 그 앞의 길은 양방향으로 비어 있어야 한다.
func check_street_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("StreetGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 본통 가게 앞 물건 충돌 누락 "+str(p))
			failed = true
			return
	for shift: float in [-1.6,0.,1.6]:
		var route := PackedVector3Array()
		for at: Vector2 in [Vector2(270.5,-74.6),Vector2(278.6,-78.0),Vector2(289.1,-82.1),Vector2(297.4,-85.6)]:
			var p := at+Vector2(.383,.924)*shift
			route.append(Vector3(p.x,walker.height_at(p),p.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 본통 가게 앞 세 줄 왕복 통과")

# 상점가 서쪽 입구. 깃발과 안내판은 막고, 광장에서 들어오는 길과 골함석집 모퉁이를 도는 길은 비어 있어야 한다.
func check_mouth_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("MouthGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 상점가 입구 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(247.0,-67.6),Vector2(255.0,-70.9),Vector2(263.0,-74.0),Vector2(268.5,-75.6)],
			[Vector2(247.8,-65.0),Vector2(256.2,-67.7),Vector2(264.0,-70.8)],
			[Vector2(255.0,-70.9),Vector2(254.2,-73.0),Vector2(252.9,-75.6),Vector2(251.6,-78.6)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 상점가 입구 물건 사이 세 줄 왕복 통과")

# 상점가 가운데(N277). 새 입간판·궤짝·화분은 막고, 철판구이집 문 앞과 북쪽 셔터 앞은 비어 있어야 한다.
func check_mid_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("MidGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 상점가 가운데 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(278.0,-76.2),Vector2(278.65,-74.65)],[Vector2(278.0,-79.9),Vector2(283.6,-82.2),Vector2(288.5,-84.1)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 상점가 가운데 물건 사이 왕복 통과")

# 상점가 동쪽(N269). 깃발·의자·화분·자전거는 막고, 약국 문 앞과 양쪽 가게 앞줄은 비어 있어야 한다.
func check_east_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("EastGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 상점가 동쪽 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(284.6,-82.6),Vector2(289.6,-84.7),Vector2(297.0,-87.6)],[Vector2(286.4,-78.4),Vector2(289.6,-80.0),Vector2(297.0,-83.0)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 상점가 동쪽 물건 앞 두 줄 왕복 통과")

# 상점가 남쪽 뒷골목 어귀. 가스통과 실외기, 자전거는 막고 골목 가운데와 어귀는 두 줄로 오갈 수 있어야 한다.
func check_rear_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("RearGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 뒷골목 어귀 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(264.6,-71.4),Vector2(265.25,-68.6),Vector2(266.85,-61.5),Vector2(268.3,-56.6)],[Vector2(266.4,-71.0),Vector2(265.60,-68.4),Vector2(267.15,-61.6),Vector2(268.5,-56.8)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 뒷골목 어귀 물건 앞 두 줄 왕복 통과")

# 육교 아래 큰길 양쪽 보도. 정류장·벤치·기댄 팻말 앞과 난간 안쪽 표지·자전거·노란 막대 옆을 오간다.
func check_bridge_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("BridgeGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 육교 둘레 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(233.4,-81.9),Vector2(236.6,-83.3),Vector2(241.9,-87.1),Vector2(247.5,-92.9),Vector2(253.2,-97.0),Vector2(257.2,-98.7),Vector2(262.0,-101.9)],
			[Vector2(252.9,-82.0),Vector2(257.6,-86.0),Vector2(261.6,-86.9),Vector2(264.6,-89.2),Vector2(270.4,-91.8),Vector2(277.2,-95.4),Vector2(282.6,-98.6)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 육교 둘레 양쪽 보도 왕복 통과")

# 큰길에서 보이는 찻집과 흰 3층집 뒷벽 앞 보도. 화분을 놓은 뒤에도 두 줄로 오갈 수 있어야 한다.
func check_shop_backs() -> void:
	var walker := town.walker
	for shift: float in [1.45,1.95]:
		var route := PackedVector3Array()
		for at: Vector2 in [Vector2(291.9,-103.3),Vector2(286.1,-99.8),Vector2(282.5,-97.6),Vector2(276.6,-93.9)]:
			var p := at+Vector2(-.527,-.850)*shift
			route.append(Vector3(p.x,walker.height_at(p),p.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 찻집 뒤 화분 옆 보도 두 줄 왕복 통과")

# 육교 계단 발치. 세워 둔 자전거와 스쿠터는 막고, 그 사이로 계단을 오르내리는 길은 비어 있어야 한다.
func check_stair_parking() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("StairCorner").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 계단 앞 자전거·칠판 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(268.5,-73.8),Vector2(267.5,-76.6),Vector2(267.25,-79.6)],[Vector2(262.4,-74.0),Vector2(266.2,-75.0),Vector2(271.2,-76.4)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 육교 계단 앞 두 줄 왕복 통과")

# [구역 E02]
# [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
# N172 큰 계단 밑 찻길과 N129 학교 옆길. 넓어진 폭을 세 줄로 오가고 석축·난간으로는 못 들어간다.
func check_school_road() -> void:
	var walker := town.walker
	for row: Array in [[[Vector2(226.4,129.2),Vector2(229.0,128.6),Vector2(231.8,128.0),Vector2(235.4,127.95),Vector2(238.2,127.6)],[-.95,0.,.95]],
		[[Vector2(241.1,155.6),Vector2(240.9,158.5),Vector2(240.95,162.0),Vector2(241.2,166.0)],[-.8,0.,.55]]]:
		for shift: float in row[1]:
			var route := PackedVector3Array()
			for p: Vector2 in row[0]:
				route.append(Vector3(p.x+(shift if p.y>150. else 0.),0,-p.y-(shift if p.y<150. else 0.)))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 큰 계단 밑 길 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	# 선 자리(x, 북쪽 y)에서 미는 방향과 넘지 말아야 할 선
	for push: Array in [[Vector2(231.8,128.2),Vector2(0,1),129.75],[Vector2(236.5,128.4),Vector2(0,1),129.70],[Vector2(231.8,128.2),Vector2(0,-1),126.05],[Vector2(240.9,159.6),Vector2(1,0),243.1],[Vector2(240.9,157.0),Vector2(-1,0),239.45]]:
		var at: Vector2 = push[0]
		var way: Vector2 = push[1]
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(at.x,-at.y))
		walker.eye = Vector3(at.x,walker.foot_y+walker.EYE,-at.y)
		for i in 240:
			walker.move(Vector3(way.x,0,-way.y),1./60)
		var reached := Vector2(walker.eye.x,-walker.eye.z).dot(way.abs())
		if (reached-push[2])*(way.x+way.y)>0.:
			push_error("[town] 큰 계단 밑 길 벽 통과 %s → %s"%[at,walker.eye])
			failed = true
			return
	print("[town] 큰 계단 밑 찻길과 학교 옆길 세 줄 왕복·벽 충돌 통과")

# [구역 E11]
# 신사 북동쪽 모퉁이를 돌아 동쪽 골목까지, 모퉁이에서 신사 뒤 윗길로 오르는 열다섯 단까지 걷는다.
func check_shrine_corner() -> void:
	var walker := town.walker
	var ways := [[Vector2(303.55,241.0),Vector2(303.7,243.4),Vector2(304.3,245.2),Vector2(306.0,246.5),Vector2(309.6,247.4),Vector2(313.6,248.5),Vector2(317.0,249.7),Vector2(320.6,250.8),Vector2(323.4,251.6)],
		[Vector2(303.7,243.4),Vector2(303.95,245.9),Vector2(303.4,247.7),Vector2(302.5,249.6),Vector2(302.3,250.2)]]
	for way: Array in ways:
		for shift: float in [-.15,0.,.15]:
			var route := PackedVector3Array()
			for p: Vector2 in way:
				route.append(Vector3(p.x+shift*.6,0,-p.y+shift*.6))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 신사 북동쪽 골목 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	print("[town] 신사 북동쪽 골목과 뒷길 열다섯 단 세 줄 왕복 통과")

# 신사 북동쪽 골목을 동쪽 사거리까지, 그 사이의 돌계단 둘을 참까지 걷는다.
func check_corner_east() -> void:
	var walker := town.walker
	var ways := [[Vector2(319.0,250.3),Vector2(323.5,251.65),Vector2(327.8,253.0),Vector2(332.0,254.4),Vector2(336.4,255.4),Vector2(340.7,256.5),Vector2(345.2,257.1),Vector2(348.6,257.6)],
		[Vector2(331.6,254.4),Vector2(330.85,255.5),Vector2(328.4,254.66),Vector2(327.9,254.48)],
		[Vector2(331.7,254.5),Vector2(332.25,255.76),Vector2(334.4,256.32),Vector2(336.2,256.95),Vector2(338.4,257.55)]]
	for i in ways.size():
		for shift: float in ([-.2,0.,.2] if i==0 else [-.1,0.,.1]):
			var route := PackedVector3Array()
			for p: Vector2 in ways[i]:
				route.append(Vector3(p.x-shift*.3,0,-p.y-shift*.95))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 동쪽 골목 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	print("[town] 신사 북동쪽에서 동쪽 사거리까지와 돌계단 둘 세 줄 왕복 통과")
# [구역 E14]
# 본통 동쪽. 자리는 Arcade.gd처럼 길을 따라 동쪽 a, 남쪽 거리 s로 적는다.
func check_east_street() -> void:
	var walker := town.walker
	var street := town.get_node("EastStreet")
	for part: String in ["EastStreet","EastSouth"]:
		for foot: Vector3 in town.get_node(part).feet:
			walker.foot_y = foot.y
			if not walker.near_obstacle(Vector2(foot.x,foot.z)):
				push_error("[town] 본통 동쪽 가게 앞 물건 충돌 누락 %s"%foot)
				failed = true
	# 새 앞면, 가림벽, 울타리와 헐린 집 안쪽 벽은 들어갈 수 없다.
	for at: Vector2 in [Vector2(30.,-4.1),Vector2(34.,-4.5),Vector2(39.,-4.4),Vector2(43.,-4.4),Vector2(53.,-4.2),Vector2(58.,-4.2),Vector2(62.,-4.3),Vector2(67.,-3.95),Vector2(74.,-4.2),
			Vector2(80.,-7.9),Vector2(35.,4.5),Vector2(38.,6.),Vector2(43.,7.8),Vector2(47.,4.2),Vector2(53.,4.05),Vector2(60.5,7.3),Vector2(67.,4.15),Vector2(73.,4.15),Vector2(80.,4.3)]:
		var p: Vector3 = street.spot(at.x,at.y)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 본통 동쪽 벽 안으로 걸어 들어감 %s"%at)
			failed = true
	if failed:
		return
	# 상점가 끝은 임시 가림막(ArcadeEnd.gd) 앞에서 멈춘다. 가림막 통로는 check_citrus_loop 가 지난다.
	for line: Array in [
			[Vector2(24.,-1.2),Vector2(45.,-1.2),Vector2(66.,-1.2),Vector2(86.,-1.2)],
			[Vector2(24.,.2),Vector2(56.,.2),Vector2(86.,.2)],
			[Vector2(24.,1.7),Vector2(45.,1.7),Vector2(66.,1.7),Vector2(86.,1.7)],
			[Vector2(29.,-2.4),Vector2(27.48,-3.1),Vector2(27.48,-4.9),Vector2(28.3,-7.)],
			[Vector2(47.3,-2.2),Vector2(47.1,-4.5),Vector2(47.,-9.)],
			[Vector2(59.8,2.6),Vector2(59.8,4.9)],
			[Vector2(43.85,2.4),Vector2(43.85,5.)],
			[Vector2(80.4,-2.2),Vector2(80.4,-5.5),Vector2(82.6,-6.8),Vector2(78.6,-6.8),Vector2(80.4,-5.5)]]:
		var path := PackedVector3Array()
		for at: Vector2 in line:
			var p: Vector3 = street.spot(at.x,at.y)
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y):
				push_error("[town] 본통 동쪽 바닥 없음 %s"%at)
				failed = true
				return
			path.append(p)
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			follow(path)
			if failed:
				return
			path.reverse()
	print("[town] 본통 동쪽 세 줄, 가림벽 문, 골목, 통로, 차고, 주차장 왕복 통과")

# [구역 E15]
# 벤치 서쪽 선로 보도의 평탄, 은행 앞 쉼터의 담·바위·화분, 주차장 서쪽 돌단과 줄.
func check_plaza_front() -> void:
	var walker := town.walker
	var avenue := town.get_node("Avenue") as HareAvenue
	for d: float in [5.4,7.3,9.2]:
		var route := PackedVector3Array()
		for i in range(31,46,2):
			var q: Vector3 = avenue.line[i]+avenue.sides[i]*d
			var h := walker.height_at(Vector2(q.x,q.z))
			if not is_finite(h) or absf(h-avenue.line[i].y)>.16:
				push_error("[town] 선로 쪽 서쪽 보도 턱 %s %.2f %.2f"%[i,d,h-avenue.line[i].y])
				failed = true
				return
			route.append(q)
		lookout_round_trip(route)
		if failed:
			return
	var front := town.get_node("PlazaFront")
	for at: Vector2 in [Vector2(2.,.1),Vector2(8.,.1),Vector2(14.,.6),Vector2(2.03,1.32),Vector2(3.95,2.25),Vector2(6.45,3.05),Vector2(15.35,1.75)]:
		var p: Vector3 = front.spot(at.x,at.y)
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 은행 앞 쉼터 충돌 누락 "+str(at))
			failed = true
			return
	# 화분과 은행 사이 넓은 돌판, 화분과 낮은 담 사이 잔돌 포장
	for run: Array in [[Vector2(.2,4.6),Vector2(5.,4.6),Vector2(10.,4.0),Vector2(15.4,3.7)],[Vector2(4.95,1.5),Vector2(5.4,2.3),Vector2(8.3,1.6),Vector2(8.3,1.4)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(front.spot(at.x,at.y))
		lookout_round_trip(route)
		if failed:
			return
	var niche := town.get_node("StoneNiche")
	for at: Vector2 in [Vector2(-3.,-3.8),Vector2(-1.1,-3.1),Vector2(-6.,-3.75),Vector2(-2.2,-.95),Vector2(-8.6,-4.3)]:
		var p: Vector3 = niche.spot(at.x,at.y)
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)) and is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 주차장 서쪽 돌담·줄 충돌 누락 "+str(at))
			failed = true
			return
	print("[town] 서쪽 선로 보도 세 줄·은행 앞 쉼터 두 줄 왕복과 돌담 경계 통과")

# [구역 E25]
# [구역 E35]
# 고갯길의 석축·골함석 담·블록 옹벽은 뚫리지 않고, 길 한가운데의 높이는 담을 그린 선과 맞아야 한다.
func check_shrine_fork() -> void:
	var climb: Node3D = town.get_node("PassClimb")
	var fork: Node3D = town.get_node("ShrineFork")
	for line: Array in [climb.BIG_STONES.slice(1),climb.TIN_LINE,climb.ROAD_END,fork.BLOCK_LINE]:
		for i in line.size()-1:
			for k in 6:
				var p := (line[i] as Vector2).lerp(line[i+1],(k+.5)/6.)
				var h := town.walker.height_at(Vector2(p.x,-p.y))
				if is_finite(h) and not town.walker.hill.blocked(Vector2(p.x,-p.y),h):
					push_error("[town] 신사 위 고갯길 담이 뚫림 "+str(p)+" "+str(h))
					failed = true
	for i in climb.WAY_Y.size()-1:
		var mid := (climb.WAY_N[i]+climb.WAY_S[i]) as Vector2*.5
		var h := town.walker.height_at(Vector2(mid.x,-mid.y))
		if i>0 and absf(h-climb.WAY_Y[i])>.05:
			push_error("[town] 신사 위 고갯길 높이 "+str(mid)+" "+str(h))
			failed = true
	if not failed:
		print("[town] 신사 위 고갯길의 담과 노면 높이 통과")

# [구역 E42]
# 돌단 위에서 의자 앞을 지나 비석 줄, 도구 선반과 작은 사당 앞, 녹나무 뒤 숲길로 가고 석등 사이로 社務所 앞까지
func check_shrine_west() -> void:
	var walker := town.walker
	var ways := [
		[Vector2(271.6,203.9),Vector2(268.2,203.2),Vector2(267.3,199.2),Vector2(265.4,197.2),Vector2(261.6,197.25),Vector2(260.3,198.2)],
		[Vector2(271.6,203.9),Vector2(268.2,203.8),Vector2(264.6,205.0),Vector2(260.4,205.3),Vector2(256.4,203.0),Vector2(252.6,203.6)],
		[Vector2(270.6,205.9),Vector2(267.0,208.4),Vector2(263.9,211.6)]]
	for way: Array in ways:
		for shift: float in [-.15,0.,.15]:
			var route := PackedVector3Array()
			for p: Vector2 in way:
				route.append(Vector3(p.x+shift,0,-p.y))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 신사 마당 서쪽 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	# 의자, 비석, 사당 기단, 석등은 뚫고 지나가지 않는다.
	walker.foot_y = 25.05
	for p: Vector2 in [Vector2(265.62,200.25),Vector2(264.42,202.2),Vector2(267.25,195.75),Vector2(258.4,198.2),Vector2(265.35,212.95),Vector2(261.05,211.35)]:
		if not walker.near_obstacle(Vector2(p.x,-p.y)):
			push_error("[town] 신사 마당 서쪽 물건을 뚫고 지나감 "+str(p))
			failed = true
			return
	print("[town] 신사 마당 서쪽 세 갈래 세 줄 왕복과 물건 충돌 통과")

# [구역 끝]

func check_stationery() -> void:
	var walker := town.walker
	var line := PackedVector2Array([Vector2(285.4,-168.17),Vector2(282.15,-180.92),
		Vector2(283.69,-182.24),Vector2(285.13,-182.62),Vector2(293.99,-185.97),Vector2(295.93,-186.64),Vector2(297.02,-187.05),Vector2(298.82,-187.75),Vector2(299.95,-188.22),Vector2(300.9,-188.32),
		Vector2(302.31,-188.40),Vector2(309.3,-189.50),Vector2(311.15,-190.17)])
	for offset: float in [0.,-.18,.18]:
		var route := PackedVector3Array()
		for i in range(line.size()):
			var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
			var p := line[i]+tangent.normalized().orthogonal()*offset
			route.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	var front := Vector3(-.90995,0,.41472)
	var door := Vector3(285.14,0,-181.28)+Vector3(.41472,0,.90995)*5.4
	var start := door+front*3.2
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(start.x,start.z))
	walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
	follow(PackedVector3Array([door+front*.42,start]))
	if failed:
		return
	# 골목 끝의 여섯 단과 윗마당 문
	for offset: float in [0.,-.15,.15]:
		var route := PackedVector3Array()
		for item: Vector2 in [Vector2(8.9,1.3),Vector2(10.4,1.62),Vector2(12.9,1.64),Vector2(12.95,2.7),Vector2(14.2,2.9)]:
			route.append(Vector3(285.14+item.x*.91-(item.y+offset)*.4147,0,-181.28-item.x*.4147-(item.y+offset)*.91))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	print("[town] 학교 앞길 LN051·동쪽 LN062 세 줄 왕복과 갈색 집 현관 계단 통과")

func check_side_gym() -> void:
	var walker := town.walker
	# 체육관 계단 발치부터 동쪽 도로까지. 가운데와 좌우를 모두 왕복한다.
	var line := PackedVector2Array([Vector2(241.08,-152.65),Vector2(244.91,-152.67),
		Vector2(245.39,-152.77),Vector2(255.56,-157.13),Vector2(259.33,-159.62),
		Vector2(280.63,-165.59),Vector2(283.92,-166.83),Vector2(284.33,-167.1),Vector2(285.4,-168.17)])
	for offset: float in [0.,-.18,.18]:
		var route := PackedVector3Array([Vector3(241.08,0,-155.23)])
		for i in range(line.size()):
			var tangent := line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]
			var p := line[i]+tangent.normalized().orthogonal()*offset
			route.append(Vector3(p.x,0,p.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	# 별채 앞에서 갈색 집까지(N120·N126). 집 앞 시멘트 띠와 옹벽 쪽으로도 걷고, 옛 웅덩이처럼 꺼지지 않아야 한다.
	var out := Vector3(-.2864,0,-.9581)
	for z: float in [.62,1.4,2.1]:
		var strip := PackedVector3Array()
		for x: float in [12.,15.,18.,20.,22.,24.,27.]:
			if x<17. and z<1.:
				continue
			strip.append(Vector3(285.5,0,-165.6)+Vector3(-.9581,0,.2864)*x+out*z)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(strip[0].x,strip[0].z))
		walker.eye = Vector3(strip[0].x,walker.foot_y+walker.EYE,strip[0].z)
		for p in strip:
			var y := walker.height_at(Vector2(p.x,p.z))
			if not is_finite(y) or y<17.70 or y>18.02:
				push_error("[town] 학교 동쪽 골목 바닥 높이 불일치 %s %.2f"%[p,y])
				failed = true
				return
		for direction in range(2):
			follow(strip)
			if failed:
				return
			strip.reverse()
	# 난간 대신 높은 옹벽이 골목 북쪽을 막는다.
	for item: Array in [[Vector2(245.9,-154.2),14.6],[Vector2(256.75,-159.2),17.3]]:
		var p: Vector2 = item[0]
		walker.foot_y = item[1]
		if not walker.near_obstacle(p):
			push_error("[town] 체육관 샛길 옹벽 충돌 누락 %s"%p)
			failed = true
			return
	print("[town] 체육관 아래 LN059 세 단·아홉 단과 동쪽 차도 세 줄 왕복 통과")

func check_gym() -> void:
	var walker := town.walker
	# 타일 길에서 학교 밑을 지나 계단을 오르고, 위에서 두 갈래로 나뉜다. 가운데와 양쪽을 왕복한다.
	var forks := [[Vector2(241.9,-185.6),Vector2(241.7,-188.2)],[Vector2(246.4,-183.45),Vector2(249.4,-184.6)]]
	for fork: Array in forks:
		for shift: float in [-.32,0.,.32]:
			var route := PackedVector3Array()
			for p: Vector2 in [Vector2(241.1,-155.3),Vector2(241.1,-162.),Vector2(241.25,-167.),Vector2(241.9,-173.4),Vector2(242.2,-175.6),Vector2(243.1,-181.)]:
				route.append(Vector3(p.x+shift,0,p.y))
			var last: Vector2 = Vector2(242.9,-182.4) if fork==forks[0] else Vector2(243.5,-182.4)
			for p: Vector2 in [last]+fork:
				var side := Vector2(shift,0) if fork==forks[0] else Vector2(0,-shift)
				route.append(Vector3(p.x+side.x,0,p.y+side.y))
			for p: Vector3 in route:
				if not is_finite(walker.height_at(Vector2(p.x,p.z))):
					push_error("[town] 학교 밑 통로 바닥 없음 "+str(p))
					failed = true
					return
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
			walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
			for direction in 2:
				follow(route)
				if failed:
					return
				route.reverse()
	# 앞마당을 지나 체육관 문 앞 네 단까지
	var yard := PackedVector3Array([Vector3(242.2,0,-172.6),Vector3(244.2,0,-172.7),Vector3(244.85,0,-171.9),Vector3(245.1,0,-170.95)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(yard[0].x,yard[0].z))
	walker.eye = Vector3(yard[0].x,walker.foot_y+walker.EYE,yard[0].z)
	for direction in 2:
		follow(yard)
		if failed:
			return
		if direction==0 and absf(walker.foot_y-18.7)>.02:
			push_error("[town] 체육관 문 앞 높이 불일치 "+str(walker.foot_y))
			failed = true
			return
		yard.reverse()
	for item: Array in [[Vector2(239.6,-164.),16.5],[Vector2(243.2,-164.),16.5],[Vector2(242.7,-167.35),17.05],[Vector2(244.05,-178.5),19.8],[Vector2(243.95,-184.05),21.6],[Vector2(247.,-185.2),22.3]]:
		walker.foot_y = item[1]
		if is_finite(walker.height_at(item[0])) and not walker.near_obstacle(item[0]):
			push_error("[town] 학교 밑 통로 석축·기둥·난간 충돌 누락 "+str(item[0]))
			failed = true
			return
	print("[town] 학교 밑 통로와 북쪽 계단, 두 갈래 윗길, 체육관 앞마당 왕복 통과")

func check_shrine() -> void:
	var gate := Vector2(290.0306,-222.741)
	var right := Vector2(.9256,-.3785).normalized()
	var inward := Vector2(right.y,-right.x)
	if is_finite(town.walker.height_at(gate-5.75*right+3.83*inward)):
		push_error("[town] 소원패 걸이를 통과함")
		failed = true
	for sign_x: float in [-1.0,1.0]:
		# 두 석등과 문 기둥, 예배당 안은 보행면에서 제외한다.
		for local: Vector2 in [Vector2(2.38,-2.4),Vector2(2.75,3),Vector2(1.8,0),Vector2(5,6)]:
			var here := gate+sign_x*local.x*right+local.y*inward
			if is_finite(town.walker.height_at(here)):
				push_error("[town] 신사 구조물 안에 보행면이 남음 "+str(here))
				failed = true

	# 골목에서 돌길을 따라 본전 옆을 보고 녹나무 앞으로 갔다가 되돌아온다.
	var walker := town.walker
	for local: Vector2 in [Vector2(8,22.4),Vector2(15.8,26.7),Vector2(11.55,28.33),
			Vector2(19.71,18.9),Vector2(19.71,22.6),Vector2(6.03,21),Vector2(3,21)]:
		if is_finite(walker.height_at(gate+right*local.x+inward*local.y)):
			push_error("[town] 신사 뒤뜰 구조물 통과 "+str(local))
			failed = true
			return
	for offset: float in [-.28,0.,.28]:
		var line := PackedVector3Array()
		for local: Vector2 in [Vector2(22.1,20.75),Vector2(7.85,20.75),Vector2(13.53,20.75),Vector2(13.53,26)]:
			var at := gate+right*(local.x+offset)+inward*(local.y+offset)
			line.append(Vector3(at.x,0,at.y))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(line[0].x,line[0].z))
		walker.eye = line[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		for direction in range(2):
			follow(line)
			if failed:
				return
			line.reverse()
	print("[town] 신사 뒤뜰 돌길과 녹나무 앞 세 줄 왕복 통과")

func check_bridge() -> void:
	var walker := town.walker
	var b := walker.bridge
	if b == null:
		failed = true
		push_error("[town] 육교를 찾을 수 없음")
		return
	# 육교 쪽 보도와 건널목 접점에 12.5 cm 격자보다 좁은 급경사로 보행면이 사라지던 곳.
	for y: float in [56.,57.,57.25]:
		var last := walker.height_at(Vector2(200.875,-y))
		for i in range(1,14):
			var at := Vector2(200.875+i*.125,-y)
			var h := walker.height_at(at)
			if not is_finite(last) or not is_finite(h) or absf(h-last)>.035:
				push_error("[town] 건널목 옆 보도 높이 확인 "+str(at))
				failed = true
				return
			last = h
	if walker.track_edge.size()<2 or walker.track_edge[-1].distance_to(Vector2(200.29,-58.99))>.12:
		push_error("[town] 육교 아래 철망이 없음")
		failed = true
		return
	for i in range(1,walker.track_edge.size()):
		var pt := walker.track_edge[i-1].lerp(walker.track_edge[i],.5)
		walker.foot_y = 4.
		if not walker.near_obstacle(pt):
			push_error("[town] 철망과 통행 경계가 어긋남 %s"%pt)
			failed = true
			return
	# 북동쪽은 광장 가드레일(check_plaza)이 막고 길 쪽 한 곳만 잇는다.
	if b.approach.size()!=2:
		push_error("[town] 육교 입구 길 쪽 난간 연결 누락")
		failed = true
		return
	for i in [0]:
		for j in 9:
			var sample := b.approach[i].lerp(b.approach[i+1],j/8.)
			var foot := b.to_global(Vector3(sample.x,b.TOP,sample.y))
			if is_finite(b.floor_for(Vector2(foot.x,foot.z),b.TOP,b.TOP)):
				push_error("[town] 육교 입구 난간을 통과함 %s"%foot)
				failed = true
				return
	for side: float in [-1.,1.]:
		var rail := b.grip_path(side)
		for i: int in [2,3,5]:
			for j in range(21):
				var grip := rail[i].lerp(rail[i+1],j/20.)
				var inside: float = (b.HEAD_W if side>0 else b.HEAD_E)-side*.084 if i<5 else b.SHIFT+side*(b.WIDE-.10)
				if absf(grip.y-b.step_height(grip.x)-.85)>.002 or absf(grip.z-inside)>.002:
					push_error("[town] 육교 손잡이가 층계참과 어긋남 %s"%grip)
					failed = true
					return
		# 같은 쪽 난간을 따라 참에서 벌어지는 아랫단까지 보행선과 기둥 간섭을 본다.
		var path := PackedVector3Array()
		for local: Vector3 in [Vector3(-1.2,0,side*.64),Vector3(b.PIER-3.,0,side*.95),Vector3(b.PIER,0,side*2.2),Vector3(b.PIER+3.,0,side*.95),Vector3(b.length+b.LAND_A+.1,0,side*.64),
				Vector3(b.length+b.LAND_B-.1,0,b.SHIFT+side*.92),Vector3(b.length+b.END+1.2,0,b.SHIFT+side*.92)]:
			path.append(b.to_global(local))
		if side>0:
			# 서쪽으로 넓어진 계단머리의 바깥 줄로도 내려간다.
			path[4] = b.to_global(Vector3(b.length+b.LAND_A+.5,0,1.35))
			path.insert(4,b.to_global(Vector3(b.length+b.START-.4,0,1.35)))
			path.insert(4,b.to_global(Vector3(b.length+b.START-3.2,0,.64)))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] 육교 입구 연결·양쪽 손잡이 높이와 계단 가장자리 왕복 통과")
	# 상점길 → 계단 → 육교 위 → 학교 쪽 도로. 같은 평면의 차도는 별도로 왕복한다.
	for upper: bool in [true,false]:
		var path := PackedVector3Array()
		if upper:
			for point: Vector3 in [Vector3(b.length+b.END+2.4,0,b.SHIFT),Vector3(b.length+b.LAND_B,0,b.SHIFT),Vector3(b.length+b.START,0,0),Vector3(b.PIER,0,2.1),Vector3(-1.2,0,.75)]:
				path.append(b.to_global(point))
		else:
			for point: Vector3 in [Vector3(22,0,8),Vector3(22,0,-8)]:
				path.append(b.to_global(point))
		var start := path[0]
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		if not is_finite(walker.foot_y):
			failed = true
			push_error("[town] 육교 접근 지점이 보행면 밖 " + str(start))
			return
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		var start_level := walker.foot_y
		follow(path)
		if failed:
			return
		if (upper and absf(walker.foot_y-b.TOP)>0.2) or (not upper and walker.foot_y>4.5):
			push_error("[town] 육교 위·아래 분리 실패")
			failed = true
		path.reverse()
		follow(path)
		if absf(start_level-walker.foot_y)>0.1:
			failed = true
		print("[town] ", "육교 계단과 상판" if upper else "육교 아래", " 왕복 ", "실패" if failed else "통과")

func check_grove_steps() -> void:
	var walker := town.walker
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var line: Array = []
	var upper: Array = []
	for record: Dictionary in records:
		if record.lane=="LN039":
			line = record.route
		elif record.lane=="LN039_upper":
			upper = record.route
	if line.size()!=14 or upper.size()!=45:
		push_error("[town] 녹나무 앞 14단 또는 윗길 45단 자료 누락")
		failed = true
		return
	for offset: float in [-.525,0.,.525]:
		var path := PackedVector3Array([Vector3(240.38,0,-133.32-offset)])
		for step: Array in line:
			path.append(Vector3(step[0],step[2],-step[1]-offset))
		path.append(Vector3(231.47,0,-133.62-offset))
		for i in range(upper.size()):
			var p: Array = upper[i]
			var a: Array = upper[maxi(i-1,0)]
			var b: Array = upper[mini(i+1,upper.size()-1)]
			var side := Vector3(b[1]-a[1],0,b[0]-a[0]).normalized()
			path.append(Vector3(p[0],p[2],-p[1])+side*offset)
		path.append(Vector3(220.8,0,-155.46))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		for direction in range(2):
			for point in path:
				follow(PackedVector3Array([point]))
				if failed:
					return
				if point.y>0 and absf(walker.foot_y-point.y)>.012:
					push_error("[town] 녹나무 앞 계단 디딤 불일치 %s 실제 높이 %.3f"%[point,walker.foot_y])
					failed = true
					return
			path.reverse()
	# 21단에서 옆으로 빠져 문 앞까지 다녀온다.
	var door := Vector3(229.05,0,-143.03)
	var along := Vector3(-3.95,0,-10.87).normalized()
	var out := Vector3.UP.cross(along)
	var path := PackedVector3Array([door+along*.76+out*4.18,door+along*.76+out*2.53,
		door+along*.76+out*1.66,door+along*.915+out*.69])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed or absf(walker.foot_y-18.14)>.01:
		push_error("[town] 계단 찻집 문턱 진입 실패")
		failed = true
		return
	path.reverse()
	follow(path)
	if failed:
		return
	print("[town] 녹나무 쉼터 건너 LN039 아래 14단·위 45단 세 줄과 찻집 문턱 왕복 통과")

	var landing := PackedVector3Array([Vector3(218.91,0,-156.03),Vector3(220.58,0,-155.45),
		Vector3(222.64,0,-156.7),Vector3(222.64,0,-157.45),Vector3(222.64,0,-157.83),
		Vector3(222.64,0,-159.44),Vector3(223.65,0,-159.71)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(landing[0].x,landing[0].z))
	walker.eye = landing[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	for i in range(landing.size()):
		follow(PackedVector3Array([landing[i]]))
		if failed:
			return
		if i>=3 and i<=5 and absf(walker.foot_y-(22.46+.16*(i-2)))>.012:
			push_error("[town] LN034 현관 계단 높이 불일치 %s" % landing[i])
			failed = true
			return
	if absf(walker.foot_y-22.958)>.02:
		push_error("[town] LN034 윗집 현관 앞 발판 진입 실패")
		failed = true
		return
	landing.reverse()
	follow(landing)
	if not failed:
		print("[town] LN131 난간에서 LN034 윗집 세 단까지 왕복 통과")

func check_car_park() -> void:
	var walker := town.walker
	var lot := town.get_node("CarPark")
	# 옹벽과 세워 둔 차, 서쪽 접이 울타리는 지나갈 수 없다.
	for at: Vector2 in [Vector2(5.,-5.),Vector2(6.55,-2.7),Vector2(-4.6,-2.5),Vector2(11.,-5.)]:
		var p: Vector3 = lot.spot(at.x,at.y)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 주차장 옹벽이나 차 안으로 진입 가능 %s"%at)
			failed = true
			return
	var path := PackedVector3Array()
	for at: Vector2 in [Vector2(-6.,2.2),Vector2(-2.6,.2),Vector2(1.6,-.2),Vector2(1.5,-2.5),Vector2(-3.4,-2.2),Vector2(1.5,-2.5),Vector2(3.4,-1.),Vector2(6.,.8),
			Vector2(9.6,-.9),Vector2(9.6,-3.7),Vector2(11.7,-3.4),Vector2(13.3,-.6)]:
		var p: Vector3 = lot.spot(at.x,at.y)
		var h := walker.height_at(Vector2(p.x,p.z))
		if not is_finite(h) or (at.y<-.3 and at.x<12. and absf(h-p.y)>.05):
			push_error("[town] 주차장 바닥 높이 불일치 %s %s %s"%[at,h,p.y])
			failed = true
			return
		path.append(Vector3(p.x,h,p.z))
	# 육교 앞을 지나 녹나무 앞 오르막까지 이어진다.
	path.append_array(PackedVector3Array([Vector3(248.33,0,-112.95),Vector3(250.39,0,-112.81),Vector3(249.04,0,-113.63),Vector3(248.11,0,-114.53),
		Vector3(244.45,0,-119.39),Vector3(238.96,0,-126.68)]))
	walker.reset()
	walker.foot_y = path[0].y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		check_plaza()
	if not failed:
		print("[town] 선로 위 주차장·육교 초입·녹나무 앞 오르막 왕복과 옹벽·차 경계 통과")

# 육교 북쪽 돌 포장 광장에서 울타리 틈으로 주차장에 들어가 차 사이를 돌아 나온다.
func check_plaza() -> void:
	var walker := town.walker
	var plaza := town.get_node("Plaza")
	for at: Vector3 in [Vector3(.75,0,.97),Vector3(8.,0,-2.2),Vector3(10.5,0,-3.),Vector3(4.,0,6.42),Vector3(8.6,0,6.42),Vector3(0.,0,4.75),Vector3(15.,0,-3.1)]:
		var p: Vector3 = plaza.wall_frame()*at
		if not walker.near_obstacle(Vector2(p.x,p.z)) and is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 광장 둘레 충돌 누락 %s"%at)
			failed = true
	for car: Array in plaza.CARS:
		if is_finite(walker.height_at(Vector2(car[0],car[1]))):
			push_error("[town] 주차장 차 충돌 누락 %s"%car[0])
			failed = true
	var path := PackedVector3Array()
	for at: Vector3 in [Vector3(1.4,0,1.),Vector3(3.,0,5.6),Vector3(8.,0,5.7),Vector3(9.,0,-1.8),Vector3(12.5,0,-2.2),Vector3(12.6,0,4.5),Vector3(11.,0,6.4)]:
		var p: Vector3 = plaza.wall_frame()*at
		var h := walker.height_at(Vector2(p.x,p.z))
		if not is_finite(h) or (at.z>0. and absf(h-plaza.ground(at.x,0.))>.05):
			push_error("[town] 광장 바닥 높이 불일치 %s %s"%[at,h])
			failed = true
			return
		path.append(Vector3(p.x,h,p.z))
	for at: Vector2 in [Vector2(253.,-125.),Vector2(259.5,-126.5),Vector2(263.,-124.5),Vector2(258.6,-120.3),Vector2(256.2,-118.9),Vector2(254.,-118.2)]:
		path.append(Vector3(at.x,walker.height_at(at),at.y))
	walker.reset()
	walker.foot_y = path[0].y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 육교 북쪽 광장과 옆 주차장 왕복, 담·울타리·차 막힘 통과")

func check_eaves_walk() -> void:
	var lane := preload("res://world/districts/hillside/EavesWalk.gd")
	var hill := town.walker.hill
	# 계단 쪽 지주부터 반사경 뒤 울타리까지 같은 충돌선으로 잇는다.
	var joined := false
	for line: PackedVector3Array in hill.rails:
		if line[0].distance_to(Vector3(45.97,33.01,-97.38))>.01:
			continue
		if line[-1].distance_to(lane.EDGE+lane.ALONG*7.4)<.01:
			joined = true
			for i in range(1,line.size()):
				if line[i].distance_to(line[i-1])>1.55:
					joined = false
					break
			break
	if not joined:
		push_error("[town] 반사경 위에서 처마길까지 난간 연결 확인")
		failed = true
		return
	for k in 7:
		var p := lane.EDGE+lane.ALONG*(-.27+1.18*k)
		if not hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 처마길 난간 누락 "+str(p))
			failed = true
			return
	for shift: float in [0.,-.115,.115]:
		var gate := lane.GATE_A.lerp(lane.GATE_B,.5+shift*2.)
		if not hill.blocked(Vector2(gate.x,gate.z),gate.y):
			push_error("[town] 처마길 대문 누락")
			failed = true
			return
		var route := PackedVector3Array([Vector3(34.25,0,-109.47+shift),Vector3(35.68,0,-109.47+shift),
			Vector3(35.804+shift,0,-109.14),Vector3(35.997+shift,0,-108.5),
			lane.EDGE+lane.ALONG*5.53-lane.OUT*(.602+shift),lane.EDGE-lane.OUT*(.602+shift),
			Vector3(34.38,0,-100.46),Vector3(36.68,0,-99.67),Vector3(39.53,0,-98.79),
			Vector3(42.4,0,-98.12),Vector3(45.44,0,-98.06)])
		lookout_round_trip(route)
		if failed:
			return
	print("[town] LN145 계단참에서 처마길과 감나무를 지나 반사경 위까지 세 줄 왕복 통과")

func check_port_fork() -> void:
	for post: Vector3 in Town.PowerLine.PORT_POSTS:
		var at := Vector2(post.x,post.z)
		var walk := town.walker
		walk.foot_y = walk.height_at(at)
		if not is_finite(walk.foot_y) or absf(post.y-walk.foot_y)>.08 or not walk.near_obstacle(at) or walk.hill.blocked(at,post.y):
			push_error("[town] 항구 전봇대 접지와 충돌 확인 "+str(post)+" "+str(walk.foot_y))
			failed = true
			return
	lookout_round_trip(PackedVector3Array([Vector3(34.38,0,-100.46),Vector3(36.68,0,-99.67),
		Vector3(39.53,0,-98.79),Vector3(42.4,0,-98.12),Vector3(45.44,0,-98.06)]))
	if failed:
		return
	print("[town] 항구 삼거리 전봇대 세 곳 접지와 충돌·반사경 윗길 왕복 통과")
	# 중심선만 따라가면 지나치던 배수구 쪽 급경사를 12.5 cm 보행 격자로 검사한다.
	for row in range(1,5):
		var prev := town.walker.height_at(Vector2(28.875,-98.-row*.125))
		for i in range(1,8):
			var at := Vector2(28.875+i*.125,-98.-row*.125)
			var h := town.walker.height_at(at)
			if not is_finite(h) or not is_finite(prev) or absf(h-prev)>.081:
				push_error("[town] 찻집 내리막 배수구 옆 포장 높이 확인 "+str(at))
				failed = true
				return
			prev = h
	var bend := Vector3(28.85,0,-100.37)
	check_three_arms(PackedVector3Array([Vector3(34.6,0,-96.31),Vector3(31.31,0,-98.63),bend]),
		PackedVector3Array([bend,Vector3(26.25,0,-103.27),Vector3(23.16,0,-105.81),Vector3(13.42,0,-112.83),Vector3(7.6,0,-116.72),Vector3(4.26,0,-118.16)]),
		PackedVector3Array([bend,Vector3(25.2,0,-95.4),Vector3(16.69,0,-83.79)]),"찻집과 돌담길")
	if failed:
		return
	var entry := PackedVector3Array([Vector3(51.07,0,-93.86),Vector3(49.22,0,-94.8),Vector3(47.16,0,-95.03)])
	var west := PackedVector3Array([Vector3(47.16,0,-95.03),Vector3(41.21,0,-94.14),
		Vector3(37.26,0,-94.91),Vector3(34.6,0,-96.31),Vector3(28.85,0,-100.37)])
	var descent := PackedVector3Array([Vector3(47.16,0,-95.03),Vector3(46.92,0,-94.01),
		Vector3(44.56,0,-91.89),Vector3(39.37,0,-85.61),Vector3(37.02,0,-83.61),
		Vector3(34.94,0,-81.32),Vector3(31.08,0,-76.61),Vector3(29.62,0,-73.85),
		Vector3(20.43,0,-64.32),Vector3(12.65,0,-56.26)])
	check_three_arms(entry,west,descent,"항구 서쪽 삼거리")
	if failed:
		return
	var walker := town.walker
	# 삼거리에서 출발해 내리막과 새 샛계단을 지나 윗길로 복귀한다. 중간에 위치를 초기화하지 않는다.
	var loop := descent.slice(0,descent.size()-1)
	loop.append_array(PackedVector3Array([Vector3(16.19,0,-59.93),Vector3(13.36,0,-56.99),Vector3(12.69,0,-56.79)]))
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	for record: Dictionary in records:
		if record.lane=="port_link":
			for row: Array in record.walk:
				loop.append(Vector3(row[0],0,-row[1]))
	loop.append_array(PackedVector3Array([Vector3(.62,0,-61.66),Vector3(-.06,0,-62.25),
		Vector3(2.65,0,-65.67),Vector3(4.03,0,-67.71),Vector3(16.69,0,-83.79)]))
	west.reverse()
	loop.append_array(west)
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(loop[0].x,loop[0].z))
	walker.eye = loop[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(loop)
	if failed:
		return
	loop.reverse()
	follow(loop)
	if failed:
		return
	print("[town] 항구 서쪽 삼거리·국숫집·샛계단·윗길 순환 양방향 통과")
	# B2297.3의 오르막 쪽 처마와 진열대가 통로를 다시 막지 않게 벽 가까이서 왕복한다.
	var along := Vector3(-6.7,0,8.21).normalized()
	var start := Vector3(39.38,0,-84.02)+along.cross(Vector3.UP)*.68
	var front := PackedVector3Array([start,start+along*4.3])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(start.x,start.z))
	walker.eye = start+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(front)
	if failed:
		return
	front.reverse()
	follow(front)
	if failed:
		return
	# 아랫집 지붕 옆. 난간을 따라 내려가는 동안 기둥 사이도 막히고 길 쪽은 열려 있어야 한다.
	var curb := Vector2(32.23,-75.6352)
	var end := Vector2(28.1188,-70.6006)
	var side := Vector2(-.775,-.632)
	for i in 21:
		var point := curb.lerp(end,i/20.)
		var lane := point+side*.74
		var level := walker.height_at(lane)
		if not is_finite(level) or not walker.hill.blocked(point,level) or walker.hill.blocked(lane,level):
			push_error("[town] 항구 지붕 옆 난간 또는 보행 폭 확인 필요 "+str(point))
			failed = true
			return
	if not walker.hill.blocked(Vector2(44.84,-90.34),27.88):
		push_error("[town] 항구 내리막 바깥 난간 누락")
		failed = true
		return
	for p: Vector3 in [Vector3(42.56,29.84,-92.717),Vector3(45.1,29.96,-93.857)]:
		var at := Vector2(p.x,p.z)
		if not walker.hill.blocked(at,p.y) or absf(walker.height_at(at+Vector2(0,-.45))-p.y)>.09:
			push_error("[town] 항구 삼거리 석축 위 난간 또는 보행면 누락")
			failed = true
			return

func check_bay_upper_entry() -> void:
	var walker := town.walker
	var entry := preload("res://world/buildings/HighWindows.gd")
	for z: float in [.46,.58,.70,.96]:
		var start := entry.point(7.71,0.,z)
		var end := entry.point(9.72,0.,z)
		var at := Vector2(end.x,end.z)
		check_step_strip(Vector2(start.x,start.z),at)
		if failed:
			return
		if absf(walker.height_at(at)-30.85)>.01:
			push_error("[town] B2354 윗문 계단참 높이 오류")
			failed = true
			return
		var approach := entry.point(7.71,0.,1.45)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(approach.x,approach.z))
		walker.eye = Vector3(approach.x,walker.foot_y+walker.EYE,approach.z)
		follow(PackedVector3Array([start,end,start,approach]))
		if failed:
			return
	print("[town] 해협 계단 위 B2354 철제 다섯 단과 윗문 네 줄 왕복 통과")

func check_port_road() -> void:
	const Upper := preload("res://world/buildings/HighWindows.gd")
	check_bay_upper_entry()
	if failed:
		return
	var walker := town.walker
	var road := PackedVector3Array([Vector3(47.16,0,-95.03),Vector3(49.22,0,-94.8),
		Vector3(51.07,0,-93.86),Vector3(60.36,0,-82.69),Vector3(61.2,0,-82.13),
		Vector3(65.93,0,-80),Vector3(71.19,0,-73.93),Vector3(73.69,0,-72.29),
		Vector3(76.44,0,-71.07),Vector3(79.39,0,-70.51),Vector3(81.39,0,-70.38),
		Vector3(84.4,0,-70.27),Vector3(86.39,0,-70.63),Vector3(87.38,0,-70.895),Vector3(88.38,0,-71.085),
		Vector3(90.37,0,-71.23),Vector3(91.36,0,-71.38),Vector3(92.04,0,-71.52),Vector3(93.35,0,-71.70),
		Vector3(94.77,0,-72.03),Vector3(95.37,0,-72.03),Vector3(96.38,0,-72.13),Vector3(97.47,0,-72.22),
		Vector3(98.49,0,-72.33),Vector3(99.61,0,-72.44),Vector3(100.49,0,-72.55),Vector3(101.34,0,-72.61),
		Vector3(104.03,0,-73.68),Vector3(108.32,0,-75.4),Vector3(110.55,0,-76.79),
		Vector3(111.18,0,-77.16),Vector3(112.51,0,-77.92),Vector3(115.42,0,-80.05),
		Vector3(116.05,0,-81.43),Vector3(117.84,0,-83.62)])
	for p: Vector3 in [Vector3(77.25,31.26,-69.89),Vector3(85.43,30.97,-69.84),
			Vector3(101.51,29.79,-71.88),Vector3(108.19,30.23,-74.59),
			Vector3(109.11,30.22,-75.01),Vector3(110.52,30.13,-75.67),
			Upper.point(9.1,4.4,Upper.OUTER),Upper.point(8.2,4.4,Upper.OUTER)]:
		if not walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 인쇄소 동쪽 울타리 경계 누락 "+str(p))
			failed = true
			return
	# 벽돌담과 산 쪽 축대의 경계, 사이의 통로를 함께 확인한다.
	var brick := Vector3(101.51,29.79,-71.88)
	var bend := Vector3(5.78,.43,-2.29)
	var uphill := Vector3.UP.cross(bend).normalized()
	var pole_foot := preload("res://world/districts/hillside/BayLane.gd").POLE
	var pole := brick+bend.slide(Vector3.UP).normalized()*pole_foot.x-uphill*pole_foot.z
	if not walker.hill.blocked(Vector2(pole.x,pole.z),30.19):
		push_error("[town] 벽돌담 앞 전신주 충돌 누락")
		failed = true
		return
	for i in range(1,7):
		var base := brick+bend*(i/6.)
		for d: float in [0.,.78,1.52]:
			var q := base+uphill*d
			if walker.hill.blocked(Vector2(q.x,q.z),q.y)!=(d!=.78):
				push_error("[town] 벽돌담 굽이의 통행 경계 오류 "+str(q))
				failed = true
				return
	const Section := preload("res://world/districts/hillside/F6Section.gd")
	# N288에서 보이는 전주 앞까지는 길이 내려가야 한다. 굽이 너머는 기존 높이에 접속한다.
	var level := walker.height_at(Vector2(95.37,-72.03))
	for sample: Vector2 in [Vector2(96.38,-72.13),Vector2(97.47,-72.22),Vector2(98.49,-72.33),Vector2(99.61,-72.44)]:
		var next_level := walker.height_at(sample)
		if not is_finite(level) or not is_finite(next_level) or next_level>level+.01:
			push_error("[town] N288 전주 앞 내리막 역경사 "+str(sample))
			failed = true
			return
		level = next_level
	for i in range(1,Section.ROWS.size()-1):
		var section: Array = Section.ROWS[i]
		var x: float = section[0]
		var foot := brick+Section.frame().basis.x*x+Vector3.UP*(Section.GRADE*x)
		for t: float in [0.,.5,1.]:
			var d := lerpf(section[1],section[2],t)
			var q := foot+Section.frame().basis.z*d
			var at := Vector2(q.x,q.z)
			if walker.hill.blocked(at,foot.y)!=(t!=.5):
				push_error("[town] 녹나무 아래 판자담 통행 경계 오류 "+str(q))
				failed = true
				return
	# B2354 맞은편의 새 석축은 눈에 보이는 면과 충돌 경계가 일치해야 한다.
	var bank_axis := Vector3(9.53,0,-8.57).normalized()
	var inland := Vector3.UP.cross(bank_axis)
	# N284 철제 참과 마름모 석축 밑선을 모두 막고 가운데는 비운다.
	var pinch := Vector3(109.41,0,-72.95)+bank_axis*4.12
	for offset: float in [Upper.OUTER,1.945,2.53]:
		var sample := pinch+inland*offset
		var here := Vector2(sample.x,sample.z)
		if walker.hill.blocked(here,30.02)!=(offset!=1.945) or (offset==1.945 and not is_finite(walker.height_at(here))):
			push_error("[town] N284 철제 계단 옆 통로와 양쪽 경계 확인 필요 "+str(here))
			failed = true
			return
	for x: float in [5.6,6.5,7.4,8.3,9.15]:
		var face := Vector3(109.41,0,-72.95)+bank_axis*x+inland*2.07
		var at := Vector2(face.x,face.z)
		var lane := at-Vector2(inland.x,inland.z)*.4
		var h := walker.height_at(lane)
		if not is_finite(h) or not walker.hill.blocked(at,h) or walker.hill.blocked(lane,h):
			push_error("[town] 나팔꽃 석축 경계 오류 %s"%at)
			failed = true
			return
	# 석축과 블록담 양면에서 벽과 통행 가능한 안쪽을 따로 확인한다.
	for cut in [[78.39,31.24,-71.28,-70.03],[82.39,31.12,-70.87,-69.81],[84.4,31.03,-70.83,-69.73],
			[87.38,30.76,-71.43,-70.36],[89.37,30.42,-71.59,-70.69],[90.37,30.21,-71.61,-70.85],[91.36,30.,-71.78,-70.98]]:
		for t: float in [0.,.42,.5,.58,1.]:
			var q := Vector2(cut[0],lerpf(cut[2],cut[3],t))
			if walker.hill.blocked(q,cut[1])!=(t==0. or t==1.):
				push_error("[town] 목조집 서쪽 돌담 골목 폭 오류 "+str(q))
				failed = true
				return
	for shift: float in [-.62,0.,.62]:
		var line := PackedVector3Array()
		for i in range(road.size()):
			var axis := road[mini(i+1,road.size()-1)]-road[maxi(0,i-1)]
			var offset := shift*.46 if road[i].x>76. and i<road.size()-1 else shift
			# N284는 석축과 철제 계단 사이 폭 1.17m를 따라 세 줄로 꺾는다.
			if road[i].x>=110.5 and road[i].x<113.:
				offset = shift*.28
			if road[i].x>=76. and road[i].x<95.:
				offset = shift*(.085 if road[i].x>=88. and road[i].x<92. else .17)
			if road[i].x>=95. and road[i].x<101.:
				offset = shift*.135
			line.append(road[i]+axis.normalized().cross(Vector3.UP)*offset)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(line[0].x,line[0].z))
		walker.eye = line[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(line)
		if failed:
			return
		line.reverse()
		follow(line)
		if failed:
			return
	var steps := preload("res://world/districts/harbor/PortSteps.gd")
	for i in range(-4,5):
		var cover := steps.COVER+steps.EDGE*(i*.24)-steps.SIDE*.22
		var flat := Vector2(cover.x,cover.z)
		var ground := walker.height_at(flat)
		if not is_finite(ground) or absf(ground-cover.y)>.02 or walker.hill.blocked(flat,ground):
			push_error("[town] 인쇄소 동쪽 옹벽 덮개와 보행면 확인 "+str(flat))
			failed = true
			return
	for shift: float in [-.095,0.,.095]:
		var entry := PackedVector3Array()
		for local: Vector2 in [Vector2(-.43,1.65),Vector2(-.43,.76),Vector2(-.43,-.127),Vector2(-.15,-.127),
				Vector2(2.4,-.127),Vector2(2.5,-.60)]:
			var origin := Vector3(94.445,29.6,-72.40) if local.y>0. else steps.BASE
			entry.append(origin+steps.AXIS*(local.x+shift)+steps.OUT*(local.y+shift))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(entry[0].x,entry[0].z))
		walker.eye = entry[0]+Vector3.UP*(walker.foot_y+walker.EYE-entry[0].y)
		follow(entry)
		if failed or absf(walker.foot_y-30.944)>.03:
			push_error("[town] 항구 굽이 위 열두 단 높이 확인")
			failed = true
			return
		entry.reverse()
		follow(entry)
		if failed:
			return
	var garden := preload("res://world/districts/harbor/GardenSteps.gd")
	# N288에서 서쪽과 남동쪽을 잇는 통행로, 산쪽 계단을 각각 왕복한다.
	for target in [Vector3(90.37,0,-71.23),Vector3(97.47,0,-72.22),garden.FOOT+garden.UPHILL*(garden.LENGTH+.47)]:
		var route := PackedVector3Array([Vector3(93.55,0,-71.70),Vector3(93.55,0,-72.09)])
		if target.z< -73.:
			route.append(garden.FOOT-garden.UPHILL*.28)
		else:
			route.append(Vector3(93.55,0,-71.70))
			if target.x>96.:
				route.append(Vector3(94.77,0,-72.03))
			if target.x<91.:
				route.append(Vector3(92.04,0,-71.59))
				route.append(Vector3(91.36,0,-71.38))
		route.append(target)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = route[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(route)
		if failed:
			return
		route.reverse()
		follow(route)
		if failed:
			return
	for shift: float in [-.28,0.,.28]:
		var entry := PackedVector3Array()
		for along: float in [-.82,-.08,garden.LENGTH+.51]:
			entry.append(garden.FOOT+garden.UPHILL*along+garden.RIGHT*shift)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(entry[0].x,entry[0].z))
		walker.eye = entry[0]+Vector3.UP*(walker.foot_y+walker.EYE-entry[0].y)
		for i in garden.COUNT:
			var at := garden.FOOT+garden.UPHILL*((i+.5)*garden.RUN)+garden.RIGHT*shift
			var h := walker.height_at(Vector2(at.x,at.z))
			if not is_finite(h) or absf(h-garden.FOOT.y-garden.RISE*(i+1))>.002:
				push_error("[town] 산쪽 계단 디딤 높이 오류 "+str(at))
				failed = true
				return
		follow(entry)
		if failed or absf(walker.foot_y-garden.FOOT.y-garden.TOP)>.01:
			push_error("[town] 목조집 옆 산쪽 계단참 진입 실패")
			failed = true
			return
		entry.reverse()
		follow(entry)
		if failed:
			return
	for side: float in [-.51,.51]:
		for along: float in [.1,1.62,garden.LENGTH+.4]:
			if side>0. and along>garden.LENGTH:
				continue # 윗계단 진입부
			var at := garden.FOOT+garden.UPHILL*along+garden.RIGHT*side
			if not walker.near_obstacle(Vector2(at.x,at.z)):
				push_error("[town] 산쪽 계단 양옆 경계 누락 "+str(at))
				failed = true
				return
	var end_wall := garden.FOOT+garden.UPHILL*(garden.LENGTH+.92)
	if not walker.near_obstacle(Vector2(end_wall.x,end_wall.z)):
		push_error("[town] 산쪽 계단참 끝 담 경계 누락")
		failed = true
		return
	for i in garden.FLIGHT*2:
		var x := garden.START+(i+.5)*garden.DEPTH+(garden.REST if i>=garden.FLIGHT else 0.)
		var step := garden.FOOT+garden.UPHILL*garden.TURN+garden.RIGHT*x
		var h := walker.height_at(Vector2(step.x,step.z))
		if not is_finite(h) or absf(h-garden.FOOT.y-garden.TOP-(i+1)*garden.HIGH)>.002:
			push_error("[town] 윗계단 디딤 높이 오류 "+str(step))
			failed = true
			return
		for side: float in [-.54,.54]:
			var edge := step+garden.UPHILL*side
			if not walker.near_obstacle(Vector2(edge.x,edge.z)):
				push_error("[town] 윗계단 경계 누락 "+str(edge))
				failed = true
				return
	for offset: float in [-.22,0.,.22]:
		var corner := garden.FOOT+garden.UPHILL*(garden.TURN+offset)
		var upper := PackedVector3Array([garden.FOOT-garden.UPHILL*.42,corner,
			corner+garden.RIGHT*(garden.SECOND-.4),corner+garden.RIGHT*(garden.EXIT+.64)])
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(upper[0].x,upper[0].z))
		walker.eye = upper[0]+Vector3.UP*(walker.foot_y+walker.EYE-upper[0].y)
		follow(upper)
		if failed or not is_finite(walker.foot_y) or walker.foot_y<36.:
			push_error("[town] 갈림길 윗길 진입 실패 "+str(walker.eye))
			failed = true
			return
		upper.reverse()
		follow(upper)
		if failed:
			return
	print("[town] 돌계단 13단과 꺾이는 상부 28단에서 기존 윗길까지 세 줄 왕복 통과")
	var door := Vector3(67.01412,29.5,-74.38787)
	var out := Vector3(-.91883737,0,-.39463639)
	var along := Vector3.UP.cross(out)
	for depth: float in [.75,1.22,1.68]:
		var foot := door+out*depth
		var start := foot-along*3.15
		var end := door+out*.61
		check_step_strip(Vector2(start.x,start.z),Vector2(foot.x,foot.z))
		if failed:
			return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		follow(PackedVector3Array([foot,end]))
		if failed or absf(walker.foot_y-door.y)>.032:
			push_error("[town] 차도 아래 옆문 층계참 높이 확인")
			failed = true
			return
		follow(PackedVector3Array([foot,start]))
		if failed:
			return
	if not walker.hill.blocked(Vector2(65.21,-79.03),31.23):
		push_error("[town] 계단 맞은편 차도 굽이 난간 누락")
		failed = true
		return
	print("[town] 서쪽 삼거리부터 해협 계단까지 차도·인쇄소 7단·윗집 12단 세 줄 왕복 통과")

func check_port_steps() -> void:
	var walker := town.walker
	# 돌담을 따라 걸을 수 있는 선과 벽면을 따로 검사한다.
	for p: Vector3 in [Vector3(67.48,31.36,-80.20),Vector3(64.02,32.55,-83.91),Vector3(65.82,32.55,-83.54)]:
		if not walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 인쇄소 굽이 돌담 경계 누락 "+str(p))
			failed = true
			return
	# 기와 담이 측구 덮개를 막지 않는지 확인한다.
	for p: Vector2 in [Vector2(67.02,-80.23),Vector2(67.97,-79.11),Vector2(68.93,-78.)]:
		if walker.hill.blocked(p,31.32):
			push_error("[town] 인쇄소 기와 담이 측구 안쪽으로 돌출 "+str(p))
			failed = true
			return
	for x: float in [64.41,64.92,65.43]:
		var start := Vector3(x,0,-81.32)
		var end := Vector3(x,0,-85.86)
		check_step_strip(Vector2(x,start.z),Vector2(x,end.z))
		if failed:
			return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(x,start.z))
		walker.eye = start+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(PackedVector3Array([start,end,start]))
		if failed:
			return
	# 길 쪽으로 접힌 옹벽이 남거나 지면이 끊기면 수국 비탈을 가로지를 수 없다.
	check_step_strip(Vector2(68.42,-102),Vector2(65.65,-102))
	for dx: float in [-.42,0.,.42]:
		check_step_strip(Vector2(67.14+dx,-96.18),Vector2(68.24+dx,-99.94))
	if failed:
		return
	if not walker.hill.blocked(Vector2(66.87,-98.21),36.35):
		push_error("[town] 수국 비탈 아래 여섯 단 난간 누락")
		failed = true
		return
	var lane := PackedVector3Array([Vector3(64.92,0,-81.32),Vector3(64.92,0,-89.74),
		Vector3(66.31,0,-93.59),Vector3(67.61,0,-97.4),Vector3(68.46,0,-101.35),
		Vector3(69.81,0,-105.16),Vector3(70.64,0,-106.99),Vector3(71.5,0,-108.82),
		Vector3(72.48,0,-110.58),Vector3(74.41,0,-113.61)])
	follow(lane)
	if failed:
		return
	lane.reverse()
	follow(lane)
	if not failed:
		print("[town] 항구 아랫길에서 꽃마당까지 왕복과 수국 비탈·여섯 단·하단 세 줄 통과")

func check_port_pass() -> void:
	var stair := preload("res://world/districts/harbor/PortPass.gd")
	for offset: float in [0.,-.17,.17]:
		var x := .46+offset
		var run := PackedVector3Array([Vector3(64.86,0,-87.08),Vector3(60.68,0,-87.1),
			stair.point(1.08,-.46),stair.point(x,.24),stair.point(x,5.40+offset),
			stair.point(-1.43,5.40+offset)])
		if offset==0.:
			run.append_array(PackedVector3Array([Vector3(60.36,0,-82.69),Vector3(61.2,0,-82.13),
				Vector3(64.92,0,-80.6),Vector3(64.92,0,-81.32),run[0]]))
		lookout_round_trip(run)
		if failed:
			return
	var flight := town.walker.hill.get_node("PortPassSteps") as MeshInstance3D
	var faces := flight.mesh.get_faces()
	for i in stair.COUNT:
		var d := stair.HEAD+stair.RUN*(i+.5)
		var mid := stair.point(.46,d)
		var edge := stair.point(stair.OUT+.063,d)
		var y := town.walker.height_at(Vector2(mid.x,mid.z))
		var floor_y := -INF
		for j in range(0,faces.size(),3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(mid+Vector3.UP,Vector3.DOWN,
				faces[j],faces[j+1],faces[j+2])
			if hit is Vector3:
				floor_y = maxf(floor_y,hit.y)
		if not is_finite(floor_y) or absf(y-floor_y)>.001 or not town.walker.hill.blocked(Vector2(edge.x,edge.z),y):
			push_error("[town] 꽃마당 옹벽 계단 디딤판 높이와 바깥 난간 확인 "+str(i))
			failed = true
			return
	print("[town] 항구 꽃마당에서 아래 차도까지 옹벽 계단 15단 세 줄 왕복 통과")

func check_port_terrace() -> void:
	var hill := town.walker.hill
	for dx: float in [-.21,0.,.21]:
		lookout_round_trip(PackedVector3Array([Vector3(64.92,0,-86.95+dx),Vector3(62.35,0,-86.95+dx),
			Vector3(61.44+dx,0,-86.41),Vector3(61.52+dx,0,-85.14)]))
		if failed:
			return
	lookout_round_trip(PackedVector3Array([Vector3(64.92,0,-87.04),Vector3(62.41,0,-87.04),
		Vector3(60.64,0,-87.51),Vector3(59.64,0,-87.49)]))
	lookout_round_trip(PackedVector3Array([Vector3(64.92,0,-87.),Vector3(62.15,0,-87.),
		Vector3(61.37,0,-88.82)]))
	if not hill.blocked(Vector2(61.88,-89.32),33.6) or not hill.blocked(Vector2(59.8,-89.29),33.6) or not hill.blocked(Vector2(60.43,-85.16),33.6):
		push_error("[town] 항구 옹벽 난간과 화단 충돌 확인")
		failed = true
	if not failed:
		print("[town] 항구 옹벽 화단과 전망 난간 양쪽 왕복 통과")

func check_harbor_turn() -> void:
	var turn := town.walker.hill.harbor_turn
	for dx: float in [0.,-.285,.285]:
		var path := PackedVector3Array([Vector3(64.94,0,-86.31+dx)])
		for i in range(17):
			var p := turn.section(i,dx)
			path.append(Vector3(p.x,0,p.y))
		for p: Vector2 in [Vector2(70.48,89.42),Vector2(70.89,92.36),Vector2(70.86,94.57),
				Vector2(70.58,96.5),Vector2(70.25,97.32),Vector2(69.75,97.97),
				Vector2(69.24,98.49),Vector2(68.83,99.19),Vector2(68.08,99.56)]:
			path.append(Vector3(p.x+dx,0,-p.y))
		lookout_round_trip(path)
		if failed:
			return
	if not town.walker.hill.blocked(Vector2(71.69,-94.4),36.55):
		push_error("목조집 마당 울타리 통과")
		failed = true
		return
	print("[town] 항구 골목 안쪽 굽이 열여섯 단과 목조집 샛길 세 줄 왕복 통과")

func check_harbor_door() -> void:
	var house := town.walker.hill.harbor_door
	for offset: float in [0.,.23,-.23]:
		var path := PackedVector3Array()
		for p: Vector2 in [Vector2(77.9,122.17),Vector2(78.,120.71),Vector2(77.09,117.82),
				Vector2(76.28,116.55),Vector2(75.78,115.28)]:
			path.append(Vector3(p.x+offset,0,-p.y))
		for depth: float in [2.45,1.95,1.19,.491]:
			path.append(house.to_global(Vector3(house.DOOR+offset,0,depth)))
		lookout_round_trip(path)
		if failed:
			return
	for local: Vector2 in [Vector2(9.15,.228),Vector2(4.52,1.12),Vector2(8.51,1.33),Vector2(9.79,.82)]:
		var at := house.to_global(Vector3(local.x,0,local.y))
		if not town.walker.hill.blocked(Vector2(at.x,at.z),42.4):
			push_error("[town] 목조집 쪽문과 화단·난간 경계 누락")
			failed = true
			return
	print("[town] 항구 계단 중간 목조집 세 단 왕복과 양쪽 난간 통과")

func check_harbor_yard() -> void:
	var walker := town.walker
	# 위층 현관 아래를 지나려면 계단 중간에서 마당으로 나갈 수 있어야 한다.
	var route := PackedVector3Array([Vector3(74.41,0,-113.61),Vector3(73.62,0,-113.16),
		Vector3(72.66,0,-113.34),Vector3(71.83,0,-114.03),Vector3(71.12,0,-116.23),
		Vector3(71.34,0,-117.31),Vector3(71.91,0,-118.42),Vector3(72.36,0,-119.17),
		Vector3(73.88,0,-120.61)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
	walker.eye = route[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(route)
	if failed:
		return
	route.reverse()
	follow(route)
	if not walker.hill.blocked(Vector2(71.38,-110.72),41.3):
		push_error("[town] 계단 옆 마당 난간 모서리 확인")
		failed = true
	if not failed:
		print("[town] 항구 계단 중간에서 아래층 마당과 현관 밑 왕복 통과")
		check_harbor_seat()

func check_harbor_seat() -> void:
	var seat := Town.HarborSeat
	var route := PackedVector3Array([Vector3(73.62,0,-113.16),Vector3(72.42,0,-112.94),
			Vector3(71.94,0,-112.53),seat.CENTER+seat.FACE*.89])
	follow(route)
	if failed:
		return
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(seat.REST)>.01 or not town.walker.near_obstacle(Vector2(seat.CENTER.x,seat.CENTER.z)):
		push_error("[town] 꽃마당 벤치 착석 위치와 충돌 확인")
		failed = true
		return
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(town.walker.eye)>.01:
		push_error("[town] 꽃마당 벤치 일어서기 확인")
		failed = true
		return
	route.reverse()
	follow(route)
	if not failed:
		print("[town] 꽃마당 벤치 접근·착석·일어서기·계단 복귀 통과")

func check_stone_lane() -> void:
	var wall := town.get_node("StoneLane") as Node3D
	var walker := town.walker
	for d: float in [.21,.49,.78]:
		var gate := wall.to_global(Vector3(.02,0,d))
		if is_finite(walker.height_at(Vector2(gate.x,gate.z))):
			push_error("[town] 윗집 쪽문 안으로 이어진 보행면")
			failed = true
			return
	for d: float in [1.76,2.36,2.95]:
		var a := wall.to_global(Vector3(1.5,0,d))
		var b := wall.to_global(Vector3(12.7,0,d))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(a.x,a.z))
		walker.eye = Vector3(a.x,walker.foot_y+walker.EYE,a.z)
		follow(PackedVector3Array([a,b,a]))
		if failed:
			return
	print("[town] 석축 아래 골목 세 줄 왕복과 윗집 쪽문 경계 통과")

func check_view_junction() -> void:
	# LN124 윗참에서 능선과 동쪽 골목으로 갈라진다. 비탈 포장이 계단 코를 덮지 않는지도 검사한다.
	var walker := town.walker
	for x: float in [32.13,32.85,33.42,34.03]:
		for section: Vector3 in [Vector3(141.88,142.23,47.18),Vector3(142.38,142.67,47.36),
				Vector3(142.81,143.05,47.54)]:
			for y: float in [section.x,section.y]:
				var h := walker.height_at(Vector2(x,-y))
				if not is_finite(h) or absf(h-section.z)>.015:
					push_error("[town] 전망 계단 윗참 높이 확인 %s"%Vector3(x,h,-y))
					failed = true
					return
		check_step_strip(Vector2(x,-141.88),Vector2(x,-143.42))
	for offset: float in [-.32,0.,.32]:
		var start := Vector3(33.4+offset,0,-141.91)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = start+Vector3.UP*(walker.foot_y+walker.EYE)
		for end: Vector3 in [Vector3(33.4+offset,0,-143.42),Vector3(35.78,0,-141.91+offset),
				Vector3(33.38+offset,0,-141.14)]:
			follow(PackedVector3Array([start,end,start]))
			if failed:
				return
	if is_finite(walker.height_at(Vector2(60.25,-135.25))):
		push_error("[town] 돌담길 옹벽 위로 보행면이 연결됨")
		failed = true
		return
	# 돌담길 직각 계단. 아랫단부터 모서리를 돌아 윗단까지 폭을 달리해 왕복한다.
	for offset: float in [-.42,0.,.42]:
		var path := PackedVector3Array([Vector3(60.54,0,-133.64+offset),
			Vector3(58.12+offset,0,-133.64+offset),Vector3(58.12+offset,0,-136.47)])
		check_step_strip(Vector2(56.48,-133.91+offset),Vector2(58.4,-133.64+offset))
		if failed:
			return
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] 전망 계단 윗참 두 단과 세 갈래·돌담길 직각 계단 왕복 통과")

func check_west_landing() -> void:
	var walker := town.walker
	var front := walker.hill.west_front.affine_inverse()
	var lamp := front*Vector3(3.5,47.48,.48)
	if not walker.hill.blocked(Vector2(lamp.x,lamp.z),45.86):
		push_error("[town] 능선 가게 살등 충돌 확인")
		failed = true
		return
	var porch := PackedVector3Array([Vector3(4.34,0,-159.32),front*Vector3(3.5,0,1.17),
		front*Vector3(4.48,0,.81)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(porch[0].x,porch[0].z))
	walker.eye = porch[0]+Vector3.UP*(walker.EYE+walker.foot_y)
	follow(porch)
	porch.reverse()
	follow(porch)
	if failed:
		return
	var joined := false
	for rail in walker.hill.rails:
		if rail[0].distance_to(Vector3(5.45,43.89,-154.69))>.01:
			continue
		for next in walker.hill.rails:
			if rail[-1].distance_to(next[0])<.01 and next[-1].x>29.:
				joined = true
	if not joined:
		push_error("[town] 서쪽 부채꼴 계단과 능선 난간 이음 누락")
		failed = true
		return
	for shift: float in [-.21,0.,.21]:
		var route := PackedVector3Array([Vector3(5.04+shift,0,-153.83),Vector3(4.61+shift,0,-155.32),
			Vector3(4.27+shift,0,-156.61),Vector3(4.23+shift,0,-157.98),
			Vector3(4.34+shift,0,-159.32),Vector3(6.7,0,-159.32+shift)])
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = route[0]+Vector3.UP*(walker.EYE+walker.foot_y)
		follow(route)
		route.reverse()
		follow(route)
		if failed:
			return
	print("[town] 서쪽 부채꼴 계단 세 줄 왕복과 능선 난간 이음 통과")

func check_west_verge() -> void:
	var walker := town.walker
	var edge := walker.west_edge
	if edge.size()!=14:
		push_error("[town] 서쪽 비탈 난간 누락")
		failed = true
		return
	var path := PackedVector3Array()
	for i in range(1,edge.size()):
		var mid := (edge[i-1]+edge[i])*.5
		var inward := edge[i-1].direction_to(edge[i]).orthogonal()
		if not walker.near_obstacle(mid+inward*.19):
			push_error("[town] 비탈 난간 충돌 누락 %s"%mid)
			failed = true
			return
		var a := mid+inward*.55
		path.append(Vector3(a.x,0,a.y))
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.EYE+walker.foot_y)
	follow(path)
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 서쪽 비탈 난간 13구간 충돌과 가장자리 왕복 통과")

func check_west_bend() -> void:
	var walker := town.walker
	var path := PackedVector3Array([Vector3(4.26,0,-118.16),Vector3(-9.47,0,-124.48),
		Vector3(-18.14,0,-127.14),Vector3(-24,0,-127.24),Vector3(-21.25,0,-127.5),
		Vector3(-21.25,0,-124.1),Vector3(-22.6,0,-124.1)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.EYE+walker.foot_y)
	var door := PackedVector3Array([path[0],path[1],path[2],Vector3(-20.91,0,-127.59),
		Vector3(-20.91,0,-129.08)])
	follow(door)
	if failed or absf(walker.foot_y-32.197)>.02 or is_finite(walker.height_at(Vector2(-16,-127.82))):
		push_error("[town] 음반 가게 계단과 석축 확인")
		failed = true
		return
	door.reverse()
	follow(door)
	follow(path)
	if failed:
		return
	for p: Vector2 in [Vector2(-24.5,-127.12),Vector2(-22,-122.7),Vector2(-22.6,-125.03)]:
		if not walker.near_obstacle(p):
			push_error("[town] 서쪽 쉼터 문·난간·벤치 충돌 확인 %s"%p)
			failed = true
			return
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Town.WestBend.REST or town.rest_view!=Town.WestBend.VIEW:
		push_error("[town] 서쪽 쉼터 착석 확인")
		failed = true
		return
	town.toggle_seat()
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 서쪽 쉼터 왕복·착석 통과")

func check_west_park() -> void:
	var walker := town.walker
	for anchor: Vector3 in [Town.WestPark.SEAT,Town.WestPark.SIGN,Town.WestPark.CLOCK,
			Town.WestPark.SWING+Vector3.RIGHT*.79,Town.WestPark.SWING-Vector3.RIGHT*1.79]:
		var at := Vector2(anchor.x,anchor.z)
		var h := walker.height_at(at)
		if not is_finite(h) or absf(h-anchor.y)>.08 or not walker.near_obstacle(at):
			push_error("[town] 서쪽 공원 시설 접지와 통과 여부 확인 %s"%at)
			failed = true
			return
	var path := PackedVector3Array([Vector3(10,0,-21),Vector3(-4.18,0,-21),Vector3(-4.18,0,-13),
		Vector3(-6.8,0,-6),Vector3(-6,0,4)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.EYE+walker.foot_y)
	follow(path)
	if failed:
		return
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Town.WestPark.REST or town.rest_view!=Town.WestPark.VIEW:
		push_error("[town] 서쪽 공원 벤치 착석 확인")
		failed = true
		return
	town.toggle_seat()
	var side := PackedVector3Array([path[-1],path[-2],Vector3(-14,0,-5),Vector3(-21,0,-5.8)])
	follow(side)
	side.reverse()
	follow(side)
	path.reverse()
	follow(path)
	if not failed:
		var shops := PackedVector3Array([path[0],Vector3(16,0,-23.92),Vector3(8.7,0,-23.75),
			Vector3(2.37,0,-23.75),Vector3(-5,0,-24.48),Vector3(-5,0,-34)])
		follow(shops)
		shops.reverse()
		follow(shops)
		if not failed:
			print("[town] 서쪽 공원 상점가·그네 옆길·교실 옆 골목 왕복과 녹나무 벤치 착석 통과")

func check_grove() -> void:
	var walker := town.walker
	for i in 12:
		var y := -127.875-i*.125
		var prev := walker.height_at(Vector2(242,y))
		for j in range(1,17):
			var h := walker.height_at(Vector2(242+j*.125,y))
			if not is_finite(h) or not is_finite(prev) or absf(h-prev)>.05:
				push_error("[town] 쉼터 입구 턱 확인 %s"%Vector2(242+j*.125,y))
				failed = true
				return
			prev = h
	for p: Vector3 in [Town.Grove.SEAT,Town.Grove.TAP,Town.Grove.CAT]:
		var at := Vector2(p.x,p.z)
		walker.foot_y = walker.height_at(at)
		if not is_finite(walker.foot_y) or absf(walker.foot_y-p.y)>.035 or not walker.near_obstacle(at):
			push_error("[town] 녹나무 쉼터 접지·충돌 %s"%at)
			failed = true
			return
	var path := PackedVector3Array([Vector3(238.96,0,-126.68),Vector3(241.8,0,-128.6),
		Vector3(243.5,0,-129.15),Vector3(245.2,0,-130.83)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.EYE+walker.foot_y)
	follow(path)
	if failed:
		return
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Town.Grove.REST or town.rest_view!=Town.Grove.VIEW:
		push_error("[town] 육교 옆 벤치 착석 실패")
		failed = true
		return
	town.toggle_seat()
	var loop := PackedVector3Array([path[-1],Vector3(246.3,0,-129.34),Vector3(246.5,0,-127.4),
		Vector3(248.8,0,-127.5),Vector3(248.75,0,-129.15),Vector3(247.4,0,-129.86),
		Vector3(245.1,0,-128.1),Vector3(244.88,0,-126.7),Vector3(246.625,0,-125.75),
		Vector3(247.91,0,-119.23),Vector3(250.35,0,-114.80),Vector3(250.39,0,-112.81)])
	follow(loop)
	if failed:
		return
	loop.reverse()
	follow(loop)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 녹나무 벤치 착석·수도대와 고양이 주변·육교 입구 왕복 통과")

func check_bath_junction() -> void:
	var walker := town.walker
	for post: Vector3 in preload("res://world/districts/school/SchoolLine.gd").LOWER_POSTS:
		var at := Vector2(post.x,post.z)
		walker.foot_y = walker.height_at(at)
		if not is_finite(walker.foot_y) or absf(walker.foot_y-post.y)>.045 or not walker.lamp_posts.has(post) or not walker.near_obstacle(at):
			push_error("[town] 목욕탕 아래 전봇대 접지·충돌 확인 "+str(post))
			failed = true
			return
	var garden := walker.hill.bath_fence
	var upper := PackedVector3Array()
	for i in range(8):
		var edge := garden.to_global(Vector3(i+.35,0,-.125))
		if not walker.hill.blocked(Vector2(edge.x,edge.z),19.29):
			push_error("[town] 목욕탕 위 울타리 충돌 누락")
			failed = true
			return
		var above := garden.to_global(Vector3(i+.35,0,-1.12))
		above.y = walker.height_at(Vector2(above.x,above.z))
		if not is_finite(above.y) or absf(above.y-19.29)>.11:
			push_error("[town] 목욕탕 위 밭길 높이 오류 "+str(above))
			failed = true
			return
		upper.append(above)
	walker.reset()
	walker.foot_y = upper[0].y
	walker.eye = upper[0]+Vector3.UP*walker.EYE
	follow(upper)
	upper.reverse()
	follow(upper)
	if not failed:
		print("[town] 목욕탕 위 덩굴 울타리 안쪽 왕복 통과")
	var fork := Vector3(221.62,0,-134.11)
	var branches := 0
	for road: Dictionary in town.world.roads:
		var pts: Array = road.pts
		if pts.is_empty() or walker.point(pts[-1]).distance_to(Vector3(221.62,13.51,-134.11))>.05:
			continue
		branches += 1
		var path := PackedVector3Array([Vector3(220.36,0,-136.84),fork])
		for i in range(pts.size()-2,-1,-1):
			path.append(walker.point(pts[i]))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	if branches!=2:
		push_error("[town] 목욕탕 아래 삼거리 도로 연결 확인")
		failed = true
		return
	print("[town] 반사경 아래 삼거리 양쪽 길과 전봇대 네 곳 왕복 통과")

func check_sweets_bend() -> void:
	var path := PackedVector3Array([Vector3(191.83,0,-151.75),Vector3(199.03,0,-152.8),
		Vector3(199.03,0,-151.47),Vector3(199.03,0,-152.8),Vector3(206.79,0,-153.15),
		Vector3(212.59,0,-154.74),Vector3(213.29,0,-154.49),Vector3(216.64,0,-145.05),
		Vector3(220.36,0,-136.84)])
	var walker := town.walker
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 레몬밭 입구·과자점 문 앞·반사경 굽이 왕복 통과")

func check_bath_path() -> void:
	var walker := town.walker
	# 운동장 아래 주차장으로 바꾼 곳에 옛 줄기 충돌이 남지 않아야 한다.
	for p: Vector2 in [Vector2(183.4,-145.7),Vector2(186.55,-146.36),Vector2(182.86,-141.93),
			Vector2(184.17,-138.85),Vector2(187.45,-138.33)]:
		if walker.hill.lemon_trees.has(p):
			push_error("[town] 학교 아래 주차장에 옛 줄기 충돌이 남음")
			failed = true
			return
	lookout_round_trip(PackedVector3Array([Vector3(190.35,0,-143.66),Vector3(187.85,0,-143.66),
		Vector3(187.85,0,-146.2),Vector3(187.85,0,-134.61)]))
	if failed:
		return
	if walker.hill.lemon_trees.size()!=11:
		push_error("[town] 목욕탕 샛길 레몬나무 누락")
		failed = true
		return
	for trunk in walker.hill.lemon_trees:
		if not walker.hill.blocked(trunk,walker.height_at(trunk)):
			push_error("[town] 목욕탕 샛길 줄기 충돌 누락 %s"%trunk)
			failed = true
			return
	var route := PackedVector3Array([Vector3(184,0,-155.5),Vector3(184,0,-152.2),Vector3(191.83,0,-151.75),
		Vector3(191.56,0,-148.7),Vector3(190.53,0,-146.15),Vector3(190.35,0,-143.66),Vector3(191.31,0,-140.84),
		Vector3(191.74,0,-138.45),Vector3(191.38,0,-135.85),Vector3(191.9,0,-133.35),Vector3(193.43,0,-130.98),
		Vector3(195.92,0,-128.47),Vector3(196.8,0,-126.47),Vector3(196.8,0,-123.72)])
	for dx: float in [0.,-.34,.34]:
		var path := route.duplicate()
		path.append(Vector3(196.8+dx,0,-123.22))
		for i in range(6):
			var foot := Vector3(196.8+dx,0,-120.965-i*.35)
			var level := walker.height_at(Vector2(foot.x,foot.z))
			if not is_finite(level) or absf(level-(18.39+i*.18))>.046:
				push_error("[town] 감나무 아래 %d단 보행 높이 확인 %s"%[i+1,level])
				failed = true
				return
		path.append(Vector3(196.8+dx,0,-120.16))
		path.append(Vector3(196.4,0,-118.34))
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.EYE+walker.foot_y)
		follow(path)
		if failed:
			return
		if absf(walker.foot_y-18.508)>.012:
			push_error("[town] 레몬밭에서 목욕탕 문턱 도달 실패")
			failed = true
			return
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] 학교 관찰원·레몬밭·여섯 단·목욕탕 문턱 세 줄 왕복 통과")

func check_garden_turn() -> void:
	const Steps := preload("res://world/districts/west/SchoolBankSteps.gd")
	for side: float in [-.16,0.,.16]:
		lookout_round_trip(PackedVector3Array([Steps.point(-Steps.APPROACH-.26,side,0),Steps.point(3.95,side,0),
			Steps.point(3.95,-1.39,0)]))
		if failed:
			return
	var walker := town.walker
	# 급한 안쪽 턱은 길 한가운데를 지나는 것만으로는 발견할 수 없다.
	for i in range(14):
		var z := -151.-i*.125
		var last := walker.height_at(Vector2(177,z))
		for j in range(1,49):
			var height := walker.height_at(Vector2(177.+j*.125,z))
			if not is_finite(height) or absf(height-last)>.065:
				push_error("[town] 교정 서쪽 굽이 단차 %s"%Vector2(177.+j*.125,z))
				failed = true
				return
			last = height
	for p: Vector3 in [Vector3(179.34,24.80,-153.68),Vector3(180.51,24.24,-152.59),
			Vector3(182.45,23.32,-153.97),Vector3(185.82,23.14,-154.56),Vector3(190,23.48,-156)]:
		if not walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 교정 울타리 충돌 누락 %s"%p)
			failed = true
			return
	for x: float in [183.125,184.,185.]:
		var path := PackedVector3Array([Vector3(178,0,-157),Vector3(178,0,-152.03),
			Vector3(179.1,0,-151.52),Vector3(x,0,-152),Vector3(x,0,-155.65)])
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(178,-157))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		follow(path)
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] 교정 서쪽 굽이 672곳 단차·울타리와 세 줄 왕복 통과")

func check_west_court() -> void:
	var path := PackedVector3Array([Vector3(176.87,0,-173.8),Vector3(176.3,0,-179.3),
		Vector3(175.95,0,-184),Vector3(176.25,0,-186.4),Vector3(176.1,0,-189),Vector3(176.55,0,-196)])
	follow_three_lines(path,.23)
	if failed:
		return
	const Court := preload("res://world/districts/west/CourtStairs.gd")
	var wall := Court.ACROSS.normalized()
	var front := wall.cross(Vector3.UP)
	var approach := Court.ENTRY+front*.94
	follow_three_lines(PackedVector3Array([Court.ENTRY+front*6.,approach]),.44)
	if failed:
		return
	for u: float in [-1.56,0.,1.56]:
		var foot := approach+wall*u
		var limit := Court.ENTRY+wall*u+front*.45
		var y := town.walker.height_at(Vector2(foot.x,foot.z))
		if not is_finite(y) or absf(y-Court.ENTRY.y)>.035 or not town.walker.hill.blocked(Vector2(limit.x,limit.z),y):
			push_error("[town] 운동장 현관 앞 단 또는 문 경계 "+str(foot))
			failed = true
			return
	var corner := Court.START+Court.ALONG
	corner.y = 0.
	var along := -Court.ALONG.normalized()
	var out := Vector3.UP.cross(along)
	var edge := corner+out*3.92
	follow_three_lines(PackedVector3Array([edge,edge+along*4.5,edge+along*8.8]),.18)
	if failed:
		return
	for point: Vector3 in [corner+along*4.+out*Court.FRONT,corner+along*.27+out*1.57,corner+along*8.67+out*2.,
			Vector3(177.57,0,-175.6),Vector3(177.49,0,-177.64),Vector3(177.38,0,-179.95),
			Vector3(177.17,0,-182.05),Vector3(177.03,0,-192.1),Vector3(177.2,0,-194.21)]:
		var p := Vector2(point.x,point.z)
		if not town.walker.hill.blocked(p,town.walker.height_at(p)):
			push_error("[town] 학교 옥외 계단·자전거 경계 누락 "+str(p))
			failed = true
			return
	# 난간 밖 주차 턱은 보행 지도가 끝난 자리다. 턱 윗면과 길 쪽 경계를 따로 확인한다.
	for at: Vector2 in [Vector2(178.37,-184.17),Vector2(177.99,-184.86),Vector2(177.77,-186.08)]:
		if not town.walker.hill.blocked(at,27.79):
			push_error("[town] 교정 주차 턱 자전거·가로등 경계 누락 "+str(at))
			failed = true
			return
	for z: float in [-184.,-185.,-186.]:
		var foot := Vector2(176.99,z)
		var h := town.walker.height_at(foot)
		if not is_finite(h) or not town.walker.hill.blocked(foot,h) or town.walker.hill.blocked(Vector2(176.53,z),h):
			push_error("[town] 교정 주차 턱 앞 경계 또는 통로 오류 "+str(foot))
			failed = true
			return
	print("[town] 학교 옆길과 운동장 옥외 계단 앞 세 줄 왕복·자전거 경계 통과")

func check_school_garden() -> void:
	var walker := town.walker
	var path := PackedVector3Array([Vector3(177,0,-162),Vector3(178.375,0,-151.75),
		Vector3(182.25,0,-151.75),Vector3(184.625,0,-154.375),Vector3(184.625,0,-155.375),
		Vector3(188.875,0,-158.5),Vector3(189.45,0,-165),Vector3(190.73,0,-171),
		Vector3(191.55,0,-179.62),Vector3(191.55,0,-183.31),Vector3(193,0,-183.31),
		Vector3(191.55,0,-183.31),
		Vector3(191.55,0,-182),Vector3(184.46,0,-182),Vector3(184.46,0,-179.54),
		Vector3(188,0,-179.54),Vector3(188,0,-174.19)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	for p: Vector2 in [Vector2(188,-173.2),Vector2(186,-180.72),Vector2(190,-183.28),
			Vector2(193,-180.7),Vector2(193,-181.67)]:
		if not walker.near_obstacle(p):
			push_error("[town] 관찰원 충돌 누락 %s"%p)
			failed = true
			return
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Town.Garden.REST or town.rest_view!=Town.Garden.VIEW:
		push_error("[town] 교정 벤치 착석 실패")
		failed = true
		return
	town.toggle_seat()
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 백엽상·두 화단 사이 왕복과 나무 그늘 벤치 착석 통과")

func check_playground() -> void:
	# N098에서 보이는 운동장 양쪽. 옛 감나무와 벚나무 자리까지 지나 수돗가로 돌아온다.
	follow_three_lines(PackedVector3Array([Vector3(188.774,0,-191.565),Vector3(193.284,0,-185.098),
			Vector3(205.024,0,-191.609),Vector3(212.674,0,-196.816),Vector3(218.929,0,-188.989)]),.2)
	if failed:
		return
	var walker := town.walker
	var path := PackedVector3Array([Vector3(189.45,0,-165),Vector3(193.8,0,-164.9),
		Vector3(196,0,-165.1),Vector3(205.8,0,-164.8),Vector3(213.5,0,-162.46),
		Vector3(216.15,0,-162.46),Vector3(216.15,0,-163.64)])
	var stairs := PackedVector3Array([path[-1],Vector3(216.15,0,-162.46),
		Vector3(218.63,0,-162.46),Vector3(221.88,0,-161.66),Vector3(222.42,0,-161.32),
		Vector3(222.42,0,-160.55),Vector3(222.58,0,-159.34),Vector3(222.64,0,-156.68)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(path)
	if failed:
		return
	for p: Vector2 in [Vector2(199,-162.15),Vector2(203,-162.15),Vector2(216.15,-164.5),
			Vector2(214.41,-163.26),Vector2(217.89,-165.34)]:
		if not walker.near_obstacle(p):
			push_error("[town] 철봉·그늘막 충돌 누락 %s"%p)
			failed = true
			return
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Town.Garden.SEA_REST or town.rest_view!=Town.Garden.SEA_VIEW:
		push_error("[town] 교정 바다 쪽 벤치 착석 실패")
		failed = true
		return
	town.toggle_seat()
	follow(stairs)
	if failed:
		return
	stairs.reverse()
	follow(stairs)
	if failed:
		return
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 관찰원·철봉·그늘막 벤치 착석과 LN034 왕복 통과")

func check_school_wash() -> void:
	var walker := town.walker
	var wash := walker.hill.wash
	var path := PackedVector3Array([Vector3(193.,0,-183.31),Vector3(195.,0,-188.1)])
	for p: Vector2 in [Vector2(-7.7,7.35),Vector2(-1.51,2.23),Vector2(-1.61,1.82),
			Vector2(0,1.82),Vector2(1.61,1.82),Vector2(2.6,1.88),Vector2(5.57,1.88),
			Vector2(4.73,11.28)]:
		path.append(wash.to_global(Vector3(p.x,0,p.y)))
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	for direction in range(2):
		for p in path:
			follow(PackedVector3Array([p]))
			if failed:
				return
			var local := wash.to_local(p)
			if absf(local.x)<2. and local.z<2. and absf(walker.foot_y-23.419)>.01:
				push_error("[town] 수돗가 발판 높이 불일치")
				failed = true
				return
		path.reverse()
	for x: float in [-1.93,0.,1.93,2.72,5.045]:
		var at := wash.to_global(Vector3(x,0,1.02))
		if not walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 교정 수돗가·화분 충돌 누락 %s"%at)
			failed = true
			return
	print("[town] 관찰원·수돗가 여섯 칸·나팔꽃 옆길 왕복과 발판·충돌 통과")

func check_school_fence() -> void:
	var walker := town.walker
	var edge := walker.fence
	if edge.size() < 2 or edge[0].x>196. or edge[-1].x<247.:
		push_error("[town] 학교 오르막 난간 누락")
		failed = true
		return
	check_fence_side(edge,PI/2,1.25)
	var ridge := walker.ridge_edge
	if ridge.size()<2 or ridge[0].x<100. or ridge[-1].x>86.:
		push_error("[town] 서쪽 모퉁이 난간 누락")
		failed = true
		return
	check_fence_side(ridge,-PI/2,.68)

func check_fence_side(edge: PackedVector2Array, angle: float, distance: float) -> void:
	var walker := town.walker
	for i in range(1,edge.size()):
		var mid := edge[i-1].lerp(edge[i],0.5)
		var outward := (edge[i]-edge[i-1]).normalized().rotated(angle)
		var start := mid-outward*distance
		walker.reset()
		walker.foot_y = walker.height_at(start)
		if not is_finite(walker.foot_y):
			push_error("[town] 난간 앞 지면 누락 " + str(start))
			failed = true
			return
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.y)
		for frame in range(55):
			walker.move(Vector3(outward.x,0,outward.y),1.0/60)
			var dist := (mid-Vector2(walker.eye.x,walker.eye.z)).dot(outward)
			if dist<0.315 or (frame==54 and dist>0.39):
				push_error("[town] 난간 접근 거리 오류 %d번 %.3f m" % [i,dist])
				failed = true
				return
	print("[town] 난간 접근 ",edge.size()-1,"곳 통과")

func follow_three_lines(path: PackedVector3Array,margin: float) -> void:
	for offset: float in [-margin,0.,margin]:
		var line := PackedVector3Array()
		for i in path.size():
			var axis := path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
			line.append(path[i]+axis.cross(Vector3.UP)*offset)
		lookout_round_trip(line)
		if failed:
			return

func check_tree_lane() -> void:
	var path := PackedVector3Array()
	for point: Vector2 in Town.TreeLane.PATH:
		path.append(Vector3(point.x,0,point.y))
	follow_three_lines(path,.18)
	if failed:
		return
	var walker := town.walker
	var seat := Town.TreeLane
	var approach := PackedVector3Array([path[-1],Vector3(253.1,0,-27.45),seat.SEAT+seat.FRAME.z*.85])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[-1].x,path[-1].z))
	walker.eye = path[-1]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(approach)
	if failed:
		return
	for seated: bool in [true,false]:
		town.toggle_seat()
		for i in 60:
			town._physics_process(1./60.)
		if town.sitting!=seated or town.camera.position.distance_to(seat.REST if seated else walker.eye)>.01:
			push_error("[town] 녹나무 벤치 착석과 복귀 확인")
			failed = true
			return
	approach.reverse()
	follow(approach)
	if failed:
		return
	for at: Vector2 in [Vector2(251.28,-28.02),Vector2(253.05,-26.41)]:
		if not walker.near_obstacle(at):
			push_error("[town] 녹나무 옆 벤치·밧줄 경계 누락 "+str(at))
			failed = true
			return
	for at: Vector2 in [Vector2(253.124,-31.528),Vector2(245.2,-36.1)]:
		if is_finite(walker.height_at(at)):
			push_error("[town] 녹나무 줄기·공동주택 안쪽 진입 "+str(at))
			failed = true
			return
	print("[town] 식당 뒤 골목에서 항구 녹나무까지 세 줄 왕복과 벤치 착석·복귀 통과")

func check_bank_stairs(entry: Array) -> void:
	var dock := town.walker.hill.get_node("Quay") as Quay
	var path := PackedVector3Array()
	for p: Vector2 in Town.TreeLane.BANK:
		path.append(Vector3(p.x,0,p.y))
	for p: Vector2 in [Vector2(-11.6,-6.14),Vector2(-8.9,-5.97),Vector2(-5.69,-5.97),
			Vector2(-4.93,-6.52),Vector2(0,-6.52),Vector2(0,6.4),Vector2(0,14.8)]:
		path.append(dock.to_global(Vector3(p.x,0,p.y)))
	follow_three_lines(path,.21)
	if failed:
		return
	var shortcut := PackedVector3Array()
	for xy: Array in entry:
		shortcut.append(Vector3(xy[0],0,-xy[1]))
	for p: Vector2 in Town.TreeLane.PATH:
		shortcut.append(Vector3(p.x,0,p.y))
	shortcut.append_array(path)
	lookout_round_trip(shortcut)
	if failed:
		return
	var walker := town.walker
	for at: Vector2 in [Vector2(254.305,-25.),Vector2(254.305,-23.875),Vector2(254.305,-22.375),
			Vector2(256.89,-26.47)]:
		if not walker.near_obstacle(at):
			push_error("[town] 둔덕 손잡이·밧줄 경계 누락 "+str(at))
			failed = true
			return
	var rail := dock.to_global(Vector3(-12.7,0,-8.436))
	if is_finite(walker.height_at(Vector2(rail.x,rail.z))):
		push_error("[town] 정류장 뒤 철책 진입")
		failed = true
		return
	var prev := walker.height_at(Vector2(255.,-26.))
	var drops := 0
	for i in range(1,35):
		var h := walker.height_at(Vector2(255.,-26.+i*.125))
		if not is_finite(h) or absf(prev-h)>.191 or h>prev+.025:
			push_error("[town] 둔덕 계단 높이 불연속 "+str(i))
			failed = true
			return
		if prev-h>.1:
			drops += 1
		prev = h
	if drops!=8:
		push_error("[town] 둔덕 내리막 단수 확인 "+str(drops))
		failed = true
		return
	print("[town] 녹나무에서 둔덕 여덟 단·정류장·횡단보도·부두 끝까지 세 줄 왕복 통과")

# 흰 건물 앞 넓은 포장을 동쪽 어귀에서 탑 앞까지 세 줄로 걷고, 계단·탑·화단이 막히는지 본다.
func check_white_hall() -> void:
	var hall := town.get_node_or_null("WhiteHall") as Node3D
	if not hall:
		push_error("[town] 본통 어귀 흰 건물 누락")
		failed = true
		return
	var walker := town.walker
	var base: Transform3D = hall.wall
	for z: float in [2.7,3.3,3.9]:
		var route := PackedVector3Array()
		# 바깥 줄은 전화 부스 앞에서 돌아선다.
		for x: float in [-1.5,3.,7.,11.,14.5 if z<3.5 else 12.6]:
			route.append(base*Vector3(x,0,z))
		lookout_round_trip(route)
		if failed:
			return
	for at: Vector2 in [Vector2(1.2,1.45),Vector2(3.4,1.45),Vector2(5.8,1.45),Vector2(8.6,1.3),Vector2(10.8,1.3),Vector2(12.,.3),Vector2(14.6,.3)]:
		var p := base*Vector3(at.x,0,at.y)
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 흰 건물 계단·탑 충돌 누락 "+str(at))
			failed = true
			return
	print("[town] 흰 건물 앞 포장 세 줄 왕복과 계단·탑 경계 통과")

func check_citrus_loop() -> void:
	var walker := town.walker
	var shop := Town.Citrus
	var road := walker.east_avenue as EastAvenue
	var path := PackedVector3Array([Vector3(310.77,0,-121.76),Vector3(361.83,0,-145.48),
		Vector3(374.1,0,-115.65),
		# 상점가 동쪽 끝 임시 가림막(ArcadeEnd.gd)의 꺾인 보행 통로
		Vector3(363.06,0,-110.94),Vector3(360.90,0,-110.08),Vector3(359.86,0,-112.68),Vector3(357.28,0,-111.65),
		Vector3(332.33,0,-99.76),Vector3(322.63,0,-95.73),Vector3(310.77,0,-121.76)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	for direction in range(2):
		follow(path)
		if failed:
			return
		path.reverse()
	for i in range(66,69):
		var start := road.point_at(i,5.78)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		var door := shop.ORIGIN+shop.SIDE*(shop.DOOR+.18*(i-67))
		var stop := road.point_at(i,-5.58)
		var approach := door+shop.FACE*2.09
		follow(PackedVector3Array([stop,approach,door+shop.FACE*.51]))
		if failed or absf(walker.foot_y-4.985)>.02:
			push_error("[town] 감귤 가게 문턱 확인 %s"%walker.foot_y)
			failed = true
			return
		follow(PackedVector3Array([approach,stop,start]))
		if failed:
			return
	for side: float in [-1.,1.]:
		var seat := shop.TREE+shop.SIDE*shop.BENCH*side
		var start := seat+shop.FACE*4.45
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		follow(PackedVector3Array([seat+shop.FACE*1.42]))
		if failed:
			return
		town.toggle_seat()
		for i in range(60):
			town._physics_process(1./60.)
		if not town.sitting or town.camera.position.distance_to(shop.rest(shop.BENCH*side))>.01:
			push_error("[town] 감귤 가게 맞은편 벤치 확인")
			failed = true
			return
		town.toggle_seat()
		for i in range(60):
			town._physics_process(1./60.)
		follow(PackedVector3Array([start]))
		if failed:
			return
	print("[town] 감귤 가게 앞 횡단보도·문턱·녹나무 벤치 두 곳과 항구 윗길 순환 통과")

func check_sail_row() -> void:
	const Row := preload("res://world/districts/harbor/SailRow.gd")
	var walker := town.walker
	var door := Row.ORIGIN+Row.SIDE*Row.LOFT.x+Row.SEA*Row.LOFT.z
	for x: float in [-.82,0.,.62]:
		var a := door+Row.SIDE*x
		var start := a-Row.SEA*4.58
		var path := PackedVector3Array([start,a-Row.SEA*.42,a+Row.SEA*5.5,a+Row.SEA*10.41])
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		follow(path)
		if failed or absf(walker.foot_y-3.705)>.01:
			push_error("[town] 범포점 마루 끝 높이와 통로 확인")
			failed = true
			return
		path.reverse()
		follow(path)
		if failed:
			return
	for offset: Vector2 in [Vector2(1.57,3.5),Vector2(-1.7,7.8),Vector2(1.72,8.4),Vector2(0,11.1),Vector2(-1.7,.5),Vector2(-2.28,4.3)]:
		var obstacle := door+Row.SIDE*offset.x+Row.SEA*offset.y
		if is_finite(walker.height_at(Vector2(obstacle.x,obstacle.z))):
			push_error("[town] 범포점 작업대·진열장·난간·화분·옆벽 충돌 누락 %s"%offset)
			failed = true
			return
	print("[town] 범포점 앞길부터 뒤뜰 난간까지 세 줄 왕복과 진열대 충돌 통과")

func check_sail_lane() -> void:
	var walker := town.walker
	var north := PackedVector3Array()
	for road: Dictionary in town.world.roads:
		if road.pts.is_empty() or walker.point(road.pts[0]).distance_to(Vector3(386.25,3.74,-120.93))>.02:
			continue
		for p: Array in road.pts:
			north.append(walker.point(p))
		break
	if north.size()!=33:
		push_error("[town] 범포점 동쪽 오르막 중심선 확인")
		failed = true
		return
	for side: float in [-.66,0.,.66]:
		var path := PackedVector3Array([Vector3(374.1,0,-115.65)])
		for i in range(north.size()):
			var axis := north[mini(i+1,32)]-north[maxi(0,i-1)]
			var point := north[i]+axis.cross(Vector3.UP).normalized()*side
			if i>=5 and i<=22 and absf(walker.height_at(Vector2(point.x,point.z))-point.y-.222)>.045:
				push_error("[town] 범포점 오르막 포장면 높이 확인 %s"%point)
				failed = true
				return
			path.append(point)
		path.append(Vector3(361.83,0,-145.48))
		path.append(path[0])
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = path[0]+Vector3.UP*(walker.foot_y+walker.EYE)
		for direction in range(2):
			follow(path)
			if failed:
				return
			path.reverse()
	print("[town] 범포점 동쪽 오르막·철길과 감귤 가게 샛길 세 줄 순환 통과")

func check_east_avenue() -> void:
	var walker := town.walker
	var road := walker.east_avenue as EastAvenue
	if not road or road.junctions!=PackedInt32Array([17,73,87,115]) or road.guards.size()!=4:
		push_error("[town] 철길 앞 큰길 연결 확인")
		failed = true
		return
	if road.mouths.size()!=6 or road.gutter_ends.size()!=2:
		push_error("[town] 철길 옆 샛길 모서리 또는 쇠살 덮개 누락")
		failed = true
		return
	for k in range(3):
		var a: PackedVector3Array = road.mouths[k*2]
		var b: PackedVector3Array = road.mouths[k*2+1]
		var mouth := (a[-1]+b[-1])*.5
		var start := road.line[road.junctions[k]]
		var across := (b[-1]-a[-1]).normalized()
		if a[-1].distance_to(b[-1])<3. or absf(a[-1].y-b[-1].y)>.12:
			push_error("[town] 철길 옆 샛길 너비 또는 단차 확인 "+str(mouth))
			failed = true
			return
		for edge: PackedVector3Array in [a,b]:
			for j in range(1,edge.size()):
				if edge[j].distance_to(edge[j-1])>1.1:
					push_error("[town] 철길 옆 연석 끊김 "+str(edge[j]))
					failed = true
					return
		for offset: float in [-.32,0.,.32]:
			var path := PackedVector3Array([start+across*offset,mouth+across*offset])
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
			walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
			follow(path)
			path.reverse()
			follow(path)
			if failed:
				return
	var lane := road.get_node_or_null("CitrusDrain")
	for i in range(2):
		if not lane or road.gutter_ends[i].distance_to(lane.edge(7,(i*2.-1.)*1.344)+Vector3.UP*.023)>.02:
			push_error("[town] 감귤 가게 쇠살 덮개와 배수로 연결 확인")
			failed = true
			return
	print("[town] 철길 옆 샛길 세 곳 세 줄 왕복과 배수로 두 곳 접합 통과")
	for path: PackedVector2Array in road.guards:
		for i in range(1,path.size()):
			var mid := path[i-1].lerp(path[i],.5)
			if not road.blocked(mid):
				push_error("[town] 큰길 보행 난간 누락 %s"%mid)
				failed = true
				return
	for d: float in [-5.66,5.85]:
		var route := PackedVector3Array()
		for i in range(1,59,3):
			var p := road.point_at(i,d)
			if p.x<347.6:
				route.append(p)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(route[0].x,route[0].z))
		walker.eye = Vector3(route[0].x,walker.foot_y+walker.EYE,route[0].z)
		for direction in range(2):
			follow(route)
			if failed:
				return
			route.reverse()
	var shop := preload("res://world/districts/shopping/Barber.gd")
	for x: float in [2.36,2.86,3.36]:
		var door := shop.AT+shop.RIGHT*x
		var start := door+shop.OUT*2.66
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		follow(PackedVector3Array([door+shop.OUT*.5]))
		if failed or absf(walker.foot_y-4.979)>.01:
			push_error("[town] 이발소 입구 발판 높이 확인 %s"%walker.foot_y)
			failed = true
			return
		follow(PackedVector3Array([start]))
		if failed:
			return
	print("[town] 철길 앞 큰길 양쪽 보도·이발소 세 단 왕복과 난간 네 줄 통과")

# 참배 돌계단은 가운데 손잡이 양쪽으로 오르내린다. 손잡이 사이 틈으로는 건너갈 수 있다.
func check_sando() -> void:
	var walker := town.walker
	var record: Dictionary = walker.hill.shrine_steps
	if record.is_empty() or record.middle.size()!=3:
		push_error("[town] 참배 돌계단 손잡이 자료 누락")
		failed = true
		return
	for side: float in [.24,.72]:
		var path := PackedVector3Array()
		for i in range(4,record.lips.size(),4):
			var lip: Array = record.lips[i]
			var p := Vector3(lip[0],0,-lip[1]).lerp(Vector3(lip[3],0,-lip[4]),side)
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y):
				push_error("[town] 참배 돌계단 바닥 없음 "+str(p))
				failed = true
				return
			path.append(p)
		path.append(Vector3(289.7,walker.height_at(Vector2(289.7,-163.6)),-163.6))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			follow(path)
			if failed:
				return
			path.reverse()
	for run: Array in record.middle:
		var row: Array = run[run.size()/2]
		walker.foot_y = row[2]
		if not walker.near_obstacle(Vector2(row[0],-row[1])):
			push_error("[town] 참배 돌계단 손잡이 충돌 누락")
			failed = true
			return
	print("[town] 참배 돌계단 손잡이 양쪽 왕복 통과")

# 선로 쪽 보도에서 건널목 포장까지. 울타리와 전차선 기둥 받침은 막혀 있어야 한다.
func check_rail_walk() -> void:
	var walker := town.walker
	var walk := town.get_node("RailWalk")
	for shift: float in [.45,.9,1.35]:
		var path := PackedVector3Array()
		for t: float in [-16.,-12.,-8.,-4.,0.,4.,8.,12.,15.6,17.5,17.6]:
			var p: Vector3 = walk.spot(t,8.3 if t>17.55 else walk.reach(walk.kerb,t)+(minf(shift,.5) if t>15.5 else shift))
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y):
				push_error("[town] 선로 쪽 보도 바닥 없음 "+str(p))
				failed = true
				return
			if t> -11. and t<12. and absf(p.y-walk.top(t))>.03:
				push_error("[town] 선로 쪽 보도의 보이는 높이와 발 높이 차이 "+str(p))
				failed = true
				return
			path.append(p)
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			follow(path)
			if failed:
				return
			path.reverse()
	for t: float in [-10.,-4.,2.,8.,14.]:
		var p: Vector3 = walk.spot(t,walk.reach(walk.fence,t))
		walker.foot_y = walk.top(t)
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 선로 울타리 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 선로 쪽 보도 세 줄 왕복과 울타리 충돌 통과")

func check_repair_shop() -> void:
	var walker := town.walker
	var road := walker.east_avenue as EastAvenue
	var shop := road.repairs
	for d: float in [-6.,-5.42,0.,5.85,6.42]:
		var path := PackedVector3Array()
		for i in range(80,115):
			var p := road.point_at(i,d)
			if i>89 and absf(walker.height_at(Vector2(p.x,p.z))-p.y)>.032:
				push_error("[town] 철길 옆 도로 높이 확인 %s"%p)
				failed = true
				return
			path.append(p)
		walker.reset()
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		for direction in range(2):
			follow(path)
			if failed:
				return
			path.reverse()
	var path := PackedVector3Array()
	for p: Vector2 in [Vector2(5.52,3.6),Vector2(5.52,.64),Vector2(5.52,1.19),
			Vector2(7.6,1.19),Vector2(8.07,.66),Vector2(8.07,-2.14)]:
		path.append(shop.to_global(Vector3(p.x,0,p.y)))
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
	walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
	follow(path)
	if failed or absf(walker.foot_y-shop.position.y)>.01:
		push_error("[town] 수리점 대여대 안쪽 빈자리 확인")
		failed = true
		return
	path.reverse()
	follow(path)
	for p: Vector2 in [Vector2(4.54,.52),Vector2(.47,.46),Vector2(8.5,-.29),Vector2(8.07,-3.21)]:
		var obstacle := shop.to_global(Vector3(p.x,0,p.y))
		if not walker.near_obstacle(Vector2(obstacle.x,obstacle.z)):
			push_error("[town] 수리점 공기 주입기·화분·기둥·뒷벽 충돌 누락")
			failed = true
			return
	for p: Vector3 in shop.PARKED:
		var at := shop.to_global(p)
		if not walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 수리점 자전거 충돌 누락")
			failed = true
			return
	if not failed:
		print("[town] 동쪽 철길 끝 도로 다섯 줄과 자전거 수리점 입구·대여대 왕복 통과")

# 모든 변을 양 방향에서 한 번씩 만나야 비탈의 꺾인 단면이 닫혀 있다.
func closed_bank(mesh: Mesh) -> bool:
	if mesh.get_surface_count()!=2:
		return false
	for layer in 2:
		var vertices: PackedVector3Array = mesh.surface_get_arrays(layer)[Mesh.ARRAY_VERTEX]
		var edges := {}
		for i in range(0,vertices.size(),3):
			for j in 3:
				var a := vertices[i+j]
				var b := vertices[i+(j+1)%3]
				if a==b or edges.has([a,b]):
					return false
				edges[[a,b]] = true
		for pair: Array in edges:
			if not edges.has([pair[1],pair[0]]):
				return false
	return true

func check_station_garden() -> void:
	var walker := town.walker
	var garden := walker.station_garden
	if not garden or garden.posts.size()<60:
		push_error("[town] 역 남쪽 경계 누락")
		failed = true
		return
	var bank := garden.get_node_or_null("StationBank") as MeshInstance3D
	var east_bank := garden.get_node_or_null("StationBankEast") as MeshInstance3D
	if not bank or not east_bank or not closed_bank(bank.mesh) or not closed_bank(east_bank.mesh):
		push_error("[town] 역 남쪽 돌담이나 갓돌의 열린 이음매")
		failed = true
		return
	for p in garden.posts:
		if p.y<2.65 or not garden.blocked(Vector2(p.x,p.z)):
			push_error("[town] 역 남쪽 난간·담 접지와 충돌 확인 %s"%p)
			failed = true
			return
	if not garden.blocked(Vector2(106.18,22.25)):
		push_error("[town] 꽃집 진열대 경계 누락")
		failed = true
	for offset: float in [-.38,.38]:
		walker.reset()
		walker.foot_y = 4.15
		walker.eye = Vector3(97.,4.15+walker.EYE,20.35)
		var trail := PackedVector3Array([Vector3(97.,0,20.35),Vector3(106.4,0,20.64+offset),
			Vector3(109.1,0,18.73+offset),Vector3(111.7,0,14.84+offset),Vector3(119.2,0,10.61+offset),
			Vector3(123.,0,6.25+offset),Vector3(125.3,0,3.26+offset),Vector3(131.,0,1.41+offset)])
		for xy: Vector2 in garden.TRAIL.slice(1):
			trail.append(Vector3(xy.x,0,xy.y+offset))
			if xy==Vector2(142.8,-9.76):
				var landing: Vector3 = garden.LAWN+garden.LAWN_SIDE*offset
				trail.append(landing+garden.LAWN_UP*3.56)
				trail.append(landing-garden.LAWN_UP*.92)
				trail.append(landing+garden.LAWN_UP*3.56)
				trail.append(Vector3(xy.x,0,xy.y+offset))
		trail.append(Vector3(174.,0,-24.19+offset))
		# N339·N342 의 선로 쪽 난간 끝을 돌아 차도로 나간다.
		trail.append(Vector3(183.6,0,-30.8+offset))
		trail.append(Vector3(186.14,0,-37.74+offset))
		trail.append(Vector3(196.89,0,-49.45))
		follow(trail)
		trail.reverse()
		follow(trail)
	# 지하로 걸을 때는 선로 쪽 울타리를 통과하고 지상으로 걸을 때는 지붕 위를 건넌다.
	var path := PackedVector3Array([Vector3(97.,0,20.35),Vector3(97.,0,18.27),Vector3(90.,0,18.27),Vector3(86.6,0,18.37)])
	follow(path)
	if walker.foot_y<3.:
		push_error("[town] 지하도 위 보행 높이 확인")
		failed = true
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 역 남쪽 꽃집·벚나무 둘레 두 줄 및 터널 지붕 위 왕복 통과")

func check_station_loop(north: Array) -> void:
	var walker := town.walker
	var station := walker.station_garden
	var stop := Town.StationStop
	walker.reset()
	var path := PackedVector3Array()
	for pair: Array in north:
		path.append(Vector3(pair[0],0,-pair[1]))
	path.append_array(PackedVector3Array([Vector3(95.24,0,-20.85),Vector3(88.6,0,-20.85),
		Vector3(88.6,0,20.35),Vector3(99.7,0,20.35),Vector3(106.4,0,20.64),
		Vector3(109.1,0,18.73),Vector3(111.7,0,14.84),Vector3(119.2,0,10.61),
		Vector3(123.,0,6.25),Vector3(125.3,0,3.26)]))
	for xy: Vector2 in station.TRAIL:
		path.append(Vector3(xy.x,0,xy.y))
	follow(path)
	for i in 3:
		var at: Vector3 = station.ORIGIN+station.UPHILL*[.66,.03,-.34][i]
		follow(PackedVector3Array([at]))
		if absf(walker.foot_y-(3.431-.157*i))>.025:
			push_error("[town] 정류장 연결 계단 높이 불일치 %d"%i)
			failed = true
			return
	var across := station.ORIGIN-station.UPHILL*1.87
	var stop_front := stop.BASE+stop.FACE*1.58
	var side := station.ORIGIN-station.UPHILL*13.85
	var row := preload("res://world/districts/harbor/ShoreRow.gd")
	var door: Vector3 = row.BASE+row.FACE*1.55
	var window: Vector3 = door-row.RIGHT*8.72
	# 정류장에서 서쪽으로 이어지는 보도와 항구 지선이 보이는 돌담 끝까지 왕복.
	var west := PackedVector3Array([across,Vector3(168.,0,-20.3),Vector3(162.,0,-14.),
		Vector3(158.,0,-10.5),Vector3(154.,0,-8.)])
	west.append(station.SEAT+station.FACE*.87)
	follow(west)
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=station.REST or town.rest_view!=station.VIEW:
		push_error("[town] 남쪽 돌담 벤치 착석 실패")
		failed = true
		return
	town.toggle_seat()
	west.reverse()
	follow(west)
	follow(PackedVector3Array([side,door,window,door,side,across]))
	if not walker.near_obstacle(Vector2(162.89,2.31)):
		push_error("[town] 역 앞 생선가게 난간 충돌 누락")
		failed = true
	var south := PackedVector3Array(preload("res://world/districts/station/StationEdge.gd").WALK_ROUTE)
	follow(south)
	south.reverse()
	follow(south)
	# N379·N384. 생선가게 모퉁이 전봇대를 돌아 처마 밑 보도로 과자점 앞까지 간다.
	var eaves := PackedVector3Array([Vector3(176.,0,-13.),Vector3(167.,0,-4.),Vector3(160.,0,3.),Vector3(160.6,0,3.4),Vector3(161.9,0,3.7),Vector3(162.75,0,4.2),Vector3(164.6,0,2.4),
			Vector3(170.4,0,-3.8),Vector3(175.3,0,-9.0),Vector3(178.5,0,-12.4)])
	follow(eaves)
	eaves.reverse()
	follow(eaves)
	follow(PackedVector3Array([across,stop_front,stop.BASE+stop.FACE*.58]))
	for post: Vector3 in preload("res://world/districts/station/StationEdge.gd").POSTS:
		var flat := Vector2(post.x,post.z)
		if is_finite(walker.grid_height(flat)) and (not walker.near_obstacle(flat) or absf(walker.grid_height(flat)-post.y)>.08):
			push_error("[town] 역 남쪽 전봇대 접지·경계 누락 "+str(post))
			failed = true
	if not walker.near_obstacle(Vector2(row.BASE.x,row.BASE.z)+Vector2(row.FACE.x,row.FACE.z)*.87):
		push_error("[town] 과자점 문턱 경계 누락")
		failed = true
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=stop.REST or town.rest_view!=stop.VIEW:
		push_error("[town] 정류장 벤치 착석 실패")
		failed = true
		return
	town.toggle_seat()
	# 정류장에서 선로 쪽 보도판을 끝까지 걸어 건널목 앞 보도로 나온다.
	var slab := PackedVector3Array([stop_front,Vector3(180.4,0,-32.3),Vector3(181.5,0,-35.5),Vector3(182.6,0,-38.5),
		Vector3(184.35,0,-41.05),Vector3(187.3,0,-43.)])
	follow(slab)
	slab.reverse()
	follow(slab)
	follow(PackedVector3Array([stop_front,Vector3(183.6,0,-30.8),Vector3(186.14,0,-37.74),Vector3(196.89,0,-49.45),
		Vector3(191.6,0,-56.76),Vector3(183.95,0,-67.32),Vector3(164.46,0,-55.1),walker.spawn]))
	if not failed:
		print("[town] 역 지하도·꽃집·정류장 세 단·횡단보도·벤치·건널목 순환 통과")

func check_underpass() -> void:
	var walker := town.walker
	walker.foot_y = Town.Underpass.LOW
	for sign_side: float in [-1.,1.]:
		for z in range(-19,20):
			if not walker.near_obstacle(Vector2(88.6+sign_side*.84,z)):
				push_error("[town] 지하도 손잡이 바깥으로 진입 가능")
				failed = true
				return
	for offset: float in [0.,-.47,.47]:
		var path := PackedVector3Array([Vector3(95.24,3.21,-25.),Vector3(95.24,3.32,-20.85+offset)])
		for i in range(15,-1,-1):
			path.append(Vector3(89.65+i*.30,.32+.18*(i+1),-20.85+offset))
		path.append(Vector3(88.6+offset,.32,-20.85+offset))
		path.append(Vector3(88.6+offset,.32,20.35+offset))
		for i in 20:
			path.append(Vector3(89.65+i*.30,.32+.186*(i+1),20.35+offset))
		path.append(Vector3(97.,4.15,20.35+offset))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			for point in path:
				follow(PackedVector3Array([point]))
				if absf(walker.foot_y-point.y)>.095:
					push_error("[town] 역 지하도 높이 불일치 %s"%point)
					failed = true
					return
			path.reverse()
			if direction==0 and offset==0.:
				follow(PackedVector3Array([Vector3(99.32,4.15,21.61)]))
				town.toggle_seat()
				if not town.sitting or town.rest_eye!=Town.Underpass.REST or town.rest_view!=Town.Underpass.VIEW:
					push_error("[town] 역 남쪽 벤치 착석 실패")
					failed = true
					return
				town.toggle_seat()
	if not failed:
		print("[town] 역 지하도 양쪽 36단과 선로 아래 통로 세 줄 왕복·남쪽 벤치 통과")

func check_west_avenue() -> void:
	var street := town.get_node_or_null("WestAvenue") as WestAvenue
	var walker := town.walker
	if not street or street.guard.size()<90 or street.covers.size()<130:
		push_error("[town] 서쪽 상점길 난간·측구 누락")
		failed = true
		return
	walker.reset()
	walker.foot_y = street.line[0].y
	walker.eye = street.line[0]+Vector3.UP*walker.EYE
	for i in range(1,street.guard.size()):
		if i==street.split:
			continue
		var at := street.guard[i-1].lerp(street.guard[i],.5)
		if not walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 서쪽 선로 난간 충돌 누락 %d"%i)
			failed = true
	for x: float in [94.5,95.,95.5]:
		for j in 10:
			if walker.near_obstacle(Vector2(x,-22.-j*.4)):
				push_error("[town] 역 지하도 앞 접근 폭 부족")
				failed = true
	for cover in street.covers:
		var level := walker.height_at(Vector2(cover.x,cover.z))
		if not is_finite(level) or absf(level-cover.y)>.04:
			push_error("[town] 서쪽 측구와 차도 높이 불일치 %s"%cover)
			failed = true
	var path := street.line.duplicate()
	follow(path)
	path.reverse()
	follow(path)
	print("[town] 서쪽 공원·상점길·건널목 왕복과 배수로·선로 난간 경계 통과")

# 차도에서 난간·화단·볼라드 쪽으로 밀어도 넘어가지 않아야 한다.
func check_road_guard() -> void:
	var walker := town.walker
	for item: Array in [[Vector2(246.5,-78.2),Vector2(250.7,-77.7)],[Vector2(249.2,-74.2),Vector2(252.3,-76.4)],
			[Vector2(248.2,-83.4),Vector2(251.5,-80.3)],[Vector2(240.9,-68.6),Vector2(242.9,-65.3)],[Vector2(231.6,-62.6),Vector2(233.1,-59.4)]]:
		var from: Vector2 = item[0]
		var to: Vector2 = item[1]
		walker.reset()
		walker.foot_y = walker.height_at(from)
		walker.eye = Vector3(from.x,walker.foot_y+walker.EYE,from.y)
		var push := (to-from).normalized()
		for frame in 90:
			walker.move(Vector3(push.x,0,push.y),1./60)
		var gone := (Vector2(walker.eye.x,walker.eye.z)-from).dot(push)
		if not is_finite(walker.foot_y) or gone<.2 or gone>from.distance_to(to)-.5:
			push_error("[town] 서쪽 도로 난간·화단 막힘 오류 %s %.2f m" % [from,gone])
			failed = true
			return
	print("[town] 서쪽 도로 난간과 화단 다섯 곳 막힘 확인")

# 흰 3층집에서 약국 뒤를 지나 좁은 3층집까지, 그리고 두 가게 틈으로 상점가 쪽까지 왕복한다.
func check_avenue_shops() -> void:
	var walker := town.walker
	for at: Vector2 in [Vector2(294.,-104.9),Vector2(302.,-109.3),Vector2(306.,-111.2),Vector2(303.5,-113.03)]:
		var level := walker.height_at(at)
		walker.foot_y = level if is_finite(level) else 4.1
		if not walker.near_obstacle(at) and is_finite(level):
			push_error("[town] 큰길 가게 앞면·난간 충돌 누락 %s"%at)
			failed = true
	for turns: Array in [[Vector2(288.4,-103.7),Vector2(293.4,-106.05),Vector2(298.,-108.6),Vector2(301.4,-110.6),Vector2(305.4,-112.5)],
			[Vector2(297.6,-108.4),Vector2(298.1,-106.6),Vector2(299.9,-102.8),Vector2(302.1,-98.),Vector2(302.3,-92.8),Vector2(303.,-91.)]]:
		var path := PackedVector3Array()
		for at: Vector2 in turns:
			var h := walker.height_at(at)
			if not is_finite(h):
				push_error("[town] 큰길 가게 앞 보도 바닥 없음 %s"%at)
				failed = true
				return
			path.append(Vector3(at.x,h,at.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	print("[town] 큰길 약국·운동구점 앞 보도와 상점가 쪽 틈 왕복 통과")

func check_back_lane() -> void:
	var walker := town.walker
	var lane := town.get_node("BackLane")
	# 어귀 기둥. 벽 앞 물건은 feet로 검사한다.
	for at: Vector2 in [Vector2(264.18,-68.07)]:
		walker.foot_y = walker.height_at(at)
		if not walker.near_obstacle(at):
			push_error("[town] 뒷골목 어귀 물건 충돌 누락 %s"%at)
			failed = true
	for foot: Vector3 in lane.feet:
		walker.foot_y = foot.y
		if not walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 뒷골목 벽 앞 물건 충돌 누락 %s"%foot)
			failed = true
	if failed:
		return
	for turns: Array in [[Vector2(265.2,-71.5),Vector2(264.9,-68.4),Vector2(265.1,-66.),Vector2(266.9,-60.),Vector2(267.4,-57.),Vector2(268.7,-51.)],
			[Vector2(262.5,-70.6),Vector2(264.86,-69.0),Vector2(264.95,-67.4),Vector2(264.6,-66.),Vector2(266.35,-61.),Vector2(267.1,-58.),Vector2(268.2,-51.)],
			[Vector2(268.,-71.5),Vector2(265.25,-69.),Vector2(265.75,-66.),Vector2(267.5,-60.),Vector2(268.2,-57.),Vector2(269.3,-51.)]]:
		var path := PackedVector3Array()
		for at: Vector2 in turns:
			var h := walker.height_at(at)
			if not is_finite(h):
				push_error("[town] 뒷골목 바닥 없음 %s"%at)
				failed = true
				return
			path.append(Vector3(at.x,h,at.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		if failed:
			return
		path.reverse()
		follow(path)
		if failed:
			return
	# 금붕어 가게 앞 붉은 디딤 두 단
	var tea := walker.tea
	for want: Array in [[.58,.36],[.90,.18]]:
		var spot: Vector3 = tea.to_global(Vector3(3.72,0,want[0]))
		var top := walker.height_at(Vector2(spot.x,spot.z))
		if absf(top-tea.position.y-tea.RED_BASE-(want[1] as float))>.005:
			push_error("[town] 붉은 디딤 발 높이 오류 %s"%top)
			failed = true
			return
	print("[town] 뒷골목 세 줄 왕복과 어귀 물건 충돌 통과")

func check_avenue() -> void:
	var street := town.get_node_or_null("Avenue") as Avenue
	var bridge := town.walker.bridge
	if not street or street.line.size()<=112 or not bridge:
		push_error("[town] 큰길 또는 육교 자료 누락")
		failed = true
		return
	lookout_round_trip(street.station_crossing.duplicate())
	if failed:
		return
	# 마을 전체 기둥 수와 분리해 큰길의 가로등을 각각 검사한다.
	if not town.walker.lamp_posts.has(street.lamp_base(14)) or town.walker.lamp_posts.has(street.lamp_base(37)):
		push_error("[town] 큰길 식당 앞 가로등 또는 선로 쪽 옛 충돌 확인")
		failed = true
		return
	# N305. 차로 표시가 끝나는 두 반사봉과 직진 표지판 안쪽으로 왕복한다.
	var sidewalk := PackedVector3Array()
	var cycle_walker := town.walker
	cycle_walker.reset()
	for i in range(17,48):
		var pos := street.point_at(i,4.44) if i<street.OPEN.x else street.lane(i,2)
		if i in [19,23,31]:
			cycle_walker.foot_y = pos.y
			if not cycle_walker.near_obstacle(Vector2(pos.x,pos.z)):
				push_error("[town] N305 보도 경계 기둥 충돌 누락 %d"%i)
				failed = true
				return
		var at := pos+street.sides[i]*.95
		var ground := cycle_walker.height_at(Vector2(at.x,at.z))
		if not is_finite(ground) or absf(ground-pos.y)>.23:
			push_error("[town] N305·298·286 보도 단차 %d %s"%[i,ground])
			failed = true
			return
		sidewalk.append(Vector3(at.x,ground,at.z))
	cycle_walker.foot_y = sidewalk[0].y
	cycle_walker.eye = sidewalk[0]+Vector3.UP*cycle_walker.EYE
	follow(sidewalk)
	sidewalk.reverse()
	follow(sidewalk)
	if failed:
		return
	print("[town] N305·298·286 반사봉에서 육교 앞까지 선로 쪽 보도 왕복 통과")
	# 계단 외곽과 연석 안쪽 사이의 수평 거리를 실제 육교 좌표로 검사한다.
	var clearance := INF
	var edges := PackedVector3Array()
	for i in range(street.KERB_BACK,street.line.size()-1):
		for k: int in [i,i+1]:
			edges.append(street.lane(k,-2) if k<street.OPEN.y else street.point_at(k,-4.44))
	for i in range(0,edges.size(),2):
		var a := bridge.to_local(edges[i])
		var b := bridge.to_local(edges[i+1])
		for j in range(11):
			var p := a.lerp(b,j/10.0)
			# 걷는 높이로 내려오는 것은 두 원기둥이다. 계단 자체는 연석 위를 지나지 않는다.
			for at: Vector2 in bridge.COLUMNS:
				clearance = minf(clearance,Vector2(p.x-bridge.length,p.z).distance_to(at)-.215-.095)
	# 사진의 기둥은 연석 바로 곁에 선다. 차도 안으로만 들어가지 않으면 된다.
	if clearance<0.35:
		push_error("[town] 계단 옆 연석 간격 부족 " + str(clearance))
		failed = true
	print("[town] 계단 옆 연석 최소 간격 %.2f m" % clearance)

	var walker := town.walker
	# 난간 안쪽 보도에서 끝을 돌아 어귀를 건너고, 화단과 건물 사이 넓은 포장으로 간다.
	for shift: float in [0.,.35,.7]:
		var path := PackedVector3Array()
		# 어귀의 지붕 기둥과 파란 아치는 가게 쪽으로 돌아간다.
		for flat: Vector2 in [Vector2(251.6,-78.6),Vector2(251.75,-76.4),Vector2(252.75,-73.95),
				Vector2(254.35,-72.75),Vector2(253.6,-70.9+shift),Vector2(251.2,-70.6+shift),Vector2(247.6,-67.6+shift*.6),Vector2(246.5,-64.9+shift*.3),Vector2(243.2,-62.6+shift*.3)]:
			var p := Vector3(flat.x,walker.height_at(flat),flat.y)
			if not p.is_finite():
				push_error("[town] 삼거리 보행면 누락")
				failed = true
				return
			path.append(p)
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 난간 안쪽 보도와 본통 어귀 세 줄 왕복 통과")
	# 육교 밑에서 동쪽으로 가는 선로 쪽 보도. 전차선 기둥 받침과 연석 사이로 지나간다.
	var rail_side := PackedVector3Array()
	for i in range(66,111,3):
		var q: Vector3 = street.lane(i,2)+street.sides[i]*(1.15 if i>82 else .9)
		var h := walker.height_at(Vector2(q.x,q.z))
		if not is_finite(h) or absf(h-street.line[i].y)>.12:
			push_error("[town] 선로 쪽 보도 높이 확인 %d %s"%[i,h])
			failed = true
			return
		rail_side.append(Vector3(q.x,h,q.z))
	walker.reset()
	walker.foot_y = rail_side[0].y
	walker.eye = rail_side[0]+Vector3.UP*walker.EYE
	follow(rail_side)
	rail_side.reverse()
	follow(rail_side)
	if failed:
		return
	print("[town] 육교 동쪽 선로 옆 보도 왕복 통과")
	check_road_guard()

	var post := street.stop_sign.position
	var axis := Avenue.BRANCH.normalized()
	var offset := post-street.line[54]
	if not walker.lamp_posts.has(post) or offset.dot(axis)<8.15 or absf(offset.dot(axis.cross(Vector3.UP)))<3.53:
		push_error("[town] 삼거리 정지 표지 위치 또는 충돌 누락")
		failed = true
		return
	var alley := PackedVector3Array()
	for point: Vector2 in [Vector2(7,4.95),Vector2(10,4.73),Vector2(13,4.55),Vector2(15,4.8),
			Vector2(16.75,6.18),Vector2(17.7,6.65),Vector2(19,7.05)]:
		var foot := street.branch_point(walker,point.x,point.y)
		if not foot.is_finite():
			push_error("[town] 빵집 옆 보행면 누락")
			failed = true
			return
		alley.append(foot)
	walker.reset()
	walker.foot_y = alley[0].y
	walker.eye = alley[0]+Vector3.UP*walker.EYE
	follow(alley)
	alley.reverse()
	follow(alley)
	if not failed:
		print("[town] 정지 표지 옆에서 빵집 골목 왕복 통과")

	check_bakery_lane()

func check_bakery_lane() -> void:
	var lane := town.get_node("BakeryLane") as Node3D
	var walker := town.walker
	# 수국 화분과 실외기 사이에서 출발해 쪽문 앞 좁아지는 구간을 양쪽으로 걷는다.
	for shift: float in [-.18,.18]:
		var path := PackedVector3Array()
		for p: Vector2 in [Vector2(0,1.36),Vector2(3,1.36),Vector2(6,1.31),
				Vector2(9,1.34),Vector2(13,1.29),Vector2(17,1.24),Vector2(19,.87),Vector2(20.8,.86)]:
			path.append(lane.to_global(Vector3(-p.x,0,p.y+shift)))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		if failed:
			return
		for frame in range(45):
			walker.move(-lane.global_basis.x,1./60.)
		var stop := -lane.to_local(walker.eye).x
		if stop<20.77 or stop>21.19:
			push_error("[town] 빵집 뒤 쪽문 정지 위치 확인 "+str(stop))
			failed = true
			return
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 빵집 맞은편 나팔꽃 골목 두 줄 왕복과 쪽문 경계 통과")

func check_studio() -> void:
	var studio := town.studio
	if not studio or not studio.exhibits.find_child("WeddingFrame",true,false):
		push_error("[town] 사진관 혼례 액자 누락")
		failed = true
		return
	var was_boarded := studio.is_boarded
	for year: int in [2026,2036,2026]:
		studio.set_year(year)
		var later := year==2036
		if studio.exhibits.visible==later or studio.boarded.visible!=later or studio.pane_material.get_shader_parameter("touched"):
			push_error("[town] 사진관 시기 전환 실패 "+str(year))
			failed = true
		studio.touch_glass(true)
		if studio.pane_material.get_shader_parameter("touched")==later:
			push_error("[town] 사진관 손자국 시기 확인 "+str(year))
			failed = true
	for key: String in ["ferry","hillside"]:
		var photo := studio.exhibits.get_node_or_null(key) as MeshInstance3D
		if not photo or not photo.mesh.surface_get_material(0).get_shader_parameter("print_image"):
			push_error("[town] 사진관 풍경 인화 누락 "+key)
			failed = true
	studio.set_year(2036 if was_boarded else 2026)
	if failed:
		return
	print("[town] 사진관 풍경 두 장·혼례 액자와 2026년 손자국·2036년 판자 전환 통과")
	var walker := town.walker
	var front := walker.studio_front
	if front.size()!=2:
		push_error("[town] 사진관 진열창 누락")
		failed = true
		return
	var outward := (front[1]-front[0]).normalized().rotated(PI/2)
	for t: float in [0.17,0.5,0.83]:
		var glass := front[0].lerp(front[1],t)
		var start := glass+outward*1.75
		walker.reset()
		walker.foot_y = walker.height_at(start)
		if not is_finite(walker.foot_y):
			push_error("[town] 사진관 앞 지면 누락")
			failed = true
			return
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.y)
		for frame in range(80):
			walker.move(Vector3(-outward.x,0,-outward.y),1.0/60)
			var gap := (Vector2(walker.eye.x,walker.eye.z)-glass).dot(outward)
			if gap<0.299 or (frame==79 and gap>0.63):
				push_error("[town] 사진관 진열창 거리 오류 %.2f m" % gap)
				failed = true
				return
	print("[town] 사진관 진열창 접근 3곳 통과")

func check_camera_lane() -> void:
	# B2492의 외벽을 따라 육교 쪽 두 단부터 과일 가게가 보이는 길까지.
	var walker := town.walker
	var start := Vector2(261.22,-83.7)
	var axis := Vector2(2.51,4.03).normalized()
	var outward := Vector2(axis.y,-axis.x)
	# 가게 벽은 계단과 나란하지 않다. 계단 난간에서 같은 거리로 걷도록 벽에서 떨어진 값을 줄여 간다.
	for line: float in [1.31,1.41,1.51]:
		var path := PackedVector3Array()
		for i in range(87):
			var x := -.35+i*.1
			var p := start+axis*x+outward*(line-.108*x)
			var h := walker.height_at(p)
			if not is_finite(h) or (not path.is_empty() and absf(h-path[-1].y)>.151):
				push_error("[town] 카메라 골목 포장 단차 %s 높이 %.3f"%[p,h])
				failed = true
				return
			if i in [3,8,14,48,66,73]:
				var target: float = {3:3.65,8:3.51,14:3.39,48:3.45,66:3.45,73:3.36}[i]
				if absf(h-target)>.011:
					push_error("[town] 카메라 골목 돌판과 보행면 불일치 "+str(p))
					failed = true
					return
			path.append(Vector3(p.x,h,p.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 중고 카메라 골목과 육교 아래 두 단 세 줄 왕복 통과")

func check_kiriya() -> void:
	var walker := town.walker
	var edges := walker.shop_edges
	# N318 다다미 진열대를 벽창으로 교체해 기존 진열대 한 곳을 뺐다.
	const NorthRow := preload("res://world/districts/west/NorthRow.gd")
	var row := town.get_node("NorthRow") as NorthRow
	# 역 앞길의 난간·울타리·3층집 경계는 StationWalks 가 센 만큼 더한다.
	if row.first_edge!=74 or row.limits.is_empty() or not walker.station_walks or edges.size()!=row.first_edge+row.limits.size()+2+walker.station_walks.edge_count:
		push_error("[town] 기존 26곳 진열창·역 북쪽 경계·꽃집 앞 난간 등록 확인 필요")
		failed = true
		return
	walker.reset()
	# 역 북쪽 경계 뒤, 역 앞길(StationWalks) 앞에 붙는 꽃집 앞 난간 양 끝과 가운데.
	var florist: int = edges.size()-walker.station_walks.edge_count-2
	for t: float in [.05,.5,.95]:
		var guard := edges[florist].lerp(edges[florist+1],t)
		walker.foot_y = walker.height_at(guard)
		if not is_finite(walker.foot_y) or not walker.near_obstacle(guard):
			push_error("[town] 꽃집 앞 난간 접지·충돌 누락 "+str(guard))
			failed = true
			return
	for j in range(0,row.limits.size(),2):
		var at := row.limits[j].lerp(row.limits[j+1],.5)
		walker.foot_y = row.position.y
		if not walker.near_obstacle(at):
			push_error("[town] 역 북쪽 장애물 충돌 누락 "+str(at))
			failed = true
			return
	for i in range(0,row.first_edge,2):
		var edge := edges[i+1]-edges[i]
		var normal := edge.normalized().rotated(PI/2)
		var middle := edges[i]+edge*.5
		var start := middle+normal*1.15
		# 카메라 진열장 앞은 1.15 m 뒤가 바로 육교 계단 옆판이다.
		if not is_finite(walker.bridge.floor_for(start,3.45,3.45)):
			start = middle+normal*.72
		walker.reset()
		walker.foot_y = walker.height_at(start)
		if not is_finite(walker.foot_y):
			push_error("[town] 가게 앞 보행면 누락 "+str(start))
			failed = true
			return
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.y)
		for frame in range(65):
			walker.move(Vector3(-normal.x,0,-normal.y),1./60)
			var gap := (Vector2(walker.eye.x,walker.eye.z)-middle).dot(normal)
			if gap<.289 or (frame==64 and gap>.47):
				push_error("[town] 상점 앞 접근 오류 %d %.2f m" % [i,gap])
				failed = true
				return
	print("[town] 육교·공원·역·선로 앞 기존 20곳 접근과 역 북쪽 경계 충돌 통과")

func check_loop(route: Array) -> void:
	var walker := town.walker
	var path := PackedVector3Array()
	for xy: Array in route:
		var h := walker.height_at(Vector2(xy[0],-xy[1]))
		if not is_finite(h):
			push_error("[town] 순환길 보행면 누락 "+str(xy))
			failed = true
			return
		path.append(Vector3(xy[0],h,-xy[1]))
	var length := 0.
	for i in range(1,path.size()):
		length += path[i].distance_to(path[i-1])
	if length<200 or path[0].distance_to(path[-1])>.05:
		push_error("[town] 항구 순환길 연결 확인")
		failed = true
		return
	walker.reset()
	walker.foot_y = path[0].y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 항구 순환길 %.1f m 양방향 통과"%length)

func check_fish() -> void:
	const Fish := preload("res://world/nature/Goldfish.gd")
	var nearest := INF
	for tick in range(1201):
		var school := PackedVector3Array()
		for i in range(Fish.COUNT):
			var pose := Fish.swim(i,tick*.05)
			var p := pose.origin
			# 꼬리가 최대한 휘어도 뒤판과 유리 사이에 남도록 몸통과 꼬리 끝을 따로 검사한다.
			var tail := pose*Vector3(-.113,0,0)
			var swing := .049*absf(pose.basis.z.z)+.026*absf(pose.basis.y.z)
			if absf(p.x-float(Fish.CENTERS[i/6]))>.79 or p.y<.844 or p.y>1.395 or absf(p.z-.245)>.07 or tail.z-swing<.105 or tail.z+swing>.386:
				push_error("[town] 수조 바깥 금붕어 %d 시각 %.2f 위치 %s 꼬리 %s 폭 %.3f"%[i,tick*.05,p,tail,swing])
				failed = true
				return
			for other in school:
				nearest = minf(nearest,other.distance_to(p))
			school.append(p)
	if nearest<.11:
		push_error("[town] 금붕어 간격 확인 "+str(nearest))
		failed = true
	else:
		print("[town] 수조 두 곳 60초 유영과 최소 중심 간격 %.3f m 통과"%nearest)

func check_trackside() -> void:
	var row := town.walker.trackside
	if not row:
		push_error("[town] N260 벽돌집 누락")
		failed = true
		return
	for depth: float in [1.8,2.24,2.77]:
		lookout_round_trip(PackedVector3Array([row.to_global(Vector3(-.1,0,depth)),row.to_global(Vector3(15.6,0,depth))]))
		if failed:
			return
	var entry := PackedVector3Array([row.to_global(Vector3(1.33,0,2.15))])
	for j in 4:
		var landing := row.to_global(Vector3(1.33,0,1.17-j*.235))
		entry.append(landing)
		if absf(town.walker.height_at(Vector2(landing.x,landing.z))-(6.63+.16*j))>.02:
			push_error("[town] N260 현관 발 높이 "+str(j))
			failed = true
			return
	lookout_round_trip(entry)
	for probe: Vector2 in [Vector2(1.33,.31),Vector2(3.,1.),Vector2(11.5,1.)]:
		var at := row.to_global(Vector3(probe.x,0,probe.y))
		if not town.walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] N260 문·벽·난간 충돌 누락 "+str(at))
			failed = true

func check_track_shops() -> void:
	var row := town.walker.track_shops
	if not row:
		push_error("[town] 선로 맞은편 점포 누락")
		failed = true
		return
	# N303 차양 끝의 두 관은 붙어 있다. 한쪽은 샛길로, 다른 쪽은 점포 앞으로 통한다.
	var garden := town.walker.track_garden
	if not garden:
		push_error("[town] N303 차양 연결 누락")
		failed = true
		return
	var post := garden.canopy_post
	var flat := Vector2(post.x,post.z)
	var ground := town.walker.height_at(flat)
	town.walker.foot_y = post.y
	if not is_finite(ground) or absf(ground-post.y)>.25 or not town.walker.near_obstacle(flat):
		push_error("[town] N303 차양 끝 기둥 접지·충돌 누락 "+str(ground))
		failed = true
		return
	var inside := PackedVector3Array()
	for i in 7:
		inside.append(garden.to_global(Vector3(38.4+i*.69,0,-3.78)))
	lookout_round_trip(inside)
	if failed:
		return
	print("[town] N303 차양 끝 기둥과 샛길 쪽 왕복 통과")
	# 사선 건물의 계단 끝과 12.5cm 보행 격자 사이에 틈이 없어야 한다.
	for i in 339:
		for d: float in [.958,.981,1.006,1.049]:
			var p := row.to_global(Vector3(.081+i*.04,0,d))
			if not is_finite(town.walker.height_at(Vector2(p.x,p.z))):
				push_error("[town] 선로 앞 점포 발판 틈 "+str(p))
				failed = true
				return
	for depth: float in [1.14,1.63,2.17]:
		var path := PackedVector3Array()
		for i in 30:
			path.append(row.to_global(Vector3(i*.5-.43,0,depth)))
		lookout_round_trip(path)
		if failed:
			return
	for x: float in [3.625,8.582]:
		var face := row.to_global(Vector3(x,0,.508))
		var step := row.to_global(Vector3(x,0,.784))
		var upper := town.walker.height_at(Vector2(face.x,face.z))
		var lower := town.walker.height_at(Vector2(step.x,step.z))
		if not is_finite(upper) or not is_finite(lower) or absf(upper-3.31)>.005 or absf(lower-3.17)>.005:
			push_error("[town] 선로 맞은편 점포 디딤 높이 오류")
			failed = true
			return
		lookout_round_trip(PackedVector3Array([row.to_global(Vector3(x,0,2.45)),step,face]))
		if failed:
			return
	for x: float in [1.48,9.45,11.41,13.36]:
		var at := row.to_global(Vector3(x,0,.658 if x<2. else .88))
		if not town.walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 식당 격자창과 꽃집 진열대 경계 누락")
			failed = true
			return
	print("[town] 선로 앞 식당과 꽃집 세 줄 왕복·두 문턱·진열대 경계 통과")

func check_port_windows() -> void:
	var walker := town.walker
	var count := 0
	for windows in walker.port_windows:
		for pane: Vector2 in windows.cases:
			count += 1
			for ratio: float in [-.42,0.,.42]:
				var x := pane.x+ratio*pane.y
				var front := windows.to_global(Vector3(x,0,.36))
				var clear := windows.to_global(Vector3(x,0,.83))
				var flat := Vector2(clear.x,clear.z)
				walker.reset()
				walker.foot_y = walker.height_at(flat)
				if not is_finite(walker.foot_y) or walker.near_obstacle(flat) or not walker.near_obstacle(Vector2(front.x,front.z)):
					push_error("[town] 상점 진열창과 통행 공간 겹침 "+str(flat))
					failed = true
					return
	if count!=1:
		push_error("[town] 금붕어 가게 진열창 누락")
		failed = true
		return
	var tea := walker.tea
	if not tea:
		push_error("[town] 단팥집 입구 누락")
		failed = true
		return
	for x: float in [tea.DOOR-.39,tea.DOOR,tea.DOOR+.39]:
		var approach := PackedVector3Array()
		for z: float in [1.52,1.30,1.115,.885,.655,.405]:
			var p := tea.to_global(Vector3(x,0,z))
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y) or (not approach.is_empty() and absf(p.y-approach[-1].y)>.19):
				push_error("[town] 단팥집 문 앞 단차 오류 "+str(p))
				failed = true
				return
			approach.append(p)
		walker.reset()
		walker.foot_y = approach[0].y
		walker.eye = approach[0]+Vector3.UP*walker.EYE
		follow(approach)
		if absf(walker.foot_y-tea.position.y-tea.TOP)>.005:
			push_error("[town] 단팥집 윗참 진입 실패")
			failed = true
			return
		approach.reverse()
		follow(approach)
	# 골목이 굽기 전까지 양쪽 진열창 가까이와 가운데에서 모두 걸어본다.
	var axis := Vector2(.27077,.96264).normalized()
	var across := Vector2(axis.y,-axis.x)
	for off: float in [-.51,0.,.51]:
		var path := PackedVector3Array()
		for i in range(39):
			var t := 5.6+.5*i
			var p := Vector2(263.18,-72.55)+axis*t+across*(off-.041*maxf(t-17.,0.))
			var h := walker.height_at(p)
			if not is_finite(h):
				push_error("[town] 상점 골목 지면 누락 "+str(p))
				failed = true
				return
			path.append(Vector3(p.x,h,p.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 금붕어 가게·귤 가게·범포 공방 진열창 12지점과 단팥집 네 단·골목 세 줄 왕복 통과")

func check_lane_shore() -> void:
	# 책방 계단이 있던 자리. 뒷골목 남쪽 끝을 세 줄로 오가고 벽과 벽 앞 물건을 확인한다.
	var walker := town.walker
	var lane := town.get_node("LaneShore")
	for foot: Vector3 in lane.feet:
		walker.foot_y = foot.y
		if not walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 뒷골목 남쪽 물건 충돌 누락 %s"%foot)
			failed = true
			return
	for at: Vector2 in [Vector2(268.6,-42.),Vector2(270.3,-36.),Vector2(272.7,-44.5),Vector2(274.2,-38.)]:
		if is_finite(walker.height_at(at)):
			push_error("[town] 뒷골목 남쪽 벽 속을 걸음 %s"%at)
			failed = true
			return
	for shift: float in [-.40,0.,.40]:
		var path := PackedVector3Array()
		for at: Vector2 in [Vector2(268.9,-51.),Vector2(269.8,-47.),Vector2(270.60,-44.),Vector2(271.05,-41.5),Vector2(271.65,-38.5),Vector2(272.35,-36.),Vector2(272.9,-33.6)]:
			var h := walker.height_at(at+Vector2(shift,0))
			if not is_finite(h) or (not path.is_empty() and absf(h-path[-1].y)>.30):
				push_error("[town] 뒷골목 남쪽 바닥 오류 %s"%at)
				failed = true
				return
			path.append(Vector3(at.x+shift,h,at.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 뒷골목 남쪽 물건 %d개·벽 네 곳·세 줄 왕복 통과"%lane.feet.size())

func check_market() -> void:
	var hill := town.walker.hill
	var missing := ["bells","laundry","mural"]
	for shop in hill.shops:
		missing.erase(String(shop.name))
		if shop.name=="bells":
			# 헤드리스에서는 MultiMesh가 단위 변환만 반환한다. 화면이 있으면 실제 그리기 값도 비교한다.
			var first: Array = shop.strips_pose.duplicate()
			shop._process(.25)
			for i in range(11):
				var pose: Transform3D = shop.strips_pose[i]
				if pose.is_equal_approx(first[i]) or (pose.origin+pose.basis.y*.5).distance_to(shop.knots[i])>.001:
					push_error("[town] 풍경 종이띠의 흔들림과 매듭 확인")
					failed = true
				if DisplayServer.get_name()!="headless" and not pose.is_equal_approx(shop.ribbons.get_instance_transform(i*2)):
					push_error("[town] 풍경 종이띠의 화면 위치 확인")
					failed = true
		for f: float in [-0.4,0.0,0.4]:
			var p := shop.to_global(Vector3(f*shop.width,0,shop.depth))
			if not hill.blocked(Vector2(p.x,p.z),p.y-0.6):
				push_error("[town] 가게 진열대 통과 "+str(shop.name))
				failed = true
	if not missing.is_empty() or hill.shops.size()!=3:
		push_error("[town] 해안길 가게 배치 확인 "+str(missing))
		failed = true

func check_lane_mouth() -> void:
	# 수국밭이 있던 어귀. 물건과 세 건물 속을 막고, 바닷가 보도까지 세 줄로 오간다.
	var walker := town.walker
	var lane := town.get_node("LaneMouth")
	for foot: Vector3 in lane.feet:
		walker.foot_y = foot.y
		if not walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 뒷골목 어귀 물건 충돌 누락 %s"%foot)
			failed = true
			return
	for at: Vector2 in [Vector2(279.,-26.),Vector2(281.,-25.4),Vector2(277.5,-32.),Vector2(272.,-26.),Vector2(271.,-19.6)]:
		if is_finite(walker.height_at(at)):
			push_error("[town] 뒷골목 어귀 건물 속을 걸음 %s"%at)
			failed = true
			return
	for shift: float in [-.40,0.,.40]:
		var path := PackedVector3Array()
		for at: Vector2 in [Vector2(272.6,-35.),Vector2(273.6,-31.5),Vector2(274.25,-28.8),Vector2(275.1,-25.4),Vector2(275.9,-22.),Vector2(276.92,-19.13)]:
			var h := walker.height_at(at+Vector2(shift,0))
			if not is_finite(h) or (not path.is_empty() and absf(h-path[-1].y)>.30):
				push_error("[town] 뒷골목 어귀 바닥 오류 %s"%at)
				failed = true
				return
			path.append(Vector3(at.x+shift,h,at.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	# 둥근 모서리를 지나 양쪽 벽돌 보도로 오르내린다. 가로등과 전봇대는 막는다.
	var sea := town.get_node("SeaWalk")
	for foot: Vector3 in sea.feet+town.get_node("SeaTower").feet+town.get_node("SeaLot").feet+town.get_node("SeaLoft").feet+town.get_node("SeaSide").feet:
		walker.foot_y = foot.y
		if not walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 바닷가 보도 기둥 충돌 누락 %s"%foot)
			failed = true
			return
	for goal: Array in [[Vector2(-2.2,-6.6),Vector2(-5.,-6.4)],[Vector2(5.6,-6.7),Vector2(12.5,-6.5)],
			[Vector2(5.6,-6.7),Vector2(12.5,-6.5),Vector2(24.,-5.),Vector2(40.,-3.6),Vector2(37.,-.6),Vector2(37.,.5)],
			[Vector2(5.6,-6.7),Vector2(12.5,-6.5),Vector2(24.,-5.),Vector2(29.6,-5.4),Vector2(30.0,-9.3),Vector2(27.6,-9.6),Vector2(27.0,-8.4),Vector2(25.0,-8.6)],
			[Vector2(5.6,-6.7),Vector2(12.5,-6.5),Vector2(24.,-5.),Vector2(33.2,-4.9),Vector2(33.9,-12.6)],
			[Vector2(5.6,-6.7),Vector2(12.5,-6.5),Vector2(24.,-5.),Vector2(41.57,-3.67),Vector2(43.91,-3.93),Vector2(44.55,-6.27),Vector2(45.85,-6.24),Vector2(46.27,-8.31),Vector2(48.06,-8.12),Vector2(48.6,-12.29)],
			[Vector2(5.6,-6.7),Vector2(12.5,-6.5),Vector2(24.,-5.),Vector2(40.,-3.3),Vector2(43.2,.6),Vector2(49.6,.9),Vector2(52.6,-.75),Vector2(58.3,-.2),Vector2(58.6,-3.0),Vector2(58.3,-.2),Vector2(62.2,.2),Vector2(62.0,-2.0),Vector2(62.2,.2),Vector2(66.,.6),Vector2(73.5,1.45)],
			[Vector2(5.6,-6.7),Vector2(13.4,-7.4),Vector2(13.6,-11.4)],
			[Vector2(5.6,-6.7),Vector2(15.9,-7.3),Vector2(16.3,-10.3)],[Vector2(5.6,-6.7),Vector2(19.8,-6.8),Vector2(19.8,-8.1)]]:
		var path := PackedVector3Array()
		for uv: Vector2 in [Vector2(1.7,-8.6),Vector2(1.7,-7.2)]+goal:
			var at: Vector3 = sea.spot(uv.x,uv.y,0.)
			at.y = walker.height_at(Vector2(at.x,at.z))
			if not is_finite(at.y):
				push_error("[town] 바닷가 보도 바닥 누락 %s"%uv)
				failed = true
				return
			path.append(at)
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 바닷가 둥근 보도·동쪽 골목 앞·흰 상가 기둥 층·옆 틈·주차장 왕복, 기둥 %d개 통과"%(sea.feet.size()+town.get_node("SeaTower").feet.size()+town.get_node("SeaLot").feet.size()+town.get_node("SeaSide").feet.size()))
		print("[town] 뒷골목 어귀 물건 %d개·건물 속 다섯 곳·세 줄 왕복 통과"%lane.feet.size())

func check_quay_seats() -> void:
	var dock := town.waterfront
	var village := town.get_node("Districts") as HareDistricts
	if not dock or not village.materials.has("QuayBench") or not village.materials.has("QuayDeck"):
		push_error("[town] 부두와 벤치 누락. 마을 지도 다시 생성 필요")
		failed = true
		return
	# 보행면 검사로 잡히지 않는 옛 지면의 수직 띠가 포장을 뚫는지 본다.
	var inner := AABB(Vector3(-17.65,.002,6.),Vector3(35.3,.3,9.6))
	for child in village.get_children():
		if not child is MeshInstance3D or not str(child.name).begins_with("Wall_"):
			continue
		var mesh_node := child as MeshInstance3D
		var frame := dock.global_transform.affine_inverse()*mesh_node.global_transform
		if not (frame*mesh_node.get_aabb()).intersects(inner):
			continue
		var vertices: PackedVector3Array = mesh_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v: Vector3 in vertices:
			if inner.has_point(frame*v):
				push_error("[town] 부두 상판에 솟은 벽 "+str(frame*v))
				failed = true
				return
	var walker := town.walker
	for i in 2:
		for offset: float in [-.77,0.,.77]:
			town.reset()
			var x := dock.benches[i]+offset
			var entry := dock.to_global(Vector3(x,0,13.42))
			var front := dock.to_global(Vector3(x,0,11.67))
			walker.foot_y = walker.height_at(Vector2(entry.x,entry.z))
			walker.eye = entry+Vector3.UP*walker.EYE
			if town.near_bench() or dock.seat_index(dock.to_global(Vector3(x,walker.EYE,10.05)))>=0:
				push_error("[town] 부두 산책로나 등받이 뒤에서 착석 가능")
				failed = true
				return
			check_dock_seat(entry,front,Vector3(dock.benches[i],1.29,10.956))
			if failed:
				return
	print("[town] 부두 상판·양쪽 벤치 여섯 자리 접근과 착석·복귀 통과")

func check_dock_seat(entry: Vector3,front: Vector3,expected: Vector3) -> void:
	var dock := town.waterfront
	var walker := town.walker
	follow(PackedVector3Array([front]))
	if failed:
		return
	var standing := walker.eye
	town.toggle_seat()
	for k in 60:
		town._physics_process(1./60.)
	var local := dock.to_local(town.camera.position)
	var forward := -town.camera.global_basis.z
	if not town.sitting or local.distance_to(expected)>.01 or forward.dot(dock.global_basis.z)<.91:
		push_error("[town] 부두 벤치 착석·바다 방향 확인 "+str(local))
		failed = true
		return
	town.toggle_seat()
	for k in 60:
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(standing)>.01:
		push_error("[town] 부두 벤치에서 일어난 위치 확인")
		failed = true
		return
	follow(PackedVector3Array([entry]))
	if failed:
		return

func check_east_landing() -> void:
	var dock := town.waterfront
	var walker := town.walker
	for route: Array in [
		[Vector2(0,13.4),Vector2(16,13.4),Vector2(19.5,13.4),Vector2(22.4,14.4),
		Vector2(40.64,14.4),Vector2(41.3,17.7),Vector2(20.3,17.7),Vector2(20.3,13.42)],
		[Vector2(41.3,16.7),Vector2(48,16.7),Vector2(48,24),Vector2(49,33),
		Vector2(49,39.4),Vector2(47.58,39.23),Vector2(47.58,43.28),Vector2(51.85,43.36),
		Vector2(51.85,40.6),Vector2(51.31,17.5),Vector2(48.2,16.7)],
		[Vector2(22,13.42),Vector2(22,10.6),Vector2(30,10.9),Vector2(40.7,11.7),Vector2(40.7,14.32)]
	]:
		var path := PackedVector3Array()
		for p: Vector2 in route:
			path.append(dock.to_global(Vector3(p.x,0,p.y)))
		follow_three_lines(path,.24)
		if failed:
			return
	for p: Vector2 in [Vector2(43.2,14),Vector2(35,20.2),Vector2(27,16),Vector2(33.75,19.39),Vector2(31.5,12.1),
			Vector2(49.6,41.05),Vector2(53.7,27.1),Vector2(55.66,21),Vector2(45.7,33),Vector2(49,45.2),Vector2(46.61,21.78)]:
		var point := dock.to_global(Vector3(p.x,0,p.y))
		if is_finite(walker.height_at(Vector2(point.x,point.z))):
			push_error("[town] 선착장 경계 또는 시설물 진입 "+str(p))
			failed = true
			return
	for x: float in [25.5,28.5,34.5,37.5]:
		town.reset()
		var entry := dock.to_global(Vector3(x,.025,14.6))
		var front := dock.to_global(Vector3(x,.025,13.52))
		walker.foot_y = walker.height_at(Vector2(entry.x,entry.z))
		walker.eye = entry+Vector3.UP*walker.EYE
		check_dock_seat(entry,front,Vector3(x,1.285,12.54))
		if failed:
			return
	print("[town] 동쪽 선착장과 흰 등대 왕복·경계·대기소 네 벤치 착석과 복귀 통과")

func check_market_pier() -> void:
	var dock := town.waterfront
	var walker := town.walker
	for route: Array in [
		[Vector2(0,13.4),Vector2(-20,13.4),Vector2(-26,14.1),Vector2(-31.6,15.72),
		Vector2(-33,20),Vector2(-36,26),Vector2(-38,34.5),Vector2(-56.32,34.5),
		Vector2(-56.32,38),Vector2(-35.2,38),Vector2(-35,41.34),Vector2(-30.94,41.34),
		Vector2(-30.94,36.8),Vector2(-32.3,21),Vector2(-31.6,15.72)],
		[Vector2(-33,20),Vector2(-41,23),Vector2(-56.26,24),Vector2(-56.26,34.5)]
	]:
		var path := PackedVector3Array()
		for p: Vector2 in route:
			path.append(dock.to_global(Vector3(p.x,0,p.y)))
		follow_three_lines(path,.25)
		if failed:
			return
	for p: Vector2 in [Vector2(-32.65,39.58),Vector2(-28.9,26),Vector2(-57.91,28),Vector2(-47.5,32.6),
			Vector2(-55,36),Vector2(-43,36),Vector2(-39,43.1),Vector2(-24,18.1),Vector2(-29.61,34.07)]:
		var point := dock.to_global(Vector3(p.x,0,p.y))
		if is_finite(walker.height_at(Vector2(point.x,point.z))):
			push_error("[town] 시장 좌판·기둥 또는 서쪽 부두 경계 진입 "+str(p))
			failed = true
			return
	print("[town] 중앙 부두에서 아침 시장과 빨간 등대까지 세 줄 왕복·물가 경계 통과")

func check_market_walk() -> void:
	var dock := town.waterfront
	if dock.market_paths.size()!=3:
		push_error("[town] 시장 건너편 흙길 세 갈래 누락")
		failed = true
		return
	var branch := PackedVector2Array([Vector2(243.41,-.54),Vector2(240.54,-1.38),Vector2(237.62,-2.06),
		Vector2(234.64,-2.44),Vector2(231.69,-2.56),Vector2(228.88,-1.53),Vector2(226.06,-.49)])
	var west := PackedVector2Array([Vector2(255.58,26.31),Vector2(257.35,20.68),Vector2(250.8,16.54)])
	west.append_array(dock.market_paths[0])
	west.append_array(branch)
	west.append_array(dock.market_paths[1])
	var east := PackedVector2Array([Vector2(240.54,-1.38),Vector2(243.41,-.54)])
	east.append_array(dock.market_paths[2])
	for route: PackedVector2Array in [west,east]:
		var path := PackedVector3Array()
		for p: Vector2 in route:
			path.append(Vector3(p.x,0,p.y))
		follow_three_lines(path,.34)
		if failed:
			return
	for p: Vector2 in [Vector2(240.91,4),Vector2(224.24,-7.05),Vector2(221.09,-7.22),Vector2(256.07,-6.93),Vector2(254.29,21.1)]:
		if is_finite(town.walker.height_at(p)):
			push_error("[town] 시장 산책길 안내판·울타리·나무 진입 "+str(p))
			failed = true
			return
	print("[town] 아침 시장에서 녹나무 공터·옛길·정류장·윗골목 세 줄 왕복 통과")
	check_market_park()

func check_market_park() -> void:
	var dock := town.waterfront
	var walk := town.walker
	var park := walk.market_park
	if not park or dock.park_paths.size()!=2:
		push_error("[town] 시장 북쪽 공터 길 누락")
		failed = true
		return
	var rise := dock.park_paths[0]
	var spur := dock.park_paths[1]
	var joins := dock.market_paths[1].find(rise[-1])
	if joins<0 or not rise.has(spur[-1]) or dock.market_paths[0][-1]!=spur[0]:
		push_error("[town] 공터와 시장·꽃집 골목 접속 누락")
		failed = true
		return
	for line: PackedVector2Array in [rise,spur+rise.slice(rise.find(spur[-1])+1)]:
		var path := PackedVector3Array()
		for p in line+dock.market_paths[1].slice(joins+1):
			path.append(Vector3(p.x,0,p.y))
		follow_three_lines(path,.36)
		if failed:
			return
	for p: Vector2 in [Vector2(227.21,-22.34),Vector2(236.1,-6.28),Vector2(225.57,-14.94),Vector2(222.04,-23.99)]:
		if is_finite(walk.height_at(p)):
			push_error("[town] 공터 나무·울타리 진입 "+str(p))
			failed = true
			return
	for tire: Vector2 in park.TIRES:
		if not walk.near_obstacle(tire) or not is_finite(walk.grid_height(tire)):
			push_error("[town] 놀이터 타이어 접지·충돌 확인 "+str(tire))
			failed = true
			return
	var base: Transform3D = park.FRAME
	var approach := PackedVector3Array([base*Vector3(0,0,-2.54),base*Vector3(0,0,-.04)])
	follow_three_lines(approach,.13)
	if failed:
		return
	for side: float in [-1.,1.]:
		for i in 26:
			var p := base*Vector3(side*.42,0,-1.75+i*.21)
			if not walk.near_obstacle(Vector2(p.x,p.z)):
				push_error("[town] 미끄럼틀 옆 난간 관통")
				failed = true
				return
	walk.reset()
	var start := approach[0]
	walk.foot_y = walk.height_at(Vector2(start.x,start.z))
	walk.eye = Vector3(start.x,walk.foot_y+walk.EYE,start.z)
	follow(approach)
	if failed:
		return
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	town._input(key)
	if not park.riding:
		push_error("[town] 미끄럼틀 위 상호작용 실패")
		failed = true
		return
	var prev := walk.eye
	var lowest := INF
	for i in 240:
		var was_riding := park.riding
		walk.move(Vector3.ZERO,1./60.)
		if not walk.eye.is_finite() or walk.eye.distance_to(prev)>.105:
			push_error("[town] 미끄럼틀 시점 단절 "+str(i))
			failed = true
			return
		prev = walk.eye
		lowest = minf(lowest,prev.y)
		if was_riding and not park.riding:
			break
	var end := base*Vector3(0,0,park.LAND)
	if park.riding or lowest>3.75 or Vector2(walk.eye.x,walk.eye.z).distance_to(Vector2(end.x,end.z))>.02 or absf(walk.foot_y-walk.grid_height(Vector2(end.x,end.z)))>.01:
		push_error("[town] 미끄럼틀 하단 접지 실패 "+str(walk.eye))
		failed = true
		return
	follow(PackedVector3Array([base*Vector3(0,0,5.35),Vector3(231.69,0,-2.56)]))
	if failed:
		return
	park.sit(base*Vector3(0,park.TOP+walk.EYE,0))
	walk.move(Vector3.ZERO,1./60.)
	walk.reset()
	if park.riding or not walk.eye.is_equal_approx(walk.spawn+Vector3.UP*walk.EYE):
		push_error("[town] 미끄럼틀 이용 중 재시작 실패")
		failed = true
		return
	print("[town] 시장 공터 두 진입로·꽃집 골목 왕복과 타이어·미끄럼틀 계단 상하행·착지·재시작 통과")


func check_net_lane() -> void:
	var rack := town.walker.net_rack
	var nets := town.get_node_or_null("NetLane")
	if not nets or rack.size()!=3:
		push_error("[town] 그물 건조대 누락")
		failed = true
		return
	var path := PackedVector3Array()
	for p: Vector2 in [Vector2(201.85,18.74),Vector2(202.53,16.55),Vector2(203.03,15.48),
			Vector2(203.56,13.46),Vector2(204.15,11.09),Vector2(203.12,10.37),Vector2(196.3,7.67)]:
		path.append(Vector3(p.x,0,-p.y))
	for p: Vector2 in nets.PATH:
		path.append(Vector3(p.x,0,p.y))
	for p: Vector2 in [Vector2(198.83,-9.53),Vector2(209.16,-5.73),Vector2(220.43,-1.58),Vector2(222.91,-.73)]:
		path.append(Vector3(p.x,0,-p.y))
	follow_three_lines(path,.29)
	if failed:
		return
	for i in 2:
		for j in 11:
			if not town.walker.near_obstacle(rack[i].lerp(rack[i+1],j*.1)):
				push_error("[town] 그물 건조대 관통")
				failed = true
				return
	var prev := 3.062
	for i in 60:
		var p := Vector2(203.56,-13.46).lerp(Vector2(204.15,-11.09),i/59.)
		var h := town.walker.height_at(p)
		if not is_finite(h) or absf(h-prev)>.15:
			push_error("[town] 창고 앞 두 단 높이 이상 "+str(p))
			failed = true
			return
		prev = h
	print("[town] 창고 뒷길 두 단에서 그물 건조대와 해안도로를 지나 아침 시장까지 세 줄 왕복 통과")

	check_net_seat()
	if not failed:
		check_shore_steps()
	if not failed:
		check_market_meadow()

func check_market_meadow() -> void:
	var lane := Town.NetLane
	if town.waterfront.market_paths.is_empty():
		push_error("[town] 아침 시장 산책길 자료 누락")
		failed = true
		return
	for tree: Vector2 in [Vector2(213.62,11.83),Vector2(215.43,18.54),Vector2(225.89,15.51),
			Vector2(228.36,5.8),Vector2(235.67,13.76)]:
		if is_finite(town.walker.height_at(tree)):
			push_error("[town] 풀밭 나무 밑동 관통 "+str(tree))
			failed = true
			return
	var spine := PackedVector2Array(lane.MEADOW)
	var market := town.waterfront.market_paths[0]
	if not spine.has(lane.ICE_PATH[-1]) or not market.has(spine[-1]):
		push_error("[town] 해안 풀밭 갈림길 접속 누락")
		failed = true
		return
	for branch: bool in [false,true]:
		var path := PackedVector3Array()
		var line := PackedVector2Array(lane.ICE_PATH) if branch else PackedVector2Array([Vector2(192.26,11.95),Vector2(192.8,16.34),spine[0]])
		line.append_array(spine.slice(spine.find(line[-1])+1))
		for i in range(market.find(spine[-1])-1,-1,-1):
			line.append(market[i])
		for p in line:
			path.append(Vector3(p.x,0,p.y))
		follow_three_lines(path,.36)
		if failed:
			return
	var boat := Town.Walk.FlowerBoat
	for side: float in [-1.,1.]:
		var path := PackedVector3Array()
		for row: Vector3 in boat.ROWS:
			var rim: Vector3 = boat.BED*Vector3(row.x,0,side*row.y)
			if not town.walker.near_obstacle(Vector2(rim.x,rim.z)):
				push_error("[town] 나룻배 화단 뱃전 관통")
				failed = true
				return
			path.append(boat.BED*Vector3(row.x,0,side*(row.y+.59)))
		lookout_round_trip(path)
		if failed:
			return
	var edge := town.walker.net_edge
	if edge.size()!=lane.EDGE.size() or not town.has_node("FlowerBoat"):
		push_error("[town] 풀밭 목책 또는 나룻배 화단 누락")
		failed = true
		return
	for k in range(1,edge.size()):
		var count := ceili(edge[k-1].distance_to(edge[k])/.2)
		for i in count+1:
			var p := edge[k-1].lerp(edge[k],float(i)/count)
			if not is_finite(town.walker.grid_height(p)) or not town.walker.near_obstacle(p):
				push_error("[town] 조선소 앞 목책 접지 및 충돌 확인 "+str(p))
				failed = true
				return
	print("[town] 그물길과 얼음 가게부터 풀밭을 거쳐 시장까지 두 갈래 세 줄 왕복·목책·나룻배 화단 통과")

func check_shore_steps() -> void:
	var stairs := Town.Walk.ShoreSteps
	if not town.has_node("ShoreSteps"):
		push_error("[town] 해안도로 점포 계단 누락")
		failed = true
		return
	var route := PackedVector3Array()
	for p: Vector2 in [Vector2(3.25,2.35),Vector2(3.67,1.31),Vector2(3.78,.815),Vector2(4.16,.815),Vector2(6.81,.815)]:
		route.append(stairs.point(p.x,0,p.y))
	follow_three_lines(route,.145)
	if failed:
		return
	for i in stairs.COUNT:
		var x: float = stairs.FIRST+stairs.RUN*(i+.5)
		var p := stairs.point(x,0,.822)
		var rail := stairs.point(x,0,stairs.EDGE-.065)
		var h := town.walker.height_at(Vector2(p.x,p.z))
		if absf(h-(stairs.LOW+stairs.RISE*(i+1)))>.001 or not town.walker.near_obstacle(Vector2(rail.x,rail.z)):
			push_error("[town] 해안 점포 계단 높이와 난간 확인 "+str(i))
			failed = true
			return
	var road := PackedVector3Array([stairs.point(1.,0,2.34),stairs.point(10.,0,2.3)])
	follow_three_lines(road,.64)
	if not failed:
		print("[town] 해안 점포 여섯 단과 문 앞 참 세 줄 왕복·난간·도로 양쪽 통과")

func check_net_seat() -> void:
	var seat := Town.NetLane
	var route := PackedVector3Array([Vector3(192.26,0,11.95),Vector3(192.8,0,16.34),
		Vector3(193.78,0,19.6),Vector3(194.03,0,21.15),seat.SEAT+seat.FRAME.z*.88])
	town.walker.reset()
	town.walker.foot_y = town.walker.height_at(seat.PATH[-1])
	town.walker.eye = route[0]+Vector3.UP*(town.walker.foot_y+town.walker.EYE)
	follow(route)
	if failed:
		return
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(seat.REST)>.01 or not town.walker.near_obstacle(Vector2(seat.SEAT.x,seat.SEAT.z)):
		push_error("[town] 그물길 벤치 착석 위치와 충돌 확인")
		failed = true
		return
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(town.walker.eye)>.01:
		push_error("[town] 그물길 벤치 일어서기 확인")
		failed = true
		return
	route.reverse()
	follow(route)
	if not failed:
		print("[town] 그물길 벤치 접근·착석·일어서기·해안도로 복귀 통과")

func check_market_store() -> void:
	var store := town.walker.market_store
	if not store:
		push_error("[town] 수산 창고 옆문 누락")
		failed = true
		return
	var line := PackedVector3Array()
	for p: Vector2 in [Vector2(200.52,21.27),Vector2(201.37,20.04),Vector2(201.85,18.74),
			Vector2(202.53,16.55),Vector2(203.03,15.48),Vector2(204.08,15.71),Vector2(204.76,15.99),
			Vector2(208.53,17.147),Vector2(210.02,17.65),Vector2(211.25,18.72),
			Vector2(212.2,19.26),Vector2(217.12,20.81),Vector2(220.95,21.2),Vector2(222.87,17.84)]:
		line.append(Vector3(p.x,0,-p.y))
	follow_three_lines(line,.16)
	if failed:
		return
	var stairs := PackedVector3Array()
	for d: float in [.977,.48,.167]:
		var at := store.to_global(Vector3(9.36,0,d))
		var h := town.walker.height_at(Vector2(at.x,at.z))
		if not is_finite(h) or absf(h-(3.062 if d>.562 else 3.205 if d>.281 else 3.353))>.015:
			push_error("[town] 창고 옆문 디딤 높이 "+str(h))
			failed = true
			return
		stairs.append(at)
	follow_three_lines(stairs,.22)
	if not failed:
		print("[town] 미닫이 담장 뒤에서 수산 창고 두 단과 녹나무길까지 세 줄 왕복 통과")

func check_market_pass() -> void:
	if not town.has_node("MarketPassB2432") or not town.has_node("MarketPassB2433"):
		push_error("[town] 수국집 창 또는 시장 샛길 미닫이 누락")
		failed = true
		return
	var path := PackedVector3Array()
	for p: Vector2 in [Vector2(194.48,29.16),Vector2(196.,27.31),Vector2(198.,25.05),
		Vector2(198.82,23.47),Vector2(200.52,21.27),Vector2(201.37,20.04),Vector2(201.93,19.79),
		Vector2(203.36,20.27),Vector2(204.83,20.84),Vector2(206.44,20.49),Vector2(207.4,20.51),
		Vector2(207.65,20.61),Vector2(208.59,21.16),Vector2(209.87,21.64),Vector2(212.86,22.65),
		Vector2(216.25,24.02),Vector2(218.74,25.18),Vector2(220.33,24.94),Vector2(220.68,27.4)]:
		path.append(Vector3(p.x,0,-p.y))
	follow_three_lines(path,.16)
	if failed:
		return
	for p: Vector2 in [Vector2(207.5,-20.18),Vector2(207.5,-20.99)]:
		if is_finite(town.walker.height_at(p)):
			push_error("[town] 시장 샛길의 집 모서리 침범 "+str(p))
			failed = true
			return
	print("[town] 선로 보도에서 수국집·미닫이 모퉁이를 지나 시장 녹나무 길까지 세 줄 왕복 통과")

func check_track_garden() -> void:
	var foot := town.walker
	var garden := foot.track_garden
	if not garden:
		push_error("[town] 선로 옆 수국 마당 누락")
		failed = true
		return
	if not is_finite(foot.height_at(Vector2(193.,-32.))) or is_finite(foot.height_at(Vector2(201.362,-32.866))):
		push_error("[town] 흰 차선과 수국 울타리 녹나무 위치 확인")
		failed = true
		return
	var street := PackedVector3Array()
	for i in 20:
		var x := float(i)
		street.append(garden.to_global(Vector3(x,0,-3.4-x*.04)))
		if i>=3 and i<=18:
			var edge := garden.to_global(Vector3(x,0,-garden.fence_depth(x)))
			if not foot.near_obstacle(Vector2(edge.x,edge.z)):
				push_error("[town] 수국 울타리 통과 "+str(edge))
				failed = true
				return
	street.append(Vector3(210.81,0,-44.15))
	street.append(Vector3(211.32,0,-43.1))
	street.append(Vector3(213.4,0,-41.41))
	follow_three_lines(street,.22)
	if failed:
		return
	var door := PackedVector3Array([Vector3(191.7,0,-32.),Vector3(193.,0,-32.)])
	for d: float in [3.4,2.6,1.75,.65]:
		door.append(garden.to_global(Vector3(1.08,0,-d)))
	follow_three_lines(door,.21)
	if failed:
		return
	var side := PackedVector3Array()
	for p: Vector2 in [Vector2(-1.71,3.65),Vector2(-1.71,2.56),Vector2(-1.71,-1.9),
			Vector2(-2.3,-3.23),Vector2(-2.36,-6.78),Vector2(-2.38,-8.52)]:
		side.append(garden.to_global(Vector3(p.x,0,-p.y)))
	follow_three_lines(side,.18)
	if not failed:
		print("[town] 선로 옆 수국 울타리부터 꽃집 샛길·옛 가로수 자리에서 현관까지 세 줄 왕복 통과")

func check_market_fork() -> void:
	var fork := town.get_node_or_null("MarketFork") as Node3D
	if not fork:
		push_error("[town] 꽃집 뒷골목 작업대 누락")
		failed = true
		return
	var foot := town.walker
	for route: Array in [
		[Vector2(221.94,34.73),Vector2(221.62,36.89),Vector2(219.45,36.73),
		Vector2(217.1,37.81),Vector2(215.5,39.19),Vector2(213.4,41.41),Vector2(211.32,43.1),
		Vector2(210.81,44.15),Vector2(212.69,44.94),Vector2(214.47,46.84),Vector2(216.55,49.58)],
		[Vector2(211.32,43.1),Vector2(210.81,44.15),Vector2(210.83,46.42),
		Vector2(212.26,47.27),Vector2(214.14,48.14),Vector2(216.55,49.58)],
		[Vector2(219.45,36.73),Vector2(221.62,36.89),Vector2(223.35,38.23),Vector2(227.4,39.74),
		Vector2(230.3,41.2),Vector2(234.82,42.32),Vector2(237.67,37.3)]
	]:
		var path := PackedVector3Array()
		for p: Vector2 in route:
			path.append(Vector3(p.x,0,-p.y))
		follow_three_lines(path,.19)
		if failed:
			return
	# 보도 경계에서 흙으로 꺼졌다 올라오지 않도록 8cm 간격으로 잰다.
	for offset: float in [-.19,0.,.19]:
		var previous := 3.08
		for i in 31:
			var at := Vector2(212.75,-42.06).lerp(Vector2(210.87,-43.53),i/30.)+Vector2(offset,-offset)
			var h := foot.height_at(at)
			if not is_finite(h) or absf(previous-h)>.035:
				push_error("[town] 꽃집 골목과 보도 사이 단차 "+str(at))
				failed = true
				return
			previous = h
	# N307에서 확인한 열린 보도. 옛 보호판 자리에 걸림이나 구멍이 없어야 한다.
	var clear := Vector2(212.,-46.)
	foot.foot_y = 3.13
	var pavement := foot.height_at(clear)
	if not is_finite(pavement) or absf(pavement-foot.foot_y)>.12 or foot.near_obstacle(clear):
		push_error("[town] 꽃집 앞 보도 막힘 또는 단차")
		failed = true
		return
	foot.foot_y = 3.13
	for d: float in [1.66,4.956]:
		var pos := Vector2(217.07,-48.02)+Vector2(-4.64,4.71).normalized()*d+Vector2(-.32,-.32)
		if not foot.near_obstacle(pos):
			push_error("[town] 꽃집 옆창 화분 받침 경계 누락")
			failed = true
			return
	foot.foot_y = 3.23
	for x: float in [.67,1.23,2.54,3.18,3.92,4.38]:
		var at := fork.to_global(Vector3(x,0,.38))
		if not foot.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 작업대·호스·화분 안으로 진입 "+str(at))
			failed = true
			return
	print("[town] 꽃집 뒤에서 선로 쪽 틈과 녹나무 흙길까지 양방향·작업대 경계 통과")

func check_port_stop() -> void:
	var stop := town.harbor_stop
	if not stop:
		push_error("[town] 항구 대합실 누락")
		failed = true
		return
	var walk := town.walker
	for x: float in [-.64,.0,.61]:
		town.reset()
		var entry := stop.to_global(stop.hut+Vector3(x,0,1.8))
		var front := stop.to_global(stop.hut+Vector3(x,0,.64))
		walk.foot_y = walk.height_at(Vector2(entry.x,entry.z))
		walk.eye = entry+Vector3.UP*walk.EYE
		if town.near_bench():
			push_error("[town] 보도를 지나갈 때 대합실 착석 표시")
			failed = true
			return
		follow(PackedVector3Array([front]))
		if failed:
			return
		var standing := walk.eye
		town.toggle_seat()
		for i in 60:
			town._physics_process(1./60.)
		var local := stop.to_local(town.camera.position)-stop.hut
		var direction := -town.camera.global_basis.z
		if not town.sitting or local.distance_to(Vector3(.43,1.245,-.26))>.01 or direction.dot(stop.global_basis.z)<.95:
			push_error("[town] 놓고 간 우산 오른쪽 착석과 바다 방향 확인 "+str(local))
			failed = true
			return
		town.toggle_seat()
		for i in 60:
			town._physics_process(1./60.)
		if town.sitting or town.camera.position.distance_to(standing)>.01 or absf(town.camera.fov-town.walking_fov)>.01:
			push_error("[town] 항구 대합실 착석 뒤 원래 위치와 시야 복귀 확인")
			failed = true
			return
		follow(PackedVector3Array([entry]))
		if failed:
			return
	print("[town] 항구 대합실 세 방향 진입·우산 옆 착석·바다 조망·보도 복귀 통과")

func check_quay() -> void:
	var walker := town.walker
	var dock := walker.hill.get_node_or_null("Quay") as Quay
	if not dock:
		push_error("[town] 해안 쉼터가 없습니다")
		failed = true
		return
	if not dock.has_node("Stop"):
		push_error("[town] 항구 정류장이 없습니다")
		failed = true
	for pt: Vector2 in [Vector2(-7.2,-7.75),Vector2(-6,-7),Vector2(-10.66,-7.7),Vector2(-4.24,-5.52),
			Vector2(-1.3,-7.85),Vector2(0,16.2),Vector2(-14.6,5.92),Vector2(12.8,5.92),Vector2(18.1,8),Vector2(-18.1,11),
			Vector2(-10,10.8),Vector2(6.8,10.8),Vector2(-7.3,9.35),Vector2(9.55,9.35)]:
		var p := dock.to_global(Vector3(pt.x,0,pt.y))
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 안벽 또는 해안도로 시설물에 보행면이 남음 "+str(pt))
			failed = true
	var path := PackedVector3Array()
	for pt: Vector2 in [Vector2(0,5.95),Vector2(-16.5,6.99),Vector2(-16.5,14.8),
			Vector2(16.5,14.8),Vector2(16.5,7.2),Vector2(0,7.2),Vector2(0,14.8)]:
		path.append(dock.to_global(Vector3(pt.x,0,pt.y)))
	walker.reset()
	walker.foot_y = dock.position.y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	path.reverse()
	follow(path)
	# 연석 양쪽에서 차도로 오르내리고, 돌담과 배 앞 난간을 뚫지 않는다.
	path.clear()
	for pt: Vector2 in [Vector2(0,6.4),Vector2(-12.,6.6),Vector2(-12.,3.6),Vector2(-12.,6.6),
			Vector2(9.,6.6),Vector2(9.,3.8),Vector2(9.,6.6),Vector2(16.,6.8),Vector2(20.,7.1),Vector2(30.,8.75),
			Vector2(36.,9.),Vector2(36.,7.2),Vector2(36.,9.),Vector2(42.2,9.75),Vector2(30.,8.75),Vector2(20.,7.1),Vector2(2.4,7.2),Vector2(2.4,15.2)]:
		path.append(dock.to_global(Vector3(pt.x,0,pt.y)))
	walker.reset()
	walker.foot_y = dock.position.y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	path.reverse()
	follow(path)
	for pt: Vector2 in [Vector2(-9.,15.3),Vector2(-3.,15.6),Vector2(8.,15.3),Vector2(2.4,15.8),Vector2(26.,9.28),Vector2(38.,10.53),Vector2(43.,10.)]:
		var p := dock.to_global(Vector3(pt.x,0,pt.y))
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 바닷가 돌담 속을 걸음 "+str(pt))
			failed = true
	if not failed:
		print("[town] 바다 쪽 보도 동쪽 끝까지 연석·돌담·배 앞 틈 왕복 통과")
	path.clear()
	for pt: Vector2 in [Vector2(0,5.95),Vector2(0,-6.32),Vector2(-7.2,-6.32),
			Vector2(-7.2,-7.02),Vector2(-7.2,-6.32),Vector2(-11.7,-6.32),
			Vector2(6.2,-6.32),Vector2(6.2,-6.82),Vector2(6.2,-6.32),Vector2(12.9,-6.32)]:
		path.append(dock.to_global(Vector3(pt.x,0,pt.y)))
	walker.reset()
	walker.foot_y = dock.position.y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 횡단보도·대합실·자전거·우체통 양쪽 보도 왕복 통과")
	path.clear()
	for pt: Vector2 in [Vector2(-30,5.7),Vector2(-21,3),Vector2(-10,.85),Vector2.ZERO,
			Vector2(17,1.76),Vector2(32,3.32),Vector2(44,4.56)]:
		var p := dock.to_global(Vector3(pt.x,0,pt.y))
		p.y = walker.height_at(Vector2(p.x,p.z))
		if not is_finite(p.y):
			push_error("[town] 해안도로 중심선이 보행면 밖 "+str(pt))
			failed = true
			return
		path.append(p)
	walker.reset()
	walker.foot_y = path[0].y
	walker.eye = path[0]+Vector3.UP*walker.EYE
	follow(path)
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 해안도로 서쪽 굽이부터 동쪽 교차로까지 왕복 통과")
	var pennant := dock.boat.get_node_or_null("Pennant") as MeshInstance3D
	if dock.fenders.size()!=4 or not pennant or not pennant.mesh:
		push_error("[town] 부두 배의 완충재 또는 깃발 누락")
		failed = true
		return
	for tick in range(90):
		dock._process(.18)
		# 양 끝 반구까지 포함해 부두의 고무 받침 바깥에 남는지 확인한다.
		for ball in dock.fenders:
			var capsule := ball.mesh as CapsuleMesh
			var pose := dock.boat.transform*ball.transform
			var reach := capsule.radius+absf(pose.basis.y.z)*(.5*capsule.height-capsule.radius)
			if not pose.is_finite() or pose.origin.z-reach<=dock.anchors[0].z+.11:
				push_error("[town] 배 옆 완충재가 안벽과 겹침")
				failed = true
				return
		for k in range(2):
			var end: Vector3 = dock.anchors[k]
			for j in range(4):
				var cord: Transform3D = dock.moorings[k*4+j].transform
				if end.distance_to(cord.origin-cord.basis.y)>.001:
					push_error("[town] 계류 밧줄 이음 끊김")
					failed = true
					return
				end = cord.origin+cord.basis.y
			if end.distance_to(dock.boat.transform*dock.cleats[k])>.001:
				push_error("[town] 계류 밧줄이 배에서 떨어짐")
				failed = true
				return
	if not failed:
		print("[town] 해안 쉼터 둘레 왕복·벤치·화단·완충재·계류 밧줄 검사 통과")

func check_ridge() -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var walker := town.walker
	var segments := 0
	var total := 0
	for record: Dictionary in records:
		if not record.has("walk"):
			continue
		var path := PackedVector3Array()
		for xy: Array in record.walk:
			var flat := Vector2(xy[0],-xy[1])
			var h := walker.height_at(flat)
			if not is_finite(h) or walker.hill.blocked(flat,h):
				push_error("[town] 계단 디딤면 확인 %s %d %s"%[record.lane,path.size(),flat])
				failed = true
				break
			path.append(Vector3(flat.x,h,flat.y))
		if path.size()!=record.walk.size():
			continue
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
		if record.lane in ["east_climb","LN126","LN135"]:
			continue # 서쪽 구간 수에서는 제외한다.
		total += record.lips.size()
		segments += 1
	# 덩굴 둑 갈림길의 돌계단 셋은 단 코 대신 BankFork.json에 단 수가 있다.
	var stones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/BankFork.json"))
	for key: String in ["lower","upper","gate"]:
		total += int(stones[key].count)
	if segments!=18 or total<819:
		push_error("[town] 서쪽 비탈길 계단 누락 %d구간 %d개 경계"%[segments,total])
		failed = true
	if not failed:
		print("[town] 서쪽 비탈길 %d개 구간 %d개 단 경계 왕복 통과"%[segments,total])

func check_north_turn(start: Vector3) -> void:
	# 호텔 벽을 따라 오르는 단의 오른쪽 끝
	var spur := PackedVector3Array([start,Vector3(76.9,0,-252.4),Vector3(78.4,0,-253.15),Vector3(80.1,0,-254.0),Vector3(82.0,0,-255.7)])
	follow(spur)
	if failed:
		return
	spur.reverse()
	follow(spur)
	if failed:
		return
	var road := PackedVector3Array([start,Vector3(76.9,0,-254.4),
		Vector3(78.73,0,-255.75),Vector3(80.52,0,-257.0),Vector3(81.96,0,-258.92),
		Vector3(80.50,0,-261.43),Vector3(77.74,0,-262.67),Vector3(75.12,0,-264.08),
		Vector3(74.50,0,-264.88),Vector3(73.88,0,-265.67)])
	follow(road)
	if failed:
		return
	# 현관 앞과, 차와 난간 사이의 주차장 안쪽
	var yard := PackedVector3Array([Vector3(73.88,0,-265.67),Vector3(76.6,0,-262.6),Vector3(80.4,0,-260.4),Vector3(84.7,0,-258.35),Vector3(85.0,0,-257.6)])
	follow(yard)
	if failed:
		return
	yard.reverse()
	follow(yard)
	if failed:
		return
	var parking := PackedVector3Array([Vector3(73.88,0,-265.67),Vector3(74.4,0,-261.6),Vector3(75.4,0,-259.2),Vector3(74.6,0,-257.0)])
	follow(parking)
	if failed:
		return
	parking.reverse()
	follow(parking)
	if failed:
		return
	# 난간 밖, 호텔 벽 속, 돌담 위, 세워 둔 차로는 들어가지 못한다.
	for at: Vector2 in [Vector2(74.2,-255.6),Vector2(69.,-255.2),Vector2(65.2,-259.),Vector2(80.4,-252.2),Vector2(85.6,-256.6),Vector2(79.,-265.6),Vector2(71.25,-257.75),Vector2(84.55,-260.85)]:
		if is_finite(town.walker.height_at(at)):
			push_error("[town] 호텔 앞마당 둘레가 뚫림 "+str(at))
			failed = true
			return
	# 차단기 양끝을 포함해 실제 보행 격자보다 촘촘하게 길 폭 전체를 검사한다.
	for i in range(-60,61):
		var at := Vector2(73.46,-266.58)+Vector2(.92,-.41)*(i*.05)
		var ground := town.walker.height_at(at)
		if is_finite(ground) and not town.walker.hill.blocked(at,ground):
			push_error("[town] 임도 차단기 통과 가능")
			failed = true
			return
	if absf(town.walker.foot_y-103.39)>.12:
		push_error("[town] 정상 도로 굽이의 도착 높이 오류")
		failed = true
		return
	road.reverse()
	follow(road)
	if not failed:
		print("[town] 북서쪽 정상 옆길·층계참·도로 굽이 왕복 통과")

func check_stone_ridge() -> void:
	var walker := town.walker
	var ridge := town.get_node("StoneRidge")
	# 석축 밑 산책길에서 정상까지. 수레 비탈과 돌계단의 가운데, 블록담 쪽을 따로 오간다.
	for ratio: float in [.2,.55,.86]:
		var path := PackedVector3Array()
		for at: Vector2 in [Vector2(57.2,-227.9),Vector2(62.2,-228.3),Vector2(66.2,-228.8),Vector2(69.3,-229.3),Vector2(71.8,-230.6),Vector2(73.3,-232.6)]:
			path.append(Vector3(at.x,walker.height_at(at),at.y))
		for i in range(0,ridge.COUNT*2-3):
			var row: Array = ridge.climb_at((i+.5)/(ridge.COUNT*2.))
			var at: Vector2 = (row[0] as Vector2).lerp(row[1],ratio)
			var h := walker.height_at(Vector2(at.x,-at.y))
			var want: float = lerpf(ridge.LOW,ridge.HIGH,(i+.5)/(ridge.COUNT*2.))
			if not is_finite(h) or h<want-.09 or h>want+ridge.RISER+.04 or walker.hill.blocked(Vector2(at.x,-at.y),h):
				push_error("[town] 능선 석축 오르막 %.2f 지점 보행면 오류 %s %.3f %.3f"%[ratio,at,h,want])
				failed = true
				return
			path.append(Vector3(at.x,h,-at.y))
		path.append(Vector3(75.41,ridge.HIGH,-253.12))
		lookout_round_trip(path)
		if failed:
			return
	# 석축, 블록담, 울타리, 난간 밖으로는 나가지 못한다.
	for at: Vector2 in [Vector2(66.,233.6),Vector2(69.2,239.),Vector2(67.9,245.),Vector2(75.6,239.),Vector2(73.6,243.5),Vector2(76.8,233.5),Vector2(74.2,228.2),Vector2(66.4,226.2)]:
		if is_finite(walker.height_at(Vector2(at.x,-at.y))):
			push_error("[town] 능선 석축 둘레가 뚫림 "+str(at))
			failed = true
			return
	for p: Vector3 in ridge.feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 능선 벚나무 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 능선 큰 석축 옆 비탈과 돌계단 세 줄 왕복 통과")

func check_bamboo_turn() -> void:
	var walker := town.walker
	var turn := town.get_node("BambooTurn")
	# 대숲 갈림길에서 석축 밑 산책길까지. 수레 비탈과 돌계단 두 줄을 따로 오간다.
	for ratio: float in [.18,.55,.84]:
		var path := PackedVector3Array()
		for at: Vector2 in [Vector2(42.6,-221.2),Vector2(44.6,-221.8)]:
			path.append(Vector3(at.x,walker.height_at(at),at.y))
		for i in range(1,34):
			var t := i/34.
			var row: Array = turn.pair_at(turn.LEFT,turn.RIGHT,t)
			var at: Vector2 = (row[0] as Vector2).lerp(row[1],ratio)
			var h := walker.height_at(Vector2(at.x,-at.y))
			var want: float = turn.flight_level(t)
			if not is_finite(h) or h<want-.09 or h>want+turn.RISER+.05 or walker.hill.blocked(Vector2(at.x,-at.y),h):
				push_error("[town] 대숲 옆 오르막 %.2f 지점 보행면 오류 %s %.3f %.3f"%[ratio,at,h,want])
				failed = true
				return
			path.append(Vector3(at.x,h,-at.y))
		for at: Vector2 in [Vector2(53.9,-227.1),Vector2(55.8,-227.3),Vector2(58.2,-227.8)]:
			path.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(path)
		if failed:
			return
	# 갈림길에서 바닷길로도 내려간다.
	var sea := PackedVector3Array()
	for at: Vector2 in [Vector2(42.6,-221.2),Vector2(45.2,-221.5),Vector2(47.4,-220.6),Vector2(49.0,-219.3),Vector2(51.0,-217.4)]:
		sea.append(Vector3(at.x,walker.height_at(at),at.y))
	lookout_round_trip(sea)
	if failed:
		return
	# 담과 난간, 배전함 뒤로는 나가지 못한다.
	for at: Vector2 in [Vector2(44.2,225.6),Vector2(45.6,226.3),Vector2(48.0,227.6),Vector2(51.0,229.0),Vector2(54.4,229.6),Vector2(49.8,222.4),Vector2(52.4,224.3),Vector2(54.8,224.6),Vector2(45.6,218.3)]:
		if is_finite(walker.height_at(Vector2(at.x,-at.y))):
			push_error("[town] 대숲 갈림길 둘레가 뚫림 "+str(at))
			failed = true
			return
	for p: Vector3 in turn.feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 대숲 갈림길 물건 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 대숲 갈림길 비탈·돌계단 세 줄과 바닷길 왕복 통과")

func check_stone_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("StoneGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 능선 산책길 물건 충돌 누락 "+str(p))
			failed = true
			return
	# 가로등 받침과 오토바이 옆을 지나 돌계단 밑까지.
	var route := PackedVector3Array()
	for at: Vector2 in [Vector2(62.4,-228.),Vector2(66.2,-228.8),Vector2(69.3,-229.3),Vector2(71.8,-230.6),Vector2(73.3,-232.6),Vector2(73.4,-233.5),Vector2(73.7,-234.5),Vector2(73.6,-236.2)]:
		route.append(Vector3(at.x,walker.height_at(at),at.y))
	lookout_round_trip(route)
	if not failed:
		print("[town] 능선 산책길 물건 사이 왕복 통과")

func check_empty_house() -> void:
	var walker := town.walker
	var home := town.get_node("EmptyHouse")
	# 석축과 흰 난간 사이의 좁은 길, 텃밭으로 내려가는 계단과 밭둑, 돌계단에서 툇마루 앞을 지나 부엌문까지. 자리는 s, t(m)다.
	var ways := {
		"돌담길": [Vector2(.4,-1.6),Vector2(3.4,-1.3),Vector2(8.,-.95),Vector2(13.,-1.0),Vector2(20.,-.95),Vector2(26.,-1.1),Vector2(29.4,-1.8)],
		"텃밭 계단": [Vector2(13.,-.9),Vector2(13.,-4.6),Vector2(13.1,-6.1),Vector2(13.,-8.6),Vector2(13.,-11.5)],
		"맨 윗밭 둑": [Vector2(13.,-4.45),Vector2(24.2,-4.45)],
		"맨 아래 밭 둑": [Vector2(13.,-10.25),Vector2(13.9,-10.25)],
		"마당": [Vector2(.35,2.85),Vector2(1.8,2.85),Vector2(4.,2.4),Vector2(7.,2.5),Vector2(10.5,2.4),Vector2(14.7,2.7)],
	}
	for key: String in ways:
		var path := PackedVector3Array()
		for at: Vector2 in ways[key]:
			var p: Vector3 = home.high(at.x,at.y,0.)
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y):
				push_error("[town] 빈집 %s 바닥 없음 %s"%[key,at])
				failed = true
				return
			path.append(p)
		lookout_round_trip(path)
		if failed:
			push_error("[town] 빈집 막힌 길: "+key)
			return
	# 석축 위와 아래, 난간 밖, 집 안, 울타리로는 드나들지 못한다.
	for at: Vector2 in [Vector2(6.,.1),Vector2(10.,-1.9),Vector2(20.,-1.95),Vector2(10.,.6),Vector2(11.,5.),Vector2(8.,-6.),Vector2(20.,8.),Vector2(18.,-6.8)]:
		var p: Vector3 = home.high(at.x,at.y,0.)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 빈집 둘레가 뚫림 "+str(at))
			failed = true
			return
	print("[town] 빈집 돌담길·텃밭 계단·마당 왕복 통과")

func check_lemon_rest(top: Vector3) -> void:
	var walk := town.walker
	var path := PackedVector3Array([top,Vector3(70.33,0,-172.5),Vector3(72.54,0,-172.5),
		Vector3(72.72,0,-172.00),Vector3(73.83,0,-172.00)])
	follow(path)
	if failed:
		return
	if not Town.Overlook.near_lemon(walk.eye) or absf(walk.foot_y-Town.Overlook.LEMON.y)>.01:
		push_error("[town] 레몬밭 마루 높이와 벤치 접근 확인")
		failed = true
		return
	for p: Vector2 in [Vector2(73.83,-172.95),Vector2(73.5,-171.43),Vector2(75.1,-172.2),Vector2(71.3,-173.09)]:
		if not walk.near_obstacle(p):
			push_error("[town] 레몬밭 벤치·난간 충돌 누락 "+str(p))
			failed = true
			return
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(Town.Overlook.LEMON_REST)>.01:
		push_error("[town] 레몬밭 벤치 시점 확인")
		failed = true
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(walk.eye)>.01:
		push_error("[town] 레몬밭 벤치에서 일어나지 못함")
		failed = true
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 레몬밭 여섯 단·마루 난간·앉기와 계단 복귀 통과")

func check_west_fork() -> void:
	var walker := town.walker
	var landing := Vector3(84.15,0,-125.92)
	var lower := PackedVector3Array([Vector3(78.68,0,-122.52),Vector3(80.4,0,-123.7),
		Vector3(82.6,0,-125.8),landing])
	var upper := PackedVector3Array([landing,Vector3(83.9,0,-129.7),Vector3(83.6,0,-132.6),
		Vector3(84,0,-135.5),Vector3(85.2,0,-138.3)])
	var side := PackedVector3Array([landing,Vector3(85.75,0,-125.74),Vector3(88.37,0,-122.7)])
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(lower[0].x,lower[0].z))
	walker.eye = lower[0]+Vector3.UP*(walker.foot_y+walker.EYE)
	follow(lower)
	follow(upper)
	upper.reverse()
	follow(upper)
	follow(side)
	side.reverse()
	follow(side)
	lower.reverse()
	follow(lower)
	if not failed:
		print("[town] 서쪽 층계참의 아래 골목·윗계단·바닷길 왕복 통과")

	# 아래 골목에서 돌담을 따라 다음 층계참까지 걸어 서쪽과 북쪽의 길을 모두 왕복한다.
	if failed:
		return
	var stone := PackedVector3Array([Vector3(77.9,0,-122.17),Vector3(75.2,0,-123.4),
		Vector3(70.1,0,-126.7),Vector3(65.1,0,-130),Vector3(60.95,0,-132.72),
		Vector3(60.60,0,-133.54),Vector3(58.37,0,-133.70)])
	var bend := PackedVector3Array([stone[-1],Vector3(58.7,0,-135.45),
		Vector3(59.4,0,-138.3),Vector3(60.25,0,-142.1)])
	follow(stone)
	if failed:
		return
	check_west_view(stone[-1])
	if failed:
		return
	# 돌담길에서 정상까지 중간 이동 없이 왕복한다.
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	for record: Dictionary in records:
		if record.lane=="LN064":
			for i in range(record.walk.size()-1,-1,-1):
				var xy: Array = record.walk[i]
				bend.append(Vector3(xy[0],0,-xy[1]))
	follow(bend)
	if failed:
		return
	check_lemon_rest(bend[-1])
	if failed:
		return
	bend.reverse()
	follow(bend)
	stone.reverse()
	follow(stone)
	# 첫 단 바깥쪽과 층계참의 안쪽에서도 같은 높이 간격으로 통과해야 한다.
	for y: float in [133.16,133.98]:
		check_step_strip(Vector2(60.53,-y),Vector2(58.52,-y))
	for x: float in [58.06,58.66]:
		check_step_strip(Vector2(x,-134.25),Vector2(x,-136.61))
	if not failed:
		print("[town] 서쪽 돌담길·꺾인 12단·언덕길 입구 왕복 통과")

func check_west_view(start: Vector3) -> void:
	var path := PackedVector3Array([start,Vector3(52.24,0,-134.25),Vector3(46.39,0,-135.55),
		Vector3(40.98,0,-138.14),Vector3(35.85,0,-141.24),Vector3(33.40,0,-141.86)])
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	follow(path)
	if failed:
		return
	var west := PackedVector3Array([path[-1],Vector3(32.81,0,-143.18),Vector3(31.69,0,-144.86),
		Vector3(30.56,0,-145.87),Vector3(24.29,0,-151.3),Vector3(18.23,0,-156.51),
		Vector3(16.32,0,-156.99),Vector3(14.33,0,-156.68),Vector3(12.38,0,-157.47),
		Vector3(8.65,0,-158.91),Vector3(6.65,0,-158.92),Vector3(5.6,0,-159.3),
		Vector3(4.42,0,-159.38),Vector3(4.28,0,-156.46),Vector3(5.93,0,-150.69),
		Vector3(6.39,0,-147.74),Vector3(7.06,0,-141.77),Vector3(7.08,0,-138.78),
		Vector3(6.65,0,-126.79),Vector3(6.12,0,-124.8),Vector3(5.5,0,-124.32),Vector3(5.5,0,-119.03)])
	follow(west)
	if failed:
		return
	if absf(town.walker.foot_y-29.05)>.05:
		push_error("[town] 서쪽 긴 계단 아랫길 높이 확인")
		failed = true
		return
	west.reverse()
	follow(west)
	if failed:
		return
	print("[town] 서쪽 갈림길·긴 계단·아랫길 15단 왕복 통과")
	var approach := path.duplicate()
	path = PackedVector3Array([approach[-1]])
	var count := 0
	for item: Dictionary in data:
		if item.lane!="LN124":
			continue
		# 각 단의 안팎 40 cm를 따라 보행면과 난간 충돌을 함께 검사한다.
		for i in range(1,item.lips.size()):
			var a: Array = item.lips[i-1]
			var b: Array = item.lips[i]
			for ratio: float in [.25,.75]:
				var u := Vector2(a[0],-a[1]).lerp(Vector2(a[3],-a[4]),ratio)
				var v := Vector2(b[0],-b[1]).lerp(Vector2(b[3],-b[4]),ratio)
				check_step_strip(u,v)
				if failed:
					return
		count = item.descent.size()
		for i in range(count-1,-1,-1):
			var xy: Array = item.descent[i]
			path.append(Vector3(xy[0],0,-xy[1]))
	if count!=24:
		push_error("[town] 서쪽 전망터의 굽은 24단 누락")
		failed = true
		return
	path.append(Vector3(27.7,0,-134.68))
	follow(path)
	if failed:
		return
	if absf(town.walker.foot_y-42.88)>.03:
		push_error("[town] 서쪽 전망터 높이 확인")
		failed = true
		return
	path.reverse()
	follow(path)
	if failed:
		return
	approach.reverse()
	follow(approach)
	if not failed:
		print("[town] 서쪽 해안길과 전망터 24단 왕복 통과")

func check_step_strip(a: Vector2,b: Vector2) -> void:
	var previous := town.walker.height_at(a)
	for i in range(1,41):
		var at := a.lerp(b,i/40.)
		var h := town.walker.height_at(at)
		if not is_finite(h) or not is_finite(previous) or absf(h-previous)>.221 or town.walker.hill.blocked(at,h):
			push_error("[town] 서쪽 계단 높이·통로 오류 %s %.2f → %.2f"%[at,previous,h])
			failed = true
			return
		previous = h

func check_hill() -> void:
	var hill := town.walker.hill
	if not hill or hill.rails.size()<5:
		push_error("[town] 전망 계단 난간 누락")
		failed = true
		return
	# 선로 옆 69단의 중간 지도 경계에서 난간이 두 줄로 갈라지지 않아야 한다.
	var continuous := false
	var sando_ends := 0
	var ridge_connected := false
	var sea_connected := false
	# 같은 난간의 안쪽 정점이어야 한다. 서로 끊긴 두 끝점은 중점 충돌 검사만으로 찾지 못한다.
	var joints := [Vector3(28.99,42.96,-134.80),
		Vector3(46.44,45.52,-134.57),Vector3(57.08,45.48,-132.77),Vector3(59.28,45.36,-134.51)]
	var banks := 0
	var count := 0
	var bend := PackedVector3Array()
	# 중점 충돌만으로는 같은 자리를 지그재그로 되짚는 손잡이를 찾지 못한다.
	var ridge_landing := false
	for rail in hill.rails:
		for i in range(1,rail.size()-1):
			var incoming := rail[i-1].direction_to(rail[i])
			var outgoing := rail[i].direction_to(rail[i+1])
			if incoming.dot(outgoing)<-.4 or incoming.is_zero_approx() or outgoing.is_zero_approx():
				push_error("[town] 난간 경로가 한 지점에서 되접힘 "+str(rail[i]))
				failed = true
				return
			if rail[i].distance_to(Vector3(128.67,48.25,-156.34))<.11:
				ridge_landing = rail[i-1].z>rail[i].z and rail[i+1].z<rail[i].z and absf(rail[i+1].y-rail[i].y)<.05
		if rail[0].distance_to(Vector3(86.833,71.756,-188.706))<.05 and rail[-1].distance_to(Vector3(47.885,83.683,-218.119))<.05:
			for i in range(1,rail.size()-1):
				var foot := rail[i]
				if foot.y<72.3 or foot.y>75.85:
					continue
				var tangent := rail[i+1]-rail[i-1]
				# 난간 바로 옆 단에 선 나무는 길 가운데로 비켜 간다.
				var reach := .95 if Vector2(foot.x,foot.z).distance_to(Vector2(79.44,-196.92))<.5 else .54
				var flat := Vector2(foot.x,foot.z)+Vector2(-tangent.z,tangent.x).normalized()*reach
				var y := town.walker.height_at(flat)
				if not is_finite(y) or absf(y-foot.y)>.26 or hill.blocked(flat,y):
					push_error("[town] 양철집 굽이 보행면 확인 "+str(foot))
					failed = true
					return
				bend.append(Vector3(flat.x,y,flat.y))
		for i in range(1,rail.size()-1):
			for j in range(joints.size()-1,-1,-1):
				if rail[i].distance_to(joints[j])<.083:
					joints.remove_at(j)
		# 흙길 입구의 짧은 난간. 육교 쪽은 돌 포장 광장으로 열렸다.
		for start: Vector3 in [Vector3(243.72,12.82,-139.4)]:
			if rail[0].distance_to(start)<.12:
				banks += 1
				for foot: Vector3 in rail:
					var y := town.walker.height_at(Vector2(foot.x-.25,foot.z))
					if not is_finite(y) or absf(y-foot.y)>.12:
						push_error("[town] 내리막 난간과 차도 높이 확인 "+str(foot))
						failed = true
		# 집 앞길로 들어가는 자리(높이 13.3~13.8m)에서 한 번 끊긴다.
		if rail.size()>12 and rail[0].distance_to(Vector3(303.81,5.32,-139.33))<.3 and absf(rail[-1].y-13.3)<.1:
			sando_ends += rail.size()
		if rail.size()>12 and rail[-1].distance_to(Vector3(292.49,16.69,-161.73))<.3 and absf(rail[0].y-13.8)<.1:
			sando_ends += rail.size()
		continuous = sando_ends==66
		if rail[0].distance_to(hill.brow_net[0])<.01:
			# 맨 위 굽이 철망의 끝점에서 철망이 이어진다. 두 난간이 같은 점을 써야 한 줄로 본다.
			for next in hill.rails:
				if next[0].distance_to(rail[-1])<.01 and next[-1].distance_to(Vector3(159.85,41.37,-203.44))<.12:
					rail = rail+next.slice(1)
					break
			# 긴 참 옆에서는 경계점이 가운데 하나 더 들어간다.
			sea_connected = rail.size()==hill.brow_net.size()+18 and rail[-1].distance_to(Vector3(159.85,41.37,-203.44))<.12
			for j in range(rail.size()):
				var dir := rail[mini(j+1,rail.size()-1)]-rail[maxi(j-1,0)]
				var p := rail[j]
				# 철망 아래쪽은 바위가 앉은 만큼 계단 안으로 들어와 있다.
				p.z -= preload("res://world/districts/west/LookoutStair.gd").inset(p.x)
				var flat := Vector2(p.x,p.z)+Vector2(dir.z,-dir.x).normalized()*.51
				var h := town.walker.height_at(flat)
				if not is_finite(h) or absf(h-p.y)>.24 or hill.blocked(flat,h):
					push_error("[town] 바다 쪽 난간 안쪽의 디딤면 확인 "+str(p))
					failed = true
					return
		if rail[0].distance_to(Vector3(6.26,45.79,-157.92))<.15:
			for stair in hill.rails:
				if stair[0].distance_to(Vector3(28.38,43.05,-135.46))<.86 and stair[-1].distance_to(rail[-1])<.01:
					ridge_connected = true
			# 손잡이에서 길 안쪽으로 40 cm 들어간 곳에 실제 디딤면이 있어야 한다.
			for j in range(rail.size()):
				var tangent := rail[mini(j+1,rail.size()-1)]-rail[maxi(j-1,0)]
				var foot := rail[j]
				var inner := Vector2(foot.x,foot.z)+Vector2(tangent.z,-tangent.x).normalized()*.4
				var ground := town.walker.height_at(inner)
				if not is_finite(ground) or absf(ground-foot.y)>.22 or hill.blocked(inner,ground):
					push_error("[town] 서쪽 능선길 난간 옆 보행면 확인 "+str(foot))
					failed = true
					return
		for i in range(1,rail.size()):
			var a := rail[i-1]
			var b := rail[i]
			var mid := a.lerp(b,0.5)
			var flat := Vector2(mid.x,mid.z)
			if not hill.blocked(flat,mid.y) or a.distance_to(b)>1.72:
				push_error("[town] 전망 계단 난간 이음 확인 필요 "+str(mid))
				failed = true
				return
			count += 1
	if bend.size()<12:
		push_error("[town] 양철집 계단과 경사로 난간 끊김")
		failed = true
		return
	town.walker.reset()
	town.walker.foot_y = bend[0].y
	town.walker.eye = bend[0]+Vector3.UP*town.walker.EYE
	follow(bend)
	bend.reverse()
	follow(bend)
	if not failed:
		print("[town] 양철집 난간 굽이 안쪽 왕복 통과")
	var upper := PackedVector3Array([Vector3(82.06,74.85,-196.97),Vector3(83.12,74.57,-196.74),Vector3(83.64,74.49,-197.05),Vector3(84.14,74.56,-197.84),
		Vector3(84.52,74.86,-198.76),Vector3(84.86,75.21,-199.66),Vector3(85.25,75.43,-200.49),Vector3(85.78,75.63,-201.32),
		Vector3(86.4,76.02,-202.17),Vector3(91.3,75.76,-207.3),Vector3(92.15,75.61,-207.67)])
	town.walker.reset()
	town.walker.foot_y = upper[0].y
	town.walker.eye = upper[0]+Vector3.UP*town.walker.EYE
	follow(upper)
	upper.reverse()
	follow(upper)
	if not failed:
		print("[town] 덩굴 비탈길에서 갈라지는 오른쪽 길과 LN147 위층 현관 앞 왕복 통과")
	if not ridge_landing:
		push_error("[town] LN134 마지막 단과 비탈길 난간의 이음 확인")
		failed = true
	if not joints.is_empty():
		push_error("[town] 층계참과 계단 난간 사이 끊김 "+str(joints))
		failed = true
	else:
		print("[town] 북서쪽 정상·서쪽 전망터·지붕 옆 층계참 난간 연결 통과")
	if not sea_connected:
		push_error("[town] 수로 전망 굽이와 47단 난간 연결 확인")
		failed = true
	if not ridge_connected:
		push_error("[town] 서쪽 가게와 전망터 사이 난간 끊김")
		failed = true
	if banks!=1:
		push_error("[town] 내리막 양쪽 난간 누락")
		failed = true
	if not continuous:
		push_error("[town] 선로 옆 69단 난간 끊김")
		failed = true
		return
	print("[town] 전망 계단·현관 난간 ",count,"구간 중점 충돌 통과")

func check_entries() -> void:
	# 주택 네 곳과 상점 옆문 네 곳의 보행면이 다시 문턱을 덮지 않는지 확인한다.
	var survey: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/stoops.json"))
	# 창이나 가게가 늘면 메시의 면 번호가 바뀌므로 문 중심을 10 cm 단위로 대조한다.
	var pending := [Vector2(317.31,-209.94),Vector2(63.47,-89.96),Vector2(13.25,-54.98),
			Vector2(150.63,-120.22),Vector2(203.82,-115.69),Vector2(323.30,-88.13),
			Vector2(330.12,-122.34),Vector2(326.56,-120.71)]
	for item: Dictionary in survey:
		var at := Vector2(item.at[0],item.at[2])
		if at.distance_to(Vector2(72.157,-103.686))<.1:
			push_error("[town] 목조집 북쪽 옹벽 속에 출입문이 남아 있음")
			failed = true
			return
		var drop := float(item.get("drop",INF))
		if drop>=.0 and drop<=.15:
			for i in range(pending.size()-1,-1,-1):
				if at.distance_to(pending[i])<.1:
					pending.remove_at(i)
					break
	if not pending.is_empty():
		push_error("[town] 비탈 문턱 높이 확인 "+str(pending))
		failed = true
		return
	var walker := town.walker
	for row: Array in [["B2280",Vector3(71.64022,36.5,-99.459755),Vector3(-.99994,0,.010869)],
			["B2379.2",Vector3(224.18475,22.48,-156.32379),Vector3(-.939557,0,.342392)],
			["B2271",Vector3(63.47295,34.345,-89.95889),Vector3(.943986,0,.329987)],
			["B2359.1",Vector3(150.62961,27.506,-120.22144),Vector3(-.787276,0,.616601)],
			["B2393",Vector3(203.81718,15.875,-115.69176),Vector3(-.841228,0,.540680)]]:
		var door: Vector3 = row[1]
		var out: Vector3 = row[2]
		var short_entry: bool = row[0] in ["B2271","B2359.1","B2393"]
		var start := door+out*(2.0 if short_entry else 3.15)
		var landing := door+out*(.48 if short_entry else .59)
		walker.reset()
		var base := walker.height_at(Vector2(start.x,start.z))
		if not is_finite(base):
			push_error("[town] 현관 앞길 누락 "+str(row[0]))
			failed = true
			return
		walker.foot_y = base
		walker.eye = start+Vector3.UP*(base+walker.EYE-start.y)
		follow(PackedVector3Array([landing]))
		if absf(walker.foot_y-door.y)>.035:
			push_error("[town] 문턱과 발 높이 차이 "+str(row[0]))
			failed = true
		follow(PackedVector3Array([start]))
		if failed:
			return
		print("[town] 현관 ",row[0]," 왕복 통과")

func check_stoops(records: Array) -> void:
	var walker := town.walker
	if records.is_empty():
		push_error("[town] 현관 디딤돌 검사 자료 누락")
		failed = true
		return
	for item: Dictionary in records:
		var door := Vector3(item.at[0],item.at[1],item.at[2])
		var front := Vector3(item.front[0],0,item.front[2])
		var start := door+front*(float(item.depth)+.95)
		var base := walker.height_at(Vector2(start.x,start.z))
		if not is_finite(base):
			push_error("[town] 디딤돌 접근 지점 누락 "+str(item.id))
			failed = true
			continue
		walker.reset()
		walker.foot_y = base
		walker.eye = Vector3(start.x,base+walker.EYE,start.z)
		var path := PackedVector3Array([start])
		var landing := float(item.get("landing",.61))
		for j in range(int(item.steps)-1,-1,-1):
			var pt := door+front*(landing-.14 if j==0 else landing-.16+j*.32)
			path.append(pt)
			follow(PackedVector3Array([pt]))
			if absf(walker.foot_y-(door.y-float(item.rise)*(j+1)))>.018:
				push_error("[town] 디딤돌 높이 불일치 "+str(item.id))
				failed = true
		path.reverse()
		follow(path)
	if not failed:
		print("[town] 디딤돌 ",records.size(),"곳 왕복 통과")

func check_upper_entries() -> void:
	var walker := town.walker
	var hill := walker.hill
	if not hill or hill.decks.size()!=3:
		push_error("[town] 위층 현관 자료 누락")
		failed = true
		return
	for deck: Dictionary in hill.decks:
		var origin: Vector3 = deck.origin
		var frame: Basis = deck.axis
		var approach: Vector3 = {"B2119":Vector3(0,0,2.55),"B2272":Vector3(1.7,0,.54),"B2331":Vector3(-1.43,0,.39)}[deck.lane]
		var start := origin+frame*approach
		var target := origin+frame.z*(.39 if deck.lane=="B2331" else .55)
		walker.reset()
		var base := walker.height_at(Vector2(start.x,start.z))
		if not is_finite(base) or absf(base-origin.y)>.28:
			push_error("[town] 위층 진입로 누락 "+deck.lane)
			failed = true
			continue
		walker.foot_y = base
		walker.eye = Vector3(start.x,base+walker.EYE,start.z)
		follow(PackedVector3Array([target]))
		if absf(walker.foot_y-origin.y)>.015:
			push_error("[town] 상판 높이 불일치 "+deck.lane)
			failed = true
		follow(PackedVector3Array([start]))
		var under := origin+frame*Vector3(deck.below[0],0,deck.below[1])
		var flat := Vector2(under.x,under.z)
		var low := walker.height_at(flat)
		if not is_finite(low) or origin.y-low<2.3 or hill.upper_floor(flat,low,low)!=low or hill.blocked(flat,low):
			push_error("[town] 위층 현관 아래 통행 높이 확인 "+deck.lane)
			failed = true
			continue
		walker.reset()
		walker.foot_y = low
		walker.eye = Vector3(under.x,low+walker.EYE,under.z)
		var offset: float = -1.45 if deck.lane=="B2272" else 1.16
		follow(PackedVector3Array([under+frame.x*offset,under]))
		if absf(walker.foot_y-low)>.05:
			push_error("[town] 아랫길 복귀 높이 확인 "+deck.lane)
			failed = true
		if deck.lane=="B2331":
			# 문 앞을 지나가는 원래 돌계단의 위아래도 계속 이어져야 한다.
			var top := origin+frame*Vector3(-1.8,0,.94)
			var bottom := origin+frame*Vector3(1.4,0,1.55)
			walker.reset()
			walker.foot_y = walker.height_at(Vector2(top.x,top.z))
			walker.eye = Vector3(top.x,walker.foot_y+walker.EYE,top.z)
			follow(PackedVector3Array([bottom,top]))
	if not failed:
		print("[town] 위층 현관 3곳 왕복과 하부 높이 분리 통과")

func check_door_paths(shops: Dictionary) -> void:
	var walker := town.walker
	if not walker.hill.blocked(Vector2(50.75,-32.25),2.95) or walker.hill.blocked(Vector2(49.5,-32.),2.7):
		push_error("[town] 건어물 가게 옆 화단과 샛길 경계 확인")
		failed = true
	var records := shops.duplicate()
	records.merge(walker.hill.porch_paths)
	for key: String in ["B2109","B2297.2","B2297.3","B2380",
			"B1976","B2120","B2122","B2338","B2351","B2377","B2383.2","B2231","B2243"]:
		if not records.has(key) or records[key].size()<2:
			push_error("[town] 현관 계단 자료 누락 "+key)
			failed = true
			continue
		var path := PackedVector3Array()
		for p: Array in records[key]:
			path.append(Vector3(p[0],p[1],p[2]))
		var start := path[0]
		var base := walker.height_at(Vector2(start.x,start.z))
		if not is_finite(base):
			push_error("[town] 현관 계단 앞길 누락 "+key)
			failed = true
			continue
		walker.reset()
		walker.foot_y = base
		walker.eye = Vector3(start.x,base+walker.EYE,start.z)
		for i in range(1,path.size()):
			follow(PackedVector3Array([path[i]]))
			if absf(walker.foot_y-path[i].y)>.025:
				push_error("[town] 현관 계단 높이 불일치 %s %d단" % [key,i])
				failed = true
		path.reverse()
		follow(path)
		if absf(walker.foot_y-base)>.09:
			push_error("[town] 현관 앞길 복귀 확인 "+key)
			failed = true
		if walker.hill.porch_paths.has(key) and key!="B2243":
			# 발판 앞을 가로질러 원래의 양옆 길이 끊기지 않았는지 검사한다.
			var outward := start-path[0]
			outward.y = 0
			outward = outward.normalized()
			var tangent := Vector3.UP.cross(outward)
			var middle := start-outward*(.15 if key=="B2338" else .08)
			var first := middle-tangent*1.22
			var last := middle+tangent*1.17
			follow(PackedVector3Array([first,last,first,start]))
		if key in ["B2109","B2297.2","B2297.3"]:
			# 계단을 돌아 원래 골목을 지나갈 수 있는지도 확인한다.
			var along := start-path[0]
			along.y = 0
			along = along.normalized()
			var outward := along.cross(Vector3.UP)
			if key!="B2109":
				outward = -outward
			var corner := start+outward*1.08
			var past := path[0]+outward*1.08-along*1.12
			follow(PackedVector3Array([corner,past,corner,start]))
	if not failed:
		print("[town] 비탈집 9곳·상점 계단 5곳과 앞 골목 12곳 왕복 통과")

# N362. 덮밥집 서쪽 세 집 앞. 옛 앞마루와 계단이 있던 자리를 길 높이로 지나간다.
func check_garage_row() -> void:
	var walker := town.walker
	for z: float in [-27.0,-26.0,-24.6]:
		var path := PackedVector3Array()
		for x: float in [54.4,58.,61.5,65.,68.5,71.6]:
			path.append(Vector3(x,walker.height_at(Vector2(x,z)),z))
			if absf(path[-1].y-3.02)>.2:
				push_error("[town] 덮밥집 서쪽 세 집 앞 높이 확인 "+str(path[-1]))
				failed = true
				return
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
		if failed:
			return
	for at: Vector2 in [Vector2(57.,-27.7),Vector2(63.4,-27.6),Vector2(69.,-27.5)]:
		if not walker.near_obstacle(at):
			push_error("[town] 덮밥집 서쪽 세 집 앞면 막힘 누락 "+str(at))
			failed = true
			return
	print("[town] 덮밥집 서쪽 세 집 앞 세 줄 왕복과 앞면 막힘 통과")

# N366·N369·N370. 큰길 서쪽 끝 여섯 집 앞. 흰 선 안쪽과 차도, 공원 쪽을 따라 오간다.
func check_park_row() -> void:
	var walker := town.walker
	for z: float in [-23.75,-22.0,-19.2]:
		var path := PackedVector3Array()
		for x: float in [-2.6,3.4,8.2,12.6,16.,20.4,25.,30.,33.3]:
			path.append(Vector3(x,walker.height_at(Vector2(x,z)),z))
			if absf(path[-1].y-2.71)>.12:
				push_error("[town] 큰길 서쪽 끝 여섯 집 앞 높이 확인 "+str(path[-1]))
				failed = true
				return
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
		if failed:
			return
	for at: Vector2 in [Vector2(-1.,-25.2),Vector2(6.,-24.4),Vector2(13.5,-24.7),Vector2(20.,-24.2),Vector2(24.5,-24.9),Vector2(30.,-25.1)]:
		if not walker.near_obstacle(at):
			push_error("[town] 큰길 서쪽 끝 여섯 집 앞면 막힘 누락 "+str(at))
			failed = true
			return
	print("[town] 큰길 서쪽 끝 여섯 집 앞 세 줄 왕복과 앞면 막힘 통과")

func check_park_corner() -> void:
	var walker := town.walker
	var corner := preload("res://world/districts/west/ParkCorner.gd")
	for row: Array in [["큰길 갈래",corner.TIP,corner.ROAD_WAY,[1.45,3.0],[-.5,-4.,-8.,-12.,-16.,-20.,-24.,-27.]],
			["식당 골목",corner.TIP,corner.LANE_WAY,[1.55,2.7],[-.6,2.,4.,6.,8.,10.]]]:
		for z: float in row[3]:
			var path := PackedVector3Array()
			for x: float in row[4]:
				var p: Vector2 = corner.spot(row[1],row[2],x,z)
				path.append(Vector3(p.x,walker.height_at(p),p.y))
				if absf(path[-1].y-2.68)>.16:
					push_error("[town] 공원 앞 모퉁이 %s 높이 확인 %s"%[row[0],path[-1]])
					failed = true
					return
			walker.reset()
			walker.foot_y = path[0].y
			walker.eye = path[0]+Vector3.UP*walker.EYE
			follow(path)
			path.reverse()
			follow(path)
			if failed:
				return
	for row: Array in [[corner.TIP,corner.ROAD_WAY,-1.7],[corner.TIP,corner.ROAD_WAY,-10.],[corner.TIP,corner.ROAD_WAY,-15.],[corner.TIP,corner.ROAD_WAY,-25.],
			[corner.TIP,corner.LANE_WAY,8.5,.9],[corner.TILE_FRONT,corner.TILE_WAY,2.6],[corner.TILE_FRONT,corner.TILE_WAY,-2.],[corner.TILE_FRONT,corner.TILE_WAY,-7.]]:
		var at: Vector2 = corner.spot(row[0],row[1],row[2],row[3] if row.size()>3 else .3)
		walker.foot_y = 2.75
		if not walker.near_obstacle(at):
			push_error("[town] 공원 앞 모퉁이 앞면 막힘 누락 "+str(at))
			failed = true
			return
	print("[town] 공원 앞 모퉁이 두 길 왕복과 앞면 막힘 통과")

func check_step_corner() -> void:
	var walker := town.walker
	for z: float in [-24.35,-23.3]:
		var path := PackedVector3Array()
		for x: float in [33.8,37.,40.,43.,46.,48.8,51.4,53.5]:
			path.append(Vector3(x,walker.height_at(Vector2(x,z)),z))
			if absf(path[-1].y-2.72)>.2:
				push_error("[town] 돌계단 어귀 높이 확인 "+str(path[-1]))
				failed = true
				return
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		follow(path)
		path.reverse()
		follow(path)
		if failed:
			return
	for at: Vector2 in [Vector2(35.2,-25.2),Vector2(39.5,-25.),Vector2(43.4,-25.),Vector2(47.6,-25.25),Vector2(50.2,-25.3)]:
		walker.foot_y = 2.72
		if not walker.near_obstacle(at):
			push_error("[town] 돌계단 어귀 앞면 막힘 누락 "+str(at))
			failed = true
			return
	# 돌기둥 사이로 계단을 끝까지 올랐다가 내려온다.
	var climb := PackedVector3Array()
	for at: Vector2 in [Vector2(51.9,-24.6),Vector2(52.62,-26.2),Vector2(52.66,-27.5),Vector2(52.6,-28.6),Vector2(52.4,-31.),Vector2(52.4,-36.4)]:
		climb.append(Vector3(at.x,walker.height_at(at),at.y))
	walker.reset()
	walker.foot_y = climb[0].y
	walker.eye = climb[0]+Vector3.UP*walker.EYE
	follow(climb)
	climb.reverse()
	follow(climb)
	if failed:
		return
	print("[town] 돌계단 어귀 두 줄 왕복과 앞면 막힘 통과")

func check_cats() -> void:
	var cats := town.get_node_or_null("Cats") as HareCats
	if not cats or cats.residents.size()!=5:
		push_error("[town] 고양이 자리 누락")
		failed = true
		return
	var walker := town.walker
	for one in cats.residents:
		var cat: HareCat = one.cat
		var flat := Vector2(cat.position.x,cat.position.z)
		if absf(walker.height_at(flat)-cat.position.y)>.01 or walker.near_obstacle(flat):
			push_error("[town] 고양이 발밑 또는 자리 오류 "+cat.breed+str(cat.position))
			failed = true
			return
		for clip in ["idle","walk","sit","groom","loaf","sleep","sit_down","stand_up","lie_down","rise","curl_up","wake"]:
			if not cat.player.has_animation(clip):
				push_error("[town] 고양이 동작 누락 "+clip)
				failed = true
				return
	# 골목 고양이가 앞장서는 길에 끊긴 바닥이 없는지 본다.
	var path: PackedVector2Array = cats.residents[0].path
	var last := walker.height_at(path[0])
	for i in range(1,path.size()):
		var n := maxi(1,ceili(path[i].distance_to(path[i-1])/.05))
		for k in range(1,n+1):
			var h := walker.height_at(path[i-1].lerp(path[i],float(k)/n))
			if not is_finite(h) or absf(h-last)>.301:
				push_error("[town] 고양이 길 바닥 오류 %d %.3f"%[i,h-last])
				failed = true
				return
			last = h
	for one in cats.residents:
		print("[town] 고양이 ",one.cat.breed," 자리 ",one.cat.position)
	print("[town] 고양이 다섯 마리 자리·동작 열두 가지와 앞장서는 골목길 통과")

# 새: 땅에 앉은 새의 발밑, 앉을 자리, 놀라 날아올랐다가 돌아오는 길을 본다.
func check_birds() -> void:
	var birds := town.get_node_or_null("Birds") as HareBirds
	if not birds:
		push_error("[town] 새 무리 누락")
		failed = true
		return
	if birds.flocks.size()!=10 or birds.loops.size()!=9:
		push_error("[town] 새 무리 수 오류 %d %d"%[birds.flocks.size(),birds.loops.size()])
		failed = true
	var walker := town.walker
	var held := walker.eye
	for group in birds.flocks:
		var home: Vector2 = group.home
		print("[town] 새 ",group.kind," ",group.birds.size(),"마리 ",home," 바닥 ",group.ground.size()," 앉을 곳 ",group.seats.size())
		if group.birds.is_empty() or (group.ground.is_empty() and group.seats.size()<4):
			push_error("[town] 새 자리 부족 "+group.kind+str(home))
			failed = true
			continue
		var first: HareBirds.One = group.birds[0]
		# 멀리서 40초, 바로 곁에서 8초, 다시 물러나 60초
		var base := first.bird.position
		var flown := false
		var lost := false
		for step in range(2160):
			if step==800:
				base = first.bird.position
			var gap := 14. if step<800 or step>=960 else .8
			var foot := base+Vector3(gap,0,0)
			walker.eye = foot+Vector3.UP*walker.EYE
			birds.live(group,foot,.05)
			for one: HareBirds.One in group.birds:
				var at := one.bird.position
				if step>=800 and step<960 and one.state==HareBirds.AIR:
					flown = true
				if not at.is_finite() or birds.under_roof(at):
					push_error("[town] 새가 지붕 안으로 들어감 "+group.kind+str(at))
					failed = true
					lost = true
					break
				if one.state!=HareBirds.AIR and not one.high:
					var h := walker.height_at(Vector2(at.x,at.z))
					if absf(h-at.y)>.04:
						push_error("[town] 새 발밑 오류 "+group.kind+str(at)+" %.3f"%h)
						failed = true
						lost = true
						break
			if lost:
				break
		if not flown and not lost:
			push_error("[town] 다가가도 새가 날지 않음 "+group.kind+str(home))
			failed = true
	walker.eye = held
	for tick in range(1200):
		for loop in birds.loops:
			var at := HareBirds.circuit(loop,tick*.1)
			if birds.under_roof(at):
				push_error("[town] 맴도는 새가 지붕에 걸림 "+str(at))
				failed = true
				return
	print("[town] 새 무리 자리·날아오르기·돌아오기 통과")

func check_swarm() -> void:
	var swarm := town.get_node_or_null("Swarm") as HareSwarm
	if not swarm or swarm.fields.size()!=HareSwarm.SITES.size():
		push_error("[town] 곤충 자리 누락")
		failed = true
		return
	var walker := town.walker
	for field in swarm.fields:
		if field.size()<8:
			push_error("[town] 곤충이 떠돌 자리가 좁음 "+str(field))
			failed = true
	for tick in range(600):
		for bug in swarm.bugs:
			swarm.drift(bug,.05)
			var at: Vector3 = bug.body.position
			var h := walker.height_at(Vector2(at.x,at.z))
			if not at.is_finite() or (is_finite(h) and at.y<h-.1):
				push_error("[town] 곤충이 땅에 묻힘 "+str(at))
				failed = true
				return
	print("[town] 곤충 ",swarm.bugs.size(),"마리 30초 비행 통과")

# 소리: 파일이 모두 읽히고, 매미가 다가가면 그쳤다가 다시 우는지 본다.
func check_voices() -> void:
	var voices := town.get_node_or_null("Voices") as HareVoices
	if not voices or voices.trees.size()<4:
		push_error("[town] 동물 소리 또는 매미 나무 누락")
		failed = true
		return
	for kind: String in HareVoices.SOUNDS:
		for clip: AudioStream in voices.clips[kind]:
			if clip==null or clip.get_length()<.1:
				push_error("[town] 동물 소리 파일 오류 "+kind)
				failed = true
				return
	var walker := town.walker
	var held := walker.eye
	var ear: AudioStreamPlayer3D = voices.trees[0].ear
	var foot: Vector3 = voices.trees[0].foot
	var heard := PackedFloat32Array()
	for gap: float in [12.,2.,12.]:
		walker.eye = foot+Vector3(gap,walker.EYE,0)
		var peak := -80.
		for i in 1800:
			voices._process(.05)
			if i>40:
				peak = maxf(peak,ear.volume_db)
		heard.append(peak)
	walker.eye = held
	if heard[0]< -25. or heard[1]> -55. or heard[2]< -25.:
		push_error("[town] 매미가 울고 그치는 흐름 오류 "+str(heard))
		failed = true
		return
	print("[town] 동물 소리 ",HareVoices.SOUNDS.size(),"종류와 매미 나무 ",voices.trees.size(),"그루 통과")

func check_kites() -> void:
	var flock := town.get_node_or_null("Districts/Kites") as HareKite
	if not flock or flock.birds.size()!=3:
		push_error("[town] 전망대 솔개 누락")
		failed = true
		return
	var previous := PackedVector3Array()
	var strokes := [0,0,0]
	var glide := [0,0,0]
	flock.sample_time(0.)
	for bird in flock.birds:
		previous.append(bird.position)
	for tick in range(1,1201):
		flock.sample_time(tick*.05)
		for i in flock.birds.size():
			var bird := flock.birds[i]
			var v := (bird.position-previous[i])*20.
			previous[i] = bird.position
			# 날갯짓과 활공은 뼈대 동작으로 바뀌었다. 어느 동작을 하고 있는지 센다.
			if flock.players[i].assigned_animation=="flap":
				strokes[i] += 1
			else:
				glide[i] += 1
			if not bird.transform.is_finite() or v.length()<5. or v.length()>13. or -bird.basis.z.dot(v.normalized())<.996 or bird.basis.y.y<.75:
				push_error("[town] 솔개 비행 속도 또는 방향 오류 "+str(i)+" "+str(v))
				failed = true
				return
	flock.sample_time(flock.seconds)
	for i in flock.birds.size():
		if strokes[i]<20 or glide[i]<900:
			push_error("[town] 솔개 날갯짓 또는 활공 누락 "+str(i))
			failed = true
			return
	print("[town] 세 전망대 솔개 60초간 진행 방향·속도·날갯짓과 활공 통과")

func check_ferry() -> void:
	var ferry := town.get_node_or_null("Districts/Ferry") as Ferry
	if ferry==null:
		push_error("[town] 연락선 없음")
		failed = true
		return
	var relief := ferry.water.get_shader_parameter("relief") as Texture2D
	if not relief or relief.get_size()!=Vector2(456,361):
		push_error("[town] 물에 비치는 섬 자료 누락. tools/world/coast.py 실행 필요")
		failed = true
		return
	var heights := relief.get_image()
	# 반영 지도의 방향과 단위. 맞은편 봉우리와 연락선이 지나는 수면을 대조한다.
	if heights.get_pixel(280,195).r*255.<45. or heights.get_pixel(228,196).r>0.:
		push_error("[town] 반영 높이 지도에서 산과 수면 좌표 확인 필요")
		failed = true
		return
	print("[town] 수로 반영 지도와 건너편 봉우리 표고 통과")
	var previous := Ferry.WEST
	for tick in range(int(Ferry.LEG*2)*10+1):
		var seconds := tick*.1
		ferry.sample_time(seconds)
		var at := ferry.ship.position
		at.y = .25
		var outbound := seconds<Ferry.LEG
		var stopped := fposmod(seconds,Ferry.LEG)>=Ferry.RUN
		var thrust: float = ferry.water.get_shader_parameter("thrust")
		var dx := at.x-previous.x
		var endpoint := Ferry.EAST if outbound else Ferry.WEST
		if at.distance_to(previous)>.362 or dx*thrust<-.0001 or (stopped and (absf(thrust)>.001 or at.distance_to(endpoint)>.001)):
			push_error("[town] 연락선 속도·항적·접안 확인 필요 "+str(seconds))
			failed = true
			return
		previous = at
	ferry.sample_time(29.)
	print("[town] 연락선 양방향 운항과 정박 통과")

func check_overlook() -> void:
	var deck := Town.Overlook.CENTER
	var walk := town.walker
	if absf(walk.foot_y-deck.y)>.01 or not Town.Overlook.by_seat(walk.eye):
		push_error("[town] 전망 쉼터 벤치에 접근하지 못함")
		failed = true
		return
	for p: Vector2 in [Vector2(.97,.565),Vector2(0,1.86),Vector2(2.31,-.9),Vector2(-2.32,1.25),Vector2(-3.5,.76)]:
		if not walk.near_obstacle(Vector2(deck.x,deck.z)+p):
			push_error("[town] 쉼터 경계 또는 벤치 통과 "+str(p))
			failed = true
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if not town.sitting or town.camera.position.distance_to(Town.Overlook.REST)>.01:
		push_error("[town] 벤치에 앉은 눈높이 확인 필요")
		failed = true
	var toward := Town.Overlook.REST.direction_to(Town.Overlook.SEA)
	if (-town.camera.basis.z).dot(toward)<.99999 or absf(town.camera.fov-town.walking_fov*.84)>.01:
		push_error("[town] 전망 마루에 앉았을 때의 수로 방향과 화각 확인")
		failed = true
	town.toggle_seat()
	for i in range(60):
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(walk.eye)>.01:
		push_error("[town] 벤치에서 일어나지 못함")
		failed = true
	if not failed:
		print("[town] 쉼터 난간·벤치와 앉기·일어서기 통과")

func check_camera_motion() -> void:
	town.reset()
	var start := town.walker.eye
	var offset := Vector3(.02,.01,-.025)
	town.walker.eye += offset
	town.camera.rotation.y += .35
	var facing := town.camera.rotation
	for fraction: float in [0.,.25,.5,.75,1.]:
		town.present_camera(fraction)
		if town.camera.position.distance_to(start+offset*fraction)>.0001 or town.camera.rotation!=facing or town.walker.eye!=start+offset:
			push_error("[town] 이동 중 시점 보간·시선 회전 오류")
			failed = true
	town.reset()
	town.present_camera(.37)
	if town.camera.position!=start:
		push_error("[town] 재시작 직후 이전 시점 잔류")
		failed = true
	if not failed:
		print("[town] 보행 중간 시점과 독립 회전·재시작 통과")

func check_station() -> void:
	var posts := PackedVector3Array()
	for child in town.get_children():
		if child is HareTracks:
			posts.append_array(child.station_posts)
	# 역 구내 21개, 큰길 보도의 전차선 기둥 둘(N264·N193), 큰길 동쪽 선로 북편의 하나(N158·N164).
	# 큰 건널목의 둘은 Crossing.gd 가 세운다.
	if posts.size()!=24:
		push_error("[town] 역 구내 지지대 누락 %d"%posts.size())
		failed = true
		return
	for post in posts:
		if not town.walker.lamp_posts.has(post):
			push_error("[town] 역 구내 기둥 충돌 누락 "+str(post))
			failed = true
		for line: Dictionary in town.world.rails:
			for i in range(1,line.pts.size()):
				var p: Array = line.pts[i-1]
				var q: Array = line.pts[i]
				var at := Vector2(post.x,post.z)
				var near := Geometry2D.get_closest_point_to_segment(at,Vector2(p[0],-p[1]),Vector2(q[0],-q[1]))
				if at.distance_to(near)<1.9:
					push_error("[town] 선로에 너무 가까운 지지대 "+str(post))
					failed = true
					return
	if not failed:
		print("[town] 역 구내 기둥 23개 충돌과 본선·측선 간격 통과")

func check_train() -> void:
	check_station()
	var rail := town.walker.railway
	var initial := rail.elapsed
	for i in range(2):
		var point: Vector3 = rail.CENTERS[i]
		var axis := Vector3.BACK.rotated(Vector3.UP,rail.ANGLES[i])
		var waiting := point-axis*(float(rail.DEPTH[i])+1.)+Vector3.UP*1.56
		rail.elapsed = (rail.crossings[i]-76.)/rail.SPEED
		for frame in range(150):
			rail.advance(1./30.,point+Vector3.UP*1.56)
		if rail.closed[i] or rail.crossings[i]-rail.distance<67.9:
			push_error("[town] 건널목에 사람이 있을 때 열차 대기 실패")
			failed = true
		var passed := false
		for frame in range(360):
			var before := rail.distance
			rail.advance(1./30.,waiting)
			rail.present_cars(.5)
			var midpoint := (before+rail.distance)*.5
			var expected := (rail.line.sample_baked(midpoint-rail.Car.BOGIE)+rail.line.sample_baked(midpoint+rail.Car.BOGIE))*.5
			if rail.cars[0].position.distance_to(expected)>.001:
				push_error("[town] 열차 중간 시점 선로 이탈")
				failed = true
				return
			var gap := rail.crossings[i]-rail.distance
			if absf(gap)<.3:
				passed = true
			if gap<15. and gap> -33.:
				if not rail.blocks(Vector2(point.x,point.z)) or absf(rail.arms[2*i].rotation.z)>.01:
					push_error("[town] 열차 통과 중 건널목 진입 가능")
					failed = true
					return
			for car: Node3D in rail.cars:
				for offset: float in [-rail.Car.BOGIE,rail.Car.BOGIE]:
					var wheel := car.to_global(Vector3(offset,0,0))
					if wheel.distance_to(rail.line.get_closest_point(wheel))>.055:
						push_error("[town] 열차 대차 중심 이탈")
						failed = true
						return
		if not passed or rail.closed[i] or rail.blocks(Vector2(point.x,point.z)):
			push_error("[town] 열차 통과 후 건널목 열림 실패")
			failed = true
	# N314. 열차가 지나간 뒤 보호판은 남고 차단봉 안쪽 양 끝은 열린다.
	for i in 2:
		var ends: Array = HareCrossing.GUARDS[i]
		var middle: Vector2 = (ends[0]+ends[1])*.5
		var guard3 := HareCrossing.world_at(middle.x,middle.y)
		var lane3 := HareCrossing.world_at([-4.4,4.1][i],-2.9)
		var guard := Vector2(guard3.x,guard3.z)
		var lane := Vector2(lane3.x,lane3.z)
		if not rail.blocks(guard) or rail.blocks(lane):
			push_error("[town] 건널목 보호판과 열린 차단기 사이 통로 확인")
			failed = true
	rail.elapsed = initial
	rail.advance(0.,town.walker.eye)
	if not failed:
		print("[town] 건널목 두 곳 대기·통과·열림과 선로 추종 검사 통과")

func check_summit_rest() -> void:
	var seat := Town.SummitRest
	var walker := town.walker
	var before := walker.eye
	var angle := town.camera.rotation
	var pitch := town.camera.fov
	if not town.near_bench() or not walker.near_obstacle(Vector2(seat.CENTER.x,seat.CENTER.z)) or not walker.near_obstacle(Vector2(271.16,-289.36)):
		push_error("[town] 정상 벤치 접근·대문 경계 확인")
		failed = true
		return
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	var face := seat.REST.direction_to(seat.VIEW)
	if not town.sitting or town.camera.position.distance_to(seat.REST)>.01 or (-town.camera.basis.z).dot(face)<.999:
		push_error("[town] 정상 벤치 착석 위치와 수로 시선 확인")
		failed = true
	town.toggle_seat()
	for i in 60:
		town._physics_process(1./60.)
	if town.sitting or town.camera.position.distance_to(before)>.01 or absf(pitch-town.camera.fov)>.1:
		push_error("[town] 정상 벤치 기립 위치와 화각 확인")
		failed = true
	town.camera.rotation = angle
	if not failed:
		print("[town] 정상 나팔꽃 벤치 접근·착석·기립과 맞은편 대문 통과")

func check_shrine_rise() -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	var rise := {}
	for row: Dictionary in rows:
		if row.lane=="LN041":
			rise = row
	if rise.is_empty() or rise.lips.size()!=68 or rise.forks.size()!=2:
		push_error("[town] 신사 윗길·두 갈래 68단 누락")
		failed = true
		return
	var walker := town.walker
	var eye := walker.eye
	var foot := walker.foot_y
	var speed := walker.speed
	for shift: float in [-.24,.0,.24]:
		var path := PackedVector3Array([Vector3(283.53+shift,0,-268.32)])
		for row: Array in rise.rise_walk:
			var point := Vector3(row[0]+shift,0,-row[1])
			var h := walker.height_at(Vector2(point.x,point.z))
			if not is_finite(h) or absf(h-row[2])>(.026 if shift==0. else .20):
				push_error("[town] LN041 단 높이 "+str(point)+" "+str(h)+" / "+str(row[2]))
				failed = true
				return
			path.append(point)
		walker.speed = Vector2.ZERO
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		follow(path)
		if failed:
			return
		for arm: Array in rise.forks:
			var branch := PackedVector3Array([path[-1]])
			for row: Array in arm:
				var pt := Vector3(row[0],0,-row[1])
				var h := walker.height_at(Vector2(pt.x,pt.z))
				if absf(h-row[2])>.026:
					push_error("[town] 윗길 갈림 높이 "+str(pt)+" "+str(h))
					failed = true
					return
				branch.append(pt)
			follow(branch)
			if shift==0. and arm==rise.forks[0]:
				check_summit_rest()
			branch.reverse()
			follow(branch)
			if failed:
				return
		path.reverse()
		follow(path)
		if failed:
			return
	var door := walker.hill.RISE_DOOR
	var axis := walker.hill.RISE_AXIS
	var front := axis.cross(Vector3.UP)
	var porch := PackedVector3Array([door+.44*axis+1.57*front,door+.44*axis+.55*front,door+.55*front])
	walker.speed = Vector2.ZERO
	walker.foot_y = walker.height_at(Vector2(porch[0].x,porch[0].z))
	walker.eye = Vector3(porch[0].x,walker.foot_y+walker.EYE,porch[0].z)
	follow(porch)
	if absf(walker.foot_y-door.y)>.005:
		push_error("[town] LN041 현관 도달 실패 "+str(walker.eye))
		failed = true
	porch.reverse()
	follow(porch)
	walker.eye = eye
	walker.foot_y = foot
	walker.speed = speed
	if failed:
		return
	print("[town] 신사 위 LN041·LN022·LN108 총 68단 세 줄 왕복 통과")

func check_ridge_decks() -> void:
	var walker := town.walker
	var hill := walker.hill
	if hill.ridge_decks.size()!=1:
		push_error("[town] 능선 위층 다리 누락")
		failed = true
		return
	var eye := walker.eye
	var foot := walker.foot_y
	var speed := walker.speed
	for deck in hill.ridge_decks:
		var path := PackedVector3Array([Vector3(92.15,0,-207.67),Vector3(92.89,0,-207.67),
			Vector3(93.83,0,-207.18),Vector3(94.183,0,-206.717)])
		path.append(deck.to_global(Vector3(0,0,.534)))
		var h := walker.height_at(Vector2(path[0].x,path[0].z))
		walker.speed = Vector2.ZERO
		walker.foot_y = h
		walker.eye = Vector3(path[0].x,h+walker.EYE,path[0].z)
		follow(path)
		if absf(walker.foot_y-deck.position.y)>.002:
			push_error("[town] 능선 위층 문턱 높이 "+str(walker.eye))
			failed = true
		var at := Vector2(path[-1].x,path[-1].z)
		var door := deck.to_global(Vector3(0,0,.215))
		if hill.upper_floor(at,deck.position.y-2.7,3.)!=3. or is_finite(hill.upper_floor(Vector2(door.x,door.z),deck.position.y,h)):
			push_error("[town] 능선 아랫길·문 경계 "+str(at))
			failed = true
		path.reverse()
		follow(path)
		if absf(walker.foot_y-h)>.045:
			push_error("[town] 능선 다리에서 골목 복귀 "+str(walker.eye))
			failed = true
	walker.eye = eye
	walker.foot_y = foot
	walker.speed = speed
	if not failed:
		print("[town] LN147 나무 옆 다리 왕복 통과")

func check_bindery() -> void:
	var walker := town.walker
	var stairs := walker.bindery
	if not stairs:
		push_error("[town] LN053 제본소 누락")
		failed = true
		return
	var eye := walker.eye
	var foot := walker.foot_y
	var speed := walker.speed
	for x: float in [-.24,0.,.24]:
		var path := PackedVector3Array([stairs.to_global(Vector3(x,0,2.71))])
		for i in range(4,-1,-1):
			var p := stairs.to_global(Vector3(x,0,.76+(i-.5)*.274))
			var h := walker.height_at(Vector2(p.x,p.z))
			if not is_finite(h) or absf(h-(31.44-.168*i))>.002:
				push_error("[town] 제본소 계단 높이 "+str(p))
				failed = true
				return
			path.append(p)
		walker.speed = Vector2.ZERO
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		follow(path)
		if absf(walker.foot_y-31.44)>.002:
			push_error("[town] 제본소 문턱 도착 실패")
			failed = true
		path.reverse()
		follow(path)
	for pt: Vector3 in [Vector3(-.52,0,1.5),Vector3(.52,0,.5),Vector3(0,0,.26)]:
		var p := stairs.to_global(pt)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] 제본소 난간 또는 문 경계 누락")
			failed = true
	for x: float in [2.055,4.067]:
		var at := stairs.to_global(stairs.side_wall*Vector3(x,0,.357))
		if is_finite(walker.height_at(Vector2(at.x,at.z))):
			push_error("[town] 제본소 화분대 통과")
			failed = true
	walker.eye = eye
	walker.foot_y = foot
	walker.speed = speed
	if not failed:
		print("[town] LN053 제본소 다섯 단 세 줄 왕복과 난간·문 경계 통과")

func check_lane_porches() -> void:
	var walker := town.walker
	if walker.lane_porches.size()!=2:
		push_error("[town] LN053 두 현관 누락")
		failed = true
		return
	var eye := walker.eye
	var speed := walker.speed
	var foot := walker.foot_y
	for porch in walker.lane_porches:
		var path := PackedVector3Array()
		if porch.upper:
			path.append(porch.to_global(Vector3(.94,0,2.04)))
			path.append(porch.to_global(Vector3(.94,0,.63)))
		else:
			path.append(porch.to_global(Vector3(0,0,2.15)))
		path.append(porch.to_global(Vector3(0,0,.546)))
		walker.speed = Vector2.ZERO
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		follow(path)
		if absf(walker.foot_y-porch.position.y-porch.TOP)>.002:
			push_error("[town] LN053 현관 높이 "+str(walker.eye))
			failed = true
		path.reverse()
		follow(path)
		for at: Vector3 in [Vector3(.0,0,.21),Vector3(-.7,0,.51),Vector3(1.45,0,.359)]:
			var pt := porch.to_global(at)
			if is_finite(walker.height_at(Vector2(pt.x,pt.z))):
				push_error("[town] LN053 발판 경계 "+str(pt))
				failed = true
	for shift: float in [-.24,.0,.24]:
		var path := PackedVector3Array()
		for pt: Vector2 in [Vector2(156.5,168.3),Vector2(157.96,169.68),Vector2(159.43,171.06),
				Vector2(160.9,172.45),Vector2(162.23,173.95),Vector2(164.77,177.09),Vector2(167.3,180.23)]:
			path.append(Vector3(pt.x+.74*shift,0.,-pt.y+.67*shift))
		walker.speed = Vector2.ZERO
		walker.foot_y = walker.height_at(Vector2(path[0].x,path[0].z))
		walker.eye = Vector3(path[0].x,walker.foot_y+walker.EYE,path[0].z)
		follow(path)
		path.reverse()
		follow(path)
	walker.eye = eye
	walker.speed = speed
	walker.foot_y = foot
	if not failed:
		print("[town] LN053 두 현관과 계단 골목 세 줄 왕복 통과")

func check_upper_entry() -> void:
	var walker := town.walker
	var porch := walker.upper_entry
	if not porch:
		push_error("[town] LN106 위층 발판 누락")
		failed = true
		return
	var eye := walker.eye
	var speed := walker.speed
	var foot := walker.foot_y
	for x: float in [-.28,.0,.28]:
		var start := porch.to_global(Vector3(x,0,2.66))
		var street := walker.height_at(Vector2(start.x,start.z))
		walker.foot_y = street
		walker.eye = Vector3(start.x,street+walker.EYE,start.z)
		for side: float in [-1.,1.]:
			walker.speed = Vector2.ZERO
			var stepped := false
			for i in 68:
				walker.move(porch.basis.z*side,1./60.)
				if absf(walker.foot_y-porch.position.y-porch.STEP)<.001:
					stepped = true
			var local := porch.to_local(walker.eye)
			var target := porch.position.y+porch.TOP if side<0 else street
			if not stepped or absf(local.x-x)>.04 or absf(local.z-(.49 if side<0 else 2.66))>.06 or absf(walker.foot_y-target)>.012:
				push_error("[town] LN106 위층 왕복 "+str(local)+" "+str(walker.foot_y))
				failed = true
	for at: Vector3 in [Vector3(0,0,.21),Vector3(.68,0,.56),Vector3(.7,0,2.2),Vector3(1.38,0,3.15)]:
		var p := porch.to_global(at)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] LN106 문·난간 통과 "+str(at))
			failed = true
	walker.eye = eye
	walker.speed = speed
	walker.foot_y = foot
	if not failed:
		print("[town] LN106 위층 현관 세 줄 왕복과 골목 난간 경계 통과")

func check_stair_porch() -> void:
	var walker := town.walker
	var porch := walker.stair_porch
	if not porch:
		push_error("[town] LN136 미닫이 앞 포장 누락")
		failed = true
		return
	var eye := walker.eye
	var speed := walker.speed
	var foot := walker.foot_y
	for x: float in [-.115,.16]:
		var start := porch.to_global(Vector3(x,0,1.44))
		walker.foot_y = walker.height_at(Vector2(start.x,start.z))
		walker.eye = Vector3(start.x,walker.foot_y+walker.EYE,start.z)
		for side: float in [-1.,1.]:
			walker.speed = Vector2.ZERO
			for i in 33:
				walker.move(porch.basis.z*side,1./60.)
			var local := porch.to_local(walker.eye)
			var target := porch.position.y+porch.TOP if side<0 else start.y+(.04 if x<0 else -.13)
			if absf(local.x-x)>.04 or absf(local.z-(.47 if side<0 else 1.44))>.09 or absf(walker.foot_y-target)>.012:
				push_error("[town] LN136 현관 왕복 단차 "+str(local)+" "+str(walker.foot_y))
				failed = true
	for at: Vector3 in [Vector3(0,0,.24),Vector3(1.2,0,.5),Vector3(2.24,0,.61)]:
		var p := porch.to_global(at)
		if is_finite(walker.height_at(Vector2(p.x,p.z))):
			push_error("[town] LN136 문·화분 통과 "+str(at))
			failed = true
	walker.eye = eye
	walker.speed = speed
	walker.foot_y = foot
	if not failed:
		print("[town] LN136 미닫이 앞 타일과 계단 두 줄 왕복·화분 경계 통과")

func check_corner() -> void:
	var walker := town.walker
	var saved := walker.foot_y
	walker.foot_y = 4.
	for point: Vector2 in [Vector2(188.86,-72.55),Vector2(182.93,-72.0)]:
		if not walker.near_obstacle(point):
			push_error("[town] 게시판 또는 수국 화단 통과 " + str(point))
			failed = true
	for x: float in [185.7,186.,186.5,187.,187.3]:
		var previous := walker.height_at(Vector2(x,-70.8))
		for i in range(85):
			var at := Vector2(x,-70.85-.05*i)
			var h := walker.height_at(at)
			if walker.near_obstacle(at) or not is_finite(h) or absf(h-previous)>.035:
				push_error("[town] 첫 골목 경사로 막힘 또는 단차 " + str(at)+" "+str(previous)+" → "+str(h))
				failed = true
				break
			previous = h
		if absf(previous-4.55)>.05:
			push_error("[town] 첫 골목 윗면 높이 오류 "+str(x)+" "+str(previous))
			failed = true
	walker.foot_y = saved
	if not failed:
		print("[town] 게시판·수국 화단 경계와 경사로 1.6 m 폭 검사 통과")

func check_rail_lane() -> void:
	if absf(town.walker.foot_y-12.81)>.05 or town.walker.eye.z> -104.:
		push_error("[town] 선로 샛골목 위쪽 길 미도달")
		failed = true
	var last := 6.08
	var count := 0
	var inner := 0
	for i in range(193):
		var at := Vector2(210.38,-85.50).lerp(Vector2(205.72,-104.10),i/192.)
		var h := town.walker.height_at(at)
		# N257의 긴 두 단 바로 위 여섯 단만 22.5cm. 보행 지도는 cm 단위다.
		var t := at.distance_to(Vector2(210.38,-85.50))
		var inside := t>=8.04 and t<=9.48
		var rise := h-last
		if inside and rise>.12:
			inner+=1
		var invalid := absf(rise-.225)>.006 if inside and rise>.12 else rise>.205
		if not is_finite(h) or invalid or rise< -.05:
			push_error("[town] 샛골목 단차 오류 "+str(at))
			failed = true
			break
		if h-last>.12:
			count+=1
		last = h
	if count!=36 or inner!=6:
		push_error("[town] 샛골목 단 수 오류 "+str(count)+" 안쪽 "+str(inner))
		failed = true

func check_press() -> void:
	var press := town.walker.press
	if not press or press.edge.size()!=14 or press.road.size()<60:
		push_error("[town] 판화 공방 굽이의 길 또는 난간 누락")
		failed = true
		return
	var path := PackedVector3Array([town.walker.eye,Vector3(196.32,0,-119.52)])
	for i in range(55,-1,-1):
		path.append(press.road[i])
	follow(path)
	if failed:
		return
	# 과수원 화단 아래 문턱을 돌아 올라와도 급한 단차에 걸리지 않아야 한다.
	for at: Vector2 in [Vector2(148.02,-103.73),Vector2(147.69,-103.59),Vector2(148.18,-103.36)]:
		if not press.blocked(at):
			push_error("[town] 과수원 모서리 화단 충돌 누락 "+str(at))
			failed = true
			return
	var corner := PackedVector3Array([town.walker.eye,Vector3(146.46,0,-104.03),
		Vector3(146.99,0,-102.84),Vector3(147.27,0,-102.2),Vector3(148.5,0,-101.8),
		Vector3(149.18,0,-102.31)])
	var previous_rise := max_rise
	max_rise = 0.
	follow(corner)
	if not failed:
		corner.reverse()
		follow(corner)
	if max_rise>.055:
		push_error("[town] 과수원 화단 옆 급격한 높이 변화 "+str(max_rise))
		failed = true
	max_rise = maxf(previous_rise,max_rise)
	if failed:
		return
	print("[town] 과수원 화단 경계·아랫집 문 앞 왕복 통과")
	# 공방에서 두 계단 사이의 과수원 입구도 순간 이동 없이 지난다.
	var flights: Array[PackedVector3Array] = []
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json"))
	for record: Dictionary in records:
		if record.lane!="LN119" or not record.has("walk"):
			continue
		var flight := PackedVector3Array()
		for xy: Array in record.walk:
			flight.append(Vector3(xy[0],0,-xy[1]))
		flight.reverse()
		flights.append(flight)
	if flights.size()!=2:
		push_error("[town] 과수원 계단 구간 누락")
		failed = true
		return
	if flights[0][0].z<flights[1][0].z:
		flights.reverse()
	var climb := PackedVector3Array([town.walker.eye,Vector3(146.0,0,-103.79)])
	climb.append_array(flights[0])
	climb.append_array(PackedVector3Array([Vector3(143,0,-110.6),Vector3(142,0,-112)]))
	# 계단 중간에서 과수원 흙길로 나가 옆집 문 앞까지 내려갔다 돌아온다.
	var spur := PackedVector3Array([Vector3(142.65,0,-112.63),Vector3(149.44,0,-118.96),
		Vector3(149.78,0,-119.39),Vector3(150.28,0,-119.57)])
	climb.append_array(spur)
	spur.reverse()
	climb.append_array(spur)
	# 학교 비탈 나무도 같은 충돌 목록을 쓴다. 과수원은 실제 심은 위치별로 확인한다.
	var orchard: Array = []
	for record: Dictionary in records:
		if record.lane=="orchard_path":
			orchard.append_array(record.trunks)
	if orchard.is_empty():
		push_error("[town] 과수원 샛길 식재 기록 누락")
		failed = true
		return
	orchard.append_array(town.walker.hill.orchard_trail.LEMONS)
	for tree: Array in orchard:
		var root := Vector2(tree[0],-tree[1])
		if not town.walker.hill.farm_trees.has(root):
			push_error("[town] 과수원 샛길 나무 누락 "+str(root))
			failed = true
			return
	for trunk: Vector2 in town.walker.hill.farm_trees:
		if not town.walker.hill.blocked(trunk,town.walker.height_at(trunk)):
			push_error("[town] 과수원 샛길의 줄기 충돌 누락")
			failed = true
			return
	climb.append_array(flights[1])
	# 계단 끝에서 덩굴 둑 밑을 돌아 일곱 단 위의 갈림길까지 오른다.
	climb.append_array(PackedVector3Array([Vector3(124.45,0,-132.4),Vector3(125.2,0,-133.3),
		Vector3(126.5,0,-134.45),Vector3(127.85,0,-135.75),Vector3(127.85,0,-136.0),Vector3(126.85,0,-138.05),Vector3(126.35,0,-138.75)]))
	follow(climb)
	if failed:
		return
	if town.walker.foot_y<41.0 or not town.walker.hill.blocked(Vector2(143.95,-111.41),27.18):
		push_error("[town] 과수원 정상 높이 또는 판매대 경계 오류")
		failed = true
		return
	# 가운데만 통과해도 옆에 틈이나 튀어나온 단이 있을 수 있어 참의 높이와 양쪽 난간 안쪽 1.25 m를 확인한다.
	# 층계참 9×9곳과, 오르내리는 두 돌계단의 단마다 가운데와 양옆을 잰다. 자리와 높이는 굽기와 같은 BankFork.json에서 온다.
	var fork: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/BankFork.json"))
	var spots: Array[Vector3] = []
	for ix in 9:
		for iz in 9:
			spots.append(Vector3(125.72+ix*.155,fork.landing_level,-138.12-iz*.125))
	for key: String in ["lower","upper"]:
		var row: Dictionary = fork[key]
		var foot := Vector2(row.foot[0],row.foot[1])
		var rise := Vector2(row.top[0],row.top[1])-foot
		var side := Vector2(rise.y,-rise.x).normalized()
		for i in int(row.count):
			for d: float in [-.5,0.,.5]:
				var p: Vector2 = foot+rise*(i+.5)/float(row.count)+side*d
				spots.append(Vector3(p.x,lerpf(row.foot[2],row.top[2],(i+1.)/row.count),-p.y))
	for spot in spots:
		var at := Vector2(spot.x,spot.z)
		var floor_y := town.walker.height_at(at)
		if not is_finite(floor_y) or absf(floor_y-spot.y)>.011 or town.walker.hill.blocked(at,floor_y):
			push_error("[town] 덩굴 둑 갈림길 단차·통행 폭 오류 "+str(spot)+" "+str(floor_y))
			failed = true
			return
	print("[town] 덩굴 둑 갈림길 층계참과 두 돌계단 ",spots.size(),"곳 높이·통행 폭 통과")
	# 네 갈래의 단차를 동서로 건넌 뒤 북쪽 세 계단을 연속해서 오른다.
	var ridge := PackedVector3Array([town.walker.eye,Vector3(126.85,0,-138.05),Vector3(127.85,0,-136.0),
		Vector3(128.4,0,-135.75),Vector3(129.8,0,-136.35),Vector3(131.4,0,-137.4),Vector3(129.8,0,-136.35),
		Vector3(128.4,0,-135.75),Vector3(127.85,0,-136.0),Vector3(126.85,0,-138.05),Vector3(126.35,0,-138.75)])
	var west := PackedVector3Array()
	for record: Dictionary in records:
		if record.lane=="LN071":
			for xy: Array in record.route:
				west.append(Vector3(xy[0],0,-xy[1]))
	if west.is_empty() or west[0].x>104.:
		push_error("[town] 서쪽 고갯길 연결 누락")
		failed = true
		return
	west.reverse()
	ridge.append_array(west)
	var downhill := PackedVector3Array([Vector3(104,0,-126.65),Vector3(103.21,0,-126.64),
		Vector3(101.6,0,-126.1),Vector3(103.21,0,-126.64),Vector3(104,0,-126.65)])
	for record: Dictionary in records:
		if record.lane=="LN136" and record.has("return_path"):
			for i in range(record.walk.size()-1,-1,-1):
				var xy: Array = record.walk[i]
				downhill.append(Vector3(xy[0],0,-xy[1]))
			for xy: Array in record.return_path:
				downhill.append(Vector3(xy[0],0,-xy[1]))
	if downhill[-1].distance_to(Vector3(145.09,0,-104.61))>.05:
		push_error("[town] 서쪽 계단 아래 공방 순환길 누락")
		failed = true
		return
	var turn := PackedVector3Array([Vector3(104,0,-126.65),Vector3(103.21,0,-126.64),
		Vector3(101.6,0,-126.1),Vector3(99.43,0,-125.22),
		Vector3(92.54,0,-122.15),Vector3(90.07,0,-121.7),Vector3(88.37,0,-122.7),
		Vector3(86.12,0,-125.41),Vector3(84.4,0,-126.42)])
	ridge.append_array(turn)
	turn.reverse()
	ridge.append_array(turn)
	ridge.append_array(downhill)
	downhill.reverse()
	ridge.append_array(downhill)
	west.reverse()
	ridge.append_array(west)
	ridge.append(Vector3(126.35,0,-138.75))
	# B2333 두 단을 밟고 참에서 오른쪽으로 돌아 실제 문 앞까지 간다.
	var porch := town.walker.ridge_porch
	var doorstep := PackedVector3Array()
	for pt: Vector3 in [Vector3(.03,-.201,1.297),Vector3(.03,.019,1.03),
			Vector3(.04,.027,.62),Vector3(.91,.027,.52)]:
		var at := porch.transform*pt
		var h := town.walker.height_at(Vector2(at.x,at.z))
		if not is_finite(h) or absf(at.y-h)>.006:
			push_error("[town] 나팔꽃집 계단과 참의 높이 불일치 "+str(at))
			failed = true
			return
		doorstep.append(at)
	for obstacle: Vector3 in [porch.transform*Vector3(1.99,0,.352),Vector3(126.9,49.3,-157.6)]:
		if is_finite(town.walker.height_at(Vector2(obstacle.x,obstacle.z))):
			push_error("[town] 나팔꽃집 화분 경계 누락")
			failed = true
			return
	for record: Dictionary in records:
		if record.lane=="LN134" and record.has("route"):
			for xy: Array in record.route:
				ridge.append(Vector3(xy[0],0,-xy[1]))
				if absf(xy[1]-161.42)<.05:
					var lane := ridge[-1]
					ridge.append_array(doorstep)
					doorstep.reverse()
					ridge.append_array(doorstep)
					ridge.append(lane)
	follow(ridge)
	if failed:
		return
	if town.walker.foot_y<55.0:
		push_error("[town] 고갯마루 윗길 높이 오류")
		failed = true
		return
	ridge.reverse()
	follow(ridge)
	if failed:
		return
	print("[town] 서쪽 91단·돌담 옆 10단·판화 공방 순환길 통과")
	print("[town] 고갯마루 네 갈래·LN071 서쪽 끝·LN134 정상 왕복 통과")
	climb.reverse()
	follow(climb)
	if failed:
		return
	print("[town] 공방부터 과수원 샛길·현관과 계단 정상까지 왕복 통과")
	if not press.blocked(Vector2(137.05,-100.6)) or press.blocked(Vector2(137.4,-102.35)):
		push_error("[town] 염색 공방 쪽 난간 시작점 또는 통로 확인")
		failed = true
		return
	for foot: Vector3 in press.edge:
		var ground := town.walker.height_at(Vector2(foot.x,foot.z))
		if not is_finite(ground) or absf(ground-foot.y)>.025:
			push_error("[town] 공방 난간 기둥 접지 확인 "+str(foot))
			failed = true
			return
	for i in range(1,press.edge.size()):
		var mid := press.edge[i-1].lerp(press.edge[i],.5)
		if not press.blocked(Vector2(mid.x,mid.z)):
			push_error("[town] 공방 앞 난간 충돌 누락")
			failed = true
	for base: Vector3 in [HarePress.POLE,HarePress.BOOTH]:
		if not press.blocked(Vector2(base.x,base.z)):
			push_error("[town] 굽이의 철탑·설비 경계 누락")
			failed = true
	if not press.blocked(Vector2(press.box_at.x,press.box_at.z)):
		push_error("[town] 호스함 충돌 누락")
		failed = true
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 목욕탕에서 판화 공방·수로 굽이 왕복과 난간·호스함 경계 통과")

func check_coffee_slope() -> void:
	var shop := preload("res://world/districts/harbor/Coffee.gd")
	var gate := shop.BASE+shop.FRAME*Vector3(-.67,1.063,-.543)
	if not town.walker.hill.blocked(Vector2(gate.x,gate.z),gate.y):
		push_error("[town] 찻집 아래 뒷마당 쪽문 누락")
		failed = true
		return
	var apron := shop.BASE+shop.FRAME*Vector3(-.67,1.072,-.16)
	if not is_equal_approx(town.walker.height_at(Vector2(apron.x,apron.z)),apron.y):
		push_error("[town] 찻집 쪽문 디딤돌 높이 확인")
		failed = true
		return
	lookout_round_trip(PackedVector3Array([apron+shop.FRONT*1.28,apron]))
	if failed:
		return
	for shift: float in [0.,.31,.62]:
		var path := PackedVector3Array()
		for x: float in [15.,13.2,10.5,8.28,5.3,4.37,3.2,.1,-.66,-2.2]:
			path.append(shop.BASE+shop.FRAME*Vector3(x,0,.67+shift))
		lookout_round_trip(path)
		if failed:
			return
	print("[town] 찻집 위 돌화단부터 진열창과 쪽문까지 세 줄 왕복 통과")

func check_boat_window() -> void:
	var shop := preload("res://world/districts/harbor/BoatWindow.gd")
	for shift: float in [-.21,0.,.21]:
		var line := PackedVector3Array()
		for p: Vector2 in [Vector2(6.74+shift,2.72),Vector2(6.74+shift,.79),Vector2(8.86,.79),
				Vector2(6.74,.79),Vector2(5.69,1.29),Vector2(4.12,1.29),Vector2(3.57,2.63)]:
			line.append(shop.ROOT+shop.FRAME*Vector3(p.x,0,p.y))
		lookout_round_trip(line)
		if failed:
			return
	for i in 3:
		var p := shop.ROOT+shop.FRAME*Vector3(6.74,shop.RISE*(i+1),shop.START+shop.RUN*(i+.5))
		if not is_equal_approx(town.walker.height_at(Vector2(p.x,p.z)),p.y):
			push_error("[town] 모형 가게 디딤판 높이 확인")
			failed = true
			return
	var porch := PackedVector3Array()
	for p: Vector2 in [Vector2(4.12,1.29),Vector2(3.,.82),Vector2(1.,.76),Vector2(.02,.687),Vector2(-.46,.63)]:
		porch.append(shop.ROOT+shop.FRAME*Vector3(p.x,0,p.y))
	lookout_round_trip(porch)
	if failed:
		return
	for end: Vector2 in [Vector2(5.22,-72.07),Vector2(8.12,-75.46)]:
		if not town.walker.hill.blocked(end,shop.ROOT.y):
			push_error("[town] 모형 가게 옆 철책 누락")
			failed = true
			return
	print("[town] 모형 가게 계단 세 단·진열창·아랫길 세 줄과 꽃마당 왕복 통과")

func check_lemon_bend() -> void:
	for p: Vector3 in HareHill.LemonBend.TREES:
		if not town.walker.hill.blocked(Vector2(p.x,p.z),p.y):
			push_error("[town] 레몬 전망터 나무 충돌 누락")
			failed = true
			return
	for shift: float in [0.,-.105,.105]:
		var route := PackedVector3Array([Vector3(-8.06,0,-52.17),Vector3(-7.18,0,-52.11+shift),
			Vector3(-5.6,0,-52.11+shift),Vector3(-4.55+shift,0,-52.11),Vector3(-4.85+shift,0,-48.53),Vector3(-4.85+shift,0,-46.47),Vector3(-4.06,0,-46.47)])
		lookout_round_trip(route.duplicate())
		if failed:
			return
		if shift==0.:
			follow(route)
			if failed:
				return
			var bend := HareHill.LemonBend
			town.toggle_seat()
			for tick in 60:
				town._physics_process(1./60.)
			if not town.sitting or town.camera.position.distance_to(bend.REST)>.01 or not town.walker.near_obstacle(Vector2(bend.SEAT.x,bend.SEAT.z)):
				push_error("[town] 레몬 전망터 의자 접근과 착석 확인")
				failed = true
				return
			town.toggle_seat()
			for tick in 60:
				town._physics_process(1./60.)
			route.reverse()
			follow(route)
			if town.sitting or failed:
				push_error("[town] 레몬 전망터에서 계단 복귀 확인")
				failed = true
				return
	print("[town] 피아노 골목 굽이에서 레몬 전망터까지 세 줄 왕복과 의자 착석·복귀 통과")

func check_piano_foot() -> void:
	var foot := HareHill.PianoFoot
	var walk := town.walker
	for p: Vector2 in [Vector2(-3.63,-33.2),Vector2(-3.55,-36.76),Vector2(-9.,-33.89)]:
		if not walk.hill.blocked(p,2.9):
			push_error("[town] 피아노 교실 옆 화단과 화분대 경계 누락 %s"%p)
			failed = true
			return
	var door := foot.START+foot.FRAME*Vector3(foot.DOOR,0,.56)
	for i in 18:
		var p := foot.channel(26.25+i*.5)
		if absf(walk.height_at(Vector2(p.x,p.z))-p.y)>.003:
			push_error("[town] 교실 측구 덮개와 보행면 높이 확인 %s"%p)
			failed = true
			return
	for x: float in [-9.44,-8.,-7.1,-6.54,-5.45]:
		var h := walk.height_at(Vector2(x,-lerpf(29.64,30.127,(x+10.26)/5.88)))
		if absf(h-2.794)>.015:
			push_error("[town] 공원 쪽 포장 이음새 단차 확인 %s"%x)
			failed = true
			return
	lookout_round_trip(PackedVector3Array([Vector3(-5.4,0,-24.5),Vector3(-5.64,0,-29.15),door]))
	if not failed:
		lookout_round_trip(PackedVector3Array([foot.channel(26.38),foot.channel(34.56),Vector3(-6.23,0,-34.45)]))
	if not failed:
		print("[town] 공원에서 나무집 문턱과 피아노 교실 측구까지 왕복·화분대 경계 통과")

func check_park_approach() -> void:
	var street := town.get_node("WestAvenue") as WestAvenue
	var walk := town.walker
	if street.park_covers.size()<30 or street.park_branch.size()<14:
		push_error("[town] 공원 앞 삼거리 배수로와 지선 확인")
		failed = true
		return
	for post: Vector3 in WestAvenue.PARK_POSTS:
		var p := Vector2(post.x,post.z)
		walk.foot_y = walk.height_at(p)
		if not is_finite(walk.foot_y) or absf(walk.foot_y-post.y)>.045 or not walk.near_obstacle(p):
			push_error("[town] 공원 앞 전봇대 접지와 경계 확인 %s"%post)
			failed = true
			return
	for cover in street.park_covers:
		var h := walk.height_at(Vector2(cover.x,cover.z))
		if not is_finite(h) or absf(h-cover.y)>.045:
			push_error("[town] 공원 앞 배수로 단차 %s, 보행 높이 %.3f"%[cover,h])
			failed = true
			return
	for dx: float in [-.58,0.,.58]:
		var x := -4.24+dx
		var last := walk.height_at(Vector2(x,-15.06))
		for i in range(1,24):
			var h := walk.height_at(Vector2(x,-15.06-.1*i))
			if not is_finite(h) or absf(h-last)>.036:
				push_error("[town] 공원 진입부 높이 변화 %.3f"%absf(h-last))
				failed = true
				return
			last = h
		lookout_round_trip(PackedVector3Array([Vector3(x,0,-13.),Vector3(x,0,-17.3),
			Vector3(WestAvenue.PARK_X+dx,0,-23.8),Vector3(-5.6+dx,0,-28.4)]))
		if failed:
			return
	lookout_round_trip(street.park_branch.duplicate())
	const Path := preload("res://world/districts/west/ParkWalk.gd")
	for at: Vector3 in [Path.TAP,Path.MOUTH+Path.ROAD*3.5,Path.MOUTH+Path.SIDE*2.78-Path.ROAD*3.]:
		if not walk.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] 공원 서문 경계 누락 %s"%at)
			failed = true
			return
	for offset: float in [-.42,0.,.42]:
		var path := PackedVector3Array([street.park_branch[-6]+Path.SIDE*offset])
		for i in Path.WALK.size():
			var p: Vector3 = Path.WALK[i]
			var prev: Vector3 = Path.WALK[maxi(0,i-1)]
			var next: Vector3 = Path.WALK[mini(i+1,Path.WALK.size()-1)]
			var q := p+(next-prev).cross(Vector3.UP).normalized()*offset
			var h := walk.height_at(Vector2(q.x,q.z))
			if not is_finite(h) or absf(h-p.y)>.06:
				push_error("[town] 공원 산책길 포장 높이 확인 %s"%q)
				failed = true
				return
			path.append(q)
		lookout_round_trip(path)
		if failed:
			return
	print("[town] 공원 서문부터 수돗가와 벤치까지 세 줄 왕복 통과")
	lookout_round_trip(PackedVector3Array([Vector3(10,0,-21.24),Vector3(-10.92,0,-21.4),
		Vector3(-11.56,0,-23.73),Vector3(-22.88,0,-28.99)]))
	if not failed:
		print("[town] 공원 횡단보도 세 줄과 두 갈래 길 왕복·전봇대·배수로 통과")

func check_west_rise() -> void:
	var rise := town.walker.west_rise
	var count := 0
	for run: Dictionary in rise.runs:
		count += int(run.steps)
	if count!=50 or rise.line.size()!=96:
		push_error("[town] LN061 50단 원자료 확인 필요")
		failed = true
		return
	for house: Array in rise.HOUSES:
		if not town.walker.near_obstacle(Vector2(house[0],-float(house[1]))):
			push_error("[town] 서쪽 주택 경계 누락")
			failed = true
			return
	for run: Dictionary in rise.runs:
		for i in int(run.steps):
			var t: float = (run.edges_t[i]+run.edges_t[i+1])*.5
			var expected := lerpf(run.z[0],run.z[1],float(i)/run.steps)
			if run.t[0]==0:
				t = (rise.lip(i)+rise.lip(i-1))*.5
				expected = rise.TOP.y-.184*i
			var step := rise.at_distance(t)
			var actual := town.walker.height_at(Vector2(step.x,step.z))
			if not is_finite(actual) or absf(actual-expected)>.01:
				push_error("[town] LN061 디딤판 %.2fm 높이 %.3f / %.3f"%[t,actual,expected])
				failed = true
				return
	for offset: float in [0.,-.23,.23]:
		var route := PackedVector3Array()
		for i in rise.APPROACH.size():
			var p: Vector3 = rise.APPROACH[i]
			var q: Vector3 = rise.APPROACH[mini(i+1,rise.APPROACH.size()-1)]
			var prev: Vector3 = rise.APPROACH[maxi(0,i-1)]
			route.append(p+(q-prev).cross(Vector3.UP).normalized()*offset)
		for i in range(rise.line.size()-4,-1,-1):
			var side := (rise.line[maxi(i-1,0)]-rise.line[i+1]).cross(Vector3.UP).normalized()
			route.append(rise.line[i]+side*offset)
		route.append(rise.TOP+rise.FORWARD*.45+rise.RIGHT*offset)
		for p in route:
			if not is_finite(town.walker.height_at(Vector2(p.x,p.z))):
				push_error("[town] LN061 보행면 누락 %s"%p)
				failed = true
				return
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 공원 서쪽 굽이에서 LN061 50단 끝까지 세 줄 왕복 통과")

func check_rail_shade() -> void:
	const Shade := preload("res://world/districts/west/RailShade.gd")
	var walker := town.walker
	walker.foot_y = Shade.CENTER.y
	if walker.park_edge.size()!=61 or Shade.PATH.size()!=20:
		push_error("[town] 공원 남쪽 선로 경계·산책길 확인")
		failed = true
		return
	for i in range(1,walker.park_edge.size()):
		var mid := walker.park_edge[i-1].lerp(walker.park_edge[i],.5)
		if not walker.near_obstacle(mid):
			push_error("[town] 선로 철망 경계 누락 %s"%mid)
			failed = true
			return
	for offset: Vector2 in Shade.ANCHORS+[Vector2.ZERO]:
		var p := Shade.CENTER+Shade.SIDE*offset.x+Shade.FACE*offset.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 그늘막 기둥 또는 벤치 충돌 누락 %s"%p)
			failed = true
			return
	var shed := walker.park_cycles
	if not shed or shed.bike_edges.size()!=8:
		push_error("[town] B2317 지붕과 자전거 확인")
		failed = true
		return
	for q: Vector2 in shed.POSTS+Array(shed.bike_edges):
		var foot := shed.to_global(Vector3(q.x,0,q.y))
		if not walker.near_obstacle(Vector2(foot.x,foot.z)):
			push_error("[town] 보관소 경계 누락 %s"%foot)
			failed = true
			return
	for delta: float in [0.,-.32,.32]:
		var route := PackedVector3Array()
		for i in Shade.PATH.size():
			var prev: Vector2 = Shade.PATH[maxi(0,i-1)]
			var next: Vector2 = Shade.PATH[mini(i+1,Shade.PATH.size()-1)]
			var p: Vector2 = Shade.PATH[i]+prev.direction_to(next).orthogonal()*delta
			route.append(Vector3(p.x,0,p.y))
		for q: Vector2 in shed.WALK:
			route.append(shed.to_global(Vector3(q.x+delta,0,q.y)))
		route.append(Vector3(53.51+delta,0,-16.39))
		route.append(Vector3(53.51+delta,0,-22.))
		lookout_round_trip(route)
		if failed:
			return
	var at: Vector2 = Shade.PATH[6]
	walker.reset()
	walker.foot_y = walker.height_at(at)
	walker.eye = Vector3(at.x,walker.foot_y+walker.EYE,at.y)
	var branch := PackedVector3Array([walker.eye,Shade.CENTER+Shade.FACE*.91])
	follow(branch)
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Shade.REST or town.rest_view!=Shade.VIEW:
		push_error("[town] 공원 남쪽 열차 벤치 착석 확인")
		failed = true
		return
	town.toggle_seat()
	branch.reverse()
	follow(branch)
	if not failed:
		print("[town] 수돗가부터 선로·자전거 보관소·상점길까지 세 줄 왕복과 철망·그늘막 착석 통과")

func check_chime_lane() -> void:
	const Lane := preload("res://world/districts/west/ChimeLane.gd")
	var walk := town.walker
	for post: Vector2 in Lane.PILLARS:
		if not walk.near_obstacle(post):
			push_error("[town] 진열대 지붕 기둥 누락")
			failed = true
			return
	if not walk.rail_yards or walk.rail_yards.zones.size()!=4:
		push_error("[town] 철길 앞 주택 네 면 확인")
		failed = true
		return
	for i in 4:
		var local := Vector3(1.6,0,.47)
		var edge: Vector3 = walk.rail_yards.zones[i].affine_inverse()*local
		if not walk.near_obstacle(Vector2(edge.x,edge.z)):
			push_error("[town] 철길 화분 진입 %s"%edge)
			failed = true
			return
	for p in [Vector2(22.,-6.),Vector2(25.,-7.1),Vector2(31.,-11.12),Vector2(19.,3.1)]:
		if not walk.near_obstacle(p):
			push_error("[town] 풍경 가게 선반과 화단 경계 확인 %s"%p)
			failed = true
			return
	for offset: float in [0.,-.31,.31]:
		var path := PackedVector3Array()
		for q: Vector2 in Lane.PARK:
			path.append(Vector3(q.x,0,q.y+offset))
		for i in Lane.LANE.size():
			var prev: Vector3 = Lane.LANE[maxi(i-1,0)]
			var next: Vector3 = Lane.LANE[mini(i+1,Lane.LANE.size()-1)]
			var p: Vector3 = Lane.LANE[i]+(next-prev).cross(Vector3.UP).normalized()*offset
			path.append(p)
		path.append(Vector3(28.68+offset,0,-12.84))
		for end: Vector3 in [Lane.LANE[0],Lane.ROAD]:
			var axis := Lane.ALONG if end==Lane.LANE[0] else Vector3.BACK
			var rise := .154 if end==Lane.LANE[0] else .178
			for i in 3:
				var p := end-axis*(.17+i*.34)+axis.cross(Vector3.UP)*offset
				var h := walk.height_at(Vector2(p.x,p.z))
				if not is_finite(h) or absf(h-end.y+rise*i)>.01:
					push_error("[town] 풍경 가게 계단 디딤 높이 확인 %s"%p)
					failed = true
					return
		lookout_round_trip(path)
		if failed:
			return
	print("[town] 공원과 LN010 사이 풍경 가게 골목 양쪽 세 단과 굽이 세 줄 왕복 통과")

func check_park_stop() -> void:
	const Stop := preload("res://world/districts/west/ParkStop.gd")
	var walker := town.walker
	for q: Vector3 in [Stop.BENCH,Stop.POLE,Vector3(21.48,0,-15.52),Vector3(34.16,0,-15.74)]:
		if not walker.near_obstacle(Vector2(q.x,q.z)):
			push_error("[town] 서쪽 정류장과 나무 경계 누락 %s"%q)
			failed = true
			return
	lookout_round_trip(PackedVector3Array([Vector3(16.,0,-23.75),Vector3(22.,0,-23.75),Vector3(32.56,0,-23.95)]))
	if failed:
		return
	for delta: float in [0.,-.55,.55]:
		var x := 28.68+delta
		lookout_round_trip(PackedVector3Array([Vector3(x,0,-12.31),Vector3(x,0,-17.55),Vector3(x,0,-21.)]))
		if failed:
			return
		for i in 11:
			var h := walker.height_at(Vector2(x,-14.26-i*.273))
			if not is_finite(h) or absf(h-lerpf(Stop.HIGH,Stop.LOW,.1*i))>.005:
				push_error("[town] 서쪽 정류장 경사 높이 확인")
				failed = true
				return
	walker.reset()
	walker.foot_y = walker.height_at(Vector2(27.,-13.))
	walker.eye = Vector3(27.,walker.foot_y+walker.EYE,-13.)
	var path := PackedVector3Array([walker.eye,Vector3(26.65,0,-15.72),Stop.BENCH+Vector3.FORWARD*.93])
	follow(path)
	town.toggle_seat()
	if not town.sitting or town.rest_eye!=Stop.REST or town.rest_view!=Stop.VIEW:
		push_error("[town] 서쪽 정류장 착석 확인")
		failed = true
		return
	town.toggle_seat()
	path.reverse()
	follow(path)
	if not failed:
		print("[town] 풍경 가게 계단에서 상점길로 세 줄 왕복과 서쪽 정류장 착석 통과")

func check_stone_court() -> void:
	const Court := preload("res://world/districts/west/StoneCourt.gd")
	var walk := town.walker
	const Roof := preload("res://world/districts/station/StationPlatform.gd")
	var count := 0
	for parent in town.get_children():
		if parent is Court or parent is HareWalk.ChimeLane or parent is HareWalk.ParkCycles:
			for child in parent.get_children():
				if child is Roof and child.pieces.is_empty() and child.get_child_count()>=3:
					count += 1
	if count!=3:
		push_error("[town] 서쪽 지붕 세 곳 밑면·테두리 누락")
		failed = true
		return
	for q: Vector2 in Court.POSTS+[Vector2(34.53,-34.4),Vector2(33.38,-32.4),Vector2(35.72,-32.4)]:
		if not walk.near_obstacle(q):
			push_error("[town] 지장당과 처마 경계 누락 %s"%q)
			failed = true
			return
	for delta: float in [0.,-.37,.37]:
		var x := Court.CENTER+delta
		var path := PackedVector3Array([Vector3(28.68+delta,0,-13.1),Vector3(28.68+delta,0,-18.7),
			Vector3(33.26+delta,0,-21.88),Vector3(35.17+delta,0,-23.58),
			Vector3(35.05+delta,0,-25.55),Vector3(x,0,-27.6),Vector3(x,0,-33.19)])
		lookout_round_trip(path)
		if failed:
			return
		for j in 4:
			var h := walk.height_at(Vector2(x,-30.84-j*.4))
			if not is_finite(h) or absf(h-Court.LEVEL-Court.RISE*j)>.004:
				push_error("[town] 지장당 앞 디딤 높이 확인")
				failed = true
				return
	print("[town] 정류장부터 B2302 처마와 지장당 세 단까지 세 줄 왕복 통과")

func check_quay_rise() -> void:
	const Rise := preload("res://world/districts/west/QuayRise.gd")
	var walker := town.walker
	for delta: float in [0.,-.32,.32]:
		var x := Rise.X+delta
		var path := PackedVector3Array([Vector3(52.68+delta*.4,0,-24.2),Vector3(52.68+delta*.4,0,-27.9),Vector3(x,0,-28.9),
			Vector3(x,0,-36.55-delta),Vector3(50.74,0,-36.55-delta),
			Vector3(34.65,0,-Rise.lip(34.65)-.8-delta)])
		for run: Array in Rise.FLIGHTS:
			for i in run[2]:
				var n: float = run[0]+(i+.5)*run[1]
				var y: float = Rise.BASE+(run[3]+i+1)*Rise.RISE
				var h := walker.height_at(Vector2(x,-n))
				if not is_finite(h) or absf(h-y)>.002:
					push_error("[town] 돌계단 높이 확인 %s"%Vector3(x,y,-n))
					failed = true
					return
				for side: float in [-1.,1.]:
					if not walker.hill.blocked(Vector2(Rise.X+side*Rise.HALF,-n),y):
						push_error("[town] 돌계단 옆 막힘 확인 %s"%Vector3(x,y,-n))
						failed = true
						return
		lookout_round_trip(path)
		if failed:
			return
	for x: float in [50.74,48.1,42.83,35.2,34.04]:
		if not walker.hill.blocked(Vector2(x,-Rise.lip(x)),Rise.TOP):
			push_error("[town] 지장당 윗길 바깥 난간 누락 %s"%x)
			failed = true
			return
	print("[town] 흰 3층집 옆 돌계단 30단과 지장당 위 굽이 세 줄 왕복 통과")

func check_music_window() -> void:
	const Music := preload("res://world/districts/west/MusicWindow.gd")
	var shop: Music
	for node in town.get_children():
		if node is Music:
			shop = node
			break
	if not shop or shop.white_keys!=52 or shop.black_keys!=36:
		push_error("[town] 악기점 진열창 건반 수 확인")
		failed = true
		return
	var walk := town.walker
	for x: float in [1.85,3.3,5.66,6.88,10.54]:
		var p := shop.to_global(Vector3(x,0,.992))
		if not walk.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 악기점 진열창 충돌 누락 %s"%p)
			failed = true
			return
	for d: float in [-.237,0.,.237]:
		var route := PackedVector3Array()
		for p: Vector2 in [Vector2(14.15,3.76+d),Vector2(11.91,2.03+d),Vector2(11.49,1.54+d),Vector2(10.86,1.48+d),Vector2(4.5+d,1.48+d),
				Vector2(4.5+d,.82),Vector2(4.5+d,1.48+d),Vector2(1.77,1.48+d),
				Vector2(3.22+d,1.48+d),Vector2(3.22+d,3.19)]:
			route.append(shop.to_global(Vector3(p.x,0,p.y)))
		lookout_round_trip(route)
		if failed:
			return
		var approach := PackedVector3Array([Vector3(53.22+d,0,-8.56),Vector3(52.97+d,0,-11.36),
			Vector3(53.51+d,0,-16.39),Vector3(50.31,0,-17.55+d),Vector3(48.72,0,-17.37+d)])
		for u: float in [.29,.77,1.62,3.64]:
			approach.append(shop.to_global(Vector3(u,0,1.393+d)))
		lookout_round_trip(approach)
		if failed:
			return
		for j in 3:
			var p := shop.to_global(Vector3(4.37+d,0,1.69+.33*j))
			var h := walk.height_at(Vector2(p.x,p.z))
			if not is_finite(h) or absf(h-Music.START.y+Music.RISE*j)>.003:
				push_error("[town] 악기점 앞 돌계단 높이 확인")
				failed = true
				return
	print("[town] 악기점 건반 88개와 두 진열창·출입문·단차 세 줄 왕복 통과")

func check_station_cases() -> void:
	var row := town.get_node_or_null("NorthRow") as Node3D
	if not row:
		push_error("[town] 역 북쪽 점포 누락")
		failed = true
		return
	var diner := town.get_node("StationRowB2315") as Node3D
	for x: float in [1.75,4.1,5.94]:
		var near := diner.to_global(Vector3(x,0,1.61))
		var front := diner.to_global(Vector3(x,0,1.09))
		var height := town.walker.height_at(Vector2(near.x,near.z))
		town.walker.foot_y = height
		if not is_finite(height) or absf(height-near.y)>.18 or not town.walker.near_obstacle(Vector2(front.x,front.z)):
			push_error("[town] N359 식당 경계 또는 발 높이 오류 "+str(near)+" y="+str(height))
			failed = true
			return
		lookout_round_trip(PackedVector3Array([diner.to_global(Vector3(x,0,3.0)),near]))
		if failed:
			return
	# N357에서 N347까지 세 줄로 왕복하고 두 점포와 셔터 앞을 드나든다.
	for d: float in [-.18,0.,.18]:
		var path := PackedVector3Array([Vector3(74.,0,-25.66-d)])
		for x: float in [-21.9,-16.,-13.9,-10.,-6.,.62,8.27,9.86,12.]:
			var lane := row.to_global(Vector3(x,0,-.51+d))
			path.append(lane)
			if x< -21. or x>11.75:
				continue
			var shop := x< -12. or x==.62
			var face := (-3.26 if x< -12. else -4.50) if shop else (-5.19 if x>5. else -5.03)
			if x== -13.9:
				face = -2.94
			var at := row.to_global(Vector3(x+d,0,face+.53))
			var foot := town.walker.height_at(Vector2(at.x,at.z))
			var wall := row.to_global(Vector3(x+d,0,face))
			town.walker.foot_y = foot
			if not is_finite(foot) or absf(foot-lane.y-x*.006)>.08 or not town.walker.near_obstacle(Vector2(wall.x,wall.z)):
				push_error("[town] 역 북쪽 점포 발 높이 또는 경계 오류 "+str(at)+" y="+str(foot)+" wall="+str(town.walker.near_obstacle(Vector2(wall.x,wall.z))))
				failed = true
				return
			path.append(at)
			path.append(lane)
		path.append(Vector3(116.,0,-33.2))
		lookout_round_trip(path)
		if failed:
			return
	for x: float in [11.5,13.8,16.1]:
		var bay := PackedVector3Array()
		for z: float in [-1.,-3.,-5.,-9.,-13.3]:
			bay.append(row.to_global(Vector3(x,0,z)))
		lookout_round_trip(bay)
		if failed:
			return
	print("[town] 역 북쪽 점포·셔터와 주차장 세 줄 왕복 통과")

func check_paper_toys() -> void:
	var shop := town.get_node_or_null("StationRowB2403") as Node3D
	if not shop:
		push_error("[town] N338 장난감 가게 누락")
		failed = true
		return
	for edge: Vector2 in [Vector2(2.48,.67),Vector2(6.02,.34)]:
		var at := shop.to_global(Vector3(edge.x,0,edge.y))
		var front := shop.to_global(Vector3(edge.x,0,1.63))
		var y := town.walker.height_at(Vector2(front.x,front.z))
		town.walker.foot_y = y
		if not is_finite(y) or absf(y-front.y)>.1 or not town.walker.near_obstacle(Vector2(at.x,at.z)):
			push_error("[town] N338 셔터와 주차면 높이·충돌 오류")
			failed = true
			return
	for d: float in [-.18,0.,.18]:
		var path := PackedVector3Array([Vector3(118.,0,-36.57-d),Vector3(122.1,0,-39.12-d)])
		for x: float in [-1.,.33,2.22,4.42,6.64,8.55,9.3]:
			path.append(shop.to_global(Vector3(x,0,1.63+d)))
		path.append(Vector3(138.,0,-45.18-d))
		lookout_round_trip(path)
		if failed:
			return
	# 철망 쪽은 자전거 뒷바퀴를 따라 이어지는 보행 폭도 확인한다.
	lookout_round_trip(PackedVector3Array([Vector3(124.7,0,-35.61),Vector3(128.45,0,-36.99),Vector3(134.,0,-39.36)]))
	if failed:
		return
	print("[town] 염색집에서 N338 셔터와 주차면 앞까지 세 줄 및 자전거 옆 왕복 통과")

func check_studio_street() -> void:
	var tea := town.get_node_or_null("StationRowB2406") as Node3D
	var printer := town.get_node_or_null("StationRowB2410") as Node3D
	var mats := town.get_node_or_null("StationRowB2411") as Node3D
	if not tea or not printer or not mats:
		push_error("[town] 해협 계단 양옆 점포 누락")
		failed = true
		return
	var unit := tea.to_global(Vector3(5.76,0,.625))
	var drain := tea.to_global(Vector3(5.76,0,1.26))
	var ground := town.walker.height_at(Vector2(drain.x,drain.z))
	town.walker.foot_y = ground
	if not is_finite(ground) or absf(drain.y-ground)>.15 or not town.walker.near_obstacle(Vector2(unit.x,unit.z)):
		push_error("[town] N335 실외기 경계나 배수로 발 높이 오류")
		failed = true
		return
	lookout_round_trip(PackedVector3Array([Vector3(134.,0,-39.36),Vector3(139.,0,-41.65),Vector3(144.27,0,-44.14),Vector3(149.,0,-46.35),
		Vector3(155.,0,-49.14),Vector3(160.,0,-51.77),Vector3(165.,0,-54.32),
		Vector3(169.5,0,-56.6),Vector3(173.5,0,-59.07),Vector3(177.8,0,-61.74)]))
	if failed:
		return
	for obstacle: Vector2 in [Vector2(169.53,-54.26),Vector2(171.39,-54.89),Vector2(173.56,-56.21)]:
		town.walker.foot_y = town.walker.height_at(obstacle)
		if not is_finite(town.walker.foot_y) or not town.walker.near_obstacle(obstacle):
			push_error("[town] 사진관 맞은편 자전거 표지·철제함·그물 경계 누락 "+str(obstacle))
			failed = true
			return
	print("[town] N311 사진관 맞은편 철망 옆 왕복과 안내판·철제함·그물 충돌 통과")
	for d: float in [-.16,0.,.16]:
		var path := PackedVector3Array([Vector3(133.18,0,-43.26-d)])
		for store: Node3D in [tea,printer,mats]:
			var door := 8.48 if store==tea else (4.42 if store==printer else 2.88)
			var end := 11.77 if store==tea else (5.04 if store==printer else 13.1)
			for p: Vector2 in [Vector2(.23,1.56),Vector2(door,1.56),Vector2(door,.49),
					Vector2(door,1.56),Vector2(end,1.56)]:
				path.append(store.to_global(Vector3(p.x+d,0,p.y)))
		path.append(Vector3(165.12,0,-59.33-d))
		lookout_round_trip(path)
		if failed:
			return
	print("[town] 차 가게와 인쇄소에서 다다미 가게까지 세 문턱·사진관 앞길 세 줄 왕복 통과")

func check_tug() -> void:
	const Tug := preload("res://world/districts/harbor/Tug.gd")
	var tug := town.get_node_or_null("Districts/Tug") as Tug
	if not tug or not tug.ship.mesh:
		push_error("[town] 예인선 누락")
		failed = true
		return
	var shore := tug.water.get_shader_parameter("shore") as Texture2D
	if not shore:
		push_error("[town] 예인선 항로를 검사할 해안선 자료 누락")
		failed = true
		return
	var land := shore.get_image()
	var start := Vector2(Ferry.WEST.x,Ferry.WEST.z)
	var end := Vector2(Ferry.EAST.x,Ferry.EAST.z)
	var prev := tug.route_at(-.1)
	var heading := prev-tug.route_at(-.2)
	var closest := INF
	var bank := INF
	# 서로 주기가 달라도 두 배가 만날 수 없도록 연락선 항로 전체와 비교한다.
	for tick in range(int(Tug.PERIOD*10.)+1):
		var seconds := tick*.1
		tug.sample_time(seconds)
		var p := Vector2(tug.ship.position.x,tug.ship.position.z)
		var cell := Vector2i(roundi((p.x+2100.)*.1),roundi((2200.-p.y)*.1))
		bank = minf(bank,land.get_pixelv(cell).r*212.5)
		closest = minf(closest,p.distance_to(Geometry2D.get_closest_point_to_segment(p,start,end)))
		var delta := p-prev
		var forward := Vector2(tug.ship.basis.x.x,tug.ship.basis.x.z)
		if delta.length()<.19 or delta.length()>.58 or absf(heading.angle_to(delta))>.031 or forward.dot(delta.normalized())<.99:
			push_error("[town] 예인선 속도·회전 확인 필요 %.1f초 %s" % [seconds,delta])
			failed = true
			return
		if tick%10==0:
			var trail: PackedVector2Array = tug.water.get_shader_parameter("tug_wake")
			if trail.size()!=8 or p.distance_to(trail[0])>.01 or trail[7].distance_to(tug.route_at(seconds-11.55))>.01:
				push_error("[town] 예인선 항적 위치 불일치")
				failed = true
				return
		heading = delta
		prev = p
	tug.sample_time(Tug.START)
	if bank<32. or closest<38.:
		push_error("[town] 예인선과 안벽·연락선 항로 간격 확인 필요")
		failed = true
		return
	print("[town] 예인선 한 바퀴 운항·항적 통과, 해안 격자 최소 %.1fm, 연락선 항로 최소 %.1fm" % [bank,closest])

# 학교 쪽 돌계단은 손잡이 양쪽으로 오르내린다. 학교 옹벽과 문은 막혀 있어야 한다.
func check_school_steps() -> void:
	var walker := town.walker
	var record: Dictionary = walker.hill.school_steps
	if record.is_empty() or record.lips.size()<22:
		push_error("[town] 학교 쪽 계단 단 자료 누락")
		failed = true
		return
	for side: float in [.24,.80]:
		var path := PackedVector3Array()
		for i in range(1,record.lips.size(),3):
			var lip: Array = record.lips[i]
			var a := Vector3(lip[0],0,-lip[1])
			var c := Vector3(lip[3],0,-lip[4])
			var p := (a if a.x<c.x else c).lerp(c if a.x<c.x else a,side)
			p.y = walker.height_at(Vector2(p.x,p.z))
			if not is_finite(p.y):
				push_error("[town] 학교 쪽 계단 바닥 없음 "+str(p))
				failed = true
				return
			path.append(p)
		path.append(Vector3(281.6,walker.height_at(Vector2(281.6,-179.4)),-179.4))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			follow(path)
			if failed:
				return
			path.reverse()
	for at: Vector2 in [Vector2(281.9,-173.2),Vector2(278.95,-177.57),Vector2(277.9,-179.9)]:
		walker.foot_y = 18.4
		if not walker.near_obstacle(at):
			push_error("[town] 학교 옹벽·문 충돌 누락 "+str(at))
			failed = true
			return
	print("[town] 학교 쪽 돌계단 손잡이 양쪽 왕복과 옹벽 충돌 통과")

# 주차장에서 올라가는 타일 길. 가운데와 양쪽을 걷고 석축과 자전거는 막는다.
func check_tile_path() -> void:
	var walker := town.walker
	var path_node := town.get_node("TilePath")
	for shift: float in [-.35,0.,.35]:
		var path := PackedVector3Array()
		for i in 9:
			var t := .3+i*1.05
			var p: Vector2 = path_node.route_at(t)+path_node.route_side(t)*shift
			var y := walker.height_at(Vector2(p.x,-p.y))
			if not is_finite(y):
				push_error("[town] 타일 길 바닥 없음 "+str(p))
				failed = true
				return
			path.append(Vector3(p.x,y,-p.y))
		walker.reset()
		walker.foot_y = path[0].y
		walker.eye = path[0]+Vector3.UP*walker.EYE
		for direction in 2:
			follow(path)
			if failed:
				return
			path.reverse()
	for t: float in [3.,5.,7.]:
		var p: Vector2 = path_node.route_at(t)+path_node.route_side(t)*1.75
		walker.foot_y = walker.height_at(Vector2(path_node.route_at(t).x,-path_node.route_at(t).y))
		if not walker.near_obstacle(Vector2(p.x,-p.y)):
			push_error("[town] 타일 길 석축 충돌 누락 "+str(p))
			failed = true
			return
	print("[town] 타일 길 세 줄 왕복과 석축 충돌 통과")

# 고갯마루 비탈길(N027·N013). 난간·전봇대·쓰레기장은 막고, 두 줄 난간과 전봇대 사이와 바위 계단은 비어 있어야 한다.
func check_ridge_goods() -> void:
	var walker := town.walker
	for p: Vector3 in town.get_node("RidgeGoods").feet:
		walker.foot_y = p.y
		if not walker.near_obstacle(Vector2(p.x,p.z)):
			push_error("[town] 고갯마루 비탈길 물건 충돌 누락 "+str(p))
			failed = true
			return
	for run: Array in [[Vector2(207.2,-254.2),Vector2(210.4,-256.2),Vector2(213.2,-258.6),Vector2(215.4,-260.4),Vector2(217.8,-261.7),Vector2(219.7,-262.75),Vector2(220.8,-263.15),Vector2(222.4,-263.4),Vector2(226.,-264.6),Vector2(231.,-266.3)],[Vector2(216.6,-261.3),Vector2(216.7,-262.7),Vector2(216.3,-264.8),Vector2(214.4,-268.)]]:
		var route := PackedVector3Array()
		for at: Vector2 in run:
			route.append(Vector3(at.x,walker.height_at(at),at.y))
		lookout_round_trip(route)
		if failed:
			return
	print("[town] 고갯마루 비탈길 물건 사이 왕복 통과")
