class_name HareStepTea extends "res://world/buildings/Shop.gd"
## 녹나무 계단 중간의 찻집. 기존 B2379.1의 쪽빛 문가리개와 세로살에 맞춘다.
const WOOD := "795037"
const DARK := "503527"
const BRASS := "ae8d57"

func build() -> void:
	position = Vector3(229.05,18.14,-143.03)
	var right := Vector3(3.95,0,10.87).normalized()
	basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	load_type()
	# 세 폭 중 가운데에만 흰 글씨를 남긴다.
	letter("茶",Vector3(-1.244,1.668,.101),.302,PAPER,0,36.)
	for x: float in [-1.72,-.766]:
		piece(Vector3(x,1.475,.097),Vector3(.325,.012,.009),PAPER)
	for x: float in [-.872,-1.68]:
		piece(Vector3(x,.842,.093),Vector3(.04,.245,.041),DARK)
		piece(Vector3(x,.843,.116),Vector3(.022,.194,.01),BRASS)
	piece(Vector3(-1.245,.034,.106),Vector3(1.653,.069,.191),DARK)
	piece(Vector3(-1.245,.07,.156),Vector3(1.633,.009,.014),BRASS)
	piece(Vector3(-.263,1.24,.069),Vector3(.183,.84,.072),WOOD)
	for i in range(4):
		letter("汐見茶屋"[i],Vector3(-.263,1.505-.175*i,.109),.134,PAPER,0,19.)
	lantern()
	menu()
	var pot := MeshInstance3D.new()
	pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
	pot.position = Vector3(-2.19,.022,.589)
	pot.scale = Vector3.ONE*.76
	add_child(pot)
	finish_parts()

func lantern() -> void:
	# 처마 밑에 매단 둥근 종이등과 위아래의 검은 테.
	var center := Vector3(-2.359,1.708,.506)
	piece(center+Vector3.UP*.486,Vector3(.018,.49,.018),DARK)
	piece(center+Vector3.UP*.69-Vector3.BACK*.181,Vector3(.055,.065,.481),WOOD)
	var paper := SphereMesh.new()
	paper.radius = .176
	paper.height = .512
	paper.radial_segments = 24
	paper.rings = 18
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color("f6dfac")
	shade.emission_enabled = true
	shade.emission = Color("ffc674")
	shade.emission_energy_multiplier = .28
	paper.material = shade
	var lamp := MeshInstance3D.new()
	lamp.mesh = paper
	lamp.position = center
	add_child(lamp)
	for i in range(-7,8):
		var h := i*.031
		var radius := .176*sqrt(1.-pow(h/.256,2))
		for j in range(16):
			var a := TAU*j/16
			var b := TAU*(j+1)/16
			span(center+Vector3(cos(a)*radius,h,sin(a)*radius),center+Vector3(cos(b)*radius,h,sin(b)*radius),.006,.006,"bb884e")
	for sign_side: float in [-1,1]:
		piece(center+Vector3.UP*.242*sign_side,Vector3(.185,.047,.185),DARK)

func menu() -> void:
	var x := -1.832
	for dx: float in [-.218,.218]:
		piece(Vector3(x+dx,.46,1.064),Vector3(.041,.933,.041),WOOD)
		span(Vector3(x+dx,.922,1.064),Vector3(x+dx,.012,.798),.038,.041,DARK)
	piece(Vector3(x,.581,1.064),Vector3(.493,.71,.055),WOOD)
	piece(Vector3(x,.581,1.095),Vector3(.424,.64,.016),"2f4842")
	letter("おしながき",Vector3(x,.807,1.107),.063,PAPER,0,12.)
	piece(Vector3(x,.741,1.107),Vector3(.34,.006,.006),BRASS)
	for i in range(3):
		letter(["冷やし抹茶","わらび餅","白玉ぜんざい"][i],Vector3(x,.642-.129*i,1.108),.052,PAPER,0,12.)
