extends SceneTree
## Godot --path game --script res://tests/CheckCloud.gd
## 흰 사각 구름 한 장을 놓고 시점을 옮겨도 같은 지점만 그늘지는지 검사한다.

class Field extends "res://world/Alley.gd":
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("[town] 구름 투영 검사에는 그래픽 화면이 필요합니다")
		quit(1)
		return
	var field := Field.new()
	root.add_child(field)
	field.add_child(field.camera)
	field.add_child(field.sunlight)
	field.sunlight.rotation_degrees = Vector3(-49,28,0)
	var mask := Image.create(1024,1024,false,Image.FORMAT_L8)
	mask.fill(Color.BLACK)
	mask.fill_rect(Rect2i(468,468,88,88),Color.WHITE)
	mask.generate_mipmaps()
	field.add_contact_shade(ImageTexture.create_from_image(mask))
	var mat := field.camera.get_child(0).material_override as ShaderMaterial
	var sun := field.sunlight.global_basis.z
	var center := Vector3(185,0,-68)
	var shade_at := center+sun*(365./(.12+sun.y))
	mat.set_shader_parameter("cloud_origin",Vector2(.5,.5)-Vector2(shade_at.x,shade_at.z)/1536.)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = PlaneMesh.new()
	floor_node.scale = Vector3.ONE*1200.
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(.75,.75,.75)
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_node.material_override = surface
	field.add_child(floor_node)
	var count := 0
	var failed := false
	for offset: Vector3 in [Vector3(0,240,10),Vector3(83,235,-42),Vector3(-108,189,30)]:
		field.camera.position=center+offset
		field.camera.look_at(center+offset*.55-Vector3.UP*120.)
		for i in 6:
			await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		for d: Vector3 in [Vector3.ZERO,Vector3(0,0,97),Vector3(0,0,-97),Vector3(99,0,0),Vector3(-99,0,0)]:
			var screen := Vector2i(field.camera.unproject_position(center+d))
			if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(screen):
				continue
			var value := image.get_pixelv(screen).r
			count += 1
			if (d==Vector3.ZERO)!=(value<.70):
				push_error("[town] 구름 그늘 위치 오류 %s / %s" % [offset,d])
				failed = true
	if count!=15:
		push_error("[town] 구름 검사 지점 화면 이탈")
		failed = true
	if not failed:
		print("[town] 구름 그늘 시점 세 곳과 바닥 15지점 투영 통과")
	quit(1 if failed else 0)
