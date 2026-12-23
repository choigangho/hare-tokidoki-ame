extends "res://world/districts/east/ShrineLane.gd"
## 신사 아래 자갈 공터와 참배길 찻집. N081·N077·N073·N100 사진에서 읽었다. 높이와 뒤쪽 모습은 추정이다.
## 찻집 B2503은 이야기 장소라 자리와 역할을 그대로 두고, 지붕이 사라졌던 몸체를 사진의 골함석 집으로 다시 짓는다.
## 북쪽 두 층은 녹슨 흰 골함석, 남쪽 한 층은 갈색 골함석이고 비탈길 쪽 처마 밑에 무늬유리 미닫이가 있다.
## 바닥 자리와 담의 줄은 tools/world/tea_lane.py와 같다.
const LOT_Y := 20.40
const LANE_EDGE := [Vector2(299.95,188.78),Vector2(302.6,189.22),Vector2(305.0,189.45),Vector2(306.8,189.8),Vector2(308.6,190.4),Vector2(309.9,191.5),Vector2(310.1,193.0),Vector2(310.1,196.5),Vector2(310.05,199.8)]
const HIGH_EDGE := [Vector2(292.3,203.7),Vector2(294.7,204.45),Vector2(298.7,205.75),Vector2(302.6,206.95),Vector2(305.8,208.2),Vector2(306.7,206.),Vector2(309.3,203.7)]
const HIGH_TOP := [25.2,25.2,25.2,25.2,25.2,24.6,20.9]
const HOME_EDGE := [Vector2(294.4,194.7),Vector2(292.9,198.6),Vector2(292.3,200.6),Vector2(292.3,203.7)]
const HOME_TOP := [21.55,22.0,23.3,25.2]
const LOT_EDGE := [Vector2(310.05,203.2),Vector2(294.7,193.6),Vector2(295.1,192.7),Vector2(295.4,191.7),Vector2(295.8,190.8),Vector2(296.2,189.9),Vector2(296.3,189.2),Vector2(299.2,190.2)]
const SLOPE_WALL := [Vector2(313.0,191.9),Vector2(312.75,190.6),Vector2(312.95,189.5),Vector2(313.4,188.65),Vector2(313.9,187.7),Vector2(314.3,186.6),Vector2(314.65,185.6),Vector2(315.08,184.75)]
const TEA_AT := Vector3(312.39,0,-181.43)
const TEA_X := Vector3(-.273,0,-.962)
const NORTH_AT := Vector3(310.34,0,-188.65)
const NORTH_X := Vector3(-.98,0,.1975)
const SILL_Y := 19.10
const LOW_EAVE := 21.62
const HIGH_EAVE := 24.05
const HIGH_PEAK := 25.30
const TIN_BROWN := "6#8a5a33"
const TIN_WHITE := "r#d5d8d3"
const TIN_RED := "r#85532e"
const FENCE_DARK := "565a58"
static var rust_code: Shader

func part_material(tint: String) -> Material:
	if tint.begins_with("r#"):
		var mat := ShaderMaterial.new()
		mat.shader = rust_shader()
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		return mat
	return super.part_material(tint)

# 칠이 벗겨지며 못 자리와 이음에서 녹물이 흐른 골함석
func rust_shader() -> Shader:
	if not rust_code:
		rust_code = Shader.new()
		rust_code.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	vec2 q = vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	float a = q.x/.076*6.28318;
	float near = 1.-smoothstep(.012,.04,fwidth(q.x));
	float wave = sin(a);
	float row = fract(q.y/1.82)*1.82;
	vec2 cell = vec2(floor(q.x/1.9),floor(q.y/1.82));
	float fine = texture(grain,q*3.1).r-.37;
	// 줄마다 굵기와 길이가 다른 녹물
	float streak = .6*noise(vec2(q.x*23.,q.y*.5+cell.y*9.))+.4*noise(vec2(q.x*67.,q.y*1.1+cell.y*5.));
	float blot = .65*noise(q*vec2(.9,.55)+cell*3.7)+.35*noise(q*vec2(3.1,1.4));
	float old = step(.80,hash(cell+3.))*.75;
	float under = smoothstep(.15,1.75,row+1.1*(streak-.5));
	float nail = step(.80,noise(vec2(q.x*13.1,floor(row/.6)+cell.y*4.)));
	float drip = nail*(1.-smoothstep(.02,.34,.6-fract(row/.6)*.6))*.8;
	float rust = clamp(old*smoothstep(.12,.55,streak+.2)+smoothstep(.62,.80,blot*.55+streak*.45+.16*under)+smoothstep(.70,.86,streak)*under*.8+drip,0.,1.);
	vec3 paint = tint*(.92+1.4*fine+.10*wave*near);
	vec3 iron = mix(vec3(.17,.060,.025),vec3(.42,.16,.045),streak)*(1.+2.2*fine);
	vec3 col = mix(paint,iron,rust*.93);
	col *= mix(1.,.80+.20*wave,near);
	col *= 1.-.45*(1.-smoothstep(.0,.025+fwidth(q.y),row));
	ALBEDO = col;
	ROUGHNESS = mix(.62,.93,rust);
	vec3 side = normalize(cross(vec3(0.,1.,0.),n));
	vec3 bent = normalize(n+side*cos(a)*.55*near);
	NORMAL = normalize((VIEW_MATRIX*vec4(bent,0.)).xyz);
}"""
	return rust_code

func build_tea(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 73
	load_type()
	gear = HareStreetProps.new()
	gear.name = "TeaGear"
	add_child(gear)
	gravel_lot()
	high_stones()
	lane_blocks()
	slope_blocks()
	close("TeaLot_")
	frame(TEA_AT,TEA_X)
	tea_body()
	tea_roofs()
	close("TeaBody_")
	tea_door()
	tea_base()
	close("TeaDoor_")
	frame(NORTH_AT,NORTH_X)
	north_face()
	close("TeaNorth_")
	frame(FORK_AT,FORK_X)
	lean_shed()
	close("TeaShed_")
	east_house()
	lot_house()
	wall = Transform3D.IDENTITY
	wire_panels()
	finish_tubes(tubes,12)
	gear.finish()
	close("TeaSmall_")

# --- 자갈 공터와 담 ---------------------------------------------------------

func gravel_lot() -> void:
	var ring := PackedVector2Array(LANE_EDGE)
	ring.append(LOT_EDGE[0])
	for i in range(HIGH_EDGE.size()-1,-1,-1):
		ring.append(HIGH_EDGE[i])
	for i in range(HOME_EDGE.size()-2,-1,-1):
		ring.append(HOME_EDGE[i])
	for i in range(1,LOT_EDGE.size()):
		ring.append(LOT_EDGE[i])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_tangent(Plane(1,0,0,1))
	var index := Geometry2D.triangulate_polygon(ring)
	for k in range(0,index.size(),3):
		var tri := [ring[index[k]],ring[index[k+1]],ring[index[k+2]]]
		# 위에서 보아 시계 방향이 앞면이다.
		if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
			tri.reverse()
		for p: Vector2 in tri:
			tool.set_uv(p)
			tool.add_vertex(Vector3(p.x,LOT_Y+.02,-p.y))
	var node := MeshInstance3D.new()
	node.name = "TeaGravel"
	node.mesh = tool.commit()
	node.material_override = gen("gravel",1.5,false,"d6d2c8")
	add_child(node)
	# 찻길로 오르는 어귀의 시멘트 비탈
	for i in 3:
		var z := -200.45-i*1.03
		piece(Vector3(309.3,20.50,z),Vector3(1.82,.10,1.01),["s#8f8b80","s#87837a"][i%2],Basis(Vector3.BACK,.125))
	# 바퀴 자국 사이로 드러난 낮은 턱과 시멘트 경계
	for i in 9:
		piece(Vector3(307.7,LOT_Y+.03,-(193.4+i*1.02)),Vector3(.12,.09,1.0),["s#8b877d","s#7e7a70"][i%2])

func strip_sheet(line: Array,low: Array,high: Array,inward: float,lean: float,mat: Material,title: String) -> void:
	var cells := []
	var run := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*inward
		var long := a.distance_to(c)
		var pick := func(p: Vector2,y: float,out: float) -> Vector3: return Vector3(p.x+n.x*out,y,-p.y-n.y*out)
		cells.append([[pick.call(a,low[i],lean),pick.call(c,low[i+1],lean),pick.call(c,high[i+1],0.),pick.call(a,high[i],0.)],
			[Vector2(run,-low[i]),Vector2(run+long,-low[i+1]),Vector2(run+long,-high[i+1]),Vector2(run,-high[i])]])
		run += long
	sheet(cells if inward>0. else turned(cells),mat,title)

func high_stones() -> void:
	var low := HIGH_EDGE.map(func(_p: Vector2) -> float: return LOT_Y-.1)
	var skin := gen("p_stone_rubble",2.3,true,"e9e7e4")
	skin.normal_scale = 1.2
	strip_sheet(HIGH_EDGE,low,HIGH_TOP,-1.,.38,skin,"TeaHighWall")
	for i in HIGH_EDGE.size()-1:
		var a: Vector2 = HIGH_EDGE[i]
		var c: Vector2 = HIGH_EDGE[i+1]
		span(Vector3(a.x,HIGH_TOP[i]+.03,-a.y),Vector3(c.x,HIGH_TOP[i+1]+.03,-c.y),.62,.16,"s#b9b5a8")
	# 북동쪽 끝에서 찻길 턱과 만나는 자리
	piece(Vector3(309.62,20.45,-203.55),Vector3(.95,.95,.75),"s#a39f93",Basis(Vector3.UP,.72))
	var blocks := gen("p_block_cmu",2.0,true,"d9dbda")
	strip_sheet(HOME_EDGE,HOME_EDGE.map(func(_p: Vector2) -> float: return LOT_Y-.1),HOME_TOP,-1.,.06,blocks,"TeaHomeWall")
	for i in HOME_EDGE.size()-1:
		var a: Vector2 = HOME_EDGE[i]
		var c: Vector2 = HOME_EDGE[i+1]
		span(Vector3(a.x,HOME_TOP[i]+.03,-a.y),Vector3(c.x,HOME_TOP[i+1]+.03,-c.y),.34,.12,"s#a9a598")

# 골목 북쪽의 낮은 블록담과 네모 철망
func lane_blocks() -> void:
	const TOP := 20.74
	var skin := gen("p_block_cmu",2.0,true,"c2c1b8")
	var low := LANE_EDGE.map(func(p: Vector2) -> float: return 19.2 if p.y<193. else 19.6)
	var top := LANE_EDGE.map(func(_p: Vector2) -> float: return TOP)
	for side: float in [-1.,1.]:
		var line := []
		for i in LANE_EDGE.size():
			var a: Vector2 = LANE_EDGE[maxi(i-1,0)]
			var c: Vector2 = LANE_EDGE[mini(i+1,LANE_EDGE.size()-1)]
			var u := (c-a).normalized()
			line.append((LANE_EDGE[i] as Vector2)+Vector2(-u.y,u.x)*side*.13)
		strip_sheet(line,low,top,side,.0,skin,"TeaLaneBlocks")
	for i in LANE_EDGE.size()-1:
		var a: Vector2 = LANE_EDGE[i]
		var c: Vector2 = LANE_EDGE[i+1]
		span(Vector3(a.x,TOP+.04,-a.y),Vector3(c.x,TOP+.04,-c.y),.31,.12,"s#aaa69a")
	fence_line(LANE_EDGE,LANE_EDGE.map(func(_p: Vector2) -> float: return TOP+.08),1.42,FENCE_DARK)
	# 끝 기둥
	for p: Vector2 in [LANE_EDGE[0],LANE_EDGE[-1]]:
		piece(Vector3(p.x,20.6,-p.y),Vector3(.30,2.2,.30),"s#8f8b80")

# 직사각형 철망. 세로줄 5cm, 가로줄 15cm
func wire_panels() -> void:
	var code := Shader.new()
	code.code = """shader_type spatial;
render_mode cull_disabled;
varying vec2 q;
void vertex() { q = VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz)); }
void fragment() {
	vec2 p = q/vec2(.052,.152);
	vec2 w = fwidth(p);
	vec2 edge = abs(fract(p+.5)-.5);
	vec2 half_wire = vec2(.045,.018);
	vec2 wire = 1.-smoothstep(half_wire,half_wire+min(w*.5,vec2(.11)),edge);
	float cover = max(wire.x,wire.y)*(1.-smoothstep(.55,1.3,max(w.x,w.y)));
	if (cover<.42) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = vec3(.075,.082,.080);
	ROUGHNESS = .6;
	METALLIC = .3;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	var quad_mesh := QuadMesh.new()
	quad_mesh.material = mat
	var batch := MultiMesh.new()
	batch.mesh = quad_mesh
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = fences.size()
	for i in fences.size():
		batch.set_instance_transform(i,fences[i])
	var node := MultiMeshInstance3D.new()
	node.name = "TeaWire"
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 90.
	add_child(node)

# 비탈길 동쪽의 거뭇한 블록담. 북쪽으로 갈수록 한 단씩 높다.
func slope_blocks() -> void:
	var skin := gen("p_block_cmu",2.0,true,"9b998e")
	var tops := [21.10,21.10,21.10,20.90,20.90,20.65,20.65]
	for i in SLOPE_WALL.size()-1:
		var a: Vector2 = SLOPE_WALL[i]
		var c: Vector2 = SLOPE_WALL[i+1]
		var y: float = tops[i]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)*.08
		for side: float in [-1.,1.]:
			strip_sheet([a+n*side,c+n*side],[18.2,18.2],[y,y],side,0.,skin,"TeaSlopeWall")
		piece(Vector3((a.x+c.x)*.5,y+.03,-(a.y+c.y)*.5),Vector3(a.distance_to(c)+.08,.08,.22),"s#7e7b71",turn_of(a,c))
		piece(Vector3(c.x,(18.2+y)*.5,-c.y),Vector3(.17,y-18.2,.17),"s#6f6d64",turn_of(a,c))

# --- 찻집 --------------------------------------------------------------------

# 찻집 좌표: x는 동쪽 벽의 남쪽 모서리에서 북으로, z는 비탈길 쪽
func tea_body() -> void:
	# 남쪽 한 층
	prism([at(0,-5.62),at(2.98,-6.15),at(2.98,0),at(0,0)],18.0,LOW_EAVE,TIN_BROWN)
	prism([at(-1.76,-5.6),at(0,-5.66),at(0,-1.05),at(-1.76,-1.12)],18.0,LOW_EAVE,TIN_BROWN)
	# 처마에서 뒤로 올라가는 지붕 밑의 옆벽
	for k in 9:
		var z := -1.35-k*.5
		var y := low_roof(z)-.12
		b(.62,(LOW_EAVE+y)*.5-.05,z,4.70,y-LOW_EAVE+.1,.505,TIN_BROWN)
	# 북쪽 두 층
	prism([at(3.0,-6.2),at(7.5,-6.62),at(7.5,0),at(3.0,0)],18.0,HIGH_EAVE,TIN_RED)
	var mid := 5.25
	for k in 9:
		var t := (k+.5)/9.
		b(mid,lerpf(HIGH_EAVE,HIGH_PEAK,t),-3.24,4.5*(1.-t),(HIGH_PEAK-HIGH_EAVE)/9.+.01,6.44,TIN_RED)
	# 2층 동쪽 창과 물받이
	tin_window(5.05,22.75,.03,1.30,.86)
	b(5.05,23.34,.26,1.7,.05,.50,"4b3a30")
	pipe_at([Vector3(7.35,HIGH_EAVE-.05,.36),Vector3(7.35,HIGH_EAVE-.35,.08),Vector3(7.35,19.2,.07)],.034,"d9d6cb")
	pipe_at([Vector3(.12,LOW_EAVE-.14,.60),Vector3(.12,LOW_EAVE-.40,.08),Vector3(.12,19.2,.07)],.038,"d9d6cb")

func tin_window(x: float,y: float,z: float,w: float,h: float) -> void:
	b(x,y,z+.02,w+.12,h+.12,.06,"b7b8b0")
	b(x,y,z+.05,w,h,.03,"4a5552")
	b(x,y,z+.075,.05,h,.03,"b7b8b0")
	b(x,y-h*.5-.06,z+.07,w+.18,.04,.12,"a6a79f")

func low_roof(z: float) -> float:
	return lerpf(LOW_EAVE-.10,22.95,clampf((.72-z)/6.75,0.,1.))

func tea_roofs() -> void:
	# 남쪽: 비탈길로 낮게 드리운 외쪽 함석지붕
	var skin := gen("p_tin_rust",2.6,true,"9a7466")
	var cells := []
	for i in 6:
		var x0 := -2.12+i*.86
		var x1 := minf(x0+.86,3.02)
		cells.append([[Vector3(x0,low_roof(.72),.72),Vector3(x0,low_roof(-6.03),-6.03),Vector3(x1,low_roof(-6.03),-6.03),Vector3(x1,low_roof(.72),.72)],
			[Vector2(x0,0),Vector2(x0,-6.9),Vector2(x1,-6.9),Vector2(x1,0)]])
	sheet(cells,skin,"TeaLowTin")
	for i in 39:
		var x := -2.08+i*.132
		bar(Vector3(x,low_roof(.74)+.012,.74),Vector3(x,low_roof(-6.03)+.012,-6.03),.040,["54392e","634536","493229","6e4b38"][(i*7+i/5)%4])
	b(.45,low_roof(.70)-.09,.68,5.1,.12,.05,"33261e")
	# 처마 안쪽의 검은 서까래와 널
	for i in 13:
		var x := -2.0+i*.41
		bar(Vector3(x,low_roof(.66)-.10,.66),Vector3(x,low_roof(-1.02)-.10,-1.02),.07,"2e231c")
	pipe_at([Vector3(-2.12,LOW_EAVE-.10,.80),Vector3(3.0,LOW_EAVE-.06,.80)],.042,"cfcabd")
	pipe_at([Vector3(-1.95,LOW_EAVE-.12,.78),Vector3(-1.88,LOW_EAVE-.45,.50),Vector3(-1.86,18.5,.46)],.036,"bfc3c2")
	# 북쪽 두 층의 기와
	gable_roof(5.25,2.25,HIGH_PEAK,HIGH_EAVE,-7.05,.52,TILE,"5b4636")
	pipe_at([Vector3(7.75,HIGH_EAVE-.10,.5),Vector3(7.75,HIGH_EAVE-.14,-7.0)],.036,"b9b6aa")

# 처마 밑 안으로 물러난 미닫이 두 짝. 아래는 무늬유리, 위는 맑은 유리
func tea_door() -> void:
	const Z := -1.02
	const HIGH := 2.18
	b(-.88,SILL_Y+HIGH*.5,Z,1.76,HIGH,.06,"2a1f18")
	for x: float in [-1.70,-.88,-.06]:
		b(x,SILL_Y+HIGH*.5,Z+.06,.10,HIGH,.10,"3b2a1f")
	b(-.88,SILL_Y+HIGH+.04,Z+.05,1.80,.14,.14,"3b2a1f")
	b(-.88,SILL_Y+.03,Z+.08,1.72,.07,.16,"4a3a2c")
	# 잎무늬 유리. 뒤가 비치지 않고 하늘빛을 뿌옇게 되돌린다.
	var leaf_glass := gen("p_glass_leaf",.6,true,"cdc8b6")
	leaf_glass.normal_scale = 2.4
	leaf_glass.roughness = .30
	leaf_glass.metallic_specular = .6
	leaf_glass.emission_enabled = true
	leaf_glass.emission = Color("d8a85c")
	leaf_glass.emission_energy_multiplier = .04
	# 오른쪽 문짝 윗부분은 갈아 끼운 맑은 유리다. 이야기 c4_03에서 문 앞에 선 사람이 비친다.
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color("1c211e")
	clear.roughness = .05
	clear.metallic_specular = .9
	const WOOD := "3a2a1e"
	for leaf in 2:
		var mid := -1.30+leaf*.83
		var z := Z+.055+leaf*.035
		for part: Array in [[.20,.98,leaf_glass],[.98,2.10,[leaf_glass,clear][leaf]]]:
			var at := [Vector2(-.38,part[0]),Vector2(.38,part[0]),Vector2(.38,part[1]),Vector2(-.38,part[1])]
			sheet(turned([[at.map(func(p: Vector2) -> Vector3: return Vector3(mid+p.x,SILL_Y+p.y,z)),at.map(func(p: Vector2) -> Vector2: return Vector2(mid+p.x+leaf*.23,-p.y))]]),part[2],"TeaGlass")
		for x: float in [-.38,-.19,0.,.19,.38]:
			var wide := .055 if absf(x)>.3 else .026
			b(mid+x,SILL_Y+1.10,z+.018,wide,2.02,.028,WOOD)
		b(mid,SILL_Y+.13,z+.019,.80,.17,.030,WOOD)
		b(mid,SILL_Y+.47,z+.018,.76,.022,.024,WOOD)
		b(mid,SILL_Y+.98,z+.020,.80,.055,.030,WOOD)
		b(mid,SILL_Y+2.09,z+.020,.80,.06,.030,WOOD)
	# 문 위의 알전구, 작은 나무 간판, 영업 팻말
	bar(Vector3(-.88,LOW_EAVE-.02,-.35),Vector3(-.88,LOW_EAVE-.20,-.35),.012,"24211e")
	var bulb := SphereMesh.new()
	bulb.radius = .05
	bulb.height = .11
	var lamp := MeshInstance3D.new()
	lamp.name = "TeaBulb"
	lamp.mesh = bulb
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color("f4ead2")
	warm.emission_enabled = true
	warm.emission = Color("ffdca0")
	warm.emission_energy_multiplier = .6
	lamp.material_override = warm
	lamp.transform = wall*Transform3D(Basis.IDENTITY,Vector3(-.88,LOW_EAVE-.26,-.35))
	add_child(lamp)
	b(.42,20.62,.085,.40,1.05,.05,"5a412d")
	b(.42,20.62,.115,.34,.99,.012,"6b4f37")
	for i in 2:
		paint(["喫","茶"][i],.42,20.94-i*.21,.125,.15,"efe3c4")
	for i in 4:
		paint("石だたみ"[i],.42,20.53-i*.115,.125,.095,"efe3c4")
	b(-1.30,SILL_Y+1.42,Z+.135,.24,.13,.012,"efe6cf")
	paint("準備中",-1.30,SILL_Y+1.42,Z+.143,.060,"5a3324")

func ledge_top(x: float) -> float:
	return maxf(19.06,lerpf(19.06,19.62,(x-5.2)/2.3))

# 벽 밑의 자연석 턱. 돌 위로 시멘트를 울퉁불퉁하게 발라 넘겼고, 그 안쪽 흙에 깨진 돌과 엎어 둔 화분이 놓였다(N100).
func tea_ledge() -> void:
	const FROM := .06
	const STEP := .11
	const COUNT := 68
	var wave := FastNoiseLite.new()
	wave.seed = 100
	wave.frequency = 1.1
	var stone := gen("p_stone_yatsumi",1.9,true)
	stone.normal_scale = 1.6
	var cement := gen("p_mortar_spray",1.4,true,"d8d2c4")
	var soil := gen("p_mortar_spray",.7,true,"a08a6c")
	var faces := [[],[],[]]
	var rows := []
	for i in COUNT+1:
		var x := FROM+i*STEP
		var low := lerpf(18.0,19.0,clampf(x/7.5,0.,1.))-.4
		var top := ledge_top(x)+.03*wave.get_noise_1d(x*2.3)
		var bulge := .69+.035*wave.get_noise_1d(x*1.7+40.)
		# 시멘트가 흘러내린 아래 끝
		var drip := top-.13-.10*(wave.get_noise_1d(x*2.9+90.)+.35)
		rows.append([Vector3(x,low,bulge+.05),Vector3(x,drip,bulge),Vector3(x,drip+.005,bulge+.022),Vector3(x,top-.045,bulge+.004),
			Vector3(x,top-.008,bulge-.05),Vector3(x,top,bulge-.11),Vector3(x,top-.012,.44+.03*wave.get_noise_1d(x*3.7+200.)),Vector3(x,top-.05,.40+.03*wave.get_noise_1d(x*3.7+200.)),Vector3(x,top-.03,0.)])
	for i in COUNT:
		for k in 8:
			var points := [rows[i][k],rows[i+1][k],rows[i+1][k+1],rows[i][k+1]]
			var uvs := points.map(func(p: Vector3) -> Vector2: return Vector2(p.x,-p.y-(.75-p.z)*(1. if k>3 else 0.)))
			faces[0 if k==0 else (2 if k==7 else 1)].append([points,uvs])
	# 문 쪽 옆면
	var end: Array = rows[0]
	for k in 7:
		var side := [Vector3(FROM,end[k].y,0.),end[k],end[k+1],Vector3(FROM,end[k+1].y,0.)]
		faces[0 if k==0 else 1].append([side,side.map(func(p: Vector3) -> Vector2: return Vector2(p.z,-p.y))])
	for i in 3:
		sheet(turned(faces[i]),[stone,cement,soil][i],"TeaLedge")
	# 엎어 둔 테라코타 화분
	var pot := MeshInstance3D.new()
	var body := CylinderMesh.new()
	body.top_radius = .095
	body.bottom_radius = .135
	body.height = .24
	body.radial_segments = 20
	body.rings = 1
	pot.name = "TeaPot"
	pot.mesh = body
	pot.material_override = part_material("s#a3674f")
	pot.transform = wall*Transform3D(Basis(Vector3(0,0,1),.05),Vector3(1.12,19.14,.26))
	add_child(pot)
	# 판돌, 붉은 벽돌, 흰 돌 조각. 놓인 방향과 기운 정도가 저마다 다르다.
	var luck := RandomNumberGenerator.new()
	luck.seed = 77
	for bit: Array in [[.62,.24,.30,.035,.24,"s#5c5f5e"],[.86,.42,.13,.06,.09,"s#a39b88"],[1.36,.22,.19,.09,.13,"s#cfcabd"],[1.42,.40,.24,.03,.17,"s#565a5a"],
			[1.66,.30,.22,.06,.10,"s#b98f7c"],[1.60,.47,.16,.05,.09,"s#a8604c"],[2.42,.42,.21,.06,.10,"s#a8604c"],[2.50,.20,.14,.07,.11,"s#aaa18d"],
			[3.42,.36,.20,.06,.10,"s#9a5a48"],[4.30,.30,.26,.05,.18,"s#6a6b66"],[4.62,.40,.15,.07,.11,"s#b3a995"],[5.0,.26,.21,.06,.10,"s#a8604c"]]:
		var turn := Basis(Vector3.UP,luck.randf_range(-.9,.9))*Basis(Vector3.RIGHT,luck.randf_range(-.16,.16))*Basis(Vector3.BACK,luck.randf_range(-.14,.14))
		piece(wall*Vector3(bit[0],ledge_top(bit[0])-.035+bit[3]*.5,bit[1]),Vector3(bit[2],bit[3],bit[4]),bit[5],wall.basis*turn)

# 석축 위의 시멘트 턱, 문 앞의 네 단, 화분
func tea_base() -> void:
	for item: Array in [[.34,.86,18.46],[.06,.34,18.68],[-.22,.06,18.89],[-1.02,-.22,SILL_Y]]:
		b(-.88,(17.6+item[2])*.5,(item[0]+item[1])*.5,1.62,item[2]-17.6,item[1]-item[0]+.02,["s#8d897e","s#99958a"][int(item[2]*10.)%2])
	b(-1.85,18.35,.05,.34,1.6,1.3,"s#a5a196")
	tea_ledge()
	gear.put("pot_geranium",wall*Transform3D(Basis.from_scale(Vector3.ONE*1.1),Vector3(2.05,19.05,.34)),"efe6d8")
	gear.put("planter_empty",wall*Transform3D(Basis(Vector3.UP,PI*.5+.05),Vector3(2.95,19.05,.32)),"efe6d8")
	gear.put("pot_shrub",wall*Transform3D(Basis.IDENTITY,Vector3(3.8,19.06,.32)),"dcd8cf")
	# 비탈길 쪽 갈색 골판의 이음과 작은 환기 덮개
	b(1.5,20.4,.03,.06,2.4,.03,"5a3b26")
	hang("vent_hood",2.45,20.95,.02,"b9b4a6")
	hang("meter_dial",.75,19.95,.03)

# --- 골목 쪽 녹슨 벽 -----------------------------------------------------------

# x는 북동 모서리에서 서쪽으로
func north_face() -> void:
	b(3.27,21.3,.03,6.56,5.5,.07,TIN_WHITE)
	# 녹물 진 문짝 판과 아래의 덧댄 널
	b(.95,20.75,.09,1.62,2.1,.05,"r#dfe2dc")
	b(.95,21.83,.12,1.72,.07,.10,"54301f")
	b(1.80,20.80,.12,.06,2.1,.08,"54301f")
	b(.45,20.05,.14,.78,.75,.03,"4#8a6b48")
	# 살창
	b(2.75,20.92,.10,1.62,.62,.06,"c9cbc4")
	b(2.75,20.92,.14,1.50,.50,.02,"4b5d58")
	b(2.75,21.27,.24,1.86,.06,.34,"5a3a28")
	for i in 14:
		b(1.98+i*.118,20.92,.25,.030,.70,.030,"dcdcd4")
	for y: float in [20.60,21.24]:
		b(2.75,y,.25,1.66,.035,.035,"dcdcd4")
	# 우편함, 유리문과 고창, 흰 창살
	b(3.80,20.95,.14,.24,.26,.18,"a83a2c")
	b(3.80,21.01,.235,.17,.03,.01,"33211b")
	b(4.42,20.55,.09,.82,1.95,.05,"a9b0ae")
	b(4.42,20.98,.12,.62,.80,.02,"5d7570")
	b(4.42,20.10,.12,.62,.62,.02,"8f9896")
	for x: float in [4.12,4.72]:
		b(x,21.78,.09,.50,.36,.05,"b9bab2")
		b(x,21.78,.12,.40,.26,.02,"53635f")
	b(5.32,20.85,.09,.80,1.05,.05,"a7aaa3")
	b(5.32,20.85,.11,.70,.95,.02,"4c5b57")
	for i in 7:
		b(5.02+i*.10,20.85,.17,.024,1.0,.024,"dedfd8")
	# 처마 겸 가림판과 2층 창
	b(4.75,22.12,.32,2.3,.05,.58,"6b4a38")
	for x: float in [3.75,5.75]:
		bar(Vector3(x,21.80,.07),Vector3(x,22.08,.50),.045,"4d382b")
	tin_window(4.65,23.05,.06,1.55,.95)
	b(4.65,23.66,.28,1.9,.05,.46,"5a4232")
	tin_window(1.35,23.05,.06,1.05,.80)
	# 배관과 계량기
	pipe_at([Vector3(6.35,HIGH_EAVE-.15,.10),Vector3(6.35,19.6,.10)],.040,"cfcabd")
	pipe_at([Vector3(.15,20.12,.16),Vector3(3.3,20.16,.16),Vector3(3.45,20.02,.16),Vector3(3.95,20.0,.16)],.045,PVC)
	pipe_at([Vector3(3.55,20.45,.13),Vector3(3.55,19.7,.13)],.035,PVC)
	hang("meter_box",.18,21.45,.07,"c9cdcc")
	hang("meter_gas",5.95,19.62,.08)
	# 벽 밑의 시멘트 턱
	for i in 7:
		b(.47+i*.94,19.40-.03*i,.32,.93,.90,.62,["s#77746a","s#6d6a60","s#807c71"][i%3])
	for x: float in [.4,1.6,2.8,4.0,5.2,6.2]:
		feet.append(wall*Vector3(x,19.7,.30))

# 두 집 사이를 메운 갈색 널 헛간(N077). s는 ShrineLane의 줄이다.
func lean_shed() -> void:
	const TOP := 21.20
	prism([at(17.02,1.66),at(19.45,2.02),at(19.45,4.3),at(17.02,4.3)],18.6,TOP,"6#6e4c30")
	b(18.25,20.5,1.80,.75,.72,.05,WOOD_FRAME)
	b(18.25,20.5,1.77,.62,.60,.04,"47524e")
	var cells := []
	cells.append([[Vector3(16.95,TOP+.02,1.25),Vector3(16.95,TOP+.75,4.4),Vector3(19.65,TOP+.75,4.4),Vector3(19.65,TOP-.02,1.58)],[Vector2(0,0),Vector2(0,-3.2),Vector2(2.7,-3.2),Vector2(2.7,0)]])
	sheet(cells,gen("p_tin_rust",2.6,true,"a99a8c"),"TeaShedTin")
	for i in 20:
		var s := 17.0+i*.136
		bar(Vector3(s,TOP+.03,1.26+.122*(s-16.95)),Vector3(s,TOP+.765,4.4),.038,["7b6a5e","6a574c","8a7a6c"][i%3])
	pipe_at([Vector3(16.95,TOP-.05,1.22),Vector3(19.6,TOP-.09,1.53)],.040,"4a443e")
	pipe_at([Vector3(18.95,TOP-.1,1.62),Vector3(18.95,19.5,1.86)],.045,PVC)
	pipe_at([Vector3(17.35,TOP+.1,1.95),Vector3(17.30,24.6,1.99)],.055,"d3cfc0")
	tube(tubes,wall*Vector3(17.30,24.66,1.99),.10,.14,"8a7a63")
	b(17.55,19.98,1.50,.56,.88,.50,"e6e6e2")
	b(17.55,20.44,1.50,.58,.04,.52,"cfd4d6")
	for s: float in [17.5,18.2,18.9,19.4]:
		feet.append(wall*Vector3(s,19.5,1.75))

# --- 비탈길 동쪽의 기와집 B2119 ------------------------------------------------

func east_house() -> void:
	for item: Array in [[Vector3(314.86,0,-192.75),Vector3(.409,0,.912),11.11,[[.45,2.9],[5.1,10.7]]],[Vector3(319.41,0,-182.61),Vector3(.914,0,-.405),9.9,[[.4,5.6],[6.3,9.4]]]]:
		frame(item[0],item[1])
		var long: float = item[2]
		b(long*.5,20.75,.09,long,5.3,.10,"2#dcd8cc")
		b(long*.5,23.36,.16,long+.1,.20,.16,"3a2f27")
		b(long*.5,21.02,.16,long+.1,.12,.12,"3a2f27")
		var posts := int(long/1.85)
		for i in posts+1:
			b(clampf(i*long/posts,.08,long-.08),21.0,.15,.14,4.8,.10,"40342b")
		for part: Array in item[3]:
			var x0: float = part[0]
			var x1: float = part[1]
			# 어두운 살을 촘촘히 댄 덧문과 그 위의 낮은 창
			b((x0+x1)*.5,21.92,.22,x1-x0,1.62,.05,"4#38332e")
			var n := int((x1-x0)/.105)
			for i in n:
				b(x0+(i+.5)*(x1-x0)/n,21.92,.255,.045,1.60,.03,"4a433c")
			for y: float in [21.14,22.72]:
				b((x0+x1)*.5,y,.26,x1-x0+.06,.07,.06,"2e2824")
			b((x0+x1)*.5,23.0,.18,x1-x0,.40,.05,"d6d3c8")
			var panes := maxi(2,roundi((x1-x0)/.95))
			for i in panes:
				b(x0+(i+.5)*(x1-x0)/panes,23.0,.21,(x1-x0)/panes-.08,.30,.02,"56625f")
		close("TeaEast_")

# --- 공터 동쪽의 집 B2113 -------------------------------------------------------

# 공터에서 보이는 서쪽 면(N077·N081). 두 층 흰 박공 앞에 낮은 흰 박공과 갈색 널 헛간이 붙었다.
# 옛 앞벽과 평평한 지붕은 tools/world/tea_lane.py의 ANNEX에서 걷는다. 헛간의 남쪽 현관은 그대로 둔다.
func lot_house() -> void:
	const FOOT := 20.35
	const PEAK := 25.35
	const EAVE := 23.15
	const MID := 3.55
	const HALF := 3.45
	const SHED := 7.05
	const LONG := 11.17
	const SHED_EAVE := 23.82
	var lime := gen("p_shikkui",2.4,true,"fffcf2")
	# 뒤의 두 층 박공. x는 북쪽 모서리에서 남쪽으로 잰다.
	frame(Vector3(312.49,0,-208.07),Vector3(.3398,0,.9405))
	var high := []
	for part: Array in [[-.02,26.52,4.89,28.56],[4.89,28.56,9.42,26.62]]:
		high.append([[Vector3(part[0],22.6,.15),Vector3(part[2],22.6,.15),Vector3(part[2],part[3],.15),Vector3(part[0],part[1],.15)],
			[Vector2(part[0],-22.6),Vector2(part[2],-22.6),Vector2(part[2],-part[3]),Vector2(part[0],-part[1])]])
	sheet(high,lime,"LotHouseHigh")
	# 남쪽 모서리에서 꺾인 벽도 같은 회벽으로 덮는다.
	b(9.67,25.05,.22,.60,2.86,.54,"2#b9b5aa")
	b(9.67,26.54,.22,.74,.10,.68,"43484c")
	b(.02,24.6,.12,.12,3.9,.12,"40342b")
	b(4.89,27.55,.18,.62,.42,.05,"4a3f35")
	for i in 5:
		b(4.89,27.40+i*.075,.22,.54,.03,.03,"6b5d4e")
	close("LotHouse_")
	# 앞의 낮은 박공. 길과 나란한 앞면을 쓴다.
	frame(Vector3(312.49,0,-208.07),Vector3(.0098,0,1.))
	var low := []
	for part: Array in [[.0,EAVE,MID,PEAK],[MID,PEAK,SHED,PEAK-(PEAK-EAVE)*(SHED-MID)/HALF]]:
		low.append([[Vector3(part[0],FOOT,.03),Vector3(part[2],FOOT,.03),Vector3(part[2],part[3],.03),Vector3(part[0],part[1],.03)],
			[Vector2(part[0],-FOOT),Vector2(part[2],-FOOT),Vector2(part[2],-part[3]),Vector2(part[0],-part[1])]])
	sheet(low,lime,"LotHouseLow")
	gable_roof(MID,HALF,PEAK,EAVE,-2.75,.30,"43484c","4a3b30")
	# 물이 튀어 바랜 밑동과 합판을 댄 문
	b(3.5,20.72,.06,7.0,.62,.07,"s#7d796f")
	b(3.95,21.62,.09,2.15,2.0,.06,"4#a88a62")
	for x: float in [2.85,3.95,5.05]:
		b(x,21.62,.13,.07,2.04,.04,"7d6345")
	b(3.95,22.66,.13,2.3,.08,.08,"5f4a36")
	b(5.95,21.60,.05,1.25,1.95,.05,"2c2723")
	b(5.95,22.62,.12,1.45,.12,.12,"4a3b30")
	b(1.45,22.55,.07,.95,.75,.06,"5a4a3c")
	b(1.45,22.55,.10,.83,.63,.02,"56625f")
	for i in 6:
		b(1.10+i*.14,22.55,.14,.03,.74,.03,"4a3b30")
	# 갈색 세로널 헛간
	b((SHED+LONG)*.5,(FOOT+SHED_EAVE)*.5,-.02,LONG-SHED,SHED_EAVE-FOOT,.12,"4#6b4a34")
	for i in 14:
		b(SHED+.22+i*.295,(FOOT+SHED_EAVE)*.5,.055,.045,SHED_EAVE-FOOT-.1,.03,"4#58402f")
	b((SHED+LONG)*.5,20.55,.07,LONG-SHED+.04,.42,.10,"s#77736a")
	for x: float in [SHED+.06,9.1,LONG-.05]:
		b(x,(FOOT+SHED_EAVE)*.5,.06,.12,SHED_EAVE-FOOT,.08,"403024")
	b((SHED+LONG)*.5,22.85,.06,LONG-SHED,.09,.07,"403024")
	b(8.1,21.72,.07,1.25,.72,.05,"403024")
	b(8.1,21.72,.10,1.12,.60,.02,"4f5b57")
	for i in 8:
		b(7.60+i*.143,21.72,.14,.03,.70,.03,"5b4433")
	# 남쪽 옆면의 위쪽. 지붕이 뒤로 갈수록 높아 생기는 세모를 널로 메운다.
	var rise := .24
	var cells := []
	cells.append([[Vector3(LONG+.02,SHED_EAVE-.12,.0),Vector3(LONG+.02,SHED_EAVE-.12,-2.85),Vector3(LONG+.02,SHED_EAVE+rise*2.85,-2.85),Vector3(LONG+.02,SHED_EAVE,.0)],[Vector2(0,0),Vector2(2.85,0),Vector2(2.85,-.8),Vector2(0,-.12)]])
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("5e3b25")
	dark.roughness = .9
	sheet(cells,dark,"LotHouseCheek")
	# 헛간 지붕
	var turn := wall.basis*Basis(Vector3.RIGHT,atan(rise))
	var deep := 4.1
	var middle := Vector3((SHED+LONG)*.5+.12,SHED_EAVE+.09-rise*(-1.6),-1.6)
	piece(wall*middle,Vector3(LONG-SHED+.55,.09,deep),"43484c",turn)
	piece(wall*(middle-Vector3.UP*.075),Vector3(LONG-SHED+.50,.05,deep-.05),"4f3b2a",turn)
	for i in 17:
		var x := SHED-.10+i*.277
		piece(wall*Vector3(x,middle.y+.06,middle.z),Vector3(.08,.05,deep),"4c5256",turn)
	b((SHED+LONG)*.5+.12,SHED_EAVE-.02-rise*.42,.46,LONG-SHED+.5,.10,.10,"8d8a80")
	pipe_at([Vector3(SHED+.12,SHED_EAVE-.15,.40),Vector3(SHED+.12,SHED_EAVE-.35,.14),Vector3(SHED+.12,20.4,.14)],.035,"b9b5a8")
	# 벽에 기대 둔 널과 상자
	for i in 5:
		piece(wall*Vector3(9.55+i*.17,21.20,.22-.01*i),Vector3(.15,1.55+.12*(i%3),.03),["4#8a6a48","4#6e5138","4#97795a"][i%3],wall.basis*Basis(Vector3.RIGHT,-.10))
	gear.put("crate_empty",wall*Transform3D(Basis(Vector3.UP,.06),Vector3(9.0,20.50,.32)),"ffffff")
	gear.put("crate",wall*Transform3D(Basis(Vector3.UP,-.05),Vector3(8.42,20.50,.31)),"ffffff")
	gear.put("crate_empty",wall*Transform3D(Basis(Vector3.UP,.09),Vector3(8.44,20.81,.31)),"e6dccb")
	# 북쪽 옆집 턱이 40cm 높다. 떠 보이던 판 밑을 시멘트 턱으로 막는다.
	piece(Vector3(312.0,20.63,-203.27),Vector3(1.02,.49,.06),"s#99958a",Basis(Vector3(-.942,0,-.335),Vector3.UP,Vector3(-.335,0,.942)))
	hang("meter_box",6.75,22.0,.07,"c9cdcc")
	# 낮은 처마 끝과 기대 둔 물건에 몸이 겹치지 않게 막는다.
	for x: float in [-.25,.25,.75,8.42,9.0,9.6,10.2]:
		feet.append(wall*Vector3(x,22. if x<1. else FOOT,.22))
	close("LotShed_")

# 크기가 제각각인 화강암을 맞물려 쌓은 석축. 돌은 재질(tools/world/lane_skins.py)로 그리고 면은 조금씩 배를 내민다.
# low와 high는 꺾인 점마다의 높이, inward 쪽이 길을 보는 면, lean은 바닥이 앞으로 나온 거리, rows는 돌 단 수다.
# soot는 발치에 낀 검은 물때의 짙기다.
# near는 앞뒤로 이어지는 다른 석축의 점이다. 넣으면 두 석축이 모서리에서 틈 없이 만난다.
func granite(line: Array,low: Array,high: Array,inward: float,lean: float,rows: int,title: String,key := "p_stone_ishigaki",tint := "ffffff",near := [],soot := 0.) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = .55
	var tall := 0.
	for i in line.size():
		tall += (high[i]-low[i])/line.size()
	# 재질 한 장은 2.6 m에 다섯 단이다.
	var skin := gen(key,clampf(tall/rows*5.,2.0,3.2),true,tint)
	skin.normal_scale = 1.2
	skin.vertex_color_use_as_albedo = soot>0.
	var run := absf(hash(title)%97)*.27
	var outs := []
	for i in line.size():
		var from: Vector2 = line[i-1] if i>0 else (near[0] if near and near[0] else 2.*line[0]-line[1])
		var to: Vector2 = line[i+1] if i<line.size()-1 else (near[1] if near and near[1] else 2.*line[i]-line[i-1])
		var u: Vector2 = (line[i]-from).normalized()
		var w: Vector2 = (to-line[i]).normalized()
		var n := Vector2(-u.y,u.x)
		var m := Vector2(-w.y,w.x)
		outs.append((n+m)/maxf(1.+n.dot(m),.7)*inward)
	var cells := []
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var long := a.distance_to(c)
		var count := maxi(1,roundi(long/.45))
		var spot := func(f: float,v: float) -> Vector3:
			var y := lerpf(lerpf(low[i],low[i+1],f),lerpf(high[i],high[i+1],f),v)
			var p := a.lerp(c,f)
			var swell := .045+.05*noise.get_noise_3d(p.x*3.,y*3.,p.y*3.)
			p += (outs[i] as Vector2).lerp(outs[i+1],f)*(swell+lean*(1.-v))
			return Vector3(p.x,y,-p.y)
		for k in count:
			for j in 4:
				var points := [spot.call(float(k)/count,j*.25),spot.call((k+1.)/count,j*.25),spot.call((k+1.)/count,(j+1)*.25),spot.call(float(k)/count,(j+1)*.25)]
				var uvs := []
				for q in 4:
					uvs.append(Vector2(run+long*(k+(1. if q in [1,2] else 0.))/count,-points[q].y))
				var cell := [points,uvs]
				if soot>0.:
					cell.append(points.map(func(p: Vector3) -> Color:
						var h := p.y-lerpf(low[i],low[i+1],clampf(Vector2(p.x,-p.z).distance_to(a)/long,0.,1.))
						var dark := soot*(1.-smoothstep(1.,3.3,h+1.9*noise.get_noise_2d(p.x*2.1+p.z*1.3,p.y*1.4)))
						return Color(1.-dark,1.-dark*.97,1.-dark*.90)))
				cells.append(cell)
		run += long
		# 크게 꺾이는 모서리에서는 면을 나눠 빛이 꺾이게 한다.
		if i==line.size()-2 or (c-a).normalized().dot((line[i+2]-c).normalized())<.9:
			sheet(cells if inward>0. else turned(cells),skin,title)
			cells = []
