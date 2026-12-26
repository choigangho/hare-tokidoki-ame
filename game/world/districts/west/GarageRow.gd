extends "res://world/buildings/Shop.gd"
## N362. 덮밥집 서쪽 세 집. 왼쪽부터 잿빛 골강판 학원(B2311), 황토 벽돌 4층(B2312), 붉은 벽널을 한 줄 끼운 3층과 뚫린 차고(B2314).
## 옛 집과 집터는 tools/world/garage_row.py가 걷는다.
## 앞면은 월드 축에 맞춰 남쪽을 본다. 뒤쪽 깊이와 차고 안은 추정이다.
const OFFICE := Vector3(56.95,2.96,-28.40)
const BRICK := Vector3(63.37,3.05,-28.12)
const GARAGE := Vector3(69.0,3.10,-28.20)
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
	if tint.begins_with("cloth_"):
		return HarePartGrain.of("painted",tint.trim_prefix("cloth_"))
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

## 알루미늄 미닫이창. 짝마다 c 는 유리 뒤 커튼, f 는 물결무늬 간유리, d 는 빈 유리다.
func curtain_window(at: Vector3,size: Vector2,kinds: String,frame: String) -> void:
	piece(at,Vector3(size.x+.10,size.y+.10,.10),frame)
	piece(at+Vector3.BACK*.045,Vector3(size.x,size.y,.02),"pane")
	var unit := size.x/kinds.length()
	for i in kinds.length():
		var x := at.x-size.x*.5+unit*(i+.5)
		if kinds[i]=="f":
			piece(Vector3(x,at.y,at.z+.060),Vector3(unit*.94,size.y-.04,.004),"56625f")
			piece(Vector3(x,at.y+size.y*.06,at.z+.064),Vector3(unit*.92,.022,.004),"7c8580")
		elif kinds[i]=="c":
			# 주름을 번갈아 틀어 세워 빛을 다르게 받는다.
			var folds := maxi(8,int(unit/.055))
			for k in folds:
				piece(Vector3(x-unit*.47+unit*.94*(k+.5)/folds,at.y,at.z+.072),Vector3(unit*.98/folds,size.y-.06,.006),"cloth_a9a89e",Basis(Vector3.UP,.42 if k%2 else -.42))
		for side: float in [-.5,.5]:
			piece(Vector3(x+side*(unit-.03),at.y,at.z+.095+.012*(i%2)),Vector3(.034,size.y,.03),ALU)
	for side: float in [-.5,.5]:
		piece(at+Vector3(0,side*(size.y-.03),.095),Vector3(size.x,.036,.045),ALU)

func brick_house() -> void:
	const WIDE := 4.96
	const HIGH := 11.0
	const TILE := "tile_8d7452"
	const RIM := "5b4a3f"
	var o := BRICK
	piece(o+Vector3(0,HIGH*.5-.2,-3.05),Vector3(WIDE,HIGH+.4,6.3),TILE)
	piece(o+Vector3(0,HIGH+.03,-2.91),Vector3(WIDE+.10,.12,5.95),"8d7a64")
	# 창 자리는 N362 정면에서 쟀다. 모서리가 둥근 갈색 테가 벽보다 튀어나온다.
	for k in 2:
		for j in 2:
			var wide := 1.62 if j==0 else 1.50
			var at := o+Vector3(-1.19 if j==0 else 1.335,4.33+2.62*k,.05)
			rim(at,Vector2(wide,1.36),RIM)
			curtain_window(at,Vector2(wide,1.36),"cc" if j==0 or k==1 else "cf","8f9291")
	# 맨 위층은 네 짝이 한 줄로 이어진 넓은 창이고 아래에 낮은 난간이 있다.
	var top := o+Vector3(0,9.22,.05)
	rim(top,Vector2(4.02,1.42),RIM)
	curtain_window(top,Vector2(4.02,1.42),"fcfc","8f9291")
	for y: float in [-.62,-.40]:
		piece(top+Vector3(0,y,.20),Vector3(4.1,.03,.03),RIM)
	# 옥상 난간
	for y: float in [.55,1.0]:
		piece(o+Vector3(0,HIGH+y,-.06),Vector3(WIDE,.04,.04),"9da09f")
	for k in 13:
		piece(o+Vector3(-2.40+.40*k,HIGH+.52,-.06),Vector3(.03,.98,.03),"9da09f")
	piece(o+Vector3(0,HIGH+.50,-.08),Vector3(WIDE,.80,.012),"smooth_a9a69c")
	# 1층: 갈색 빗살판, 넓은 흰 셔터, 유리 끼운 알루미늄 문
	piece(o+Vector3(-1.61,1.45,.13),Vector3(.76,1.42,.05),"4e3527")
	for k in 17:
		piece(o+Vector3(-1.61,.80+.079*k,.165),Vector3(.72,.060,.016),"4e3527",Basis(Vector3.RIGHT,.45))
	piece(o+Vector3(-1.61,.42,.135),Vector3(.76,.70,.04),TILE)
	piece(o+Vector3(0,1.14,.13),Vector3(2.40,2.02,.05),"slat_aeb0af")
	piece(o+Vector3(0,2.17,.16),Vector3(2.52,.08,.12),"smooth_a9a69c")
	for side: float in [-1.,1.]:
		piece(o+Vector3(side*1.22,1.16,.16),Vector3(.05,2.04,.08),"9da09f")
	var door := o+Vector3(1.775,1.17,.13)
	piece(door,Vector3(.76,1.98,.06),ALU)
	for item: Array in [[.83,.20],[.32,.66],[-.52,.80]]:
		piece(door+Vector3(0,item[0],.032),Vector3(.62,item[1],.006),"414b4b" if item[0]<0. else "pane")
	piece(door+Vector3(0,-.07,.045),Vector3(.68,.05,.03),ALU)
	piece(door+Vector3(-.31,-.02,.06),Vector3(.03,.14,.05),"3f4447")
	piece(o+Vector3(0,.04,.40),Vector3(WIDE,.20,.62),"apron")
	piece(o+Vector3(.22,.145,.42),Vector3(.34,.006,.13),"4c3428")
	# 실외기, 화분, 배수관
	HareStreetProps.attach(self,[["ac_slat",HareStreetProps.spot(o+Vector3(-1.66,.15,.32)),"dedcd3"]])
	for spot: Array in [[-1.62,.80,.12],[2.30,.62,.12]]:
		tube(pipes,o+Vector3(spot[0],.10+spot[2]*.6,spot[1]),spot[2],spot[2]*1.5,"smooth_a9a69c" if spot[0]<0. else "6c4a3a")
		for k in 44:
			var a := k*2.4
			var up := .14+.34*absf(sin(k*1.9))
			var stem := o+Vector3(spot[0],.12+spot[2]*1.2,spot[1])
			var tip := stem+Vector3(cos(a)*.17,up,sin(a)*.13)
			span(stem,tip,.007,.007,"4c3428")
			piece(tip,Vector3(.075,.008,.11),"smooth_%s" % ["7a2f28","8d4632","5f6b35"][k%3],Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.5*sin(k)))
	tube(pipes,o+Vector3(2.42,5.5,.12),.045,10.8,"b7a68c")
	for k in 6:
		tube(pipes,o+Vector3(2.42,.8+1.8*k,.12),.058,.05,"8f7f68")
	HareStreetProps.attach(self,[["mailbox_redcap",HareStreetProps.spot(o+Vector3(2.29,1.05,.13),Vector3.ONE*.72)]])

## 창을 두른 테. 네 귀에 비스듬한 토막을 대어 둥글게 돌린다.
func rim(at: Vector3,size: Vector2,tint: String) -> void:
	var a := size*.5+Vector2(.09,.09)
	for side: float in [-1.,1.]:
		piece(at+Vector3(side*a.x,0,.03),Vector3(.10,a.y*2.-.10,.15),tint)
		piece(at+Vector3(0,side*a.y,.03),Vector3(a.x*2.-.10,.10,.15),tint)
		for up: float in [-1.,1.]:
			piece(at+Vector3(side*(a.x-.022),up*(a.y-.022),.03),Vector3(.10,.10,.148),tint,Basis(Vector3.BACK,-.785*side*up))

## 자리는 N362 정면에서 재고, 오른쪽 끝은 N359 와 맞물려 확인했다.
func garage_house() -> void:
	const HIGH := 9.25
	const WHITE := "white_coat"
	const RED := "smooth_8a4a3a"
	const FACE := "tile_938b74"
	var o := GARAGE
	var part := func(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
		piece(o+Vector3((x0+x1)*.5-o.x,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),tint)
	const L := 66.27
	const M := 69.66
	const R := 71.95
	part.call(66.02,R,2.2,HIGH,-6.1,.0,"a9a597")
	part.call(65.98,R+.04,HIGH,HIGH+.12,-6.1,.06,"77746c")
	# 오른쪽 타일 기둥은 조금 튀어나오고 지붕 위로 솟는다.
	part.call(M,R,2.2,HIGH+.42,-1.6,.16,FACE)
	for y: float in [4.07,6.70]:
		part.call(70.58,71.30,y,y+1.16,.16,.20,ALU)
		part.call(70.62,71.26,y+.04,y+1.12,.195,.205,"8f9291")
	# 넉 짝 창 두 줄과 그 사이 붉은 벽널
	for y: float in [4.33,6.94]:
		curtain_window(o+Vector3((L+M)*.5-o.x,y,.03),Vector2(M-L-.04,1.34),"cccc","c9c9c4")
		for h: float in [-.36,-.18]:
			part.call(L+.05,M-.05,y+h-.012,y+h+.012,.15,.17,ALU)
	part.call(L,M,5.04,6.20,.0,.09,RED)
	part.call(L,M,7.66,HIGH,.0,.06,"smooth_a9a69c")
	# 차고 위를 가로지른 파란 간판. 글은 지어낸 이름뿐이다.
	part.call(L,M,2.19,3.62,.05,.20,"d6d8da")
	part.call(L+.04,M-.04,2.23,3.58,.20,.21,"1d3f92")
	var mid := (L+M)*.5-o.x
	letter("古い道具・器・掛け軸  買い取ります",o+Vector3(mid-.42,3.42,.216),.145,"e4e8ee")
	letter("古道具と器",o+Vector3(mid-.12,3.08,.216),.25,"f4f6f8")
	letter("青磁堂",o+Vector3(mid-.42,2.70,.216),.44,"f4f6f8")
	letter("駅裏店",o+Vector3(mid+.62,2.66,.216),.18,"f4f6f8")
	letter("ご相談は店内で",o+Vector3(mid-.40,2.36,.216),.17,"f4f6f8")
	part.call(L+.10,L+.62,2.98,3.18,.21,.214,"d6d8da")
	letter("引取り",o+Vector3(L+.36-o.x,3.08,.218),.14,"1d3f92")
	for blob: Array in [[68.98,3.30,.17],[69.22,3.34,.20],[69.42,3.27,.16]]:
		tube(pipes,o+Vector3(blob[0]-o.x,blob[1],.212),blob[2],.006,"e9edf2",0.,PI*.5)
	# 간판 귀퉁이의 청자 항아리 그림
	for blob: Array in [[2.62,.17],[2.80,.10],[2.88,.12]]:
		tube(pipes,o+Vector3(69.28-o.x,blob[0],.213),blob[1],.006,"9fb8a8",0.,PI*.5)
	# 뚫린 차고. 안쪽 벽과 천장이 보이고 차와 긴 걸상이 놓여 있다.
	part.call(66.1,68.8,-.3,2.6,-6.0,-5.88,"6e695d")
	part.call(66.02,66.14,-.3,2.3,-6.0,.0,"7d7667")
	part.call(68.67,R,-.3,2.25,-6.0,.0,"8a8272")
	part.call(66.02,R,-.3,.14,-6.0,.05,"apron")
	part.call(66.1,68.8,2.12,2.2,-6.0,.0,"77736a")
	for k in 4:
		part.call(66.1,68.8,2.02,2.12,-1.0-1.3*k,-.91-1.3*k,"625f57")
	part.call(68.62,68.67,.14,2.0,-3.7,-2.9,"5a5247")
	var car := preload("res://world/roads/KeiVan.gd").new()
	add_child(car)
	car.build(Color("b9bcba"))
	car.position = o+Vector3(66.98-o.x,.16,-4.1)
	car.scale = Vector3.ONE*.92
	car.rotation.y = PI+.03
	# 접이식 긴 걸상 두 개
	for k in 2:
		var seat := o+Vector3(68.40-o.x,.56,-1.5-1.75*k)
		piece(seat,Vector3(.32,.035,1.6),"45382b")
		for z: float in [-.68,.68]:
			for x: float in [-.14,.14]:
				piece(seat+Vector3(x,-.21,z),Vector3(.03,.40,.03),"3f3b36")
	# 간판 밑의 흰 기둥과 현관 쪽 흰 벽
	part.call(66.02,L,-.2,2.2,-.02,.16,WHITE)
	part.call(68.67,70.36,-.2,2.2,-.02,.12,WHITE)
	part.call(71.40,R,-.2,2.2,-.02,.12,WHITE)
	part.call(70.36,71.40,-.2,2.2,-.02,.03,WHITE)
	# 검은 현관문과 두 단짜리 디딤돌, 우편함
	part.call(70.39,71.38,.30,2.20,.03,.08,"26282a")
	for x: float in [70.52,70.72,70.92,71.12]:
		part.call(x,x+.012,.34,2.16,.08,.088,"46494b")
	part.call(71.20,71.24,.85,1.55,.10,.14,ALU)
	part.call(70.20,71.62,-.2,.16,.05,.62,"apron")
	part.call(70.30,71.52,.16,.30,.03,.36,"apron")
	part.call(69.10,69.38,1.38,1.54,.12,.22,"4b4f53")
	part.call(69.62,69.72,1.42,1.54,.12,.15,"3a3d40")
	HareStreetProps.attach(self,[["meter_slim",HareStreetProps.spot(o+Vector3(68.94-o.x,1.74,.13),Vector3.ONE*.72),"d9cfb4"]])
	# 길로 비스듬히 내려가는 차고 앞 시멘트
	piece(o+Vector3(67.4-o.x,.05,.42),Vector3(2.6,.10,.86),"apron",Basis(Vector3.RIGHT,.14))
	piece(o+Vector3(69.4-o.x,-.02,.36),Vector3(1.6,.14,.62),"apron",Basis(Vector3.RIGHT,.10))
	# 두 집 사이의 굵은 회색 배수관과 때 탄 시멘트 틈, 흰 관
	part.call(65.84,66.10,-.2,HIGH,-.6,-.5,"6f6c64")
	part.call(65.93,66.20,2.2,HIGH+1.6,.02,.24,"414c50")
	tube(pipes,o+Vector3(65.98-o.x,1.05,.20),.055,2.3,"dcdbd5")
	# 두 집 앞 도랑을 덮은 쇠판. 차고 앞 석 장만 붉은 칠이 남았다.
	for k in 13:
		piece(Vector3(61.4+.90*k,3.02+.0075*k,-27.24+.012*k),Vector3(.885,.035,.52),(["4c2a26","412320","472622"] if k in [6,7] else ["33231d","2c1f1a","3b2821"])[(k*2)%3],Basis(Vector3.RIGHT,.06))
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
