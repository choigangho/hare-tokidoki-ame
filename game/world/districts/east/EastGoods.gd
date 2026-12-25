extends "res://world/districts/east/MidGoods.gd"
## 상점가 동쪽(N269)의 물건. 찻잎 가게의 새 차 깃발과 계량기, 약국의 십자 간판과 벽보, 「つきあかり」 앞 의자와 화분, 찻집과 문구점 간판, 지붕 밑 큰 천.
## 자리는 N269 카메라(289.1, 82.1, 눈높이 1.87 m)에서 본 방위와 발치 높이로 구했다. 모양은 tools/mesh/street_row.py가 만든다. 글과 그림은 모두 지어냈다.

func build_east(world: Dictionary,height: Callable) -> void:
	recall(height)
	add_child(gear)
	marks.name = "EastMarks"
	marks.ground = func(flat: Vector2) -> float: return crown(flat,height,known)+.015
	add_child(marks)
	for house: Dictionary in world.houses:
		match house.id:
			"B2499":
				face(house,0,3.24)
				tea_shop(height)
			"B2500":
				face(house,0,3.22)
				drug_store(height)
			"B2501":
				face(house,4,3.24)
				moonlight(height)
				hang("mouth_harbor_sign",3.55,2.32,.30)
				hang("mouth_meters_cluster",4.32,1.36,.46)
			"B2527":
				face(house,4,3.12)
				stationer(height)
	banner(height)
	marks.rest(gear,.20,1.4,"foot",Color("0f0d0a"))
	gear.finish()
	marks.finish()
	remember()
	wall = Transform3D.IDENTITY

## 벽에 거는 것. 높이는 벽 원점에서 잰 실제 미터다.
func hang(key: String,x: float,y: float,z: float,size := 1.) -> void:
	gear.put(key,Transform3D(wall.basis.orthonormalized().scaled(Vector3.ONE*size),wall.origin+wall.basis.x*x+Vector3.UP*y+wall.basis.z*z))

func tea_shop(height: Callable) -> void:
	set_down("mouth_tea_flag",7.18,.62,-1.95,height,[0.],Vector2(.7,.6))
	set_down("mouth_carton",7.86,.40,.10,height,[-.08,.08])
	set_down("mouth_rubber_mats",8.62,.98,.12,height,[])
	hang("mouth_tea_board",3.60,4.28,.21,1.2)
	hang("mouth_meters_three",.125,1.22,.41)

func drug_store(height: Callable) -> void:
	hang("mouth_flyer_case",1.05,.52,.19)
	hang("mouth_cross_sign",.98,4.12,.16)
	var y := ground(1.35,2.19,height)
	gear.put("mouth_floor_plate",Transform3D(wall.basis,wall*Vector3(1.35,y,2.19)))

func moonlight(height: Callable) -> void:
	hang("mouth_moon_poster",.66,2.06,.12)
	hang("mouth_shutter_notes",1.80,1.62,.12)
	hang("mouth_moon_tags",1.86,2.60,.425,.80)
	for x: float in [.10,1.24,2.70]:
		hang("mouth_eave_lantern",x,3.10,.42)
	hang("mouth_alarm_box",.03,1.22,.16)
	set_down("mouth_low_bench",.78,.44,.03,height,[-.32,0.,.32],Vector2(1.1,.5))
	set_down("mouth_red_chair",1.62,.55,-.10,height,[-.12,.12],Vector2(.75,.7))
	set_down("mouth_rhapis_pair",2.44,.50,.05,height,[-.22,.18],Vector2(1.1,.65))

func stationer(height: Callable) -> void:
	hang("mouth_lamp_stationer",6.05,3.16,.08)
	set_down("mouth_white_pots",6.55,.74,.05,height,[-.35,.35],Vector2(1.35,.55))
	for ride: Array in [[7.50,.40,.14,"0d0b0a"]]:
		var turn: float = ride[2]
		var y := ground(ride[0],ride[1],height)
		gear.put("mouth_bike_dark",Transform3D(wall.basis*Basis(Vector3.UP,turn),wall*Vector3(ride[0],y,ride[1])),str(ride[3]))
		for d: float in [-.45,0.,.45]:
			feet.append(wall*Vector3(ride[0]+d*cos(turn),y,ride[1]-d*sin(turn)))

# 길 가운데 지붕 밑의 큰 천. 아래 끝도 머리 위로 3 m 넘게 떠 있다.
func banner(height: Callable) -> void:
	var at := Vector2(289.1,-82.1)+ALONG*9.
	var x := Vector3(-ALONG.y,0,ALONG.x)
	gear.put("mouth_town_banner",Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(at.x,level(at,height,known)+6.24,at.y)))
