extends "res://world/districts/east/HighStreet.gd"
## 본통 가게 앞에 내놓은 것(N277·N269). 세워 둔 스쿠터. 철판구이집과 자료관 앞은 MidGoods.gd, 동쪽(N269)은 EastGoods.gd가 맡는다.
## 자리는 두 지점의 사진 방위로 어림했다. 글과 그림은 모두 지어냈다.
var feet := PackedVector3Array()

func build_goods(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	for house: Dictionary in world.houses:
		if house.id=="B2498":
			var w := face(house,0,3.36)
			drop("scooter",w-1.05,.62,height,.12,"2c2f33",[-.5,0.,.5])
			close("GoodsScooter_")
	wall = Transform3D.IDENTITY

# 벽 좌표의 (x,z) 바닥 높이
func ground_y(x: float,z: float,height: Callable) -> float:
	var p := wall*Vector3(x,0,z)
	return level(Vector2(p.x,p.z),height,{})-wall.origin.y

func drop(key: String,x: float,z: float,height: Callable,turn: float,tint: String,along: Array) -> void:
	place_prop(key,Vector3(x,ground_y(x,z,height),z),turn,tint)
	for d: float in along:
		block_at(x+d*cos(turn),z-d*sin(turn),height)

func block_at(x: float,z: float,height: Callable) -> void:
	var p := wall*Vector3(x,0,z)
	feet.append(Vector3(p.x,wall.origin.y+ground_y(x,z,height),p.z))
