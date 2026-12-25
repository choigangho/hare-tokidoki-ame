extends "res://world/districts/east/TinRow.gd"
## 신사 동쪽 문 밖의 석축, 회벽 담, 돌계단, 타일 바닥. N049·N046·N040·N037 사진에서 읽었다.
## 북쪽 담은 희게 새로 칠하고 밑에 검은 띠를 둘렀고, 남쪽 담은 빛바랜 크림색이다. 돌은 하나하나 솟아 있다.
## 계단 자리와 단 높이는 tools/world/shrine_yard.py, 길바닥 높이는 tools/world/gate_lane.py와 같다. 물건 자리는 추정이다.
const WornSteps := preload("res://world/districts/east/WornSteps.gd")
const EXIT_AT := Vector3(302.45,0,-219.0)
const EXIT_AXIS := Vector3(.743,0,-.6693)
const TOP := 25.25
const LOW := 22.62
const COUNT := 16
const RUN := .34
const CREST := 25.32
## 북쪽 담의 모서리와, 거기서 골목을 따라가는 석축
const NORTH_CORNER := Vector2(306.02,223.86)
const WEST_WALL := [NORTH_CORNER,Vector2(305.31,225.69),Vector2(304.7,228.3),Vector2(303.95,231.5),Vector2(303.2,234.7),Vector2(302.6,237.3),Vector2(302.3,239.2),Vector2(302.25,241.2),Vector2(302.45,243.3),Vector2(302.6,244.2)]
## 신사 마당 동쪽 끝. 남쪽에서 계단 모서리까지
const SOUTH_WALL := [Vector2(308.45,210.5),Vector2(308.5,212.4),Vector2(307.95,213.9),Vector2(307.45,215.4),Vector2(307.0,217.0),Vector2(306.68,218.6),Vector2(306.62,220.15),Vector2(306.22,220.75)]
const HOUSE_LINE := [Vector2(311.45,213.27),Vector2(309.0,223.38)]
const ROAD_N := [213.3,215.5,218.,222.,224.15]
const ROAD_Y := [22.90,22.78,22.66,22.60,22.58]
const GREY := ["a0abb3","929da6","aeb4b8","9b9fa0","a8afb4","8a969f","a6a4a0","9aa7b0"]
const RAIL := "3d2b26"
## 돌계단 손잡이가 선 자리(계단 폭 -1.1~1.0 가운데)
const RAIL_AT := -.02
## 북쪽 석축의 막돌. 푸른 회색 사이에 분홍과 갈색 돌이 섞여 있다.
const RUBBLE := ["a3a7a8","9a9fa0","adaca7","a5a19a","a9a298","989ea1","a89f98","a0a4a4"]
static var grit_code: Shader

func build_stone(village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 49
	gear = HareStreetProps.new()
	gear.name = "GateStoneGear"
	add_child(gear)
	frame(EXIT_AT,EXIT_AXIS)
	exit_steps()
	exit_walls()
	exit_rail()
	close("GateStep_")
	wall = Transform3D.IDENTITY
	gate_wall()
	south_stones()
	south_road()
	north_road()
	fork_floor()
	wall_weeds()
	finish_tubes(tubes,14)
	gear.finish()
	close("GateStone_")

# 줄을 바깥(가는 방향의 오른쪽)으로 옮긴다.
func shift(line: Array,out: float) -> Array:
	var moved := []
	for i in line.size():
		moved.append((line[i] as Vector2)+edge_out(line,i)*out)
	return moved

# 단면 [바깥으로 나온 거리, 높이]을 줄을 따라 민다. 시멘트 턱과 마루에 쓴다.
func sweep(line: Array,y: float,profile: Array,mat: Material,title: String,base := Color(.62,.61,.58),wobble := .006) -> void:
	# 바깥이 음수인 단면은 줄을 거꾸로 따라간다. 면이 안쪽을 보면 비 오는 날 새까맣게 나온다.
	if profile[0][0]<profile[-1][0]:
		line = line.duplicate()
		line.reverse()
		profile = profile.map(func(q: Array) -> Array: return [-q[0],q[1]])
	var wave := FastNoiseLite.new()
	wave.seed = 23
	wave.frequency = 1.
	var rows := []
	var run := 0.
	for k in line.size()-1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k+1]
		var count := maxi(1,roundi(a.distance_to(c)/.18))
		for i in count+(1 if k==line.size()-2 else 0):
			var t := float(i)/count
			var p := a.lerp(c,t)
			var out := edge_out(line,k).lerp(edge_out(line,k+1),t)
			var s := run+a.distance_to(c)*t
			rows.append([p,out,s])
		run += a.distance_to(c)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 단면을 따라 잰 길이. 키가 큰 면에서도 결이 늘어나지 않는다.
	var depth := [0.]
	for j in range(1,profile.size()):
		depth.append(depth[-1]+Vector2(profile[j][0],profile[j][1]).distance_to(Vector2(profile[j-1][0],profile[j-1][1])))
	var put_at := func(row: Array,j: int) -> void:
		var spot: Array = profile[j]
		var s: float = row[2]
		var q: Vector2 = row[0]+row[1]*(float(spot[0])+wobble*wave.get_noise_2d(s*2.3,j*3.))
		var v := 1.+.22*wave.get_noise_2d(s*1.6,j*.4)+.14*wave.get_noise_2d(s*7.,j*2.)
		tool.set_color(Color(base.r*v,base.g*v,base.b*v))
		tool.set_uv(Vector2(s,depth[j]))
		tool.add_vertex(Vector3(q.x,y+float(spot[1])+wobble*wave.get_noise_2d(s*1.9+40.,j*3.),-q.y))
	for i in rows.size()-1:
		for j in profile.size()-1:
			for q: Array in [[i,j],[i+1,j+1],[i+1,j],[i,j],[i,j+1],[i+1,j+1]]:
				put_at.call(rows[q[0]],q[1])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = mat
	add_child(node)

func cement_skin(size := 1.2) -> StandardMaterial3D:
	var skin := gen("p_mortar_old",size,true)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.albedo_color = Color(1.25,1.25,1.25)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

static var stucco_code: Shader

# 손으로 바른 회벽. UV의 x는 따라간 거리, y는 밑에서 잰 높이다. 처마 밑 빗물 자국, 밑의 물때, 실금을 넣는다.
func stucco(tint: String,band := 0.,age := .3,high := 1.,cracks := 0.) -> ShaderMaterial:
	if not stucco_code:
		stucco_code = Shader.new()
		stucco_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform float band = 0.;
uniform float age = .3;
uniform float high = 1.;
uniform float cracks = 0.;
float hash(vec2 c) { return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float relief(vec2 q) { return noise(q*vec2(9.,13.))*.6+noise(q*vec2(41.,47.))*.3+noise(q*vec2(150.,170.))*.22; }
void fragment() {
	vec2 q = UV;
	float px = max(fwidth(q.x),fwidth(q.y));
	float broad = noise(q*vec2(.9,1.3)+7.);
	float mid = noise(q*vec2(4.3,3.1));
	float run = noise(vec2(q.x*13.,q.y*.7))*.55+noise(vec2(q.x*47.,q.y*1.4))*.45;
	float down = high-q.y;
	// 밑에 칠한 띠는 손으로 그어 가장자리가 조금 흔들린다.
	float line = band+.006*(noise(vec2(q.x*3.,1.))-.5);
	float dark = band>0. ? 1.-smoothstep(line-.004,line+.004+px,q.y) : 0.;
	vec3 col = tint*(.95+.08*broad+.05*mid);
	float wet = smoothstep(.46,.78,run+.22*(1.-smoothstep(.0,.55,down))-.10)*(1.-smoothstep(.15,.95,down/high+.25*mid));
	float foot = 1.-smoothstep(.0,.12+.30*mid,q.y);
	float bloom = smoothstep(.52,.80,broad*.55+mid*.45);
	col = mix(col,col*vec3(.56,.53,.47),clamp(age*(wet+.9*foot+.55*bloom),0.,.85));
	col = mix(col,col*vec3(.80,.72,.58),age*.5*smoothstep(.35,.75,mid));
	// 실금
	vec2 w = q*1.15+.35*vec2(noise(q*2.7),noise(q*2.7+9.));
	float vein = abs(noise(w*vec2(1.7,1.1))-.5);
	float crack = (1.-smoothstep(.0015,.006+px*1.5,vein))*step(.55,noise(q*.8+3.))*(1.-smoothstep(.004,.012,px));
	col *= 1.-.55*crack*cracks;
	col = mix(col,vec3(.034,.037,.042)*(.85+.5*mid),dark);
	ALBEDO = col;
	ROUGHNESS = mix(.88,.62,dark);
	float near = 1.-smoothstep(.002,.009,px);
	float e = .004;
	float h0 = relief(q);
	vec2 g = vec2(relief(q+vec2(e,0.))-h0,relief(q+vec2(0.,e))-h0)/e*.0016*near;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL)-TANGENT*g.x-BINORMAL*g.y);
	SPECULAR = .3;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = stucco_code
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("band",band)
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("high",high)
	mat.set_shader_parameter("cracks",cracks)
	return mat

# 회벽 담 한 줄. 줄은 석축의 앞선이고 벽은 그보다 조금 안에 선다. 위에는 기와를 두 비탈로 이고 둥근 마루를 얹는다.
func plaster_run(line: Array,y: float,high: float,skin: Material,tiles: Color,title: String,bed: Color) -> void:
	const THICK := .27
	var front := shift(line,-.035)
	var back := shift(line,-.035-THICK)
	var face := func(edge: Array,flip: bool) -> void:
		var cells := []
		var run := 0.
		for i in edge.size()-1:
			var a: Vector2 = edge[i]
			var c: Vector2 = edge[i+1]
			var long: float = (line[i] as Vector2).distance_to(line[i+1])
			cells.append([[Vector3(a.x,y,-a.y),Vector3(c.x,y,-c.y),Vector3(c.x,y+high,-c.y),Vector3(a.x,y+high,-a.y)],[Vector2(run,0),Vector2(run+long,0),Vector2(run+long,high),Vector2(run,high)]])
			run += long
		sheet(cells if flip else turned(cells),skin,title)
	face.call(front,false)
	face.call(back,true)
	# 담 양 끝
	for i: int in [0,line.size()-1]:
		var a: Vector2 = front[i]
		var c: Vector2 = back[i]
		var ends := [[[Vector3(a.x,y,-a.y),Vector3(c.x,y,-c.y),Vector3(c.x,y+high,-c.y),Vector3(a.x,y+high,-a.y)],[Vector2(0,0),Vector2(THICK,0),Vector2(THICK,high),Vector2(0,high)]]]
		sheet(ends if i==0 else turned(ends),skin,title+"End")
	# 돌 위에 바른 턱
	sweep(line,y,[[.055,-.06],[.050,-.01],[.02,.022],[-.05,.030],[-.33,.030],[-.36,-.04]],cement_skin(),title+"Sill",Color(.50,.49,.46))
	# 기와를 받치는 회반죽
	var mid := shift(line,-.035-THICK*.5)
	sweep(mid,y+high,[[.135,-.012],[.165,.018],[.24,.045],[.0,.12],[-.24,.045],[-.165,.018],[-.135,-.012]],cement_skin(),title+"Bed",bed,.003)
	const HALF := .345
	const FALL := .165
	var tilt := Vector2(HALF,FALL).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in mid.size()-1:
		var a: Vector2 = mid[i]
		var c: Vector2 = mid[i+1]
		var u := (c-a).normalized()
		var from := a-u*(.10 if i==0 else .05)
		var long := a.distance_to(c)+(.10 if i==0 else .05)+(.10 if i==mid.size()-2 else .05)
		var along := Vector3(u.x,0,-u.y)
		var out := Vector3(u.y,0,u.x)
		var head := Vector3(from.x,y+high+.225,-from.y)
		pantiles(tool,head,along,out*tilt.x+Vector3.DOWN*tilt.y,long,HALF/tilt.x,8,PackedVector2Array(),tiles,.30)
		pantiles(tool,head+along*long,-along,-out*tilt.x+Vector3.DOWN*tilt.y,long,HALF/tilt.x,8,PackedVector2Array(),tiles,.30)
	tiled(tool,title+"Tiles",.62)
	((get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var ridge := []
	for k in 9:
		var a := PI*k/8.
		ridge.append([cos(a)*.085,.215+sin(a)*.085])
	var cap := gen("p_mortar_spray",.8,true)
	cap.vertex_color_use_as_albedo = true
	cap.vertex_color_is_srgb = true
	cap.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ink := Color(tiles.r,tiles.g,tiles.b).linear_to_srgb()
	sweep(mid,y+high,ridge,cap,title+"Ridge",ink,.004)

# --- 돌계단 --------------------------------------------------------------------

func exit_steps() -> void:
	var rise := (TOP-LOW)/COUNT
	# 속을 채우는 몸체. 닳은 돌의 앞면과 윗면보다 3cm 안쪽에 있다.
	for k in range(1,COUNT+1):
		var y := TOP-rise*k
		b(.45+(k-.5)*RUN-.04,y-.43,-.05,RUN+.02,.80,2.20,"s#6d6b64")
	var steps := WornSteps.new(16)
	steps.wander = .020
	steps.grime = 1.35
	var first := .45+(COUNT-1)*RUN
	steps.run([at(first,-1.12),at(first,.98)],LOW,[[at(.45-RUN,-1.12),at(.45-RUN,.98),COUNT,TOP]])
	var node := MeshInstance3D.new()
	node.name = "GateWornSteps"
	node.mesh = steps.mesh()
	var skin := gen("p_stone_grain",1.3,true)
	skin.vertex_color_use_as_albedo = true
	skin.normal_scale = 1.5
	skin.albedo_color = Color(.57,.59,.60)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = skin
	add_child(node)
	# 긴 화강암을 두세 개씩 이은 자리
	var luck := RandomNumberGenerator.new()
	luck.seed = 1616
	for k in COUNT:
		var y := TOP-rise*k+.027
		var x := .45-RUN+k*RUN
		for z: float in ([luck.randf_range(-.35,.35)] if k%3 else [luck.randf_range(-.6,-.3),luck.randf_range(.2,.5)]):
			b(x+RUN*.5,y-.001,z,RUN-.02,.004,.009,"2b2a26")
			b(x+RUN+.0175,y-rise*.5-.015,z,.006,rise-.05,.009,"2b2a26")
	# 발판 안쪽 구석에 쌓인 이끼와 흙
	for k in range(1,COUNT):
		for i in 5:
			var side := -1. if i<3 else 1.
			var z := side*luck.randf_range(.55,.95)
			b(.45+(k-1)*RUN+.022,TOP-rise*k+.030,z,.045,.012,luck.randf_range(.08,.30),["4c4a36","55553a","43402f"][(k+i)%3])
	# 남쪽 담 밑의 비스듬한 돌턱
	var from := Vector3(.38,TOP+.10,1.03)
	var to := Vector3(first+.16,LOW+.16,1.03)
	var kerb := [at(from.x,from.z),at(to.x,to.z)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wave := FastNoiseLite.new()
	wave.seed = 61
	wave.frequency = 1.
	var shape := [Vector2(-.17,-.40),Vector2(-.165,.0),Vector2(-.145,.028),Vector2(-.05,.036),Vector2(.16,.040)]
	const PARTS := 34
	var spot := func(i: int,j: int) -> Array:
		var t := float(i)/PARTS
		var p := from.lerp(to,t)
		var q: Vector2 = shape[j]
		var v := .50+.13*wave.get_noise_2d(t*14.,j*.5)+.08*wave.get_noise_2d(t*55.,j*2.)
		return [wall*Vector3(p.x,p.y+q.y+.008*wave.get_noise_2d(t*20.+7.,j*2.),p.z+q.x+.008*wave.get_noise_2d(t*17.,j*3.)),Color(v,v*.985,v*.94),Vector2(t*6.4,j*.12)]
	for i in PARTS:
		for j in shape.size()-1:
			for q: Array in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]:
				var v: Array = spot.call(q[0],q[1])
				tool.set_color(v[1])
				tool.set_uv(v[2])
				tool.add_vertex(v[0])
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	var curb := MeshInstance3D.new()
	curb.name = "GateStepKerb"
	curb.mesh = tool.commit()
	curb.material_override = grit_skin(.36,.8,.45,.6)
	add_child(curb)
	b(first+.20,LOW+.02,1.03,.10,.36,.34,"s#7a776c")
	# 계단 밑 디딤돌
	for z: float in [-.62,.12,.80]:
		b(first+RUN+.16,LOW-.075,z,.40,.16,.70,["s#7c7a72","s#74726a","s#817e75"][int(z+1.)%3])

func exit_walls() -> void:
	var base := 22.35
	# 북쪽: 문에서 모서리까지. 큰 네모돌이 모서리에 물린다.
	var north := [at(.26,-1.10),at(2.2,-1.10),at(4.1,-1.10),NORTH_CORNER]
	var n_low := north.map(func(_p: Vector2) -> float: return base)
	var n_top := north.map(func(_p: Vector2) -> float: return CREST)
	var a := CarvedWall.new(north,n_low,n_top,-1.,.24,1049,.16,[null,WEST_WALL[1]])
	a.tones = ["bfb49c","b5ac98","c4b99f","aaa79b","b9aa90"]
	a.roundness = .55
	a.quoin = Vector3(.56,1.05,.62)
	a.mortar = .7
	a.ragged = .007
	a.chip = .012
	a.sway = Vector2(.10,2.)
	a.ashlar(.74,.47,.004,.022,[1])
	a.backing()
	face_up(a,"GateNorthStones")
	stone_skin("GateNorthStones")
	# 남쪽: 모서리에서 문까지
	var south := [SOUTH_WALL[-1],at(2.4,1.06),at(1.2,1.06),at(.26,1.06)]
	var c := CarvedWall.new(south,south.map(func(_p: Vector2) -> float: return base),south.map(func(_p: Vector2) -> float: return CREST),-1.,.16,1050,.18,[SOUTH_WALL[-2],null])
	c.tones = ["aaa89f","9ea09c","b0aca0","959791","a4a49d"]
	c.roundness = .6
	c.mud = Color(.30,.29,.25)
	c.mortar = .5
	c.quoin = Vector3(.50,.95,.55)
	c.shade = Vector2(.76,1.10)
	c.ragged = .007
	c.chip = .014
	c.rubble(.52,.40,[0],.005,.034)
	c.backing()
	face_up(c,"GateSouthStones")
	stone_skin("GateSouthStones")

# 가늘고 붉은 기가 도는 쇠 손잡이. 위에서는 한 번 굽어 기둥이 된다.
func exit_rail() -> void:
	var end := .45+COUNT*RUN
	var top := Vector3(.36,TOP+.90,RAIL_AT)
	var foot := Vector3(end-.10,LOW+.98,RAIL_AT)
	pipe_at([Vector3(.36,TOP+.02,RAIL_AT),top+Vector3.DOWN*.06,top+Vector3(.05,-.01,0),foot,foot+Vector3(.05,-.07,0),Vector3(end-.05,LOW-.02,RAIL_AT)],.021,RAIL)
	for t: float in [.28,.62]:
		var p := top.lerp(foot,t)
		pipe_at([p,Vector3(p.x,p.y-.95,p.z)],.018,RAIL)
	for t: float in [0.,.28,.62,1.]:
		var p := top.lerp(foot,t)
		b(p.x if t>0. else .36,p.y-(.885 if t<1. else .955),p.z,.07,.02,.07,"4a3a33")

# 스캔한 화강암과 자갈 섞인 흙이 있으면 그 요철을 쓰고, 없으면 그려 둔 돌결과 시멘트로 선다.
# 세계 자리로 세 방향에서 입혀 디딤면과 챌면, 둥근 바위에서도 결이 늘어나지 않는다. grit_bump는 굵은 요철의 세기다.
# face는 겉에 입힐 스캔 이름이고 grain은 그 얼룩이 드러나는 정도다. 스캔 빛깔은 쓰지 않고 밝고 어두운 자국만 옮긴다.
func grit_skin(size: float,grit_bump: float,grit_streak := 0.,grit_coarse := 1.1,face := "granite",grain := .60) -> ShaderMaterial:
	if not grit_code:
		grit_code = Shader.new()
		grit_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pits : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = .4;
uniform float grit_coarse = 1.1;
uniform float grit_bump = 1.;
uniform float grit_streak = 0.;
uniform float grit_grain = .6;
uniform vec3 tint = vec3(1.);
varying vec3 pos;
varying vec3 way;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way = normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
}
float grey(sampler2D map,vec2 q) { return dot(texture(map,q).rgb,vec3(.333)); }
vec2 slope(sampler2D map,vec2 q) { return texture(map,q).rg*2.-1.; }
void fragment() {
	vec3 w = pow(abs(normalize(way)),vec3(5.));
	w /= w.x+w.y+w.z;
	vec2 qx = pos.zy;
	vec2 qy = pos.xz;
	vec2 qz = pos.xy;
	float mean = max(dot(textureLod(skin,vec2(.5),9.).rgb,vec3(.333)),.03);
	float grit = (grey(skin,qx/size)*w.x+grey(skin,qy/size)*w.y+grey(skin,qz/size)*w.z)/mean;
	float mean2 = max(dot(textureLod(gravel,vec2(.5),9.).rgb,vec3(.333)),.03);
	float rough = (grey(gravel,qx/grit_coarse)*w.x+grey(gravel,qy/grit_coarse)*w.y+grey(gravel,qz/grit_coarse)*w.z)/mean2;
	// 결의 요철과 굵은 요철을 더한다.
	vec2 sx = slope(dents,qx/size)*1.6+slope(pits,qx/grit_coarse)*grit_bump;
	vec2 sy = slope(dents,qy/size)*1.6+slope(pits,qy/grit_coarse)*grit_bump;
	vec2 sz = slope(dents,qz/size)*1.6+slope(pits,qz/grit_coarse)*grit_bump;
	vec3 push = vec3(0.,sx.y,sx.x)*w.x+vec3(sy.x,0.,-sy.y)*w.y+vec3(sz.x,sz.y,0.)*w.z;
	float hollow = clamp((1.-rough)*.5*min(grit_bump,1.6),0.,.6);
	vec3 col = COLOR.rgb*COLOR.rgb*tint*tint*mix(1.,grit,grit_grain)*mix(1.,rough,.22+.10*min(grit_bump,2.));
	col *= .82+.36*noise(pos.xz*1.3+pos.y*1.7);
	// 물이 흘러내린 검은 줄. 선 면에만 생긴다.
	float upright = 1.-smoothstep(.45,.85,abs(way.y));
	float line = noise(vec2((pos.x+pos.z*.8)*5.5,pos.y*.45))*.6+noise(vec2((pos.x-pos.z)*13.,pos.y*.8+4.))*.4;
	col *= 1.-grit_streak*upright*smoothstep(.46,.72,line)*.72;
	col = mix(col,col*vec3(1.22,1.18,1.05)+.02,grit_streak*upright*smoothstep(.62,.80,noise(vec2((pos.x+pos.z)*3.1+30.,pos.y*.35)))*.6);
	ALBEDO = col*(1.-hollow*.45);
	AO = 1.-hollow*.6;
	ROUGHNESS = clamp(.86+.12*hollow-.10*(grit-1.),.62,.98);
	SPECULAR = .35;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(push,0.)).xyz);
}"""
	var scans := HareScans.ready(["granite","mud_rocks"])
	if not HareScans.ready([face]):
		face = "granite"
	var mat := ShaderMaterial.new()
	mat.shader = grit_code
	mat.set_shader_parameter("skin",HareScans.picture(face,"Color") if scans else HarePictures.gen("p_stone_grain","Color"))
	mat.set_shader_parameter("dents",HareScans.picture(face,"NormalGL") if scans else HarePictures.gen("p_stone_grain","NormalGL"))
	mat.set_shader_parameter("pits",HareScans.picture("mud_rocks","NormalGL") if scans else HarePictures.gen("p_conc_pebbled","NormalGL"))
	mat.set_shader_parameter("gravel",HareScans.picture("mud_rocks","Color") if scans else HarePictures.gen("p_conc_pebbled","Color"))
	mat.set_shader_parameter("size",size)
	mat.set_shader_parameter("grit_coarse",grit_coarse)
	mat.set_shader_parameter("grit_bump",grit_bump)
	mat.set_shader_parameter("grit_streak",grit_streak)
	mat.set_shader_parameter("grit_grain",grain)
	return mat

# CarvedWall이 쌓은 돌에 거친 겉을 입힌다. 돌빛과 물때는 점 색에 이미 들어 있다.
func stone_skin(title: String) -> void:
	var node := get_node(title) as MeshInstance3D
	node.material_override = grit_skin(.42,1.5,.12,.70)

# --- 석축과 담 ------------------------------------------------------------------

func road_y(north: float) -> float:
	if north>224.15:
		const AT_N := [224.15,226.,232.,239.2,244.2]
		const AT_Y := [22.58,22.56,22.66,22.90,23.05]
		for i in 4:
			if north<=AT_N[i+1]:
				return lerpf(AT_Y[i],AT_Y[i+1],(north-AT_N[i])/(AT_N[i+1]-AT_N[i]))
		return AT_Y[4]
	for i in 4:
		if north<=ROAD_N[i+1]:
			return lerpf(ROAD_Y[i],ROAD_Y[i+1],clampf((north-ROAD_N[i])/(ROAD_N[i+1]-ROAD_N[i]),0.,1.))
	return ROAD_Y[4]

func crest_y(north: float) -> float:
	return lerpf(CREST,25.02,smoothstep(233.4,236.4,north))

func gate_wall() -> void:
	var line := []
	for i in WEST_WALL.size()-1:
		var parts := maxi(1,roundi((WEST_WALL[i] as Vector2).distance_to(WEST_WALL[i+1])/1.7))
		for k in parts:
			line.append((WEST_WALL[i] as Vector2).lerp(WEST_WALL[i+1],float(k)/parts))
	line.append(WEST_WALL[-1])
	var low := line.map(func(p: Vector2) -> float: return 22.35 if p.y<226. else road_y(p.y)-.28)
	var top := line.map(func(p: Vector2) -> float: return crest_y(p.y))
	var face := CarvedWall.new(line,low,top,-1.,.24,1046,.20,[at_exit(4.1,-1.10),null])
	face.tones = ["9fa5a8","959c9f","a6a8a6","8f979b","a29f99","9aa1a5"]
	face.roundness = .60
	face.quoin = Vector3(.66,1.10,.70)
	face.mud = Color(.25,.235,.20)
	face.sunned = .75
	face.shade = Vector2(.80,1.08)
	face.ragged = .008
	face.chip = .016
	face.rubble(.70,.42,[0],.006,.038)
	face.backing()
	face_up(face,"GateWestStones")
	stone_skin("GateWestStones")
	# 신사 쪽은 희게 칠한 담, 북쪽은 블록담
	var white := stucco("e6e9ec",.17,.18,.98,.25)
	plaster_run([at_exit(.26,-1.10),NORTH_CORNER]+WEST_WALL.slice(1,5),CREST,.98,white,Color(.27,.28,.29),"GateWhite",Color(.76,.765,.76))
	var tail := WEST_WALL.slice(4)
	tail[0] = (tail[0] as Vector2)+Vector2(.02,-.10)
	var from := line.filter(func(p: Vector2) -> bool: return p.y>=234.6)
	from[0] = tail[0]
	sweep(from,0.,[[.05,24.90],[.072,24.97],[.066,25.03],[.071,25.09],[.062,25.14],[.040,25.185],[-.02,25.21]],grit_skin(.36,.8,.55,.6),"GateTailCement",Color(.60,.615,.61),.018)
	var blocks := CarvedWall.new(from,from.map(func(_p: Vector2) -> float: return 25.16),from.map(func(p: Vector2) -> float: return tail_top(p.y)),-1.,.0,1037,.0)
	blocks.tones = ["a09c90","9a978c","a5a194"]
	blocks.mud = Color(.36,.35,.32)
	blocks.flat = true
	blocks.bond = 0.
	blocks.shade = Vector2(.95,1.03)
	blocks.mortar = .8
	blocks.drip = .75
	blocks.courses(.60,.29,.004,.004)
	blocks.backing()
	face_up(blocks,"GateTailBlocks")
	(get_node("GateTailBlocks") as MeshInstance3D).material_override = grit_skin(.30,.35,.75,.5)
	var rear := shift(from,-.15)
	strip_sheet(rear,rear.map(func(_p: Vector2) -> float: return 25.0),rear.map(func(p: Vector2) -> float: return tail_top(p.y)),1.,0.,gen("p_block_cmu",2.0,true,"a0a5a5"),"GateTailBack")
	for i in from.size()-1:
		var a: Vector2 = from[i]
		var c: Vector2 = from[i+1]
		var m := edge_out(from,i)*-.07
		span(Vector3(a.x+m.x,tail_top(a.y)+.005,-a.y-m.y),Vector3(c.x+m.x,tail_top(c.y)+.005,-c.y-m.y),.17,.022,"s#8e928f")
	# 물 빼는 관
	for q: Array in [[236.9,25.17],[241.6,25.12]]:
		var p := at_line(from,q[0])
		gear.pipe([Vector3(p.x-.08,q[1],-q[0]),Vector3(p.x+.13,q[1]-.012,-q[0])],.032,"6d6f6c")
	# 뒤에서 땅속이 비치지 않게 막는다.
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var c: Vector2 = line[i+1]
		var m := (a+c)*.5+edge_out(line,i)*-.20
		piece(Vector3(m.x,(22.2+crest_y(m.y))*.5-.03,-m.y),Vector3(a.distance_to(c)+.10,crest_y(m.y)-22.2,.20),"s#5f5c54",turn_of(a,c))

func at_exit(a: float,z: float) -> Vector2:
	var p := EXIT_AT+EXIT_AXIS*a+EXIT_AXIS.cross(Vector3.UP)*z
	return Vector2(p.x,-p.z)

func at_line(line: Array,north: float) -> Vector2:
	for i in line.size()-1:
		if north<=line[i+1].y:
			return (line[i] as Vector2).lerp(line[i+1],clampf((north-line[i].y)/(line[i+1].y-line[i].y),0.,1.))
	return line[-1]

# 블록담은 신사 뒤로 갈수록 낮아진다.
func tail_top(north: float) -> float:
	return lerpf(27.05,26.45,smoothstep(237.5,243.2,north))

func south_stones() -> void:
	var low := SOUTH_WALL.map(func(p: Vector2) -> float: return minf(22.35,road_y(p.y)-.30))
	var face := CarvedWall.new(SOUTH_WALL,low,SOUTH_WALL.map(func(_p: Vector2) -> float: return CREST),-1.,.16,1051,.20,[null,at_exit(2.4,1.06)])
	face.tones = ["a0a7ab","a9acac","969d9f","adaeaa","9ba3a7"]
	face.roundness = .5
	face.quoin = Vector3(.50,.95,.55)
	face.mud = Color(.28,.26,.22)
	face.sway = Vector2(.10,3.)
	face.shade = Vector2(.76,1.10)
	face.ragged = .007
	face.chip = .014
	face.rubble(.50,.38,[1],.005,.036)
	face.backing()
	face_up(face,"GateSouthLaneStones")
	stone_skin("GateSouthLaneStones")
	for i in SOUTH_WALL.size()-2:
		var a: Vector2 = SOUTH_WALL[i]
		var c: Vector2 = SOUTH_WALL[i+1]
		var m := (a+c)*.5+edge_out(SOUTH_WALL,i)*-.20
		piece(Vector3(m.x,23.70,-m.y),Vector3(a.distance_to(c)+.02,3.1,.20),"s#5f5c54",turn_of(a,c))
	var cream := stucco("c4c1b6",0.,.62,.92,1.)
	plaster_run(SOUTH_WALL+[at_exit(.26,1.06)],CREST,.92,cream,Color(.135,.142,.150),"GateCreamWall",Color(.52,.50,.455))

# --- 바닥 ----------------------------------------------------------------------

static var paver_code: Shader

# 한 변 15cm의 시멘트 타일. 모서리가 닳아 줄눈이 넓어진 자리와 물때가 있다. UV는 미터, 점 색의 r은 가장자리의 때다.
func paver_skin() -> ShaderMaterial:
	if not paver_code:
		paver_code = Shader.new()
		paver_code.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float S = .152;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 c) {
	vec2 i = floor(c);
	vec2 f = fract(c);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	vec2 p = UV/S;
	vec2 id = floor(p);
	vec2 f = (fract(p)-.5)*S;
	float luck = hash(id);
	float px = max(fwidth(UV.x),fwidth(UV.y));
	vec2 e = S*.5-abs(f);
	float gap = .0022+.0022*noise(UV*9.);
	float near = 1.-smoothstep(.012,.05,px);
	float seam = 1.-smoothstep(gap,gap+.0022+px,min(e.x,e.y));
	float fine = texture(grain,UV*1.9+luck).r;
	float broad = noise(UV*.8)*.6+noise(UV*2.7)*.4;
	vec3 col = mix(vec3(.128,.140,.152),vec3(.190,.200,.208),luck*.6+.4*broad)*(.86+1.0*(fine-.19));
	col = mix(col,vec3(.25,.255,.255),.35*step(.93,luck));
	float grime = clamp(COLOR.r*(.5+noise(UV*6.))+.35*smoothstep(.55,.85,broad),0.,1.);
	col = mix(col,vec3(.105,.108,.080),grime*.70);
	col = mix(col,mix(vec3(.085,.082,.072),vec3(.075,.095,.040),smoothstep(.45,.7,noise(UV*1.7+5.))*COLOR.r),mix(.30,.85,near)*seam);
	ALBEDO = col;
	ROUGHNESS = .84;
	vec2 bevel = (1.-smoothstep(gap,gap+.007,e))*sign(f)*.45*near;
	vec2 tilt = (vec2(hash(id+3.),hash(id+7.))-.5)*.035;
	vec3 t = normalize((VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz);
	vec3 b = normalize((VIEW_MATRIX*vec4(0.,0.,-1.,0.)).xyz);
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL)+t*(bevel.x+tilt.x)+b*(bevel.y+tilt.y));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = paver_code
	mat.set_shader_parameter("grain",grain)
	return mat

# 두 가장자리 사이를 타일로 채운다. rows는 [서쪽 점, 동쪽 점, 높이]이고 UV는 길을 따라 잰다.
func pave(rows: Array,title: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS := 6
	var run := 0.
	for i in rows.size()-1:
		var p: Array = rows[i]
		var q: Array = rows[i+1]
		var next: float = run+(((p[0] as Vector2)+p[1])*.5).distance_to(((q[0] as Vector2)+q[1])*.5)
		for k in ACROSS:
			for v: Array in [[p,k,run],[p,k+1,run],[q,k+1,next],[p,k,run],[q,k+1,next],[q,k,next]]:
				var row: Array = v[0]
				var t: float = v[1]/float(ACROSS)
				var at_p: Vector2 = (row[0] as Vector2).lerp(row[1],t)
				tool.set_normal(Vector3.UP)
				tool.set_color(Color(1. if v[1]==0 or v[1]==ACROSS else 0.,0,0))
				tool.set_uv(Vector2((row[0] as Vector2).distance_to(at_p),v[2]))
				tool.add_vertex(Vector3(at_p.x,row[2],-at_p.y))
		run = next
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	node.material_override = paver_skin()
	add_child(node)

# 솟아 있던 남쪽 길을 고르고 타일을 깐다.
func south_road() -> void:
	var rows := []
	var from := 213.3
	while from<224.16:
		var y := road_y(from)+.028
		var west := at_line(SOUTH_WALL,minf(from,220.15)).x+.24
		if from>220.2:
			west = lerpf(306.9,307.35,smoothstep(220.2,222.4,from)) if from<222.5 else lerpf(307.35,306.2,smoothstep(222.5,224.1,from))
		var house := lerpf(HOUSE_LINE[0].x,HOUSE_LINE[1].x,(from-HOUSE_LINE[0].y)/(HOUSE_LINE[1].y-HOUSE_LINE[0].y))
		rows.append([Vector2(west+.16,from),Vector2(house-.50,from),y])
		from += .5432
	pave(rows,"GateSouthTiles")
	# 흙 위에 까는 시멘트 바탕과 양옆 물길
	for i in rows.size()-1:
		var p: Array = rows[i]
		var q: Array = rows[i+1]
		var a := Vector3(p[0].x-.12,p[2]-.045,-p[0].y)
		var c := Vector3(q[0].x-.12,q[2]-.045,-q[0].y)
		span(a-Vector3.UP*.10,c-Vector3.UP*.10,.30,.22,"s#66645b")
		span(Vector3(p[1].x+.27,p[2]-.09,-p[1].y),Vector3(q[1].x+.27,q[2]-.09,-q[1].y),.58,.22,"s#7f7c72")
	prism([Vector2(308.2,213.0),Vector2(311.5,213.0),Vector2(309.1,223.6),Vector2(307.9,224.3),Vector2(306.0,224.0),Vector2(307.2,222.2),Vector2(306.3,220.6),Vector2(306.7,217.5)],21.0,22.50,"s#6b6860")
	prism([Vector2(308.1,212.9),Vector2(311.6,212.9),Vector2(311.0,215.6),Vector2(307.3,215.6)],21.0,22.74,"s#6b6860")

func north_road() -> void:
	const EAST := [Vector2(307.97,226.36),Vector2(305.27,237.98),Vector2(305.12,239.2),Vector2(304.95,241.4),Vector2(304.75,243.0),Vector2(304.75,244.2)]
	var rows := []
	for i in 38:
		var north := lerpf(224.1,244.2,i/37.)
		var west := at_line(WEST_WALL,north).x+.50
		var east := at_line(EAST,north).x-.58
		if north<226.4:
			west = lerpf(306.28,west,clampf((north-224.1)/2.3,0.,1.))
			east = lerpf(307.55,at_line(EAST,226.4).x-.58,smoothstep(224.1,226.4,north))
		rows.append([Vector2(west,north),Vector2(east,north),road_y(north)+.030])
	pave(rows,"GateTiles")
	for i in rows.size()-1:
		var p: Array = rows[i]
		var q: Array = rows[i+1]
		# 서쪽은 좁은 물길, 동쪽은 집 앞의 시멘트 턱
		span(Vector3(p[0].x-.17,p[2]-.155,-p[0].y),Vector3(q[0].x-.17,q[2]-.155,-q[0].y),.36,.22,"s#6a685f")
		if p[0].y>226.2:
			span(Vector3(p[1].x+.33,p[2]-.095,-p[1].y),Vector3(q[1].x+.33,q[2]-.095,-q[1].y),.68,.22,"s#838077")
	for part: Array in [[226.0,231.2,22.43],[231.0,239.4,22.49],[239.2,246.3,22.78]]:
		var a := at_line(WEST_WALL,part[0])
		var c := at_line(WEST_WALL,part[1])
		var d := at_line(EAST,part[1])
		var e := at_line(EAST,part[0])
		prism([Vector2(a.x-.1,part[0]),Vector2(e.x+.1,part[0]),Vector2(d.x+.1,part[1]),Vector2(c.x-.1,part[1])],21.2,part[2],"s#6b6860")
	prism([Vector2(305.9,223.9),Vector2(307.6,223.9),Vector2(308.0,226.2),Vector2(305.2,226.2)],21.2,22.43,"s#6b6860")
	grate(Vector3(305.98,road_y(227.4)+.040,-227.4),Vector2(-.227,.974),Vector2(.40,.52))
	for item: Array in [[305.15,230.6],[303.95,238.2],[303.6,241.4],[308.6,219.4]]:
		gear.put("manhole_plain",Transform3D(Basis(Vector3.UP,.3),Vector3(item[0],road_y(item[1])+.034,-item[1])))

# 동쪽 골목 어귀. 타일 끝에서 비탈로 내려가는 시멘트 바닥
func fork_floor() -> void:
	var ring := PackedVector2Array([Vector2(307.3,223.7),Vector2(308.95,223.30),Vector2(318.4,225.60),Vector2(318.3,226.75),Vector2(313.2,226.1),Vector2(311.4,226.7),Vector2(308.3,226.35),Vector2(307.2,226.5)])
	var blotch := FastNoiseLite.new()
	blotch.seed = 37
	blotch.frequency = .8
	const CELL := .25
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 46:
		for iy in 15:
			var from := Vector2(307.1+ix*CELL,223.4+iy*CELL)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([from,from+Vector2(CELL,0),from+Vector2(CELL,CELL),from+Vector2(0,CELL)]),ring):
				var index := Geometry2D.triangulate_polygon(part)
				for k in range(0,index.size(),3):
					var tri := [part[index[k]],part[index[k+1]],part[index[k+2]]]
					if ((tri[1]-tri[0]) as Vector2).cross(tri[2]-tri[0])>0.:
						tri.reverse()
					for p: Vector2 in tri:
						var v := .54+.12*blotch.get_noise_2d(p.x*2.,p.y*2.)+.07*blotch.get_noise_2d(p.x*9.,p.y*9.)
						tool.set_color(Color(v,v*.99,v*.95))
						tool.set_uv(p)
						tool.set_normal(Vector3.UP)
						tool.set_tangent(Plane(1,0,0,1))
						tool.add_vertex(Vector3(p.x,fork_y(p)+.030,-p.y))
	var node := MeshInstance3D.new()
	node.name = "GateForkFloor"
	node.mesh = tool.commit()
	node.material_override = cement_skin(1.7)
	add_child(node)

func fork_y(p: Vector2) -> float:
	# 어귀는 타일 끝에 맞추고, 그 뒤로는 다져진 옆 골목의 비탈을 따른다.
	const AT_X := [308.5,312.2,313.,313.8,315.2,318.5]
	const AT_Y := [22.27,21.69,21.64,21.60,21.57,21.53]
	var y: float = AT_Y[0]-(p.x-308.5)*.157
	for i in 5:
		if p.x>=AT_X[i]:
			y = lerpf(AT_Y[i],AT_Y[i+1],minf(1.,(p.x-AT_X[i])/(AT_X[i+1]-AT_X[i])))
	y -= (p.y-226.)*.042*(1.-smoothstep(311.5,313.5,p.x))
	return lerpf(22.54,y,smoothstep(307.4,308.2,p.x))

func wall_weeds() -> void:
	var foot := []
	var head := []
	for p: Vector2 in WEST_WALL:
		foot.append(Vector3(p.x+.27,road_y(p.y),-p.y))
		head.append(Vector3(p.x+.03,crest_y(p.y),-p.y))
	StoneFace.weeds(self,foot,head,1.,26,146)
	# 물길에 붙어 자란 풀
	var luck := RandomNumberGenerator.new()
	luck.seed = 40
	for i in 90:
		var north := luck.randf_range(225.6,243.6)
		if sin(north*2.1)+sin(north*.83)<.1:
			continue
		var p := at_line(WEST_WALL,north)
		for k in 4:
			sprig(Vector3(p.x+luck.randf_range(.24,.36),road_y(north)+luck.randf_range(.02,.12),-north+luck.randf_range(-.07,.07)),Vector3(luck.randf_range(.3,1.),luck.randf_range(.4,1.),luck.randf_range(-.6,.6)),luck.randf_range(-.8,.8),luck.randf_range(.09,.17),LEAF_TINTS[(i+k)%4])
	finish_sprigs("GateWeeds")
