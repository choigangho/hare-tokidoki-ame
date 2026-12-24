extends "res://world/districts/east/AvenueShops.gd"
## 참배길 건널목 앞 큰길(N182·N186·N187·N190)의 물건. 건널목과 선로 옆 기기, 모퉁이의 큰 전봇대, 흰 난간과 진입 금지 표지, 냉동식품 자판기, 세워 둔 차.
## 자리는 거리 사진 네 장의 방위를 겹쳐 구했다. 모양은 tools/mesh/street_avenue.py와 street_cars.py가 만든다. 글과 상표는 모두 지어냈다.
## 오르내리는 차단봉과 깜빡이는 경보등은 Railway.gd가 맡는다.
const RailWalk := preload("res://world/districts/east/RailWalk.gd")
# 남쪽 보도의 연석을 따라 재는 자. AvenueCorner.gd와 같은 값이다.
const KERB_AT := Vector2(310.77,121.76)
const KERB_U := Vector2(.907,.4213)
var gear: HareStreetProps
var ground: Callable

func build(_world: Dictionary,_village: Node3D,height: Callable) -> void:
	ground = height
	gear = HareStreetProps.new()
	gear.name = "AvenueGear"
	add_child(gear)
	rail_side()
	kerb_side()
	garages()
	news_lot()
	corner_yard()
	gear.finish()
	wall = Transform3D.IDENTITY

# --- 선로 옆 ---------------------------------------------------------------

func rail_side() -> void:
	var walk: Node3D = get_parent().get_node("RailWalk")
	var fence: PackedVector2Array = walk.fence
	var turn := Basis(Vector3(RailWalk.AXIS.x,0,-RailWalk.AXIS.y),Vector3.UP,Vector3(RailWalk.AXIS.y,0,RailWalk.AXIS.x))
	var put := func(key: String,t: float,back: float,lift: float,yaw := 0.) -> void:
		gear.put(key,Transform3D(turn*Basis(Vector3.UP,yaw),walk.spot(t,RailWalk.reach(fence,t)+back,lift)))
	# 건널목 동쪽: 기둥, 네 등 신호기, 제어함과 표지봉
	put.call("avenue_rail_pole",20.6,.80,.10)
	put.call("avenue_rail_signal",21.75,.72,.16,PI*.5-.12)
	put.call("avenue_relay_box",23.4,.88,.34)
	put.call("avenue_mark_post",21.35,.42,.12)
	put.call("avenue_mark_post",24.55,.46,.12)
	put.call("avenue_relay_tall",37.4,.96,.72)
	# 서쪽: 울타리에 묶은 판 둘과 안내 기둥
	put.call("avenue_danger_board",14.55,-.07,.88)
	put.call("avenue_blank_board",13.3,-.06,.82)
	put.call("avenue_notice_post",12.35,1.15,.16)
	put.call("avenue_km_post",4.4,1.35,.14)
	# 건널목 서쪽 전차선 기둥에 두른 띠와 애자. 팔은 선로를 따라 뻗는다.
	gear.put("avenue_ohl_dress",Transform3D(turn,preload("res://world/railway/Tracks.gd").EAST_MAST))
	# 차단기 기계 상자. 동북쪽 것은 반대로 돌아선다.
	var gates := RailWalk.gate_feet()
	for i in 2:
		gear.put("avenue_gate_box",Transform3D(turn*Basis(Vector3.UP,PI*i),gates[i]))

# --- 남쪽 연석 --------------------------------------------------------------

func kerb(t: float,d: float) -> Vector3:
	return ground_at(KERB_AT+KERB_U*t+Vector2(-KERB_U.y,KERB_U.x)*d,ground)

func kerb_side() -> void:
	# 난간의 관이 차도 쪽(+Z)으로 온다. 바닥 기울기를 따라 눕힌다.
	# 동쪽은 주차장 앞 두 틀, 삼층집 앞 두 틀이다(N164·N158). 이발소 계단 앞은 비워 둔다.
	for t: float in [7.05,14.2,26.9,29.07,38.95,41.12]:
		var a := kerb(t-1.08,-4.98)
		var c := kerb(t+1.08,-4.98)
		var way := (a-c).normalized()
		var side := way.cross(Vector3.UP).normalized()
		gear.put("avenue_guard",Transform3D(Basis(way,side.cross(way),side)*Basis(Vector3.UP,PI),(a+c)*.5))
		for i in 7:
			feet.append(a.lerp(c,i/6.))
	# 샛길로 들어오는 차가 읽는 진입 금지 표지. 서쪽 차도를 본다.
	var foot := kerb(7.55,-5.30)
	gear.put("avenue_no_entry",Transform3D(Basis(Vector3.UP,-1.37),foot))
	feet.append(foot)

# 汐見建築設計室의 1층. x는 동쪽 끝에서 샛길 모퉁이로, z는 길 쪽으로 잰다.
func garages() -> void:
	var w := face({"poly":[[316.8,116.2],[325.8,120.3]]},0,4.30)
	low()
	stand("avenue_van_beige",Vector3(1.75,.07,-2.75),PI*.5-.03,"ffffff",[])
	stand("mouth_delivery_bike",Vector3(3.42,.06,-1.35),-PI*.5+.12,"6a0a08",[-.6,0.,.6])
	stand("avenue_door_tree",Vector3(-.42,-.04,.42),0.)
	stand("avenue_frozen_vending",Vector3(w+.66,-.10,.0),.12,"ffffff",[-.4,0.,.4])

func stand(key: String,at: Vector3,yaw: float,tint := "ffffff",steps: Array = [0.]) -> void:
	var here := wall*Transform3D(Basis(Vector3.UP,yaw),at)
	gear.put(key,here,tint)
	for d: float in steps:
		feet.append(here*Vector3(d,0,0))

# --- 신문 보급소와 그 동쪽 주차장 ---------------------------------------------

func news_lot() -> void:
	face({"poly":[[326.05,120.3],[333.25,123.65]]},0,4.36)
	low()
	stand("avenue_car_dark",Vector3(4.97,.07,-2.45),-PI*.5+.02,"ffffff",[])
	stand("mouth_delivery_bike",Vector3(6.85,.06,-.95),-PI*.5+.22,"05070c",[-.6,0.,.6])
	stand("mouth_load_crate",Vector3(6.99,.80,-1.595),.22,"1c2426",[])
	stand("bike_city",Vector3(7.45,.06,-.95),-PI*.5+.30,"0c0d0e",[-.6,0.,.6])
	face({"poly":[[333.75,124.1],[340.9,127.3]]},0,4.50)
	low()
	stand("avenue_van_beige",Vector3(-2.2,.02,-2.5),PI*.5,"8b9298",[])
	stand("avenue_car_white",Vector3(5.0,.02,-6.0),PI*.5,"c9cccc",[])
	stand("avenue_van_black",Vector3(4.9,.02,-1.6),0.,"ffffff",[])

# 박공집 앞. 뒷모습이 큰길을 보게 비스듬히 넣어 둔 흰 차
func corner_yard() -> void:
	var spot := Vector3(313.05,4.045,-111.0)
	gear.put("avenue_car_white",Transform3D(Basis(Vector3.UP,-1.344),spot))
