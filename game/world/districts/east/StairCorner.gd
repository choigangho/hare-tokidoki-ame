extends "res://world/districts/east/HighStreet.gd"
## 육교 계단 발치(N290)의 물건. 지붕 기둥의 보행 표지와 길 안내판, 옆벽의 벽보, 세워 둔 자전거와 스쿠터, 접이식 칠판, 쇠 덮개, 골목 표지석.
## 자리는 N290 카메라(268.5, 73.8, 눈높이 1.87 m)에서 본 방위와 발치 높이로 구했다. 모양은 tools/mesh/street_foot.py가 만들고 글은 지어냈다.
# HighStreet.gd의 계단 동쪽 기둥
const POST := Vector2(269.93,-77.60)
var feet := PackedVector3Array()
var gear := HareStreetProps.new()
var marks := HareMarks.new(290)

func build(world: Dictionary,_village: Node3D,height: Callable) -> void:
	add_child(gear)
	marks.name = "StairMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.020
	add_child(marks)
	post_signs(height)
	for house: Dictionary in world.houses:
		if house.id=="B2495":
			corner_wall(house,height)
		elif house.id=="B2566":
			lane_mouth(house,height)
	parked(height)
	ground_iron(height)
	# 육교는 이 구역보다 뒤에 놓인다.
	stair_end.call_deferred()
	gear.finish()
	marks.finish()
	wall = Transform3D.IDENTITY

func spot(flat: Vector2,height: Callable) -> Vector3:
	return Vector3(flat.x,level(flat,height,known)+.014,flat.y)

# 돌 윗면. 덮개 폭만큼 앞뒤를 보아 높은 쪽에 맞춘다.
func on_stone(flat: Vector2,height: Callable) -> Vector3:
	var out := Vector2(-ALONG.y,ALONG.x)*.3
	var top := maxf(crown(flat-out,height,known),crown(flat+out,height,known))
	return Vector3(flat.x,top+HareSlabs.OVER,flat.y)

## 네거리에서 보이는 남서쪽을 향한다. 안내판은 표지 뒤에서 오른쪽으로 나온다.
func post_signs(height: Callable) -> void:
	var out := Vector3(-.36,0,.93).normalized()
	var turn := Basis(Vector3.UP.cross(out),Vector3.UP,out)
	var foot := spot(POST,height)
	gear.put("mouth_post_signs",Transform3D(turn,foot+out*.045-turn.x*.07))
	gear.put("mouth_way_plate",Transform3D((turn*Basis(Vector3.UP,-.10)).scaled(Vector3.ONE*.86),foot+Vector3.UP*4.22+turn.x*.13))
	gear.put("mouth_post_tape",Transform3D(turn*Basis(Vector3.UP,.25),foot))

# 계단 옆 비스듬한 벽의 벽보와 실외기
func corner_wall(house: Dictionary,height: Callable) -> void:
	face(house,1,3.36)
	gear.put("mouth_wall_notices",Transform3D(wall.basis,wall*Vector3(.14,.90,.114)))

# 남쪽 셔터의 알림 종이와 골목 어귀 표지석
func lane_mouth(house: Dictionary,height: Callable) -> void:
	var w := face(house,4,3.26)
	gear.put("mouth_closed_notice",Transform3D(wall.basis,wall*Vector3(6.35,1.42,.115)))
	var at := wall*Vector3(w-.02,0,.42)
	var foot := spot(Vector2(at.x,at.z),height)
	gear.put("mouth_stone_post",Transform3D(wall.basis*Basis(Vector3.UP,-.12),foot))
	marks.put("stain",foot,Vector3.UP,Vector2(.5,.5),.6,0.,Color("4a4438"))
	feet.append(foot)
	# 남쪽 끝 흰 돌에 하얗게 쓸린 자국(N290 H135)
	var scuff := HareSlabs.back(Vector2(.26,3.46))
	marks.put("stain",Vector3(scuff.x,0,scuff.y),Vector3.UP,Vector2(.42,.24),.4,.6,Color("8f897c"))

# 계단 앞에 세워 둔 자전거와 스쿠터(N290 H000·H315). +x가 앞이다.
# 원본의 빨간 자전거와 스쿠터는 계단 왼쪽 앞인데, 霧屋로 가는 길을 막아 셔터 앞으로 옮겼다.
func parked(height: Callable) -> void:
	for item: Array in [["mouth_bike_basket",Vector2(268.62,-77.40),2.10,"141310"],["mouth_bike_dark",Vector2(269.28,-77.98),1.86,"0f100f"],
			["bike_city",Vector2(263.78,-75.63),1.97,"b3323a"],["scooter",Vector2(264.33,-76.01),1.90,"3b3d40"]]:
		var foot := spot(item[1],height)
		gear.put(item[0],Transform3D(Basis(Vector3.UP,item[2]),foot),item[3])
		var ahead := Vector3(cos(item[2]),0,-sin(item[2]))
		for side: float in [-.45,.45]:
			feet.append(foot+ahead*side)
	# 셔터집 모퉁이의 접이식 칠판
	var out := Vector3(.50,0,.87).normalized()
	var foot := spot(Vector2(264.50,-77.95),height)
	gear.put("mouth_coffee_board",Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),foot))
	feet.append(foot)
	gear.put("mouth_sandbag",Transform3D(Basis(Vector3.UP,.5),spot(Vector2(262.74,-74.83),height)))

# 육교 난간이 끝나는 동쪽 돌기둥의 빨간 판. 자리는 Bridge.gd의 foot()과 같다.
func stair_end() -> void:
	var bridge: HareBridge = get_parent().walker.bridge
	if bridge==null:
		return
	var at := Vector3(bridge.length+HareBridge.END+.171,HareBridge.LOW+.55,HareBridge.SHIFT-HareBridge.WIDE-.095)
	var plate := HareStreetProps.new()
	add_child(plate)
	plate.put("mouth_stair_plaque",bridge.global_transform*Transform3D(Basis(Vector3.UP,PI*.5),at))
	plate.finish()

# 계단 발치의 쇠 덮개와 길 가운데 맨홀
func ground_iron(height: Callable) -> void:
	var turn := Basis(Vector3.UP,atan2(-ALONG.y,ALONG.x))
	for item: Array in [["mouth_grate_wide",0.],["mouth_grate_slim",-1.22],["mouth_grate_slim",1.22]]:
		var flat := Vector2(267.25,-78.15)+ALONG*float(item[1])
		# 바닥이 동쪽으로 오르니 덮개도 함께 기울인다. 반듯하게 두면 돌 귀가 덮개를 뚫는다.
		var west := on_stone(flat-ALONG*.5,height)
		var east := on_stone(flat+ALONG*.5,height)
		var x := (east-west).normalized()
		gear.put(item[0],Transform3D(Basis(x,turn.z.cross(x),turn.z),(west+east)*.5+Vector3.UP*.006))
	gear.put("mouth_manhole_pale",Transform3D(turn,spot(Vector2(269.73,-75.85),height)))
