extends "res://world/districts/east/AvenueBacks.gd"
## 건널목에서 학교 앞길로 오르는 참배 돌계단의 윗부분. N131·N119 사진에서 읽었다.
## 서쪽 갈색 골판 집과 회색 널벽 단층집, 동쪽 흰 벽, 꼭대기의 지붕 씌운 우물. 깊이와 뒤쪽 모습은 추정이다.
## 자리와 치수는 tools/world/sando.py와 같다. 벽 좌표의 y는 해발 높이를 그대로 쓴다.
const WEST := Vector3(291.64,0,-153.87)
const WEST_X := Vector3(-.4185,0,-.9082)
const EAST := Vector3(292.7,0,-166.1)
const EAST_X := Vector3(.4436,0,.8963)
const SPLIT := 6.06
const LENGTH := 11.69
const FLOOR := 17.1
const PLASTIC := ["6#6d4d3a","6#614433","6#77543e","6#684937"]
const DARK := "6#3a2d28"
const BOARD := "w#8f8e88"
const WHITE_WALL := "2#c8c2b4"
const FASCIA := "a9a69c"
const TILE := "3a3e42"
const RAFTER := "6b4330"
const STONE := ["s#77756e","s#6c6a64","s#807d75","s#736f67","s#65635d"]
const CEMENT := "s#6b6860"
const TIN_BLUE := "3f7fb8"
var tubes := {}

func part_material(tint: String) -> Material:
	if tint.begins_with("s#"):
		var mat := ShaderMaterial.new()
		mat.shader = stone_shader()
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		return mat
	if tint.begins_with("w#"):
		var mat := ShaderMaterial.new()
		mat.shader = board_shader()
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		return mat
	return super.part_material(tint)

static var stone_code: Shader
static var board_code: Shader

# 알갱이가 굵은 화강암과 낡은 시멘트. 옆면 아래쪽은 이끼와 물때로 어둡다.
func stone_shader() -> Shader:
	if not stone_code:
		stone_code = Shader.new()
		stone_code.code = """shader_type spatial;
#define PART_KIND 2
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 n;
varying float low;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	low = VERTEX.y+.5;
}
float hash(vec2 q) { return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 q = abs(n.y)>.6 ? p.xz : vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	float fine = texture(grain,q*2.7).r;
	float broad = texture(grain,q*.37).r;
	float blot = texture(grain,q*vec2(.9,.71)+3.1).r;
	float near = 1.-smoothstep(.003,.012,length(fwidth(q)));
	// 네모난 점이 드러나지 않게 알갱이 사이를 잇는다.
	vec2 cell = floor(q*190.);
	vec2 mid = smoothstep(vec2(0.),vec2(1.),fract(q*190.));
	float speck = mix(mix(hash(cell),hash(cell+vec2(1.,0.)),mid.x),mix(hash(cell+vec2(0.,1.)),hash(cell+1.),mid.x),mid.y);
	vec3 col = tint*(.92+2.1*(fine-.19)+1.7*(broad-.19));
	col = mix(col,col*mix(.55,1.45,speck),.42*near);
	float moss = smoothstep(.17,.27,blot+.03*(1.-abs(n.y)));
	col = mix(col,vec3(.045,.045,.032),moss*(abs(n.y)>.6 ? .42 : .55));
	if (abs(n.y)<.6) col *= mix(.55,1.,smoothstep(0.,.7,low));
	ALBEDO = col;
	ROUGHNESS = .93;
}"""
	return stone_code

# 28 cm 가로 널을 겹친 외벽
func board_shader() -> Shader:
	if not board_code:
		board_code = Shader.new()
		board_code.code = """shader_type spatial;
#define PART_KIND 1
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment() {
	vec2 q = vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	float wide = fwidth(q.y);
	float s = fract((q.y-.02)/.28)*.28;
	float line = (1.-smoothstep(.010,.014+wide,s))*(1.-smoothstep(.05,.14,wide));
	float shade = smoothstep(.014,.06,s);
	vec3 col = tint*(.80+.42*texture(grain,q*1.9).r+.34*texture(grain,q*vec2(.21,.33)).r);
	col *= mix(.90,1.,shade);
	col *= 1.-.72*line;
	float drip = texture(grain,q*vec2(1.7,.11)).r;
	col = mix(col,vec3(.13,.12,.10),smoothstep(.30,.5,drip)*.25);
	ALBEDO = col;
	ROUGHNESS = .82;
}"""
	return board_code

# 잎과 꽃잎. 상자 대신 마름모 두 면으로 그려 면 수를 1/6로 줄인다. 그림자는 속 덩어리가 대신 드리운다.
var cards := {}
func card(p: Vector3,extent: Vector3,tint: String,axes := Basis.IDENTITY) -> void:
	# 가장 얇은 축이 앞을 보게 돌린다.
	var thin := extent.min_axis_index()
	var turn := axes
	var size := Vector2(extent.x,extent.y)
	if thin==0:
		turn = axes*Basis(Vector3.UP,PI*.5)
		size = Vector2(extent.z,extent.y)
	elif thin==1:
		turn = axes*Basis(Vector3.RIGHT,PI*.5)
		size = Vector2(extent.x,extent.z)
	if not cards.has(tint):
		cards[tint] = []
	cards[tint].append(Transform3D(turn*Basis.from_scale(Vector3(size.x*1.35,size.y*1.35,size.x*2.7)),p))

# 끝이 뾰족하고 가운데가 접힌 잎, 다섯 장 꽃, 부챗살로 벌어진 솔잎 다발. 이름이 없으면 마름모다.
func card_shape(kind: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	match kind:
		"leaf":
			for s: float in [-1.,1.]:
				out.append_array([Vector3(0,.5,0),Vector3(s*.46,.10,.09),Vector3(0,-.12,0),Vector3(0,-.12,0),Vector3(s*.46,.10,.09),Vector3(s*.30,-.34,.06),Vector3(0,-.12,0),Vector3(s*.30,-.34,.06),Vector3(0,-.5,0)])
		"flower":
			for i in 5:
				var turn := Basis(Vector3.BACK,TAU*i/5.)
				for s: float in [-1.,1.]:
					out.append_array([turn*Vector3.ZERO,turn*Vector3(s*.20,.30,.05),turn*Vector3(0,.50,.09)])
		"needles":
			for i in 7:
				var turn := Basis(Vector3.UP,TAU*i/7.+.4*sin(i*2.3))*Basis(Vector3.RIGHT,.30+.62*fmod(i*.618,1.))
				# card()가 z를 두 배로 늘리므로 여기서 반으로 줄인다.
				for q: Vector3 in [Vector3(-.045,0,0),Vector3(.045,0,0),Vector3(0,.8+.2*sin(i*1.7),0)]:
					out.append(turn*q*Vector3(1.,1.,.5))
		_:
			out.append_array([Vector3(0,.5,0),Vector3(.5,.06,.08),Vector3(0,-.5,0),Vector3(0,.5,0),Vector3(0,-.5,0),Vector3(-.5,.06,.08)])
	return out

# shapes는 색마다 모양 이름을 고른다. 적지 않은 색은 마름모다.
func finish_cards(label: String,reach: float,shapes := {}) -> void:
	for tint: String in cards:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Vector3 in card_shape(shapes.get(tint,"")):
			tool.add_vertex(q)
		tool.generate_normals()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = .85
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.set_material(mat)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = tool.commit()
		batch.instance_count = cards[tint].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,cards[tint][i])
		var node := MultiMeshInstance3D.new()
		node.name = label
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = reach
		add_child(node)
	cards.clear()

func frame(origin: Vector3,x: Vector3) -> void:
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),origin)

func build_steps(record: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	treads(record.lips)
	parapet(record.lips)
	handrail(record.middle)
	frame(WEST,WEST_X)
	brown_shed()
	mound(record.lips)
	grey_house()
	rear_blocks()
	close("ShrineWest_")
	frame(EAST,EAST_X)
	white_wall()
	yard()
	close("ShrineEast_")
	wall = Transform3D.IDENTITY
	well(height)
	side_steps()
	pylon()
	finish_tubes(tubes,12)
	close("ShrineTop_")

# 화강암 디딤돌. 단마다 두세 장이고 앞이 조금 닳았다.
func treads(lips: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 131
	for i in lips.size():
		var lip: Array = lips[i]
		var a := Vector3(lip[0],lip[2],-lip[1])
		var c := Vector3(lip[3],lip[5],-lip[4])
		var up := Vector3(lip[6],0,-lip[7]).normalized()
		var deep := .40
		if i+1<lips.size():
			var next: Array = lips[i+1]
			var mid := Vector3(next[0]+next[3],0,-next[1]-next[4])*.5
			deep = clampf(absf((mid-(a+c)*.5*Vector3(1,0,1)).dot(up))+.05,.3,.75)
		var cuts := [0.,rng.randf_range(.28,.42),rng.randf_range(.60,.74),1.] if i%3 else [0.,rng.randf_range(.42,.58),1.]
		var rise := .165
		for k in cuts.size()-1:
			var from := a.lerp(c,cuts[k])
			var to := a.lerp(c,cuts[k+1])
			var turn := Basis(from.direction_to(to),Vector3.UP,from.direction_to(to).cross(Vector3.UP))
			var center := (from+to)*.5+up*(deep*.5-.035)+Vector3.UP*(.006-rise*.5+rng.randf_range(-.004,.004))
			piece(center,Vector3(from.distance_to(to)-.012,rise,deep),STONE[rng.randi()%5],turn)

# 오른쪽 낮은 담과 그 바깥을 타고 내려가는 흰 관
func parapet(lips: Array) -> void:
	var prev := Vector3.ZERO
	var out_prev := Vector3.ZERO
	for i in range(0,lips.size(),2):
		var lip: Array = lips[i]
		var a := Vector3(lip[0],lip[2],-lip[1])
		var c := Vector3(lip[3],lip[5],-lip[4])
		var out := c.direction_to(a)
		var p := a+out*.02
		# 집 앞길(UpperLane.gd)로 들어가는 자리는 담을 끊는다.
		if i>0 and not (minf(prev.y,p.y)>13.2 and maxf(prev.y,p.y)<13.9):
			span(prev+Vector3.UP*-.02,p+Vector3.UP*-.02,.27,.66,CEMENT)
			span(prev+Vector3.UP*.325,p+Vector3.UP*.325,.30,.05,"s#6a6458")
			if i>38:
				var from := prev+out_prev*.20+Vector3.UP*.30
				var to := p+out*.20+Vector3.UP*.30
				span(from,to,.085,.085,"b9b6ac")
				if i%6==0:
					span(from.lerp(to,.42),from.lerp(to,.58),.115,.115,"8a4a34")
		prev = p
		out_prev = out

func handrail(runs: Array) -> void:
	for run: Array in runs:
		var prev := Vector3.ZERO
		for i in run.size():
			var p := Vector3(run[i][0],run[i][2],-run[i][1])
			if i>0:
				span(prev+Vector3.UP*.86,p+Vector3.UP*.86,.052,.052,"23262d")
			if i%5==0 or i==run.size()-1:
				piece(p+Vector3.UP*.42,Vector3(.05,.88,.05),"2a2523")
			prev = p

# 갈색 플라스틱 골판을 이어 붙인 벽과 비가림 지붕
func brown_shed() -> void:
	var top := func(x: float) -> float: return lerpf(19.35,19.95,x/SPLIT)
	for i in 8:
		var w := SPLIT/8.
		var x := (i+.5)*w
		var high: float = top.call(x)
		var split := 16.55+.10*sin(i*2.1)
		b(x,(split+high)*.5,.02,w-.015,high-split,.05,PLASTIC[(i*3)%4])
		b(x,(13.0+split)*.5,.035,w-.015,split-13.0,.05,DARK)
	# 뒤쪽 빛이 비치는 밝은 판
	for item: Array in [[.55,17.55,.62,.52],[1.45,17.38,.60,.46],[2.5,17.45,.7,.40],[3.35,17.42,.66,.40],[4.2,17.40,.6,.42],[1.0,18.45,.7,.35]]:
		b(item[0],item[1],.05,item[2],item[3],.02,"6#a98f74")
	for y: float in [15.2,16.62,17.95,18.75]:
		b(SPLIT*.5,y,.058,SPLIT-.06,.045,.025,"4a3027")
	for x: float in [.02,2.1,4.15,SPLIT-.02]:
		b(x,16.3,.06,.05,6.4,.05,"3b2b26")
	# 투명 골판 비가림. 검은 틀이 아래로 비친다.
	var tilt := .20
	var roof := wall.basis*Basis(Vector3.BACK,atan2(.6,SPLIT))*Basis(Vector3.RIGHT,tilt)
	piece(wall*Vector3(SPLIT*.5,19.82,.36),Vector3(SPLIT+.3,.025,1.15),"6#8d8478",roof)
	for i in 9:
		piece(wall*Vector3(i*SPLIT/8.,19.45+.6*i/8.,.36),Vector3(.045,.06,1.12),"26211f",roof)
	for z: float in [.0,.45,.90]:
		bar(Vector3(-.1,19.50-z*.2+.04,z),Vector3(SPLIT+.1,20.10-z*.2+.04,z),.05,"26211f")
	# 창틀에 걸어 둔 철망과 화분, 우편함
	for i in 9:
		b(4.85+i*.095,16.85,.16,.012,.72,.012,"8f8a7e")
	for i in 7:
		b(5.23,16.5+i*.115,.165,.80,.012,.012,"8f8a7e")
	place_prop("mailbox_old",Vector3(5.0,17.58,.06))
	# 뒤 벽과 남쪽 옆벽, 지붕
	prism([at(0.,0.),at(SPLIT,0.),at(SPLIT,-3.2),at(0.,-3.2)],13.0,19.35,"6#5f3c30")

func at(x: float,z: float) -> Vector2:
	var p := wall*Vector3(x,0,z)
	return Vector2(p.x,-p.z)

# 벽 밑의 시멘트 둔덕, 블록과 화분, 담쟁이
func mound(lips: Array) -> void:
	var inverse := wall.affine_inverse()
	var rows := PackedVector3Array()
	for lip: Array in lips:
		var c := inverse*Vector3(lip[3],lip[5],-lip[4])
		if c.x> -.4 and c.x<5.8:
			rows.append(c)
	var bush: Mesh = preload("res://world/buildings/Border.gd").new().build(false,false)
	var under := preload("res://world/nature/Understory.gd").new()
	var fern: Mesh = under.fern()
	for i in range(1,rows.size()):
		var a := rows[i-1]
		var c := rows[i]
		for layer: Array in [[.19,.42,.40],[.34,.22,.24]]:
			span(wall*Vector3(a.x,a.y+layer[1]-.25,layer[0]),wall*Vector3(c.x,c.y+layer[1]-.25,layer[0]),layer[2],.55,"s#6f6656" if i%2 else "s#786f5e")
	var level := func(x: float) -> float:
		var y := 14.
		for r in rows:
			if r.x<=x:
				y = r.y
		return y+.44
	for item: Array in [[.5,.10,"9c5a3c"],[1.25,.11,"d8d5ca"],[2.0,.12,"9c5a3c"],[2.75,.12,"d5d2c6"],[3.45,.10,"a8a69c"],[4.15,.17,"b9bab2"]]:
		var y: float = level.call(item[0])
		var p := wall*Vector3(item[0],y+.12,.24)
		tube(tubes,p,item[1],.26,item[2])
		plant(bush if item[0]>3. else fern,p+Vector3.UP*.12,.55 if item[0]>3. else .8)
	for x: float in [1.7,2.35]:
		plant(fern,wall*Vector3(x,level.call(x)-.05,.22),1.25)
	for item: Array in [[4.75,.35],[5.15,-.30],[5.45,0.]]:
		var y: float = level.call(item[0])
		piece(wall*Vector3(item[0],y+.13,.26),Vector3(.39,.19,.15),"s#a09b8e",wall.basis*Basis(Vector3.BACK,item[1]))
	piece(wall*Vector3(5.62,level.call(5.6)+.10,.30),Vector3(.24,.24,.22),"c07a3e",wall.basis)

func plant(mesh: Mesh,foot: Vector3,size: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = foot
	node.rotation.y = foot.x*7.
	node.scale = Vector3.ONE*size
	node.visibility_range_end = 60.
	add_child(node)

# 계단 쪽이 박공인 회색 널벽 단층집
func grey_house() -> void:
	const EAVE := 19.62
	const PEAK := 20.72
	var mid := (SPLIT+LENGTH)*.5+.0
	var half := (LENGTH-SPLIT)*.5
	var profile := func(x: float) -> float: return lerpf(PEAK,EAVE,absf(x-mid)/half)
	var n := 24
	for i in n:
		var x := SPLIT+(i+.5)*(LENGTH-SPLIT)/n
		var high: float = minf(profile.call(x-.12),profile.call(x+.12))
		b(x,(FLOOR+high)*.5,.03,(LENGTH-SPLIT)/n+.002,high-FLOOR,.10,BOARD)
	b((SPLIT+LENGTH)*.5,16.4,.05,LENGTH-SPLIT,1.75,.16,CEMENT)
	b(8.6,FLOOR-.06,.42,3.4,.16,.72,"s#8e8879")
	# 박공 밑을 따라 가는 흰 테두리
	for side: float in [-1.,1.]:
		bar(Vector3(mid,PEAK-.05,.10),Vector3(mid+side*half,EAVE-.05,.10),.20,FASCIA)
	gable_roof(mid,half,PEAK,EAVE,-3.6,.62,TILE,FASCIA)
	# 두 짝 미닫이. 왼쪽은 방충망, 오른쪽은 무늬유리다.
	var left := 8.84-1.82
	var right := 8.84-.10
	b((left+right)*.5,18.10,.10,right-left+.10,1.98,.06,"bdbfbb")
	b(left+.43,18.10,.13,.80,1.84,.02,"6d7370")
	b(right-.43,18.10,.14,.80,1.84,.02,"363c40")
	b(right-.12,18.05,.15,.18,1.80,.01,"d4d3cb")
	for x: float in [left,(left+right)*.5,right]:
		b(x,18.10,.155,.045,1.96,.05,"c9cbc7")
	for y: float in [17.14,18.02,19.07]:
		b((left+right)*.5,y,.155,right-left,.045,.05,"c9cbc7")
	# 흰 창살을 댄 창과 작은 창
	pane(8.96,10.22,18.46,19.16,.10,2)
	for i in 8:
		b(9.0+i*.168,18.80,.30,.022,.94,.022,"e3e1d8")
	for y: float in [18.40,19.16]:
		b(9.59,y,.30,1.32,.03,.03,"e3e1d8")
	pane(10.42,11.05,18.52,19.05,.10,2,"e6e5de")
	# 우편함, 계량기, 환기 갓, 배관
	place_prop("hill_red_post",Vector3(6.62,18.42,.07))
	place_prop("meter_square",Vector3(6.31,18.53,.07),0.,"b6b8b2",.85)
	b(6.20,19.12,.12,.13,.20,.10,"d5d2c8")
	for item: Array in [[8.05,19.62],[8.86,19.80],[9.9,19.62]]:
		b(item[0],item[1],.17,.20,.20,.22,"85867f")
		b(item[0],item[1]-.13,.24,.17,.10,.10,"5e5f5a")
	bar(Vector3(8.80,17.2,.13),Vector3(8.80,19.6,.13),.03,"d5d2c8")
	bar(Vector3(8.80,19.42,.14),Vector3(11.2,19.38,.14),.028,"d5d2c8")
	cooler(11.15,17.55,.32)
	# 천을 덮은 상자 위의 화분
	b(9.75,17.42,.42,.62,.60,.42,"b9b8b2")
	plant(preload("res://world/buildings/Border.gd").new().build(false,false),wall*Vector3(9.75,17.74,.42),.45)
	prism([at(SPLIT,0.),at(LENGTH,0.),at(LENGTH,-3.2),at(SPLIT,-3.2)],16.4,EAVE,BOARD)

# 박공지붕: 앞으로 나온 처마와 박공널, 끝 기왓골
func gable_roof(mid: float,half: float,peak: float,eave: float,back: float,out: float,tile: String,board: String) -> void:
	var drop := (peak-eave)/half
	for side: float in [-1.,1.]:
		var over := half+.42
		var top := Vector3(mid,peak+.10,0.)
		var low := Vector3(mid+side*over,peak+.10-drop*over,0.)
		var length := top.distance_to(low)
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan(drop))
		var middle := (top+low)*.5+Vector3(0,0,(back+out)*.5)
		piece(wall*middle,Vector3(length,.10,out-back),tile,turn)
		piece(wall*(middle-Vector3.UP*.08),Vector3(length-.05,.05,out-back-.05),"8a8577",turn)
		piece(wall*Vector3(middle.x,middle.y-.06,out),Vector3(length,.20,.05),board,turn)
		var count := int((out-back)/.27)
		for i in count:
			piece(wall*Vector3(middle.x,middle.y+.065,out-.13-i*.27),Vector3(length,.05,.09),"4a4f53",turn)
	piece(wall*Vector3(mid,peak+.17,(back+out)*.5),Vector3(.24,.16,out-back+.05),"33373a",wall.basis)

# 단층집 뒤로 솟은 주황 갈색 두 층과 그 뒤 기와집
func rear_blocks() -> void:
	# 헐어 낸 집터 바닥. 비워 두면 땅이 뚫려 보인다.
	prism([Vector2(290.9,155.4),Vector2(289.8,155.2),Vector2(290.1,153.9),Vector2(278.6,150.9),Vector2(275.7,162.9),Vector2(286.3,166.0)],12.6,17.05,"s#6b6860")
	prism([at(1.6,-3.2),at(8.4,-3.2),at(8.4,-7.6),at(1.6,-7.6)],16.6,23.2,"2#8a5536")
	prism([at(1.4,-3.0),at(8.6,-3.0),at(8.6,-7.8),at(1.4,-7.8)],23.2,23.36,"6c4430")
	for y: float in [21.6,22.4]:
		b(5.0,y,-3.17,6.8,.03,.02,"6c4430")
	pane(2.2,3.9,20.3,21.35,-3.16,2)
	b(3.05,21.5,-2.95,2.1,.06,.5,"7a4f39")
	pane(6.2,7.4,21.6,22.5,-3.16,2)
	prism([at(0.,-7.6),at(11.2,-7.6),at(11.2,-11.2),at(0.,-11.2)],14.0,19.9,"2#a79f8d")
	prism([at(8.4,-3.2),at(11.6,-3.2),at(11.2,-7.6),at(8.4,-7.6)],16.6,19.3,"2#a79f8d")
	prism([at(8.3,-3.1),at(11.8,-3.1),at(11.4,-7.7),at(8.3,-7.7)],19.3,19.42,TILE)
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.RIGHT,side*.36)
		piece(wall*Vector3(5.6,20.32,-9.4+side*1.05),Vector3(11.8,.12,2.45),TILE,turn)
		for i in 42:
			piece(wall*Vector3(-.2+i*.283,20.40,-9.4+side*1.05),Vector3(.09,.05,2.45),"4a4f53",turn)
	b(5.6,20.80,-9.4,11.8,.18,.26,"33373a")
	for side: float in [0.03,11.17]:
		prism([at(side-.05,-7.8),at(side+.05,-7.8),at(side+.05,-11.0),at(side-.05,-11.0)],19.9,20.1,"2#a79f8d")
	# 뒤쪽 벽의 창. 골목 쪽에서 보이는 면이다.
	for x: float in [1.6,4.6,7.8]:
		b(x+.8,17.9,-11.24,1.7,1.1,.05,ALU)
		b(x+.8,17.9,-11.27,1.56,.96,.04,PANE)

# 동쪽 집의 박공벽. 몸체와 지붕은 기존 집을 쓴다.
func white_wall() -> void:
	const HIGH := 21.86
	var n := 36
	var w := 10.82
	for i in n:
		var x := (i+.5)*w/n
		var high := HIGH-1.72*absf(x-w*.5)/(w*.5)-.06
		# 남쪽 끝 1m는 아래층 앞벽이 물러난 자리다(PathHouse.gd). 위층만 덮는다.
		var foot := 17.55 if x>9.75 else 13.6
		b(x,(foot+high)*.5,.07,w/n+.002,high-foot,.10,WHITE_WALL)
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*atan(1.72/(w*.5)))
		var center := Vector3(w*.5+side*2.85,HIGH-.86+.04,.45)
		piece(wall*center,Vector3(6.05,.07,.86),"c9c3b2",turn)
		piece(wall*(center+Vector3(0,.02,.42)),Vector3(6.05,.17,.05),"d5d0c0",turn)
		piece(wall*(center+Vector3(0,.11,.0)),Vector3(6.05,.08,.92),TILE,turn)
		for i in 21:
			var s := -2.95+i*.29
			piece(wall*(center+turn.inverse()*Vector3.ZERO)+turn*Vector3(s,.17,.40),Vector3(.11,.09,.13),"4a4f53",turn)
		for i in 4:
			var x := w*.5+side*(.75+i*1.35)
			b(x,HIGH-1.72*absf(x-w*.5)/(w*.5)-.17,.40,.12,.15,.62,RAFTER)
	# 위층 미닫이와 기운 눈썹 처마
	b(4.1,18.72,.13,2.06,1.02,.04,"8a8374")
	pane(3.15,5.05,18.28,19.16,.13,2,"a59d8b")
	b(3.62,18.72,.175,.84,.76,.01,"c7bd9f")
	piece(wall*Vector3(4.1,19.42,.42),Vector3(2.5,.07,.62),"bdb39c",wall.basis*Basis(Vector3.RIGHT,.20))
	piece(wall*Vector3(4.1,19.47,.42),Vector3(2.56,.03,.66),"5d5a52",wall.basis*Basis(Vector3.RIGHT,.20))
	# 벽의 세로 줄눈과 때운 금
	for x: float in [1.8,3.6,5.4,7.2,9.0]:
		b(x,17.6,.125,.014,7.0,.01,"b3ac9b")
	b(w*.5,16.95,.125,w,.02,.01,"b3ac9b")
	for i in 16:
		var x0 := .8+i*.52
		var y0 := 17.72+.10*sin(i*1.9)+.05*sin(i*.7)
		var y1 := 17.72+.10*sin((i+1)*1.9)+.05*sin((i+1)*.7)
		bar(Vector3(x0,y0,.125),Vector3(x0+.52,y1,.125),.022,"aaa497")
	# 파란 함석 처마 둘
	for item: Array in [[2.0,4.4,16.95,.55],[7.0,9.7,16.62,.80]]:
		var m: float = (item[0]+item[1])*.5
		var turn := wall.basis*Basis(Vector3.RIGHT,.36)
		piece(wall*Vector3(m,item[2],.10+item[3]*.5),Vector3(item[1]-item[0],.035,item[3]),TIN_BLUE,turn)
		piece(wall*Vector3(m,item[2]-.03,.10+item[3]*.5),Vector3(item[1]-item[0]-.06,.04,item[3]-.06),"5b4634",turn)
		for i in 6:
			piece(wall*Vector3(lerpf(item[0]+.05,item[1]-.05,i/5.),item[2]+.025,.10+item[3]*.5),Vector3(.03,.025,item[3]),"3574aa",turn)
	# 검은 벽돌 타일과 나무 현관
	b(8.0,14.72,.135,3.4,1.85,.05,"5#2b2d33")
	for x: float in [6.28,9.70]:
		b(x,14.72,.15,.05,1.85,.06,"d0cabb")
	b(8.35,15.05,.15,2.1,2.5,.06,"5a3a24")
	b(8.72,15.02,.185,1.16,2.36,.04,"4#9a5a2a")
	for y: float in [14.4,15.1,15.75]:
		b(8.72,y,.215,1.1,.06,.02,"70401f")
	b(7.72,15.02,.185,.66,2.36,.04,"1e2022")
	for i in 5:
		b(7.46+i*.13,15.02,.215,.018,2.2,.015,"3a3c3e")
	for i in 7:
		b(7.72,14.1+i*.31,.22,.56,.018,.012,"3a3c3e")
	# 남쪽 끝 발코니: 하늘색 난간, 낡은 골판 지붕과 기둥
	b(10.55,17.30,.62,1.7,.14,1.1,"8f8676")
	b(10.55,17.22,.62,1.8,.05,1.2,TIN_BLUE)
	for i in 9:
		b(9.78+i*.195,17.82,1.10,.018,.90,.018,"7fb3bd")
	for y: float in [17.45,18.27]:
		b(10.55,y,1.10,1.6,.035,.035,"7fb3bd")
	for x: float in [9.80,11.3]:
		bar(Vector3(x,14.0,1.14),Vector3(x,19.5,1.10),.06,"5c5048")
	piece(wall*Vector3(10.6,19.55,.66),Vector3(2.0,.04,1.5),"6#6d5c4c",wall.basis*Basis(Vector3.RIGHT,.24))

# 계단과 흰 집 사이의 낮은 마당. 콘크리트 블록 담과 검은 쪽문, 다듬은 나무.
func yard() -> void:
	for i in 12:
		var x := 6.0+i*.40
		for row in 4:
			b(x+.2,13.75+row*.20,1.72,.39,.19,.14,["s#7d7a70","s#74716a","s#86837a"][(i*2+row)%3])
	b(8.4,14.60,1.72,4.9,.08,.20,"s#5f5b50")
	b(6.05,14.35,1.0,.14,1.5,1.45,"s#7a766b")
	# 북쪽 흙단을 받치는 담
	b(4.35,16.05,.95,.14,1.5,1.5,"s#6f6a5e")
	for i in 9:
		b(10.95,14.4,.42+i*.13,.02,1.05,.02,"26282a")
	for y: float in [13.95,14.90]:
		b(10.95,y,.95,.03,.035,1.25,"26282a")
	# 북쪽 끝 연보라 골함석 담
	b(.85,17.75,.42,2.1,1.55,.04,"6#aaa3b4")

# 꼭대기의 지붕 씌운 우물과 나무 안내판
func well(height: Callable) -> void:
	var y: float = height.call(Vector2(290.4,-164.6))
	if not is_finite(y):
		push_error("[town] 우물 앞 바닥 높이 없음")
		y = 17.15
	var x := Vector3(.985,0,-.17).normalized()
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(291.23,y,-165.45))
	const WOOD := ["4a3226","553a2b","41291f"]
	b(0,.10,0,1.16,.42,1.74,"s#8f897b")
	for i in 5:
		for side: float in [-1.,1.]:
			b(side*.42,.36+i*.075,0,.12,.066,1.4,"5#553a30" if i%2 else "5#4c342b")
			b(0,.36+i*.075,side*.66,.90,.066,.12,"5#553a30")
	b(0,.70,0,.74,.02,1.2,"15161a")
	for sx: float in [-.48,.48]:
		for sz: float in [-.74,.74]:
			b(sx,1.35,sz,.10,2.25,.10,WOOD[0])
			bar(Vector3(sx*.95,1.75,sz*.9),Vector3(sx*.45,2.45,sz*.9),.06,WOOD[1])
		for h: float in [.80,1.18]:
			b(sx,h,0,.07,.08,1.5,WOOD[1])
		for i in 7:
			b(sx,.99,-.57+i*.19,.04,.36,.045,WOOD[2])
		b(sx,2.42,0,.09,.12,1.95,WOOD[0])
	for sz: float in [-.74,.74]:
		for h: float in [.80,1.18,2.42]:
			b(0,h,sz,1.0,.08,.07,WOOD[1])
		for i in 4:
			b(-.30+i*.2,.99,sz,.045,.36,.04,WOOD[2])
	# 나무껍질을 이은 맞배지붕
	for side: float in [-1.,1.]:
		var turn := wall.basis*Basis(Vector3.BACK,-side*.62)
		piece(wall*Vector3(side*.44,2.78,0),Vector3(1.10,.07,2.35),"5a4536",turn)
		for i in 6:
			piece(wall*Vector3(side*(.10+i*.145),3.055-i*.103,0),Vector3(.19,.035,2.42),["6d5541","614a39","745c47"][i%3],turn)
		for sz: float in [-1.17,1.17]:
			piece(wall*Vector3(side*.44,2.74,sz),Vector3(1.14,.16,.05),WOOD[2],turn)
	b(0,3.12,0,.14,.12,2.5,"3f3027")
	b(0,2.60,0,.10,.10,1.9,WOOD[0])
	# 두레박과 사슬
	bar(Vector3(.05,1.9,.1),Vector3(.05,2.6,.1),.018,"55585a")
	tube(tubes,wall*Vector3(.05,1.78,.1),.12,.26,"7a5c3e")
	# 안내판. 글씨는 알아볼 수 없게 줄만 긋는다.
	var post := wall*Vector3(-.02,0,1.95)
	piece(post+Vector3.UP*.62,Vector3(.07,1.24,.07),"8a7458")
	var look := Basis(Vector3.UP,-1.15)
	piece(post+look*Vector3(0,1.22,.055),Vector3(.44,.52,.04),"a78c62",look)
	for i in 8:
		piece(post+look*Vector3(-.17+i*.048,1.22,.078),Vector3(.010,.40-.05*(i%3),.004),"6a5539",look)
	for side: float in [-1.,1.]:
		piece(post+look*Vector3(side*.13,1.53,0),Vector3(.32,.035,.14),"7d6748",look*Basis(Vector3.BACK,-side*.42))
	feet.append(post)
	wall = Transform3D.IDENTITY

# 우물 뒤에서 윗집으로 오르는 좁은 돌단과 블록 옹벽. 윗집 마당이라 오르지는 못한다.
func side_steps() -> void:
	var x := Vector3(.934,0,-.357)
	wall = Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),Vector3(290.15,0,-167.95))
	for i in 7:
		b(.45+i*.34,16.75+i*.10,.05,.36,1.0+i*.20,1.15,STONE[i%5])
	b(4.4,17.6,.05,3.4,1.6,1.15,"s#827c6e")
	b(3.3,18.25,-.90,6.3,2.55,.40,"s#6b6860")
	for i in 14:
		for row in 7:
			if row<2:
				if i%2==0:
					b(.0+i*.46+.23,17.10+row*.42,-.85,.90,.41,.62,STONE[(i+row*2)%5])
			else:
				b(.0+i*.46+(.23 if row%2 else 0.),17.72+(row-2)*.26,-.88,.45,.25,.50,["s#a49d8c","s#99927f","s#aba493"][(i+row)%3])
	bar(Vector3(.4,18.0,-.45),Vector3(2.7,19.35,-.45),.045,"77786f")
	for k in 3:
		bar(Vector3(.4+k*1.15,17.2+k*.68,-.45),Vector3(.4+k*1.15,18.0+k*.68,-.45),.045,"77786f")
	# 녹슨 틀 위의 골판 지붕
	for k in 4:
		bar(Vector3(.3+k*1.6,18.9,-.9),Vector3(.3+k*1.6,20.5,-.9),.06,"6f5244")
	piece(wall*Vector3(2.9,20.55,-.55),Vector3(5.8,.03,1.7),"6#a79a80",wall.basis*Basis(Vector3.RIGHT,.16))
	for z: float in [-1.3,-.5,.25]:
		bar(Vector3(0.,20.48-z*.16-.08,z),Vector3(5.8,20.48-z*.16-.08,z),.05,"8a5a40")
	wall = Transform3D.IDENTITY
	# 길가 흰 돌기둥
	piece(Vector3(288.35,17.85,-168.5),Vector3(.15,1.05,.15),"d3d0c6")
	feet.append(Vector3(288.35,17.4,-168.5))

# 녹슨 격자 전주와 계단 옆 콘크리트 전봇대, 선로 위로 내려가는 전선
func pylon() -> void:
	const RUSTY := "7a4f38"
	const GREY := "8f8d86"
	var foot := Vector3(290.95,13.2,-153.05)
	var turn := Basis(WEST_X,Vector3.UP,WEST_X.cross(Vector3.UP))
	var wide := func(h: float) -> float: return lerpf(.34,.15,h/14.6)
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			span(foot+turn*Vector3(sx*.34,0,sz*.34),foot+turn*Vector3(sx*.15,14.6,sz*.15),.06,.06,GREY)
	for i in 26:
		var y0 := i*.56
		var y1 := y0+.56
		var side := 1. if i%2 else -1.
		var a: float = wide.call(y0)
		var c: float = wide.call(y1)
		var tint := RUSTY if y0>9.5 else GREY
		for s: float in [-1.,1.]:
			span(foot+turn*Vector3(-side*a,y0,s*a),foot+turn*Vector3(side*c,y1,s*c),.03,.03,tint)
			span(foot+turn*Vector3(s*a,y0,-side*a),foot+turn*Vector3(s*c,y1,side*c),.03,.03,tint)
	var arms := [[8.3,1.0,GREY],[9.6,.85,GREY],[11.4,1.15,RUSTY],[12.3,1.3,RUSTY],[13.2,1.3,RUSTY],[14.1,1.05,RUSTY]]
	var tips: Array[Vector3] = []
	var across := turn.z
	for arm: Array in arms:
		var y: float = arm[0]
		var w: float = arm[1]
		for off: float in [-.12,.12]:
			span(foot+Vector3.UP*y+turn.x*off-across*w,foot+Vector3.UP*y+turn.x*off+across*w,.06,.09,arm[2])
		for s: float in [-1.,-.55,.55,1.]:
			var tip: Vector3 = foot+Vector3.UP*(y+.16)+across*w*s
			piece(tip,Vector3(.09,.22,.09),"4a3a32" if y>11. else "cfcabd")
			if y>11. and absf(s)==1. or y>13.:
				tips.append(tip+Vector3.UP*.1)
	var south := Vector3(303.6,14.6,-134.6)
	var north := Vector3(287.6,31.5,-186.)
	for i in tips.size():
		var side := across*((i%4)-1.5)*.55
		hang_wire(tips[i],south+side+Vector3.UP*(i>>2)*.55,.9)
		hang_wire(tips[i],north+side+Vector3.UP*(i>>2)*.5,.7)
	feet.append(foot)
	# 콘크리트 전봇대
	var pole := Vector3(297.95,11.6,-152.2)
	tube(tubes,pole+Vector3.UP*4.9,.13,10.4,"9b988f")
	for h: float in [5.6,8.8]:
		tube(tubes,pole+Vector3.UP*h,.145,.05,"6f6c64")
	piece(pole+Vector3.UP*9.6,Vector3(.9,.06,.07),"74746d",turn)
	hang_wire(pole+Vector3.UP*9.7,foot+Vector3.UP*8.4+across*.9,.35)
	hang_wire(pole+Vector3.UP*9.3,wall*Vector3(296.9,20.1,-157.4),.12)
	feet.append(pole)

func hang_wire(a: Vector3,c: Vector3,sag: float) -> void:
	# 가는 선이 바닥과 지붕에 또렷한 줄 그림자를 남기지 않도록 마을의 다른 전선과 같은 것을 쓴다.
	var line := HareStreetProps.new()
	line.name = "HungWire"
	add_child(line)
	line.wire(a,c,sag)
	line.finish()
