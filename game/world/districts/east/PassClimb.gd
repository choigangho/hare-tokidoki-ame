extends "res://world/districts/east/TeaLane.gd"
## 학교 뒤에서 신사 위로 넘는 고갯길. N017 사진에서 읽었다. 높이와 담 뒤의 모습은 추정이다.
## 북쪽은 콘크리트 난간벽을 얹은 화강암 석축, 남쪽은 못 자리에서 녹물이 흐른 골함석 담이고 담 너머에 대숲이 있다.
## 길의 높이와 담의 줄은 tools/world/shrine_fork.py와 같다. 대나무와 나무는 그 파일이 땅에 심는다.
const WAY_N := [Vector2(241.4,260.45),Vector2(244.5,261.0),Vector2(250.,262.1),Vector2(256.,263.1),Vector2(260.6,263.95),Vector2(264.5,264.45),Vector2(268.2,263.25),Vector2(271.,262.15),Vector2(273.4,263.4),Vector2(275.2,265.6),Vector2(276.9,267.5),Vector2(278.8,269.3),Vector2(280.8,270.3),Vector2(282.55,269.9)]
const WAY_S := [Vector2(241.4,258.25),Vector2(244.5,258.6),Vector2(250.,259.75),Vector2(256.,261.05),Vector2(261.,262.15),Vector2(264.5,262.25),Vector2(267.6,261.2),Vector2(271.,259.75),Vector2(275.,261.3),Vector2(277.9,264.),Vector2(280.,265.7),Vector2(282.4,266.8),Vector2(283.3,267.1),Vector2(284.35,267.2)]
const WAY_Y := [33.22,33.35,34.95,36.75,38.02,38.40,37.95,37.32,37.10,36.98,36.86,36.66,36.60,36.58]
const BIG_STONES := [Vector2(243.95,265.2),Vector2(243.9,261.1),Vector2(247.2,261.7),Vector2(250.,262.25),Vector2(253.,262.85),Vector2(255.95,263.35)]
const BIG_TOP := [36.35,36.40,36.80,37.25,37.80,38.35]
const TIN_LINE := [Vector2(241.2,258.05),Vector2(244.5,258.4),Vector2(250.,259.55),Vector2(256.,260.85),Vector2(261.,261.95),Vector2(264.5,262.05),Vector2(267.5,261.),Vector2(271.,259.5),Vector2(275.1,261.05),Vector2(278.05,263.8),Vector2(280.1,265.5),Vector2(282.1,266.55)]
const ROAD_END := [Vector2(241.25,258.05),Vector2(239.9,257.72),Vector2(238.3,257.55),Vector2(237.5,257.74)]
const LEAF := ["47702f","5a8638","6d9943","3b5e29","7da64c"]
const CarvedWall := preload("res://world/districts/east/CarvedWall.gd")
static var nail_code: Shader
static var tin_code: Shader
var masses: Array[Transform3D] = []

func start(village: Node3D,height: Callable,label: String,seed_index: int) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = seed_index
	gear = HareStreetProps.new()
	gear.name = label
	add_child(gear)

func build_climb(village: Node3D,height: Callable) -> void:
	start(village,height,"PassGear",1700)
	climb_paving()
	big_stones()
	close("PassStones_")
	tin_fence()
	close("PassTin_")
	low_corner()
	red_cap_wall()
	road_end()
	low_house()
	close("PassLow_")
	climb_green()
	finish_cards("PassLeaves",70.)
	finish_masses("PassGreen")
	finish_sprigs("PassSprigs")
	finish_tubes(tubes,12)
	gear.finish()
	close("PassSmall_")

func part_material(tint: String) -> Material:
	if tint.begins_with("n#"):
		var mat := ShaderMaterial.new()
		mat.shader = nail_shader()
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("tint",Color(tint.get_slice("#",1)))
		return mat
	return super.part_material(tint)

# 색이 바랜 골함석. 가로로 줄지은 못마다 짧은 녹물이 흐른다.
func nail_shader() -> Shader:
	if not nail_code:
		nail_code = Shader.new()
		nail_code.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 n;
varying float low;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	low = (VERTEX.y+.5)*length(MODEL_MATRIX[1].xyz);
}
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 q = vec2(dot(p.xz,vec2(n.z,-n.x)),low);
	float near = 1.-smoothstep(.012,.04,fwidth(q.x));
	float a = q.x/.076*6.28318;
	float wave = cos(a);
	float fine = texture(grain,q*2.7).r-.37;
	float wash = texture(grain,q*vec2(1.7,.17)).r-.37;
	vec2 step_size = vec2(.304,.46);
	vec2 cell = floor(q/step_size);
	vec2 c = (q/step_size-cell)*step_size-vec2(.152,.40);
	float dice = hash(cell+floor(p.xz*.5)*.0);
	float nail = 1.-smoothstep(.011,.022,length(c));
	float run = step(c.y,0.)*(1.-smoothstep(.004,.012+.010*dice,abs(c.x+.006*sin(c.y*40.))))*(1.-smoothstep(.03,.06+.26*dice*dice,-c.y));
	float stain = clamp(nail+run*(.35+.65*dice),0.,1.);
	stain = max(stain,smoothstep(.10,.20,wash+.10*fine)*.30);
	stain = max(stain,(1.-smoothstep(.02,.24,q.y+wash*.5))*.75);
	vec3 paint = tint*(.93+.95*fine+.8*wash);
	vec3 iron = mix(vec3(.10,.040,.020),vec3(.30,.13,.05),hash(cell+7.));
	vec3 col = mix(paint,iron,stain*.9);
	col *= mix(1.,.82+.20*wave,near);
	ALBEDO = col;
	ROUGHNESS = mix(.58,.92,stain);
	vec3 side = normalize(cross(vec3(0.,1.,0.),n));
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+side*sin(a)*.5*near),0.)).xyz);
}"""
	return nail_code

# 접힌 함석에 입히는 같은 칠. 골의 명암은 모양이 만들고, 못에서 검붉은 녹물이 가늘게 흐른다.
func tin_shader() -> Shader:
	if not tin_code:
		tin_code = Shader.new()
		tin_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float own;
void vertex() { own = UV2.x; }
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 q = UV;
	vec2 w = q+vec2(own*7.3,own*3.1);
	float near = 1.-smoothstep(.012,.04,fwidth(q.x));
	float fine = texture(grain,w*2.7).r-.37;
	float wash = texture(grain,w*vec2(1.7,.17)).r-.37;
	float broad = texture(grain,w*vec2(.45,.21)).r-.37;
	vec2 step_size = vec2(.304,.46);
	vec2 cell = floor(q/step_size);
	vec2 c = (q/step_size-cell)*step_size-vec2(.152,.40);
	float dice = hash(cell+floor(own*97.));
	float nail = 1.-smoothstep(.012,.026,length(c));
	float run = step(c.y,0.)*(1.-smoothstep(.003,.009+.007*dice,abs(c.x+.004*sin(c.y*40.))))*(1.-smoothstep(.03,.05+.30*dice*dice,-c.y));
	float halo = step(c.y,.01)*(1.-smoothstep(.0,.035,abs(c.x)))*(1.-smoothstep(.0,.22,-c.y))*.35;
	float stain = clamp(nail+run*(.45+.55*dice)+halo*dice,0.,1.);
	stain = max(stain,smoothstep(.10,.20,wash+.10*fine)*.34);
	stain = max(stain,(1.-smoothstep(.02,.20,q.y+wash*.5+broad*.4))*.72);
	// 겹친 가장자리와 윗변의 녹
	stain = max(stain,(1.-smoothstep(.0,.022,q.x))*(.35+1.3*max(wash,0.)));
	vec3 paint = COLOR.rgb*COLOR.rgb*(.95+.95*fine+.85*wash+.35*broad);
	vec3 iron = mix(vec3(.045,.026,.018),vec3(.20,.085,.035),hash(cell+own*31.));
	float valley = .5+.5*cos(q.x/.076*6.28318);
	ALBEDO = mix(paint,iron,stain*.92)*mix(1.,.74+.26*valley,near);
	ROUGHNESS = mix(.55,.92,stain);
}"""
	return tin_code

# --- 길 --------------------------------------------------------------------

func up_y(x: float) -> float:
	for i in WAY_Y.size()-1:
		var a: float = (WAY_N[i].x+WAY_S[i].x)*.5
		var c: float = (WAY_N[i+1].x+WAY_S[i+1].x)*.5
		if x<=c:
			return lerpf(WAY_Y[i],WAY_Y[i+1],clampf((x-a)/(c-a),0.,1.))
	return WAY_Y[-1]

# 북쪽은 거친 아스팔트, 남쪽은 가로 홈을 판 콘크리트 띠. 고개를 넘으면 마른 콘크리트 한 장이다.
func climb_paving() -> void:
	var tar := []
	var slab := []
	var pale := []
	for i in WAY_Y.size()-1:
		var n0: Vector2 = WAY_N[i]
		var n1: Vector2 = WAY_N[i+1]
		var s0: Vector2 = WAY_S[i]
		var s1: Vector2 = WAY_S[i+1]
		var out0 := (n0-s0).normalized()
		var out1 := (n1-s1).normalized()
		if i==0:
			n0.x -= .35
			s0.x -= .35
		# 담 밑까지 닿게 조금 넓힌다.
		n0 += out0*.30
		s0 -= out0*.26
		if i<WAY_Y.size()-2:
			n1 += out1*.30
			s1 -= out1*.26
		else:
			# 갈림길 참의 콘크리트와 맞물리는 끝
			n1 = Vector2(283.13,269.32)
			s1 = Vector2(283.13,267.20)
		var parts := maxi(1,roundi(s0.distance_to(s1)/.6))
		for k in parts:
			var t0 := float(k)/parts
			var t1 := float(k+1)/parts
			var y0 := lerpf(WAY_Y[i],WAY_Y[i+1],t0)
			var y1 := lerpf(WAY_Y[i],WAY_Y[i+1],t1)
			var a := n0.lerp(n1,t0)
			var c := n0.lerp(n1,t1)
			var d := s0.lerp(s1,t0)
			var e := s0.lerp(s1,t1)
			if i<4:
				var share := .60
				strip(tar,a,c,c.lerp(e,share),a.lerp(d,share),y0,y1,0.)
				strip(slab,a.lerp(d,share),c.lerp(e,share),e,d,y0+.012,y1+.012,0.)
			else:
				strip(pale,a,c,e,d,y0,y1,0.)
	sheet(tar,bright("p_asphalt_worn",1.6,Color(.56,.59,.63)),"PassTar")
	sheet(slab,bright("p_conc_broom",1.5,Color(.92,.90,.85)),"PassSlab")
	sheet(pale,bright("p_conc_pebbled",1.2,Color(.86,.84,.78)),"PassPale")
	# 미끄럼을 막는 가로 홈
	for i in range(1,4):
		var from: Vector2 = WAY_N[i].lerp(WAY_S[i],.64)
		var to: Vector2 = WAY_N[i+1].lerp(WAY_S[i+1],.64)
		var from_s: Vector2 = WAY_S[i]
		var to_s: Vector2 = WAY_S[i+1]
		var count := roundi(from.distance_to(to)/.13)
		for k in count:
			var t := (k+.5)/count
			var y := lerpf(WAY_Y[i],WAY_Y[i+1],t)+.016
			var a := from.lerp(to,t)
			var c := from_s.lerp(to_s,t)
			span(Vector3(a.x,y,-a.y),Vector3(c.x,y,-c.y),.009,.006,"8f8a7c")

# 그림이 어둡게 구워진 재질을 햇볕에 바랜 밝기로 올린다.
func bright(key: String,size: float,gain: Color) -> StandardMaterial3D:
	var mat := gen(key,size,true)
	mat.albedo_color = gain
	return mat

func strip(cells: Array,a: Vector2,c: Vector2,e: Vector2,d: Vector2,y0: float,y1: float,lift: float) -> void:
	cells.append([[Vector3(a.x,y0+lift,-a.y),Vector3(c.x,y1+lift,-c.y),Vector3(e.x,y1+lift,-e.y),Vector3(d.x,y0+lift,-d.y)],[a,c,e,d]])

# --- 석축 ------------------------------------------------------------------

func big_stones() -> void:
	var foot := func(p: Vector2) -> float: return up_y(p.x)-.3
	var top := func(p: Vector2) -> float:
		var t := clampf((p.x-243.9)/12.05,0.,1.)*4.
		return lerpf(BIG_TOP[1+mini(int(t),3)],BIG_TOP[2+mini(int(t),3)],t-mini(int(t),3))
	# 비스듬히 쌓은 막돌. 밑이 앞으로 나온다.
	carved(BIG_STONES.slice(0,2),foot,top,[1],[null,BIG_STONES[2]],"PassAgedSide")
	carved(BIG_STONES.slice(1),foot,top,[0],[BIG_STONES[0],null],"PassAged")
	climb_parapet()
	# 난간벽 뒤는 흙을 채운 정원
	for i in range(1,BIG_STONES.size()-1):
		var a: Vector2 = BIG_STONES[i]
		var c: Vector2 = BIG_STONES[i+1]
		var n := Vector2(-(c-a).y,(c-a).x).normalized()*.20
		prism([a+n,a+n+Vector2(.05,3.6),c+n+Vector2(.05,3.6),c+n],32.5,minf(BIG_TOP[i],BIG_TOP[i+1])+.28,"s#5f6b3f")
	# 오르막 끝의 작은 기와 문
	var gate := Vector3(256.7,37.35,-263.75)
	var way := turn_of(Vector2(256.,263.3),Vector2(260.,264.05))
	for x: float in [-.05,1.35]:
		piece(gate+way*Vector3(x,.75,0),Vector3(.13,2.5,.13),"w#4a3426",way)
	# 두 짝 널문. 위쪽 칸은 세로 살이고 가운데에 띠장과 문고리가 있다.
	for m in 2:
		var x := .33+m*.64
		piece(gate+way*Vector3(x,.72,.02),Vector3(.62,2.1,.02),"w#4d3526",way)
		for k in 5:
			piece(gate+way*Vector3(x-.245+k*.1225,.33,-.005),Vector3(.112,1.30,.022),["w#654731","w#5b3f2c","w#6e4f37"][(k+m)%3],way)
		for k in 7:
			piece(gate+way*Vector3(x-.255+k*.085,1.38,-.005),Vector3(.022,.68,.024),"w#5b3f2c",way)
		for y: float in [-.28,1.0,1.74]:
			piece(gate+way*Vector3(x,y,-.022),Vector3(.62,.075,.030),"w#573b29",way)
		for side: float in [-.29,.29]:
			piece(gate+way*Vector3(x+side,.72,-.020),Vector3(.055,2.1,.032),"w#573b29",way)
	piece(gate+way*Vector3(.72,.92,-.05),Vector3(.03,.14,.03),"3a3633",way)
	piece(gate+way*Vector3(.65,1.93,0),Vector3(1.85,.13,.14),"w#4a3426",way)
	for x: float in [-.05,1.35]:
		piece(gate+way*Vector3(x,2.03,0),Vector3(.10,.10,1.05),"w#4a3426",way)
	# 서까래와 널 위에 기와를 이고 용마루를 얹는다.
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var slope := way*Basis(Vector3.RIGHT,side*.42)
		var down := slope*Vector3(0,0,side)
		piece(gate+way*Vector3(.65,2.33,0)+down*.40,Vector3(2.02,.022,.80),"w#6b4d38",slope)
		for k in 7:
			piece(gate+way*Vector3(-.25+k*.30,2.295,0)+down*.39,Vector3(.045,.05,.78),"w#573b29",slope)
		pantiles(roof,gate+way*Vector3(-.40,2.365,0),way.x,down,2.10,.86,6,PackedVector2Array(),Color(.30,.32,.34),.5)
	tiled(roof,"PassGateTiles")
	for k in 3:
		piece(gate+way*Vector3(.65,2.41+k*.045,0),Vector3(2.12,.036,.20-.035*k),["4a4e51","3f4346","474b4e"][k],way)
	for x: float in [-.42,1.72]:
		piece(gate+way*Vector3(x,2.46,0),Vector3(.05,.19,.21),"3b3f42",way)

# 물때가 흘러내린 콘크리트 난간벽. 판을 이어 세워 이음매가 있고, 판마다 조금씩 어긋난다.
func climb_parapet() -> void:
	var cement := bright("p_conc_streaked",2.4,Color(.80,.80,.79))
	var inner := 0
	for i in BIG_STONES.size()-1:
		var a: Vector2 = BIG_STONES[i]
		var c: Vector2 = BIG_STONES[i+1]
		var u := (c-a).normalized()
		var n := Vector2(-u.y,u.x)
		var parts := maxi(1,roundi(a.distance_to(c)/1.75))
		# 모서리에서 두 면이 물리도록 판 앞면은 석축 앞선에 둔다.
		for k in parts:
			var p := a.lerp(c,float(k)/parts)+u*(.0 if k==0 else .006)
			var q := a.lerp(c,float(k+1)/parts)-u*(.0 if k==parts-1 else .006)
			var y0 := lerpf(BIG_TOP[i],BIG_TOP[i+1],float(k)/parts)
			var y1 := lerpf(BIG_TOP[i],BIG_TOP[i+1],float(k+1)/parts)
			var jut: Vector2 = n*(.005*(inner%3))
			inner += 1
			strip_sheet([p+jut,q+jut],[y0-.06,y1-.06],[y0+.66,y1+.66],-1.,0.,cement,"PassPanel%d"%inner)
			strip_sheet([p+n*.20,q+n*.20],[y0-.06,y1-.06],[y0+.66,y1+.66],1.,0.,cement,"PassPanelBack")
			# 이음매 뒤의 어두운 틈
			var m := q+u*.006+n*.10
			if i>0 or k<parts-1:
				piece(Vector3(m.x,y1+.30,-m.y),Vector3(.15,.70,.05),"35342f",Basis.looking_at(Vector3(u.x,0,-u.y)))
			# 앞으로 조금 내민 갓돌과 석축 위의 턱
			var g0 := p+n*.09
			var g1 := q+n*.09
			span(Vector3(g0.x,y0+.695,-g0.y),Vector3(g1.x,y1+.695,-g1.y),.27,.075,"s#8f8f87")
			var h0 := p+n*.06
			var h1 := q+n*.06
			span(Vector3(h0.x,y0-.035,-h0.y),Vector3(h1.x,y1-.035,-h1.y),.21,.11,"s#7f7d72")

# 돌마다 입체로 쌓은 석축 한 면
func carved(line: Array,foot: Callable,top: Callable,corners: Array,near: Array,title: String) -> void:
	var face := CarvedWall.new(line,line.map(foot),line.map(top),-1.,.22,hash(title),.70,near)
	face.backing()
	face.fill(.43,corners)
	face_up(face,title)

# 다 쌓은 면을 돌결 재질로 세운다.
func face_up(face: CarvedWall,title: String,key := "p_stone_grain",size := 1.6) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = face.mesh()
	var skin := gen(key,size,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.normal_scale = 1.3
	node.material_override = skin
	add_child(node)

# 모서리에 번갈아 물린 네모난 큰 돌. 벽면에 바짝 붙인 얇은 면이고 돌 바깥은 비친다.
func corner_stones(at: Vector2,before: Vector2,after: Vector2,low: float,high: float) -> void:
	var skin := cutout("p_stone_quoin","d6d2c1",2.)
	var u := (at-before).normalized()
	var w := (after-at).normalized()
	var miter := (Vector2(u.y,-u.x)+Vector2(w.y,-w.x))/(1.+u.dot(w))
	for side in 2:
		var way := -u if side==0 else w
		var n := Vector2(u.y,-u.x) if side==0 else Vector2(w.y,-w.x)
		var cells := []
		for j in 8:
			var points := []
			var uvs := []
			var tones := []
			for q: Vector2 in ([Vector2(0,j),Vector2(1,j),Vector2(1,j+1),Vector2(0,j+1)] if side==1 else [Vector2(1,j),Vector2(0,j),Vector2(0,j+1),Vector2(1,j+1)]):
				var v := q.y/8.
				var out := .11+.22*(1.-v)
				var p := at+miter*out+way*(.85*q.x) if q.x==0. else at+n*out+way*.85
				points.append(Vector3(p.x,lerpf(low,high,v),-p.y))
				uvs.append(Vector2(.5+q.x*(.5 if side==1 else -.5),1.-v))
				var dark := .70*(1.-smoothstep(.16,.68,v+.05*sin(j*2.3)))
				tones.append(Color(1.-dark,1.-dark*.97,1.-dark*.90))
			cells.append([points,uvs,tones])
		sheet(turned(cells),skin,"PassQuoin")

# --- 골함석 담 --------------------------------------------------------------

func tin_fence() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in TIN_LINE.size()-1:
		var a: Vector2 = TIN_LINE[i]
		var c: Vector2 = TIN_LINE[i+1]
		var turn := turn_of(a,c)
		var count := maxi(1,roundi(a.distance_to(c)/.78))
		for k in count:
			var t := (k+.5)/count
			var p := a.lerp(c,t)
			var foot := up_y(p.x)
			var high := 1.66+.05*sin(p.x*5.1)
			var tint := "b9c7bb"
			if p.x>257.6:
				tint = "8a4a40"
				high = 1.78
			if p.x>266.2:
				tint = "b4cad8"
				high = 1.55
			if p.x>278.1:
				tint = "93adc6"
				high = 1.20
			var wide := a.distance_to(c)/count
			# 옆 장과 한 골씩 겹치고, 장마다 조금씩 기울거나 키가 다르다.
			var jut := .011*(k%2)+.004*sin(p.x*9.)
			tin_sheet(tool,Vector3(p.x,foot-.04,-p.y)+turn.z*jut,turn*Basis(Vector3.BACK,.006*sin(p.x*7.3)),wide+.06,high+.02*sin(p.x*11.),Color(tint))
			# 담 안쪽 기둥과 가로대, 밑을 받치는 콘크리트
			if k%2==0:
				piece(Vector3(p.x,foot+high*.5-.3,-p.y)+turn.z*.085,Vector3(.07,high+.5,.07),"w#6b5a48",turn)
			piece(Vector3(p.x,foot+high*.72,-p.y)+turn.z*.060,Vector3(wide+.03,.055,.05),"w#6b5a48",turn)
			piece(Vector3(p.x,foot-2.80,-p.y)+turn.z*.14,Vector3(wide+.03,5.5,.24),["s#807b6e","s#777265"][k%2],turn)
			if p.x>266.2 and p.x<278.1:
				piece(Vector3(p.x,foot+high*.80,-p.y)-turn.z*.022,Vector3(wide+.03,.05,.015),"9db4c4",turn)
	tin_up(tool,"PassTinSheets")

func tin_up(tool: SurfaceTool,title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = tin_shader()
	mat.set_shader_parameter("grain",grain)
	node.material_override = mat
	add_child(node)

# 골을 실제로 접은 함석 한 장. at은 밑변 가운데이고 길 쪽은 -z다. 점의 UV는 장 안의 미터 자리다.
func tin_sheet(tool: SurfaceTool,at: Vector3,way: Basis,wide: float,high: float,tint: Color) -> void:
	const PITCH := .076
	const DEEP := .0095
	var cols := ceili(wide/PITCH*6.)
	var dice_of := absf(sin(at.x*12.9))
	var rows := []
	for i in cols+1:
		var x := wide*i/cols
		var a := x/PITCH*TAU
		var n := (way*Vector3(DEEP*TAU/PITCH*sin(a),0,-1.)).normalized()
		rows.append([way*Vector3(x-wide*.5,0,-DEEP*cos(a)),n,x])
	for i in cols:
		for q: Array in [[rows[i],0.],[rows[i+1],high],[rows[i],high],[rows[i],0.],[rows[i+1],0.],[rows[i+1],high]]:
			tool.set_color(tint)
			tool.set_normal(q[0][1])
			tool.set_uv(Vector2(q[0][2],q[1]))
			tool.set_uv2(Vector2(dice_of,0))
			tool.add_vertex(at+q[0][0]+way*Vector3(0,q[1],0))
	# 못 머리
	for y in range(int((high-.40)/.46)+1):
		for k in int((wide-.10)/.304)+1:
			var x := .152+k*.304
			if x<wide-.03:
				piece(at+way*Vector3(x-wide*.5,.40+y*.46,-DEEP-.003),Vector3(.017,.017,.008),"3b2a20",way*Basis(Vector3.BACK,PI/4.))

# --- 서쪽 어귀 --------------------------------------------------------------

## 찻길이 고개로 꺾이는 모퉁이. 비탈 앞에 비던 바닥을 잇고, 지붕 위로 트여 있던 길 끝을 턱과 흰 난간으로 막는다.
## 줄은 tools/world/shrine_fork.py의 CORNER·CURB(여기서는 ROAD_END)와 같다. 사진이 없어 난간은 고개 너머의 것을 따랐다.
func road_end() -> void:
	var floor_line := [Vector2(240.02,257.7),Vector2(240.02,260.78),Vector2(241.15,260.78),Vector2(241.15,257.95)]
	sheet([[floor_line.map(func(p: Vector2) -> Vector3: return Vector3(p.x,33.25,-p.y)),floor_line]],bright("p_conc_rough",2.4,Color(.92,.89,.81)),"PassCorner")
	prism([Vector2(239.8,257.62),Vector2(239.8,259.4),Vector2(241.3,259.4),Vector2(241.3,258.0)],30.0,33.19,"s#777265")
	var line := ROAD_END
	for i in line.size()-1:
		var a := Vector3(line[i].x,32.05,-line[i].y)
		var c := Vector3(line[i+1].x,32.05,-line[i+1].y)
		span(a,c,.24,2.60,"s#8a8579")
		for h: float in [33.72,34.10]:
			gear.pipe([Vector3(a.x,h,a.z),Vector3(c.x,h,c.z)],.028,"e6e8e6",false)
	for p: Vector2 in [Vector2(241.1,258.01),line[1],Vector2(239.1,257.635),line[2],Vector2(237.6,257.72)]:
		gear.pipe([Vector3(p.x,33.3,-p.y),Vector3(p.x,34.12,-p.y)],.032,"dfe1df",false)

# 아랫집 앞을 따라 내려가는 흰 담. 붉게 칠한 갓을 얹었고 밑에는 흙물이 튀어 있다.
func red_cap_wall() -> void:
	var line: Array[Vector2] = [Vector2(243.45,260.88),Vector2(242.3,260.66),Vector2(240.55,260.34)]
	var top: Array[float] = [34.42,34.36,34.26]
	strip_sheet(line,[33.0,33.0,33.0],top,1.,.015,bright("p_conc_streaked",3.1,Color(1.28,1.26,1.20)),"PassWhiteWall")
	for i in 2:
		var u := (line[i+1]-line[i]).normalized()
		var n := Vector2(u.y,-u.x)
		var a: Vector2 = line[i]+n*.07
		var c: Vector2 = line[i+1]+n*.07
		span(Vector3(a.x,33.6,-a.y),Vector3(c.x,33.6,-c.y),.135,1.3,"s#c9c5b8")
		var parts := maxi(1,roundi(a.distance_to(c)/.6))
		for k in parts:
			var p := a.lerp(c,float(k)/parts)+u*.004
			var q := a.lerp(c,float(k+1)/parts)-u*.004
			var y0 := lerpf(top[i],top[i+1],float(k)/parts)
			var y1 := lerpf(top[i],top[i+1],float(k+1)/parts)
			# 가운데가 조금 높은 갓
			span(Vector3(p.x,y0+.030,-p.y),Vector3(q.x,y1+.030,-q.y),.25,.060,["s#6e3029","s#622b25"][k%2])
			span(Vector3(p.x,y0+.070,-p.y),Vector3(q.x,y1+.070,-q.y),.13,.028,"s#6e3029")

# 아랫집 옆의 전봇대, 검은 난간, 쪽문
func low_corner() -> void:
	var pole := Vector3(242.4,33.2,-261.15)
	tube(tubes,pole+Vector3.UP*3.6,.105,7.8,"b9bcba")
	tube(tubes,pole+Vector3.UP*1.1,.112,.05,"8b8982")
	feet.append(pole)
	hang_wire(pole+Vector3.UP*7.2,Vector3(257.4,43.4,-265.2),.45)
	hang_wire(pole+Vector3.UP*7.0,Vector3(228.6,38.6,-262.4),.5)
	# 석축 옆 틈의 쪽문
	var gate := turn_of(Vector2(242.6,260.95),Vector2(243.75,261.15))
	var foot := Vector3(243.15,34.2,-261.12)
	for x: float in [-.52,.52]:
		piece(foot+gate*Vector3(x,.42,0),Vector3(.09,.98,.09),"3a322d",gate)
	for h: float in [.16,.74]:
		piece(foot+gate*Vector3(0,h,0),Vector3(1.0,.05,.045),"423934",gate)
	for i in 8:
		piece(foot+gate*Vector3(-.42+i*.12,.45,.01),Vector3(.030,.78,.025),"4a403a",gate)
	# 검은 살 난간
	var a := Vector3(242.25,34.2,-260.98)
	var c := Vector3(240.5,34.0,-260.62)
	span(a+Vector3.UP*.86,c+Vector3.UP*.86,.07,.06,"3a3633")
	span(a+Vector3.UP*.22,c+Vector3.UP*.22,.05,.05,"3a3633")
	for i in 11:
		var p := a.lerp(c,i/10.)
		piece(p+Vector3.UP*.50,Vector3(.035,.74,.035),"3a3633")
	for i in 6:
		feet.append(a.lerp(c,i/5.))

# 담 너머로 용마루만 보이는 단층 기와집
func low_house() -> void:
	frame(Vector3(240.2,0,-252.4),Vector3(.974,0,-.226))
	prism([at(-1.8,-7.6),at(13.4,-7.6),at(13.4,.9),at(-1.8,.9)],25.,29.45,"s#6b6a52")
	prism([at(0,-5.0),at(10.6,-5.0),at(10.6,0),at(0,0)],28.6,32.35,"2#d6d1c3")
	hip_tiles(-.6,11.2,-5.6,.6,1.9,8.7,-2.5,-2.5,32.25,34.25)
	b(5.3,34.32,-2.5,7.0,.20,.26,"33373a")
	for x: float in [2.4,6.2,8.8]:
		tin_window(x,31.0,.02,1.35,.95)
	wall = Transform3D.IDENTITY

# 바깥 네모(x0..x1, z0..z1)의 처마에서 안쪽 네모까지 오르는 네 면의 기와지붕
func hip_tiles(x0: float,x1: float,z0: float,z1: float,u0: float,u1: float,v0: float,v1: float,eave: float,peak: float,shade := Color(.44,.44,.43)) -> void:
	var outer := [Vector3(x0,eave,z1),Vector3(x1,eave,z1),Vector3(x1,eave,z0),Vector3(x0,eave,z0)]
	var inner := [Vector3(u0,peak,v1),Vector3(u1,peak,v1),Vector3(u1,peak,v0),Vector3(u0,peak,v0)]
	var under := []
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j := (i+1)%4
		var a: Vector3 = outer[i]
		var c: Vector3 = outer[j]
		var d: Vector3 = inner[j]
		var e: Vector3 = inner[i]
		var u := (c-a).normalized()
		var v := (e-a)-u*(e-a).dot(u)
		var up := v.normalized()
		var long := v.length()
		var spot := func(p: Vector3) -> Vector2: return Vector2((p-a).dot(u),long-(p-a).dot(up))
		pantiles(tool,wall*(a+v),wall.basis*u,wall.basis*-up,a.distance_to(c),long,4,PackedVector2Array([spot.call(a),spot.call(c),spot.call(d),spot.call(e)]),shade,.85)
		# 처마 밑에서 기와 뒷면이 비치지 않게 막는 널
		under.append([[a,c,d,e].map(func(p: Vector3) -> Vector3: return p-Vector3.UP*.03),[spot.call(a),spot.call(c),spot.call(d),spot.call(e)]])
		# 처마 끝과 추녀마루
		bar(a-Vector3.UP*.05,c-Vector3.UP*.05,.10,"4a4640")
		bar(a+Vector3.UP*.09,e+Vector3.UP*.09,.17,"4d4b47")
	tiled(tool,"PassTiles",.85)
	var board := StandardMaterial3D.new()
	board.albedo_color = Color("6b5c4c")
	board.roughness = .95
	sheet(under,board,"PassEaves")

# --- 풀과 덩굴 --------------------------------------------------------------

# 잎을 두른 둥근 덩어리. 안쪽은 어두운 속, 겉은 잎 조각이다.
func bush(center: Vector3,extent: Vector3,count: int,tints: Array,size := 1.) -> void:
	masses.append(Transform3D(Basis.from_scale(extent*.62),center))
	for i in count/7:
		var out := Vector3(dice.randfn(),absf(dice.randfn())*1.1-.35,dice.randfn()).normalized()
		var rag := 1.+.15*sin(out.x*7.+center.x*3.)+.13*sin(out.z*9.+out.y*5.)
		var face := out+Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.2,.8),dice.randf_range(-.5,.5))
		sprig(center+out*extent*rag*dice.randf_range(.66,1.),face,dice.randf()*TAU,(.55+.45*size)*dice.randf_range(.75,1.2),leafy(tints))

# 잔가지 그림은 바탕이 조금 어두워 색을 그만큼 올린다.
func leafy(tints: Array) -> String:
	var c := Color(tints[dice.randi()%tints.size()] as String)
	return Color(minf(c.r*1.2,1.),minf(c.g*1.12,1.),minf(c.b*1.3,1.)).to_html(false)

# 담 위에 얹혀 앞으로 늘어지는 덩굴. 점은 담 윗면, out은 길 쪽이다.
func drape(a: Vector3,c: Vector3,out: Vector3,fall: float,count: int,tints: Array) -> void:
	var long := a.distance_to(c)
	# 담 윗선을 따라 납작하게 이어지는 잎
	for i in count/14:
		var t := dice.randf_range(-.04,1.04)
		var edge := clampf(minf(t+.04,1.04-t)*long*2.2,.25,1.)
		var thick := edge*(.6+.4*sin(t*long*4.1+a.x*2.))
		var p := a.lerp(c,t)+Vector3.UP*(.10*thick-.26*thick*pow(dice.randf(),1.4))+out*dice.randf_range(-.10,.15)
		var face := out+Vector3(dice.randf_range(-.6,.6),dice.randf_range(.1,1.3),dice.randf_range(-.6,.6))
		sprig(p,face,PI+dice.randf_range(-1.2,1.2),dice.randf_range(.40,.72),leafy(tints))
	# 드문드문 늘어진 줄기. 끝으로 갈수록 잎이 작고 성기다.
	for i in maxi(3,roundi(long*5.5)):
		var t := (i+dice.randf())/maxi(3,roundi(long*5.5))
		var drop := fall*(.22+.78*pow(dice.randf(),1.7))
		var at := a.lerp(c,t)+out*.07
		var lean := (c-a).normalized()*dice.randf_range(-.12,.12)
		var steps := int(drop/.055)
		for k in steps:
			var f := (k+1.)/steps
			if dice.randf()<f*.35:
				continue
			var p := at+Vector3.DOWN*drop*f+lean*f+(c-a).normalized()*dice.randfn()*.035*(1.2-f)
			sprig(p,out+Vector3(dice.randf_range(-.5,.5),dice.randf_range(-.1,.5),dice.randf_range(-.5,.5)),PI+dice.randf_range(-.7,.7),lerpf(.52,.26,f)*dice.randf_range(.8,1.2),leafy(tints))

func finish_masses(label: String) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.
	ball.height = 2.
	ball.radial_segments = 14
	ball.rings = 7
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = ball
	batch.instance_count = masses.size()
	for i in masses.size():
		batch.set_instance_transform(i,masses[i])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("16220f")
	mat.roughness = 1.
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.material_override = mat
	add_child(node)
	masses.clear()

# 석축 발치의 자리
func foot_of(x: float) -> Vector2:
	var k := 0
	while k<WAY_N.size()-2 and x>WAY_N[k+1].x:
		k += 1
	return (WAY_N[k] as Vector2).lerp(WAY_N[k+1],(x-WAY_N[k].x)/(WAY_N[k+1].x-WAY_N[k].x))

func climb_green() -> void:
	var fresh := ["5f8f38","75a545","8bb955","4b7630","3b6128"]
	# 아랫집 옆을 덮은 덤불
	for q: Array in [[Vector3(242.9,33.9,-262.3),Vector3(.65,.85,.60)],[Vector3(241.9,34.2,-261.7),Vector3(.75,.95,.52)],[Vector3(240.9,33.7,-261.25),Vector3(.80,.70,.42)],[Vector3(239.8,33.6,-261.1),Vector3(.80,.75,.42)],[Vector3(241.2,35.5,-262.5),Vector3(1.05,1.05,.75)],[Vector3(240.2,34.4,-261.7),Vector3(.85,1.1,.60)],[Vector3(242.3,35.9,-263.0),Vector3(.72,.95,.70)],[Vector3(240.4,36.3,-262.8),Vector3(.95,.80,.75)],[Vector3(239.2,35.5,-262.2),Vector3(.75,1.0,.62)]]:
		bush(q[0],q[1],2600,fresh)
	# 석축 위 정원: 둥글게 깎은 나무와 늘어진 가지
	for q: Array in [[Vector3(245.6,38.2,-262.6),.85],[Vector3(247.9,38.9,-263.2),1.05],[Vector3(250.6,39.0,-263.7),.80],[Vector3(253.0,39.6,-264.3),1.05]]:
		var r: float = q[1]
		bush(q[0],Vector3(r,r*.92,r*.8),2600,["3f6230","4b7038","36562b","5b7d42"],.62)
	for i in 9:
		var p := (BIG_STONES[1] as Vector2).lerp(BIG_STONES[5],(i+.6)/9.6)+Vector2(-.05,.55)
		bush(Vector3(p.x,up_y(p.x)+3.35-.13*i,-p.y),Vector3(.62,.34,.34),420,LEAF)
	# 석축 틈의 풀
	for i in 34:
		var t := dice.randf()
		var k := 1+int(t*3.999)
		var a: Vector2 = BIG_STONES[k]
		var c: Vector2 = BIG_STONES[k+1]
		var u := dice.randf()
		var p := a.lerp(c,u)
		var n := Vector2((c-a).y,-(c-a).x).normalized()
		var foot := up_y(p.x)
		var top := lerpf(BIG_TOP[k],BIG_TOP[k+1],u)
		var y := lerpf(foot,top,pow(dice.randf(),1.3)*.9)
		var out := .22*(1.-(y-foot)/(top-foot))+.05
		var at_wall := Vector3(p.x+n.x*out,y,-p.y-n.y*out)
		var front := Vector3(n.x,.25,-n.y)
		var full := 3+dice.randi()%6 if i%4 else 13
		for m in full:
			var far := .035+.012*full
			var spot := at_wall+Vector3(n.x,0,-n.y)*.05+Vector3(dice.randfn()*far,dice.randfn()*far*.9-.04,dice.randfn()*.03)
			sprig(spot,front+Vector3(dice.randf_range(-.6,.6),dice.randf_range(-.1,.6),dice.randf_range(-.6,.6)),PI*.5*dice.randi()+dice.randf(),dice.randf_range(.30,.62),leafy(LEAF))
	# 골함석 담에 걸린 덩굴
	for q: Array in [[241.3,244.4,.80,7600],[244.4,245.9,1.0,3200],[247.2,248.4,1.15,3400],[251.7,252.8,.5,1500]]:
		var ends := []
		for x: float in [q[0],q[1]]:
			for i in TIN_LINE.size()-1:
				if x>=TIN_LINE[i].x and x<=TIN_LINE[i+1].x:
					var p := (TIN_LINE[i] as Vector2).lerp(TIN_LINE[i+1],(x-TIN_LINE[i].x)/(TIN_LINE[i+1].x-TIN_LINE[i].x))
					ends.append(Vector3(p.x,up_y(p.x)+1.68,-p.y))
					break
		var side := turn_of(Vector2(ends[0].x,-ends[0].z),Vector2(ends[1].x,-ends[1].z)).z*-1.
		drape(ends[0],ends[1],side,q[2],q[3],fresh)
	# 담 밑에 모인 마른 잎
	for i in 620:
		var x := 244.6+pow(dice.randf(),1.4)*13.
		var k := 0
		while k<WAY_S.size()-2 and x>WAY_S[k+1].x:
			k += 1
		var p := (WAY_S[k] as Vector2).lerp(WAY_S[k+1],(x-WAY_S[k].x)/(WAY_S[k+1].x-WAY_S[k].x))+Vector2(-.05,.95)*absf(dice.randfn())*.22
		card(Vector3(p.x,up_y(p.x)+.024+dice.randf()*.012,-p.y),Vector3(.026,.004,.052),["8a6239","a5794a","6e4b2c","b58d5c"][i%4],Basis.from_euler(Vector3(dice.randf_range(-.25,.25),dice.randf()*TAU,dice.randf_range(-.25,.25))))
	# 한곳에 쓸어 모아 둔 잎 더미
	var heap := Vector2(248.1,259.72)
	for i in 520:
		var a := dice.randf()*TAU
		var d := sqrt(dice.randf())
		var p := heap+Vector2(cos(a)*.62,sin(a)*.34)*d*(1.+.16*sin(a*3.))
		var lift := .13*(1.-d*d)*sqrt(dice.randf())
		card(Vector3(p.x,up_y(p.x)+.026+lift,-p.y),Vector3(.030,.004,.056),["8a6239","a5794a","6e4b2c","b58d5c"][i%4],Basis.from_euler(Vector3(dice.randf_range(-.6,.6),dice.randf()*TAU,dice.randf_range(-.6,.6))))
	# 석축 밑에 쌓인 잎과 잎이 넓은 풀
	for i in 420:
		var p := foot_of(244.4+dice.randf()*11.4)+Vector2(0,-.16-absf(dice.randfn())*.10)
		card(Vector3(p.x,up_y(p.x)+.02+dice.randf()*.02,-p.y),Vector3(.026,.004,.052),["8a6239","a5794a","6e4b2c","b58d5c"][i%4],Basis.from_euler(Vector3(dice.randf_range(-.4,.4),dice.randf()*TAU,dice.randf_range(-.4,.4))))
	for i in 15:
		var p := foot_of(244.5+(i+dice.randf())*.74)+Vector2(0,-.10)
		var r := dice.randf_range(.09,.20)
		for m in 9:
			var out := Vector3(dice.randfn(),absf(dice.randfn())+.2,absf(dice.randfn())+.2).normalized()
			sprig(Vector3(p.x,up_y(p.x)+.03,-p.y)+out*r*Vector3(1.2,1.1,.6),out+Vector3.UP*.4,dice.randf()*TAU,dice.randf_range(.35,.68),leafy(LEAF))
	# 석축 밑에 줄지은 잡초
	for i in 46:
		var x := 244.4+dice.randf()*11.4
		var k := 0
		while k<WAY_N.size()-2 and x>WAY_N[k+1].x:
			k += 1
		var p := (WAY_N[k] as Vector2).lerp(WAY_N[k+1],(x-WAY_N[k].x)/(WAY_N[k+1].x-WAY_N[k].x))+Vector2(0,.06-absf(dice.randfn())*.07)
		var high := dice.randf_range(.07,.22)
		for m in 11:
			var turn := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.1,.85))
			card(Vector3(p.x,up_y(p.x)+.01,-p.y)+turn.y*high*.45,Vector3(.009,high,.003),fresh[(i+m)%5],turn)
