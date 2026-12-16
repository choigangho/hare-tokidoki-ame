extends "res://world/buildings/Shop.gd"
## 시장 건너편부터 녹나무 사이, 정류장 뒤 언덕으로 이어지는 길. 기둥 밑은 지형을 따른다.
const TIMBER := "98704a"
const IRON := "56625e"
const PALE := "b0b2a3"
const NAVY := "264f5e"
var pipes := {}

func part_material(tint: String) -> Material:
	if tint==TIMBER and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	# 도로 쪽에서는 낮은 가로대만 보여 바다를 가리지 않는다.
	rail([Vector3(244.76,2.29,10.4),Vector3(243.93,2.28,8.12),Vector3(243.88,2.24,5.69),Vector3(244.55,2.22,3.35)])
	rail([Vector3(252.03,2.23,-4.17),Vector3(254.04,2.23,-5.57),Vector3(256.07,2.21,-6.93),
		Vector3(258.21,2.21,-8.12),Vector3(260.47,2.21,-9.05),Vector3(262.59,2.2,-10.28)])
	# 집 쪽만 막고 녹나무 쪽은 열어 둔다.
	fence([Vector3(220.76,2.43,-2.34),Vector3(220.81,2.56,-4.79),Vector3(221.09,2.61,-7.22),
		Vector3(221.83,2.59,-9.55),Vector3(222.55,2.61,-11.88),Vector3(222.46,2.71,-14.31)])
	fence([Vector3(225.57,2.68,-14.94),Vector3(224.78,2.77,-17.26),Vector3(223.76,2.8,-19.47),
		Vector3(222.54,2.85,-21.6),Vector3(222.04,2.87,-23.99)])
	marker(Vector3(240.91,2.21,4.0))
	finish_parts()
	finish_tubes(pipes)

func rail(points: Array) -> void:
	var last := Vector3.ZERO
	for p: Vector3 in points:
		tube(pipes,p+Vector3.UP*.299,.046,1.01,IRON)
		tube(pipes,p+Vector3.UP*.8,.051,.036,PALE)
		tube(pipes,p+Vector3.UP*.072,.089,.176,"8d897b")
		if last!=Vector3.ZERO:
			for h: float in [.34,.725]:
				span(last+Vector3.UP*h,p+Vector3.UP*h,.046,.06,PALE if h>.5 else IRON)
		last = p

func fence(points: Array) -> void:
	var last := Vector3.ZERO
	for p: Vector3 in points:
		tube(pipes,p+Vector3.UP*.278,.066,1.09,TIMBER)
		tube(pipes,p+Vector3.UP*.81,.069,.025,"6c553d")
		if last!=Vector3.ZERO:
			for h: float in [.27,.65]:
				span(last+Vector3.UP*h,p+Vector3.UP*h,.056,.099,TIMBER)
				tube(pipes,p+Vector3.UP*h,.071,.068,"554536")
		last = p

func marker(base: Vector3) -> void:
	var at := base+Vector3.UP*1.55
	tube(pipes,base+Vector3.UP*.82,.047,2.04,IRON)
	tube(pipes,base+Vector3.UP*.092,.115,.238,"928979")
	piece(at,Vector3(.12,.468,1.19),NAVY)
	piece(at+Vector3.UP*.236,Vector3(.154,.029,1.23),PAPER)
	for side: float in [-1.,1.]:
		letter("朝市・灯台",at+Vector3(.064*side,.029,-.123),.164,PAPER,side*PI/2,32.)
		var arrow := at+Vector3(.065*side,0,.371)
		span(arrow-Vector3.BACK*.121,arrow+Vector3.BACK*.123,.011,.027,PAPER)
		for dy: float in [-.08,.08]:
			span(arrow+Vector3.BACK*.123,arrow+Vector3(0,dy,.04),.011,.028,PAPER)
