extends "res://world/districts/east/GateStone.gd"
## 신사 동쪽 문 밖 골목의 집들. N049·N046·N040·N037 사진에서 읽었다. 높이와 창 자리는 추정이다.
## 갈림길 북쪽은 회벽과 골함석을 이은 두 층 집, 남쪽은 낮은 골함석 헛간을 두른 크림색 집, 북쪽 끝은 초록 골판 울타리를 두른 널집이다.
## 석축과 담, 바닥은 GateStone.gd에 있다. 걷어 낸 옛 벽의 자리는 tools/world/gate_lane.py의 FACES와 같다.
const CORNER_POLE := Transform3D(Vector3(.995,0,-.0998),Vector3.UP,Vector3(.0998,0,.995),Vector3(305.20,23.06,-246.78))
const TIN_GREY := "a4adb1"
const TIN_NEW := "9caab3"
const STAINED := "2#b9b5a8"
const MAROON := "m#573a36"
const BROWN := "m#4d3b35"
const TIMBER := "4a3223"

func build_gate(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 40
	gear = HareStreetProps.new()
	gear.name = "GateGear"
	add_child(gear)
	# B2108의 골목 쪽과 남쪽
	frame(Vector3(305.28,0,-237.95),Vector3(.227,0,.974))
	balcony_bay()
	mortar_house()
	zinc_house()
	close("GateZinc_")
	# 옆 골목 쪽 벽. 어귀 2.4m는 옛 벽보다 1.7m 앞으로 나온 덧채라 골목이 어깨너비로 좁다. 자리는 tools/world/gate_lane.py의 ANNEX와 같다.
	frame(Vector3(307.98,0,-226.27),Vector3(.977,0,-.214))
	zinc_side(5.5,false)
	frame(Vector3(308.37,0,-224.62),Vector3(.953,0,-.303))
	zinc_side(ANNEX_LONG,true)
	zinc_overhang()
	close("GateSide_")
	# B2111의 골목 쪽과 북쪽
	cream_house()
	frame(Vector3(307.02,0,-241.94),Vector3(.219,0,.976))
	wooden_house()
	close("GateWood_")
	wall = Transform3D.IDENTITY
	green_fence()
	lamp_and_pole()
	finish_tubes(tubes,12)
	gear.finish()
	close("GateSmall_")

# 창살을 댄 낡은 나무 창. 칸 수만큼 유리를 나눈다.
func grid_window(x: float,y: float,w: float,h: float,columns: int,z := .08) -> void:
	b(x,y,z,w+.14,h+.14,.06,"3c2a20")
	b(x,y,z+.03,w,h,.02,"6f7a74")
	for i in columns+1:
		b(x-w*.5+i*w/columns,y,z+.06,.045,h+.04,.035,"46301f")
	for k in 3:
		b(x,y-h*.5+(k+.5)*h/3.,z+.055,w,.025,.02,"46301f")

# 회벽 한 면. 창 자리는 비워 둔다. UV의 y는 밑에서 잰다.
func plaster_face(x0: float,y0: float,x1: float,y1: float,z: float,skin: Material,title: String,holes := []) -> void:
	var xs := [x0,x1]
	var ys := [y0,y1]
	for hole: Rect2 in holes:
		xs.append_array([hole.position.x,hole.end.x])
		ys.append_array([hole.position.y,hole.end.y])
	xs.sort()
	ys.sort()
	var cells := []
	for i in xs.size()-1:
		for k in ys.size()-1:
			var mid := Vector2((xs[i]+xs[i+1])*.5,(ys[k]+ys[k+1])*.5)
			if xs[i+1]-xs[i]<.001 or ys[k+1]-ys[k]<.001 or holes.any(func(hole: Rect2) -> bool: return hole.has_point(mid)):
				continue
			var q := [Vector2(xs[i],ys[k]),Vector2(xs[i+1],ys[k]),Vector2(xs[i+1],ys[k+1]),Vector2(xs[i],ys[k+1])]
			cells.append([q.map(func(p: Vector2) -> Vector3: return Vector3(p.x,p.y,z)),q.map(func(p: Vector2) -> Vector2: return p-Vector2(x0,y0))])
	sheet(turned(cells),skin,title)
	# 창 자리의 벽 두께
	for hole: Rect2 in holes:
		var a := hole.position
		var c := hole.end
		var sides := []
		for edge: Array in [[a,Vector2(c.x,a.y)],[Vector2(c.x,a.y),c],[c,Vector2(a.x,c.y)],[Vector2(a.x,c.y),a]]:
			var p: Vector2 = edge[0]
			var q: Vector2 = edge[1]
			sides.append([[Vector3(p.x,p.y,z),Vector3(q.x,q.y,z),Vector3(q.x,q.y,z-.10),Vector3(p.x,p.y,z-.10)],[Vector2(0,.5),Vector2(p.distance_to(q),.5),Vector2(p.distance_to(q),.6),Vector2(0,.6)]])
		sheet(sides,skin,title+"Reveal")

func flat_age(value: float) -> Callable:
	return func(_x: float,_r: int) -> float: return value

# 뜯긴 자리와 이어 붙인 자리가 보이는 반투명 골판. 녹은 슬지 않는다.
func film_skin(tint: String,pitch := .034,gloss := .42) -> ShaderMaterial:
	var mat := ribbed_skin(tint,pitch,gloss,0.,0.,.75).duplicate() as ShaderMaterial
	mat.set_shader_parameter("rusty",0.)
	return mat

# --- 갈림길 북쪽 집 --------------------------------------------------------------

# 북쪽 끝 칸. 아래는 붉은 함석지붕, 위는 난간을 두른 마루와 누런 골판 차양이다. x는 북쪽 끝에서 남쪽으로
func balcony_bay() -> void:
	# 골목 쪽 낮은 널벽. 북쪽 끝은 골판 울타리가 가린다.
	b(1.55,23.45,.0,3.1,1.7,.05,"3a2f28")
	# 이층의 북쪽 면은 옆집 경계에서 3.1m 들어가 있다. x는 골목 모서리에서 0, 동쪽으로 갈수록 작아진다.
	var lane := wall
	wall = Transform3D(Basis(Vector3(-.974,0,.227).normalized(),Vector3.UP,Vector3(-.227,0,-.974).normalized()),lane*Vector3(3.19,0,0))
	const LEFT := -5.6
	const EDGE := -1.36
	plaster_face(EDGE,25.02,.13,28.45,.09,stucco("a9a18d",0.,.35,3.4,0.),"GateBayWall")
	b(EDGE-.05,26.75,.10,.10,3.5,.10,TIMBER)
	b((LEFT+EDGE)*.5,26.75,.04,EDGE-LEFT,3.6,.05,"33291f")
	# 난간 안쪽의 널문, 초록 커튼이 비치는 유리문, 레이스를 친 창
	var tints := ["5b4434","50382a","33584a","2f5a48","8b8f86","8b8f86"]
	for i in 6:
		var x := LEFT+.50+i*.62
		if i<2:
			b(x+.29,26.62,.085,.56,1.90,.03,tints[i])
		else:
			b(x+.29,26.62,.075,.58,1.90,.03,TIMBER)
			flat_pane(x+.05,25.76,x+.53,27.50,.094,tints[i],.16)
			for k in 3:
				b(x+.29,26.15+k*.44,.100,.50,.022,.015,TIMBER)
	b((LEFT+EDGE)*.5,27.64,.09,EDGE-LEFT,.10,.07,TIMBER)
	# 마루와 난간
	var long := EDGE-LEFT-.10
	var mid := LEFT+long*.5
	b(mid,25.62,.42,long,.06,.72,TIMBER)
	for i in 9:
		b(LEFT+.08+i*(long-.16)/8.,25.53,.42,.06,.11,.74,"3b291d")
	for y: float in [25.72,26.06,26.46]:
		b(mid,y,.78,long,.034,.034,BROWN)
	for i in 22:
		b(LEFT+.03+i*(long-.06)/21.,26.08,.78,.020,.76,.020,BROWN)
	for y: float in [25.72,26.06,26.46]:
		for x: float in [LEFT+.02,EDGE-.12]:
			b(x,y,.44,.034,.034,.68,BROWN)
	for i in 3:
		b(EDGE-.12,26.08,.24+i*.18,.020,.76,.020,BROWN)
	# 마루 밑의 널띠
	b(mid,25.22,.10,long,.52,.05,"4a3024")
	for y: float in [25.02,25.24,25.44]:
		b(mid,y,.14,long,.045,.05,"5b3528")
	# 누런 골판 차양과 서까래, 밑에서 받친 장대 둘
	var tilt := .24
	const OUT := 1.30
	var lid := wall*Transform3D(Basis(Vector3.RIGHT,Vector3(0,-sin(tilt),cos(tilt)),Vector3(0,cos(tilt),sin(tilt))),Vector3(0,28.36,.06))
	ribbed(lid,box_poly(LEFT-.45,0.,EDGE+.20,OUT),[0.],fibre_skin("a8965a"),flat_age(0.),"GateBayAwning",[],.034,.004)
	for i in 9:
		var x := LEFT-.38+i*(EDGE-LEFT+.50)/8.
		bar(Vector3(x,28.30,.08),Vector3(x,28.30-sin(tilt)*OUT,.06+cos(tilt)*OUT),.042,TIMBER)
	for t: float in [.35,.80,1.24]:
		bar(Vector3(LEFT-.45,28.335-sin(tilt)*t,.06+cos(tilt)*t),Vector3(EDGE+.20,28.335-sin(tilt)*t,.06+cos(tilt)*t),.034,TIMBER)
	bar(Vector3(EDGE-1.75,24.62,.95),Vector3(EDGE+.05,28.22,1.26),.052,"8f8778")
	bar(Vector3(EDGE-.42,24.62,.95),Vector3(EDGE-.05,27.98,1.20),.046,"a3a196")
	# 솔기를 접은 붉은 함석 덧지붕. 벽에서 울타리 쪽으로 흘러내린다.
	const FALL := .30
	const DEEP := 2.95
	const WIDE := 10.4
	var run := DEEP/cos(FALL)
	var red := wall*Transform3D(Basis(Vector3.RIGHT,Vector3(0,sin(FALL),-cos(FALL)),Vector3(0,cos(FALL),sin(FALL))),Vector3(.12-WIDE*.5,24.96-DEEP*tan(FALL)*.5,.08+DEEP*.5))
	piece(red.origin,Vector3(WIDE,run,.022),"m#6b3034",red.basis)
	for i in 25:
		piece(red*Vector3(-WIDE*.5+.02+i*(WIDE-.04)/24.,0,.018),Vector3(.018,run,.030),"m#5c282c",red.basis)
	b(.12-WIDE*.5,24.94-DEEP*tan(FALL),.08+DEEP,WIDE,.07,.03,"m#542528")
	b(.12-WIDE*.5,24.99,.115,WIDE,.10,.05,"m#5c282c")
	# 벽 밑을 두른 붉은 함석띠와 모서리의 물받이 관
	b((EDGE+.16)*.5,25.14,.12,.16-EDGE,.26,.05,"m#6b3034")
	pipe_at([Vector3(-.16,28.30,.56),Vector3(-.16,28.02,.17),Vector3(-.16,25.30,.17)],.036,"a59a86")
	pipe_at([Vector3(EDGE-.1,28.33,.58),Vector3(.34,28.33,.58)],.040,"6e6353")
	# 기와를 인 처마
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	pantiles(tool,wall*Vector3(.34,28.78,-.32),-wall.basis.x,wall.basis*Vector3(0,-.38,1.).normalized(),.34-LEFT+.4,.93,4,PackedVector2Array(),Color(.20,.21,.225),.30)
	tiled(tool,"GateBayTiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	b((.34+LEFT-.4)*.5,28.37,.30,.34-LEFT+.4,.05,.44,"4b3526")
	wall = lane

# 얼룩진 모르타르 두 층. 밑에는 골함석 징두리와 이끼 낀 턱
func mortar_house() -> void:
	const FROM := 3.10
	const TO := 8.30
	var grey := stucco("a4a9aa",0.,.95,3.35,0.)
	var holes := [Rect2(3.62,23.72,1.16,1.12),Rect2(5.42,23.66,2.52,1.22)]
	var high := [Rect2(3.75,26.45,1.30,1.00),Rect2(6.35,26.50,1.10,.92)]
	plaster_face(FROM,25.02,TO,28.42,.13,grey,"GateMortarHigh",high)
	plaster_face(FROM,22.60,TO,25.06,.085,stucco("a4a9aa",0.,.85,2.4,0.),"GateMortarLow",holes)
	b((FROM+TO)*.5,25.03,.13,TO-FROM,.045,.09,"5d5a53")
	# 아래층 창. 낡은 나무 창틀 앞에 세로 쇠살. 뿌연 간유리라 방 안이 비치지 않는다.
	var frost := StandardMaterial3D.new()
	frost.albedo_color = Color("a3b3b3")
	frost.normal_enabled = true
	frost.normal_texture = HarePictures.gen("p_plaster_smooth","NormalGL")
	frost.uv1_scale = Vector3(5.,5.,1.)
	frost.normal_scale = .2
	frost.roughness = .36
	frost.metallic_specular = .6
	for r: Rect2 in holes:
		var parts := 2 if r.size.x<2. else 4
		sheet(turned([[[Vector3(r.position.x,r.position.y,-.005),Vector3(r.end.x,r.position.y,-.005),Vector3(r.end.x,r.end.y,-.005),Vector3(r.position.x,r.end.y,-.005)],[Vector2(0,r.size.y),Vector2(r.size.x,r.size.y),Vector2(r.size.x,0),Vector2(0,0)]]]),frost,"GateFrost")
		for i in parts+1:
			b(lerpf(r.position.x+.025,r.end.x-.025,float(i)/parts),r.position.y+r.size.y*.5,.018,.05,r.size.y,.045,"3a2b23")
		for y: float in [r.position.y+.03,r.position.y+r.size.y*.50,r.end.y-.03]:
			b(r.position.x+r.size.x*.5,y,.016,r.size.x,.045,.040,"3a2b23")
		var bars := roundi(r.size.x/.21)
		for i in range(1,bars):
			b(r.position.x+r.size.x*i/bars,r.position.y+r.size.y*.5,.075,.017,r.size.y,.017,"m#2f3a38")
		b(r.position.x+r.size.x*.5,r.position.y-.035,.13,r.size.x+.14,.055,.13,"a9aca8")
		ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.088)),box_poly(r.position.x-.05,22.70,r.end.x+.05,r.position.y-.06),[22.70],film_skin("9aa7ae"),flat_age(.0),"GateWainscot",[],.034,.004)
	# 위층 창과 둥글게 부푼 쇠살
	for r: Rect2 in high:
		deep_window(r.position.x,r.position.y,r.end.x,r.end.y,"8d8b7f","3f5a50")
		var bars := roundi(r.size.x/.13)
		for i in bars+1:
			var x := lerpf(r.position.x-.03,r.end.x+.03,float(i)/bars)
			bar(Vector3(x,r.position.y-.06,.26),Vector3(x,r.position.y+.30,.40),.015,"m#2f3a38")
			bar(Vector3(x,r.position.y+.30,.40),Vector3(x,r.end.y-.10,.24),.015,"m#2f3a38")
		for spot: Vector2 in [Vector2(-.06,.26),Vector2(.30,.40),Vector2(r.size.y-.10,.24)]:
			b(r.position.x+r.size.x*.5,r.position.y+spot.x,spot.y,r.size.x+.10,.018,.018,"m#2f3a38")
		for x: float in [r.position.x-.04,r.end.x+.04]:
			b(x,r.position.y-.06,.19,.018,.018,.16,"m#2f3a38")
			b(x,r.end.y-.10,.18,.018,.018,.14,"m#2f3a38")
	# 녹물이 흐른 자국
	for item: Array in [[5.62,26.05,.030,.62],[5.72,25.98,.020,.42],[5.55,25.92,.014,.30],[4.95,24.45,.022,.55]]:
		var z := .134 if item[1]>25. else .089
		sheet(turned([[[Vector3(item[0]-item[2],item[1]-item[3]*.5,z),Vector3(item[0]+item[2],item[1]-item[3]*.5,z),Vector3(item[0]+item[2]*.6,item[1]+item[3]*.5,z),Vector3(item[0]-item[2]*.6,item[1]+item[3]*.5,z)],[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]]]),streak_skin(),"GateRustStreak")
	# 비스듬히 쌓은 이끼 낀 시멘트 턱
	var foot := []
	for i in 12:
		var p := wall*Vector3(lerpf(2.55,8.32,i/11.),0,.085)
		foot.append(Vector2(p.x,-p.z))
	foot.reverse()
	# 앞은 가파른 비탈, 뒤는 벽에 기댄 턱이다. 둘 사이에 골이 패고 턱에는 붉은 이끼가 앉았다.
	sweep(foot,0.,[[-.62,22.70],[-.60,22.79],[-.575,22.815],[-.30,23.045],[-.265,23.06],[-.245,23.045],[-.238,23.00]],plinth_skin(.12),"GatePlinth",Color(.62,.64,.63),.012)
	sweep(foot,0.,[[-.244,22.98],[-.232,23.065],[-.205,23.085],[-.05,23.155],[.03,23.17]],plinth_skin(.85),"GatePlinthTop",Color(.70,.70,.65),.010)
	# 두 줄 물받이 관
	for x: float in [8.16,8.40]:
		pipe_at([Vector3(x,28.3,.24),Vector3(x,22.72,.24)],.044 if x<8.3 else .034,"8e979a")
		for y: float in [23.6,25.3,27.1]:
			b(x,y,.19,.11,.03,.12,"m#7b8182")
	hang("vent_hood",4.98,25.55,.13,"a5a49c")

static var plinth_code: Shader

# 자갈이 드러난 낡은 시멘트. mossy가 크면 붉은 갈색 이끼가 넓게 앉고, .95m마다 금 같은 이음매가 있다.
func plinth_skin(mossy: float) -> ShaderMaterial:
	if not plinth_code:
		plinth_code = Shader.new()
		plinth_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float mossy = 0.;
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	vec3 mean = max(textureLod(skin,vec2(.5),9.).rgb,vec3(.02));
	float grit = dot(texture(skin,UV/.55).rgb/mean,vec3(.333));
	float broad = noise(UV*vec2(1.6,5.))*.6+noise(UV*vec2(5.,13.)+7.)*.4;
	float fine = noise(UV*47.)*.55+noise(UV*113.)*.45;
	vec3 col = pow(COLOR.rgb,vec3(2.2))*vec3(.47,.47,.44)*mix(1.,grit,.75)*(.72+.5*broad);
	float moss = smoothstep(.40,.68,broad*.65+fine*.35);
	col = mix(col,vec3(.17,.105,.055)*(.6+.7*fine),moss*mossy*.72);
	// 물이 고이는 아래쪽과 골은 푸르게 어둡다.
	float green = smoothstep(.45,.75,noise(UV*vec2(2.3,7.)+31.)*.6+fine*.4);
	col = mix(col,col*vec3(.55,.64,.45),green*.7);
	float seam = abs(fract((UV.x+.05*noise(UV*vec2(3.,9.)))/.95)-.5)*.95;
	float cut = 1.-smoothstep(.003,.009+fwidth(UV.x),seam);
	col *= 1.-cut*.15;
	ALBEDO = col;
	ROUGHNESS = mix(.80,.96,moss*mossy);
	SPECULAR = .35;
	NORMAL_MAP = texture(dents,UV/.55).rgb;
	NORMAL_MAP_DEPTH = 1.2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = plinth_code
	var scanned := HareScans.ready(["aggregate"])
	mat.set_shader_parameter("skin",HareScans.picture("aggregate","Color") if scanned else HarePictures.gen("p_conc_pebbled","Color"))
	mat.set_shader_parameter("dents",HareScans.picture("aggregate","NormalGL") if scanned else HarePictures.gen("p_conc_pebbled","NormalGL"))
	mat.set_shader_parameter("mossy",mossy)
	return mat

static var streak_code: Shader

# 아래로 갈수록 옅어지는 녹물
func streak_skin() -> ShaderMaterial:
	if not streak_code:
		streak_code = Shader.new()
		streak_code.code = """shader_type spatial;
render_mode cull_disabled,depth_draw_never;
void fragment() {
	float side = 1.-abs(UV.x*2.-1.);
	ALBEDO = vec3(.27,.105,.035);
	ALPHA = .62*smoothstep(0.,.7,side)*smoothstep(0.,.75,UV.y)*(1.-smoothstep(.93,1.,UV.y));
	ROUGHNESS = .95;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = streak_code
	return mat

# 골함석 쪽. 새 장을 덧댄 자리, 붉은 차양, 짙은 살문, 위층 큰 창
func zinc_house() -> void:
	const FROM := 8.30
	const END := 13.68
	const PITCH_OF := .076
	b(11.0,25.5,-.02,5.4,5.9,.06,"2b2622")
	var skin := ribbed_skin(TIN_GREY,PITCH_OF,.52,.15,.7,.45).duplicate() as ShaderMaterial
	skin.set_shader_parameter("rusty",.10)
	var patch := Rect2(FROM,22.5,1.24,3.32)
	# 살문은 차양 밑을 거의 채운다(N040 135도, N046 0·45도에서 잰 폭)
	var door := Rect2(10.75,22.5,2.35,2.36)
	var pane := Rect2(9.98,26.42,1.86,1.42)
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.05)),box_poly(FROM,22.5,END,28.45),[22.5,24.32,25.84,27.55],skin,
		func(x: float,r: int) -> float: return [.05,.07,.04,.08][r]+(.03 if x>11.2 else 0.),"GateZinc",[patch,door,pane],PITCH_OF)
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.022)),box_poly(FROM,22.5,FROM+1.26,25.84),[22.5],ribbed_skin(TIN_NEW,PITCH_OF,.42,.25,1.,.4),flat_age(.08),"GateZincPatch",[],PITCH_OF)
	b(FROM+.62,25.80,.075,1.26,.05,.05,"m#6d6a63")
	# 위층 창
	flat_pane(pane.position.x,pane.position.y,pane.end.x,pane.end.y,.03,"4a5f68",.10)
	for x: float in [pane.position.x,pane.position.x+pane.size.x*.5,pane.end.x]:
		b(x,pane.get_center().y,.075,.055,pane.size.y+.06,.07,"5b4336")
	for y: float in [pane.position.y,pane.end.y]:
		b(pane.get_center().x,y,.075,pane.size.x+.06,.055,.07,"5b4336")
	# 붉은 함석 차양. 앞은 접어 내린 띠
	var fall := .40
	var hood := wall*Transform3D(Basis(Vector3.RIGHT,Vector3(0,sin(fall),-cos(fall)),Vector3(0,cos(fall),sin(fall))),Vector3(11.70,25.40,.47))
	piece(hood.origin,Vector3(4.26,.84,.020),MAROON,hood.basis)
	for x: float in [-2.12,2.12]:
		piece(hood*Vector3(x,0,.014),Vector3(.03,.84,.03),MAROON,hood.basis)
	b(11.70,25.185,.86,4.28,.105,.022,MAROON)
	for x: float in [9.60,11.70,13.60]:
		bar(Vector3(x,25.20,.09),Vector3(x,25.18,.82),.035,TIMBER)
	bar(Vector3(9.60,25.20,.62),Vector3(13.80,25.20,.62),.035,TIMBER)
	# 살문: 옅은 문틀, 가로 비늘살, 앞으로 솟은 세로살, 붉은 밑널
	b(door.get_center().x,23.70,.035,door.size.x,2.36,.03,"2a1e18")
	for x: float in [door.position.x+.02,door.end.x-.02]:
		b(x,23.70,.10,.055,2.40,.09,"9c9c94")
	b(door.get_center().x,24.86,.10,door.size.x+.05,.055,.09,"9c9c94")
	for i in 38:
		piece(wall*Vector3(door.get_center().x,23.02+i*.0475,.085),Vector3(door.size.x-.09,.040,.010),["m#5b5048","m#50463f"][i%2],wall.basis*Basis(Vector3.RIGHT,.55))
	for i in 20:
		b(door.position.x+.075+i*(door.size.x-.15)/19.,23.91,.118,.021,1.80,.046,"m#443a34")
	b(door.get_center().x,22.84,.09,door.size.x-.08,.32,.03,"m#6a4a42")
	b(door.get_center().x,23.00,.105,door.size.x-.06,.03,.04,"m#4c2f2a")
	b(door.get_center().x,22.66,.14,door.size.x+.10,.09,.24,"s#8b887e")
	# 두꺼비집과 벽을 타고 늘어진 선
	rounded(13.28,24.62,.135,.13,.34,.08,.012,"4a4038",.6)
	rounded(13.28,24.66,.185,.075,.19,.05,.012,"c4bfa8",.4)
	var last := Vector3(8.32,25.03,.17)
	for q: Vector3 in [Vector3(8.8,25.08,.13),Vector3(9.3,25.26,.13),Vector3(9.60,25.56,.12),Vector3(10.4,25.62,.12),Vector3(11.3,25.62,.12),Vector3(11.92,25.72,.12),Vector3(13.28,25.62,.12),Vector3(13.28,24.95,.12)]:
		bar(last,q,.013,"262626")
		last = q
	# 벽에 기대 세운 갈색 쇠살 울. 안쪽은 흐린 골판
	for x: float in [8.52,9.24,9.96]:
		b(x,23.17,.42,.045,.98,.040,BROWN)
	for y: float in [22.74,23.20,23.64]:
		b(9.24,y,.42,1.48,.040,.036,BROWN)
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.385)),box_poly(8.54,22.74,9.94,23.63),[22.74],film_skin("8f8c7e"),flat_age(0.),"GateRailPanel",[],.034,.003)
	planter(8.95,.66,.10,true)
	planter(9.52,.70,-.12,false)
	# 모서리 배관. 차양 끝을 돌아 내려온다.
	pipe_at([Vector3(13.62,28.3,.20),Vector3(13.62,25.60,.20),Vector3(13.92,25.52,.34),Vector3(13.92,25.02,.34),Vector3(13.62,24.84,.17),Vector3(13.62,22.62,.17)],.046,"b7bbb8")
	for y: float in [23.4,24.5,26.4,27.6]:
		b(13.62,y,.15,.13,.03,.13,"m#8d908e")
	for x: float in [8.6,9.24,9.9]:
		feet.append(wall*Vector3(x,22.6,.55))

# 옆 골목으로 내민 짙은 널 처마와 버팀목. 옛 박공벽에서 새 벽 너머까지 한 번에 내려온다. 끝벽은 뒤로 갈수록 얕은 덧채를 막는다.
func zinc_overhang() -> void:
	const LONG := ANNEX_LONG
	const OUT := .78
	const LOW_Y := 28.20
	const SLOPE := .30
	# 옛 벽까지의 깊이는 골목 어귀에서 1.70m, 안쪽 끝에서 1.47m이다.
	var tilt := Basis(Vector3.RIGHT,atan(SLOPE))
	var deep := 1.75+OUT
	var mid := Vector3(LONG*.5,LOW_Y+deep*.5*SLOPE,OUT-deep*.5)
	var axes := wall.basis*tilt
	piece(wall*mid,Vector3(LONG+.50,.035,deep/cos(atan(SLOPE))),"w#2f241d",axes)
	var skin := ribbed_skin("6f6a63",.076,.6,.2,.6,.8)
	ribbed(wall*Transform3D(Basis(Vector3.RIGHT,Vector3(0,SLOPE,-1.).normalized(),Vector3(0,1.,SLOPE).normalized()),Vector3(0,LOW_Y+.025,OUT)),box_poly(-.27,0.,LONG+.27,deep/cos(atan(SLOPE))),[0.],skin,flat_age(.22),"GateSideRoof",[])
	for i in 7:
		var x := -.18+i*(LONG+.36)/6.
		piece(wall*Vector3(x,mid.y-.055,mid.z),Vector3(.045,.075,deep/cos(atan(SLOPE))-.03),"w#3b2d24",axes)
	b(LONG*.5,LOW_Y-.03,OUT-.02,LONG+.50,.11,.035,"w#33271f")
	for x: float in [.10,LONG-.10]:
		bar(Vector3(x,27.45,.08),Vector3(x,LOW_Y-.04,OUT-.10),.065,"3b2d24")
	# 앞쪽 끝의 세모난 널
	for x: float in [.0,LONG]:
		for i in 9:
			var z := .02-i*.19
			b(x,(28.40+LOW_Y+(OUT-z)*SLOPE)*.5-.02,z-.09,.04,maxf(.04,LOW_Y+(OUT-z)*SLOPE-28.40),.185,"w#3a2c23")
	# 안쪽 끝벽
	var keep := wall
	wall = Transform3D(Basis(keep.basis.y,PI*.5)*keep.basis,keep*Vector3(LONG,0,0))
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.02)),box_poly(-.05,21.6,1.55,28.45),[21.6,24.95],ribbed_skin(TIN_GREY,.076,.52,.2,.6,.8),flat_age(.10),"GateSideEnd",[])
	wall = keep

# 하얀 스티로폼 화분. 하나는 흙만 남았고 하나는 비었다.
func planter(x: float,z: float,turn: float,soil: bool) -> void:
	var at_p := wall*Vector3(x,22.66,z)
	var axes := wall.basis*Basis(Vector3.UP,turn)
	var put_box := func(p: Vector3,size: Vector3,tint: String) -> void: piece(at_p+axes*p,size,tint,axes)
	put_box.call(Vector3(0,.015,0),Vector3(.52,.03,.30),"c9c7bf")
	for s: float in [-1.,1.]:
		put_box.call(Vector3(0,.10,s*.150),Vector3(.55,.19,.028),"d3d1c9")
		put_box.call(Vector3(s*.262,.10,0),Vector3(.028,.19,.30),"cecbc2")
		put_box.call(Vector3(0,.197,s*.157),Vector3(.59,.022,.042),"dad8d0")
		put_box.call(Vector3(s*.274,.197,0),Vector3(.042,.022,.335),"dad8d0")
	if soil:
		put_box.call(Vector3(0,.155,0),Vector3(.50,.02,.28),"s#5d4b3a")

# nook이면 창 없이 모서리 배관만 단 덧채다.
func zinc_side(long: float,nook: bool) -> void:
	b(long*.5,25.4,-.02,long,5.9,.06,"2b2622")
	var high := Rect2(2.70,26.55,1.25,.90)
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.05)),box_poly(-.02,24.95,long,28.45),[24.95,26.75],ribbed_skin(TIN_GREY,.076,.52,.15,.6,.8),func(x: float,r: int) -> float: return .08+.06*r+.05*sin(x*2.1),"GateSideHigh",[] if nook else [high])
	if not nook:
		deep_window(high.position.x,high.position.y,high.end.x,high.end.y,"8d8b7f","46524f")
	# 아래는 푸른 기가 도는 납작한 판
	var hole := Rect2(3.05,24.05,1.10,.78)
	ribbed(wall*Transform3D(Basis.IDENTITY,Vector3(0,0,.055)),box_poly(-.02,22.0,long,25.0),[22.0,23.55],ribbed_skin("9fb0ba",.115,.40,.2,.3,.8),flat_age(.03),"GateSideLow",[] if nook else [hole],.115,.0012)
	if not nook:
		deep_window(hole.position.x,hole.position.y,hole.end.x,hole.end.y,"5b4636","55625e")
	b(long*.5,24.97,.09,long,.05,.05,"m#7d8486")
	if nook:
		b(-.0,25.2,.05,.07,6.2,.12,"m#9aa1a2")
		pipe_at([Vector3(.62,28.3,.20),Vector3(.62,26.1,.20),Vector3(.74,25.7,.15),Vector3(.74,24.35,.15),Vector3(.50,24.05,.13),Vector3(.30,23.2,.13),Vector3(.30,22.5,.13)],.030,"b9bdb8")
	var foot := []
	for i in 9:
		var p := wall*Vector3(lerpf(long,-.05,i/8.),0,.06)
		foot.append(Vector2(p.x,-p.z))
	sweep(foot,0.,[[-.18,21.5],[-.17,22.20],[-.13,22.28],[.02,22.32]],cement_skin(.9),"GateSideFoot",Color(.50,.51,.49),.010)
	if not nook:
		hang("vent_hood",4.8,25.35,.10,"b9b8b0")
		hang("ac_slat",4.6,22.45,.42,"cfcdc4")

# --- 크림색 집 -------------------------------------------------------------------

# 두 층 집은 골목에서 1.3m 물러나 있고, 골목과 옆 골목을 따라 낮은 헛간이 ㄱ자로 둘러 있다.
# 옛 몸체는 tools/world/gate_lane.py가 통째로 걷는다. x는 북서 모서리에서 남쪽으로, z는 골목 쪽으로
const CREAM_AT := Vector3(309.0,0,-223.38)
const CREAM_X := Vector3(.236,0,.972)
const CREAM_Z := Vector3(-.972,0,.236)
const CREAM_LONG := 11.9
const CREAM_DEEP := 9.66
const SET_WEST := 1.30
const SET_NORTH := 2.0
const EAVE := 27.45
const SHED_TOP := 24.46
const CREAM := "b7aa94"
const ANNEX_LONG := 2.4

func cream_house() -> void:
	frame(CREAM_AT,CREAM_X)
	cream_shed_west()
	close("GateShed_")
	frame(CREAM_AT-CREAM_Z*SET_WEST,CREAM_X)
	cream_upper_west()
	close("GateCream_")
	frame(CREAM_AT-CREAM_Z*CREAM_DEEP,CREAM_Z)
	cream_shed_north()
	close("GateShedSide_")
	frame(CREAM_AT-CREAM_Z*CREAM_DEEP+CREAM_X*SET_NORTH,CREAM_Z)
	cream_upper_north()
	close("GateCreamSide_")
	frame(CREAM_AT+CREAM_X*CREAM_LONG,CREAM_Z*-1.)
	cream_back_south()
	close("GateCreamBack_")
	frame(CREAM_AT-CREAM_Z*CREAM_DEEP+CREAM_X*CREAM_LONG,CREAM_X*-1.)
	plaster_face(0,21.5,CREAM_LONG-SET_NORTH,EAVE+.12,0.,stucco(CREAM,0.,.7,6.,.4),"GateCreamEast")
	close("GateCreamEast_")

func cream_shed_west() -> void:
	const TIN := 5.35
	b(5.95,22.95,-.72,11.8,2.85,1.3,"3a322a")
	# 장마다 빛깔이 조금 다른 흰 골함석
	ribbed(wall,box_poly(-.02,22.20,TIN,SHED_TOP),[22.20],white_tin(),func(x: float,_r: int) -> float: return .02+.07*absf(sin(x*1.9)),"GateShedFront")
	for x: float in [1.78,3.50,TIN]:
		b(x,23.4,.022,.045,2.30,.035,"5a5148")
	b(-.02,23.4,.0,.075,2.40,.075,"6b5d4c")
	# 뒤쪽 반은 모르타르 벽에 널문과 살창
	const DOOR := Rect2(6.10,22.55,1.0,1.76)
	var panes := [Rect2(7.75,23.45,1.5,.78),Rect2(10.0,23.50,1.0,.70)]
	plaster_face(TIN,22.2,CREAM_LONG,SHED_TOP+.04,-.02,stucco("a99f8b",0.,.85,2.3,.5),"GateShedWall",[DOOR,panes[0],panes[1]])
	for i in 7:
		b(6.18+i*.140,23.43,-.075,.132,1.74,.025,["5c4433","543d2d","62493a"][i%3])
	for y: float in [22.85,23.4,24.0]:
		b(6.60,y,-.055,.98,.06,.03,"47342a")
	for r: Rect2 in panes:
		flat_pane(r.position.x,r.position.y,r.end.x,r.end.y,-.06,"6f7a7a",.2)
		var bars := roundi(r.size.x/.17)
		for i in bars+1:
			b(lerpf(r.position.x+.02,r.end.x-.02,i/float(bars)),r.get_center().y,-.045,.032,r.size.y,.035,"46301f")
		for y: float in [r.position.y+.02,r.get_center().y,r.end.y-.02]:
			b(r.get_center().x,y,-.06,r.size.x,.035,.03,"46301f")
	# 처마 밑 도리와 서까래
	b(5.9,SHED_TOP-.05,.03,12.0,.10,.05,"4a3328")
	for i in 14:
		bar(Vector3(.10+i*.88,SHED_TOP+.035,.0),Vector3(.10+i*.88,SHED_TOP-.075,.26),.045,"3f2e23")
	seam_roof(-.30,CREAM_LONG+.10,-SET_WEST,.32,true,false)
	pipe_at([Vector3(-.28,SHED_TOP-.05,.38),Vector3(CREAM_LONG+.05,SHED_TOP-.11,.38)],.036,"2f2c2a")
	# 물이 튄 자리와 낮은 시멘트 밑동
	var foot := []
	for i in 13:
		var p := wall*Vector3(lerpf(CREAM_LONG,-.05,i/12.),0,0)
		foot.append(Vector2(p.x,-p.z))
	sweep(foot,0.,[[-.10,22.2],[-.095,22.74],[-.075,22.79],[.02,22.80]],cement_skin(.8),"GateShedFoot",Color(.43,.44,.43),.008)
	vent(4.3,-.75,27.3)

func white_tin() -> ShaderMaterial:
	var mat := ribbed_skin("c3c9cb",.076,.50,.1,.35,.3).duplicate() as ShaderMaterial
	mat.set_shader_parameter("rusty",.15)
	return mat

# 솔기를 접어 세운 낮은 함석지붕. 벽 쪽 z0에서 처마 z1까지 내려온다. 모서리에서는 옆 지붕과 45도로 만난다.
const SHED_FALL := .42
func seam_roof(x0: float,x1: float,z0: float,z1: float,hip0: bool,hip1: bool) -> void:
	const SHADES := ["4e3433","483130","543936","4a3533"]
	var deep := z1-z0
	var height := func(z: float) -> float: return SHED_TOP-.06+(z1-z)*SHED_FALL
	var back := func(x: float) -> float:
		return z1-minf(deep,minf(x-x0 if hip0 else INF,x1-x if hip1 else INF))
	var count := roundi((x1-x0)/.36)
	var piles := [[],[],[],[]]
	for i in count:
		var a := lerpf(x0,x1,float(i)/count)
		var c := lerpf(x0,x1,(i+1.)/count)
		var za: float = back.call(a)
		var zc: float = back.call(c)
		piles[(i*7)%4].append([[Vector3(a,height.call(z1),z1),Vector3(c,height.call(z1),z1),Vector3(c,height.call(zc),zc),Vector3(a,height.call(za),za)],
			[Vector2(a,0),Vector2(c,0),Vector2(c,z1-zc),Vector2(a,z1-za)]])
	for k in 4:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(SHADES[k])
		mat.roughness = .52
		mat.metallic = .15
		sheet(piles[k],mat,"GateSeamRoof")
	for i in count+1:
		var x := lerpf(x0,x1,float(i)/count)
		var z: float = back.call(x)
		if z1-z>.05:
			bar(Vector3(x,height.call(z1)+.016,z1),Vector3(x,height.call(z)+.016,z),.026,"m#40292a")
	b((x0+x1)*.5,height.call(z1)-.03,z1,x1-x0,.075,.018,"m#40292a")
	if hip0:
		bar(Vector3(x0,height.call(z1)+.02,z1),Vector3(x0+deep,height.call(z0)+.02,z0),.055,"m#40292a")
	var from := x0+(deep if hip0 else 0.)
	var to := x1-(deep if hip1 else 0.)
	b((from+to)*.5,height.call(z0)+.03,z0+.02,to-from,.09,.05,"m#6d6660")

func vent(x: float,z: float,top: float,_lean := 0.) -> void:
	pipe_at([Vector3(x,24.6,z),Vector3(x,top,z)],.055,"a3a7a6")
	tube(tubes,wall*Vector3(x,top+.06,z),.10,.12,"8f9392")

# 물러난 위층. 처마가 60cm 나오고 창이 셋이다.
func cream_upper_west() -> void:
	var openings := [Rect2(3.75,25.95,1.30,.80),Rect2(7.0,25.95,1.10,.75),Rect2(9.75,25.95,1.10,.75)]
	plaster_face(SET_NORTH,24.3,CREAM_LONG,EAVE+.12,0.,stucco(CREAM,0.,.6,3.0,.4),"GateCreamHigh",openings)
	for r: Rect2 in openings:
		b(r.get_center().x,r.get_center().y,-.14,r.size.x+.1,r.size.y+.1,.05,"2f3335")
		deep_window(r.position.x,r.position.y,r.end.x,r.end.y,"6f6a62","414c50")
	b((SET_NORTH+CREAM_LONG)*.5,25.28,.012,CREAM_LONG-SET_NORTH,.02,.02,"8d846f")
	roof_slope()

func roof_slope() -> void:
	# 골목에서 본 지붕면과, 뒤쪽 면. 용마루는 골목과 나란하다.
	const RIDGE := 4.1
	const FALL := .44
	const OUT := .62
	const X0 := SET_NORTH-.50
	const X1 := CREAM_LONG+.40
	var down := Vector3(0,-FALL,1.).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [1.,-1.]:
		var way := Vector3(0,down.y,down.z*s)
		pantiles(tool,wall*Vector3(X0 if s>0. else X1,EAVE+.16+RIDGE*FALL,-RIDGE),wall.basis*Vector3(s,0,0),wall.basis*way,X1-X0,(RIDGE+OUT)/down.z,6,PackedVector2Array(),Color(.185,.205,.23),.28)
		var lining := StandardMaterial3D.new()
		lining.albedo_color = Color("6f675c")
		lining.roughness = .9
		var edge := EAVE+.13-OUT*FALL
		sheet([[[Vector3(X0,EAVE+.13+RIDGE*FALL,-RIDGE),Vector3(X1,EAVE+.13+RIDGE*FALL,-RIDGE),Vector3(X1,edge,-RIDGE+s*(RIDGE+OUT)),Vector3(X0,edge,-RIDGE+s*(RIDGE+OUT))],[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]]],lining,"GateCreamLining")
		b((X0+X1)*.5,edge+.03,-RIDGE+s*(RIDGE+OUT-.01),X1-X0,.13,.03,"4a3b30")
		pipe_at([Vector3(X0,edge-.02,-RIDGE+s*(RIDGE+OUT+.07)),Vector3(X1,edge-.06,-RIDGE+s*(RIDGE+OUT+.07))],.045,"3b332d")
		for x: float in [X0+.03,X1-.03]:
			bar(Vector3(x,EAVE+.08+RIDGE*FALL,-RIDGE),Vector3(x,edge+.02,-RIDGE+s*(RIDGE+OUT)),.10,"4a3b30")
	tiled(tool,"GateCreamTiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	b((X0+X1)*.5,EAVE+.24+RIDGE*FALL,-RIDGE,X1-X0+.04,.16,.20,"3a3e41")
	pipe_at([Vector3(CREAM_LONG-.15,EAVE-.2,.50),Vector3(CREAM_LONG-.15,EAVE-.5,.08),Vector3(CREAM_LONG-.15,24.9,.08)],.034,"4a423a")

# 옆 골목 쪽 헛간. x는 동쪽 끝에서 골목 쪽 모서리로
func cream_shed_north() -> void:
	const TIN := 8.35
	b(CREAM_DEEP*.5,22.92,-1.0,CREAM_DEEP-.1,2.9,1.86,"3a322a")
	ribbed(wall,box_poly(TIN,21.9,CREAM_DEEP+.02,SHED_TOP),[21.9],white_tin(),flat_age(.05),"GateShedSide")
	var panes := [Rect2(5.35,23.35,1.10,.75),Rect2(2.5,23.25,1.10,.75)]
	const DOOR := Rect2(3.95,21.95,.90,1.95)
	plaster_face(0,21.4,TIN+.02,SHED_TOP+.04,-.02,stucco("b0a893",0.,.9,3.0,.6),"GateShedSideWall",panes+[DOOR])
	for r: Rect2 in panes:
		deep_window(r.position.x,r.position.y,r.end.x,r.end.y,"5b4a3c","59646a")
	for i in 6:
		b(4.02+i*.150,22.92,-.075,.142,1.92,.025,["5c4433","543d2d"][i%2])
	b(CREAM_DEEP*.5,SHED_TOP-.05,.03,CREAM_DEEP,.10,.05,"4a3328")
	for i in 11:
		bar(Vector3(.10+i*.88,SHED_TOP+.035,.0),Vector3(.10+i*.88,SHED_TOP-.075,.26),.045,"3f2e23")
	seam_roof(-.05,CREAM_DEEP+.32,-SET_NORTH,.30,false,true)
	pipe_at([Vector3(-.05,SHED_TOP-.10,.37),Vector3(CREAM_DEEP+.30,SHED_TOP-.05,.37)],.036,"2f2c2a")
	pipe_at([Vector3(7.95,SHED_TOP-.08,.37),Vector3(7.95,SHED_TOP-.20,.30),Vector3(7.95,SHED_TOP-.42,.07),Vector3(7.95,22.0,.06)],.034,"2f2c2a")
	var foot := []
	for i in 11:
		var p := wall*Vector3(lerpf(CREAM_DEEP+.02,-.05,i/10.),0,0)
		foot.append(Vector2(p.x,-p.z))
	sweep(foot,0.,[[-.09,21.3],[-.085,22.42],[-.065,22.47],[.02,22.48]],cement_skin(.8),"GateShedSideFoot",Color(.43,.44,.43),.008)
	hang("ac_round",1.4,21.75,.36,"cfcdc4")
	hang("meter_gas",6.9,22.9,.05)

# 위층 북쪽 박공. 환기 구멍 둘과 차양을 단 창
func cream_upper_north() -> void:
	const EDGE := CREAM_DEEP-SET_WEST
	const RIDGE := 4.1
	var pane := Rect2(5.35,25.75,1.30,.80)
	var skin := stucco(CREAM,0.,.6,3.0,.4)
	plaster_face(0.,24.3,EDGE,EAVE,0.,skin,"GateCreamGable",[pane])
	sheet(turned([[[Vector3(0,EAVE,0),Vector3(EDGE,EAVE,0),Vector3(EDGE-RIDGE,EAVE+RIDGE*.44+.10,0),Vector3(EDGE-RIDGE-.02,EAVE+RIDGE*.44+.10,0)],
		[Vector2(0,EAVE-24.3),Vector2(EDGE,EAVE-24.3),Vector2(EDGE-RIDGE,EAVE-24.3+RIDGE*.44),Vector2(EDGE-RIDGE,EAVE-24.3+RIDGE*.44)]]]),skin,"GateCreamPeak")
	b(pane.get_center().x,pane.get_center().y,-.14,pane.size.x+.1,pane.size.y+.1,.05,"2f3335")
	deep_window(pane.position.x,pane.position.y,pane.end.x,pane.end.y,"6f6a62","414c50")
	for x: float in [-.35,.35]:
		tube_flat(Vector3(EDGE-RIDGE+x,28.25,.012),.07)
	# 창 위의 낮은 차양
	var hood := Transform3D(wall.basis*Basis(Vector3.RIGHT,.30),wall*Vector3(pane.get_center().x,26.90,.27))
	piece(hood.origin,Vector3(1.75,.028,.60),"m#8a7a62",hood.basis)
	b(pane.get_center().x,26.79,.555,1.76,.085,.024,"m#75664f")
	for s: float in [-.72,.72]:
		bar(Vector3(pane.get_center().x+s,26.66,.02),Vector3(pane.get_center().x+s,26.83,.50),.028,"6e5a3e")
	b(EDGE*.5,25.28,.012,EDGE,.02,.02,"8d846f")

func tube_flat(p: Vector3,r: float) -> void:
	for k in 4:
		piece(wall*p,Vector3(r*2.*cos(k*PI/8.),r*2.*sin(k*PI/8.)+.02,.012),"2a2824",wall.basis)

func cream_back_south() -> void:
	var skin := stucco(CREAM,0.,.7,6.,.4)
	plaster_face(SET_WEST,21.5,CREAM_DEEP,EAVE,0.,skin,"GateCreamSouth")
	const RIDGE := 4.1
	sheet(turned([[[Vector3(SET_WEST,EAVE,0),Vector3(CREAM_DEEP,EAVE,0),Vector3(SET_WEST+RIDGE+.02,EAVE+RIDGE*.44+.10,0),Vector3(SET_WEST+RIDGE,EAVE+RIDGE*.44+.10,0)],
		[Vector2(0,6),Vector2(8.4,6),Vector2(4.1,7.8),Vector2(4.1,7.8)]]]),skin,"GateCreamSouthPeak")
	plaster_face(0.,21.5,SET_WEST+.02,SHED_TOP+.02,-.02,stucco("a99f8b",0.,.85,3.,.5),"GateShedSouth")
	sheet(turned([[[Vector3(-.30,SHED_TOP-.09,-.02),Vector3(SET_WEST,SHED_TOP-.09,-.02),Vector3(SET_WEST,SHED_TOP-.09+(SET_WEST+.32)*SHED_FALL,-.02),Vector3(SET_WEST-.01,SHED_TOP-.09+(SET_WEST+.32)*SHED_FALL,-.02)],[Vector2(0,0),Vector2(1.3,0),Vector2(1.3,.7),Vector2(1.3,.7)]]]),skin,"GateShedSouthPeak")

# --- 북쪽 끝 널집 -----------------------------------------------------------------

# 골목으로 박공을 낸 널집. 벽은 길에서 2m쯤 물러나 있고 그 앞을 골판 차양이 덮는다. x는 북쪽 끝에서 남쪽으로
func wooden_house() -> void:
	const MID := 1.62
	const APEX := 27.72
	const SLOPE := .47
	const HALF := 2.42
	const SIDE := 2.20
	var boards := gen("p_wood_vertical",.95,true,"93694c")
	var skin := func(points: Array,z: float) -> void:
		sheet(turned([[points.map(func(p: Vector2) -> Vector3: return Vector3(p.x,p.y,z)),points.map(func(p: Vector2) -> Vector2: return Vector2(p.x,-p.y))]]),boards,"GateBoards")
	for z: float in [.10,-8.0]:
		skin.call([Vector2(MID-SIDE,22.7),Vector2(MID+SIDE,22.7),Vector2(MID+SIDE,APEX-SLOPE*SIDE),Vector2(MID-SIDE,APEX-SLOPE*SIDE)],z)
		skin.call([Vector2(MID-SIDE,APEX-SLOPE*SIDE),Vector2(MID+SIDE,APEX-SLOPE*SIDE),Vector2(MID,APEX),Vector2(MID,APEX)],z)
	# 박공지붕: 앞으로 70cm 나오고 집 끝까지 이어진다.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var down := Vector2(1.,-SLOPE).normalized()
	const FRONT := .72
	const BACK := -8.3
	for s: float in [-1.,1.]:
		var ridge := Vector3(MID,APEX+.16,FRONT if s<0. else BACK)
		pantiles(tool,wall*ridge,wall.basis*Vector3(0,0,-1. if s<0. else 1.),wall.basis*Vector3(s*down.x,down.y,0),FRONT-BACK,HALF/down.x,10,PackedVector2Array(),Color(.20,.21,.225),.30)
		var a := Vector3(MID,APEX+.08,0)
		var c := Vector3(MID+s*HALF,APEX+.08-SLOPE*HALF,0)
		for z: float in [FRONT-.03,.10]:
			bar(a+Vector3(0,-.05,z),c+Vector3(0,-.05,z),.10,TIMBER)
		var lining := StandardMaterial3D.new()
		lining.albedo_color = Color("4b3526")
		lining.roughness = .9
		var under := [Vector3(a.x,a.y,BACK),Vector3(c.x,c.y,BACK),Vector3(c.x,c.y,FRONT),Vector3(a.x,a.y,FRONT)]
		sheet([[under,[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]]],lining,"GateGableLining")
	tiled(tool,"GateGableTiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	b(MID,APEX+.20,(FRONT+BACK)*.5,.22,.12,FRONT-BACK+.06,"3c4043")
	b(MID,APEX+.29,(FRONT+BACK)*.5,.15,.09,FRONT-BACK+.08,"484c4f")
	for x: float in [MID-1.9,MID-.95,MID,MID+.95]:
		b(x,APEX-SLOPE*absf(x-MID)-.12,.38,.11,.13,.70,TIMBER)
	# 앞의 골판 차양과 나무틀, 홈통. 물매가 아주 뜨다.
	const DEEP := 1.72
	const TOP := 26.06
	const FALL := .11
	var lid := wall*Transform3D(Basis(Vector3.RIGHT,Vector3(0,-sin(FALL),cos(FALL)),Vector3(0,cos(FALL),sin(FALL))),Vector3(0,TOP,.10))
	ribbed(lid,box_poly(-.25,0.,3.55,DEEP+.02),[0.],film_skin("87916a"),flat_age(0.),"GateWoodAwning",[],.034,.004)
	for i in 8:
		var x := -.12+i*.51
		bar(Vector3(x,TOP-.05,.10),Vector3(x,TOP-.05-FALL*DEEP,DEEP),.055,TIMBER)
	bar(Vector3(-.25,TOP-.13-FALL*DEEP,DEEP-.10),Vector3(3.55,TOP-.13-FALL*DEEP,DEEP-.10),.12,TIMBER)
	for z: float in [.62,1.16]:
		bar(Vector3(-.25,TOP-.02-FALL*z,z),Vector3(3.55,TOP-.02-FALL*z,z),.045,TIMBER)
	pipe_at([Vector3(-.32,TOP-.06-FALL*DEEP,DEEP+.15),Vector3(3.60,TOP-.11-FALL*DEEP,DEEP+.15)],.052,"39332c")
	for x: float in [-.12,1.95,3.42]:
		b(x,24.35,DEEP-.10,.12,2.8,.12,TIMBER)
	for s: float in [0.,1.]:
		bar(Vector3(-.06,25.10,DEEP-.10-s*.7),Vector3(.55+s*.1,25.72,DEEP-.10-s*.7),.06,TIMBER)
	bar(Vector3(2.45,25.75,.9),Vector3(3.05,24.85,1.3),.055,"8b7650")
	# 마당 안쪽을 막은 초록 골판
	var back := wall*Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT),Vector3(3.50,0,.12))
	ribbed(back,box_poly(0.,22.95,1.58,24.95),[22.95],fibre_skin("4c6355"),flat_age(0.),"GateYardGreen",[],.076,.010)
	cooler(2.75,23.36,.34)

static var fibre_code: Shader

# 비바람에 삭은 유리섬유 골판. 겉의 수지가 닳아 짧은 섬유 가닥이 드러난다.
# 섬유가 드러난 데는 거칠고 도톰해 잘게 반짝이고, 수지가 남은 데는 매끈하다.
func fibre_skin(tint: String) -> ShaderMaterial:
	if not fibre_code:
		fibre_code = Shader.new()
		fibre_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
varying vec3 spot;
varying vec3 side;
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
// 엉킨 짧은 섬유 뭉치. 어느 쪽으로도 쏠리지 않는다.
float strand(vec2 p) {
	return noise(p*95.+noise(p*60.)*2.)*.55+noise(p*210.+9.)*.45;
}
void vertex() {
	spot = VERTEX;
	side = normalize(vec3(-NORMAL.z,0.,NORMAL.x)+vec3(1e-4,0.,0.));
}
void fragment() {
	vec2 p = vec2(spot.x+spot.z,spot.y);
	float far = clamp(fwidth(p.y)*120.,0.,1.);
	float s = strand(p);
	float bare = smoothstep(.46,.72,s)*(1.-far*.6);
	float worn = noise(p*vec2(3.,1.3))*.6+noise(p*vec2(9.,5.)+4.)*.4;
	ALBEDO = tint*mix(.86,1.12,worn)*mix(.84,1.55,mix(.30,bare,1.-far*.6));
	ROUGHNESS = mix(.34,.74,bare);
	SPECULAR = .55;
	vec3 lift = vec3(dFdx(s),dFdy(s),0.)*(1.-far)*.55;
	NORMAL = normalize(NORMAL-lift);
	BACKLIGHT = tint*.35;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = fibre_code
	mat.set_shader_parameter("tint",Color(tint))
	return mat

# 집 앞의 초록 골판 울타리. 남쪽 끝은 뜯긴 누런 골판과 기대 세운 함석으로 이어진다.
func green_fence() -> void:
	var line := [Vector2(305.19,238.72),Vector2(305.05,239.6),Vector2(304.91,240.5),Vector2(304.83,241.35)]
	for i in 3:
		var a: Vector2 = line[i+1]
		var c: Vector2 = line[i]
		var face := Transform3D(turn_of(a,c),Vector3(a.x,0,-a.y))
		var top: float = [24.98,25.00,25.08][i]
		ribbed(face,box_poly(0.,22.85,a.distance_to(c)+.02,top),[22.85],fibre_skin(["7a8379","6f7d70","66786a"][i]),flat_age(0.),"GateGreen",[],.025,.004)
		for y: float in [23.35,24.75]:
			piece(face*Vector3(a.distance_to(c)*.5,y,-.05),Vector3(a.distance_to(c),.06,.04),TIMBER,face.basis)
		for k in 5:
			piece(face*Vector3((k+.5)*a.distance_to(c)/5.,top-.09,.012),Vector3(.014,.014,.010),"m#7d837c",face.basis)
	var kerb := [Vector2(304.80,243.1),Vector2(304.82,241.4),Vector2(304.98,240.0),Vector2(305.14,238.75)]
	sweep(kerb,0.,[[.20,22.75],[.19,23.10],[.17,23.13],[-.06,23.14]],cement_skin(.9),"GateFenceKerb",Color(.36,.38,.40),.008)
	lattice()
	# 뜯긴 골판: 위가 비스듬히 꺼지고 한 장이 말려 넘어왔다.
	var from := Vector2(305.20,238.64)
	var to := Vector2(305.10,237.70)
	var torn := Transform3D(turn_of(from,to),Vector3(from.x,0,-from.y))
	var wide := from.distance_to(to)
	ribbed(torn,PackedVector2Array([Vector2(0,23.45),Vector2(wide,23.25),Vector2(wide,24.42),Vector2(.55,24.50),Vector2(0,24.86)]),[23.25],fibre_skin("5b553f"),flat_age(0.),"GateTorn",[],.034,.0045)
	ribbed(torn*Transform3D(Basis.IDENTITY,Vector3(0,0,-.03)),box_poly(.05,22.75,wide,23.52),[22.75],film_skin("a3abad"),flat_age(0.),"GateTornLow",[],.034,.004)
	curled_flap(torn)
	piece(torn*Vector3(-.02,23.65,-.03),Vector3(.075,1.95,.075),TIMBER,torn.basis)
	piece(torn*Vector3(-.13,23.25,-.01),Vector3(.20,1.05,.03),"6a5145",torn.basis)
	# 기대 세운 잿빛 함석 한 장
	var lean := Transform3D(turn_of(Vector2(305.10,237.70),Vector2(305.12,235.75))*Basis(Vector3.RIGHT,-.045),Vector3(304.98,22.80,-237.70))
	ribbed(lean,PackedVector2Array([Vector2(0,0),Vector2(1.72,.02),Vector2(1.72,2.16),Vector2(.98,2.32),Vector2(.98,2.38),Vector2(0,2.48)]),[0.],film_skin("a9b4bf"),flat_age(0.),"GateLeanTin",[],.034,.0045)
	feet.append(Vector3(305.15,22.9,-237.2))

# 초록 울타리 북쪽의 낡은 나무 격자 울
func lattice() -> void:
	var a := Vector2(304.86,241.42)
	var c := Vector2(304.80,243.05)
	var face := Transform3D(turn_of(c,a),Vector3(c.x,0,-c.y))
	var long := a.distance_to(c)
	for y: float in [23.20,23.72,24.30]:
		piece(face*Vector3(long*.5,y,0),Vector3(long,.055,.045),TIMBER,face.basis)
	for i in 3:
		piece(face*Vector3(i*long*.5,23.70,0),Vector3(.075,1.36,.075),"3b291d",face.basis)
	for i in 17:
		var x := (i+.5)*long/17.
		piece(face*Vector3(x,23.72+.02*(i%2),.028),Vector3(.034,1.08+.05*(i%2),.018),["4a3223","412b1e","53392a"][i%3],face.basis)
		piece(face*Vector3(x,24.27+.04*(i%2),.030),Vector3(.050,.050,.020),"3b291d",face.basis*Basis(Vector3.BACK,PI*.25))

# 뜯겨서 앞으로 말려 내려온 골판 한 자락
func curled_flap(face: Transform3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 28
	const DOWN := 96
	const PITCH := .052
	var spot := func(i: int,j: int) -> Vector3:
		var u := float(i)/ACROSS
		var v := float(j)/DOWN
		# 위 가장자리는 울타리 위를 따라 비스듬하고, 아래 끝은 둥글게 닳았다.
		var round := sqrt(maxf(0.,1.-pow(maxf(0.,(v-.42)/.58),2.)))
		var x := .05+.24+(u-.5)*.46*lerpf(.30,1.,round)*(1.-.16*v)
		var down := v*.64
		var y := 24.90-.30*x-down+.05*sin(PI*minf(1.,v*5.))
		var out := .03+.115*sin(PI*minf(1.,v*1.15))
		var wave := .010*cos(down*TAU/PITCH)
		return face*Vector3(x,y,out+wave)
	for i in ACROSS:
		for j in DOWN:
			for q: Array in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				tool.set_uv(Vector2(float(q[1])/DOWN*.74,float(q[0])/ACROSS*.58))
				tool.add_vertex(spot.call(q[0],q[1]))
	tool.index()
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "GateTornFlap"
	node.mesh = tool.commit()
	node.material_override = fibre_skin("5f5d52")
	add_child(node)
	# 울타리 위로 젖혀져 북쪽으로 삐져나온 자락
	var lid := face*Transform3D(Basis(Vector3.RIGHT,Vector3(0,sin(.25),-cos(.25)),Vector3(0,cos(.25),sin(.25)))*Basis(Vector3.BACK,-.16),Vector3(-.30,24.88,.14))
	ribbed(lid,box_poly(0.,0.,.46,.34),[0.],fibre_skin("6b6347"),flat_age(0.),"GateTornLid",[],.034,.0045)

# 갓을 쓴 가로등, 글 없는 돌기둥, 전봇대와 붉은 소화전함
func lamp_and_pole() -> void:
	var foot := Vector3(309.45,22.25,-222.57)
	tube(tubes,foot+Vector3.UP*2.7,.055,5.4,"4a342d")
	tube(tubes,foot+Vector3(.02,5.0,.02),.105,.62,"33302e")
	gear.pipe([foot+Vector3.UP*4.05,foot+Vector3(-.26,4.36,-.16),foot+Vector3(-.52,4.44,-.32),foot+Vector3(-.52,4.36,-.32)],.018,"3b3a37")
	lamp_shade(foot+Vector3(-.52,4.36,-.32))
	tube(tubes,foot+Vector3(-.52,4.13,-.32),.055,.11,"efe6c8")
	HareLamps.mark(self,foot+Vector3(-.52,4.11,-.32),Vector3(.14,.13,.14))
	# 길 이름을 새겼을 돌기둥. 글은 비워 둔다.
	var turn := Basis(Vector3.UP,.24)
	piece(Vector3(308.78,22.82,-222.62),Vector3(.165,1.10,.165),"s#6c6a63",turn)
	piece(Vector3(308.78,23.46,-222.62),Vector3(.205,.20,.205),"s#75736b",turn)
	piece(Vector3(308.78,23.575,-222.62),Vector3(.15,.035,.15),"s#7a7870",turn)
	feet.append(Vector3(308.78,22.6,-222.62))
	var pole := Transform3D(Basis(Vector3.UP,.23),Vector3(302.88,road_y(238.1),-238.1))
	steel_pole(pole)
	# 글 없는 밤색 동네 표지
	piece(pole.origin+Vector3(.083,1.40,-.097),Vector3(.15,1.05,.012),"5c4136",Basis(Vector3.UP,atan2(.65,-.76)))
	feet.append(pole.origin)
	# 녹슨 소화전함. 앞면은 문짝과 손잡이
	var box := Vector3(303.00,road_y(237.62),-237.62)
	var axes := Basis(Vector3.UP,PI*.5+.23)
	wall = Transform3D(axes,box)
	rounded(0,.45,0,.52,.88,.28,.02,"4e3029",.85)
	rounded(0,.915,.0,.56,.05,.34,.015,"452a24",.85)
	b(0,.45,.145,.44,.74,.012,"553530")
	# 문짝의 녹. 아래쪽과 모서리부터 칠이 일어난다.
	ribbed(Transform3D(wall.basis,wall*Vector3(-.215,.085,.1525)),PackedVector2Array([Vector2.ZERO,Vector2(.43,0),Vector2(.43,.73),Vector2(0,.73)]),[0.],ribbed_skin("5d3a33",1.6,.25,.2,0.,.2),func(x: float,_row: int) -> float: return .50+.12*sin(x*17.),"HydrantDoor",[],1.6,.0004)
	b(.16,.47,.158,.03,.09,.02,"3b2a26")
	for x: float in [-.17,.17]:
		b(x,.01,0,.08,.06,.24,"3b2a26")
	wall = Transform3D.IDENTITY
	feet.append(box)
	var far := CORNER_POLE
	steel_pole(far)
	feet.append(far.origin)
	gear.link(pole,far)

# 매끈한 쇠기둥. 전선이 닿는 두 높이에 완금을 단다(N030·N025).
func steel_pole(at: Transform3D) -> void:
	gear.put("pole_steel",at*Transform3D(Basis.from_scale(Vector3(1.,1.25,1.)),Vector3.ZERO))
	for y: float in [8.68,9.67]:
		gear.pipe([at*Vector3(-.88,y,.12),at*Vector3(.88,y,.12)],.032,"8a8d8c",false)
	for spot: Array in HareStreetProps.ANCHORS["pole"]:
		if (spot[0] as Vector3).y>8.:
			gear.pipe([at*(spot[0] as Vector3)-Vector3.UP*.07,at*(spot[0] as Vector3)+Vector3.UP*.02],.035,"d5d4cc",false)

# 종 모양 갓
func lamp_shade(top: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := [Vector2(.02,.02),Vector2(.05,.0),Vector2(.062,-.05),Vector2(.085,-.085),Vector2(.15,-.13),Vector2(.215,-.185),Vector2(.235,-.23),Vector2(.225,-.232),Vector2(.14,-.14),Vector2(.05,-.09)]
	const ROUND := 28
	for i in ROUND:
		for j in shape.size()-1:
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var a: float = TAU*q[0]/ROUND
				var p: Vector2 = shape[q[1]]
				tool.add_vertex(top+Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
	tool.index()
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = "GateLampShade"
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("5d655f")
	mat.roughness = .55
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	add_child(node)
