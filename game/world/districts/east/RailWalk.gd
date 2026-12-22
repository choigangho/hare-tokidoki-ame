extends "res://world/buildings/Structure.gd"
## 큰길 선로 쪽 보도(N193·N186). 블록 연석, 아스팔트, 울타리 밑 콘크리트 판 띠, 울타리 뒤의 마른 풀.
## t는 x=294.82에서 동쪽으로 잰 거리, d는 선로 쪽 거리다. 높이는 tools/world/rail_side.py와 같은 식을 쓴다.
const ORIGIN := Vector2(294.82,114.11)
const AXIS := Vector2(.90165,.43246)
const FROM := -14.45
const TO := 15.9
const LEVEL_T := [-24.,-12.,-6.,0.,3.,6.,9.,12.,15.,18.]
const LEVEL_Y := [3.84,3.95,4.01,4.06,4.075,4.10,4.14,4.17,4.185,4.20]
const RAISE := .10
# 건널목 포장의 서쪽 끝과 동쪽 끝
const RAMP := Vector2(16.05,18.95)
const BAND := .92
var grain: Texture2D
var kerb := PackedVector2Array()
var fence := PackedVector2Array()

static func frame(at: Vector2) -> Vector2:
	var q := at-ORIGIN
	return Vector2(q.dot(AXIS),q.dot(Vector2(-AXIS.y,AXIS.x)))

static func top(t: float) -> float:
	var y: float = LEVEL_Y[-1]
	for i in range(1,LEVEL_T.size()):
		if t<LEVEL_T[i]:
			y = lerpf(LEVEL_Y[i-1],LEVEL_Y[i],clampf((t-LEVEL_T[i-1])/(LEVEL_T[i]-LEVEL_T[i-1]),0.,1.))
			break
	return y+RAISE*smoothstep(FROM,FROM+2.,t)*(1.-smoothstep(TO-2.,TO,t))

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
	for i in range(1,20):
		var p: Vector3 = east.point_at(i,east.north(i,2)+.10)
		kerb.append(frame(Vector2(p.x,-p.z)))
	for p in posts:
		fence.append(frame(Vector2(p.x,-p.z)))
	if fence.size()<4 or fence[0].x>fence[-1].x:
		push_error("[town] 선로 울타리 자료 확인")
		return
	surface()
	finish_parts()
	weeds()

func surface() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var count := ceili((TO-FROM)/.5)
	for i in count:
		var row := []
		for t: float in [FROM+i*.5,minf(TO,FROM+(i+1)*.5)]:
			var back := reach(fence,t)
			row.append([t,reach(kerb,t),back])
		var cell := [[row[0][0],row[0][1],row[0][2]],[row[1][0],row[1][1],row[1][2]],[row[1][0],row[1][2],row[1][2]],[row[0][0],row[0][2],row[0][2]]]
		for k: int in [0,2,1,0,3,2]:
			var c: Array = cell[k]
			tool.set_uv(Vector2(c[0],c[2]-c[1]))
			tool.add_vertex(spot(c[0],c[1],.006))
	var node := MeshInstance3D.new()
	node.name = "RailWalkTop"
	node.mesh = tool.commit()
	node.material_override = pavement()
	add_child(node)
	# 울타리 뒤 흙. 자갈 도상 밑까지 이어진다.
	for i in count:
		var t := minf(TO,FROM+(i+1)*.5)
		var from := FROM+i*.5
		span(spot(from,reach(fence,from)+.52,.04),spot(t,reach(fence,t)+.52,.04),1.04,.18,["57492f","51452f","5d4f35"][i%3])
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
func weeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 193
	var under := preload("res://world/nature/Understory.gd").new()
	var meshes: Array[Mesh] = [under.foxtail(),under.meadow(),preload("res://world/buildings/Border.gd").new().build(false,false)]
	var spots: Array = [[],[],[]]
	for i in 620:
		var t := rng.randf_range(-22.,13.4)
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
		node.name = "RailWeeds%d"%kind
		node.multimesh = batch
		node.visibility_range_end = 90.
		add_child(node)
