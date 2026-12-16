extends "res://world/buildings/Shop.gd"
## 같은 골목에서도 문턱 높이와 벽 방향은 각 집의 셔터를 따른다.
const WOOD := "77503a"
const DARK := "392e29"
const GOODS := ["a95433","ac9062","456461","b6a989","534861","854440",PAPER]
const SIGNS := {
	"citrus":["島のみかん　日向屋","bc682f"],
	"cloth":["染 と 布　　汐乃","344655"],
	"books":["古 本　　坂の栞","864335"],
	"clay":["うつわ　　凪窯","46695b"],
	"laundry":["水洗い・乾燥　　波まち","307980"],
	"bells":["硝子工房　　風の緒","894939"],
	"mural":["渡船通り　　潮色堂","385869"],
	"boat":["小舟修理　　汐待造船","516a79"]
}
var width: float
var depth: float
var rng := RandomNumberGenerator.new()
var ribbons := MultiMesh.new()
var knots := PackedVector3Array()
var strips_pose: Array[Transform3D] = []
var breeze := 0.

func part_material(tint: String) -> Material:
	if timber and tint in [WOOD,DARK,"524638"]:
		return joinery(tint)
	return super.part_material(tint)

func build(data: Dictionary) -> void:
	name = data.shop
	set_process(data.shop=="bells")
	width = data.width
	position = Vector3(data.at[0],data.at[1],data.at[2])
	var face := Vector3(data.normal[0],0,data.normal[2]).normalized()
	basis = Basis(Vector3.UP.cross(face),Vector3.UP,face)
	rng.seed = name.hash()
	load_type()
	var sign_data: Array = SIGNS[data.shop]
	var tint: String = sign_data[1]
	var citrus: bool = data.shop=="citrus"
	depth = 0.33 if citrus else (0.09 if data.shop=="boat" else 0.25)
	piece(Vector3(0,1.14,0),Vector3(width,2.28,0.05),DARK)
	for side: int in [-1,1]:
		var x := side*width/2
		piece(Vector3(x,1.14,0.05),Vector3(0.09,2.28,0.11),WOOD)
		span(Vector3(x,2.2,0),Vector3(x,2.39,0.77),0.025,0.026,INK)
	var count := 21 if citrus else 1
	var strip := (width+1.10)/count
	for i in range(count):
		var x := 0.45+strip*(i+0.5-count*0.5)
		piece(Vector3(x,2.52,0.39),Vector3(strip,0.045,0.88),PAPER if i%2 else tint,Basis(Vector3.RIGHT,0.28))
	piece(Vector3(0.45,2.30,0.814),Vector3(width+1.1,0.21,0.032),tint)
	piece(Vector3(0.45,2.218,0.832),Vector3(width+1.1,0.011,0.008),PAPER)
	letter(sign_data[0],Vector3(0.45,2.319,0.837),0.132,PAPER)
	if data.shop=="mural":
		depth = .1
		var board := MeshInstance3D.new()
		var shutter := QuadMesh.new()
		shutter.size = Vector2(width-.09,2.25)
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/SeaPrint.gdshader")
		shutter.material = paint
		board.mesh = shutter
		board.position = Vector3(0,1.125,.065)
		add_child(board)
	elif data.shop=="boat":
		blade_sign(width*.5+.85,"造\n船",tint)
		for i in range(36):
			piece(Vector3(0,0.031+i*0.063,0.047),Vector3(width-0.09,0.061,0.04),"858f8e",Basis(Vector3.RIGHT,0.09))
		letter("汐 待",Vector3(0,1.23,0.074),0.34,tint)
		letter("小 舟 修 理",Vector3(0,0.88,0.074),0.115,tint)
	else:
		if data.shop=="laundry":
			laundry()
		elif data.shop=="bells":
			depth = .29
			bells()
		else:
			display(data.shop,tint)
		for side: int in [-1,1]:
			var x := side*width*0.245
			piece(Vector3(x,2.355,0.50),Vector3(0.056,0.24,0.056),INK)
			piece(Vector3(x,2.22,0.50),Vector3(0.42,0.058,0.14),PAPER)
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(x,2.18,0.55)
			lamp.rotation.x = -1.18
			lamp.spot_angle = 64.0
			lamp.light_color = Color("ffdda7")
			lamp.light_energy = 1.24 if citrus else 2.3
			lamp.spot_range = 2.12
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 14
			lamp.distance_fade_length = 6
			add_child(lamp)
	finish_parts()

func display(kind: String,tint: String) -> void:
	var bays := int(width/0.79)
	var step := (width-0.10)/bays
	var kiln := preload("res://world/districts/hillside/Kiln.gd").new() if kind=="clay" else null
	var base := 0.36 if kind=="books" else (.47 if kiln else .68)
	piece(Vector3(0,base/2,0.12),Vector3(width-0.10,base,0.18),WOOD)
	for j in range(bays+1):
		var x := (j-bays*0.5)*step
		piece(Vector3(x,1.12,0.14),Vector3(0.044,2.24,0.18),DARK)
		if j==bays:
			break
		x += step/2
		piece(Vector3(x,1.45,0.04),Vector3(step-0.045,1.59,0.02),"524638")
		if kind=="citrus":
			for i in range(12):
				piece(Vector3(x,2.21-i*0.046,0.113),Vector3(step-0.046,0.041,0.036),"a58252")
			var lemon := j%3==0
			if j==1 or j==3:
				piece(Vector3(x,1.69,0.15),Vector3(0.40,0.54,0.016),PAPER)
				letter("島育ち" if lemon else "朝採り",Vector3(x,1.79,0.163),0.096,"953821")
				letter("レモン" if lemon else "温州みかん",Vector3(x,1.59,0.163),0.066,INK)
			crates(x,step,base,j,lemon)
		elif kind=="cloth":
			for i in range(5):
				var roll := x+(i-2)*step*.17
				var h := .635+.055*sin(i*1.76+j)
				piece(Vector3(roll,.7+h*.5,.147),Vector3(step*.16,h,.145),GOODS[(j*2+i)%7])
				piece(Vector3(roll,.866,.221),Vector3(step*.16,.08,.006),PAPER)
				piece(Vector3(roll,.867,.225),Vector3(.046,.023,.004),tint)
				piece(Vector3(roll,.703+h,.144),Vector3(.036,.025,.035),WOOD)
			dyed_cloth(x,step,j)
		else:
			for level in range(5 if kind=="books" else 3):
				var y := base+level*(0.336 if kind=="books" else 0.44)
				piece(Vector3(x,y,0.144),Vector3(step-0.045,0.034,0.21),WOOD)
				if kind=="books":
					book_row(x,step,y,j,level)
				else:
					var title := kiln.row(x,y+.017,j,level)
					if level==0:
						for k in range(9):
							piece(Vector3(x+(k-4)*step*.104,base*.5,.215),Vector3(step*.099,base-.055,.022),WOOD)
					piece(Vector3(x,y-.016,.255),Vector3(.182,.064,.011),PAPER)
					letter(title,Vector3(x,y-.016,.262),.037,INK,0.,8.)
	if kiln:
		kiln.show_on(self,timber)
	if kind=="citrus" or kind=="cloth":
		piece(Vector3(0,base,0.14),Vector3(width-0.10,0.04,0.21),DARK)

	if kind=="books":
		blade_sign(width*.5+.85,"古\n本",tint)
	elif kind=="cloth":
		blade_sign(2.567,"汐\n乃",tint)

func blade_sign(x: float,words: String,tint: String) -> void:
	for side: int in [-1,1]:
		piece(Vector3(x+.064*side,3.7,.34),Vector3(.014,1.09,.49),tint)
		letter(words,Vector3(x+.078*side,3.7,.34),.288,PAPER,side*PI/2)

func book_row(x: float,step: float,y: float,bay: int,level: int) -> void:
	var left := x-step*.5+.03
	var bottom := y+.017
	var feature: bool = level==[3,2,3,4,3][bay%5]
	var offset: int = [3,1,5,2,3][bay%5]
	var index := 0
	while left<x+step*.5-.095:
		if feature and index==offset and left+.22<x+step*.5-.03:
			book_cover(Vector3(left+.109,bottom,.223),bay%5)
			left += .218
		else:
			var w := rng.randf_range(.019,.055)
			var h := rng.randf_range(.165,.277)
			var front := rng.randf_range(.187,.228)
			var binding: String = GOODS[rng.randi_range(0,6)]
			var center := Vector3(left+w*.5,bottom,front)
			piece(center+Vector3(0,h*.5,-.067),Vector3(w-.002,h,.134),binding)
			var foil := INK if binding==PAPER else PAPER
			if rng.randf()<.7:
				piece(center+Vector3(0,.033,.001),Vector3(w-.003,.012,.002),foil)
			if rng.randf()<.52:
				piece(center+Vector3(0,h-.054,.001),Vector3(w*.38,.065,.002),foil)
			left += w
		index += 1

func book_cover(at: Vector3,index: int) -> void:
	var titles := ["島の朝","猫と坂","潮風帖","雨の窓","月と舟"]
	var sea: String = ["456461","854440","385869","534861","344655"][index]
	piece(at+Vector3(0,.134,-.019),Vector3(.199,.268,.038),PAPER)
	piece(at+Vector3(-.094,.134,.001),Vector3(.012,.268,.004),sea)
	letter(titles[index],at+Vector3(.006,.213,.005),.042,INK)
	# 표지마다 해의 위치와 섬의 윤곽이 조금씩 다르다.
	for i in range(24):
		var x := (i-11.5)*.0075+.006
		var h := .062+.024*sin(42*x+index)+.013*cos(76*x-index)
		piece(at+Vector3(x,h*.5+.009,.003),Vector3(.0076,h,.003),sea)
	var sun := at+Vector3(.048 if index%2 else -.036,.138,.002)
	for i in range(6):
		piece(sun,Vector3(.044,.012,.002),"bc682f" if index<4 else "ac9062",Basis(Vector3.BACK,i*PI/6))
	piece(at+Vector3(.006,.035,.006),Vector3(.18,.003,.002),PAPER)

func dyed_cloth(x: float,step: float,index: int) -> void:
	var cloth := QuadMesh.new()
	cloth.size = Vector2(step-.029,.835)
	cloth.subdivide_width = 11
	cloth.subdivide_depth = 9
	var dye := ShaderMaterial.new()
	dye.shader = preload("res://shaders/DyedCloth.gdshader")
	dye.set_shader_parameter("panel",float(index))
	cloth.material = dye
	var curtain := MeshInstance3D.new()
	curtain.mesh = cloth
	curtain.position = Vector3(x,1.782,.24)
	curtain.extra_cull_margin = .18
	curtain.visibility_range_end = 62.
	add_child(curtain)
	piece(Vector3(x,2.201,.235),Vector3(step,.035,.041),WOOD)

func crates(x: float,step: float,base: float,j: int,lemon: bool) -> void:
	for side: int in [-1,1]:
		piece(Vector3(x+side*(step/2-0.047),base+0.21,0.18),Vector3(0.025,0.42,0.285),WOOD)
	var fruit := SphereMesh.new()
	fruit.radial_segments = 12
	fruit.rings = 4
	var peel := part_material("e9bd40" if lemon else "ed8322") as StandardMaterial3D
	peel.vertex_color_use_as_albedo = true
	fruit.material = peel
	var batch := MultiMesh.new()
	batch.use_colors = true
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = fruit
	batch.instance_count = 42+2*4
	for row in range(2):
		var y := base+0.08+row*0.27
		piece(Vector3(x,y,0.185),Vector3(step-0.067,0.12,0.28),"b28351")
		for i in range(21):
			var at := Vector3(x+(i%7-3)*0.096,y+0.069+rng.randf_range(-0.007,0.007),0.277-floorf(i/7.0)*0.09)
			batch.set_instance_color(row*21+i,Color.WHITE*rng.randf_range(0.74,1.0))
			var shape := Vector3(.087,.082,.103) if lemon else Vector3(.095,.083,.092)
			batch.set_instance_transform(row*21+i,Transform3D(Basis.from_scale(shape),at))
		# 몇 알만 비스듬히 얹어 상자마다 과일 더미의 윤곽을 달리한다.
		for k in range(4):
			var slot := 42+row*4+k
			var dx := ((k+j*2+row)%6-2.5)*.096
			var dz := .142 if (k+j)%2 else .232
			var at := Vector3(x+dx,y+.128,dz)
			batch.set_instance_transform(slot,Transform3D(Basis.from_scale(Vector3(.093,.08,.09)),at))
			batch.set_instance_color(slot,Color.WHITE*rng.randf_range(.84,1.))
			piece(at+Vector3.UP*.04,Vector3(.016,.005,.014),"6d7736")
			if (k+row+j)%4==0:
				piece(at+Vector3(.021,.046,0),Vector3(.052,.004,.019),"708243",Basis(Vector3.BACK,.33))
	piece(Vector3(x,base+0.08,0.328),Vector3(0.28,0.106,0.01),PAPER)
	letter("レモン" if lemon else "みかん",Vector3(x,base+0.08,0.336),0.062,INK)
	var pile := MultiMeshInstance3D.new()
	pile.multimesh = batch
	add_child(pile)

func laundry() -> void:
	piece(Vector3(0,1.13,.043),Vector3(width-.09,2.24,.031),"608383")
	piece(Vector3(0,1.923,.106),Vector3(width-.12,.44,.1),PAPER)
	letter("コインランドリー　　波まち",Vector3(0,1.92,.163),.178,"286377")
	var stride := (width-.21)/4
	for i in range(4):
		var x := (i-1.5)*stride
		var at := Vector3(x,.74,.193)
		piece(Vector3(x,.766,.119),Vector3(stride-.04,1.50,.124),"cbc9b9")
		piece(Vector3(x,1.348,.18),Vector3(stride-.043,.202,.035),"397d82")
		piece(Vector3(x+.263,1.34,.203),Vector3(.204,.116,.027),"1a343d")
		letter("0%d"%(i+1),Vector3(x-.303,1.35,.205),.105,PAPER)
		for j in range(3):
			piece(Vector3(x-.12+.091*j,1.34,.202),Vector3(.063,.052,.023),"e89656" if j==i%3 else PAPER)
		for j in range(4):
			piece(Vector3(x,.124+j*.036,.184),Vector3(.42,.016,.013),"697c78")
		for j in range(3):
			var disc := CylinderMesh.new()
			disc.radial_segments = 28
			disc.rings = 1
			disc.height = .026
			disc.top_radius = [.374,.322,.273][j]
			disc.bottom_radius = disc.top_radius
			disc.material = part_material(["506065","c0c8c2","1b343e"][j])
			var part := MeshInstance3D.new()
			part.mesh = disc
			part.rotation.x = PI/2
			part.position = at+Vector3.BACK*.02*j
			add_child(part)
		piece(at+Vector3(.321,0,.041),Vector3(.096,.184,.04),PAPER)
		for k in range(5):
			var theta := .43+k*.23
			piece(at+Vector3(-.202*cos(theta),.202*sin(theta),.056),Vector3(.016,.05,.003),"6b9198",Basis(Vector3.BACK,-theta))

func bells() -> void:
	piece(Vector3(0,1.14,.056),Vector3(width-.09,2.24,.048),"54382e")
	for j in range(31):
		piece(Vector3((j-15)*(width-.17)/30,1.14,.097),Vector3(.027,2.23,.047),WOOD)
	for y: float in [.22,.76,2.07]:
		piece(Vector3(0,y,.125),Vector3(width-.1,.072,.182),"926039")
	letter("硝 子 風 鈴",Vector3(0,.497,.143),.182,PAPER)
	var strips := MultiMeshInstance3D.new()
	var paper := BoxMesh.new()
	var fiber := StandardMaterial3D.new()
	fiber.vertex_color_use_as_albedo = true
	paper.material = fiber
	ribbons.transform_format = MultiMesh.TRANSFORM_3D
	ribbons.use_colors = true
	ribbons.mesh = paper
	ribbons.instance_count = 22
	strips_pose.resize(11)
	strips.multimesh = ribbons
	strips.visibility_range_end = 32.
	add_child(strips)
	for i in range(11):
		var x := (i-5)*.345
		var y := 1.51+.21*cos(i*2.39)
		var tint: String = ["6dbbb2","cf5642","748caa","e6c784"][i%4]
		piece(Vector3(x,(y+2.06)*.5,.186),Vector3(.005,2.06-y,.005),PAPER)
		var shade := SphereMesh.new()
		shade.is_hemisphere = true
		shade.radius = .091
		shade.height = .103
		shade.radial_segments = 16
		shade.rings = 6
		var glass := part_material(tint) as StandardMaterial3D
		glass.roughness = .14
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color.a = .74
		shade.material = glass
		var bell := MeshInstance3D.new()
		bell.mesh = shade
		bell.position = Vector3(x,y,.186)
		add_child(bell)
		piece(Vector3(x,y-.05,.186),Vector3(.008,.112,.008),PAPER)
		knots.append(Vector3(x,y-.10,.186))
		ribbons.set_instance_color(i*2,Color(tint))
		ribbons.set_instance_color(i*2+1,Color(PAPER))
	_process(0.)

func _process(delta: float) -> void:
	breeze = fmod(breeze+delta,TAU*10.)
	# 짧은 바람이 골목 안으로 차례로 들어온다. 매듭은 그대로 두고 종이만 흔든다.
	for i in range(knots.size()):
		var t := breeze-.085*i
		var gust := .5+.5*sin(t*1.3+.7*sin(t*.9))
		var roll := (.07+.37*gust)*sin(t*4.3+.64*i)+.09*gust
		var twist := .34*sin(t*2.7+1.46*i)
		var axes := Basis(Vector3.BACK,roll)*Basis(Vector3.UP,twist)
		var at := knots[i]-axes.y*.134
		strips_pose[i] = Transform3D(axes*Basis.from_scale(Vector3(.067,.268,.006)),at)
		ribbons.set_instance_transform(i*2,strips_pose[i])
		ribbons.set_instance_transform(i*2+1,Transform3D(axes*Basis.from_scale(Vector3(.018,.143,.002)),at+axes.z*.005))
