extends RefCounted
class_name HareAlleyWall
## 학교 옹벽 위의 콘크리트 턱(N138·N139·N132·N128). 돌 위에 거친 모르타르 선반이 있고
## 그 안쪽으로 물러선 턱은 윗변에서 검은 물때와 흰 석회가 조금 흘러내렸다. 바탕은 볕을 받은 쪽(N126 h000)의 밝은 회색이다. 얼룩의 자리는 지어냈다.
const SHELF := .235
const FACE := .135

# nodes는 [바닥 자리(Vector3, y는 0), 바깥 방향, 돌 윗변, 턱 윗변]이다. 진행 방향의 오른쪽이 골목이다.
# worn는 골재가 드러나고 검은 지의류가 낀 동쪽 골목의 잿빛 벽이다. 윗변에 얇은 갓돌 턱이 붙는다.
static func build(parent: Node3D,nodes: Array,gain:=1.,worn:=0.) -> void:
	var points := refine(nodes)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var noise := FastNoiseLite.new()
	noise.seed = 128
	noise.frequency = 1.
	noise.fractal_octaves = 3
	var profiles := []
	for p: Array in points:
		var foot: Vector3 = p[0]
		var out: Vector3 = p[1]
		var seam: float = p[2]
		var top: float = p[3]
		var along: float = p[4]
		var lump := noise.get_noise_2d(along*5.,3.)
		var chip := maxf(0.,noise.get_noise_2d(along*3.1,40.)-.22)*.10
		var shelf := SHELF+lump*.045
		# 돌 윗변에 얹힌 선반, 물러선 앞면, 닳은 윗모서리, 윗면, 안쪽 순서
		var section := [Vector2(shelf-.05,seam-.09+lump*.05),Vector2(shelf,seam-.02+lump*.04),Vector2(shelf-.015,seam+.035+lump*.03),
			Vector2(FACE+.012,seam+.095+lump*.02),Vector2(FACE,seam+.13)]
		for j in 4:
			section.append(Vector2(FACE+noise.get_noise_2d(along*2.,j*7.+20.)*.006,lerpf(seam+.13,top-.03,(j+1)/4.)))
		if worn>0.:
			section[-1] = Vector2(FACE,top-.062)
			section.append(Vector2(FACE+.024,top-.058))
			section.append(Vector2(FACE+.026-chip*.3,top-.014))
			section.append(Vector2(FACE+.008-chip,top-chip*.4))
		else:
			section.append(Vector2(FACE-.018-chip,top-chip*.5))
		section.append(Vector2(-.13,top+.006))
		section.append(Vector2(-.14,top-.25))
		var ring := []
		# 무늬가 선반에서 늘어지지 않게 단면을 따라 잰다.
		var run := section[0].y as float
		for j in section.size():
			var q: Vector2 = section[j]
			if j>0:
				run += q.distance_to(section[j-1])
			ring.append([Vector3(foot.x,q.y,foot.z)+out*q.x,Vector2(along,run),clampf((top-q.y)/maxf(top-seam,.1),0.,1.),q.y<seam+.11])
		profiles.append(ring)
	for i in profiles.size()-1:
		var a: Array = profiles[i]
		var c: Array = profiles[i+1]
		for j in a.size()-1:
			for q: Array in [a[j],a[j+1],c[j+1],a[j],c[j+1],c[j]]:
				st.set_color(Color(q[2],1. if q[3] else 0.,0.))
				st.set_uv(q[1])
				st.add_vertex(q[0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "SchoolParapetWall"
	node.mesh = st.commit()
	node.material_override = skin()
	(node.material_override as ShaderMaterial).set_shader_parameter("gain",gain)
	(node.material_override as ShaderMaterial).set_shader_parameter("worn",worn)
	parent.add_child(node)

# 길이 12 cm마다 나누고 누적 거리를 붙인다.
static func refine(nodes: Array) -> Array:
	var points := []
	var along := 0.
	for i in nodes.size()-1:
		var a: Array = nodes[i]
		var c: Array = nodes[i+1]
		var length: float = a[0].distance_to(c[0])
		var n := maxi(1,ceili(length/.12))
		for k in n:
			var t := float(k)/n
			points.append([a[0].lerp(c[0],t),(a[1].lerp(c[1],t) as Vector3).normalized(),lerpf(a[2],c[2],t),lerpf(a[3],c[3],t),along+length*t])
		along += length
	var last: Array = nodes[-1]
	points.append([last[0],last[1],last[2],last[3],along])
	return points

static func skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float gain = 1.;
uniform float worn = 0.;
// 드러난 잔골재의 그림. 한 장이 덮는 길이, 평균 밝기, 빛깔에 섞는 몫, 요철의 깊이
uniform float span = .34;
uniform float sand_mean = .29;
uniform float sand_mix = .34;
uniform float dent = .9;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying float aw_up;
void vertex() {
	aw_up = NORMAL.y;
}
float aw_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float aw_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(aw_dot(c),aw_dot(c+vec2(1.,0.)),f.x),mix(aw_dot(c+vec2(0.,1.)),aw_dot(c+vec2(1.,1.)),f.x),f.y);
}
float aw_cloud(vec2 q) {
	return aw_noise(q)*.5+aw_noise(q*2.13+7.1)*.3+aw_noise(q*4.7+3.3)*.2;
}
void fragment() {
	float aw_broad = aw_cloud(UV*vec2(.7,1.1)+2.);
	float aw_patch = aw_cloud(UV*5.+6.);
	float aw_run = aw_cloud(vec2(UV.x*2.6,UV.y*.25));
	float aw_fine = aw_cloud(vec2(UV.x*13.+4.,UV.y*.8));
	float aw_sand = dot(texture(grit,UV/span).rgb,vec3(.3333))/sand_mean;
	vec3 col = mix(vec3(.172,.168,.158),vec3(.232,.225,.206),smoothstep(.3,.7,aw_broad))*mix(.94,1.05,aw_patch)*mix(1.,aw_sand,sand_mix);
	// 윗변에서 흘러내린 검은 물때. 깊이는 자리마다 다르다.
	float aw_depth = .10+.85*smoothstep(.36,.80,aw_run);
	float aw_soot = (1.-smoothstep(aw_depth*.35,aw_depth,COLOR.r))*(.60+.70*aw_fine);
	col = mix(col,vec3(.062,.061,.056)*mix(1.,aw_sand,.6),clamp(aw_soot,0.,1.)*.55*(1.-COLOR.g*.45));
	// 흰 석회 자국
	float aw_lime = smoothstep(.66,.80,aw_fine)*smoothstep(.05,.3,COLOR.r)*(1.-smoothstep(.55,1.,COLOR.r))*smoothstep(.45,.65,aw_run);
	col = mix(col,vec3(.30,.295,.275),aw_lime*.18);
	// 거푸집 이음. 1.8 m 간격
	float aw_seam = abs(fract(UV.x/1.8+.5)-.5)*1.8;
	col *= mix(.55,1.,smoothstep(.003,.012,aw_seam+COLOR.g));
	// 볕과 비를 바로 받는 윗면은 밝고 이끼가 드문드문하다.
	float aw_lid = smoothstep(.6,.95,aw_up);
	col = mix(col,mix(vec3(.250,.242,.222),vec3(.055,.062,.032),smoothstep(.62,.9,aw_patch)*.6)*mix(1.,aw_sand,sand_mix),aw_lid*.85);
	// 비에 씻겨 드러난 잔골재와 점점이 앉은 검은 지의류
	float aw_near = clamp(1.5-max(fwidth(UV.x),fwidth(UV.y))*70.,0.,1.);
	float aw_grain = mix(.5,aw_noise(UV*95.)*.55+aw_noise(UV*41.+3.)*.45,aw_near);
	float aw_spot = smoothstep(.50,.66,aw_noise(UV*23.+11.)*.45+aw_noise(UV*9.+5.)*.30+aw_broad*.25)*(1.-.6*aw_lid);
	vec3 aw_grey = vec3(dot(col,vec3(.35,.45,.20)))*vec3(.985,1.,.985);
	aw_grey = mix(aw_grey,vec3(.034,.036,.034),aw_spot*.12)*mix(.86,1.14,aw_grain);
	col = mix(col,aw_grey,worn);
	col *= gain;
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	NORMAL_MAP = texture(relief,UV/span).rgb;
	NORMAL_MAP_DEPTH = dent*mix(1.,1.5,COLOR.g);
	ROUGHNESS = .95;
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	if HareScans.ready(["aggregate"]):
		mat.set_shader_parameter("grit",HareScans.picture("aggregate","Color"))
		mat.set_shader_parameter("relief",HareScans.picture("aggregate","NormalGL"))
		mat.set_shader_parameter("span",.8)
		mat.set_shader_parameter("sand_mean",.20)
		mat.set_shader_parameter("sand_mix",.8)
		mat.set_shader_parameter("dent",2.6)
		return mat
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	return mat
