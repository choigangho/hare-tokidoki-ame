extends "res://world/Town.gd"
## 마을에서 한 구역만 세운다. Live.gd 가 게임을 켜 둔 채 구역을 올리고 내릴 때 쓴다.
## 세우는 함수는 본편(Town.gd)의 것을 그대로 부르므로, 여기서 고친 모습이 본편과 같다.
## 자리(x, z)와 둘레(m), 그 둘레에 드는 조각. 조각은 Town.gd 와 같은 차례로 적는다.
## [이름, 파일, 세우는 함수, 넘길 값, 기둥 자리를 돌려주는 함수나 변수, 집 번호, 함께 다시 읽을 코드]
## 목록은 tests/areas.json 에 있다. 켜 둔 채 고쳐도 again 이 다시 읽는다.
static func listed(name: String) -> Dictionary:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/areas.json"))
	var one: Dictionary = all[name]
	one.at = Vector2(one.at[0],one.at[1])
	return one

var key := "N297"
var place: Dictionary
var village: Districts
# 조각마다 세우는 데 든 시간(ms)
var took := {}

func _ready() -> void:
	place = listed(key)
	var t := Time.get_ticks_msec()
	build_alley(true,true)
	read_world()
	t = lap("지도",t)
	village = Districts.new()
	village.name = "Districts"
	village.local_folder = ProjectSettings.globalize_path("res://generated/areas/"+key)
	village.local_at = place.at
	village.local_reach = place.reach
	if not village.build():
		push_error("[area] 잘라 둔 묶음이 없음. tools/world/cut_area.py 를 먼저 돌린다")
		return
	add_child(village)
	t = lap("땅과 집",t)
	# 비탈길 구역은 본편처럼 해협 계단 집의 윤곽과 그 둘레 풀까지 언덕이 놓는다.
	var bay_index := -1
	for house: Dictionary in world.houses:
		if house.id=="B2367" and place.get("bay",false):
			bay_index = house_polys.size()
		var shape := PackedVector2Array()
		for p: Array in house.poly:
			shape.append(Vector2(p[0],p[1]))
		house_polys.append(shape)
		walker.add_home(shape)
	walker.load_map()
	# 걷는 높이의 구역 규칙은 언덕이 있을 때만 켜진다. 언덕은 세우지 않고 규칙만 쓴다.
	if place.get("hill",false):
		# 전망길 구역은 난간과 참을 언덕(Hill.gd)이 세우므로 언덕까지 짓는다.
		build_hills(village,bay_index,false)
		walker.hill.name = "Hill"
		sea()
	else:
		walker.hill = preload("res://world/districts/hillside/Hill.gd").new()
	t = lap("걷는 높이",t)
	for part: Array in place.parts:
		raise(part)
	# 뽑아 둔 풀과 잎, 닿는 선(Sow.gd)도 본편과 같이 놓는다.
	if not HareSow.off:
		sow = HareSow.new()
		sow.name = "Sow"
		add_child(sow)
		sow.build(self)
	limit_distant_details()
	trim()
	t = Time.get_ticks_msec()
	preview = true
	toggle_look()
	lap("재질과 빛",t)

## 비탈에서는 바다가 보인다. Districts.gd 가 온 마을에서만 까는 물을 배 없이 깐다.
func sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(7400,7400)
	var channel := ShaderMaterial.new()
	channel.shader = preload("res://shaders/Channel.gdshader")
	channel.set_shader_parameter("shore",village.gray_map("channel.bin","CH12",456))
	channel.set_shader_parameter("relief",village.gray_map("relief.bin","RF12",456))
	channel.set_shader_parameter("ways",HareSwell.table())
	plane.material = channel
	var water := MeshInstance3D.new()
	water.name = "Sea"
	water.mesh = plane
	water.layers = HareCover.SEA
	water.position = Vector3(175,.25,400)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

## 언덕은 마을 끝까지 짓는다. 둘레 밖의 작은 모양은 비워 메모리를 아낀다.
func trim() -> void:
	if place.get("hill",false):
		print("[area] 비운 모양 ",preload("res://tests/Shots.gd").thin(self,[place.at] as Array[Vector2],float(place.near),.5))

## 학교 쪽 돌계단의 단. 언덕을 세우지 않는 구역에서도 본편과 같은 자료를 쓴다.
func school_steps() -> Dictionary:
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://generated/hill.json")):
		if record.lane=="LN100":
			return record
	return {}

func lap(what: String,from: int) -> int:
	took[what] = Time.get_ticks_msec()-from
	return Time.get_ticks_msec()

func raise(part: Array) -> void:
	var t := Time.get_ticks_msec()
	if part[3]=="kiriya":
		var box := Node3D.new()
		box.name = part[0]
		add_child(box)
		for house: Dictionary in world.houses:
			if house.id in ["B2491","B2492"]:
				for side: int in ([2,1,0] if house.id=="B2491" else [3,4]):
					var shop: Node3D = load(part[1]).new()
					box.add_child(shop)
					shop.stone = village.surfaces.get("Concrete034")
					shop.build(house,side)
		lap(part[0],t)
		return
	# 역 북쪽 길의 선로와 닫힌 사진관은 본편(Town.gd)에서 따로 세우므로 여기서도 같은 함수를 부른다.
	if part[3]=="rails":
		var yard := Node3D.new()
		yard.name = part[0]
		add_child(yard)
		for rail_line: Dictionary in world.rails:
			var tracks: Node3D = load(part[1]).new()
			yard.add_child(tracks)
			tracks.build(rail_line,Vector2(305,-135),village.ballast_texture())
		var gate := HareCrossing.new()
		yard.add_child(gate)
		gate.build(world,village.ballast_texture(),[village.surfaces.get("Asphalt031"),village.surface_texture("Concrete048")])
		lap(part[0],t)
		return
	# 건널목 둘레의 보도는 동서 큰길과 선로 울타리가 선 뒤라야 놓인다. "Avenue"와 "Rails" 다음에 적는다.
	if part[3]=="railwalk":
		walker.east_avenue = preload("res://world/roads/EastAvenue.gd").new()
		add_child(walker.east_avenue)
		walker.east_avenue.stone = village.surfaces.get("Concrete034")
		walker.east_avenue.build(world.roads,walker,village.surfaces.get("Asphalt031"))
		var posts := PackedVector3Array()
		for yard: Node in get_node("Rails").get_children():
			if "fence_posts" in yard and not yard.edge.is_empty():
				posts = yard.fence_posts
		var curb: Node3D = load(part[1]).new()
		curb.name = part[0]
		add_child(curb)
		curb.build(get_node("Avenue"),walker.east_avenue,posts,village.surfaces.get("Asphalt031"))
		lap(part[0],t)
		return
	if part[3]=="studio":
		for house: Dictionary in world.houses:
			if house.id==part[5]:
				var hall: Node3D = load(part[1]).new()
				hall.name = part[0]
				add_child(hall)
				hall.build(house,village.surface_texture("Wood098"),village.surface_texture("Concrete048"))
		lap(part[0],t)
		return
	# 역 북쪽 비탈길에서 본편(Town.gd)이 따로 세우는 앞면과 전선, 염색집 굽이.
	if part[3]=="slope":
		port_facades(village)
		port_houses(village)
		for upper: bool in [true,false]:
			var ledge: Node3D = load(part[1]).new()
			add_child(ledge)
			ledge.ledge(upper)
		var port_line := PowerLine.new()
		add_child(port_line)
		port_line.concrete = village.surface_texture("Concrete048")
		port_line.build(PowerLine.PORT_POSTS,PowerLine.PORT_HOMES)
		plant(ProjectSettings.globalize_path("res://assets/map/").simplify_path()+"/","kaki",Vector3(143.875,22.59,-100.875),.69)
		lap(part[0],t)
		return
	# "raise" 는 여러 채를 한꺼번에 세우는 함수라, 빈 마디 밑에 모아야 again 이 통째로 갈아 끼운다.
	var many: bool = part[2]=="raise"
	var node: Node3D = Node3D.new() if many else load(part[1]).new()
	node.name = part[0]
	add_child(node)
	var given := []
	var own := {}
	if part.size()>5:
		for house: Dictionary in world.houses:
			if house.id==part[5]:
				own = house
		if "timber" in node and not node.timber:
			node.timber = village.surface_texture("Wood098")
		if "concrete" in node and not node.concrete:
			node.concrete = village.surfaces.get("Concrete034")
	if part[0] in ["Avenue","StationGarden"]:
		node.soil = village.finish("Soil")
	if part[0]=="SeaCorner":
		node.road = village.finish("Paving")
	if part[3]=="roads":
		if part[0]=="WestAvenue":
			node.road_material = village.finish("Paving")
		given = [world.roads,walker,village.surfaces.get("Asphalt031")]
	else:
		for c: String in part[3]:
			given.append({"w":world,"r":world.roads,"v":village,"h":walker.height_at,"b":own,"k":walker,"l":walker.hill,"s":walker.hill.school_flight,"t":school_steps(),"c":walker.hill.school_curb,
				"e":walker.shop_edges,"g":walker.shop_landings,"o":village.surface_texture("Wood098"),"n":village.surface_texture("Concrete048"),
				"m":village.finish("Masonry"),"q":walker.grid_height,"p":preload("res://world/roads/PlazaHouse.gd").home()}[c])
	var beds: Variant = load(part[1]).callv("raise",[node]+given) if many else node.callv(part[2],given)
	# 역 북쪽 가게 줄은 화단 자리를 들고 있다.
	if part[0]=="NorthRow":
		beds = node.beds
	# 화단 자리를 돌려주는 조각은 본편처럼 그 자리에 심는다.
	if beds is Array and ("n" in part[3] or part[0]=="NorthRow"):
		village.plant_groups(beds)
	# 역 앞 큰길의 보도와 난간(StationWalks.gd)은 아파트의 좌표를 쓴다.
	if part[0]=="TrackGarden":
		walker.track_garden = node
	if part[0]=="TrackShops":
		walker.track_shops = node
	# 역 앞 바닷가 줄의 닫힌 가게와 전선도 본편과 같은 자리에 세운다.
	if part[0]=="ShoreRow":
		var closed: Node3D = load(part[1]).new()
		node.add_child(closed)
		closed.closed_shop(node.timber,node.typeface)
	if part[0]=="StationEdge":
		var coast_line := PowerLine.new()
		node.add_child(coast_line)
		coast_line.concrete = village.surface_texture("Concrete048")
		coast_line.build(node.POSTS,[])
	# 큰길 서쪽은 본편처럼 전봇대와 전선, 철길 쪽 철망을 함께 세운다.
	if part[0]=="WestAvenue":
		var line := PowerLine.new()
		node.add_child(line)
		line.concrete = village.surface_texture("Concrete048")
		line.build(node.PARK_POSTS,node.SHOP_HOOKS)
		node.cool_posts(line)
		var before := get_child_count()
		road_fence(node.guard.slice(0,node.split),false,true)
		road_fence(node.guard.slice(node.split),false,true)
		for fence: Node in get_children().slice(before):
			fence.reparent(node)
	if part[4]=="posts()":
		node.set_meta("feet",node.posts(walker.height_at))
	elif part[4]!="":
		node.set_meta("feet",node.get(part[4]))
	lap(part[0],t)

## 고친 조각만 내리고 다시 세운다. 재질과 빛은 그 뒤에 한 번에 다시 입힌다.
## 바닥 돌과 자동 결을 끄고 켜며 그래픽카드가 한 장에 쓰는 시간을 잰다. 순서를 뒤집어 두 번씩 잰다.
func clock() -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var sums := {}
	for turn: Array in [[0,0],[1,0],[0,1],[1,1],[1,1],[0,1],[1,0],[0,0]]:
		for mat: ShaderMaterial in fresh_look.finish.coated:
			mat.set_shader_parameter("chips_on",float(turn[0]))
			mat.set_shader_parameter("parts_on",float(turn[1]))
		for i in 20:
			await get_tree().process_frame
		var all: Array[float] = []
		for i in 90:
			await get_tree().process_frame
			all.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		all.sort()
		sums[str(turn)] = sums.get(str(turn),[])+[snappedf(all[45],.01)]
	print("[clock] [바닥 돌, 자동 결] 가운데값 ms ",sums," 창 ",get_viewport().size)
	RenderingServer.viewport_set_measure_render_time(rid,false)

func again(names: Array) -> void:
	# 다시 짓지 않고 재질 값 하나만 바꿔 앞뒤를 견준다: again set chips_on 0
	if names.size()==3 and names[0]=="set":
		for mat: ShaderMaterial in fresh_look.finish.coated:
			mat.set_shader_parameter(names[1],float(names[2]))
		return
	if "clock" in names:
		await clock()
		return
	var t := Time.get_ticks_msec()
	var fresh: GDScript = load("res://tests/Fresh.gd")
	fresh.source_code = FileAccess.get_file_as_string("res://tests/Fresh.gd")
	fresh.reload(true)
	if not fresh.read():
		return
	place = listed(key)
	toggle_look()
	# 옛 빛과 재질이 다 비워진 뒤에 새로 짓는다. 겹치면 잠깐 메모리를 곱으로 쓴다.
	for i in 4:
		await get_tree().process_frame
	ram("비운 뒤")
	HareFinish.polished.clear()
	HareFinish.windows.clear()
	HareLook.rooms.clear()
	for part: Array in place.parts:
		if part[0] in names or names.is_empty():
			var old := get_node_or_null(NodePath(part[0]))
			if old:
				remove_child(old)
				old.free()
	for part: Array in place.parts:
		if part[0] in names or names.is_empty():
			raise(part)
	limit_distant_details()
	trim()
	toggle_look()
	lap("다시 짓기",t)
	ram("지은 뒤")

func ram(when: String) -> void:
	print("[ram] %s 자원 %d 노드 %d 떨어진 노드 %d 셈 %dMB 그림 %dMB 모형 %dMB" % [when,Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576,Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576])

func _exit_tree() -> void:
	if walker.hill and not walker.hill.is_inside_tree():
		walker.hill.free()
		walker.hill = null
