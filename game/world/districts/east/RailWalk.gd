extends "res://world/buildings/Structure.gd"
## 큰길 선로 쪽 보도(N193·N186·N182·N184). 건널목 서쪽과 동쪽 두 토막이다. 블록 연석, 아스팔트, 울타리 밑 콘크리트 판 띠, 울타리 뒤의 마른 풀.
## t는 x=294.82에서 동쪽으로 잰 거리, d는 선로 쪽 거리다. 높이는 tools/world/rail_side.py와 같은 식을 쓴다.
const ORIGIN := Vector2(294.82,114.11)
const AXIS := Vector2(.90165,.43246)
const FROM := -14.45
const TO := 15.9
const LEVEL_T := [-24.,-12.,-6.,0.,3.,6.,9.,12.,15.,18.,21.,27.,33.,39.,45.,51.,57.,63.,66.]
const LEVEL_Y := [3.84,3.95,4.01,4.06,4.075,4.10,4.14,4.17,4.185,4.20,4.223,4.273,4.33,4.382,4.442,4.491,4.541,4.581,4.60]
# 건널목 동쪽 토막. 울타리는 연석에서 REACH만큼 떨어져 선다(N184·N187).
const EAST := Vector2(19.05,64.6)
const REACH := 2.45
const RAISE := .10
# 건널목 포장의 서쪽 끝과 동쪽 끝
const RAMP := Vector2(16.05,18.95)
const FLARE := .9
const BAND := .92
var grain: Texture2D
var kerb := PackedVector2Array()
var fence := PackedVector2Array()
var feet := PackedVector3Array()

static func frame(at: Vector2) -> Vector2:
	var q := at-ORIGIN
	return Vector2(q.dot(AXIS),q.dot(Vector2(-AXIS.y,AXIS.x)))

static func top(t: float) -> float:
	var y: float = LEVEL_Y[-1]
	for i in range(1,LEVEL_T.size()):
		if t<LEVEL_T[i]:
			y = lerpf(LEVEL_Y[i-1],LEVEL_Y[i],clampf((t-LEVEL_T[i-1])/(LEVEL_T[i]-LEVEL_T[i-1]),0.,1.))
			break
	return y+RAISE*(smoothstep(FROM,FROM+2.,t)*(1.-smoothstep(TO-2.,TO,t))+smoothstep(EAST.x,EAST.x+2.,t)*(1.-smoothstep(EAST.y-2.,EAST.y,t)))

func spot(t: float,d: float,lift := 0.) -> Vector3:
	var p := ORIGIN+AXIS*t+Vector2(-AXIS.y,AXIS.x)*d
	return Vector3(p.x,top(t)+lift,-p.y)

static func reach(line: PackedVector2Array,t: float) -> float:
	for i in range(1,line.size()):
		if t<=line[i].x or i==line.size()-1:
			return lerpf(line[i-1].y,line[i].y,clampf((t-line[i-1].x)/(line[i].x-line[i-1].x),0.,1.))
	return 0.

func build(avenue: HareAvenue,east: HareAvenue,posts: PackedVector3Array,texture: Texture2D) -> void:
	grain = texture
	for i in range(98,117):
		var p := avenue.lane(i,2)+avenue.sides[i]*.10
		kerb.append(frame(Vector2(p.x,-p.z)))
	for i in range(1,68):
		var p: Vector3 = east.point_at(i,east.north(i,2)+.10)
		kerb.append(frame(Vector2(p.x,-p.z)))
	for p in posts:
		fence.append(frame(Vector2(p.x,-p.z)))
	if fence.size()<4 or fence[0].x>fence[-1].x:
		push_error("[town] 선로 울타리 자료 확인")
		return
	surface(FROM,TO)
	ramps()
	east_side()
	finish_parts()
	weeds(-22.,13.4,1050,193)
	weeds(20.6,EAST.y-1.,1250,184)

func surface(first: float,last: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var count := ceili((last-first)/.5)
	for i in count:
		var row := []
		for t: float in [first+i*.5,minf(last,first+(i+1)*.5)]:
			var back := reach(fence,t)
			row.append([t,reach(kerb,t),back])
		var cell := [[row[0][0],row[0][1],row[0][2]],[row[1][0],row[1][1],row[1][2]],[row[1][0],row[1][2],row[1][2]],[row[0][0],row[0][2],row[0][2]]]
		for k: int in [0,2,1,0,3,2]:
			var c: Array = cell[k]
			tool.set_uv(Vector2(c[0],c[2]-c[1]))
			tool.add_vertex(spot(c[0],c[1],.006))
	var node := MeshInstance3D.new()
	node.name = "RailWalkTop" if first<0. else "RailWalkEast"
	node.mesh = tool.commit()
	node.material_override = pavement()
	add_child(node)
	# 울타리 뒤 흙. 자갈 도상 밑까지 이어진다.
	for i in count:
		var t := minf(last,first+(i+1)*.5)
		var from := first+i*.5
		span(spot(from,reach(fence,from)+.52,.04),spot(t,reach(fence,t)+.52,.04),1.04,.18,["57492f","51452f","5d4f35"][i%3])

# 건널목으로 오르는 경사의 높이. 양옆은 90 cm에 걸쳐 보도로 내려온다. tools/world/rail_side.py와 같은 식이다.
func slope_at(t: float,d: float) -> Vector3:
	var side := 1.-smoothstep(0.,1.,maxf(RAMP.x-t,t-RAMP.y)/FLARE)
	var rise := clampf((d-6.2)/1.7,0.,1.)*side
	var p := spot(t,d,.014)
	# 걷는 높이 4.578보다 2 cm 높여 밑의 밝은 포장을 덮는다.
	p.y = lerpf(p.y,4.60+.07*clampf(d-8.2,0.,1.),rise)
	return p

# 연석에서 건널목 포장까지 한 장으로 오르는 콘크리트. 포장 양옆의 빈 자리도 함께 메운다.
func ramps() -> void:
	var slope := SurfaceTool.new()
	slope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := PackedFloat32Array()
	for i in 7:
		across.append(lerpf(RAMP.x-FLARE,RAMP.x,i/6.))
	across.append((RAMP.x+RAMP.y)*.5)
	for i in 7:
		across.append(lerpf(RAMP.y,RAMP.y+FLARE,i/6.))
	var deep := PackedFloat32Array([5.99,6.2,6.63,7.05,7.48,7.9,8.2,8.7,9.2,9.92])
	for i in across.size()-1:
		var middle := across[i]>=RAMP.x-.01 and across[i+1]<=RAMP.y+.01
		for k in deep.size()-1:
			# 9.2 m 안쪽의 가운데는 건널목 디딤판이다.
			if middle and deep[k]>=9.19:
				continue
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
				var t := across[i+c.x]
				var d := deep[k+c.y]
				slope.set_uv(Vector2(t,d))
				slope.set_smooth_group(0)
				slope.add_vertex(slope_at(t,d))
	slope.index()
	slope.generate_normals()
	var wedge := MeshInstance3D.new()
	wedge.name = "CrossingRamp"
	wedge.mesh = slope.commit()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 reach;
varying vec2 at;
void vertex() { at = UV; }
void fragment() {
	float grit = texture(grain,at*.86).r;
	float scuff = texture(grain,at*.283).r;
	float wear = texture(grain,at*vec2(.107,.151)).r;
	// 연석 쪽은 보도의 아스팔트가 그대로 지나가고 그 안쪽만 오래된 콘크리트다(N186).
	vec3 road = vec3(.046,.048,.051)*(.62+1.05*grit+.9*scuff)*mix(.86,1.12,smoothstep(.12,.3,wear));
	vec3 slab = vec3(.079,.079,.078)*(.80+.22*grit+.42*scuff);
	// 물이 고였다 마른 얼룩과 바퀴가 닿는 두 줄
	slab *= mix(.72,1.05,smoothstep(.10,.30,wear+.12*(scuff-.2)));
	slab *= 1.-.16*(smoothstep(.45,.1,abs(at.x-16.8))+smoothstep(.45,.1,abs(at.x-18.2)));
	// 양옆과 울타리 밑에 쌓인 흙
	float rim = min(at.x-reach.x,reach.y-at.x)+.3*(scuff-.2);
	slab = mix(slab,vec3(.066,.061,.049)*(.8+.6*grit),.65*(1.-smoothstep(.0,.5,rim))*smoothstep(7.1,7.9,at.y));
	float px = max(fwidth(at.x),fwidth(at.y));
	float edge = 1.-smoothstep(-.01-px,.01+px,at.y-6.98-.05*(scuff-.2));
	// 이어 친 줄과 가로로 간 금
	float seam = 1.-smoothstep(.006,.012+px,abs(at.y-7.9+.05*(wear-.2)));
	slab *= 1.-.5*seam;
	vec3 base = mix(slab,road,edge);
	base *= 1.-.4*(1.-smoothstep(.0,.025+px,abs(at.y-6.98)));
	ALBEDO = base;
	EMISSION = base*.45*edge;
	SPECULAR = mix(.35,.18,edge);
	ROUGHNESS = .92;
}"""
	var cement := ShaderMaterial.new()
	cement.shader = shader
	cement.set_shader_parameter("grain",grain)
	cement.set_shader_parameter("reach",Vector4(RAMP.x-FLARE,RAMP.y+FLARE,0.,0.))
	wedge.material_override = cement
	add_child(wedge)

# 건널목 동쪽. 갈색 강관 울타리, 회색 기기함 둘, 건널목 옆 신호기
func east_side() -> void:
	var line := PackedVector3Array()
	var t := EAST.x+.9
	while t<EAST.y:
		fence.append(Vector2(t,reach(kerb,t)+REACH))
		line.append(spot(t,reach(kerb,t)+REACH,.10))
		t += 1.98
	surface(EAST.x,EAST.y-.2)
	var pipes := HareTracks.new()
	pipes.name = "EastFence"
	add_child(pipes)
	pipes.pipe_fence(line)
	pipes.finish_parts()
	for i in line.size()-1:
		for k in 6:
			feet.append(line[i].lerp(line[i+1],k/6.))
	var turn := Basis(Vector3(AXIS.x,0,-AXIS.y),Vector3.UP,Vector3(AXIS.y,0,AXIS.x))
	for at: float in [23.3,34.6]:
		var foot := spot(at,reach(fence,at)+.78,.30)
		if at>30.:
			# 동쪽 것은 사람 키만 한 흰 상자다(N173·N181).
			piece(foot+Vector3.UP*.10,Vector3(1.35,.36,.80),"8a857a",turn)
			piece(foot+Vector3.UP*1.16,Vector3(1.18,1.80,.62),"d3d6d2",turn)
			piece(foot+Vector3.UP*2.08,Vector3(1.26,.06,.70),"b9bdb9",turn)
			piece(foot+Vector3.UP*1.16+turn.z*.315,Vector3(.02,1.66,.012),"8f9490",turn)
			for x: float in [-.52,.52]:
				piece(foot+Vector3.UP*1.3+turn*Vector3(x,0,.32),Vector3(.04,.16,.03),"5a5e5c",turn)
			continue
		piece(foot+Vector3.UP*.10,Vector3(.92,.30,.62),"8a857a",turn)
		piece(foot+Vector3.UP*.80,Vector3(.78,1.12,.48),"b9bdb9",turn)
		piece(foot+Vector3.UP*1.385,Vector3(.86,.05,.56),"a5a9a5",turn)
		piece(foot+Vector3.UP*.82+turn.z*.246,Vector3(.70,1.0,.012),"c6cac5",turn)
		piece(foot+Vector3.UP*.86+turn*Vector3(.27,0,.258),Vector3(.03,.14,.02),"5a5e5c",turn)
	# 네 등짜리 철도 신호기와 뒤의 콘크리트 전봇대. 동쪽을 보고 위에서 둘째 붉은 등만 켜져 있다(N182).
	var mast := spot(21.0,reach(fence,21.)+.62,.2)
	piece(mast+Vector3.UP*2.5,Vector3(.10,5.0,.10),"7d817d")
	piece(mast+Vector3.UP*4.72+turn.x*.10,Vector3(.10,1.42,.36),"1d2021",turn)
	piece(mast+Vector3.UP*5.52+turn.x*.10,Vector3(.05,.22,.26),"83888a",turn)
	var eyes := {}
	var along := atan2(-AXIS.y,-AXIS.x)
	for k in 4:
		var eye := mast+Vector3.UP*(5.22-k*.335)+turn.x*.16
		var round := Basis(Vector3.UP,PI-along)*Basis(Vector3.BACK,PI*.5)
		for ring: Array in [[.155,.05,0.,"26292a"],[.115,.03,.02,"c8281f" if k==1 else "2b2c2a"]]:
			if not eyes.has(ring[3]):
				eyes[ring[3]] = []
			eyes[ring[3]].append(Transform3D(round*Basis.from_scale(Vector3(ring[0],ring[1],ring[0])),eye+turn.x*ring[2]))
		# 등 위쪽 반을 덮는 둥근 챙
		for h in 7:
			var a := PI*(h+.5)/7.
			piece(eye+turn.x*.14+turn.z*cos(a)*.15+Vector3.UP*sin(a)*.15,Vector3(.24,.012,.072),"1d1f20",turn*Basis(Vector3.RIGHT,PI*.5-a))
	finish_tubes(eyes,18)
	for k in 12:
		piece(mast-turn.x*.16+Vector3.UP*(.6+k*.36),Vector3(.28,.02,.02),"7d817d",turn)
	barriers(turn)
	warning_boards(turn)
	var masts := {}
	tube(masts,spot(20.2,reach(fence,20.2)+.75,4.0),.13,8.0,"8f8b80")
	finish_tubes(masts,14)

# 차단기 받침 둘. 여기서 오르내리는 차단봉과 붉은 경보등은 열차에 맞춰 Railway.gd가 움직인다.
func barriers(turn: Basis) -> void:
	for foot: Vector3 in gate_feet():
		piece(foot+Vector3.UP*.45,Vector3(.42,.95,.40),"2f3130",turn)
		for k in 4:
			piece(foot+Vector3.UP*(.12+k*.22)+turn.z*.205,Vector3(.42,.11,.01),"d8a928",turn)
		feet.append(foot)

# 건널목 서쪽 울타리에 묶은 주황색 경고판과 뒷면이 보이는 흰 판(N186)
func warning_boards(turn: Basis) -> void:
	var gothic := FontFile.new()
	if gothic.load_dynamic_font(ProjectSettings.globalize_path("res://assets/fonts/PretendardJP-Medium.otf").simplify_path())!=OK:
		push_error("[town] 건널목 경고판 글꼴 누락")
	var face := spot(14.55,reach(fence,14.55)-.07,.86)
	piece(face,Vector3(.62,.74,.02),"b8691f",turn)
	for y: float in [-.36,.36]:
		piece(face+turn*Vector3(0,y,.012),Vector3(.62,.02,.006),"3a3026",turn)
	for row: Array in [["危険",.17,.26],["線路内",-.06,.13],["立入禁止",-.22,.13]]:
		var text := Label3D.new()
		text.text = row[0]
		text.font = gothic
		text.font_size = 96
		text.pixel_size = row[2]/96.
		text.modulate = Color("2d241c")
		text.outline_size = 0
		text.shaded = true
		text.double_sided = false
		text.transform = Transform3D(turn,face+turn*Vector3(0,row[1],.014))
		add_child(text)
	piece(spot(13.3,reach(fence,13.3)-.06,.80),Vector3(.52,.50,.015),"c9ccc8",turn)

# 차단기 받침의 바닥. 서남쪽과 동북쪽 모서리다.
static func gate_feet() -> Array[Vector3]:
	var rows: Array[Vector3] = []
	for item: Vector3 in [Vector3(15.55,8.95,.28),Vector3(19.75,18.55,.55)]:
		var p := ORIGIN+AXIS*item.x+Vector2(-AXIS.y,AXIS.x)*item.y
		rows.append(Vector3(p.x,top(item.x)+item.z,-p.y))
	return rows

func pavement() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float band;
varying vec2 at;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { at = UV; }
void fragment() {
	float grit = texture(grain,at*.86).r;
	float scuff = texture(grain,at*.283).r;
	float wear = texture(grain,at*vec2(.107,.151)).r;
	float px = max(fwidth(at.x),fwidth(at.y));
	vec3 road = vec3(.046,.048,.051)*(.62+1.05*grit+.9*scuff);
	road *= mix(.86,1.12,smoothstep(.12,.3,wear));
	// 울타리 밑의 콘크리트 판. 줄마다 어긋나게 놓이고 색이 조금씩 다르다.
	vec2 size = vec2(.60,.305);
	vec2 p = at/size;
	p.x += .5*mod(floor(p.y),2.);
	vec2 f = fract(p)*size;
	vec2 e = min(f,size-f);
	float seam = (1.-smoothstep(.004,.006+px,min(e.x,e.y)))*(1.-smoothstep(.03,.10,px));
	vec3 slab = vec3(.112,.109,.102)*(.70+.22*hash(floor(p))+.75*grit+.55*scuff);
	slab *= mix(1.,.42,seam);
	// 울타리 밑에 쌓인 흙과 이끼
	float dirt = 1.-smoothstep(.02,.30,at.y+.35*(scuff-.2));
	slab = mix(slab,vec3(.105,.088,.062)*(.7+1.3*grit),dirt*.85);
	float edge = smoothstep(band-.004-px,band+.004+px,at.y);
	vec3 base = mix(slab,road,edge);
	base *= 1.-.45*(1.-smoothstep(.0,.02+px,abs(at.y-band)))*(1.-smoothstep(.03,.10,px));
	ALBEDO = base;
	EMISSION = base*.45*edge;
	SPECULAR = mix(.5,.18,edge);
	ROUGHNESS = .9;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("band",BAND)
	return mat

# 울타리와 자갈 사이에 무릎에서 허리까지 자란 풀. 가을 사진처럼 마른 이삭을 섞는다.
func weeds(first: float,last: float,amount: int,key: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	# Understory는 만들 때마다 앞의 잎을 품고 있어 종류마다 새로 만든다.
	var plants := preload("res://world/nature/Understory.gd")
	var meshes: Array[Mesh] = [plants.new().dry_weed(),plants.new().foxtail(),plants.new().build(false,false)]
	# 넓은 잎이 화초처럼 선명하지 않게 누렇고 어둡게 바랜다.
	var fresh := meshes[2] as ArrayMesh
	var parts := fresh.surface_get_arrays(0)
	var tones: PackedColorArray = parts[Mesh.ARRAY_COLOR]
	for i in tones.size():
		tones[i] = tones[i]*Color(.74,.56,.34)
	parts[Mesh.ARRAY_COLOR] = tones
	var faded := ArrayMesh.new()
	faded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	faded.surface_set_material(0,fresh.surface_get_material(0))
	meshes[2] = faded
	var spots: Array = [[],[],[]]
	for i in amount:
		var t := rng.randf_range(first,last)
		var patch := sin(t*.9)+.6*sin(t*2.3+1.)
		if patch<rng.randf_range(-1.7,.5):
			continue
		var out := .16+.52*rng.randf()
		var kind := 0 if rng.randf()<.60 else (1 if rng.randf()<.40 else 2)
		# 무더기 가운데가 높고 끝은 발목까지 낮아진다.
		var size: float = rng.randf_range(.8,1.4)*[1.72,1.45,1.6][kind]*(.76+.30*clampf(patch+.6,0.,1.9))
		var p := spot(t,reach(fence,t)+out,.14)
		(spots[kind] as Array).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),p))
	for kind in 3:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[kind]
		batch.instance_count = spots[kind].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,spots[kind][i])
		var node := MultiMeshInstance3D.new()
		node.name = "RailWeeds%d_%d"%[key,kind]
		node.multimesh = batch
		node.visibility_range_end = 90.
		add_child(node)
