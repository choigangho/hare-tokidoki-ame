extends "res://world/districts/west/SchoolStair.gd"
## 학교 옆 굽은 길의 왼쪽. N098 225·270도 사진의 긴 돌 옹벽과 그 위에 올라앉은 두 집이다.
## 집 뼈대와 지붕은 구운 B1997·B1996이고, 길에서 보이는 앞면만 여기서 입힌다.
## 사진은 남쪽 끝에서 비스듬히 본 한 장뿐이라 북쪽 집의 창 간격과 담의 북쪽 끝은 추정이다.
const FOOT := 27.35
const BANK_TOP := 30.12
## 담 앞면. 북쪽으로 가며 오른쪽이 길이다.
const LINE := [Vector2(174.42,190.42),Vector2(174.72,193.0),Vector2(174.98,195.6),Vector2(175.20,197.2),Vector2(175.55,198.9),Vector2(176.20,200.3),Vector2(177.30,202.4),Vector2(177.85,203.42),Vector2(177.28,203.80)]
const TIMBER := ["4a3a30","54433a","43352d","5a493d"]
const HEDGE := ["3f6a2c","55853a","6b9a48","4a7733","7fa956"]

func build_terrace(hill: HareHill,village: Node3D,height: Callable) -> void:
	var edge := PackedVector3Array()
	for q: Vector2 in LINE:
		edge.append(Vector3(q.x,FOOT+.2,-q.y))
	hill.wall_boundary(HareSchoolTurn.path(edge))
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = func(flat: Vector2) -> float:
		var now := HareSchoolTurn.moved(Vector3(flat.x,0,flat.y))
		return height.call(Vector2(now.x,now.z))
	dice.seed = 225
	wall = Transform3D.IDENTITY
	gear = HareStreetProps.new()
	gear.name = "SchoolTerraceGear"
	add_child(gear)
	stone_bank()
	grey_screen()
	front(Vector2(173.81,191.20),Vector2(174.26,195.74),0.,4.56,31.52,33.30,"b48a70",[[1.05,1.30],[3.25,1.30]])
	front(Vector2(172.90,195.85),Vector2(177.14,203.63),2.2,8.86,32.86,36.05,"d8d2c4",[[4.05,1.75],[7.15,1.75]])
	planting()
	finish_tubes(tubes,14)
	finish_sprigs("SchoolTerraceLeaves")
	gear.finish()
	close("SchoolTerrace_")
	HareSchoolTurn.apply(self)

# 납작한 막돌을 줄눈으로 메운 회색 옹벽. 윗선에서 검은 물때가 길게 흘러내렸다.
func stone_bank() -> void:
	var low := LINE.map(func(_q: Vector2) -> float: return FOOT)
	var high := LINE.map(func(_q: Vector2) -> float: return BANK_TOP)
	var face := CarvedWall.new(LINE,low,high,-1.,.10,2250,.38)
	face.tones = ["bcbab2","a9a8a3","c6c3b9","9c9b97","b4b2ab","c1bdb0","a2a19c","b8b1a2"]
	face.mud = Color(.60,.595,.57)
	face.roundness = .30
	face.sunned = .14
	face.mortar = .8
	face.shade = Vector2(.80,1.03)
	face.drip = .45
	face.fill(.25,[],.011,.016)
	face.backing()
	face_up(face,"SchoolTerraceStones")
	stone_skin("SchoolTerraceStones")
	# 담에서 물을 빼는 둥근 구멍과 물자국
	for k: Vector2 in [Vector2(174.83,194.1),Vector2(175.42,198.3),Vector2(176.75,201.35)]:
		pipe_at([Vector3(k.x-.12,28.25,-k.y),Vector3(k.x+.16,28.22,-k.y+.03)],.035,"5d5a54")

# 옹벽 위를 두른 무릎 높이의 회색 가림판과 그 안쪽 흙바닥
func grey_screen() -> void:
	sweep(LINE,BANK_TOP,[[.06,-.05],[.065,.05],[.045,.07],[-.22,.075]],cement_skin(),"SchoolTerraceCoping",Color(.50,.485,.45))
	var back := shift(LINE.slice(0,8),-.10)
	for i in range(1,back.size()):
		var a: Vector2 = back[i-1]
		var c: Vector2 = back[i]
		var n := maxi(1,roundi(a.distance_to(c)/.62))
		var turn := Basis(Vector3.UP,atan2(c.y-a.y,c.x-a.x))
		for k in n:
			var p := a.lerp(c,(k+.5)/n)
			board(Transform3D(turn,Vector3(p.x,BANK_TOP+.34,-p.y)),Vector3(a.distance_to(c)/n-.008,.54,.018),["8a8b90","84858b","909196"][dice.randi()%3])
			var post := a.lerp(c,float(k)/n)
			board(Transform3D(turn,Vector3(post.x,BANK_TOP+.35,-post.y)-turn.z*.03),Vector3(.035,.60,.035),"5b5c60")
		board(Transform3D(turn,Vector3((a.x+c.x)*.5,BANK_TOP+.625,-(a.y+c.y)*.5)),Vector3(a.distance_to(c)+.02,.03,.045),"6e7075")
	var soil := []
	var inner := [Vector2(173.6,190.42),Vector2(173.8,193.),Vector2(174.05,195.6),Vector2(172.8,196.0),Vector2(174.2,198.9),Vector2(175.1,200.3),Vector2(176.2,202.4),Vector2(176.9,203.42)]
	for i in range(1,8):
		var q := [LINE[i-1],LINE[i],inner[i],inner[i-1]]
		soil.append([q.map(func(v: Vector2) -> Vector3: return Vector3(v.x,BANK_TOP+.03,-v.y)),q])
	sheet(soil,gen("p_bank_mortar",1.7,true,"8d7f6a"),"SchoolTerraceSoil")

# 집의 길 쪽 앞면. from에서 to까지의 벽을 left~right 구간만 덮는다. 아래층은 널과 유리, 가운데 눈썹지붕, 위층은 회벽이다.
func front(from: Vector2,to: Vector2,left: float,right: float,belt: float,top: float,plaster: String,windows: Array) -> void:
	var u := (to-from).normalized()
	wall = Transform3D(Basis(Vector3(u.x,0,-u.y),Vector3.UP,Vector3(u.y,0,u.x)),Vector3(from.x,0,-from.y))
	var mid := (left+right)*.5
	var wide := right-left
	var y0 := BANK_TOP-.25
	# 아래층 널벽
	var n := roundi(wide/.17)
	for i in n:
		b(left+(i+.5)*wide/n,(y0+belt)*.5,.055,wide/n-.005,belt-y0,.03,"w#"+TIMBER[dice.randi()%4])
	# 위층 회벽
	var area := [Vector3(left,belt,.06),Vector3(left,top,.06),Vector3(right,top,.06),Vector3(right,belt,.06)]
	sheet([[area,area.map(func(v: Vector3) -> Vector2: return Vector2(v.x,v.y-belt))]],stucco(plaster,0.,.45,1.,.7),"SchoolTerracePlaster")
	# 기둥과 도리
	for x: float in [left+.06,right-.06]:
		b(x,(y0+top)*.5,.085,.12,top-y0,.07,"w#3b2e27")
	for y: float in [belt+.06,top-.06]:
		b(mid,y,.085,wide,.12,.06,"w#45372e")
	for q: Array in windows:
		var x: float = q[0]
		var span_x: float = q[1]
		casing(x,lerpf(belt,top,.52),span_x,(top-belt)*.60)
		casing(x,(belt+BANK_TOP)*.5+.17,span_x*1.05,(belt-BANK_TOP)*.44)
		for side: float in [-1.,1.]:
			b(x+side*(span_x*.5+.10),(belt+top)*.5,.08,.09,top-belt,.05,"w#4b3c32")
	# 가운데 눈썹지붕
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := wall.basis.z
	var along := wall.basis.x
	var down := (out*.90-Vector3.UP*.42).normalized()
	pantiles(tool,wall*Vector3(left-.12,belt+.10,.05),along,down,wide+.24,.70,3,PackedVector2Array(),Color(.215,.225,.24),.85)
	tiled(tool,"SchoolTerraceEave",.85)
	b(mid,belt+.13,.10,wide+.24,.10,.13,"45474b")
	b(mid,belt-.225,.67,wide+.22,.07,.045,"w#4a3a30")
	for i in roundi(wide/.45)+1:
		var x := left+.03+(wide-.06)*i/roundi(wide/.45)
		span(wall*Vector3(x,belt+.03,.05),wall*Vector3(x,belt-.225,.64),.04,.055,"4a3c32")
	wall = Transform3D.IDENTITY

# 짙은 나무틀에 네 짝 유리를 끼운 창. 안쪽 장지가 비쳐 누렇게 보인다.
func casing(x: float,y: float,w: float,h: float) -> void:
	b(x,y,.075,w,h,.03,"6e5a48")
	for k in 2:
		b(x+(k-.5)*w*.5,y,.098-.012*k,w*.5-.05,h-.08,.012,"8c6f50" if k==0 else "7b6047")
	for k in 5:
		b(x+(k/4.-.5)*w,y,.112,.045,h+.04,.035,"w#3f3129")
	for k in 4:
		b(x,y+(k/3.-.5)*h,.110,w+.05,.05 if k in [0,3] else .022,.032,"w#43352c")
	b(x,y-h*.5-.045,.14,w+.16,.05,.13,"w#4d3e34")
	b(x,y+h*.5+.05,.13,w+.16,.045,.12,"w#4d3e34")

func board(pose: Transform3D,size: Vector3,tint: String) -> void:
	piece(pose.origin,size,tint,pose.basis)

# 가림판 위로 고개를 내민 산울타리와, 남쪽 모서리에서 전봇대 쪽으로 쏟아지는 덩굴
func planting() -> void:
	for i in 34:
		var t := (i+dice.randf_range(.1,.9))/34.
		var k := t*6.
		var j := mini(int(k),5)
		var p := (LINE[j] as Vector2).lerp(LINE[j+1],k-j)
		if t>.25 and t<.42:
			continue
		leaf_mass(Vector3(p.x-.52,BANK_TOP+.62+dice.randf_range(-.1,.18),-p.y),Vector3(.24,.34,.36),40,HEDGE,.45,.95)
	for i in 16:
		var y := BANK_TOP+.45-1.75*i/15.
		leaf_mass(Vector3(174.55+dice.randf_range(0.,.14),y,-190.75+dice.randf_range(-.28,.22)),Vector3(.13,.22,.30),30,HEDGE,.45,.9)
	# 담 밑 틈의 풀
	for i in 60:
		var k := dice.randf()*6.99
		var j := int(k)
		var p := (LINE[j] as Vector2).lerp(LINE[j+1],k-j)
		sprig(Vector3(p.x+.10,27.50,-p.y),Vector3(dice.randf_range(.3,1.),dice.randf_range(.5,1.),dice.randf_range(-.6,.6)),dice.randf_range(-.8,.8),dice.randf_range(.18,.42),LAWN[i%5])
