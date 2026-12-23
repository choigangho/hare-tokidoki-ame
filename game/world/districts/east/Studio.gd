class_name HareStudio extends "res://world/buildings/Shop.gd"
## 사진관의 진열창과 셔터는 그대로 두고 4장과 6장의 소품을 교체한다.
var exhibits := Node3D.new()
var boarded := Node3D.new()
var pane_material := ShaderMaterial.new()
var is_boarded := false

func build(house: Dictionary,wood: Texture2D,grain: Texture2D) -> void:
	timber = wood
	pane_material.shader = preload("res://shaders/StudioPane.gdshader")
	pane_material.set_shader_parameter("grain",grain)
	var a: Array = house.poly[1]
	var b: Array = house.poly[0]
	position = Vector3(a[0],house.z+0.15,-float(a[1]))
	var front := Vector3(b[0],position.y,-float(b[1]))-position
	var axis := front.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	var center := front.length()/2
	letter("柳 瀬 写 真 館",Vector3(center,7.91,0.099),0.84,INK)
	letter("Y A N A S E    P H O T O    S T U D I O",Vector3(center,7.20,0.096),0.212,INK)
	for side: float in [-1,1]:
		letter("写\n真",Vector3(front.length()-0.4+side*0.077,4.4,0.45),0.435,"7b4537",side*PI/2)
	# 기존 차양 앞의 빛바랜 천과 아래 접힌 봉제선
	for i in range(37):
		var x := 0.08+(i+0.5)*0.229
		var shade: String = ["6b8076","6f847a","788b80","72867b"][i%4]
		piece(Vector3(x,2.296,0.848),Vector3(0.229,0.176,0.035),shade)
		piece(Vector3(x,2.229,0.87),Vector3(0.229,0.016,0.012),"c1b899")
		if i%5==0:
			piece(Vector3(x-0.11,2.296,0.868),Vector3(0.009,0.176,0.006),"53685f")
	letter("柳 瀬 写 真 館",Vector3(1.3,2.323,0.875),0.103,PAPER)
	# N311 뒤쪽에서 보이는 어두운 이층 창과 빛바랜 판벽을 사진관 외벽에 반영한다.
	for j in 18:
		piece(Vector3(center,3.09+.181*j,.08),Vector3(7.92,.177,.087),"79574a" if j%4 else "694c40")
	for x: float in [1.91,4.25,6.59]:
		piece(Vector3(x,4.97,.147),Vector3(2.11,1.73,.129),"433735")
		for pane in 3:
			piece(Vector3(x+(pane-1)*.664,4.97,.226),Vector3(.611,1.56,.039),"49515a" if pane else "545a61")
			piece(Vector3(x+(pane-1)*.664,5.42,.255),Vector3(.64,.042,.028),"352d2c")
		piece(Vector3(x,4.1,.245),Vector3(2.22,.083,.34),"53423b")
	piece(Vector3(center,5.98,.308),Vector3(8.15,.124,.731),"584b41",Basis(Vector3.RIGHT,.15))
	door()
	display()
	finish_parts()
	add_child(exhibits)
	add_child(boarded)
	var first := get_child_count()
	exhibition()
	finish_parts()
	move_parts(first,exhibits)
	first = get_child_count()
	closure()
	finish_parts()
	move_parts(first,boarded)
	set_year(2026)

func move_parts(first: int,group: Node3D) -> void:
	for item: Node in get_children().slice(first):
		item.reparent(group,false)

func set_year(year: int) -> void:
	is_boarded = year>=2036
	exhibits.visible = not is_boarded
	boarded.visible = is_boarded
	touch_glass(false)

func touch_glass(active: bool) -> void:
	pane_material.set_shader_parameter("touched",active and not is_boarded)

func closure() -> void:
	for j in 5:
		var board := MeshInstance3D.new()
		var panel := BoxMesh.new()
		panel.size = Vector3(.763,1.428,.048)
		panel.material = joinery(["886e50","796146","8a7256","7e674d","856c51"][j])
		board.mesh = panel
		board.position = Vector3(2.94+j*.768,1.4,.303)
		add_child(board)
		for x: float in [-.324,.324]:
			for y: float in [.747,2.03]:
				piece(Vector3(board.position.x+x,y,.33),Vector3(.017,.017,.006),"4f4539")
	# 비에 불어 아래가 뜯겨 나간 종이. 오른쪽 귀퉁이는 유리에서 말려 나온다.
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 65:
		var t := j/64.
		var x := 1.354+.452*t
		var y := 1.19+.073*t+.019*sin(t*12.)+.006*sin(t*82.)+.004*cos(t*173.)
		sheet.set_normal(Vector3(0,-.11,1).normalized())
		sheet.set_color(Color("bbae91"))
		sheet.add_vertex(Vector3(x,y,.167+.04*pow(t,8.)))
		sheet.set_normal(Vector3.BACK)
		sheet.set_color(Color("ddd4bd"))
		sheet.add_vertex(Vector3(x,1.66,.165))
	var paper := StandardMaterial3D.new()
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.vertex_color_use_as_albedo = true
	paper.vertex_color_is_srgb = true
	sheet.set_material(paper)
	var notice := MeshInstance3D.new()
	notice.mesh = sheet.commit()
	add_child(notice)
	for x: float in [1.404,1.76]:
		piece(Vector3(x,1.656,.171),Vector3(.06,.076,.006),"b9ab86")
	letter("売 物 件",Vector3(1.58,1.52,.18),.078,"974a37")
	letter("お問い合わせ",Vector3(1.58,1.41,.18),.038,INK)


func door() -> void:
	for x: float in [0.36,2.24]:
		piece(Vector3(x,1.11,0.134),Vector3(0.067,2.22,0.08),"645e51")
	piece(Vector3(1.3,2.204,0.165),Vector3(2.02,0.194,0.217),"8d8776")
	for i in range(18):
		var y := 2.093-i*0.058
		piece(Vector3(1.3,y,0.123),Vector3(1.83,0.059,0.035),"a49f8a")
		piece(Vector3(1.3,y-0.024,0.143),Vector3(1.83,0.009,0.012),"6b685b")
	piece(Vector3(1.3,1.05,0.131),Vector3(1.85,0.065,0.054),"514f44")
	piece(Vector3(0.93,1.53,0.157),Vector3(0.46,0.255,0.01),PAPER)
	for x: float in [0.77,1.09]:
		piece(Vector3(x,1.65,0.166),Vector3(0.067,0.054,0.004),"cabe90")
	letter("休 業 中",Vector3(0.93,1.57,0.166),0.064,INK)
	letter("しばらくお休みします",Vector3(0.93,1.51,0.166),0.031,INK)

	letter("柳瀬写真館",Vector3(0.93,1.454,0.166),0.025,INK)

func display() -> void:
	# 유리 뒤 얕은 진열함. 기존 불투명 유리가 있는 벽에서 앞으로 36 cm까지.
	piece(Vector3(4.475,1.4,0.117),Vector3(3.92,1.52,0.022),"403932")
	piece(Vector3(4.475,0.661,0.232),Vector3(3.94,0.044,0.33),"664638")
	piece(Vector3(4.475,2.136,0.232),Vector3(3.94,0.055,0.33),"625447")
	for x: float in [2.54,6.41]:
		piece(Vector3(x,1.397,0.24),Vector3(0.046,1.5,0.32),"776551")
	for x: float in [2.54,3.833,5.117,6.41]:
		piece(Vector3(x,1.397,0.385),Vector3(0.038,1.50,0.04),"948a76")
	for y: float in [0.69,2.108]:
		piece(Vector3(4.475,y,0.386),Vector3(3.93,0.038,0.041),"a29279")
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(3.86,1.41)
	pane.material = pane_material
	glass.mesh = pane
	glass.position = Vector3(4.475,1.4,0.376)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

func exhibition() -> void:
	for i in range(3):
		var x := 3.19+i*1.285
		piece(Vector3(x,0.77,0.235),Vector3(0.70,0.17,0.28),"594133")
		piece(Vector3(x,0.859,0.236),Vector3(0.75,0.023,0.295),"9a7954")
	prop("wedding_frame_easel",Vector3(4.475,0.871,0.331),0.91)
	prop("camera_old",Vector3(3.19,0.871,0.26),1.13)
	for i in range(3):
		piece(Vector3(5.76,0.89+i*0.043,0.237),Vector3(0.37,0.04,0.21),["844f38","746958","47594f"][i],Basis(Vector3.UP,i*0.073))
	piece(Vector3(4.475,1.802,0.141),Vector3(3.44,0.014,0.012),"a98c58")
	letter("記念写真　　　七五三　　　御婚礼",Vector3(4.475,1.92,0.148),0.107,PAPER)
	hang_print("ferry",3.19,-.024,.59)
	hang_print("hillside",5.76,.038,.34)

# 마을 안에서 찍은 두 풍경. 신랑 신부의 사진 양옆에 철사와 황동 집게로 걸어 둔다.
func hang_print(key: String,x: float,roll: float,fade: float) -> void:
	var axes := Basis(Vector3.BACK,roll)
	var center := Vector3(x,1.459,.176)
	var card := MeshInstance3D.new()
	card.name = key
	var quad := QuadMesh.new()
	quad.size = Vector2(.884,.56)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/StudioPrint.gdshader")
	mat.set_shader_parameter("print_image",photograph(key))
	mat.set_shader_parameter("fading",fade)
	quad.material = mat
	card.mesh = quad
	card.transform = Transform3D(axes,center)
	add_child(card)
	piece(center-Vector3.BACK*.007,Vector3(.881,.558,.012),"b2a383",axes)
	for s: float in [-1.,1.]:
		var clip := center+axes*Vector3(s*.311,.261,.009)
		piece(clip,Vector3(.037,.048,.014),"9e783e",axes)
		piece(clip+Vector3.BACK*.008,Vector3(.028,.021,.006),"c8b37e",axes)
		span(clip+Vector3.UP*.019,Vector3(clip.x,1.804,.141),.006,.007,"a98c58")

func photograph(key: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://prints/"+key+".jpg"))
	if image==null or image.is_empty():
		push_error("[town] 사진관 인화지 읽기 실패 "+key)
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func fix_easel(node: MeshInstance3D) -> void:
	super.fix_easel(node)
	for i in node.mesh.get_surface_count():
		var surface := node.mesh.surface_get_material(i)
		if surface.resource_name=="P_photo_wedding":
			var paper := StandardMaterial3D.new()
			paper.albedo_texture = photograph("wedding")
			paper.roughness = .57
			node.set_surface_override_material(i,paper)
			node.name = "WeddingFrame"
