extends "res://world/buildings/Shop.gd"
## N362. 덮밥집 서쪽 세 집. 왼쪽부터 잿빛 골판 사무실(B2311), 황토 벽돌 4층(B2312), 흰 틀에 붉은 벽널을 끼운 4층과 뚫린 차고(B2314).
## 옛 집과 집터는 tools/world/garage_row.py가 걷는다.
## 앞면은 월드 축에 맞춰 남쪽을 본다. 뒤쪽 깊이와 차고 안은 추정이다.
const OFFICE := Vector3(56.95,2.96,-28.40)
const BRICK := Vector3(63.37,3.05,-28.12)
const GARAGE := Vector3(69.12,3.10,-27.74)
const IRON := "3a3d40"
const ALU := "b9bab5"
var pipes := {}

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"plaster":["a9a597","c3c5c4"],
	"cement":["7d7667","8a8272","77746c","8d7a64","6e695d"],
	"pane":["56625f","49575a","616d68","a7a598","98968a","b3b1a4"],
	"painted":["4b4f53","c9c9c4","8f9291","6d675c","8c3622","4c3428","d6d8da"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint.begins_with("tile_"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/FaceBrick.gdshader")
		mat.set_shader_parameter("tint",Color(tint.trim_prefix("tile_")))
		return mat
	if tint=="pane":
		return HarePartGrain.of("pane","39444a")
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

func build(edges: PackedVector2Array) -> void:
	name = "GarageRow"
	# 문 앞 시멘트 턱과 실외기, 물건함을 피해 걷는다.
	for p: Vector2 in [Vector2(53.7,-27.78),Vector2(60.2,-27.78),Vector2(60.95,-27.62),Vector2(72.2,-27.42)]:
		edges.append(p)
	load_type()
	office()
	brick_house()
	garage_house()
	finish_parts()
	finish_tubes(pipes,14)

## 커튼 친 미닫이창. 가운데에서 두 짝이 만난다.
func curtain_window(at: Vector3,size: Vector2,panes: int,frame: String) -> void:
	piece(at,Vector3(size.x+.12,size.y+.12,.10),frame)
	piece(at+Vector3.BACK*.045,Vector3(size.x,size.y,.04),"pane")
	var unit := size.x/panes
	for i in panes:
		var x := at.x-size.x*.5+unit*(i+.5)
		# 천은 주름마다 밝기가 조금 다르다.
		if (i+int(at.y*2.))%panes%2==1 and panes==2 or (i*5+int(at.y*3.))%6==1:
			# 커튼을 걷은 짝은 물결무늬 간유리
			piece(Vector3(x,at.y,at.z+.068),Vector3(unit*.92,size.y-.06,.004),["56625f","49575a","616d68"][(i+int(at.y))%3])
			piece(Vector3(x,at.y+size.y*.12,at.z+.071),Vector3(unit*.90,.02,.004),"7c8580")
		else:
			for k in 6:
				piece(Vector3(x-unit*.42+unit*.168*k,at.y,at.z+.068),Vector3(unit*.16,size.y-.08,.004),["a7a598","98968a","b3b1a4"][(k+i)%3])
		for side: float in [-.5,.5]:
			piece(Vector3(x+side*(unit-.02),at.y,at.z+.085),Vector3(.036,size.y,.03),ALU)
	for side: float in [-.5,.5]:
		piece(at+Vector3(0,side*(size.y-.03),.085),Vector3(size.x,.04,.03),ALU)
	piece(at+Vector3(0,-size.y*.5-.09,.09),Vector3(size.x+.2,.06,.20),frame)

func brick_house() -> void:
	const WIDE := 4.88
	const HIGH := 12.72
	const TILE := "tile_9f8c69"
	const RIM := "4c3428"
	var o := BRICK
	piece(o+Vector3(0,HIGH*.5-.2,-3.05),Vector3(WIDE,HIGH+.4,6.3),TILE)
	piece(o+Vector3(0,HIGH+.03,-2.91),Vector3(WIDE+.10,.12,5.95),"8d7a64")
	for k in 3:
		for j in 2:
			var at := o+Vector3((j-.5)*2.42,4.75+3.05*k,.05)
			# 벽돌을 세워 두른 창틀이 벽보다 조금 튀어나온다.
			for side: float in [-1.,1.]:
				piece(at+Vector3(side*.92,0,.03),Vector3(.13,1.72,.14),RIM)
				piece(at+Vector3(0,side*.80,.03),Vector3(1.97,.13,.14),RIM)
			curtain_window(at,Vector2(1.66,1.42),2,"8f9291")
	# 1층: 갈색 빗살판, 넓은 흰 셔터, 쇠문
	piece(o+Vector3(-1.92,1.42,.15),Vector3(.62,2.40,.05),"4e3527")
	for k in 22:
		piece(o+Vector3(-1.92,.32+.103*k,.185),Vector3(.58,.055,.03),"65452f",Basis(Vector3.RIGHT,.5))
	piece(o+Vector3(-.05,1.38,.15),Vector3(2.72,2.52,.05),"slat_aeb0af")
	piece(o+Vector3(-.05,2.72,.21),Vector3(2.84,.22,.20),"9c9e9c")
	for side: float in [-1.,1.]:
		piece(o+Vector3(-.05+side*1.40,1.40,.18),Vector3(.08,2.60,.10),"9da09f")
	piece(o+Vector3(1.86,1.30,.15),Vector3(.98,2.50,.07),"6a7271")
	piece(o+Vector3(1.86,1.66,.195),Vector3(.72,1.36,.02),"pane")
	piece(o+Vector3(1.86,.56,.195),Vector3(.72,.62,.02),"414b4b")
	piece(o+Vector3(1.50,1.15,.23),Vector3(.03,.24,.05),ALU)
	piece(o+Vector3(0,.06,.36),Vector3(WIDE,.16,.62),"apron")
	# 실외기, 배수관, 두꺼비집
	HareStreetProps.attach(self,[["ac_slat",HareStreetProps.spot(o+Vector3(-2.02,.15,.38)),"dedcd3"]])
	piece(o+Vector3(-2.04,.72,.54),Vector3(.90,.025,.44),"b0a68f",Basis(Vector3.BACK,-.03))
	tube(pipes,o+Vector3(2.36,6.2,.20),.05,12.3,"b7a68c")
	for k in 7:
		tube(pipes,o+Vector3(2.36,.8+1.8*k,.20),.062,.05,"8f7f68")

func garage_house() -> void:
	const WIDE := 5.98
	const HIGH := 12.35
	const WHITE := "white_coat"
	const RED := "8c3622"
	var o := GARAGE
	piece(o+Vector3(.12,(HIGH+2.95)*.5,-3.05),Vector3(WIDE+.24,HIGH-2.95,6.1),"a9a597")
	piece(o+Vector3(.12,HIGH+.03,-2.91),Vector3(WIDE+.30,.14,6.0),"77746c")
	# 양 끝 타일 기둥. 오른쪽이 더 넓다.
	piece(o+Vector3(-2.83,HIGH*.5,.06),Vector3(.32,HIGH,.42),WHITE)
	piece(o+Vector3(2.58,HIGH*.5+1.6,.06),Vector3(1.30,HIGH-3.2,.30),"tile_a39a80")
	for k in 3:
		var y := 4.98+2.92*k
		curtain_window(o+Vector3(-.38,y,.04),Vector2(4.42,1.46),6,"c9c9c4")
		if k<2:
			piece(o+Vector3(-.38,y+1.46,.07),Vector3(4.56,1.26,.12),RED)
			for side: float in [-1.,1.]:
				piece(o+Vector3(-.38,y+1.46+side*.65,.12),Vector3(4.6,.05,.08),"d9d6cc")
	piece(o+Vector3(2.46,5.2,.23),Vector3(.56,1.0,.06),"pane")
	piece(o+Vector3(2.46,8.1,.23),Vector3(.56,1.0,.06),"pane")
	# 차고 위를 가로지른 파란 간판. 글은 지어낸 이름뿐이고 나머지는 옅은 줄로만 둔다.
	piece(o+Vector3(-.40,3.52,.30),Vector3(4.60,1.36,.14),"d6d8da")
	piece(o+Vector3(-.40,3.52,.375),Vector3(4.50,1.26,.02),"1d3f92")
	piece(o+Vector3(-.40,3.98,.390),Vector3(4.1,.05,.008),"aebbd6")
	piece(o+Vector3(-1.15,3.86,.390),Vector3(2.6,.05,.008),"aebbd6")
	letter("青磁堂 古道具",o+Vector3(-.75,3.50,.392),.42,"f4f6f8")
	for j in 2:
		piece(o+Vector3(-.9+.3*j,3.13-.09*j,.390),Vector3(2.4-.9*j,.04,.008),"9fb0d2")
	tube(pipes,o+Vector3(1.42,3.55,.385),.30,.012,"e9edf2",0.,PI*.5)
	# 뚫린 차고. 안쪽 벽과 천장이 보이고 차와 긴 걸상이 놓여 있다.
	piece(o+Vector3(-.50,1.35,-5.95),Vector3(4.6,3.3,.12),"6e695d")
	piece(o+Vector3(-2.82,1.35,-3.0),Vector3(.14,3.3,6.0),"7d7667")
	piece(o+Vector3(1.98,1.35,-3.0),Vector3(.20,3.3,5.8),"8a8272")
	piece(o+Vector3(-.40,-.12,-2.85),Vector3(4.9,.30,6.2),"apron")
	piece(o+Vector3(-.40,2.93,-2.9),Vector3(4.9,.10,6.0),"77736a")
	for k in 5:
		piece(o+Vector3(-.40,2.84,-.6-1.2*k),Vector3(4.7,.12,.09),"625f57")
	piece(o+Vector3(1.86,1.0,-3.3),Vector3(.04,2.0,.86),"5a5247")
	piece(o+Vector3(1.95,1.45,.02),Vector3(.30,3.0,.50),WHITE)
	piece(o+Vector3(-.40,2.93,.13),Vector3(4.6,.16,.30),"4b4a46")
	var car := preload("res://world/roads/KeiVan.gd").new()
	add_child(car)
	car.build(Color("b9bcba"))
	car.position = o+Vector3(-1.75,.02,-3.75)
	car.rotation.y = PI+.05
	# 접이식 긴 걸상 두 개
	for k in 2:
		var seat := o+Vector3(1.55,.42,-2.7-1.75*k)
		piece(seat,Vector3(.32,.035,1.6),"45382b")
		for z: float in [-.68,.68]:
			for x: float in [-.14,.14]:
				piece(seat+Vector3(x,-.21,z),Vector3(.03,.40,.03),"3f3b36")
	# 현관 쪽 벽
	piece(o+Vector3(2.52,1.4,-3.0),Vector3(.94,3.1,5.9),"7d7667")
	# 검은 현관문과 우편함
	piece(o+Vector3(2.64,1.50,.08),Vector3(1.18,3.40,.22),"8f8a80")
	piece(o+Vector3(2.52,1.26,.21),Vector3(.78,2.34,.05),"26282a")
	piece(o+Vector3(2.52,1.26,.24),Vector3(.10,2.10,.012),"46494b")
	piece(o+Vector3(2.24,1.18,.27),Vector3(.03,.42,.05),ALU)
	HareStreetProps.attach(self,[["mailbox_redcap",HareStreetProps.spot(o+Vector3(-2.83,1.20,.27))],["meter_slim",HareStreetProps.spot(o+Vector3(1.96,1.42,.27),Vector3.ONE*.88),"d9cfb4"]])
	# 두 집 사이의 좁은 틈은 때 탄 시멘트로 막혔다.
	piece(o+Vector3(-3.17,3.0,-.55),Vector3(.44,6.4,.10),"6f6c64")
	piece(o+Vector3(-3.17,9.2,-.55),Vector3(.44,6.4,.10),"6f6c64")
	# 두 집 사이의 굵은 회색 배수관과 흰 관
	piece(o+Vector3(-3.18,5.9,.22),Vector3(.26,11.6,.22),"414c50")
	tube(pipes,o+Vector3(-3.42,3.2,.30),.045,6.2,"dcdbd5")
	for k in 4:
		tube(pipes,o+Vector3(-3.42,.6+1.6*k,.30),.058,.05,"a9a8a2")
	# 두 집 앞 도랑을 덮은 붉은 쇠판. 이음마다 녹 빛이 다르다.
	for k in 13:
		piece(Vector3(61.4+.90*k,3.02+.0075*k,-27.24+.012*k),Vector3(.885,.035,.52),(["33231d","2c1f1a","3b2821"] if k<6 else ["552a21","47231b","4e261e"])[(k*2)%3],Basis(Vector3.RIGHT,.06))
		for j in 5:
			piece(Vector3(61.08+.90*k+.16*j,3.041+.0075*k,-27.24+.012*k),Vector3(.03,.008,.46),"331b15",Basis(Vector3.RIGHT,.06))

## 학원이 든 잿빛 골판 4층. 간판 이름은 지어냈고 사진 속 얼굴 그림은 빼고 옅은 띠만 둔다.
func office() -> void:
	const WIDE := 6.62
	const HIGH := 12.9
	const SKIN := "siding_686d71"
	const FRAME := "6d675c"
	const PALE := "c4c6c5"
	var o := OFFICE
	piece(o+Vector3(0,HIGH*.5-.2,-3.75),Vector3(WIDE,HIGH+.4,7.5),SKIN)
	# 뒤로 이어진 낮은 채
	piece(Vector3(62.35,5.9,-37.65),Vector3(4.9,6.6,5.1),"siding_686d71")
	piece(Vector3(62.35,9.24,-37.65),Vector3(5.1,.12,5.3),"62666a")
	piece(o+Vector3(0,HIGH+.10,-3.6),Vector3(WIDE+.5,.16,8.2),"4b4f53")
	piece(o+Vector3(0,HIGH-.06,.36),Vector3(WIDE+.5,.24,.08),"3c4044")
	# 위 세 층의 이어진 창. 짝마다 유리 빛이 다르다.
	for k in 3:
		var y := 5.15+3.0*k
		piece(o+Vector3(-.10,y,.03),Vector3(5.72,1.36,.10),FRAME)
		for i in 6:
			var x := -2.46+.944*i
			piece(o+Vector3(x,y,.085),Vector3(.86,1.24,.02),["3f5058","687a7b","34444f","7e8c88"][(i*3+k)%4])
			piece(o+Vector3(x+.43,y,.10),Vector3(.045,1.28,.04),"857e70")
			piece(o+Vector3(x,y-.60,.10),Vector3(.88,.04,.04),"857e70")
		piece(o+Vector3(-.10,y-.73,.11),Vector3(5.86,.05,.18),"a3a5a4")
	# 층 사이의 가는 이음줄과 빗물받이
	for k in 3:
		piece(o+Vector3(0,3.45+3.0*k,.012),Vector3(WIDE,.03,.03),"53585c")
	for x: float in [-3.18,3.20]:
		tube(pipes,o+Vector3(x,6.4,.10),.045,12.8,"c9cac7")
	# 왼쪽: 흰 간판과 안쪽에 흰 천을 친 큰 창
	piece(o+Vector3(-1.62,3.0,.09),Vector3(2.75,.84,.10),"e8eaea")
	letter("坂の上 学習室",o+Vector3(-1.62,3.10,.165),.30,"1c3348")
	piece(o+Vector3(-1.62,2.76,.143),Vector3(2.2,.07,.006),"9fb4c4")
	piece(o+Vector3(-1.62,1.62,.05),Vector3(2.35,1.62,.10),PALE)
	piece(o+Vector3(-1.62,1.62,.095),Vector3(2.22,1.50,.02),"lace")
	piece(o+Vector3(-1.62,1.62,.115),Vector3(.05,1.52,.03),PALE)
	piece(o+Vector3(-1.62,.77,.13),Vector3(2.5,.05,.20),"a3a5a4")
	# 오른쪽: 흰 벽에 물린 유리 현관
	piece(o+Vector3(1.62,1.62,.03),Vector3(3.05,3.30,.14),"c3c5c4")
	letter("自習・個別",o+Vector3(1.62,3.06,.135),.17,"191d20")
	letter("坂の上塾",o+Vector3(1.62,2.72,.135),.46,"0b4470")
	piece(o+Vector3(1.62,1.20,.075),Vector3(2.52,2.46,.08),"8b8f8e")
	for i in 3:
		var x := .80+.82*i
		piece(o+Vector3(x,1.03,.125),Vector3(.74,2.0,.02),"pane")
		piece(o+Vector3(x,2.22,.125),Vector3(.74,.32,.02),"5d6c6e")
		piece(o+Vector3(x,1.18,.140),Vector3(.74,.44,.006),"1f8fc4")
		piece(o+Vector3(x,1.30,.145),Vector3(.44,.05,.004),"dbeef6")
		piece(o+Vector3(x,.06,.14),Vector3(.76,.10,.03),"a9acab")
	piece(o+Vector3(1.98,1.02,.17),Vector3(.03,.52,.05),"d4d6d5")
	# 문 앞 시멘트 턱, 잿빛 물건함
	piece(o+Vector3(0,.0,.42),Vector3(WIDE,.20,.74),"apron")
	HareStreetProps.attach(self,[["step_box",HareStreetProps.spot(o+Vector3(-.32,.10,.46))]])
	# 벽돌집과 맞닿은 자리의 계량기
	var dark := "7d7f7a"
	HareStreetProps.attach(self,[["meter_slim",HareStreetProps.spot(o+Vector3(3.42,1.18,.09)),dark],["meter_square",HareStreetProps.spot(o+Vector3(3.42,1.66,.09)),dark],
			["meter_square",HareStreetProps.spot(o+Vector3(3.42,1.93,.09)),dark],["meter_two",HareStreetProps.spot(o+Vector3(2.98,1.28,.10)),"d4d8dc"]])
	for x: float in [2.92,3.02,3.40,3.45]:
		tube(pipes,o+Vector3(x,2.94,.13),.018,1.56,"c9cac7")
