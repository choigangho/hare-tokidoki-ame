class_name HareDailySets extends HareResortKit
## 일상 부분의 세 자리: 회사 사무실(x 0), 집의 책상(x 40), 과장 집(x 80). 서로 멀리 떨어뜨려 한 장면에 둔다.
## 레트로 화면이라 작은 것은 만들지 않고 덩어리와 빛으로 알아보게 한다. 놓은 것의 자리는 spots 에 적는다.
const TALL := 2.6
var spots := {}
## 여닫거나 켜고 끄는 것
var bath_door := Node3D.new()
var front_door := Node3D.new()
var lids: Array[MeshInstance3D] = []
var roll: MeshInstance3D
var bath_light: OmniLight3D
var screen: MeshInstance3D
var copier_light: MeshInstance3D
var lamps := {}

func glow(at: Transform3D,size: Vector2,tint: Color,power := 1.) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.BLACK
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = power
	return show_mesh(mesh,mat,at,false)

func slab(kind: String,x0: float,y0: float,z0: float,x1: float,y1: float,z1: float,tint := Color.WHITE,solid := true) -> void:
	box(kind,Vector3(x0,y0,z0),Vector3(x1,y1,z1),tint,solid)

## 벽 한 줄. gaps 는 [시작, 끝, 위 높이]
func partition(along_x: bool,fixed: float,from: float,to: float,kind: String,tint: Color,gaps := []) -> void:
	var at := from
	for gap: Array in gaps+[[to,to,0.]]:
		if gap[0]-at>.01:
			if along_x:
				slab(kind,at,0,fixed-.05,gap[0],TALL,fixed+.05,tint)
			else:
				slab(kind,fixed-.05,0,at,fixed+.05,TALL,gap[0],tint)
		if gap[1]>gap[0]:
			if along_x:
				slab(kind,gap[0],gap[2],fixed-.05,gap[1],TALL,fixed+.05,tint)
			else:
				slab(kind,fixed-.05,gap[2],gap[0],fixed+.05,TALL,gap[1],tint)
		at = gap[1]

func face(x: float,y: float,z: float,yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),Vector3(x,y,z))

func build() -> void:
	# 벽과 나무의 결은 이 해상도에서 덩어리로 뭉쳐 보이니 눌러 둔다.
	for kind: String in ["plaster","wood"]:
		var paint := skin(kind) as StandardMaterial3D
		paint.normal_scale = .03
		paint.albedo_color = Color(.95,.94,.92) if kind=="plaster" else Color(.52,.44,.35)
	office()
	study()
	flat()
	pour_all()

# --- 회사 ---

func desk(x: float,z: float,way: float,mess: int) -> void:
	# way 1 이면 +z 쪽에 앉는다.
	slab("plastic",x-.6,.68,z-.35,x+.6,.72,z+.35,Color(.80,.78,.72))
	for side: float in [-1.,1.]:
		slab("steel",x+side*.57-.02,0,z-.32,x+side*.57+.02,.68,z+.32,Color(.55,.55,.55))
	slab("steel",x+.2,.1,z-.3,x+.55,.66,z+.3,Color(.62,.62,.60),false)
	slab("plastic",x-.26,.80,z-way*.16-.03,x+.26,1.14,z-way*.16+.03,Color(.13,.13,.14))
	slab("plastic",x-.05,.72,z-way*.18-.03,x+.05,.82,z-way*.18+.03,Color(.13,.13,.14),false)
	glow(face(x,.97,z+way*(.035-.16),0. if way>0. else 180.),Vector2(.46,.29),Color(.55,.68,.78),.8)
	slab("plastic",x-.22,.72,z+way*.06-.07,x+.2,.74,z+way*.06+.07,Color(.72,.70,.64),false)
	for k in mess:
		var h := .72+.05*k
		slab("mat",x-.55+.03*(k%2),h,z-.24,x-.3+.03*(k%2),h+.045,z+.1,[Color(.93,.92,.87),Color(.55,.66,.80),Color(.86,.74,.5)][k%3],false)
	chair(x,z+way*.72,way,Color(.22,.30,.42))

func chair(x: float,z: float,way: float,tint: Color) -> void:
	slab("mat",x-.23,.42,z-.23,x+.23,.50,z+.23,tint,false)
	slab("mat",x-.21,.56,z+way*.21-.03,x+.21,.98,z+way*.21+.03,tint,false)
	slab("steel",x-.03,.06,z-.03,x+.03,.42,z+.03,Color(.3,.3,.3),false)
	slab("steel",x-.25,.03,z-.03,x+.25,.07,z+.03,Color(.2,.2,.2),false)

func office() -> void:
	slab("carpet",0,-.1,0,12,0,8.5,Color(.72,.86,1.05))
	slab("board",0,TALL,0,12,TALL+.1,8.5)
	var wall := Color(.95,.95,.90)
	partition(true,0,0,12,"plaster",wall,[[1.2,10.8,2.3]])
	partition(true,8.5,0,12,"plaster",wall)
	partition(false,0,0,8.5,"plaster",wall)
	partition(false,12,0,8.5,"plaster",wall)
	# 창: 낮은 턱과 바깥의 흰 하늘
	slab("plaster",1.2,0,-.05,10.8,.9,.05,wall)
	glow(face(6,1.6,-.02,0),Vector2(9.6,1.4),Color(.80,.88,.95),1.1)
	for i in 7:
		slab("steel",1.2+i*1.6-.03,.9,-.02,1.2+i*1.6+.03,2.3,.06,Color(.75,.75,.75),false)
	block("plaster",Vector3(1.2,.9,-.1),Vector3(10.8,2.3,-.03))
	# 섬처럼 붙은 책상 여섯
	for i in 3:
		desk(4.4+i*1.22,3.35,-1.,[3,1,5][i])
		desk(4.4+i*1.22,4.07,1.,[2,6,0][i])
	spots["my_desk"] = Vector3(6.84,.95,4.0)
	spots["my_seat"] = Vector3(6.84,0,4.95)
	spots["clerk"] = Vector3(5.62,0,4.75)
	spots["clerk_yaw"] = 180.
	# 과장 자리: 섬 끝에 가로로
	slab("plastic",3.0,.68,3.1,3.65,.72,4.3,Color(.80,.78,.72))
	slab("steel",3.04,0,3.14,3.6,.68,4.26,Color(.5,.5,.48))
	slab("plastic",3.3,.80,3.45,3.36,1.14,3.95,Color(.13,.13,.14),false)
	# 과장은 앉은 채 돌아보므로 등받이 없는 의자
	slab("mat",2.3,.42,3.47,2.76,.50,3.93,Color(.2,.2,.22),false)
	slab("steel",2.5,.03,3.67,2.56,.42,3.73,Color(.3,.3,.3),false)
	spots["kacho_desk"] = Vector3(3.3,.9,3.7)
	spots["kacho"] = Vector3(2.5,0,3.7)
	# 부장 자리: 창가에 큰 책상
	slab("veneer",9.2,.70,1.6,9.95,.75,3.4)
	slab("veneer",9.25,0,1.65,9.9,.70,3.35)
	slab("plastic",9.5,.75,2.0,9.56,1.12,2.5,Color(.13,.13,.14),false)
	slab("glaze",9.35,.75,3.0,9.45,.86,3.1,Color(.9,.4,.3),false)
	chair(10.6,2.5,1.,Color(.16,.12,.1))
	spots["bucho_desk"] = Vector3(9.3,1.0,2.5)
	spots["bucho"] = Vector3(10.35,0,2.5)
	# 복사기. 종이 한 장이 붙어 있다.
	slab("plastic",10.9,0,6.2,11.7,.95,7.0,Color(.80,.80,.76))
	slab("plastic",10.95,.95,6.25,11.65,1.08,6.95,Color(.40,.42,.44))
	slab("plastic",10.6,.62,6.35,10.95,.66,6.85,Color(.72,.72,.68),false)
	copier_light = glow(face(10.885,.86,6.4,-90),Vector2(.12,.06),Color(.9,.15,.1),2.)
	var note := glow(face(10.86,.81,6.72,-90),Vector2(.34,.22),Color(.9,.87,.7),.5)
	note.position.x = 10.885
	words("故障中",face(10.875,.84,6.72,-90),.10,Color(.75,.1,.08))
	words("三年目",face(10.875,.75,6.72,-90),.05,Color(.2,.2,.2))
	spots["copier"] = Vector3(10.95,.95,6.6)
	# 자판기
	slab("steel",.06,0,5.2,.75,1.85,6.3,Color(.80,.16,.13))
	glow(face(.77,1.35,5.75,90),Vector2(.85,.7),Color(.95,.95,.88),1.4)
	for i in 5:
		for k in 2:
			slab("glaze",.76,1.08+k*.33,5.38+i*.17,.83,1.26+k*.33,5.46+i*.17,[Color(.3,.15,.08),Color(.2,.5,.3),Color(.85,.7,.2),Color(.75,.2,.2),Color(.3,.4,.7)][(i+k*2)%5],false)
	slab("dark",.74,.28,5.35,.79,.52,6.0,Color.WHITE,false)
	spots["vending"] = Vector3(.8,.55,5.75)
	spots["cans"] = Vector3(1.0,0,5.75)
	lamps["vending"] = lamp(Vector3(1.4,1.4,5.75),2.6,.5,Color(.9,.95,1.))
	# 서류장과 화분, 달력
	for i in 4:
		slab("steel",.06+i*.0,0,.3+i*.95,.5,1.7,1.2+i*.95,Color(.66,.68,.66))
	slab("glaze",11.2,0,.4,11.6,.4,.8,Color(.9,.9,.88))
	for i in 6:
		slab("mat",11.36+.12*sin(i*2.),.4+i*.13,.56+.12*cos(i*2.),11.5+.12*sin(i*2.),.9+i*.13,.66+.12*cos(i*2.),Color(.16,.34,.14),false)
	words("今月の目標",face(7.2,2.05,8.44,180),.14,Color(.2,.2,.25))
	words("がんばる",face(7.2,1.8,8.44,180),.2,Color(.7,.12,.1))
	slab("white",6.4,1.55,8.43,8.0,2.25,8.46,Color(1,1,1),false)
	# 드나드는 문
	slab("veneer",1.2,0,8.42,2.1,2.1,8.46)
	slab("brass",1.95,1.0,8.36,2.02,1.05,8.42,Color.WHITE,false)
	spots["office_door"] = Vector3(1.65,0,7.6)
	spots["door_out"] = Vector3(1.65,1.1,8.4)
	for i in 3:
		for k in 2:
			slab("white",2.2+i*3.5,TALL-.03,2.2+k*3.8,3.6+i*3.5,TALL-.005,2.5+k*3.8,Color(1,1,1),false)
			glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(2.9+i*3.5,TALL-.035,2.35+k*3.8)),Vector2(1.36,.26),Color(.93,.97,1.),2.)
			lamp(Vector3(2.9+i*3.5,2.35,2.35+k*3.8),5.5,.62,Color(.92,.96,1.))

# --- 집의 책상 ---

func study() -> void:
	var o := 40.
	slab("wood",o,-.1,0,o+3.4,0,4.2,Color(.9,.8,.7))
	slab("board",o,TALL,0,o+3.4,TALL+.1,4.2)
	var wall := Color(.86,.80,.70)
	partition(true,0,o,o+3.4,"plaster",wall)
	partition(true,4.2,o,o+3.4,"plaster",wall,[[o+.5,o+1.35,2.05]])
	partition(false,o,0,4.2,"plaster",wall)
	partition(false,o+3.4,0,4.2,"plaster",wall)
	slab("wood",o+.5,0,4.2,o+1.35,2.05,4.24,Color(.7,.6,.5))
	slab("wood",o+1.1,.68,.1,o+2.5,.73,.75,Color(.75,.6,.45))
	for x: float in [1.13,2.43]:
		slab("wood",o+x,0,.12,o+x+.04,.68,.72,Color(.7,.55,.4))
	slab("plastic",o+1.5,.80,.18,o+2.1,1.22,.24,Color(.08,.08,.09))
	slab("plastic",o+1.7,.73,.16,o+1.9,.80,.3,Color(.08,.08,.09),false)
	screen = glow(face(o+1.8,1.01,.245,0),Vector2(.54,.36),Color(.45,.58,.78),.75)
	slab("plastic",o+1.55,.73,.45,o+2.0,.75,.6,Color(.2,.2,.2),false)
	chair(o+1.8,1.15,1.,Color(.25,.2,.18))
	# 아이가 두고 간 것들과 책장
	slab("wood",o+2.95,0,1.2,o+3.35,1.8,3.0,Color(.7,.55,.4))
	for i in 3:
		for k in 9:
			slab("mat",o+2.93,.15+i*.55,1.25+k*.185,o+3.0,.52+i*.55-.05*((k*7+i)%3),1.41+k*.185,Color.from_hsv(fposmod(k*.17+i*.3,1.),.45,.5),false)
	slab("glaze",o+.5,0,1.6,o+.72,.16,2.0,Color(.85,.25,.2),false)
	slab("glaze",o+.54,.16,1.7,o+.68,.27,1.9,Color(.25,.4,.75),false)
	slab("mat",o+.15,0,2.6,o+.5,.3,3.1,Color(.8,.7,.3),false)
	lamps["screen"] = lamp(Vector3(o+1.8,1.1,.75),3.4,.75,Color(.62,.76,1.),true)
	lamps["hall"] = lamp(Vector3(o+1.,1.9,3.9),2.6,.22,Color(1.,.75,.45))
	spots["pc"] = Vector3(o+1.8,1.0,.3)
	spots["study_in"] = Vector3(o+1.0,0,3.6)

# --- 과장 집 ---

func flat() -> void:
	var o := 80.
	var wall := Color(.90,.89,.85)
	slab("wood",o,-.1,0,o+7,0,9.1,Color(.8,.72,.6))
	slab("tile",o+2.95,-.1,9.1,o+4.05,-.08,10.3,Color(.5,.48,.45))
	slab("board",o,TALL,0,o+7,TALL+.1,10.3)
	# 거실 겸 부엌
	partition(true,0,o,o+7,"plaster",wall)
	partition(false,o,0,5,"plaster",wall)
	partition(false,o+7,0,5,"plaster",wall)
	partition(true,5,o,o+7,"plaster",wall,[[o+3.05,o+3.95,2.05]])
	# 복도
	partition(false,o+2.95,5,10.3,"plaster",wall,[[5.7,6.5,2.05]])
	partition(false,o+4.05,5,10.3,"plaster",wall)
	partition(true,10.3,o+2.95,o+4.05,"plaster",wall,[[o+3.08,o+3.92,2.1]])
	# 침실 문(잠겨 있다)
	slab("wood",o+3.97,0,6.9,o+4.01,2.05,7.7,Color(.62,.5,.4),false)
	spots["bedroom"] = Vector3(o+3.95,1.0,7.3)
	front_door.position = Vector3(o+3.08,0,10.3)
	add_child(front_door)
	leaf(front_door,.84,2.1,Color(.30,.36,.36))
	spots["entry"] = Vector3(o+3.5,-.0,9.5)
	spots["front"] = Vector3(o+3.5,1.0,10.2)
	# 신발장 위의 열쇠 접시, 신발은 한 켤레
	slab("wood",o+3.05,0,8.3,o+3.19,.9,9.0,Color(.7,.6,.5))
	slab("dark",o+3.55,-.08,9.6,o+3.64,-.0,9.85,Color.WHITE,false)
	slab("dark",o+3.68,-.08,9.6,o+3.77,-.0,9.85,Color.WHITE,false)
	# 부엌
	slab("steel",o+.05,0,.05,o+.75,1.8,.75,Color(.82,.83,.82))
	slab("steel",o+.76,.9,.12,o+.79,1.5,.15,Color(.4,.4,.4),false)
	spots["fridge"] = Vector3(o+.6,1.2,.75)
	slab("white",o+.05,0,.8,o+.65,.85,3.2,Color(.85,.83,.78))
	slab("steel",o+.05,.85,.8,o+.67,.88,3.2,Color(.7,.7,.7))
	slab("steel",o+.15,.80,1.5,o+.55,.89,2.1,Color(.35,.35,.36),false)
	# 식탁
	slab("wood",o+2.1,.68,1.7,o+3.4,.72,2.5,Color(.7,.55,.4))
	for x: float in [2.14,3.32]:
		for z: float in [1.74,2.42]:
			slab("wood",o+x,0,z,o+x+.04,.68,z+.04,Color(.6,.45,.35))
	chair(o+2.7,2.95,1.,Color(.4,.3,.22))
	# 달력과 전단지가 붙은 벽
	calendar(Vector3(o+2.75,1.55,.06))
	flyers(Vector3(o+4.6,1.5,.06))
	# 경품 상자
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var at := 0.
	for i in 4:
		var y := 0.
		for k in 4-i%2:
			var w := dice.randf_range(.26,.34)
			var h := dice.randf_range(.18,.36)
			slab("mat",o+6.6-w,y,1.0+i*.68-.02,o+6.6+.3,y+h,1.0+i*.68+w*1.7,[Color(.75,.58,.38),Color(.93,.92,.88),Color(.72,.2,.18),Color(.25,.4,.6)][(i*3+k)%4])
			if k%2==0:
				words("当選",face(o+6.6-w-.012,y+h*.5,1.0+i*.68+w*.8,-90),.10,Color(.85,.1,.1) if (i*3+k)%4!=2 else Color(1,1,.9))
			y += h+.004
	spots["prizes"] = Vector3(o+6.3,.7,2.2)
	# 사료 포대. 밥그릇은 없다.
	for i in 3:
		slab("mat",o+4.3+i*.42,0,4.45,o+4.66+i*.42,.62,4.85,[Color(.85,.6,.2),Color(.3,.5,.35),Color(.85,.6,.2)][i])
	words("ねこ",face(o+4.48,.36,4.44,180),.14,Color(.25,.12,.05))
	words("いぬ",face(o+4.9,.36,4.44,180),.14,Color(.95,.95,.9))
	words("ねこ",face(o+5.32,.36,4.44,180),.14,Color(.25,.12,.05))
	spots["feed"] = Vector3(o+4.9,.5,4.45)
	# 책상
	slab("wood",o+1.0,.68,4.2,o+2.4,.72,4.85,Color(.6,.45,.35))
	slab("wood",o+1.04,0,4.25,o+1.5,.68,4.8,Color(.6,.45,.35))
	slab("plastic",o+1.65,.72,4.5,o+1.95,.78,4.7,Color(.85,.83,.76),false)
	spots["phone"] = Vector3(o+1.8,.8,4.5)
	# 세면장
	slab("vinyl",o+1.2,-.02,5.05,o+2.95,.004,7.05,Color(.72,.76,.76))
	partition(false,o+1.2,5,9.1,"plaster",wall)
	partition(true,7.1,o+1.2,o+3,"tile",Color(.93,.95,.95),[[o+1.75,o+2.45,2.0]])
	slab("white",o+1.26,0,5.3,o+1.75,.78,6.1,Color(.9,.9,.88))
	slab("glaze",o+1.26,.78,5.3,o+1.78,.84,6.1,Color(.96,.96,.95))
	glow(face(o+1.262,1.5,5.7,90),Vector2(.6,.7),Color(.35,.42,.43),.35)
	slab("white",o+1.26,1.0,6.2,o+1.55,1.03,6.95,Color(.9,.9,.88),false)
	slab("mat",o+1.28,1.03,6.35,o+1.52,1.05,6.7,Color(.80,.62,.36),false)
	spots["papers"] = Vector3(o+1.4,1.05,6.5)
	# 욕실
	slab("tile",o+1.2,-.05,7.1,o+2.95,.01,9.05,Color(.70,.78,.80))
	partition(true,9.1,o+1.2,o+3,"tile",Color(.93,.95,.95))
	slab("tile",o+1.25,0,7.15,o+1.27,TALL,9.05,Color(.93,.95,.95),false)
	slab("tile",o+2.93,0,7.15,o+2.95,TALL,9.05,Color(.93,.95,.95),false)
	bath_door.position = Vector3(o+1.75,0,7.1)
	add_child(bath_door)
	leaf(bath_door,.70,2.0,Color(.74,.80,.80))
	spots["bath_door"] = Vector3(o+2.2,1.1,7.1)
	spots["switch"] = Vector3(o+2.62,1.2,7.04)
	slab("white",o+2.58,1.12,7.02,o+2.66,1.26,7.05,Color(1,1,1),false)
	# 욕조: 속이 빈 통
	var white := Color(.92,.93,.90)
	slab("glaze",o+1.27,0,8.2,o+2.93,.56,8.28,white)
	slab("glaze",o+1.27,0,8.97,o+2.93,.56,9.05,white)
	slab("glaze",o+1.27,0,8.28,o+1.35,.56,8.97,white)
	slab("glaze",o+2.85,0,8.28,o+2.93,.56,8.97,white)
	slab("glaze",o+1.35,0,8.28,o+2.85,.12,8.97,white)
	spots["tub"] = Vector3(o+2.1,.55,8.55)
	bath_light = lamp(Vector3(o+2.1,2.3,7.9),3.6,0.,Color(.85,.95,1.),true)
	# 접었다 펴는 욕조 덮개. 판 열 장이 차례로 말린다.
	for i in 10:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.145,.022,.86)
		var skin_ := StandardMaterial3D.new()
		skin_.albedo_color = Color(.80,.86,.88)
		lids.append(show_mesh(mesh,skin_,Transform3D(Basis.IDENTITY,Vector3(o+1.40+i*.155,.575,8.62))))
	var spool := CylinderMesh.new()
	spool.top_radius = .05
	spool.bottom_radius = .05
	spool.height = .86
	spool.radial_segments = 10
	roll = show_mesh(spool,lids[0].material_override,Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(o+2.9,.62,8.62)))
	roll.visible = false
	lamp(Vector3(o+3.5,2.2,2.3),6.5,.85,Color(1.,.86,.66),true)
	lamp(Vector3(o+3.5,2.3,7.4),4.2,.5,Color(1.,.86,.66))
	lamps["wash"] = lamp(Vector3(o+2.2,2.2,6.0),2.8,.35,Color(1.,.95,.86))

func leaf(home: Node3D,wide: float,tall: float,tint: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(wide,tall,.04)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = .5
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = paint
	shown.position = Vector3(wide*.5,tall*.5,0)
	home.add_child(shown)
	var knob := MeshInstance3D.new()
	var ball := BoxMesh.new()
	ball.size = Vector3(.12,.03,.13)
	knob.mesh = ball
	knob.position = Vector3(wide-.1,1.0,0)
	home.add_child(knob)
	var solid := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	form.shape = shape
	form.position = shown.position
	solid.add_child(form)
	home.add_child(solid)

## 달력: 발자국 동그라미를 친 날과, 그 이틀 뒤마다 적힌 작은 횡재
func calendar(at: Vector3) -> void:
	slab("white",at.x-.42,at.y-.42,at.z-.01,at.x+.42,at.y+.42,at.z,Color(1,1,.97),false)
	words("十一月",Transform3D(Basis.IDENTITY,at+Vector3(0,.33,.004)),.09,Color(.75,.15,.12))
	for row in 5:
		for day in 7:
			var n := row*7+day+1
			if n>30:
				continue
			var p := at+Vector3(-.33+day*.11,.2-row*.125,.004)
			words(str(n),Transform3D(Basis.IDENTITY,p),.045,Color(.25,.25,.28))
			if n in [3,9,17,24]:
				words("●",Transform3D(Basis.IDENTITY,p+Vector3(0,-.045,.001)),.05,Color(.12,.12,.14))
			elif n in [5,11,19,26]:
				words("★",Transform3D(Basis.IDENTITY,p+Vector3(0,-.045,.001)),.05,Color(.88,.55,.05))
	spots["calendar"] = at

func flyers(at: Vector3) -> void:
	for i in 6:
		var p := at+Vector3((i%3-1)*.34,.22-(i/3)*.44,0)
		slab("white",p.x-.15,p.y-.2,at.z-.01,p.x+.15,p.y+.2,at.z,[Color(1,1,.94),Color(.96,.94,.80),Color(1,.95,.95)][i%3],false)
		words("さがしています",Transform3D(Basis.IDENTITY,p+Vector3(0,.15,.004)),.036,Color(.75,.1,.1))
		slab("mat",p.x-.09,p.y-.09,at.z,p.x+.09,p.y+.09,at.z+.003,[Color(.75,.5,.25),Color(.15,.15,.15),Color(.6,.6,.58),Color(.85,.8,.7),Color(.4,.28,.2),Color(.7,.45,.3)][i],false)
		for ear: float in [-.05,.05]:
			slab("mat",p.x+ear-.02,p.y+.09,at.z,p.x+ear+.02,p.y+.115,at.z+.003,[Color(.75,.5,.25),Color(.15,.15,.15),Color(.6,.6,.58),Color(.85,.8,.7),Color(.4,.28,.2),Color(.7,.45,.3)][i],false)
		words("名前  "+["みかん","クロ","そら","もち","チャチャ","ごん"][i],Transform3D(Basis.IDENTITY,p+Vector3(0,-.15,.004)),.036,Color(.15,.15,.15))
	spots["flyers"] = at
