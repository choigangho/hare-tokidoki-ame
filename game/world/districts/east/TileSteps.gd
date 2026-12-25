class_name HareTileSteps
## 학교 뒤 타일 계단과 갈림길(N111·N102)의 단, 석축, 콘크리트 면.
## 돌 크기와 색, 단의 생김새는 사진에서 읽었고 얼룩의 자리와 돌 하나하나의 모양은 지어냈다.
const Stones := preload("res://world/districts/east/StoneFace.gd")
# 볕이 드는 계단 옆 석축: 누런 기가 도는 밝은 화강암(N111 h315)
const PALE := ["8f8b83","9c978d","85817a","a39d92","7b7872","938b7e","8a8782","989387"]
# 갈림길 서쪽의 큰 돌: 푸른 기가 도는 회색(N102 h270)
const BLUE := ["6f7274","7d7f7e","66696b","888784","75736e","5e6163"]
# 절 담 밑의 황갈색 막돌(N102 h045)
const TAN := ["85786a","756a5d","8f8273","675d52","7e7263","978976","6d6457"]

# 갓돌 자리에서 비스듬히 만나는 두 줄을 한 줄로 잇는다. push만큼 오른쪽으로 민다.
static func offset_line(line: Array,push: float) -> Array:
	var made := []
	for i in line.size():
		var a: Vector2 = line[maxi(i-1,0)]
		var p: Vector2 = line[i]
		var c: Vector2 = line[mini(i+1,line.size()-1)]
		var u := (p-a).normalized() if i>0 else (c-p).normalized()
		var v := (c-p).normalized() if i<line.size()-1 else u
		var n := Vector2(u.y,-u.x)
		var m := Vector2(v.y,-v.x)
		var mid := (n+m).normalized()
		made.append(p+mid*push/maxf(mid.dot(n),.5))
	return made

# 둥근 코가 달린 타일 단. 앞면 아래는 그늘지고 물때가 앉았다. 단마다 코의 높이가 조금씩 다르다.
static func flight(parent: Node3D,village: Node3D,origin: Vector2,up: Vector2,count: int,run: float,low: float,rise: float,half: float,label: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var right := Vector2(up.y,-up.x)
	var ahead := Vector3(up.x,0,-up.y)
	var side := Vector3(right.x,0,-right.y)
	# [앞뒤, 높이, 법선의 앞뒤, 법선의 높이, 부분(0 디딤판, .5 코, 1 앞면)]
	var section := [[.006,-rise,-1.,0.,1.],[.006,-.062,-1.,0.,1.],[-.020,-.056,-.5,-.8,.6],[-.024,-.046,-1.,0.,.5],[-.024,-.016,-1.,.1,.5],
		[-.018,-.005,-.7,.7,.4],[-.006,0.,-.2,1.,.1],[.05,0.,0.,1.,0.],[run+.012,0.,0.,1.,0.]]
	var columns := maxi(1,roundi(half*2./.15))
	for i in count:
		var y := low+rise*(i+1)+.012
		var root := origin+up*(i*run)
		var rows := []
		for k in columns+1:
			var d := lerpf(-half,half,float(k)/columns)
			var at := root+right*d
			var row := []
			var length := 0.
			for j in section.size():
				var s: Array = section[j]
				if j>0:
					length += Vector2(s[0]-section[j-1][0],s[1]-section[j-1][1]).length()
				row.append([Vector3(at.x,y+s[1],-at.y)+ahead*s[0],(ahead*s[2]+Vector3.UP*s[3]).normalized(),Vector2(d+half,length),Vector2(s[4],i+.5)])
			rows.append(row)
		for k in columns:
			for j in section.size()-1:
				for v: Array in [rows[k][j],rows[k][j+1],rows[k+1][j+1],rows[k][j],rows[k+1][j+1],rows[k+1][j]]:
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.set_uv2(v[3])
					st.add_vertex(v[0])
	st.index()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	node.material_override = step_skin(village,rise,half*2.)
	node.visibility_range_end = 120.
	parent.add_child(node)

const SPECKLE := """
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
// 흰 돌과 검은 돌 알갱이가 섞인 인조석. 멀어지면 고른 회색이 된다.
vec3 terrazzo(vec2 p,vec3 base) {
	float px = max(fwidth(p.x),fwidth(p.y));
	float keep = 1.-smoothstep(.003,.012,px);
	float grit = cloud(p*150.)*.6+cloud(p*330.+9.)*.4;
	return base*(1.+keep*(smoothstep(.52,.70,grit)*.55-smoothstep(.46,.28,grit)*.62));
}
"""

static func step_skin(village: Node3D,rise: float,wide: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rise = .165;
uniform float wide = 2.6;
"""+SPECKLE+"""
void fragment() {
	vec2 p = UV;
	float part = UV2.x;
	float level = floor(UV2.y);
	float px = max(fwidth(p.x),fwidth(p.y));
	// 폭 15 cm 타일. 디딤판에는 앞 끝에서 7 cm 안쪽에 미끄럼 막는 홈이 두 줄 있다.
	float col_x = abs(fract(p.x/.15+.5)-.5)*.15;
	float seam = 1.-smoothstep(.003,.005+px,col_x);
	float deep = p.y-rise-.05;
	float groove = (1.-smoothstep(.002,.004+px,abs(deep-.07)))+(1.-smoothstep(.002,.004+px,abs(deep-.095)));
	float tile = hash(vec2(floor(p.x/.15),level*3.+step(.5,part)));
	float broad = cloud(p*vec2(2.1,3.)+level*5.3);
	float small = cloud(p*vec2(11.,17.)+level*3.1);
	vec3 tread = terrazzo(p+level,vec3(.300,.298,.288))*(.86+.26*tile);
	// 밟히는 가운데는 밝고, 안쪽 구석과 두 끝에는 흙때가 낀다.
	float edge = min(p.x,wide-p.x);
	float corner = max(smoothstep(.14,.0,rise+.35-p.y)*.75,smoothstep(.30,.0,edge+small*.12));
	tread = mix(tread,vec3(.085,.080,.062),clamp(corner*(.45+.7*broad),0.,.85));
	tread *= 1.-.30*clamp(groove,0.,1.);
	// 앞면은 위쪽 코 밑에서 검게 흘러내리고, 타일 가운데만 희끗하게 남는다.
	float drop = p.y/rise;
	vec3 face = terrazzo(p*1.1,vec3(.185,.178,.160))*(.8+.35*tile);
	float grime = smoothstep(.35,1.,drop+small*.35)*.8+smoothstep(.028,.0,col_x)*.55+smoothstep(.30,.0,drop)*.4;
	face = mix(face,vec3(.050,.046,.036),clamp(grime*(.55+.6*broad),0.,.88));
	vec3 lip = terrazzo(p+level,vec3(.345,.342,.330))*(.88+.2*tile)*(1.-.25*small);
	vec3 col = part>.8 ? face : mix(tread,lip,smoothstep(.02,.35,part));
	col *= mix(1.,mix(.62,.42,step(.8,part)),seam*(1.-smoothstep(.05,.15,px)));
	float fine = texture(grain,p*1.3+level*.37).r;
	col *= .80+1.05*fine;
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = .84;
	SPECULAR = .25;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",village.surface_texture("Concrete048"))
	mat.set_shader_parameter("rise",rise)
	mat.set_shader_parameter("wide",wide)
	return mat

# 갈림 바닥과 비탈의 네모 타일(N102 h045). 한 변이 20 cm이고 줄눈이 어둡다.
# worn는 비를 맞아 회색으로 때가 탄 작은 정사각 타일(N099·N082)
static func floor_skin(grain: Texture2D,worn := false) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
"""+SPECKLE+"""
void fragment() {
	const float SIZE = .20;
	vec2 f = fract(UV/SIZE)*SIZE;
	vec2 e = min(f,SIZE-f);
	float px = max(fwidth(UV.x),fwidth(UV.y));
	float seam = (1.-smoothstep(.004,.007+px,min(e.x,e.y)))*(1.-smoothstep(.05,.16,px));
	vec2 cell = floor(UV/SIZE);
	float broad = cloud(UV*1.3);
	float fine = texture(grain,UV*1.7).r;
	vec3 col = terrazzo(UV,mix(vec3(.335,.332,.320),vec3(.300,.312,.318),hash(cell)));
	col *= (.84+.22*hash(cell+7.))*(.80+1.05*fine);
	// 줄눈 둘레의 때와 넓게 번진 물 자국
	col = mix(col,vec3(.115,.108,.088),smoothstep(.022,.0,min(e.x,e.y))*.35*(1.-smoothstep(.02,.08,px))+smoothstep(.55,.95,broad)*.35);
	col *= mix(1.,.40,seam);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = .86;
	SPECULAR = .25;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""
	if worn:
		shader.code = HareSwap.text(shader.code,["SIZE = .20","SIZE = .125","smoothstep(.004,.007+px","smoothstep(.0025,.0055+px"])
		shader.code = HareSwap.text(shader.code,["smoothstep(.022,.0,min(e.x,e.y))*.35","smoothstep(.012,.0,min(e.x,e.y))*.18"])
		shader.code = HareSwap.text(shader.code,["col *= mix(1.,.40,seam);","col *= mix(vec3(.60,.62,.62),vec3(.36,.355,.325),smoothstep(.25,.8,cloud(UV*vec2(.55,1.9)+3.)))*mix(1.,.62,seam);"])
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	return mat

# 교사 벽에서 석축으로 비스듬히 흘러내린 콘크리트(N111 h225·h270). feet는 돌면 위의 아래 끝, tops는 벽선의 위 끝이다.
static func skirt(parent: Node3D,village: Node3D,feet: Array,tops: Array,label: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blots := FastNoiseLite.new()
	blots.seed = 111
	blots.frequency = .9
	blots.fractal_octaves = 4
	var grid := []
	var fine := []
	for i in feet.size()-1:
		for k in 6:
			fine.append([(feet[i] as Vector3).lerp(feet[i+1],k/6.),(tops[i] as Vector3).lerp(tops[i+1],k/6.)])
	fine.append([feet[-1],tops[-1]])
	for i in fine.size():
		var row := []
		for j in 25:
			var t := j/24.
			var p: Vector3 = fine[i][0].lerp(fine[i][1],t)
			if j==0:
				p.y += blots.get_noise_1d(i*3.)*.10
			var wet := .5+.95*blots.get_noise_3d(p.x*2.,p.y*.5,p.z*2.)
			var shade := Color("73777b").lerp(Color("414446"),clampf(wet+.35*t-.15,0.,1.)*.85)
			if j<2:
				shade = Color("8a8e92")
			row.append([p,shade])
		grid.append(row)
	st.set_smooth_group(0)
	for i in grid.size()-1:
		for j in 24:
			for v: Array in [grid[i][j],grid[i+1][j+1],grid[i][j+1],grid[i][j],grid[i+1][j],grid[i+1][j+1]]:
				st.set_color(v[1])
				st.set_uv(Vector2(v[0].x+v[0].z,v[0].y))
				st.add_vertex(v[0])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = st.commit()
	var mat: StandardMaterial3D = Stones.skin(village,"Concrete048",1.5,1.6,1.8).duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.visibility_range_end = 120.
	parent.add_child(node)

# 체육관 출입구 위층의 벽. 지붕 끝에서 누런 물때가 흘러내리고 창 밑이 짙다(N111 h135).
static func porch_face(parent: Node3D,st: SurfaceTool,grain: Texture2D,at: Transform3D) -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 spot;
"""+SPECKLE+"""
void vertex() { spot = VERTEX; }
void fragment() {
	vec2 p = spot.xy;
	float broad = cloud(p*vec2(1.1,.8)+3.)*.6+cloud(p*vec2(2.9,2.1))*.4;
	float run = cloud(vec2(p.x*6.,p.y*.5))*.6+cloud(vec2(p.x*17.,p.y*.9+5.))*.4;
	float down = clamp((27.05-p.y)/5.6,0.,1.);
	vec3 col = mix(vec3(.330,.270,.170),vec3(.420,.360,.250),broad);
	float wet = smoothstep(.75,.0,down+(.5-run)*.9)*.75;
	// 두 창 밑으로 내려온 물때
	float sill = max(smoothstep(.34,.18,abs(p.x+.35)),smoothstep(.34,.18,abs(p.x-.95)))*step(p.y,22.60)*smoothstep(1.1,.0,22.60-p.y);
	float base = smoothstep(.82,1.,down+broad*.12)*.5;
	col = mix(col,vec3(.120,.098,.052),clamp(wet+sill*run*.9+base,0.,.82));
	col *= .80+1.05*texture(grain,p*.7).r;
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	ROUGHNESS = .94;
	SPECULAR = .2;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	var node := MeshInstance3D.new()
	node.name = "PorchFace"
	node.mesh = st.commit()
	node.material_override = mat
	node.transform = at
	node.visibility_range_end = 120.
	parent.add_child(node)
