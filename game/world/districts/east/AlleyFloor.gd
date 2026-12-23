extends RefCounted
class_name HareAlleyFloor
## 학교 옹벽 밑 골목의 콘크리트 바닥(N138·N139·N132·N128). 미끄럼을 막으려고 비스듬히 긁은 줄이 있다.
## 바닥 높이를 그대로 따라 얇게 덮으므로 걷는 높이는 바뀌지 않는다.
const NEAR := .16
const FAR := 1.70
const LIFT := .008

# line은 옹벽의 평면 선이고 진행 방향의 오른쪽이 골목이다. height는 평면 자리(Vector2)의 바닥 높이를 돌려준다.
static func build(parent: Node3D,line: Array,height: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := []
	var along := 0.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var n := ceili(a.distance_to(c)/.10)
		for k in n:
			spots.append([a.lerp(c,float(k)/n),side(line,i,float(k)/n),along+a.distance_to(c)*k/n])
		along += a.distance_to(c)
	var before := []
	for spot: Array in spots:
		var p: Vector2 = spot[0]
		var out: Vector2 = spot[1]
		var row := []
		for d: float in [NEAR,.55,.95,1.35,FAR]:
			var q := p+out*d
			# 가장자리는 옆 물건의 높이를 읽지 않게 가운데 쪽에서 잰다.
			var y: float = height.call(p+out*clampf(d,.62,1.22))
			row.append([Vector3(q.x,y+LIFT,-q.y),Vector2(spot[2],d)])
		if before and flat(before,row):
			for j in row.size()-1:
				for v: Array in [before[j],row[j+1],before[j+1],before[j],row[j],row[j+1]]:
					st.set_uv(v[1])
					st.add_vertex(v[0])
		before = row
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = "AlleyFloor"
	node.mesh = st.commit()
	node.material_override = skin()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 70.
	parent.add_child(node)

static func side(line: Array,i: int,t: float) -> Vector2:
	var u: Vector2 = (line[i+1]-line[i]).normalized()
	if t<.5 and i>0:
		u = u.lerp((line[i]-line[i-1]).normalized(),.5-t).normalized()
	elif t>=.5 and i<line.size()-2:
		u = u.lerp((line[i+2]-line[i+1]).normalized(),t-.5).normalized()
	return Vector2(u.y,-u.x)

# 계단이 있는 칸은 덮지 않는다.
static func flat(a: Array,c: Array) -> bool:
	for j in a.size():
		var low: Vector3 = a[j][0]
		var high: Vector3 = c[j][0]
		if is_nan(low.y) or is_nan(high.y) or absf(low.y-high.y)>.085:
			return false
	for row: Array in [a,c]:
		for j in row.size()-1:
			if absf(row[j][0].y-row[j+1][0].y)>.06:
				return false
	return true

static func skin() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
float af_dot(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}
float af_noise(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	return mix(mix(af_dot(c),af_dot(c+vec2(1.,0.)),f.x),mix(af_dot(c+vec2(0.,1.)),af_dot(c+vec2(1.,1.)),f.x),f.y);
}
float af_cloud(vec2 q) {
	return af_noise(q)*.5+af_noise(q*2.13+7.1)*.3+af_noise(q*4.7+3.3)*.2;
}
void fragment() {
	float af_broad = af_cloud(UV*vec2(.8,1.5));
	float af_patch = af_cloud(UV*6.+3.);
	float af_sand = texture(grit,UV/.30).r/.29;
	// 골목 가운데를 향해 비스듬히 긁은 줄. 6 cm 간격이고 군데군데 닳아 없어졌다.
	float af_lean = (UV.x+abs(UV.y-.93)*.75+(af_noise(UV*3.)-.5)*.018)/.060;
	float af_px = fwidth(af_lean);
	float af_near = 1.-smoothstep(.25,.6,af_px);
	float af_wave = abs(fract(af_lean)-.5)*2.;
	float af_cut = (1.-smoothstep(.16,.42,af_wave))*af_near*smoothstep(.72,.42,1.-af_broad*.9);
	vec3 col = mix(vec3(.175,.172,.160),vec3(.255,.248,.228),af_broad)*mix(.82,1.14,af_patch)*mix(1.,af_sand,.36);
	col *= 1.-af_cut*.42-.10*(1.-af_near);
	// 옹벽 밑과 집 쪽 가장자리에 모인 흙과 이끼
	float af_edge = max(1.-smoothstep(.0,.34,UV.y-.16+(af_patch-.5)*.25),1.-smoothstep(.0,.26,1.70-UV.y+(af_patch-.5)*.22));
	col = mix(col,mix(vec3(.052,.048,.038),vec3(.048,.058,.026),smoothstep(.45,.7,af_broad))*mix(1.,af_sand,.5),af_edge*.72);
	// 3 m마다 끊은 줄눈
	float af_joint = abs(fract(UV.x/3.+.31)-.5)*3.;
	col *= mix(.42,1.,smoothstep(.004,.014,af_joint));
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	vec3 af_bump = texture(relief,UV/.30).rgb;
	af_bump.x += (fract(af_lean)-.5)*af_cut*.5;
	NORMAL_MAP = af_bump;
	NORMAL_MAP_DEPTH = .6;
	ROUGHNESS = .94;
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grit",HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("relief",HarePictures.gen("gravel","NormalGL"))
	return mat
