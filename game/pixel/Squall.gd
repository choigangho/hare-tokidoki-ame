class_name PixelSquall extends Node3D
## 바람에 휘고 몰아치는 도트 비. 거리 하나에 하나 세우고 장마다 tick() 을 부른다. 그리는 셈은 rain.gdshader.
## 켤 때 위에서 한 번 내려다본 높이 지도(tops)를 만든다. 방울은 그 지도로 비스듬히 거슬러 올라가 지붕에 막히는지 보고,
## 땅뿐 아니라 지붕·담·간판·동상 위에서도 튄다. 처마 물이 떨어질 자리도 이 지도의 턱에서 찾는다.
## 쓰기: var rain := PixelSquall.new(); 무대.add_child(rain); rain.survey(땅의 네모, 늘 마른 네모들); rain.pour(설정)
const CELL := .1            # 지도 한 칸(m)
const TOP := 26.            # 지도가 보는 가장 높은 데(m)
const LAMPS := 14
var land := Rect2()         # 지도가 덮는 땅(x, z)
var tops: ImageTexture
var lips: ImageTexture
var lip_count := 0
var mats: Array[ShaderMaterial] = []
var caps: Array = []        # 우산에 튀는 물
var worn: Array = []        # 그 우산들
var shared: Array = []
var wind := Vector4(.25,.97,3.4,.8)      # 불어 가는 쪽(x, z), 평균 빠르기(m/s), 돌풍의 폭. 빗줄기와 우산이 함께 쓴다

# 높이 지도를 찍는다. shut: 유리 지붕처럼 비치지만 비는 막는 데 [Rect2(x,z), 높이]
func survey(land_in: Rect2,shut: Array) -> void:
	land = land_in
	var size_ := Vector2i(land.size/CELL)
	var view := SubViewport.new()
	view.size = size_
	view.use_hdr_2d = true
	view.world_3d = get_viewport().find_world_3d()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = land.size.y
	cam.near = .05
	cam.far = TOP+4.
	cam.cull_mask = 3|(1<<19)
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = plain
	cam.attributes = CameraAttributesPractical.new()
	cam.transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(land.get_center().x,TOP,land.get_center().y))
	view.add_child(cam)
	cam.force_update_transform()      # 이번 장에 바로 쓰이게
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	sheet.mesh = quad
	sheet.layers = 1<<19
	sheet.custom_aabb = AABB(Vector3(-200,-200,-200),Vector3(400,400,400))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var code := Shader.new()
	code.code = "shader_type spatial; render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled; uniform sampler2D deep : hint_depth_texture, filter_nearest; void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); } void fragment() { vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(deep, SCREEN_UV).r, 1.); ALBEDO = vec3(clamp((%f + v.z / v.w) / %f, 0., 1.)); ALPHA = 1.; }"%[TOP,TOP]
	var paint := ShaderMaterial.new()
	paint.shader = code
	sheet.material_override = paint
	view.add_child(sheet)
	for i in 3: RenderingServer.force_draw(false)
	var img := view.get_texture().get_image()
	view.queue_free()
	img.convert(Image.FORMAT_RF)
	var raw := img.get_data().to_float32_array()
	for i in raw.size(): raw[i] *= TOP
	for k: Array in shut:
		var box: Rect2 = k[0]
		for y in range(maxi(int((box.position.y-land.position.y)/CELL),0),mini(int((box.end.y-land.position.y)/CELL),size_.y)):
			for x in range(maxi(int((box.position.x-land.position.x)/CELL),0),mini(int((box.end.x-land.position.x)/CELL),size_.x)):
				raw[y*size_.x+x] = maxf(raw[y*size_.x+x],k[1])
	tops = ImageTexture.create_from_image(Image.create_from_data(size_.x,size_.y,false,Image.FORMAT_RF,raw.to_byte_array()))
	edges(raw,size_)

# 물이 모여 떨어지는 턱: 바깥으로 1.3 m 넘게 꺼지고, 안쪽이 그보다 높거나 같은 데
func edges(raw: PackedFloat32Array,size_: Vector2i) -> void:
	var found: Array[Color] = []
	for y in range(4,size_.y-4):
		for x in range(4,size_.x-4):
			var i := y*size_.x+x
			var h := raw[i]
			if h<1.9 or h>9.5: continue
			for way: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var step_ := way.y*size_.x+way.x
				if raw[i+step_]<h-1.3 and raw[i-step_]>h-.05 and raw[i-step_*3]>h-.05 and raw[i-step_*3]<h+1.2:
					var out := land.position+(Vector2(x,y)+Vector2(.5,.5)+Vector2(way)*.62)*CELL
					found.append(Color(out.x,h-.04,out.y,raw[i+step_*2]))
					break
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in range(found.size()-1,0,-1):
		var j := dice.randi_range(0,i)
		var hold := found[i]
		found[i] = found[j]
		found[j] = hold
	lip_count = mini(found.size(),2048)
	var img := Image.create(maxi(lip_count,1),1,false,Image.FORMAT_RGBAF)
	for i in lip_count: img.set_pixel(i,0,found[i])
	lips = ImageTexture.create_from_image(img)

# x 에서 z 를 훑어 처음 만나는 높은 지붕의 끝
func brink(x: float,from: float,to: float) -> Vector3:
	var img := tops.get_image()
	var z := from
	while absf(z-to)>CELL*.5:
		var c := Vector2i((Vector2(x,z)-land.position)/CELL)
		if Rect2i(Vector2i.ZERO,img.get_size()).has_point(c) and img.get_pixelv(c).r>4.: return Vector3(x,img.get_pixelv(c).r,z-signf(to-from)*.04)
		z += signf(to-from)*CELL*.5
	return Vector3.ZERO

# set_in: lamps [[자리, 색, 세기, 닿는 거리]…], focus·blur 렌즈, gain 밝기, wind Vector4(부는 쪽 x, z, 평균 m/s, 돌풍 폭 0~1), caps 우산 노드들
func pour(set_in: Dictionary) -> void:
	clear()
	wind = set_in.get("wind",wind)
	var at := PackedVector4Array()
	var tone := PackedVector4Array()
	for k: Array in set_in.get("lamps",[]).slice(0,LAMPS):
		var c: Color = Color(k[1]).srgb_to_linear()*float(k[2])*.42
		at.append(Vector4(k[0].x,k[0].y,k[0].z,k[3]))
		tone.append(Vector4(c.r,c.g,c.b,0.))
	var jobs := [[1,56000,self],[2,56000,self],[3,lip_count*4,self],[5,90,self]]
	var spouts := PackedVector4Array()
	for k: Array in set_in.get("spouts",[]):      # [x, 어디서부터 어디까지 z 를 훑을지, 물의 양]
		var lip := brink(k[0],k[1],k[2])
		if lip.y>1. and spouts.size()<8: spouts.append(Vector4(lip.x,lip.y-.05,lip.z,k[3]))
	if spouts: jobs.append([6,spouts.size()*340,self])
	var gap := Vector4.ZERO
	if "gap" in set_in:      # 지붕 옆으로 트인 골목 [서쪽 x, 동쪽 x, z 를 훑을 처음과 끝]
		var g: Array = set_in.gap
		var lip := brink(g[1]-.6,g[2],g[3])
		if lip.y>1.: gap = Vector4(g[0],g[1],lip.z,lip.y)
	for node: Node3D in set_in.get("caps",[]): jobs.append([4,4096,node])
	shared = [["lamp_at",at],["lamp_tone",tone],["lamps",at.size()],["tops",tops],["land",Vector4(land.position.x,land.position.y,land.size.x,land.size.y)],["lips",lips],["lip_count",lip_count],["spouts",spouts],["spout_count",spouts.size()],["gap",gap],["mouth",set_in.get("mouth",Vector4.ZERO)],["focus",set_in.get("focus",8.)],["blur",set_in.get("blur",.05)],["gain",set_in.get("gain",1.)],["wind",wind]]
	for job: Array in jobs:
		if job[1]>0: lay(job[0],job[1],job[2])

# 우산 하나에 튀고 흐르고 떨어지는 물을 입힌다(Brolly.gd 의 우산 노드). 비가 내리는 동안 언제든 부른다
func wear(node: Node3D) -> void:
	if node not in worn and not shared.is_empty(): lay(4,4096,node)

# 빚은 덩어리(동상)의 겉에서 튀고, 턱과 소매 끝에서 떨어지는 물. 겉면의 점을 골라 그림 두 장에 적어 준다
func soak(node: MeshInstance3D,count := 30000) -> void:
	if shared.is_empty(): return
	var all := node.mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = all[Mesh.ARRAY_NORMAL]
	var at := Image.create(64,64,false,Image.FORMAT_RGBAF)
	var way := Image.create(64,64,false,Image.FORMAT_RGBAF)
	var edge := []
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var turn := node.global_basis.inverse().transposed()
	var n := 0
	for i in 60000:
		var k := dice.randi_range(0,spots.size()-1)
		var p := node.global_transform*spots[k]
		var v := (turn*ways[k]).normalized()
		if n<4096 and v.y>-.35 and (p.y>1.55 or i%3==0):      # 얼굴과 어깨에 더 많이
			at.set_pixel(n%64,n/64,Color(p.x,p.y,p.z))
			way.set_pixel(n%64,n/64,Color(v.x,v.y,v.z))
			n += 1
		elif v.y<-.86 and edge.size()<64 and not edge.any(func(q: Vector3) -> bool: return q.distance_to(p)<.05): edge.append(p)
	var ends := Image.create(64,1,false,Image.FORMAT_RGBAF)
	for i in edge.size(): ends.set_pixel(i,0,Color(edge[i].x,edge[i].y,edge[i].z))
	lay(7,count,self)
	for pair: Array in [["hide_at",ImageTexture.create_from_image(at)],["hide_way",ImageTexture.create_from_image(way)],["edge_at",ImageTexture.create_from_image(ends)],["hides",maxi(n,1)],["edges_",maxi(edge.size(),1)]]: mats[-1].set_shader_parameter(pair[0],pair[1])

func lay(kind: int,count: int,where: Node3D) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = QuadMesh.new()
	many.instance_count = count
	for i in count: many.set_instance_transform(i,Transform3D.IDENTITY)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/rain.gdshader")
	mat.render_priority = 1
	mat.set_shader_parameter("kind",kind)
	for pair: Array in shared: mat.set_shader_parameter(pair[0],pair[1])
	node.material_override = mat
	node.layers = 4
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200,-30,-200),Vector3(400,80,400)) if kind!=4 else AABB(Vector3(-2,-3,-2),Vector3(4,5,4))
	where.add_child(node)
	mats.append(mat)
	if kind==4:
		caps.append(node)
		worn.append(where)

func clear() -> void:
	mats.clear()
	for node in caps: if is_instance_valid(node): node.queue_free()
	caps.clear()
	worn.clear()
	shared.clear()
	for node in get_children(): node.queue_free()

# now: 초. shades: 펴 든 우산 한가운데 자리(여덟까지).
func tick(now: float,shades: Array = []) -> void:
	var at := PackedVector4Array()
	for p: Vector3 in shades.slice(0,8): at.append(Vector4(p.x,p.y,p.z,0.))
	for i in range(caps.size()-1,-1,-1):      # 떠난 사람의 우산
		if not is_instance_valid(caps[i]):
			caps.remove_at(i)
			worn.remove_at(i)
	for node in caps:      # 걸으면 떨어진 물이 뒤로 처진다
		var p: Vector3 = node.global_position
		var was: Array = node.get_meta("was",[now,p,Vector3.ZERO])
		if now>was[0]+.001:
			var v: Vector3 = (p-was[1])/(now-was[0])
			was = [now,p,was[2].lerp(Vector3(v.x,0,v.z),.35) if v.length()<4. else Vector3.ZERO]
		node.set_meta("was",was)
		node.material_override.set_shader_parameter("carry",was[2])
		node.material_override.set_shader_parameter("open_",node.get_parent().get_meta("open",1.))
	for mat in mats:
		mat.set_shader_parameter("now",now)
		mat.set_shader_parameter("shades",at)
		mat.set_shader_parameter("shade_count",at.size())

# 지금 부는 바람(m/s). rain.gdshader 의 gust() 와 같은 식
func gust(t: float) -> float: return wind.z*(1.+wind.w*(.62*sin(t*1.15+.4)+.38*sin(t*2.7+1.9)))

# 우산을 비가 날아오는 쪽으로 기울인다. 사람은 돌풍을 조금 늦게 따라가므로 지난 0.8초의 바람을 고루 본다. much: 0~1
func lean(t: float,much := 1.) -> Basis:
	var blow := 0.
	for i in 6: blow += gust(t-.1-i*.14)/6.
	var tip := clampf(atan2(blow,7.6)*.68,deg_to_rad(9.),deg_to_rad(22.))*much
	return Basis(Vector3.UP.cross(Vector3(-wind.x,0,-wind.y)).normalized(),tip)
