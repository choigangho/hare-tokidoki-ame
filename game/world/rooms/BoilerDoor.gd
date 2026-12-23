extends "res://world/buildings/Shop.gd"
## 목욕탕 뒤채 동쪽 박공에 단 보일러실 문. 문 가운데 바닥이 원점이고 x 는 북쪽, z 는 골목 쪽이다.
const DOOR := "5f6f6c"
const IRON := "3b3e3e"
# 박공 폭의 절반과 용마루 밑 높이. 지붕은 1m에 48cm 내려간다.
const HALF := 1.26
const RIDGE := 1.93

## BathSteps.boiler_house 와 같은 틀(f)에 붙인다.
static func fit(f: Node3D) -> void:
	var door := new()
	door.transform = Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(-5.712,.565,2.65))
	f.add_child(door)
	door.dress()

# 골목은 북쪽으로 조금 내려간다.
static func ground(x: float) -> float:
	return -.045*x

func dress() -> void:
	boards()
	leaf()
	firewood()
	fittings()
	finish_parts()

func boards() -> void:
	# 뒤채 북쪽 면과 같은 세로 널. 문 위까지 지붕 물매를 따라 자른다.
	for i in 32:
		var x := -HALF+(i+.5)*HALF/16.
		var low := 1.69 if absf(x)<.46 else ground(x)+.09
		var high := RIDGE-.04-(absf(x)+HALF/32.)*.48
		if high-low>.02:
			piece(Vector3(x,(low+high)*.5,.010),Vector3(.074,high-low,.024),["51403a","443835","4b3c36"][(i*7)%3])
	for side: float in [-1.,1.]:
		piece(Vector3(side*.86,ground(side*.86)+.02,.03),Vector3(.80,.16,.07),"77736b")

func leaf(tint := DOOR,high := 1.60,plate := "釜 場",hand := 1.) -> void:
	var rib := Color(tint).lightened(.07).to_html(false)
	piece(Vector3(0,high*.5+.02,.004),Vector3(.86,high+.10,.02),"171512")
	piece(Vector3(0,high*.5+.03,.03),Vector3(.75,high,.036),tint)
	for h: float in [.12,.86,high-.05]:
		piece(Vector3(0,h,.053),Vector3(.71,.045,.012),rib)
	# 아래쪽 환기 살과 녹이 밴 자리
	for i in 7:
		piece(Vector3(0,.25+i*.050,.056),Vector3(.46,.028,.016),Color(tint).darkened(.13).to_html(false),Basis(Vector3.RIGHT,.5))
	piece(Vector3(0,.052,.050),Vector3(.73,.028,.005),"66564a")
	for side: float in [-1.,1.]:
		piece(Vector3(side*.41,high*.5+.02,.04),Vector3(.065,high+.10,.075),IRON)
	piece(Vector3(0,high+.065,.04),Vector3(.885,.06,.075),IRON)
	piece(Vector3(0,-.03,.09),Vector3(.90,.15,.18),"8a857c")
	for h: float in [.34,high-.28]:
		piece(Vector3(-.37*hand,h,.066),Vector3(.040,.12,.03),IRON)
	piece(Vector3(.30*hand,.90,.054),Vector3(.055,.16,.016),"8f9692")
	piece(Vector3(.30*hand,.94,.070),Vector3(.02,.02,.045),"a3aaa6")
	span(Vector3(.305*hand,.94,.090),Vector3(.195*hand,.94,.090),.018,.018,"a3aaa6")
	if plate!="":
		piece(Vector3(0,1.28,.053),Vector3(.28,.14,.008),PAPER)
		letter(plate,Vector3(0,1.28,.059),.09,INK,0.,14.)

## 뒷계단이 아래 길로 나오는 돌담의 문. 방의 아래 문과 같은 자리에 선다.
static func lower() -> Node3D:
	var door := new()
	var room := HareRooms.frame("backstairs")
	var out := -room.basis.z
	door.transform = Transform3D(Basis(Vector3.UP.cross(out),Vector3.UP,out),room*Vector3(.62,0,0))
	door.leaf("5e6d66",1.78,"",-1.)   # 손잡이는 난간이 없는 쪽
	# 돌담을 헐고 낸 자리의 시멘트 테두리와 문턱
	for side: float in [-1.,1.]:
		door.piece(Vector3(side*.50,.93,.015),Vector3(.13,1.96,.10),"8d887d")
	door.piece(Vector3(0,1.975,.015),Vector3(1.13,.15,.10),"8d887d")
	door.piece(Vector3(0,2.070,.05),Vector3(1.20,.05,.17),"7f7a70")
	door.piece(Vector3(0,-.04,.24),Vector3(1.02,.10,.36),"7f7b72")
	door.finish_parts()
	return door

func firewood() -> void:
	# 나무를 때는 목욕탕이라 문 옆에 장작을 쌓아 둔다.
	var tubes := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 2381
	for x: float in [-1.22,-.54]:
		for z: float in [.05,.24]:
			piece(Vector3(x,ground(x)+.37,z),Vector3(.036,.78,.036),"5a4a3a")
	for row in 7:
		var x := -1.15+(.045 if row%2 else 0.)
		while x<-.59:
			var r := rng.randf_range(.038,.050)
			var y := ground(-1.2)+.05+row*.086
			var tint: String = ["7a5c3f","6a4e37","8a6c4b","5b4838"][rng.randi_range(0,3)]
			tube(tubes,Vector3(x,y,.15+rng.randf_range(-.012,.012)),r,.24,tint,0.,PI/2)
			tube(tubes,Vector3(x,y,.273+rng.randf_range(-.004,.010)),r*.86,.012,"b08f66" if row%3 else "a58058",0.,PI/2)
			x += .092
	finish_tubes(tubes,9)
	var turn := Basis(Vector3.RIGHT,.14)
	for i in 8:
		piece(Vector3(-1.23+i*.10,.84,.15),Vector3(.094,.018,.34),"856f59" if i%2 else "7b6a58",turn)

func fittings() -> void:
	# 온수관과 전등, 재를 퍼내는 삽과 양동이
	var tubes := {}
	tube(tubes,Vector3(.60,.72,.055),.022,1.44,"8b8d88")
	for h: float in [.30,1.10]:
		piece(Vector3(.60,h,.045),Vector3(.075,.026,.07),IRON)
	var foot := ground(1.05)
	tube(tubes,Vector3(1.04,foot+.13,.17),.105,.26,"70787a")
	tube(tubes,Vector3(1.04,foot+.255,.17),.092,.012,"9b968c")
	span(Vector3(.79,foot+.20,.17),Vector3(.76,foot+1.02,.05),.024,.024,"8a6b48")
	piece(Vector3(.795,foot+.12,.185),Vector3(.18,.24,.014),"4b4f50",Basis(Vector3.RIGHT,-.15))
	finish_tubes(tubes,12)
	piece(Vector3(.545,1.50,.05),Vector3(.06,.08,.06),IRON)
	piece(Vector3(.545,1.45,.095),Vector3(.075,.09,.075),"e8dfc4")
