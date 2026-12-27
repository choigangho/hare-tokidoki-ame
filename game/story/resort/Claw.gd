class_name HareResortClaw extends HareResortFurniture
## 인형 뽑기 기계. 앞은 +Z. 집게를 옮겨 내리면 실제로 집어 올린다.
const WIDE := .36
const DEEP := .3
const FLOOR := .86
const TOP := 1.72
const HOLE := Vector2(-.27,.2)
## 여우 인형이 있는 자리
var prize_at := Vector2(.13,-.06)
var hand := Node3D.new()
var fingers: Array[Node3D] = []
var prize := Node3D.new()
var spot := HOLE
var held := false

func _ready() -> void:
	dice.seed = 5
	var pink := Color(.93,.45,.6)
	plank("plastic",Transform3D.IDENTITY,Vector3(-.45,0,-.42),Vector3(.45,.8,.42),pink)
	plank("plastic",Transform3D.IDENTITY,Vector3(-.45,.8,-.42),Vector3(.45,FLOOR,.42),Color(.97,.95,.9))
	plank("plastic",Transform3D.IDENTITY,Vector3(-.47,TOP+.05,-.44),Vector3(.47,2.05,.44),pink)
	var said := words("ぬいぐるみ",Transform3D(Basis.IDENTITY,Vector3(0,1.91,.445)),.15,Color(1.,.98,.9))
	said.shaded = false
	for x: float in [-.44,.41]:
		for z: float in [-.41,.38]:
			plank("steel",Transform3D.IDENTITY,Vector3(x,FLOOR,z),Vector3(x+.03,TOP+.05,z+.03))
	plank("cloth",Transform3D.IDENTITY,Vector3(-.44,FLOOR,-.41),Vector3(.44,TOP+.05,-.4),Color(.35,.6,.85))
	# 나오는 구멍과 조종판
	plank("dark",Transform3D.IDENTITY,Vector3(-.4,.2,.42),Vector3(-.08,.5,.425))
	soft("plastic",Transform3D(Basis(Vector3.RIGHT,.3),Vector3(.12,.84,.42)),Vector3(-.24,-.05,0),Vector3(.24,0,.2),.02,Color(.97,.95,.9))
	rod("steel",Vector3(.02,.83,.52),Vector3(.02,.93,.53),.01)
	spun("glaze",turned(Vector3(.02,.92,.53)),[Vector2(0,0),Vector2(.028,.025),Vector2(0,.05)],Color(.85,.1,.1),7)
	spun("glaze",turned(Vector3(.2,.81,.52)),[Vector2(.035,0),Vector2(.03,.025),Vector2(0,.03)],Color(.2,.7,.9),8)
	for i in 4:
		var h := [[-.15,-.02,-.15,.42]]
		for one: Array in h:
			plank("steel",Transform3D.IDENTITY,Vector3(HOLE.x-.13+i*.0,FLOOR,HOLE.y-.13),Vector3(HOLE.x+.13,FLOOR+.004,HOLE.y+.13),Color(.25,.25,.28))
	# 쌓인 인형들
	for i in 26:
		var p := Vector3(dice.randf_range(-.36,.36),FLOOR+.0+.04*(i%3),dice.randf_range(-.34,.3))
		if Vector2(p.x,p.z).distance_to(HOLE)<.2 or Vector2(p.x,p.z).distance_to(prize_at)<.12:
			continue
		doll(self,Transform3D(Basis.from_euler(Vector3(dice.randf_range(-.6,.6),dice.randf()*TAU,dice.randf_range(-.6,.6))),p),Color.from_hsv(dice.randf(),dice.randf_range(.2,.6),.85),.7,false)
	lump(Transform3D.IDENTITY,Vector3(-.45,0,-.42),Vector3(.45,2.,.44),"plastic")
	pour_all()
	var cover := BoxMesh.new()
	cover.size = Vector3(.88,TOP-FLOOR+.05,.82)
	show_mesh(cover,glass(Color(.85,.93,1.,.07)),Transform3D(Basis.IDENTITY,Vector3(0,(TOP+FLOOR)*.5+.02,0)),false)
	lamp(Vector3(0,TOP-.1,.1),1.6,.9,Color(1.,.95,.9))
	add_child(prize)
	fox(prize)
	prize.position = Vector3(prize_at.x,FLOOR+.07,prize_at.y)
	add_child(hand)
	part(hand,Vector3(.03,.09,.03),Vector3(0,0,0),Color(.75,.75,.78))
	part(hand,Vector3(.012,.9,.012),Vector3(0,.49,0),Color(.5,.5,.52))
	for i in 3:
		var turn := Node3D.new()
		turn.rotation.y = i*TAU/3.
		hand.add_child(turn)
		var finger := Node3D.new()
		turn.add_child(finger)
		part(finger,Vector3(.014,.1,.014),Vector3(.03,-.07,0),Color(.85,.85,.88)).rotation.z = .5
		part(finger,Vector3(.014,.07,.014),Vector3(.035,-.14,0),Color(.85,.85,.88)).rotation.z = -.5
		fingers.append(finger)
	open(1.)
	aim(0.)

static func part(home: Node3D,size: Vector3,at: Vector3,tint: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var form := BoxMesh.new()
	form.size = size
	made.mesh = form
	made.material_override = HareResortKit.paint(tint)
	made.position = at
	home.add_child(made)
	return made

## 귀 달린 둥근 인형
func doll(_home: Node3D,at: Transform3D,tint: Color,size: float,_own: bool) -> void:
	soft("cloth",at,Vector3(-.06,0,-.045)*size,Vector3(.06,.1,.045)*size,.03,tint)
	soft("cloth",at,Vector3(-.055,.09,-.05)*size,Vector3(.055,.18,.05)*size,.03,tint*1.05)
	for x: float in [-.04,.04]:
		soft("cloth",at,Vector3(x-.014,.17,-.01)*size,Vector3(x+.014,.215,.01)*size,.005,tint*.9)
	for x: float in [-.022,.022]:
		plank("dark",at,Vector3(x-.007,.13,.048)*size,Vector3(x+.007,.146,.053)*size)

## 아들이 고른 여우. 다른 데서도 똑같은 것을 쓴다.
static func fox(home: Node3D) -> void:
	var red := Color(.9,.42,.13)
	var pale := Color(.97,.93,.85)
	part(home,Vector3(.09,.1,.07),Vector3(0,.0,0),red)
	part(home,Vector3(.05,.07,.01),Vector3(0,-.005,.036),pale)
	part(home,Vector3(.11,.085,.085),Vector3(0,.09,.0),red)
	part(home,Vector3(.05,.035,.04),Vector3(0,.075,.055),pale)
	part(home,Vector3(.014,.012,.01),Vector3(0,.084,.078),Color(.08,.07,.07))
	for x: float in [-1.,1.]:
		var ear := part(home,Vector3(.034,.05,.016),Vector3(x*.036,.148,0),red)
		ear.rotation.z = -x*.25
		part(home,Vector3(.012,.014,.008),Vector3(x*.027,.1,.045),Color(.08,.07,.07))
		part(home,Vector3(.028,.05,.03),Vector3(x*.055,.01,.02),red)
		part(home,Vector3(.034,.03,.05),Vector3(x*.028,-.05,.03),Color(.3,.17,.1))
	var tail := part(home,Vector3(.035,.035,.09),Vector3(.05,-.02,-.06),red)
	tail.rotation.y = -.6
	part(home,Vector3(.037,.037,.03),Vector3(.075,-.02,-.105),pale)

func open(k: float) -> void:
	for one in fingers:
		one.rotation.z = .55*k

## 집게의 높이. 0 위, 1 바닥
func aim(down: float) -> void:
	hand.position = Vector3(spot.x,lerpf(TOP-.12,FLOOR+.24,down),spot.y)
	if held:
		prize.position = hand.position-Vector3(0,.24,0)

func slide(by: Vector2) -> void:
	spot = (spot+by).clamp(Vector2(-WIDE,-DEEP),Vector2(WIDE,DEEP))
	aim(0.)

func close_to() -> float:
	return spot.distance_to(prize_at)
