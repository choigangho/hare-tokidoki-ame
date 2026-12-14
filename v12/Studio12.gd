class_name Studio12 extends "res://Structure12.gd"
## 2026년 사진관. 기존 C1 문과 진열창 위에 닫힌 가게의 흔적을 더한다.
const PAPER := "e6dec2"
const INK := "413735"
var typeface := FontFile.new()

func build(house: Dictionary) -> void:
	var a: Array = house.poly[1]
	var b: Array = house.poly[0]
	position = Vector3(a[0],house.z+0.15,-float(a[1]))
	var front := Vector3(b[0],position.y,-float(b[1]))-position
	var axis := front.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var path := ProjectSettings.globalize_path("res://../game10/ui/fonts/ShipporiMincho-Regular-JIS.ttf").simplify_path()
	if typeface.load_dynamic_font(path)!=OK:
		push_error("[town12] 사진관 글꼴을 읽지 못함")
	var center := front.length()/2
	letter("朝 霧 写 真 館",Vector3(center,7.91,0.099),0.84,INK)
	letter("A S A G I R I    P H O T O    S T U D I O",Vector3(center,7.20,0.096),0.212,INK)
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
	letter("朝 霧 写 真 館",Vector3(1.3,2.323,0.875),0.103,PAPER)
	door()
	display()
	finish_parts()

func letter(words: String,at: Vector3,metres: float,tint: String,angle:=0.0) -> void:
	var label := Label3D.new()
	label.font = typeface
	label.font_size = 100
	label.pixel_size = metres/100
	label.text = words
	label.position = at
	label.rotation.y = angle
	label.outline_size = 0
	label.modulate = Color(tint)
	label.double_sided = false
	label.shaded = true
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end = 85
	add_child(label)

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
	letter("閉店のお知らせ",Vector3(0.93,1.57,0.166),0.047,INK)
	letter("長い間、ありがとうございました。",Vector3(0.93,1.51,0.166),0.024,INK)

	letter("2022　 朝霧写真館",Vector3(0.93,1.454,0.166),0.025,INK)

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
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(3.86,1.41)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.46,0.59,0.66,0.16)
	mat.roughness = 0.19
	pane.material = mat
	glass.mesh = pane
	glass.position = Vector3(4.475,1.4,0.376)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

func prop(key: String,at: Vector3,factor: float) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var file := ProjectSettings.globalize_path("res://../assets/props_v10/SM_P_%s.glb" % key).simplify_path()
	if doc.append_from_file(file,state)!=OK:
		push_error("[town12] 진열 소품 읽기 실패 "+key)
		return
	var item := doc.generate_scene(state) as Node3D
	if key=="wedding_frame_easel":
		for child in item.find_children("*","MeshInstance3D",true,false):
			fix_easel(child as MeshInstance3D)
		if item is MeshInstance3D:
			fix_easel(item as MeshInstance3D)
	item.position = at
	item.scale = Vector3.ONE*factor
	add_child(item)

func fix_easel(node: MeshInstance3D) -> void:
	# 사진판이 12도 뒤로 기울어 있어 다리 윗부분을 그 뒤에 고정한다.
	var original := node.mesh
	var fixed := ArrayMesh.new()
	for i in range(original.get_surface_count()):
		var data := original.surface_get_arrays(i)
		var mat := original.surface_get_material(i)
		if mat.resource_name=="P_easel_wood":
			var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			for j in range(pts.size()):
				pts[j].z -= maxf(0,pts[j].y-0.03)*0.22
			data[Mesh.ARRAY_VERTEX] = pts
		fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		fixed.surface_set_material(i,mat)
	node.mesh = fixed
