extends "res://pixel/Shop.gd"
## 수제화집 足音堂. 구리판을 두드려 붙인 옛 간판 건물이다. 아래층은 손님 구두를 받아 꼬리표를 매는 봉당이고,
## 서랍 달린 계단을 오르면 벽 가득 구두골이 꽂힌 작업실이다. 두 층은 맡은 구두를 실어 나르는 바구니로 이어진다.
## 볼거리는 구두골이다. 넓은 창으로 드는 낮은 볕에 천 개쯤 되는 나무 발이 줄지어 그늘을 만들고, 들보에 매단 것은 조금씩 흔들린다.
## 구두와 구두골은 mold() 가 단면을 이어 빚고, 같은 모양은 여러 벌 찍어(MultiMesh) 싸게 세운다.
## 이 노드의 +z 가 거리, +x 가 서쪽이다.
const LOT := [20.4,25.4,1]
const WALK := [Vector2(21.50,2.00),Vector2(21.50,5.20),Vector2(24.10,5.60),Vector2(22.10,5.70),Vector2(22.10,10.40),Vector2(24.10,10.40),Vector2(22.10,10.40),Vector2(21.70,7.10),Vector2(20.90,7.10),Vector2(20.90,10.50),Vector2(22.00,10.50),Vector2(24.30,10.50),Vector2(22.00,10.50),Vector2(22.00,7.20),Vector2(24.60,7.20),Vector2(24.68,5.60),Vector2(24.60,7.20),Vector2(22.00,7.20),Vector2(22.00,5.30),Vector2(22.00,10.50),Vector2(20.90,10.50),Vector2(20.90,7.10),Vector2(21.70,7.05),Vector2(21.50,5.20),Vector2(21.50,2.00)]
const FILM := {"clock":9.,"take":[[0,Vector3(26.10,1.60,0.60),Vector3(22.70,3.40,4.20)],[4,Vector3(23.50,1.60,1.60),Vector3(23.10,3.00,4.20)],[7,Vector3(22.30,1.60,2.30),Vector3(23.80,1.30,4.60)],[10,Vector3(21.50,1.60,3.00),Vector3(21.55,1.50,6.70)],[12.5,Vector3(21.50,1.60,5.10),Vector3(23.50,1.20,7.40)],[16,Vector3(22.40,1.60,5.65),Vector3(24.40,1.00,7.60)],[20,Vector3(23.20,1.60,5.70),Vector3(25.20,1.20,6.80)],[23,Vector3(22.20,1.60,6.10),Vector3(20.90,1.10,6.30)],[26,Vector3(22.05,1.60,6.90),Vector3(23.10,1.60,8.20)],[29.5,Vector3(21.70,1.60,7.05),Vector3(21.00,1.50,8.80)],[32,Vector3(20.90,1.60,7.15),Vector3(20.90,2.50,9.60)],[37.5,Vector3(20.90,4.60,10.15),Vector3(21.50,4.40,11.20)],[40,Vector3(21.50,4.60,10.50),Vector3(24.70,4.40,9.40)],[44,Vector3(22.00,4.60,10.20),Vector3(24.90,4.30,7.60)],[48,Vector3(22.05,4.60,8.60),Vector3(23.90,3.90,9.20)],[52,Vector3(22.10,4.60,7.40),Vector3(25.30,4.20,6.80)],[56,Vector3(23.50,4.60,7.25),Vector3(25.30,4.20,8.00)],[60,Vector3(24.30,4.60,7.20),Vector3(23.80,3.60,5.80)],[64.5,Vector3(23.90,4.60,7.20),Vector3(23.30,3.80,5.40)],[68,Vector3(22.20,4.60,7.00),Vector3(22.70,4.90,5.20)],[71,Vector3(22.10,4.60,5.70),Vector3(24.30,5.00,7.80)],[76,Vector3(22.10,4.60,5.40),Vector3(24.50,4.70,8.80)]]}
const ROOM := 16384      # 시계방·가방 가게와 같은 층을 쓴다. 스무 걸음 넘게 떨어져 서로 비치지 않는다
const UP := 4096
const F2 := 3.0
const TOP := 5.72
const HALF := 2.42
const BACK := -7.0
const PORCH := [.95,1.85]      # 문 자리
# 발 디딜 자리 [x0, x1, za, zb, za 의 높이, zb 의 높이, 단 수]
const WAYS := [
	[-2.5,2.5,.5,.95,0.,0.,0],[1.18,1.62,-.8,.95,0.,0.,0],[.20,1.45,-2.95,-.75,0.,0.,0],[-1.9,1.45,-1.72,-1.12,0.,0.,0],[.35,1.40,-6.5,-2.9,0.,0.,0],[-1.7,1.40,-6.5,-6.0,0.,0.,0],
	[1.2,2.18,-3.02,-2.78,0.,0.,0],[1.82,2.18,-6.,-3.,F2,0.,12],[.40,2.18,-6.62,-5.95,F2,F2,0],[.42,1.32,-6.62,-.95,F2,F2,0],[-1.85,1.32,-3.35,-2.75,F2,F2,0],[-1.75,1.32,-6.62,-6.1,F2,F2,0],[-1.85,-1.72,-3.35,-1.2,F2,F2,0]]
## 단면: 뒤축에서 코까지의 자리, 반 너비, 위, 아래(m). 길이는 LONG
const LONG := .275
const LASTS := [[0.,.014,.092,.016],[.05,.028,.108,.006],[.20,.034,.116,.002],[.35,.032,.102,.007],[.50,.036,.072,.008],[.68,.046,.054,.003],[.84,.042,.040,.003],[.95,.026,.030,.006],[1.,.006,.020,.010]]
const SHOES := [[0.,.020,.080,.024],[.05,.032,.086,.020],[.20,.037,.078,.018],[.36,.036,.084,.018],[.50,.039,.076,.015],[.68,.048,.056,.012],[.84,.045,.046,.012],[.95,.030,.037,.013],[1.,.010,.026,.015]]
var floors: Array[Node3D] = []
var door: Node3D
var ray: SpotLight3D
var lamps: Array[Node3D] = []
var rows: Array[Node3D] = []
var creel: Node3D
var line_: MeshInstance3D
var molds := {}
var sets := {}
var dice := RandomNumberGenerator.new()

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "shoe"
	own = true
	deep = -BACK
	position = at
	rotation.y = PI
	name = "shoe"
	dice.seed = 31
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.eye.cull_mask |= ROOM|UP
	town.under.cull_mask |= ROOM|UP
	storey(1,0.,front_)
	storey(ROOM,1.3,ground_)
	storey(UP,1.3,upper_)
	hoist()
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
	pour()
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

func bar(a: Vector3,b: Vector3,w := .03,title := "ck_iron") -> void:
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

# ---- 구두와 구두골
func quad(tool: SurfaceTool,v: Array,way: Vector3) -> void:
	# 뒤집힌 면은 엔진이 빛 받는 쪽을 거꾸로 셈하므로 도는 차례를 바깥쪽에 맞춘다.
	var flip: bool = (v[1][0]-v[0][0]).cross(v[2][0]-v[0][0]).dot(v[0][1]+v[2][1])>0.
	for i: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		tool.set_normal(v[i][1])
		tool.set_tangent(Plane(way,1.))
		tool.set_uv(v[i][2])
		tool.add_vertex(v[i][0])

## 단면을 이어 한 짝을 빚는다. 코가 +z, 바닥이 y=0. kind 는 last·shoe·boot
func mold(kind: String,skin_: String) -> ArrayMesh:
	var key := kind+skin_
	if key in molds:
		return molds[key]
	const N := 10
	var cuts: Array = LASTS if kind=="last" else SHOES
	var rings := []
	for c: Array in cuts:
		var ring := []
		for i in N+1:
			# 바닥 왼쪽 귀에서 등을 넘어 오른쪽 귀까지
			var a := PI*(i/float(N))
			var x: float = -cos(a)*c[1]*(1. if i in [0,N] else 1.06)
			ring.append(Vector3(x,lerpf(c[3],c[2],pow(sin(a),.72)),(c[0]-.5)*LONG))
		rings.append(ring)
	var mesh := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := func(r: int,i: int) -> Vector3:
		var u: Vector3 = rings[r][mini(i+1,N)]-rings[r][maxi(i-1,0)]
		var w: Vector3 = rings[mini(r+1,rings.size()-1)][i]-rings[maxi(r-1,0)][i]
		var o := w.cross(u).normalized()
		return o if o.dot(rings[r][i]-Vector3(0,.03,rings[r][i].z))>=0. else -o
	for r in rings.size()-1:
		for i in N:
			var v := []
			for k: Array in [[r,i],[r,i+1],[r+1,i+1],[r+1,i]]:
				v.append([rings[k[0]][k[1]],out.call(k[0],k[1]),Vector2(1.-k[1]/float(N),1.-cuts[k[0]][0])])
			quad(tool,v,Vector3.RIGHT)
	if kind=="boot":      # 목
		const M := 10
		for j in 3:
			for i in M:
				var v := []
				for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
					var a: float = TAU*k[1]/M
					var o := Vector3(sin(a),0,cos(a))
					v.append([Vector3(o.x*(.037+.004*k[0]),.066+.062*k[0],-.076+o.z*(.050+.004*k[0])),o,Vector2(k[1]/float(M),.98-.1*k[0])])
				quad(tool,v,Vector3.UP)
	tool.set_material(town.skin(skin_,"hide") if kind!="last" else town.skin(skin_))
	tool.commit(mesh)
	if kind!="last":
		tool = SurfaceTool.new()      # 발 넣는 자리
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in 3:
			var v := []
			for k: Array in [[r,-1.],[r,1.],[r+1,1.],[r+1,-1.]]:
				var c: Array = cuts[k[0]]
				v.append([Vector3(k[1]*c[1]*.74,(.254 if kind=="boot" else c[2]-.004+.006*(1.-absf(k[0]-1.5)/1.5)),(c[0]-.5)*LONG+(.012 if r==0 and k[0]==0 else 0.)),Vector3.UP,Vector2(k[1]*.4+.5,c[0])])
			quad(tool,v,Vector3.RIGHT)
		tool.set_material(town.skin("gt_dark"))
		tool.commit(mesh)
		tool = SurfaceTool.new()      # 밑창과 굽
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for way: float in [-1.,1.]:
			for r in cuts.size()-1:
				var v := []
				for k: Array in [[r,0],[r+1,0],[r+1,1],[r,1]]:
					var c: Array = cuts[k[0]]
					var low: float = 0. if c[0]<.3 else .002+.004*(1.-c[0])
					v.append([Vector3(way*(c[1]+.006),(c[3]+.003 if k[1]==0 else low),(c[0]-.5)*LONG*1.02),Vector3(way,.1,(c[0]-.5)*.8).normalized(),Vector2(c[0],k[1])])
				quad(tool,v,Vector3.BACK)
		tool.set_material(town.skin("gt_welt"))
		tool.commit(mesh)
	molds[key] = mesh
	return mesh

## 같은 모양은 모아 두었다가 pour() 가 한 번에 세운다
func put(kind: String,skin_: String,where: Transform3D) -> void:
	var key := [kind,skin_]
	if key not in sets:
		sets[key] = []
	sets[key].append(where)

func pour() -> void:
	for key: Array in sets:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mold(key[0],key[1])
		many.instance_count = sets[key].size()
		for i in sets[key].size():
			many.set_instance_transform(i,sets[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		town.stage.add_child(node)
	sets = {}

func pair(at: Vector3,turned: float,color: int,kind := "shoe",s := 1.) -> void:
	var b := Basis(Vector3.UP,turned)
	for way: float in [-1.,1.]:
		put(kind,"gt_hide%d"%color,Transform3D((b*Basis(Vector3.UP,way*.07+dice.randf_range(-.04,.04))).scaled(Vector3.ONE*s),at+b*Vector3(way*.056*s,0,0)))

func tagged(at: Vector3,turned: float,n: int) -> void:
	var b := Basis(Vector3.UP,turned)
	town.face("gt_tag%d"%n,at+b*Vector3(-.056,.052,.145),b*Vector3.RIGHT,(Vector3.DOWN+b*Vector3.BACK*.12).normalized(),town.extent("gt_tag%d"%n),Vector2.ZERO,null,Vector2i.ONE,true)

# 가죽 두루마리
func roll(kind: int,a: Vector3,b: Vector3,r: float) -> void:
	var title := "gt_roll%d"%kind
	town.skin(title,"hide")
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	var d := (b-a).normalized()
	var u := d.cross(Vector3(.31,.23,.92)).normalized()
	var w := d.cross(u)
	const N := 9
	for n in N:
		var v := []
		for c: Array in [[0,n],[1,n],[1,n+1],[0,n+1]]:
			var t: float = TAU*c[1]/N
			var o := u*cos(t)+w*sin(t)
			v.append([(a if c[0]==0 else b)+o*r,o,Vector2(a.distance_to(b)*c[0],TAU*r*c[1]/N/.75)])
		quad(tool,v,d)
		for c: Array in [[a,-d],[b,d]]:
			var p: Vector3 = c[0]
			var q := []
			for t: float in [TAU*n/N,TAU*(n+1)/N,TAU*(n+1)/N]:
				q.append([p+(u*cos(t)+w*sin(t))*r,c[1],Vector2(.5+.1*cos(t),.5+.1*sin(t))])
			q.append([p,c[1],Vector2(.5,.5)])
			quad(tool,q,u)

func hung(at: Vector3,from: float,energy: float,reach: float,shadow := false) -> void:
	var node := piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var h: float = town.extent("gt_lamp").y
		slab("ck_iron",Vector3(0,at.y+h-.02-from,0),Vector3(.012,from-at.y-h+.02,.012))
		town.loose("gt_lamp",Vector3(0,at.y-from,0))
		town.lamp(Vector3(0,at.y-from-.03,0),"ffcf90",energy,reach,shadow))
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(node)

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	var s: Vector2 = town.extent("gt_front")
	town.face("gt_front",Vector3(-2.5,s.y,0),Vector3.RIGHT,Vector3.DOWN,s)
	for k: Array in [[6.78,.22,.22],[5.72,.13,.15],[3.36,.09,.12]]:      # 튀어나온 띠
		slab("gt_copper",Vector3(0,k[0],k[2]*.5),Vector3(5.,k[1],k[2]))
	slab("gt_copper",Vector3(0,2.86,.24),Vector3(4.96,.05,.56))           # 문 위의 짧은 처마
	slab("gt_beam",Vector3(0,2.80,.22),Vector3(4.9,.06,.50))
	for x: float in [-2.3,-1.15,0.,1.15,2.3]:
		slab("gt_beam",Vector3(x,2.70,.18),Vector3(.06,.10,.36))
	# 간판
	var n: Vector2 = town.extent("gt_name")
	town.crate("gt_name","gt_beam",Vector3(-.55,2.93,.20),.07,0.,false)
	for x: float in [-.55-n.x*.40,-.55+n.x*.40]:
		slab("ck_iron",Vector3(x,2.92,.10),Vector3(.03,.40,.16))
	town.crate("gt_sub","gt_beam",Vector3((PORCH[0]+PORCH[1])*.5,2.49,.035),.03,0.,false)
	# 아래층 앞: 널을 댄 굽도리와 진열창
	for x: float in [-2.42,-.72,.80,1.94,2.42]:
		slab("gt_beam",Vector3(x,0,-.03),Vector3(.14,2.80,.14))
	slab("gt_wood",Vector3(-.83,0,-.04),Vector3(3.12,.62,.08))
	slab("gt_beam",Vector3(-.83,.62,.0),Vector3(3.2,.06,.20))
	slab("gt_wood",Vector3(2.18,0,-.04),Vector3(.40,2.76,.06))
	slab("gt_beam",Vector3(0,2.40,-.03),Vector3(4.9,.07,.12))
	for x: float in [-1.86,-1.29,-.18,.31]:
		slab("gt_wood",Vector3(x,.68,-.03),Vector3(.035,2.1,.05))
	for k: Array in [[-2.35,1.56],[-.65,1.38]]:
		pane(Vector3(k[0],2.40,-.05),Vector3.RIGHT,Vector2(k[1],1.72),node)
	town.face("ck_iron",Vector3(PORCH[0],.022,.02),Vector3.RIGHT,Vector3.FORWARD,Vector2(.92,.16))
	# 작업실 창살
	for i in range(1,6):
		slab("gt_wood",Vector3(-1.875+i*.625,3.76,-.03),Vector3(.035,1.56,.05))
	slab("gt_wood",Vector3(0,4.80,-.03),Vector3(3.75,.035,.05))
	pane(Vector3(-1.875,5.32,-.06),Vector3.RIGHT,Vector2(3.75,1.56),node)
	# 쇠막대에 매단 커다란 구두골 간판
	bar(Vector3(2.22,3.62,0),Vector3(2.22,3.62,.74),.035)
	bar(Vector3(2.22,3.98,0),Vector3(2.22,3.64,.60),.022)
	piece(Vector3(2.22,3.60,.46),0.,func() -> void:
		for z: float in [-.18,.16]:
			bar(Vector3(0,0,z),Vector3(0,-.16 if z<0. else -.34,z),.012)
		put("last","gt_last%d"%(dice.randi()%3),Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*2.5),Vector3(0,-.44,.02)))
		pour())
	town.lamp(Vector3(-1.2,4.6,1.7),"ffdcae",1.6,4.6)
	town.lamp(Vector3(1.3,5.6,1.5),"ffdcae",1.2,3.6)
	town.lamp(Vector3(1.4,2.5,.9),"ffcf90",.9,2.6)

# ---- 아래층: 구두를 맡기는 봉당
func ground_(_node: Node3D) -> void:
	const H := 2.82
	const Z := -.10
	town.face("gt_earth",Vector3(-HALF,.02,BACK),Vector3.RIGHT,Vector3.BACK,Vector2(HALF*2.,Z-BACK))
	# 널 천장. 계단 자리와 바구니 구멍은 비운다
	for k: Array in [[-HALF,1.62,-3.62,Z],[1.62,HALF,-2.95,Z],[-HALF,-.32,-4.22,-3.62],[.18,1.62,-4.22,-3.62],[-HALF,1.62,BACK,-4.22],[1.62,HALF,BACK,-6.0]]:
		deck("gt_ceil",k[0],k[1],k[2],k[3],H)
	wall("gt_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),0.,H)
	wall("gt_wall",Vector2(HALF,BACK),Vector2(HALF,Z),0.,H)
	wall("gt_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),0.,H)
	for x: float in [-HALF+.05,HALF-.05]:
		for z: float in [-.20,-2.05,-4.55,BACK+.06]:
			slab("gt_beam",Vector3(x,0,z),Vector3(.12,H,.12))
	for z: float in [-1.0,-2.05,-3.1,-4.55,-5.7]:
		slab("gt_beam",Vector3(0 if z>-2.9 else -.40,H-.15,z),Vector3(HALF*2. if z>-2.9 else 4.0,.15,.12))
	# 진열창 안. 단을 지어 갓 고친 구두를 놓는다
	slab("gt_wood",Vector3(-.80,.02,-.38),Vector3(3.1,.66,.52))
	slab("gt_wood",Vector3(-.80,.68,-.50),Vector3(2.9,.15,.24))
	for k: Array in [[-2.06,.69,-.27,0,.3,"shoe"],[-1.56,.69,-.26,2,-.2,"shoe"],[-1.02,.69,-.27,1,.25,"shoe"],[-.42,.69,-.26,4,.0,"shoe"],[.10,.69,-.27,3,-.3,"shoe"],[.52,.69,-.27,0,.2,"shoe"],[-1.84,.835,-.50,1,.15,"boot"],[-1.24,.835,-.50,3,-.15,"boot"],[-.70,.835,-.50,5,.2,"shoe"],[-.16,.835,-.50,2,.1,"boot"],[.36,.835,-.50,4,-.2,"boot"]]:
		pair(Vector3(k[0],k[1],k[2]),k[4],k[3],k[5],1.08)
	put("last","gt_last%d"%(dice.randi()%3),Transform3D(Basis(Vector3.UP,.7),Vector3(-1.30,.69,-.24)))
	town.lamp(Vector3(-1.4,2.25,-.42),"ffd9a0",.85,2.)
	town.lamp(Vector3(.1,2.25,-.42),"ffd9a0",.7,2.)
	# 한 단 높은 마루와 접수대
	slab("gt_wood",Vector3(-1.23,.02,-3.36),Vector3(2.30,.30,2.30),"gt_beam")
	deck("gt_boards",-2.38,-.08,-4.51,-2.21,.325)
	slab("gt_beam",Vector3(-1.23,.24,-2.20),Vector3(2.34,.09,.08))
	slab("gt_wood",Vector3(-1.28,.325,-2.50),Vector3(1.66,.44,.40),"gt_beam")
	slab("gt_beam",Vector3(-1.28,.765,-2.50),Vector3(1.78,.045,.50))
	slab("gt_pad0",Vector3(-1.28,.325,-3.02),Vector3(.60,.07,.56))
	town.actor("cobwife_tie",Vector3(-1.28,.02,-3.02),.0,.0)
	pair(Vector3(-.74,.81,-2.50),.5,2)
	tagged(Vector3(-.74,.81,-2.50),.5,1)
	pair(Vector3(-1.90,.81,-2.48),-.3,1)
	tagged(Vector3(-1.90,.81,-2.48),-.3,0)
	for i in 3:
		slab("gt_tin",Vector3(-1.60+i*.17,.81,-2.36+(i%2)*.06),Vector3(.13,.07+.0*i,.13),"ck_iron")
	hung(Vector3(-1.20,1.86,-2.62),H-.02,1.15,3.4,true)
	# 접수대 뒤: 꼬리표를 단 구두가 칸칸이 든 장
	rack(Vector3(-2.36,.325,-4.50),Vector3.RIGHT,Vector3.BACK,2.24,2.20,7,true)
	town.face("gt_wall",Vector3(-.10,H,-4.56),Vector3.LEFT,Vector3.DOWN,Vector2(2.3,H))
	rack(Vector3(-2.36,.325,-2.32),Vector3.FORWARD,Vector3.RIGHT,2.10,2.05,6,true)
	rack(Vector3(-2.36,.02,-.86),Vector3.FORWARD,Vector3.RIGHT,1.12,2.0,6,false)
	town.crate("gt_menu","gt_beam",Vector3(.25,1.62,-4.62),.02,.0,false)
	# 기다리는 자리
	slab("gt_wood",Vector3(2.12,.42,-1.72),Vector3(.44,.05,1.50),"gt_beam")
	for z: float in [-1.05,-2.38]:
		slab("gt_beam",Vector3(2.12,.02,z),Vector3(.38,.40,.06))
	slab("gt_pad1",Vector3(2.12,.47,-1.42),Vector3(.40,.05,.42))
	slab("gt_pad2",Vector3(2.12,.47,-2.04),Vector3(.40,.05,.42))
	town.actor("footsore_wait",Vector3(2.04,.02,-2.02),-PI*.5,.2)
	pair(Vector3(1.78,.02,-1.40),-PI*.5+.2,1)
	town.crate("gt_print","gt_beam",Vector3(HALF-.03,1.35,-1.42),.02,-PI*.5)
	town.crate("ck_calendar","gt_beam",Vector3(HALF-.03,1.40,-2.42),.01,-PI*.5)
	town.lamp(Vector3(1.0,2.3,-1.6),"ffcf90",1.0,3.4)
	town.lamp(Vector3(.9,2.3,-3.6),"ffcf90",.7,3.)
	# 서랍 달린 계단
	flight(1.62,2.40,-3.0,12,.25)
	town.face("gt_chest",Vector3(1.62,F2,-6.0),Vector3.BACK,Vector3.DOWN,town.extent("gt_chest"),Vector2.ZERO,null,Vector2i.ONE,true)
	bar(Vector3(1.66,.95,-3.05),Vector3(1.66,F2+.80,-5.9),.045,"gt_beam")
	bar(Vector3(1.66,.25,-3.10),Vector3(1.66,1.02,-3.10),.05,"gt_beam")
	# 안쪽 곳간: 두루마리 가죽과 뒷문
	for i in 9:
		var x := -2.18+i*.21
		roll(i*7%4,Vector3(x,.03,BACK+.28+.06*(i%3)),Vector3(x+dice.randf_range(-.05,.05),1.25+.22*(i*5%4),BACK+.14),.075+.012*(i%3))
	slab("gt_beam",Vector3(-1.33,.92,BACK+.46),Vector3(2.1,.05,.04))
	rack(Vector3(-HALF+.06,.02,-4.64),Vector3.FORWARD,Vector3.RIGHT,1.4,2.2,7,false)
	slab("gt_wood",Vector3(.72,.02,BACK+.03),Vector3(.86,2.0,.05),"gt_beam")
	for x: float in [.27,1.17]:
		slab("gt_beam",Vector3(x,0,BACK+.05),Vector3(.09,2.08,.09))
	slab("gt_beam",Vector3(.72,2.02,BACK+.05),Vector3(1.02,.09,.09))
	hung(Vector3(-.3,1.95,-5.7),H-.02,.8,3.)

# 칸 나눈 장. a 는 앞에서 본 왼쪽 아래 귀의 뒤, r 은 오른쪽, out 은 앞
func rack(a: Vector3,r: Vector3,out: Vector3,w: float,h: float,rows_: int,tags: bool) -> void:
	const D := .30
	var turned := atan2(out.x,out.z)
	for x: float in [0.,w-.04]:
		block("gt_beam",a+r*x,r,out,Vector3(.04,h,D))
	town.face("gt_beam",a+Vector3.UP*h+out*.005,r,Vector3.DOWN,Vector2(w,h))
	var step := h/rows_
	for i in rows_+1:
		block("gt_wood",a+Vector3.UP*(step*i-.02 if i else 0.)+r*.03,r,out,Vector3(w-.06,.022,D-.01))
		if i==rows_:
			break
		var n := int((w-.1)/.27)
		for j in n:
			if dice.randf()<.14:
				continue
			var at := a+Vector3.UP*(step*i+.004)+r*(.05+(j+.5)*(w-.1)/n)+out*.15
			if step>.33 and dice.randf()<.35:
				pair(at,turned,dice.randi()%6,"boot")
			else:
				pair(at,turned+dice.randf_range(-.08,.08),[0,0,1,1,2,3,4,5][dice.randi()%8])
			if tags and dice.randf()<.75:
				tagged(at,turned,dice.randi()%4)

func flight(x0: float,x1: float,z: float,n: int,run: float) -> void:
	for i in n:
		var y := F2/n*(i+1)
		var c := Vector3((x0+x1)*.5,y-.04,z-run*(i+.5))
		var s := Vector2(x1-x0,run+.03)
		if i<n-1:
			slab("gt_wood",c,Vector3(s.x,.038,s.y))
			town.face("gt_tread",c+Vector3(-s.x*.5,.041,-s.y*.5),Vector3.RIGHT,Vector3.BACK,s,Vector2.ZERO,null,Vector2i.ONE,true)
		town.face("gt_beam",c+Vector3(-s.x*.5,0,run*.5),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x,F2/n-.03))

# ---- 위층: 구두골이 가득한 작업실
func upper_(_node: Node3D) -> void:
	const Z := -.10
	# 마루. 계단과 바구니 자리를 비운다
	for k: Array in [[-HALF,1.62,-3.62,Z],[1.62,HALF,-3.0,Z],[-HALF,-.32,-4.22,-3.62],[.18,1.62,-4.22,-3.62],[-HALF,1.62,BACK,-4.22],[1.62,HALF,BACK,-6.0]]:
		deck("gt_boards",k[0],k[1],k[2],k[3],F2)
	deck("gt_ceil",-HALF-.4,HALF+.4,BACK,.0,TOP)
	wall("gt_wall",Vector2(-HALF,Z),Vector2(-HALF,BACK),F2,TOP)
	wall("gt_wall",Vector2(HALF,BACK),Vector2(HALF,Z),2.82,TOP)
	wall("gt_wall",Vector2(-HALF,BACK),Vector2(HALF,BACK),F2,TOP)
	wall("gt_wall",Vector2(HALF,-.02),Vector2(-HALF,-.02),F2,TOP+.02,[[HALF-1.875,HALF+1.875,3.76,5.32]])
	slab("gt_beam",Vector3(0,3.70,-.20),Vector3(3.9,.05,.24))
	for x: float in [-1.93,1.93]:
		slab("gt_beam",Vector3(x,F2,-.15),Vector3(.10,TOP-F2,.10))
	slab("gt_beam",Vector3(0,5.32,-.15),Vector3(3.9,.10,.10))
	for x: float in [HALF-.05]:
		for z: float in [-.16,-2.6,-4.9,BACK+.06]:
			slab("gt_beam",Vector3(x,F2,z),Vector3(.12,TOP-F2,.12))
	# 들보와 거기 매단 구두골
	for z: float in [-1.15,-2.55,-3.95,-5.35,-6.6]:
		slab("gt_beam",Vector3(0,TOP-.24,z),Vector3(HALF*2.,.20,.16))
	for k: Array in [[-2.55,15,.0],[-3.95,14,.12],[-5.35,15,.05]]:
		rows.append(piece(Vector3(0,TOP-.24,k[0]),0.,func() -> void:
			for i in k[1]:
				var x: float = -1.72+i*.235+k[2]
				if x>1.55 and k[0]<-3.:
					continue
				var drop: float = .20+.12*(i*7%5)*.5
				bar(Vector3(x,0,0),Vector3(x,-drop,0),.006,"gt_beam")
				for way: float in [-1.,1.]:
					var b := Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.FORWARD,way*.16)*Basis(Vector3.RIGHT,PI*.5)
					put("last","gt_last%d"%(dice.randi()%3),Transform3D(b,Vector3(x+way*.035,-drop-.12,0)))
			pour()))
	# 벽 하나를 메운 구두골
	const A := -.42
	const L := 6.3
	for x: float in [0.,L*.25,L*.5,L*.75,L]:
		block("gt_beam",Vector3(-HALF,F2,A-x),Vector3.FORWARD,Vector3.RIGHT,Vector3(.045,2.42,.24))
	for i in 14:
		var y := F2+.10+i*.17
		block("gt_wood",Vector3(-HALF,y-.02,A),Vector3.FORWARD,Vector3.RIGHT,Vector3(L,.018,.22))
		var z := A-.09
		while z>A-L+.04:
			var side_ := fposmod(A-z,L*.25)
			if side_>.07 and side_<L*.25-.02 and dice.randf()<.95:
				var s := dice.randf_range(.84,1.02)
				put("last","gt_last%d"%(dice.randi()%3),Transform3D(Basis(Vector3.UP,PI*.5+dice.randf_range(-.05,.05)).scaled(Vector3.ONE*s),Vector3(-HALF+.150+dice.randf_range(-.008,.012),y,z)))
			z -= .094
	# 창가의 꿰매는 자리: 낮은 걸상과 앉은뱅이 상
	slab("gt_wood",Vector3(-.95,F2,-1.72),Vector3(.38,.30,.34),"gt_beam")
	slab("gt_pad1",Vector3(-.95,F2+.30,-1.72),Vector3(.36,.045,.32))
	town.actor("cobbler_stitch",Vector3(-.95,F2,-1.72),.35,.0)
	slab("gt_wood",Vector3(-.10,F2+.30,-1.34),Vector3(.72,.04,.50),"gt_beam")
	for x: float in [-.40,.20]:
		for z: float in [-1.54,-1.14]:
			slab("gt_beam",Vector3(x,F2,z),Vector3(.05,.30,.05))
	for i in 3:
		slab("gt_tin",Vector3(-.36+i*.16,F2+.34,-1.20-(i%2)*.09),Vector3(.13,.06,.13),"ck_iron")
	put("last","gt_last%d"%(dice.randi()%3),Transform3D(Basis(Vector3.UP,1.1),Vector3(.08,F2+.34,-1.40)))
	pair(Vector3(-1.52,F2,-1.30),.6,0)
	pair(Vector3(-1.46,F2,-.72),.1,3,"boot")
	pair(Vector3(-.60,F2,-.66),-.2,1)
	pair(Vector3(.16,F2,-.64),.2,2)
	hung(Vector3(-.55,F2+1.72,-1.55),TOP-.24,1.0,3.2)
	# 재봉틀
	town.crate("gt_machine","ck_iron",Vector3(2.02,F2,-1.45),.07,-PI*.5,false)
	slab("gt_wood",Vector3(2.02,F2+.66,-1.45),Vector3(.46,.04,1.02),"gt_beam")
	slab("gt_wood",Vector3(1.62,F2+.38,-1.45),Vector3(.28,.04,.30),"gt_beam")
	for z: float in [-1.56,-1.34]:
		slab("gt_beam",Vector3(1.62,F2,z),Vector3(.24,.38,.04))
	roll(3,Vector3(2.12,F2+.745,-1.92),Vector3(2.12,F2+.745,-1.70),.045)
	town.crate("gt_print","gt_beam",Vector3(HALF-.03,F2+1.42,-1.10),.015,-PI*.5)
	town.crate("gt_print","gt_beam",Vector3(HALF-.03,F2+1.36,-1.82),.015,-PI*.5)
	# 마름질하는 큰 상
	slab("gt_wood",Vector3(-.80,F2+.80,-4.90),Vector3(1.66,.07,.86),"gt_beam")
	for x: float in [-1.54,-.06]:
		for z: float in [-5.26,-4.54]:
			slab("gt_beam",Vector3(x,F2,z),Vector3(.08,.80,.08))
	slab("gt_wood",Vector3(-.80,F2+.24,-4.90),Vector3(1.5,.03,.74),"gt_beam")
	town.skin("gt_roll0","hide")
	town.face("gt_roll0",Vector3(-1.30,F2+.876,-5.22),Vector3.RIGHT,Vector3.BACK,Vector2(.98,.62))
	for i in 5:
		roll(i%4,Vector3(-1.44+i*.29,F2+.33+.02*(i%2),-5.2),Vector3(-1.44+i*.29,F2+.33+.02*(i%2),-4.6),.07)
	pair(Vector3(-.20,F2+.87,-4.68),.5,4)
	town.actor("clicker_cut",Vector3(-.80,F2,-5.62),0.,.1)
	hung(Vector3(-.75,F2+1.70,-4.80),TOP-.24,1.25,3.6,true)
	# 뒷벽: 연장과 가죽
	town.crate("gt_tools","gt_beam",Vector3(-1.05,F2+1.25,BACK+.03),.03,0.,false)
	town.crate("gt_tools","gt_beam",Vector3(.55,F2+1.25,BACK+.03),.03,0.,false)
	slab("gt_wood",Vector3(-.25,F2+.72,BACK+.17),Vector3(3.1,.04,.32),"gt_beam")
	for x: float in [-1.75,-.25,1.25]:
		slab("gt_beam",Vector3(x,F2,BACK+.17),Vector3(.05,.72,.28))
	for i in 11:
		roll(i*3%4,Vector3(-1.64+i*.27,F2+.09+.17*(i%3),BACK+.05),Vector3(-1.64+i*.27,F2+.09+.17*(i%3),BACK+.36),.08)
	for i in 6:
		pair(Vector3(-1.55+i*.50,F2+.76,BACK+.18),dice.randf_range(-.3,.3),i,"boot" if i%2 else "shoe")
	# 계단 난간
	for k: Array in [[Vector3(1.58,F2,-2.94),Vector3(1.58,F2,-5.95)],[Vector3(2.38,F2,-2.94),Vector3(1.58,F2,-2.94)]]:
		rail(k[0],k[1])
	town.lamp(Vector3(1.6,F2+1.7,-4.6),"ffcf90",.55,3.)
	# 창으로 드는 낮은 볕
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(3.0,6.75,3.6)).looking_at(Vector3(-1.2,F2+.5,-3.0),Vector3.UP)
	ray.light_color = Color("ffc888")
	ray.light_energy = 5.
	ray.spot_range = 14.
	ray.spot_angle = 24.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	ray.light_cull_mask = UP
	ray.shadow_caster_mask = UP
	ray.shadow_enabled = true
	ray.shadow_bias = .02
	ray.shadow_blur = .6
	ray.light_volumetric_fog_energy = 1.4
	town.stage.add_child(ray)

func rail(a: Vector3,b: Vector3) -> void:
	var up := Vector3.UP
	bar(a+up*.92,b+up*.92,.055,"gt_beam")
	bar(a+up*.12,b+up*.12,.022)
	var n := int(a.distance_to(b)/.13)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		bar(p,p+up*.92,.05 if i%n==0 else .016,"gt_beam" if i%n==0 else "ck_iron")

# ---- 두 층을 오가는 바구니
func hoist() -> void:
	town.lamp_layers = ROOM|UP
	town.stage = self
	town.bins = {}
	creel = piece(Vector3(-.07,1.,-3.92),0.,func() -> void:
		for z: float in [-.15,.15]:
			slab("gt_basket",Vector3(0,0,z),Vector3(.40,.17,.02))
		for x: float in [-.20,.20]:
			slab("gt_basket",Vector3(x,0,0),Vector3(.02,.17,.32))
		slab("gt_basket",Vector3(0,.0,0),Vector3(.40,.015,.30))
		for x: float in [-.19,.19]:
			bar(Vector3(x,.16,0),Vector3(0,.50,0),.012,"gt_beam")
		pair(Vector3(-.02,.05,0),PI*.5,0)
		tagged(Vector3(-.02,.05,0),PI*.5,2)
		pour())
	paint(creel,ROOM|UP,1.3)
	var cord := piece(Vector3(-.07,TOP-.30,-3.92),0.,func() -> void:
		slab("gt_beam",Vector3(0,-1.,0),Vector3(.012,1.,.012)))
	paint(cord,ROOM|UP,1.3)
	line_ = cord.get_child(0)
	line_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 구멍 가의 틀과 도르래
	var rim := piece(Vector3(-.07,0,-3.92),0.,func() -> void:
		for z: float in [-.31,.31]:
			slab("gt_beam",Vector3(0,F2-.20,z),Vector3(.58,.24,.05))
		for x: float in [-.27,.27]:
			slab("gt_beam",Vector3(x,F2-.20,0),Vector3(.05,.24,.62))
		slab("ck_iron",Vector3(0,TOP-.36,0),Vector3(.10,.10,.04)))
	paint(rim,ROOM|UP,1.3)

# ---- 문
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(PORCH[0]-.005,.02,-.05)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(.905,2.37)
	for z: float in [-.02,.02]:
		town.face("gt_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x]:
		town.face("gt_beam",Vector3(x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.09,2.25,0),Vector3.RIGHT,Vector2(.72,1.40),door)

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
	return near and p.z<.62 and p.z>BACK and absf(p.x)<2.5 and p.y<7.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.75 and gap<.8 and p.y<2.5:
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
		return
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.3 and p.z<(1.5 if not wanted else 1.8) and absf(p.x-1.4)<(.8 if p.z>0. else 1.2) and p.y<2.5
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	for i in lamps.size():
		lamps[i].rotation.z = .008*sin(now*.8+i*2.3)
	for i in rows.size():
		rows[i].rotation.x = .022*sin(now*1.1+i*1.7)+.008*sin(now*2.3+i)
	# 바구니는 아래에서 구두를 싣고 천천히 올라갔다가 한참 뒤에 내려온다
	var t := fposmod(now,28.)/28.
	var up := smoothstep(.12,.40,t)-smoothstep(.62,.90,t)
	creel.position.y = lerpf(.92,F2+.62,up)
	creel.rotation.y = .10*sin(now*.7)
	creel.rotation.z = .02*sin(now*1.6)*(1.-absf(up*2.-1.)*.6)
	line_.scale.y = TOP-.30-creel.position.y-.50
	ray.light_energy = 5.*(1.+.04*sin(now*.5)+.02*sin(now*1.3))

func settle() -> void:
	door.rotation.y = 1.45*smoothstep(0.,1.,gap)
