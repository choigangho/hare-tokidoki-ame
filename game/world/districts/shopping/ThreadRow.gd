extends "res://world/buildings/RooftopHome.gd"
## LN065. B2094의 남쪽 벽을 따라 가게 앞 외랑과 아래 골목이 양 끝 계단에서 만난다.
const BASE := Vector3(308.52,32.,-283.52)
const TOP := .855
const FRONT := 1.63
const RUN := .298
const WALK := "96979b"
const LANE := "858584"
const IRON := "486361"
const LIP := "655f53"
const LEFT := -.06
const RIGHT := 12.88
const HALF := .754
# 아래 길의 시작점, 높이, 바깥쪽 가장자리
const ROAD := [
	[-1.94,.016,4.67],[1.19,-.133,4.67],[1.51,-.282,4.67],
	[1.83,-.431,4.67],[2.16,-.431,3.55],[2.61,-.431,3.18],
	[7.12,-.28,3.18],[7.46,-.129,3.18],[7.8,.022,3.18],
	[8.14,.173,3.18],[10.18,.173,3.52],[10.72,.173,4.05],[13.634,.173,4.05]]
var stone: Texture2D
var wall: Material
var guards: Array[PackedVector2Array] = []

func blocked(at: Vector2) -> bool:
	for path in guards:
		for i in range(1,path.size()):
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i]))<.275*.275:
				return true
	return false

func tie(points: Array) -> void:
	# 북쪽 순환길의 난간을 계단 옆으로 꺾어 아래 골목으로 들어가는 폭을 남긴다.
	var a := to_global(Vector3(-1.78,.016,3.584))
	var b := to_global(Vector3(LEFT-HALF+.064,.016,3.663))
	points[-1] = [a.x,-a.z,a.y]
	points.append([b.x,-b.z,b.y])

func part_material(tint: String) -> Material:
	if tint=="retaining" and wall:
		return wall
	if tint in [WALK,LANE]:
		var mat := super.part_material(tint) as StandardMaterial3D
		mat.albedo_texture = stone
		mat.albedo_color *= Color(1.38,1.38,1.38)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		return mat
	return super.part_material(tint)

func floor_at(at: Vector2,ground: float) -> float:
	var p := to_local(Vector3(at.x,BASE.y,at.y))
	if p.z<0. or p.x<ROAD[0][0] or p.x>RIGHT+HALF or p.z>4.67:
		return ground
	if p.x<LEFT-HALF:
		if p.z<3.4:
			return ground
		return BASE.y+.016 if p.z<4.36 else ground
	if (p.x<LEFT-HALF+.285 and p.z<3.67) or p.x>RIGHT+HALF-.285 or p.z<.36:
		return -INF
	var side := LEFT if p.x<6. else RIGHT
	var count := 6 if side==LEFT else 4
	var on_flight := absf(p.x-side)<HALF-.274
	var end := FRONT+RUN*count
	if p.z<FRONT:
		if p.z>FRONT-.32 and not on_flight:
			return -INF
		# 진열대와 화분 양끝에서 모서리를 따라 비켜 걸을 수 있게 한다.
		if p.z<.73:
			var glass := Vector2(maxf(0.,absf(p.x-5.57)-1.25),maxf(0.,p.z-.439))
			var planter := Vector2(maxf(0.,absf(p.x-9.73)-1.3),maxf(0.,p.z-.416))
			if minf(glass.length_squared(),planter.length_squared())<.272*.272:
				return -INF
		return BASE.y+TOP
	if p.z<end:
		if on_flight:
			var index := floori((p.z-FRONT)/RUN)
			return BASE.y+lerpf(TOP,.016 if count==6 else .173,float(index)/count)
		if absf(p.x-side)<HALF+.25 or p.z<FRONT+.27:
			return -INF
	elif p.z<end+.19 and absf(p.x-side)<HALF+.19 and not on_flight:
		return -INF
	for i in range(ROAD.size()-2,-1,-1):
		var part: Array = ROAD[i]
		if p.x>=part[0]:
			if p.z>float(part[2])-.285:
				return -INF
			return BASE.y+float(part[1])
	return ground

func rail(path: PackedVector3Array) -> void:
	var edge := PackedVector2Array()
	for point in path:
		var placed := to_global(point)
		edge.append(Vector2(placed.x,placed.z))
	guards.append(edge)
	var since := 0.
	for i in path.size():
		var p := path[i]
		if i>0:
			var a := path[i-1]
			since += a.distance_to(p)
			for h: float in [.38,.67,.93]:
				var r := .049 if h>.8 else .027
				span(a+Vector3.UP*h,p+Vector3.UP*h,r,r,IRON)
			span(a+Vector3.UP*.949,p+Vector3.UP*.949,.04,.016,"7a9389")
		var elbow := i>0 and i<path.size()-1 and path[i-1].direction_to(p).dot(p.direction_to(path[i+1]))<.57
		if i==0 or i==path.size()-1 or elbow or (since>1.09 and p.distance_to(path[-1])>.55):
			piece(p+Vector3.UP*.375,Vector3(.049,1.17,.05),IRON)
			var mounting := p
			if absf(p.x-7.52)<.001:
				mounting.y = -.129
			if absf(p.x-1.84)<.001:
				mounting.y = -.431
			piece(mounting+Vector3.UP*.031,Vector3(.097,.082,.097),FRAME)
			since = 0.

func flight(x: float,count: int,low: float) -> PackedVector3Array:
	var outer := PackedVector3Array()
	var inner := PackedVector3Array()
	var sign_x := -1. if x==LEFT else 1.
	for i in count+1:
		var d := FRONT+i*RUN
		var h := lerpf(TOP,low,float(i)/count)
		if i<count:
			piece(Vector3(x,h-1.16,d+RUN*.5),Vector3(2.*HALF,2.32,RUN),WALK)
			for gap: float in [.025,.051,.077]:
				piece(Vector3(x,h+.003,d+RUN-gap),Vector3(1.213,.003,.011),LIP)
		var foot := Vector3(x,h,d+RUN*.86)
		outer.append(foot+Vector3.RIGHT*sign_x*(HALF-.064))
		inner.append(foot-Vector3.RIGHT*sign_x*(HALF-.064))
	# 경사진 옆벽 하나로 계단 측면을 가린다. 기둥 밑은 옆벽 윗변 높이에 맞춘다.
	for run: PackedVector3Array in [outer,inner]:
		var a := run[0]
		var b := run[-1]
		span(a-Vector3.UP*.095,b-Vector3.UP*.095,.147,.393,"827e76")
		for i in run.size():
			run[i] += Vector3.UP*.092
	outer.insert(0,Vector3(outer[0].x,TOP,.15))
	outer.insert(0,Vector3(.012 if x==LEFT else 12.2,TOP,.15))
	rail(outer)
	inner.insert(0,Vector3(inner[0].x,TOP,FRONT-.062))
	return inner

func build_row(boards: Texture2D,cement: Texture2D,masonry: Material,beds: Array) -> void:
	wall = masonry
	timber = boards
	stone = cement
	var axis := Vector3(11.93,0,-2.33).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),BASE)
	piece(Vector3((LEFT+RIGHT)*.5,TOP-1.21,FRONT*.5),Vector3(RIGHT-LEFT+2.*HALF,2.42,FRONT),WALK)
	piece(Vector3(.942,-1.844,2.512),Vector3(.496,3.72,1.776),LANE)
	for i in range(ROAD.size()-1):
		var part: Array = ROAD[i]
		var x: float = part[0]
		var next: float = ROAD[i+1][0]
		var h: float = part[1]
		var end: float = part[2]
		var start := 3.4 if i==0 else FRONT-.012
		piece(Vector3((x+next)*.5,h-.103,(start+end)*.5),Vector3(next-x,.206,end-start),LANE)
		piece(Vector3((x+next)*.5,h-2.32,(start+end)*.5),Vector3(next-x,4.24,end-start-.022),"retaining")
	var west := flight(LEFT,6,.016)
	var east := flight(RIGHT,4,.173)
	west.reverse()
	for j in 9:
		west.append(Vector3(1.78+1.16*j,TOP,FRONT-.062))
	west.append_array(east)
	rail(west)
	rail(PackedVector3Array([Vector3(-1.92,.016,4.58),Vector3(LEFT,.016,4.58),
		Vector3(1.16,.016,4.58),Vector3(1.84,-.38,4.58),Vector3(2.06,-.431,4.36),
		Vector3(2.06,-.431,3.46),Vector3(2.52,-.431,3.09),
		Vector3(3.85,-.431,3.09),Vector3(5.22,-.431,3.09),Vector3(6.97,-.431,3.09),
		Vector3(7.52,-.2,3.09),Vector3(8.25,.173,3.09),Vector3(9.64,.173,3.09),
		Vector3(10.27,.173,3.09),Vector3(10.81,.173,3.43),
		Vector3(10.81,.173,3.96),Vector3(12.51,.173,3.96),Vector3(13.56,.173,3.96),
		Vector3(13.56,.173,3.11)]))
	bank(beds)
	haberdashery()
	tailor()
	morning_glories()
	lower_wall()
	finish_parts()
	finish_tubes(tubes)

func haberdashery() -> void:
	load_type()
	# 유리창 안쪽의 작은 실패와 두루마리 천. 비어 있는 칸도 둔다.
	piece(Vector3(5.52,2.034,.105),Vector3(2.45,1.59,.13),"352b26")
	var yarn := ["b55543","d98155","cba456","97894a","728b72","467577","466584","3f5068","825c64","af7670","c89c79","d7c9a0"]
	for j in 4:
		var y := 1.33+j*.194
		piece(Vector3(5.58,y,.245),Vector3(2.28,.027,.217),ASH)
		for i in 18:
			if (i+j*5)%17==0 or i==9:
				continue
			var x := 4.526+i*.123
			var color: String = yarn[(floori(i*2./3.)+j*3)%12]
			var h := .119+.027*sin(i*2.64+j)
			tube(tubes,Vector3(x,y+.022+h*.5,.254),.044,h,color)
			for end: float in [0.,h]:
				tube(tubes,Vector3(x,y+.021+end,.254),.05,.012,"c9ac7d")
			tube(tubes,Vector3(x,y+.027+h,.254),.012,.002,DARK)
	# 아래쪽에 색실을 두고 위쪽엔 세로로 말아 둔 천을 꽂는다.
	piece(Vector3(5.58,2.117,.24),Vector3(2.29,.037,.225),ASH)
	for i in 14:
		var x := 4.552+i*.159
		var h := .47+.124*cos(i*2.1)
		tube(tubes,Vector3(x,2.133+h*.5,.243),.073,h,yarn[(i+7)%12])
		tube(tubes,Vector3(x,2.21,.243),.074,.047,PAPER)
	for x: float in [4.386,5.634,6.765]:
		piece(Vector3(x,2.012,.344),Vector3(.053,1.64,.058),DARK)
	for y: float in [1.226,2.117,2.827]:
		piece(Vector3(5.573,y,.341),Vector3(2.42,.053,.065),DARK)
	piece(Vector3(5.574,1.198,.232),Vector3(2.5,.068,.412),ASH)
	piece(Vector3(5.574,1.048,.186),Vector3(2.363,.251,.134),DARK)
	piece(Vector3(5.574,1.061,.257),Vector3(1.55,.19,.02),"e0cf9e")
	letter("染 糸　と　針",Vector3(5.574,1.059,.271),.109,INK)
	# 4폭 남색 천. 천을 지지하는 처마와 가로대.
	hood(6.088,3.218,4.24,.712)
	for x: float in [4.18,7.98]:
		piece(Vector3(x,3.054,.569),Vector3(.034,.212,.032),FRAME)
	tube(tubes,Vector3(6.08,2.991,.569),.019,4.07,ASH,PI/2)
	for j in 4:
		var panel := MeshInstance3D.new()
		var cloth := QuadMesh.new()
		cloth.size = Vector2(.925,.61)
		cloth.subdivide_width = 23
		cloth.subdivide_depth = 7
		var dye := ShaderMaterial.new()
		dye.shader = preload("res://shaders/StitchedShade.gdshader")
		dye.set_shader_parameter("panel",float(j))
		dye.set_shader_parameter("breadth",.94)
		cloth.material = dye
		panel.mesh = cloth
		panel.position = Vector3(4.67+.94*j,2.689,.575)
		add_child(panel)
	# 2층 끝의 작은 돌출 간판은 계단을 올라올 때 옆에서 보인다.
	span(Vector3(4.016,3.488,.01),Vector3(4.016,3.488,.892),.047,.049,FRAME)
	for d: float in [.39,.761]:
		piece(Vector3(4.016,3.371,d),Vector3(.016,.23,.016),FRAME)
	piece(Vector3(4.016,2.991,.576),Vector3(.101,.643,.584),DARK)
	for side: float in [-1.,1.]:
		piece(Vector3(4.016+.055*side,2.991,.576),Vector3(.014,.584,.535),PAPER)
		letter("糸",Vector3(4.016+.065*side,3.038,.576),.294,INK,side*PI/2)
		letter("や ま す そ",Vector3(4.016+.065*side,2.815,.576),.058,"993f34",side*PI/2)

func lower_wall() -> void:
	# 집터의 흙이 드러나는 부분은 계단 끝에서 측구 턱으로 이어 준다.
	piece(Vector3(4.478,-.426,1.692),Vector3(5.302,.119,.163),"726b5f")
	# 하단의 돌쌓기와 줄눈은 안쪽 계단의 단차를 따라간다.
	piece(Vector3(6.414,.031,1.622),Vector3(11.417,1.344,.064),"retaining")
	# 통로 턱의 물끊기와 배수구. 높이가 달라지는 모서리에 이음매를 둔다.
	for j in 11:
		var x := .705+(j+.5)*1.037
		piece(Vector3(x,.801,1.653),Vector3(1.032,.096,.107),"827d71")
		piece(Vector3(x,.728,1.638),Vector3(1.033,.024,.051),LIP)
		if j==2 or j==5 or j==9:
			tube(tubes,Vector3(x,.449,1.653),.051,.082,FRAME,0.,PI/2)
			tube(tubes,Vector3(x,.449,1.696),.038,.004,"252421",0.,PI/2)
	for i in range(1,ROAD.size()-1):
		var h: float = ROAD[i][1]
		var prev: float = ROAD[i-1][1]
		if is_equal_approx(h,prev):
			continue
		var x: float = ROAD[i][0]
		var d := 3.155 if x<3. else 2.4
		for offset: float in [.031,.052,.073]:
			piece(Vector3(x+signf(h-prev)*offset,maxf(h,prev)+.003,d),Vector3(.01,.003,2.61 if x<3. else 1.21),LIP)

func tailor() -> void:
	var shutter := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.685,2.204)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/TailorShutter.gdshader")
	sheet.material = paint
	shutter.mesh = sheet
	shutter.position = Vector3(1.575,1.984,.086)
	add_child(shutter)
	letter("洋 裁　・　お 直 し",Vector3(1.575,1.159,.094),.135,"e2d4ac")
	for x: float in [.208,2.942]:
		piece(Vector3(x,1.984,.064),Vector3(.059,2.244,.092),"68675e")
	piece(Vector3(1.575,.906,.079),Vector3(2.682,.048,.073),FRAME)
	for x: float in [.93,2.22]:
		piece(Vector3(x,.999,.1),Vector3(.182,.035,.049),FRAME)

func morning_glories() -> void:
	var vine := HareGlory.new()
	add_child(vine)
	vine.leaves.rng.seed = 2094
	for x: float in [8.849,9.73,10.61]:
		piece(Vector3(x,.978,.236),Vector3(.803,.237,.321),"ac694b")
		piece(Vector3(x,1.094,.236),Vector3(.837,.057,.359),"bf855b")
		piece(Vector3(x,1.127,.236),Vector3(.79,.01,.299),"4c3825")
	for i in 13:
		var x := 8.532+i*.201
		span(Vector3(x,1.122,.284),Vector3(x,3.414,.422),.008,.008,"b69d74")
		vine.climb(Vector3(x,1.136,.284),1.41+.61*cos(i*.621)+.151*sin(i*2.47),-.062,i)
	for j in 5:
		piece(Vector3(9.734,1.38+.414*j,.301+.026*j),Vector3(2.452,.011,.012),ASH)
	vine.finish_vines()
	vine.finish_parts()
	wind_bell(Vector3(10.71,2.993,.817))

func bank(beds: Array) -> void:
	# 동쪽 계단 끝에서 숲으로 이어지는 비탈. 지면 높이는 반 미터마다 실제 흙면을 잰 값.
	var levels := [[.27,.30,.33,.35,.37,.40,.41],[.25,.29,.29,.29,.30,.25,.28],
		[.18,.21,.21,.15,.12,.08,.09],[.10,.10,0.,-.08,-.21,-.33,-.31],
		[-.11,-.18,-.29,-.49,-.67,-.81,-.85],[-.4,-.55,-.75,-.96,-1.26,-1.38,-1.47]]
	for j in levels.size():
		for i in 7:
			var seed_angle := (i*7+j*23)*2.39
			if sin(seed_angle)>.65:
				continue
			var at := to_global(Vector3(14.+i*.5+.067*sin(seed_angle),float(levels[j][i])-.08,
				.75+j*.5+.088*cos(seed_angle)))
			var flower := j>0 and i<5 and (j*3+i)%4==1
			beds.append(["ajisai" if flower else "sedge",at.x,at.y,at.z,.89+.25*sin(seed_angle),seed_angle])
