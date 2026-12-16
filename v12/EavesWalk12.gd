extends RefCounted
## LN145의 26번째 단 위에서 반사경 뒤 감나무로 이어지는 처마길.
const GATE_A := Vector3(36.398,33.03,-108.647)
const GATE_B := Vector3(36.702,33.03,-109.948)
const EDGE := Vector3(33.854,33.,-101.49)
const ALONG := Vector3(2.48,0,-10.46)/sqrt(2.48*2.48+10.46*10.46)
const OUT := Vector3(ALONG.z,0,-ALONG.x)
const LANDING := Rect2(35.04,-109.99,1.36,1.32)
const PLINTH := Rect2(35.881,-110.105,.77,.58)
const AREA := Rect2(33.3,-110.2,3.6,10.2)

static func floor_at(at: Vector2,ground: float) -> float:
	if LANDING.has_point(at):
		return 33.033
	var v := Vector3(at.x,33.,at.y)-EDGE
	if v.dot(ALONG)>-.86 and v.dot(ALONG)<7.76 and v.dot(OUT)<-.28 and v.dot(OUT)>-.83:
		return 33.
	return ground

static func route(hill: Node3D,points: Array,gates: Array) -> void:
	var start: int = gates[0]
	var end: int = gates[1]
	hill.fence(points.slice(0,start+1),false,false,false,false,true)
	hill.fence(points.slice(end),false,false,false,false,true,[int(gates[2])-end,int(gates[3])-end])
	# 계단 쪽 문을 현관 안쪽으로 물리고 층계참에서 꺾어 들어갈 자리를 낸다.
	hill.garden_gate(GATE_A,GATE_B)
	var back := PackedVector3Array([Vector3(35.045,33.,-110.017),GATE_B,GATE_A,Vector3(36.70,33.,-108.52)])
	hill.rails.append(back)
	hill.limits.append(Rect2(34.7,-110.42,2.34,2.25))
	hill.span(GATE_A,back[-1],.33,.266,"938e80")
	hill.span(GATE_A+Vector3.UP*.69,back[-1]+Vector3.UP*.69,.054,.078,"78573c")
	hill.piece(Vector3(35.739,32.918,-109.319),Vector3(1.393,.23,1.348),"938e80")
	hill.piece(Vector3(35.75,32.478,-109.319),Vector3(1.324,.668,1.298),"ridge_stone")
	hill.piece(Vector3(35.997,33.281,-110.648),Vector3(1.842,1.849,1.362),"ridge_stone")
	hill.piece(Vector3(35.997,34.213,-110.648),Vector3(1.882,.086,1.408),"9d9586")
	# 문 앞 돌출된 석축 기초를 문지방 옆 낮은 턱으로 마감한다.
	var center := PLINTH.get_center()
	hill.piece(Vector3(center.x,33.147,center.y),Vector3(PLINTH.size.x,.298,PLINTH.size.y),"938e80")
	hill.tile_beds.append(["bloom",36.216,33.29,-109.817,.57,2.87])
	hill.piece(Vector3(35.964,34.276,-111.033),Vector3(1.643,.102,.57),"5d5140")
	for i in 5:
		hill.tile_beds.append(["shrub" if i%2==0 else "sedge",35.31+i*.323,34.304,-111.05,.46+.08*sin(i*2.),i*2.41])
	for i in 4:
		var p := Vector3(35.4+.393*i,34.246,-110.28)
		hill.tile_beds.append(["bloom",p.x,p.y,p.z,.62+.16*sin(i*2.),i*1.8])
	# 돌담 위 좁은 가장자리. 길 안쪽을 비우도록 지주는 기존 포장 옆에 고정한다.
	var guard := PackedVector3Array()
	for i in 8:
		var foot := EDGE+ALONG*(-.86+1.18*i)
		guard.append(foot)
		hill.piece(foot+Vector3.UP*.383,Vector3(.045,.928,.045),"537374")
		hill.piece(foot+Vector3.UP*.105,Vector3(.096,.049,.096),"537374")
		if not i:
			continue
		var prev := guard[i-1]
		hill.span(prev-Vector3.UP*.12,foot-Vector3.UP*.12,.395,.384,"9d9586")
		for h: float in [.345,.817]:
			hill.span(prev+Vector3.UP*h,foot+Vector3.UP*h,.038,.041,"758e89")
	hill.rails.append(guard)
	hill.limits.append(Rect2(33.1,-109.32,3.1,9.24))
	var vine := preload("res://BankPlants12.gd").new()
	hill.add_child(vine)
	vine.transform = Transform3D(Basis(-ALONG,Vector3.UP,OUT),EDGE+OUT*.202+Vector3.UP*.069)
	vine.leaves.rng.seed = 14526
	for j in 13:
		vine.tendril(vine,Vector3(-1.23-j*.108,0,0),.34+.56*pow(cos(j*.47),2),j*1.37,true)
	vine.finish_bank()
	facade(hill)

static func facade(hill: Node3D) -> void:
	# 집 남서 모서리에서 벽을 따라 잰 기존 창 두 개의 중심.
	var corner := Vector3(35.01,33.,-101.29)
	var frame := Basis(ALONG,Vector3.UP,-OUT)
	for offset: float in [1.795,5.375]:
		var base := corner+ALONG*offset
		var awning := base+Vector3.UP*2.573+OUT*.235
		hill.piece(awning,Vector3(2.108,.042,.49),"537374",frame*Basis(Vector3.RIGHT,-.15))
		hill.piece(awning+OUT*.235-Vector3.UP*.06,Vector3(2.125,.071,.032),"455956",frame)
		for side: float in [-.89,.89]:
			var anchor := base+ALONG*side+Vector3.UP*2.473
			hill.span(anchor,anchor+OUT*.395+Vector3.UP*.051,.046,.046,"523e32")
		if offset<2.:
			# 1층 안쪽 커튼이 살짝 비치는 낮은 나무 창살.
			for h: float in [1.237,1.899]:
				hill.piece(base+Vector3.UP*h+OUT*.082,Vector3(1.928,.052,.105),"523e32",frame)
			for i in 18:
				var p := base+ALONG*((i-8.5)*.108)+Vector3.UP*1.568+OUT*.142
				hill.piece(p,Vector3(.035,.788,.038),"78573c",frame)
		else:
			for side: float in [-.931,.931]:
				hill.piece(base+ALONG*side+Vector3.UP*1.815+OUT*.053,Vector3(.062,1.247,.118),"523e32",frame)
			hill.piece(base+Vector3.UP*1.199+OUT*.059,Vector3(1.955,.066,.136),"78573c",frame)
