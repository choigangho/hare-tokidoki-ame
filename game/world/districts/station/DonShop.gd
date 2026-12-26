extends "res://world/districts/west/ParkRow.gd"
## N359. 역 뒤 덮밥집. 치수는 N359 정면과 왼쪽 사진에서 쟀고, 앞뒤 거리는 두 사진이 맞물리는 값이다.
## 좌표는 StationRow 를 따른다. x 는 길을 따라 동쪽, y 는 집 바닥, z 는 벽에서 길 쪽. 상표와 가게 이름은 지어냈다.
const DARK := "3a2d24"
const RUDDY := "4a3027"
const SKIN := {"tan_wall":["spray_mortar",2.2,"8d7f70","a09282",Vector2(.14,.36),.10,"988a7a",.25],
	"cream_board":["dirty_plaster",2.6,"d2c6ae","e6dcc8",Vector2(.14,.42),.16,"ddd2bc",.10],
	"curb_stone":["worn_cement",1.6,"5d6062","6e7173",Vector2(.09,.26),.10,"65686a"],
	"grey_wall":["worn_cement",1.4,"6b6a66","84827c",Vector2(.09,.26),.10,"787670"]}

func part_material(tint: String) -> Material:
	if SKIN.has(tint):
		return wall_coat(SKIN[tint])
	match tint:
		"door_board":
			return HareRowSkin.board("4a2015","74382a",.10)
		"grey_timber":
			return HareRowSkin.board("4d4a44","6f6a61",.08)
		"bench_board":
			return HareRowSkin.board("3d2e25","5e483a",.10)
	if tint.begins_with("paint_"):
		return HarePartGrain.of("painted",tint.trim_prefix("paint_"))
	return super.part_material(tint)

func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,y,z-setback)

func build(_edges: PackedVector2Array,wood: Texture2D) -> void:
	name = "DonShop"
	timber = wood
	load_type()
	add_child(gear)
	walls()
	eave()
	red_sign()
	shutter_bay()
	doorway()
	drinks()
	ground()
	finish_parts()
	finish_tubes(pipes,18)
	gear.finish()

func disc(x: float,y: float,z: float,r: float,tint: String) -> void:
	tube(pipes,at(x,y,z),r,.025,tint,0.,PI*.5)

func walls() -> void:
	block(.0,6.95,2.9,7.25,-.12,.30,"tan_wall")
	block(6.95,8.78,2.72,7.25,-.20,.28,"tan_wall")
	# 오른쪽 골목 입구. 어두운 안벽과 낮은 들보
	block(6.95,8.78,2.55,2.74,-.20,.36,DARK)
	block(6.95,8.78,-.05,2.60,-.95,-.85,"2a221e")
	block(6.98,7.10,-.05,2.95,.25,1.22,"tan_wall")
	block(8.62,8.74,-.05,2.60,-.80,.30,DARK)
	block(7.24,7.60,2.02,2.42,-.10,.02,"grey_wall")
	# 골목 틈으로 보이는 왼쪽 옆벽
	piece(at(.07,3.4,-3.4),Vector3(.10,7.4,7.5),"tan_wall",Basis(Vector3.UP,-.029))
	# 왼쪽 위: 크림색 칠판과 작은 간판 둘
	block(1.02,3.62,3.55,6.05,.30,.56,"cream_board")
	for item: Array in [[4.72,5.46,"魚 と ごはん"],[3.88,4.60,"朝 の 定 食"]]:
		block(1.50,2.92,item[0],item[1],.56,.60,"paint_dcd3c0")
		for y: float in [item[0]+.02,item[1]-.02]:
			block(1.50,2.92,y-.018,y+.018,.60,.612,"paint_8a6a58")
		letter(item[2],at(2.21,(item[0]+item[1])*.5,.616),.24,"33302c")
	# 옥상 앞의 긴 흰 간판. 위 모서리에서 녹물이 흘러내린다.
	block(1.0,6.72,6.05,7.30,.30,.78,"cream_board")
	block(.98,6.74,7.26,7.34,.28,.82,"5a4038")
	block(1.0,6.72,6.03,6.07,.30,.80,"paint_8a6a58")
	for k in 46:
		var h := .10+.62*pow(absf(sin(k*2.73)),2.6)
		var wide := .018+.03*absf(sin(k*4.1))
		block(1.06+.123*k,1.06+.123*k+wide,7.26-h,7.26,.78,.783,"paint_%s" % ["a57a5c","b99478","8e5a40"][k%3])
	letter("汐待ち丼",at(2.75,6.68,.79),.62,"35302a")
	letter("魚と季節のごはん",at(5.05,6.66,.79),.30,"5c4a3a")
	# 배기 덕트: 붉은 칠, 꼭대기는 왼쪽으로 꺾였다.
	block(.92,1.34,2.55,4.95,.52,.96,"paint_6e4038")
	piece(at(1.02,5.12,.74),Vector3(.62,.42,.50),"paint_5f3a34",Basis(Vector3.BACK,.52))
	piece(at(.74,5.27,.74),Vector3(.02,.36,.44),"231d19",Basis(Vector3.BACK,.52))
	tube(pipes,at(1.13,2.42,.74),.17,.36,"paint_5f3a34")
	# 붉은 간판 위의 우묵한 창과 녹슨 골함석 차양
	block(4.25,6.40,4.55,5.72,.30,.34,DARK)
	block(4.42,6.22,4.62,5.55,.34,.36,"pane")
	for x: float in [4.42,5.32,6.22]:
		block(x-.03,x+.03,4.6,5.58,.34,.40,"2a221e")
	var tilt := Basis(Vector3.RIGHT,.16)
	for k in 38:
		piece(at(4.02+.068*k,5.80+.010*(k%2),.80),Vector3(.066,.014,1.02),"paint_%s" % ["4c352d","5c4338","412c26"][(k*3)%5%3],tilt)
	block(4.0,6.62,5.62,5.68,1.24,1.30,RUDDY)
	for x: float in [4.28,6.42]:
		span(at(x,4.72,.36),at(x,5.62,1.20),.05,.05,RUDDY)
	# 회색 환기함과 골목 쪽 둥근 양철판들
	piece(at(3.80,5.52,.62),Vector3(.52,.30,.50),"paint_5c625b",Basis(Vector3.RIGHT,.12))
	block(3.60,4.0,5.42,5.60,.86,.88,"231d19")
	block(7.16,7.62,4.62,5.12,.28,.31,"paint_84604f")
	for spot: Array in [[7.52,4.30,.17],[7.92,3.36,.30]]:
		disc(spot[0],spot[1],.30,spot[2],"paint_8c3a34")
		disc(spot[0],spot[1],.313,spot[2]*.80,"paint_a4544a")
	letter("丼",at(7.92,3.37,.332),.26,"5b2a24")
	letter("湯",at(7.52,4.30,.332),.17,"f0dcc8")
	tube(pipes,at(7.92,3.80,.46),.15,.05,"paint_6a4a34",.05)
	span(at(7.92,3.84,.30),at(7.92,3.82,.46),.02,.02,"231d19")

func eave() -> void:
	const X0 := .84
	const X1 := 7.08
	var slope := Basis(Vector3.RIGHT,.40)
	piece(at((X0+X1)*.5,3.38,.86),Vector3(X1-X0,.06,1.22),DARK,slope)
	for k in 23:
		var x := X0+.14+.265*k
		# 암키와 사이로 숫키와가 한 줄씩, 끝에는 밝은 막새가 둥글게 물린다.
		for j in 4:
			var t := (j+.5)/4.
			var tone: String = ["paint_3c3d3e","paint_353637","paint_454647"][(k*5+j*3)%3]
			var mid := at(x,3.66-.475*t,.30+1.13*t)
			piece(mid+Vector3(.13,-.010,0),Vector3(.20,.022,.33),tone,Basis(Vector3.RIGHT,.45))
			tube(pipes,mid+Vector3(0,.024,0),.052,.31,tone,0.,PI*.5+.40)
		tube(pipes,at(x,3.205,1.445),.058,.035,"paint_6e7274",0.,PI*.5)
		block(x+.045,x+.22,3.13,3.185,1.41,1.43,"paint_434445")
	for k in 13:
		piece(at(X0+.22+.49*k,3.30,.86),Vector3(.06,.08,1.16),"2a221e",slope)
	block(X0,X1,2.98,3.14,.98,1.10,DARK)

func red_sign() -> void:
	const X0 := 3.86
	const X1 := 6.84
	var lean := Basis(Vector3.RIGHT,.05)
	var mid := at((X0+X1)*.5,4.16,1.02)
	piece(mid,Vector3(X1-X0,1.24,.10),"grey_timber",lean)
	piece(mid+lean.z*.052,Vector3(X1-X0-.18,1.05,.012),"paint_97101f",lean)
	# 흰 테두리와 네 귀의 접은 모서리
	for s: float in [-1.,1.]:
		piece(mid+lean*Vector3(0,.515*s,.060),Vector3(X1-X0-.20,.012,.004),"paint_e6ddd2",lean)
		piece(mid+lean*Vector3((X1-X0-.20)*.5*s,0,.060),Vector3(.012,1.03,.004),"paint_e6ddd2",lean)
		for q: float in [-1.,1.]:
			for d: float in [.13,.18]:
				piece(mid+lean*Vector3((1.395-d*.5)*s,(.515-d*.5)*q,.061),Vector3(d*1.40,.013,.004),"paint_e6ddd2",lean*Basis(Vector3.BACK,-.785*s*q))
	letter("汐待ち丼",mid+lean*Vector3(-.02,-.03,.066),.42,"fbf4ea")
	letter("季節のごはん",mid+lean*Vector3(-.05,.385,.066),.125,"3a1216")
	letter("一階",mid+lean*Vector3(-.55,-.41,.066),.14,"fbf4ea")
	for pair: Array in [["駅",-1.20,.20],["裏",-1.18,-.22],["食",1.17,.20],["堂",1.19,-.22]]:
		letter(pair[0],mid+lean*Vector3(pair[1],pair[2],.066),.23,"fbf4ea")
	# 간판을 비추는 적갈색 갓등 둘
	for lamp: Array in [[4.10,-1.],[6.05,1.]]:
		var root := at(lamp[0]+.06*lamp[1],4.80,1.0)
		var head := at(lamp[0],5.06,1.36)
		span(root,head,.030,.030,RUDDY)
		var aim := Basis(Vector3.RIGHT,.55)
		piece(head,Vector3(.10,.26,.10),"paint_7c4236",aim)
		piece(head-aim.y*.16,Vector3(.15,.09,.15),"paint_9a5a4a",aim)
		piece(head-aim.y*.21,Vector3(.12,.02,.12),"paint_efe6d2",aim)
	disc(4.05,4.92,.95,.20,"paint_6e3a40")

func shutter_bay() -> void:
	block(1.34,4.36,-.05,2.95,.0,.36,"grey_wall")
	block(1.72,4.02,.86,2.52,.36,.41,"slat_868a8c")
	block(1.68,1.76,.80,2.55,.36,.47,"paint_8f8f8a")
	block(1.60,4.08,.72,.84,.36,.56,"bench_board")
	block(1.36,4.36,.10,.50,.30,.94,"grey_wall")
	# 골함석 차양. 살마다 볕에 바랜 정도가 다르다.
	for k in 40:
		piece(at(1.46+.066*k,2.45+.010*(k%2),.86),Vector3(.064,.014,.74),"paint_%s" % ["5f5147","70604f","514439","7a6b5c"][(k*7)%4],Basis(Vector3.RIGHT,.52))
	for x: float in [1.52,4.0]:
		span(at(x,1.95,.42),at(x,2.26,1.12),.025,.025,DARK)
	# 왼쪽 기둥과 제멋대로 휜 통나무 기둥
	block(1.36,1.48,.12,3.0,1.02,1.14,RUDDY)
	var old := at(4.10,.12,1.12)
	for k in 14:
		var t := (k+1)/14.
		var q := at(4.10-.10*smoothstep(.45,.80,t)+.035*sin(t*7.),.12+2.90*t,1.12)
		span(old,q,.135,.12,RUDDY)
		old = q
	old = at(4.40,.12,.74)
	for k in 10:
		var t := (k+1)/10.
		var q := at(4.40-.07*smoothstep(.4,.75,t),.12+2.3*t,.74)
		span(old,q,.08,.07,"5b4a3c")
		old = q
	block(1.52,1.66,1.18,2.12,.47,.485,"paint_8c2a34")
	for k in 3:
		letter("ごはん"[k],at(1.59,1.94-.24*k,.492),.13,"f0dcd0")
	# 긴 걸상, 노란 보를 씌운 상자와 파란 통
	block(1.86,4.04,.53,.59,.86,1.24,"bench_board")
	for x: float in [2.0,3.90]:
		block(x-.04,x+.04,.14,.53,.90,1.20,"bench_board")
	block(1.98,3.92,.28,.33,1.02,1.08,"bench_board")
	tube(pipes,at(1.66,.33,1.22),.15,.36,"paint_3f6f9c")
	tube(pipes,at(1.66,.36,1.22),.152,.12,"paint_c9d0d2")
	piece(at(1.68,.64,1.20),Vector3(.56,.20,.36),"paint_b88a34",Basis(Vector3.UP,.08))
	piece(at(1.66,.75,1.20),Vector3(.48,.07,.30),"paint_c79a44",Basis(Vector3.BACK,.05))
	for k in 6:
		piece(at(1.46+.09*k,.60-.015*(k%2),1.385),Vector3(.075,.20+.03*(k%3),.02),"paint_%s" % ["b88a34","a87c2e"][k%2],Basis(Vector3.RIGHT,-.08))

func doorway() -> void:
	block(4.36,6.95,-.05,2.95,0.000,0.800,"grey_wall")
	block(4.22,6.86,2.52,2.96,0.980,1.120,"grey_timber")
	block(4.42,6.86,2.26,2.46,0.800,1.020,RUDDY)
	# 문 왼쪽 비늘살과 아래의 자잘한 타일
	block(4.38,4.58,1.12,2.26,0.800,0.880,"2a221e")
	for k in 13:
		piece(at(4.48,1.18+.083*k,0.900),Vector3(.20,.055,.014),RUDDY,Basis(Vector3.RIGHT,-.45))
	block(4.38,4.58,.14,1.12,0.800,0.880,"paint_737d82")
	for k in 12:
		block(4.38,4.58,.20+.078*k,.206+.078*k,0.880,0.884,"paint_565d61")
	# 검붉은 나무 문
	block(4.56,4.62,.14,2.26,0.800,1.000,RUDDY)
	block(5.42,5.60,.14,2.26,0.800,1.000,RUDDY)
	block(4.62,5.42,.18,2.24,0.860,0.930,"door_board")
	for k in 5:
		block(4.74+.13*k,4.744+.13*k,.20,2.22,0.930,0.932,"2a221e")
	block(4.80,5.20,1.22,1.88,0.930,0.950,"5b3626")
	block(4.84,5.16,1.27,1.83,0.950,0.954,"pane")
	block(4.80,5.20,1.62,1.65,0.950,0.960,"5b3626")
	block(4.86,4.98,1.38,1.52,0.954,0.959,"paint_dcdcd6")
	tube(pipes,at(4.70,1.13,0.960),.032,.06,"paint_b08a4e",0.,PI*.5)
	block(5.18,5.30,1.70,2.12,0.930,0.960,"paint_a98452")
	for k in 3:
		letter("支度中"[k],at(5.24,2.03-.125*k,0.964),.10,"2f2419")
	# 문 오른쪽 벽에 붙은 바랜 그림
	block(5.68,6.10,1.28,2.18,0.800,0.820,"paint_b9b4a6")
	block(5.71,6.07,1.31,2.15,0.820,0.823,"paint_a89c8a")
	disc(5.92,1.80,.822,.14,"paint_5d7a80")

# 앞판에 얇게 붙인 한 가지 색 그림. 조각은 볼록한 꼴이고 점은 앞에서 보아 시계 방향이다.
func decal(title: String,shapes: Array,z: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shape: PackedVector2Array in shapes:
		for k in range(1,shape.size()-1):
			for p: Vector2 in [shape[0],shape[k],shape[k+1]]:
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(at(p.x,p.y,z))
	var sheet := MeshInstance3D.new()
	sheet.name = title
	sheet.mesh = tool.commit()
	sheet.material_override = HarePartGrain.of("painted",tint)
	add_child(sheet)

func box(x0: float,x1: float,y0: float,y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0,y0),Vector2(x0,y1),Vector2(x1,y1),Vector2(x1,y0)])

func dot(x: float,y: float,r: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for k in 20:
		ring.append(Vector2(x+r*sin(k*TAU/20.),y+r*cos(k*TAU/20.)))
	return ring

# 사진 자리의 옛 음료 기계. 원본의 퍼지는 붉은 줄은 욱일기로 보여 쓰지 않는다(사용자 결정).
# 크림색과 청록 두 색에 탄산 방울과 병 그림이고, 이름은 지어냈다.
func drinks() -> void:
	const X0 := 5.98
	const X1 := 6.74
	const Z := 1.28
	const L := X0+.014
	const R := X1-.014
	block(X0,X1,.17,2.28,.62,Z,"paint_dedcd4")
	# 아래 판은 비스듬히 넘실대는 경계로 나눈다. 경계를 따라 겨자색 띠가 하나 지난다.
	var pool: Array = []
	var ribbon: Array = []
	for k in 32:
		var t := k/32.
		var u := (k+1)/32.
		var x := lerpf(L,R,t)
		var w := lerpf(L,R,u)
		var a := 1.10+.26*smoothstep(0.,1.,t)
		var b := 1.10+.26*smoothstep(0.,1.,u)
		pool.append(PackedVector2Array([Vector2(x,.34),Vector2(x,a),Vector2(w,b),Vector2(w,.34)]))
		ribbon.append(PackedVector2Array([Vector2(x,a+.022),Vector2(x,a+.052),Vector2(w,b+.052),Vector2(w,b+.022)]))
	decal("DrinkPool",pool,Z+.003,"4f8f8c")
	decal("DrinkRibbon",ribbon,Z+.003,"c9a350")
	decal("DrinkName",[box(L,R,2.07,2.262)],Z+.003,"4f8f8c")
	# 방울은 병 둘레에서 위로 갈수록 작아진다.
	var foam: Array = []
	for item: Array in [[.17,.70,.040],[.12,.56,.022],[.21,.83,.024],[.17,.98,.015],[.29,.93,.028],[.36,1.04,.016],
			[.33,.84,.014],[.42,.90,.020],[.44,1.08,.012],[.66,.60,.030],[.59,.50,.018],[.68,.47,.014],[.13,.44,.016]]:
		foam.append(dot(X0+item[0],item[1],item[2]))
	decal("DrinkFoam",foam,Z+.005,"b9d6cf")
	# 병: 몸통, 어깨, 목, 뚜껑과 가운데 딱지
	var c := X0+.575
	decal("DrinkBottle",[box(c-.062,c+.062,.72,.98),
		PackedVector2Array([Vector2(c-.062,.98),Vector2(c-.054,1.03),Vector2(c-.026,1.09),Vector2(c+.026,1.09),Vector2(c+.054,1.03),Vector2(c+.062,.98)]),
		box(c-.026,c+.026,1.09,1.19)],Z+.006,"e4e6da")
	decal("DrinkCap",[box(c-.032,c+.032,1.19,1.222),box(c-.062,c+.062,.80,.93)],Z+.007,"2f5f6c")
	letter("凪",at(c,.865,Z+.012),.10,"f0ead8")
	letter("ゆうなぎ",at((X0+X1)*.5,2.165,Z+.012),.135,"f5efdd")
	# 병이 선 창과 단추, 돈 넣는 곳
	block(X0+.03,X1-.03,1.74,2.05,Z,Z+.006,"26384a")
	for k in 6:
		var x := X0+.10+.112*k
		tube(pipes,at(x,1.87,Z+.018),.032,.19,"paint_%s" % ["7d8b96","9aa6ac","6a7f8e"][k%3])
		block(x-.035,x+.035,1.66,1.72,Z,Z+.016,"paint_%s" % ["8f8a72","6a6f72"][k%2])
	block(X0+.03,X1-.03,1.72,1.745,Z,Z+.02,"paint_b8bcbc")
	block(X0+.24,X0+.48,1.60,1.635,Z,Z+.010,"paint_a98f5a")
	block(X0+.06,X0+.12,1.0,1.06,Z,Z+.012,"paint_8a7a4a")
	block(X0+.05,X0+.11,.90,.95,Z,Z+.012,"paint_3a3f42")
	block(X0+.27,X0+.51,.52,.76,Z,Z+.022,"paint_4c5256")
	block(X0+.31,X0+.47,.56,.70,Z+.022,Z+.025,"231d19")
	for side: float in [X0,X1]:
		block(side-.012,side+.012,.17,2.28,Z-.02,Z+.012,"paint_c9ccc9")
	# 아래쪽은 녹이 먹었다.
	for k in 4:
		block(X0-.005,X1+.005,.17+.045*k,.205+.045*k,Z-.01,Z+.014,"paint_%s" % ["5a3022","6e3e2b","7d4a33","633626"][k])
	# 녹이 번진 윗가장자리는 높낮이가 고르지 않다.
	var rust: Array = []
	for k in 48:
		var x := L+.01525*k
		var a := .016+.012*sin(k*.61)+.008*sin(k*1.7+1.)
		var b := .016+.012*sin((k+1)*.61)+.008*sin((k+1)*1.7+1.)
		rust.append(PackedVector2Array([Vector2(x,.34),Vector2(x,.35+a),Vector2(x+.01525,.35+b),Vector2(x+.01525,.34)]))
	decal("DrinkRust",rust,Z+.005,"7a4a35")
	# 위에 쌓아 둔 빈 음료 상자 셋
	for k in 3:
		piece(at(6.36+[.0,-.04,.05][k],2.35+.125*k,.98),Vector3(.64,.105,.40),"paint_%s" % ["b4b69a","c0c2a8","b9bba4"][k],Basis(Vector3.UP,[.05,-.06,.03][k]))
		block(6.12+.02*k,6.60+.02*k,2.32+.125*k,2.375+.125*k,1.18,1.187,"paint_6d7a62")
	piece(at(6.36,2.72,.90),Vector3(.50,.07,.34),"paint_7a6a58")
	# 옆에 세운 흰 안내판
	var lean := Basis(Vector3.RIGHT,-.07)*Basis(Vector3.BACK,.02)
	piece(at(5.73,.69,1.12),Vector3(.36,1.04,.05),"paint_e0dfd8",lean)
	for k in 3:
		tube(pipes,at(5.62+.11*k,1.03,1.128),.036,.014,"paint_%s" % ["a86a60","5f9080","b08478"][k],0.,PI*.5)
	piece(at(5.72,.76,1.152),Vector3(.20,.07,.006),"paint_6fa08c",lean*Basis(Vector3.BACK,.12))
	piece(at(5.75,.62,1.162),Vector3(.20,.14,.006),"paint_c99a80",lean)
	# 오른쪽 기둥
	block(6.84,6.96,.12,3.0,1.04,1.20,DARK)

func ground() -> void:
	block(.86,7.12,-.20,.14,-.1,1.42,"concrete_strip")
	block(.86,7.12,.14,.15,.36,1.40,"concrete_strip")
	# 길가의 잿빛 덮개돌과 왼쪽 녹슨 철판
	for k in 6:
		block(2.40+.80*k,3.185+.80*k,-.10,.015,1.44,1.80,"curb_stone")
	for k in 4:
		block(-.80+.79*k,-.02+.79*k,-.10,.012,1.44,1.80,"worn_plate")
	# 시멘트로 만든 네모난 통
	block(.06,.74,-.05,.98,.62,1.20,"grey_wall")
	block(.02,.78,.94,1.02,.58,1.24,"grey_wall")
	block(.12,.68,1.02,1.024,.68,1.14,"2a221e")
