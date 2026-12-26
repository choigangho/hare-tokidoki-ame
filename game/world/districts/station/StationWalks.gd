extends "res://world/buildings/Shop.gd"
## N339·N331·N320. 역 앞 큰길 양쪽 보도. 가게 쪽은 회색 판석과 노란 점자 띠, 연석 난간이고 선로 쪽은 옅은 판석과 낮은 담이다.
## 가게 쪽 자리는 아파트(TrackGarden)의 좌표로 잡는다: x 는 북동쪽, -z 는 차도 쪽.
const IRON := "25282b"
const GREY := "7b7f84"
const POSTS := [-7.6,-3.4,2.95,6.9,10.9,14.9,23.7,27.2]
# 선로 쪽 연석. 횡단보도 끝에서 정류장 앞까지(월드 x, z)
const RAIL_EDGE := [Vector2(185.1,-40.75),Vector2(184.35,-39.75),Vector2(183.62,-36.5),Vector2(182.75,-33.2),Vector2(181.7,-30.9)]
var garden: Node3D
var walker: Walk
var kerb := PackedVector2Array()
var cement: Texture2D
var soil: Material
var turf := []
var rods := {}
var spine := PackedVector2Array()
var reach := PackedFloat32Array()
var sides := PackedVector2Array()
# 이 스크립트가 보행 경계에 넣은 점의 수
var edge_count := 0
const Walk := preload("res://player/Walk.gd")
const StationEdge := preload("res://world/districts/station/StationEdge.gd")
const ShoreRow := preload("res://world/districts/harbor/ShoreRow.gd")
# 과자점 문 앞(ShoreRow 의 원점)
const BASE_FRONT := Vector2(183.795,-15.52)

var snug := false

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {
	"pane":["87939a"],
	"painted":["63472f","b4b8b7","dfe3e2","25282b","4a4d4e","a8958c","3f4243","8f9392","5c4c45","a9b4bd","b9bfc2","2f55a8","d8452f","d9772f","87a0a6","8fa087"],
	"plaster":["ccd0ce","d9d5c9"],
	"cement":["b9b5aa","5f6264","9b9a95","8b8b86","74716b","807d76"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	var skin := HareRowSkin.of(tint)
	return skin if skin else super.part_material(tint)

func build(foot: Walk,south: PackedVector3Array,rows: Array) -> void:
	name = "StationWalks"
	walker = foot
	garden = foot.track_garden
	if not garden or south.size()<2:
		return
	cement = garden.cement
	for p: Vector3 in south:
		var q := garden.to_local(p)
		kerb.append(Vector2(q.x,q.z))
	global_transform = garden.global_transform
	var before := walker.shop_edges.size()
	shop_side()
	rails()
	posts()
	walk_signals()
	white_house()
	rail_side()
	station_side(rows)
	corner_side()
	edge_count = walker.shop_edges.size()-before
	finish_parts()
	finish_tubes(rods,14)

## 연석 안쪽 면이 지나는 z
func kerb_at(x: float) -> float:
	for i in range(1,kerb.size()):
		var a := kerb[i-1]
		var b := kerb[i]
		if x>=minf(a.x,b.x) and x<=maxf(a.x,b.x) and absf(b.x-a.x)>.001:
			return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))+.10
	return NAN

func ground(p: Vector3) -> float:
	var w := to_global(p)
	var y := walker.height_at(Vector2(w.x,w.z))
	return y-global_position.y if is_finite(y) else NAN

# 둘레 한 뼘에서 가장 높은 땅. 구운 바닥의 모서리가 포장을 뚫고 나오는 자리에 쓴다.
func crest(p: Vector3) -> float:
	var y := ground(p)
	if is_finite(y):
		for step: Vector3 in [Vector3(.2,0,0),Vector3(-.2,0,0),Vector3(0,0,.25),Vector3(0,0,-.25)]:
			var near := ground(p+step)
			if is_finite(near) and near-y<.09:
				y = maxf(y,near)
	return y

func slab_skin(tint: String,size: Vector2,bumps := 0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/WalkSlab.gdshader")
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("slab",size)
	mat.set_shader_parameter("bumps",bumps)
	mat.set_shader_parameter("grime",cement)
	return mat

## 점의 줄마다 높이를 땅에서 읽어 얇은 면을 편다. rows 의 한 줄은 안쪽으로 늘어선 점이다.
func carpet(rows: Array,uvs: Array,lift: float,mat: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := []
	for row: Array in rows:
		var line := []
		for p: Vector3 in row:
			var y := crest(p) if snug else ground(p)
			line.append(Vector3(p.x,y+lift,p.z) if is_finite(y) else Vector3.INF)
		spots.append(line)
	for i in rows.size()-1:
		for k in rows[i].size()-1:
			var quad := [spots[i][k],spots[i+1][k],spots[i][k+1],spots[i+1][k+1]]
			var paint := [uvs[i][k],uvs[i+1][k],uvs[i][k+1],uvs[i+1][k+1]]
			if quad.any(func(p: Vector3) -> bool: return not p.is_finite()):
				continue
			var heights := quad.map(func(p: Vector3) -> float: return p.y)
			if heights.max()-heights.min()>.12:
				continue
			var order := [0,1,2,1,3,2]
			if (quad[1]-quad[0]).cross(quad[2]-quad[0]).y>0.:
				order = [0,2,1,1,2,3]
			for n: int in order:
				tool.set_uv(paint[n])
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 90.
	add_child(node)

func strip_of(from: float,to: float,near: Callable,far: Callable,cuts: int,lift: float,mat: Material) -> void:
	var rows := []
	var uvs := []
	var n := ceili((to-from)/.35)
	for i in n+1:
		var x := lerpf(from,to,float(i)/n)
		var a: float = near.call(x)
		var b: float = far.call(x)
		var row := []
		var paint := []
		for k in cuts+1:
			var z := lerpf(a,b,float(k)/cuts)
			row.append(Vector3(x,0,z))
			paint.append(Vector2(x,z-kerb_at(x)))
		rows.append(row)
		uvs.append(paint)
	carpet(rows,uvs,lift,mat)

func inner(x: float) -> float:
	# 가게 세 칸의 디딤 앞, 그리고 은행 옆 샛길 어귀(N303 H135)
	if x>41.45:
		return 2.4
	if x>27.4:
		return -3.96+(x-28.25)*.328
	if x>2.05:
		return -garden.fence_depth(clampf(x,2.25,18.81))-.10
	if x>.2:
		return -.95
	if x> -.9:
		return -2.08
	if x> -2.6:
		return -2.6
	if x> -7.7:
		return -.32
	# ShoreRow 의 가게 앞면을 따라간다.
	return minf(-.32,-.44+.1188*(-18.58-x))

# 처마 밖 햇빛을 받는 점형 판. 띠와 같은 색이면 허옇게 떠서 짙게 잡는다.
const PAD := "b8930a"

func shop_side() -> void:
	var from := minf(kerb[0].x,kerb[-1].x)+.1
	var to := 45.9
	strip_of(from,26.6,kerb_at,inner,9,.022,slab_skin(GREY,Vector2(.6,.6)))
	snug = true
	strip_of(26.6,to,kerb_at,inner,18,.028,slab_skin(GREY,Vector2(.6,.6)))
	snug = false
	# 길을 따라가는 선형 띠. 횡단보도 앞에는 점형 판이 있고 짧은 띠로 잇는다.
	var band := func(x: float) -> float: return kerb_at(x)+1.42
	strip_of(from,to,band,func(x: float) -> float: return kerb_at(x)+1.72,1,.036,slab_skin("d0a02c",Vector2(.3,.3),2))
	strip_of(-.6,2.5,func(x: float) -> float: return kerb_at(x)+.30,func(x: float) -> float: return kerb_at(x)+.90,2,.036,slab_skin(PAD,Vector2(.3,.3),1))
	strip_of(.75,1.35,func(x: float) -> float: return kerb_at(x)+.90,func(x: float) -> float: return kerb_at(x)+1.42,2,.036,slab_skin(PAD,Vector2(.3,.3),1))

## 양 끝이 둥글게 접힌 세 줄 난간. 보행 경계에도 넣는다.
func rail(points: PackedVector3Array) -> void:
	for i in points.size():
		var p := points[i]
		if i<points.size()-1:
			var q := points[i+1]
			for h: float in [.26,.52,.80]:
				span(p+Vector3.UP*h,q+Vector3.UP*h,.046 if h>.7 else .034,.046 if h>.7 else .034,IRON)
			var a := to_global(p)
			var b := to_global(q)
			walker.shop_edges.append(Vector2(a.x,a.z))
			walker.shop_edges.append(Vector2(b.x,b.z))
		tube(rods,p+Vector3.UP*.42,.036,.86,IRON)
		tube(rods,p+Vector3.UP*.02,.062,.05,IRON)
	for last: int in [0,points.size()-1]:
		var p := points[last]
		var out := (p-points[1 if last==0 else last-1]).normalized()
		var before := p+Vector3.UP*.80
		for k in range(1,9):
			var t := PI*k/8.
			var next := p+out*(.10+.13*sin(t))+Vector3.UP*(.53+.27*cos(t))
			span(before,next,.044,.044,IRON)
			before = next
		span(before,p+Vector3.UP*.26,.044,.044,IRON)

func rails() -> void:
	for run: Vector2 in [Vector2(30.2,40.3),Vector2(4.6,12.4),Vector2(-7.0,-1.9),Vector2(-14.6,-8.4),Vector2(-34.4,-22.2)]:
		var line := PackedVector3Array()
		var n := ceili((run.y-run.x)/1.95)
		for i in n+1:
			var x := lerpf(run.x,run.y,float(i)/n)
			var p := Vector3(x,0,kerb_at(x)+.16)
			p.y = ground(p)
			if is_finite(p.y) and is_finite(p.z):
				line.append(p)
		if line.size()>1:
			rail(line)

## 횡단보도 양쪽의 보행 신호. 흰 기둥에 두 칸 등과 파란 테 표지가 붙고, 가게 쪽에는 주황 나팔 스피커가 있다(N339 H135·H315).
func walk_signals() -> void:
	var near := Vector3(-1.35,0,kerb_at(-1.35)+.26)
	near.y = ground(near)
	if not is_finite(near.y):
		near.y = 0.
	walk_signal(near,Vector3.FORWARD,true)
	var far := to_local(Vector3(187.25,3.30,-43.85))
	walk_signal(far,Vector3.BACK,false)

func walk_signal(foot: Vector3,face: Vector3,speaker: bool) -> void:
	const COAT := "b9bfc2"
	# right 는 신호를 마주 보는 사람의 오른쪽이다.
	var right := Vector3.UP.cross(face)
	var axes := Basis(right,Vector3.UP,face)
	var turn := atan2(face.x,face.z)
	tube(rods,foot+Vector3.UP*1.22,.048,2.44,COAT)
	tube(rods,foot+Vector3.UP*.03,.085,.06,"8f9392")
	walker.lamp_posts.append(to_global(foot))
	var box := foot+Vector3.UP*2.86+face*.05
	piece(box,Vector3(.46,.90,.20),COAT,axes)
	for k in 2:
		var eye := box+Vector3.UP*(.215-.43*k)+face*.10
		for side: float in [-1.,1.]:
			piece(eye+right*.185*side+face*.05,Vector3(.03,.37,.10),COAT,axes)
			piece(eye+Vector3.UP*.185*side+face*.05,Vector3(.40,.03,.10),COAT,axes)
		piece(eye+face*.01,Vector3(.34,.34,.02),"4a4d4e" if k else "3f4243",axes)
		# 차도가 초록불이라 위 칸의 선 사람만 붉게 켜 둔다.
		var ink := "8f9392" if k else "d8452f"
		var at := eye+face*.024
		tube(rods,at+Vector3.UP*.105,.026,.052,ink)
		piece(at+Vector3.UP*.02,Vector3(.075,.11,.012),ink,axes)
		for side: float in [-1.,1.]:
			var spread := .055 if k else .02
			span(at+Vector3.UP*-.03+right*.018*side,at+Vector3.UP*-.135+right*spread*side,.026,.012,ink)
			span(at+Vector3.UP*.065+right*.045*side,at+Vector3.UP*-.03+right*(spread+.045)*side,.018,.012,ink)
	# 파란 테 표지
	var board := foot+Vector3.UP*2.86+right*.44+face*.14
	piece(board,Vector3(.34,.88,.02),"2f55a8",axes)
	piece(board+face*.008,Vector3(.30,.84,.02),"dfe3e2",axes)
	span(foot+Vector3.UP*2.7,board-face*.02-Vector3.UP*.16,.03,.03,COAT)
	for column in 2:
		var words: String = ["自転車","歩行者"][column]
		for k in 3:
			letter(words[k],board+right*(-.07+.14*column)+Vector3.UP*(.32-.145*k)+face*.022,.135,"2f55a8",turn)
	for k in 2:
		letter("専用"[k],board+Vector3.UP*(-.16-.145*k)+face*.022,.135,"2f55a8",turn)
	for node: Node in get_children().slice(-8):
		(node as Label3D).font = HareFonts.of(HareFonts.GOTHIC)
		(node as Label3D).outline_modulate = Color("2f55a8")
		(node as Label3D).outline_size = 5
	if speaker:
		var elbow := foot+Vector3.UP*2.36-right*.55
		span(foot+Vector3.UP*2.36,elbow,.035,.035,COAT)
		span(elbow,elbow+Vector3.UP*.62,.035,.035,COAT)
		for k in 6:
			var mouth := elbow+Vector3.UP*.66+face*(.03+.03*k)
			tube(rods,mouth,.03+.013*k,.032,"d9772f")
			rods["d9772f"][-1] = Transform3D(axes*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.03+.013*k,.032,.03+.013*k)),mouth)

## 지붕을 받치는 가는 쇠기둥. 연석에서 조금 들어온 줄에 서고, 위에서 가새와 가로보로 벽에 이어진다.
func posts() -> void:
	for x: float in POSTS:
		var z := maxf(-4.52,kerb_at(x)+.42)
		var p := Vector3(x,0,z)
		p.y = ground(p)
		if not is_finite(p.y):
			continue
		var top := 3.62
		tube(rods,Vector3(x,(p.y+top)*.5,z),.056,top-p.y,"a8958c")
		tube(rods,p+Vector3.UP*.03,.085,.06,"6f625b")
		# 밑동의 녹과 벗겨진 칠
		tube(rods,p+Vector3.UP*.13,.058,.2,"6b4a38")
		span(Vector3(x,3.02,z),Vector3(x,3.58,z+.95),.045,.045,"6a5850")
		walker.lamp_posts.append(to_global(p))
	# 횡단보도 옆 난간 끝의 높은 전주. 푸른빛 도는 아연 도금이고 가운데가 조금 휘었다.
	var foot := Vector3(4.25,0,kerb_at(4.25)+.20)
	foot.y = ground(foot)
	if is_finite(foot.y):
		var before := foot
		for i in range(1,19):
			var h := .5*i
			var next := foot+Vector3(.09*sin(h*.72),h,.03*sin(h*.5))
			var mid := (before+next)*.5
			var way := before.direction_to(next)
			tube(rods,mid,.066,before.distance_to(next)+.012,"a9b4bd",-atan2(way.x,way.y),asin(way.z))
			before = next
		tube(rods,foot+Vector3.UP*.04,.10,.08,"7f8a92")
		walker.lamp_posts.append(to_global(foot))
	# 밑면의 작은 트러스 보
	var x := -8.
	while x<18.4:
		for h: float in [3.30,3.56]:
			span(Vector3(x,h,-.45),Vector3(x,h,-4.55),.04,.04,"5c4c45")
		for k in 10:
			span(Vector3(x,3.30 if k%2 else 3.56,-.45-.41*k),Vector3(x,3.56 if k%2 else 3.30,-.86-.41*k),.022,.022,"5c4c45")
		x += 3.8

## 아파트 옆 골목 건너의 3층 회벽집. 1층은 셔터와 유리문이고 지붕에 낮은 쇠난간이 있다. 깊이는 빈터의 크기에 맞춘 추정이다.
func white_house() -> void:
	const L := -7.35
	const R := -2.95
	const TOP := 9.7
	var mid := (L+R)*.5
	piece(Vector3(mid,TOP*.5-.2,3.35),Vector3(R-L,TOP+.4,7.1),"ccd0ce")
	piece(Vector3(mid,TOP+.12,3.35),Vector3(R-L+.16,.2,7.26),"b4b8b7")
	piece(Vector3(mid,5.15,-.23),Vector3(R-L+.03,.05,.07),"9da2a1")
	for y: float in [5.35,7.95]:
		for x: float in [L+1.15,R-1.15]:
			if y<6.:
				piece(Vector3(x,y+.17,-.235),Vector3(1.62,.82,.09),"5b5d5c")
				piece(Vector3(x,y+.17,-.29),Vector3(1.52,.72,.03),"87939a")
			else:
				piece(Vector3(x,y,-.235),Vector3(1.66,1.36,.09),"dfe3e2")
				for side: float in [-.39,.39]:
					piece(Vector3(x+side,y,-.29),Vector3(.74,1.22,.03),"87939a")
				piece(Vector3(x,y,-.31),Vector3(.06,1.26,.04),"dfe3e2")
				piece(Vector3(x,y-.70,-.29),Vector3(1.74,.06,.17),"b4b8b7")
	# 옆벽 창과 물받이관, 실외기
	for y: float in [5.4,7.9]:
		piece(Vector3(R+.035,y,2.2),Vector3(.09,1.1,1.5),"8f9392")
		piece(Vector3(R+.075,y,2.2),Vector3(.03,1.0,1.4),"43505a")
	tube(rods,Vector3(R+.07,4.7,.12),.045,9.2,"b3b0a6")
	tube(rods,Vector3(L+.18,4.7,-.27),.045,9.2,"b3b0a6")
	for h: float in [1.2,3.1,6.2,8.6]:
		tube(rods,Vector3(L+.18,h,-.27),.056,.04,"8b8880")
	# 지붕 난간
	for run: Array in [[Vector3(L+.1,TOP+.2,-.1),Vector3(R-.1,TOP+.2,-.1)],[Vector3(R-.1,TOP+.2,-.1),Vector3(R-.1,TOP+.2,6.8)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		for h: float in [.35,.95]:
			span(a+Vector3.UP*h,b+Vector3.UP*h,.035,.035,"7c8488")
		var n := ceili(a.distance_to(b)/.24)
		for i in n+1:
			var p := a.lerp(b,float(i)/n)
			piece(p+Vector3.UP*.48,Vector3(.018,.95,.018),"7c8488")
	# 1층. 나무판을 두른 두 짝 셔터와 가운데 좁은 문, 위에 둥근 표가 있는 닫힌 가게(N348)
	piece(Vector3(mid,1.6,-.235),Vector3(R-L-.12,3.3,.09),"ccd0ce")
	var hut := mid-.18
	piece(Vector3(hut,1.72,-.27),Vector3(3.66,3.30,.07),"door_board")
	piece(Vector3(hut,2.98,-.32),Vector3(3.62,.66,.05),"63472f")
	for i in 14:
		piece(Vector3(hut-1.75+.269*i,2.98,-.348),Vector3(.012,.66,.012),"3f2618")
	for side: float in [-1.,1.]:
		piece(Vector3(hut+side*1.02,1.32,-.32),Vector3(1.40,2.56,.04),"slat_a79a80")
		piece(Vector3(hut+side*1.76,1.32,-.34),Vector3(.09,2.60,.09),"6a4326")
		piece(Vector3(hut+side*.29,1.32,-.34),Vector3(.07,2.60,.09),"3a332d")
	piece(Vector3(hut,1.32,-.32),Vector3(.52,2.56,.04),"26282a")
	for y: float in [1.95,1.55,.85]:
		piece(Vector3(hut,y,-.345),Vector3(.40,.27,.01),"cfcabb")
	tube(rods,Vector3(hut,3.0,-.36),.25,.04,"e6e1d3",0.,PI*.5)
	tube(rods,Vector3(hut,3.0,-.385),.205,.02,"4a3a2c",0.,PI*.5)
	tube(rods,Vector3(hut,3.0,-.40),.165,.02,"e6e1d3",0.,PI*.5)
	piece(Vector3(R-.24,1.55,-.33),Vector3(.26,.42,.14),"b7b4aa")
	piece(Vector3(R-.24,2.15,-.32),Vector3(.18,.26,.11),"8d8f8c")
	piece(Vector3(mid,.05,-.3),Vector3(R-L,.16,.22),"apron")
	for seg: Array in [[Vector3(L,0,-.3),Vector3(R,0,-.3)],[Vector3(R,0,-.3),Vector3(R,0,6.9)],[Vector3(L,0,6.9),Vector3(R,0,6.9)]]:
		for p: Vector3 in seg:
			var w := to_global(p)
			walker.shop_edges.append(Vector2(w.x,w.z))

## 선로 쪽 보도. 옅은 화강석 판이 정류장 앞까지 이어지고, 풀밭 쪽에는 회색 낮은 담과 까만 울타리가 선다.
func rail_side() -> void:
	for i in RAIL_EDGE.size()-1:
		for k in 8:
			spine.append((RAIL_EDGE[i] as Vector2).cubic_interpolate(RAIL_EDGE[i+1],RAIL_EDGE[maxi(0,i-1)],RAIL_EDGE[mini(i+2,RAIL_EDGE.size()-1)],k/8.))
	spine.append(RAIL_EDGE[-1])
	for i in spine.size():
		reach.append(reach[i-1]+spine[i].distance_to(spine[i-1]) if i else 0.)
		var way := (spine[mini(i+1,spine.size()-1)]-spine[maxi(i-1,0)]).normalized()
		sides.append(Vector2(-way.y,way.x))
	var guard := PackedVector3Array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in spine.size()-1:
		for k in 9:
			var quad := [deck_point(i,k/9.),deck_point(i+1,k/9.),deck_point(i,(k+1)/9.),deck_point(i+1,(k+1)/9.)]
			var paint := [Vector2(reach[i],k/9.*depth(reach[i])),Vector2(reach[i+1],k/9.*depth(reach[i+1])),
				Vector2(reach[i],(k+1)/9.*depth(reach[i])),Vector2(reach[i+1],(k+1)/9.*depth(reach[i+1]))]
			var order := [0,1,2,1,3,2]
			if ((quad[1] as Vector3)-quad[0]).cross(quad[2]-quad[0]).y>0.:
				order = [0,2,1,1,2,3]
			for n: int in order:
				tool.set_uv(paint[n])
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
		# 연석과 풀밭 쪽 경계석
		span(deck_point(i,0.)-Vector3.UP*.05,deck_point(i+1,0.)-Vector3.UP*.05,.30,.13,"5f6264")
		span(deck_point(i,1.)-Vector3.UP*.05,deck_point(i+1,1.)-Vector3.UP*.05,.09,.13,"8b8b86")
		if reach[i]>2. and i%4==2 and reach[i]<9.45:
			guard.append(deck_point(i,.24/depth(reach[i])))
	span(deck_point(0,0.)-Vector3.UP*.07,deck_point(0,1.)-Vector3.UP*.07,.09,.14,"8b8b86")
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = slab_skin("73797e",Vector2(.9,.45))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 90.
	add_child(node)
	rail(guard)
	walker.station_walks = self
	# 풀밭 가장자리의 갈색 철망. 건널목 쪽 보도 뒤까지 잇는다.
	var net := [Vector2(182.9,-41.0),Vector2(184.8,-43.3),Vector2(186.9,-45.4),Vector2(188.6,-47.4)]
	for i in net.size()-1:
		mesh_panel(footing(net[i]),footing(net[i+1]))
		walker.shop_edges.append(net[i])
		walker.shop_edges.append(net[i+1])
	# N342. 보도 안쪽의 짙은 잿빛 널 울타리
	var from := Vector2(178.2,-36.9)
	var to: Vector2 = net[0]
	board_fence(from,to)
	asphalt_strip(from,to)
	walker.shop_edges.append(from)
	walker.shop_edges.append(to)
	crossing_corner()
	stop_corner()
	lane_paint()
	# 정류장 뒤 둥글게 깎은 큰 덤불(N342·N331). 옛 나무 자리에 심어 보행 경계는 그대로다.
	var clump := footing(Vector2(174.,-32.))
	HareRoundShrub.build(self,[[clump,[[1.25,1.0,0.,0.],[1.45,1.55,.75,.35],[1.35,1.45,-.95,-.3],[1.1,1.9,-.1,.1],[.95,.85,1.6,.75],[.95,.8,-1.75,-.6]]]],342,"2b3018","5c5f2e",1.7)

## N355·N368·N371. 정류장 앞에서 남서쪽으로 이어지는 선로 쪽 보도와 난간, 잔디 뒤 긴 생울타리.
func station_side(rows: Array) -> void:
	var skin := slab_skin("73797e",Vector2(.9,.45))
	var raised := []
	var flat := []
	var raised_uv := []
	var flat_uv := []
	var gone := 0.
	var guard := PackedVector3Array()
	for i in rows.size():
		var a: Vector3 = rows[i][0]
		var side: Vector3 = rows[i][1]
		var j: int = rows[i][2]
		if i:
			gone += a.distance_to(rows[i-1][0])
		var row := []
		var paint := []
		for k in 10:
			var d := 4.17+.34*k if j<=12 else 4.42+.34*k
			var p := to_local(a+side*d)
			p.y += .108
			row.append(p)
			paint.append(Vector2(gone,.34*k))
		if j<=12:
			raised.append(row)
			raised_uv.append(paint)
			if j<=11 and i%3==0:
				guard.append(to_local(a+side*4.36+Vector3.UP*.10))
		if j>=12:
			flat.append(row)
			flat_uv.append(paint)
	sheet(raised,raised_uv,skin)
	carpet(flat,flat_uv,.022,skin)
	turf_edge(rows)
	rail(guard)
	hedge([Vector2(138.4,-11.7),Vector2(143.2,-15.4),Vector2(147.3,-17.8),Vector2(152.9,-22.0),Vector2(157.1,-24.5),Vector2(160.6,-27.2),Vector2(164.6,-30.0)])
	map_board(footing(Vector2(168.3,-30.6)))
	service_pole(footing(Vector2(166.4,-32.0)))
	# 잔디의 공원등과 나무 화분대
	for spot: Array in [[-8,10.9],[4,11.4]]:
		var at := lawn_spot(rows,spot[0],spot[1])
		if not is_finite(at.y):
			continue
		tube(rods,at+Vector3.UP*1.95,.045,3.9,IRON)
		tube(rods,at+Vector3.UP*.12,.08,.24,IRON)
		for k in 5:
			tube(rods,at+Vector3.UP*(3.92+.055*k),.30-.055*k,.056,"3a3b38")
		tube(rods,at+Vector3.UP*3.84,.10,.12,"e6dfc8")
		walker.lamp_posts.append(to_global(at))
	for spot: Array in [[-23,8.9],[-3,8.3]]:
		var at := lawn_spot(rows,spot[0],spot[1])
		if not is_finite(at.y):
			continue
		var near: Vector3 = rows[int(spot[0])-int(rows[0][2])][0]
		var beyond: Vector3 = rows[int(spot[0])-int(rows[0][2])+1][0]
		var way := beyond-near
		way = (global_basis.inverse()*way).normalized()
		var axes := Basis(Vector3(way.x,0,way.z).normalized(),Vector3.UP,Vector3(-way.z,0,way.x).normalized())
		for side: float in [-.3,.3]:
			piece(at+axes*Vector3(side,.22,0),Vector3(.07,.46,.30),"5d4a38",axes)
		for k in 3:
			for side: float in [-1.,1.]:
				piece(at+axes*Vector3(0,.48+.075*k,side*(.20+.02*k)),Vector3(1.05,.068,.03),"8a7358",axes)
		piece(at+axes*Vector3(0,.58,0),Vector3(1.0,.14,.38),"3a2f25",axes)
		var dice := RandomNumberGenerator.new()
		dice.seed = 368+int(spot[0])
		var blooms := []
		for k in 46:
			blooms.append(at+axes*Vector3(dice.randf_range(-.46,.46),dice.randf_range(.68,.76),dice.randf_range(-.17,.17)))
		for k in blooms.size():
			piece(blooms[k],Vector3(.055,.03,.055),["c98a1c","b8541a","4d6a2c"][k%3],Basis(Vector3.UP,k*1.3)*Basis(Vector3.RIGHT,.5*sin(k*2.)))
		var w := to_global(at)
		var reach_out := global_basis*axes.x*.5
		walker.shop_edges.append(Vector2(w.x-reach_out.x,w.z-reach_out.z))
		walker.shop_edges.append(Vector2(w.x+reach_out.x,w.z+reach_out.z))

func lawn_spot(rows: Array,j: int,d: float) -> Vector3:
	var row: Array = rows[j-int(rows[0][2])]
	var p: Vector3 = row[0]+row[1]*d
	var y := walker.height_at(Vector2(p.x,p.z))
	return to_local(Vector3(p.x,y,p.z)) if is_finite(y) else Vector3(0,NAN,0)

## 높이가 정해진 줄들을 그대로 잇는다.
func sheet(rows: Array,uvs: Array,mat: Material) -> void:
	if rows.size()<2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size()-1:
		for k in rows[i].size()-1:
			var quad := [rows[i][k],rows[i+1][k],rows[i][k+1],rows[i+1][k+1]]
			var paint := [uvs[i][k],uvs[i+1][k],uvs[i][k+1],uvs[i+1][k+1]]
			var order := [0,1,2,1,3,2]
			if ((quad[1] as Vector3)-quad[0]).cross(quad[2]-quad[0]).y>0.:
				order = [0,2,1,1,2,3]
			for n: int in order:
				tool.set_uv(paint[n])
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 110.
	add_child(node)

## N371 H315. 보도 판석 끝에서 잔디로 올라가는 짧은 풀 비탈. 구운 땅의 흙 옆면을 덮는다.
func turf_floor(at: Vector2,ground: float) -> float:
	for row: Array in turf:
		var delta := at-(row[0] as Vector2)
		var way: Vector2 = row[1]
		var d := delta.dot(way)-(row[2] as float)
		if absf(delta.dot(way.orthogonal()))<.9 and d>0. and d<row[3]:
			return lerpf(row[4],row[5],smoothstep(-.04,.49,d/(row[3] as float)))
	return ground

func turf_edge(rows: Array) -> void:
	if not soil:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var before := []
	for row: Array in rows:
		var a: Vector3 = row[0]
		var side: Vector3 = row[1]
		var j: int = row[2]
		var edge := 7.20 if j<=12 else 7.45
		# 남서쪽으로 갈수록 판석과 잔디 사이가 벌어진다. 땅이 올라서는 자리를 찾아 거기까지 잇는다.
		var wide := .55
		var far := a+side*(edge+wide)
		var top: float = walker.grid_height(Vector2(far.x,far.z))
		while wide<3.2 and top<a.y+.16:
			wide += .1
			far = a+side*(edge+wide)
			top = walker.grid_height(Vector2(far.x,far.z))
		if wide>.6:
			wide += .30
			far = a+side*(edge+wide)
			top = walker.grid_height(Vector2(far.x,far.z))
		var low: float = a.y+.09
		var line := []
		var steps: bool = walker.station_garden and is_finite(walker.station_garden.step_height(Vector2(far.x,far.z)))
		if is_finite(top) and not steps and top>low and top-low<.9:
			for part: float in [0.,.09,.18,.29,.40,.55,1.]:
				var p := a+side*(edge+wide*part)
				p.y = lerpf(low,top+.018,smoothstep(-.04,.49,part))
				line.append(to_local(p))
			turf.append([Vector2(a.x,a.z),Vector2(side.x,side.z).normalized(),edge,wide,low,top])
		if line and before:
			for k in line.size()-1:
				var quad: Array[Vector3] = [before[k],line[k],before[k+1],line[k+1]]
				var order := [0,1,2,1,3,2]
				if (quad[1]-quad[0]).cross(quad[2]-quad[0]).y>0.:
					order = [0,2,1,1,2,3]
				for n: int in order:
					tool.set_color(Color(.14198,.16364,.07593))
					var ground := to_global(quad[n])
					tool.set_uv(Vector2(ground.x,ground.z)*.5)
					tool.add_vertex(quad[n])
		before = line
	tool.index()
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "TurfEdge"
	node.mesh = tool.commit()
	node.material_override = soil
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## N354 H270·N371 H315. 생울타리 끝의 비스듬한 안내 지도판. 글자는 비워 둔다.
func map_board(foot: Vector3) -> void:
	var turn := Basis(Vector3.UP,.72)
	for x: float in [-.52,.52]:
		piece(foot+turn*Vector3(x,.34,0.),Vector3(.075,.78,.075),"8f9392",turn)
	var tilt := turn*Basis(Vector3.RIGHT,.62)
	var face := foot+Vector3.UP*.86
	piece(face,Vector3(1.62,.055,.86),"4a4d4e",tilt)
	piece(face+tilt*Vector3(0.,.033,0.),Vector3(1.54,.012,.78),"b4b8b7",tilt)
	for part: Array in [[-.40,-.02,.62,.56,"87a0a6"],[.36,-.16,.60,.24,"8fa087"],[.36,.17,.60,.03,"8f9392"],[.36,.24,.60,.03,"8f9392"],[.30,.31,.48,.03,"8f9392"]]:
		piece(face+tilt*Vector3(part[0],.041,part[1]),Vector3(part[2],.006,part[3]),part[4],tilt)
	walker.lamp_posts.append(to_global(foot))

## N354 H270·N371 H315. 생울타리 끝 철망 앞의 콘크리트 전주. 가로목 세 줄과 변압기 하나.
func service_pole(foot: Vector3) -> void:
	tube(rods,foot+Vector3.UP*4.9,.135,9.9,"9b9a95")
	for h: float in [2.1,5.6,6.4,7.2]:
		tube(rods,foot+Vector3.UP*h,.15,.05,"8f9392")
	var turn := Basis(Vector3.UP,.72)
	for row: Array in [[9.55,2.3],[8.75,1.9],[8.1,1.3]]:
		var tall: float = row[0]
		var wide: float = row[1]
		piece(foot+Vector3.UP*tall+turn*Vector3(0.,0.,.16),Vector3(wide,.085,.085),"8f9392",turn)
		for x: float in [-.46,-.24,.24,.46]:
			tube(rods,foot+turn*Vector3(x*wide,0.,.16)+Vector3.UP*(tall+.13),.045,.18,"dfe3e2")
	var can := foot+turn*Vector3(-.42,7.0,.12)
	tube(rods,can,.25,.78,"a9b4bd")
	tube(rods,can+Vector3.UP*.41,.27,.05,"8f9392")
	piece(foot+turn*Vector3(-.2,6.8,.1),Vector3(.45,.07,.07),"8f9392",turn)
	# 큰길을 건너 가게 쪽 전봇대로 가는 세 줄
	for x: float in [-1.06,.30,1.06]:
		var from := foot+turn*Vector3(x,9.75,.16)
		var to := to_local(StationEdge.POSTS[1]+Vector3(x*.55,8.0,x*.5))
		var last := from
		for k in 14:
			var u := (k+1)/14.
			var next := from.lerp(to,u)-Vector3.UP*2.6*u*(1.-u)
			span(last,next,.018,.018,"25282b")
			last = next
	walker.lamp_posts.append(to_global(foot))

## 두껍게 우거진 긴 생울타리. 둥근 덩어리를 겹쳐 윗선이 고르지 않다. 짙은 초록이고 사람 키의 두 배에 가깝다(N326 H180, N371 H315).
func hedge(line: Array) -> void:
	var spots := []
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var n := ceili(a.distance_to(b)/1.15)
		for k in n:
			var at := footing(a.lerp(b,float(k)/n))
			var s := .92+.14*sin(k*2.3+i*1.7)
			spots.append([at,[[1.0*s,.78,0.,0.],[.98*s,1.62+.22*sin(k*1.9+i),.12*sin(k*3.1),.1*cos(k*2.)],
				[.74+.16*sin(k*2.9+i*2.1),2.35+.34*sin(k*1.3+i*.8),.3*sin(k*1.7),.2*cos(k*2.6)]]])
		walker.shop_edges.append(a)
		walker.shop_edges.append(b)
	HareRoundShrub.build(self,spots,355,"232d0e","5c6a22",2.0)

## N376·N379·N384. 정류장 아래 가게 줄의 곧은 보도. 연석은 StationEdge.shop_kerb() 가 놓는다.
func corner_side() -> void:
	var a := StationEdge.KERB_A
	var b := StationEdge.KERB_B
	var way := (b-a).normalized()
	var back := Vector2(-way.y,way.x)
	if back.dot(Vector2(BASE_FRONT.x,BASE_FRONT.y)-a)<0.:
		back = -back
	var long := a.distance_to(b)
	for part: Array in [[.10,3.30,8,0.,slab_skin(GREY,Vector2(.6,.6))],[1.12,1.42,1,.006,slab_skin("b8923a",Vector2(.3,.3),2)]]:
		var rows := []
		var uvs := []
		# 범포점 앞에서 북쪽 보도의 판석 밑으로 들어가 두 보도 사이의 빈 곳을 메운다.
		var reach_on := long+6.6
		var n := ceili(reach_on/.4)
		for i in n+1:
			var along := reach_on*i/n-.6
			var row := []
			var paint := []
			for k in int(part[2])+1:
				var d := lerpf(maxf(part[0],.45 if along>long+.8 else 0.),part[1],float(k)/int(part[2]))
				var at := a+way*along+back*d
				row.append(to_local(Vector3(at.x,CORNER_TOP+part[3],at.y)))
				paint.append(Vector2(along,d))
			rows.append(row)
			uvs.append(paint)
		sheet(rows,uvs,part[4])
	var guard := PackedVector3Array()
	for i in 10:
		var at := a.lerp(b,(i+.35)/9.7)+back*.03
		guard.append(to_local(Vector3(at.x,3.05,at.y)))
	rail(guard)
	# 가게 앞면과 처마 기둥
	for pair: Array in [[-.55,2.12,19.3,2.12],[19.3,2.12,19.3,3.0]]:
		for k in 2:
			walker.shop_edges.append(a+way*float(pair[k*2])+back*float(pair[k*2+1]))
	for post: Vector3 in StationEdge.SEA_POSTS:
		walker.lamp_posts.append(post)
	# 연석 바깥의 넓은 콘크리트 물받이와 쇠 덮개
	var out := Vector3(-back.x,0,-back.y)
	var from := Vector3(a.x,2.915,a.y)+out*.36
	var to := Vector3(b.x,2.935,b.y)+out*.36
	for k in 9:
		gutter(from.lerp(to,k/9.),from.lerp(to,(k+.99)/9.),k in [2,6])
	round_corner(a,way,back)
	bank_floor()
	pole_boards(way,back)
	for s: float in [1.6,12.3,14.9,17.9]:
		var at := a+way*s+back*.13
		flower_box(to_local(Vector3(at.x,3.74,at.y)),way,s)

## 은행 앞 처마 밑. StationEdge.bank_walk() 의 콘크리트 받침 위에 같은 잿빛 판석을 편다.
func bank_floor() -> void:
	var rows := []
	var uvs := []
	var face := StationEdge.ALONG.cross(Vector3.UP)
	for i in 41:
		var x := -1.78+(StationEdge.COVER+1.76)*i/40.
		var row := []
		var paint := []
		for d: float in [0.,1.,2.,3.29]:
			row.append(to_local(StationEdge.ARCADE+StationEdge.ALONG*x+face*(.63-d)+Vector3.UP*.085))
			paint.append(Vector2(x,d))
		rows.append(row)
		uvs.append(paint)
	sheet(rows,uvs,slab_skin(GREY,Vector2(.6,.6)))

## 은행 골목 어귀에서 둥글게 돌아드는 보도와 넓은 콘크리트 턱(N384 H180). 처마 기둥이 이 위에 선다.
## 한 줄은 연석선에서 잰 [길 따라, 안쪽으로, 높이]의 바깥 점과 가게 쪽 점이다.
func round_corner(a: Vector2,way: Vector2,back: Vector2) -> void:
	const EDGE := [[0.,.0,2.962,-.2],[-.9,.0,2.96,-.9],[-1.7,.12,2.955,-1.6],[-2.45,.42,2.945,-2.1],[-3.05,.88,2.935,-2.5],[-3.5,1.45,2.92,-2.75],[-3.8,2.1,2.90,-2.9],[-3.98,2.8,2.88,-3.0],[-4.08,3.5,2.86,-3.08]]
	var rows := []
	var uvs := []
	var lip := []
	for i in EDGE.size():
		var e: Array = EDGE[i]
		var out := a+way*float(e[0])+back*float(e[1])
		var deep := 3.30 if i<6 else 3.62
		var wall := a+way*float(e[3])+back*deep
		var row := []
		var paint := []
		for k in 7:
			var at := out.lerp(wall,k/6.)
			row.append(to_local(Vector3(at.x,lerpf(e[2],2.962,smoothstep(0.,.5,k/6.)),at.y)))
			paint.append(Vector2((at-a).dot(way),(at-a).dot(back)))
		rows.append(row)
		uvs.append(paint)
		lip.append(row[0])
	sheet(rows,uvs,slab_skin(GREY,Vector2(.6,.6)))
	for part: Array in [[.0,.17,"74716b"],[.17,.52,"807d76"]]:
		var rim := []
		var cuts := []
		for i in lip.size():
			var along: Vector3 = ((lip[mini(i+1,lip.size()-1)] as Vector3)-lip[maxi(i-1,0)])*Vector3(1,0,1)
			var out: Vector3 = along.normalized().cross(Vector3.UP)
			var inward: Vector3 = (rows[i][6] as Vector3)-lip[i]
			if out.dot(inward)>0.:
				out = -out
			var near: Vector3 = lip[i]+out*float(part[0])
			var far: Vector3 = lip[i]+out*float(part[1])
			rim.append([near+Vector3.UP*(.004 if part[0]==0. else -.004),far+Vector3.UP*(0. if part[0]==0. else -.085)])
			cuts.append([Vector2(i*.8,0.),Vector2(i*.8,.35)])
		sheet(rim,cuts,part_material(part[2]))
	# 기둥 둘레에 놓인 노란 점 블록
	var pad := []
	var pins := []
	for i in 3:
		var from := a+way*(-.6-1.05*i)+back*1.12
		var to := a+way*(-.6-1.05*i)+back*1.42
		pad.append([to_local(Vector3(from.x,2.974,from.y)),to_local(Vector3(to.x,2.974,to.y))])
		pins.append([Vector2(-1.05*i,0.),Vector2(-1.05*i,.3)])
	sheet(pad,pins,slab_skin("d0a02c",Vector2(.3,.3),2))

## 모퉁이 전봇대에 두른 흰 세로 간판과 작은 표찰(N384 H135)
func pole_boards(way: Vector2,back: Vector2) -> void:
	var pole: Vector3 = StationEdge.POSTS[2]
	var face := (global_basis.inverse()*Vector3(-back.x,0,-back.y)).normalized()
	var frame := Basis(Vector3.UP.cross(face),Vector3.UP,face)
	var foot := to_local(Vector3(pole.x,2.95,pole.z))+face*.21
	var left := -frame.x
	var board := foot+left*.10+Vector3.UP*2.05
	piece(board,Vector3(.42,1.62,.02),"dfe3e2",frame)
	piece(board-Vector3.UP*.71+face*.011,Vector3(.36,.13,.004),"3f7d4c",frame)
	var turn := atan2(face.x,face.z)
	for k in 3:
		letter("汐路庵"[k],board+Vector3.UP*(.22-.29*k)+face*.014,.27,"2d2c2b",turn,45.)
	tube(rods,Vector3.ZERO,1.,1.,"b8433a")
	rods["b8433a"][-1] = Transform3D(frame*Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(.11,.006,.11)),board+Vector3.UP*.60+face*.012)
	letter("汐",board+Vector3.UP*.60+face*.018,.13,"f3efe2",turn,30.)
	piece(foot-left*.13+Vector3.UP*1.05,Vector3(.15,.62,.014),"8a4a3c",frame)
	piece(foot-left*.06+Vector3.UP*3.35,Vector3(.24,.40,.014),"d8cf9f",frame)
	letter("二",foot-left*.06+Vector3.UP*3.27+face*.01,.13,"33302b",turn,30.)

## 난간 안쪽에 건 나무 화분. 푸른 잎 사이로 붉은 꽃이 조금 올라온다(N388 H270·H315, N376 H135).
func flower_box(at: Vector3,way: Vector2,seed: float) -> void:
	var along := (global_basis.inverse()*Vector3(way.x,0,way.y)).normalized()
	var frame := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	piece(at-Vector3.UP*.02,Vector3(.66,.17,.18),"5c4c45",frame)
	for side: float in [-1.,1.]:
		for k in 3:
			piece(at+frame*Vector3(0,-.075+.062*k,side*.097),Vector3(.70,.052,.014),"8d745b",frame)
		piece(at+frame*Vector3(side*.345,-.012,0),Vector3(.014,.18,.20),"7d664f",frame)
	var greens := preload("res://world/buildings/Border.gd").new()
	greens.rng.seed = 400+int(seed*10.)
	for i in 46:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		greens.leaf(Vector3(-.29+.58*fmod(i*.618,1.),0,-.05+.10*fmod(i*.37,1.)),axis,greens.rng.randf_range(.07,.17),.085,.022,Color("6f8f48"))
	var node := MeshInstance3D.new()
	node.mesh = greens.mesh_from_faces()
	node.transform = Transform3D(frame,at+Vector3.UP*.06)
	node.visibility_range_end = 45.
	add_child(node)
	for i in 9:
		var spot := at+frame*Vector3(-.26+.065*i,.19+.045*sin(i*2.7+seed),.035*sin(i*4.1))
		for k in 3:
			var turn := Basis(Vector3.UP,k*2.1+i)*Basis(Vector3.RIGHT,.6)
			piece(spot+turn*Vector3(.014,0,0),Vector3(.034,.026,.034),"c4384a" if i%3 else "e08a9a",turn)

func gutter(p: Vector3,q: Vector3,grate: bool) -> void:
	var u := to_local(p)
	var v := to_local(q)
	span(u,v,.44,.03,"77746e")
	if grate:
		var mid := (u+v)*.5+Vector3.UP*.017
		var along := u.direction_to(v)
		var side := along.cross(Vector3.UP)
		span(mid-along*.36,mid+along*.36,.36,.010,"2f3130")
		for k in 12:
			var bar := mid+along*(-.33+.06*k)+Vector3.UP*.007
			span(bar-side*.17,bar+side*.17,.018,.012,"5b5e5c")

## 처마 밑 보도의 바닥. 구운 보행 지도가 비어 있던 자리만 채운다.
const CORNER_AREA := Rect2(159.5,-17.,22.,23.)
const CORNER_TOP := 2.968
static func corner_floor(at: Vector2) -> float:
	var a := StationEdge.KERB_A
	var way := (StationEdge.KERB_B-a).normalized()
	var s := (at-a).dot(way)
	var d := (at-a).dot(Vector2(way.y,-way.x).abs())
	if s>-2.3 and s<23.5 and d>-.12 and d<2.6:
		return CORNER_TOP
	return NAN

## 선로 쪽 보도판의 폭. 정류장 쪽에서는 풀밭 턱 앞에서 멈춘다.
func depth(gone: float) -> float:
	return lerpf(1.2,2.85,smoothstep(0.,1.25,gone))+.75*smoothstep(1.25,2.85,gone)-.55*smoothstep(3.05,4.85,gone)

## 보도판 윗면(월드 높이). 건널목 쪽에서는 풀밭과 같은 높이이고 정류장 쪽 포장으로 완만하게 내려간다.
func deck_height(gone: float,inward: float) -> float:
	var low := lerpf(3.15,3.03,smoothstep(0.,5.75,gone))
	var high := lerpf(3.265,3.03,smoothstep(3.45,7.05,gone))
	return lerpf(low,high,smoothstep(.0,.9,inward))

func deck_point(i: int,part: float) -> Vector3:
	var inward := part*depth(reach[i])
	var q := spine[i]+sides[i]*inward
	return to_local(Vector3(q.x,deck_height(reach[i],inward),q.y))

func floor_at(at: Vector2) -> float:
	for i in spine.size()-1:
		var way := spine[i+1]-spine[i]
		var t := (at-spine[i]).dot(way)/way.length_squared()
		if t<-.08 or t>1.08:
			continue
		var gone := lerpf(reach[i],reach[i+1],clampf(t,0.,1.))
		var inward := (at-spine[i]).dot(sides[i])
		if inward>=0. and inward<=depth(gone):
			return deck_height(gone,inward)
	# 건널목 쪽 보도와 풀밭 사이, 구운 보행 지도에 빈 실금을 양옆 높이로 메운다.
	if at.x>184.6 and at.x<186.9 and at.y< -40.4 and not is_finite(walker.grid_height(at)):
		var step := Vector2(.76,.65)*.36
		var a := walker.grid_height(at-step)
		var b := walker.grid_height(at+step)
		if is_finite(a) and is_finite(b) and absf(a-b)<.2:
			return (a+b)*.5
	return NAN

func footing(at: Vector2) -> Vector3:
	var y := walker.height_at(at)
	return to_local(Vector3(at.x,y if is_finite(y) else 3.1,at.y))

## 마름모 철망 한 칸. 기둥은 녹슨 갈색이다.
func mesh_panel(a: Vector3,b: Vector3) -> void:
	const RUST := "5a4234"
	var n := 2
	for k in n+1:
		tube(rods,a.lerp(b,float(k)/n)+Vector3.UP*.56,.026,1.14,RUST)
	span(a+Vector3.UP*.05,b+Vector3.UP*.05,.12,.14,"8a8983")
	for h: float in [.17,1.08]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.03,.03,RUST)
	var length := a.distance_to(b)
	const RISE := .91
	for i in range(-5,ceili(length/.1)):
		for up: bool in [false,true]:
			var left := i*.1
			var from := maxf(0.,left)
			var to := minf(length,left+.5)
			if to-from<.02:
				continue
			var ya := (from-left)/.5*RISE
			var yb := (to-left)/.5*RISE
			if not up:
				ya = RISE-ya
				yb = RISE-yb
			span(a.lerp(b,from/length)+Vector3.UP*(.17+ya),a.lerp(b,to/length)+Vector3.UP*(.17+yb),.006,.006,"6b4c39")

## 횡단보도 끝에서 건널목 모퉁이까지 이어지는 보도(N339 H000·H315). 구운 풀밭 위에 판석만 얇게 덮어 걷는 높이는 그대로다.
## 한 줄은 차도 쪽 끝, 가운데, 철망 밑이며 y 는 풀밭을 재서 2~4 cm 올린 높이다.
func crossing_corner() -> void:
	const ROWS := [
		[Vector3(184.02,3.155,-38.4),Vector3(183.28,3.27,-38.6),Vector3(182.35,3.27,-39.3)],
		[Vector3(184.4,3.18,-39.65),Vector3(183.8,3.283,-40.1),Vector3(182.95,3.283,-40.85)],
		[Vector3(185.2,3.23,-40.9),Vector3(184.5,3.292,-41.5),Vector3(183.9,3.294,-42.15)],
		[Vector3(186.35,3.265,-42.35),Vector3(185.7,3.335,-42.95),Vector3(185.05,3.36,-43.55)],
		[Vector3(187.66,3.295,-43.66),Vector3(187.,3.365,-44.3),Vector3(186.35,3.385,-44.9)],
		[Vector3(189.04,3.32,-45.),Vector3(188.3,3.375,-45.7),Vector3(187.6,3.385,-46.2)],
		[Vector3(189.95,3.35,-46.),Vector3(189.1,3.395,-46.7),Vector3(188.5,3.40,-47.3)],
		[Vector3(190.45,3.40,-47.1),Vector3(189.7,3.42,-47.6),Vector3(189.,3.42,-48.)],
		[Vector3(190.6,3.45,-48.3),Vector3(190.,3.45,-48.5),Vector3(189.4,3.44,-48.7)]]
	const CUTS := 5
	var rows := []
	var uvs := []
	var gone := 0.
	for i in (ROWS.size()-1)*CUTS+1:
		var k := mini(i/CUTS,ROWS.size()-2)
		var row := []
		for c in 3:
			row.append(to_local((ROWS[k][c] as Vector3).cubic_interpolate(ROWS[k+1][c],ROWS[maxi(k-1,0)][c],ROWS[mini(k+2,ROWS.size()-1)][c],float(i)/CUTS-k)))
		if rows:
			gone += (rows[-1][1] as Vector3).distance_to(row[1])
			# 낮은 경계석
			span(rows[-1][0]-Vector3.UP*.135,row[0]-Vector3.UP*.135,.30,.28,"5f6264")
			if i>CUTS*2:
				span(rows[-1][2]-Vector3.UP*.04,row[2]-Vector3.UP*.04,.09,.12,"8b8b86")
		rows.append(row)
		var wide := (row[0] as Vector3).distance_to(row[1])
		uvs.append([Vector2(gone,0.),Vector2(gone,wide),Vector2(gone,wide+(row[1] as Vector3).distance_to(row[2]))])
	span(rows[-1][0]-Vector3.UP*.05,rows[-1][2]-Vector3.UP*.05,.12,.14,"5f6264")
	sheet(rows,uvs,slab_skin("73797e",Vector2(.9,.45)))

## 보도판과 널 울타리 사이의 좁은 아스팔트(N342)
func asphalt_strip(from: Vector2,to: Vector2) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var before := []
	for i in spine.size():
		if reach[i]<1.2:
			continue
		if reach[i]>4.75:
			break
		var hit: Variant = Geometry2D.line_intersects_line(spine[i],sides[i],from,to-from)
		if hit==null:
			break
		var a := spine[i]+sides[i]*(depth(reach[i])+.02)
		var row := [to_local(Vector3(a.x,3.262,a.y)),to_local(Vector3((hit as Vector2).x,3.272,(hit as Vector2).y))]
		if before:
			var quad := [before[0],row[0],before[1],row[1]]
			var order := [0,1,2,1,3,2]
			if ((quad[1] as Vector3)-quad[0]).cross(quad[2]-quad[0]).y>0.:
				order = [0,2,1,1,2,3]
			for n: int in order:
				tool.set_uv(Vector2(quad[n].x,quad[n].z))
				tool.set_smooth_group(0)
				tool.add_vertex(quad[n])
			span(before[0]-Vector3.UP*.04,row[0]-Vector3.UP*.04,.05,.09,"5a5a58")
		before = row
	span(before[0]-Vector3.UP*.04,before[1]-Vector3.UP*.04,.06,.09,"5a5a58")
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = slab_skin("3f4143",Vector2(90.,90.))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 90.
	add_child(node)

func board_fence(from: Vector2,to: Vector2) -> void:
	const DARK := "4a4d4e"
	var n := ceili(from.distance_to(to)/.42)
	var last := footing(from)
	for i in range(1,n+1):
		var next := footing(from.lerp(to,float(i)/n))
		var way := last.direction_to(next)
		var axes := Basis(Vector3(way.x,0,way.z).normalized(),Vector3.UP,Vector3(-way.z,0,way.x).normalized())
		var mid := (last+next)*.5
		piece(mid+Vector3.UP*.52,Vector3(.15,1.06,.11),DARK,axes)
		piece(mid+Vector3.UP*1.06,Vector3(.19,.05,.15),"3c3f40",axes)
		for h: float in [.22,.55,.88]:
			span(last+Vector3.UP*h,next+Vector3.UP*h,.045,.10,"3f4243")
		last = next

## 건널목 쪽 보도판 끝과 정류장 보도 사이에 아스팔트가 드러난 세모 자리. 판석을 이어 깔고 잔디 턱은 풀로 덮는다(N355 H000·H315).
func stop_corner() -> void:
	const NEAR := Vector2(180.88,-29.95)
	const BACK := Vector2(178.20,-32.43)
	const TURF_A := Vector2(177.95,-32.62)
	const TURF_B := Vector2(180.20,-35.30)
	var last := spine.size()-1
	var way := (spine[last]-spine[last-1]).normalized()
	var rows := []
	var uvs := []
	for i in 5:
		var row := []
		var paint := []
		for k in 5:
			var at := (spine[last]+sides[last]*depth(reach[last])*k/4.).lerp(NEAR.lerp(BACK,k/4.),i/4.)
			row.append(to_local(Vector3(at.x,3.03-.02*i/4.,at.y)))
			paint.append(Vector2(reach[last]+(at-spine[last]).dot(way),(at-spine[last]).dot(sides[last])))
		if rows:
			span(rows[-1][0]-Vector3.UP*.05,row[0]-Vector3.UP*.05,.30,.13,"5f6264")
		rows.append(row)
		uvs.append(paint)
	sheet(rows,uvs,slab_skin("73797e",Vector2(.9,.45)))
	if not soil:
		return
	var grass := []
	for i in range(1,spine.size()+1):
		var a := BACK if i>last else spine[i]+sides[i]*(depth(reach[i])+.04)
		var out := sides[mini(i,last)]
		var hit: Variant = Geometry2D.line_intersects_line(a,out,TURF_A,TURF_B-TURF_A)
		if hit==null:
			continue
		var wide := ((hit as Vector2)-a).dot(out)+.42
		if wide<.42 or (i<=last and reach[i]<2.):
			continue
		var low := 3.0 if i>last else deck_height(reach[i],depth(reach[i]))-.012
		var row := []
		for part: float in [0.,.12,.27,.45,.66,1.]:
			var at := a+out*wide*part
			row.append(to_local(Vector3(at.x,3.188 if part>.9 else lerpf(low,3.224,smoothstep(0.,.62,part)),at.y)))
		grass.append(row)
	if grass.size()<2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i in grass.size()-1:
		for k in 5:
			var quad: Array[Vector3] = [grass[i][k],grass[i+1][k],grass[i][k+1],grass[i+1][k+1]]
			var order := [0,1,2,1,3,2]
			if (quad[1]-quad[0]).cross(quad[2]-quad[0]).y>0.:
				order = [0,2,1,1,2,3]
			for n: int in order:
				var ground_at := to_global(quad[n])
				tool.set_color(Color(.14198,.16364,.07593))
				tool.set_uv(Vector2(ground_at.x,ground_at.z)*.5)
				tool.add_vertex(quad[n])
	tool.index()
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "StopTurf"
	node.mesh = tool.commit()
	node.material_override = soil
	add_child(node)

## 큰 횡단보도 앞 정지선과 선로 쪽 바깥 차선(N331·N342)
func lane_paint() -> void:
	for run: Array in [[Vector2(190.2,-35.25),Vector2(188.0,-37.7),.42],[Vector2(188.75,-38.35),Vector2(182.35,-31.1),.13]]:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n := ceili(a.distance_to(b)/.8)
		for i in n:
			span(footing(a.lerp(b,float(i)/n))+Vector3.UP*.008,footing(a.lerp(b,(i+1.)/n))+Vector3.UP*.008,run[2],.012,"9fa09d")
	# 은행 골목 어귀를 가로지르는 두 줄 점선(N382 H135). 걷는 바닥 밖이라 구운 아스팔트 높이를 재서 놓는다.
	for run: Array in [[Vector2(161.55,5.95),Vector2(157.55,7.75),2.778],[Vector2(161.05,5.05),Vector2(157.00,6.87),2.806]]:
		var a: Vector2 = run[0]
		var way := a.direction_to(run[1])
		for i in 6:
			var p := a+way*(.05+.76*i)
			var q := p+way*.42
			span(to_local(Vector3(p.x,float(run[2])+.004,p.y)),to_local(Vector3(q.x,float(run[2])+.004,q.y)),.12,.012,"9fa09d")
