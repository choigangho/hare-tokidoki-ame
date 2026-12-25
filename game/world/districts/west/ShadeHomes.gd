extends "res://world/districts/west/ShadeFork.gd"
## 숲 그늘 갈림길 아래의 옛 2층집과 텃밭 헛간. N302에서 올려다보고 N275·N278에서 지붕을 내려다본 모습이다.
## 석축 위 마당에 길 쪽 단층채, 바다를 보는 2층 본채, 뒤쪽 낮은 부엌채가 붙어 있다. 서쪽과 북쪽 면은 보이지 않아 추정이다.
const OCHRE := "s#b59a6a"
const POST := "w#4a3a2d"
const DARK_BOARD := ["w#4d3c30","w#45362b","w#574536","w#4a3a30"]
const SLATE := Color(.150,.158,.170)
var home: Transform3D

## 언덕 계단의 가장자리(Hill.gd shade_sides). Town.gd가 세우기 전에 건넨다.
var hill_sides: Array[PackedVector3Array] = []

func build_shade(village: Node3D,_height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	fork = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/ShadeFork.json"))
	bank_zone = flat_poly(fork.zone)
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	dice.seed = 302
	wall = Transform3D.IDENTITY
	bump = FastNoiseLite.new()
	bump.seed = 3020
	bump.frequency = 1.
	gear = HareStreetProps.new()
	gear.name = "ShadeHomesGear"
	add_child(gear)
	var way := (way_spot(12.,0.)-way_spot(7.,0.)).normalized()
	# x는 길을 따라 오르는 쪽, z는 길 쪽이다. 원점은 석축 모서리의 마당 높이다.
	home = Transform3D(Basis(Vector3(way.x,0,-way.y),Vector3.UP,Vector3(-way.y,0,-way.x)*-1.),at_world(way_spot(7.,-.4),YARD))
	main_house()
	lane_wing()
	kitchen_roof()
	garden_hut()
	low_house()
	stair_edges()
	finish_sprigs("ShadeHomesLeaves")
	gear.finish()
	close("ShadeHomes_")

func mass(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
	piece(home*Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0),tint,home.basis)

## 용마루가 z를 따라 가는 맞배지붕. 양쪽 처마와 박공, 내림마루까지 놓는다.
func tile_roof(x0: float,x1: float,z0: float,z1: float,eave: float,ridge: float,over: float,title: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := (x0+x1)*.5
	var half := (x1-x0)*.5
	var fall := (ridge-eave)/half
	var z := home.basis.z
	for s: float in [-1.,1.]:
		var run := home.basis*Vector3(s*(half+over),-(half+over)*fall,0)
		pantiles(tool,home*Vector3(mid,ridge+.10,z0-over*.6),z,run.normalized(),z1-z0+over*1.2,run.length(),8,PackedVector2Array(),SLATE,.2,.30)
		# 처마 밑 널과 서까래
		var under := Vector3(mid+s*(half+over)*.5,ridge+.02-(half+over)*fall*.5,(z0+z1)*.5)
		var tilt := home.basis*Basis(Vector3.BACK,-s*atan(fall))
		piece(home*under,Vector3((half+over)/cos(atan(fall))-.04,.05,z1-z0+over*1.1),POST,tilt)
		span(home*Vector3(mid+s*(half+over),eave-over*fall+.05,z0-over*.6),home*Vector3(mid+s*(half+over),eave-over*fall+.05,z1+over*.6),.05,.10,POST)
		for e: float in [z0-over*.6+.10,z1+over*.6-.10]:
			# 박공 끝의 둥근 내림마루
			gear.pipe([home*Vector3(mid,ridge+.20,e),home*Vector3(mid+s*(half+over-.05),eave-over*fall+.17,e)],.062,"3c4147",false)
			span(home*Vector3(mid,ridge-.02,e+signf(e-(z0+z1)*.5)*.08),home*Vector3(mid+s*(half+over),eave-over*fall-.02,e+signf(e-(z0+z1)*.5)*.08),.03,.18,POST)
	tiled(tool,title,.45)
	# 기왓장을 층층이 쌓은 용마루와 양 끝 귀면
	for k in 4:
		mass(mid-.15+.018*k,mid+.15-.018*k,ridge+.08+.052*k,ridge+.125+.052*k,z0-over*.6,z1+over*.6,"3a3f45" if k%2 else "4a5056")
	gear.pipe([home*Vector3(mid,ridge+.31,z0-over*.6-.02),home*Vector3(mid,ridge+.31,z1+over*.6+.02)],.075,"41464c",false)
	for e: float in [z0-over*.6,z1+over*.6]:
		mass(mid-.20,mid+.20,ridge+.02,ridge+.44,e-.05,e+.05,"353a40")

func gable(x0: float,x1: float,eave: float,ridge: float,z: float,out: float,tint: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := [Vector3(x0,eave,z),Vector3((x0+x1)*.5,ridge,z),Vector3(x1,eave,z)]
	if out>0.:
		pass
	else:
		tri.reverse()
	for v: Vector3 in tri:
		tool.set_uv(Vector2(v.x,v.y))
		tool.add_vertex(home*v)
	mould(tool,"ShadeGable",part_material(tint))

## 창틀과 유리. 남쪽(-x) 면에 붙인다.
func south_glass(x: float,z0: float,z1: float,y0: float,y1: float,parts: int,frost := .45) -> void:
	mass(x-.02,x+.02,y0,y1,z0,z1,"37454c")
	mass(x-.026,x-.018,y0,lerpf(y0,y1,frost),z0,z1,"a9b0ae")
	for y: float in [y0,y1,lerpf(y0,y1,frost)]:
		mass(x-.055,x,y-.028,y+.028,z0-.03,z1+.03,POST)
	for k in parts+1:
		var z := lerpf(z0,z1,float(k)/parts)
		mass(x-.05,x,y0,y1,z-.024,z+.024,POST)

func main_house() -> void:
	const X0 := 1.9
	const X1 := 8.1
	const Z0 := -14.6
	const Z1 := -8.2
	const EAVE := 5.55
	mass(X0,X1,-.3,EAVE+.05,Z0,Z1,OCHRE)
	for z: float in [Z0,Z1]:
		gable(X0,X1,EAVE,EAVE+1.62,z+(.005 if z==Z1 else -.005),z-(Z0+Z1)*.5,OCHRE)
	tile_roof(X0,X1,Z0,Z1,EAVE,EAVE+1.62,.72,"ShadeMainTiles")
	# 기둥과 인방이 드러난 누런 회벽
	for y: float in [.12,2.62,3.02,EAVE-.12]:
		mass(X0-.035,X1+.035,y-.07,y+.07,Z0-.035,Z1+.035,POST)
	for k in 5:
		var z := lerpf(Z0,Z1,k/4.)
		for x: float in [X0,X1]:
			mass(x-.045,x+.045,0.,EAVE,z-.06,z+.06,POST)
	for k in 5:
		var x := lerpf(X0,X1,k/4.)
		for z: float in [Z0,Z1]:
			mass(x-.06,x+.06,0.,EAVE,z-.045,z+.045,POST)
	# 바다를 보는 위층은 벽 한 면이 다 유리문이고 앞에 낮은 난간이 있다.
	south_glass(X0-.05,Z0+.15,Z1-.15,3.10,4.95,8,.36)
	south_glass(X0-.05,Z0+.15,Z1-.15,.35,2.35,8,.40)
	for y: float in [3.30,3.72]:
		mass(X0-.50,X0-.46,y-.02,y+.02,Z0,Z1,POST)
	for k in 26:
		var z := lerpf(Z0,Z1,k/25.)
		mass(X0-.495,X0-.465,3.02,3.72,z-.012,z+.012,POST)
	mass(X0-.52,X0,2.96,3.04,Z0,Z1,POST)
	# 층 사이의 눈썹지붕
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := home.basis*Vector3(-1.05,-.36,0)
	pantiles(tool,home*Vector3(X0+.02,2.98,Z0-.3),home.basis.z,run.normalized(),Z1-Z0+.6,run.length(),8,PackedVector2Array(),SLATE,.2,.30)
	tiled(tool,"ShadePent",.45)
	mass(X0-1.02,X0,2.50,2.54,Z0-.3,Z1+.3,POST)
	# 길 쪽(+z) 위층 창 둘
	for x: float in [X0+1.6,X0+4.6]:
		mass(x-.62,x+.62,3.42,4.72,Z1+.01,Z1+.04,"4a575b")
		for k in 5:
			mass(x-.62+.31*k-.02,x-.62+.31*k+.02,3.42,4.72,Z1+.02,Z1+.07,POST)
		for y: float in [3.40,4.06,4.74]:
			mass(x-.66,x+.66,y-.03,y+.03,Z1+.02,Z1+.08,POST)
		mass(x-.74,x+.74,4.92,4.97,Z1,Z1+.42,"5a4a3c")

func lane_wing() -> void:
	const X0 := 1.0
	const X1 := 7.4
	const Z0 := -8.2
	const Z1 := -2.2
	const EAVE := 2.42
	mass(X0,X1,-.3,EAVE+.05,Z0,Z1,OCHRE)
	for z: float in [Z0,Z1]:
		gable(X0,X1,EAVE,EAVE+1.38,z+(.005 if z==Z1 else -.005),z-(Z0+Z1)*.5,OCHRE)
	tile_roof(X0,X1,Z0,Z1,EAVE,EAVE+1.38,.60,"ShadeWingTiles")
	# 아랫벽을 두른 검게 삭은 널
	var z := Z0
	var i := 0
	while z<Z1-.02:
		var w := minf(.17+.02*sin(i*2.7),Z1-z)
		mass(X0-.045,X0-.015,.02,1.16,z,z+w-.006,DARK_BOARD[(i*5+i/3)%4])
		z += w
		i += 1
	var x := X0
	while x<X1-.02:
		var w := minf(.17+.02*sin(i*2.7),X1-x)
		mass(x,x+w-.006,.02,1.16,Z1+.015,Z1+.045,DARK_BOARD[(i*5+i/3)%4])
		x += w
		i += 1
	for y: float in [1.20,2.20]:
		mass(X0-.06,X1+.06,y-.05,y+.05,Z0,Z1+.06,POST)
	for k in 4:
		mass(X0-.055,X0+.05,0.,EAVE,lerpf(Z0,Z1,k/3.)-.055,lerpf(Z0,Z1,k/3.)+.055,POST)
		mass(lerpf(X0,X1,k/3.)-.055,lerpf(X0,X1,k/3.)+.055,0.,EAVE,Z1-.05,Z1+.055,POST)
	south_glass(X0-.05,Z0+.35,Z0+2.4,1.28,2.12,4)
	south_glass(X0-.05,Z1-2.0,Z1-.5,1.28,2.12,3)
	# 마당 끝의 석등과 둥근 나무
	var lamp := home*Vector3(.62,.0,-9.4)
	for q: Array in [[0.,.18,.20],[.16,.075,.62],[.76,.17,.10],[.86,.12,.22],[1.08,.23,.09],[1.17,.09,.10]]:
		gear.pipe([lamp+Vector3.UP*float(q[0]),lamp+Vector3.UP*(float(q[0])+float(q[2]))],q[1],"8f8b80",false,8)
	for k in 3:
		var bush := home*Vector3(.55,.42,-3.3-1.5*k)
		leaf_mass(bush,Vector3(.42,.42,.55),190,HEDGE,.14,.26)

## 갈림길 난간 바로 밑으로 보이는 낮은 부엌채 지붕
func kitchen_roof() -> void:
	const X0 := 7.9
	const X1 := 11.9
	const Z0 := -7.2
	const Z1 := -1.6
	const EAVE := 1.78
	mass(X0,X1,-.3,EAVE+.05,Z0,Z1,OCHRE)
	for z: float in [Z0,Z1]:
		gable(X0,X1,EAVE,EAVE+.86,z+(.005 if z==Z1 else -.005),z-(Z0+Z1)*.5,OCHRE)
	tile_roof(X0,X1,Z0,Z1,EAVE,EAVE+.86,.42,"ShadeKitchenTiles")
	# 연통과 텔레비전 안테나
	gear.pipe([home*Vector3(9.2,2.3,-5.7),home*Vector3(9.2,3.35,-5.7)],.07,"8a8f90",false)
	gear.pipe([home*Vector3(9.2,3.35,-5.7),home*Vector3(9.2,3.42,-5.7)],.12,"7b8081",false)
	var mast := home*Vector3(5.4,3.55,-5.2)
	gear.pipe([mast,mast+Vector3.UP*1.9],.014,"a2a6a6",false,6)
	for k in 7:
		var p := mast+Vector3.UP*1.75+home.basis.x*(k*.13-.4)
		gear.pipe([p-home.basis.z*.24,p+home.basis.z*.24],.004,"b4b8b8",false,5)
	gear.pipe([mast+Vector3.UP*1.75-home.basis.x*.45,mast+Vector3.UP*1.75+home.basis.x*.45],.007,"b4b8b8",false,5)

## 텃밭 안쪽의 갈색 헛간. 회벽에 골함석 지붕을 얹었고 박공이 바다 쪽을 본다.
func garden_hut() -> void:
	const W := 3.8
	const D := 3.1
	const EAVE := 17.45
	const RIDGE := 18.72
	const BASE := 13.6
	const BROWN := "s#42382f"
	home = Transform3D(Basis(Vector3.UP,.05),Vector3(.25,0,-73.25-D))
	mass(0.,W,BASE,EAVE,.0,D,BROWN)
	for z: float in [0.,D]:
		gable(0.,W,EAVE,RIDGE,z,-1. if z==0. else 1.,BROWN)
	# 벽 중간의 이음 널과 모서리 널
	mass(-.02,W+.02,16.62,16.68,D,D+.025,"w#362b24")
	for x: float in [0.,W]:
		mass(x-.05,x+.05,BASE,EAVE,D-.03,D+.03,"w#3d312a")
	mass(W,W+.03,16.45,17.15,.7,2.1,"8a7a5c")
	for k in 4:
		mass(W+.02,W+.05,16.42,17.18,.7+k*.467-.025,.7+k*.467+.025,"cfc9bb")
	# 골함석 지붕과 붉은 박공널
	for s: float in [-1.,1.]:
		var fall := Vector3(s*(W*.5+.28),-(RIDGE-EAVE)*(1.+.28/(W*.5)),0.)
		var down := home.basis*fall.normalized()
		var along := home.basis.z*(-s)
		var out := along.cross(-down)
		var corner := home*(Vector3(W*.5,RIDGE+.08,D*.5+s*(D*.5+.32))+fall)
		ribbed(Transform3D(Basis(along,-down,out),corner),PackedVector2Array([Vector2(0,0),Vector2(D+.64,0),Vector2(D+.64,fall.length()),Vector2(0,fall.length())]),[0.],
			ribbed_skin("5d5a58",.076,.7,.2,1.,.5),func(_x: float,_r: int) -> float: return .22,"ShadeHutTin")
		for z: float in [-.30,D+.30]:
			span(home*Vector3(W*.5,RIDGE+.03,z),home*(Vector3(W*.5,RIDGE+.03,z)+fall),.05,.20,"w#54392f")
		span(home*(Vector3(W*.5,RIDGE-.02,-.3)+fall),home*(Vector3(W*.5,RIDGE-.02,D+.3)+fall),.06,.12,"w#54392f")
	gear.pipe([home*Vector3(W*.5,RIDGE+.12,-.32),home*Vector3(W*.5,RIDGE+.12,D+.32)],.07,"6b6662",false)

## 비탈길 아래 서쪽의 낮은 기와집(옛 B2252 자리). 용마루가 눈높이쯤이라 N302에서 바다 쪽 하늘이 트인다.
## 사진의 집은 길에 더 붙고 바다 쪽으로 더 길다. 지금 돌계단과 옆집 자리에 맞춰 옛 집터 안에 세웠다.
func low_house() -> void:
	const W := 6.9
	const L := 11.1
	const EAVE := 2.62
	const RIDGE := 4.35
	const TAN := "s#a9764c"
	const CREAM := "s#b7a98c"
	# x는 길 쪽, z는 바다 쪽이다. 원점은 북서쪽 모서리의 마당 높이다.
	home = Transform3D(Basis(Vector3(.866,0,.5),Vector3.UP,Vector3(-.5,0,.866)),Vector3(-7.5,13.95,-77.2))*Transform3D(Basis.IDENTITY,Vector3(.25,0,.2))
	mass(0.,W,-.6,.22,0.,L,"s#8b867b")
	mass(.02,W-.02,.2,EAVE+.05,.02,L-.02,CREAM)
	for z: float in [0.,L]:
		gable(0.,W,EAVE,RIDGE,z,-1. if z==0. else 1.,TAN)
	tile_roof(0.,W,0.,L,EAVE,RIDGE,.72,"ShadeLowTiles")
	# 바다 쪽 끝은 누런 흙벽, 기둥과 중방이 드러난다.
	mass(.0,W,.22,EAVE+.04,L-.02,L+.01,TAN)
	for y: float in [.28,1.75,EAVE-.02]:
		mass(-.02,W+.02,y-.05,y+.05,L-.01,L+.045,POST)
	for k in 5:
		mass(lerpf(0.,W,k/4.)-.055,lerpf(0.,W,k/4.)+.055,.2,EAVE,L-.03,L+.05,POST)
	mass(W*.5-.05,W*.5+.05,EAVE,RIDGE-.12,L-.01,L+.04,POST)
	mass(W*.25-.02,W*.75+.02,3.36,3.46,L-.01,L+.04,POST)
	# 길 쪽은 널벽과 미닫이 유리문이 이어진다. 처마 그늘이라 어둡다.
	mass(W-.02,W+.015,.22,EAVE,.0,L,DARK_BOARD[1])
	for k in 7:
		var z := lerpf(0.,L,k/6.)
		mass(W-.01,W+.06,.2,EAVE,z-.06,z+.06,POST)
	for k in 6:
		var z0 := lerpf(0.,L,k/6.)+.06
		var z1 := lerpf(0.,L,(k+1)/6.)-.06
		if k==3:
			for n in 9:
				var z := lerpf(z0,z1,(n+.5)/9.)
				mass(W+.01,W+.032,.25,2.18,z-.088,z+.088,DARK_BOARD[n%4])
			continue
		mass(W+.012,W+.02,.62,2.14,z0,z1,"38464c")
		mass(W+.018,W+.024,.62,1.12,z0,z1,"a7aca6")
		for y: float in [.26,.60,1.12,2.16]:
			mass(W+.015,W+.055,y-.025,y+.025,z0,z1,POST)
		for n in 5:
			var z := lerpf(z0,z1,n/4.)
			mass(W+.015,W+.05,.24,2.16,z-.02,z+.02,POST)
	# 북쪽 위 골목 쪽은 현관과 부엌 창
	south_glass(-.01,1.75,3.05,.24,2.05,2,.5)
	mass(-.70,.0,2.14,2.19,1.5,3.3,"5a4a3c")
	south_glass(-.01,5.4,7.0,1.05,1.95,4,.6)
	south_glass(-.01,8.6,10.0,1.05,1.95,2,.6)
	# 처마 물받이와 홈통
	for x: float in [-.80,W+.80]:
		gear.pipe([home*Vector3(x,2.24,-.4),home*Vector3(x,2.20,L+.4)],.05,"6f6a62",false)
	gear.pipe([home*Vector3(W+.80,2.20,L+.2),home*Vector3(W+.12,1.95,L-.1),home*Vector3(W+.12,.1,L-.1)],.034,"c9c5ba",false)
	rust_lean()

## 기와집 앞에 덧단, 녹슨 함석지붕. 바깥은 낮은 시멘트 담 위에 얹혔다.
func rust_lean() -> void:
	const X0 := 6.95
	const X1 := 9.35
	const Z0 := 1.6
	const Z1 := 10.6
	const HIGH := 2.02
	const LOW := 1.42
	var fall := Vector3(X1-X0,LOW-HIGH,0.)
	var down := (home.basis*fall).normalized()
	var along := -home.basis.z
	ribbed(Transform3D(Basis(along,-down,along.cross(-down)),home*(Vector3(X0,HIGH+.05,Z1)+fall)),
		PackedVector2Array([Vector2(0,0),Vector2(Z1-Z0,0),Vector2(Z1-Z0,fall.length()),Vector2(0,fall.length())]),[0.,fall.length()*.52],
		ribbed_skin("4a2f26",.30,.85,.1,1.,.9),func(_x: float,_r: int) -> float: return .28,"ShadeLeanTin",[],.30,.012)
	span(home*Vector3(X1,LOW-.02,Z0),home*Vector3(X1,LOW-.02,Z1),.06,.10,"w#54392f")
	# 바닥은 비탈이라 담을 깊게 묻는다.
	mass(X1-.24,X1-.06,-2.4,LOW-.06,Z0,Z1,"s#8f897c")
	for z: float in [Z0+.09,Z1-.09]:
		mass(X0-.1,X1-.06,-2.4,LOW-.06,z-.09,z+.09,"s#8f897c")

## 흰 관 난간과, 집 쪽의 낮은 시멘트 턱. 턱은 사진처럼 위 끝에서 짧은 기둥으로 끝난다.
func stair_edges() -> void:
	for side: PackedVector3Array in hill_sides:
		var line: Array = Array(side)
		var plan := []
		var tops := []
		var lows := []
		# 흰 난간은 폭이 좁은 턱 위에, 집 쪽 턱은 무릎 높이까지 올린다.
		var white := side.size()<12
		for p: Vector3 in line:
			plan.append(Vector2(p.x,-p.z))
			tops.append(p.y+(.09 if white else .34))
			lows.append(p.y-.75)
		cast_strip(plan,tops,lows,.16 if white else .20,"ShadeKerb",.34,.5,not white)
		if white:
			triple_rail(line)
		else:
			var end: Vector3 = line[-1]
			var way := (line[-1]-line[-2] as Vector3)*Vector3(1,0,1)
			piece(end+Vector3.UP*.12,Vector3(.26,1.2,.26),"s#77726a",Basis(Vector3.UP,atan2(way.x,way.z)))
