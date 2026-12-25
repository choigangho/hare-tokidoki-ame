extends "res://world/districts/east/MidGoods.gd"
## 상점가 남쪽 뒷골목 어귀(N301·N306)의 물건. 가스통과 계량기, 실외기, 벽을 도는 관과 전선, 단팥집 차양과 입간판, 어귀의 자전거와 거리 깃발.
## 자리는 두 사진에 함께 보이는 여덟 곳으로 카메라를 풀어(N301 265.44, 67.83 · N306 266.85, 61.51) 벽마다 잰 값이다. 모양은 tools/mesh/street_rear*.py가 만든다. 글과 그림은 모두 지어냈다.
const BASE := 2.85
const FACE := .13
const NORTH_BAY := Vector2(10.67,.75)   # 본통 쪽 덧칸의 모서리 x, 앞면 z
const SOUTH_BAY := Vector2(7.33,.80)    # 온수기가 걸린 덧칸의 북쪽 모서리 x, 앞면 z
const POST := Vector2(264.18,-68.07)

func build_rear(world: Dictionary,height: Callable) -> void:
	add_child(gear)
	marks.name = "RearMarks"
	marks.ground = func(flat: Vector2) -> float: return level(flat,height,known)+.006
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2559":
			face(house,3,BASE)
			low()
			curb = CURB_WEST
			purple(height)
			sweet_shop(height)
		elif house.id=="B2566":
			face(house,3,BASE)
			low()
			curb = CURB_EAST
			plaster(height)
	entry(height)
	gear.finish()
	marks.finish()
	wall = Transform3D.IDENTITY

## 벽 밑은 한 단 높은 콘크리트 턱이다(BackLane.gd). 턱 위에 놓는 물건은 그만큼 올린다.
const CURB := .088
const CURB_WEST := 1.05
const CURB_EAST := .52
var curb := 0.

func ground(x: float,z: float,height: Callable) -> float:
	return super(x,z,height)+(CURB-.014 if z<FACE+curb else 0.)

## 벽에 거는 것. turn 은 벽을 등진 방향에서 돌린 각이다.
func hang(key: String,x: float,y: float,z: float,turn := 0.,size := 1.) -> void:
	gear.put(key,Transform3D(wall.basis*Basis(Vector3.UP,turn).scaled(Vector3.ONE*size),wall*Vector3(x,y,z)))

# 자줏빛 판벽: 두 덧칸 사이의 안쪽 벽과 본통 쪽 덧칸
func purple(height: Callable) -> void:
	hang("mouth_lines_west",9.,0.,FACE)
	hang("mouth_meter_doors",8.22,.62,FACE)
	hang("mouth_hood_latch",8.46,2.50,FACE)
	hang("mouth_meters_dark",7.52,1.62,FACE)
	hang("mouth_switch_boxes",9.50,1.68,FACE)
	hang("mouth_meter_smart",10.02,1.80,FACE)
	hang("mouth_box_teal",10.46,1.82,FACE)
	hang("mouth_meter_white",NORTH_BAY.x,1.93,.43,-PI*.5)
	set_down("mouth_ac_wide",7.76,.42,0.,height,[-.25,.25],Vector2(.9,.55))
	set_down("mouth_ac_narrow",8.53,.42,.015,height,[-.25,.25],Vector2(.9,.55))
	set_down("mouth_gas_four",9.57,FACE,0.,height,[])
	set_down("mouth_gas_bag",10.28,.95,0.,height,[0.],Vector2(.6,.6))
	for spot: Vector2 in [Vector2(9.30,.98),Vector2(9.80,.92)]:
		feet.append(wall*Vector3(spot.x,ground(spot.x,spot.y,height),spot.y))
	hang("mouth_ac_eave",11.00,2.895,.34)
	hang("mouth_lines_bay",NORTH_BAY.x,0.,NORTH_BAY.y)
	hang("mouth_hood_moss",11.12,2.29,NORTH_BAY.y)
	hang("mouth_hood_amber",12.14,2.31,NORTH_BAY.y)
	hang("mouth_map_notice",13.76,1.64,NORTH_BAY.y+.028)

# 온수기 덧칸과 그 남쪽의 단팥집 문 앞
func sweet_shop(height: Callable) -> void:
	hang("mouth_lines_south",SOUTH_BAY.x,0.,SOUTH_BAY.y)
	hang("mouth_water_heater",6.50,1.17,SOUTH_BAY.y,0.,.9)
	hang("mouth_ac_big",6.74,3.005,.50)
	hang("mouth_awning_worn",5.10,2.16,FACE)
	hang("mouth_flue_silver",1.72,5.22,FACE)
	set_down("mouth_chalk_stand",1.865,.93,.55,height,[-.12,.12],Vector2(.7,.7))

# 동쪽 회벽과 갈색 골함석
func plaster(height: Callable) -> void:
	hang("mouth_alarm_small",.33,2.69,FACE)
	hang("mouth_hood_white",1.20,2.46,FACE)
	hang("mouth_wall_bits",1.53,2.51,FACE)
	hang("mouth_boxes_east",4.42,0.,FACE)
	hang("mouth_town_plate",4.76,1.84,FACE)
	hang("mouth_lines_east",6.05,0.,FACE)
	hang("mouth_duct_slim",6.01,ground(6.01,.3,height)+.10,FACE)
	set_down("mouth_ac_rust",6.28,.17,0.,height,[-.25,.25],Vector2(.9,.5))

# 골목 어귀: 기둥의 보행자 표지, 세워 둔 자전거 셋, 지붕 밑 거리 깃발
func entry(height: Callable) -> void:
	var out := Vector3(.30,0,.95).normalized()
	var y: float = level(POST,height,known)
	gear.put("mouth_walk_round",Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),Vector3(POST.x,y+3.62,POST.y)))
	# 지붕 밑 거리 깃발(N301 H270). 동쪽을 본다.
	gear.put("mouth_street_banner",Transform3D(Basis(Vector3.UP,PI*.5),Vector3(262.14,BASE+4.55,-69.17)))
	# 바퀴가 바닥에 닿은 자리를 사진(N301 H270)에서 쟀다. 앞바퀴가 벽 끝 쪽을 본다.
	for item: Array in [["mouth_bike_old",Vector2(263.42,-68.33),-1.414,"2f2d2c"],["mouth_bike_draped",Vector2(262.98,-68.30),-1.182,"3a3533"],["mouth_bike_dark",Vector2(262.20,-67.80),-.832,"33353a"]]:
		var flat: Vector2 = item[1]
		y = level(flat,height,known)+.014
		var turn := Basis(Vector3.UP,item[2])
		gear.put(item[0],Transform3D(turn,Vector3(flat.x,y,flat.y)),item[3])
		for d: float in [-.5,0.,.5]:
			feet.append(Vector3(flat.x,y,flat.y)+turn*Vector3(d,0,0))
