extends "res://world/districts/east/EastFront.gd"
## 본통 동쪽(N273·N279·N252·N242·N233·N222) 남쪽 가게와 나무 울타리 마당.
## x는 가게 동쪽 끝에서 서쪽으로 잰다(길에서 보아 왼쪽이 동쪽). 상호는 모두 지어냈다.
const FENCE := "8a4a35"
const FENCE_DARK := "6e3829"
const WHITE := "cbc5b7"

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	begin(village,height)
	fence_yard()
	liquor_shop()
	umbrella_shop(village)
	screen_passage()
	dress_shop()
	rubber_shop()
	tea_house()
	arch_shop()
	finish_coats()
	wall = Transform3D.IDENTITY

# --- 나무 울타리 마당과 뒤편의 긴 벽(N252 남서, N279 동쪽) ---------------------

func fence_yard() -> void:
	# 마당 안쪽 큰 벽. 원본은 연회색 판을 붙인 여러 층 건물이다.
	plot(45.30,8.20,false)
	const W := 15.3
	flat(0,W,-.3,11.6,.0,"hotel")
	edge(W,-.3,11.6,-.3,0.,1.,"hotel")
	shelf(0,W,11.6,-.6,0.,1.,"hotel")
	b(W*.5,11.6,.02,W+.1,.14,.16,"a9b0bd")
	for i in 5:
		for k in 4:
			if k==0 and i in [2,3]:
				continue
			var x := 1.55+i*3.05
			var y := 3.30+(k-0)*2.05
			b(x,y,.03,.92,1.02,.06,"d9dce0")
			sash(x-.40,x+.40,y-.45,y+.45,.07,1 if i%2 else 2,"e6e8ea",["6f8794","4c5a63","7f98a6"][(i+k)%3],.045)
			b(x,y-.55,.08,1.0,.04,.14,"c5cad2")
			b(x+.68,y+.30,.06,.12,.12,.12,"aeb5c0")
	for x: float in [.35,7.6]:
		gear.pipe([wall*Vector3(x,11.4,.08),wall*Vector3(x,.05,.08)],.04,"aab1be")
	# 1층의 어두운 창과 짧은 처마
	b(8.4,2.35,.06,4.2,1.0,.05,"2f3336")
	b(8.4,2.95,.30,4.6,.10,.62,"9aa0a8")
	b(8.4,1.80,.07,4.3,.08,.10,"c5cad2")
	close("YardWall_")
	# 길을 따라 선 가로널 울타리. 두 칸으로 나뉘고 사이에 푸른 기둥이 선다.
	plot(40.45,4.50,false)
	fence(0.,4.55)
	fence(5.35,11.05)
	# 차고 옆과 뒤를 두르는 울타리
	aim(40.45,8.0,Vector3(ALONG.y,0,-ALONG.x))
	fence(.0,3.5)
	plot(45.2,7.75,false)
	fence(.1,4.75)
	# 울타리 밑의 화단과 화분
	plot(40.45,4.50,false)
	b(5.4,.10,.22,10.6,.22,.05,"7d766a")
	b(5.4,.14,.11,10.6,.10,.18,"4a3b2e")
	var out := wall.basis.z
	gear.row(wall*Vector3(.2,.02,.52),wall*Vector3(4.6,.02,.52),out,252,.72)
	gear.row(wall*Vector3(6.6,.02,.52),wall*Vector3(8.2,.02,.52),out,253,.8)
	gear.put("bench",wall*Transform3D(Basis.IDENTITY,Vector3(9.5,0,.26)))
	for x: float in [9.0,9.5,10.0]:
		feet.append(wall*Vector3(x,0,.45))
	# 벽보 한 장
	b(8.7,1.28,.075,.50,.66,.012,"e6e9ea")
	b(8.7,1.42,.083,.36,.20,.006,"7aa0b4")
	b(8.7,1.10,.083,.36,.05,.006,"8a8478")
	# 석등 갓이 울타리 위로 보인다
	gear.put("lantern_stone",wall*Transform3D(Basis.IDENTITY,Vector3(2.2,.25,-1.5)))
	for i in 5:
		gear.put(["pot_camellia","pot_shrub","pot_pine","pot_shrub","pot_camellia"][i],wall*Transform3D(Basis.from_scale(Vector3.ONE*1.5),Vector3(1.0+i*2.1,.0,-1.0-.5*(i%2))))
	close("Fence_")
	carport()

func fence(x0: float,x1: float) -> void:
	var count := maxi(1,roundi((x1-x0)/2.1))
	for i in count+1:
		var x := lerpf(x0,x1,float(i)/count)
		b(x,.94,-.02,.09,1.88,.09,FENCE_DARK)
	for i in 6:
		var y := .33+i*.285
		b((x0+x1)*.5,y,.045,x1-x0+.06,.19,.03,FENCE if i%2 else "935139")
		b((x0+x1)*.5,y+.14,-.075,x1-x0+.06,.15,.025,FENCE_DARK)
	b((x0+x1)*.5,1.90,.0,x1-x0+.10,.035,.17,FENCE)

# 투명 지붕 차고와 덮개 씌운 오토바이
func carport() -> void:
	plot(44.95,4.55,false)
	const W := 3.95
	b(W*.5,.010,-1.55,W+.3,.02,3.5,"a5a196")
	var dark := "3b3a38"
	for z: float in [-.35,-3.0]:
		b(W-.12,1.2,z,.10,2.4,.10,dark)
	for i in 7:
		var z := .10-i*.55
		bar(Vector3(.05,2.72,z),Vector3(W+.35,2.36,z),.045,dark)
	for x: float in [.05,1.4,2.8,W+.35]:
		var y := lerpf(2.72,2.36,x/(W+.35))
		bar(Vector3(x,y,.12),Vector3(x,y,-3.25),.06,dark)
	film([Vector3(.05,2.77,.12),Vector3(W+.35,2.41,.12),Vector3(W+.35,2.41,-3.25),Vector3(.05,2.77,-3.25)],"55616ab8")
	gear.put("bike_city",wall*Transform3D(Basis(Vector3.UP,PI*.5+.5),Vector3(1.95,.02,-1.0)),"3f8a96")
	gear.put("bike_city",wall*Transform3D(Basis(Vector3.UP,PI*.5-.06),Vector3(.42,.02,-1.1)),"4a4440")
	gear.put("scooter",wall*Transform3D(Basis(Vector3.UP,PI*.5+.42),Vector3(3.0,.02,-1.35)),"8f9494")
	cover(Vector3(3.0,.02,-1.35),PI*.5+.42)
	for p: Vector3 in [Vector3(.42,0,-.5),Vector3(.42,0,-1.1),Vector3(.42,0,-1.7),Vector3(1.7,0,-.5),Vector3(2.0,0,-1.1),Vector3(2.3,0,-1.7),Vector3(2.7,0,-.8),Vector3(3.0,0,-1.4),Vector3(3.3,0,-2.0)]:
		feet.append(wall*p)
	for item: Array in [[1.1,"d9c34a"],[2.2,"e6e4da"],[3.0,"c98a3a"]]:
		b(item[0],1.62,-3.12,.30,.24,.012,item[1])
	close("Carport_")

# 오토바이 위로 늘어뜨린 회색 덮개
func cover(at: Vector3,turn: float) -> void:
	const RINGS := [[-.98,.42,.16],[-.80,.80,.26],[-.55,1.22,.34],[-.30,1.10,.34],[.10,.86,.32],[.55,.92,.32],[.80,.72,.26],[.92,.40,.16]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 10
	for ring: Array in RINGS:
		for k in N+1:
			var t := PI*k/N
			var wave := 1.+.06*sin(k*2.4+ring[0]*7.)
			tool.set_uv(Vector2(k,ring[0]))
			tool.add_vertex(Vector3(ring[0],maxf(.10,ring[1]*pow(sin(t),.42)*wave),-cos(t)*(ring[2]+.10*(1.-sin(t)))*wave))
	for i in RINGS.size()-1:
		for k in N:
			var p := i*(N+1)+k
			for v: int in [p,p+N+1,p+1,p+1,p+N+1,p+N+2]:
				tool.add_index(v)
	tool.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("9b9ea2")
	cloth.roughness = .7
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "BikeCover"
	node.mesh = tool.commit()
	node.material_override = cloth
	node.transform = wall*Transform3D(Basis(Vector3.UP,turn),at)
	add_child(node)

# --- 잔타일 술 가게(N252 남쪽 정면) -------------------------------------------

func liquor_shop() -> void:
	plot(48.84,4.05,false)
	const W := 3.52
	const DEEP := .24
	front(0,W,-.3,7.6,[gap(.22,3.36,-.3,2.90),gap(.34,3.18,4.34,5.90)],DEEP,"tile")
	wrap_up(0,W,7.6,DEEP,"tile")
	# 마당 쪽 옆벽
	aim(45.32,4.05,Vector3(-ALONG.y,0,ALONG.x))
	flat(0,4.25,-.3,7.6,.012,"tile")
	b(2.2,4.9,.05,1.1,1.0,.05,"4b5558")
	b(2.2,4.38,.07,1.2,.05,.12,WHITE)
	plot(48.84,4.05,false)
	# 흰 테 네 짝 창
	b(1.76,5.12,.03,3.06,1.78,.06,WHITE)
	sash(.42,3.10,4.40,5.86,.08,4,"e9e7de","4a5350",.055)
	b(1.76,5.16,.10,1.5,.045,.05,"e9e7de")
	for x: float in [.58,2.90]:
		b(x,5.12,.045,.26,1.36,.015,"d9cfae")
	for x: float in [1.02,1.78,2.56]:
		b(x,4.10,.11,.34,.15,.20,"7a6a58")
	raised("リカーズ たまき",1.76,3.40,.02,.27,"3f3a34")
	# 움푹한 입구: 흰 옆벽, 갈색 셔터, 유리문
	b(1.79,2.88,-.04,3.16,.06,.16,WHITE)
	b(.62,1.40,-.08,.80,3.0,.20,WHITE)
	b(.74,2.02,.025,.10,.16,.02,"8f8a7c")
	shutter(1.04,.62,.0,2.60,"0#5b4a3a",-.20)
	b(2.24,1.35,-DEEP+.03,1.24,2.8,.03,"1f2422")
	b(3.12,1.35,-DEEP+.03,.56,2.8,.03,"8f897c")
	for x: float in [1.68,2.26,2.82]:
		b(x,1.35,-.10,.045,2.76,.05,"a9aca6")
	b(2.25,2.72,-.10,1.18,.05,.05,"a9aca6")
	# 불 꺼진 안쪽(N252): 유리 너머로 술병 선반이 희미하게 보인다.
	var inside := HareShopDisplay.new(wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 252
	for row in 4:
		var y := .55+row*.42
		inside.box(Vector3(2.25,y-.01,-.165),Vector3(1.06,.016,.05),"3a322a")
		for i in 13:
			if rng.randf()<.2:
				continue
			var x := 1.78+i*.079
			var tall_one := rng.randf_range(.15,.24)
			var tint: String = ["2c4034","4a3524","5a4a2c","27322f","6a5a44"][rng.randi()%5]
			inside.rod(Vector3(x,y,-.165),Vector3(x,y+tall_one,-.165),.023,.021,tint,6)
			inside.rod(Vector3(x,y+tall_one,-.165),Vector3(x,y+tall_one+.08,-.165),.010,.009,tint,5)
			inside.box(Vector3(x,y+tall_one*.45,-.140),Vector3(.034,.06,.003),["8d8570","7a3c30","6f7a70"][rng.randi()%3])
	inside.done("LiquorShelf")
	add_child(inside)
	glaze(1.70,2.82,.05,2.70,-.10,"26303020")
	b(2.02,1.2,-.05,.03,.34,.05,"d5d7d2")
	b(2.44,.22,.05,.34,.40,.30,"b08a58")
	b(1.95,.012,.36,.42,.02,.28,"3a6a9a")
	b(2.98,2.48,.0,.44,.34,.16,"a59a86")
	gear.put("vending",wall*Transform3D(Basis.IDENTITY,Vector3(3.02,0,.42)),"c4302b")
	for x: float in [2.7,3.05,3.4]:
		feet.append(wall*Vector3(x,0,.42))
	gear.put("scooter",wall*Transform3D(Basis(Vector3.UP,PI+.35),Vector3(2.95,0,1.28)),"e9e7de")
	for x: float in [2.35,2.95,3.5]:
		feet.append(wall*Vector3(x,0,1.25+(x-2.95)*.35))
	gear.pipe([wall*Vector3(W+.05,7.2,.05),wall*Vector3(W+.05,.05,.05)],.035,"57685f")
	close("Liquor_")

# --- 큰 격자 셔터와 흰 우산집(N242 남쪽) --------------------------------------

func umbrella_shop(village: Node3D) -> void:
	plot(57.14,3.95,false)
	const SPLIT := 3.46
	const W := 7.84
	const DEEP := .12
	# 동쪽: 흰 판재 앞면과 세 짝 셔터
	front(0,SPLIT,-.3,7.5,[gap(.16,3.12,-.3,2.70),gap(.74,2.34,3.74,5.52)],.10,"plaster")
	wrap_up(0,W,7.5,DEEP,"tile")
	for i in 3:
		b(.65+i*.985,1.36,-.05,.93,2.68,.03,"0#a79e89")
	for x: float in [.17,1.15,2.13,3.11]:
		b(x,1.36,-.02,.06,2.70,.08,"a89c84")
	b(1.64,2.72,-.01,3.0,.06,.10,"a89c84")
	b(1.72,3.20,.03,3.44,.86,.06,WHITE)
	b(1.72,3.66,.10,3.50,.10,.20,WHITE)
	b(1.72,3.58,.07,3.46,.07,.14,"c4bdac")
	old_shutter()
	shut_notes([[1.63,1.60]],-.028,"定休日 水曜",[.65,1.635,2.62],.90,"UmbrellaNotes")
	sash(.76,2.32,3.76,5.50,-.04,2,"dcd8cb","6d7a7a",.05)
	b(1.54,4.62,.0,1.5,.05,.06,"dcd8cb")
	for y: float in [4.25,4.80,5.35,5.92,6.5,7.05]:
		for item: Array in [[.36,.70],[2.90,1.06]]:
			b(item[0],y,.006,item[1],.018,.012,"aaa291")
	b(1.72,5.86,.08,3.48,.10,.18,WHITE)
	# 옆으로 내민 세로 간판
	b(3.10,5.35,.42,.15,2.45,.62,"e9e4d6")
	b(3.10,6.08,.42,.16,.86,.54,"3f8a4a")
	b(3.10,4.90,.42,.16,1.40,.54,"d9662f")
	flag("傘",3.10,6.08,.42,.085,.50,"f5f0e2",7)
	flag("は\nや\nせ",3.10,4.90,.42,.085,.36,"33241c",7)
	b(3.10,4.4,.06,.05,.05,.30,IRON)
	b(3.10,6.3,.06,.05,.05,.30,IRON)
	b(.03,1.75,.06,.10,.52,.05,"3f7a68")
	# 서쪽: 비스듬한 콘크리트 테와 큰 격자 셔터
	front(SPLIT,W,-.3,7.5,[gap(3.80,7.28,-.3,4.86)],DEEP,"tile")
	b(5.54,2.3,-DEEP+.015,3.5,5.2,.02,"1b1a18")
	b(4.7,3.45,-.10,1.5,.75,.01,"4a3a2c")
	b(6.4,1.7,-.10,.8,1.1,.01,"3d4239")
	for i in 11:
		b(3.82+i*.345,2.95,-.02,.022,3.8,.03,"6b5846")
	for i in 48:
		var y := .05+i*.10
		b(5.54,y,-.03,3.46,.022 if i>10 else .085,.022,"6b5846" if i>10 else "7d6a55")
	b(5.54,2.98,.0,3.46,.12,.07,"4c3d30")
	b(5.54,1.12,.0,3.46,.05,.05,"4c3d30")
	b(5.54,4.94,.10,3.9,.12,.24,"a89c84")
	b(5.54,5.04,.06,4.0,.08,.16,WHITE)
	# 오른쪽 넓은 콘크리트 기둥은 길 쪽으로 벌어진다.
	leaf([Vector3(7.24,-.3,-.06),Vector3(7.62,-.3,.24),Vector3(7.62,5.0,.24),Vector3(7.24,5.0,-.06)],[Vector2(0,-.3),Vector2(.5,-.3),Vector2(.5,5.),Vector2(0,5.)],"concrete")
	b(7.74,2.35,.12,.24,5.3,.24,"d2cbba")
	# 옆 술 가게의 네모 등 간판
	b(8.35,5.52,.62,1.30,2.30,1.0,"e6e6e0")
	for y: float in [4.36,6.68]:
		b(8.35,y,.62,1.40,.09,1.10,"4a4c4a")
	b(8.35,4.16,.62,.8,.26,.5,"e9e7de")
	block("世界の酒\nリカーズ",8.35,6.22,1.13,.20,"3a5a9a",6)
	block("たまき",8.35,5.34,1.13,.36,"26211e",9)
	for side: float in [-1.,1.]:
		var label := block("た\nま\nき",8.35+side*.66,5.30,.62,.42,"26211e",9)
		label.rotation.y += side*PI*.5
		label = block("リカーズ",8.35+side*.66,6.40,.62,.17,"3a5a9a",6)
		label.rotation.y += side*PI*.5
	for y: float in [4.6,6.4]:
		b(8.35,y,.06,.08,.08,.30,IRON)
	shutter_floor(village,-.02,7.62,3.74)
	close("Umbrella_")

# 포장 끝과 셔터 사이로 비어 보이던 맨땅을 같은 판석으로 벽 밑까지 잇는다(N242 h180).
# 격자 셔터 밑에는 사진처럼 좁은 콘크리트 턱이 있다.
func shutter_floor(village: Node3D,x0: float,x1: float,sill: float) -> void:
	const OUT := .62
	const RISE := .046
	var cache := {}
	var tops := []
	var count := ceili((x1-x0)/.42)
	for i in count+1:
		var x := lerpf(x0,x1,float(i)/count)
		var high := -INF
		for z: float in [.20,.36,.52,.68]:
			var p := wall*Vector3(x,0,z)
			high = maxf(high,level(Vector2(p.x,p.z),ground,cache))
		var edge_at := wall*Vector3(x,0,OUT)
		tops.append(Vector3(x,high-wall.origin.y+RISE,level(Vector2(edge_at.x,edge_at.z),ground,cache)-wall.origin.y+.010))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in count:
		var a: Vector3 = tops[i]
		var c: Vector3 = tops[i+1]
		# 바깥 끝은 원래 포장 높이로 내려 턱이 지지 않게 한다.
		var rows := [[Vector3(a.x,a.z,OUT),Vector3(c.x,c.z,OUT)],[Vector3(a.x,a.y,OUT-.10),Vector3(c.x,c.y,OUT-.10)],[Vector3(a.x,a.y,-.12),Vector3(c.x,c.y,-.12)]]
		for j in 2:
			for p: Vector3 in [rows[j][0],rows[j+1][1],rows[j][1],rows[j][0],rows[j+1][0],rows[j+1][1]]:
				tool.add_vertex(wall*p)
		if (a.x+c.x)*.5>sill:
			var up := Vector3.UP*.04
			var pts := [Vector3(a.x,a.y,.15),Vector3(c.x,c.y,.15),Vector3(c.x,c.y,.15)+up,Vector3(a.x,a.y,.15)+up,Vector3(c.x,c.y,-.12)+up,Vector3(a.x,a.y,-.12)+up]
			leaf([pts[0],pts[1],pts[2],pts[3]],[Vector2(a.x,0),Vector2(c.x,0),Vector2(c.x,.04),Vector2(a.x,.04)],"concrete")
			leaf([pts[3],pts[2],pts[4],pts[5]],[Vector2(a.x,.04),Vector2(c.x,.04),Vector2(c.x,.31),Vector2(a.x,.31)],"concrete")
	var node := MeshInstance3D.new()
	node.name = "ShutterFloor"
	node.mesh = tool.commit()
	node.material_override = slab_material(village)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# 낡은 세 짝 셔터(N242): 골마다 앉은 때, 아래쪽에 벗겨지다 남은 초록 칠, 기둥 옆으로 흐른 녹
func old_shutter() -> void:
	var odds := HareHouseOdds.new(wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 242
	for i in 3:
		var mid := .65+i*.985
		for k in 32:
			odds.box(Vector3(mid,.06+k*.083,-.0335),Vector3(.915,.016,.003),"857a63" if k>6 else "6f6350")
		# 초록 칠은 아래로 갈수록 촘촘하고 칸마다 높이가 다르다.
		var reach: float = [.42,.26,.50][i]
		for k in 90:
			var up := rng.randf()*rng.randf()
			var wide := rng.randf_range(.03,.17)*(1.15-up)
			var x := clampf(mid+rng.randf_range(-.45,.45),mid-.455+wide*.5,mid+.455-wide*.5)
			odds.box(Vector3(x,.045+up*reach,-.0325+.0004*(k%5)),Vector3(wide,rng.randf_range(.008,.026),.002),["3f6a50","4c755a","35593f","5a7a62"][k%4])
		for k in 26:
			var x := mid+(rng.randf_range(.36,.45) if k%2 else -rng.randf_range(.36,.45))
			odds.box(Vector3(x,rng.randf()*rng.randf()*1.3+.05,-.0305),Vector3(rng.randf_range(.006,.022),rng.randf_range(.02,.11),.002),["85694c","8f7656","77593f"][k%3])
	odds.done("OldShutter")
	add_child(odds)

# --- 흰 타공막 아래로 뚫린 통로(N242 남동, N233 남서) ---------------------------

func screen_passage() -> void:
	plot(63.42,4.30,false)
	const W := 5.06
	const HIGH := 3.12
	const END := -2.95
	const BACK := -8.1
	# 막은 서쪽으로 치우쳐 걸려 있고 동쪽 끝은 비어 있다.
	b(W*.5+.42,4.74,-.10,W-.84,3.10,.16,"c6bfb0")
	for i in 38:
		b(W*.5+.42,3.24+i*.082,-.012,W-.9,.010,.012,"b9b3a6")
	for i in 5:
		b(.88+i*1.02,4.74,-.008,.014,3.08,.012,"c5bfb2")
	b(W*.5+.42,3.17,-.10,W-.80,.06,.22,"8a7c6c")
	b(W*.5,5.0,-1.0,W-.1,3.6,.12,"4a4542")
	# 천장과 바닥
	block_of(0,W,HIGH,HIGH+.14,BACK,-.16,"wood")
	b(W*.5,.004,BACK*.5+.1,W,.012,-BACK+.2,"aca596")
	# 안쪽 건물: 정면의 주황 널벽과 뒤로 이어지는 벽
	block_of(1.05,W,-.3,HIGH,BACK,END,"orange")
	leaf([Vector3(.06,-.3,-.1),Vector3(.06,-.3,BACK),Vector3(.06,HIGH,BACK),Vector3(.06,HIGH,-.1)],[Vector2(8,-.3),Vector2(0,-.3),Vector2(0,HIGH),Vector2(8,HIGH)],"stain")
	b(.10,1.5,BACK*.5,.10,3.1,-BACK,"3b2c24")
	slats(.07,.09,.0,HIGH,-.3,.1,.05,"3b2c24")
	for i in 20:
		b(.17,1.55,-.35-i*.385,.05,3.1,.16,"55392b")
	b(.60,1.5,BACK+.06,1.1,3.1,.10,"3a332d")
	# 위층 몸체와 평지붕
	block_of(0,W,HIGH+.10,6.5,BACK,-1.0,"stain")
	b(W*.5,6.52,(BACK-1.0)*.5,W+.1,.10,-BACK-.9,"77736a")
	# 옆골목 쪽 바깥벽
	edge(W,-.3,HIGH,BACK,END,1.,"stain")
	# 자전거 틀 장식과 등
	var at := Vector3(3.1,2.05,END+.05)
	var iron := "3a2a20"
	for line: Array in [[Vector3(-.45,0,0),Vector3(.32,.10,0)],[Vector3(-.45,0,0),Vector3(-.12,-.42,0)],[Vector3(-.12,-.42,0),Vector3(.32,.10,0)],[Vector3(-.12,-.42,0),Vector3(-.22,.22,0)],[Vector3(-.45,0,0),Vector3(-.22,.12,0)],[Vector3(.32,.10,0),Vector3(.42,-.30,0)]]:
		bar(at+line[0],at+line[1],.025,iron)
	for x: float in [1.7,3.1,4.4]:
		b(x,HIGH-.05,END+.55,.12,.05,.12,"2c2c2a")
		lit(x-.05,x+.05,HIGH-.085,HIGH-.07,END+.55,glow("fff0cf",2.4))
	lamp(3.0,2.7,END+1.0,6.4,3.2,"ffb867")
	for x: float in [.62,W-.10]:
		b(x,1.55,-.30,.10,3.1,.10,"4a4542")
	# 자전거 줄, 낮은 손잡이, 화분, 칠판
	for i in 6:
		gear.put("bike_city" if i%2 else "bike_sport",wall*Transform3D(Basis(Vector3.UP,PI*.5+.22),Vector3(1.75+i*.52,.01,END+.98)),["e4e2da","6a8a8e","d9d4c6","3f4a52","c9b27a","b8bcbb"][i])
		feet.append_array([wall*Vector3(1.75+i*.52,0,END+.5),wall*Vector3(1.75+i*.52,0,END+1.1),wall*Vector3(1.75+i*.52,0,END+1.6)])
	for x: float in [1.30,2.40]:
		b(x,.45,-.55,.04,.90,.04,"8f8a7c")
	b(1.85,.90,-.55,1.14,.05,.05,"8f8a7c")
	feet.append_array([wall*Vector3(1.4,0,-.55),wall*Vector3(1.85,0,-.55),wall*Vector3(2.3,0,-.55)])
	gear.put("pot_shrub",wall*Transform3D(Basis.from_scale(Vector3(1.5,1.9,1.5)),Vector3(.52,.0,-.50)))
	gear.put("pot_camellia",wall*Transform3D(Basis.from_scale(Vector3.ONE*1.5),Vector3(.55,.0,-1.5)))
	gear.put("pot_ivy",wall*Transform3D(Basis.IDENTITY,Vector3(.55,.0,-2.2)))
	feet.append_array([wall*Vector3(.52,0,-.5),wall*Vector3(.55,0,-1.5)])
	easel(1.05,.05,-.25,"2b2a28","貸し自転車","efe8d5",44)
	gear.put("cone",wall*Transform3D(Basis.IDENTITY,Vector3(W-.35,.0,-.35)))
	feet.append(wall*Vector3(W-.35,0,-.35))
	close("Passage_")
	b(3.75,2.62,END+.03,1.5,.26,.03,"4a3225")
	block("なぎさ自転車預り",3.75,2.62,END+.052,.15,"efe3c8",3)
	close("PassageSign_")

# --- 흰 발코니의 옷 가게(N233 정면) --------------------------------------------

func dress_shop() -> void:
	plot(70.12,4.0,false)
	const W := 6.24
	const DEEP := .26
	front(0,W,-.3,7.7,[gap(.34,5.66,-.3,2.62),gap(.34,5.66,3.16,5.02)],DEEP,"plaster")
	wrap_up(0,W,7.7,DEEP,"plaster")
	# 1층: 붉은 나무 문, 큰 진열창, 유리문, 작은 진열창
	lit(1.12,5.64,.02,2.52,-DEEP+.03,glow("211e1b",.10))
	b(.72,1.30,-.10,.74,2.10,.05,"7d3a22")
	b(.72,.10,-.04,.80,.24,.20,"b5afa0")
	b(.96,1.18,-.06,.16,.025,.04,"d5c9a8")
	b(1.02,1.05,-.065,.035,.30,.03,"d5c9a8")
	b(.62,2.18,-.05,.34,.24,.03,"b98a4e")
	block("春",.62,2.18,-.03,.14,"3a2a20",2)
	b(.80,2.50,-.06,.96,.26,.16,"6a2f1e")
	for item: Array in [[1.16,.10,"4f2a1c"],[3.30,.05,"8b8d88"],[4.10,.05,"8b8d88"],[5.18,.10,"6d6a64"]]:
		b(item[0],1.30,-.05,item[1],2.60,.14,item[2])
	b(3.36,2.52,-.05,4.6,.20,.14,"4f2a1c")
	b(2.22,.08,-.05,2.1,.20,.14,"4f2a1c")
	b(3.70,2.38,-.05,.76,.05,.05,"b9bbb6")
	b(4.64,.42,-.05,1.05,.78,.14,"4a2a20")
	b(4.64,.83,-.04,1.03,.045,.18,"a83a30")
	b(5.42,1.30,-.05,.42,2.60,.12,"c4bdac")
	dress_goods()
	glaze(1.22,3.26,.18,2.44,-.03,"9fb4b812")
	glaze(3.35,4.06,.06,2.44,-.03,"9fb4b812")
	glaze(4.15,5.12,.82,2.44,-.03,"9fb4b812")
	b(3.96,1.25,.02,.03,.62,.04,"d5d7d2")
	b(3.72,.03,.14,.80,.05,.36,"a8a294")
	lamp(2.4,2.2,.6,3.0,.35,"ffe2b5")
	# 흰 발코니
	b(W*.5-.16,2.96,.24,W-.42,.34,.50,"d3cec1")
	for i in 3:
		b(W*.5-.16,2.72-i*.045,.18-i*.05,W-.5,.045,.34-i*.09,"c5bfb1")
	block("こはる",2.85,3.02,.50,.17,"2b2825",5)
	block("KOHARU",2.85,2.84,.50,.14,"2b2825",5)
	for i in 41:
		b(.40+i*.132,3.42,.44,.014,.58,.014,"3a3936")
	b(3.02,3.71,.44,5.3,.03,.03,"3a3936")
	for x: float in [.78,4.02]:
		gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(x,3.14,.10)))
	# 2층 유리와 둥글게 자른 나무 벽
	lit(.36,5.64,3.18,5.0,-DEEP+.03,glow("46525a",.14))
	kimono_window()
	for x: float in [.38,.98,3.12,4.18]:
		b(x,4.10,-.06,.06,1.86,.06,"4d5450")
	b(3.0,4.98,-.05,5.3,.07,.08,"4d5450")
	glaze(.38,4.7,3.18,4.98,-.04,"9fb4b82e")
	arc_board()
	# 큰 처마
	b(W*.5-.10,5.30,.26,W-.24,.56,.54,"c6c0b1")
	b(W*.5-.10,5.05,.22,W-.30,.06,.46,"b9b2a2")
	flat(.02,W-.02,5.60,7.68,.01,"rib")
	# 양끝 기둥과 계량기
	b(.17,2.55,.06,.34,5.7,.16,"cbc5b7")
	b(W-.29,2.55,.10,.56,5.7,.24,"cbc5b7")
	for item: Array in [[W-.46,2.30,"2f2f2d"],[W-.42,1.92,"55544e"]]:
		b(item[0]+.02,item[1],.28,.26,.32,.16,item[2])
	gear.put("meter_box",wall*Transform3D(Basis.IDENTITY,Vector3(.10,2.15,.15)))
	gear.pipe([wall*Vector3(.52,3.1,.12),wall*Vector3(.62,2.70,.10),wall*Vector3(.38,2.12,.10),wall*Vector3(.10,2.05,.17)],.016,"d8d3c5",false)
	gear.put("drain",wall*Transform3D(Basis.IDENTITY,Vector3(1.55,.018,.55)))
	gear.put("crate",wall*Transform3D(Basis(Vector3.UP,.2),Vector3(-.10,.0,.42)),"5a7ac0")
	close("Dress_")

# 어두운 진열창(N233): 은색 옷걸이 틀, 외투 셋, 검은 웃옷과 꽃무늬 치마, 담쟁이 화분, 회색 받침 위의 붉은 가방.
# 옷의 무늬와 작은 물건의 생김새는 추정이다.
const COAT := [Vector2(-.10,1),Vector2(0,.94),Vector2(.10,1),Vector2(.27,.95),Vector2(.40,.70),Vector2(.50,.34),Vector2(.39,.30),Vector2(.31,.60),Vector2(.33,0),Vector2(-.33,0),Vector2(-.31,.60),Vector2(-.39,.30),Vector2(-.50,.34),Vector2(-.40,.70),Vector2(-.27,.95)]
const SKIRT := [Vector2(-.26,1),Vector2(.26,1),Vector2(.46,.04),Vector2(.2,0),Vector2(-.2,0),Vector2(-.46,.04)]

func dress_goods() -> void:
	var goods := HareShopDisplay.new(wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 233
	var silver := "a9adab"
	# 은색 틀
	for x: float in [2.24,2.30,3.08]:
		goods.rod(Vector3(x,1.10 if x<3. else .50,-.19),Vector3(x,2.44,-.19),.010,.010,silver,6)
	for y: float in [1.77,1.88,2.27]:
		goods.rod(Vector3(1.24,y,-.19),Vector3(3.10,y,-.19),.009,.009,silver,6)
	# 안쪽에 촘촘히 걸린 옷: 어두워서 색만 비친다.
	for i in 16:
		var x := 1.30+i*.115
		var tint: String = ["5a2a26","7a5a40","6d8790","3a3230","8a6a3a","3f3a48","9a8a3a","6a2e2a"][i%8]
		goods.cloth(Vector3(x,.98+.10*(i%3),-.215),Vector2(.15,.74-.10*(i%3)),COAT,tint,.02,.5)
	# 검은 웃옷과 꽃무늬 치마
	goods.rod(Vector3(1.94,1.64,-.12),Vector3(1.94,1.75,-.12),.036,.030,"c9b08e",8)
	goods.cloth(Vector3(1.94,.44,-.13),Vector2(.40,.76),SKIRT,"3d5a48",.07)
	goods.cloth(Vector3(1.94,1.14,-.12),Vector2(.44,.53),COAT,"242428",.075)
	goods.box(Vector3(1.94,1.55,-.040),Vector3(.012,.16,.006),"cfcabb")
	for i in 34:
		var y := rng.randf_range(.50,1.14)
		var half := lerpf(.16,.09,(y-.44)/.76)
		var x := 1.94+rng.randf_range(-half,half)
		goods.ball(Vector3(x,y,-.135+.07*(1.-absf(x-1.94)/.40)),Vector3(.022,.020,.006)*rng.randf_range(.7,1.3),["d98a3a","e6dcc0","6f9a78","e0b04a"][i%4])
	# 무늬를 짠 크림색 천 가방
	goods.box(Vector3(1.66,.62,-.09),Vector3(.25,.50,.03),"b9b08c",Basis(Vector3.BACK,.05))
	for i in 16:
		goods.ball(Vector3(1.66+rng.randf_range(-.10,.10),.62+rng.randf_range(-.21,.21),-.073),Vector3(.026,.018,.004),["8d9270","e4e0cd","a39a6c"][i%3])
	# 누빈 갈색 외투와 어깨 가방, 흰 외투, 점무늬 긴 외투
	for item: Array in [[2.54,.98,.36,.64,"8a6238"],[2.86,.84,.38,.78,"c6c9c0"],[3.12,.70,.30,.92,"6e4c32"]]:
		goods.rod(Vector3(item[0],item[1]+item[3]-.05,-.14),Vector3(item[0],item[1]+item[3]+.05,-.14),.034,.028,"5a4636",8)
		goods.box(Vector3(item[0],.70,-.17),Vector3(.17,.72,.03),"1d1c1e")
		goods.cloth(Vector3(item[0],item[1],-.14),Vector2(item[2],item[3]),COAT,item[4],.075)
	for k in 9:
		goods.box(Vector3(2.54,1.03+k*.058,-.072),Vector3(.21,.005,.012),"6b4a28")
	goods.rod(Vector3(2.45,1.52,-.060),Vector3(2.62,1.14,-.055),.007,.007,"b59a78",5)
	goods.box(Vector3(2.64,1.11,-.055),Vector3(.10,.10,.03),"a8875a")
	goods.box(Vector3(2.88,1.19,-.062),Vector3(.036,.66,.012),"3a2d24")
	for i in 40:
		var y := rng.randf_range(.76,1.50)
		var x := 3.12+rng.randf_range(-.085,.085)
		goods.ball(Vector3(x,y,-.068),Vector3(.010,.010,.005),["3a281c","a87e52"][i%2])
	# 유리에 붙인 종이
	goods.paper(Vector3(2.27,1.60,-.055),Vector2(.20,.29),7,"dcdacf",.55)
	# 담쟁이를 두른 받침과 파란 화분, 왼쪽 아래의 넓은 잎
	goods.rod(Vector3(2.29,.20,-.13),Vector3(2.29,1.02,-.13),.045,.045,"4a3b2c",8)
	goods.rod(Vector3(2.29,1.00,-.12),Vector3(2.29,1.18,-.12),.055,.075,"2f5674",12)
	leaves(goods,Vector3(2.29,1.17,-.11),Vector3(.15,.09,.05),46,.050,["3f6a34","5a8444","7f9a58"],rng)
	leaves(goods,Vector3(2.29,.66,-.10),Vector3(.12,.42,.05),110,.048,["35602f","557f40","89a062"],rng)
	leaves(goods,Vector3(1.40,.52,-.10),Vector3(.16,.32,.05),42,.105,["2f5a30","3f7038","5a8a46"],rng)
	# 회색 받침, 물방울 가방, 붉은 꽃무늬 가방, 파란 신
	goods.box(Vector3(2.99,.36,-.11),Vector3(.50,.17,.14),"7d8488")
	goods.ball(Vector3(2.84,.53,-.10),Vector3(.09,.085,.045),"25232a")
	for i in 14:
		goods.ball(Vector3(2.84+rng.randf_range(-.06,.06),.53+rng.randf_range(-.055,.055),-.058),Vector3(.005,.005,.003),"d9d6d0")
	for k in 2:
		var x := 3.00+k*.12
		goods.box(Vector3(x,.54,-.10),Vector3(.10,.19,.06),"a63a36")
		for i in 9:
			goods.ball(Vector3(x+rng.randf_range(-.04,.04),.54+rng.randf_range(-.08,.08),-.069),Vector3(.013,.012,.003),"e6d6cc")
	goods.shoes(Vector3(2.60,.19,-.175),"8fa3b2","c9c4b4")
	# 문 안쪽에 어렴풋한 웃옷, 작은 창의 꽃과 가방, 안내 종이
	goods.cloth(Vector3(3.62,.95,-.21),Vector2(.34,.62),COAT,"33302f",.03)
	goods.ball(Vector3(3.62,1.60,-.20),Vector3(.030,.045,.02),"8f7a62")
	goods.box(Vector3(4.60,1.72,-.10),Vector3(.26,.18,.008),"b9b094")
	leaves(goods,Vector3(4.34,.98,-.11),Vector3(.09,.10,.05),30,.040,["6a4a9a","8a68b8","4f7a42"],rng)
	leaves(goods,Vector3(4.52,1.08,-.12),Vector3(.13,.14,.05),44,.046,["e6dccb","d98a52","c9a0a0","6f8a58"],rng)
	goods.rod(Vector3(4.34,.855,-.11),Vector3(4.34,.93,-.11),.040,.052,"cfcabc",10)
	goods.rod(Vector3(4.52,.855,-.12),Vector3(4.52,.98,-.12),.045,.060,"8a5a3a",10)
	goods.box(Vector3(4.80,1.02,-.12),Vector3(.20,.30,.07),"7a5a3e")
	goods.box(Vector3(5.02,1.00,-.11),Vector3(.15,.28,.06),"c9bfa4")
	goods.ball(Vector3(5.02,1.24,-.10),Vector3(.075,.075,.02),"a83a30")
	goods.done("DressGoods")
	add_child(goods)
	block("新柄",2.27,1.68,-.048,.075,"2a2826",4)

# 2층 창에 펼쳐 건 붉은 기모노와 유카타(N233). 양옆은 묶은 흰 커튼이다. 무늬는 추정이다.
const KIMONO := [Vector2(-.07,1),Vector2(0,.93),Vector2(.07,1),Vector2(.50,.97),Vector2(.50,.52),Vector2(.17,.58),Vector2(.18,0),Vector2(-.18,0),Vector2(-.17,.58),Vector2(-.50,.52),Vector2(-.50,.97)]

func kimono_window() -> void:
	var goods := HareShopDisplay.new(wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	# 아래 허리벽과 뒤쪽의 어두운 유리에 비친 아케이드 뼈대
	goods.box(Vector3(2.05,3.30,-.19),Vector3(2.15,.24,.02),"a9a690")
	for i in 5:
		goods.box(Vector3(1.10+i*.48,4.28,-.215),Vector3(.018,1.30,.004),"66757a")
	for y: float in [3.95,4.35,4.75]:
		goods.box(Vector3(2.05,y,-.214),Vector3(2.10,.016,.004),"66757a")
	# 커튼 네 짝
	for item: Array in [[.42,.96,1.],[1.02,1.34,1.],[2.80,3.08,-1.],[3.20,3.44,1.]]:
		var n := 7
		for i in n:
			var x: float = lerpf(item[0],item[1],(i+.5)/n)
			goods.box(Vector3(x,4.09,-.175+.012*(i%2)),Vector3((item[1]-item[0])/n+.004,1.72,.012),"cfcbbb" if i%2 else "bdb9a8")
	goods.box(Vector3(2.05,4.90,-.17),Vector3(2.10,.16,.02),"c6c2b0")
	# 유카타: 흰 바탕에 남색 무늬
	goods.cloth(Vector3(1.62,3.52,-.16),Vector2(.80,.98),KIMONO,"cfccbd",.04)
	for i in 46:
		var sleeve := i%2==0
		var x := rng.randf_range(-.36,.36) if sleeve else rng.randf_range(-.11,.11)
		var y := rng.randf_range(.60,.93) if sleeve else rng.randf_range(.03,.60)
		goods.ball(Vector3(1.62+x,3.52+y*.98,-.148+.04*(1.-absf(x)/.40)*.8),Vector3(.017,.021,.004),["5a7690","3f5a78","8d8a6c"][i%3])
	# 붉은 기모노: 흰 매화 무늬와 짙은 띠
	goods.cloth(Vector3(2.36,3.50,-.13),Vector2(.94,1.06),KIMONO,"b32f38",.045)
	for i in 40:
		var sleeve := i%2==0
		var x := rng.randf_range(-.42,.42) if sleeve else rng.randf_range(-.13,.13)
		var y := rng.randf_range(.62,.93) if sleeve else rng.randf_range(.03,.60)
		goods.ball(Vector3(2.36+x,3.50+y*1.06,-.115+.045*(1.-absf(x)/.47)*.8),Vector3(.020,.020,.004)*rng.randf_range(.7,1.5),["ead9d2","e0a8a0","d8b35a"][i%3])
	goods.rod(Vector3(1.86,4.555,-.15),Vector3(2.86,4.555,-.15),.010,.010,"5a4030",6)
	# 접어 세운 천 둘: 주황 동그라미와 둥근 무늬
	goods.box(Vector3(1.98,3.52,-.10),Vector3(.30,.44,.012),"d6d1bf")
	goods.ball(Vector3(1.98,3.50,-.095),Vector3(.075,.075,.004),"c98a48")
	goods.box(Vector3(2.78,3.50,-.10),Vector3(.28,.42,.012),"3a3330")
	for item: Array in [[.115,"d8d2c0"],[.085,"3a3330"],[.055,"c9803a"]]:
		goods.ball(Vector3(2.78,3.52,-.095+.004*(.12-float(item[0]))*30.),Vector3(item[0],item[0],.004),item[1])
	goods.done("KimonoWindow")
	add_child(goods)

# 끝이 뾰족한 잎을 타원 안에 흩는다.
func leaves(goods: HareShopDisplay,at: Vector3,spread: Vector3,count: int,long: float,tints: Array,rng: RandomNumberGenerator) -> void:
	for i in count:
		var turn := rng.randf()*TAU
		var far := sqrt(rng.randf())
		var p := at+Vector3(cos(turn)*far*spread.x,sin(turn)*far*spread.y,rng.randf_range(-1.,1.)*spread.z)
		var way := Vector3(cos(turn)*.7+rng.randf_range(-.5,.5),sin(turn)*.7+rng.randf_range(-.6,.3),rng.randf_range(-.2,.5)).normalized()*long*rng.randf_range(.7,1.2)
		var side := way.cross(Vector3.BACK).normalized()*long*.30
		goods.tool.set_color(Color(tints[rng.randi()%tints.size()]).darkened(rng.randf_range(0.,.22)))
		goods.quad([p,p+way*.5+side,p+way,p+way*.5-side],Vector3(0,.35,1))

# 유리 오른쪽을 둥글게 파낸 널벽
func arc_board() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const R := 5.62
	const MID := 4.08
	const N := 12
	for i in N:
		var y0 := lerpf(3.18,4.98,float(i)/N)
		var y1 := lerpf(3.18,4.98,float(i+1)/N)
		var x0 := 3.72+sqrt(maxf(0.,.98*.98-(y0-MID)*(y0-MID)))
		var x1 := 3.72+sqrt(maxf(0.,.98*.98-(y1-MID)*(y1-MID)))
		var q := [Vector3(x0,y0,-.02),Vector3(R,y0,-.02),Vector3(R,y1,-.02),Vector3(x1,y1,-.02)]
		leaf(q,[Vector2(x0,y0),Vector2(R,y0),Vector2(R,y1),Vector2(x1,y1)],"wood")
		bar(q[0]+Vector3(0,0,.01),q[3]+Vector3(0,0,.01),.05,"3b2a20")

# --- 붉은 띠 간판의 고무신 가게 -----------------------------------------------

func rubber_shop() -> void:
	plot(76.44,4.0,false)
	const W := 6.02
	const DEEP := .24
	front(0,W,-.3,5.5,[gap(.22,5.42,-.3,2.52)],DEEP,"stain")
	wrap_up(0,W,5.5,DEEP,"stain")
	for i in 3:
		b(1.05+i*1.72,1.22,-.10,1.64,2.44,.03,"0#a3a3a0")
		b(1.05+i*1.72,.07,-.075,1.62,.09,.03,"80807c")
	for x: float in [.22,1.92,3.64,5.36]:
		b(x,1.22,-.06,.07,2.46,.09,"74756f")
	shut_notes([[.90,1.62],[2.62,1.56]],-.078,"本日休業",[1.05,2.77,4.49],2.96,"RubberNotes")
	# 붉은·크림·붉은 띠
	const L := .06
	const R := 5.50
	for item: Array in [[2.52,2.80,"b8392f"],[2.80,3.50,"e9dfc2"],[3.50,4.24,"bd4034"]]:
		b((L+R)*.5,(item[0]+item[1])*.5,.17,R-L,item[1]-item[0],.34,item[2])
	b((L+R)*.5,4.26,.17,R-L+.04,.05,.38,"8a4a3c")
	b((L+R)*.5,2.51,.17,R-L+.04,.04,.36,"7d6d5c")
	block("ゴム長・雨具・はきもの",2.0,3.30,.35,.19,"4a3a2e",4)
	block("おかべゴム店",2.85,3.02,.35,.32,"3a2d24",9)
	# 낡은 2층 창과 검은 처마
	b(W*.5,4.82,.02,W-.1,1.10,.04,"3f352c")
	for i in 5:
		sash(.95+i*.86,1.76+i*.86,4.42,4.92,.07,1,"4a3a2e","8d8466",.05)
	for i in 8:
		bar(Vector3(.3+i*.78,5.42,.0),Vector3(.3+i*.78,5.18,.95),.07,"33291f")
	eave(-.05,W+.05,5.22,5.72,1.0,.0,"3f3e3c")
	b(W*.5,5.62,-.05,W,.3,.2,"33291f")
	# 처마 위 푸른 난간
	for i in 28:
		b(.12+i*.215,6.20,-.30,.025,.70,.025,"6f8fb5")
	for y: float in [5.88,6.54]:
		b(W*.5,y,-.30,W-.1,.04,.04,"6f8fb5")
	b(5.72,1.3,.03,.40,2.7,.10,"6d655a")
	gear.pipe([wall*Vector3(W-.10,5.1,.10),wall*Vector3(W-.10,.05,.10)],.035,"9aa09a")
	b(.05,3.6,.30,.12,.30,.14,"2f2a26")
	close("Rubber_")

# --- 세로살 2층 찻집 ----------------------------------------------------------

func tea_house() -> void:
	plot(80.18,4.15,false)
	const W := 3.42
	const DEEP := .28
	front(0,W,-.3,5.4,[gap(.12,1.16,.0,2.26),gap(1.24,1.84,1.12,2.20)],DEEP,"cream")
	wrap_up(0,W,5.4,DEEP,"cream")
	var dark := "3b2c22"
	b(W*.5,.16,.02,W,.36,.06,"6a6258")
	for x: float in [.06,1.20,1.88,W-.10]:
		b(x,1.35,.04,.11,2.8,.12,dark)
	b(W*.5,2.34,.05,W,.14,.13,dark)
	# 격자 미닫이 두 짝
	for x: float in [.40,.90]:
		b(x,1.15,-.10,.48,2.14,.03,"5d6a66")
		for k in 5:
			b(x,.20+k*.46,-.07,.48,.045,.04,dark)
		for k in 4:
			b(x-.225+k*.15,1.15,-.07,.035,2.14,.04,dark)
		b(x,.32,-.075,.46,.46,.03,"4a3527")
	b(1.54,1.66,-.10,.56,1.04,.03,"6d7a74")
	for k in 4:
		b(1.54,1.16+k*.34,-.06,.58,.035,.04,dark)
	for k in 3:
		b(1.28+k*.26,1.66,-.06,.03,1.06,.04,dark)
	b(1.54,.66,.02,.54,.70,.04,"d8caa4")
	# 내민 진열창
	b(2.55,1.55,.18,1.14,1.24,.36,dark)
	b(2.55,1.56,.355,.96,.98,.02,"8a7a5c")
	# 진열창 안 선반의 찻주전자, 찻잔, 차통
	var tea := HareShopDisplay.new(wall)
	for y: float in [1.20,1.60]:
		tea.box(Vector3(2.55,y,.385),Vector3(.94,.018,.07),"6a4a30")
	for item: Array in [[2.30,1.27,.075,"3b3a38"],[2.86,1.665,.070,"a86a45"]]:
		tea.ball(Vector3(item[0],item[1],.385),Vector3(item[2],(item[2] as float)*.78,.045),item[3])
		tea.rod(Vector3(item[0]+.06,item[1],.385),Vector3(item[0]+.125,(item[1] as float)+.045,.385),.013,.008,item[3],6)
		tea.ball(Vector3(item[0],(item[1] as float)+(item[2] as float)*.84,.385),Vector3(.014,.014,.014),item[3])
	for i in 4:
		tea.rod(Vector3(2.46+i*.115,1.21,.385),Vector3(2.46+i*.115,1.275,.385),.024,.036,["e6e2d2","7f9a8a","e6e2d2","b8876a"][i],9)
	for i in 5:
		tea.rod(Vector3(2.20+i*.105,1.61,.385),Vector3(2.20+i*.105,1.74+.03*(i%2),.385),.038,.038,["a3503c","5f7a6a","d8c49a","3d5061","a3503c"][i],9)
		tea.box(Vector3(2.20+i*.105,1.675,.425),Vector3(.045,.06,.004),"efe6cc")
	tea.paper(Vector3(2.315,1.92,.372),Vector2(.38,.15),3,"efe6d2",1.2)
	tea.done("TeaGoods")
	add_child(tea)
	block("わらび餅",2.315,1.92,.386,.075,"4a3225",3)
	for k in 3:
		b(2.08+k*.47,1.56,.375,.05,1.02,.03,dark)
	b(2.55,2.24,.22,1.30,.09,.52,"4a3a2e")
	b(2.55,.82,.10,1.1,.18,.20,"6b3a28")
	b(2.76,.42,.045,.36,.24,.02,"2b2622")
	# 낮은 기와 차양과 크림색 띠
	eave(.02,W-.02,2.58,2.84,.42,.02,"5f5a52")
	block("町家茶房 もくれん",1.55,3.02,.02,.17,"4a3225",4)
	b(.62,2.46,.12,.30,.20,.06,"a3603c")
	# 2층 세로살 상자
	b(W*.5+.05,3.98,.10,W-.30,1.42,.20,"4a3a2c")
	slats(.16,W-.18,3.30,4.66,.25,.082,.036,"8a7046")
	for y: float in [3.30,3.72,4.24,4.66]:
		b(W*.5,y,.225,W-.28,.05,.05,"5d4932")
	b(W*.5,4.90,.12,W,.34,.30,"33261e")
	eave(-.04,W+.04,5.02,5.50,.66,-.06,"57534d")
	# 문가의 돌 수반과 우산꽂이
	gear.put("umbrella_stand",wall*Transform3D(Basis.IDENTITY,Vector3(1.36,.0,.30)))
	# 바깥에 내놓은 푸른 수납 상자
	b(1.86,.18,.42,.62,.34,.38,"3f5f8c")
	b(1.86,.375,.42,.70,.035,.46,"4a6c9c")
	b(1.86,.40,.42,.60,.02,.36,"456694")
	for x: float in [1.60,1.73,1.86,1.99,2.12]:
		b(x,.17,.612,.022,.30,.014,"35527a")
	for x: float in [1.66,2.06]:
		b(x,.335,.625,.09,.07,.02,"d9d7ce")
	b(1.86,.03,.42,.66,.04,.42,"35527a")
	feet.append_array([wall*Vector3(1.4,0,.3),wall*Vector3(1.86,0,.42)])
	close("TeaHouse_")

# --- 둥근 창틀의 흰 가게 ------------------------------------------------------

func arch_shop() -> void:
	plot(84.12,4.15,false)
	const W := 3.88
	const DEEP := .28
	front(0,W,-.3,7.0,[gap(.50,W-.22,-.3,2.46)],DEEP,"plaster")
	wrap_up(0,W,7.0,DEEP,"plaster")
	for i in 3:
		b(1.02+i*1.05,1.22,-.10,1.02,2.46,.03,"0#d0ccc0")
	for x: float in [.52,1.54,2.60,W-.24]:
		b(x,1.22,-.07,.05,2.46,.07,"d5d1c5")
	b(W*.5,2.76,.06,W,.62,.12,"d3cec1")
	block("ミドリヤ",1.95,2.76,.13,.34,"3a2f28",9)
	# 아치: 어두운 테, 흰 안쪽, 나무 창
	const M := 1.86
	const H := 1.04
	var dark := "3b2f26"
	var last := Vector3(M-H,4.05,.05)
	bar(Vector3(M-H,3.10,.05),last,.09,dark)
	for i in range(1,13):
		var t := PI*(1.-i/12.)
		var next := Vector3(M+cos(t)*H,4.05+sin(t)*.98,.05)
		bar(last,next,.09,dark)
		last = next
	bar(last,Vector3(M+H,3.10,.05),.09,dark)
	b(M,3.76,.02,1.16,1.10,.05,dark)
	for i in 7:
		var t := PI*(i+.5)/7.
		b(M+cos(t)*.30,4.30+sin(t)*.10,.02,.24,.26,.05,dark)
	b(M,3.74,.05,.98,.98,.02,"6b5638")
	b(M,3.76,.065,.05,1.10,.03,dark)
	for i in 4:
		b(M,3.42+i*.24,.064,.98,.02,.02,dark)
	piece(wall*Vector3(M-.62,3.80,.24),Vector3(.52,1.16,.04),"4a3a2a",wall.basis*Basis(Vector3.UP,1.05))
	for i in 9:
		b(M-.96+i*.24,3.06,.10,.11,.17,.16,dark)
	b(M,3.18,.09,2.14,.05,.16,"cbc5b7")
	shut_notes([[2.06,1.58]],-.078,"貸店舗",[1.02,2.07,3.12],.98,"ArchNotes")
	for item: Array in [[-.62,4.62,-.6],[0.,4.80,-.5],[.62,4.62,.6]]:
		bar(Vector3(M+item[0]-.08,item[1]+.05,.06),Vector3(M+item[0]+.08,item[1]-.07,.16),.08,dark)
	b(W*.5,6.98,.06,W+.1,.12,.24,"c5bfb1")
	gear.pipe([wall*Vector3(.12,6.8,.08),wall*Vector3(.12,.05,.08)],.04,"4a4a46")
	b(.30,1.2,.02,.36,2.6,.06,"cbc5b7")
	close("Arch_")
