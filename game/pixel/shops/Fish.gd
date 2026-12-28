extends "res://pixel/Shop.gd"
## 미나모. 가게의 왼쪽은 옆에서, 오른쪽은 위에서 본다.
const LOT := [27.,32.5,-1]
const FRONT := "min_front"
const DOOR := [.3125,5.,4.875,2.,5.]
const LIGHT := "82bbb5"
const WALK := [Vector2(28.,.2),Vector2(29.75,-1.5),Vector2(29.75,-4.),Vector2(29.35,-5.3),Vector2(30.2,-6.42),Vector2(29.75,-4.),Vector2(29.75,-1.),Vector2(32.,.2)]
const FILM := {"clock":13.,"take":[
	[0.,Vector3(23.7,1.59,.92),Vector3(30.,2.19,-2.73)],
	[3.3,Vector3(27.6,1.59,1.02),Vector3(29.9,2.25,-3.48)],
	[5.4,Vector3(29.35,1.59,.12),Vector3(29.72,1.96,-3.51)],
	[7.9,Vector3(29.74,1.59,-1.93),Vector3(29.7,1.39,-6.7)],
	[10.1,Vector3(29.76,1.59,-3.72),Vector3(29.75,1.32,-7.6)],
	[12.3,Vector3(29.65,1.53,-4.66),Vector3(28.57,1.45,-6.28)],
	[14.7,Vector3(29.23,1.46,-5.33),Vector3(28.,1.49,-5.92)],
	[17.3,Vector3(29.1,1.46,-5.75),Vector3(28.,1.46,-5.56)],
	[19.,Vector3(29.28,1.46,-5.88),Vector3(28.24,1.49,-6.69)],
	[21.5,Vector3(29.58,1.54,-5.91),Vector3(29.4,1.63,-8.)],
	[23.8,Vector3(29.89,1.57,-5.92),Vector3(31.09,1.39,-7.72)],
	[26.4,Vector3(30.31,1.56,-5.89),Vector3(31.39,.78,-6.24)],
	[29.,Vector3(30.49,1.41,-5.99),Vector3(31.32,.73,-6.21)],
	[31.,Vector3(30.38,1.5,-5.95),Vector3(31.58,.94,-5.41)],
	[33.5,Vector3(30.02,1.57,-5.98),Vector3(30.32,1.44,-3.05)],
	[36.,Vector3(29.72,1.57,-5.87),Vector3(29.64,1.56,-2.7)]]}

var ink := {}
var school := []
var air := []
var room: Node3D
var dice := RandomNumberGenerator.new()
const BLACK := "263738"
const WOOD := "885841"
const BRASS := "c49458"

func open_up(town_in: Control,at: Vector3) -> void:
	# 거리의 pack() 뒤에 등록하는 앞면이므로 이 가게 것만 바로 세운다.
	var saved: Dictionary = town_in.bins
	town_in.bins = {}
	super.open_up(town_in,at)
	town_in.pack()
	town_in.bins = saved

func inside(p: Vector3) -> bool:
	return p.x>-.94 and p.x<.85 and p.z>-3.56

func surface(c: String, k: int) -> ShaderMaterial:
	var key := c+":"+str(k)
	if key in ink: return ink[key]
	var m := ShaderMaterial.new()
	if k in [9,10]:
		m.shader = preload("res://pixel/fish_water.gdshader")
		m.set_shader_parameter("surface",k==10)
	else:
		m.shader = preload("res://pixel/fish_room.gdshader")
		m.set_shader_parameter("kind",k)
		if k in [4,5]:
			m.set_shader_parameter("print_tex",ImageTexture.create_from_image(town.picture("min_"+c)))
		else:
			m.set_shader_parameter("ink",Color(c))
	ink[key] = m
	return m

func part(parent: Node3D, p: Vector3, size: Vector3, c: String,k := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if size.z==0.:
		var q := QuadMesh.new()
		q.size = Vector2(size.x,size.y)
		m.mesh = q
	else:
		var b := BoxMesh.new()
		b.size = size
		m.mesh = b
	m.material_override = surface(c,k)
	m.position = p
	m.layers = LAYER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func tank(at: Vector3, turn: float, w: float, h: float, d: float, breed: int, tray := false) -> void:
	var rack := Node3D.new()
	room.add_child(rack)
	rack.position = at
	rack.rotation.y = turn
	var rim := "93bcb1" if tray else BLACK
	part(rack,Vector3(0,h*.5,-d*.5),Vector3(w,h,0),"287e80" if breed%2 else "236476",6)
	part(rack,Vector3.ZERO,Vector3(w,.055,d),"538e86",11)
	for s: float in [-1.,1.]:
		part(rack,Vector3(s*w*.5,h*.5,0),Vector3(.034,h,d),rim)
		for y: float in [0.,h]:
			part(rack,Vector3(0,y,s*d*.5),Vector3(w,.05,.055),rim)
		part(rack,Vector3(s*w*.49,h*.5,d*.5),Vector3(.028,h,.04),"76908c")
	part(rack,Vector3(0,h*.5,d*.5),Vector3(w,h,.03) if tray else Vector3(w,h,0),rim,0 if tray else 9)
	if not tray:
		part(rack,Vector3(0,h-.045,d*.5),Vector3(w,.009,.008),"a1decc",7)
		part(rack,Vector3(0,h-.026,-.04),Vector3(w*.8,.022,.046),"d6ffea",7)
	part(rack,Vector3(0,h-.04,0),Vector3(w,d,0),"blue",10).rotation.x=-PI*.5
	for i in 6:
		var a := dice.randf_range(.12,h*.79)
		part(rack,Vector3(dice.randf_range(-.44,.44)*w,a*.5,-d*.34),Vector3(a*.78,a,0),"weed"+str(i%3),4)
	for i in 26:
		var r := dice.randf_range(.022,.055)
		part(rack,Vector3(dice.randf_range(-.47,.47)*w,.03,dice.randf_range(-.42,.42)*d),Vector3(r,r*.66,r*.88),["728887","969575","445958"][i%3]).rotation.z=r
	for i in (9 if tray else 6):
		var length := dice.randf_range(.142,.253)
		var fish := part(rack,Vector3.ZERO,Vector3(length,length*.583,0),("top" if tray else "side")+str(breed%4 if i<4 else i%4),5)
		school.append([fish,w,h,d,dice.randf()*TAU,dice.randf_range(.29,.62),tray,i])
	for s: float in [-.32,.38]:
		if not tray:
			part(rack,Vector3(s*w,h*.5,-d*.28),Vector3(.016,h,.017),"4e7271")
		for i in 12:
			var r := dice.randf_range(.005,.016)
			var bead := part(rack,Vector3.ZERO,Vector3(r,r,0),"b4e0d6",7)
			air.append([bead,Vector3(s*w,h,-d*.24),dice.randf()*12.])
	part(rack,Vector3(-w*.28,-.035,d*.5+.098),Vector3(.224,.09,0),"tag"+str(breed),4).rotation.z=.035*(breed-2)
	part(rack,Vector3(-w*.28,.009,d*.5+.105),Vector3(.04,.02,.01),BRASS)

func build() -> void:
	still = true
	dice.seed = 1892
	room = Node3D.new()
	add_child(room)
	part(room,Vector3(0,-.05,-2.5),Vector3(5,.1,5),"5e797b",1)
	part(room,Vector3(0,2.81,-2.5),Vector3(5,.1,5),"405256",8)
	part(room,Vector3(0,1.4,-5.),Vector3(5,2.8,.1),"486864",2)
	for s: float in [-1.,1.]:
		part(room,Vector3(s*2.44,1.38,-2.5),Vector3(.1,2.76,5.),"66847c",2)
		for y: float in [.12,2.21,2.67]:
			part(room,Vector3(s*2.34,y,-2.5),Vector3(.13,.1,5.),BLACK)
		for z: float in [-.22,-2.15,-3.85]:
			part(room,Vector3(s*2.32,1.38,z),Vector3(.15,2.76,.15),WOOD,3)
	for z: float in [-.38,-2.21,-4.6]:
		part(room,Vector3(0,2.68,z),Vector3(4.8,.15,.14),"563e32",3)
	# 왼편 철제 수조대
	part(room,Vector3(-1.78,.31,-2.26),Vector3(.94,.6,3.85),"453d35",3)
	for i in 3:
		var z := -1.02-1.24*i
		tank(Vector3(-1.72,1.14,z),PI/2.,1.19,.71,.76,i)
		tank(Vector3(-1.72,.61,z),PI/2.,1.19,.44,.76,3-i)
		for y: float in [.54,1.1,1.92]:
			part(room,Vector3(-1.72,y,z),Vector3(.9,.094,1.24),BLACK)
		part(room,Vector3(-1.3,1.,z+.61),Vector3(.06,2.,.06),BLACK)
	# 낮은 선별 수조, 위쪽 약품 선반
	for i in 2:
		var z := -1.34-1.57*i
		part(room,Vector3(1.78,.28,z),Vector3(1.18,.55,1.55),WOOD,3)
		tank(Vector3(1.75,.59,z),-PI/2.,1.47,.34,1.12,4-i,true)
	for y: float in [1.35,1.84]:
		part(room,Vector3(2.14,y,-2.),Vector3(.44,.055,3.1),WOOD,3)
		for i in 16:
			if i in [1,6,7,11] or (i>11 and y>1.5):
				continue
			var h := dice.randf_range(.12,.26)
			var z := -3.38+i*.18
			part(room,Vector3(2.12,y+h*.5+.03,z),Vector3(.13,h,.125),["795339","435858","b2aa8a"][i%3])
			part(room,Vector3(2.12,y+h+.04,z),Vector3(.1,.04,.1),BLACK)
			part(room,Vector3(2.05,y+h*.5+.03,z),Vector3(.108,h*.63,0),"feed"+str(i%4),4).rotation.y=-PI*.5
	# 안쪽의 큰 수조와 계산대
	part(room,Vector3(-.94,.45,-4.4),Vector3(2.39,.88,.95),"5e4b40",3)
	tank(Vector3(-.94,.91,-4.43),0.,2.34,1.04,.89,0)
	part(room,Vector3(-.94,2.03,-4.43),Vector3(2.43,.14,1.02),BLACK)
	part(room,Vector3(1.37,.49,-3.99),Vector3(1.79,.98,.47),WOOD,3)
	part(room,Vector3(1.37,1.,-3.99),Vector3(1.86,.07,.58),"bc8458",3)
	for i in 7:
		part(room,Vector3(.77,1.04+i*.023,-3.96),Vector3(.32,.021,.22),"c7ad7f" if i%2 else "836150").rotation.y=.07*i
	for i in 4:
		part(room,Vector3(.61+i*.47,1.87,-4.91),Vector3(.43,1.11,.04),"e79862",7)
	for i in 10:
		part(room,Vector3(1.36,1.34+i*.119,-4.86),Vector3(1.92,.042,.06),"694336",3)
	part(room,Vector3(1.59,2.44,-3.99),Vector3(.015,.61,.015),BLACK)
	part(room,Vector3(1.59,2.15,-3.99),Vector3(.39,.12,.36),"9e4625")
	part(room,Vector3(1.59,2.08,-3.99),Vector3(.3,.04,.28),"ffdda1",7)
	town.lamp(Vector3(1.59,1.97,-3.99),"ffcc89",2.4,2.4)
	person("master_polish",Vector3(1.26,0,-4.52),0.,0.)
	part(room,Vector3(-2.04,1.68,.22),Vector3(.52,1.23,0),"flag",4)
	part(room,Vector3(-2.04,2.31,.22),Vector3(.61,.023,.03),WOOD)

	# 작업대의 닳은 서랍과 세척용 뜰채
	for i in 5:
		var x := -1.86+i*.46
		part(room,Vector3(x,.45,-3.91),Vector3(.437,.77,.044),"654937",3)
		part(room,Vector3(x,.67,-3.868),Vector3(.134,.026,.044),BRASS)
	for i in 3:
		var x := .8+i*.555
		for y: float in [.27,.7]:
			part(room,Vector3(x,y,-3.733),Vector3(.532,.403,.055),"7c5239",3)
			part(room,Vector3(x,y+.096,-3.69),Vector3(.15,.038,.04),BLACK)
	for i in 3:
		var x := 1.84+.16*i
		part(room,Vector3(x,1.87,-4.32),Vector3(.15,.43,0),"net",4).rotation.z=.13*i
		part(room,Vector3(x,2.1,-4.49),Vector3(.025,.022,.38),BRASS)
	for i in 2:
		var tap := part(room,Vector3(2.25,1.15,-1.14-1.53*i),Vector3(.28,.036,.036),"9d9c80")
		part(room,tap.position+Vector3(-.135,-.045,0),Vector3(.04,.12,.04),BRASS)
	for z: float in [-.8,-2.45]:
		part(room,Vector3(1.14,.32,z),Vector3(.05,.45,1.13),"765844",3)
		for dz: float in [-.39,.39]:
			part(room,Vector3(1.104,.32,z+dz),Vector3(.026,.44,.045),BLACK)
	# 반대편에서도 문 위에 벽이 보이도록 한다.
	part(room,Vector3(0,2.38,-.128),Vector3(4.86,.76,.03),"386058",2)
	part(room,Vector3(0,2.04,-.17),Vector3(4.86,.087,.12),WOOD,3)
	part(room,Vector3(0,3.02,.29),Vector3(5.34,.081,.76),"244744")
	for x: float in [-1.58,1.58]:
		part(room,Vector3(x,2.96,.33),Vector3(.49,.054,.16),"ffe3ac",7)
		var bulb: OmniLight3D = town.lamp(Vector3(x,2.79,.39),"ffe4b6",1.8,2.4)
		bulb.light_cull_mask = STREET
		bulb.light_volumetric_fog_energy = 0.
	town.lamp(Vector3(0,1.42,.37),"86dcca",.73,2.7).light_cull_mask = STREET

func live(_delta: float,_at: Vector3) -> void:
	var t: float = town.clock
	for m: ShaderMaterial in ink.values():
		m.set_shader_parameter("now",t)
	for f: Array in school:
		var node: MeshInstance3D = f[0]
		var a: float = t*f[5]+f[4]
		var x: float = (.5*f[1]-.16)*sin(a)
		var y: float = f[2]*(.5+.22*sin(a*1.43+f[7]))
		var z: float = f[3]*.25*cos(a+f[7])
		node.position = Vector3(x,y,z)
		if f[6]:
			node.rotation = Vector3(-PI*.5,-atan2(-.25*f[3]*sin(a+f[7]),(.5*f[1]-.16)*cos(a)),0)
		else:
			# 방향을 바꿀 때는 얇은 옆면 대신 정면의 둥근 몸통이 보인다.
			var view := node.get_parent_node_3d().to_local(_at)-node.position
			var angle := atan2(view.x,view.z)
			node.rotation.y = angle+(0. if cos(a)>0. else PI)
			node.scale.x = .36+.64*smoothstep(0.,.36,absf(cos(a)))
			node.rotation.z = .1*cos(1.43*a+f[7])
	for b: Array in air:
		var a: float = t+b[2]
		b[0].position = Vector3(b[1].x+.02*sin(a*6.),.035+fposmod(a*.24,b[1].y-.08),b[1].z+.03*sin(a*3.))
