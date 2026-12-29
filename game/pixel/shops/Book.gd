extends "res://pixel/Shop.gd"
## 책방 蓮根書房. 책이 늘 때마다 방을 이어 붙인 집이라 길이 갈라졌다 다시 만난다. 이음매마다 그 까닭이 보인다.
## 1층: 길가의 옛 가게, 벽을 트고 지붕을 덮은 옆 골목(한쪽 벽은 아직 바깥벽), 뒷방, 두 단 높은 옛 곳간(천장까지 트인 서고).
## 2층: 골목 계단으로 올라와 창가 열람실, 서가, 서고를 두른 회랑. 회랑에서 가파른 계단으로 서고에 도로 내려온다.
## 지하: 골목 계단 바로 밑의 삐걱대는 계단으로 내려가는 고서 칸.
## 책은 한 권씩 세운다(row). 책등은 bk_spines 한 장에 모여 있고 자리는 bk_spines.json.
## 이 노드의 +z 가 거리, +x 가 동쪽이다.
const LOT := [11.5,16.5,-1]
const WALK := [Vector2(14.20,-0.40),Vector2(14.20,-2.95),Vector2(14.20,-4.40),Vector2(13.80,-6.10),Vector2(13.75,-6.65),Vector2(12.40,-6.90),Vector2(12.38,-8.50),Vector2(12.90,-8.70),Vector2(12.90,-10.10),Vector2(13.95,-10.20),Vector2(13.95,-11.70),Vector2(12.05,-11.45),Vector2(12.05,-13.90),Vector2(15.70,-13.90),Vector2(15.70,-11.45),Vector2(13.95,-11.45),Vector2(13.95,-10.05),Vector2(13.65,-9.80),Vector2(13.65,-6.00),Vector2(15.50,-5.80),Vector2(13.65,-6.00),Vector2(13.65,-9.95),Vector2(15.60,-10.10),Vector2(15.60,-6.00),Vector2(15.60,-4.90),Vector2(14.20,-4.90),Vector2(13.80,-6.10),Vector2(13.75,-6.65),Vector2(12.40,-6.90),Vector2(12.38,-8.50),Vector2(12.90,-8.70),Vector2(12.90,-10.10),Vector2(14.40,-10.20),Vector2(15.80,-10.28),Vector2(15.70,-6.80),Vector2(15.60,-5.50),Vector2(14.50,-5.50),Vector2(14.50,-7.30),Vector2(13.35,-7.35),Vector2(13.35,-8.80),Vector2(13.35,-7.35),Vector2(12.22,-7.35),Vector2(12.22,-5.70),Vector2(15.60,-5.50),Vector2(15.70,-7.10),Vector2(15.75,-10.25),Vector2(14.40,-10.20),Vector2(14.40,-8.50),Vector2(12.38,-8.50),Vector2(12.40,-6.90),Vector2(13.75,-6.65),Vector2(13.80,-6.10),Vector2(14.20,-4.40),Vector2(14.20,-2.80),Vector2(14.20,-0.40),Vector2(17.50,-0.20)]
const FILM := {"clock":11.,"take":[[0.0,Vector3(9.40,1.60,0.80),Vector3(13.60,3.00,-3.60)],[4.0,Vector3(12.40,1.60,-0.40),Vector3(13.50,2.50,-3.80)],[7.0,Vector3(13.30,1.60,-1.90),Vector3(12.60,1.00,-3.60)],[9.4,Vector3(14.00,1.60,-2.30),Vector3(14.20,1.50,-6.40)],[11.4,Vector3(14.18,1.60,-2.95),Vector3(14.30,1.45,-7.40)],[14.0,Vector3(14.10,1.60,-4.40),Vector3(14.30,1.40,-7.60)],[17.0,Vector3(14.00,1.60,-5.60),Vector3(14.75,1.20,-7.60)],[20.0,Vector3(13.78,1.60,-6.45),Vector3(14.55,1.10,-7.30)],[20.9,Vector3(13.45,1.60,-6.75),Vector3(13.65,1.22,-6.66)],[22.6,Vector3(12.80,1.60,-6.90),Vector3(11.80,1.50,-5.80)],[25.0,Vector3(12.40,1.60,-7.70),Vector3(13.00,1.40,-9.90)],[26.8,Vector3(12.48,1.60,-8.42),Vector3(12.29,1.08,-10.14)],[28.0,Vector3(12.90,1.60,-8.70),Vector3(12.00,1.00,-10.20)],[29.5,Vector3(12.93,1.57,-9.95),Vector3(13.10,1.46,-11.38)],[30.6,Vector3(13.70,1.60,-10.15),Vector3(13.95,1.90,-12.40)],[33.0,Vector3(13.95,2.02,-11.10),Vector3(14.00,2.60,-14.20)],[36.0,Vector3(14.05,2.02,-11.90),Vector3(15.60,4.20,-14.00)],[39.0,Vector3(14.10,2.02,-12.10),Vector3(12.80,4.40,-14.20)],[42.0,Vector3(13.40,2.02,-12.00),Vector3(13.25,1.30,-13.30)],[43.5,Vector3(12.70,1.88,-11.50),Vector3(12.60,1.83,-13.58)],[45.0,Vector3(12.12,2.02,-11.50),Vector3(12.00,2.90,-14.00)],[49.0,Vector3(12.07,4.60,-13.60),Vector3(12.80,4.60,-14.40)],[52.0,Vector3(13.40,4.70,-13.95),Vector3(15.60,3.20,-12.00)],[55.0,Vector3(15.60,4.70,-13.70),Vector3(13.40,1.60,-12.60)],[58.0,Vector3(15.62,4.70,-11.52),Vector3(14.30,4.60,-10.60)],[60.4,Vector3(14.00,4.70,-11.40),Vector3(13.90,4.60,-8.40)],[63.0,Vector3(13.95,4.70,-10.10),Vector3(14.20,4.50,-6.40)],[66.0,Vector3(13.70,4.70,-8.40),Vector3(14.60,4.50,-7.00)],[69.0,Vector3(13.65,4.70,-6.60),Vector3(13.30,4.10,-3.60)],[73.0,Vector3(14.10,4.70,-5.70),Vector3(12.50,3.90,-4.00)],[76.0,Vector3(13.80,4.70,-6.60),Vector3(13.70,4.50,-10.00)],[77.6,Vector3(13.72,4.70,-8.20),Vector3(14.85,4.44,-10.85)],[79.0,Vector3(14.15,4.70,-9.95),Vector3(15.70,4.20,-10.40)],[80.3,Vector3(14.95,4.83,-10.07),Vector3(15.79,3.75,-8.46)],[81.6,Vector3(15.60,4.70,-10.05),Vector3(15.65,3.20,-6.40)],[87.0,Vector3(15.60,1.62,-6.15),Vector3(15.70,1.20,-3.70)],[89.6,Vector3(15.55,1.60,-5.00),Vector3(13.60,1.40,-5.70)],[91.3,Vector3(13.98,1.60,-4.90),Vector3(13.50,1.40,-7.20)],[92.9,Vector3(13.80,1.60,-6.40),Vector3(13.10,1.40,-8.00)],[94.3,Vector3(13.10,1.60,-6.95),Vector3(12.30,1.45,-8.20)],[95.6,Vector3(12.42,1.60,-7.30),Vector3(12.80,1.45,-9.60)],[96.45,Vector3(12.45,1.60,-8.25),Vector3(13.92,1.43,-9.47)],[97.0,Vector3(12.80,1.60,-8.55),Vector3(14.60,1.40,-9.40)],[98.4,Vector3(14.32,1.60,-8.62),Vector3(15.20,1.30,-10.40)],[99.3,Vector3(14.36,1.60,-9.75),Vector3(15.86,1.13,-10.49)],[99.8,Vector3(14.60,1.60,-10.12),Vector3(16.10,0.90,-10.10)],[101.4,Vector3(15.70,1.55,-10.15),Vector3(15.78,-0.60,-6.40)],[107.4,Vector3(15.70,-1.00,-6.80),Vector3(15.40,-1.20,-4.80)],[109.6,Vector3(15.40,-1.00,-5.55),Vector3(13.00,-1.10,-5.40)],[112.4,Vector3(14.20,-1.00,-5.50),Vector3(12.80,-0.70,-3.70)],[114.2,Vector3(14.42,-1.00,-6.00),Vector3(12.86,-0.96,-5.78)],[115.6,Vector3(14.50,-1.00,-6.70),Vector3(13.00,-1.20,-7.70)],[116.7,Vector3(14.42,-1.00,-7.20),Vector3(13.19,-1.26,-8.62)],[118.6,Vector3(13.40,-1.00,-7.50),Vector3(13.60,-1.30,-9.60)],[122.0,Vector3(13.35,-1.00,-8.60),Vector3(14.15,-1.50,-9.80)],[127.0,Vector3(13.30,-1.00,-8.75),Vector3(14.15,-1.45,-9.80)]]}
const ROOM := 65536      # 1층
const UP := 131072
const LOW := 262144
const HALL := 524288     # 서고(위아래가 트여 있다)
const F2 := 3.1
const B1 := -2.6
const H0 := .42          # 서고 바닥
const TOP := 5.85
const FRONT := -.10
# 발 디딜 자리 [x0, x1, za, zb, za 의 높이, zb 의 높이, 단 수]. 겹치는 층은 지금 높이와 가까운 쪽을 밟는다.
const WAYS := [
	[-2.5,2.5,.5,.95,0.,0.,0],[-.02,.42,-.7,.95,0.,0.,0],[-.38,.50,-2.05,-.3,0.,0.,0],[-.38,.14,-2.75,-2.,0.,0.,0],[-1.86,.50,-1.2,-.85,0.,0.,0],[-1.86,-1.36,-1.85,-.85,0.,0.,0],[-1.52,-1.24,-3.2,-1.8,0.,0.,0],[-1.86,-1.36,-4.,-3.15,0.,0.,0],[-.38,-.06,-3.4,-2.7,0.,0.,0],[-1.86,-.06,-3.8,-3.18,0.,0.,0],
	[-1.82,-1.42,-5.1,-3.2,0.,0.,0],[.3,1.75,-1.75,-1.25,0.,0.,0],[1.38,1.75,-2.95,-1.1,0.,0.,0],[1.40,1.85,-6.4,-2.9,F2,0.,14],
	[-1.86,.50,-5.3,-5.02,0.,0.,0],[-1.86,-.8,-5.9,-5.02,0.,0.,0],[-1.25,-.8,-6.95,-5.02,0.,0.,0],[.28,.50,-6.95,-5.02,0.,0.,0],[-1.25,.9,-7.06,-6.6,0.,0.,0],[.5,2.1,-6.98,-6.58,0.,0.,0],[1.45,2.05,-6.6,-3.6,0.,B1,12],
	[-.35,.25,-7.36,-7.02,H0,0.,2],[-.35,.25,-8.1,-7.3,H0,H0,0],[-1.35,1.85,-8.5,-7.98,H0,H0,0],[-2.1,-1.3,-8.12,-7.98,H0,H0,0],[.12,.6,-10.6,-8.4,H0,H0,0],[-.2,.6,-9.,-8.4,H0,H0,0],[-.2,.6,-10.65,-10.3,H0,H0,0],[.5,1.85,-9.1,-8.4,H0,H0,0],[-1.3,-.2,-9.1,-8.4,H0,H0,0],[-1.3,.6,-10.65,-10.35,H0,H0,0],[-2.1,-1.85,-10.3,-8.1,F2,H0,11],
	[-2.1,1.9,-10.75,-10.28,F2,F2,0],[1.5,1.9,-10.75,-7.92,F2,F2,0],[-1.35,1.9,-8.18,-7.92,F2,F2,0],[-.35,.25,-8.,-6.5,F2,F2,0],
	[-1.86,2.,-6.8,-6.45,F2,F2,0],[1.40,1.85,-6.8,-6.35,F2,F2,0],[-1.86,-1.55,-6.5,-3.,F2,F2,0],[-.55,-.12,-6.5,-3.,F2,F2,0],[-.55,.46,-6.5,-4.5,F2,F2,0],[-1.86,.46,-4.9,-4.7,F2,F2,0],[-1.15,1.1,-3.1,-.85,F2,F2,0],[-1.86,1.9,-2.6,-2.2,F2,F2,0],
	[1.42,1.9,-3.65,-.7,B1,B1,0],[.5,1.9,-2.35,-1.85,B1,B1,0],[-1.86,.18,-2.65,-.8,B1,B1,0],[-1.86,.70,-2.65,-1.62,B1,B1,0],[-1.86,-1.7,-4.2,-2.6,B1,B1,0],[.34,.70,-4.2,-2.6,B1,B1,0],[-1.86,.70,-4.2,-3.7,B1,B1,0],[-.85,-.45,-5.5,-4.2,B1,B1,0],[-1.2,.70,-5.55,-5.2,B1,B1,0]]
var floors: Array[Node3D] = []
var room: Node3D
var door: Node3D
var ray: SpotLight3D
var lamps: Array[Node3D] = []
var treads: Array[Node3D] = []
var press: PackedFloat32Array = []
var spots: Array = []        # [x, y, 너비, 키, 빛깔 갈래]
var sets_: Array = []        # 전집 한 질씩
var small: Array = []        # 문고본. 같은 출판사 것끼리
var big: Array = []          # 화집과 지도첩
var sheet_h := 112.
var taste := [.12,.10,.0,.0]  # 전집, 문고본, 화집, 옛 책이 한 칸을 차지할 몫
var tone := -1               # 이 칸에 많은 빛깔
var bob: Node3D
var dice := RandomNumberGenerator.new()
var spines: Sheet
var leaves: Sheet
var covers_: Sheet

# 네모를 잔뜩 모아 한 덩어리로 굳히는 것. 책이 만 권을 넘어 town.face 보다 빠른 길을 쓴다.
class Sheet:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var t: PackedFloat32Array = []
	var u: PackedVector2Array = []
	var i: PackedInt32Array = []
	func quad(a: Vector3,r: Vector3,d: Vector3,uv: Rect2) -> void:
		var k := v.size()
		var up := r.cross(-d).normalized()
		var x := r.normalized()
		v.append_array([a,a+r,a+r+d,a+d])
		n.append_array([up,up,up,up])
		for j in 4:
			t.append_array([x.x,x.y,x.z,1.])
		var p := uv.position
		var e := uv.end
		u.append_array([p,Vector2(e.x,p.y),e,Vector2(p.x,e.y)])
		i.append_array([k,k+1,k+2,k,k+2,k+3])
	func bind() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = t
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return m

func open_up(town_in: Control,at: Vector3) -> void:
	town = town_in
	trade = "book"
	own = true
	deep = 11.3
	position = at
	name = "book"
	dice.seed = 77
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/bk_spines.json"))
	spots = kinds.mix
	sets_ = kinds.sets
	small = kinds.small
	big = kinds.big
	sheet_h = kinds.high
	town.street.add_child(self)
	var kept: Dictionary = town.bins
	town.skin("floor").set_shader_parameter("pit_book",Vector4(at.x-2.5,at.z-11.4,at.x+2.5,at.z-.02))
	town.eye.cull_mask |= ROOM|UP|LOW|HALL
	town.under.cull_mask |= ROOM
	storey(1,0.,front_)
	room = storey(ROOM,1.35,ground_)
	storey(HALL,1.3,hall_)
	storey(UP,1.45,upper_)
	storey(LOW,1.25,cellar_)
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
	spines = Sheet.new()
	leaves = Sheet.new()
	covers_ = Sheet.new()
	make.call(node)
	for k: Array in [["bk_spines",spines],["bk_pages",leaves],["bk_covers",covers_]]:
		if k[1].v.size():
			var m := MeshInstance3D.new()
			m.mesh = k[1].bind()
			m.material_override = town.skin(k[0])
			node.add_child(m)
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

# ---- 상자와 벽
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

func bar(a: Vector3,b: Vector3,w := .03,title := "bk_iron") -> void:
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

# ---- 책
func pick(clear: float) -> Array:
	for k in 20:
		var s: Array = spots[dice.randi()%spots.size()]
		if s[3]/32.<clear and (tone<0 or int(s[4])==tone or k>12 or dice.randf()<.30):
			return s
	return spots[0]

# o 는 책등의 왼쪽 아래 앞귀, n 은 책등이 보는 쪽
func book(s: Array,o: Vector3,r: Vector3,u: Vector3,n: Vector3,d: float,left: bool,right: bool) -> void:
	var w: float = s[2]/32.
	var h: float = s[3]/32.
	var uv := Rect2(s[0]/96.,s[1]/sheet_h,s[2]/96.,s[3]/sheet_h)
	spines.quad(o+u*h,r*w,-u*h,uv)
	leaves.quad(o+u*(h-.004)-n*d,r*w,n*d,Rect2(dice.randf(),dice.randf(),d,w))
	var edge := Rect2(uv.position+Vector2(uv.size.x*.7,0),Vector2(.0005,uv.size.y))
	if left:
		spines.quad(o+u*h-n*d,n*d,-u*h,edge)
	if right:
		spines.quad(o+r*w+u*h,-n*d,-u*h,edge)

# 책 한 줄. 사이사이 기대 선 책과 뉘어 쌓은 책, 뽑아 간 빈자리가 있다.
func row(at: Vector3,r: Vector3,out: Vector3,long: float,clear: float,full := .97) -> void:
	var u := out.cross(r)
	var x := .004
	var last := 0.
	while x<long-.012:
		var s := pick(clear)
		var w: float = s[2]/32.
		var h: float = s[3]/32.
		var dip := dice.randf_range(-.016,.004)
		var kind := dice.randf()
		if kind<.022 and long-x>.36:      # 뉘어 쌓은 책
			var y := 0.
			while y<clear-.10 and dice.randf()<.86:
				s = pick(minf(.29,long-x))
				w = s[2]/32.
				book(s,at+r*(x+dice.randf()*.02)+u*(y+w)+out*dip,-u,r,out,.17,true,false)
				y += w+.001
			x += .30
			last = 0.
			continue
		if kind<.040 or dice.randf()>full:
			if long-x>.22:                # 빈자리에 기대 선 책
				var a := dice.randf_range(.18,.34)
				var up := u*cos(a)-r*sin(a)
				var side_ := r*cos(a)+u*sin(a)
				if h*sin(a)<long-x-w:
					book(s,at+r*(x+h*sin(a)+.004)+out*dip,side_,up,out,.15,true,true)
				x += h*sin(a)+w+.02
				last = 0.
				continue
		if x+w>long:
			break
		book(s,at+r*x+out*dip,r,u,out,dice.randf_range(.12,.17),last<h-.006,true)
		if dice.randf()<.035:
			slip(at+r*(x+w*.5)+u*h-out*.05,r)
		x += w+.0008
		last = h

# 책 사이로 내민 종이쪽
func slip(at: Vector3,r: Vector3) -> void:
	var w := dice.randf_range(.010,.018)
	var h := dice.randf_range(.015,.040)
	leaves.quad(at+Vector3.UP*h,r*w,Vector3.DOWN*(h+.02),Rect2(dice.randf(),dice.randf(),w,h))

# 갈래마다 다른 한 줄. 전집은 같은 옷이 나란하고, 문고본은 키가 가지런하고 그 위에 몇 권이 누웠고, 옛 책은 뉘어 쌓는다
func family(kind: String,at: Vector3,r: Vector3,out: Vector3,long: float,clear: float) -> void:
	var u := out.cross(r)
	var x := .004
	match kind:
		"set":
			while x<long-.12:
				var one: Array = sets_[dice.randi()%sets_.size()]
				var lost := dice.randi_range(1,12)      # 한 권쯤은 누가 빌려 갔다
				for i in one.size():
					var s: Array = one[i]
					var w: float = s[2]/32.
					if x+w>long:
						return
					if i!=lost:
						book(s,at+r*x+out*dice.randf_range(-.008,.002),r,u,out,.16,i==0 or i-1==lost,true)
					x += w+.0008
				if dice.randf()<.45:
					row(at+r*x,r,out,long-x,clear)
					return
		"small":
			while x<long-.05:
				var one: Array = small[dice.randi()%small.size()]
				for s: Array in one:
					var w: float = s[2]/32.
					if x+w>long:
						x = long
						break
					book(s,at+r*x+out*dice.randf_range(-.008,.004),r,u,out,.105,false,true)
					x += w+.0006
			x = dice.randf_range(.02,.2)
			while x<long-.18:      # 위에 뉘어 얹은 것
				var one: Array = small[dice.randi()%small.size()]
				var y := .153
				for i in dice.randi_range(1,mini(one.size(),5)):
					var w: float = one[i-1][2]/32.
					if y+w>clear-.02:
						break
					book(one[i-1],at+r*(x+dice.randf()*.012)+u*(y+w)-out*.004,-u,r,out,.105,true,false)
					y += w+.001
				x += dice.randf_range(.17,.42)
		"big":
			while x<long-.02:
				var s: Array = big[dice.randi()%big.size()]
				var w: float = s[2]/32.
				if s[3]/32.<clear:
					if x+w>long:
						return
					book(s,at+r*x+out*dice.randf_range(-.012,.014),r,u,out,.20,true,true)
					x += w+.001
				elif dice.randf()<.04:
					return
		"old":
			while x<long-.18:
				var h := minf(clear*dice.randf_range(.45,.95),.31)
				pile(at+r*(x+.09)+out*dice.randf_range(-.02,.004),r,out,h)
				if dice.randf()<.34:
					var tan_ := "bk_tan%d"%[4,1,2,0][dice.randi()%4]
					town.face(tan_,at+r*(x+.05+dice.randf()*.05)+u*(h-.004)+out*.008,r,-u,town.extent(tan_),Vector2.ZERO,null,Vector2i.ONE,true)
				x += .185+dice.randf()*.012

# 뉘어 쌓은 옛 책 한 무더기. at 은 앞면 아래 가운데
func pile(at: Vector3,r: Vector3,out: Vector3,h: float) -> void:
	var u := out.cross(r)
	var w := .176
	var k := dice.randi()%16
	var uv := Rect2((k*6.+.1)/96.,(111.8-h*32.)/sheet_h,5.6/96.,h*32./sheet_h)
	var o := at-r*w*.5+u*h
	spines.quad(o,r*w,-u*h,uv)
	spines.quad(o+r*w,-out*w,-u*h,uv)
	spines.quad(o-out*w,out*w,-u*h,uv)
	covers_.quad(o-out*w,r*w,out*w,Rect2((dice.randi()%8+.3)/8.,(dice.randi()%4+.05)/4.,.02,.01))

# 끈으로 묶어 바닥에 쌓은 책
func bundle(at: Vector3,turned := 0.,n := 1) -> void:
	for j in n:
		var c := pick(.3)
		var y := j*.205
		var way := turned+dice.randf_range(-.12,.12)
		var r := Vector3(cos(way),0,-sin(way))
		var out := r.cross(Vector3.UP)
		var o := at+Vector3.UP*(y+.002)+out*.085
		for i in 5:
			c = pick(.3)
			var w := .038
			var s := [c[0],c[1],c[2],c[3],0]
			var uv := Rect2(s[0]/96.,s[1]/sheet_h,s[2]/96.,s[3]/sheet_h)
			var a := o-r*.115+Vector3.UP*(i*.039)
			spines.quad(a+Vector3.UP*w,Vector3.DOWN*w,r*.23,Rect2(uv.position,uv.size))
			leaves.quad(a+Vector3.UP*w+r*.23,-out*.17,Vector3.DOWN*w,Rect2(dice.randf(),dice.randf(),.17,w))
			leaves.quad(a+Vector3.UP*w-out*.17,out*.17,Vector3.DOWN*w,Rect2(dice.randf(),dice.randf(),.17,w))
			leaves.quad(a+Vector3.UP*w+r*.23-out*.17,-r*.23,Vector3.DOWN*w,Rect2(dice.randf(),dice.randf(),.23,w))
		covers_.quad(o-r*.115+Vector3.UP*.195-out*.17,r*.23,out*.17,Rect2((dice.randi()%8)/8.,(dice.randi()%4)/4.,.125,.25))
		var m := at+Vector3.UP*y
		piece(m,way,func() -> void:      # 열십자로 두른 끈
			slab("bk_twine",Vector3(0,0,0),Vector3(.010,.201,.178))
			slab("bk_twine",Vector3(0,0,0),Vector3(.238,.201,.010))
			slab("bk_twine",Vector3(0,.198,0),Vector3(.030,.012,.030)))

# 사과 궤짝을 책장 삼아 쌓은 것. 앞이 트였다
func crate_(at: Vector3,r: Vector3,kind := "old") -> void:
	var out := r.cross(Vector3.UP)
	const W := .56
	const H := .34
	const D := .29
	town.face("bk_shelf",at+out*.01+Vector3.UP*H,r,Vector3.DOWN,Vector2(W,H))
	for x: float in [0.,W-.018]:
		block("bk_seat",at+r*x,r,out,Vector3(.018,H,D))
	for y: float in [0.,H-.016]:
		block("bk_seat",at+Vector3.UP*y,r,out,Vector3(W,.016,D))
	family(kind,at+r*.022+Vector3.UP*.018+out*(D-.04),r,out,W-.044,H-.045)

# 바닥이나 탁자에 뉘어 쌓은 책 더미
func heap(at: Vector3,count: int,turned := 0.) -> void:
	var y := 0.
	for i in count:
		var s := pick(.4)
		var w: float = s[2]/32.
		var h: float = s[3]/32.
		var a := turned+dice.randf_range(-.28,.28)+(PI if dice.randf()<.25 else 0.)
		var r := Vector3(cos(a),0,-sin(a))
		var n := r.cross(Vector3.UP)
		var d := h*.72
		var o := at+Vector3.UP*(y+w)-r*h*.5+n*d*.5
		spines.quad(o+r*h,-Vector3.UP*w,-r*h,Rect2(s[0]/96.,s[1]/sheet_h,s[2]/96.,s[3]/sheet_h))
		var page := Rect2(dice.randf(),dice.randf(),h,w)
		leaves.quad(o+r*h-n*.004,-n*d*.98,Vector3.DOWN*w,page)
		leaves.quad(o+r*h-n*d,-r*h,Vector3.DOWN*w,page)
		leaves.quad(o-n*d,n*d*.98,Vector3.DOWN*w,page)
		covers_.quad(o-n*d,r*h,n*d,Rect2(0,0,0,0))
		var c := Vector2(dice.randi()%8,dice.randi()%4)
		var k := covers_.u.size()
		for j: Array in [[0,0,1],[1,0,0],[2,1,0],[3,1,1]]:      # 표지는 책등 쪽이 왼쪽이 되게 돌려 붙인다
			covers_.u[k-4+j[0]] = Vector2((c.x+1.-j[1])/8.,(c.y+j[2])/4.)
		y += w+.001

# 표지가 앞을 보게 세운 책
func facing(at: Vector3,r: Vector3,out: Vector3,s := 1.) -> void:
	var u := Vector3.UP
	var c := Rect2((dice.randi()%8)/8.,(dice.randi()%4)/4.,.125,.25)
	var tip := (u-out*.22).normalized()
	var w := .165*s
	var h := .22*s
	covers_.quad(at+tip*h-r*w*.5,r*w,-tip*h,c)
	leaves.quad(at+tip*h-r*w*.5-out*.025,r*w,out*.025,Rect2(0,0,w,.03))
	leaves.quad(at+tip*h+r*w*.5,-out*.025,-tip*h,Rect2(0,0,.03,h))
	leaves.quad(at+tip*h-r*w*.5-out*.025,out*.025,-tip*h,Rect2(0,0,.03,h))

# 책장. at 은 벽 쪽 왼쪽 아래 귀
func shelf(at: Vector3,r: Vector3,w: float,h: float,rows: int,depth := .26,crown := true,full := .97) -> void:
	var out := r.cross(Vector3.UP)
	const P := .10
	town.face("bk_shelf",at+out*.012+Vector3.UP*h,r,Vector3.DOWN,Vector2(w,h))
	block("bk_shelf",at,r,out,Vector3(w,P,depth-.02))
	var bays := maxi(1,roundi(w/.92))
	for i in bays+1:
		block("bk_shelf",at+r*((w-.028)*i/bays),r,out,Vector3(.028,h,depth))
	var step := (h-P)/rows
	for j in rows+1:
		block("bk_shelf",at+Vector3.UP*(P+step*j-.022),r,out,Vector3(w,.024,depth-.006))
	if crown:
		block("bk_beam",at+Vector3.UP*h-r*.02,r,out,Vector3(w+.04,.055,depth+.03))
	for j in rows:
		for i in bays:
			var o := at+r*((w-.028)*i/bays+.028)+Vector3.UP*(P+step*j+.002)+out*(depth-.028)
			var l := (w-.028)/bays-.028
			tone = dice.randi()%4 if dice.randf()<.62 else -1
			var kind := ""
			var lot := dice.randf()
			for k in 4:
				if lot<taste[k]:
					kind = ["set","small","big","old"][k]
					break
				lot -= taste[k]
			if kind=="big" and step<.335:
				kind = "set"
			if step>.2 and dice.randf()<.05:      # 널 앞에 늘어뜨린 값 쪽지
				var tan_ := "bk_tan%d"%(dice.randi()%8)
				town.face(tan_,at+r*((w-.028)*i/bays+dice.randf_range(.12,l*.8))+Vector3.UP*(P+step*(j+1)-.018)+out*(depth-.003),r,Vector3.DOWN,town.extent(tan_),Vector2.ZERO,null,Vector2i.ONE,true)
			if kind:
				family(kind,o,r,out,l,step-.032)
			elif dice.randf()<.07:
				for k in int(l/.2):
					facing(o+r*(.11+k*.2)-out*.02,r,out,minf(1.,(step-.03)/.24))
				row(o-out*.07,r,out,l,step-.035,1.)
			else:
				row(o,r,out,l,step-.032,full)
	tone = -1
	# 맨 위에 얹은 책들
	if crown and h<2.5:
		for i in int(w/.5):
			if dice.randf()<.55:
				heap(at+r*(.25+i*.5)+out*depth*.5+Vector3.UP*(h+.055),dice.randi_range(2,6),atan2(-r.z,r.x))

# 양쪽에서 꺼내는 책장. mid 는 바닥 한가운데
func island(mid: Vector3,r: Vector3,w: float,h: float,rows: int) -> void:
	var out := r.cross(Vector3.UP)
	shelf(mid-r*w*.5,r,w,h,rows,.25)
	shelf(mid+r*w*.5,-r,w,h,rows,.25)
	for way: float in [-1.,1.]:      # 마구리
		var x := mid+r*way*(w*.5+.004)
		town.face("bk_shelf",x+Vector3.UP*h-out*way*-.25,-out*way,Vector3.DOWN,Vector2(.5,h))

func sign_(n: int,at: Vector3,turned := 0.) -> void:
	town.crate("bk_sign%d"%n,"bk_beam",at,.03,turned,true)

# ---- 앉을 것
func armchair(at: Vector3,turned: float,title: String) -> void:
	piece(at,turned,func() -> void:
		slab(title,Vector3(0,.16,.02),Vector3(.62,.26,.62))
		slab(title,Vector3(0,.42,.05),Vector3(.52,.07,.54))
		piece(Vector3(0,.42,-.24),0.,func() -> void:      # 뒤로 젖혀진 등받이
			slab(title,Vector3.ZERO,Vector3(.60,.52,.13))
			slab(title,Vector3(0,.50,0),Vector3(.54,.06,.12))
			slab(title,Vector3(0,.06,.07),Vector3(.50,.38,.05))).rotation.x = -.24
		for x: float in [-.37,.37]:
			slab(title,Vector3(x,.12,.0),Vector3(.13,.46,.66))
			slab(title,Vector3(x,.58,.01),Vector3(.17,.05,.70))
			for z: float in [-.26,.28]:
				slab("bk_beam",Vector3(x*.9,.0,z),Vector3(.05,.13,.05)))

func stool(at: Vector3,h := .44) -> void:
	piece(at,dice.randf()*TAU,func() -> void:
		for k: Array in [[.34,.17],[.24,.29],[.17,.34]]:
			slab("bk_seat",Vector3(0,h-.035,0),Vector3(k[0],.035,k[1]))
		for i in 4:
			var a := i*PI*.5+PI*.25
			var o := Vector3(cos(a),0,sin(a))
			bar(o*.16,o*.10+Vector3.UP*(h-.03),.028,"bk_shelf")
		bar(Vector3(-.09,h*.45,-.09),Vector3(.09,h*.45,.09),.02,"bk_shelf")
		bar(Vector3(.09,h*.45,-.09),Vector3(-.09,h*.45,.09),.02,"bk_shelf"))

# 두 단짜리 발판
func steps(at: Vector3,turned: float) -> void:
	piece(at,turned,func() -> void:
		for k: Array in [[.20,.14,.24],[.40,-.10,.26]]:
			slab("bk_seat",Vector3(0,k[0]-.03,k[1]),Vector3(.46,.03,k[2]))
		for x: float in [-.20,.20]:
			slab("bk_shelf",Vector3(x,.0,.13),Vector3(.03,.17,.22))
			slab("bk_shelf",Vector3(x,.0,-.10),Vector3(.03,.37,.24)))

# 책장에 기대 세운 사다리. 위에는 쇠막대에 거는 고리
func ladder(foot: Vector3,head: Vector3,across_: Vector3) -> void:
	for way: float in [-1.,1.]:
		bar(foot+across_*way*.21,head+across_*way*.17,.045,"bk_shelf")
	var n := int(foot.distance_to(head)/.27)
	for i in range(1,n):
		var p := foot.lerp(head,float(i)/n)
		bar(p-across_*.21,p+across_*.21,.034,"bk_seat")

func hung(at: Vector3,from: float,energy: float,reach: float,kind := "bk_shade") -> void:
	var node := piece(Vector3(at.x,from,at.z),0.,func() -> void:
		var h: float = town.extent(kind).y
		if from-at.y>h:
			slab("bk_iron",Vector3(0,at.y+h-.02-from,0),Vector3(.012,from-at.y-h+.02,.012))
		town.loose(kind,Vector3(0,at.y-from,0))
		town.lamp(Vector3(0,at.y-from-.05,0),"ffcf90",energy,reach))
	for child in node.get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.append(node)

func green(at: Vector3,energy := .75) -> void:
	town.loose("bk_green",at)
	town.lamp(at+Vector3(0,.20,.12),"ffd890",energy,1.9)

func frame_(a: Vector3,r: Vector3,w: float,h: float,thick := .18) -> void:
	var out := r.cross(Vector3.UP)
	for x: float in [-.07,w]:
		block("bk_beam",a+r*x-out*thick*.5,r,out,Vector3(.07,h,thick))
	block("bk_beam",a-r*.10-out*thick*.5+Vector3.UP*h,r,out,Vector3(w+.2,.11,thick))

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

# ---- 거리에서 보이는 겉
func front_(node: Node3D) -> void:
	town.face("bk_front",Vector3(-2.5,7.,0),Vector3.RIGHT,Vector3.DOWN,Vector2(5.,7.))
	for x: float in [-2.42,1.08,2.42]:
		slab("bk_beam",Vector3(x,0,-.03),Vector3(.16,3.2,.12))
	# 간판을 단 문 위 벽
	slab("bk_siding",Vector3(-.67,2.52,-.05),Vector3(3.34,.68,.07))
	slab("bk_beam",Vector3(-.67,2.47,-.04),Vector3(3.34,.07,.12))
	town.crate("bk_name","bk_beam",Vector3(-.67,2.63,.06),.05)
	# 진열창: 낮은 벽, 턱, 살
	slab("bk_siding",Vector3(-1.36,0,-.05),Vector3(1.96,.62,.08))
	slab("bk_beam",Vector3(-1.36,.62,-.02),Vector3(1.96,.05,.18))
	for x: float in [-1.70,-1.02,-.36]:
		slab("bk_beam",Vector3(x,.66,-.05),Vector3(.045,1.84,.05))
	slab("bk_beam",Vector3(-1.36,1.98,-.05),Vector3(1.96,.035,.045))
	pane(Vector3(-2.34,2.48,-.05),Vector3.RIGHT,Vector2(1.96,1.82),node)
	slab("bk_beam",Vector3(.71,0,-.05),Vector3(.06,2.5,.10))
	slab("bk_siding",Vector3(.87,0,-.05),Vector3(.28,2.5,.06))
	# 나중에 붙인 골목 칸의 창
	slab("bk_siding",Vector3(1.75,0,-.05),Vector3(1.18,.80,.07))
	slab("bk_siding",Vector3(1.75,2.35,-.05),Vector3(1.18,.85,.07))
	slab("bk_beam",Vector3(1.75,.78,-.02),Vector3(1.18,.05,.16))
	for x: float in [1.20,1.75,2.30]:
		slab("bk_beam",Vector3(x,.8,-.05),Vector3(.045,1.56,.05))
	for y: float in [1.32,1.84]:
		slab("bk_beam",Vector3(1.75,y,-.05),Vector3(1.18,.03,.04))
	pane(Vector3(1.16,2.36,-.05),Vector3.RIGHT,Vector2(1.18,1.56),node)
	# 눈썹지붕
	var fall := Vector3(0,-.20,.52)
	town.face("bk_siding",Vector3(-2.46,3.40,.02),Vector3.RIGHT,fall.normalized(),Vector2(3.6,fall.length()))
	town.face("bk_ceil",Vector3(1.14,3.37,.02),Vector3.LEFT,fall.normalized(),Vector2(3.6,fall.length()))
	slab("bk_beam",Vector3(-.66,3.17,.54),Vector3(3.6,.05,.03))
	for x: float in [-2.4,-1.2,0.,1.05]:
		bar(Vector3(x,2.98,.02),Vector3(x,3.18,.48),.05,"bk_beam")
	# 이층 창과 난간
	for x: float in [-1.45,-.93,-.41,.10]:
		slab("bk_beam",Vector3(x,3.61,-.03),Vector3(.04,1.81,.05))
	slab("bk_beam",Vector3(-.68,4.9,-.03),Vector3(1.6,.035,.05))
	pane(Vector3(-1.47,5.42,-.05),Vector3.RIGHT,Vector2(1.6,1.8),node)
	for y: float in [3.72,4.06]:
		slab("bk_beam",Vector3(-.68,y,.30),Vector3(1.76,.035,.035))
	for i in 9:
		slab("bk_beam",Vector3(-1.52+i*.21,3.60,.30),Vector3(.025,.5,.025))
	slab("bk_beam",Vector3(-.68,3.56,.17),Vector3(1.8,.05,.32))
	town.loose("plant1",Vector3(-1.25,3.6,.16)).scale = Vector3.ONE*.5
	# 균일가 수레. 책등이 하늘을 본다.
	piece(Vector3(-1.42,0,.30),0.,func() -> void:
		slab("bk_shelf",Vector3(0,.42,0),Vector3(1.42,.03,.40))
		for z: float in [-.20,.20]:
			slab("bk_shelf",Vector3(0,.44,z),Vector3(1.46,.24,.022))
		for x: float in [-.72,-.24,.24,.72]:
			slab("bk_shelf",Vector3(x,.44,0),Vector3(.022,.24,.40))
		for x: float in [-.62,.62]:
			for z: float in [-.16,.16]:
				bar(Vector3(x,.0,z),Vector3(x,.43,z),.045,"bk_beam")
		town.crate("bk_cheap","bk_beam",Vector3(.34,.56,.225),.015))
	for i in 3:
		row(Vector3(-2.12+i*.48,.655+.02*i,.47),Vector3.RIGHT,Vector3.UP,.45,.29,1.)
	heap(Vector3(-2.3,0,.30),7)
	heap(Vector3(.88,0,.16),9,.2)
	heap(Vector3(.90,0,.40),4,.5)
	town.actor("bk_hunter_cart",Vector3(-1.62,0,.96),PI,.2)
	bundle(Vector3(1.75,0,.18),.1,3)
	bundle(Vector3(2.12,0,.20),-.15,2)
	town.lamp(Vector3(-.6,2.3,.9),"ffcf90",1.2,3.2)
	town.lamp(Vector3(1.7,2.,.7),"ffcf90",.5,2.2)
	town.lamp(Vector3(-.7,4.9,.9),"ffcf90",.6,2.4)

# ---- 1층
func ground_(node: Node3D) -> void:
	deck("bk_floor",-2.4,1.08,-7.3,-.02,.02)
	deck("bk_cellar",1.08,2.4,-3.0,-.02,.02)
	deck("bk_floor",1.08,2.4,-7.3,-6.6,.02)
	town.face("bk_ceil",Vector3(1.08,2.9,-7.3),Vector3.LEFT,Vector3.BACK,Vector2(3.48,7.3))
	town.face("bk_ceil",Vector3(2.4,2.9,-2.9),Vector3.LEFT,Vector3.BACK,Vector2(1.32,2.9))
	town.face("bk_ceil",Vector3(2.4,2.9,-7.3),Vector3.LEFT,Vector3.BACK,Vector2(1.32,.9))
	for z: float in [-1.3,-2.7,-5.6,-6.8]:
		slab("bk_beam",Vector3(-.66,2.76,z),Vector3(3.48,.15,.13))
	wall("bk_plaster",Vector2(-2.4,0),Vector2(-2.4,-7.3),0.,2.9,[[6.08,6.95,.95,2.2]])
	wall("bk_siding",Vector2(2.4,-7.3),Vector2(2.4,0),B1*0.,2.9)
	# 옛 가게와 골목 사이: 가게 쪽은 회벽, 골목 쪽은 아직 바깥벽(황토)이다. 벽을 튼 자리만 새 나무를 댔다.
	wall("bk_plaster",Vector2(1.02,-7.3),Vector2(1.02,0),0.,2.9,[[.06,.72,0.,2.15],[5.3,6.3,0.,2.15]])
	wall("bk_ochre",Vector2(1.14,0),Vector2(1.14,-7.3),0.,2.9,[[1.,2.,0.,2.15],[6.58,7.24,0.,2.15]])
	frame_(Vector3(1.08,0,-2.),Vector3.BACK,1.,2.15)
	frame_(Vector3(1.08,0,-7.24),Vector3.BACK,.66,2.15)
	# 가게와 뒷방 사이
	wall("bk_plaster",Vector2(-2.4,-4.4),Vector2(1.02,-4.4),0.,2.9,[[.35,1.2,0.,2.1]])
	wall("bk_ochre",Vector2(1.02,-4.5),Vector2(-2.4,-4.5),0.,2.9,[[2.22,3.07,0.,2.1]])
	frame_(Vector3(-2.05,0,-4.45),Vector3.RIGHT,.85,2.1)
	# 뒷방과 곳간 사이의 두꺼운 벽
	wall("bk_ochre",Vector2(-2.4,-7.3),Vector2(2.4,-7.3),0.,2.9,[[1.8,2.9,0.,2.5]])
	frame_(Vector3(-.6,0,-7.38),Vector3.RIGHT,1.1,2.5,.22)
	town.face("bk_plaster",Vector3(1.02,2.9,-.10),Vector3.LEFT,Vector3.DOWN,Vector2(3.4,.42))
	shopfloor()
	alley()
	backroom(node)

func shopfloor() -> void:
	taste = [.20,.16,.0,.0]
	shelf(Vector3(-2.4,0,-.62),Vector3.FORWARD,3.7,2.62,7)
	taste = [.34,.10,.10,.04]
	shelf(Vector3(1.02,0,-4.36),Vector3.BACK,2.1,2.62,7)
	shelf(Vector3(-1.05,0,-4.4),Vector3.RIGHT,2.05,2.62,7)
	taste = [.0,.62,.0,.0]
	island(Vector3(-.86,0,-2.2),Vector3.BACK,1.5,1.72,5)
	sign_(0,Vector3(-2.10,2.45,-2.4),PI*.5)
	sign_(1,Vector3(.74,2.45,-3.2),-PI*.5)
	sign_(6,Vector3(-1.62,2.16,-4.33))
	sign_(7,Vector3(.94,2.2,-1.5),-PI*.5)
	# 진열창 안: 층진 받침에 표지를 보이게
	for k: Array in [[.66,-.20],[.86,-.42]]:
		slab("bk_shelf",Vector3(-1.36,k[0]-.03,k[1]),Vector3(1.94,.03,.24))
		for i in 7:
			facing(Vector3(-2.18+i*.27+dice.randf_range(-.03,.03),k[0],k[1]+.05),Vector3.RIGHT,Vector3.BACK,1.05)
	slab("bk_shelf",Vector3(-1.36,0,-.53),Vector3(1.94,.86,.03))
	for i in 3:
		facing(Vector3(-2.0+i*.62,.88,-.50),Vector3.LEFT,Vector3.FORWARD,1.1)
	town.loose("bk_globe",Vector3(-.62,.88,-.42))
	# 계산대
	slab("bk_cards",Vector3(.58,0,-3.22),Vector3(.86,.88,.50),"bk_beam")
	slab("bk_seat",Vector3(.58,.88,-3.22),Vector3(.94,.045,.58),"bk_beam")
	town.crate("bk_till","bk_iron",Vector3(.84,.925,-3.32),.30,-.12)
	green(Vector3(.28,.925,-3.04))
	heap(Vector3(.60,.925,-3.04),3,.1)
	town.face("bk_open0",Vector3(.44,.931,-3.42),Vector3.RIGHT,Vector3.BACK,town.extent("bk_open0")*.7,Vector2.ZERO,null,Vector2i.ONE,true)
	slab("bk_shelf",Vector3(.58,.46,-3.98),Vector3(.40,.04,.38))
	town.actor("bookman_read",Vector3(.58,.0,-3.92),0.,.1)
	for k: Array in [[-.42,-2.98,8],[-1.02,-3.98,6],[.12,-3.62,11],[.86,-2.34,5],[-2.02,-4.2,5]]:
		heap(Vector3(k[0],.02,k[1]),k[2],dice.randf()*.6)
	stool(Vector3(.80,.02,-.62))
	town.actor("bk_student_tachi",Vector3(.45,.02,-2.52),PI*.5,.35)
	town.actor("leaner_browse",Vector3(-1.82,.02,-2.38),-PI*.5,.1)
	# 기둥시계와 쪽지. 시계추는 유리 안에서 흔들린다
	var c: Vector2 = town.extent("bk_clock")
	town.crate("bk_clock","bk_beam",Vector3(.955,1.52,-.66),.11,-PI*.5)
	bob = piece(Vector3(.893,1.52+c.y*.5-.01,-.66),-PI*.5,func() -> void:
		var b: Vector2 = town.extent("bk_bob")
		town.face("bk_bob",Vector3(-b.x*.5,0,0),Vector3.RIGHT,Vector3.DOWN,b,Vector2.ZERO,null,Vector2i.ONE,true))
	note(0,Vector3(1.010,1.92,-.30),-PI*.5)
	steps(Vector3(-1.98,.02,-1.35),PI*.5)
	ladder(Vector3(-1.72,.02,-3.05),Vector3(-2.12,2.42,-3.05),Vector3.BACK)
	bar(Vector3(-2.11,2.36,-.64),Vector3(-2.11,2.36,-4.3),.022)
	hung(Vector3(.1,2.12,-1.5),2.9,1.15,3.6)
	hung(Vector3(-1.62,2.18,-2.2),2.9,.75,2.8)
	hung(Vector3(-.1,2.14,-3.5),2.9,.65,2.6)
	town.face("bk_rug",Vector3(-.75,.026,-1.35),Vector3.RIGHT,Vector3.BACK,Vector2(1.5,1.12),Vector2.ZERO,null,Vector2i.ONE,true)

func note(n: int,at: Vector3,turned: float) -> void:
	var s: Vector2 = town.extent("bk_note%d"%n)
	var r := Basis(Vector3.UP,turned).x
	town.face("bk_note%d"%n,at-r*s.x*.5+Vector3.UP*s.y*.5,r,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

# 벽에 건 판화. x 는 벽, y 는 그림 가운데
func print_(n: int,at: Vector3,turned: float) -> void:
	town.crate("bk_print%d"%n,"bk_beam",at-Vector3.UP*town.extent("bk_print%d"%n).y*.5,.03,turned,true)

# 지붕을 덮은 골목. 판석 바닥, 창가의 긴 걸상, 책을 쌓아 둔 계단
func alley() -> void:
	slab("bk_seat",Vector3(2.16,.40,-1.32),Vector3(.44,.05,1.9),"bk_beam")
	for z: float in [-.45,-1.32,-2.2]:
		slab("bk_beam",Vector3(2.16,.02,z),Vector3(.38,.38,.05))
	for k: Array in [[-.72,0],[-1.42,1]]:
		slab("bk_cloth%d"%k[1],Vector3(2.15,.45,k[0]),Vector3(.40,.055,.44))
	heap(Vector3(2.18,.45,-1.98),6)
	town.actor("bk_lady_seat",Vector3(2.04,.03,-.74),-PI*.5+.25,.6)
	for i in 3:
		print_(i,Vector3(2.375,1.5+i*.88,-3.35-i*1.0),-PI*.5)
	row(Vector3(2.02,.045,-.55),Vector3.FORWARD,Vector3.LEFT,.7,.33)
	row(Vector3(2.02,.045,-1.4),Vector3.FORWARD,Vector3.LEFT,.72,.33)
	for y: float in [1.18,1.56,1.94,2.32]:
		block("bk_shelf",Vector3(2.4,y-.025,-2.6),Vector3.BACK,Vector3.LEFT,Vector3(2.4,.025,.23))
		row(Vector3(2.19,y,-2.58),Vector3.BACK,Vector3.LEFT,2.36,.34)
		for z: float in [-2.6,-1.4,-.2]:
			bar(Vector3(2.39,y-.18,z),Vector3(2.20,y-.02,z),.02)
	sign_(2,Vector3(2.17,2.66,-1.3),-PI*.5)
	town.crate("bk_map","bk_beam",Vector3(1.165,1.35,-2.55),.03,PI*.5,true,Vector2(.6,.46))
	flight(1.14,2.4,-2.9,-1.,0.,F2,14,.25)
	for i in range(1,13):      # 단마다 쌓인 책
		if dice.randf()<.85:
			heap(Vector3(2.20,(i+1)*F2/14.,-2.9-(i+.5)*.25),dice.randi_range(2,7),PI*.5)
	# 두 계단 사이의 비스듬한 널
	var down := Vector3(0,F2,-3.5)
	town.face("bk_ceil",Vector3(1.14,-.22,-2.9),Vector3.RIGHT,down.normalized(),Vector2(1.26,down.length()))
	hung(Vector3(1.62,2.16,-1.55),2.9,.95,3.)
	town.lamp(Vector3(1.6,2.5,-5.),"ffcf90",.7,2.6)
	town.lamp(Vector3(1.75,2.2,-6.95),"ffcf90",.55,2.2)

func flight(x0: float,x1: float,z: float,way: float,y0: float,y1: float,n: int,run: float,loose_ := false) -> void:
	var rise := (y1-y0)/n
	for i in n:
		var y := y0+rise*(i+1)
		var at := Vector3((x0+x1)*.5,y-.04,z+way*run*(i+.5))
		var put := func(o: Vector3) -> void:
			var s := Vector2(x1-x0,run+.03)
			town.face("bk_tread",o+Vector3(-s.x*.5,.04,-s.y*.5),Vector3.RIGHT,Vector3.BACK,s,Vector2.ZERO,null,Vector2i.ONE,true)
			slab("bk_riser",o,Vector3(s.x,.038,s.y))
			town.face("bk_riser",o+Vector3(-s.x*.5 if way<0. else s.x*.5,0,-way*run*.5),Vector3.RIGHT if way<0. else Vector3.LEFT,Vector3.DOWN,Vector2(s.x,absf(rise)-.03),Vector2.ZERO,null,Vector2i.ONE,true)
		if loose_:
			treads.append(piece(at,0.,func() -> void: put.call(Vector3.ZERO)))
			press.append(0.)
		else:
			put.call(at)

# 뒷방: 마당을 보는 창과 가죽 의자, 지구본과 지도
func backroom(_node: Node3D) -> void:
	taste = [.30,.0,.20,.12]
	shelf(Vector3(-2.4,0,-4.55),Vector3.FORWARD,1.4,2.55,7)
	shelf(Vector3(1.02,0,-6.5),Vector3.BACK,1.95,2.55,7)
	shelf(Vector3(1.0,0,-4.5),Vector3.LEFT,2.1,2.55,7)
	shelf(Vector3(-2.4,0,-7.3),Vector3.RIGHT,1.7,2.55,7,.22)
	island(Vector3(-.25,0,-5.95),Vector3.BACK,.8,1.02,3)
	town.loose("bk_globe",Vector3(-.25,1.08,-6.1)).scale = Vector3.ONE*1.3
	town.face("bk_open1",Vector3(-.44,1.085,-5.86),Vector3.RIGHT,Vector3.BACK,town.extent("bk_open1"),Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bk_yard",Vector3(-2.46,2.2,-6.08),Vector3.FORWARD,Vector3.DOWN,Vector2(.87,1.25))
	frame_(Vector3(-2.4,.95,-6.08),Vector3.FORWARD,.87,1.25,.12)
	slab("bk_beam",Vector3(-2.36,.90,-6.515),Vector3(.16,.05,1.05))
	bar(Vector3(-2.4,.95,-6.515),Vector3(-2.4,2.2,-6.515),.03,"bk_beam")
	bar(Vector3(-2.4,1.62,-6.08),Vector3(-2.4,1.62,-6.95),.03,"bk_beam")
	armchair(Vector3(-1.86,.02,-6.50),PI*.5-.25,"bk_leather")
	town.actor("bk_dozer_nap",Vector3(-1.80,.07,-6.49),PI*.5-.25,.0)
	stool(Vector3(-1.32,.02,-7.0),.40)
	heap(Vector3(-1.32,.42,-7.0),4)
	sign_(4,Vector3(-2.10,2.40,-5.2),PI*.5)
	sign_(5,Vector3(.74,2.40,-5.5),-PI*.5)
	sign_(3,Vector3(-.02,2.40,-4.79),PI)
	for k: Array in [[-2.0,-6.05,7],[.80,-6.62,3],[-.25,-5.42,4]]:
		heap(Vector3(k[0],.02,k[1]),k[2])
	town.lamp(Vector3(-2.15,1.7,-6.5),"ffd9a0",1.1,2.4)
	hung(Vector3(-.95,2.05,-5.4),2.9,.95,3.)
	hung(Vector3(.40,2.16,-6.55),2.9,.65,2.6)
	for i in 2:
		slab("bk_seat",Vector3(-.05,.02+i*.20,-7.19-i*.10),Vector3(1.1,.20,.34),"bk_riser")

# ---- 서고: 옛 곳간. 천장까지 책이고 회랑이 두른다. 지붕창으로 낮은 볕이 든다.
func hall_(node: Node3D) -> void:
	const B := -11.25
	const F := -7.45
	deck("bk_floor",-2.4,2.4,B,F+.12,H0)
	wall("bk_siding",Vector2(-2.4,F),Vector2(-2.4,B),H0,6.1)
	wall("bk_siding",Vector2(2.4,B),Vector2(2.4,F),H0,6.1)
	wall("bk_siding",Vector2(-2.4,B),Vector2(2.4,B),H0,6.1)
	wall("bk_siding",Vector2(2.4,F),Vector2(-2.4,F),H0,F2,[[1.9,3.0,H0,2.5]])
	wall("bk_siding",Vector2(2.4,F),Vector2(-2.4,F),F2,6.1,[[1.9,3.0,F2,5.3]])
	# 지붕: 가운데가 트였다
	for k: Array in [[-2.4,2.4,B,-10.],[-2.4,2.4,-8.5,F],[-2.4,-.9,-10.,-8.5],[.9,2.4,-10.,-8.5]]:
		town.face("bk_ceil",Vector3(k[1],6.1,k[2]),Vector3.LEFT,Vector3.BACK,Vector2(k[1]-k[0],k[3]-k[2]))
	for z: float in [-10.,-8.5]:
		slab("bk_beam",Vector3(0,5.95,z),Vector3(4.8,.17,.15))
	for x: float in [-.9,-.3,.3,.9]:
		slab("bk_beam",Vector3(x,6.02,-9.25),Vector3(.06,.10,1.5))
	slab("bk_beam",Vector3(0,6.04,-9.25),Vector3(1.8,.05,.05))
	# 회랑
	for k: Array in [[-2.4,2.4,B,-10.1],[1.25,2.4,-10.1,F+.13],[-1.62,1.25,-8.4,F+.13]]:
		deck("bk_floor",k[0],k[1],k[2],k[3],F2)
		town.face("bk_ceil",Vector3(k[1],F2-.14,k[2]),Vector3.LEFT,Vector3.BACK,Vector2(k[1]-k[0],k[3]-k[2]))
	slab("bk_beam",Vector3(-.575,F2-.18,-10.1),Vector3(3.65,.20,.07))
	slab("bk_beam",Vector3(-.185,F2-.18,-8.4),Vector3(2.87,.20,.07))
	slab("bk_beam",Vector3(1.25,F2-.18,-9.25),Vector3(.07,.20,1.7))
	slab("bk_beam",Vector3(-1.62,F2-.18,-7.92),Vector3(.07,.20,.95))
	for k: Array in [[1.25,-10.1],[1.25,-8.4],[-1.60,-8.4],[-1.60,-10.1]]:
		slab("bk_beam",Vector3(k[0],H0,k[1]),Vector3(.12,F2-H0-.15,.12))
	rail(Vector3(-1.6,F2,-10.1),Vector3(1.25,F2,-10.1))
	rail(Vector3(1.25,F2,-10.1),Vector3(1.25,F2,-8.4))
	rail(Vector3(1.25,F2,-8.4),Vector3(-1.6,F2,-8.4))
	rail(Vector3(-1.6,F2,-8.4),Vector3(-1.6,F2,-7.5))
	taste = [.36,.04,.10,.08]
	# 아래층 책장
	shelf(Vector3(2.4,H0,B+.02),Vector3.BACK,3.7,2.42,7)
	shelf(Vector3(-1.62,H0,B),Vector3.RIGHT,3.75,2.42,7)
	shelf(Vector3(2.12,H0,F),Vector3.LEFT,1.55,2.42,7)
	shelf(Vector3(-.66,H0,F),Vector3.LEFT,.9,2.42,7)
	taste = [.46,.06,.12,.06]
	# 회랑 책장
	shelf(Vector3(2.4,F2,B+.02),Vector3.BACK,3.7,2.5,7)
	shelf(Vector3(-2.4,F2,B),Vector3.RIGHT,4.5,2.5,7)
	shelf(Vector3(2.12,F2,F),Vector3.LEFT,1.55,2.5,7)
	shelf(Vector3(-.66,F2,F),Vector3.LEFT,.95,2.5,7)
	# 가파른 계단과 그 밑의 계단 책장
	flight(-2.36,-1.66,-8.1,-1.,H0,F2,11,.2)
	bar(Vector3(-1.66,H0+.86,-8.1),Vector3(-1.66,F2+.86,-10.3),.035,"bk_beam")
	bar(Vector3(-1.66,H0,-8.1),Vector3(-1.66,F2-.03,-10.2),.06,"bk_beam")
	for i in 6:
		var t := i/5.
		bar(Vector3(-1.66,lerpf(H0,F2,t),lerpf(-8.1,-10.3,t)),Vector3(-1.66,lerpf(H0,F2,t)+.86,lerpf(-8.1,-10.3,t)),.022)
	for k: Array in [[-8.62,.56,1],[-9.18,1.24,3],[-9.74,1.92,5]]:
		shelf(Vector3(-1.93,H0,k[0]),Vector3.FORWARD,.55,k[1]*.92,k[2],.26,false)
	town.crate("bk_map","bk_beam",Vector3(-2.37,3.6,-9.1),.03,PI*.5,true)
	sign_(8,Vector3(2.10,2.66,-9.3),-PI*.5)
	sign_(9,Vector3(.2,2.66,-10.96))
	sign_(0,Vector3(2.10,5.40,-9.3),-PI*.5)
	# 바닥 한가운데: 깔개, 낡은 의자, 펼친 큰 책
	town.face("bk_rug",Vector3(-1.05,H0+.006,-10.05),Vector3.RIGHT,Vector3.BACK,Vector2(2.15,1.6),Vector2.ZERO,null,Vector2i.ONE,true)
	armchair(Vector3(1.22,H0,-9.72),-PI*.5-.45,"bk_cloth1")
	piece(Vector3(1.55,H0,-9.12),0.,func() -> void:
		slab("bk_beam",Vector3(0,0,0),Vector3(.26,.03,.26))
		bar(Vector3(0,0,0),Vector3(0,1.42,0),.026)
		town.loose("bk_shade",Vector3(0,1.36,0)))
	town.lamp(Vector3(1.55,H0+1.32,-9.12),"ffcf90",1.6,3.2)
	town.lamp(Vector3(-.5,H0+2.0,-9.0),"ffcf90",.7,2.6)
	steps(Vector3(-.72,H0,-9.72),0.)
	town.actor("lingerer_perch",Vector3(-.72,H0+.0,-9.66),0.,.3)
	town.actor("bk_kid_floor",Vector3(-.20,H0+.01,-9.36),.35,.2)
	town.actor("bk_reader_seat",Vector3(1.17,H0+.06,-9.70),-PI*.5-.45,.45)
	town.actor("bk_croucher_low",Vector3(1.72,H0,-10.50),PI*.5,.1)
	town.actor("cat_loaf",Vector3(-1.0,F2,-10.62),.4,0.)
	note(2,Vector3(1.25,H0+1.5,-8.335),0.)
	bundle(Vector3(-2.02,H0,-7.62),.3,3)
	for k: Array in [[-1.12,-9.45,9],[.86,-10.55,7],[-1.36,-10.62,12],[1.86,-7.95,8],[-1.28,-9.95,5]]:
		heap(Vector3(k[0],H0,k[1]),k[2])
	for k: Array in [[1.98,-10.8,6],[1.98,-7.86,9],[-1.42,-7.86,5]]:
		heap(Vector3(k[0],F2,k[1]),k[2])
	ladder(Vector3(1.55,H0,-8.72),Vector3(2.12,2.74,-8.72),Vector3.BACK)
	bar(Vector3(2.11,H0+2.24,-11.2),Vector3(2.11,H0+2.24,-7.5),.022)
	ladder(Vector3(.5,F2,-10.55),Vector3(.5,F2+2.3,-10.97),Vector3.RIGHT)
	hung(Vector3(.0,2.55,-7.95),F2-.14,.9,2.8,"bk_bulb")
	hung(Vector3(-.4,2.5,-10.62),F2-.14,1.15,3.2,"bk_bulb")
	hung(Vector3(1.8,2.5,-10.),F2-.14,.8,2.6,"bk_bulb")
	hung(Vector3(.3,4.30,-9.3),6.1,1.25,3.6)
	hung(Vector3(-1.5,5.1,-10.7),6.1,.7,2.8,"bk_bulb")
	hung(Vector3(1.8,5.1,-7.95),6.1,.7,2.8,"bk_bulb")
	ray = SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(-3.4,12.4,-11.2)).looking_at(Vector3(.75,2.4,-8.75),Vector3.UP)
	ray.light_color = Color("ffc584")
	ray.light_energy = 7.5
	ray.spot_range = 18.
	ray.spot_angle = 16.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	ray.light_cull_mask = HALL
	ray.shadow_enabled = true
	ray.shadow_bias = .03
	ray.shadow_caster_mask = HALL
	ray.light_volumetric_fog_energy = 2.2
	node.add_child(ray)
	# 볕 줄기에 뜬 먼지
	var from := Vector3(-.55,6.05,-9.55)
	var to := Vector3(.75,2.9,-8.75)
	for k in 2:
		var quad := QuadMesh.new()
		quad.size = Vector2(3.7,1.3)
		var m := MeshInstance3D.new()
		m.mesh = quad
		var mat := ShaderMaterial.new()
		# 안개가 이 판에까지 덧입혀지면 판의 가장자리가 드러나고 하늘창이 가려진다
		mat.shader = Shader.new()
		mat.shader.code = (load("res://pixel/mote.gdshader") as Shader).code.replace("blend_add;","blend_add, fog_disabled;")
		mat.set_shader_parameter("size",quad.size)
		mat.set_shader_parameter("seed",k*11.+3.)
		mat.set_shader_parameter("beam",0.)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var way := (to-from).normalized()
		var over := way.cross(Vector3.BACK if k==0 else Vector3.RIGHT).normalized()
		m.basis = Basis(way,over,way.cross(over))
		m.position = (from+to)*.5
		node.add_child(m)

func rail(a: Vector3,b: Vector3) -> void:
	var up := Vector3.UP
	bar(a+up*.92,b+up*.92,.055,"bk_beam")
	bar(a+up*.12,b+up*.12,.022)
	var n := int(a.distance_to(b)/.13)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		bar(p,p+up*.92,.05 if i%n==0 else .016,"bk_beam" if i%n==0 else "bk_iron")

# ---- 2층: 창가 열람실과 서가
func upper_(_node: Node3D) -> void:
	deck("bk_floor",-2.4,1.14,-7.45,-.02,F2)
	deck("bk_floor",1.14,2.4,-2.9,-.02,F2)
	deck("bk_floor",1.14,2.4,-7.45,-6.4,F2)
	town.face("bk_ceil",Vector3(2.4,TOP,-7.45),Vector3.LEFT,Vector3.BACK,Vector2(4.8,7.4))
	for z: float in [-1.6,-3.2,-4.8,-6.4]:
		slab("bk_beam",Vector3(0,TOP-.20,z),Vector3(4.8,.20,.15))
	slab("bk_beam",Vector3(1.0,TOP-.36,-3.7),Vector3(.15,.18,7.3))
	wall("bk_plaster",Vector2(-2.4,0),Vector2(-2.4,-7.45),F2,TOP)
	wall("bk_plaster",Vector2(2.4,-7.45),Vector2(2.4,0),F2-.2,TOP)
	wall("bk_plaster",Vector2(-2.4,-7.36),Vector2(2.4,-7.36),F2,TOP,[[1.8,2.9,F2,5.3]])
	wall("bk_plaster",Vector2(2.4,-.12),Vector2(-2.4,-.12),F2,TOP,[[2.275,3.87,3.61,5.42]])
	frame_(Vector3(-.6,F2,-7.42),Vector3.RIGHT,1.1,2.2,.22)
	frame_(Vector3(.125,3.61,-.12),Vector3.LEFT,1.595,1.81,.08)
	# 계단 구멍 둘레
	slab("bk_beam",Vector3(1.12,F2-.2,-4.65),Vector3(.06,.21,3.5))
	slab("bk_beam",Vector3(1.77,F2-.2,-2.9),Vector3(1.26,.21,.06))
	rail(Vector3(1.14,F2,-2.9),Vector3(2.36,F2,-2.9))
	rail(Vector3(1.14,F2,-6.35),Vector3(1.14,F2,-2.9))
	# 창가: 책을 넣은 긴 걸상
	slab("bk_seat",Vector3(-.67,F2+.40,-.38),Vector3(1.8,.05,.50),"bk_beam")
	for x: float in [-1.55,-.67,.21]:
		slab("bk_beam",Vector3(x,F2,-.38),Vector3(.04,.40,.46))
	for x: float in [-1.52,-.64]:
		row(Vector3(x+.83,F2+.03,-.60),Vector3.LEFT,Vector3.FORWARD,.80,.33)
	for k: Array in [[-1.24,0],[-.66,2],[-.08,1]]:
		slab("bk_cloth%d"%k[1],Vector3(k[0],F2+.45,-.37),Vector3(.50,.06,.44))
	town.face("bk_open2",Vector3(-.86,F2+.517,-.50),Vector3.RIGHT,Vector3.BACK,town.extent("bk_open2")*.7,Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("bk_rug",Vector3(-1.1,F2+.006,-2.55),Vector3.RIGHT,Vector3.BACK,Vector2(2.2,1.65),Vector2.ZERO,null,Vector2i.ONE,true)
	armchair(Vector3(-1.70,F2,-1.30),PI*.5-.35,"bk_leather")
	armchair(Vector3(1.68,F2,-1.30),-PI*.5+.3,"bk_cloth0")
	piece(Vector3(-1.80,F2,-.62),0.,func() -> void:
		slab("bk_seat",Vector3(0,.48,0),Vector3(.36,.03,.36),"bk_beam")
		bar(Vector3.ZERO,Vector3(0,.48,0),.05,"bk_beam")
		slab("bk_beam",Vector3.ZERO,Vector3(.26,.03,.26)))
	green(Vector3(-1.80,F2+.51,-.62),.95)
	piece(Vector3(1.80,F2,-.52),0.,func() -> void:
		slab("bk_cards",Vector3(0,.0,0),Vector3(.62,.86,.42),"bk_beam")
		slab("bk_seat",Vector3(0,.86,0),Vector3(.68,.03,.46),"bk_beam"))
	green(Vector3(1.72,F2+.89,-.50),.85)
	heap(Vector3(2.0,F2+.89,-.50),4,.4)
	town.actor("leaner_seat",Vector3(-.10,F2+.03,-.50),PI-.2,.5)
	town.actor("cat_loaf",Vector3(-1.24,F2+.51,-.38),PI+.5,.3)
	note(1,Vector3(.72,F2+1.55,-.132),PI)
	taste = [.14,.24,.0,.0]
	shelf(Vector3(-2.4,F2,-1.95),Vector3.FORWARD,4.4,2.35,7)
	shelf(Vector3(2.4,F2,-2.7),Vector3.BACK,.85,2.1,6)
	heap(Vector3(.62,F2,-.40),9)
	for z: float in [-3.85,-5.65]:
		island(Vector3(-1.05,F2,z),Vector3.BACK,1.15,2.02,6)
	shelf(Vector3(1.09,F2,-6.25),Vector3.BACK,3.15,1.72,5,.26)
	shelf(Vector3(-2.4,F2,-7.36),Vector3.RIGHT,1.72,2.35,7)
	shelf(Vector3(.62,F2,-7.36),Vector3.RIGHT,1.75,2.35,7)
	sign_(1,Vector3(-1.05,F2+2.12,-3.24))
	sign_(2,Vector3(-1.05,F2+2.12,-5.04))
	sign_(5,Vector3(-2.10,F2+2.42,-4.),PI*.5)
	steps(Vector3(.40,F2,-3.92),PI*.5)
	town.actor("climber_reach",Vector3(.36,F2+.40,-3.94),PI*.5,.2)
	stool(Vector3(-.95,F2,-4.75),.42)
	stool(Vector3(.86,F2,-2.35),.44)
	heap(Vector3(.86,F2+.44,-2.35),3)
	for k: Array in [[-2.0,-1.85,6],[.62,-6.45,8],[-.68,-3.12,5],[-2.02,-6.9,9],[2.1,-6.9,11],[1.1,-.42,6]]:
		heap(Vector3(k[0],F2,k[1]),k[2])
	hung(Vector3(.05,F2+1.95,-1.75),TOP,1.0,3.4)
	hung(Vector3(-.10,F2+2.02,-4.4),TOP,.95,3.)
	hung(Vector3(-1.72,F2+2.05,-5.4),TOP,.55,2.4,"bk_bulb")
	hung(Vector3(.6,F2+2.02,-6.7),TOP,.75,2.8)
	hung(Vector3(1.78,F2+1.5,-4.6),TOP,.7,3.,"bk_bulb")
	town.lamp(Vector3(-.67,F2+1.5,-.55),"ffb878",1.3,3.2)

# ---- 지하: 옛 술 곳간이었던 벽돌 칸. 고서와 지도
func cellar_(_node: Node3D) -> void:
	const T := -.20
	deck("bk_cellar",-2.4,2.4,-7.1,-.25,B1)
	town.face("bk_ceil",Vector3(1.08,T,-7.1),Vector3.LEFT,Vector3.BACK,Vector2(3.48,6.85))
	town.face("bk_ceil",Vector3(2.4,T,-3.0),Vector3.LEFT,Vector3.BACK,Vector2(1.32,2.75))
	for z: float in [-1.2,-2.6,-4.05,-5.4,-6.6]:
		slab("bk_beam",Vector3(-.66,T-.17,z),Vector3(3.48,.17,.16))
	wall("bk_brick",Vector2(-2.4,-.25),Vector2(-2.4,-7.1),B1,T)
	wall("bk_brick",Vector2(2.4,-7.1),Vector2(2.4,-.25),B1,.0)
	wall("bk_brick",Vector2(-2.4,-7.1),Vector2(2.4,-7.1),B1,.0)
	wall("bk_brick",Vector2(2.4,-.25),Vector2(-2.4,-.25),B1,T,[[2.7,3.7,-1.05,-.45]])
	wall("bk_brick",Vector2(1.02,-7.1),Vector2(1.02,-.25),B1,T,[[4.5,5.5,B1,-.55]])
	wall("bk_brick",Vector2(1.14,-.25),Vector2(1.14,-7.1),B1,.0,[[1.35,2.35,B1,-.55]])
	frame_(Vector3(1.08,B1,-2.6),Vector3.BACK,1.,2.05)
	flight(1.14,2.4,-6.6,1.,0.,B1,12,.25,true)
	for x: float in [1.17,2.37]:
		bar(Vector3(x,-.12,-6.6),Vector3(x,B1-.02,-3.55),.07,"bk_beam")
	bar(Vector3(2.32,.82,-6.6),Vector3(2.32,B1+.85,-3.6),.045,"bk_seat")
	for i in 5:
		var t := i/4.
		bar(Vector3(2.32,lerpf(0.,B1,t),lerpf(-6.6,-3.6,t)),Vector3(2.32,lerpf(.82,B1+.85,t),lerpf(-6.6,-3.6,t)),.028)
	# 길바닥 높이의 살창으로 저녁빛이 샌다
	town.face("bk_yard",Vector3(-.30,-.45,-.22),Vector3.LEFT,Vector3.DOWN,Vector2(1.,.6))
	for i in 7:
		bar(Vector3(-1.24+i*.15,-1.05,-.26),Vector3(-1.24+i*.15,-.45,-.26),.022)
	taste = [.16,.0,.0,.46]
	shelf(Vector3(-2.4,B1,-.9),Vector3.FORWARD,5.9,2.1,6)
	shelf(Vector3(1.02,B1,-6.95),Vector3.BACK,4.2,2.1,6)
	shelf(Vector3(-1.95,B1,-7.1),Vector3.RIGHT,2.95,2.1,6)
	island(Vector3(-.68,B1,-3.2),Vector3.RIGHT,1.55,1.95,5)
	island(Vector3(-1.62,B1,-4.7),Vector3.RIGHT,1.0,1.95,5)
	island(Vector3(.40,B1,-4.7),Vector3.RIGHT,1.15,1.95,5)
	sign_(5,Vector3(-.68,B1+2.03,-2.90))
	sign_(3,Vector3(.40,B1+2.03,-4.40))
	# 지도 책상
	piece(Vector3(.08,B1,-6.02),0.,func() -> void:
		slab("bk_seat",Vector3(0,.70,0),Vector3(1.25,.045,.60),"bk_beam")
		for x: float in [-.56,.56]:
			for z: float in [-.24,.24]:
				slab("bk_beam",Vector3(x,0,z),Vector3(.06,.70,.06))
		slab("bk_cards",Vector3(.34,.36,0),Vector3(.44,.33,.5),"bk_beam"))
	town.face("bk_open1",Vector3(-.17,B1+.752,-6.20),Vector3.RIGHT,Vector3.BACK,town.extent("bk_open1")*1.35,Vector2.ZERO,null,Vector2i.ONE,true)
	green(Vector3(.52,B1+.745,-6.12),1.15)
	heap(Vector3(-.46,B1+.745,-6.0),5)
	slab("bk_shelf",Vector3(.0,B1+.44,-6.56),Vector3(.40,.04,.36))
	town.actor("scholar_pore",Vector3(.0,B1,-6.50),0.,.1)
	armchair(Vector3(-1.62,B1,-5.95),PI*.5-.5,"bk_leather")
	town.face("bk_rug",Vector3(-1.5,B1+.006,-5.7),Vector3.RIGHT,Vector3.BACK,Vector2(2.2,.0+1.),Vector2.ZERO,null,Vector2i.ONE,true)
	stool(Vector3(-1.72,B1,-1.12),.42)
	stool(Vector3(.62,B1,-1.0),.33)
	town.actor("bk_clerk_tie",Vector3(.60,B1,-1.03),-2.4,.1)
	for i in 4:      # 통로 벽의 사과 궤짝
		for j in 3 if i in [1,2] else 2:
			crate_(Vector3(2.39,B1+j*.342,-2.72+i*.565),Vector3.BACK,["old","old","set","small"][(i*2+j)%4])
	for i in 3:
		print_((i+1)%3,Vector3(2.375,B1+3.42-i*.87,-5.9+i*1.0),-PI*.5)
	town.crate("bk_map","bk_beam",Vector3(.10,B1+1.15,-.29),.03,PI,true,Vector2(1.0,.77))
	town.crate("bk_map","bk_beam",Vector3(2.37,B1+1.12,-1.6),.03,-PI*.5,true)
	for k: Array in [[1.38,-.46,7],[-.55,-1.55,4],[-1.48,-2.75,6],[-.9,-6.8,9]]:
		heap(Vector3(k[0],B1,k[1]),k[2])
	for k: Array in [[-.34,-.52,4],[-.66,-.50,3],[.02,-.50,2],[1.74,-.46,4],[2.05,-.46,2],[-.98,-.52,2],[.30,-.50,3]]:
		bundle(Vector3(k[0],B1,k[1]),PI,k[2])
	ladder(Vector3(-1.62,B1,-2.3),Vector3(-2.12,B1+2.05,-2.3),Vector3.BACK)
	hung(Vector3(1.75,-.85,-1.9),T,.85,2.8,"bk_bulb")
	hung(Vector3(-.5,-.82,-1.75),T-.1,.85,2.9,"bk_bulb")
	hung(Vector3(-.6,-.86,-3.95),T-.1,.75,2.5,"bk_bulb")
	hung(Vector3(-.75,-.84,-5.6),T-.1,.7,2.5,"bk_bulb")
	town.lamp(Vector3(-.8,-.9,-.75),"ffb878",.9,2.2)
	town.lamp(Vector3(1.75,1.5,-6.5),"ffcf90",1.5,3.6)
	hung(Vector3(2.0,-.30,-4.75),.75,.7,2.6,"bk_bulb")

# ---- 문
func entrance() -> void:
	door = Node3D.new()
	door.position = Vector3(-.30,.02,-.05)
	add_child(door)
	town.stage = door
	town.bins = {}
	var s := Vector2(.97,2.44)
	for z: float in [-.02,.02]:
		town.face("bk_door",Vector3(0,s.y,z),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x]:
		town.face("bk_beam",Vector3(x,s.y,-.02),Vector3.BACK,Vector3.DOWN,Vector2(.04,s.y))
	town.pack()
	for node in door.get_children():
		node.layers = 4|ROOM
		node.set_instance_shader_parameter("fold",Vector4(0,0,1.2,-2.))
	pane(Vector3(.12,2.3,0),Vector3.RIGHT,Vector2(.73,1.44),door)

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
	return near and p.z<.62 and p.z>-11.3 and absf(p.x)<2.5 and p.y>-2. and p.y<7.

func allows(p: Vector3) -> bool:
	if p.z<.12 and p.z>-.75 and gap<.8 and p.y<2.5 and p.y>.5:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else clampf(p.y-1.6,B1,F2)

# ---- 움직임
func tick(delta: float,at: Vector3) -> void:
	var p := to_local(at)
	near = absf(p.x)<24. and p.z<14.
	visible = near
	if not near:
		return
	var close := absf(p.x)<7. and p.z<5.
	floors[3].visible = absf(p.x)<14.
	floors[4].visible = close
	if hold>=0.:
		wanted = hold>.5
	else:
		wanted = p.z>-1.3 and p.z<(1.5 if not wanted else 1.8) and absf(p.x-.2)<(.8 if p.z>0. else 1.2) and p.y<2.5 and p.y>0.
	gap = move_toward(gap,1. if wanted else 0.,delta/1.1)
	settle()
	var now: float = floorf(town.clock*15.)/15.
	for i in lamps.size():
		lamps[i].rotation.z = .009*sin(now*.8+i*2.3)
	if bob:
		bob.rotation.z = .13*sin(now*PI)
	# 밟은 단은 눌리며 기운다. 발을 떼면 천천히 돌아온다.
	for i in treads.size():
		var z := -6.6+(i+.5)*.25
		var on := p.x>1.1 and absf(p.z-z)<.14 and p.y<1.7
		press[i] = lerpf(press[i],1. if on else 0.,1.-exp(-delta*(22. if on else 7.)))
		treads[i].position.y = B1/12.*(i+1)-.04-.012*press[i]
		treads[i].rotation.z = (.016 if i%2 else -.020)*press[i]
	ray.light_energy = 7.5*(1.+.04*sin(now*.5)+.02*sin(now*1.3))

func settle() -> void:
	door.rotation.y = 1.45*smoothstep(0.,1.,gap)

# ---- 소리. 때는 tools/pixel/own/book.py 의 동작에서 책장이 넘어가고 책이 덮이는 때와 같다.
func ground_of(p: Vector3) -> String:
	if p.y-1.6<B1+.3:
		return "concrete"                    # 지하 돌바닥
	if p.x>1.36 and p.z<-2.95 and p.z>-6.65 and p.y<F2+1.5:
		return "creak"                       # 골목의 두 계단
	return "concrete" if p.z>-.1 or p.x>1.3 and p.z>-3. and p.y<2.2 else "wood"

func noises(ears: Node3D) -> void:
	var habits := {"bookman_read":[["page",[.24,.40]]],"lingerer_perch":[["page",[.32,.74]]],"leaner_browse":[["page",[.28,.62]]],"bk_lady_seat":[["page",[.22,.48]]],"bk_reader_seat":[["page",[.22,.48]]],"leaner_seat":[["page",[.22,.48]]],
		"bk_kid_floor":[["page",[.36,.78]]],"climber_reach":[["pull",[.50]],["put",[.79]]],"bk_croucher_low":[["pull",[.34]],["put",[.77]]],"bk_hunter_cart":[["pull",[.45]],["put",[.80]]],"bk_clerk_tie":[["cloth_soft",[.05,.22,.44]],["put",[.72]]],"bk_student_tachi":[["page",[.12]]],"scholar_pore":[["page",[.97]]]}
	for who in town.cast:
		if is_ancestor_of(who):
			for h: Array in habits.get(who.get_meta("clip"),[]):
				ears.cue(self,who,h[0],h[1])
			if who.get_meta("clip")=="cat_loaf":
				ears.bed(self,"animals/purr",-11.,to_local(who.global_position)+Vector3(0,.1,0),2.6)
	ears.beat(self,Vector3(.89,1.6,-.66),"tick",1.,.5)
	ears.bed(self,"bed_room",-27.)
	ears.door(self,Vector3(.2,1.2,0),"sfx/wood_open","sfx/wood_close")
