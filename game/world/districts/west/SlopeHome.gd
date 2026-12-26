extends "res://world/districts/station/CornerBank.gd"
## 해협 계단 위 좁은 비탈길의 회색 회벽 이층집(B2355). N267·N261·N255 는 길 쪽 벽, N271 은 서쪽 박공, N249 는 동쪽 박공을 본다.
## 구운 집은 지붕이 낮고 창이 달라 걷어 내고(strip) 사진대로 다시 짓는다. 바다 쪽 면은 사진에 없어 추정이다.
const WEST_LANE := Vector2(120.52,-83.86)
const EAST_LANE := Vector2(126.50,-90.19)
const WEST_SEA := Vector2(124.25,-80.47)
const EAST_SEA := Vector2(130.11,-86.66)
const FLOOR := 25.2
const EAVE := 32.95
const RIDGE := 34.0
const MORTAR := "smooth_8f979f"
const SLAB := "smooth_828a90"
const LINE := "625d5a"
const SILVER := "a3b0bc"
const SHEEN := "pane_6d7f88"
const SOFFIT := "80858a"
const TILE := "tile_53565b"
const LEAD := "8f9698"

func part_material(tint: String) -> Material:
	if tint.begins_with("tile_"):
		# 유약을 입힌 기와. 볕을 받으면 등줄기가 밝게 빛난다.
		var glaze := StandardMaterial3D.new()
		glaze.albedo_color = Color(tint.get_slice("_",1))
		glaze.roughness = .38
		glaze.metallic_specular = .6
		return glaze
	if tint in [SILVER,LEAD]:
		var metal := StandardMaterial3D.new()
		metal.albedo_color = Color(tint)
		metal.roughness = .42
		metal.metallic = .35
		return metal
	return super.part_material(tint)

## 구운 묶음에서 다시 짓는 집들의 세모만 뺀다. 처마까지 들도록 윤곽을 넓힌다. [윤곽, 남길 밑 높이, 넓힐 폭]
const AGAIN := [
	# 갈림길의 붉은 판벽 집(west/RedHome.gd)
	[[Vector2(105.54,-76.96),Vector2(96.7,-73.8),Vector2(94.79,-79.06),Vector2(95.14,-81.15),Vector2(97.23,-81.79),Vector2(98.2,-83.27),Vector2(102.5,-84.91)],31.1,.85],
	[[Vector2(120.52,-83.86),Vector2(126.50,-90.19),Vector2(130.11,-86.66),Vector2(124.25,-80.47)],25.35,.85],
	[[Vector2(121.43,-91.24),Vector2(116.07,-85.17),Vector2(109.09,-91.60),Vector2(114.46,-97.31)],29.0,.85],
	[[Vector2(127.28,-97.93),Vector2(121.43,-91.24),Vector2(114.46,-97.31),Vector2(118.49,-101.89),Vector2(118.98,-101.40),Vector2(120.81,-103.51)],29.0,.8],
	[[Vector2(144.33,-106.94),Vector2(136.95,-104.65),Vector2(130.95,-100.54),Vector2(128.46,-103.22),Vector2(138.58,-114.12)],26.9,.75],
	# 이웃(B2363)과 맞닿은 동쪽 면은 넓히지 않도록 넓힌 윤곽을 바로 적는다.
	[[Vector2(148.75,-102.30),Vector2(158.60,-109.17),Vector2(154.71,-115.64),Vector2(153.60,-116.70),Vector2(145.0,-109.0)],22.93,.01],
	[[Vector2(149.38,-94.01),Vector2(159.35,-99.84),Vector2(157.05,-103.93),Vector2(147.05,-98.16)],22.95,.15],
	# 염색집의 동쪽 벽 한 면만(west/MortarHome.gd)
	[[Vector2(138.52,-100.20),Vector2(142.90,-95.42),Vector2(143.40,-95.88),Vector2(139.02,-100.66)],20.4,.01],
	[[Vector2(143.33,-95.60),Vector2(140.50,-93.03),Vector2(140.05,-93.55),Vector2(142.75,-96.0)],20.4,.01],
	[[Vector2(140.25,-93.60),Vector2(141.30,-92.55),Vector2(141.70,-92.70),Vector2(140.80,-93.75)],20.4,.01]]
## 붉은 타일집과 돌계단 사이의 구운 옛 담. 석축(BayLane.west_bank)이 그 자리에 선다.
const OLD_BANK := [Vector2(113.79,-81.67),Vector2(115.45,-81.65),Vector2(114.60,-82.66),Vector2(111.32,-85.40),Vector2(111.02,-85.35)]

## 옛 3층집(B2352) 대문 앞의 구운 세 단과 참. 지금은 블록담 모퉁이가 막는다.
const OLD_PORCH := [Vector2(115.5,-83.75),Vector2(115.80,-83.05),Vector2(116.12,-82.55),Vector2(116.7,-82.5),Vector2(117.45,-83.45),Vector2(117.35,-85.6),Vector2(115.4,-85.4)]

static func strip_porch(src: Mesh) -> Mesh:
	return without(src,PackedVector2Array(OLD_PORCH),29.24,.02)

static func strip_bank(src: Mesh,low: float) -> Mesh:
	return without(src,PackedVector2Array(OLD_BANK),low,.01)

static func strip(src: Mesh) -> Mesh:
	var result := src
	for home: Array in AGAIN:
		result = without(result,PackedVector2Array(home[0]),home[1],home[2])
	return result

static func without(src: Mesh,ring: PackedVector2Array,low: float,grow: float) -> Mesh:
	if Geometry2D.is_polygon_clockwise(ring):
		ring.reverse()
	var wide: PackedVector2Array = Geometry2D.offset_polygon(ring,grow,Geometry2D.JOIN_MITER)[0]
	var area := AABB(Vector3(wide[0].x,low,wide[0].y),Vector3(0,16,0))
	for p in wide:
		area = area.expand(Vector3(p.x,low,p.y))
	if src.get_surface_count()==0 or not area.intersects(src.get_aabb()):
		return src
	var result := ArrayMesh.new()
	for i in src.get_surface_count():
		var arrays := src.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(points.size()))
		var rest := PackedInt32Array()
		for j in range(0,order.size(),3):
			var c := (points[order[j]]+points[order[j+1]]+points[order[j+2]])/3.
			if c.y>low and Geometry2D.is_point_in_polygon(Vector2(c.x,c.z),wide):
				continue
			rest.append(order[j])
			rest.append(order[j+1])
			rest.append(order[j+2])
		if rest.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = rest
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func build(concrete: Texture2D) -> void:
	grain = concrete
	name = "SlopeHome"
	lane_wall()
	west_gable()
	east_gable()
	sea_wall()
	tiles()
	finish_parts()
	finish_tubes(pipes,14)

## 두 짝 미닫이 창. 알루미늄 틀이 벽 밖으로 조금 나온다.
func sash(hole: Rect2,milky := true) -> void:
	var x0 := hole.position.x
	var x1 := hole.end.x
	var y0 := hole.position.y
	var y1 := hole.end.y
	var mid := (x0+x1)*.5
	block(x0,x1,y0,y1,-.12,-.08,SHEEN if milky else "pane_39434a")
	for x: float in [x0+.02,x1-.02]:
		block(x-.02,x+.02,y0,y1,-.12,.02,SILVER)
	for y: float in [y0+.02,y1-.02]:
		block(x0,x1,y-.02,y+.02,-.12,.02,SILVER)
	block(mid-.022,mid+.022,y0,y1,-.08,-.02,SILVER)
	block(x0-.03,x1+.03,y0-.035,y0,-.05,.06,SILVER)

func groove(x0: float,x1: float,y0: float,y1: float) -> void:
	block(x0,x1,y0,y1,-.002,.0025,LINE)

func lane_wall() -> void:
	stand(EAST_LANE,WEST_LANE)
	var l := EAST_LANE.distance_to(WEST_LANE)
	var pane := Rect2(3.02,31.12,1.76,1.16)
	var vent := Rect2(2.18,29.70,.24,.30)
	wall(.0,l,FLOOR,EAVE,-.22,.0,[pane,vent],MORTAR)
	sash(pane)
	block(vent.position.x,vent.end.x,vent.position.y,vent.end.y,-.14,-.10,"242324")
	for i in 3:
		block(vent.position.x,vent.end.x,29.76+.08*i,29.775+.08*i,-.10,-.02,"3b3633")
	block(vent.position.x-.05,vent.end.x+.05,30.0,30.03,-.02,.15,SOFFIT)
	# 미장을 나눈 가는 줄눈
	groove(.0,vent.position.x,30.118,30.124)
	groove(vent.end.x,l,30.118,30.124)
	for x: float in [1.05,1.95,4.80,6.33]:
		groove(x,x+.006,29.62,31.08 if absf(x-4.8)<.1 else EAVE-.1)
	# 창고 창을 덮은 비스듬한 시멘트 차양과 그 옆의 낮은 턱
	var tilt := home.basis*Basis(Vector3.RIGHT,.36)
	for i in 5:
		piece(home*Vector3(.95+.79*i,29.50,.20),Vector3(.782,.05,.46),SLAB,tilt)
	block(.55,4.51,29.36,29.41,.36,.42,"6c6866")
	block(4.51,l,29.43,29.52,-.02,.17,SLAB)
	for i in 5:
		groove(4.51+.84*i,4.516+.84*i,29.43,29.522)
	# 차양 밑에 걸린 대발
	for blind: Array in [[.85,1.72],[2.75,3.45],[3.55,4.40]]:
		var x0: float = blind[0]
		var x1: float = blind[1]
		block(x0,x1,28.62,29.40,.02,.035,"8a6a3c")
		for i in 26:
			block(x0,x1,28.63+.03*i,28.645+.03*i,.035,.042,"a07c48")
		for t: float in [.2,.8]:
			block(lerpf(x0,x1,t)-.006,lerpf(x0,x1,t)+.006,28.62,29.40,.042,.046,"5b4630")
	# 턱 밑의 쇠살
	block(6.85,8.55,28.55,29.42,-.02,.004,"33363a")
	for y: float in [28.66,29.34]:
		block(6.85,8.55,y-.018,y+.018,.06,.10,LEAD)
	for i in 18:
		block(6.88+.096*i,6.90+.096*i,28.60,29.40,.055,.105,LEAD)
	# 목욕탕 굴뚝 대신 벽에서 나온 흰 배기관. 아래쪽에 녹이 번진다.
	var x := 5.03
	tube(pipes,home*Vector3(x,30.36,.16),.052,1.86,"a9b2ba")
	tube(pipes,home*Vector3(x,29.36,.16),.053,.22,"7a4a2c")
	tube(pipes,home*Vector3(x,28.98,.16),.052,.56,"a9b2ba")
	for y: float in [29.92,30.62]:
		tube(pipes,home*Vector3(x,y,.16),.057,.05,"a3a29c")
	disc(Vector3(x-.03,31.33,.03),.165,.05,"2b2a29")
	disc(Vector3(x-.03,31.33,.07),.135,.07,"b5b1a4")
	disc(Vector3(x-.02,31.31,.13),.058,.14,"b9a98c")
	block(4.60,4.72,29.72,29.84,.0,.07,"a7a59e")
	span(home*Vector3(4.72,29.74,.05),home*Vector3(5.55,29.70,.05),.022,.022,"6f3e27")
	# 처마 밑으로 늘어진 인입선
	var line := [Vector3(2.45,29.98,.03),Vector3(3.6,30.24,.03),Vector3(4.6,30.68,.04),Vector3(5.75,30.99,.04),Vector3(7.1,31.16,.04),Vector3(8.6,31.44,.04)]
	for i in line.size()-1:
		span(home*line[i],home*line[i+1],.011,.011,"35312f")
	# 동쪽 모서리의 가스 계량기
	block(.18,.42,28.75,29.05,.03,.17,"b4b6b3")
	for u: float in [.20,.40]:
		tube(pipes,home*Vector3(u,29.13,.10),.017,.18,"66696a")

## 벽에 바로 붙은 둥근 판
func disc(at: Vector3,r: float,h: float,tint: String) -> void:
	if not pipes.has(tint):
		pipes[tint] = []
	pipes[tint].append(Transform3D(home.basis*Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(r,h,r)),home*at))

## 박공 벽. 삼각형 부분은 얇은 켜를 겹쳐 채운다.
func gable(l: float,holes: Array) -> void:
	wall(.0,l,FLOOR,EAVE,-.22,.0,holes,MORTAR)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(home.basis.z)
	for p: Vector3 in [Vector3(0,EAVE,0),Vector3(l*.5,RIDGE,0),Vector3(l,EAVE,0)]:
		tool.add_vertex(home*p)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var skin := (part_material(MORTAR) as ShaderMaterial)
	node.material_override = skin
	add_child(node)
	# 박공널과 도리 머리
	for side: float in [-1.,1.]:
		var low := Vector3(l*.5+side*(l*.5+.48),EAVE-.23,.42)
		var top := Vector3(l*.5,RIDGE-.02,.42)
		span(home*low,home*top,.045,.17,"8d9298")
		for t: float in [.12,.52]:
			var p := low.lerp(top,t)
			block(p.x-.055,p.x+.055,p.y-.16,p.y-.02,-.02,.44,SOFFIT)
	block(l*.5-.06,l*.5+.06,RIDGE-.24,RIDGE-.10,-.02,.44,SOFFIT)
	# 붉은 바람구멍 넷
	for i in 4:
		block(l*.5-.18+.18*(i%2),l*.5-.03+.18*(i%2),32.98+.17*(i/2),33.12+.17*(i/2),-.01,.015,"7b4636")

func west_gable() -> void:
	stand(WEST_LANE,WEST_SEA)
	var l := WEST_LANE.distance_to(WEST_SEA)
	var pane := Rect2(2.45,30.75,1.55,1.30)
	gable(l,[pane])
	sash(pane)
	block(2.20,4.25,32.28,32.33,-.02,.38,SOFFIT)
	block(2.20,4.25,32.20,32.28,.34,.38,"6c5a4c")
	# 창 앞의 낮은 난간
	for y: float in [30.72,31.16]:
		block(2.42,4.03,y,y+.025,.16,.19,LEAD)
	for i in 15:
		block(2.43+.111*i,2.447+.111*i,30.72,31.16,.165,.185,LEAD)
	groove(.0,l,30.118,30.124)
	groove(.0,l,32.40,32.406)
	block(.45,.95,29.84,29.87,-.02,.14,SOFFIT)
	block(.52,.88,29.70,29.82,-.01,.01,"2a2827")
	# 실외기와 받침, 테이프로 감은 관
	for u: float in [.52,1.12]:
		span(home*Vector3(u,28.86,.02),home*Vector3(u,28.86,.46),.035,.035,"8a5f48")
	block(.36,1.30,28.87,28.90,.05,.44,"a08c80")
	var gear := HareStreetProps.new()
	add_child(gear)
	gear.put("ac_round",Transform3D(home.basis,home*Vector3(.83,28.90,.08)),"cfccc2")
	gear.finish()
	span(home*Vector3(1.25,29.20,.10),home*Vector3(1.95,29.42,.03),.05,.05,"bdb8ad")
	block(2.10,2.42,28.35,28.80,.0,.15,"aeb2b2")
	for u: float in [2.17,2.27,2.35]:
		tube(pipes,home*Vector3(u,28.05,.07),.018,.62,"5f6162")
	block(-.02,l+.02,FLOOR,25.95,-.01,.03,"7d5145")
	# 모서리의 배관
	tube(pipes,home*Vector3(.12,30.6,.06),.028,4.5,"8b8986")

func east_gable() -> void:
	stand(EAST_SEA,EAST_LANE)
	var l := EAST_SEA.distance_to(EAST_LANE)
	var pane := Rect2(1.70,30.33,1.45,1.50)
	var low := Rect2(3.75,28.35,.85,.62)
	gable(l,[pane,low])
	sash(pane,false)
	sash(low)
	groove(.0,l,30.118,30.124)
	# 녹슨 쇠틀 발코니와 누런 골판 차양
	const RUST := "77604c"
	block(.25,3.95,30.14,30.20,.0,.85,"8f8b85")
	for x: float in [.27,3.93]:
		for z: float in [.83]:
			block(x-.02,x+.02,30.15,32.42,z-.02,z+.02,RUST)
		block(x-.015,x+.015,31.05,31.08,.0,.84,RUST)
	block(.25,3.95,31.05,31.09,.81,.85,RUST)
	block(.25,3.95,30.28,30.31,.81,.85,RUST)
	for i in 25:
		block(.40+.142*i,.414+.142*i,30.20,31.06,.822,.838,RUST)
	var lean := home.basis*Basis(Vector3.RIGHT,.24)
	for i in 27:
		piece(home*Vector3(.18+.145*i,32.53,.47),Vector3(.10,.018,1.05),"b08a45",lean)
		piece(home*Vector3(.25+.145*i,32.517,.47),Vector3(.05,.018,1.05),"97743a",lean)
	block(.15,4.05,32.38,32.42,.80,.84,RUST)

func sea_wall() -> void:
	stand(WEST_SEA,EAST_SEA)
	var l := WEST_SEA.distance_to(EAST_SEA)
	var holes := []
	for x: float in [1.0,4.0,6.4]:
		holes.append(Rect2(x,30.75,1.55,1.30))
		holes.append(Rect2(x,27.55,1.55,1.30))
	wall(.0,l,FLOOR,EAVE,-.22,.0,holes,MORTAR)
	for hole: Rect2 in holes:
		sash(hole)
	groove(.0,l,30.118,30.124)

## 처마를 내민 두 물매의 기와지붕. 골마다 둥근 기와를 얹고 가로로 턱을 낸다.
func tiles() -> void:
	pitched([[EAST_LANE,WEST_LANE],[WEST_SEA,EAST_SEA]],2.522,EAVE,RIDGE,TILE)

func pitched(sides: Array,half: float,eave: float,ridge: float,skin: String,drip := TILE,under := SOFFIT) -> void:
	const OUT := .52
	for side: Array in sides:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		stand(a,b)
		var l := a.distance_to(b)
		var fall := (ridge-eave)/half
		var tilt := atan(fall)
		var run := (half+OUT)/cos(tilt)
		var slope := home.basis*Basis(Vector3.RIGHT,tilt)
		var middle := Vector3(l*.5,ridge-fall*(half+OUT)*.5,OUT-(half+OUT)*.5)
		piece(home*(middle+Vector3(0,-.03,0)),Vector3(l+.92,.05,run),under,slope)
		piece(home*(middle+Vector3(0,.03,0)),Vector3(l+.96,.05,run+.04),skin,slope)
		var lines := roundi(run/.25)
		for i in lines:
			var t := (i+.5)/lines
			var p := Vector3(l*.5,ridge-fall*(half+OUT)*t+.066,-half+(half+OUT)*t)
			piece(home*p,Vector3(l+.96,.022,run/lines*1.03),skin,home.basis*Basis(Vector3.RIGHT,tilt-.07))
		var count := roundi((l+.88)/.27)+1
		for i in count:
			var x := -.44+(l+.88)*i/(count-1)
			var p := Vector3(x,middle.y+.075,middle.z)
			if not pipes.has(skin):
				pipes[skin] = []
			pipes[skin].append(Transform3D(slope*Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(.052,run+.05,.045)),home*p))
		# 처마 홈통
		var gutter := Vector3(l*.5,eave-fall*OUT-.03,OUT+.07)
		if not pipes.has(drip):
			pipes[drip] = []
		pipes[drip].append(Transform3D(home.basis*Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(.055,l+.9,.055)),home*gutter))
	stand(sides[0][0],sides[0][1])
	var long: float = sides[0][0].distance_to(sides[0][1])
	block(-.46,long+.46,ridge+.02,ridge+.17,-half-.11,-half+.11,skin)
	pipes[skin].append(Transform3D(home.basis*Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(.09,long+.96,.08)),home*Vector3(long*.5,ridge+.19,-half)))
