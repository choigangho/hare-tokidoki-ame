extends "res://world/buildings/Shop.gd"
## 육교 바로 아래는 커피 창, 모퉁이를 돌면 중고 카메라 진열장과 출입문이 보인다.
const WOOD := "684836"
const DARK := "392d26"
const RIM := "ae8655"
const GLASS := "38484a"
const CLOTH := "345558"
# 전시함 앞의 단은 지형 격자의 모서리를 덮는다. 실물과 발판이 같은 폭을 쓴다.
const STEPS := [Rect2(-.35,.04,4.08,.848),Rect2(-.35,.888,4.08,.315)]
const LEVELS := [-.178,-.315]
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
	var high := 2.4 if house.id=="B2491" else 5.4
	for x: float in [.057,w-.057]:
		block(x,high*.5,.032,.113,high,.094,DARK)
	block(w*.5,high-.05,.086,w,.143,.197,WOOD)
	if house.id=="B2491":
		if side==2:
			store(w)
		else:
			shed_wall(w,side==1)
	else:
		block(w*.5,2.72,.062,w,.17,.123,DARK)
		upper(w*.5)
		if side==3:
			coffee(w)
		else:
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

func coffee(w: float) -> void:
	var x := w*.5
	block(x,1.373,.098,3.16,1.72,.125,DARK)
	for i in range(4):
		block(x-1.14+i*.76,1.443,.17,.714,1.379,.03,GLASS)
		for j in range(3):
			block(x-1.38+i*.76+j*.24,1.45,.207,.017,1.386,.02,WOOD)
	block(x,.796,.233,3.34,.096,.427,WOOD)
	for i in range(7):
		block(x-1.38+.46*i,1.98,.239,.452,.46,.038,CLOTH)
	letter("自 家 焙 煎　　霧 屋 珈 琲",Vector3(x,1.976,.264),.164,PAPER)
	block(.592,1.416,.114,.666,.911,.099,WOOD)
	block(.592,1.416,.172,.604,.84,.033,"243737")
	letter("喫 茶\n\nブレンド\nアイス珈琲\nトースト",Vector3(.592,1.44,.196),.075,PAPER)
	for i in range(3):
		block(4.575+i*.132,1.117,.091,.084,2.235,.12,WOOD)
	shade(x,3.59)
	lamp(x,2.29,.55)
	plant(Vector3(3.89,.854,.281),.52)
	for j in range(2):
		var cx := 1.377+j*.247
		vessel(cx,.85,.27,.093,.09,.013,PAPER)
		vessel(cx,.863,.27,.044,.056,.083,"b56646" if j else "e8d7ab")
		vessel(cx,.945,.27,.047,.047,.003,DARK)
		block(cx+.058,.906,.27,.036,.04,.014,PAPER)
	block(2.595,.875,.253,.61,.069,.18,DARK)
	for i in range(3):
		var u := 2.4+i*.195
		vessel(u,.91,.26,.072,.072,.21,["955738","836144","745341"][i])
		vessel(u,1.12,.26,.078,.078,.032,RIM)
		block(u,1.018,.332,.076,.063,.006,PAPER)
	# 육교 쪽에서 읽을 수 있는 양면 돌출 간판
	for h: float in [2.18,3.08]:
		block(.414,h,.425,.065,.062,.854,DARK)
	block(.414,2.63,.522,.149,.85,.579,"d9c79f")
	for side: float in [-1,1]:
		letter("霧\n屋",Vector3(.414+side*.078,2.636,.522),.257,INK,side*PI/2)

func store(w: float) -> void:
	for i in range(29):
		block((i+.5)*w/29,1.177,.061,w/29-.011,2.36,.07,WOOD if i%3 else "76543d")
	block(w*.5,1.094,.122,1.89,2.21,.076,DARK)
	for i in range(2):
		var x := w*.5+(i-.5)*.913
		block(x,1.067,.168+i*.02,.88,2.12,.044,"665345")
		block(x,1.676,.21,.784,.641,.028,"708181")
		for j in range(5):
			block(x-.32+j*.16,1.674,.238,.025,.66,.033,DARK)
		block(x+(.336 if i==0 else -.336),.995,.235,.035,.201,.044,RIM)
	block(w*.5,2.227,.17,2.44,.087,.397,"414d46")
	block(w*.5,-.09,.126,2.117,.171,.315,"918570")
	plant(Vector3(.457,-.032,.292),.97)
	plant(Vector3(3.525,-.084,.26),.77)
	block(.589,1.395,.147,.438,.267,.052,"d2c7a8")
	letter("霧屋倉庫",Vector3(.589,1.395,.18),.076,INK)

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

func shed_wall(w: float,front: bool) -> void:
	var center := w*.5
	for i in range(27):
		block((i+.5)*w/27,1.18,.043,w/27-.008,2.36,.064,["684836","77513b","684836","634433","714a35"][i%5])
		if i%3==0:
			block((i+1)*w/27,1.17,.085,.033,2.34,.031,DARK)
	block(center,.035,.088,w,.086,.091,WOOD)
	block(center,-.285,.025,w,.55,.092,"827b6c")
	if front:
		# 선홈통 아래에 좁은 배수 뚜껑을 놓는다.
		block(w-.16,-.464,.313,.271,.063,.316,"424440")
		for i in range(7):
			block(w-.16,-.429,.184+i*.042,.262,.012,.019,"787e72")
		exhibit(center)
		stone_steps()
		# 물받이 끝에서 옆길 모서리로 내린다.
		block(center,2.405,.228,w+.36,.079,.115,"65706a")
		for i in range(6):
			block(.23+i*.725,2.364,.167,.033,.035,.223,DARK)
		block(w-.162,2.318,.22,.128,.121,.123,"58615a")
		span(Vector3(w-.162,2.29,.22),Vector3(w-.162,2.07,.132),.072,.072,"65706a")
		block(w-.162,.873,.132,.074,2.41,.074,"65706a")
		for y: float in [.19,1.93]:
			block(w-.162,y,.123,.094,.051,.113,DARK)
		span(Vector3(w-.162,-.32,.132),Vector3(w-.162,-.402,.21),.073,.07,"65706a")
	else:
		block(center,1.55,.097,2.42,.802,.066,DARK)
		for i in range(3):
			var x := center+(i-1)*.772
			block(x,1.55,.129,.736,.695,.033,"546861" if i!=1 else "627477")
			for j in range(5):
				block(x+(j-2)*.142,1.55,.171,.026,.71,.036,WOOD)
		block(center,1.12,.148,2.54,.061,.208,"55473b")
		piece(Vector3(center,2.03,.19),Vector3(2.7,.049,.439),CLOTH,Basis(Vector3.RIGHT,.13))
		for x: float in [center-1.16,center+1.16]:
			span(Vector3(x,1.801,.104),Vector3(x,1.995,.377),.033,.042,DARK)
		block(.52,.66,.142,.317,.461,.176,"777e73")
		block(.52,.74,.237,.22,.106,.021,GLASS)
		block(.52,.033,.151,.032,.818,.033,"636860")

func exhibit(x: float) -> void:
	block(x,1.19,.115,3.16,1.33,.1,DARK)
	block(x,1.19,.173,3.05,1.222,.028,"d4c4a2")
	for i in range(3):
		var cx := x+(i-1)*.985
		var panel := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(.864,.822)
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/ChannelPrint.gdshader")
		paint.set_shader_parameter("sheet",float(i))
		quad.material = paint
		panel.mesh = quad
		panel.position = Vector3(cx,1.26,.192)
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panel)
		letter(["坂 の 屋 根","朝 の 渡 し","向 こ う 岸"][i],Vector3(cx,.739,.196),.061,INK)
	for side: float in [-1,1]:
		block(x+side*1.55,1.19,.18,.064,1.32,.073,WOOD)
		block(x+side*.494,1.19,.2,.034,1.24,.034,WOOD)
	block(x,.55,.171,3.24,.063,.168,WOOD)
	block(x,1.867,.204,3.31,.068,.347,"495954")
	block(x,1.822,.308,3.06,.022,.053,"e4cc8b")
	block(x,2.077,.103,1.58,.247,.054,DARK)
	letter("霧 屋　ま ち の 画 廊",Vector3(x,2.083,.137),.111,PAPER)

func stone_steps() -> void:
	for i in range(STEPS.size()):
		var step: Rect2 = STEPS[i]
		var top: float = LEVELS[i]
		var c := step.get_center()
		block(c.x,top-.224,c.y,step.size.x,.41,step.size.y,"655f58")
		for j in range(6):
			var sx := step.size.x/6
			var x := step.position.x+sx*(j+.5)
			block(x,top-.064,c.y,sx-.008,.128,step.size.y+.014,"988e7e" if (i+j)%3 else "8d8478")
			block(x,top-.01,step.end.y+.008,sx-.009,.018,.008,"b4aa97")
			# 멀리서 여러 가는 홈이 점멸하지 않도록 넓은 미끄럼 방지 띠를 한 줄로 넣는다.
			block(x,top+.0005,step.end.y-.061,sx-.076,.002,.042,"807768")

func gallery_floor(at: Vector2,ground: float) -> float:
	if not is_finite(ground):
		return ground
	var p := to_local(Vector3(at.x,position.y,at.y))
	for i in range(STEPS.size()):
		if STEPS[i].has_point(Vector2(p.x,p.z)):
			return maxf(ground,position.y+LEVELS[i])
	return ground
