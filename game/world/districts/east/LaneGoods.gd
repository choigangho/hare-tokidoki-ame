extends Node3D
## 신사 옆 고갯길(N017), 갈림길(N012), 신사 뒷길(N022)의 소품. 모양은 tools/mesh/street_lane.py 가 만든다.
## 건물과 담은 PassClimb·ShrineFork·ShrineBack 이 맡고, 여기서는 붙이거나 세우는 물건만 놓는다.
const GateLane := preload("res://world/districts/east/GateLane.gd")
const PVC := "86857c"
## 전봇대 셋. 고갯길 아래, 갈림길, 신사 쪽 화단
const LOW_POLE := Vector3(242.4,33.2,-261.15)
const FORK_POLE := Vector3(281.98,36.5,-270.62)
const BED_POLE := Vector3(294.6,32.2,-267.0)
## 신사 뒷길 서쪽 턱 바깥의 가로등
const PATH_LAMP := Vector3(300.36,26.05,-253.2)
## 윗집 마당
const INTAKE := Vector3(302.8,27.35,-262.5)
var gear: HareStreetProps
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	gear = HareStreetProps.new()
	gear.name = "LaneGear"
	add_child(gear)
	fork_pole()
	stair_drain()
	blind_balcony()
	low_corner()
	back_path()
	gear.finish()
	goods_marks(height)

func turned(at: Vector3,yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),at)

# x 가 a 에서 c 로 향하는 틀. 비탈을 따라 기운다.
func leaning(a: Vector3,c: Vector3,at: Vector3) -> Transform3D:
	var x := a.direction_to(c)
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x,z.cross(x),z),at)

func sagging(a: Vector3,c: Vector3,sag: float,t: float) -> Vector3:
	return a.lerp(c,t)-Vector3.UP*4.*sag*t*(1.-t)

# 굵기가 다른 통신선 몇 가닥을 묶은 다발. 군데군데 끈으로 조인다.
func bundle(a: Vector3,c: Vector3,sag: float) -> void:
	gear.wire(a,c,sag,.030)
	gear.wire(a+Vector3(.02,.03,.02),c+Vector3(.02,.03,.02),sag*1.03,.018)
	gear.wire(a+Vector3(-.02,-.03,0),c+Vector3(-.02,-.03,0),sag*.97,.022)
	var count := ceili(a.distance_to(c)/2.6)
	for i in range(1,count):
		var t := float(i)/count
		var p := sagging(a,c,sag,t)
		var half := (sagging(a,c,sag,t+.01)-p).normalized()*.02
		gear.pipe([p-half,p+half],.042,"232426",false,6)

# --- 갈림길 ----------------------------------------------------------------

func fork_pole() -> void:
	gear.put("pole_steel",turned(FORK_POLE,.68))
	gear.put("lamp_tilt",turned(FORK_POLE+Vector3.UP*4.5,.7))
	gear.put("cable_loop",turned(FORK_POLE+Vector3(.05,5.35,.07),.9))
	feet.append(FORK_POLE)
	gear.put("pole",turned(BED_POLE,1.45))
	# 고갯길에서 올라와 갈림길을 지나 신사 쪽으로 내려가는 전선
	var low := LOW_POLE+Vector3.UP*7.4
	var bed := turned(BED_POLE,1.45)
	for h: Array in [[7.55,.30,.95],[7.30,.05,1.05]]:
		gear.wire(FORK_POLE+Vector3.UP*h[0],low+Vector3.UP*h[1],h[2],.016)
	bundle(FORK_POLE+Vector3.UP*5.75,low-Vector3.UP*.45,1.15)
	bundle(FORK_POLE+Vector3.UP*5.75,bed*Vector3(.22,6.15,0),.16)
	gear.wire(FORK_POLE+Vector3.UP*7.55,bed*Vector3(.32,8.74,.21),.12,.016)
	gear.wire(FORK_POLE+Vector3.UP*7.30,bed*Vector3(-.32,8.74,.21),.15,.016)
	bundle(FORK_POLE+Vector3.UP*6.25,bed*Vector3(.22,6.50,0),.30)
	gear.wire(FORK_POLE+Vector3.UP*5.35,bed*Vector3(.22,5.30,0),.34,.020)
	# 전선 이음함은 기둥에서 0.9 m 떨어진 다발에 매단다.
	var a := FORK_POLE+Vector3.UP*5.75
	var c := low-Vector3.UP*.45
	var t := .9/a.distance_to(c)
	gear.put("closure",leaning(a,c,sagging(a,c,1.15,t)-Vector3.UP*.04))
	# 집으로 들어가는 인입선
	gear.wire(FORK_POLE+Vector3(-.05,6.9,0),Vector3(280.9,44.7,-273.6),.10,.018)
	gear.wire(FORK_POLE+Vector3(-.05,6.6,0),Vector3(280.95,44.5,-273.6),.16,.014)
	gear.wire(FORK_POLE+Vector3(.05,6.7,0),Vector3(284.2,40.5,-277.2),.15,.018)

# 돌계단과 블록담 사이의 턱에 얹혀 내려오는 흰 배수관. 이음매마다 굵은 소켓이 있다.
func stair_drain() -> void:
	var line := [Vector3(283.42,39.25,-274.45),Vector3(284.30,38.17,-272.7),Vector3(284.46,36.60,-268.98),Vector3(284.85,36.10,-268.60),Vector3(286.0,35.45,-268.35)]
	gear.pipe(line,.040,PVC,false,14)
	for q: Array in [[1,.0],[1,.36],[1,.70],[1,.98],[2,.95],[0,.45]]:
		var a: Vector3 = line[q[0]]
		var c: Vector3 = line[q[0]+1]
		var p := a.lerp(c,q[1])
		var half := a.direction_to(c)*.055
		gear.pipe([p-half,p+half],.047,"77766e",false,14)

	# 갈색 함석집 처마 밑의 위성 접시
	var x := Vector3(.613,0,.790)
	var hut := Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(283.35,0,-278.0))
	gear.put("dish",hut*Transform3D(Basis.IDENTITY,Vector3(4.95,39.55,-.04)))
	gear.pipe([hut*Vector3(4.98,39.58,.03),hut*Vector3(5.30,39.40,-.03),hut*Vector3(5.30,37.7,-.03)],.007,"2a2b2c",false,6)

# 이층집의 갈대발과 빨래, 녹슨 문 위의 실외기
func blind_balcony() -> void:
	var x := Vector3(.832,0,-.555)
	var wall := Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(276.61,0,-270.77))
	for q: Array in [[.98,1.09,"ffffff"],[2.42,1.0,"f0dcc4"],[3.52,.62,"8a7a66"]]:
		gear.put("blind_reed",wall*Transform3D(Basis.from_scale(Vector3(q[1],1.,1.)),Vector3(q[0],44.26,.30)),q[2])
	gear.put("dry_pole",wall*Transform3D(Basis.IDENTITY,Vector3(1.95,43.02,.56)))
	gear.put("hang_towels",wall*Transform3D(Basis.IDENTITY,Vector3(1.35,43.02,.56)),"f4f1e6")
	gear.put("hang_sheet",wall*Transform3D(Basis.from_scale(Vector3(.62,.72,1.)),Vector3(2.62,43.02,.56)),"dfe6ea")
	gear.put("ac_bracket",wall*Transform3D(Basis.IDENTITY,Vector3(4.72,43.50,.09)))
	gear.put("ac_round",wall*Transform3D(Basis.IDENTITY,Vector3(4.72,43.92,.17)),"d9d2bf")
	gear.pipe([wall*Vector3(5.16,44.10,.30),wall*Vector3(5.32,44.10,.24),wall*Vector3(5.34,43.7,.13),wall*Vector3(5.34,42.3,.13)],.028,"cfc8b4",false)

# --- 고갯길 아래 모퉁이 ----------------------------------------------------

func low_corner() -> void:
	gear.put("pole_tube",turned(LOW_POLE,2.2))
	feet.append(LOW_POLE)
	var top := LOW_POLE+Vector3.UP*7.4
	gear.wire(top,Vector3(228.6,38.6,-262.4),.5,.018)
	bundle(top-Vector3.UP*.45,Vector3(228.6,38.2,-262.4),.6)
	# 석축 옆 틈의 쪽문
	gear.put("gate_slat",leaning(Vector3(242.6,34.2,-260.95),Vector3(243.75,34.2,-261.15),Vector3(243.15,34.2,-261.12)))
	# 아랫집 마당 끝의 검은 살 난간
	var a := Vector3(240.72,34.03,-260.68)
	var c := Vector3(242.25,34.2,-260.98)
	# 살은 곧게 서고 가로대만 비탈을 따른다.
	var way := (c-a)/a.distance_to(c)
	var out := Vector3(-way.z,0,way.x).normalized()
	gear.put("rail_bars",Transform3D(Basis(way,Vector3.UP,out),(a+c)*.5))
	for i in 6:
		feet.append(a.lerp(c,i/5.))
	# 석축 서쪽 면을 타고 내려오는 배수관
	gear.pipe([Vector3(243.74,38.4,-263.3),Vector3(243.70,37.0,-263.3),Vector3(243.62,36.75,-263.05),Vector3(243.50,34.5,-262.2)],.040,PVC,true,12)

# --- 신사 뒷길 -------------------------------------------------------------

func back_path() -> void:
	gear.put("pole_lamp_slim",turned(PATH_LAMP,.5))
	feet.append(PATH_LAMP)
	# 대밭 비탈의 지워진 팻말과 버려 둔 함지
	gear.put("sign_plank",Transform3D(Basis(Vector3.UP,-1.75)*Basis(Vector3.BACK,.07)*Basis.from_scale(Vector3.ONE*.86),Vector3(302.42,26.95,-255.35)))
	gear.put("tub_oval",turned(Vector3(301.66,27.21,-257.8),1.2))
	# 화단 전봇대의 변압기, 밑동의 그물과 콘크리트 판, 주황 덮개를 씌운 버팀줄
	var bed := turned(BED_POLE,1.45)
	gear.put("pole_trans_one",bed)
	gear.put("pole_net",turned(Vector3(BED_POLE.x,32.32,BED_POLE.z),.4).scaled_local(Vector3(.82,1.,.82)))
	gear.put("slab_lids",turned(Vector3(293.75,32.32,-267.2),1.2))
	var top := BED_POLE+Vector3.UP*7.1
	var foot := Vector3(293.2,32.30,-265.1)
	gear.wire(top,foot,0.,.014)
	gear.put("guy_sleeve",Transform3D(Basis(Quaternion(Vector3.UP,foot.direction_to(top))),foot))
	# 윗집 마당의 인입 기둥
	gear.put("pole_intake",turned(INTAKE,2.6))
	feet.append(INTAKE)
	# 모퉁이 전봇대, 가는 가로등, 화단 전봇대를 잇는 전선
	var lamp := PATH_LAMP+Vector3.UP*5.7
	var corner: Transform3D = GateLane.CORNER_POLE
	bundle(corner*Vector3(.22,5.78,0),lamp,.35)
	bundle(lamp,bed*Vector3(.22,5.78,0),.40)
	gear.wire(bed*Vector3(.22,5.30,0),INTAKE+Vector3.UP*6.2,.25,.018)
	gear.wire(corner*Vector3(.32,8.74,.21),bed*Vector3(.56,8.74,.21),.35,.016)
	gear.wire(corner*Vector3(-.32,8.74,.21),bed*Vector3(-.56,8.74,.21),.40,.016)

# --- 물건에서 흘러내린 자국 --------------------------------------------------

func goods_marks(height: Callable) -> void:
	var marks := HareMarks.new(1200)
	marks.name = "LaneGoodsMarks"
	marks.ground = height
	add_child(marks)
	# 실외기 받침 밑의 녹물과 그 아래 문에 떨어진 물때
	var x := Vector3(.832,0,-.555)
	var house := Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(276.61,0,-270.77))
	for q: Array in [[4.43,.62],[5.01,.85]]:
		marks.put("rust",house*Vector3(q[0],43.55,.09),house.basis.z,Vector2(.17,q[1]))
	marks.put("drip",house*Vector3(4.86,41.98,.08),house.basis.z,Vector2(.6,1.2),.8)
	# 위성 접시 받침 밑
	x = Vector3(.613,0,.790)
	var hut := Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(283.35,0,-278.0))
	marks.put("rust",hut*Vector3(4.95,39.56,-.05),hut.basis.z,Vector2(.16,.55))
	# 쇠기둥 발치에 번진 녹물
	marks.put("stain",FORK_POLE+Vector3(.12,.08,.16),Vector3.UP,Vector2(.55,.55),.7,.6,Color("3d2a1c"))
	# 함지와 팻말 밑의 옹벽으로 넘친 흙물
	var bank := Vector3(-.965,.12,.24)
	marks.put("drip",Vector3(301.36,27.02,-257.7),bank,Vector2(.7,.8))
	marks.put("drip",Vector3(301.95,26.95,-255.42),bank,Vector2(.6,.7),.8)
	marks.finish()
