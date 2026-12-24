extends "res://world/districts/east/ShopKit.gd"
## 골목 가운데 갈색 2층집의 앞면(N132·N128). 깊은 차양 밑의 어두운 현관, 앞으로 나온 시멘트 벽, 그 위의 묵은 세로 널벽이다.
## 좌표는 AlleyRow.gd의 골목 벽 좌표와 같고 높이만 FLOOR에서 잰다. 물때와 유리에 어린 물건의 자리는 지어냈다.
const FLOOR := 17.40
const BRONZE := "3f3931"
const MUD := "817c74"
const TIMBER := ["43352a","4d3d30","3a2e26","56473a","4a3a2c"]
const DOOR := -.47
const WING := -.10
const SIDE := 31.10
const END := 33.96
# 앞으로 나온 벽이 끝나는 자리. 그 너머는 화분과 스쿠터가 선 칸이다.
const TURN := 33.30

func build_house(village: Node3D,house: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = house*Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	begin(132)
	shade(28.8,34.1,2.70,.9,.7)
	porch()
	wing()
	canopy()
	upper()
	done("AlleyBrown",70.)
	var glass := get_node_or_null("AlleyBrownamber") as MeshInstance3D
	if glass:
		glass.material_override = pebbled()

# 자잘하게 우툴두툴한 옛 무늬 유리. 안의 색이 어렴풋이 번지고 골목의 밝은 빛이 군데군데 맺힌다.
func pebbled() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
global uniform float wx_day;
global uniform float wx_lamp;
varying vec3 ag_paint;
void vertex() { ag_paint = CUSTOM0.rgb; }
float ag_dot(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float ag_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(ag_dot(c),ag_dot(c+vec2(1.,0.)),f.x),mix(ag_dot(c+vec2(0.,1.)),ag_dot(c+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	vec2 q = UV/.016;
	float px = max(fwidth(q.x),fwidth(q.y));
	float show = 1.-smoothstep(.35,1.1,px);
	float here = ag_noise(q);
	vec2 tilt = vec2(ag_noise(q+vec2(.35,0.))-here,ag_noise(q+vec2(0.,.35))-here);
	vec3 col = ag_paint*(.75+.5*ag_noise(UV*3.1))*(1.+(here-.5)*.5*show);
	// 옹벽 위 하늘빛이 위쪽에 흐리게 어린다.
	col += vec3(.030,.034,.038)*smoothstep(.9,2.4,UV2.y)*ag_noise(UV*vec2(7.,1.6)+4.)*(.6+.8*here*show);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = vec3(.5+tilt*.55*show,1.);
	NORMAL_MAP_DEPTH = 1.;
	ROUGHNESS = mix(.42,.24,show);
	SPECULAR = .5;
	// 밤에는 문 위 고정창으로 현관 불빛이 새어 나온다.
	EMISSION = col*vec3(1.,.60,.30)*3.*step(2.,UV2.y)*wx_lamp*(1.-wx_day);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

# 결이 진 어두운 유리를 끼운 갈색 알루미늄 미닫이 두 짝과 위쪽 고정창 세 칸
func porch() -> void:
	const LEFT := 29.06
	const RIGHT := 31.00
	const MID := (LEFT+RIGHT)*.5
	plaster("mortar",[28.80,LEFT,-.4,2.72],DOOR+.12,MUD)
	patch("mortar",Vector3(LEFT,-.4,DOOR+.12),Vector3(0,0,-.14),Vector3(0,3.1,0),Color(MUD).darkened(.15))
	solid("mortar",MID,2.56,DOOR+.05,RIGHT-LEFT+.1,.30,.16,MUD,.006)
	solid("mortar",MID,.12,DOOR+.05,RIGHT-LEFT+.1,.22,.42,"77736a",.012)
	patch("plain",Vector3(LEFT,.2,DOOR-.03),Vector3(RIGHT-LEFT,0,0),Vector3(0,2.2,0),Color("141616"),.6)
	for x: float in [LEFT+.02,RIGHT-.02]:
		solid("bare",x,1.32,DOOR+.02,.05,2.24,.12,BRONZE,.004)
	for y: float in [.24,2.00,2.42]:
		solid("bare",MID,y,DOOR+.02,RIGHT-LEFT,.05,.12,BRONZE,.004)
	for x: float in [MID-.31,MID-.02]:
		solid("bare",x,2.21,DOOR+.02,.036,.38,.05,BRONZE,.003)
	patch("amber",Vector3(LEFT,2.02,DOOR),Vector3(RIGHT-LEFT,0,0),Vector3(0,.38,0),Color("4b5251"),.3)
	var wide := (RIGHT-LEFT-.08)*.5
	for i in 2:
		var c := LEFT+.04+wide*(i+.5)
		var z := DOOR+.045*i
		patch("amber",Vector3(c-wide*.5,.27,z),Vector3(wide,0,0),Vector3(0,1.71,0),Color("23272a"),.25)
		for side: float in [-1.,1.]:
			solid("bare",c+side*(wide*.5-.028),1.12,z+.012,.056,1.72,.030,BRONZE,.003)
		for y: float in [.30,.96,1.95]:
			solid("bare",c,y,z+.012,wide-.11,.085 if y==.96 else .055,.028,BRONZE,.003)
		for k in 3:
			var off := .115+k*.072
			solid("bare",c+(-1. if i==0 else 1.)*(wide*.5-off),1.12,z+.016,.016,1.66,.018,"4a433a",.002)
	# 유리 뒤에 어린 붉은 상자와 푸른 통
	for item: Array in [[29.40,.36,.13,.34,"35505c"],[29.62,.33,.24,.30,"611d18"],[30.42,.33,.20,.26,"3a3d3c"],[29.34,1.25,.18,.30,"2f3440"]]:
		patch("amber",Vector3(item[0],item[1],DOOR+(.003 if item[0]<30. else .048)),Vector3(item[2],0,0),Vector3(0,item[3],0),Color(item[4] as String),.3)
	solid("bare",29.66,1.02,DOOR+.030,.17,.035,.008,"b9b5a8",.002)
	# 현관등 두 개, 문기둥의 작은 등, 벽을 따라 도는 회색 관
	for x: float in [30.06,30.32]:
		solid("plain",x,2.46,DOOR+.20,.24,.085,.10,"a08648",.014)
	solid("bare",30.19,2.46,DOOR+.19,.06,.10,.10,"4c473d",.004)
	HareLamps.porch(self,wall*Transform3D(Basis.IDENTITY,Vector3(30.19,2.46,DOOR+.20)),Vector3(.48,.085,.10))
	pipe([Vector3(28.84,2.62,DOOR+.17),Vector3(SIDE-.04,2.70,DOOR+.17),Vector3(SIDE-.04,2.70,WING+.05),Vector3(TURN,2.64,WING+.05)],.020,"77746a","plain",8)
	# 홈통: 처마에서 꺾여 기둥 옆으로 내려오고 이음매에 붉은 띠가 남아 있다.
	pipe([Vector3(28.70,2.78,.34),Vector3(28.70,2.60,.06),Vector3(28.72,2.42,-.22),Vector3(28.72,-.2,-.22)],.036,"352d27","plain",12,.05)
	HareWeatherSound.spout(self,wall*Vector3(28.72,.1,-.12))
	for y: float in [2.0,.6]:
		solid("bare",28.72,y,-.22,.092,.028,.092,"4a4038",.008)
	solid("plain",28.72,1.02,-.22,.084,.05,.084,"9a4a30",.010)

# 앞으로 나온 시멘트 벽. 옆면에 널로 짠 쪽문이 있고 앞면에 환기구와 작은 창이 있다.
func wing() -> void:
	var small := [32.52,33.12,1.22,2.02]
	var vent := [32.56,32.94,2.10,2.28]
	ledge(32.44,33.2,1.18,.9,.8)
	ledge(SIDE,TURN,2.36,.7,.45)
	plaster("mortar",[SIDE,TURN,-2.6,2.95],WING,MUD,[small,vent],.07)
	patch("mortar",Vector3(SIDE,-.4,DOOR-.06),Vector3(0,0,WING-DOOR+.06),Vector3(0,3.35,0),Color(MUD).darkened(.10))
	patch("mortar",Vector3(TURN,-2.6,WING),Vector3(0,0,-1.2),Vector3(0,5.55,0),Color(MUD).darkened(.06))
	# 벽을 나눈 가는 줄눈
	for item: Array in [[32.20,.2,.007,5.4],[32.22,.42,2.22,.007]]:
		solid("plain",item[0],item[1],WING+.001,item[2],item[3],.004,"5d574b",.001)
	# 벽을 가로지르는 굵은 관
	pipe([Vector3(SIDE-.05,1.90,DOOR+.06),Vector3(SIDE-.05,2.34,DOOR+.10),Vector3(SIDE-.05,2.40,WING+.06),Vector3(TURN+.05,2.32,WING+.06)],.034,"7d776a","plain",10,.05)
	for x: float in [31.5,32.3,33.1]:
		solid("bare",x,lerpf(2.40,2.32,(x-SIDE)/2.9),WING+.035,.024,.10,.07,"6b665b",.003)
	pipe([Vector3(SIDE-.05,1.95,DOOR+.06),Vector3(SIDE-.05,.1,DOOR+.06)],.030,"7f7a6e","plain",10)
	# 환기구의 나무 살
	patch("plain",Vector3(vent[0],vent[2],WING-.06),Vector3(.38,0,0),Vector3(0,.18,0),Color("15130f"),.3)
	for i in 3:
		solid("wood",32.75,2.135+i*.055,WING-.025,.38,.012,.045,"3f3024",.002,Basis(Vector3.RIGHT,.5))
	# 무늬 유리의 작은 미닫이창과 턱
	patch("amber",Vector3(small[0],small[2],WING-.055),Vector3(.60,0,0),Vector3(0,.80,0),Color("6d7470"),.3)
	frame(32.82,1.62,WING-.02,.53,.72,[.5],"8d8a80","bare",.032)
	solid("mortar",32.82,1.175,WING+.03,.74,.045,.10,"999182",.008)
	# 글자 없는 초록 번지판
	solid("plain",31.42,1.62,WING+.006,.20,.11,.006,"2c6248",.002)
	for x: float in [31.34,31.50]:
		stud(Vector3(x,1.62,WING+.010),.005,Color("8d8f88"),"steel")

# 골목 위로 나온 두꺼운 차양. 밑면은 그늘에서 검게 묵었다.
func canopy() -> void:
	solid("plain",31.35,2.90,-.10,5.3,.20,1.36,"4f4b43",.010)
	solid("mortar",31.35,2.795,.50,5.2,.035,.10,"4a4438",.004)
	solid("wood",31.35,2.99,.585,5.42,.17,.035,"3c2c22",.005)
	solid("wood",28.68,2.99,-.10,.035,.17,1.40,"3c2c22",.005)
	solid("tin",31.35,3.09,-.08,5.46,.025,1.44,"5b4236",.004)

# 비바람에 결이 드러난 세로 널벽과 미닫이창, 흰 난간
func upper() -> void:
	const LOW := 3.10
	const HIGH := 5.22
	const Z := -.56
	var x := 28.86
	while x<END:
		var wide := dice.randf_range(.13,.19)
		var spans := [[LOW,HIGH]]
		if x+wide>31.12 and x<33.08:
			spans = [[LOW,3.30],[4.72,HIGH]]
		for s: Array in spans:
			solid("wood",x+wide*.5,(s[0]+s[1])*.5,Z+dice.randf_range(0.,.006),wide-.005,s[1]-s[0],.024,TIMBER[dice.randi()%5],.003)
		x += wide
	for y: float in [LOW+.05,HIGH-.04]:
		solid("wood",31.4,y,Z+.03,5.1,.07,.05,"33281f",.004)
	patch("plain",Vector3(31.12,3.30,Z-.005),Vector3(1.96,0,0),Vector3(0,1.42,0),Color("1b1a18"),.5)
	curtain(31.16,32.02,3.36,4.68,Z+.010,"8d8776",.16,.010,.6)
	curtain(32.42,33.04,3.36,4.68,Z+.010,"877f6c",.14,.010,2.2)
	frame(32.10,4.01,Z+.045,1.88,1.34,[.5],"9a9d9c","bare",.040)
	for i in 17:
		solid("bare",31.06+i*.13,3.62,-.24,.018,.66,.018,"a9aaa4",.002)
	for y: float in [3.30,3.96]:
		solid("bare",32.10,y,-.24,2.16,.034,.034,"b0b1ab",.004)
	for px: float in [31.03,33.17]:
		for y: float in [3.30,3.96]:
			solid("bare",px,y,-.40,.028,.028,.32,"a2a39d",.003)
	pipe([Vector3(33.62,5.2,-.44),Vector3(33.62,3.1,-.44)],.040,"9a9484","plain",10)
