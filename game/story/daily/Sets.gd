class_name HareDailySets extends HareResortKit
## 일상 부분의 세 자리: 회사(x 0, 지하 주차장은 z 30), 우리 집(x 40), 과장 집(x 80). 서로 멀리 떨어뜨려 한 장면에 둔다.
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
## 승강기 문 두 짝씩 [위층, 지하]
var lifts: Array[Node3D] = []
var archive_lamps: Array[OmniLight3D] = []
var archive_tubes: Array[MeshInstance3D] = []
var garage_lamps: Array[OmniLight3D] = []
var garage_tubes: Array[MeshInstance3D] = []
var cubicle := Node3D.new()
var bed_door := Node3D.new()
var son_door := Node3D.new()
var sink_water: MeshInstance3D
var tap: MeshInstance3D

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
	corridor()
	washroom()
	archive()
	garage()
	study()
	house()
	flat()
	outside()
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
	partition(true,8.5,0,12,"plaster",wall,[[1.2,2.1,2.1]])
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
		desk(4.4+i*1.22,4.07,1.,[0,6,0][i])
	# 석 달째 빈 하라다의 자리: 꺼진 화면, 엎어 놓은 액자, 팔월에서 멈춘 달력
	slab("dark",4.12,.80,3.93,4.68,1.15,3.95,Color.WHITE,false)
	slab("wood",4.72,.72,4.0,4.92,.745,4.18,Color(.6,.45,.3),false)
	slab("white",3.86,.72,3.9,4.04,.94,3.93,Color(1,1,.97),false)
	words("八月",face(3.95,.88,3.935,0),.05,Color(.75,.15,.1))
	slab("white",4.3,.72,4.28,4.56,.76,4.34,Color(.95,.95,.92),false)
	words("原田",face(4.43,.745,4.345,0),.035,Color(.15,.15,.15))
	spots["harada"] = Vector3(4.4,.85,4.2)
	# 칸막이와 기둥, 천장을 가로지르는 배관. 부장 자리는 유리로 둘러 있다.
	for x: float in [.15,6.0,11.55]:
		slab("plaster",x,0,4.85 if x==6.0 else 7.9,x+.42,TALL,5.27 if x==6.0 else 8.4,wall)
	slab("steel",0,2.32,5.45,12,2.5,5.75,Color(.72,.73,.72),false)
	slab("steel",3.0,2.38,0,3.3,2.52,8.5,Color(.68,.69,.68),false)
	slab("steel",8.35,0,.2,8.4,.95,3.6,Color(.62,.60,.56))
	slab("steel",8.35,1.85,.2,8.4,1.9,3.6,Color(.62,.60,.56),false)
	for z: float in [.2,1.9,3.55]:
		slab("steel",8.35,0,z,8.4,1.9,z+.05,Color(.62,.60,.56))
	for i in 5:
		slab("mat",8.42,.95,.35+i*.6,8.47,1.12+.05*(i%3),.62+i*.6,[Color(.5,.2,.2),Color(.25,.35,.5),Color(.8,.76,.6)][i%3],false)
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
	# 회의 자리: 둥근 상 대신 붙여 놓은 책상, 접는 의자, 실적표
	slab("plastic",7.3,.68,6.35,9.1,.72,7.35,Color(.86,.84,.78))
	for at: Vector2 in [Vector2(7.36,6.4),Vector2(9.,6.4),Vector2(7.36,7.26),Vector2(9.,7.26)]:
		slab("steel",at.x,0,at.y,at.x+.04,.68,at.y+.04,Color(.55,.55,.55))
	chair(7.8,6.05,-1.,Color(.30,.30,.33))
	chair(8.6,7.7,1.,Color(.30,.30,.33))
	slab("white",7.6,.72,6.6,7.9,.75,7.0,Color(1,1,.96),false)
	slab("glaze",8.7,.72,6.7,8.78,.81,6.78,Color(.3,.5,.7),false)
	slab("steel",9.35,.75,8.40,11.0,1.95,8.44,Color(.75,.75,.75))
	slab("white",9.40,.80,8.37,10.95,1.90,8.40,Color(1.05,1.05,1.05),false)
	for i in 6:
		slab("mat",9.55+i*.23,.95,8.355,9.68+i*.23,.98+[.62,.45,.71,.38,.04,.52][i],8.37,Color(.80,.15,.12) if i==4 else Color(.25,.42,.68),false)
	words("営業成績",face(10.17,1.76,8.35,180),.10,Color(.15,.15,.2))
	# 쌓아 둔 종이 상자, 우산꽂이, 정수기
	for i in 3:
		slab("mat",11.2,i*.32,3.6+.04*i,11.75,.31+i*.32,4.3-.03*i,[Color(.72,.56,.36),Color(.68,.52,.34),Color(.76,.60,.40)][i])
	slab("white",.12,0,6.6,.48,1.0,7.0,Color(1,1,1))
	slab("glaze",.16,1.0,6.64,.44,1.42,6.96,Color(.45,.65,.85))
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
	slab("veneer",1.12,0,7.6,1.17,2.1,8.42)
	slab("brass",1.17,1.0,7.68,1.22,1.05,7.78,Color.WHITE,false)
	spots["office_door"] = Vector3(1.65,0,7.6)
	for i in 3:
		for k in 2:
			slab("white",2.2+i*3.5,TALL-.03,2.2+k*3.8,3.6+i*3.5,TALL-.005,2.5+k*3.8,Color(1,1,1),false)
			glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(2.9+i*3.5,TALL-.035,2.35+k*3.8)),Vector2(1.36,.26),Color(.93,.97,1.),2.)
			lamp(Vector3(2.9+i*3.5,2.35,2.35+k*3.8),5.5,.62,Color(.92,.96,1.))


# --- 회사: 복도, 화장실, 자료실, 지하 주차장 ---

const DOWN := 30.

func lift(z: float,floor_: String) -> void:
	var tint := Color(.70,.68,.62)
	slab("darkstone",-3.3,-.1,z+8.8,-1.5,0,z+10.4)
	slab("steel",-3.3,2.35,z+8.8,-1.5,2.45,z+10.4,tint)
	slab("steel",-3.35,0,z+8.75,-3.3,2.4,z+10.45,tint)
	slab("steel",-3.3,0,z+8.75,-1.5,2.4,z+8.8,tint)
	slab("steel",-3.3,0,z+10.4,-1.5,2.4,z+10.45,tint)
	slab("brass",-3.28,.88,z+8.82,-1.6,.93,z+8.87,Color.WHITE,false)
	slab("brass",-3.28,.88,z+10.33,-1.6,.93,z+10.38,Color.WHITE,false)
	glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-2.4,2.34,z+9.6)),Vector2(.9,.9),Color(1.,.93,.78),1.6)
	lamp(Vector3(-2.4,2.1,z+9.6),2.4,.6,Color(1.,.92,.78))
	words(floor_,face(-1.44,2.25,z+9.6,90),.16,Color(.95,.45,.15))
	for side: float in [-1.,1.]:
		var door := Node3D.new()
		door.position = Vector3(-1.47,0,z+9.6+side*.25)
		add_child(door)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.04,2.1,.5)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(.55,.54,.50)
		paint.metallic = .5
		paint.roughness = .45
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		shown.material_override = paint
		shown.position.y = 1.05
		door.add_child(shown)
		door.add_child(hard(Vector3(.06,2.1,.5),Vector3(0,1.05,0)))
		lifts.append(door)

func hard(size: Vector3,at: Vector3) -> StaticBody3D:
	var solid := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	form.shape = shape
	form.position = at
	solid.add_child(form)
	return solid

func corridor() -> void:
	var wall := Color(.88,.88,.82)
	slab("terrazzo",-1.5,-.1,8.5,12,0,10.65)
	slab("board",-1.5,TALL-.12,8.5,12,TALL,10.65)
	partition(true,8.5,-1.5,0,"plaster",wall)
	partition(true,10.6,-1.5,12,"plaster",wall,[[3.0,3.9,2.1],[8.2,9.1,2.1]])
	partition(false,-1.5,8.5,10.6,"steel",Color(.72,.70,.64),[[9.1,10.1,2.1]])
	lift(0.,"8")
	spots["lift_in"] = Vector3(-2.5,0,9.6)
	spots["lift"] = Vector3(-1.4,1.1,8.95)
	slab("steel",-1.44,1.0,8.9,-1.41,1.25,9.02,Color(.3,.3,.3),false)
	glow(face(-1.40,1.15,8.96,90),Vector2(.05,.05),Color(1.,.6,.2),2.)
	# 동쪽 끝의 창
	slab("plaster",11.95,0,8.5,12.05,.9,10.6,wall)
	slab("plaster",11.95,2.1,8.5,12.05,TALL,10.6,wall)
	glow(face(12.02,1.5,9.55,-90),Vector2(2.0,1.2),Color(.75,.84,.92),1.)
	block("plaster",Vector3(11.98,.9,8.5),Vector3(12.05,2.1,10.6))
	slab("steel",11.9,.9,9.52,11.97,2.1,9.58,Color(.7,.7,.7),false)
	# 게시판
	slab("wood",4.6,1.0,8.56,6.6,2.05,8.6,Color(.8,.65,.45),false)
	for row: Array in [[4.72,1.12,.5,.72,Color(1,1,.95)],[5.3,1.35,.42,.58,Color(.95,.9,.7)],[5.82,1.08,.62,.84,Color(1,1,1)],[5.28,1.06,.44,.24,Color(.8,.9,.95)]]:
		slab("white",row[0],row[1],8.6,row[0]+row[2],row[1]+row[3],8.61,row[4],false)
	words("お知らせ",face(6.13,1.8,8.615,0),.08,Color(.75,.12,.1))
	words("二号店",face(6.13,1.62,8.615,0),.07,Color(.2,.2,.25))
	words("無事故 三一年",face(4.97,1.66,8.615,0),.05,Color(.15,.4,.2))
	spots["board"] = Vector3(6.0,1.55,8.62)
	# 배관이 드러난 천장, 소화전, 우산꽂이, 긴 의자
	slab("steel",-1.5,2.25,8.7,12,2.37,8.85,Color(.7,.7,.68),false)
	slab("steel",9.6,.5,10.45,10.3,1.3,10.56,Color(.75,.15,.12))
	glow(Transform3D(Basis(Vector3.UP,PI),Vector3(9.95,1.42,10.5)),Vector2(.12,.12),Color(1.,.15,.1),1.6)
	slab("steel",2.3,0,8.62,2.7,.5,8.9,Color(.35,.36,.38))
	slab("mat",7.2,.36,8.6,8.9,.44,9.05,Color(.35,.22,.18))
	slab("steel",7.3,0,8.65,7.36,.36,9.0,Color(.3,.3,.3),false)
	slab("steel",8.74,0,8.65,8.8,.36,9.0,Color(.3,.3,.3),false)
	words("便所",face(3.45,2.28,10.54,180),.13,Color(.2,.2,.25))
	words("資料室",face(8.65,2.28,10.54,180),.13,Color(.2,.2,.25))
	for i in 3:
		var x := 1.2+i*4.
		glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(x,TALL-.13,9.6)),Vector2(1.2,.2),Color(.9,.97,.95),1.5)
		lamp(Vector3(x,2.2,9.6),4.4,.5,Color(.9,.97,.94))

func washroom() -> void:
	var wall := Color(.80,.86,.84)
	slab("tile",1.5,-.1,10.65,5.2,.004,14.4,Color(.62,.70,.70))
	slab("board",1.5,2.4,10.65,5.2,2.5,14.4)
	partition(false,1.45,10.6,14.4,"tile",wall)
	partition(false,5.25,10.6,14.4,"tile",wall)
	partition(true,14.4,1.45,5.25,"tile",wall)
	# 들어서면 가림벽
	slab("tile",2.75,0,11.75,3.75,2.4,11.85,wall)
	# 세면대 둘과 거울
	slab("darkstone",4.65,.72,12.1,5.2,.80,14.0)
	slab("veneer",4.75,.1,12.15,5.2,.72,13.95)
	for z: float in [12.6,13.5]:
		slab("glaze",4.72,.80,z-.24,5.12,.825,z+.24,Color(.95,.96,.95),false)
		slab("dark",4.80,.826,z-.17,5.05,.828,z+.17,Color(.7,.75,.75),false)
		slab("steel",5.08,.82,z-.02,5.14,1.0,z+.02,Color(.8,.8,.8),false)
		slab("steel",4.95,.97,z-.02,5.1,1.0,z+.02,Color(.8,.8,.8),false)
	glow(face(5.19,1.5,13.05,-90),Vector2(1.7,.8),Color(.42,.52,.52),.45)
	sink_water = glow(Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(4.92,.832,12.6)),Vector2(.24,.33),Color(.34,.05,.03),.55)
	sink_water.visible = false
	tap = glow(face(4.96,.90,12.6,-90),Vector2(.025,.14),Color(.7,.8,.82),.8)
	tap.visible = false
	spots["sink"] = Vector3(4.9,.95,12.6)
	# 칸 셋. 맨 안쪽만 닫혀 있다.
	for i in 3:
		var z := 11.95+i*.8
		slab("plastic",1.5,.12,z-.02,2.75,1.95,z+.02,Color(.62,.68,.62))
		slab("glaze",1.55,0,z+.25,2.05,.42,z+.58,Color(.95,.95,.93))
		slab("glaze",1.52,.42,z+.2,1.7,.85,z+.63,Color(.95,.95,.93))
		if i<2:
			slab("plastic",2.12,.12,z+.04,2.74,1.95,z+.08,Color(.66,.72,.66))
	cubicle.position = Vector3(2.75,.12,13.57)
	add_child(cubicle)
	leaf(cubicle,.78,1.83,Color(.62,.68,.62))
	cubicle.rotation.y = -PI/2
	spots["stall"] = Vector3(2.35,0,13.95)
	slab("steel",4.8,0,10.75,5.18,.55,11.1,Color(.6,.62,.62))
	glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(3.8,2.39,13.)),Vector2(.9,.2),Color(.85,1.,.95),1.4)
	lamps["wc"] = lamp(Vector3(3.8,2.1,13.),4.2,.62,Color(.84,1.,.94))

func archive() -> void:
	var wall := Color(.72,.70,.62)
	slab("vinyl",6.4,-.1,10.65,11.8,.002,17.2,Color(.42,.44,.40))
	slab("concrete",6.4,2.5,10.65,11.8,2.6,17.2)
	partition(false,6.35,10.6,17.2,"plaster",wall)
	partition(false,11.85,10.6,17.2,"plaster",wall)
	partition(true,17.2,6.35,11.85,"plaster",wall)
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	# 서가가 어긋나 놓여 안쪽까지 한 번에 보이지 않는다.
	for row: Array in [[6.45,11.9,17.1],[7.75,12.3,15.2],[9.45,11.9,14.6],[9.45,15.5,17.1],[11.35,10.8,17.1]]:
		var x: float = row[0]
		for y: float in [.08,.62,1.16,1.70,2.2]:
			slab("steel",x,y,row[1],x+.42,y+.03,row[2],Color(.5,.53,.50),false)
		block("metal",Vector3(x,0,row[1]),Vector3(x+.42,2.23,row[2]))
		var z: float = row[1]
		while z<row[2]:
			slab("steel",x,0,z,x+.04,2.23,z+.04,Color(.4,.43,.41),false)
			slab("steel",x+.38,0,z,x+.42,2.23,z+.04,Color(.4,.43,.41),false)
			for y: float in [.11,.65,1.19,1.73]:
				if dice.randf()<.86:
					var deep := dice.randf_range(.5,.9)
					slab("mat",x+.03,y,z+.07,x+.39,y+dice.randf_range(.24,.42),minf(z+deep,row[2]),[Color(.66,.52,.34),Color(.74,.70,.60),Color(.34,.40,.44),Color(.58,.44,.30)][dice.randi()%4],false)
			z += 1.05
	# 맨 안쪽의 서류함과 창 대신 환풍기
	for i in 3:
		slab("steel",7.75+i*.5,0,16.6,8.22+i*.5,1.28,17.14,Color(.50,.55,.52))
		for k in 4:
			slab("steel",7.9+i*.5,.15+k*.31,16.57,8.07+i*.5,.19+k*.31,16.6,Color(.8,.8,.76),false)
	slab("mat",7.9,1.28,16.7,8.5,1.5,17.05,Color(.72,.58,.38),false)
	words("休暇届",face(8.48,1.08,16.565,180),.09,Color(.2,.2,.2))
	spots["forms"] = Vector3(8.48,1.05,16.58)
	# 옛 사보가 놓인 책상
	slab("wood",6.9,.66,10.85,7.9,.70,11.5,Color(.55,.45,.36))
	slab("wood",6.92,0,10.87,7.3,.66,11.48,Color(.5,.42,.34))
	slab("white",7.4,.70,11.0,7.7,.715,11.4,Color(.85,.80,.66),false)
	spots["paper"] = Vector3(7.55,.75,11.2)
	for i in 3:
		var at := Vector3(8.7,2.3,11.9+i*1.9)
		archive_tubes.append(glow(Transform3D(Basis(Vector3.RIGHT,PI/2),at+Vector3(0,.18,0)),Vector2(.18,1.1),Color(.95,.95,.82),1.3))
		archive_lamps.append(lamp(at,4.,.5,Color(.95,.94,.80)))
	spots["archive_door"] = Vector3(8.65,0,10.95)

func garage() -> void:
	var z := DOWN
	var wall := Color(.72,.72,.68)
	slab("concrete",-1.5,-.1,z+4.,19.,0,z+17.,Color(.72,.72,.70))
	slab("concrete",-1.5,2.55,z+4.,19.,2.7,z+17.,Color(.6,.6,.58))
	partition(true,z+4.,-1.5,19.,"concrete",wall)
	partition(true,z+17.,-1.5,19.,"concrete",wall)
	partition(false,19.,z+4.,z+17.,"concrete",wall)
	partition(false,-1.5,z+4.,z+17.,"concrete",wall,[[z+9.1,z+10.1,2.1]])
	lift(z,"B1")
	for x: float in [4.2,9.6,15.]:
		for k: float in [8.3,12.4]:
			slab("concrete",x,0,z+k,x+.6,2.55,z+k+.6,wall)
			slab("plastic",x-.01,.0,z+k-.01,x+.61,.9,z+k+.61,Color(.85,.7,.12),false)
			slab("dark",x-.015,.3,z+k-.015,x+.615,.5,z+k+.615,Color.WHITE,false)
	# 보, 배관, 주차선, 물 고인 배수구
	for x: float in [4.3,9.7,15.1]:
		slab("concrete",x,2.2,z+4.,x+.4,2.55,z+17.,wall,false)
	slab("steel",-1.5,2.1,z+7.4,19.,2.28,z+7.6,Color(.55,.2,.16),false)
	slab("steel",-1.5,2.02,z+13.6,19.,2.3,z+13.9,Color(.6,.6,.6),false)
	for i in 7:
		slab("white",.4+i*2.6,.001,z+4.1,.5+i*2.6,.006,z+8.6,Color(.9,.9,.86),false)
		slab("white",.4+i*2.6,.001,z+12.4,.5+i*2.6,.006,z+16.9,Color(.9,.9,.86),false)
	slab("dark",-1.4,.001,z+10.4,19.,.008,z+10.6,Color(.5,.5,.5),false)
	words("出口",face(18.9,2.0,z+10.5,-90),.3,Color(.2,.8,.4))
	slab("steel",18.86,0,z+9.2,18.95,2.1,z+11.8,Color(.45,.47,.46))
	for i in 3:
		var at := Vector3(3.+i*5.6,2.3,z+10.4)
		garage_tubes.append(glow(Transform3D(Basis(Vector3.RIGHT,PI/2),at),Vector2(1.2,.16),Color(.85,.98,.88),1.4))
		garage_lamps.append(lamp(at,6.4,.75,Color(.84,.98,.88)))
	spots["my_car"] = Vector3(7.0,0,z+6.6)
	spots["his_car"] = Vector3(7.1,0,z+15.)
	spots["garage_in"] = Vector3(-2.5,0,z+9.6)

# --- 우리 집 ---

func study() -> void:
	var o := 40.
	slab("wood",o,-.1,0,o+3.4,0,4.2,Color(.9,.8,.7))
	slab("board",o,TALL,0,o+3.4,TALL+.1,4.2)
	var wall := Color(.86,.80,.70)
	partition(true,0,o,o+3.4,"plaster",wall)
	partition(true,4.2,o,o+3.4,"plaster",wall,[[o+.5,o+1.35,2.05]])
	partition(false,o,0,4.2,"plaster",wall)
	partition(false,o+3.4,0,4.2,"plaster",wall)
	slab("wood",o+.45,0,3.36,o+.49,2.05,4.16,Color(.7,.6,.5),false)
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


## 서재 문밖: 복도, 거실, 아이 방, 현관, 차고
func house() -> void:
	var o := 40.
	var wall := Color(.84,.78,.68)
	slab("wood",o,-.1,4.2,o+7.5,0,10.,Color(.85,.74,.62))
	slab("board",o,TALL,4.2,o+7.5,TALL+.1,10.)
	partition(false,o,4.2,10.,"plaster",wall)
	partition(true,10.,o,o+7.5,"plaster",wall)
	partition(false,o+7.5,0,10.,"plaster",wall,[[4.55,5.45,2.1]])
	partition(true,4.25,o+3.4,o+7.5,"plaster",wall,[[o+4.2,o+5.0,2.05]])
	# 거실 쪽은 기둥 둘과 낮은 책장으로만 나뉜다.
	partition(true,5.75,o,o+7.5,"plaster",wall,[[o+1.2,o+5.2,2.2]])
	slab("wood",o+3.5,0,5.7,o+5.2,.85,5.98,Color(.62,.48,.34))
	for i in 9:
		slab("mat",o+3.56+i*.18,.85,5.74,o+3.70+i*.18,1.03+.05*(i%3),5.94,Color.from_hsv(fposmod(i*.23,1.),.4,.5),false)
	# 거실: 소파와 낮은 상, 꺼진 텔레비전, 빨래, 벽에 붙인 그림
	slab("mat",o+.25,.02,7.0,o+4.4,.04,9.6,Color(.55,.42,.36),false)
	slab("cloth",o+.3,0,7.2,o+1.1,.42,9.4,Color(.40,.36,.32))
	slab("cloth",o+.12,.0,7.2,o+.4,.85,9.4,Color(.38,.34,.30))
	slab("cloth",o+.45,.42,8.7,o+1.15,.55,9.35,Color(.75,.55,.45),false)
	slab("wood",o+2.0,.30,7.7,o+3.3,.36,8.8,Color(.66,.50,.34))
	for x: float in [2.05,3.2]:
		for k: float in [7.75,8.7]:
			slab("wood",o+x,0,k,o+x+.06,.30,k+.06,Color(.6,.46,.32),false)
	slab("white",o+2.35,.36,8.0,o+2.77,.366,8.3,Color(1,1,.97),false)
	for i in 4:
		slab("mat",o+2.85+i*.07,.36,8.05+.04*i,o+2.87+i*.07,.375,8.18+.04*i,Color.from_hsv(i*.25,.7,.7),false)
	spots["drawing"] = Vector3(o+2.56,.42,8.15)
	slab("wood",o+5.9,0,7.4,o+6.4,.45,9.4,Color(.5,.38,.28))
	slab("plastic",o+6.1,.5,7.7,o+6.16,1.25,9.1,Color(.05,.05,.06))
	for i in 6:
		slab("cloth",o+1.4+i*.42,1.35,9.78,o+1.72+i*.42,1.92+.06*(i%2),9.82,[Color(.9,.9,.86),Color(.5,.6,.75),Color(.85,.7,.3)][i%3],false)
	slab("steel",o+1.2,1.94,9.79,o+4.1,1.96,9.81,Color(.8,.8,.8),false)
	# 아이 방: 문이 한 뼘 열려 있다. 침대와 야광 별
	slab("mat",o+3.5,-.02,0,o+7.45,.01,4.2,Color(.72,.66,.52))
	slab("board",o+3.4,TALL,0,o+7.5,TALL+.1,4.2)
	partition(true,0,o+3.4,o+7.5,"plaster",Color(.70,.76,.84))
	slab("wood",o+5.6,0,.1,o+6.6,.36,2.1,Color(.72,.56,.38))
	slab("cloth",o+5.64,.36,.14,o+6.56,.5,2.06,Color(.35,.52,.78))
	slab("white",o+5.8,.5,.18,o+6.4,.6,.5,Color(1,1,1),false)
	slab("mat",o+3.7,0,.2,o+4.5,.45,.7,Color(.85,.35,.25))
	for i in 7:
		slab("glaze",o+3.75+.31*(i%3),0,1.2+i*.3,o+3.92+.31*(i%3),.12+.04*(i%2),1.36+i*.3,Color.from_hsv(i*.15,.65,.8),false)
	for i in 9:
		words("★",Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(o+4.+fposmod(i*1.37,3.2),TALL-.01,.4+fposmod(i*.83,3.2))),.10,Color(.65,.95,.45))
	son_door.position = Vector3(o+4.2,0,4.25)
	add_child(son_door)
	leaf(son_door,.78,2.05,Color(.72,.58,.42))
	son_door.rotation.y = .42
	lamps["night"] = lamp(Vector3(o+6.9,.5,1.),2.6,.35,Color(1.,.62,.30))
	spots["son_door"] = Vector3(o+4.6,1.0,4.3)
	spots["bed"] = Vector3(o+6.1,.7,1.2)
	# 현관: 한 단 낮고 신발이 있다.
	slab("tile",o+6.3,-.005,4.3,o+7.5,.006,5.7,Color(.40,.38,.36),false)
	slab("wood",o+6.6,0,5.42,o+7.4,.95,5.7,Color(.68,.54,.38))
	for row: Array in [[6.75,4.5,.10,.27,Color(.08,.07,.07)],[6.88,4.5,.10,.27,Color(.08,.07,.07)],[7.05,4.55,.08,.23,Color(.6,.2,.2)],[7.15,4.55,.08,.23,Color(.6,.2,.2)],[6.76,4.95,.07,.16,Color(.8,.15,.12)],[6.86,4.99,.07,.16,Color(.8,.15,.12)]]:
		slab("dark",o+row[0],0,row[1],o+row[0]+row[2],.09,row[1]+row[3],row[4]*8. if row[4].r>.5 else Color.WHITE,false)
	front_doors["home"] = Node3D.new()
	front_doors.home.position = Vector3(o+7.5,0,4.55)
	add_child(front_doors.home)
	leaf(front_doors.home,.9,2.1,Color(.30,.22,.16))
	front_doors.home.rotation.y = -PI/2
	spots["home_door"] = Vector3(o+7.4,1.05,5.3)
	lamps["porch"] = lamp(Vector3(o+6.9,2.2,5.),3.,.45,Color(1.,.80,.52))
	# 차고: 지붕만 얹은 자리와 블록 담, 골목의 가로등
	slab("concrete",o+7.5,-.12,-2.,o+20.,-.02,12.,Color(.62,.62,.60))
	slab("asphalt",o+13.2,-.018,-2.,o+17.,-.012,12.)
	slab("steel",o+7.6,2.45,1.6,o+12.6,2.52,8.4,Color(.5,.52,.52),false)
	for at: Vector2 in [Vector2(12.4,1.8),Vector2(12.4,8.1)]:
		slab("steel",o+at.x,0,at.y,o+at.x+.08,2.45,at.y+.08,Color(.5,.5,.5))
	partition(true,-1.5,o+7.5,o+13.,"concrete",Color(.7,.7,.68))
	partition(true,9.2,o+7.5,o+13.,"concrete",Color(.7,.7,.68))
	partition(false,o+18.,-2.,12.,"concrete",Color(.5,.5,.5))
	for k: float in [-2.,12.]:
		partition(true,k,o+7.5,o+18.,"concrete",Color(.45,.45,.45))
	block("plaster",Vector3(o+7.5,0,-2.),Vector3(o+7.6,2.6,0))
	slab("plaster",o+7.45,0,-2.,o+7.55,TALL,0.,Color(.7,.66,.6),false)
	slab("plaster",o+7.45,0,10.,o+7.55,TALL,12.,Color(.7,.66,.6))
	for i in 5:
		slab("mat",o+7.7+i*.35,0,8.6,o+7.95+i*.35,.3+.1*(i%3),8.95,[Color(.55,.3,.2),Color(.3,.4,.3)][i%2],false)
	slab("steel",o+17.4,0,2.,o+17.52,4.6,2.12,Color(.4,.4,.4))
	lamps["street"] = lamp(Vector3(o+16.8,4.2,2.2),9.,.9,Color(1.,.78,.48))
	slab("plastic",o+10.2,2.36,8.2,o+10.5,2.45,8.4,Color(.9,.9,.86),false)
	lamps["carport"] = lamp(Vector3(o+11.4,2.2,7.6),5.,0.,Color(1.,.90,.70))
	spots["home_car"] = Vector3(o+10.6,-.02,5.0)

var front_doors := {}

# --- 과장 집 ---

func flat() -> void:
	var o := 80.
	var wall := Color(.90,.89,.85)
	slab("wood",o,-.1,0,o+7,0,9.1,Color(.8,.72,.6))
	slab("tile",o+2.95,-.1,9.1,o+4.05,-.08,10.3,Color(.5,.48,.45))
	slab("board",o,TALL,0,o+7,TALL+.1,10.3)
	# 거실 겸 부엌
	partition(true,0,o,o+7,"plaster",wall,[[o+4.2,o+6.0,2.1]])
	partition(false,o,0,5,"plaster",wall)
	partition(false,o+7,0,5,"plaster",wall)
	partition(true,5,o,o+7,"plaster",wall,[[o+3.05,o+3.95,2.05]])
	# 복도
	partition(false,o+2.95,5,10.3,"plaster",wall,[[5.7,6.5,2.05]])
	partition(false,o+4.05,5,10.3,"plaster",wall,[[6.9,7.7,2.05]])
	partition(true,10.3,o+2.95,o+4.05,"plaster",wall,[[o+3.08,o+3.92,2.1]])
	# 침실 문(잠겨 있다)
	bed_door.position = Vector3(o+4.05,0,6.9)
	add_child(bed_door)
	leaf(bed_door,.8,2.05,Color(.62,.5,.4))
	bed_door.rotation.y = -PI/2
	hoard()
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
	calendar(Vector3(o+1.55,1.55,.06))
	flyers(Vector3(o+3.1,1.5,.06))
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
	slab("mat",o+1.29,1.05,6.4,o+1.50,1.075,6.66,Color(.20,.26,.42),false)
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
	lamp(Vector3(o+2.75,1.75,2.1),5.2,.62,Color(1.,.84,.60),true)
	slab("mat",o+2.5,1.92,1.85,o+3.0,2.06,2.35,Color(.80,.72,.55),false)
	slab("steel",o+2.74,2.06,2.09,o+2.76,TALL,2.11,Color(.3,.3,.3),false)
	# 싱크대 위 찬장과 걸린 칼, 도마, 그릇 하나, 벽시계, 커튼, 깔개
	slab("white",o+.05,1.55,.85,o+.42,2.25,3.2,Color(.80,.76,.66))
	for i in 4:
		slab("steel",o+.06,1.18-.02*i,1.2+i*.13,o+.08,1.44,1.24+i*.13,Color(.85,.86,.88),false)
		slab("dark",o+.05,1.42,1.2+i*.13,o+.09,1.52,1.24+i*.13,Color.WHITE,false)
	slab("wood",o+.2,.88,2.35,o+.55,.91,2.85,Color(1.4,1.2,.9),false)
	slab("glaze",o+2.6,.72,2.0,o+2.76,.78,2.16,Color(.9,.92,.9),false)
	slab("wood",o+2.82,.72,1.98,o+2.84,.73,2.2,Color(.4,.2,.15),false)
	slab("white",o+6.93,1.75,3.9,o+6.95,2.05,4.2,Color(1,1,.95),false)
	slab("mat",o+3.6,.0,1.0,o+5.9,.012,3.4,Color(.46,.50,.42),false)
	for row: Array in [[4.02,4.24],[5.96,6.18]]:
		for k in 3:
			slab("cloth",o+row[0]+k*.07,.05,.07+.03*(k%2),o+row[0]+k*.07+.075,2.25,.12+.03*(k%2),Color(.42,.50,.44),false)
	slab("steel",o+3.9,2.25,.08,o+6.3,2.28,.11,Color(.7,.7,.7),false)
	slab("mat",o+4.4,0,2.0,o+5.1,.14,2.7,Color(.55,.30,.26),false)
	# 벽지를 따라 두른 낮은 판자
	for row: Array in [[o+.05,4.93,o+3.05,4.95],[o+3.95,4.93,o+6.95,4.95],[o+.76,.05,o+4.2,.07]]:
		slab("wood",row[0],0,row[1],row[2],.10,row[3],Color(.7,.6,.5),false)
	lamp(Vector3(o+3.5,2.3,7.4),4.2,.5,Color(1.,.86,.66))
	lamps["wash"] = lamp(Vector3(o+2.2,2.2,6.0),2.8,.35,Color(1.,.95,.86))

## 잠긴 방: 경품이 천장까지 쌓이고, 한쪽 벽에는 목줄이 줄 맞춰 걸려 있다.
func hoard() -> void:
	var o := 80.
	var wall := Color(.80,.78,.72)
	slab("mat",o+4.1,-.02,5.05,o+7.,.01,10.3,Color(.60,.58,.42))
	partition(false,o+7.,5.,10.3,"plaster",wall)
	partition(true,10.3,o+4.05,o+7.,"plaster",wall)
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	for i in 7:
		var y := 0.
		while y<2.25:
			var high := dice.randf_range(.22,.5)
			var deep := dice.randf_range(.45,.8)
			slab("mat",o+6.95-deep,y,5.15+i*.72,o+6.95,minf(y+high,2.5),5.15+i*.72+dice.randf_range(.55,.70),[Color(.75,.58,.38),Color(.90,.89,.85),Color(.68,.2,.18),Color(.25,.4,.6),Color(.8,.7,.3)][dice.randi()%5])
			if dice.randf()<.35:
				words("当選",face(o+6.94-deep,y+high*.5,5.5+i*.72,-90),.09,Color(.85,.1,.1))
			y += high+.005
	# 목줄 서른여섯 줄
	for i in 36:
		var at := Vector3(o+4.3+(i%12)*.155,1.9-(i/12)*.38,10.23)
		slab("mat",at.x-.045,at.y-.11,at.z,at.x-.03,at.y+.08,at.z+.012,Color.from_hsv(fposmod(i*.29,1.),.7,.6),false)
		slab("mat",at.x+.03,at.y-.11,at.z,at.x+.045,at.y+.08,at.z+.012,Color.from_hsv(fposmod(i*.29,1.),.7,.6),false)
		slab("mat",at.x-.045,at.y-.12,at.z,at.x+.045,at.y-.105,at.z+.012,Color.from_hsv(fposmod(i*.29,1.),.7,.6),false)
		slab("brass",at.x-.015,at.y-.16,at.z-.004,at.x+.015,at.y-.125,at.z+.008,Color.WHITE,false)
	spots["collars"] = Vector3(o+5.1,1.5,10.2)
	slab("wood",o+4.2,.34,8.4,o+4.95,.38,9.3,Color(.5,.4,.3))
	slab("wood",o+4.25,0,8.45,o+4.9,.34,9.25,Color(.45,.36,.27))
	slab("mat",o+4.4,.38,8.7,o+4.68,.41,9.05,Color(.20,.26,.42),false)
	spots["ledger"] = Vector3(o+4.54,.45,8.87)
	lamps["hoard"] = lamp(Vector3(o+5.2,2.2,7.8),4.,.32,Color(1.,.80,.55))

## 베란다와 바깥 복도, 계단, 뒤쪽 빈터. 땅은 한 층 아래다.
const GROUND := -2.9

func outside() -> void:
	var o := 80.
	var wall := Color(.66,.64,.58)
	# 베란다
	slab("concrete",o-.1,-.12,-1.6,o+7.2,-.02,0.,wall)
	slab("concrete",o-.1,-.02,-1.6,o+7.2,.28,-1.52,wall)
	slab("steel",o-.1,.98,-1.6,o+7.2,1.03,-1.54,Color(.7,.7,.7))
	for i in 25:
		slab("steel",o-.1+i*.3,.28,-1.58,o-.07+i*.3,.98,-1.55,Color(.7,.7,.7),false)
	block("metal",Vector3(o-.1,.28,-1.6),Vector3(o+7.2,1.5,-1.54))
	partition(false,o-.1,-1.6,0,"plaster",wall)
	partition(false,o+7.15,-1.6,0,"plaster",wall)
	for i in 6:
		var x := o+.5+i*1.05
		slab("mat",x,0,-1.35,x+.8,.42,-.85,[Color(.55,.28,.18),Color(.48,.25,.17)][i%2],false)
		slab("soil",x+.05,.42,-1.3,x+.75,.45,-.9,Color(1.3,1.2,1.1),false)
		block("plaster",Vector3(x,0,-1.35),Vector3(x+.8,.45,-.85))
		# 화분마다 유난히 잘 자란다.
		for k in 5:
			slab("mat",x+.12+k*.13,.44,-1.2+.12*(k%2),x+.17+k*.13,.75+.11*((k*3+i)%4),-1.15+.12*(k%2),Color(.15,.36,.12),false)
	slab("mat",o+6.55,0,-1.2,o+7.0,.5,-.7,Color(.80,.76,.62),false)
	words("庭土",face(o+6.78,.3,-.69,0),.12,Color(.3,.2,.1))
	spots["planters"] = Vector3(o+5.1,.55,-1.1)
	spots["window"] = Vector3(o+5.1,1.1,-.05)
	# 미닫이 유리문 틀
	for x: float in [4.2,5.08,5.94]:
		slab("steel",o+x,0,-.03,o+x+.06,2.1,.03,Color(.75,.75,.74),false)
	block("glass",Vector3(o+4.2,0,-.02),Vector3(o+6.0,2.1,.02))
	# 바깥 복도
	slab("concrete",o-6.,-.2,10.3,o+8.3,-.08,12.,wall)
	slab("concrete",o+8.3,-.2,11.,o+9.8,-.08,12.,wall)
	slab("concrete",o-6.,-.08,11.9,o+9.8,.95,12.,wall)
	slab("concrete",o-6.,2.55,10.3,o+9.8,2.7,12.1,wall,false)
	partition(true,10.3,o-6.,o+2.95,"plaster",wall)
	partition(true,10.3,o+4.05,o+8.,"plaster",wall)
	partition(false,o-6.,10.3,12.,"plaster",wall)
	slab("concrete",o+9.7,-.08,11.,o+9.8,.95,12.,wall)
	for x: float in [-4.6,-1.2]:
		slab("steel",o+x,-.08,10.35,o+x+.85,2.0,10.39,Color(.33,.38,.38))
		slab("steel",o+x+1.1,1.2,10.35,o+x+1.4,1.4,10.4,Color(.6,.6,.6),false)
	slab("steel",o+4.2,1.15,10.35,o+4.55,1.4,10.42,Color(.65,.65,.65),false)
	words("二〇三",face(o+4.38,1.55,10.36,0),.07,Color(.15,.15,.15))
	spots["mailbox"] = Vector3(o+4.38,1.28,10.45)
	spots["gallery"] = Vector3(o+7.4,-.08,11.1)
	spots["outer_door"] = Vector3(o+3.8,1.,10.45)
	for x: float in [-2.,3.5,8.6]:
		glow(Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(o+x,2.54,11.1)),Vector2(.5,.18),Color(1.,.95,.78),1.6)
		lamp(Vector3(o+x,2.3,11.1),4.2,.6,Color(1.,.93,.74))
	# 동쪽 끝의 철계단. 북쪽으로 내려간다.
	for i in 17:
		var y := -.08-(i+1)*(-GROUND-.08)/17.
		slab("steel",o+8.3,y-.05,11.-(i+1)*.28,o+9.7,y,11.-i*.28,Color(.45,.36,.30),false)
		block("metal",Vector3(o+8.3,y-.25,11.-(i+1)*.28),Vector3(o+9.7,y,11.-i*.28))
	for x: float in [8.24,9.7]:
		var a := Vector3(o+x,.9,11.)
		var b := Vector3(o+x,GROUND+.9,11.-17*.28)
		for part: Array in [[a,a+Vector3(.05,0,0),b+Vector3(.05,0,0),b],[a,a-Vector3(0,.05,0),b-Vector3(0,.05,0),b]]:
			quad("steel",part[0],part[1],part[2],part[3],Color(.45,.36,.30),false)
		wall_("metal",a,Vector3(o+x,-.2,11.),Vector3(o+x,GROUND-.1,11.-17*.28),b)
	# 건물 덩어리와 땅
	slab("plaster",o-6.,GROUND,0,o+8.2,-.12,10.3,wall)
	slab("plaster",o-6.,-.12,-.05,o-.05,2.7,10.25,wall)
	slab("plaster",o+7.05,-.12,-.05,o+8.2,2.7,10.25,wall)
	slab("concrete",o-6.2,2.7,-1.8,o+8.4,2.95,12.2,Color(.5,.49,.46),false)
	for x: float in [-5.,-2.6]:
		glow(Transform3D(Basis(Vector3.UP,PI),Vector3(o+x,1.2,-.11)),Vector2(1.4,1.3),Color(.10,.12,.15),.5)
	for x: float in [-5.,-2.,1.,4.]:
		glow(Transform3D(Basis(Vector3.UP,PI),Vector3(o+x,-1.7,-.02)),Vector2(1.6,1.3),Color(.75,.55,.30) if x==-2. else Color(.07,.08,.10),.6)
	slab("asphalt",o-10.,GROUND-.1,-18.,o+18.,GROUND,16.,Color(1.2,1.2,1.2))
	slab("soil",o-10.,GROUND,-7.4,o+6.8,GROUND+.02,-.6,Color(1.4,1.4,1.3),false)
	for row: Array in [[true,-18.,-10.,18.],[true,16.,-10.,18.],[false,-10.,-18.,16.],[false,18.,-18.,16.]]:
		if row[0]:
			slab("concrete",o+row[2],GROUND,row[1]-.1,o+row[3],GROUND+2.2,row[1]+.1,Color(.6,.6,.58))
		else:
			slab("concrete",o+row[1]-.1,GROUND,row[2],o+row[1]+.1,GROUND+2.2,row[3],Color(.6,.6,.58))
	# 자전거 지붕, 가스통, 화단
	slab("steel",o+11.6,GROUND+2.1,1.,o+14.6,GROUND+2.16,6.,Color(.45,.5,.5),false)
	for k: float in [1.2,5.8]:
		slab("steel",o+11.7,GROUND,k,o+11.76,GROUND+2.1,k+.06,Color(.45,.45,.45))
	for i in 3:
		slab("steel",o+7.7+0.,GROUND,1.+i*.5,o+8.6,GROUND+1.2,1.35+i*.5,Color(.72,.74,.74))
	slab("steel",o+9.6,GROUND,-6.4,o+9.72,GROUND+4.8,-6.28,Color(.4,.4,.4))
	lamps["lot"] = lamp(Vector3(o+9.,GROUND+4.4,-6.2),10.,1.1,Color(1.,.80,.50))
	lamps["veranda"] = lamp(Vector3(o+5.1,2.1,-.9),4.2,0.,Color(1.,.86,.62))
	spots["his_lot"] = Vector3(o+6.4,GROUND,-10.6)

func wall_(surface: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	wall(surface,a,b,c,d)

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
