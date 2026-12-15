extends "res://Shop12.gd"
## 역 남쪽. 기존 지하도 옆 벤치와 철길 사이의 시야를 비운다.
const CENTER := Vector3(106.18,4.18,23.10)
const POST := "564034"
const WOOD := "966347"
const GREEN := "35625a"
const TRIM := "c2d2b5"
const SHADE := "2e4844"
const ZINC := "828b81"
const TREES := [
	["kaki",76.51,3.41,26.23,.92,.14],["kusu",81.5,3.52,25.96,.94,2.32],
	["kaki",85.97,3.72,26.42,1.07,2.35],["kusu",89.18,3.85,26.13,.77,1.28],
	["kaki",96.44,4.04,26.07,.94,1.56],["kaki",99.7,3.91,26.33,.74,.08],
	["kusu",111.38,3.14,25.94,1.16,.34],["kaki",114.84,3.02,24.88,1.03,1.56],
	["kaki",115.55,3.65,15.36,.9,1.78],["kusu",109.18,4.06,11.62,.92,1.58],
	["kaki",128.36,3.24,11.93,.92,.73],["kaki",118.28,3.99,5.72,.8,-1.01],
	["shrub",83.64,3.54,25.87,.84,.5],["ajisai",85.4,3.66,25.54,1.24,-.4],
	["shrub",87.52,3.78,25.82,.86,2.84],["shrub",90.54,3.89,25.94,1.06,.93],
	["shrub",95.84,4.08,25.62,.78,.61],["ajisai",97.53,3.97,26.06,1.23,1.04],
	["shrub",102.81,3.94,26.43,1.06,1.45],["shrub",110.04,3.48,24.3,.97,2.16],
	["ajisai",110.78,3.45,22.6,1.36,-.15],["shrub",111.68,3.28,22.44,.86,1.18],
	["shrub",114.64,3.06,19.87,.9,.28],["ajisai",114.29,3.11,18.93,1.18,2.1],
	["shrub",115.98,3.09,18.34,1.07,2.01],["shrub",116.91,3.08,17.83,1.16,1.01],
	["shrub",112.04,4.06,11.48,.76,.45],["ajisai",110.29,4.06,12.08,1.16,.79]]
const TRACK := [Vector2(72.4,25.16),Vector2(85.,18.31),Vector2(110.,3.92),Vector2(126.,-4.91)]
const BANK := [Vector2(69.,27.45),Vector2(108.,27.45),Vector2(113.,26.29),Vector2(115.,26.29),Vector2(128.,13.98),Vector2(134.,8.26)]
var masonry: Material
var tubes := {}
var bounds: Array[PackedVector2Array] = []
var posts := PackedVector3Array()
const TRUNKS := [Vector2(126.022,5.586),Vector2(112.421,6.514),Vector2(120.473,16.584),Vector2(93.23,16.33)]

func part_material(tint: String) -> Material:
	if tint==WOOD or tint==POST:
		return joinery(tint)
	if tint=="stone":
		return masonry
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint=="fbe3ac":
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.65
	return mat

func blocked(at: Vector2) -> bool:
	if absf(at.x-103.37)<.47 and absf(at.y-24.29)<.78:
		return true
	if at.x>103.41 and at.x<108.95 and at.y>22.06 and at.y<26.53:
		return true
	for trunk: Vector2 in TRUNKS:
		if at.distance_squared_to(trunk)<.34:
			return true
	for tree: Array in TREES:
		if at.distance_squared_to(Vector2(tree[1],tree[3]))<(.41 if tree[0]=="kusu" else .185):
			return true
	for path in bounds:
		for i in range(1,path.size()):
			if at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,path[i-1],path[i]))<.1024:
				return true
	return false

func build(wood: Texture2D,stone: Material,height_at: Callable) -> void:
	timber = wood
	masonry = stone
	load_type()
	edge(TRACK,false,height_at)
	edge(BANK,true,height_at)
	kiosk()
	finish_parts()
	finish_tubes(tubes,12)

func edge(points: Array,wall: bool,height_at: Callable) -> void:
	var previous := Vector3.ZERO
	var line := PackedVector2Array()
	for j in range(1,points.size()):
		var a: Vector2 = points[j-1]
		var b: Vector2 = points[j]
		var count := ceili(a.distance_to(b)/1.72)
		for i in range(0 if j==1 else 1,count+1):
			var flat := a.lerp(b,float(i)/count)
			var h: float = height_at.call(flat)
			if not is_finite(h):
				push_error("[town12] 남쪽 경계 지면 누락 %s"%flat)
				continue
			var p := Vector3(flat.x,h,flat.y)
			posts.append(p)
			if not line.is_empty():
				if wall:
					span(previous-Vector3.UP*.17,p-Vector3.UP*.17,.32,1.51,"stone")
					span(previous+Vector3.UP*.604,p+Vector3.UP*.604,.369,.105,"988e7e")
				else:
					span(previous-Vector3.UP*.087,p-Vector3.UP*.087,.16,.44,"8b8577")
					for y: float in [.36,.64,.97]:
						span(previous+Vector3.UP*y,p+Vector3.UP*y,.038,.041,GREEN)
			if not wall:
				piece(p+Vector3.UP*.52,Vector3(.067,.99,.067),GREEN)
				piece(p+Vector3.UP*.131,Vector3(.122,.13,.122),ZINC)
			previous = p
			line.append(flat)
	bounds.append(line)

# 창을 북쪽으로 내고, 뒤와 옆은 겹쳐 댄 판벽으로 막는다.
func kiosk() -> void:
	var p := CENTER
	piece(p+Vector3(0,-.371,1.32),Vector3(5.03,.62,3.95),"stone")
	piece(p+Vector3(0,-.032,1.32),Vector3(5.09,.064,4.01),"988e7e")
	piece(p+Vector3(0,1.36,3.05),Vector3(4.91,2.8,.14),POST)
	piece(p+Vector3(0,1.06,2.935),Vector3(4.73,2.12,.11),SHADE)
	piece(p+Vector3(0,2.71,1.5),Vector3(4.92,.14,3.14),POST)
	piece(p+Vector3(0,.82,-.04),Vector3(4.88,.14,.59),WOOD)
	piece(p+Vector3(0,.38,.12),Vector3(4.8,.76,.12),POST)
	for i in 30:
		piece(p+Vector3((i-14.5)*.16,.38,.044),Vector3(.147,.741,.041),WOOD)
	for side: float in [-1.,1.]:
		piece(p+Vector3(side*2.39,1.37,1.54),Vector3(.13,2.74,3.1),POST)
		for i in 16:
			piece(p+Vector3(side*2.463,.079+i*.17,1.54),Vector3(.034,.163,3.1),WOOD)
		for z: float in [0.,1.53,3.05]:
			piece(p+Vector3(side*2.43,1.39,z),Vector3(.148,2.82,.131),POST)
		piece(p+Vector3(side*2.49,1.57,1.45),Vector3(.062,1.27,1.84),SHADE)
		for i in 11:
			piece(p+Vector3(side*2.537,1.57,.57+i*.176),Vector3(.052,1.27,.036),WOOD)
		for y: float in [.94,1.93,2.2]:
			piece(p+Vector3(side*2.542,y,1.45),Vector3(.071,.052,1.89),POST)
		span(p+Vector3(side*2.36,1.73,-.06),p+Vector3(side*2.36,2.26,-.98),.046,.046,GREEN)
	# 뒤쪽 배달문과 들창, 빗물받이
	for i in 29:
		piece(p+Vector3((i-14)*.165,1.34,3.14),Vector3(.157,2.68,.046),WOOD)
	piece(p+Vector3(1.44,1.073,3.185),Vector3(.954,2.146,.068),POST)
	piece(p+Vector3(1.44,1.55,3.227),Vector3(.78,.92,.022),SHADE)
	piece(p+Vector3(1.78,.9,3.247),Vector3(.047,.266,.067),ZINC)
	piece(p+Vector3(-.84,1.75,3.192),Vector3(2.17,.72,.053),SHADE)
	for i in 8:
		piece(p+Vector3(-1.9+i*.302,1.75,3.24),Vector3(.044,.75,.055),POST)
	for y: float in [1.39,2.11]:
		piece(p+Vector3(-.84,y,3.24),Vector3(2.19,.052,.069),POST)
	piece(p+Vector3(0,2.701,3.374),Vector3(5.41,.118,.127),ZINC)
	tube(tubes,p+Vector3(-2.374,1.27,3.34),.048,2.8,ZINC)
	# 한쪽으로 기운 지붕과 돌출 차양.
	var tilt := Basis(Vector3.RIGHT,.11)
	piece(p+Vector3(0,2.97,1.46),Vector3(5.37,.164,3.83),GREEN,tilt)
	for i in 17:
		piece(p+Vector3((i-8)*.323,3.059,1.46),Vector3(.025,.043,3.83),SHADE,tilt)
	piece(p+Vector3(0,2.68,1.53),Vector3(4.99,.48,3.14),POST)
	piece(p+Vector3(0,2.82,-.096),Vector3(4.94,.615,.125),GREEN)
	letter("み な と 花 店",p+Vector3(0,2.84,-.164),.351,PAPER,PI,43.)
	for i in 17:
		var x := (i-8)*.302
		var tint := TRIM if i%3==0 else GREEN
		piece(p+Vector3(x,2.397,-.61),Vector3(.303,.054,1.24),tint,Basis(Vector3.RIGHT,-.221))
		piece(p+Vector3(x,2.175,-1.211),Vector3(.302,.181,.03),tint)
	for j in 3:
		piece(p+Vector3(0,.78+j*.53,2.65),Vector3(4.75,.05,.51),WOOD)
		for i in 10:
			var at := p+Vector3((i-4.5)*.441,.815+j*.53,2.62)
			tube(tubes,at+Vector3.UP*.122,.135,.244,["9b6645",TRIM,ZINC][(i+j)%3])
			tube(tubes,at+Vector3.UP*.246,.149,.038,POST)
	for x: float in [-1.79,1.79]:
		piece(p+Vector3(x,1.59,.19),Vector3(1.05,1.41,.05),SHADE)
		for i in 5:
			piece(p+Vector3(x+(i-2)*.254,1.6,.151),Vector3(.032,1.44,.048),WOOD)
		piece(p+Vector3(x,1.96,.143),Vector3(1.05,.038,.039),WOOD)
	for x: float in [-.94,.94]:
		var light := p+Vector3(x,2.16,.69)
		tube(tubes,light+Vector3.UP*.24,.008,.52,POST)
		tube(tubes,light,.151,.05,GREEN)
		tube(tubes,light-Vector3.UP*.043,.101,.046,"fbe3ac")
	for i in 8:
		bouquet(p+Vector3((i-3.5)*.476,.89,-.06),i)
	for side: float in [-1.,1.]:
		for i in 3:
			bouquet(p+Vector3(side*(1.19+.456*i),.0,-.426),i+(4 if side>0 else 7))
	for j in 3:
		var label := p+Vector3((j-1)*1.44,.98,-.284)
		piece(label+Vector3(0,-.046,.009),Vector3(.015,.127,.021),POST)
		piece(label,Vector3(.328,.151,.012),PAPER)
		letter(["季節の花","あじさい","ひまわり"][j],label+Vector3.FORWARD*.009,.063,INK,PI,9.)
	# 창 옆 선반의 작은 양철 물뿌리개
	var can := p+Vector3(-2.808,.25,1.19)
	tube(tubes,can,.164,.31,GREEN)
	tube(tubes,can+Vector3.UP*.154,.17,.022,ZINC)
	tube(tubes,can+Vector3.UP*.163,.15,.012,SHADE)
	span(can+Vector3.FORWARD*.116,can+Vector3(0,.261,-.51),.048,.048,GREEN)
	tube(tubes,can+Vector3(0,.263,-.513),.064,.065,ZINC,0.,-.99)
	for j in 12:
		var a := PI*j/12.
		var b := PI*(j+1)/12.
		span(can+Vector3(0,.147+.21*sin(a),.154*cos(a)),can+Vector3(0,.147+.21*sin(b),.154*cos(b)),.022,.022,GREEN)
	piece(can-Vector3.UP*.205,Vector3(.488,.10,1.15),WOOD)
	for z: float in [-.42,.42]:
		piece(can+Vector3(0,-.52,z),Vector3(.125,.62,.12),POST)
	piece(p+Vector3(0,.54,-.054),Vector3(1.02,.37,.045),SHADE)
	letter("季節の花束",p+Vector3(0,.54,-.082),.148,PAPER,PI,16.)

func bouquet(at: Vector3,index: int) -> void:
	var tint: String = [ZINC,GREEN,"a27452"][index%3]
	tube(tubes,at+Vector3.UP*.154,.143,.308,tint)
	tube(tubes,at+Vector3.UP*.294,.155,.042,TRIM)
	tube(tubes,at+Vector3.UP*.313,.131,.012,SHADE)
	var leaves := preload("res://Border12.gd").new()
	leaves.rng.seed = index+182
	for j in 21:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.4*j)
		leaves.leaf(axis*.045,axis,leaves.rng.randf_range(.17,.37),leaves.rng.randf_range(.06,.21),.034,Color("56824c"))
	for j in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,2.094*j+index)
		if index in [1,5,6,9]:
			sunflower(leaves,axis*.13+Vector3.UP*(.53+.123*cos(index+j*2.)),j)
		else:
			leaves.flower(axis*.123+Vector3.UP*(.34+.074*sin(index+j*2.)),Color(["f4db8d","e9897b","f9e8d7","90a6d9","d998b6"][index%5]))
	var plant := MeshInstance3D.new()
	plant.position = at+Vector3.UP*.3
	if at.y<CENTER.y+.1:
		# 아래 진열대 꽃은 창턱보다 낮게 잘라 잎과 꽃잎이 선반을 뚫지 않게 한다.
		plant.scale = Vector3(.83,.605,.83)
	plant.mesh = leaves.mesh_from_faces(.01,.013,.39)
	plant.visibility_range_end = 33.
	add_child(plant)

func sunflower(mesh: Border12,tip: Vector3,index: int) -> void:
	var leaf := Color("64732d")
	var stem := Vector3.RIGHT*.007
	mesh.face(-stem,stem,tip+stem,leaf,leaf)
	mesh.face(-stem,tip+stem,tip-stem,leaf,leaf)
	var frame := Basis(Vector3.UP,(index-1)*.48)*Basis(Vector3.RIGHT,.32)
	var core := Color("623420")
	for i in 19:
		var a := frame*Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/19.)
		var b := frame*Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/19.)
		var outer := tip+(a+b)*(.062+.006*sin(i*5.))
		var left := tip+a*.085
		var right := tip+b*.085
		mesh.face(tip-frame.z*.016,tip+a*.05,tip+b*.05,core,Color("8a5017"))
		mesh.face(tip+a*.05,left,right,Color("ec8e19"),Color("ffd34a"))
		mesh.face(tip+a*.05,right,tip+b*.05,Color("ec8e19"),Color("ffb721"))
		mesh.face(left,right,outer,Color("ffd34a"),Color("ffe77c"))
