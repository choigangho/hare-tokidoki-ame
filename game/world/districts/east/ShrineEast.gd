extends "res://world/districts/east/ShrineYard.gd"
## 신사 마당의 동쪽. N054·N053·N052·N050 사진에서 읽었다. 높이와 자리는 추정이다.
## 사진의 종루 자리는 설계(STORY_BLD_v11 2절)대로 手水舎로 짓고, 판석 길은 동쪽 문과 돌계단을 지나 골목으로 내려간다.
## 바닥 자리는 tools/world/shrine_yard.py와 같다. 바위는 Fab 원본(Japanese Mossy Boulder)의 모양이 있으면 쓰고 없으면 둥근 돌로 대신한다.
const EXIT_AT := Vector3(302.45,0,-219.0)
const EXIT_AXIS := Vector3(.743,0,-.6693)
const EXIT_TOP := 25.25
const EXIT_LOW := 22.62
const EXIT_STEPS := 16
const EXIT_RUN := .34
const WASH_AT := Vector3(290.65,0,-209.26)
const WASH_AXIS := Vector3(.953,0,-.303)
const DECK := 25.50
const EAVE := 28.30
const ROOF_A := 2.75
const ROOF_B := 3.05
const ROOF_G := 1.42
const ROOF_H := 1.95
const OLD_WOOD := "4a392c"
const DEEP_WOOD := "3a2c22"
const EDGE_SOUTH := [Vector2(306.2,220.9),Vector2(306.3,220.),Vector2(306.5,218.5),Vector2(306.9,217.),Vector2(307.35,215.4),Vector2(307.85,213.9),Vector2(308.4,212.4),Vector2(308.3,210.5),Vector2(306.6,209.2),Vector2(305.3,208.7),Vector2(302.4,207.5),Vector2(298.5,206.3),Vector2(294.5,205.0),Vector2(291.4,204.1),Vector2(288.2,203.7)]
const EAST_WAYS := [
	[Vector2(284.6,215.2),Vector2(287.8,215.9),Vector2(293.4,216.8),Vector2(297.4,217.3),Vector2(301.9,218.9)],
	[Vector2(294.3,217.1),Vector2(291.6,220.3)],
	[Vector2(292.1,216.5),Vector2(291.9,213.6),Vector2(291.1,212.4)]]
const ROCKS := [
	[Vector3(294.5,25.25,-219.9),.85,.4],[Vector3(295.9,25.25,-221.6),1.05,2.1],[Vector3(296.6,25.25,-220.1),.6,4.0],[Vector3(299.8,25.25,-221.5),.75,1.2],
	[Vector3(294.6,25.3,-222.7),.9,3.3],[Vector3(301.4,25.25,-223.6),.95,5.2],[Vector3(288.0,25.25,-213.6),.55,2.6],[Vector3(290.5,25.25,-214.2),.5,.9],
	[Vector3(303.9,25.25,-215.6),.6,1.7],[Vector3(302.6,25.25,-209.6),.8,4.4],[Vector3(296.2,25.25,-207.5),.7,.2]]
const BED_LEAVES := ["48692f","5a7d3a","3d5a2a"]
var scans := {}

func build_east(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	last_y = 25.27
	rng.seed = 54
	load_type()
	var mason := preload("res://world/districts/east/GymLane.gd").new()
	mason.name = "EastMason"
	add_child(mason)
	mason.grain = grain
	mason.timber = timber
	mason.rubble = rubble
	for i in EAST_WAYS.size():
		slab_way(EAST_WAYS[i],.012*i)
	var low := func(_p: Vector2) -> float: return 24.75
	var top := func(_p: Vector2) -> float: return 25.32
	mason.plaster_wall(EDGE_SOUTH,low,top,1.)
	frame(EXIT_AT,EXIT_AXIS)
	exit_stairs(mason)
	exit_gate()
	close("YardExit_")
	mason.close("EastWall_")
	mason.wall = Transform3D.IDENTITY
	frame(WASH_AT,WASH_AXIS)
	wash_house()
	close("WashHouse_")
	wall = Transform3D.IDENTITY
	stump_shelter()
	ground_flowers()
	edge_weeds()
	var shapes := {}
	for tint: String in cards:
		shapes[tint] = "leaf" if tint in BED_LEAVES else "flower"
	finish_cards("BedFlowers",60.,shapes)
	# 기울어 자란 녹나무를 받치는 통나무
	span(Vector3(300.3,25.1,-221.6),Vector3(298.5,28.4,-223.6),.13,.13,"8d857a")
	piece(Vector3(300.35,25.27,-221.55),Vector3(.42,.16,.42),"s#8f8c84")
	garden_pines([[Vector3(296.3,25.2,-206.9),1.15],[Vector3(303.9,25.2,-210.6),1.3],[Vector3(288.9,25.2,-214.4),.62],[Vector3(300.6,25.2,-222.6),.75]])
	for item: Array in ROCKS:
		scan("boulder","veqhehl",item[0],item[1],item[2],Vector3(1.,.8,1.))
		feet.append(item[0])
	feet.append_array([Vector3(296.3,25.2,-206.9),Vector3(303.9,25.2,-210.6),Vector3(300.6,25.2,-222.6),Vector3(300.3,25.2,-221.6)])
	finish_tubes(tubes,14)
	close("YardEast_")

# --- 동쪽 문 --------------------------------------------------------------

func exit_stairs(mason: Node3D) -> void:
	var rise := (EXIT_TOP-EXIT_LOW)/EXIT_STEPS
	for row in 2:
		for k in 3:
			b(-.62+.52*(row+.5),EXIT_TOP-.14,(k-1)*.59,.51,.30,.58,SLABS[(row*2+k)%4])
	for k in range(1,EXIT_STEPS+1):
		var y := EXIT_TOP-rise*k
		var long := EXIT_RUN if k<EXIT_STEPS else EXIT_RUN+.12
		var x := .45+(k-1)*EXIT_RUN+long*.5
		var split := rng.randf_range(-.35,.35)
		b(x,y-.40,(-.96+split)*.5,long+.03,.80,split+.96-.012,SLABS[k%4])
		b(x,y-.40,(.96+split)*.5,long+.03,.80,.96-split-.012,SLABS[(k+2)%4])
	var line := func(points: Array) -> Array: return points.map(func(p: Vector2) -> Vector2: return at(p.x,p.y))
	# 양쪽 석축 위의 흙벽 담. 남쪽은 골목 모퉁이에서 꺾이고 북쪽은 GateLane.gd의 긴 석축으로 이어진다.
	var base := func(_p: Vector2) -> float: return 22.5
	var crest := func(_p: Vector2) -> float: return 25.32
	mason.plaster_wall(line.call([Vector2(.30,-1.12),Vector2(1.7,-1.12),Vector2(3.1,-1.12),Vector2(4.5,-1.12),Vector2(5.9,-1.12)]),base,crest,1.)
	mason.plaster_wall(line.call([Vector2(4.15,1.12),Vector2(2.9,1.12),Vector2(1.6,1.12),Vector2(.30,1.12)]),base,crest,1.)
	# 담이 끝난 아래쪽은 골목과 맞닿는 낮은 턱
	bar(Vector3(4.0,22.78,1.10),Vector3(6.05,22.28,1.08),.86,"s#7f7b71")
	# 남쪽으로 치우친 쇠 손잡이
	var end := .45+EXIT_STEPS*EXIT_RUN
	for t: float in [0.,.34,.67,1.]:
		var x := lerpf(.40,end-.1,t)
		var y := lerpf(EXIT_TOP,EXIT_LOW+.1,t)
		b(x,y+.42,.70,.05,.90,.05,"4f3a30")
	bar(Vector3(.35,EXIT_TOP+.88,.70),Vector3(end-.05,EXIT_LOW+.98,.70),.055,"4f3a30")

func exit_gate() -> void:
	for side: float in [-1.,1.]:
		b(0,26.0,side*1.02,.17,1.55,.17,DEEP_WOOD)
		b(0,26.80,side*1.02,.23,.05,.23,"33373a")
		b(0,25.30,side*1.02,.34,.14,.34,"s#8f8c84")
		# 안쪽으로 열어 둔 살문
		var hinge := Vector3(-.12,25.32,side*1.04)
		var way := Vector3(-.93,0,side*.36)
		for h: float in [.10,.50,.90]:
			bar(hinge+Vector3.UP*h,hinge+way*1.15+Vector3.UP*h,.05,"5a3a2b")
		for i in 9:
			var p := hinge+way*(.03+i*.14)
			b(p.x,p.y+.50,p.z,.045,1.0,.045,"5a3a2b")
			if i%3==0:
				feet.append(wall*p)
	# 藍 바탕의 奉納 깃발
	var pole := Vector3(-.15,25.2,1.75)
	tube(tubes,wall*(pole+Vector3.UP*1.7),.022,3.4,"c9c4b4")
	bar(pole+Vector3(0,3.32,-.03),pole+Vector3(0,3.32,-.55),.02,"c9c4b4")
	b(pole.x,pole.y+2.2,pole.z-.30,.012,2.2,.48,"22365e")
	for face_side: float in [-1.,1.]:
		for i in 2:
			var p := wall*Vector3(pole.x+face_side*.012,pole.y+2.72-i*.72,pole.z-.30)
			letter(["奉","納"][i],p,.40,"e9e6db",atan2(wall.basis.x.x*face_side,wall.basis.x.z*face_side),40.)
	feet.append(wall*pole)

# --- 手水舎 ----------------------------------------------------------------

func roof_rise(t: float) -> float:
	return ROOF_H*(.46*t+.54*pow(t,1.9))

# 처마에서 안쪽으로 잰 높이. 가운데는 박공, 양 끝은 모임지붕이고 네 귀가 들린다.
func roof_y(x: float,z: float,inner: bool) -> float:
	var t := clampf((ROOF_B-absf(z))/ROOF_B,0.,1.)
	if not inner:
		t = minf(t,clampf((ROOF_A-absf(x))/ROOF_B,0.,1.))
	return EAVE+roof_rise(t)+.44*pow(absf(x)/ROOF_A,3.)*pow(absf(z)/ROOF_B,3.)

func roof_skin(drop: float,tint: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := []
	for i in 7:
		xs.append(lerpf(-ROOF_A,-ROOF_G,i/6.))
	for i in range(1,9):
		xs.append(lerpf(-ROOF_G,ROOF_G,i/8.))
	for i in range(1,7):
		xs.append(lerpf(ROOF_G,ROOF_A,i/6.))
	for i in xs.size()-1:
		var x0: float = xs[i]
		var x1: float = xs[i+1]
		var inner := absf(x0+x1)*.5<ROOF_G
		for k in 24:
			var z0 := lerpf(-ROOF_B,ROOF_B,k/24.)
			var z1 := lerpf(-ROOF_B,ROOF_B,(k+1)/24.)
			var q := [Vector3(x0,roof_y(x0,z0,inner)-drop,z0),Vector3(x1,roof_y(x1,z0,inner)-drop,z0),Vector3(x1,roof_y(x1,z1,inner)-drop,z1),Vector3(x0,roof_y(x0,z1,inner)-drop,z1)]
			for m: int in [0,1,2,0,2,3]:
				st.add_vertex(wall*(q[m] as Vector3))
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "WashRoof"
	node.mesh = st.commit()
	node.material_override = mat
	add_child(node)

func curve(from: Vector2,to: Vector2,inner: bool,lift: float,w: float,tint: String,parts := 5) -> void:
	for k in parts:
		var a := from.lerp(to,float(k)/parts)
		var c := from.lerp(to,float(k+1)/parts)
		bar(Vector3(a.x,roof_y(a.x,a.y,inner)+lift,a.y),Vector3(c.x,roof_y(c.x,c.y,inner)+lift,c.y),w,tint)

func wash_house() -> void:
	# 화강암 바닥
	b(0,DECK-.22,0,4.5,.44,5.3,"s#8f8d85")
	for i in 5:
		for k in 6:
			b(-1.76+i*.88,DECK-.01,-2.17+k*.868,.865,.03,.853,SLABS[(i*3+k*5)%4])
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var foot := Vector3(sx*1.62,DECK,sz*2.0)
			b(foot.x,DECK+.10,foot.z,.46,.22,.46,"s#97948b")
			bar(foot+Vector3.UP*.18,Vector3(sx*1.50,EAVE+.42,sz*1.88),.23,OLD_WOOD)
			b(sx*1.50,EAVE+.10,sz*1.88,.46,.14,.46,DEEP_WOOD)
	for y: float in [EAVE-.62,EAVE+.26]:
		for s: float in [-1.,1.]:
			b(0,y,s*1.90,3.9,.20,.13,OLD_WOOD)
			b(s*1.52,y,0,.13,.20,4.7,OLD_WOOD)
	for s: float in [-1.,1.]:
		b(0,EAVE-.18,s*1.90,.30,.62,.10,DEEP_WOOD)
		b(s*1.52,EAVE-.18,0,.10,.62,.30,DEEP_WOOD)
	roof_skin(0.,"565b5e")
	roof_skin(.13,"5b4636")
	# 서까래
	for i in 19:
		var x := -ROOF_A+.10+i*(ROOF_A*2.-.2)/18.
		for s: float in [-1.,1.]:
			bar(Vector3(x*.97,EAVE+.36,s*1.7),Vector3(x,roof_y(x,s*(ROOF_B-.05),false)-.18,s*(ROOF_B-.05)),.075,DEEP_WOOD)
	for i in 21:
		var z := -ROOF_B+.10+i*(ROOF_B*2.-.2)/20.
		for s: float in [-1.,1.]:
			bar(Vector3(s*1.35,EAVE+.36,z*.97),Vector3(s*(ROOF_A-.05),roof_y(s*(ROOF_A-.05),z,false)-.18,z),.075,DEEP_WOOD)
	# 처마 끝의 널과 기와골
	for s: float in [-1.,1.]:
		curve(Vector2(-ROOF_A,s*ROOF_B),Vector2(ROOF_A,s*ROOF_B),false,-.07,.13,DEEP_WOOD,12)
		curve(Vector2(s*ROOF_A,-ROOF_B),Vector2(s*ROOF_A,ROOF_B),false,-.07,.13,DEEP_WOOD,12)
		for i in 22:
			var x := (i-10.5)*.25
			var stop := 0. if absf(x)<ROOF_G else ROOF_B-(ROOF_A-absf(x))
			curve(Vector2(x,s*(ROOF_B+.03)),Vector2(x,s*stop),absf(x)<ROOF_G,.02,.085,"6b7074",6)
		for i in 24:
			var z := (i-11.5)*.25
			var stop := maxf(ROOF_G,ROOF_A-(ROOF_B-absf(z)))
			curve(Vector2(s*(ROOF_A+.03),z),Vector2(s*stop,z),false,.02,.085,"6b7074",4)
		# 박공 면과 내림마루, 귀마루
		var join := ROOF_B-(ROOF_A-ROOF_G)
		for i in 15:
			var z := lerpf(-join,join,(i+.5)/15.)
			var y0 := roof_y(ROOF_G,join,false)-.1
			var y1 := roof_y(ROOF_G,z,true)
			if y1>y0+.05:
				b(s*(ROOF_G-.22),(y0+y1)*.5,z,.05,y1-y0,join*2./15.+.004,["6b5442","614b3b"][i%2])
		b(s*(ROOF_G-.14),EAVE+1.15,0,.06,1.0,.13,DEEP_WOOD)
		for t: float in [-1.,1.]:
			curve(Vector2(s*ROOF_G,0),Vector2(s*ROOF_G,t*join),true,.07,.19,"33373a",6)
			curve(Vector2(s*(ROOF_G+.02),0),Vector2(s*(ROOF_G+.02),t*join),true,-.12,.13,DEEP_WOOD,6)
			curve(Vector2(s*ROOF_G,t*join),Vector2(s*ROOF_A,t*ROOF_B),false,.08,.18,"33373a",6)
			b(s*(ROOF_A-.02),roof_y(ROOF_A,ROOF_B,false)+.16,t*(ROOF_B-.02),.20,.24,.20,"2e3235")
	b(0,EAVE+ROOF_H+.16,0,ROOF_G*2.+.35,.34,.24,"33373a")
	b(0,EAVE+ROOF_H+.36,0,ROOF_G*2.+.45,.08,.32,"44494d")
	for s: float in [-1.,1.]:
		b(s*(ROOF_G+.20),EAVE+ROOF_H+.30,0,.12,.42,.34,"3a3f42")
		bar(Vector3(s*(ROOF_G+.18),EAVE+ROOF_H+.50,0),Vector3(s*(ROOF_G+.02),EAVE+ROOF_H+.66,0),.10,"2e3235")
	basin()

func basin() -> void:
	b(0,DECK+.06,0,2.0,.12,1.1,"s#7f7d76")
	b(0,DECK+.33,0,1.66,.46,.78,"s#86837a")
	for s: float in [-1.,1.]:
		b(0,DECK+.66,s*.34,1.70,.22,.13,"s#928f86")
		b(s*.785,DECK+.66,0,.13,.22,.56,"s#928f86")
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("2b3a36")
	water.roughness = .06
	water.metallic_specular = .8
	var pool := PlaneMesh.new()
	pool.size = Vector2(1.46,.58)
	var node := MeshInstance3D.new()
	node.name = "WashWater"
	node.mesh = pool
	node.material_override = water
	node.transform = wall*Transform3D(Basis.IDENTITY,Vector3(0,DECK+.72,0))
	add_child(node)
	# 대나무 걸이와 국자, 물이 나오는 대롱
	for z: float in [-.16,.12]:
		bar(Vector3(-.92,DECK+.80,z),Vector3(.92,DECK+.80,z),.04,"9a9550")
	for i in 4:
		var x := -.45+i*.26
		bar(Vector3(x,DECK+.84,.46),Vector3(x+.02,DECK+.83,-.12),.018,"b99a63")
		tube(tubes,wall*Vector3(x+.02,DECK+.85,-.16),.045,.07,"b99a63")
	b(-.62,DECK+.60,-.52,.16,.98,.16,"s#8a867b")
	bar(Vector3(-.62,DECK+1.02,-.60),Vector3(-.62,DECK+.93,-.12),.055,"a39d57")
	bar(Vector3(-.62,DECK+.92,-.13),Vector3(-.62,DECK+.72,-.11),.014,"b7c8c8")
	paint("洗心",0,DECK+.33,.396,.26,"3b3a36")

# --- 작은 것들 -------------------------------------------------------------

# 본전으로 가는 길 옆 꽃밭. N050·N052·N053 사진의 낮은 분홍 꽃과 보라 무더기, 큰 나무 밑의 붉은 꽃.
func ground_flowers() -> void:
	var beds := [[],[],[]]
	var spots := [[298.0,219.4,2,1.0],[298.6,219.1,2,.9],[297.3,219.8,2,.9]]
	# 가운데가 도톰한 긴 꽃밭. 남서쪽 그늘은 짙은 자주다.
	for i in 30:
		var turn := i*2.39996
		var r := sqrt((i+.5)/30.)
		var p := Vector2(290.75,218.65)+Vector2(cos(turn)*1.75,sin(turn)*.85).rotated(-.55)*r
		spots.append([p.x,p.y,1 if p.x<289.75 else 0,1.18-.35*r])
	for q: Array in spots:
		var foot: float = level_of.call(Vector2(q[0],-q[1]))
		(beds[q[2]] as Array).append(Transform3D(Basis(Vector3.UP,q[0]*5.).scaled(Vector3(q[3],q[3]*1.15,q[3])),Vector3(q[0],foot,-q[1])))
	for look in 3:
		HareFlowers.stand(self,"carpet",beds[look],look,60.,5.,14.)
	HareFlowers.stand(self,"aster",[Transform3D(Basis.IDENTITY,Vector3(290.35,level_of.call(Vector2(290.35,-219.95)),-219.95)),Transform3D(Basis(Vector3.UP,2.).scaled(Vector3.ONE*.8),Vector3(289.80,level_of.call(Vector2(289.80,-219.95)),-219.95))],0,60.,5.,14.)

# 옛 신목의 그루터기를 덮은 함석지붕과 글 없는 나무 기둥
# 석축 머리에 좁게 드러난 흙 띠를 늘어진 풀로 덮는다. 동쪽 골목에서 올려다보인다.
func edge_weeds() -> void:
	var pick := RandomNumberGenerator.new()
	pick.seed = 219
	for i in 7:
		var a: Vector2 = EDGE_SOUTH[i]
		var c: Vector2 = EDGE_SOUTH[i+1]
		var way := (c-a).normalized()
		var out := Vector3(-way.y,0,-way.x)
		var s := .05
		while s<a.distance_to(c):
			var p := a+way*s
			var foot := Vector3(p.x,24.80,-p.y)+out*pick.randf_range(.24,.32)
			for k in pick.randi_range(2,7):
				var lean := (out*pick.randf_range(.2,1.1)+Vector3(way.x,0,-way.y)*pick.randf_range(-.8,.8)+Vector3.UP*pick.randf_range(-.35,.9)).normalized()
				var side := lean.cross(out+Vector3.UP*.4).normalized()
				var long := pick.randf_range(.07,.24)
				card(foot+lean*long*.45,Vector3(.016,long,.006),BED_LEAVES[k%3],Basis(side,lean,side.cross(lean)))
			# 몇 포기씩 모여 나고 사이는 비운다.
			s += pick.randf_range(.04,.12) if pick.randf()<.8 else pick.randf_range(.5,1.3)

func stump_shelter() -> void:
	var foot := Vector3(301.6,25.27,-213.3)
	var turn := Basis(Vector3.UP,.6)
	for x: float in [-.75,.75]:
		for z: float in [-.5,.5]:
			piece(foot+turn*Vector3(x,.95,z),Vector3(.09,1.95,.09),DEEP_WOOD,turn)
			feet.append(foot+turn*Vector3(x,0,z))
	for z: float in [-.5,.5]:
		piece(foot+turn*Vector3(0,1.86,z),Vector3(1.8,.09,.07),DEEP_WOOD,turn)
	for s: float in [-1.,1.]:
		piece(foot+turn*Vector3(0,2.10,s*.42),Vector3(2.15,.03,.95),"6#6f3328",turn*Basis(Vector3.RIGHT,s*.40))
		piece(foot+turn*Vector3(0,1.92,s*.85),Vector3(2.15,.09,.04),DEEP_WOOD,turn)
	piece(foot+turn*Vector3(0,2.31,0),Vector3(2.2,.06,.14),"5b2a22",turn)
	piece(foot+turn*Vector3(-1.05,.75,.55),Vector3(.15,1.5,.15),"8d857a",turn)
	piece(foot+turn*Vector3(-1.05,1.53,.55),Vector3(.10,.07,.10),"8d857a",turn)
	# 껍질이 갈라진 굵은 밑동
	for i in 26:
		var a := TAU*i/26.
		var wide := .40+.05*sin(a*3.)+.03*sin(a*7.)
		var tall := 1.28+.10*sin(a*2.+.8)+.05*(i%3)
		var out := Vector3(cos(a),0,sin(a))
		piece(foot+out*(wide-.05)+Vector3.UP*tall*.5,Vector3(.12,tall,.13),["54453a","463930","5f5044"][i%3],Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.07))
		if i%5==0:
			span(foot+out*.36+Vector3.UP*.34,foot+out*.74-Vector3.UP*.04,.17,.15,"4d3f35")
	tube(tubes,foot+Vector3.UP*.60,.37,1.2,"6d5b49")
	feet.append(foot)
	# 신목에 두른 새끼줄
	for i in 20:
		var a := TAU*i/20.
		piece(foot+Vector3(cos(a)*.47,.86,sin(a)*.47),Vector3(.07,.085,.165),["bfa869","ab9356"][i%2],Basis(Vector3.UP,-a))

func scan(folder: String,key: String,foot: Vector3,size: float,turn: float,shape: Vector3) -> void:
	if not scans.has(key):
		scans[key] = read_scan(folder,key)
	var pair: Array = scans[key]
	var node := MeshInstance3D.new()
	node.mesh = pair[0]
	node.transform = Transform3D(Basis(Vector3.UP,turn)*Basis.from_scale(shape*size),foot)*(pair[1] as Transform3D)
	node.material_override = scans_stone()
	node.visibility_range_end = 120.
	add_child(node)

# 사진의 밝은 화강암에 맞춘 색
func scans_stone() -> Material:
	if not scans.has("stone"):
		scans["stone"] = part_material("s#8f8b80")
	return scans["stone"]

func read_scan(folder: String,key: String) -> Array:
	var path := ProjectSettings.globalize_path("res://assets/fab/%s/%s_tier_3.gltf" % [folder,key])
	if FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path,state)==OK:
			var root := doc.generate_scene(state)
			var found := root.find_children("*","MeshInstance3D",true,false)
			if found:
				var source := found[0] as MeshInstance3D
				var pair := [source.mesh,source.transform]
				root.free()
				return pair
			root.free()
	var ball := SphereMesh.new()
	ball.radius = .52
	ball.height = .95
	ball.radial_segments = 9
	ball.rings = 5
	return [ball,Transform3D(Basis.IDENTITY,Vector3.UP*.28)]
