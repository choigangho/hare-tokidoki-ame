extends "res://pixel/Shop.gd"
## 이발소 理容 しおかぜ 와 위층 기원 碁会所 烏鷺. 흰 잔타일을 붙인 콘크리트 이층집이다. 둘은 안에서 이어지지 않고 기원은 왼쪽의 제 계단으로만 오른다.
## 이발소의 볼거리는 벽을 따라 길게 이어진 거울이다. 거울 속 눈으로 방을 한 번 더 비추고(look_back), 창으로 든 볕은 거울에 되튀어 맞은편 벽에 걸린다(glint).
## 기원에서는 두 사람이 정말로 한 수씩 번갈아 둔다. 놓인 돌의 수는 손이 판에 닿는 때에 맞춰 는다(lay).
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [6.5,11.5,-1]
const WALK := [Vector2(8.20,-1.80),Vector2(8.20,-4.40),Vector2(8.62,-5.40),Vector2(8.62,-8.60),Vector2(8.62,-5.40),Vector2(8.20,-4.40),Vector2(8.20,-2.60),Vector2(7.05,-2.60),Vector2(7.05,-7.90),Vector2(8.25,-8.00),Vector2(8.25,-4.70),Vector2(8.25,-8.00),Vector2(7.05,-7.95),Vector2(7.05,-2.60),Vector2(8.20,-1.80),Vector2(5.0,-.40)]
const FILM := {"clock":10.,"take":[[0.,Vector3(5.60,1.60,.60),Vector3(9.20,2.90,-3.60)],[4.,Vector3(7.60,1.60,-.60),Vector3(9.40,2.00,-3.60)],[7.5,Vector3(8.30,1.60,-1.70),Vector3(8.90,1.50,-5.40)],[10.5,Vector3(8.20,1.60,-3.10),Vector3(9.60,1.35,-6.60)],[14.,Vector3(8.40,1.60,-4.60),Vector3(11.30,1.45,-5.60)],[19.,Vector3(8.62,1.60,-5.50),Vector3(11.40,1.40,-6.70)],[23.,Vector3(8.62,1.60,-6.90),Vector3(10.90,1.25,-6.10)],[27.,Vector3(8.62,1.60,-8.40),Vector3(10.80,1.40,-6.60)],[31.,Vector3(8.62,1.60,-7.20),Vector3(7.80,1.30,-4.60)],[33.4,Vector3(8.56,1.60,-5.10),Vector3(7.90,1.35,-2.60)],[35.,Vector3(8.25,1.60,-4.40),Vector3(8.20,1.50,-1.00)],[38.,Vector3(8.05,1.60,-2.55),Vector3(7.00,1.80,-3.60)],[40.5,Vector3(7.06,1.60,-2.60),Vector3(7.02,2.60,-6.40)],[42.2,Vector3(7.05,1.62,-3.85),Vector3(7.02,3.10,-7.20)],[47.,Vector3(7.05,4.50,-7.60),Vector3(7.20,4.60,-9.60)],[49.5,Vector3(7.60,4.50,-8.05),Vector3(9.60,4.10,-7.40)],[53.,Vector3(8.20,4.50,-7.70),Vector3(10.10,3.70,-6.30)],[58.,Vector3(8.45,4.50,-6.60),Vector3(10.05,3.60,-6.35)],[63.,Vector3(8.30,4.50,-5.80),Vector3(10.60,4.20,-4.60)],[68.,Vector3(8.40,4.50,-4.95),Vector3(10.05,3.60,-4.70)],[73.,Vector3(8.25,4.50,-5.60),Vector3(9.40,3.90,-9.40)]]}
const ROOM := 4096       # 가방 가게와 같은 층. 이웃과는 겹치지 않는다
const GO := 256          # 위층
const TWIN := 64         # 거울 속에만 보이는 것
const REAL := 128        # 거울에는 안 비치는 것(거울 속 짝이 따로 있다)
const LEFT := -1.36      # 이발소의 왼쪽 벽. 그 너머가 계단이다
const HALF := 2.44
const BACK := -6.3
const F2 := 2.90
const LID := 2.62
const TOP := 5.30
const PORCH := [-1.24,-.36]
const GLASS := Rect2(-5.15,1.02,4.20,1.02)      # 거울: z, y, 길이, 높이
const WAYS := [
	[-2.4,2.4,.7,.95,0.,0.,0],[-.98,-.62,-.85,.95,0.,0.,0],[-1.0,-.12,-1.35,-.62,0.,0.,0],[-.58,-.12,-5.75,-1.0,0.,0.,0],[-.58,1.6,-5.80,-5.55,0.,0.,0],
	[-2.14,-1.76,-.50,.95,0.,0.,0],[-2.14,-1.76,-4.12,-.45,F2,0.,12],[-2.2,-1.72,-4.95,-4.05,F2,F2,0],[-2.2,-.45,-4.95,-4.30,F2,F2,0],[-1.0,-.45,-5.6,-1.0,F2,F2,0]]
const GAMES := ["pddpqpddnqfccfqjjqkdiegfegefrhqqppporobhdicirdrfpgoipipkjckcidifihjjijjlklmmlnknfghgjgigjijkkimjmklmlojejdmnmpoqnplqmroknjninkplpmolomnnnmnolpkqjpkojniphogohqhpgrfrpnnlrikekgopqipjrjmomqkrjriqkppqordhfhgjekglemflgmgnqfminhmhngmfmgnfogkfkhooqornqnodpcqchjrcrbllljqlqmrkkjlkkkliohikhkhlhmjmhnrmpeofphim","pddpqpddnqfccfqjjqkdlcmeneocnblemglikjkkjjlkllcocneofperfbhcibhbgbhdjejfkhkglgkffrgphniominhngpgogphrhrrrqjljnknihjiljklfmflgnhoimmdoemfmhnfpfojfoeqgdidifhhgjhkgkfjjdkbobodgqfqofqgrergqfrdqdqcpbncldmbndmcgcicjbjciekekpkojoiphqhpiriqpcohpipkomnmooqormrlpmnnpogfhghfgeffqiqhrfefdeecebkiijikcrbqlhnimjjm","pddpqpddnqfccfqjjqkdenfmdoemcnqeofqgphqbrdneocpeqdepgqhpjpjrdfcgchcjdickbkcmdkqlrkpjnkmknidecedmcoeodnbocqcrdrfrhriphoffhglqpgpirjmrnrprrrrqqcbqeqerggheidokolpngrirhqgpiqkrlpnpjfiejelekflglfngnfmgminhoiohogmhegrnmjkckeifigkgjhlikkkmllknlnjolomqorqrqqppfogognkqhimfekdjelfjgjflgkriqhqirhrgrfqfndmdmcmefqldlcomplrmqorppqopnooobnbpcpbrkolmmmnm"]      # 둔 순서대로 가로세로 글자 둘씩
var floors: Array[Node3D] = []
var door: Node3D
var pole: Node3D
var ray: SpotLight3D
var glint: SpotLight3D
var dusk: SpotLight3D
var glass_view: SubViewport
var glass_eye: Camera3D
var twins: Array = []
var stones: Array = []
var hung_: Array[Node3D] = []
var tube_: OmniLight3D
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "barber"
	own = true
	deep = -BACK
	position = at
	name = "barber"
	dice.seed = 53
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|REAL|GO
	town.under.cull_mask |= ROOM|REAL|GO
	storey(1,0.,front_)
	storey(ROOM,1.35,shop_)
	storey(GO,1.15,stair_)
	storey(GO,1.15,club_)
	people_()
	mirror_()
	entrance()
	town.stage = town.street
	town.lamp_layers = 0
	town.bins = kept
	settle()

func storey(mask: int,ambient: float,make: Callable) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	floors.append(node)
	town.stage = node
	town.bins = {}
	town.lamp_layers = 7 if mask==1 else mask
	make.call(node)
	town.pack()
	if mask!=1:
		paint(node,mask,ambient)
	return node

func paint(node: Node,mask: int,ambient: float) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.layers = mask
			child.set_instance_shader_parameter("fold",Vector4(0,0,ambient,-2.))
		paint(child,mask,ambient)

func slab(title: String,at: Vector3,size_in: Vector3,flank := "") -> void:
	town.crate(title,flank if flank else title,at,size_in.z,0.,true,Vector2(size_in.x,size_in.y))

# o 는 뒤 왼쪽 아래 귀, r 은 앞에서 볼 때 오른쪽, out 은 앞. s 는 너비·높이·깊이
func block(title: String,o: Vector3,r: Vector3,out: Vector3,s: Vector3) -> void:
	var up := Vector3.UP
	var j := Vector2(dice.randf(),dice.randf())
	town.face(title,o+out*s.z+up*s.y,r,-up,Vector2(s.x,s.y),j)
	town.face(title,o+up*s.y,r,out,Vector2(s.x,s.z),j)
	town.face(title,o+out*s.z,r,-out,Vector2(s.x,s.z),j)
	town.face(title,o+up*s.y,out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+out*s.z+up*s.y,-out,-up,Vector2(s.z,s.y),j)

func bar(a: Vector3,b: Vector3,w := .03,title := "rb_iron") -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	for k: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		town.face(title,b+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,a.distance_to(b)),Vector2(dice.randf(),dice.randf()))

# a 에서 b 로 가는 벽을 오른쪽이 b 가 되게 본다. gaps 는 [시작, 끝, 아래, 위]
func wall(title: String,a: Vector2,b: Vector2,y0: float,y1: float,gaps := []) -> void:
	var l := a.distance_to(b)
	var r := Vector3(b.x-a.x,0,b.y-a.y)/l
	var put := func(s: float,e: float,lo: float,hi: float) -> void:
		if e-s>.001 and hi-lo>.001:
			town.face(title,Vector3(a.x,hi,a.y)+r*s,r,Vector3.DOWN,Vector2(e-s,hi-lo),Vector2(s,y1-hi))
	var x := 0.
	for g: Array in gaps:
		put.call(x,g[0],y0,y1)
		put.call(g[0],g[1],g[3],y1)
		put.call(g[0],g[1],y0,g[2])
		x = g[1]
	put.call(x,l,y0,y1)

func deck(title: String,x0: float,x1: float,z0: float,z1: float,y: float) -> void:
	town.face(title,Vector3(x0,y,z0),Vector3.RIGHT,Vector3.BACK,Vector2(x1-x0,z1-z0),Vector2(x0+3.,z0+12.))

func once(title: String,at: Vector3,r: Vector3,d: Vector3,s := Vector2.ZERO) -> void:
	town.face(title,at,r,d,s if s!=Vector2.ZERO else town.extent(title),Vector2.ZERO,null,Vector2i.ONE,true)

func piece(at: Vector3,turned: float,make: Callable) -> Node3D:
	var before: Node3D = town.stage
	var kept: Dictionary = town.bins
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turned
	before.add_child(node)
	town.stage = node
	town.bins = {}
	make.call()
	town.pack()
	town.stage = before
	town.bins = kept
	return node

func pane(at: Vector3,right: Vector3,size_in: Vector2,parent: Node3D) -> void:
	var mesh := QuadMesh.new()
	mesh.size = size_in
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.basis = Basis(right,Vector3.UP,right.cross(Vector3.UP))
	node.position = at+right*size_in.x*.5+Vector3.DOWN*size_in.y*.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/sheen.gdshader")
	mat.set_shader_parameter("across",town.skin("yo_across").get_shader_parameter("art"))
	mat.set_shader_parameter("out_way",node.global_basis.z.normalized())
	node.material_override = mat
	node.layers = 1

func sheet_(title: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var x := (b-a).normalized()
	var n := (b-a).cross(d-a).normalized()
	var y := x.cross(n)
	var s: Vector2 = town.extent(title)
	var v := [a,b,c,d]
	for i: int in [0,2,1,0,3,2]:
		var o: Vector3 = v[i]-a
		tool.set_normal(n)
		tool.set_tangent(Plane(x,1.))
		tool.set_uv(Vector2(o.dot(x)/s.x,1.-absf(o.dot(y))/s.y))
		tool.add_vertex(v[i])

# 돌려 깎은 것. prof 는 [높이, 반지름] 을 아래에서 위로
func lathe(title: String,at: Vector3,prof: Array) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	const N := 16
	var h: float = maxf(prof[-1][0]-prof[0][0],.001)
	for j in prof.size()-1:
		for i in N:
			var v := []
			for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
				var t: float = TAU*k[1]/N
				var o := Vector3(cos(t),0,-sin(t))
				var slant: float = prof[j][1]-prof[j+1][1]
				v.append([at+o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],(o*maxf(prof[j+1][0]-prof[j][0],.0001)+Vector3.UP*slant).normalized(),Vector2(k[1]/float(N),1.-(prof[k[0]][0]-prof[0][0])/h)])
			for q: int in [0,2,1,0,3,2]:
				tool.set_normal(v[q][1])
				tool.set_tangent(Plane(Vector3(-sin(TAU*i/N),0,-cos(TAU*i/N)),1.))
				tool.set_uv(v[q][2])
				tool.add_vertex(v[q][0])

func rail(a: Vector3,b: Vector3) -> void:
	var up := Vector3.UP
	bar(a+up*.92,b+up*.92,.055,"rb_wood")
	bar(a+up*.12,b+up*.12,.022)
	var n := int(a.distance_to(b)/.13)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		bar(p,p+up*.92,.05 if i%n==0 else .016,"rb_wood" if i%n==0 else "rb_iron")

func bottle(kind: int,at: Vector3) -> void:
	var n := "rb_bottle%d"%kind
	var s: Vector2 = town.extent(n)
	for k in 2:
		var b := Basis(Vector3.UP,k*PI*.5+.3)
		once(n,at-b.x*s.x*.5+Vector3.UP*s.y,b.x,Vector3.DOWN)

func tubelight(at: Vector3,way: Vector3,l: float) -> void:
	var out := way.cross(Vector3.UP)
	block("rb_china",at-way*l*.5-out*.09+Vector3.UP*.03,way,out,Vector3(l,.05,.18))
	for side: float in [-1.,1.]:
		once("rb_tube",at-way*l*.5*side+out*.03*side+Vector3.UP*.03,way*side,(Vector3.DOWN-out*side*.6).normalized(),Vector2(l,.06))

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	wall("rb_tile",Vector2(-2.5,0),Vector2(2.5,0),2.78,6.30,[[1.02,4.82,3.72,4.96]])
	wall("rb_tile",Vector2(-2.5,0),Vector2(2.5,0),0.,2.78,[[.14,1.02,0.,2.30],[1.24,2.16,0.,2.34],[2.32,4.84,.72,2.34]])
	# 두 줄로 두른 짙은 띠와 콘크리트 차양
	for y: float in [3.40,5.12]:
		slab("rb_band",Vector3(0,y,.02),Vector3(5.0,.20,.06))
	slab("rb_conc",Vector3(.52,2.48,.50),Vector3(3.95,.14,1.02))
	slab("rb_iron",Vector3(.52,2.47,1.02),Vector3(3.97,.022,.025))
	slab("rb_conc",Vector3(-1.95,2.36,.20),Vector3(1.10,.10,.42))
	slab("rb_conc",Vector3(0,6.24,.10),Vector3(5.0,.22,.34))
	# 문간의 옥색 턱
	wall("rb_mint",Vector2(-.24,.03),Vector2(2.42,.03),0.,.70)
	slab("rb_conc",Vector3(1.09,.68,.06),Vector3(2.66,.05,.16))
	deck("rb_steel",PORCH[0],PORCH[1],-.12,.06,.022)
	once("rb_window",Vector3(-.17,2.33,-.03),Vector3.RIGHT,Vector3.DOWN,Vector2(2.52,1.62))
	pane(Vector3(-.12,2.28,-.05),Vector3.RIGHT,Vector2(2.42,1.52),node)
	# 위층의 쇠창틀 넷
	for i in 4:
		once("rb_sash",Vector3(-1.48+i*.95,4.95,-.02),Vector3.RIGHT,Vector3.DOWN,Vector2(.95,1.23))
		if i!=2:
			pane(Vector3(-1.44+i*.95,4.92,-.03),Vector3.RIGHT,Vector2(.87,1.16),node)
	slab("rb_conc",Vector3(.42,3.66,.08),Vector3(3.9,.06,.20))
	# 세로 간판과 계단 안내
	var s: Vector2 = town.extent("rb_gosign")
	town.crate("rb_gosign","rb_wood",Vector3(-2.12,3.30,.46),.09,PI*.5,true)
	town.crate("rb_gosign","rb_wood",Vector3(-2.30,3.30,.46),.09,-PI*.5,false)
	for y: float in [3.42,5.1]:
		bar(Vector3(-2.2,y,0),Vector3(-2.2,y,.50),.03)
	town.crate("rb_upsign","rb_wall",Vector3(-1.94,1.92,.05),.02,0.,false)
	town.lamp(Vector3(-1.9,2.15,.75),"ffd9a4",.9,2.4)
	town.lamp(Vector3(.9,2.30,1.1),"ffe6c4",1.0,3.2)
	town.lamp(Vector3(-1.2,4.4,1.5),"ffdcae",1.0,3.4)
	# 도는 기둥
	for k: Array in [[1.06,.075],[2.10,.075]]:
		lathe("rb_steel",Vector3(-.30,k[0],.18),[[-.02,.03],[0.,k[1]],[.07,k[1]],[.10,.045],[.12,.01]])
	bar(Vector3(-.30,1.10,.02),Vector3(-.30,1.10,.18),.03,"rb_steel")
	bar(Vector3(-.30,2.13,.02),Vector3(-.30,2.13,.18),.03,"rb_steel")
	pole = piece(Vector3(-.30,1.16,.18),0.,func() -> void:
		lathe("rb_pole",Vector3.ZERO,[[0.,.058],[.92,.058]]))
	town.lamp(Vector3(-.30,1.62,.42),"ffdcc8",.45,1.2)
	# 앞에 내놓은 화분과 널어 둔 수건
	for i in 6:
		once("rb_towel",Vector3(.42+i*.30,1.04+.0,.66),Vector3.RIGHT,Vector3.DOWN,Vector2(.27,.42))
	for x: float in [.36,2.24]:
		bar(Vector3(x,0,.50),Vector3(x,1.05,.66),.022,"rb_steel")
		bar(Vector3(x,0,.84),Vector3(x,1.05,.66),.022,"rb_steel")
	bar(Vector3(.36,1.05,.66),Vector3(2.24,1.05,.66),.018,"rb_steel")

# ---- 이발소
func shop_(_node: Node3D) -> void:
	const Z := -.06
	deck("rb_floor",LEFT,HALF,BACK,Z,.02)
	deck("rb_ceil",LEFT-.2,HALF+.2,BACK,.0,LID)
	wall("rb_wall",Vector2(LEFT,Z),Vector2(LEFT,BACK),1.0,LID)
	wall("rb_mint",Vector2(LEFT,Z),Vector2(LEFT,BACK),0.,1.0)
	wall("rb_wall",Vector2(HALF,BACK),Vector2(HALF,Z),1.0,LID)
	wall("rb_mint",Vector2(HALF,BACK),Vector2(HALF,Z),0.,1.0)
	wall("rb_wall",Vector2(LEFT,BACK),Vector2(HALF,BACK),1.0,LID)
	wall("rb_mint",Vector2(LEFT,BACK),Vector2(HALF,BACK),0.,1.0)
	wall("rb_wall",Vector2(HALF,-.02),Vector2(LEFT,-.02),0.,LID,[[.10,2.62,.72,2.34],[2.80,3.70,0.,2.34]])
	for k: Array in [[LEFT+.012,Vector3.FORWARD,Z],[HALF-.012,Vector3.BACK,BACK]]:
		once("rb_steel",Vector3(k[0],1.03,k[2]),k[1],Vector3.DOWN,Vector2(Z-BACK,.05))
	# 거울 밑으로 길게 이어진 대. 세면대 셋
	slab("rb_wood",Vector3(HALF-.17,.52,-3.05),Vector3(.32,.30,4.3))
	slab("rb_china",Vector3(HALF-.18,.82,-3.05),Vector3(.36,.035,4.34))
	for i in 9:
		slab("rb_iron",Vector3(HALF-.335,.70,-1.14-i*.48),Vector3(.012,.02,.12))
		slab("rb_iron",Vector3(HALF-.335,.54,-1.38-i*.48),Vector3(.008,.26,.008))
	for i in 3:
		var z := -1.65-i*1.40
		block("rb_china",Vector3(HALF-.44,.70,z-.22),Vector3.BACK,Vector3.RIGHT,Vector3(.44,.16,.42))
		deck("rb_steel",HALF-.40,HALF-.10,z-.17,z+.17,.863)
		bar(Vector3(HALF-.07,.86,z),Vector3(HALF-.07,1.00,z),.025,"rb_steel")
		bar(Vector3(HALF-.07,1.0,z),Vector3(HALF-.21,.97,z),.02,"rb_steel")
		lathe("rb_steel",Vector3(HALF-.25,.10,z),[[0.,.035],[.60,.035]])
		var n := 0
		for d: float in [-.54,-.45,-.36,.34,.42,.51,.60]:
			n += 1
			if (i+n)%7!=3:
				bottle((i*2+n)%5,Vector3(HALF-.13-.04*(n%2),.855,z+d))
		var s: Vector2 = town.extent("rb_combs")
		for b: Vector3 in [Vector3.BACK,Vector3.RIGHT]:
			once("rb_combs",Vector3(HALF-.17,.855+s.y,z+.27)-b*s.x*.5,b,Vector3.DOWN)
	# 거울 테와 위쪽 등
	var m := GLASS
	for y: float in [m.position.y-.035,m.end.y]:
		slab("rb_steel",Vector3(HALF-.02,y,m.get_center().x),Vector3(.045,.035,m.size.x+.07))
	for i in 4:
		slab("rb_steel",Vector3(HALF-.02,m.position.y,m.position.x+i*m.size.x/3.),Vector3(.045,m.size.y,.035))
	for i in 3:
		tubelight(Vector3(HALF-.16,2.20,-1.65-i*1.40),Vector3.FORWARD,.95)
	town.lamp(Vector3(HALF-.55,2.12,-1.8),"f4efdc",.8,2.6)
	tube_ = town.lamp(Vector3(HALF-.55,2.12,-4.3),"f4efdc",.8,2.6)
	town.lamp(Vector3(-.4,2.30,-2.9),"ffe6c4",.75,3.2,true)
	tubelight(Vector3(.30,LID-.09,-2.9),Vector3.FORWARD,1.2)
	# 의자 셋
	for i in 3:
		seat(Vector3(1.14,.02,-1.65-i*1.40),i==2)
	# 기다리는 자리: 긴 의자, 잡지 꽂이, 머리 모양 그림, 요금표
	slab("rb_bench",Vector3(LEFT+.26,.38,-2.55),Vector3(.46,.10,1.72))
	block("rb_bench",Vector3(LEFT+.02,.52,-1.69),Vector3.FORWARD,Vector3.RIGHT,Vector3(1.72,.40,.08))
	for z: float in [-1.78,-3.32]:
		for x: float in [.08,.44]:
			slab("rb_steel",Vector3(LEFT+x,.02,z),Vector3(.035,.37,.035))
	once("rb_styles",Vector3(LEFT+.02,1.98,-1.62),Vector3.FORWARD,Vector3.DOWN)
	once("rb_price",Vector3(LEFT+.02,2.10,-3.05),Vector3.FORWARD,Vector3.DOWN)
	slab("rb_wood",Vector3(LEFT+.10,.02,-3.92),Vector3(.18,.86,.68))
	once("rb_mags",Vector3(LEFT+.20,.86,-3.62),Vector3.FORWARD,Vector3.DOWN)
	slab("rb_iron",Vector3(LEFT+.17,.88,-3.72),Vector3(.10,.02,.16))
	once("rb_clock",Vector3(-.10,2.36,BACK+.03),Vector3.RIGHT,Vector3.DOWN)
	# 안쪽: 수건 찜기, 가위 소독기, 접은 수건, 커튼 친 안채 문
	slab("rb_wood",Vector3(1.55,.02,BACK+.24),Vector3(1.70,.80,.44))
	slab("rb_china",Vector3(1.55,.82,BACK+.24),Vector3(1.74,.03,.48))
	town.crate("rb_steamer","rb_steel",Vector3(1.05,.85,BACK+.22),.34,0.,false)
	town.crate("rb_uv","rb_steel",Vector3(1.62,.85,BACK+.24),.24,0.,false)
	town.lamp(Vector3(1.62,1.05,BACK+.52),"b89ad0",.35,.9)
	for i in 5:
		slab("rb_china",Vector3(2.12,.85+i*.045,BACK+.22),Vector3(.34-.01*(i%2),.04,.24))
	for i in 3:
		once("rb_towel",Vector3(.98+i*.30,1.86,BACK+.05),Vector3.RIGHT,Vector3.DOWN,Vector2(.26,.40))
	bar(Vector3(.90,1.86,BACK+.05),Vector3(1.90,1.86,BACK+.05),.016,"rb_steel")
	slab("rb_wood",Vector3(-.80,2.04,BACK+.03),Vector3(.92,.07,.08))
	for x: float in [-1.24,-.36]:
		slab("rb_wood",Vector3(x,.02,BACK+.03),Vector3(.07,2.05,.08))
	once("rb_bench",Vector3(-1.20,2.02,BACK+.05),Vector3.RIGHT,Vector3.DOWN,Vector2(.42,1.86))
	once("rb_bench",Vector3(-.80,2.02,BACK+.04),Vector3.RIGHT,Vector3.DOWN,Vector2(.42,1.90))
	# 바닥에 떨어진 머리카락과 빗자루
	for i in 46:
		var a := dice.randf()*TAU
		var r := .30+.34*sqrt(dice.randf())
		var c := Vector3(1.10+cos(a)*r,.024,-3.05+sin(a)*r)
		town.face("rb_iron",c,Vector3(cos(a*3.),0,sin(a*3.)),Vector3(-sin(a*3.),0,cos(a*3.)),Vector2(dice.randf_range(.02,.05),.008))
	bar(Vector3(LEFT+.10,.04,-5.30),Vector3(LEFT+.05,1.35,-5.42),.022,"rb_wood")
	slab("rb_table",Vector3(LEFT+.13,.02,-5.28),Vector3(.10,.16,.24))
	# 창으로 드는 낮은 볕과, 거울에 되튀어 맞은편 벽에 걸린 볕
	ray = beam(Vector3(-3.0,3.5,5.6),Vector3(2.0,.95,-1.6),14.,3.3,ROOM|REAL|TWIN,ROOM)
	glint = beam(Vector3(7.4,2.7,.2),Vector3(LEFT,1.38,-4.30),9.,3.4,ROOM|REAL|TWIN,REAL)
	glint.light_projector = town.skin("rb_glint").get_shader_parameter("art")
	glint.light_volumetric_fog_energy = 0.

func beam(from: Vector3,to: Vector3,angle: float,energy: float,mask: int,casters: int) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.transform = Transform3D(Basis.IDENTITY,from).looking_at(to,Vector3.UP)
	l.light_color = Color("ffc486")
	l.light_energy = energy
	l.spot_range = 15.
	l.spot_angle = angle
	l.spot_attenuation = .1
	l.spot_angle_attenuation = .3
	l.light_cull_mask = mask
	l.shadow_caster_mask = casters
	l.shadow_enabled = true
	l.shadow_bias = .02
	l.shadow_blur = .6
	l.light_volumetric_fog_energy = 1.
	town.stage.add_child(l)
	return l

# 이발 의자. 동쪽 거울을 본다. low 는 등을 눕힌 것
func seat(at: Vector3,low := false) -> void:
	lathe("rb_steel",at,[[0.,.30],[.03,.30],[.05,.24],[.07,.10],[.10,.085],[.34,.085],[.36,.16],[.38,.16]])
	block("rb_china",at+Vector3(-.27,.36,-.27),Vector3.BACK,Vector3.RIGHT,Vector3(.54,.07,.56))
	block("rb_hide",at+Vector3(-.24,.43,-.24),Vector3.BACK,Vector3.RIGHT,Vector3(.48,.12,.52))
	for z: float in [-.31,.25]:
		block("rb_china",at+Vector3(-.26,.40,z),Vector3.BACK,Vector3.RIGHT,Vector3(.06,.24,.50))
		block("rb_hide",at+Vector3(-.26,.64,z-.01),Vector3.BACK,Vector3.RIGHT,Vector3(.08,.045,.46))
		block("rb_steel",at+Vector3(.20,.44,z+.01),Vector3.BACK,Vector3.RIGHT,Vector3(.04,.18,.03))
	var lean := .74 if low else .20
	var up := Vector3(-sin(lean),cos(lean),0)
	var out := Vector3(cos(lean),sin(lean),0)
	var o := at+Vector3(-.26,.50,0)
	for k: Array in [["rb_hide",.0,.58,.46,.09],["rb_hide",.62,.17,.26,.08]]:
		var a: Vector3 = o+up*(k[1]+k[2])-Vector3.BACK*k[3]*.5
		sheet_(k[0],a+Vector3.BACK*k[3]+out*.02,a+out*.02,a+out*.02-up*k[2],a+Vector3.BACK*k[3]+out*.02-up*k[2])
		sheet_("rb_hide",a-out*k[4],a+Vector3.BACK*k[3]-out*k[4],a+Vector3.BACK*k[3]-out*k[4]-up*k[2],a-out*k[4]-up*k[2])
		for z: float in [0.,k[3]]:
			var q := a+Vector3.BACK*z
			sheet_("rb_steel",q+out*.02,q-out*k[4],q-out*k[4]-up*k[2],q+out*.02-up*k[2])
			sheet_("rb_steel",q-out*k[4],q+out*.02,q+out*.02-up*k[2],q-out*k[4]-up*k[2])
		sheet_("rb_steel",a-out*k[4],a+Vector3.BACK*k[3]-out*k[4],a+Vector3.BACK*k[3]+out*.02,a+out*.02)
	for z: float in [-.08,.08]:
		bar(o+up*.56+Vector3(0,0,z)-out*.03,o+up*.66+Vector3(0,0,z)-out*.03,.016,"rb_steel")
	# 발판
	bar(at+Vector3(.26,.40,-.12),at+Vector3(.52,.20,-.12),.03,"rb_steel")
	bar(at+Vector3(.26,.40,.12),at+Vector3(.52,.20,.12),.03,"rb_steel")
	slab("rb_steel",at+Vector3(.54,.17,0),Vector3(.20,.025,.38))
	# 높이를 맞추는 손잡이
	bar(at+Vector3(-.02,.30,.10),at+Vector3(-.10,.26,.42),.022,"rb_steel")

func people_() -> void:
	town.stage = floors[1]
	for k: Array in [["snipper_trim",Vector3(.60,.02,-3.05),PI*.5,.1],["shorn_sit",Vector3(1.14,.02,-3.05),PI*.5,.0],["steamy_rest",Vector3(1.10,.02,-4.45),PI*.5,.0],["waiter__news",Vector3(LEFT+.30,.02,-2.35),PI*.5,.4]]:
		for twin in 2:
			var node: MeshInstance3D = town.actor(k[0],k[1],k[2],k[3])
			node.layers = TWIN if twin else REAL
			node.set_instance_shader_parameter("fold",Vector4(0,0,1.35,-2.))
			if twin:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				twins.append(node)

# 긴 거울. 거울 뒤로 뒤집은 자리에서 방을 한 번 더 찍는다
func mirror_() -> void:
	glass_view = SubViewport.new()
	glass_view.size = Vector2i(1120,272)
	glass_view.msaa_3d = Viewport.MSAA_2X
	glass_view.positional_shadow_atlas_size = 2048
	glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	town.world.add_child(glass_view)
	glass_view.world_3d = town.world.find_world_3d()
	glass_eye = Camera3D.new()
	glass_eye.cull_mask = ROOM|TWIN|7
	glass_eye.rotation.y = PI*.5
	glass_view.add_child(glass_eye)
	var quad := QuadMesh.new()
	quad.size = GLASS.size
	var node := MeshInstance3D.new()
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/mirror.gdshader")
	mat.set_shader_parameter("room",glass_view.get_texture())
	node.material_override = mat
	node.position = Vector3(HALF-.015,GLASS.get_center().y,GLASS.get_center().x)
	node.rotation.y = -PI*.5
	node.layers = REAL
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floors[1].add_child(node)

func look_back(p: Vector3) -> void:
	var plane := HALF-.015
	var d := plane-p.x
	var shown := d>.05 and p.z<2.6 and p.z>BACK and p.x>-3.5 and p.y<2.6
	glass_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	var behind := Vector3(plane*2.-p.x,p.y,p.z)
	if shown:
		var c := GLASS.get_center()
		glass_eye.global_position = to_global(behind)
		glass_eye.set_frustum(GLASS.size.y,Vector2(-(c.x-p.z),c.y-p.y),d,40.)
	for node: Node3D in twins:
		node.set_meta("from",to_global(behind))

# ---- 기원으로 오르는 제 계단
func stair_(_node: Node3D) -> void:
	const N := 12
	const W := .98
	for i in N:
		var y := F2/N*(i+1)
		var z := -.50-.3017*i
		var a := Vector3(-2.42,y,z)
		town.face("rb_stair",a,Vector3.RIGHT,Vector3.DOWN,Vector2(W,F2/N))
		if i<N-1:
			once("rb_stair",a+Vector3(0,0,-.3017),Vector3.RIGHT,Vector3.BACK,Vector2(W,.3017))
	deck("rb_conc",-2.42,-1.44,-.52,.02,.021)
	wall("rb_gowall",Vector2(-2.42,.0),Vector2(-2.42,BACK),0.,TOP)
	wall("rb_gowall",Vector2(-1.44,-4.12),Vector2(-1.44,.0),0.,F2)
	wall("rb_gowall",Vector2(-1.44,-.02),Vector2(-2.42,-.02),0.,F2,[[.06,.92,0.,2.30]])
	sheet_("rb_wood",Vector3(-2.40,1.25,-.40),Vector3(-2.40,F2+1.05,-4.0),Vector3(-2.40,F2+.95,-4.0),Vector3(-2.40,1.15,-.40))
	bar(Vector3(-1.50,.95,-.45),Vector3(-1.50,F2+.86,-4.05),.045,"rb_wood")
	for i in 5:
		bar(Vector3(-1.45,1.25+i*.62,-.80-i*.72),Vector3(-1.50,1.25+i*.62,-.80-i*.72),.03)
	once("rb_rule",Vector3(-2.41,2.10,-.72),Vector3.FORWARD,Vector3.DOWN)
	town.lamp(Vector3(-1.93,2.6,-1.5),"ffcf90",.7,2.4)

# ---- 기원
func club_(_node: Node3D) -> void:
	const Z := -.05
	deck("rb_gofloor",-1.44,HALF,BACK,Z,F2)
	deck("rb_gofloor",-2.42,-1.44,BACK,-4.12,F2)
	deck("rb_gofloor",-2.42,-1.44,-1.30,Z,F2)
	deck("rb_goceil",-2.5,HALF+.1,BACK,.0,TOP)
	wall("rb_gowall",Vector2(HALF,BACK),Vector2(HALF,Z),F2,TOP)
	wall("rb_gowall",Vector2(-2.42,BACK),Vector2(HALF,BACK),F2,TOP)
	wall("rb_gowall",Vector2(HALF,-.02),Vector2(-2.42,-.02),F2,TOP,[[.12,3.92,3.72,4.96]])
	wall("rb_dado",Vector2(HALF-.02,BACK),Vector2(HALF-.02,Z),F2,F2+.86)
	wall("rb_dado",Vector2(-2.42,BACK+.02),Vector2(HALF,BACK+.02),F2,F2+.86)
	wall("rb_dado",Vector2(HALF,-.05),Vector2(-2.42,-.05),F2,3.70)
	slab("rb_wood",Vector3(.42,3.70,-.10),Vector3(3.9,.05,.20))
	rail(Vector3(-1.42,F2,-4.10),Vector3(-1.42,F2,-1.30))
	rail(Vector3(-1.42,F2,-1.30),Vector3(-2.40,F2,-1.30))
	# 판 셋. 앞의 둘은 두는 중이고 안쪽은 막 끝난 판이다
	for i in 3:
		var z := -1.38-i*1.55
		var c := Vector3(1.02,F2,z)
		slab("rb_table",c+Vector3(0,.60,0),Vector3(1.0,.045,.72))
		for x: float in [-.44,.44]:
			for dz: float in [-.30,.30]:
				slab("rb_wood",c+Vector3(x,0,dz),Vector3(.055,.60,.055))
			slab("rb_wood",c+Vector3(x,.14,0),Vector3(.035,.05,.56))
		slab("rb_wood",c+Vector3(0,.645,0),Vector3(.45,.055,.42))
		town.face("rb_goban",c+Vector3(.24,.702,-.21),Vector3.BACK,Vector3.LEFT,town.extent("rb_goban"),Vector2.ZERO,null,Vector2i.ONE,true)
		for side: float in [-1.,1.]:
			lathe("rb_bowl",c+Vector3(side*.33,.645,side*.27),[[0.,.045],[.03,.066],[.06,.066],[.085,.05]])
			lathe("rb_bowl",c+Vector3(side*.40,.645,-side*.20),[[0.,.045],[.012,.052]])
			chair_(c+Vector3(side*.80,0,0),side)
		for b: Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			once("rb_cup",c+Vector3(-.40,.72,.12)-b*.038,b,Vector3.DOWN,Vector2(.076,.075))
		stones.append(lay(c+Vector3(.24,.708,-.21),i))
		hung_.append(piece(Vector3(c.x,TOP,z),0.,func() -> void:
			slab("rb_iron",Vector3(0,-.62,0),Vector3(.012,.62,.012))
			town.loose("rb_shade",Vector3(0,-1.0,0))
			town.lamp(Vector3(0,-1.02,0),"ffd59a",1.0 if i<2 else .6,2.4,i==1)))
	town.actor("igo_a_black",Vector3(.24,F2,-1.38),PI*.5,.0)
	town.actor("igo_b_white",Vector3(1.80,F2,-1.38),-PI*.5,.5)
	town.actor("igo_c_black",Vector3(.24,F2,-2.93),PI*.5,.25)
	town.actor("igo_d_white",Vector3(1.80,F2,-2.93),-PI*.5,.75)
	town.actor("igo_f_think",Vector3(.24,F2,-4.48),PI*.5,.3)
	town.actor("igo_e_watch",Vector3(1.05,F2,-3.72),PI*.02,.2)
	# 이름표, 족자, 시계, 책꽂이, 찻주전자
	once("rb_ranks",Vector3(HALF-.03,5.02,-4.30),Vector3.BACK,Vector3.DOWN,Vector2(3.0,1.56)*.80)
	once("rb_scroll",Vector3(HALF-.03,5.08,-5.20),Vector3.BACK,Vector3.DOWN,town.extent("rb_scroll")*.86)
	once("rb_clock",Vector3(.10,5.10,BACK+.04),Vector3.RIGHT,Vector3.DOWN)
	town.crate("rb_books","rb_wood",Vector3(1.55,F2+.80,BACK+.16),.24,0.,false)
	slab("rb_wood",Vector3(.95,F2,BACK+.26),Vector3(2.3,.78,.46))
	slab("rb_table",Vector3(.95,F2+.78,BACK+.26),Vector3(2.36,.03,.50))
	town.loose("rb_kettle",Vector3(.30,F2+.81,BACK+.26))
	for i in 5:
		for b: Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			once("rb_cup",Vector3(.58+i*.10,F2+.885,BACK+.20+.07*(i%3))-b*.038,b,Vector3.DOWN,Vector2(.076,.075))
	once("rb_rule",Vector3(-.62,4.90,BACK+.03),Vector3.RIGHT,Vector3.DOWN)
	chair_(Vector3(-1.95,F2,-5.60),1.)
	town.lamp(Vector3(-1.2,4.7,-5.0),"ffcf90",.75,2.8)
	# 창으로 드는 볕. 판 위에 돌 그림자가 길게 눕는다
	dusk = beam(Vector3(-3.6,7.2,5.2),Vector3(1.05,F2+.5,-1.9),15.,5.,GO,GO)

func chair_(at: Vector3,side: float) -> void:
	slab("rb_pad",at+Vector3(0,.42,0),Vector3(.40,.055,.40))
	for x: float in [-.17,.17]:
		for z: float in [-.17,.17]:
			bar(at+Vector3(x*1.1,0,z*1.1),at+Vector3(x,.42 if x*side<0. else .86,z),.032,"rb_wood")
	for y: float in [.62,.80]:
		slab("rb_wood",at+Vector3(side*.17,y,0),Vector3(.025,.07,.36))

# 바둑돌. 둔 순서대로 놓여 있고 보이는 수만 바꾼다. o 는 판의 귀
func lay(o: Vector3,n: int) -> Array:
	var game_: String = GAMES[n]
	var pair := []
	for k in 2:
		var mesh := CylinderMesh.new()
		mesh.top_radius = .0072
		mesh.bottom_radius = .0102
		mesh.height = .0075
		mesh.radial_segments = 8
		mesh.rings = 0
		mesh.material = town.skin("rb_white" if k else "rb_black")
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = game_.length()/4
		for i in many.instance_count:
			var q := (i*2+k)*2
			var u := (game_.unicode_at(q)-97)*.65+.9
			var v := (game_.unicode_at(q+1)-97)*.70+.9
			many.set_instance_transform(i,Transform3D(Basis(Vector3.UP,dice.randf()*TAU),o+Vector3(-v/32.,0,u/32.)+Vector3(dice.randf_range(-.001,.001),0,dice.randf_range(-.001,.001))))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		town.stage.add_child(node)
		pair.append(many)
	return pair

# ---- 알루미늄 유리문. 안으로 열린다
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0],.02,-.08)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s: Vector2 = town.extent("rb_door")*Vector2(.97,1.05)
	once("rb_door",Vector3(0,s.y,.015),Vector3.RIGHT,Vector3.DOWN,s)
	once("rb_door",Vector3(s.x,s.y,-.015),Vector3.LEFT,Vector3.DOWN,s)
	town.face("rb_steel",Vector3(s.x,s.y,.015),Vector3.FORWARD,Vector3.DOWN,Vector2(.03,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.06,s.y-.06,0),Vector3.RIGHT,Vector2(s.x-.12,1.68),door)

# ---- 걷는 자리
func height(w: Array,z: float) -> float:
	if not w[6]:
		return w[4]
	var t: float = (z-w[2])/(w[3]-w[2])*w[6]
	return lerpf(w[4],w[5],(floorf(t)+smoothstep(.1,.7,t-floorf(t)))/w[6])

# 지금 발 높이에서 이어지는 바닥. 없으면 빈 배열
func under(p: Vector3) -> Array:
	var best := []
	var least := .42
	for w: Array in WAYS:
		if p.x>=w[0] and p.x<=w[1] and p.z>=w[2] and p.z<=w[3]:
			var h := height(w,p.z)
			var gap_ := absf(h-(p.y-1.6))
			if gap_<least:
				least = gap_
				best = [h]
	return best

func covers(p: Vector3) -> bool:
	return near and p.z<.75 and p.z>BACK and absf(p.x)<2.5 and p.y<7.

func allows(p: Vector3) -> bool:
	if p.x>-1.4 and p.z<.12 and p.z>-.75 and gap<.8 and p.y<2.5:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,0.,F2)

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.3 and p.z<(1.5 if not wanted else 1.9) and absf(p.x+.8)<(.62 if p.z>0. else 1.) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.0)
	settle()
	look_back(p)
	var now: float = floorf(town.clock*15.)/15.
	pole.rotation.y = -now*2.1
	for i in hung_.size():
		hung_[i].rotation.z = .010*sin(now*.8+i*2.3)
	# 낡은 형광등 하나가 이따금 깜박인다
	tube_.light_energy = .8*(.35 if fposmod(now,11.3)<.10 or absf(fposmod(now,11.3)-.33)<.07 else 1.)
	# 손이 판에 닿는 때마다 돌이 하나씩 는다. 동작 한 바퀴가 여덟 초다
	for i in 2:
		var black: int = 24+i*17+int(floorf(now/8.+(.0 if i==0 else .25)-.52))+1
		var white: int = 24+i*17+int(floorf(now/8.+(.5 if i==0 else .75)-.52))
		stones[i][0].visible_instance_count = clampi(black,0,stones[i][0].instance_count)
		stones[i][1].visible_instance_count = clampi(white,0,stones[i][1].instance_count)
	ray.light_energy = 3.3*(1.+.04*sin(now*.5))
	glint.light_energy = 3.4*(1.+.05*sin(now*.5)+.04*sin(now*2.3))
	dusk.light_energy = 5.*(1.+.04*sin(now*.45))

func settle() -> void:
	door.rotation.y = 1.45*smoothstep(0.,1.,smoothstep(.05,1.,gap))
