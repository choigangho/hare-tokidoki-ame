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

# 둥근 코가 달린 타일 단. tile 폭의 타일을 한 장씩 놓아 사이가 실제로 파였고, 장마다 높이와 기울기가 조금씩 다르다.
static func flight(parent: Node3D,village: Node3D,origin: Vector2,up: Vector2,count: int,run: float,low: float,rise: float,half: float,label: String,tile := .15) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = HareVault.mesh([HareTileSteps],[origin,up,count,run,low,rise,half,tile],stepped.bind(origin,up,count,run,low,rise,half,tile))
	node.material_override = step_skin(village,rise,half*2.,tile)
	node.visibility_range_end = 120.
	parent.add_child(node)

# 꺾이고 부채꼴로 도는 단. steps는 {front, back, level}이고 front와 back은 짝이 맞는 점들이다. 타일 줄은 앞 코에서 뒤 코로 벌어지거나 모인다.
static func turned(parent: Node3D,village: Node3D,steps: Array,low: float,rise: float,label: String,tile := .118) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = HareVault.mesh([HareTileSteps],[steps,low,rise,tile],swept.bind(steps,low,rise,tile))
	node.material_override = step_skin(village,rise,99.,tile)
	(node.material_override as ShaderMaterial).set_shader_parameter("pitch",tile)
	node.visibility_range_end = 120.
	parent.add_child(node)

static func swept(steps: Array,low: float,rise: float,tile: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 111
	for item: Dictionary in steps:
		var y: float = low+rise*item.level+.012
		var seams := 0
		for part in (item.front as Array).size()-1:
			var a := Vector2(item.front[part][0],item.front[part][1])
			var c := Vector2(item.front[part+1][0],item.front[part+1][1])
			var a2 := Vector2(item.back[part][0],item.back[part][1])
			var c2 := Vector2(item.back[part+1][0],item.back[part+1][1])
			# 양 끝은 돌과 턱 속으로 조금 들어간다.
			if part==0:
				a += (a-c).normalized()*.24 if a!=c else Vector2.ZERO
				a2 += (a2-c2).normalized()*.24
			var way := (c-a).normalized() if a.distance_to(c)>.01 else (c2-a2).normalized()
			if part==(item.front as Array).size()-2:
				c += way*.06 if a.distance_to(c)>.01 else Vector2.ZERO
				c2 += (c2-a2).normalized()*.06
			var side := Vector3(way.x,0,-way.y)
			# 오르는 쪽은 진행 방향의 왼쪽이다.
			var ahead := Vector3(-way.y,0,-way.x)
			var wide := maxf(a.distance_to(c),a2.distance_to(c2))
			var columns := maxi(1,roundi(wide/tile))
			for k in columns+1:
				var bed := k==columns
				var from := 0. if bed else k/float(columns)
				var to := 1. if bed else (k+1.)/columns
				var lift := -.0055 if bed else dice.randfn(0.,.0008)
				var tilt := 0. if bed else dice.randfn(0.,.005)
				var tone := Color(dice.randf(),dice.randf(),dice.randf(),0. if bed else 1.)
				var ribs := [[from,0.,0.,0.],[to,0.,0.,0.]] if bed else [[from,.0020,.0085,-1.],[from,.0024,.0020,-.8],[from,.0052,0.,-.15],[to,-.0052,0.,.15],[to,-.0024,.0020,.8],[to,-.0020,.0085,1.]]
				var rows := []
				for rib: Array in ribs:
					var p := a.lerp(c,rib[0])
					var q := a2.lerp(c2,rib[0])
					var shift := way*float(rib[1])
					var deep := p.distance_to(q)
					# [앞뒤, 높이, 법선의 앞뒤, 법선의 높이, 부분]. 뒤 끝의 앞뒤는 뒤 코의 자리로 간다.
					var section := [[.006,-rise,-1.,0.,1.],[.006,-.062,-1.,0.,1.],[-.020,-.056,-.5,-.8,.6],[-.024,-.046,-1.,0.,.5],[-.024,-.016,-1.,.1,.5],
						[-.018,-.005,-.7,.7,.4],[-.006,0.,-.2,1.,.1],[minf(.05,deep*.5),0.,0.,1.,0.],[INF,0.,0.,1.,0.]]
					var row := []
					var length := 0.
					var before := Vector3.ZERO
					for j in section.size():
						var s: Array = section[j]
						var out: Vector3 = (ahead*s[2]+Vector3.UP*s[3]).normalized()
						var at: Vector3 = Vector3(p.x+shift.x,y+s[1],-p.y-shift.y)+ahead*s[0] if s[0]!=INF else Vector3(q.x+shift.x,y,-q.y-shift.y)+ahead*.012
						if j>0:
							length += before.distance_to(at)
						before = at
						at += out*(lift-rib[2])+Vector3.UP*tilt*((float(rib[0])-(from+to)*.5)*wide)
						row.append([at,(out+side*rib[3]).normalized(),Vector2((seams+float(rib[0])*columns)*tile+rib[1],length),Vector2(s[4],item.level-.5)])
					rows.append(row)
				st.set_color(tone)
				for n in rows.size()-1:
					for j in section_count()-1:
						for v: Array in [rows[n][j],rows[n][j+1],rows[n+1][j+1],rows[n][j],rows[n+1][j+1],rows[n+1][j]]:
							st.set_normal(v[1])
							st.set_uv(v[2])
							st.set_uv2(v[3])
							st.add_vertex(v[0])
			seams += columns
	st.index()
	return st.commit()

static func section_count() -> int:
	return 9

static func stepped(origin: Vector2,up: Vector2,count: int,run: float,low: float,rise: float,half: float,tile := .15) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var right := Vector2(up.y,-up.x)
	var ahead := Vector3(up.x,0,-up.y)
	var side := Vector3(right.x,0,-right.y)
	# [앞뒤, 높이, 법선의 앞뒤, 법선의 높이, 부분(0 디딤판, .5 코, 1 앞면)]
	var section := [[.006,-rise,-1.,0.,1.],[.006,-.062,-1.,0.,1.],[-.020,-.056,-.5,-.8,.6],[-.024,-.046,-1.,0.,.5],[-.024,-.016,-1.,.1,.5],
		[-.018,-.005,-.7,.7,.4],[-.006,0.,-.2,1.,.1],[.05,0.,0.,1.,0.],[run+.012,0.,0.,1.,0.]]
	var columns := maxi(1,roundi(half*2./tile))
	var wide := half*2./columns
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(origin)
	for i in count:
		var y := low+rise*(i+1)+.012
		var root := origin+up*(i*run)
		for k in columns+1:
			# 마지막은 타일 뒤의 줄눈 바탕이다.
			var bed := k==columns
			var a := -half if bed else -half+k*wide+dice.randf_range(.0012,.0028)
			var c := half if bed else -half+(k+1)*wide-dice.randf_range(.0012,.0028)
			var lift := -.0055 if bed else dice.randfn(0.,.0008)
			var tilt := 0. if bed else dice.randfn(0.,.005)
			var tone := Color(dice.randf(),dice.randf(),dice.randf(),0. if bed else 1.)
			# [가로 자리, 눌린 깊이, 옆으로 기운 법선]
			var ribs := [[a,0.,0.],[c,0.,0.]] if bed else [[a,.0085,-1.],[a+.0004,.0020,-.8],[a+.0032,0.,-.15],[c-.0032,0.,.15],[c-.0004,.0020,.8],[c,.0085,1.]]
			var rows := []
			for rib: Array in ribs:
				var row := []
				var length := 0.
				for j in section.size():
					var s: Array = section[j]
					if j>0:
						length += Vector2(s[0]-section[j-1][0],s[1]-section[j-1][1]).length()
					var out: Vector3 = (ahead*s[2]+Vector3.UP*s[3]).normalized()
					var at: Vector2 = root+right*rib[0]
					var spot: Vector3 = Vector3(at.x,y+s[1],-at.y)+ahead*s[0]+out*(lift-rib[1])+Vector3.UP*tilt*(rib[0]-(a+c)*.5)
					row.append([spot,(out+side*rib[2]).normalized(),Vector2(rib[0]+half,length),Vector2(s[4],i+.5)])
				rows.append(row)
			st.set_color(tone)
			for n in rows.size()-1:
				for j in section.size()-1:
					for v: Array in [rows[n][j],rows[n][j+1],rows[n+1][j+1],rows[n][j],rows[n+1][j+1],rows[n+1][j]]:
						st.set_normal(v[1])
						st.set_uv(v[2])
						st.set_uv2(v[3])
						st.add_vertex(v[0])
	st.index()
	return st.commit()

const CLOUD := """
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
"""

# 바닥 타일(LaneTiles.gd)과 같은 푸른 회색 인조석. 디딤판은 희고, 코 밑과 줄눈 둘레만 짙다.
static func step_skin(village: Node3D,rise: float,wide: float,tile := .15) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dents : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float scanned = 0.;
uniform float rise = .165;
uniform float wide = 2.6;
uniform float pitch = .15;
varying vec3 along;
varying vec3 above;
"""+CLOUD+"""
void vertex() {
	// UV가 늘어나는 방향. 가로는 단의 폭, 세로는 앞면을 올라 디딤판 안쪽으로 간다.
	along = normalize(cross(vec3(0.,1.,0.),NORMAL)+vec3(1e-5,0.,0.));
	above = NORMAL;
}
void fragment() {
	vec2 p = UV;
	float part = UV2.x;
	float level = floor(UV2.y);
	float px = max(fwidth(p.x),fwidth(p.y));
	vec4 own = COLOR;
	float broad = cloud(p*vec2(2.1,3.)+level*5.3);
	float small = cloud(p*vec2(11.,17.)+level*3.1);
	float fine = clamp((texture(grain,p*1.3+level*.37).r-.37)*7.5+.5,0.,1.);
	float tiny = clamp((texture(grain,p*3.7+level*.61).r-.37)*7.5+.5,0.,1.);
	vec2 at = p*1.15+floor(own.rg*255.+.5)*vec2(.173,.291);
	float pit = mix(fine*.6+tiny*.4,clamp((dot(texture(skin,at).rgb,vec3(.34))-.05)*2.6,0.,1.),scanned);
	// 희고 검은 알갱이. 검은 것은 패였다.
	vec2 g = p*150.+own.rg*37.;
	float held = 1.-smoothstep(.45,1.7,sqrt(length(dFdx(g))*length(dFdy(g))));
	float here = cloud(g)*.62+cloud(g*2.3+5.)*.38;
	vec2 slope = vec2(cloud(g+vec2(.35,0.))-cloud(g-vec2(.35,0.)),cloud(g+vec2(0.,.35))-cloud(g-vec2(0.,.35)))*held;
	float chip = (smoothstep(.54,.70,here)-smoothstep(.44,.30,here)*1.15)*held;
	float col_x = abs(fract(p.x/pitch)-.5);
	float near_seam = smoothstep(.30,.5,col_x);
	// 디딤판: 밟히는 가운데는 희끗하게 닳고, 안쪽 구석과 두 끝에 때가 옅게 남는다.
	float inner = min(p.x,wide-p.x);
	float corner = max(smoothstep(.10,.0,rise+.35-p.y)*.7,smoothstep(.26,.0,inner+small*.12)*.8);
	float dirt = clamp(corner*(.4+.6*broad),0.,.7);
	float worn = (1.-dirt)*smoothstep(.35,.75,broad*.5+own.b*.5);
	vec3 stone = vec3(.205,.215,.222)*mix(.92,1.08,own.r)*mix(vec3(.98,1.,1.02),vec3(1.03,1.,.96),smoothstep(.5,1.,own.g));
	vec3 tread = mix(stone,vec3(.265,.275,.280),worn*.45);
	tread = mix(tread,vec3(.085,.080,.066),dirt);
	// 앞면: 코 밑과 줄눈을 따라 검게 흘러내리고 타일 가운데만 희끗하다.
	float drop = clamp(p.y/rise,0.,1.);
	float run = smoothstep(.35,.95,drop+(small-.5)*.45)*.8+smoothstep(.18,.46,col_x+(small-.5)*.16)*(.55+.45*drop)+smoothstep(.25,.0,drop)*.4;
	float foul = clamp(run*(.45+.45*broad),0.,.74);
	vec3 face = mix(stone*.92,vec3(.046,.043,.035),foul);
	vec3 lip = mix(stone*1.16,vec3(.06,.055,.045),near_seam*smoothstep(.42,.60,part+(small-.5)*.1)*.75);
	float riser = step(.8,part);
	vec3 col = mix(mix(tread,lip,smoothstep(.02,.35,part)),face,riser);
	col *= mix(.80,1.20,pit)*(1.+.55*chip*(1.-.6*riser*foul));
	// 줄눈 바탕
	vec3 soil = vec3(.052,.048,.040)*(.55+1.1*tiny);
	col = mix(soil,col,own.a);
	ALBEDO = OUTPUT_IS_SRGB ? pow(col,vec3(1./2.2)) : col;
	vec3 n = normalize(above);
	vec3 u = normalize(along);
	vec3 v = cross(u,n);
	vec3 bump = (texture(dents,at).xyz*2.-1.)*scanned;
	vec2 push = (bump.xy*.40-slope*.5+vec2(fine-.5,tiny-.5)*.10)*own.a*(1.-smoothstep(.004,.02,px));
	n = normalize(n+u*push.x+v*push.y);
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	float dull = mix(dirt,foul,riser);
	ROUGHNESS = mix(.96,clamp(.62+.25*dull+.14*pit-.12*worn*(1.-riser)-.16*chip,.42,.92),own.a);
	SPECULAR = mix(.12,.5,own.a);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",village.surface_texture("Concrete048"))
	if HareScans.ready(["step_granite"]):
		mat.set_shader_parameter("skin",HareScans.picture("step_granite","Color"))
		mat.set_shader_parameter("dents",HareScans.picture("step_granite","NormalGL"))
		mat.set_shader_parameter("scanned",1.)
	mat.set_shader_parameter("rise",rise)
	mat.set_shader_parameter("wide",wide)
	mat.set_shader_parameter("pitch",wide/maxi(1,roundi(wide/tile)))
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
"""+CLOUD+"""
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
