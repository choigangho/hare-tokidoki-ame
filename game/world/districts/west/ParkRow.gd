extends "res://world/buildings/Shop.gd"
## N366·N369·N370. 큰길 서쪽 끝 여섯 집. 왼쪽부터 노란 단층, 검은 흙벽 3층, 흰 석조풍 4층, 녹슨 함석 가게, 분홍 2층, 거친 회벽 3층.
## 옛 집은 tools/world/park_row.py가 걷는다. 앞면은 월드 축에 맞춰 남쪽을 보고, 뒤쪽 깊이는 추정이다.
const FLOOR := 2.67
const FRONT := -25.30
const ALU := "b4b6b2"
const BRONZE := "3a332e"
const IRON := "2b2c2b"
const TIMBER := "3a2d24"
## 스캔을 입히는 벽 [스캔, 크기(m), 어두운 색, 밝은 색, 원본 밝기 폭, 때, 스캔이 없을 때의 색]
const WALLS := {
	"white_wall":["spray_mortar",1.9,"d6d6d0","e8e8e3",Vector2(.19,.31),.05,"dfdfd9"],
	"clay_wall":["spray_mortar",1.6,"4a525b","5b646d",Vector2(.14,.36),.15,"51575d",.35],
	"rose_wall":["spray_mortar",2.6,"dcc9be","e6d7cd",Vector2(.14,.36),.05,"e0cfc4",.12],
	"cream_wall":["spray_mortar",1.9,"c4c4a6","d8d8bc",Vector2(.19,.31),.08,"d3cba5"],
	"rough_wall":["spray_mortar",1.1,"8c897c","aaa696",Vector2(.19,.31),.10,"9b9889"],
	"pale_stone":["dirty_plaster",2.7,"e4e4e0","f3f3f0",Vector2(.14,.42),.08,"ecece8"],
	"concrete_strip":["worn_cement",1.6,"7d7c76","979690",Vector2(.09,.26),.10,"8a8983"],
	"worn_plate":["worn_cement",1.3,"38291f","4d382d",Vector2(.09,.26),.12,"51332b"]}
var pipes := {}
## 줄에서 물러나 지은 집의 거리
var setback := 0.
var gear := HareStreetProps.new()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"plaster":["cbc6b9","d0cbbf"],
	"cement":["6a5d4d","857c66","a7a295","776b5b","a39d8e","aaa596"],
	"wood":["4a3227","3a2d24","4b3c30","5a4c3f","5b3626","55392c","2a221e","5b4a3c","2e2720"],
	"painted":["3d3129","c9ccc9","4a4038","564a42","3a332e","5a5650","d9dad6","dcdcd6","b4b6b2","d3d5d1","cdc8bb"]}

static func wall_coat(row: Array) -> Material:
	if not HareScans.ready([row[0]]):
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color(row[6] as String)
		flat.roughness = .92
		return flat
	var coat := HareScans.wall(row[0],row[1],row[2],row[3],row[4])
	coat.set_shader_parameter("grime",row[5])
	if row.size()>7:
		coat.set_shader_parameter("relief",row[7])
	return coat

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if WALLS.has(tint):
		return wall_coat(WALLS[tint])
	if tint in ["rust","brown_tin"]:
		var tin := ShaderMaterial.new()
		tin.shader = preload("res://shaders/RustSheet.gdshader")
		if tint=="brown_tin":
			tin.set_shader_parameter("paint",Color("7f5747"))
			tin.set_shader_parameter("rust",Color("5d4034"))
			tin.set_shader_parameter("decay",.16)
		else:
			tin.set_shader_parameter("paint",Color("955b3b"))
			tin.set_shader_parameter("rust",Color("5f3927"))
			tin.set_shader_parameter("decay",.54)
		return tin
	if tint=="chip":
		var chips := ShaderMaterial.new()
		chips.shader = preload("res://shaders/ChipTile.gdshader")
		return chips
	if tint.begins_with("tile_"):
		var brick := ShaderMaterial.new()
		brick.shader = preload("res://shaders/FaceBrick.gdshader")
		brick.set_shader_parameter("tint",Color(tint.trim_prefix("tile_")))
		return brick
	if tint=="pane":
		return HarePartGrain.of("pane","39444a")
	if tint.begins_with("slat_"):
		# 이 골목 셔터는 칠만 바랬고 녹은 거의 없다.
		var slats := HareRowSkin.of(tint) as ShaderMaterial
		slats.set_shader_parameter("rusty",.14)
		slats.set_shader_parameter("ground",FLOOR)
		return slats
	if tint=="orange_board":
		return HareRowSkin.board("7a4526","9c6238",.10)
	if tint.begins_with("canvas_"):
		return HarePartGrain.of("painted",tint.trim_prefix("canvas_"))
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

func build(edges: PackedVector2Array,wood: Texture2D) -> void:
	name = "ParkRow"
	timber = wood
	load_type()
	add_child(gear)
	yellow_house()
	black_house()
	white_hall()
	tin_shop()
	rose_house()
	rough_block()
	finish_parts()
	finish_tubes(pipes,14)
	gear.finish()
	# 문 앞 시멘트 턱과 차양 기둥, 난간, 매대를 피해 걷는다.
	for line: Array in [[-3.0,2.5,.10],[2.95,10.1,.98],[10.4,17.3,.62],[18.2,22.5,1.12],[22.7,26.5,.40],[27.4,32.4,.16]]:
		edges.append(Vector2(line[0],FRONT+line[2]))
		edges.append(Vector2(line[1],FRONT+line[2]))

## x는 월드, y는 집 바닥에서, z는 앞면에서 바깥으로 잰 자리.
func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,FLOOR+y,FRONT+z-setback)

## 양 끝과 위아래로 적는 상자
func block(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
	piece(at((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),tint)

func pole(x: float,y0: float,y1: float,z: float,r: float,tint: String) -> void:
	tube(pipes,at(x,(y0+y1)*.5,z),r,y1-y0,tint)

func bar(x0: float,x1: float,y: float,z: float,r: float,tint: String) -> void:
	tube(pipes,at((x0+x1)*.5,y,z),r,x1-x0,tint,PI*.5)

## 두 짝씩 엇갈려 닫힌 미닫이창. veil 은 짝마다 "천"이면 흰 커튼, 나머지는 유리 색으로 읽는다.
func sash(x0: float,x1: float,y0: float,y1: float,z: float,veils: Array,frame: String) -> void:
	block(x0-.05,x1+.05,y0-.05,y1+.05,z-.05,z+.03,frame)
	var unit := (x1-x0)/veils.size()
	for i in veils.size():
		var a := x0+unit*i
		var deep := z+(.045 if i%2 else .065)
		if veils[i]=="천":
			block(a+.03,a+unit-.03,y0+.03,y1-.03,z+.03,deep-.012,"8d9692")
			var folds := ceili(unit/.085)
			for k in folds:
				var w := (unit-.09)/folds
				block(a+.045+w*k,a+.045+w*(k+1),y0+.06,y1-.04,deep-.012,deep-.004+.006*(k%2),["dcdbd5","d0cfc8","e4e3dd","d6d5ce"][(k*3+i)%4])
		else:
			block(a+.03,a+unit-.03,y0+.03,y1-.03,z+.03,deep-.006,veils[i])
		for x: float in [a+.02,a+unit-.02]:
			block(x-.02,x+.02,y0,y1,z+.03,deep+.012,frame)
	for y: float in [y0+.02,y1-.02]:
		block(x0,x1,y-.02,y+.02,z+.03,z+.075,frame)

## 가는 나무살을 엮은 발. 아래로 갈수록 조금 처지고 군데군데 살이 빠져 있다.
func reed(x0: float,x1: float,y0: float,y1: float,z: float,torn := 0.,tones := ["62564a","6f6254","574c41","685b4d"]) -> void:
	var rows := ceili((y1-y0)/.024)
	block(x0,x1-.5*torn*(x1-x0),lerpf(y0,y1,.5*minf(1.,torn*1.4)),y1,z-.004,z,"2e2720")
	for k in rows:
		var t := float(k)/rows
		var cut := torn*maxf(0.,t-.45)*(1.+.3*sin(k*2.1))
		if sin(k*12.9+x0*7.)>.965:
			continue
		block(x0,x1-cut*(x1-x0),y1-.024*k-.019,y1-.024*k,z+.006*sin(k*1.7),z+.010+.006*sin(k*1.7),tones[posmod(k*3+int(x0*4.),4)])
	for k in 3:
		var x := lerpf(x0,x1,.14+.36*k)
		if k==2 and torn>.2:
			continue
		block(x-.006,x+.006,y0,y1,z+.012,z+.020,"2f2821")

## 세로 살 난간. 기둥 사이를 span 으로 나누지 않고 살마다 세운다.
func balustrade(x0: float,x1: float,y0: float,y1: float,z: float,gap: float,tint: String) -> void:
	for y: float in [y0,y1]:
		block(x0,x1,y-.018,y+.018,z-.018,z+.018,tint)
	for k in ceili((x1-x0)/gap):
		var x := x0+.03+gap*k
		block(x-.009,x+.009,y0,y1,z-.009,z+.009,tint)

## 기와를 얹은 처마. 앞줄 막새와 등이 둥근 숫키와를 한 줄씩 놓는다.
func tiled_eave(x0: float,x1: float,y: float,reach: float,drop: float) -> void:
	var slope := atan2(drop,reach)
	var size := Vector2(reach,drop).length()
	var tilt := Basis(Vector3.RIGHT,slope)
	piece(at((x0+x1)*.5,y+drop*.5-.05,reach*.5),Vector3(x1-x0,.05,size),TIMBER,tilt)
	var count := roundi((x1-x0)/.205)
	for i in count:
		var x := x0+(x1-x0)*(i+.5)/count
		for k in 4:
			var t := (k+.5)/4.
			var tone: String = ["2f3438","292e32","383e42","2c3135"][(i*5+k*3)%4]
			# 암키와는 위 장이 아래 장을 덮어 줄마다 턱이 생긴다.
			piece(at(x,y+drop*(1.-t)+.012,reach*t),Vector3(.20,.022,size*.27),tone,Basis(Vector3.RIGHT,slope+.05))
			tube(pipes,at(x+.093,y+drop*(1.-t)+.035,reach*t),.036,size*.262,tone,0.,PI*.5+slope+.03)
		tube(pipes,at(x+.093,y+.035,reach+.012),.043,.03,"62696d",0.,PI*.5)
		block(x-.08,x+.05,y-.032,y+.02,reach-.01,reach+.012,"3e4446")
	# 처마 밑 서까래
	for i in ceili((x1-x0)/.42):
		piece(at(x0+.12+.42*i,y+drop*.5-.10,reach*.5),Vector3(.045,.06,size),"32271f",tilt)

func yellow_house() -> void:
	const WALL := "cream_wall"
	const TRIM := "b9af86"
	block(-3.1,2.5,-.3,4.08,-9.2,0.,WALL)
	block(-3.14,2.54,4.08,4.22,-9.24,.05,"5a4c3f")
	# 골목 쪽 창과 뒤로 이어진 좁은 채
	block(-1.62,2.72,-.3,3.7,-15.3,-9.2,WALL)
	block(-1.68,2.78,3.7,3.82,-15.36,-9.2,"5a4c3f")
	for z: float in [-2.4,-6.3]:
		block(-3.16,-3.1,1.05,2.05,z-.62,z+.62,ALU)
		block(-3.17,-3.16,1.10,2.0,z-.56,z-.02,"6d7a7c")
		block(-3.17,-3.16,1.10,2.0,z+.02,z+.56,"82908f")
	for k in 4:
		tube(pipes,at(-3.18,.4+1.1*k,-4.4),.055,.05,"8c8573")
	pole(-3.18,.0,4.0,-4.4,.04,"b9af86")
	# 위층 외벽은 가로로 긴 돌결 판을 한 줄씩 어긋나게 붙였다.
	for k in 8:
		var y := 2.70+.172*k
		block(-3.1,2.5,y-.006,y+.006,0.,.006,"a39b76")
		for i in 9:
			var x := -3.0+.68*i+.34*(k%2)
			if (i*5+k*3)%4==0 and x<2.45 and not (x>-.72 and x<.45 and y<3.6 and y>2.74):
				block(x-.004,x+.004,y,y+.17,0.,.005,"a39b76")
	sash(-.62,.32,2.80,3.56,.02,["7b878c","929da0"],ALU)
	block(-.72,.42,2.70,2.75,.0,.12,ALU)
	# 갈색 비닐 차양
	piece(at(-.34,2.45,.36),Vector3(5.30,.012,.86),"canvas_4a3a36",Basis(Vector3.RIGHT,.55))
	# 천 끝을 말아 감은 희끗한 파이프와 양옆 살
	bar(-2.99,2.31,2.225,.725,.014,"d3d5d1")
	for x: float in [-2.99,-1.22,.55,2.31]:
		span(at(x,2.665,.02),at(x,2.225,.72),.018,.018,"d3d5d1")
	# 왼쪽 잿빛 알루미늄 문 두 짝, 크림빛 벽, 나무 문
	block(-2.98,-1.18,.0,2.02,.0,.05,"7d8485")
	for i in 2:
		block(-2.90+.88*i,-2.10+.88*i,.06,1.96,.05,.075,"9aa1a1")
		block(-2.80+.88*i,-2.20+.88*i,1.02,1.84,.075,.082,"56646a")
	block(-1.15,-.44,.0,2.05,.0,.02,"white_wall")
	block(-1.12,-.62,1.70,1.96,.05,.16,"dfe6ea")
	letter("凪の戸",at(-.87,1.83,.168),.15,"2f5b9c")
	block(-.42,.26,.0,2.03,.0,.07,"4c3324")
	block(-.36,.20,.04,1.97,.07,.105,"orange_board")
	for q: Array in [[-.28,-.24,.12,1.92],[.08,.12,.12,1.92]]:
		block(q[0],q[1],q[2],q[3],.105,.116,"orange_board")
	for h: float in [.12,.72,1.30,1.88]:
		block(-.28,.12,h,h+.05,.105,.116,"orange_board")
	block(-.24,.08,1.35,1.88,.105,.109,"8b979c")
	tube(pipes,at(-.31,1.02,.125),.026,.04,"8b7a4e",0.,PI*.5)
	block(.76,1.02,1.02,1.86,.0,.06,"5a3c28")
	block(.80,.98,1.07,1.81,.06,.067,"8a7f55")
	block(.88,.90,1.07,1.81,.066,.072,"5a3c28")
	# 오른쪽으로 물러난 벽감과 붉은 긴 화분
	block(1.10,2.34,.02,2.12,.0,.012,WALL)
	for y in 11:
		block(1.10,2.34,.16+.18*y,.168+.18*y,.012,.016,"a9a27c")
	# 벽감 왼쪽 위의 층진 까치발. 사진에는 기둥이 없다.
	for k in 4:
		block(1.10,1.44-.09*k,2.10-.11*k,2.20-.11*k,.0,.30-.06*k,WALL)
	block(2.24,2.50,.0,2.20,.0,.15,WALL)
	trough(1.62,.03,.16,.54,"a8382c")
	block(-1.15,1.10,.0,.15,.02,.045,"4a3a30")
	block(2.24,2.50,.0,.15,.15,.165,"4a3a30")
	block(-3.1,2.5,-.12,.060,.0,.62,"concrete_strip")
	# 옥상의 파란 빛 골판 지붕과 접시 안테나
	clear_roof(at(-1.10,4.62,-1.15),Vector2(3.4,2.3),-.26)
	for i in 6:
		piece(at(-2.75+.66*i,4.595,-1.15),Vector3(.035,.035,2.34),"4d5253",Basis(Vector3.RIGHT,-.26))
	for z: float in [-1.08,0.,1.08]:
		piece(at(-1.10,4.575+z*.262,-1.15+z*.966),Vector3(3.4,.04,.035),"4d5253")
	for x: float in [-2.7,.5]:
		pole(x,4.1,4.38,-.12,.025,"55595a")
		pole(x,4.1,4.86,-2.15,.025,"55595a")
	gear.put("dish",Transform3D((Basis(Vector3.UP,.35)*Basis(Vector3.BACK,1.38)).scaled(Vector3.ONE*1.05),at(1.52,4.50,-.05)))
	# 틈 쪽 모서리의 배수관
	for x: float in [2.60,2.70]:
		pole(x,.05,2.3+14.*(x-2.6),-.15,.027,"d3cba5")
	bar(2.4,2.72,2.05,.02,.03,"d3cba5")
	block(2.52,2.74,2.28,2.46,-.24,-.04,"d3cba5")
	block(2.52,2.86,-.1,.02,-3.,.30,"776f60")

func black_house() -> void:
	const X0 := 2.86
	const X1 := 10.2
	const W := "clay_wall"
	block(X0,X1,-.3,6.95,-8.7,0.,W)
	# 서쪽 옆벽을 덮은 갈색 골함석
	block(X0-.05,X0,2.9,7.1,-8.7,-.05,"brown_tin")
	block(X1,X1+.04,4.0,7.1,-8.7,-.05,"brown_tin")
	# 1층: 셔터, 창살 친 창, 널문
	block(X0,X1,-.12,.06,.0,.95,"apron")
	block(3.72,5.28,.06,2.12,.0,.05,"slat_7d5f5b")
	block(3.66,5.34,2.12,2.36,.0,.16,"574036")
	for x: float in [3.68,5.32]:
		block(x-.035,x+.035,.06,2.4,.0,.08,"4a332a")
	sash(5.46,6.84,1.36,2.04,.02,["46504f","3b4546","4b5554"],BRONZE)
	for k in 14:
		block(5.44+.107*k,5.456+.107*k,1.28,2.12,.13,.146,"6f675a")
	for y: float in [1.36,1.70,2.05]:
		block(5.40,6.90,y-.014,y+.014,.118,.132,"6f675a")
	block(7.12,7.92,.06,2.05,.0,.05,TIMBER)
	block(7.18,7.86,.10,2.0,.05,.08,"char_board")
	for k in 6:
		block(7.22+.11*k,7.235+.11*k,.14,1.96,.08,.09,"231d19")
	block(6.36,6.64,1.06,1.12,.0,.03,ALU)
	block(8.22,8.84,.06,2.0,.0,.04,"2f3130")
	# 쇠기둥 차양
	piece(at((X0+X1)*.5,2.47,.50),Vector3(X1-X0+.05,.03,1.06),"6f655a",Basis(Vector3.RIGHT,.09))
	block(X0,X1,2.34,2.42,.98,1.02,"564a42")
	for x: float in [2.92,5.06,7.60,10.05]:
		block(x-.035,x+.035,.0,2.38,.90,.97,"40352f")
	for k in 8:
		piece(at(X0+.1+.92*k,2.42,.50),Vector3(.035,.045,1.02),"574a40",Basis(Vector3.RIGHT,.09))
	span(at(2.95,1.92,.90),at(3.64,1.92,.06),.034,.034,"d8d8d2")
	tiled_eave(X0-.05,X1+.05,2.66,.86,.32)
	# 2층과 3층: 발을 친 창과 나무 난간, 층마다 깊은 처마
	for floor_y: float in [3.20,5.20]:
		var top := floor_y>5.
		var x0 := 4.35
		block(x0-.10,9.85,floor_y-.10,floor_y+1.28,.0,.05,TIMBER)
		sash(x0,9.75,floor_y,floor_y+1.18,.05,["천","3b3f3b","444a45","353b38","3f4440","353b38","444a45","3f4440"],"4b3c30")
		block(x0-.14,9.89,floor_y+1.26,floor_y+1.34,.0,.24,TIMBER)
		for i in 5:
			var a := x0+.70+.94*i
			if top and i==1:
				reed(a,a+.86,floor_y+.42,floor_y+1.16,.17,.9)
			else:
				reed(a,a+.90,floor_y+.10+.10*(i%2),floor_y+1.18,.16+.012*(i%2),.3 if i==4 else 0.)
			block(a+.90,a+.94,floor_y+.10,floor_y+1.18,.13,.17,"6b5a48")
		balustrade(x0-.05,9.89,floor_y-.12,floor_y+.34,.36,.105,"5b4a3c")
		for x: float in [x0,7.1,9.85]:
			block(x-.03,x+.03,floor_y-.2,floor_y+.42,.33,.39,"5b4a3c")
			block(x-.03,x+.03,floor_y-.2,floor_y-.13,.0,.36,TIMBER)
	# 두 층 사이 처마와 맨 위 지붕
	for row: Array in [[4.74,.88,.14],[6.92,.92,.20]]:
		var y: float = row[0]
		piece(at((X0+X1)*.5,y+row[2]*.5,row[1]*.5),Vector3(X1-X0+.40,.045,row[1]+.04),"2a221e",Basis(Vector3.RIGHT,atan2(row[2],row[1])))
		block(X0-.2,X1+.2,y-.10,y+.03,row[1]-.03,row[1]+.01,"3a2b25")
		bar(X0-.2,X1+.2,y-.06,row[1]+.05,.045,"40302a")
		for k in 17:
			piece(at(X0+.05+.44*k,y+row[2]*.5-.06,row[1]*.5),Vector3(.045,.07,row[1]),"31261f",Basis(Vector3.RIGHT,atan2(row[2],row[1])))
	piece(at((X0+X1)*.5,7.65,-1.9),Vector3(X1-X0+.45,.08,4.1),"4a3227",Basis(Vector3.RIGHT,.26))
	piece(at((X0+X1)*.5,7.65,-5.9),Vector3(X1-X0+.45,.08,4.1),"4a3227",Basis(Vector3.RIGHT,-.26))
	for x: float in [X0,X1]:
		piece(at(x,7.34,-3.9),Vector3(.05,1.0,3.4),"brown_tin")
	# 처마 위 실외기, 벽을 타는 관과 전선
	gear.put("ac_ring",Transform3D(Basis.from_scale(Vector3(.84,.84,1.)),at(3.94,3.06,.34)))
	gear.put("ac_stand",Transform3D(Basis(),at(3.94,2.76,.34)))
	gear.put("dish",Transform3D(Basis(Vector3.UP,-.3),at(9.7,3.05,.45)),"8f8c84")
	gear.pipe([at(4.18,3.2,.08),at(4.18,4.62,.08),at(5.3,4.62,.08)],.035,"6b5b49")
	pole(X1-.10,.1,4.7,.06,.03,"8a7a66")
	for y: float in [1.25,1.68]:
		block(9.95,10.15,y,y+.32,.04,.17,"9a9a92")
	block(9.68,9.9,1.05,1.45,.04,.2,"8a2f26")
	# 흰 긴 화분과 블록, 노란 바구니를 얹은 배달 오토바이
	trough(3.58,.06,.80,.52,"d3d5d1")
	# 화분은 긴 화분 위에 뉘어 놓고, 둘은 옆에 기대 세웠다.
	for q: Array in [[3.46,.33,.80,1.35],[3.66,.33,.78,1.65],[3.96,.14,.82,.45],[4.08,.13,.70,.0]]:
		var pot := at(q[0],q[1],q[2])
		tube(pipes,pot,.068,.15,"9a5236",0.,q[3])
		tube(pipes,pot+Vector3(sin(q[3])*.075,cos(q[3])*.075,0),.080,.03,"a85f40",0.,q[3])
	for k in 2:
		block(3.0,3.2,.06+.2*k,.25+.2*k,.55,.93,"9a958a")
	var bike := Transform3D(Basis(Vector3.UP,PI+.14),at(6.08,.06,.52))
	gear.put("mouth_delivery_bike",bike,"233c86")
	gear.put("mouth_load_crate",bike*Transform3D(Basis.IDENTITY,Vector3(-.66,.76,0)),"e8a81c")
	gear.put("mouth_load_crate",bike*Transform3D(Basis.from_scale(Vector3(.72,.9,.95)),Vector3(.62,.80,0)),"e0901c")
	# 도랑을 덮은 무늬 쇠판
	for k in 3:
		block(2.08+.98*k,3.045+.98*k,-.02,.066,.97,1.27,"worn_plate")
	for k in 100:
		block(5.04+.052*k,5.068+.052*k,-.02,.060,.99,1.25,"2f3130")
	for z: float in [.98,1.26]:
		block(5.02,10.2,-.02,.066,z-.012,z+.012,"2f3130")

## 볕이 비치는 푸르스름한 골판 지붕(shaders/RibRoof.gdshader)
func clear_roof(middle: Vector3,size: Vector2,rise: float) -> void:
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://shaders/RibRoof.gdshader")
	sheet.set_shader_parameter("size",size)
	sheet.set_shader_parameter("tint",Color("5b7f9c"))
	sheet.set_shader_parameter("glow",.10)
	sheet.set_shader_parameter("cover",.66)
	sheet.set_shader_parameter("grain",HarePictures.gen("p_stone_grain","Color"))
	for side: float in [1.,-1.]:
		var plane := PlaneMesh.new()
		plane.size = size
		plane.material = sheet
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.transform = Transform3D(Basis(Vector3.RIGHT,rise)*Basis(Vector3.BACK,0. if side>0. else PI),middle)
		add_child(node)

## 흙만 남은 긴 화분
func trough(x: float,y: float,z: float,wide: float,tint: String) -> void:
	block(x-wide*.5,x+wide*.5,y,y+.19,z-.10,z+.10,tint)
	block(x-wide*.5-.015,x+wide*.5+.015,y+.17,y+.205,z-.115,z+.115,tint)
	block(x-wide*.5+.02,x+wide*.5-.02,y+.205,y+.209,z-.085,z+.085,"4a3b2f")

func white_hall() -> void:
	const X0 := 10.32
	const X1 := 17.5
	const S := "pale_stone"
	const Z := -1.0
	block(X0,X1,-.3,3.92,-11.,Z,S)
	# 가로 줄눈과 엇갈린 세로 줄눈
	for k in 9:
		var y := .62+.44*k
		if y<3.8:
			block(X0,X1,y-.011,y+.011,Z,Z+.004,"aaa69b")
			for i in 7:
				var x := X0+.55+1.1*i+.55*(k%2)
				if x<X1-.1:
					block(x-.009,x+.009,y,minf(y+.44,3.85),Z,Z+.003,"b0aca1")
	block(X0-.02,X1+.02,-.1,.55,Z,Z+.07,"a39d8e")
	# 처마 돌림띠 세 단과 옥상 난간
	for row: Array in [[3.82,3.98,.12],[3.98,4.22,.05],[4.22,4.32,.22],[4.32,4.46,.30],[4.46,4.60,.18]]:
		block(X0-.1,X1+row[2]*.6,row[0],row[1],-11.,Z+row[2],"cbc6b9")
	for y: float in [4.82,4.98,5.14]:
		bar(X0,X1+.1,y,Z+.12,.018,"d9dad6")
	for k in 12:
		pole(X0+.05+.62*k,4.6,5.16,Z+.12,.02,"d9dad6")
	for k in 3:
		tube(pipes,at(X1+.08,4.82+.16*k,Z-2.),.018,4.2,"d9dad6",0.,PI*.5)
	for k in 6:
		pole(X1+.08,4.6,5.16,Z-.7*k,.02,"d9dad6")
	# 노란 블라인드를 내린 창. 앞에 낮은 쇠살을 댔다.
	for x: float in [11.55,14.95,16.42]:
		block(x-.46,x+.46,1.76,3.46,Z,Z+.05,"cdc8bb")
		block(x-.38,x+.38,1.86,3.36,Z+.05,Z+.06,"b3ae72")
		for k in 24:
			block(x-.37,x+.37,1.88+.061*k,1.892+.061*k,Z+.06,Z+.066,"9c975c")
		for bx: float in [-.38,0.,.38]:
			block(x+bx-.025,x+bx+.025,1.84,3.38,Z+.05,Z+.09,"d6d6d0")
		for y: float in [1.86,2.62,3.36]:
			block(x-.4,x+.4,y-.025,y+.025,Z+.05,Z+.09,"d6d6d0")
		balustrade(x-.44,x+.44,1.78,2.12,Z+.20,.11,"d9d9d4")
		block(x-.54,x+.54,1.66,1.76,Z,Z+.16,"c2bdb0")
	# 유리 현관과 회색 박공 지붕을 얹은 포치
	block(12.62,13.98,.35,2.72,Z,Z+.05,"8d9290")
	for i in 2:
		block(12.68+.64*i,13.28+.64*i,.42,2.62,Z+.05,Z+.06,"pane")
		block(12.71+.64*i,13.25+.64*i,1.42,1.62,Z+.06,Z+.064,"4b93a8")
	block(13.36,13.40,1.0,1.7,Z+.06,Z+.12,ALU)
	tube(pipes,at(12.98,1.98,Z+.062),.17,.008,"4ba3bb",0.,PI*.5)
	for x: float in [12.42,14.32]:
		block(x-.06,x+.06,.2,2.56,.46,.58,"70746e")
	block(12.2,14.55,2.50,2.64,Z,.66,"868b84")
	for side: float in [-1.,1.]:
		piece(at(13.38+side*.66,2.99,-.17),Vector3(1.54,.06,1.86),"8a8f89",Basis(Vector3.BACK,-side*.46))
		piece(at(13.38+side*.66,2.98,.78),Vector3(1.52,.13,.05),"969b92",Basis(Vector3.BACK,-side*.46))
	for k in 12:
		var h := .64*(k+.5)/12.
		var w := 1.2*(1.-(k+.5)/12.)
		block(13.38-w,13.38+w,2.64+h-.027,2.64+h+.027,.55,.62,"83887f")
	# 타일 경사로와 갈색 손잡이, 앞의 낮은 턱
	block(X0,14.42,-.15,.30,Z,.40,"776b5b")
	piece(at(15.86,.075,-.30),Vector3(2.90,.16,1.40),"776b5b",Basis(Vector3.BACK,-.10))
	block(14.42,17.3,-.15,.03,Z,.40,"6f6455")
	for i in 14:
		block(X0+.31*i-.004,X0+.31*i+.004,.0,.302,.40,.403,"574d41")
		block(X0+.31*i-.004,X0+.31*i+.004,.30,.303,Z,.40,"5d5346")
	for k in 4:
		block(X0,14.42,.30,.303,-.78+.31*k,-.772+.31*k,"5d5346")
	for x: float in [10.42,11.2,11.9,12.42,14.4,15.6,16.4,17.2]:
		pole(x,.0,1.22-(.05*(x-14.) if x>14. else 0.),.50,.024,"5a5650")
	for y: float in [.78,1.2]:
		bar(10.42,12.42,y,.50,.022,"5a5650")
		span(at(14.4,y-.03,.50),at(17.2,y-.17,.50),.042,.042,"5a5650")
		bar(12.42,14.4,y-.12,.50,.012,"8b8f8e")
	gear.put("bench",Transform3D(Basis(),at(11.4,.34,-.35)),"8d7a66")
	for k in 9:
		if k not in [0,3]:
			block(X0+.08+.82*k,X0+.892+.82*k,-.03,.036,.66,1.08,"worn_plate")
	# 1.2 m 물러난 위 세 층. 창 사이마다 회보라 벽돌, 모서리와 창 둘레는 흰 돌.
	const U := -2.2
	block(X0+.05,X1-.05,4.6,12.0,-11.,U,S)
	for i in 3:
		var x := X1-1.45-1.88*i
		for k in 3:
			var y := 5.22+2.48*k
			block(x-.46,x+.46,y-.80,y+.80,U,U+.10,"cdc8bb")
			block(x-.35,x+.35,y-.66,y+.68,U+.10,U+.11,["46565a","55655f","3d4c52"][(i+k)%3])
			for bx: float in [-.35,.35]:
				block(x+bx-.02,x+bx+.02,y-.66,y+.68,U+.10,U+.15,"8f9b94")
			block(x-.35,x+.35,y+.24,y+.29,U+.10,U+.14,"9ba69f")
			block(x-.32,x+.32,y-.62,y+.20,U+.11,U+.114,["a9aca3","8d948d"][(i+k)%2])
			balustrade(x-.40,x+.40,y-.70,y-.24,U+.26,.09,"d9dad6")
			block(x-.54,x+.54,y+.80,y+.88,U,U+.18,"d5d0c4")
			if k<2:
				block(x-.34,x+.34,y+1.02,y+1.56,U,U+.05,"c9c4b7")
				block(x-.12,x+.12,y+1.18,y+1.42,U+.05,U+.08,"b7b2a5")
		if i<2:
			block(x-1.36,x-.52,4.6,11.5,U,U+.045,"tile_a5a1a6")
			for bx: float in [-1.40,-.48]:
				block(x+bx-.05,x+bx+.05,4.6,11.5,U,U+.08,"d2cdc1")
	for row: Array in [[11.5,11.66,.14],[11.66,11.84,.26],[11.84,12.0,.36]]:
		block(X0-.1,X1+.1,row[0],row[1],-11.,U+row[2],"d0cbbf")
	for k in 9:
		var w := 1.75*(1.-(k+.5)/9.)
		block(13.9-w,13.9+w,12.0+.10*k,12.1+.10*k,U-.25,U+.14,"cdc8bc")
	# 낮은 뒤채
	block(6.2,22.6,-.3,7.6,-17.8,-11.,S)
	block(6.1,22.7,7.6,7.75,-17.9,-10.9,"a7a295")
	for i in 5:
		sash(7.0+3.1*i,8.3+3.1*i,5.0,6.1,-10.98,["55646a","62716f"],ALU)
	# 외벽 등, 환기구, 녹슨 옛 쇠기둥
	for x: float in [15.9,16.2]:
		tube(pipes,at(x,3.72,Z+.03),.075,.06,"5c564d",0.,PI*.5)
	block(15.72,16.0,3.30,3.52,Z,Z+.24,"c9c8bf")
	block(17.18,17.30,.0,5.2,-.42,-.30,"rust")
	block(17.15,17.33,2.6,2.68,-.45,-.27,"4a2d22")
	# 흰 아치 울타리와 블록담, 그 위 종이상자
	for k in 4:
		for i in 5:
			block(16.55+.40*i-.2*(k%2),16.94+.40*i-.2*(k%2),-.1+.19*k,.085+.19*k,.02,.14,["8b877d","948f84","817d74"][(i+k)%3])
	for i in 10:
		pole(16.46+.19*i,.66,1.26,.08,.014,"dcdcd6")
	for i in 5:
		for k in 6:
			var a := PI*k/6.
			var b := PI*(k+1)/6.
			var c := at(16.555+.38*i,1.26,.08)
			span(c+Vector3(cos(a)*.095,sin(a)*.12,0),c+Vector3(cos(b)*.095,sin(b)*.12,0),.024,.024,"dcdcd6")
	bar(16.40,18.2,.80,.08,.014,"dcdcd6")
	gear.put("mouth_carton",Transform3D(Basis(Vector3.UP,.12),at(17.72,.47,-.28)))
	block(17.5,18.05,.0,1.15,-.62,-.12,"7d7868")
	block(17.55,18.0,1.15,1.46,-.56,-.18,"8c6c47")
	block(17.5,18.1,-.3,3.6,-1.5,-1.4,"5d5a52")

func tin_shop() -> void:
	const X0 := 18.12
	const X1 := 22.58
	block(X0,X1,2.05,5.0,-8.2,0.,"rust")
	block(X0,X1,-.3,2.05,-8.2,-.62,"6a5d4d")
	block(X0,X0+.10,-.3,2.05,-.62,.0,"rust")
	block(X1-.08,X1,-.3,2.05,-.62,.0,"rust")
	block(X0-.05,X1+.05,4.96,5.07,-8.25,.08,"5b3626")
	for k in 9:
		block(X0+.5*k,X0+.03+.5*k,5.07,5.11,-8.2,.06,"6b3f2a")
	# 큰 알루미늄 창과 그 위의 녹슨 눈썹 차양
	sash(18.92,20.64,3.32,4.46,.03,["3b4d5e","465a6d"],ALU)
	piece(at(19.78,4.66,.17),Vector3(2.25,.03,.36),"5c2f20",Basis(Vector3.RIGHT,.24))
	block(18.66,20.90,4.57,4.63,.32,.35,"4a271c")
	# 칠이 벗겨진 그림판. 고양이 실루엣만 옅게 남았다.
	block(18.98,20.62,2.32,3.12,.02,.06,"54483a")
	for k in 13:
		var x := 19.10+.112*k
		block(x,x+.09+.05*sin(k*3.1),2.40+.13*(k%3),2.62+.17*((k*2)%3),.06,.064,["8d8473","3b3a36","6e5a41","a09886","46362b"][k%5])
	for i in 2:
		tube(pipes,at(19.42+.55*i,2.62,.066),.13,.008,"b7b1a1",0.,PI*.5)
		tube(pipes,at(19.42+.55*i,2.79,.066),.08,.008,"b7b1a1",0.,PI*.5)
		for s: float in [-1.,1.]:
			piece(at(19.42+.55*i+s*.05,2.87,.066),Vector3(.05,.05,.008),"b7b1a1",Basis(Vector3.BACK,PI*.25))
	# 빛바랜 비닐 차양. 왼쪽은 옥색, 오른쪽은 붉은 줄무늬.
	for k in 22:
		var x := X0+.02+.2*k
		piece(at(x+.10,2.13,.50),Vector3(.2,.016,1.06),(["9fa89c","7f9084"] if k<9 else ["9a5a5c","b3a79c"])[k%2],Basis(Vector3.RIGHT,.24))
		block(x,x+.2,1.90,1.995,1.005,1.015,(["8f998d","6f8074"] if k<9 else ["8a4c4e","a3978c"])[k%2])
	# 통나무 기둥 둘
	for x: float in [18.72,21.92]:
		tube(pipes,at(x,1.0,.92),.05,2.0,"6d563f",.012)
		tube(pipes,at(x+.02,1.35,.95),.03,.12,"5a4633",.9)
	block(X0-.02,X1,-.12,.052,-.6,1.0,"apron")
	var stall := preload("res://world/districts/shopping/ParkShops.gd").new()
	add_child(stall)
	stall.position = at(18.16,.45,-.62)
	stall.stall(timber)
	# 비스듬히 선 세로 간판, 매대, 돌절구 화분과 자잘한 화분
	var stand := Transform3D(Basis(Vector3.UP,-.10)*Basis(Vector3.RIGHT,-.06),at(18.42,.02,1.10))
	piece(stand*Vector3(0,.78,0),Vector3(.42,1.50,.03),"d5dad0",stand.basis)
	piece(stand*Vector3(0,.72,.017),Vector3(.38,1.16,.006),"5d8f79",stand.basis)
	for i in 4:
		letter("風待ち店"[i],stand*Vector3(0,1.14-.27*i,.028),.25,"eef0e6",-.10)
	piece(stand*Vector3(0,1.42,.017),Vector3(.34,.12,.006),"b84a3e",stand.basis)
	for k in 3:
		tube(pipes,at(19.36,[.10,.34,.58][k],.86),[.17,.13,.20][k],[.22,.28,.24][k],["7e786c","736d62","878174"][k])
	gear.put("lane_tuft",Transform3D(Basis.from_scale(Vector3.ONE*.55),at(19.36,.70,.86)))
	for table: Array in [[18.95,.42,.62],[21.35,.40,.62]]:
		var x: float = table[0]
		block(x-.42,x+.42,.46,.50,table[2]-.22,table[2]+.22,"7b6148")
		for sx: float in [-.38,.38]:
			for sz: float in [-.18,.18]:
				block(x+sx-.02,x+sx+.02,.03,.46,table[2]+sz-.02,table[2]+sz+.02,"5c4735")
		for k in 7:
			var h := .07+.05*((k*3)%4)
			block(x-.38+.11*k,x-.29+.11*k,.50,.50+h,table[2]-.12+.05*(k%3),table[2]+.02+.05*(k%3),["a5894f","7c8f8a","8c4a39","c2b592","5b6b51","9f6a3b","b9b7ab"][k])
	gear.put("crate",Transform3D(Basis(Vector3.UP,.2),at(21.75,.03,.60)),"b98f5a")
	gear.put("boxes",Transform3D(Basis(Vector3.UP,-.1).scaled(Vector3.ONE*.7),at(22.28,.03,.25)))
	gear.put("stool",Transform3D(Basis(),at(22.25,.03,.80)),"9b6a4a")
	for i in 5:
		gear.put(["pot_jade","pot_sansevieria","pot_geranium","pot_aloe","pot_shrub"][i],Transform3D(Basis(Vector3.UP,i*1.9).scaled(Vector3.ONE*[.6,.62,.55,.6,.42][i]),at([18.78,20.72,21.02,21.62,18.22][i],.03,[.98,.92,.98,.98,.75][i])))
	# 처마에서 내려오는 흰 배수관
	gear.pipe([at(18.06,4.6,.06),at(18.06,3.9,.06),at(18.0,3.6,-.1),at(18.0,.1,-.1)],.045,"cfccc2")

func rose_house() -> void:
	const X0 := 22.60
	const X1 := 26.60
	const W := "rose_wall"
	block(X0,X1,-.3,5.60,-9.4,0.,W)
	block(X0-.03,X1+.03,5.60,5.72,-9.45,.06,"55392c")
	for x: float in [23.9,25.25]:
		block(x-.006,x+.006,2.50,5.6,.0,.004,"97857a")
	block(X0,X1,4.88,4.90,.0,.005,"97857a")
	sash(23.30,26.10,3.35,4.38,.03,["천","천","천","천"],BRONZE)
	piece(at(24.70,4.63,.12),Vector3(3.10,.03,.27),"6b5136",Basis(Vector3.RIGHT,.16))
	block(23.14,26.26,4.53,4.58,.0,.23,"4c3a2b")
	balustrade(23.08,26.24,3.22,3.72,.30,.105,"3a332e")
	bar(23.0,26.32,3.12,.30,.02,"3a332e")
	for x: float in [23.08,26.24]:
		block(x-.02,x+.02,3.18,3.22,.0,.30,"3a332e")
		block(x-.02,x+.02,3.70,3.74,.0,.30,"3a332e")
	# 층 사이의 적갈색 물끊기
	block(X0-.02,X1+.02,2.40,2.46,.0,.12,"6a3b2c")
	block(X0,X1,1.98,2.40,.0,.02,"b3a48a")
	# 갈색 미닫이 현관
	block(22.86,24.26,.02,2.32,.0,.05,BRONZE)
	block(22.94,24.18,1.94,2.24,.05,.058,"2f3432")
	for i in 2:
		var x := 22.94+.62*i
		block(x,x+.62,.06,1.90,.05,.075+.02*i,"4a4038")
		for j in 2:
			block(x+.07+.26*j,x+.29+.26*j,.80,1.80,.075+.02*i,.082+.02*i,"2e3634")
			block(x+.07+.26*j,x+.29+.26*j,.14,.76,.075+.02*i,.082+.02*i,"b3b2a9")
	block(23.52,23.55,.95,1.15,.095,.13,ALU)
	# 흰 천을 친 큰 창과 풀빛 타일 허리벽
	sash(24.52,26.16,1.08,2.14,.03,["천","천"],BRONZE)
	block(24.40,X1,2.20,2.28,.0,.16,"c3b79d")
	block(24.30,X1-.02,.04,1.0,.0,.035,"chip")
	block(X0+.02,22.84,.04,1.0,.0,.035,"chip")
	block(X0,X1,-.12,.04,.0,.24,"6e675c")
	gear.put("ac_grid",Transform3D(Basis(),at(26.0,.06,.12)))
	# 옥상의 목재 살 울
	for k in 26:
		block(23.55+.11*k,23.60+.11*k,5.72,7.35,-1.05,-1.02,"33271f")
	for y: float in [5.9,6.35,6.8,7.25]:
		block(23.5,26.42,y-.03,y+.03,-1.02,-.98,"3d2f25")
	piece(at(24.95,7.6,-2.6),Vector3(3.3,.03,3.4),"7e7a70",Basis(Vector3.RIGHT,.12))
	for x: float in [23.5,26.4]:
		pole(x,5.7,7.7,-1.1,.04,"5e5a52")
	# 오른쪽 틈: 위는 바랜 골함석, 아래는 갈색 쪽문
	block(26.60,27.32,2.55,4.95,-.18,-.12,"8f9084")
	for k in 10:
		block(26.62+.07*k,26.645+.07*k,2.55,4.95,-.12,-.10,"a9aa9d")
	block(26.62,27.30,.0,1.62,-.42,-.36,"4a4038")
	block(26.70,27.22,.08,1.54,-.36,-.345,"564a42")
	block(26.58,27.34,-.3,2.5,-1.8,-1.7,"4d4a43")
	block(26.62,27.32,-.12,.03,-1.7,.1,"6e675c")
	pole(27.20,.0,2.7,-.06,.04,"b9a98c")
	for k in 9:
		block(X0+.02+.44*k,X0+.45+.44*k,-.03,.036,.52,.90,"worn_plate")

func rough_block() -> void:
	const X0 := 27.34
	const X1 := 33.10
	const W := "rough_wall"
	setback = .55
	block(X0,X1,-.3,11.8,-10.1,0.,W)
	block(X0-.04,X1+.04,11.8,11.92,-10.14,.05,"857c66")
	# 층마다 두 짝 창 셋이 틈 없이 이어진다. 자리는 N370 사진 0도와 45도에서 쟀다.
	for y0: float in [4.50,7.22,9.94]:
		for i in 3:
			var x0 := 28.08+1.56*i
			sash(x0+.05,x0+1.51,y0+.05,y0+1.22,.02,["4b5956","76889a"],"d3d5d1")
		block(28.02,32.82,y0-.05,y0-.01,.0,.08,"d3d5d1")
	block(X0,X1,2.90,2.98,.0,.09,"a39d8e")
	# 흰 틀 유리문. 왼쪽은 넓은 문짝, 오른쪽은 좁은 붙박이창이고 위에 가로창이 있다.
	block(27.90,29.10,.05,2.56,.0,.05,"c9ccc9")
	block(27.96,28.72,2.12,2.50,.05,.056,"4c5b55")
	block(28.80,29.04,2.12,2.50,.05,.056,"4c5b55")
	block(27.99,28.69,1.02,2.00,.05,.056,"394a44")
	block(27.99,28.69,.16,.92,.05,.056,"394a44")
	for y: float in [.16,.72,1.24,1.66]:
		block(28.82,29.02,y,y+(.50 if y<.7 else .46 if y<1.2 else .36),.05,.056,"4a5a53")
	block(28.72,28.75,.85,1.25,.05,.11,"e4e6e3")
	block(28.52,28.60,2.48,2.58,.05,.12,"a33a2e")
	block(29.26,32.72,.03,2.52,.0,.05,"slat_b6b8b7")
	block(29.20,32.78,2.52,2.57,.0,.07,"a39d8e")
	block(27.58,27.76,1.30,1.62,.0,.03,"24282a")
	block(29.12,29.24,2.28,2.42,.0,.16,"c9ccc9")
	block(X0,X1,-.12,.055,.0,.30,"apron")
	for k in 6:
		block(X0+.86*k,X0+.845+.86*k,-.03,.050,.44,.90,["39352f","423c35","322f2a"][k%3])
	# 세로로 내건 흰 간판. 글자는 비우고 옅은 줄만 남긴다.
	for y0: float in [4.0,6.4]:
		block(33.08,33.14,y0,y0+2.1,.10,.62,"cfd3d0")
		for k in 6:
			block(33.075,33.145,y0+.25+.27*k,y0+.36+.27*k,.28,.44,"5c7a72")
	# 옥상 난간
	for y: float in [12.22,12.55,12.9]:
		bar(X0,X1,y,-.1,.02,"d1d3cf")
	for k in 9:
		pole(X0+.05+.70*k,11.9,12.92,-.1,.022,"d1d3cf")
	gear.pipe([at(27.44,11.6,.06),at(27.44,2.9,.06),at(27.44,.1,.06)],.04,"9d927a")
	setback = 0.
	block(X0,X1,-.12,.048,-.30,-.10,"apron")
