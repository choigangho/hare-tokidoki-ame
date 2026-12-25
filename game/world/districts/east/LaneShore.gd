extends "res://world/districts/east/LaneSouth.gd"
## 뒷골목 남쪽 끝(N328·N337). 두 지점 사진을 벽 정면도로 펴서 칸을 읽었다.
## 카메라는 골목 가운데, 눈높이 1.5 m로 두었을 때 양쪽 벽 밑과 문 높이가 맞는다. 그 값으로 잰 추정값이다.
const HIGH_LANE := 2.38
const LOW_LANE := 2.31
const STACK := "brick"
const ASH := "ash"
const CEMENT := "cement"
const CREAM := "cream"
const RIBTAN := "ribtan"
const PEBBLE := "pebble"
const SHADE := "3a332e"
const EDGING := "574a4f"
const MULLION := "6f6a62"
const CLOTH := "b9c4b4"
const GROOVED := "grooved_tin"
const LEDGE := "ledge"
# 다다미 가게와 밥집 앞 시멘트 턱의 벽 쪽 선. tools/world/lane_shore.py의 STEP과 같은 값이다.
const STEP_LINE := [Vector2(272.98,40.45),Vector2(273.10,40.),Vector2(274.60,34.88)]
const STEP_WIDE := .46
const MENU_AT := Vector2(271.85,34.3)
const STEP_HIGH := .12
const SEA := "3f93a8"

func source(skin: String) -> Array:
	match skin:
		STACK:
			return ["p_siding_stone",.62,"f3dfb2"]
		CEMENT:
			return ["p_conc_broom",1.4,"cbc6b8"]
		MOSS:
			return ["p_conc_broom",1.3,"a9ac8a"]
		SLAB:
			return ["paving",1.05,"dfe0dc"]
		LEDGE:
			return ["p_conc_rough",1.5,"d8d3c6"]
		GROOVED:
			return ["p_tin_rust",1.3,"d8d8d2"]
		ASH:
			return ["p_mortar_spray",2.4,"8e8c85"]
		CREAM:
			return ["p_lithin",2.2,"dcd9d0"]
		RIBTAN:
			return ["p_spandrel",1.25,"a8957c"]
		PEBBLE:
			return ["p_mortar_spray",.8,"cdc4af"]
	return super.source(skin)

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	for house: Dictionary in world.houses:
		match house.id:
			"B2569":
				closed_shop(house,height)
				clinic(house,height)
			"B2573":
				tatami(house,height)
			"B2560":
				blue_awning(house,height,village)
			"B2568":
				stucco(house,height,village)
	pave(height,[Vector2(268.50,44.84),Vector2(269.72,39.28),Vector2(270.32,39.02),Vector2(271.26,34.6)],[Vector2(272.09,44.84),Vector2(272.90,40.86),Vector2(273.10,40.0),Vector2(274.68,34.6)],44.82,34.6,[Vector2(270.6,43.2),Vector2(272.0,37.6)])
	ledge(height)
	chalkboard(height)
	skins()
	# 골목 서쪽 빈터에 낮은 집을 채운다.
	var sheds := preload("res://world/districts/east/BackSheds.gd").new()
	sheds.name = "BackSheds"
	add_child(sheds)
	sheds.raise_sheds(village)

# --- 동쪽 ---------------------------------------------------------------

# 초록 천막을 걷지 않은 셔터 집(N328 H045)
func closed_shop(house: Dictionary,height: Callable) -> void:
	face(house,1,HIGH_LANE)
	const SEAM := 4.25
	const TOP := 6.50
	# 검은 목조집에 이어지는 낮은 판벽과 창고 문
	clad(-.05,1.02,-.35,TOP,FACE,WOOD)
	b(.52,1.0,.17,.86,1.98,.06,FRAME)
	for i in 6:
		b(.17+i*.14,1.0,.21,.10,1.86,.02,"4c3d35" if i%2 else "433730")
	piece(wall*Vector3(.50,2.42,.42),Vector3(1.10,.05,.66),TILES,wall.basis*Basis(Vector3.RIGHT,.30))
	b(.50,2.30,.72,1.10,.07,.05,FRAME)
	# 셔터 집
	clad(1.0,SEAM,-.35,TOP,FACE,ASH)
	b(1.02,2.6,.18,.10,5.9,.12,"6d675d")
	b(1.38,1.05,.20,.62,2.1,.10,"85827a")
	put("meter_box",1.42,1.42,.25,"e6dfcc")
	tubing([Vector3(1.42,1.02,.29),Vector3(1.42,.02,.29)],.020,"8f8b80")
	pipe([Vector3(1.18,5.9,.23),Vector3(1.18,.02,.23)],.044,"8f8b80")
	b(2.95,.99,.14,2.52,2.06,.04,SHADE)
	for i in 3:
		shutter(1.70+i*.835,.835,.03,1.94,"0#6d696b",.17)
		b(1.70+i*.835,1.0,.22,.07,2.0,.07,"4a332a")
	b(4.205,1.0,.22,.07,2.0,.07,"4a332a")
	b(2.95,2.09,.315,2.62,.32,.03,"4b413d")
	b(2.95,.02,.26,2.6,.16,.30,"7c7b74")
	# 보랏빛 갈색 물받이와 접힌 초록 천막
	b(2.6,2.36,.30,3.36,.10,.36,EDGING)
	b(2.6,2.31,.49,3.40,.15,.03,"6a5550")
	for i in 12:
		var x := 1.10+i*.2625
		var sag := .012*sin(i*1.3)
		piece(wall*Vector3(x+.131,2.09+sag*.3,.42),Vector3(.266,.012,.50),"2f8a5c" if i%2 else "2d8558",wall.basis*Basis(Vector3.BACK,.01*sin(i*2.1))*Basis(Vector3.RIGHT,.62))
		b(x+.131,1.915+sag*.3,.625,.266,.07,.012,"2a7a50" if i%2 else "277349")
	# 2층 내민창. 아래는 골판, 위는 유리다.
	const OUT := .62
	bay(1.32,3.36,3.12,3.86,FACE,OUT,RIB)
	b(2.34,3.10,.37,2.08,.05,.52,"4a4540")
	b(2.34,3.88,.38,2.12,.05,.54,"57524b")
	b(2.34,4.42,.36,2.0,1.02,.48,"59605f")
	for x: float in [1.35,2.0,2.68,3.33]:
		b(x,4.42,.62,.05,1.06,.04,"4e4943")
	for y: float in [3.94,4.94]:
		b(2.34,y,.62,2.04,.05,.05,"4e4943")
	b(2.34,5.02,.42,2.24,.06,.66,"4b4a48")
	bar(Vector3(1.9,3.02,.56),Vector3(2.1,2.50,.18),.025,"5d5a54")
	# 처마
	piece(wall*Vector3(2.0,5.52,.42),Vector3(4.5,.06,.78),"55575a",wall.basis*Basis(Vector3.RIGHT,.16))
	rod(Vector3(-.10,5.42,.82),Vector3(SEAM,5.40,.82),.055,"5a4a40")
	close("ShoreShut_")
	# 두 집 사이의 낮은 벽돌 담
	b(SEAM+.04,.22,.42,.16,.52,.56,"6b4b40")
	b(SEAM+.04,.50,.42,.20,.06,.60,"594239")
	feet.append(wall*Vector3(SEAM+.04,0,.40))
	close("ShoreStub_")

# 베이지 벽돌무늬 집. 1층은 침·뜸 치료원이다(업종과 이름은 지어냄).
func clinic(house: Dictionary,height: Callable) -> void:
	var w := face(house,1,HIGH_LANE)
	const FROM := 4.25
	const TOP := 6.50
	clad(FROM,w+.10,-.35,TOP,FACE,STACK)
	quad([Vector3(w+.10,-.35,FACE),Vector3(w+.10,-.35,-1.0),Vector3(w+.10,TOP,-1.0),Vector3(w+.10,TOP,FACE)],[Vector2(0,.35),Vector2(1.13,.35),Vector2(1.13,-TOP),Vector2(0,-TOP)],STACK)
	b((FROM+w)*.5,TOP+.04,.10,w-FROM+.24,.12,.26,"6f5f5c")
	b((FROM+w)*.5,.0,.145,w-FROM,.20,.03,"4e4a47")
	# 자줏빛 처마와 매입등
	var tilt := wall.basis*Basis(Vector3.RIGHT,.84)
	piece(wall*Vector3((FROM+w)*.5+.05,2.43,.31),Vector3(w-FROM+.12,.03,.50),EDGING,tilt)
	for i in 5:
		piece(wall*Vector3(FROM+.4+i*.86,2.442,.325),Vector3(.018,.03,.50),"4a3e43",tilt)
	b((FROM+w)*.5+.05,2.225,.475,w-FROM+.12,.05,.03,"51454a")
	b((FROM+w)*.5+.05,2.215,.31,w-FROM+.10,.03,.34,"b7a98c")
	for x: float in [5.55,6.30]:
		rod(Vector3(x,2.192,.33),Vector3(x,2.202,.33),.055,"fff0cf")
	# 현관 미닫이 두 짝과 위 유리
	b(5.93,1.03,.15,1.74,2.20,.05,"2c211d")
	b(5.93,1.97,.185,1.60,.22,.02,"4d5654")
	for i in 2:
		var x := 5.52+i*.80
		b(x,.91,.19+.03*i,.80,1.84,.035,"3f2f29")
		b(x+.03,.98,.212+.03*i,.23,1.52,.012,"65675f")
		for k in 3:
			b(x-.05+k*.08,.98,.222+.03*i,.014,1.52,.012,"2a201c")
		for k in 12:
			b(x+.03,.28+k*.127,.222+.03*i,.23,.012,.012,"2a201c")
	b(5.93,.0,.34,1.74,.11,.34,"8f8d86")
	b(6.86,1.06,.17,.11,.14,.05,"2f2f30")
	b(6.86,1.42,.155,.085,.36,.012,"e9e6da")
	# 살창
	b(7.57,1.56,.15,.92,.84,.03,"3f4a49")
	for i in 9:
		b(7.14+i*.108,1.56,.23,.026,.90,.026,"26211f")
	for y: float in [1.16,1.40,1.72,1.96]:
		b(7.57,y,.235,.98,.034,.03,"26211f")
	# 2층
	window(6.95,4.30,1.50,1.10,FACE,"4a403c")
	window(8.10,4.50,.42,.72,FACE,"4a403c")
	piece(wall*Vector3(8.10,4.98,.32),Vector3(.62,.04,.38),EDGING,wall.basis*Basis(Vector3.RIGHT,.22))
	outdoor(8.12,3.02,.32,.62,.60)
	pipe([Vector3(7.72,6.3,.20),Vector3(7.72,3.4,.20),Vector3(7.86,3.25,.20),Vector3(7.86,2.72,.20)],.040,"c9bda2")
	# 타일 깐 앞자리
	tiles(FROM+.16,w,height)
	hoist(4.80,.50,-1.25,"b9372f","はり・きゅう\n凪の治療院","f0eee6","2d2a28",height)
	hoist(8.12,.52,-.55,"f0eee6","朝のツボ\n体操会","3d8bb8","f0eee6",height)
	bonsai(7.62,height)
	close("ShoreClinic_")

# 현관 앞 밝은 타일. 골목 바닥에서 4 cm 솟는다.
func tiles(from: float,to: float,height: Callable) -> void:
	const OUT := .62
	var count := roundi((to-from)/.30)
	for i in count:
		var x := lerpf(from,to,(i+.5)/count)
		var at := wall*Vector3(x,0,.40)
		var y := level(Vector2(at.x,at.z),height,{})-wall.origin.y
		for k in 2:
			b(x,y+.01,FACE+.125+k*.245,(to-from)/count-.012,.07,.233,["b9b4a4","b1ac9d","bfbaa9"][(i*2+k)%3])
		b(x,y-.01,(FACE+OUT)*.5,(to-from)/count,.07,OUT-FACE+.03,"85827a")

# 받침돌에 꽂은 세로 깃발. 앞뒤에 같은 글자를 쓴다.
func hoist(x: float,z: float,turn: float,disc_tint: String,words: String,cloth: String,ink: String,height: Callable) -> void:
	var y := stand(x,z,height)
	var home := wall
	wall = home*Transform3D(Basis(Vector3.UP,turn),Vector3(x,y,z))
	b(0,.13,0,.24,.22,.24,"96938a")
	rod(Vector3(0,.2,0),Vector3(0,2.22,0),.012,"c5c6c2")
	rod(Vector3(0,2.14,.03),Vector3(0,2.18,-.44),.008,"c5c6c2")
	# 천은 조금씩 휘어 있다.
	for i in 24:
		var at := 2.13-(i+.5)*.069
		piece(wall*Vector3(.012*sin(i*.42),at,-.225),Vector3(.005,.072,.40),cloth,wall.basis*Basis(Vector3.BACK,.07*cos(i*.42)))
	var lines := words.split("\n")
	for side: float in [-1.,1.]:
		var face_out := wall
		wall = face_out*Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(side*.018,1.87,-.225))
		disc(Vector3.ZERO,.14,.006,disc_tint)
		block("凪" if words.begins_with("は") else "元",0,0,.010,.16,cloth,4)
		for j in lines.size():
			var tall_words := "\n".join(lines[j].split(""))
			var label := block(tall_words,(.5-j)*.17,-.83 if j else -.72,.004,.135 if j else .105,ink,5)
			label.line_spacing = -18.
		wall = face_out
	wall = home

# 흰 화분의 다듬은 소나무
func bonsai(x: float,height: Callable) -> void:
	var y := stand(x,.44,height)
	b(x,y+.15,.44,.30,.22,.26,"d9d7cf")
	b(x,y+.27,.44,.36,.04,.31,"e4e2da")
	pipe([Vector3(x,y+.25,.44),Vector3(x-.05,y+.50,.46),Vector3(x+.05,y+.72,.42),Vector3(x+.01,y+.92,.45)],.022,"5d4a3a")
	var rng := RandomNumberGenerator.new()
	rng.seed = 328
	for ball: Array in [[-.17,.55,.0,.13],[.18,.68,.03,.14],[-.09,.84,.06,.13],[.05,1.0,.0,.16]]:
		for k in 46:
			var way := Vector3(rng.randfn(),rng.randfn()*.6,rng.randfn()).normalized()*rng.randf_range(.3,1.)*float(ball[3])
			piece(wall*Vector3(x+ball[0]+way.x,y+ball[1]+way.y,.44+ball[2]+way.z),Vector3(.075,.010,.034),["3c5a34","486a3c","2f4a2c"][k%3],Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.7,.7)))

# 다다미 가게(N337 H090). 녹슨 긴 간판 아래 커튼 친 유리문 네 칸.
func tatami(house: Dictionary,height: Callable) -> void:
	var w := face(house,3,LOW_LANE)
	const SEAM := 3.86
	const TOP := 6.52
	clad(-.10,SEAM,-.35,TOP,FACE,RIBTAN)
	b(1.75,.98,.14,3.62,2.10,.04,SHADE)
	var posts := [.02,.88,1.72,2.58,3.52]
	for i in 4:
		var a: float = posts[i]
		var wide: float = posts[i+1]-a
		var mid := a+wide*.5
		drapery(a,a+wide,.48,1.92,.178,i)
		b(mid,.22,.19,wide-.05,.46,.03,"77736d")
		b(mid,.47,.205,wide,.05,.05,MULLION)
		b(mid,1.93,.205,wide,.06,.05,MULLION)
		b(mid,-.03,.205,wide,.05,.06,MULLION)
	for x: float in posts:
		b(x,.97,.215,.055,2.06,.07,MULLION)
	b(3.68,1.0,.19,.22,2.1,.12,"4c463f")
	b(1.76,-.10,.30,3.7,.16,.34,"84827a")
	# 유리에 붙인 글씨와 종이
	b(.70,1.12,.225,.10,1.34,.006,"e6e3d8")
	block("\n".join("畳の表替えいたします".split("")),.70,1.12,.232,.095,"2a2826",3)
	b(.36,.80,.225,.40,.34,.006,"dfe3de")
	b(.36,1.02,.226,.32,.11,.006,"b8413a")
	paint("新 畳",.36,1.02,.232,.075,"f0eee6")
	for j in 4:
		b(.36,.90-j*.065,.230,.30,.012,.004,"8b958f")
	block("\n".join("汐路たたみ店".split("")),1.32,1.18,.226,.155,"c2543a",4)
	block("\n".join("新畳・裏返し".split("")),1.56,1.38,.226,.072,"d9d7cb",3)
	b(2.12,.98,.225,.52,.36,.006,"e5e2d6")
	b(2.12,1.11,.229,.50,.08,.006,"3a5e8c")
	paint("ふすま・障子張替え",2.12,1.11,.234,.040,"f0eee6")
	block("汐路たたみ店",2.12,.96,.232,.068,"a8352d",3)
	fascia()
	# 2층 창과 흰 난간, 비스듬한 빨래 막대
	window(1.80,3.92,1.70,1.10,FACE,"57514a")
	b(1.80,3.08,.34,1.90,.05,.44,"77705f")
	for i in 12:
		var x := .90+i*.164
		pipe([Vector3(x,3.10,.50),Vector3(x,3.30,.60),Vector3(x,3.62,.56)],.009,"c9cac6")
	for y: float in [3.12,3.62]:
		b(1.80,y,.56,1.86,.028,.028,"c9cac6")
	bar(Vector3(1.70,2.62,.30),Vector3(2.92,2.86,.62),.022,"c2c0b8")
	b(1.80,4.62,.34,2.0,.05,.44,"5b554d")
	outdoor(.10,2.76,.34,.70,.56)
	for i in 6:
		b(SEAM-.16,3.0+i*.55,.18,.03,.34,.03,"6b4b36")
	pipe([Vector3(3.80,6.4,.20),Vector3(3.80,.05,.20)],.040,"6f675c")
	close("ShoreTatami_")
	diner(w,SEAM,TOP,height)

# 색이 바랜 흰 칸과 노란 칸. 녹은 위아래 가장자리에서 흘러내린다.
func fascia() -> void:
	const LOW := 1.97
	const HIGH := 2.44
	const Z := .33
	b(1.96,(LOW+HIGH)*.5,(FACE+Z)*.5-.01,4.16,HIGH-LOW,Z-FACE-.02,"5c3824")
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(-.12,LOW,Z),Vector3(4.04,LOW,Z),Vector3(4.04,HIGH,Z),Vector3(-.12,HIGH,Z)]
	var marks := [Vector2(0,0),Vector2(4.16,0),Vector2(4.16,1),Vector2(0,1)]
	for k: int in [0,2,1,0,3,2]:
		sheet.set_normal(wall.basis*Vector3.BACK)
		sheet.set_uv(marks[k])
		sheet.add_vertex(wall*(corners[k] as Vector3))
	var noise := FastNoiseLite.new()
	noise.seed = 337
	noise.frequency = .022
	noise.fractal_octaves = 5
	var cloud := ImageTexture.create_from_image(noise.get_seamless_image(512,512))
	var rust := ShaderMaterial.new()
	rust.shader = Shader.new()
	# 칠은 가운데에 남고 가장자리와 이음새부터 녹이 번진다. 녹물은 세로로 흐른다.
	rust.shader.code = """shader_type spatial;
#define PART_KIND 0
uniform sampler2D cloud: repeat_enable,filter_linear_mipmap_anisotropic;
void fragment() {
	float n = texture(cloud,UV*vec2(.75,.42)).r;
	float fine = texture(cloud,UV*vec2(2.6,1.3)+.37).r;
	float run = texture(cloud,UV*vec2(3.4,.09)+.13).r;
	float edge = max(smoothstep(.72,1.,UV.y),smoothstep(.26,0.,UV.y));
	float seam = max(smoothstep(.55,0.,UV.x),smoothstep(3.6,4.16,UV.x));
	seam = max(seam,smoothstep(.22,0.,abs(UV.x-1.98))*.7);
	float wear = n*.62+fine*.22+run*.34+edge*.34+seam*.30;
	float bare = smoothstep(.80,.90,wear);
	float stain = smoothstep(.56,.86,wear);
	vec3 paint = mix(vec3(.50,.45,.37),vec3(.52,.33,.075),step(1.98,UV.x));
	vec3 iron = mix(vec3(.17,.055,.018),vec3(.36,.13,.035),fine);
	ALBEDO = mix(mix(paint,paint*vec3(.80,.50,.28),stain),iron,bare);
	ROUGHNESS = mix(.62,.95,bare);
}
"""
	rust.set_shader_parameter("cloud",cloud)
	sheet.set_material(rust)
	var node := MeshInstance3D.new()
	node.name = "TatamiSign"
	node.mesh = sheet.commit()
	add_child(node)
	b(1.96,HIGH+.012,(FACE+Z)*.5,4.20,.025,Z-FACE+.03,"5a3522")
	b(1.96,LOW-.01,(FACE+Z)*.5,4.20,.025,Z-FACE+.02,"4e2f20")
	block("汐路たたみ店",.98,2.21,Z+.006,.25,"33363a",8)
	block("襖・障子・畳表",2.95,2.24,Z+.006,.13,"94482a",5)
	paint("見積り無料",2.95,2.06,Z+.006,.07,"5f7f96")

# 옆집 밥집. 자세한 앞면은 N352에서 이어 만든다.
func diner(w: float,from: float,top: float,height: Callable) -> void:
	clad(from,w+.10,-.35,top,FACE,ASH)
	quad([Vector3(w+.10,-.35,FACE),Vector3(w+.10,-.35,-1.2),Vector3(w+.10,top,-1.2),Vector3(w+.10,top,FACE)],[Vector2(0,.35),Vector2(1.33,.35),Vector2(1.33,-top),Vector2(0,-top)],ASH)
	b(1.8+w*.5,top+.04,.08,w-from+.2,.10,.26,"6b665e")
	var mid := (from+w)*.5+.05
	b(mid,1.0,.15,w-from-.24,2.08,.05,"2a2422")
	b(mid,.14,.20,w-from-.12,.44,.07,"57524a")
	for i in 4:
		b(from+.28+i*.42,1.12,.19,.36,1.60,.02,"4b4a42" if i%2 else "524f46")
		b(from+.07+i*.42+.0,1.0,.21,.05,2.04,.05,"3c2c25")
	b(mid,2.22,.42,w-from-.06,.32,.10,"231f1e")
	block("月見食堂",mid+.10,2.22,.478,.19,"e4e0d2",5)
	disc(Vector3(from+.30,2.22,.478),.085,.01,"e4e0d2")
	disc(Vector3(from+.335,2.24,.482),.070,.01,"231f1e")
	tin_awning(from-.02,w+.03)
	put("meter_box",from+.20,1.46,FACE+.06,"d8d3bf")
	pipe([Vector3(from+.20,1.24,.24),Vector3(from+.20,.04,.24)],.018,"8c877b")
	pipe([Vector3(from+.06,6.3,.21),Vector3(from+.06,2.86,.21)],.036,"b9b6aa")
	pipe([Vector3(from+.20,3.6,.20),Vector3(from+.20,1.86,.20)],.018,"8c877b")
	window(4.72,3.42,1.02,1.05,FACE,"3a3633")
	# 음식 견본을 넣는 낮은 진열대
	b(mid+.18,stand(mid+.18,.46,height)+.32,.46,.98,.64,.44,"30271f")
	sample_case(mid+.18)
	put("broom_set",w-.22,.02,FACE+.02)
	close("ShoreDiner_")

# 골이 진 함석 차양. 벽에서 앞으로 기울고 아래에서 쇠 받침 둘이 받친다.
func tin_awning(x0: float,x1: float) -> void:
	const BACK := Vector2(2.74,.12)
	const EDGE := Vector2(2.52,.92)
	var count := roundi((x1-x0)/.0375)
	var last := Vector2(x0,0.)
	for i in range(1,count+1):
		var next := Vector2(lerpf(x0,x1,float(i)/count),.011*sin(PI*i*.5))
		var top_ := [Vector3(last.x,EDGE.x+last.y,EDGE.y),Vector3(next.x,EDGE.x+next.y,EDGE.y),Vector3(next.x,BACK.x+next.y,BACK.y),Vector3(last.x,BACK.x+last.y,BACK.y)]
		var uv := [Vector2(last.x,.83),Vector2(next.x,.83),Vector2(next.x,0),Vector2(last.x,0)]
		quad(top_,uv,GROOVED)
		var under := [top_[1],top_[0],top_[3],top_[2]]
		quad(under.map(func(p: Vector3) -> Vector3: return p-Vector3(0,.004,0)),[uv[1],uv[0],uv[3],uv[2]],GROOVED)
		last = next
	b((x0+x1)*.5,EDGE.x-.035,EDGE.y-.03,x1-x0,.035,.035,"6d6a62")
	for x: float in [x0+.10,x1-.10]:
		bar(Vector3(x,2.30,FACE),Vector3(x,EDGE.x-.04,EDGE.y-.05),.022,"6d6a62")

# 둥근 유리 덮개를 씌운 음식 견본 진열대. 접시와 차림은 지어낸 것이다.
func sample_case(x: float) -> void:
	const Z := .44
	const SIDES := 10
	b(x,.665,Z,1.0,.05,.46,"4a3a2c")
	b(x,.70,Z,.92,.02,.38,"d8cdb0")
	for i in 5:
		var at := Vector3(x-.36+i*.18,.725,Z+.05+.05*(i%2))
		rod(at,at+Vector3(0,.016,0),.068,["ece6d6","34414a","ece6d6","7a3b2c","ece6d6"][i])
		rod(at+Vector3(0,.016,0),at+Vector3(0,.04,0),.046,["b9762f","d9d2b8","5f7a3c","c9973f","a4482f"][i])
	for i in 4:
		b(x-.33+i*.22,.84,Z-.12,.17,.12,.008,["efe7d0","e2c98a","efe7d0","d9b7a0"][i])
	# 유리는 살만 두고, 앞쪽으로 둥글게 휜 어두운 테를 두른다.
	for side: float in [-.48,0.,.48]:
		var arc := []
		for k in SIDES+1:
			var turn := PI*.5*k/SIDES
			arc.append(Vector3(x+side,.70+.30*sin(turn),Z-.18+.38*cos(turn)))
		for k in SIDES:
			bar(arc[k],arc[k+1],.018,"8a8c80")
	b(x,1.0,Z-.18,1.0,.025,.03,"8a8c80")
	b(x,.71,Z+.20,1.0,.025,.03,"8a8c80")
	for i in 3:
		flyer(x-.30+i*.30,.36,Z+.246,.22,.31,[Vector2i(2,2),Vector2i(4,3),Vector2i(1,2)][i],.02*(i-1))

# --- 서쪽 ---------------------------------------------------------------

# 하늘색 줄무늬 천막을 편 채 닫은 가게(N328 H225·H270)
func blue_awning(house: Dictionary,height: Callable,village: Node3D) -> void:
	var w := face(house,3,HIGH_LANE)
	const TOP := 6.62
	const LINE := .20
	const SPLIT := 4.42
	clad(-.10,w+.05,-.35,4.55,FACE,PEBBLE)
	clad(-.10,w+.05,4.40,TOP,FACE,RIB)
	quad([Vector3(-.10,-.35,-1.0),Vector3(-.10,-.35,FACE),Vector3(-.10,TOP,FACE),Vector3(-.10,TOP,-1.0)],[Vector2(0,.35),Vector2(1.13,.35),Vector2(1.13,-TOP),Vector2(0,-TOP)],PEBBLE)
	b(w*.5,TOP+.04,.10,w+.2,.10,.24,"6b665e")
	b(2.80,1.05,.14,4.86,2.20,.04,SHADE)
	var edges := [.40,1.54,2.70,3.86,5.18]
	for i in 4:
		var wide: float = edges[i+1]-edges[i]
		shutter(edges[i],wide,.02,2.02,"0#5b5750",LINE)
		b(edges[i],1.05,LINE+.05,.075,2.12,.07,"4b463f")
	b(edges[4],1.05,LINE+.05,.075,2.12,.07,"4b463f")
	b(2.80,2.17,LINE+.145,4.92,.32,.03,"45413b")
	b(1.92,1.18,LINE+.055,.30,.42,.006,"cdb25a")
	b(1.92,1.24,LINE+.060,.22,.10,.006,"8b5a34")
	paint("貸 店 舗",1.92,1.10,LINE+.064,.062,"5a4a30")
	b(w*.5,.0,LINE+.10,w,.12,.30,"7f7e76")
	b(w*.5,2.46,.15,w+.06,.50,.05,SHADE)
	drape(w)
	quad([Vector3(w+.04,-.35,-1.),Vector3(w+.04,-.35,.60),Vector3(w+.04,4.4,.60),Vector3(w+.04,4.4,-1.)],[Vector2(0,.35),Vector2(1.6,.35),Vector2(1.6,-4.4),Vector2(0,-4.4)],RIB)
	# 천막 위 함석 처마와 물받이
	piece(wall*Vector3(w*.5,2.62,.44),Vector3(w+.30,.045,.72),"5d5a55",wall.basis*Basis(Vector3.RIGHT,.16))
	for i in 27:
		piece(wall*Vector3(-.10+i*(w+.2)/26.,2.648,.44),Vector3(.035,.03,.72),"6b6862",wall.basis*Basis(Vector3.RIGHT,.16))
	rod(Vector3(-.15,2.50,.82),Vector3(w+.15,2.54,.82),.050,"54504a")
	# 2층 나무 창과 낮은 난간
	window(3.05,3.42,1.62,.92,FACE,"4c3f33")
	for x: float in [2.55,3.05,3.55]:
		b(x,3.42,.20,.44,.84,.012,"7c6745")
	for i in 14:
		b(2.22+i*.128,3.12,.34,.016,.34,.016,"8f8a7c")
	for y: float in [2.96,3.29]:
		b(3.05,y,.34,1.74,.03,.03,"8f8a7c")
	window(.90,3.62,.80,.92,FACE,"544b40")
	# 윗지붕 처마
	piece(wall*Vector3(w*.5,4.50,.50),Vector3(w+.34,.05,.92),"686660",wall.basis*Basis(Vector3.RIGHT,.20))
	b(w*.5,4.36,.42,w+.2,.03,.70,"a79c88")
	rod(Vector3(-.15,4.38,.96),Vector3(w+.15,4.38,.96),.045,"5b564e")
	for x: float in [1.4,4.0]:
		window(x,5.50,1.20,.84,FACE,"5d5a53")
	# 북쪽 모서리의 굵은 배관과 계량기
	pipe([Vector3(5.30,4.3,.22),Vector3(5.30,2.9,.22),Vector3(5.24,2.7,.34),Vector3(5.32,2.35,.24),Vector3(5.32,.05,.24)],.050,"8c877b")
	put("meter_gas",5.40,.42,FACE+.04,"efe2dc")
	bundle(.2,w,2.90,.17)
	leaves(.20,.44,.62,40,height)
	var low := stand(4.86,.42,height)
	b(4.86,low+.10,.42,.46,.20,.26,"5b5348")
	var bush := []
	for item: Array in [[4.72,.44,.40,.3],[4.95,.46,.46,2.2],[5.10,.40,.34,4.1]]:
		var at := wall*Vector3(item[0],low+.16,item[1])
		bush.append(["shrub",at.x,at.y,at.z,item[2],item[3]])
	village.plant_groups(bush)
	close("ShoreBlue_")

# 바랜 흰 천에 푸른 줄 묶음. 앞자락은 물결 모양으로 처진다.
func drape(w: float) -> void:
	const BACK := 2.26
	const EDGE := 1.66
	const OUT := .84
	var tilt := wall.basis*Basis(Vector3.RIGHT,atan((BACK-EDGE)/(OUT-FACE)))
	var long := Vector2(BACK-EDGE,OUT-FACE).length()
	var middle := Vector3(0,(BACK+EDGE)*.5,(FACE+OUT)*.5)
	var bands := [[-.115,.030,"4c6f9a"],[-.070,.018,"e3e4da"],[-.035,.030,"3f5f8c"],[.005,.018,"e3e4da"],[.040,.030,"4c6f9a"],[.085,.016,"8b6a4a"],[.120,.050,"8fb0b4"]]
	var pitch := (w-.84)/5.
	piece(wall*(middle+Vector3(w*.5,0,0)),Vector3(w-.02,.012,long),CLOTH,tilt)
	# 볕에 덜 바랜 위쪽과 앞쪽의 푸른 물
	for k in 6:
		var t := k/5.
		piece(wall*(middle+Vector3(w*.5,0,0))+tilt*Vector3(0,.003+.0004*k,-long*.5+.03+k*.045),Vector3(w-.02,.010,.05),Color(SEA).lerp(Color(CLOTH),t).to_html(false),tilt)
		piece(wall*(middle+Vector3(w*.5,0,0))+tilt*Vector3(0,.003+.0004*k,long*.5-.02-k*.030),Vector3(w-.02,.010,.035),Color(SEA).lerp(Color(CLOTH),t).to_html(false),tilt)
	for i in 6:
		for item: Array in bands:
			piece(wall*(middle+Vector3(.42+i*pitch+item[0],0,0))+tilt*Vector3(0,.008,0),Vector3(item[1],.010,long),item[2],tilt)
	var count := roundi(w/.030)
	for i in count:
		var x := (i+.5)*w/count
		var drop := .15+.055*absf(sin(x*PI/.40))
		var near := fposmod(x-.42+.14,pitch)-.14
		var tint := SEA
		for item: Array in bands:
			if absf(near-item[0])<item[1]*.5+.004:
				tint = ["6b5140","a9763f","4c6f9a"][i%3]
		b(x,EDGE-drop*.5,OUT+.006*sin(x*9.),w/count+.002,drop,.008,tint)
	rod(Vector3(.0,EDGE,OUT-.01),Vector3(w,EDGE,OUT-.01),.014,"b9bdb8")
	for x: float in [.04,w*.5,w-.04]:
		bar(Vector3(x,1.60,FACE+.08),Vector3(x,EDGE-.01,OUT-.03),.020,"8b8f8c")

# 긴 잎 화분(잎란)
func leaves(x: float,z: float,tall_leaf: float,count: int,height: Callable) -> void:
	var y := stand(x,z,height)
	b(x,y+.11,z,.30,.20,.26,"3f5a50")
	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(x*100)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in count:
		var turn := rng.randf()*TAU
		var out := Vector3(cos(turn),0,sin(turn)*.7)
		var side := Vector3(-sin(turn),0,cos(turn))
		var size := tall_leaf*rng.randf_range(.6,1.)
		var lean := rng.randf_range(.15,.95)
		var foot := Vector3(x,y+.18,z)+out*rng.randf_range(0,.09)
		var tone := Color(["4a7030","5c8238","3c6028"][k%3]).srgb_to_linear()
		var last := []
		for j in 6:
			var t := j/5.
			var at := foot+out*lean*size*t*t*.85+Vector3.UP*size*t*(1.-.42*lean*t)
			var wide: float = [.008,.022,.048,.052,.032,.001][j]
			var row := [at-side*wide,at-Vector3.UP*wide*.35,at+side*wide]
			if last:
				for c in 2:
					for q: Vector3 in [last[c],row[c+1],last[c+1],last[c],row[c],row[c+1]]:
						tool.set_color(tone)
						tool.add_vertex(wall*q)
			last = row
	tool.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .55
	tool.set_material(mat)
	var node := MeshInstance3D.new()
	node.name = "ShoreLeaves"
	node.mesh = tool.commit()
	add_child(node)

# 크림색 회벽집과 돌 화단(N337 H225)
func stucco(house: Dictionary,height: Callable,village: Node3D) -> void:
	var w := face(house,3,LOW_LANE)
	const TOP := 6.78
	clad(-.02,w+.16,-.35,TOP,FACE,CREAM)
	quad([Vector3(w+.16,-.35,FACE),Vector3(w+.16,-.35,-.8),Vector3(w+.16,TOP,-.8),Vector3(w+.16,TOP,FACE)],[Vector2(0,.35),Vector2(.93,.35),Vector2(.93,-TOP),Vector2(0,-TOP)],CREAM)
	b(w*.5,TOP+.03,.10,w+.2,.10,.24,"8f897c")
	# 1층 위로 길게 나온 콘크리트 처마. 끝이 살짝 들린다.
	b(w*.5+.05,2.86,.44,w+.22,.11,.74,"9b9384")
	b(w*.5+.05,2.79,.42,w+.16,.04,.66,"b8af9c")
	b(w*.5+.05,2.93,.80,w+.24,.05,.05,"7f786b")
	# 남쪽 살창과 벽돌 띠
	b(1.05,.42,.15,2.30,.44,.05,"8e4a35")
	for y: float in [.27,.42,.57]:
		b(1.05,y,.178,2.30,.012,.006,"a9a093")
	b(1.05,1.46,.15,1.96,1.30,.05,"3a3532")
	b(1.05,1.46,.18,1.86,1.20,.02,"8a9292")
	for i in 14:
		b(.17+i*.136,1.46,.225,.022,1.24,.022,"33302e")
	# 현관: 조각한 나무 상인방과 미닫이
	b(3.12,.98,.15,1.50,2.20,.05,"2c2522")
	b(3.12,1.84,.19,1.36,.34,.03,"3a2f29")
	for i in 9:
		disc(Vector3(2.56+i*.14,1.84+.035*sin(i*1.9),.212),.055,.02,"554438" if i%2 else "4a3b31")
	for i in 2:
		var x := 2.78+i*.68
		b(x,.80,.19+.03*i,.68,1.62,.03,"342b27")
		for k in 8:
			b(x-.28+k*.08,.86,.21+.03*i,.022,1.42,.014,"43372f")
	b(3.12,-.02,.42,1.56,.14,.54,"7d7b73")
	# 큰 창과 환기 갓
	b(5.10,1.40,.15,1.66,1.24,.05,"332c29")
	b(5.10,1.40,.185,1.54,1.12,.02,"3e4544")
	b(5.02,1.40,.20,.05,1.14,.03,"332c29")
	b(6.08,2.20,.29,.38,.26,.32,"8f9292")
	piece(wall*Vector3(6.08,2.34,.30),Vector3(.40,.03,.38),"a5a8a7",wall.basis*Basis(Vector3.RIGHT,.32))
	b(6.08,2.065,.30,.33,.03,.28,"3c3a38")
	# 옆문: 위는 무늬 유리, 아래는 갈색 철판
	b(6.80,.78,.15,.80,1.72,.05,"3c302b")
	b(6.80,1.16,.19,.62,.74,.02,"8b9390")
	b(6.80,.34,.19,.64,.72,.02,"4a3a34")
	b(6.80,.74,.20,.70,.06,.03,"3c302b")
	disc(Vector3(6.50,.74,.235),.032,.05,"b9b9b2")
	b(6.80,-.10,.36,.90,.14,.44,"8a8880")
	# 전기·가스 계량기와 배관
	put("meter_box",7.38,1.78,FACE+.02,"b9bcbb")
	tubing([Vector3(7.38,1.36,.19),Vector3(7.38,.05,.19)],.020,"57544f")
	pipe([Vector3(7.62,6.2,.22),Vector3(7.62,3.0,.22),Vector3(7.70,2.7,.22),Vector3(7.70,.05,.22)],.050,"57524b")
	put("meter_gas",6.20,.02,FACE+.02)
	upper(w)
	close("ShoreStucco_")
	garden_bed(height,village)

func upper(w: float) -> void:
	for item: Array in [[1.75,1.30],[3.85,1.42],[5.85,1.10]]:
		var x: float = item[0]
		var wide: float = item[1]
		window(x,3.74,wide,1.22,FACE,"6e685d")
		b(x-wide*.22,3.74,.20,wide*.44,1.14,.012,"b7bbb5")
		var count := roundi(wide/.115)
		for i in count+1:
			var at := x-wide*.5-.04+i*(wide+.08)/count
			pipe([Vector3(at,3.06,.30),Vector3(at,3.22,.38),Vector3(at,3.54,.34)],.008,"2c2b2b")
		for y: float in [3.10,3.54]:
			b(x,y,.34,wide+.12,.024,.024,"2c2b2b")
		for side: float in [-1,1]:
			b(x+side*(wide*.5+.05),3.54,.24,.024,.024,.22,"2c2b2b")
	outdoor(2.62,2.96,.36,.72,.56)
	# 3층은 처마 위로 반쯤 가린다.
	piece(wall*Vector3(w*.5,4.86,.46),Vector3(w+.30,.06,.80),"777267",wall.basis*Basis(Vector3.RIGHT,.12))
	b(w*.5,4.74,.42,w+.2,.03,.62,"aea490")
	rod(Vector3(-.10,4.76,.87),Vector3(w+.20,4.76,.87),.045,"5b564e")
	for x: float in [1.75,3.85,5.85]:
		window(x,5.72,1.15,.86,FACE,"6e685d")

# 둥근 막돌을 두 줄로 두른 좁은 화단. 남천과 덩굴이 길 쪽으로 넘친다.
func garden_bed(height: Callable,village: Node3D) -> void:
	const FROM := 4.05
	const TO := 6.02
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radius = .5
	ball.height = 1.
	ball.radial_segments = 14
	ball.rings = 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 3370
	for row in 3:
		for i in 9:
			var x := lerpf(FROM,TO,(i+.5*(row%2))/8.5)
			var at := wall*Vector3(x,0,.56)
			var y := level(Vector2(at.x,at.z),height,{})-wall.origin.y
			var size := Vector3(rng.randf_range(.22,.31),rng.randf_range(.19,.26),rng.randf_range(.22,.32))
			var turn := Basis.from_euler(Vector3(rng.randf_range(-.4,.4),rng.randf()*TAU,rng.randf_range(-.4,.4)))
			tool.append_from(ball,0,wall*Transform3D(turn*Basis.from_scale(size),Vector3(x,y+.08+row*.165,.60-row*.05+rng.randf_range(-.03,.03))))
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color("d8cfbd")
	rock.albedo_texture = picture("p_stone_riser","Color",false,false)
	rock.normal_enabled = true
	rock.normal_texture = picture("p_stone_riser","NormalGL",true,false)
	rock.uv1_triplanar = true
	rock.uv1_scale = Vector3.ONE*1.6
	rock.roughness = .92
	tool.set_material(rock)
	var node := MeshInstance3D.new()
	node.name = "ShoreRocks"
	node.mesh = tool.commit()
	add_child(node)
	b((FROM+TO)*.5,.30,.36,TO-FROM,.62,.44,"3d352b")
	close("ShoreSoil_")
	var plants := []
	for item: Array in [["shrub",4.35,.42,.40,.5],["shrub",4.62,.36,.52,1.4],["shrub",4.95,.42,.50,2.1],["shrub",5.22,.36,.56,3.3],["shrub",5.48,.42,.44,4.0],["shrub",5.74,.40,.38,5.2],["fern",4.25,.60,.44,1.],["fern",4.85,.62,.40,3.],["fern",5.45,.62,.46,5.]]:
		var at := wall*Vector3(item[1],.56,item[2])
		plants.append([item[0],at.x,at.y,at.z,item[3],item[4]])
	# 현관 남쪽의 화분 자리
	for item: Array in [["shrub",1.75,.46,.42,1.3],["fern",1.25,.48,.50,.4]]:
		var y := stand(item[1],item[2],height)
		b(item[1],y+.13,item[2],.30,.26,.26,"3f6f96" if item[1]>1.5 else "7a5a48")
		var at := wall*Vector3(item[1],y+.22,item[2])
		plants.append([item[0],at.x,at.y,at.z,item[3],item[4]])
	close("ShorePots_")
	village.plant_groups(plants)
	for x: float in [4.25,4.75,5.25,5.75]:
		stand(x,.46,height)

# 모서리가 닳은 시멘트 턱. 문 앞에는 쇠 매트를 깐다.
func ledge(height: Callable) -> void:
	wall = Transform3D.IDENTITY
	var rng := RandomNumberGenerator.new()
	rng.seed = 3375
	var cache := {}
	var last := []
	var run := 0.
	var from := Vector2.ZERO
	for k in STEP_LINE.size()-1:
		var a: Vector2 = STEP_LINE[k]
		var c: Vector2 = STEP_LINE[k+1]
		var way := (c-a).normalized()
		var out := Vector2(way.y,-way.x)
		if out.x>0.:
			out = -out
		var count := maxi(1,roundi(a.distance_to(c)/.24))
		for i in range(0 if k==0 else 1,count+1):
			var at := a.lerp(c,float(i)/count)
			# 골목 가운데에서 잰 바닥 높이. 턱 위에서 재면 이미 높여 둔 값이 나온다.
			var middle := at+out*1.5
			var floor_y := level(Vector2(middle.x,-middle.y),height,cache)+.022
			var worn := rng.randf_range(0.,.022)
			var row := []
			for item: Array in [[-.10,STEP_HIGH],[STEP_WIDE-.05-worn,STEP_HIGH],[STEP_WIDE-worn*.5,STEP_HIGH-.035-worn],[STEP_WIDE,-.06]]:
				var flat := at+out*(item[0] as float)
				row.append(Vector3(flat.x,floor_y+(item[1] as float),-flat.y))
			if not last.is_empty():
				var next := run+from.distance_to(at)
				var v := [0.,.56,.61,.76]
				for j in 3:
					quad([row[j],last[j],last[j+1],row[j+1]],[Vector2(next,v[j]),Vector2(run,v[j]),Vector2(run,v[j+1]),Vector2(next,v[j+1])],LEDGE)
				run = next
			last = row
			from = at
	# 북쪽과 남쪽 끝의 마구리
	for item: Array in [[STEP_LINE[0],STEP_LINE[1]],[STEP_LINE[2],STEP_LINE[1]]]:
		var at: Vector2 = item[0]
		var out := (at-(item[1] as Vector2)).normalized()
		var side := Vector2(-.96,-.28)*STEP_WIDE*.5
		var middle := at+side*6.
		var y := level(Vector2(middle.x,-middle.y),height,cache)+.022
		var x := Vector3(out.x,0,-out.y).cross(Vector3.UP).normalized()
		piece(Vector3(at.x+side.x-out.x*.03,y+STEP_HIGH*.5-.035,-(at.y+side.y-out.y*.03)),Vector3(STEP_WIDE-.05,STEP_HIGH+.05,.06),"8f8a7e",Basis(-x,Vector3.UP,(-x).cross(Vector3.UP)))
	close("ShoreLedge_")

# 밥집의 칠판 입간판(N337 H180). 서쪽 담 밑에 세운다. 차림은 지어냈다.
func chalkboard(height: Callable) -> void:
	var at := Vector2(MENU_AT.x,-MENU_AT.y)
	var out := Vector3(.80,0,-.60)
	var x := Vector3.UP.cross(out)
	wall = Transform3D(Basis(x,Vector3.UP,out),Vector3(at.x,level(at,height,known)+.022,at.y))
	feet.append(wall.origin)
	for side: float in [1.,-1.]:
		var tilt := wall.basis*Basis(Vector3.RIGHT,-.13*side)
		var middle := wall*Vector3(0,.50,.075*side)
		piece(middle,Vector3(.52,.94,.022),"4a3525",tilt)
		piece(middle+tilt.z*.008*side,Vector3(.45,.82,.018),"262d2b",tilt)
	var face_ := wall
	wall = Transform3D(face_.basis*Basis(Vector3.RIGHT,-.13),face_*Vector3(0,.50,.075))
	paint("月見食堂",0.,.31,.020,.080,"e9e2cf")
	paint("本日の定食",0.,.19,.020,.052,"e0b660")
	for i in 4:
		paint(["あじの南蛮漬","豚汁とおむすび","いか天うどん","珈琲 三百円"][i],0.,.08-i*.105,.020,.050,["e6e3da","dfe6dc","e6e3da","d9a9a0"][i])
	wall = Transform3D.IDENTITY
	close("ShoreBoard_")

# --- 바닥 ---------------------------------------------------------------

# 북쪽 구간과 같은 판석을 벽 밑까지 잇는다.
func pave(height: Callable,left: Array,right: Array,first: float,final: float,lids: Array,edge:=MOSS,rise:=0.) -> void:
	wall = Transform3D.IDENTITY
	const GUTTER := .60
	const SEAM := .07
	var cache := {}
	var last := []
	var run := 0.
	var count := roundi((first-final)/.487)
	for i in count+1:
		var y := lerpf(first,final,float(i)/count)
		var a := Vector2(edge_x(left,y),-y)
		var c := Vector2(edge_x(right,y),-y)
		var row := []
		var middle := level(a.lerp(c,.5),height,cache)
		# 벽 밑 콘크리트 띠, 이끼 낀 이음, 판석 순서로 놓는다.
		for t: Vector2 in [a,a.move_toward(c,GUTTER-SEAM),a.move_toward(c,GUTTER),a.lerp(c,.4),a.lerp(c,.6),c.move_toward(a,GUTTER),c.move_toward(a,GUTTER-SEAM),c]:
			row.append(Vector3(t.x,clampf(level(t,height,cache),middle-.03,middle+.03)+.022+rise*clampf((25.-y)/2.5,0.,1.),t.y))
		for k: int in [0,1,6,7]:
			row[k].y += .014
		if i>0:
			var next := run+(row[3] as Vector3).distance_to(last[3])
			for k in 7:
				var skin: String = [CEMENT,MOSS,SLAB,SLAB,SLAB,MOSS,CEMENT][k]
				if skin==CEMENT and edge!=MOSS:
					skin = edge
				var u0 := a.distance_to(Vector2(row[k].x,row[k].z))
				var u1 := a.distance_to(Vector2(row[k+1].x,row[k+1].z))
				quad([row[k],row[k+1],last[k+1],last[k]],[Vector2(u0,next),Vector2(u1,next),Vector2(u1,run),Vector2(u0,run)],skin)
			run = next
		last = row
	var tubes := {}
	for p: Vector2 in lids:
		var flat := Vector2(p.x,-p.y)
		var y := level(flat,height,cache)
		tube(tubes,Vector3(flat.x,y+.022+rise,flat.y),.30,.012,"4c4d49")
		tube(tubes,Vector3(flat.x,y+.026+rise,flat.y),.25,.012,"5d5e58")
	finish_tubes(tubes,24)
