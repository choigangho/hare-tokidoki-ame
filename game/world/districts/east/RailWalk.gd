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
	weeds(-22.,13.4,620,193)
	weeds(20.6,EAST.y-1.,700,184)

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

func ramps() -> void:
	# 연석에서 경사까지의 콘크리트 바닥
	for i in 7:
		var t := lerpf(TO-.38,EAST.x+.38,i/7.)
		var next := lerpf(TO-.38,EAST.x+.38,(i+.99)/7.)
		var m := (spot(t,7.13,0.)+spot(next,7.13,0.))*.5
		m.y = 4.158
		piece(m,Vector3(next-t,.16,2.26),["837d71","7b766b","888275"][i%3],Basis(Vector3(AXIS.x,0,-AXIS.y),Vector3.UP,Vector3(AXIS.y,0,AXIS.x)))
	# 건널목 포장으로 오르는 완만한 콘크리트 경사
	var slope := SurfaceTool.new()
	slope.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := [spot(RAMP.x-.12,6.2,.012),spot(RAMP.y+.12,6.2,.012)]
	var high := [spot(RAMP.x,7.9,0.),spot(RAMP.y,7.9,0.)]
	for p in 2:
		high[p].y = 4.578
	var base := [spot(RAMP.x-.12,7.9,.0),spot(RAMP.y+.12,7.9,.0)]
	for tri: Array in [[low[0],high[0],low[1]],[low[1],high[0],high[1]],[low[0],base[0],high[0]],[low[1],high[1],base[1]]]:
		slope.set_normal((tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()*-1.)
		for q: Vector3 in [tri[0],tri[2],tri[1]]:
			slope.add_vertex(q)
	var wedge := MeshInstance3D.new()
	wedge.name = "CrossingRamp"
	wedge.mesh = slope.commit()
	var cement := StandardMaterial3D.new()
	cement.albedo_texture = grain
	cement.albedo_color = Color(1.35,1.24,1.07)
	cement.uv1_triplanar = true
	cement.uv1_world_triplanar = true
	cement.uv1_scale = Vector3.ONE*.8
	cement.roughness = .92
	cement.cull_mode = BaseMaterial3D.CULL_DISABLED
	wedge.material_override = cement
	add_child(wedge)
	# 건널목 포장의 서쪽 옆면
	span(spot(TO+.08,7.1,-.26),spot(TO+.08,9.95,.20),.22,.5,"8a857a")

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
	# 건널목 포장의 동쪽 옆면
	span(spot(RAMP.y+.14,7.1,-.26),spot(RAMP.y+.14,9.95,.20),.22,.5,"8a857a")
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
	# 세 등짜리 철도 신호기와 뒤의 콘크리트 전봇대
	var mast := spot(21.0,reach(fence,21.)+.62,.2)
	piece(mast+Vector3.UP*2.5,Vector3(.10,5.0,.10),"7d817d")
	piece(mast+Vector3.UP*4.75-turn.x*.05,Vector3(.16,1.25,.42),"26292a",turn)
	for k in 3:
		piece(mast+Vector3.UP*(4.36+k*.38)-turn.x*.15,Vector3(.05,.24,.24),["8e2f28","8a6a2a","2c5a48"][k],turn)
		piece(mast+Vector3.UP*(4.50+k*.38)-turn.x*.24,Vector3(.24,.02,.28),"1d1f20",turn)
	for k in 12:
		piece(mast+turn.x*.16+Vector3.UP*(.6+k*.36),Vector3(.28,.02,.02),"7d817d",turn)
	warning_lights(turn)
	var masts := {}
	tube(masts,spot(20.2,reach(fence,20.2)+.75,4.0),.13,8.0,"8f8b80")
	finish_tubes(masts,14)

# 건널목 경보등과 들어 올린 차단봉. 차단봉은 늘 올라가 있어 길을 막지 않는다.
func warning_lights(turn: Basis) -> void:
	var tubes := {}
	for item: Array in [[Vector3(307.93,4.55,-130.72),1.],[Vector3(301.55,4.95,-139.35),-1.]]:
		var foot: Vector3 = item[0]
		var look := turn*Basis(Vector3.UP,0. if item[1]>0. else PI)
		piece(foot+Vector3.UP*1.95+look.z*.16,Vector3(1.02,.07,.07),"2a2c2d",look)
		for x: float in [-.36,.36]:
			var lamp := foot+Vector3.UP*1.95+look*Vector3(x,0,.20)
			piece(lamp,Vector3(.36,.36,.06),"1e2021",look)
			for part: Array in [[.115,.09,"a8322a"],[.075,.105,"d2574a"]]:
				if not tubes.has(part[2]):
					tubes[part[2]] = []
				tubes[part[2]].append(Transform3D(look*Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(part[0],part[1],part[0])),lamp+look.z*.02))
			piece(lamp+Vector3.UP*.17+look.z*.10,Vector3(.30,.02,.20),"1e2021",look)
	for foot: Vector3 in [spot(15.55,8.95,.28),spot(19.75,18.55,.55)]:
		piece(foot+Vector3.UP*.45,Vector3(.42,.95,.40),"2f3130",turn)
		for k in 4:
			piece(foot+Vector3.UP*(.12+k*.22)+turn.z*.205,Vector3(.42,.11,.01),"d8a928",turn)
		for k in 12:
			var h := 1.0+k*.38
			if not tubes.has("d8a928"):
				tubes["d8a928"] = []
				tubes["262828"] = []
			tubes["262828" if k%2 else "d8a928"].append(Transform3D(Basis.from_scale(Vector3(.036,.38,.036)),foot+Vector3.UP*h+turn.x*.16))
		piece(foot+Vector3.UP*2.9+turn.x*.16,Vector3(.05,.62,.30),"c44a38",turn)
		feet.append(foot)
	finish_tubes(tubes,14)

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
	vec3 road = vec3(.092,.090,.088)*(.62+1.05*grit+.9*scuff);
	road *= mix(.86,1.12,smoothstep(.12,.3,wear));
	// 울타리 밑의 콘크리트 판. 줄마다 어긋나게 놓이고 색이 조금씩 다르다.
	vec2 size = vec2(.60,.305);
	vec2 p = at/size;
	p.x += .5*mod(floor(p.y),2.);
	vec2 f = fract(p)*size;
	vec2 e = min(f,size-f);
	float seam = (1.-smoothstep(.004,.006+px,min(e.x,e.y)))*(1.-smoothstep(.03,.10,px));
	vec3 slab = vec3(.150,.143,.129)*(.70+.22*hash(floor(p))+.75*grit+.55*scuff);
	slab *= mix(1.,.42,seam);
	// 울타리 밑에 쌓인 흙과 이끼
	float dirt = 1.-smoothstep(.02,.30,at.y+.35*(scuff-.2));
	slab = mix(slab,vec3(.105,.088,.062)*(.7+1.3*grit),dirt*.85);
	float edge = smoothstep(band-.004-px,band+.004+px,at.y);
	vec3 base = mix(slab,road,edge);
	base *= 1.-.45*(1.-smoothstep(.0,.02+px,abs(at.y-band)))*(1.-smoothstep(.03,.10,px));
	ALBEDO = base;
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
	var under := preload("res://world/nature/Understory.gd").new()
	var meshes: Array[Mesh] = [under.foxtail(),under.meadow(),preload("res://world/buildings/Border.gd").new().build(false,false)]
	var spots: Array = [[],[],[]]
	for i in amount:
		var t := rng.randf_range(first,last)
		var patch := sin(t*.9)+.6*sin(t*2.3+1.)
		if patch<rng.randf_range(-1.9,.1):
			continue
		var out := .16+.52*rng.randf()
		var kind := 0 if rng.randf()<.42 else (1 if rng.randf()<.45 else 2)
		var size: float = rng.randf_range(.9,1.6)*[1.25,1.2,1.15][kind]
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
