extends RefCounted
## 신사 소나무와 침엽수의 줄기. 이음매 없이 이어지고 밑동이 뿌리 쪽으로 벌어지며, 껍질은 셰이더가 조각으로 가른다.
const SIDES := 15
const PARTS := 6

static var code: Shader

static func bark(face: String,deep: String,around: float,tall: float) -> ShaderMaterial:
	if not code:
		code = Shader.new()
		code.code = """
shader_type spatial;
uniform vec3 face : source_color;
uniform vec3 deep : source_color;
uniform float around = 9.;
uniform float tall = 7.;
vec2 toss(vec2 c){
	c.x = mod(c.x,around);
	return fract(sin(vec2(dot(c,vec2(127.1,311.7)),dot(c,vec2(269.5,183.3))))*vec2(4375.85,2741.37));
}
float rough(vec2 p,float turn){
	// 둘레로 이어지는 고운 결
	vec2 c = floor(p);
	vec2 f = p-c;
	f = f*f*(3.-2.*f);
	vec4 n;
	for(int i=0;i<4;i++){
		vec2 k = c+vec2(float(i%2),float(i/2));
		k.x = mod(k.x,turn);
		n[i] = fract(sin(dot(k,vec2(41.3,289.1)))*7583.55);
	}
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment(){
	// UV.x는 둘레 한 바퀴, UV.y는 땅에서 잰 길이(m)다.
	float wide = rough(vec2(UV.x*around*2.,UV.y*tall*1.7),around*2.);
	float fine = rough(vec2(UV.x*around*7.,UV.y*tall*3.),around*7.);
	vec2 q = vec2(UV.x*around,UV.y*tall)+vec2(wide-.5,fine-.5)*vec2(.75,.55);
	vec2 cell = floor(q);
	float near = 9.;
	float next = 9.;
	vec2 mine = vec2(0.);
	for(int j=-1;j<=1;j++){
		for(int i=-1;i<=1;i++){
			vec2 c = cell+vec2(float(i),float(j));
			vec2 r = toss(c);
			float d = length(c+.15+.7*r-q);
			if(d<near){ next = near; near = d; mine = r; }
			else if(d<next){ next = d; }
		}
	}
	float plate = smoothstep(.0,.34,next-near+(fine-.5)*.16);
	vec3 col = mix(deep,face*(.80+.30*mine.x),plate)*(.74+.30*fine+.22*wide);
	col *= mix(.72,1.,smoothstep(-.05,.45,UV.y));
	ALBEDO = col;
	ROUGHNESS = .95;
	// 갈라진 틈이 파여 보이게 면을 기울인다. 멀면 끈다.
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 r1 = cross(sy,NORMAL);
	vec3 r2 = cross(NORMAL,sx);
	float det = dot(sx,r1);
	vec3 slope = sign(det)*(dFdx(plate)*r1+dFdy(plate)*r2)*.012;
	float fade = 1.-smoothstep(5.,14.,-VERTEX.z);
	NORMAL = normalize(mix(NORMAL,normalize(abs(det)*NORMAL-slope),fade));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = code
	mat.set_shader_parameter("face",Color(face))
	mat.set_shader_parameter("deep",Color(deep))
	mat.set_shader_parameter("around",around)
	mat.set_shader_parameter("tall",tall)
	return mat

## spine은 땅속에서 꼭대기까지, low와 high는 밑과 끝의 반지름, ground는 땅 높이다.
static func trunk(spine: Array,low: float,high: float,ground: float,mat: Material) -> MeshInstance3D:
	var line := PackedVector3Array()
	for k in spine.size()-1:
		for i in PARTS:
			line.append((spine[k] as Vector3).cubic_interpolate(spine[k+1],spine[maxi(k-1,0)],spine[mini(k+2,spine.size()-1)],float(i)/PARTS))
	line.append(spine[-1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var t := float(i)/(line.size()-1)
		var way := line[maxi(i-1,0)].direction_to(line[mini(i+1,line.size()-1)])
		var side := way.cross(Vector3.BACK).normalized()
		var up := side.cross(way)
		var r := lerpf(low,high,t)
		# 땅에 가까울수록 다섯 갈래 뿌리로 벌어진다.
		var root := pow(clampf(1.-(line[i].y-ground)/(low*4.2),0.,1.25),2.)
		for j in SIDES+1:
			var angle := TAU*j/SIDES
			var knot := 1.+.07*sin(angle*3.+i*1.3)+.06*sin(angle*5.-i*2.1)
			var spread := root*(.22+1.05*pow(.5+.5*cos(angle*5.+sin(angle)*.9),2.))
			tool.set_uv(Vector2(float(j)/SIDES,line[i].y-ground))
			tool.add_vertex(line[i]+(side*cos(angle)+up*sin(angle))*r*(knot+spread))
	for i in line.size()-1:
		for j in SIDES:
			var a := i*(SIDES+1)+j
			for q: int in [a,a+1,a+SIDES+2,a,a+SIDES+2,a+SIDES+1]:
				tool.add_index(q)
	tool.generate_normals()
	tool.set_material(mat)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.visibility_range_end = 140.
	return node
