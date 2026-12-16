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
	overlook(hill,guard)
	var vine := preload("res://world/nature/BankPlants.gd").new()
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
	meter(hill,corner)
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

static func overlook(hill: Node3D,guard: PackedVector3Array) -> void:
	# 반사경 뒤 울타리에서 처마길 첫 기둥까지. 흙 높이는 달라도 손잡이는 수평으로 잇는다.
	var edge := PackedVector3Array([Vector3(45.97,33.01,-97.38),Vector3(44.69,32.9,-96.88),
		Vector3(43.36,32.80,-96.57),Vector3(42.14,32.84,-96.60),Vector3(40.82,32.92,-96.63),
		Vector3(39.52,33.03,-96.97),Vector3(38.21,32.90,-97.21),Vector3(36.94,32.93,-97.7),
		Vector3(35.69,32.68,-98.58),Vector3(34.51,32.59,-99.31),Vector3(33.12,32.79,-99.89),guard[0]])
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var b := edge[i]
		var along := a.direction_to(b)
		hill.span(a-along*.038-Vector3.UP*.092,b+along*.038-Vector3.UP*.092,.237,.38,"9d9586")
		for h: float in [33.345,33.817]:
			hill.span(Vector3(a.x,h-(.042 if i==1 and h>33.5 else 0.),a.z),Vector3(b.x,h,b.z),.038,.041,"758e89")
		if i<edge.size()-1:
			var height := 33.847-b.y
			hill.piece(b+Vector3.UP*height*.5,Vector3(.045,height,.045),"537374")
			hill.piece(b+Vector3.UP*.116,Vector3(.096,.049,.096),"537374")
	edge.append_array(guard.slice(1))
	hill.rails.append(edge)
	hill.limits.append(Rect2(32.76,-109.32,13.6,13.16))
	# 차도에서 보이는 꺾인 석축의 윗면을 따라 물끊기를 댄다.
	var top := PackedVector3Array([Vector3(33.65,33.02,-100.63),Vector3(32.86,32.81,-100.46),Vector3(31.98,31.86,-100.05),Vector3(33.31,31.77,-99.13),
		Vector3(34.34,31.86,-98.4),Vector3(36.17,32.49,-97.22),Vector3(37.06,32.4,-96.77),
		Vector3(39.2,32.73,-96.12),Vector3(41.33,32.58,-95.692),
		Vector3(44.15,32.7,-96.118),Vector3(46.89,32.6,-96.556)])
	for i in range(1,top.size()):
		var a := top[i-1]
		var b := top[i]
		var along := a.direction_to(b)
		# 감나무 아래로 패인 곳은 기존 석축까지 내려서 흙 단면을 닫는다.
		var depth := 1.02 if i>=8 else .486
		var bottom := Vector3.UP*(depth*.5-.022)+Vector3(along.x,0,along.z).normalized().cross(Vector3.UP)*.046
		hill.span(a-along*.038-bottom,b+along*.038-bottom,.331,depth,"ridge_stone")
		hill.span(a-along*.042,b+along*.042,.398,.108,"938e80")
	# 돌담 모서리와 햇빛이 드는 두 군데에만 덩굴을 내려 석축 줄눈이 보이게 한다.
	var ivy := preload("res://world/nature/BankPlants.gd").new()
	hill.add_child(ivy)
	ivy.position = top[2]
	ivy.leaves.rng.seed = 14579
	for patch: Vector3 in [Vector3(2,1.06,1.25),Vector3(4,.92,.65),Vector3(6,1.48,1.19),
			Vector3(8,1.85,1.38),Vector3(9,.63,.76)]:
		var a := top[int(patch.x)]
		var b := top[int(patch.x)+1]
		var axis := Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
		var count := ceili(patch.y/.105)
		for j in count:
			var t := (j+.5)/count
			var root := a.lerp(b,.5+(t-.5)*patch.y/a.distance_to(b))+frame.z*.205
			var drop := patch.z*(.38+.62*sin(t*PI))*ivy.leaves.rng.randf_range(.61,1.2)
			ivy.tendril(ivy,root-ivy.position+Vector3.UP*.052,drop,j*2.73,true,frame)
	ivy.finish_bank()
	hill.tile_beds.append_array([["shrub",32.64,32.43,-100.01,.43,.68],["sedge",33.2,32.39,-99.68,.96,.73],
		["sedge",33.85,32.23,-99.21,.77,1.3],["shrub",34.15,32.15,-98.93,.44,2.2],
		["ajisai",35.01,32.46,-98.51,.74,2.72],["sedge",35.44,32.46,-98.23,.68,.12],
		["sedge",36.58,32.66,-97.56,.77,1.49],["sedge",37.47,32.74,-97.02,.65,2.52],
		["shrub",38.04,32.63,-96.79,.42,.25],["ajisai",38.61,32.65,-96.64,.87,.92],
		["sedge",39.16,32.75,-96.49,.78,2.31]])

static func meter(hill: Node3D,corner: Vector3) -> void:
	# 차도 건너 전봇대에서 온 인입선 끝과 작은 계량기함을 잇는다.
	var normal := (-ALONG-OUT*.0132).normalized()
	var frame := Basis(Vector3.UP.cross(normal),Vector3.UP,normal)
	var box := corner+frame.x*1.178+normal*.046
	var lead := corner+frame.x*.488+normal*.046
	var pipes := {}
	hill.tube(pipes,lead+Vector3.UP*2.546,.018,.421,"938e80")
	hill.span(lead+Vector3.UP*2.347,box+Vector3.UP*2.347,.035,.035,"938e80")
	hill.tube(pipes,box+Vector3.UP*2.098,.018,.526,"938e80")
	for p: Vector3 in [lead+Vector3.UP*2.536,box+Vector3.UP*2.027]:
		hill.piece(p-normal*.014,Vector3(.078,.031,.073),"758e89",frame)
	hill.finish_tubes(pipes,8)
