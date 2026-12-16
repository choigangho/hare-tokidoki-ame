extends "res://world/buildings/Shop.gd"
## 수국집 뒤에서 시장으로 통하는 샛길. 가장 좁은 창 아래 판벽은 벽에서 5cm 이내로만 마감한다.
const FRAME := "5e4439"
const SLAT := "886148"
const METAL := "4f6464"
const ZINC := "89918b"
var pipes := {}

func part_material(tint: String) -> Material:
	if tint in [FRAME,SLAT]:
		return joinery(tint)
	return super.part_material(tint)

func wall(house: Dictionary,edge: int) -> Transform3D:
	var a: Array = house.poly[edge+1]
	var b: Array = house.poly[edge]
	var start := Vector3(a[0],house.z,-float(a[1]))
	var along := start.direction_to(Vector3(b[0],house.z,-float(b[1])))
	return Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),start)

func build(house: Dictionary,wood: Texture2D) -> void:
	timber = wood
	if house.id=="B2436":
		transform = wall(house,2)
		warehouse()
	elif house.id=="B2433":
		transform = wall(house,2)
		timber_wall()
		door(transform.affine_inverse()*wall(house,1))
	else:
		transform = wall(house,5)
		summer_window()
	finish_parts()
	finish_tubes(pipes)
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 48.
		node.visibility_range_end_margin = 4.

func timber_wall() -> void:
	# 낮은 창 아래의 빗물받이 판과 세로 누름목.
	for j in 7:
		piece(Vector3(3.223,.183+j*.146,.018),Vector3(6.45,.142,.031),SLAT if j%3 else FRAME)
	for i in 19:
		piece(Vector3(.07+i*.35,.619,.037),Vector3(.031,1.036,.02),FRAME)
	piece(Vector3(3.223,1.158,.036),Vector3(6.45,.044,.072),METAL)
	for x: float in [1.611,4.833]:
		for h: float in [1.275,1.836]:
			piece(Vector3(x,h,.123),Vector3(1.855,.044,.052),FRAME)
		for i in 15:
			piece(Vector3(x+(i-7)*.125,1.555,.126),Vector3(.023,.541,.032),SLAT)
		for side: float in [-.895,.895]:
			piece(Vector3(x+side,1.55,.068),Vector3(.052,.625,.156),FRAME)
	# 2층이 없는 집의 긴 처마. 출구 쪽은 창 앞쪽으로 돌출하지 않는다.
	piece(Vector3(3.224,2.799,.208),Vector3(6.534,.081,.474),METAL,Basis(Vector3.RIGHT,.185))
	piece(Vector3(3.224,2.736,.439),Vector3(6.561,.102,.064),FRAME)
	for i in 15:
		piece(Vector3(.096+i*.446,2.736,.207),Vector3(.054,.073,.437),SLAT,Basis(Vector3.RIGHT,.185))
	tube(pipes,Vector3(6.279,1.369,.101),.048,2.807,ZINC)
	for h: float in [.21,1.43,2.48]:
		tube(pipes,Vector3(6.279,h,.101),.058,.032,METAL)
		piece(Vector3(6.279,h,.057),Vector3(.122,.04,.12),METAL)
	span(Vector3(6.279,2.739,.101),Vector3(6.279,2.754,.426),.093,.093,ZINC)

func door(w: Transform3D) -> void:
	for x: float in [.326,2.117]:
		piece(w*Vector3(x,1.039,.092),Vector3(.095,2.083,.18),FRAME,w.basis)
		span(w*Vector3(x,2.088,.055),w*Vector3(x,2.216,.49),.047,.057,SLAT)
	piece(w*Vector3(1.22,2.098,.092),Vector3(1.91,.119,.185),SLAT,w.basis)
	piece(w*Vector3(1.22,2.295,.278),Vector3(2.199,.067,.646),METAL,w.basis*Basis(Vector3.RIGHT,.169))
	piece(w*Vector3(1.22,2.216,.588),Vector3(2.206,.086,.071),FRAME,w.basis)
	piece(w*Vector3(1.22,.016,.184),Vector3(1.816,.059,.371),ZINC,w.basis)

func summer_window() -> void:
	var x := 2.316
	piece(Vector3(x,2.737,.311),Vector3(2.294,.058,.717),METAL,Basis(Vector3.RIGHT,.228))
	piece(Vector3(x,2.642,.65),Vector3(2.33,.077,.053),ZINC)
	for i in 8:
		piece(Vector3(x-.99+.282*i,2.686,.315),Vector3(.045,.063,.656),FRAME,Basis(Vector3.RIGHT,.228))
	for side: float in [-.927,.927]:
		span(Vector3(x+side,2.423,.008),Vector3(x+side,2.647,.472),.046,.06,FRAME)
	piece(Vector3(x,1.262,.107),Vector3(1.96,.046,.231),SLAT)
	var chime := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(chime)
	chime.position = Vector3(3.058,2.329,.542)-chime.KNOT
	chime.bell()
	chime.finish_parts()
	chime.finish_tubes(chime.tubes)
	# 벽과 보도 사이에 물이 고이지 않도록 가는 덮개를 따라 홈통을 내린다.
	tube(pipes,Vector3(4.354,2.97,.101),.049,6.02,ZINC)
	for h: float in [.24,1.62,3.04,4.68]:
		tube(pipes,Vector3(4.354,h,.101),.056,.036,METAL)
		piece(Vector3(4.354,h,.061),Vector3(.136,.046,.139),METAL)
	for i in 9:
		var at := Vector3(.256+i*.508,-.019,.126)
		piece(at,Vector3(.503,.061,.244),ZINC)
		for end: float in [-.196,.196]:
			piece(at+Vector3(end,.031,0),Vector3(.018,.004,.092),METAL)

const STEP := Rect2(8.89,0.,.949,.562)
const TREAD := .281

func step_at(flat: Vector2) -> float:
	var p := to_local(Vector3(flat.x,position.y,flat.y))
	if not STEP.has_point(Vector2(p.x,p.z)):
		return NAN
	return position.y+(.303 if p.z<TREAD else .155)

func warehouse() -> void:
	# 보도보다 45cm 높은 창고 옆문. 첫 단은 셔터 옆으로만 나오게 한다.
	for i in 2:
		var h := .303 if i==0 else .155
		var at := Vector3(STEP.get_center().x,h,(i+.5)*TREAD)
		piece(at-Vector3.UP*.192,Vector3(STEP.size.x,.384,TREAD),"97978e")
		for j in 3:
			piece(at+Vector3(0,0,.071+j*.019),Vector3(.845,.003,.007),METAL)
	# 길 끝에서 돌아봐도 읽히는 나무판. 기존 셔터와 문 앞은 비운다.
	load_type()
	piece(Vector3(2.48,1.66,.093),Vector3(2.05,.49,.084),FRAME)
	piece(Vector3(2.48,1.66,.142),Vector3(1.975,.422,.021),"395658")
	letter("凪 浦 水 産",Vector3(2.48,1.66,.158),.277,PAPER,0.,25.)
	for x: float in [1.57,3.39]:
		for h: float in [1.51,1.81]:
			tube(pipes,Vector3(x,h,.157),.014,.019,ZINC,0.,PI/2)
	for x: float in [.24,4.664]:
		tube(pipes,Vector3(x,1.38,.086),.042,2.844,METAL)
		for h: float in [.23,1.34,2.46]:
			tube(pipes,Vector3(x,h,.086),.054,.04,ZINC)
			piece(Vector3(x,h,.045),Vector3(.121,.036,.091),ZINC)
