class_name HareTownLight extends Node
## 마을 길 둘레에서 벽과 바닥에 튕긴 빛. 미리 셈해 둔 조각(generated/light)을 그래픽카드에 올려 두고,
## 걷는 사람 둘레의 입체 그림 한 벌을 지금 날씨와 시각의 빛깔로 섞는다. 마감 셰이더(Daylight.gdshaderinc)가 이 그림을 읽는다.
## 하늘빛과 시각마다의 해를 따로 구워 두어 날씨와 시각이 바뀌어도 다시 굽지 않는다. 굽기는 tools/light/town.py 가 한다.
## 상점가 안은 더 촘촘한 HareBounce 가 맡는다. Forward+ 에서만 쓴다.
# 해의 자리를 구워 둔 시각. 사이는 섞는다. 바꾸면 다시 굽는다.
const SUNS: Array[float] = [8.,10.,12.,14.,16.,17.6]
# 한 조각은 8 m, 칸은 1 m. 칸마다 바이트 21개(town.py 의 pack 과 짝)
const BRICK := 8
const PLANES := 21
# 조각이 놓일 수 있는 넓이(조각 수)와 그 구석(m)
const CORNER := Vector3i(-64,-16,-400)
const GRID := Vector3i(72,20,72)
# 걷는 사람 둘레에 두는 그림의 칸 수. 이만큼 움직이면 새로 섞는다.
const WINDOW := Vector3i(128,48,128)
const STEP := 8
const FOLDER := "res://generated/light/"
const MIX := """#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 4) in;
layout(set = 0, binding = 0, std430) readonly buffer Bricks { uint bricks[]; };
layout(set = 0, binding = 1, std430) readonly buffer Places { int places[]; };
layout(set = 0, binding = 2, rgba16f) uniform writeonly image3D light;
layout(set = 0, binding = 3, rgba8) uniform writeonly image3D lean;
layout(push_constant) uniform Now { ivec4 corner; vec4 sky; vec4 sun; vec4 share_a; vec4 share_b; } now;
const ivec3 GRID = ivec3(72,20,72);
float plane(int base,int k) {
	int at = base+k*512;
	return float((bricks[at>>2]>>((at&3)*8))&255u);
}
vec3 way(float code) {
	vec2 q = vec2(mod(code,16.),floor(code/16.))/7.5-1.;
	vec3 v = vec3(q.x,1.-abs(q.x)-abs(q.y),q.y);
	if (v.y<0.) v.xz = (1.-abs(v.zx))*vec2(v.x<0. ? -1. : 1.,v.z<0. ? -1. : 1.);
	return normalize(v);
}
vec3 tint(float r,float g) {
	return vec3(r,g,255.-r-g)/85.;
}
void main() {
	ivec3 at = ivec3(gl_GlobalInvocationID);
	ivec3 cell = at+now.corner.xyz;
	ivec3 brick = cell>>3;
	int id = -1;
	if (all(greaterThanEqual(brick,ivec3(0))) && all(lessThan(brick,GRID))) id = places[(brick.z*GRID.y+brick.y)*GRID.x+brick.x];
	if (id<0) {
		imageStore(light,at,vec4(0.));
		imageStore(lean,at,vec4(.5));
		return;
	}
	ivec3 part = cell&7;
	int base = id*%d+(part.z*8+part.y)*8+part.x;
	float open = plane(base,0)/255.;
	open = open*open*1.2;
	// 눈은 그늘에 익으므로 하늘이 조금만 보이는 곳도 셈한 것보다 밝게 본다.
	float lit = mix(now.share_b.z,1.05,pow(min(open/.72,1.),now.share_b.w))*smoothstep(0.,.01,open);
	vec3 sum = now.sky.rgb*tint(plane(base,1),plane(base,2))*lit;
	float total = dot(sum,vec3(1.));
	vec3 lead = (vec3(plane(base,3),plane(base,4),plane(base,5))-128.)/127.*total;
	vec3 warm = now.sun.rgb*tint(plane(base,7),plane(base,8));
	float shares[6] = float[6](now.share_a.x,now.share_a.y,now.share_a.z,now.share_a.w,now.share_b.x,now.share_b.y);
	for (int i=0;i<6;i++) {
		if (shares[i]<=0.) continue;
		float own = plane(base,9+i)/255.;
		vec3 back = warm*own*own*.6*shares[i];
		sum += back;
		lead += way(plane(base,15+i))*.5*dot(back,vec3(1.));
		total += dot(back,vec3(1.));
	}
	// 그림의 둘레로 갈수록 하늘빛 지도에 자리를 내준다.
	vec3 rim = min(vec3(at)+.5,vec3(imageSize(light))-vec3(at)-.5);
	float trust = plane(base,6)/255.*smoothstep(0.,10.,min(rim.x,rim.z))*smoothstep(0.,4.,rim.y);
	imageStore(light,at,vec4(sum*trust,trust));
	imageStore(lean,at,vec4(clamp(lead/max(total,1e-5),-1.,1.)*.5+.5,0.));
}
""" % (PLANES*512)
## 하늘이 거의 안 보이는 곳을 얼마까지 밝게 볼지, 그 굽이, 해가 튕긴 몫에 곱하는 값
var lift := .16
var bend := 1.
var sun_gain := 2.
const NIGHT := .65
var on := true
var town: Node3D
var made := false
var bricks := 0
var light := Texture3DRD.new()
var lean := Texture3DRD.new()
var rd: RenderingDevice
var kernel: RID
var pipe: RID
var bound: RID
var store: RID
var index: RID
var pictures: Array[RID] = []
var corner := Vector3i(99999,0,0)
var colours := PackedFloat32Array()

func build(target: Node3D) -> bool:
	town = target
	rd = RenderingServer.get_rendering_device()
	if not rd or not DirAccess.dir_exists_absolute(FOLDER):
		return false
	var places := PackedInt32Array()
	places.resize(GRID.x*GRID.y*GRID.z)
	places.fill(-1)
	var body := PackedByteArray()
	for name in DirAccess.get_files_at(FOLDER):
		if not name.ends_with(".bin"):
			continue
		var raw := FileAccess.get_file_as_bytes(FOLDER.path_join(name))
		# 조각 수, 조각마다 자리 셋, 그리고 칸의 값
		var count := raw.decode_u32(0)
		var data := raw.slice(4).decompress(count*(6+PLANES*512),FileAccess.COMPRESSION_ZSTD)
		if data.size()!=count*(6+PLANES*512):
			push_error("[light] 튕긴 빛 조각의 크기가 다름 "+name)
			continue
		for i in count:
			var x := data.decode_u16(i*6)
			var y := data.decode_u16(i*6+2)
			var z := data.decode_u16(i*6+4)
			places[(z*GRID.y+y)*GRID.x+x] = bricks+i
		body.append_array(data.slice(count*6))
		bricks += count
	if not bricks:
		return false
	RenderingServer.call_on_render_thread(prepare.bind(body,places.to_byte_array()))
	made = true
	return true

func prepare(body: PackedByteArray,places: PackedByteArray) -> void:
	var source := RDShaderSource.new()
	source.source_compute = MIX
	var code := rd.shader_compile_spirv_from_source(source)
	if code.compile_error_compute!="":
		push_error("[light] "+code.compile_error_compute)
		return
	kernel = rd.shader_create_from_spirv(code)
	pipe = rd.compute_pipeline_create(kernel)
	store = rd.storage_buffer_create(body.size(),body)
	index = rd.storage_buffer_create(places.size(),places)
	var uniforms: Array[RDUniform] = []
	for pair: Array in [[0,store],[1,index]]:
		uniforms.append(tie(pair[0],RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,pair[1]))
	for i in 2:
		var shape := RDTextureFormat.new()
		shape.texture_type = RenderingDevice.TEXTURE_TYPE_3D
		shape.format = [RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM][i]
		shape.width = WINDOW.x
		shape.height = WINDOW.y
		shape.depth = WINDOW.z
		shape.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
		var picture := rd.texture_create(shape,RDTextureView.new())
		rd.texture_clear(picture,Color(.5,.5,.5,.5) if i else Color(0,0,0,0),0,1,0,1)
		pictures.append(picture)
		uniforms.append(tie(2+i,RenderingDevice.UNIFORM_TYPE_IMAGE,picture))
	bound = rd.uniform_set_create(uniforms,kernel,0)
	light.texture_rd_rid = pictures[0]
	lean.texture_rd_rid = pictures[1]

func tie(slot: int,kind: int,what: RID) -> RDUniform:
	var one := RDUniform.new()
	one.binding = slot
	one.uniform_type = kind
	one.add_id(what)
	return one

## 마감을 입은 재질에 그림을 건다. 켜고 끌 때도 부른다.
func wear() -> void:
	if not made:
		return
	for mat: ShaderMaterial in town.fresh_look.finish.coated:
		mat.set_shader_parameter("tl_light",light)
		mat.set_shader_parameter("tl_lean",lean)
		mat.set_shader_parameter("tl_on",1. if on else 0.)

static func share(i: int,hour: float) -> float:
	var at := clampf(hour,SUNS[0],SUNS[-1])
	if i>0 and at<=SUNS[i]:
		return maxf(0.,inverse_lerp(SUNS[i-1],SUNS[i],at))
	return maxf(0.,1.-inverse_lerp(SUNS[i],SUNS[i+1],at)) if i<SUNS.size()-1 else 1.

## 하늘(world/weather/Sky.gd)이 섞은 값을 받는다.
func follow(s: Dictionary) -> void:
	if not made:
		return
	var sky: Color = (s.sky as Color).srgb_to_linear()*s.sky_power
	# 해가 낮아 볕이 붉어지면 그늘에는 푸른 하늘빛이 남는다.
	var low := clampf((.75-s.sun.b/maxf(s.sun.r,.01))*2.,0.,1.) if s.moon<.5 else 0.
	sky *= Color.WHITE.lerp(Color(.90,.98,1.14),low)
	sky = sky.lerp(Color.WHITE*sky.get_luminance(),.6*s.moon)*lerpf(1.,NIGHT,s.moon)
	var sun: Color = (s.sun as Color).srgb_to_linear()*(s.power*sun_gain if s.moon<.5 else 0.)
	# 시각을 정하지 않은 하늘은 그 하늘의 해가 뜬 자리에 가장 가까운 시각을 쓴다.
	var hour: float = town.sky.hour if town.sky.hour>=0. else {4:17.6,8:9.}.get(town.sky.index,13.)
	var next := PackedFloat32Array([sky.r,sky.g,sky.b,0.,sun.r,sun.g,sun.b,0.])
	for i in SUNS.size():
		next.append(share(i,hour))
	# 달밤에는 눈이 어둠에 익어 처마 밑도 겨우 읽힌다. 엔진의 하늘에서 오던 몫까지 여기서 채운다.
	next.append_array([lerpf(lift,.6,s.moon),bend])
	if next!=colours:
		colours = next
		blend()

## 걷는 사람을 따라 그림을 옮긴다.
func move(eye: Vector3) -> void:
	if not made or colours.is_empty():
		return
	# 경계에서 서성여도 되풀이해 섞지 않게 조금 넘어선 뒤에 옮긴다.
	var off := (eye-Vector3(corner+WINDOW/2)).abs()
	if off[off.max_axis_index()]>STEP*.75:
		corner = Vector3i((eye/STEP).round())*STEP-WINDOW/2
		blend()

func blend() -> void:
	if corner.x==99999:
		return
	RenderingServer.global_shader_parameter_set("wx_light_at",Vector4(corner.x,corner.y,corner.z,0))
	var from := corner-CORNER
	var push := PackedInt32Array([from.x,from.y,from.z,0]).to_byte_array()
	push.append_array(colours.to_byte_array())
	RenderingServer.call_on_render_thread(dispatch.bind(push))

func dispatch(push: PackedByteArray) -> void:
	if not bound.is_valid():
		return
	var list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(list,pipe)
	rd.compute_list_bind_uniform_set(list,bound,0)
	rd.compute_list_set_push_constant(list,push,push.size())
	rd.compute_list_dispatch(list,WINDOW.x/8,WINDOW.y/8,WINDOW.z/4)
	rd.compute_list_end()

func _exit_tree() -> void:
	if not made:
		return
	light.texture_rd_rid = RID()
	lean.texture_rd_rid = RID()
	RenderingServer.call_on_render_thread(release)

func release() -> void:
	for thing: RID in [bound,pipe,kernel,store,index]+pictures:
		if thing.is_valid():
			rd.free_rid(thing)
	pictures.clear()
