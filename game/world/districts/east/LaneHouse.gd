extends "res://world/districts/east/ShopKit.gd"
## 학교 밑 타일 길의 갈색 집 앞면(N154). 노란 커튼의 미닫이 네 짝, 흰 커튼의 큰 창, 세로 널벽, 낡은 골판 지붕이다.
## 좌표는 TilePath.gd의 집 좌표와 같고 높이만 FLOOR에서 잰다. 유리에 비치는 하늘과 나무는 셰이더로 흉내 낸다.
const FLOOR := 14.30
const BROWN := ["3b2620","412a23","35211b","452c24"]
const SASH := "3b3129"
const CASING := "3d2820"

func build_house(village: Node3D,house: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = house*Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	begin(154)
	shade(0.,12.,3.1,1.3,.55)
	siding()
	doors()
	window()
	done("LaneHouse",70.)
	var seen := get_node_or_null("LaneHouseGlass") as MultiMeshInstance3D
	if seen:
		seen.material_override = mirror()
	roof()

# 너비가 조금씩 다른 세로 널. 창과 문 자리는 비운다.
func siding() -> void:
	var holes := [[.02,4.30,-.1,2.72],[4.60,7.70,.74,2.80]]
	var x := .02
	while x<10.0:
		var wide := dice.randf_range(.085,.125)
		var spans := [[.12,3.10]]
		for hole: Array in holes:
			if x+wide>hole[0] and x<hole[1]:
				spans = [[hole[3],3.10]]
				if hole[2]>.2:
					spans.append([.12,hole[2]])
		for s: Array in spans:
			solid("wood",x+wide*.5,(s[0]+s[1])*.5,.108+dice.randf_range(0.,.003),wide-.004,s[1]-s[0],.016,BROWN[dice.randi()%4],.0025)
		x += wide

func doors() -> void:
	var left := .06
	var right := 4.26
	# 문틀과 위쪽 가로대, 돌 문지방 위의 쇠 홈
	for x: float in [left-.01,right+.01]:
		solid("wood",x,1.36,.17,.10,2.78,.15,CASING)
	solid("wood",(left+right)*.5,2.76,.17,right-left+.12,.10,.17,CASING)
	solid("wood",(left+right)*.5,2.15,.18,right-left,.085,.13,CASING)
	solid("bare",(left+right)*.5,.035,.18,right-left,.03,.12,"77726a",.003)
	patch("plain",Vector3(left,.05,.105),Vector3(right-left,0,0),Vector3(0,2.7,0),Color("1c1815"),.6)
	# 커튼은 짝마다 폭과 주름이 조금 다르다.
	var each := (right-left)/4.
	for i in 4:
		var x0 := left+i*each
		curtain(x0+.03,x0+each-.03,.50,2.10-.02*(i%3),.145,["7f7040","877748","786a3d"][i%3],[.105,.13,.09][i%3],.016,i*1.9)
		var c := x0+each*.5
		var z := .205 if i%2 else .178
		for side: float in [-1.,1.]:
			solid("bare",c+side*(each*.5-.022),1.08,z,.046,2.05,.026,SASH,.003)
		for y: float in [.085,.50,2.085]:
			solid("bare",c,y,z,each-.09,.05 if y<1. else .044,.024,SASH,.003)
		solid("plain",c,.29,z-.004,each-.09,.38,.012,["8a9299","858d95","8f979c"][i%3],.002)
		pane(c,1.29,z+.004,each-.09,1.55)
	# 손잡이 홈과 편지 구멍
	for i in 2:
		solid("steel",left+each*(1.+i*2.)-.022,1.02,.224,.016,.14,.008,"8f9190",.002)
	solid("steel",left+.40,.34,.200,.22,.045,.012,"a8a69c",.002)
	# 문 위의 작은 창 네 칸
	for i in 4:
		var c := left+(i+.5)*each
		pane(c,2.45,.165,each-.10,.46)
		curtain(c-each*.45,c+each*.45,2.22,2.68,.125,"6d675a",.21,.008,i*2.3)
		solid("wood",left+(i+1)*each,2.45,.17,.055,.52,.07,CASING)

func window() -> void:
	var x := 6.15
	patch("plain",Vector3(4.66,.78,.112),Vector3(2.98,0,0),Vector3(0,1.98,0),Color("231d19"),.6)
	curtain(4.70,6.12,.86,2.60,.150,"9d9a90",.27,.026,.7)
	curtain(6.10,7.60,.90,2.62,.158,"98958b",.31,.030,2.9)
	frame(x,1.75,.205,2.84,1.74,[.5],SASH,"bare",.040,[],false)
	# 두꺼운 나무 테와 빗물이 떨어지는 창턱
	for side: float in [-1.,1.]:
		solid("wood",x+side*1.50,1.75,.18,.085,2.02,.15,CASING)
	solid("wood",x,2.72,.19,3.14,.10,.19,CASING)
	solid("wood",x,.80,.21,3.16,.085,.22,CASING)
	solid("wood",x,.72,.17,3.06,.06,.12,CASING)
	ledge(4.6,7.7,.70,.5,.6)
	# 집 몸체에서 비어져 나온 흰 창틀을 처마 밑 도리로 감싼다.
	solid("wood",8.95,2.70,.20,2.4,.36,.24,CASING)

# 유리. 비치는 쪽이 위면 하늘, 아래면 나무와 석축이 어둡게 어린다.
func mirror() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_back, depth_draw_never;
varying vec3 at;
float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() { at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec3 look = normalize(at-CAMERA_POSITION_WORLD);
	vec3 out_way = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	// 낡은 판유리라 비친 모습이 조금 일렁인다.
	out_way = normalize(out_way+vec3(0.,.012*sin(at.y*5.+at.z*3.),.012*sin(at.z*4.+at.y*2.)));
	vec3 far = reflect(look,out_way);
	vec2 spot = at.zy+far.zy/max(abs(far.x),.12)*3.2;
	float leaf = cloud(spot*vec2(.8,.7))*.60+cloud(spot*3.1)*.25+cloud(spot*9.)*.15;
	float height = spot.y-15.9;
	float sky = smoothstep(-.12,.12,height*.20+leaf*2.2-1.75);
	vec3 stone = mix(vec3(.050,.047,.042),vec3(.105,.098,.088),cloud(spot*4.3));
	vec3 tree = mix(stone,vec3(.035,.055,.024),smoothstep(.2,.9,height+leaf));
	vec3 above = vec3(.34,.42,.50);
	// 골판 지붕 밑의 유리문에는 하늘 대신 때 묻은 지붕이 비친다.
	if (at.z<-145.75) {
		above = mix(vec3(.20,.165,.115),vec3(.035,.028,.02),smoothstep(.35,.65,cloud(vec2(spot.x*9.,spot.y*.9))));
		sky = smoothstep(17.0,17.3,spot.y);
	}
	vec3 seen = mix(tree,above,sky);
	float edge = max(1.-abs(dot(look,out_way)),0.);
	float gloss = clamp(.20+.75*pow(edge,3.),0.,.9);
	ALBEDO = vec3(0.);
	EMISSION = seen;
	ALPHA = clamp(gloss*(.55+.45*sky),0.,.85);
	ROUGHNESS = .08;
	SPECULAR = .5;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

# 처마에서 석축까지 걸친 반투명 골판. 빗물을 따라 때가 까맣게 앉고 장마다 색이 다르다.
func roof() -> void:
	const FROM := -1.35
	const TO := 4.85
	const REACH := 2.05
	var up := func(z: float) -> float: return lerpf(3.0,2.82,(z-.05)/REACH)
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int((TO-FROM)/.0127)
	for i in n:
		var q := []
		for k in 2:
			var x := lerpf(FROM,TO,float(i+k)/n)
			var wave := .009*sin(x*TAU/.076)+.004*(fposmod(x,.62)/.62)
			var normal := Vector3(-.009*TAU/.076*cos(x*TAU/.076),1,.05).normalized()
			q.append([Vector3(x,up.call(.05)+wave,.05),Vector3(x,up.call(REACH)+wave,REACH),normal])
		for v: Array in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			sheet.set_normal(q[v[0]][2])
			sheet.set_uv(Vector2(q[v[0]][v[1]].x,q[v[0]][v[1]].z))
			sheet.add_vertex(q[v[0]][v[1]])
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	float panel = floor(UV.x/.62);
	float own = dice(vec2(panel+3.,2.));
	float valley = .5-.5*sin(UV.x*82.67);
	float run = cloud(vec2(UV.x*26.3,UV.y*1.1+own*9.))*.6+cloud(vec2(UV.x*52.6,UV.y*3.7))*.4;
	float blot = cloud(UV*1.6+own*20.)*.65+cloud(UV*5.1)*.35;
	// 골을 따라 흐른 때와 집 쪽 처마 밑에 뭉친 검댕
	float dirt = smoothstep(.50,.76,run*.42+blot*.50+valley*.12+own*.18);
	dirt = max(dirt,smoothstep(1.7,.2,UV.y+blot*.8)*smoothstep(.30,.55,run*.75+valley*.2));
	vec3 clear = mix(vec3(.34,.27,.17),vec3(.47,.41,.30),own);
	vec3 col = mix(clear,vec3(.045,.034,.024),clamp(dirt,0.,1.)*.88);
	ALBEDO = col;
	EMISSION = col*.42;
	ALPHA = mix(.66,.96,clamp(dirt,0.,1.));
	ROUGHNESS = .6;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var node := MeshInstance3D.new()
	node.name = "PathCanopy"
	node.mesh = sheet.commit()
	node.material_override = mat
	node.transform = wall
	node.visibility_range_end = 90.
	add_child(node)
	# 비에 검게 바랜 서까래와 가로대
	for i in 7:
		var x := lerpf(-1.2,4.7,i/6.)+dice.randf_range(-.03,.03)
		var long := Vector3(0,2.70-2.88,1.95)
		var turn := Basis.looking_at(-long)
		solid("wood",x,2.79,1.05,.062,.085,long.length(),["33271e","3a2c21","2d231b"][i%3],.004,turn)
	for k in 3:
		var z := .25+k*.8
		solid("wood",1.75,up.call(z)-.035,z,6.2,.045,.05,["3d2f24","46362a","352920"][k%3],.004)
	# 석축 위에 얹힌 굵은 받침목
	solid("wood",1.75,2.62,1.96,6.3,.12,.11,"2f251d",.008)
	done("LaneRoof",80.)
