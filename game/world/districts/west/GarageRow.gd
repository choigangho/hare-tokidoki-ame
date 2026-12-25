extends "res://world/buildings/Shop.gd"
## N362. 덮밥집 서쪽 세 집. 왼쪽부터 잿빛 골강판 학원(B2311), 황토 벽돌 4층(B2312), 붉은 벽널을 한 줄 끼운 3층과 뚫린 차고(B2314).
## 옛 집과 집터는 tools/world/garage_row.py가 걷는다.
## 앞면은 월드 축에 맞춰 남쪽을 본다. 뒤쪽 깊이와 차고 안은 추정이다.
const OFFICE := Vector3(56.95,2.96,-28.40)
const BRICK := Vector3(63.37,3.05,-28.12)
const GARAGE := Vector3(69.12,3.10,-27.74)
const ParkRow := preload("res://world/districts/west/ParkRow.gd")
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
	if tint.begins_with("rib_"):
		var ribs := ShaderMaterial.new()
		ribs.shader = preload("res://shaders/RibWall.gdshader")
		ribs.set_shader_parameter("tint",Color(tint.trim_prefix("rib_")))
		return ribs
	if tint.begins_with("glass_"):
		return HarePartGrain.of("pane",tint.get_slice("_",1))
	if tint=="slat_aeb0af":
		# 벽돌집 셔터는 칠만 조금 바랬고 녹이 없다.
		var slats := HareRowSkin.of(tint) as ShaderMaterial
		slats.set_shader_parameter("rusty",.02)
		return slats
	if tint.begins_with("smooth_"):
		# 칠한 쇠와 종이는 고르게 매끈하다.
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color(tint.get_slice("_",1))
		flat.roughness = .5
		flat.metallic_specular = .4
		return flat
	if tint=="entry_grey":
		return ParkRow.wall_coat(["dirty_plaster",2.4,"b3b0a6","cbc8be",Vector2(.14,.42),.15,"c0bdb3"])
	if tint=="entry_foot":
		return ParkRow.wall_coat(["worn_cement",1.6,"827a6b","a59c8a",Vector2(.09,.26),.4,"958c7b"])
	if tint=="pane":
		return HarePartGrain.of("pane","39444a")
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

func build(edges: PackedVector2Array) -> void:
	name = "GarageRow"
	# 문 앞 시멘트 턱과 실외기, 물건함을 피해 걷는다.
	for p: Vector2 in [Vector2(53.7,-27.78),Vector2(60.8,-27.78),Vector2(60.95,-27.62),Vector2(72.2,-27.42)]:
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
	const TILE := "tile_a38d6c"
	const RIM := "5b4a3f"
	var o := BRICK
	piece(o+Vector3(0,HIGH*.5-.2,-3.05),Vector3(WIDE,HIGH+.4,6.3),TILE)
	piece(o+Vector3(0,HIGH+.03,-2.91),Vector3(WIDE+.10,.12,5.95),"8d7a64")
	for k in 2:
		for j in 2:
			var at := o+Vector3((j-.5)*2.42,4.75+3.05*k,.05)
			# 벽돌을 세워 두른 창틀이 벽보다 조금 튀어나온다.
			for side: float in [-1.,1.]:
				piece(at+Vector3(side*.92,0,.03),Vector3(.13,1.72,.14),RIM)
				piece(at+Vector3(0,side*.80,.03),Vector3(1.97,.13,.14),RIM)
			curtain_window(at,Vector2(1.66,1.42),2,"8f9291")
	# 맨 위층은 네 짝이 한 줄로 이어진 넓은 창이고 아래에 낮은 난간이 있다.
	var top := o+Vector3(0,10.85,.05)
	for side: float in [-1.,1.]:
		piece(top+Vector3(side*2.10,0,.03),Vector3(.13,1.72,.14),RIM)
		piece(top+Vector3(0,side*.80,.03),Vector3(4.33,.13,.14),RIM)
	curtain_window(top,Vector2(4.02,1.42),4,"8f9291")
	for y: float in [-.62,-.40]:
		piece(top+Vector3(0,y,.20),Vector3(4.1,.03,.03),RIM)
	# 옥상 난간
	for y: float in [.55,1.0]:
		piece(o+Vector3(0,HIGH+y,-.06),Vector3(WIDE,.04,.04),"9da09f")
	for k in 13:
		piece(o+Vector3(-2.40+.40*k,HIGH+.52,-.06),Vector3(.03,.98,.03),"9da09f")
	piece(o+Vector3(0,HIGH+.50,-.08),Vector3(WIDE,.80,.012),"smooth_a9a69c")
	# 1층: 갈색 빗살판, 넓은 흰 셔터, 쇠문
	piece(o+Vector3(-1.92,1.42,.15),Vector3(.62,2.40,.05),"4e3527")
	for k in 22:
		piece(o+Vector3(-1.92,.32+.103*k,.185),Vector3(.58,.055,.03),"65452f",Basis(Vector3.RIGHT,.5))
	piece(o+Vector3(-.05,1.38,.15),Vector3(2.72,2.52,.05),"slat_aeb0af")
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
	const HIGH := 10.35
	const WHITE := "white_coat"
	const RED := "smooth_7f3a28"
	var o := GARAGE
	piece(o+Vector3(.12,(HIGH+2.95)*.5,-3.05),Vector3(WIDE+.24,HIGH-2.95,6.1),"a9a597")
	piece(o+Vector3(.12,HIGH+.03,-2.91),Vector3(WIDE+.30,.14,6.0),"77746c")
	# 양 끝 타일 기둥. 오른쪽이 더 넓다.
	piece(o+Vector3(-2.83,HIGH*.5,.06),Vector3(.32,HIGH,.42),WHITE)
	piece(o+Vector3(2.58,HIGH*.5+1.6,.06),Vector3(1.30,HIGH-3.2,.30),"tile_a39a80")
	for k in 2:
		var y := 4.98+3.02*k
		curtain_window(o+Vector3(-.38,y,.04),Vector2(4.42,1.46),6,"c9c9c4")
		if k==0:
			piece(o+Vector3(-.38,y+1.51,.07),Vector3(4.56,1.26,.12),RED)
			for side: float in [-1.,1.]:
				piece(o+Vector3(-.38,y+1.51+side*.65,.12),Vector3(4.6,.05,.08),"d9d6cc")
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

## 학원이 든 밝은 잿빛 골강판 3층. 간판 이름은 지어냈고 사진 속 얼굴 그림과 전화번호는 뺐다.
## 창과 간판, 물러난 현관의 자리는 N365 사진 0도와 45도에서 쟀다.
func office() -> void:
	const HIGH := 12.9
	const SKIN := "rib_a9adb5"
	const WHITE := "d9dbda"
	const DARK := "4a4f52"
	const LEFT := -3.31
	const DOOR := 1.06
	const RIGHT := 3.93
	const HEAD := 4.39
	const DEEP := -.48
	var o := OFFICE
	var part := func(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
		piece(o+Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),tint)
	# 몸통은 현관 자리만 48cm 안으로 물러난다.
	part.call(LEFT,RIGHT,-.4,HIGH,-7.5,DEEP,SKIN)
	part.call(LEFT,DOOR,.16,HIGH,DEEP,.0,SKIN)
	part.call(DOOR,RIGHT,HEAD,HIGH,DEEP,.0,SKIN)
	# 뒤로 이어진 낮은 채
	piece(Vector3(62.35,5.9,-37.65),Vector3(4.9,6.6,5.1),SKIN)
	piece(Vector3(62.35,9.24,-37.65),Vector3(5.1,.12,5.3),"62666a")
	part.call(LEFT-.03,RIGHT+.03,HIGH,HIGH+.09,-7.55,.04,"b4b6b8")
	# 모서리와 현관 둘레를 접어 감싼 쇠
	for x: float in [LEFT,DOOR]:
		part.call(x-.025,x+.025,.16,HIGH if x==LEFT else HEAD,-.03,.018,"b4b6b8")
	part.call(DOOR,RIGHT,HEAD-.05,HEAD+.03,-.06,.025,"b4b6b8")
	# 두 층의 창. 두 짝 미닫이 넷이 나란하고, 왼쪽 짝에는 방충망이 겹쳐 어둡다.
	for y0: float in [6.25,10.05]:
		for i in 4:
			var a := -2.06+1.47*i
			var b := a+1.38
			part.call(a-.07,b+.07,y0-.07,y0+1.59,.0,.05,"565a5e")
			part.call(a,b,y0,y0+1.52,.04,.07,WHITE)
			var mid := (a+b)*.5
			part.call(a+.05,mid-.02,y0+.05,y0+1.47,.06,.075,"glass_2f3a40")
			part.call(mid+.02,b-.05,y0+.05,y0+1.47,.06,.080,"glass_6f8aa6")
			part.call(a+.05,b-.05,y0+.76,y0+.80,.07,.09,WHITE)
			part.call(mid-.025,mid+.025,y0,y0+1.52,.07,.095,WHITE)
			part.call(a-.04,b+.04,y0-.05,y0+.0,.0,.12,WHITE)
	tube(pipes,o+Vector3(LEFT-.02,6.4,.09),.035,12.6,"c9cac7")
	# 흰 간판
	part.call(-2.37,.70,3.36,4.39,.0,.06,"smooth_e6e8ea")
	letter("自習と個別",o+Vector3(-1.80,4.12,.066),.17,"14181c")
	letter("数学・英語",o+Vector3(-1.76,3.86,.066),.21,"14181c")
	letter("坂の上塾",o+Vector3(-.22,3.97,.066),.42,"0d4a8c")
	letter("中学・高校  少人数の教室",o+Vector3(-.90,3.54,.066),.21,"14181c")
	# 짙은 테의 큰 진열창. 아래 3분의 2는 안쪽에서 흰 종이를 줄지어 붙여 가렸다.
	part.call(-2.08,.83,1.02,3.00,.0,.10,DARK)
	part.call(-2.03,.78,1.06,2.96,.09,.106,"glass_1d2528")
	part.call(-1.98,.73,1.10,2.36,.104,.108,"smooth_cfdcda")
	for i in 9:
		for k in 3:
			part.call(-1.95+.297*i,-1.95+.297*i+.275,1.12+.412*k,1.12+.412*k+.395,.106,.111,["smooth_dbe6e3","smooth_d5e1df","smooth_dfe8e6"][(i*2+k)%3])
			part.call(-1.90+.297*i,-1.90+.297*i+.17,1.40+.412*k,1.412+.412*k,.110,.1125,"smooth_b4c4c6")
			part.call(-1.90+.297*i,-1.90+.297*i+.12,1.35+.412*k,1.360+.412*k,.110,.1125,"smooth_b4c4c6")
	for x: float in [-2.10,.80]:
		part.call(x,x+.05,1.00,3.02,.10,.15,DARK)
	part.call(-2.10,.85,2.97,3.02,.10,.15,DARK)
	part.call(-2.10,.85,1.00,1.05,.10,.15,DARK)
	# 물러난 현관. 옅은 시멘트 벽에 입체 글자를 달았다.
	part.call(DOOR,RIGHT,-.1,HEAD,DEEP-.05,DEEP+.02,"entry_grey")
	part.call(DOOR+.03,DOOR+.12,.34,2.95,DEEP,DEEP+.10,"8b8f8e")
	part.call(2.82,2.91,.34,2.95,DEEP,DEEP+.10,"8b8f8e")
	part.call(DOOR+.03,2.91,2.88,2.96,DEEP,DEEP+.10,"8b8f8e")
	part.call(DOOR+.12,2.82,2.60,2.88,DEEP,DEEP+.04,"glass_33464a")
	part.call(DOOR+.10,2.84,2.44,2.60,DEEP,DEEP+.13,WHITE)
	for i in 2:
		var a := 1.18+.82*i
		part.call(a,a+.82,.34,2.44,DEEP,DEEP+.05+.03*i,"8b8f8e")
		part.call(a+.05,a+.77,.42,2.40,DEEP,DEEP+.06+.03*i,"glass_243437")
		part.call(a+.05,a+.77,1.05,1.62,DEEP,DEEP+.064+.03*i,"smooth_2f9fd6")
	part.call(1.32,1.70,1.68,1.72,DEEP,DEEP+.066,"smooth_dbeef6")
	letter("坂の上塾",o+Vector3(2.09,3.24,DEEP+.075),.42,"0c2c42")
	letter("坂の上塾",o+Vector3(2.08,3.25,DEEP+.09),.42,"1f86bd")
	letter("自習・個別",o+Vector3(2.08,3.66,DEEP+.05),.21,"1c1a18")
	# 위에서 비추는 작은 등 셋과 오른쪽 벽의 흰 두꺼비집
	for x: float in [1.62,2.42,3.22]:
		part.call(x-.015,x+.015,HEAD+.02,HEAD+.10,.0,.16,DARK)
		piece(o+Vector3(x,HEAD+.05,.20),Vector3(.13,.10,.16),DARK,Basis(Vector3.RIGHT,.5))
	part.call(3.12,3.74,1.18,2.36,DEEP,DEEP+.26,"smooth_dadcda")
	for x: float in [3.22,3.44]:
		part.call(x,x+.16,2.02,2.24,DEEP+.25,DEEP+.265,"2f3437")
	part.call(3.16,3.70,.98,1.18,DEEP,DEEP+.16,"596266")
	tube(pipes,o+Vector3(3.83,2.4,DEEP+.07),.022,3.6,"c9cac7")
	# 골강판 밑 시멘트 받침, 현관 앞 한 단, 바닥에 낸 환기구
	part.call(LEFT,DOOR,-.4,.16,DEEP,.05,"entry_foot")
	part.call(DOOR-.06,RIGHT,-.4,.32,DEEP,.46,"entry_foot")
	part.call(-2.02,-1.56,.24,.50,.0,.012,"2f3437")
	part.call(-1.94,-1.72,.25,.43,.0,.09,"smooth_dadcda")
	part.call(-1.68,-1.62,.28,.36,.0,.06,"smooth_dadcda")
	# 도랑을 덮은 푸른 잿빛 쇠판
	for k in 3:
		piece(o+Vector3(-1.10+1.02*k,-.045+.010*k,.32),Vector3(.98,.02,.40),"46515a",Basis(Vector3.RIGHT,.16))
	HareStreetProps.attach(self,[["step_box",HareStreetProps.spot(o+Vector3(1.52,.32,.12))]])
	# 벽돌집과 맞닿은 자리의 계량기
	var dark := "7d7f7a"
	HareStreetProps.attach(self,[["meter_slim",HareStreetProps.spot(o+Vector3(4.06,1.18,.36)),dark],["meter_square",HareStreetProps.spot(o+Vector3(4.06,1.72,.36)),dark]])
