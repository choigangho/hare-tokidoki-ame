extends "res://world/districts/east/EastFront.gd"
## 본통 동쪽 절반(N252·N234·N242·N233)의 물건. 라멘집 앞 깃발과 칠판, 등롱 가게 깃발과 종이 등, 울타리 밑 화분 줄, 술 가게 자판기와 오토바이, 신문 가게 배달 오토바이 다섯 대, 자전거 가게가 내놓은 자전거.
## 자리는 거리 사진의 방위와 발치 높이로 구했다. 모양은 tools/mesh/street_east.py가 만든다. 글과 상표는 모두 지어냈다.
## 색을 주는 물건은 선형 값으로 적는다(화면에서 밝게 뜨지 않도록).
const NORTH_LINE := -4.1

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	start(village,height)
	noodle_front()
	corner_front()
	lantern_front()
	news_front()
	cycle_front()
	fence_front()
	liquor_front()
	passage_front()
	dress_front()
	posts_front()
	gear.finish()
	wall = Transform3D.IDENTITY

## 바닥에 놓는다. steps는 발이 걸릴 자리를 물건 길이 방향으로 잰 거리다.
func stand(key: String,x: float,z: float,turn := 0.,steps: Array = [0.],tint := "ffffff",lift := .014,size := 1.) -> Transform3D:
	var p := wall*Vector3(x,0,z)
	p.y = level(Vector2(p.x,p.z),ground,{})
	var at := Transform3D(wall.basis*Basis(Vector3.UP,turn)*Basis.from_scale(Vector3.ONE*size),p+Vector3.UP*lift)
	gear.put(key,at,tint)
	for d: float in steps:
		feet.append(at*Vector3(d,0,0))
	return at

func hang(key: String,x: float,y: float,z: float,size := 1.) -> void:
	gear.put(key,wall*Transform3D(Basis.from_scale(Vector3.ONE*size),Vector3(x,y,z)))

# --- 북쪽 -----------------------------------------------------------------

func noodle_front() -> void:
	plot(40.76,NORTH_LINE,true)
	stand("mouth_curry_flag",-.98,.72,-.25)
	stand("mouth_menu_chalk_a",2.88,.84,.16)
	stand("mouth_menu_chalk_b",3.86,.84,-.06)
	stand("mouth_cloth_machine",4.98,.52,-.05,[-.2,.2],"ffffff",.014,1.12)
	stand("mouth_noodle_flag",5.62,.86,.12)

func corner_front() -> void:
	plot(48.46,NORTH_LINE,true)
	stand("mouth_blue_board",.52,.86,-.30)
	stand("mouth_photo_tower",1.16,.30,-.10)

func lantern_front() -> void:
	plot(49.86,NORTH_LINE,true)
	hang("mouth_lantern_flag",.92,1.14,.03)
	hang("mouth_lantern_line",1.02,2.70,.60)
	hang("mouth_meters_three",5.84,1.02,.06)
	plot(56.18,NORTH_LINE,true)
	stand("mouth_red_cart",1.92,.72,.05,[-.6,0.,.6],"ffffff",.014,1.12)

func news_front() -> void:
	plot(63.94,-3.88,true)
	for i in 5:
		var at := stand("mouth_delivery_bike",1.10+i*.90,1.02,PI*.5+[.30,.16,.10,.05,-.10][i],[-.6,0.,.6],["04140c","060a18","05070f","060a18","08090c"][i],.036)
		gear.put("mouth_load_crate",at*Transform3D(Basis(Vector3.UP,PI*.5+[.05,0.,-.03,.02,-.06][i]),Vector3(-.66,.742,0)),["b08428","1a2420","a8380e","c25a06","b03c06"][i])

func cycle_front() -> void:
	plot(70.78,NORTH_LINE,true)
	# 앞바퀴를 길 쪽으로 두고 비스듬히 세운 일곱 대
	for i in 7:
		stand("mouth_shop_bike",.62+i*.40,1.04+.04*(i%2),-PI*.5+.34-.02*i,[-.6,0.,.6],["060708","07080a","0a0b0d","8a2a08","0b1626","a83a08","b9bab4"][i])
	for i in 4:
		stand("mouth_shop_bike" if i%2 else "bike_sport",4.10+i*.46,.92,-PI*.5+.60,[-.6,0.,.6],["a8553c","0a0b0d","7f8a90","08090b"][i])

# --- 남쪽 -----------------------------------------------------------------

func fence_front() -> void:
	plot(40.45,4.50,false)
	stand("mouth_fence_pots",.56,.40,.10,[-.3,.3])
	for i in 4:
		stand("mouth_fence_trough_a" if i%2 else "mouth_fence_trough_b",1.52+i*.80,.37,[.03,-.02,.02,-.04][i],[-.25,.25])
	for i in 3:
		stand("mouth_fence_trough_b" if i%2 else "mouth_fence_trough_a",6.30+i*.80,.37,[-.03,.02,.03][i],[-.25,.25])
	plot(44.95,4.55,false)
	stand("bike_city",1.95,-.95,PI*.5+.50,[-.6,0.,.6],"0a3f45",.02)
	stand("bike_city",.42,-1.10,PI*.5-.06,[-.6,0.,.6],"0c0b0a",.02)
	stand("school_moto_cover",3.00,-1.30,PI*.5+.42,[-.6,0.,.6],"ffffff",.02)

func liquor_front() -> void:
	plot(48.84,4.05,false)
	# 진열창은 동쪽을 보고 상표를 쓴 옆면이 길을 본다.
	var at := stand("mouth_vending_red",3.02,.56,-PI*.5,[])
	for z: float in [-.3,.3]:
		feet.append(at*Vector3(z,0,.1))
	stand("mouth_delivery_bike",2.72,1.52,PI-.42,[-.6,0.,.6],"04140c")

func passage_front() -> void:
	plot(63.42,4.30,false)
	for i in 6:
		stand("bike_city" if i%2 else "bike_sport",1.75+i*.52,-1.97,PI*.5+.22,[-.6,0.,.6],["b9b7ae","2a4a50","8f8a78","0c1218","8a6a30","7a7f80"][i],.02)
	stand("pot_shrub",.52,-.50)
	stand("pot_camellia",.55,-1.40)
	stand("pot_ivy",.55,-2.10)
	stand("mouth_ride_board",1.12,.10,-.25)
	# 서쪽 난간 밑의 화분과 기둥 옆 고깔(N233 225도)
	stand("mouth_white_pots",4.80,-.95,-PI*.5,[-.2,.2],"ffffff",.02)
	stand("mouth_fence_pots",4.80,-3.10,-PI*.5,[-.3,.3],"ffffff",.02)
	stand("cone",4.86,-.22)

func dress_front() -> void:
	plot(70.12,4.0,false)
	stand("mouth_cool_box",-.12,.46,.18)
	stand("mouth_blue_lid",1.42,.62,.02,[],"ffffff",.010)
	stand("mouth_blue_lid",2.16,.66,-.02,[],"ffffff",.010)
	hang("mouth_meters_cluster",.17,1.90,.15,.37)

# 푸른 기둥에 단 상자와 이름판. 기둥은 Arcade.gd가 세운다.
func posts_front() -> void:
	for item: Array in [["mouth_post_box",70.7,-3.0,true],["mouth_post_box",70.4,3.6,false],["mouth_post_tape",50.0,-3.0,true],["mouth_post_tape",40.4,-3.0,true],["mouth_post_tape",60.7,-3.0,true]]:
		plot(item[1],item[2],item[3])
		stand(item[0],0.,0.,0.,[],"ffffff",0.)
	plot(44.9,3.6,false)
	var at := wall*Vector3.ZERO
	at.y = level(Vector2(at.x,at.z),ground,{})
	gear.put("mouth_street_plate",Transform3D(wall.basis,at+Vector3.UP*2.02+wall.basis.z*.115))
