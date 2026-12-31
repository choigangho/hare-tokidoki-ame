extends RefCounted
## 촬영할 때만 켜는 거짓 거리(--longer). 어귀에서 안쪽을 볼 때 아직 안 만든 x 57 동쪽이 비어 보이지 않게,
## 지붕과 기둥을 END 까지 늘리고 있는 가게를 이름과 색을 바꿔 한 벌씩 더 세운다(x 101 까지). 그 너머는 그 앞면만 빌려 돌려 놓고 옮겨 놓아,
## 양옆 가게와 지붕이 저녁 공기에 묻힐 때까지 끊기지 않고 이어진다(2026-12-30 00:09 사용자: "원래 멀리도 계속 양옆 구조로 쭉 이어질텐데").
## 멀리서 보는 용도다. 카메라는 x 50 보다 안쪽으로 들어가지 않는다. 그림은 tools/pixel/own/longer.py
## 뼈대 마을은 고치지 않고, 이 거리와 겹치거나 거리 끝을 가리는 집만 화면에서 감춘다.
const ROW_END := 101.      # 가게를 통째로 세우는 끝
const END := 189.
const FAR_UP := .74        # 마을 뼈대의 찻길이 멀리서 올라간 높이
const REACH := 130.        # 저녁 공기가 다 끼는 거리(m). 평소의 60 이면 거리 끝이 허옇게 묻힌다
const POSTS := [61.6,66.8,72.,77.2,82.4,87.6,92.8,98.,103.2,108.4,113.6,118.8,124.,129.2,134.4,139.6,144.8,150.,155.2,160.4,165.6,170.8,176.,181.2,186.4]
# 가게와 거기에 입힐 색
const ROWS := [[["Toy","c9d6c2"],["Pharmacy","e9d3bb"],["Tea","c4b7b0"],["Barber","e6c9b4"],["Studio","b9cdd6"],["Record","d9b8a4"],["Book","c8d0b8"],["Arcade","e2c6c6"]],
	[["Shoe","b8c6cf"],["Sake","d8c6a8"],["Oden","c2cbb6"],["Clock","e8cfae"],["Bag","d6b3a2"],["Skewer","c7c3cf"],["Curio","dcb89a"],["Dagashi","c0ccd2"]]]
const SIGNS := [[62.,0],[61.9,1],[67.1,0],[72.3,1],[72.4,0],[77.5,0],[77.6,1],[82.8,1],[82.7,0],[88.,0],[93.1,1],[93.2,0]]
# 가게 앞 물건: 그림, x, z
const GOODS := [["plant0",58.6,-2.95],["plant2",59.3,-2.9],["bags",60.6,3.7],["plant1",63.4,3.7],["bike_b",65.,-2.7],["bike_s",65.7,-2.65],["plant0",68.4,3.65],["plant2",69.1,3.7],["bike_r",70.6,3.5],["plant1",73.6,-2.9],["umbrellas",75.,3.7],["plant2",76.,-2.9],["bike_s",79.4,3.5],["plant0",80.3,-2.9],["plant1",81.,-2.95],["bike_b",84.6,-2.7],["plant2",85.,3.7],["plant0",89.8,3.7],["plant1",91.2,-2.9],["bike_r",95.4,3.5],["plant2",96.,-2.9],["plant0",99.4,3.6]]
const FOLK := [["aunt_walk",58.,1.9,-1.,1.05],["student_walk",52.,-1.4,1.,1.1],["girl_walk",66.,-.4,-1.,1.3],["suit_walk",70.,2.3,1.,1.25],["grandpa_walk",77.,-1.7,-1.,.7],["coat_walk",83.,.9,1.,1.2],["worker_walk",90.,-.9,-1.,1.25],["aunt_walk",96.,1.6,-1.,1.05],["suit_walk",106.,-1.1,1.,1.2],["coat_walk",113.,1.4,-1.,1.15],["student_walk",121.,.2,1.,1.1],["aunt_walk",130.,-1.6,-1.,1.],["worker_walk",141.,1.8,1.,1.2],["girl_walk",155.,-.5,-1.,1.25],["suit_walk",170.,.8,1.,1.2]]
const STAND := [["coat_browse",60.2,3.05,0.],["girl_browse",67.9,-2.2,PI],["grandpa_read",74.4,2.95,0.],["aunt_browse",79.2,-2.2,PI],["suit_idle",86.4,2.8,-.6],["student_read",94.,-2.2,PI]]

# 돌바닥의 높이(x, y). 행인의 발도 이 값을 쓴다
const LINE := [Vector2(56.6,.006),Vector2(60.,.13),Vector2(64.,.20),Vector2(80.,.23),Vector2(96.,.34),Vector2(100.,.38),Vector2(108.,.50),Vector2(116.,.72),Vector2(END+1.5,FAR_UP)]
func level(x: float) -> float:
	for i in LINE.size()-1:
		if x<LINE[i+1].x: return lerpf(LINE[i].y,LINE[i+1].y,(x-LINE[i].x)/(LINE[i+1].x-LINE[i].x))
	return FAR_UP

# 그림을 묶기 전에 부른다: 바닥, 간판, 물건
func pave(town: Control) -> void:
	# 마을 뼈대의 찻길은 동쪽으로 조금씩 오른다(104m 에서 36cm). 그 위에 상점가의 돌바닥을 얹는다
	for i in LINE.size()-1:
		var a := Vector3(LINE[i].x,LINE[i].y,-3.29)
		var b := Vector3(LINE[i+1].x,LINE[i+1].y,-3.29)
		town.face("ar_pave",a,(b-a).normalized(),Vector3.BACK,Vector2(a.distance_to(b),7.375),Vector2(a.x+28.9,0))
	for i in SIGNS.size(): town.canopy.post_sign("ln_%d"%i,SIGNS[i][0],SIGNS[i][1])
	for far: Array in [[44.2,1],[88.2,0]]:      # 먼 간판은 줄을 바꿔 한 번씩 더
		for i in SIGNS.size(): town.canopy.post_sign("ln_%d"%((i*5+3)%SIGNS.size()),SIGNS[i][0]+far[0],(SIGNS[i][1]+far[1])%2)
	for k: Array in [["last",86.8],["in",128.4],["lamp",170.]]: town.canopy.banner(k[0],k[1])      # 간격은 42m(01-01 사용자: 너무 많음, 두 배로)
	for k: Array in GOODS:
		var bike := String(k[0]).begins_with("bike")
		town.loose(k[0],Vector3(k[1],level(k[1]),k[2]),not bike)
	town.face("s_concrete",Vector3(END,9.5,5.4),Vector3.FORWARD,Vector3.DOWN,Vector2(10.,9.5))      # 이백 미터 밖. 공기색으로만 보인다

func build(town: Control) -> void:
	if town.village:
		for id: String in town.village.homes:
			var b: Array = town.village.specs[id].blocks[0].box
			if b[0]>56. and b[0]<END+9. and absf(b[1])<20. and town.village.homes[id]: town.village.homes[id].hide()
	for side in 2:
		var x := 57.
		for k: Array in ROWS[side]:
			var wide: float = again(town,k,Vector3(x,0,town.NORTH if side==0 else town.SOUTH))
			x += wide
	borrow(town,town.shops.slice(-ROWS[0].size()-ROWS[1].size()))
	for mat: Material in town.skins.values()+town.extra:
		if mat is ShaderMaterial and mat.shader.resource_path.get_file() in ["dot.gdshader","wet.gdshader"] and mat.get_shader_parameter("reach")==null: mat.set_shader_parameter("reach",REACH)
		if mat is ShaderMaterial and mat.shader.resource_path.get_file()=="land.gdshader": mat.set_shader_parameter("cut_from",ROW_END+1.)
	if not town.mixed:
		for k: Array in STAND: town.actor(k[0],Vector3(k[1],.24,k[2]),k[3],absf(k[1])*.17)

# 가게 한 채를 다시 세우고 이름판과 색을 바꾼다. from 은 땅의 서쪽 끝. 땅의 너비를 돌려준다
func again(town: Control,k: Array,from: Vector3) -> float:
	var kind: GDScript = load("res://pixel/shops/%s.gd"%k[0])
	var l: Array = kind.get_script_constant_map().LOT
	var wide: float = l[1]-l[0]
	var shop := Node3D.new()
	shop.set_script(kind)
	town.shops.append(shop)
	shop.open_up(town,from+Vector3.RIGHT*wide*.5)
	var mine := {}      # 원래 재질 → 이 집의 재질
	var tint := Color(k[1])
	for node: Node in shop.find_children("*","MeshInstance3D",true,false):
		var mat: Material = node.material_override
		if not (mat is ShaderMaterial) or mat.shader.resource_path.get_file()!="dot.gdshader": continue
		if mat not in mine:
			var title: Variant = town.skins.find_key(mat)
			if title==null: continue
			var other := "ln_"+String(title)
			if ResourceLoader.exists("res://pixel/art/%s.png"%other) or FileAccess.file_exists("res://pixel/art/%s.png"%other): mine[mat] = town.skin(other)
			else:
				var copy: ShaderMaterial = mat.duplicate()
				copy.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
				copy.set_shader_parameter("reach",REACH)
				mine[mat] = copy
		node.material_override = mine[mat]
	return wide

# 늘린 가게의 앞면만 빌려 더 먼 곳에 놓는다. 모양과 재질을 함께 쓰므로 가볍다. 한 벌은 돌려서 두 줄을 맞바꾸고, 한 벌은 그대로 옮긴다
func borrow(town: Control,shops: Array) -> void:
	var parts := []
	for shop: Node3D in shops:
		var north: bool = shop.position.z<0.
		for node: MeshInstance3D in shop.find_children("*","MeshInstance3D",true,false):
			if not node.mesh or not node.is_visible_in_tree() or node.get_instance_shader_parameter("cell_at")!=null: continue
			var box: AABB = node.global_transform*node.get_aabb()
			if (box.end.z>town.NORTH-.9) if north else (box.position.z<town.SOUTH+.9): parts.append(node)
	for way: Transform3D in [Transform3D(Basis(Vector3.UP,PI),Vector3(ROW_END*2.,FAR_UP-.1,town.NORTH+town.SOUTH)),Transform3D(Basis(),Vector3(88.,FAR_UP-.1,0))]:
		for node: MeshInstance3D in parts:
			var copy := MeshInstance3D.new()
			copy.mesh = node.mesh
			copy.material_override = node.material_override
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			copy.layers = node.layers
			copy.transform = way*node.global_transform
			town.stage.add_child(copy)
	# 맨 끝: 벽 대신 거리가 더 이어지는 그림 한 장. 같은 거리를 같은 눈에서 찍어 오린 것(far_end.png)이라 줄이 그대로 이어진다
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(10.,9.33)
	card.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://pixel/far_end.png")))
	paint.albedo_color = Color(1.,.96,.92)
	card.material_override = paint
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.layers = 2
	card.transform = Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(END-.3,FAR_UP-.1+4.66,.4))
	town.stage.add_child(card)
	# 가게 불빛. 앞면만 빌려 온 가게에는 등이 없어 불 꺼진 거리처럼 보인다(01-01 01:09 사용자)
	var x := 59.
	var side := 0
	while x<END:
		var l := OmniLight3D.new()
		l.position = Vector3(x,level(x)+2.7,[2.7,-1.9][side])
		l.light_color = Color(["ffbe7a","ffcf96"][side])
		l.light_energy = 2.6
		l.omni_range = 8.5
		l.light_volumetric_fog_energy = .6
		town.stage.add_child(l)
		x += 4.6
		side = 1-side
	print("먼 가게 앞면 ",parts.size()," 조각씩")

# 영상을 찍을 때의 무게 줄이기. 화면에 티가 나지 않는 것만: 먼 가게의 그림자와 비침, 먼 등불의 그림자, 바닥에 비친 먼 풍경
func light(town: Control) -> void:
	town.under.far = 70.
	if town.skins.get("kp_plaster"): town.skins["kp_plaster"].set_shader_parameter("tint",Vector3(.80,.79,.78))      # 약방의 흰 벽이 등 바로 앞에서 하얗게 날아간다
	print("등 ",town.stage.find_children("*","Light3D",true,false).size(),"개")      # 한 화면의 한도는 project.godot 의 max_clustered_elements. 넘치면 걷는 동안 먼 간판이 갑자기 밝아진다
	for node: Node in town.stage.find_children("*","GeometryInstance3D",true,false):
		if (node.global_transform*node.get_aabb()).position.x>30.:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if node.layers==1: node.layers = 2
	for l: Node in town.stage.find_children("*","OmniLight3D",true,false):
		l.distance_fade_enabled = true
		l.distance_fade_begin = 230. if "--reel" in OS.get_cmdline_user_args() else 60.      # 영상에서는 거리 끝까지 등을 켠다
		l.distance_fade_length = 20.
		l.distance_fade_shadow = 14.
	for l: Node in town.stage.find_children("*","SpotLight3D",true,false):
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.
		l.distance_fade_length = 10.
		l.distance_fade_shadow = 14.
