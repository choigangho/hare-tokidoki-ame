extends "res://world/buildings/Structure.gd"
## 교정 아래와 서쪽 산길의 급커브. 거울의 시야는 처음 접근할 때 한 번만 그린다.
const ORANGE := "e66821"
const FOV := 148.
var eye: Camera3D
var lens: MeshInstance3D

func cylinder(at: Vector3,r: float,h: float,tint: String,disc:=false) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 40 if disc else 12
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.material = part_material(tint)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	if disc:
		node.rotation.x = PI/2
	add_child(node)

func build(player: Camera3D,base: Vector3,angle: float,wall := false,bare := false) -> void:
	eye = player
	position = base
	rotation.y = angle
	if wall:
		# 옹벽에 붙는 판은 수직을 유지하고 거울만 아래 차도 쪽으로 숙인다.
		var plate := Basis(Vector3.UP,-angle)
		piece(plate*Vector3(0,2.52,-.114),Vector3(.212,.554,.079),"60645e",plate)
		for y: float in [2.30,2.74]:
			for x: float in [-.074,.074]:
				cylinder(plate*Vector3(x,y,-.06),.016,.033,"b6b7ae",true)
		cylinder(Vector3(0,2.52,0),.045,.56,ORANGE)
		for y: float in [2.37,2.67]:
			piece(Vector3(0,y,-.056),Vector3(.07,.058,.115),"726e61")
	elif not bare:
		cylinder(Vector3(0,-.64,0),.175,1.72,"a39e91")
		cylinder(Vector3(0,1.47,0),.047,2.78,ORANGE)
		for y: float in [.85,1.04,1.23]:
			cylinder(Vector3(0,y,0),.049,.088,"fff2c6")
	for y: float in [2.37,2.67]:
		cylinder(Vector3(0,y,0),.055,.046,"726e61")
		piece(Vector3(0,y,.109),Vector3(.056,.055,.23),"726e61")
	finish_parts()
	build_lens(.233 if wall else 0.)

func build_lens(tilt_angle: float) -> void:
	var first := get_child_count()
	cylinder(Vector3(0,2.52,.226),.419,.084,ORANGE,true)
	cylinder(Vector3(0,2.52,.271),.392,.025,"333a3b",true)
	for i in range(-9,10):
		var turn := Basis(Vector3.BACK,i*.112)
		piece(Vector3(0,2.52,.29)+turn*Vector3.UP*.412,Vector3(.048,.014,.176),ORANGE,turn)
	finish_parts()
	lens = MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(.766,.766)
	lens.mesh = face
	lens.position = Vector3(0,2.52,.286)
	lens.visible = false
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lens)
	if tilt_angle>0.:
		var pivot := Vector3(0,2.52,.18)
		var pitch := Basis(Vector3.RIGHT,tilt_angle)
		var tilt := Transform3D(pitch,pivot-pitch*pivot)
		for i in range(first,get_child_count()):
			var part := get_child(i) as Node3D
			part.transform = tilt*part.transform

func _process(_delta: float) -> void:
	if eye.global_position.distance_squared_to(global_position)>36.*36.:
		return
	set_process(false)
	var capture := SubViewport.new()
	capture.size = Vector2i(512,512)
	capture.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(capture)
	var view := Camera3D.new()
	capture.add_child(view)
	view.environment = eye.environment
	view.fov = FOV
	view.far = 110
	view.global_transform = Transform3D(lens.global_basis.orthonormalized()*Basis(Vector3.UP,PI),lens.global_position+lens.global_basis.z.normalized()*.14)
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var silver := ShaderMaterial.new()
	silver.shader = preload("res://shaders/BendSilver.gdshader")
	silver.set_shader_parameter("street",capture.get_texture())
	silver.set_shader_parameter("scale_uv",.5/tan(deg_to_rad(FOV)*.5))
	lens.material_override = silver
	lens.visible = true
