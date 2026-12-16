extends "res://world/buildings/Shop.gd"
## B1653의 두 진열창. 원본 계단 맨 위 모서리에서 오른쪽으로 잰다.
const START := Vector3(-22.081,32.4,-129.792)
const AXIS := Vector2(8.802,1.364)
const TEAL := "285854"
const OAK := "926347"
const WALNUT := "583d31"
const VINYL := "242630"
const CLAY := "b4553d"
const PALETTE := [TEAL,CLAY,"d39f4c","627b8b","bdb395",VINYL]
var discs := {}
var stone: Material

static func step_at(p: Vector2,ground: float) -> float:
	var d := p-Vector2(START.x,START.z)
	var axis := AXIS.normalized()
	var x := d.dot(axis)
	var z := axis.cross(d)
	if x>3.37 and x<9.25 and z>-.14 and z<1.52:
		return -INF
	if x<0 or x>8.907 or z<0. or z>=1.2:
		return ground
	var top := START.y-.203*floorf(z/.3)
	if z<.4 or (x>2.17 and z<.57):
		return -INF
	# 도로가 잠긴 아래 단은 벽에서 멀어져도 같은 높이로 이어진다.
	# 보행 격자가 집 앞에서 끊기는 구간은 바로 바깥 아스팔트의 경사를 잇는다.
	var asphalt := 32.41-.242*x
	return maxf(top,ground if is_finite(ground) else asphalt)

func part_material(tint: String) -> Material:
	if tint=="stone":
		return stone
	return joinery(tint) if timber and tint in [OAK,WALNUT] else super.part_material(tint)

func build(wood: Texture2D,masonry: Material) -> void:
	stone = masonry
	timber = wood
	position = START
	rotation.y = -AXIS.angle()
	load_type()
	base()
	letter("坂 の 上 レ コ ー ド",Vector3(2.19,3.15,.208),.303,TEAL)
	letter("中 古 盤　・　買 取",Vector3(6.7,3.15,.208),.249,PAPER)
	for x: float in [2.19,6.7]:
		for i in range(5):
			piece(Vector3(x+(i-2)*.96,1.167,.067),Vector3(.038,2.19,.062),WALNUT)
		for h: float in [.11,1.78,2.25]:
			piece(Vector3(x,h,.068),Vector3(3.89,.064,.065),WALNUT)
	for y: float in [.91,1.17]:
		piece(Vector3(1.71,y,.071),Vector3(.038,.035,.142),WALNUT)
	for side: float in [-1.,1.]:
		span(Vector3(1.71,1.65,.056),Vector3(1.71+.15*side,1.5,.097),.009,.009,WALNUT)
	piece(Vector3(1.71,1.04,.139),Vector3(.042,.34,.048),OAK)
	piece(Vector3(1.71,1.04,.184),Vector3(.034,.34,.047),PAPER)
	letter("定休日",Vector3(1.71,1.42,.129),.084,INK)
	piece(Vector3(1.71,1.42,.101),Vector3(.38,.173,.034),PAPER)
	records(3.16,4,1)
	records(6.69,9,3)
	blade()
	finish_tubes(discs,32)
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 64.
		child.visibility_range_end_margin = 6.

func base() -> void:
	# 계단 아래 기초와 옹벽 사이를 닫고, 낮은 쪽에만 길이 방향으로 난간을 잇는다.
	piece(Vector3(2.75,-1.54,.57),Vector3(1.5,1.62,1.212),"stone")
	piece(Vector3(6.31,-1.18,.679),Vector3(5.47,2.36,1.266),"stone")
	piece(Vector3(8.96,-1.18,.18),Vector3(.18,2.36,2.14),"stone")
	piece(Vector3(6.31,.016,1.235),Vector3(5.54,.07,.185),"bbb09c")
	for i in range(6):
		var x := 3.63+i*1.066
		piece(Vector3(x,.48,1.235),Vector3(.044,.86,.044),TEAL)
		piece(Vector3(x,.064,1.235),Vector3(.105,.03,.098),TEAL)
	for y: float in [.21,.89]:
		piece(Vector3(6.295,y,1.235),Vector3(5.38,.045,.045),TEAL)
	for i in range(40):
		piece(Vector3(3.63+i*.13325,.55,1.235),Vector3(.014,.68,.014),TEAL)
	# 옆 마당에서 올라온 석축의 윗단을 진열대 아래로 감싼다.
	piece(Vector3(6.3,-.29,.71),Vector3(5.37,.58,1.02),"b2a691")
	# 동쪽 창 밑에 남은 폭 1 m의 돌출부를 돌과 화단으로 마무리한다.
	piece(Vector3(13.89,-.761,-1.478),Vector3(8.24,.605,.28),"stone",Basis(Vector3.UP,.212))
	piece(Vector3(9.49,-1.42,.06),Vector3(1.07,1.932,2.1),"stone")
	piece(Vector3(9.49,-.427,.08),Vector3(1.11,.076,2.13),"a39d90")
	piece(Vector3(9.53,-.28,.83),Vector3(.84,.226,.39),CLAY)
	piece(Vector3(9.53,-.16,.83),Vector3(.88,.058,.42),CLAY)
	piece(Vector3(9.53,-.13,.83),Vector3(.81,.015,.36),WALNUT)
	for i in range(11):
		var root := Vector3(9.18+i*.07,-.13,.83+sin(i*2.)*.112)
		var tip := root+Vector3(cos(i*3.)*.05,.26+.09*sin(i*5.),.035)
		span(root,tip,.012,.012,TEAL)
		for side: float in [-1.,1.]:
			span(root.lerp(tip,.43),tip+Vector3(side*.093,-.047,side*.056),.058,.014,"617739")
		tube(discs,tip,.047,.062,PAPER if i%3 else "d39f4c",.3,1.)
	for i in range(13):
		piece(Vector3(3.83+i*.412,.017,.699),Vector3(.407,.034,.99),"bfb5a5")

func records(x: float,count: int,seed_index: int) -> void:
	var width := count*.368+.065
	piece(Vector3(x,.74,.184),Vector3(width,1.388,.17),WALNUT)
	for side: float in [-1.,1.]:
		piece(Vector3(x+side*(width*.5-.066),-.078,.196),Vector3(.105,.296,.28),WALNUT)
	for j in range(4):
		piece(Vector3(x,.256+.382*j,.206),Vector3(width,.036,.329),OAK)
	for i in range(count):
		for j in range(3):
			var k := seed_index+i*7+j*11
			var pt := Vector3(x+.368*(i-(count-1)*.5),.438+.382*j,.299)
			piece(pt,Vector3(.32,.324,.042),PALETTE[k%6])
			var center := pt+Vector3(.033*sin(float(k)),.014,.024)
			if k%4==1:
				tube(discs,center,.146,.007,VINYL,0,PI*.5)
				tube(discs,center+Vector3.BACK*.005,.05,.006,PALETTE[(k+2)%6],0,PI*.5)
			else:
				tube(discs,center,.039+.021*(k%4),.006,PALETTE[(k+2)%6],0,PI*.5)
				for n in range(3):
					piece(pt+Vector3(0,-.062+n*.023,.032),Vector3(.293,.013,.005),
						PALETTE[(k+n+1)%6],Basis(Vector3.BACK,.28*sin(float(k))))
				piece(pt+Vector3(-.05,.126,.025),Vector3(.165,.013,.005),PAPER)

func blade() -> void:
	for y: float in [2.89,3.49]:
		piece(Vector3(8.75,y,.53),Vector3(.06,.055,1.09),TEAL)
	var center := Vector3(8.75,3.19,.794)
	tube(discs,center,.403,.094,VINYL,PI*.5)
	for side: float in [-1.,1.]:
		tube(discs,center+Vector3.RIGHT*.05*side,.189,.015,CLAY,PI*.5)
		tube(discs,center+Vector3.RIGHT*.061*side,.022,.014,PAPER,PI*.5)
		letter("音",center+Vector3(.063*side,.093,0),.116,PAPER,PI*.5*side)
