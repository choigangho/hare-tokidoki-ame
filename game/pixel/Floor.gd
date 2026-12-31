extends RefCounted
## 상점가 지붕 밑의 바닥: 돌, 길 양쪽의 가는 배수구, 집수구와 맨홀, 어귀 바로 안쪽의 횡단보도와 멈춤 줄(2026-12-31 14:28 사용자: 추론 말고 실제 있는 대로).
## 자리는 원본 거리 사진을 바닥으로 펴서 잰 것이다. x 0 이 N277, 배수구 사이는 5.44m, 배수구에서 가게까지 1m 남짓. 그림은 tools/pixel/own/floor.py 와 own/sato.py 의 pave()
const TOP := .006
const EDGE := -3.29              # 돌바닥의 북쪽 끝 z
const NORTH := EDGE+31./32.      # 배수구 가운데
const SOUTH := EDGE+205./32.
const HALF := .046875
const SUNK := .016               # 덮개가 내려앉은 깊이
const NAMES := ["ar_pave","fl_drain","fl_pit","fl_pit_s","fl_white","fl_white_s","fl_plate","fl_valve","fl_new","fl_zebra0","fl_zebra1","fl_zebra2","fl_stop"]
# 그림, 가운데 x, z
const LIDS := [
	["fl_new",14.65,1.60],["fl_new",-.17,1.50],
	["fl_pit",3.55,SOUTH-.06],["fl_pit_s",1.15,SOUTH-.24],["fl_pit",3.62,NORTH+.34],["fl_pit",6.30,NORTH+.30],["fl_pit_s",13.5,SOUTH-.34],
	["fl_pit_s",24.05,SOUTH-.05],["fl_pit",24.55,NORTH+.12],["fl_pit",46.35,NORTH+.18],["fl_pit",48.35,SOUTH-.20],["fl_pit_s",51.6,SOUTH-.10],["fl_pit",52.,NORTH+.26],
	["fl_white",3.35,.53],["fl_white_s",-7.32,1.65],["fl_white",25.15,.20],["fl_white",51.55,-.52],["fl_white_s",53.6,.42],
	["fl_plate",17.4,-1.72],["fl_valve",1.85,-1.05]]
const ZEBRA := Vector2(-12.4,.89)      # 서쪽 끝 x 와 줄 사이
var town: Control

func build(owner_in: Control,west: float,east: float,sheen: float) -> void:
	town = owner_in
	town.lanes.wet("ar_pave",Vector3(west,TOP,EDGE),Vector2(east-west,7.375),Vector2(.0,0))      # 지붕 밑은 비를 안 맞아 마른 돌바닥. 닳아서 은은하게만 비친다
	drains(west+.1,minf(east,town.EAST)-.1)
	for k: Array in LIDS: lay(k[0],k[1],k[2],TOP+.004)
	# 횡단보도 여덟 줄. 첫 줄과 끝 줄은 배수구 바깥, 가게 앞에 걸친다
	for i in 8: lay("fl_zebra%d"%(i%3),ZEBRA.x+2.,NORTH-.29+ZEBRA.y*i,TOP+.003)
	lay("fl_stop",-14.85,-.78,TOP+.003)
	lay("fl_stop",-6.55,1.70,TOP+.003)
	shine(sheen)

func shine(sheen: float) -> void:
	for title: String in NAMES: town.skin(title).set_shader_parameter("polish",sheen)

func lay(title: String,x: float,z: float,y: float) -> void:
	var s: Vector2 = Vector2(town.picture(title).get_size())/float(town.sizes[title])
	town.lanes.wet(title,Vector3(x-s.x*.5,y,z-s.y*.5),s)

# 길바닥을 두 줄로 파내고, 옆면을 세우고, 쇠살 덮개를 조금 낮게 얹는다
func drains(from: float,to: float) -> void:
	for title: String in ["floor","ar_pave"]:
		town.skin(title).set_shader_parameter("slit",Vector3(NORTH,SOUTH,HALF))
		town.skin(title).set_shader_parameter("slit_x",Vector2(from,to))
	for z: float in [NORTH,SOUTH]:
		town.lanes.wet("fl_drain",Vector3(from,TOP-SUNK,z-HALF),Vector2(to-from,HALF*2.))
		town.face("fl_lip",Vector3(from,TOP,z-HALF),Vector3.RIGHT,Vector3.DOWN,Vector2(to-from,SUNK))
		town.face("fl_lip",Vector3(to,TOP,z+HALF),Vector3.LEFT,Vector3.DOWN,Vector2(to-from,SUNK))
