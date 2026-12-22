extends "res://world/buildings/Shop.gd"
## 육교 계단 쪽의 중고 카메라 진열장과 출입문.
const WOOD := "684836"
const DARK := "392d26"
const RIM := "ae8655"
const GLASS := "38484a"
const CLOTH := "345558"
var stone: Texture2D
var pots := PackedVector3Array()

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if stone and tint in ["988e7e","8d8478","827b6c"]:
		mat.albedo_texture = stone
		mat.albedo_color *= Color(1.45,1.45,1.45)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*1.23
	return mat

func build(house: Dictionary,side: int) -> float:
	var a: Array = house.poly[side+1]
	var b: Array = house.poly[side]
	position = Vector3(a[0],house.z+.2,-float(a[1]))
	var along := Vector3(b[0],position.y,-float(b[1]))-position
	var axis := along.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	var w := along.length()
	var high := 5.4
	# 창고와 본통 쪽 벽은 StreetMouth.gd의 골함석과 셔터가 맡는다.
	if house.id=="B2491" or (house.id=="B2492" and side==3):
		return w
	for x: float in [.057,w-.057]:
		block(x,high*.5,.032,.113,high,.094,DARK)
	block(w*.5,high-.05,.086,w,.143,.197,WOOD)
	block(w*.5,2.72,.062,w,.17,.123,DARK)
	upper(w*.5)
	display(w)
	finish_parts()
	for child in get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 76.
	return w

func block(x: float,y: float,z: float,w: float,h: float,d: float,col: String) -> void:
	piece(Vector3(x,y,z),Vector3(w,h,d),col)

func upper(x: float) -> void:
	block(x,4.03,.082,2.42,1.45,.068,GLASS)
	for k in range(2):
		var cx := x-.59+k*1.18
		block(cx,4.03,.127,1.15,1.34,.032,["717e78","58615f"][k])
		for i in range(14-k*5):
			block(cx,4.659-.047*i,.153,1.131,.038,.022,"ac976f" if i%3 else "968566")
		for dx: float in [-.45,.45]:
			block(cx+dx,4.66-.047*(14-k*5)*.5,.168,.012,.047*(14-k*5),.012,DARK)
	for dx: float in [-1.21,0,1.21]:
		block(x+dx,4.03,.174,.057,1.46,.069,DARK)
	for y: float in [3.31,4.75]:
		block(x,y,.174,2.48,.072,.092,WOOD)
	block(x,4.85,.234,2.72,.061,.51,"535e58")
	for dx: float in [-1.,1.]:
		span(Vector3(x+dx,4.63,.06),Vector3(x+dx,4.84,.44),.047,.047,DARK)
	block(x,3.24,.146,2.66,.09,.34,"706354")
	for i in range(19):
		block(x-1.17+i*.13,3.47,.30,.021,.43,.021,"4c504a")
	block(x,3.69,.30,2.49,.04,.05,"504c40")

func shade(x: float,w: float) -> void:
	var tilt := Basis(Vector3.RIGHT,.265)
	piece(Vector3(x,2.52,.39),Vector3(w,.05,.86),CLOTH,tilt)
	block(x,2.332,.799,w,.168,.028,CLOTH)
	block(x,2.274,.814,w,.013,.006,"c5b588")
	for dx: float in [-w*.46,w*.46]:
		span(Vector3(x+dx,2.08,.05),Vector3(x+dx,2.39,.765),.027,.032,DARK)

func display(w: float) -> void:
	# 앞쪽 길은 문턱보다 10~20 cm 낮다.
	block(w*.5,-.139,.091,w,.261,.211,"867d6d")
	block(.855,-.107,.192,1.47,.142,.436,"a59a84")
	block(.855,1.1,.066,1.26,2.21,.107,DARK)
	block(.855,1.376,.131,1.046,1.476,.048,GLASS)
	for i in range(8):
		block(.404+i*.128,.332,.142,.117,.491,.048,WOOD)
	for y: float in [.625,1.69,2.13]:
		block(.855,y,.167,1.12,.054,.061,WOOD)
	block(1.27,1.015,.207,.034,.345,.052,RIM)
	block(.855,1.421,.166,.399,.156,.025,PAPER)
	letter("霧　屋",Vector3(.855,1.423,.181),.083,INK)
	var center := 3.08
	block(center,1.113,.094,2.82,2.206,.095,DARK)
	for i in range(19):
		block(1.772+i*.146,.329,.209,.137,.641,.158,WOOD)
	for y: float in [.684,1.126,1.594,2.183]:
		block(center,y,.24,2.84,.055,.32,WOOD)
		block(center,y,.404,2.85,.021,.013,RIM)
	for x: float in [1.677,4.48]:
		block(x,1.122,.234,.074,2.205,.354,WOOD)
	block(center,1.427,.41,.045,1.535,.036,WOOD)
	for i in range(4):
		var x := 2.015+i*.708
		block(x,1.187,.236,.421,.069,.144,"835c3a")
		if i==1:
			for j in range(4):
				prop("film_new",Vector3(x-.094+j*.063,1.222,.235),1.52)
		elif i==3:
			postcard(x,1.222,.219,1)
		else:
			prop("camera_old" if i==0 else "club_camera",Vector3(x,1.226,.245),1.35)
		block(x,1.193,.328,.149,.058,.012,PAPER)
		letter(["中古カメラ","カラーフィルム","一眼・中古","尾道絵葉書"][i],Vector3(x,1.193,.337),.018,INK)
		if i%2==0:
			postcard(x-.067,.712,.188,i)
			postcard(x+.116,.712,.258,i+1)
		else:
			for j in range(6):
				var h := .142+.026*((j+i)%4)
				var bx := x-.20+j*.078
				block(bx,.712+h*.5,.25,.074,h,.114,["8c4230","586c64","baa570","9e744a"][(i+j)%4])
				block(bx,.754,.309,.07,.014,.006,PAPER)
	for x: float in [2.44,3.72]:
		lamp(x,2.14,.36)
	letter("中古カメラ",Vector3(2.39,1.842,.151),.138,PAPER)
	letter("フィルム",Vector3(3.76,1.842,.151),.138,PAPER)
	plant(Vector3(3.81,-.16,.539),.93)
	plant(Vector3(3.37,-.16,.507),.60)
	var panel := MeshInstance3D.new()
	var glass := QuadMesh.new()
	glass.size = Vector2(2.76,1.49)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.46,.63,.68,.14)
	mat.roughness = .17
	glass.material = mat
	panel.mesh = glass
	panel.position = Vector3(center,1.437,.389)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	shade(w*.5,w-.1)
	block(w*.5,2.956,.123,3.46,.558,.144,"ead9b3")
	letter("カメラ　 霧 屋　 珈琲",Vector3(w*.5,2.96,.203),.246,INK)

func plant(at: Vector3,factor: float) -> void:
	if at.y<.1:
		pots.append(to_global(at))
	var pot := MeshInstance3D.new()
	pot.mesh = preload("res://world/buildings/Border.gd").new().build(true)
	pot.position = at
	pot.scale = Vector3.ONE*factor
	pot.rotation.y = at.x
	add_child(pot)

func vessel(x: float,y: float,z: float,low: float,high: float,h: float,col: String) -> void:
	var body := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.rings = 1
	cylinder.top_radius = high
	cylinder.bottom_radius = low
	cylinder.height = h
	cylinder.material = part_material(col)
	body.mesh = cylinder
	body.position = Vector3(x,y+h*.5,z)
	add_child(body)

func lamp(x: float,y: float,z: float) -> void:
	span(Vector3(x,y,.09),Vector3(x,y,z),.024,.036,DARK)
	vessel(x,y-.067,z,.102,.054,.08,RIM)
	vessel(x,y-.076,z,.079,.079,.012,"fff1cd")
	var bulb := SpotLight3D.new()
	bulb.position = Vector3(x,y-.111,z+.103)
	bulb.rotation.x = -.93
	bulb.spot_angle = 66.
	bulb.spot_angle_attenuation = .57
	bulb.light_color = Color("ffdc9c")
	bulb.light_energy = 2.15
	bulb.spot_range = 1.82
	bulb.distance_fade_enabled = true
	bulb.distance_fade_begin = 18.
	bulb.distance_fade_length = 7.
	add_child(bulb)

func postcard(x: float,y: float,z: float,i: int) -> void:
	# 색지로 오린 섬과 작은 배. 진열대 위 엽서마다 다른 수평선.
	block(x,y+.087,z,.248,.174,.018,PAPER)
	block(x,y+.092,z+.011,.223,.135,.005,["b4ccd1","e7bb92","d6c6b4","93afbb"][i])
	var level := y+.067+.007*i
	block(x,(y+.024+level)*.5,z+.016,.223,level-y-.024,.005,"52838a")
	for j in range(11):
		var h := .037+.029*cos(j*.55+i*1.6)
		block(x-.10+.02*j,level+h*.5,z+.021,.0201,h,.004,"506467")
	block(x+.024,level-.019,z+.022,.059,.01,.005,PAPER)
	block(x+.016,level-.008,z+.022,.021,.012,.005,PAPER)
