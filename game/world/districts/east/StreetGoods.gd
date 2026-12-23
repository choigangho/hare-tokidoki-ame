extends "res://world/districts/east/HighStreet.gd"
## 본통 가게 앞에 내놓은 것(N277·N269). 세워 둔 스쿠터와 지붕 밑에 건 큰 천. 철판구이집과 자료관 앞은 MidGoods.gd가 맡는다.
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
	hanging(height)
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

# 길 가운데 지붕 밑에 건 큰 천(N269 H045). 걸을 때 머리 위로 3 m 넘게 떠 있다.
func hanging(height: Callable) -> void:
	var at := Vector2(289.1,-82.1)+ALONG*9.
	var x := Vector3(-ALONG.y,0,ALONG.x)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(at.x,level(at,height,{}),at.y))
	const W := 2.5
	b(0,5.02,0,W,2.40,.016,"e6e4da")
	b(0,6.26,0,W+.16,.05,.05,"8d9290")
	b(0,3.82,0,W+.04,.035,.035,"8d9290")
	for s: float in [-1.,1.]:
		bar(Vector3(s*1.1,6.26,0),Vector3(s*1.1,6.75,0),.012,"7d817e")
		var z := s*.012
		b(0,5.62,z,W-.14,1.02,.006,"b9d0da")
		b(0,5.24,z*1.2,W-.14,.26,.006,"6f93a6")
		for i in 12:
			var h := .16+.13*sin(i*.75+.4)+.04*(i%2)
			b(-W*.5+.07+(i+.5)*(W-.14)/12.,5.37+h*.5,z*1.3,(W-.14)/12.+.004,h,.006,"5d7a5a" if i%3 else "6c8862")
		disc(Vector3(.38,5.86,z*1.4),.20,.006,"c8412f")
	close("GoodsBanner_")
	for s: float in [-1.,1.]:
		var saved := wall
		if s<0:
			wall = wall*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
		block("坂と海のまち",0,4.78,.024,.30,"2f4a66",5)
		block("しおみ本通り 春の市",0,4.30,.024,.19,"a3422f",3)
		wall = saved
