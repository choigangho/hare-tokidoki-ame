extends "res://pixel/Shop.gd"
## 라멘집 満天丸. 그을린 삼나무 아래층에 2층 창이 앞으로 나온 집이고, 안은 앞뒤로 길쭉하다.
## 왼쪽은 거리로 창을 낸 주방과 긴 카운터, 오른쪽은 서랍 계단, 맨 안쪽은 좌식 자리다.
const WALK := [Vector2(-26.9,1.2),Vector2(-26.85,4.),Vector2(-26.85,5.2),Vector2(-27.3,6.2),Vector2(-27.3,8.4),Vector2(-27.3,6.2),Vector2(-26.85,5.),Vector2(-26.85,3.2),Vector2(-26.9,1.),Vector2(-30.,0.)]
# 앞면 그림에서 문이 난 자리(m): 왼쪽 끝, 위, 너비, 높이, 그리고 방의 깊이
const DOOR := [2.4375,5.,1.625,2.,7.4]
# 사람들에게 말을 걸며 안쪽까지 걷는 영상. asks 는 말을 거는(E) 때
const FILM := {"clock":31.,"asks":[7.6,16.4,24.6,43.6],"take":[[0.,Vector3(-26.9,1.6,1.9),Vector3(-26.8,1.6,7.)],[2.6,Vector3(-26.85,1.6,4.3),Vector3(-26.8,1.5,9.)],[4.8,Vector3(-27.05,1.6,5.35),Vector3(-26.4,1.45,8.)],[7.,Vector3(-27.75,1.6,6.15),Vector3(-26.6,1.48,5.75)],[14.2,Vector3(-27.75,1.6,6.2),Vector3(-26.6,1.48,5.78)],[16.,Vector3(-27.6,1.6,6.9),Vector3(-25.1,1.62,7.7)],[22.2,Vector3(-27.55,1.6,7.),Vector3(-25.1,1.62,7.7)],
	[24.2,Vector3(-27.5,1.6,7.55),Vector3(-26.6,1.46,8.65)],[30.8,Vector3(-27.5,1.6,7.6),Vector3(-26.6,1.46,8.65)],[33.,Vector3(-27.4,1.6,8.5),Vector3(-26.9,1.35,10.4)],[36.,Vector3(-27.3,1.58,8.85),Vector3(-26.95,1.35,10.4)],[42.4,Vector3(-27.3,1.58,8.85),Vector3(-26.9,1.35,10.4)],[48.6,Vector3(-27.25,1.58,8.9),Vector3(-26.6,1.35,10.4)]]}
const LEFT := -3.1       # 주방 바깥벽
const RIGHT := 1.6
const BAR := -.55        # 카운터 앞판
const BACK := -4.95      # 주방이 끝나고 좌식 자리가 시작되는 곳
const WIRE := Vector2(-1.22,1.90)      # 주문표를 거는 줄(x, 높이)
const TURN := 11.        # 주문 하나가 도는 시간(초)
var chef: MeshInstance3D
var slips: Array[Node3D] = []
var front_: Node3D
var big_lamp: Node3D
var welcome: MeshInstance3D
var order: MeshInstance3D
var aye: MeshInstance3D
var folk: RefCounted      # 사람들의 반응과 말(Folk.gd)

func inside(p: Vector3) -> bool:
	if p.z>-1.25:
		return p.x>-.45 and p.x<1.0 and p.z>-1.3
	return p.z>BACK-.05 and p.x>.12 and p.x<(1.15 if p.z>-2.5 else .72)

const DRIP := [-2.72,-.62,.88]
const DROP_EVERY := [3.1,4.7,2.6]
var clock_: Node3D
var lid: Node3D
var blade: Node3D
var bell: Node3D
var strip: Node3D
var drops: Array[Node3D] = []
var splashes: Array = []
var moths: Array = []

func build() -> void:
	tall = 2.75
	stride = 3.6
	still = true
	var n := int(deep/.07)
	var w := RIGHT-LEFT
	town.face("mt_wall",Vector3(LEFT,tall,0),Vector3.FORWARD,Vector3.DOWN,Vector2(-BACK,tall),Vector2.ZERO,null,Vector2i(70,1))
	town.face("rm_right",Vector3(RIGHT,tall,-deep),Vector3.BACK,Vector3.DOWN,Vector2(deep,tall),Vector2.ZERO,null,Vector2i(n,1))
	town.face("mt_end",Vector3(LEFT,tall,BACK),Vector3.RIGHT,Vector3.DOWN,Vector2(1.9,tall))
	town.face("rm_part",Vector3(-1.2,tall,BACK),Vector3.FORWARD,Vector3.DOWN,Vector2(deep+BACK,tall),Vector2.ZERO,null,Vector2i(35,1))
	town.face("rm_nook",Vector3(-1.2,tall,-deep),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,tall))
	town.face("rm_floor",Vector3(LEFT,.02,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	town.face("rm_ceil",Vector3(LEFT,tall,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	for z: float in [-.9,-2.1,-3.3,-4.5]:
		box("rm_beam","rm_beam",Vector3((LEFT+RIGHT)*.5,tall-.17,z),.12,0.,0.,Vector2(w,.17))
	bar()
	kitchen()
	aisle()
	nook()
	worn()

const STOCK := Vector3(-2.74,.44,-3.22)      # 육수 솥이 앉은 자리
const LID_Y := .52
var fires: Array = []

# o 는 뒤 왼쪽 아래 귀, r 은 앞에서 볼 때 오른쪽, out 은 앞. s 는 너비·높이·깊이
func block(title: String,o: Vector3,r: Vector3,out: Vector3,s: Vector3) -> void:
	var up := Vector3.UP
	var j := Vector2(fposmod(o.x*3.7+o.z,1.),fposmod(o.y*2.3+o.z*1.9,1.))
	town.face(title,o+out*s.z+up*s.y,r,-up,Vector2(s.x,s.y),j)
	town.face(title,o+up*s.y,r,out,Vector2(s.x,s.z),j)
	town.face(title,o+out*s.z,r,-out,Vector2(s.x,s.z),j)
	town.face(title,o+up*s.y,out,-up,Vector2(s.z,s.y),j)
	town.face(title,o+r*s.x+out*s.z+up*s.y,-out,-up,Vector2(s.z,s.y),j)

# 물레로 깎은 듯 둥근 물건. prof 는 아래에서 위로 [높이, 반지름]
func lathe(title: String,at: Vector3,prof: Array,spin := 0.,n := 14) -> void:
	var h: float = maxf(prof[-1][0]-prof[0][0],.001)
	for j in prof.size()-1:
		for i in n:
			var v := []
			for k: Array in [[j,i],[j,i+1],[j+1,i+1],[j+1,i]]:
				var t: float = TAU*k[1]/n+spin
				var o := Vector3(cos(t),0,-sin(t))
				var slant: float = prof[j][1]-prof[j+1][1]
				var rise: float = prof[j+1][0]-prof[j][0]
				v.append([at+o*prof[k[0]][1]+Vector3.UP*prof[k[0]][0],(o*(rise if absf(rise)>.0001 else .0001)+Vector3.UP*slant).normalized(),Vector2(k[1]/float(n),1.-(prof[k[0]][0]-prof[0][0])/h),Vector3(-sin(t),0,-cos(t))])
			quad(title,v)

func quad(title: String,v: Array) -> void:
	town.skin(title)
	if title not in town.bins:
		town.bins[title] = SurfaceTool.new()
		town.bins[title].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = town.bins[title]
	for q: int in [0,2,1,0,3,2]:
		tool.set_normal(v[q][1])
		tool.set_tangent(Plane(v[q][3],1.))
		tool.set_uv(v[q][2])
		tool.add_vertex(v[q][0])

# 네 귀를 바로 주는 비스듬한 판. 그림은 미터 그대로 깔린다
func sheet_(title: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var x := (b-a).normalized()
	var n := (b-a).cross(d-a).normalized()
	var y := x.cross(n)
	var s: Vector2 = town.extent(title)
	quad(title,[a,b,c,d].map(func(p: Vector3) -> Array: return [p,n,Vector2((p-a).dot(x)/s.x,1.-absf((p-a).dot(y))/s.y),x]))

func rod(a: Vector3,b: Vector3,w := .02,title := "mt_iron") -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	for k: Array in [[x,z],[z,-x],[-x,-z],[-z,x]]:
		town.face(title,b+(k[1]-k[0])*w*.5,k[0],-y,Vector2(w,a.distance_to(b)),Vector2(a.x,a.z))

# 위를 덮는 둥근 그림(국물, 거품). r 은 반지름
func top(title: String,at: Vector3,r: float,spin := 0.) -> void:
	var x := Vector3(cos(spin),0,sin(spin))
	var z := Vector3(-sin(spin),0,cos(spin))
	town.face(title,at-(x+z)*r,x,z,Vector2(r*2.,r*2.),Vector2.ZERO,null,Vector2i.ONE,true)

# 따로 움직이는 물건 하나
func piece(at: Vector3,make: Callable) -> Node3D:
	var before: Node3D = town.stage
	var kept: Dictionary = town.bins
	var node := Node3D.new()
	node.position = at
	before.add_child(node)
	town.stage = node
	town.bins = {}
	make.call()
	town.pack()
	for child in node.get_children():
		child.layers = LAYER
		skins.append(child)
	town.stage = before
	town.bins = kept
	return node

# 카운터와 상과 창턱에 놓는 것
func ware(what: String,at: Vector3) -> void:
	var a := at.z*7.+at.x*3.
	match what:
		"set":      # 간장, 고추기름, 후추, 젓가락 통
			lathe("mt_tare",at+Vector3(0,0,-.13),[[0.,.03],[.10,.03],[.12,.012],[.15,.012]],a)
			lathe("mt_iron",at+Vector3(0,.15,-.13),[[0.,.015],[.018,.015],[.019,0.]])
			lathe("mt_chili",at+Vector3(.03,0,-.055),[[0.,.026],[.055,.026],[.062,.018],[.075,.018],[.076,0.]],a+1.)
			lathe("mt_can",at+Vector3(-.035,0,-.05),[[0.,.024],[.085,.024],[.092,.018],[.093,0.]],a+2.)
			lathe("mt_cup",at+Vector3(0,0,.05),[[0.,.036],[.12,.04]],a)
			for i in 9:
				var o: Vector3 = Vector3(cos(i*2.4),0,sin(i*2.4))*(.008+.0025*i)
				rod(at+Vector3(0,.02,.05)+o,at+Vector3(0,.205+.006*(i%3),.05)+o*1.7,.0065,"rm_ledge")
		"beer":
			lathe("mt_brown",at+Vector3(0,0,-.05),[[0.,.034],[.15,.034],[.19,.014],[.245,.013]],a)
			lathe("mt_rim",at+Vector3(0,.245,-.05),[[0.,.015],[.01,.015],[.011,0.]])
			lathe("mt_ale",at+Vector3(-.02,0,.055),[[0.,.026],[.085,.031]],a)
			lathe("mt_foam",at+Vector3(-.02,.085,.055),[[0.,.031],[.022,.032],[.026,0.]],a)
		"water":
			lathe("mt_water",at,[[0.,.027],[.09,.033]],a)
			top("mt_white",at+Vector3(0,.066,0),.02,a)
		"jug":
			lathe("mt_steel",at,[[0.,.062],[.17,.055],[.19,.058],[.205,.03],[.22,.012],[.225,0.]],a)
			rod(at+Vector3(0,.16,-.055),at+Vector3(0,.15,-.105),.014)
			rod(at+Vector3(0,.15,-.105),at+Vector3(0,.06,-.10),.014)
			rod(at+Vector3(0,.06,-.10),at+Vector3(0,.05,-.06),.014)
		"plates":
			for i in 7:
				lathe("mt_white",at+Vector3(.003*sin(i*2.),.013*i,.003*cos(i*3.)),[[0.,.04],[.012,.078],[.014,.078]],a+i)
			top("mt_white",at+Vector3(0,.013*6+.006,0),.05,a)
		_:
			dish(at,1.,a)
			top("mt_soup"+what.right(1),at+Vector3(0,.066,0),.098,a*.5+1.)

func dish(at: Vector3,s := 1.,spin := 0.) -> void:
	lathe("mt_bowl",at,[[0.,.045*s],[.014*s,.047*s],[.03*s,.074*s],[.078*s,.107*s]],spin,16)
	lathe("mt_white",at+Vector3.UP*.034*s,[[0.,.07*s],[.044*s,.103*s]],spin,16)

func stack(at: Vector3,n: int,s := 1.) -> void:
	for i in n:
		dish(at+Vector3(.004*sin(i*2.6),.027*i*s,.004*cos(i*1.7)),s,i*.7)
	top("mt_white",at+Vector3(0,(.027*(n-1)+.036)*s,0),.052*s)

func pool(at: Vector3,w: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,w)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = load("res://pixel/boil.gdshader")
	node.position = at
	add_child(node)

func cauldron(at: Vector3,r: float,h: float) -> void:
	lathe("mt_pot",at,[[0.,r-.004],[.01,r],[h,r]],at.x,18)
	lathe("mt_rim",at+Vector3.UP*h,[[-.012,r],[-.004,r+.014],[.006,r+.012],[.004,r-.006]],0.,18)
	lathe("mt_iron",at+Vector3.UP*(h-.09),[[0.,r-.012],[.09,r-.008]],0.,18)
	for s: float in [-1.,1.]:
		for k: Array in [[-.05,.05]]:
			rod(at+Vector3(s*(r+.035),h*.78,k[0]),at+Vector3(s*(r+.035),h*.78,k[1]),.014,"mt_rim")
			for z: float in k:
				rod(at+Vector3(s*(r-.004),h*.78,z),at+Vector3(s*(r+.04),h*.78,z),.012,"mt_rim")

# 함석 후드. at 은 입의 왼쪽 뒤 아래 귀, s 는 입의 너비·높이·깊이, neck 은 목의 너비·높이·깊이
func hood(at: Vector3,s: Vector3,neck: Vector3) -> void:
	var lip := .10
	block("yt_tin",at,Vector3.RIGHT,Vector3.BACK,Vector3(s.x,lip,.012))
	block("yt_tin",at+Vector3(0,0,s.z-.012),Vector3.RIGHT,Vector3.BACK,Vector3(s.x,lip,.012))
	for x: float in [0.,s.x-.012]:
		block("yt_tin",at+Vector3(x,0,0),Vector3.RIGHT,Vector3.BACK,Vector3(.012,lip,s.z))
	var c := at+Vector3(s.x*.5,s.y,s.z*.5)
	var a := [at+Vector3(0,lip,0),at+Vector3(s.x,lip,0),at+Vector3(s.x,lip,s.z),at+Vector3(0,lip,s.z)]
	var b := [c+Vector3(-neck.x,0,-neck.z)*.5,c+Vector3(neck.x,0,-neck.z)*.5,c+Vector3(neck.x,0,neck.z)*.5,c+Vector3(-neck.x,0,neck.z)*.5]
	for i in 4:
		var j := (i+1)%4
		sheet_("yt_tin",a[j],a[i],b[i],b[j])
	town.face("yt_filter",at+Vector3(.012,lip-.01,.012),Vector3.RIGHT,Vector3.BACK,Vector2(s.x-.024,s.z-.024))
	block("yt_duct",c+Vector3(-neck.x*.5,0,-neck.z*.5),Vector3.RIGHT,Vector3.BACK,Vector3(neck.x,tall-c.y,neck.z))
	block("yt_band",c+Vector3(-neck.x*.5-.012,.02,-neck.z*.5-.012),Vector3.RIGHT,Vector3.BACK,Vector3(neck.x+.024,.05,neck.z+.024))

# 왼쪽 벽을 따라: 웍 화구, 낮은 화구에 앉힌 육수 솥
func hearth() -> void:
	block("mt_steel",Vector3(LEFT,0,-2.86),Vector3.RIGHT,Vector3.BACK,Vector3(.66,.80,.98))
	town.face("mt_range",Vector3(LEFT+.664,.80,-1.88),Vector3.FORWARD,Vector3.DOWN,Vector2(.98,.80),Vector2(.14,0))
	town.face("mt_soot",Vector3(LEFT+.03,.806,-2.68),Vector3.RIGHT,Vector3.BACK,Vector2(.6,.62),Vector2.ZERO,null,Vector2i.ONE,true)
	var c := Vector3(-2.72,.80,-2.37)
	lathe("mt_iron",c,[[0.,.17],[.09,.15],[.095,.13]],0.,16)
	for i in 3:
		var title := "mt_fire%d"%i
		var node := piece(c+Vector3(0,.10,0),func() -> void: lathe(title,Vector3.ZERO,[[0.,.10],[.075,.135]],0.,12))
		fires.append(node)
	town.lamp(c+Vector3(.05,.22,.0),"ff9a4c",.45,1.3)
	# 불 옆의 기름통과 소금
	lathe("mt_steel",Vector3(-2.94,.80,-1.98),[[0.,.055],[.13,.055],[.135,.045]],0.)
	lathe("mt_white",Vector3(-2.60,.80,-1.96),[[0.,.045],[.06,.055]],0.)
	lathe("mt_tare",Vector3(-2.80,.80,-1.95),[[0.,.035],[.15,.035],[.19,.013],[.23,.013]],1.)
	block("mt_steel",Vector3(LEFT,0,-3.54),Vector3.RIGHT,Vector3.BACK,Vector3(.70,.40,.64))
	lathe("mt_iron",STOCK-Vector3(0,.04,0),[[0.,.20],[.04,.24]],0.,16)
	cauldron(STOCK,.255,.52)
	steam(STOCK+Vector3(.04,.56,0),Vector2(.8,1.1),.5,7.)
	hood(Vector3(LEFT+.01,1.98,-3.56),Vector3(.80,.42,1.72),Vector3(.30,.2,.36))
	rack_of_tools(1.56,-2.80,-1.98)

# 벽에 지른 봉에 국자와 채와 뒤집개를 건다
func rack_of_tools(y: float,z0: float,z1: float) -> void:
	var x := LEFT+.055
	rod(Vector3(x,y,z0),Vector3(x,y,z1),.014,"mt_rim")
	for z: float in [z0+.02,z1-.02]:
		rod(Vector3(LEFT,y,z),Vector3(x,y,z),.014)
	var n := int((z1-z0)/.115)
	for i in n:
		var p := Vector3(x+.012,y,z0+.08+i*.115)
		var l := .26+.03*(i%3)
		rod(p+Vector3(0,.012,0),p-Vector3(0,l,0),.011,"mt_rim")
		match i%4:
			0:
				lathe("mt_steel",p-Vector3(-.01,l+.045,0),[[0.,.012],[.018,.036],[.045,.046]],0.,10)
			1:
				lathe("mt_net",p-Vector3(-.01,l+.04,0),[[0.,.02],[.04,.05]],0.,10)
			2:
				block("mt_steel",p-Vector3(.004,l+.10,.035),Vector3.RIGHT,Vector3.BACK,Vector3(.008,.10,.07))
			3:
				lathe("mt_steel",p-Vector3(-.006,l+.03,0),[[0.,.008],[.012,.026],[.03,.034]],0.,10)

# 고명 썰어 두는 조리대
func bench() -> void:
	block("mt_steel",Vector3(LEFT,0,-4.26),Vector3.RIGHT,Vector3.BACK,Vector3(.66,.85,.68))
	block("mt_board",Vector3(LEFT+.16,.85,-4.18),Vector3.RIGHT,Vector3.BACK,Vector3(.44,.03,.30))
	var p := Vector3(LEFT+.27,.93,-4.13)
	for k: Array in [[0.,.17]]:      # 묶어 조린 고기와 썰어 뉘인 몇 점
		roll_("mt_pork",p,p+Vector3(0,0,k[1]),.05)
	for i in 4:
		roll_("mt_pork",p+Vector3(.012*i,-.038+.004*i,.185+.016*i),p+Vector3(.012*i+.004,-.036+.004*i,.192+.016*i),.048)
	rod(Vector3(LEFT+.50,.885,-4.14),Vector3(LEFT+.50,.885,-4.05),.018,"mt_iron")
	block("mt_rim",Vector3(LEFT+.49,.881,-4.05),Vector3.RIGHT,Vector3.BACK,Vector3(.035,.004,.15))
	# 네모 통에 나눠 담은 파, 죽순, 달걀
	for i in 3:
		var o := Vector3(LEFT+.05+.20*i,.85,-3.82)
		block("mt_steel",o,Vector3.RIGHT,Vector3.BACK,Vector3(.18,.07,.20))
		town.face(["mt_leek","mt_menma","mt_tare"][i],o+Vector3(.012,.0725,.012),Vector3.RIGHT,Vector3.BACK,Vector2(.156,.176))
		if i==2:
			for e in 6:
				lathe("mt_egg",o+Vector3(.045+.045*(e%3),.07,.06+.075*(e/3)),[[0.,.022],[.014,.022],[.024,.014],[.028,0.]],e,8)
		else:
			lathe(["mt_leek","mt_menma"][i],o+Vector3(.09,.072,.10),[[0.,.07],[.022,.045],[.034,0.]],i,9)
	# 위 선반 둘에 그릇
	for y: float in [1.30,1.72]:
		block("mt_steel",Vector3(LEFT,y-.02,-4.30),Vector3.RIGHT,Vector3.BACK,Vector3(.28,.02,.72))
		for z: float in [-4.2,-3.68]:
			rod(Vector3(LEFT+.01,y-.17,z),Vector3(LEFT+.25,y-.02,z),.014)
	for i in 3:
		stack(Vector3(LEFT+.14,1.30,-4.17+i*.235),[6,8,5][i])
		stack(Vector3(LEFT+.14,1.72,-4.17+i*.235),[7,4,6][i],.92)
	town.face("mt_charm",Vector3(LEFT+.012,2.42,-3.74),Vector3.FORWARD,Vector3.DOWN,town.extent("mt_charm"))
	town.face("mt_todo",Vector3(LEFT+.012,1.62,-1.38),Vector3.FORWARD,Vector3.DOWN,town.extent("mt_todo")*.8,Vector2.ZERO,null,Vector2i.ONE,true)
	town.face("mt_towel",Vector3(LEFT+.672,.74,-2.2),Vector3.BACK,Vector3.DOWN,town.extent("mt_towel")*.8,Vector2.ZERO,null,Vector2i.ONE,true)
	rod(Vector3(LEFT+.685,.75,-2.75),Vector3(LEFT+.685,.75,-1.95),.014,"mt_rim")

# 가로로 누운 둥근 것
func roll_(title: String,a: Vector3,b: Vector3,r: float) -> void:
	var d := (b-a).normalized()
	var u := Vector3.UP
	var w := d.cross(u)
	const N := 10
	for i in N:
		var v := []
		for k: Array in [[0,i],[0,i+1],[1,i+1],[1,i]]:
			var t: float = TAU*k[1]/N
			var o := u*cos(t)+w*sin(t)
			v.append([(a if k[0]==0 else b)+o*r,o,Vector2(float(k[0]),k[1]/float(N)),d])
		quad(title,v)
	for e: Array in [[a,-1.],[b,1.]]:
		var side_: Vector3 = w*e[1]
		town.face("mt_cut",e[0]+d*e[1]*.001+(u-side_)*r*.98,side_,-u,Vector2(r,r)*1.96,Vector2.ZERO,null,Vector2i.ONE,true)

# 끝벽: 냉장고 옆에 쌓은 면 상자와 선반, 천장의 형광등
func racks() -> void:
	for i in 6:
		block("mt_box",Vector3(-2.22+.012*sin(i*2.),.02+.156*i,BACK+.02),Vector3.RIGHT,Vector3.BACK,Vector3(.625,.150,.40))
	stack(Vector3(-2.05,.96,BACK+.22),5)
	stack(Vector3(-1.80,.96,BACK+.22),7)
	block("rm_ledge",Vector3(-2.30,1.42,BACK),Vector3.RIGHT,Vector3.BACK,Vector3(.70,.03,.26))
	for i in 5:
		lathe(["mt_brown","mt_tare","mt_brown","mt_brown","mt_tare"][i],Vector3(-2.2+i*.12,1.45,BACK+.13),[[0.,.042],[.17,.042],[.22,.016],[.29,.015],[.295,0.]],i*1.3)
	block("rm_ledge",Vector3(-2.30,1.90,BACK),Vector3.RIGHT,Vector3.BACK,Vector3(.70,.03,.26))
	for i in 3:
		lathe("mt_can",Vector3(-2.18+i*.2,1.93,BACK+.13),[[0.,.075],[.19,.075],[.20,.07],[.201,0.]],i*2.)
	block("mt_iron",Vector3(-2.0,tall-.24,-3.5),Vector3.RIGHT,Vector3.BACK,Vector3(.10,.03,1.3))
	for z: float in [-3.4,-2.3]:
		rod(Vector3(-1.95,tall-.21,z),Vector3(-1.95,tall,z),.012)
	town.face("mt_tube",Vector3(-1.97,tall-.245,-3.48),Vector3.BACK,Vector3.RIGHT,Vector2(1.25,.045),Vector2.ZERO,null,Vector2i.ONE,true)
	person("mt_wokker_toss",Vector3(-2.13,0,-2.37),-PI*.5,.4)

# 앞뒤로 긴 카운터. 앞에서 보면 손님이 한 사람처럼 겹쳐 있다가 걸어 들어갈수록 하나씩 떨어져 나온다.
func bar() -> void:
	var z0 := -.9
	var long := -.12-BACK+z0
	town.face("rm_counter",Vector3(BAR,1.,z0-long),Vector3.BACK,Vector3.DOWN,Vector2(long,1.),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_counter",Vector3(BAR-.8,1.,z0),Vector3.RIGHT,Vector3.DOWN,Vector2(.8,1.))
	town.face("rm_countertop",Vector3(BAR,1.,z0-long),Vector3.BACK,Vector3.LEFT,Vector2(long,.56),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.56,1.25,z0-long),Vector3.BACK,Vector3.DOWN,Vector2(long,.25),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.56,1.25,z0-long),Vector3.BACK,Vector3.LEFT,Vector2(long,.25),Vector2.ZERO,null,Vector2i(54,1))
	town.face("rm_ledge",Vector3(BAR-.81,1.25,z0),Vector3.RIGHT,Vector3.DOWN,Vector2(.25,.25))
	for k: Array in [["set",-1.32],["beer",-1.72],["water",-1.98],["jug",-2.24],["water",-2.72],["set",-2.98],["water",-3.48],["beer",-3.72],["water",-4.12],["set",-4.42]]:
		ware(k[0],Vector3(BAR-.36+.05*sin(k[1]*9.),1.,k[1]))
	# 턱 위: 막 나온 그릇, 포개 둔 접시, 젓가락 상자
	ware("bowl0",Vector3(BAR-.68,1.25,-1.12))
	ware("bowl1",Vector3(BAR-.68,1.25,-4.30))
	ware("bowl2",Vector3(BAR-.69,1.25,-4.56))
	ware("plates",Vector3(BAR-.69,1.25,-2.02))
	ware("plates",Vector3(BAR-.68,1.25,-3.26))
	var seats := [-1.55,-2.3,-3.05,-3.8,-4.5]
	for z: float in seats:
		thing("rm_stool",Vector3(-.2,0,z),.05)
	for k: Array in [["suit_eat",0,.1],["grandpa_sit",1,.0],["girl_eat",3,.5],["worker_drink",4,.3]]:
		person(k[0],Vector3(-.22,.19,seats[k[1]]),-PI*.5,k[2])
	for k in 4:
		hang(Vector3(BAR-.22,1.98,-1.35-k*1.05),"ffc690",.80,2.9,k==1)
	# 천장 밑으로 내린 차림표
	for i in 13:
		var tag := thing("rm_tag%d"%i,Vector3(RIGHT-.05,2.05,-.62-i*.17),.03,true)
		tag.rotation.y = -PI*.5
		tag.visible = i<10 and i%2==0

# 상 위의 물건은 손에 잡히는 크기로 줄여 놓는다.
func small(title: String,at: Vector3) -> void:
	thing(title,at,.05).scale = Vector3.ONE*{"rm_beer":.52,"rm_bowl":.62,"rm_pitcher":.68,"rm_set":.70,"plant0":.55}.get(title,1.)

func kitchen() -> void:
	# 거리로 난 창 바로 뒤가 면 삶는 솥이다. 면을 터는 모습이 밖에서 보인다.
	block("mt_steel",Vector3(-3.0,0,-.88),Vector3.RIGHT,Vector3.BACK,Vector3(1.25,.875,.5))
	town.face("mt_range",Vector3(-1.75,.875,-.885),Vector3.LEFT,Vector3.DOWN,Vector2(1.25,.8125))
	for k in 2:
		var at := Vector3(-2.68+k*.58,.875,-.62)
		cauldron(at,.225,.30)
		pool(at+Vector3(0,.285,0),.42)
		steam(at+Vector3(0,.3,.05),Vector2(.95,1.35),.62,k*2.+1.)
		for i in 3:      # 솥 귀에 걸친 채. 자루가 주방 쪽으로 누웠다
			var x := -.12+.12*i
			lathe("mt_net",at+Vector3(x,.22,-.12),[[0.,.03],[.10,.05]])
			rod(at+Vector3(x,.31,-.14),at+Vector3(x*1.1,.40,-.40),.012,"mt_iron")
	hood(Vector3(-3.06,2.10,-.98),Vector3(1.36,.42,.86),Vector3(.34,.16,.40))
	hearth()
	bench()
	racks()
	chef = person("chef_toss",Vector3(-2.1,.0,-1.2),0.,0.)
	welcome = voice("welcome",Vector3(-1.05,1.62,-3.4))
	order = voice("order",Vector3(-1.05,1.62,-3.4))
	aye = voice("aye",Vector3(-1.12,1.60,-1.5))
	greeter = person("mate_note",Vector3(-1.74,0,-3.5),PI*.5,0.)
	box("rm_fridge","rm_ticket_side",Vector3(-2.68,0,BACK+.34),.6,0.,.0)
	# 주문표를 거는 줄과 양 끝의 받침
	for z: float in [-.98,-4.2]:
		box("rm_beam","rm_beam",Vector3(WIRE.x,WIRE.y-.02,z),.05,0.,0.,Vector2(.05,tall-WIRE.y))
	town.face("metal",Vector3(WIRE.x,WIRE.y+.012,-4.2),Vector3.BACK,Vector3.DOWN,Vector2(3.22,.012),Vector2.ZERO,null,Vector2i(46,1))
	for i in 5:
		var slip := thing("rm_slip%d"%(i%4),Vector3(WIRE.x,WIRE.y-.2,-1.5),.0)
		slip.scale = Vector3.ONE*.7
		slips.append(slip)
	town.lamp(Vector3(-2.2,2.35,-1.5),"f4ead8",.62,3.2)
	town.lamp(Vector3(-2.1,2.35,-3.6),"f0e4d0",.36,3.2)

func aisle() -> void:
	# 서랍 계단: 통로 쪽 옆면과 디딤판, 앞판. 2층 음악다방으로 오른다.
	var step := .4375
	var z0 := -2.65
	var x := .95
	town.face("rm_tansu",Vector3(x,2.1875,z0-step*5.),Vector3.BACK,Vector3.DOWN,Vector2(step*5.,2.1875),Vector2.ZERO,null,Vector2i(30,1))
	for i in 5:
		var top := step*(i+1)
		town.face("rm_ledge",Vector3(x,top,z0-step*(i+1)),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-x,step),Vector2.ZERO,null,Vector2i(1,6))
		town.face("rm_beam",Vector3(x,top,z0-step*i),Vector3.RIGHT,Vector3.DOWN,Vector2(RIGHT-x,step))
	small("plant0",Vector3(1.29,step,z0-step*.5))
	small("rm_pitcher",Vector3(1.25,step*3.,z0-step*2.5))
	# 들머리: 우산통, 식권 기계, 텔레비전
	thing("rm_umbrellas",Vector3(1.32,0,-.4),.05)
	box("rm_ticket","rm_ticket_side",Vector3(1.32,0,-1.35),.5,-PI*.5,.03)
	box("rm_beam","rm_beam",Vector3(1.0,2.08,BACK+.12),.4,0.,.0,Vector2(.72,.04))
	var tv := thing("rm_tv0",Vector3(.98,2.12,BACK+.26),.04,true)
	tv.rotation.y = -.25
	var reel: Array = []
	for i in 8:
		reel.append("rm_tv%d"%i)
	for i in 5:
		reel.append("rm_tv7" if i%2 else "rm_tv0")
	town.frames[tv] = [reel,6.]
	town.lamp(Vector3(.9,2.2,BACK+.7),"b8c890",.3,2.)
	town.lamp(Vector3(.4,2.3,-.8),"ffb070",.42,3.)

func nook() -> void:
	# 한 단 올린 좌식 자리. 창호로 저녁 해가 든다.
	var high_ := .38
	town.face("rm_tatami",Vector3(-1.2,high_,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(2.8,deep+BACK-.12),Vector2.ZERO,null,Vector2i(1,33))
	town.face("rm_ledge",Vector3(-1.2,high_,BACK-.12),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,.12))
	town.face("rm_counter",Vector3(-1.2,high_-.12,BACK-.13),Vector3.RIGHT,Vector3.DOWN,Vector2(2.8,high_-.12),Vector2(0,.5))
	box("rm_beam","rm_beam",Vector3(.2,2.32,BACK-.12),.1,0.,.0,Vector2(2.8,.16))
	box("rm_ledge","rm_ledge",Vector3(.15,high_+.30,-6.2),.72,0.,.02,Vector2(1.15,.05))
	for x: float in [-.35,.65]:
		box("rm_beam","rm_beam",Vector3(x,high_,-6.2),.5,0.,.02,Vector2(.06,.3))
	ware("bowl1",Vector3(-.12,high_+.35,-6.1))
	ware("beer",Vector3(.28,high_+.35,-6.3))
	ware("water",Vector3(.55,high_+.35,-6.02))
	ware("set",Vector3(.02,high_+.35,-6.42))
	steam(Vector3(-.12,high_+.46,-6.1),Vector2(.4,.5),.45,11.)
	person("student_talk",Vector3(-.72,-.02,-6.25),PI*.5,.2)
	person("aunt_talk",Vector3(1.05,-.02,-6.3),-PI*.5,.6)
	for x: float in [.0,.3]:
		thing("rm_shoes",Vector3(x+.1,.02,BACK+.06),.03)
	hang(Vector3(.15,2.,-6.2),"ffc27a",.9,3.2)
	town.lamp(Vector3(-.3,1.5,-deep+.45),"ffb050",1.2,3.6)

# 가까이 가야 보이는 것들
func worn() -> void:
	town.face("rm_steps",Vector3(-.12,.027,-2.05),Vector3.RIGHT,Vector3.BACK,Vector2(.5625,1.875))
	thing("rm_ash",Vector3(BAR-.13,1.,-2.08),0.)
	steam(Vector3(BAR-.15,1.05,-2.08),Vector2(.16,.55),.34,21.,"dcd6cc")
	box("rm_clock","rm_beam",Vector3(-1.5,1.62,BACK+.05),.09)
	clock_ = pivot(Vector3(-1.5,1.62+.30,BACK+.105),self,LAYER,"rm_pend",.2)
	lid = piece(STOCK+Vector3(0,LID_Y,0),func() -> void:
		lathe("mt_rim",Vector3.ZERO,[[0.,.262],[.02,.258],[.045,.10],[.05,0.]])
		lathe("mt_iron",Vector3(0,.045,0),[[0.,.03],[.035,.035],[.04,0.]]))

# 위 끝이 매인 물건. 매단 자리를 축으로 흔들린다.
func pivot(at: Vector3,under: Node3D,layer: int,title: String,h: float) -> Node3D:
	var node := Node3D.new()
	node.position = at
	under.add_child(node)
	var kept: Node3D = town.stage
	town.stage = node
	var skin: MeshInstance3D = town.loose(title,Vector3(0,-h,0),false)
	skin.layers = layer
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if layer==LAYER:
		skins.append(skin)
	town.stage = kept
	return node

func small_life() -> void:
	# 환풍기는 천천히 돌고, 처마 끝에서는 낮에 온 비가 아직 한 방울씩 듣는다.
	town.crate("rm_vent","metal",Vector3(.72,4.3,.03),.06)
	blade = Node3D.new()
	blade.position = Vector3(.72,4.58,.075)
	front_.add_child(blade)
	town.stage = blade
	town.loose("rm_blade",Vector3(0,-.219,0),false)
	town.stage = front_
	town.loose("rm_grill",Vector3(.72,4.3,.10),false)
	bell = pivot(Vector3(1.02,2.27,.86),front_,1,"rm_furin",.156)
	strip = pivot(Vector3(0,-.13,.002),bell,1,"rm_strip",.344)
	strip.scale = Vector3.ONE*.58
	for i in 3:
		drops.append(town.loose("rm_drop",Vector3.ZERO))
		var set_: Array[Node3D] = []
		for k in 3:
			set_.append(town.loose("rm_splash%d"%k,Vector3(DRIP[i],.01,1.02)))
		splashes.append(set_)
	for i in 2:
		moths.append([town.loose("rm_moth0",Vector3.ZERO),town.loose("rm_moth1",Vector3.ZERO)])

func small_moves() -> void:
	var t := floorf(town.clock*15.)/15.
	clock_.rotation.z = .30*sin(t*PI*2.)
	blade.rotation.z = -t*3.4-.5*sin(t*.6)
	var gust := .5+.5*sin(t*.53)*sin(t*.31+1.)
	bell.rotation.z = (.05+.10*gust)*sin(t*2.3)
	strip.rotation.z = (.10+.35*gust)*sin(t*2.9-.6)
	for i in fires.size():
		fires[i].visible = int(town.clock*10.)%3==i
	# 솥뚜껑은 김이 차면 들썩이다가 한 번 내려앉아 쉰다.
	var push := smoothstep(.35,.7,sin(t*.9))
	lid.position.y = STOCK.y+LID_Y+.014*push*absf(sin(t*17.))
	for i in 3:
		var p := fposmod(town.clock+i*1.37,DROP_EVERY[i])
		var fall := .5*9.8*p*p
		drops[i].visible = fall<2.3
		drops[i].position = Vector3(DRIP[i],2.32-fall,1.02)
		var after := int((p-.685)*15.)
		for k in 3:
			splashes[i][k].visible = p>=.685 and after==k
	for i in 2:
		var u := t*(1.9+i*.6)+i*2.4
		var at := Vector3(-.4+.24*sin(u)+.07*sin(u*3.7),3.62+.12*sin(u*1.6+i)+.04*sin(u*5.),.56+.13*cos(u*1.2))
		var beat := int(town.clock*15.+i)%2
		for k in 2:
			moths[i][k].position = at
			moths[i][k].visible = k==beat

func curtains() -> void:
	curtain("rm_noren",1.6875,.655,2.03,3)

# ---- 앞으로 나온 건물. 방과 달리 멀리서도 언제나 서 있고 접히지 않는다.
func outside() -> void:
	front_ = Node3D.new()
	front_.transform = transform
	town.street.add_child(front_)
	var kept: Dictionary = town.bins
	town.bins = {}
	town.stage = front_
	town.lamp_layers = 7
	eaves(-3.35,1.30,2.80,.98,.44)
	town.crate("rm_sign","rm_beam",Vector3(-.4,2.95,.09),.12)
	for x: float in [-.4]:       # 간판을 비추는 등 하나
		town.face("metal",Vector3(x-.012,3.86,.10),Vector3.BACK,Vector3.DOWN,Vector2(.42,.025))
		town.crate("metal","metal",Vector3(x,3.76,.50),.12,0.,false,Vector2(.16,.09))
		town.lamp(Vector3(x,3.62,.5),"ffd2a0",.34,1.8)
	town.face("rm_side",Vector3(1.75,7.,0),Vector3.FORWARD,Vector3.DOWN,Vector2(7.59,7.))
	bay()
	# 연통과 거기서 나는 김
	town.crate("rm_duct","rm_duct",Vector3(-3.03,3.05,.2),.3,0.,false,Vector2(.3,3.35))
	town.crate("metal","metal",Vector3(-3.03,6.42,.2),.46,0.,false,Vector2(.46,.05))
	puff(Vector3(-3.03,6.36,.45),Vector2(1.,1.3),.5,3.)
	# 창에 단 널: 갓 만 한 그릇을 여기로 내준다
	town.crate("rm_ledge","rm_ledge",Vector3(-2.34,.94,.18),.38,0.,false,Vector2(1.5,.05))
	for x: float in [-2.9,-1.8]:
		town.crate("rm_beam","rm_beam",Vector3(x,.68,.12),.2,0.,false,Vector2(.05,.26))
	ware("bowl0",Vector3(-2.72,.99,.2))
	puff(Vector3(-2.72,1.1,.22),Vector2(.4,.5),.5,2.)
	ware("set",Vector3(-2.05,.99,.2))
	puff(Vector3(-2.35,1.7,.25),Vector2(1.3,1.5),.42,8.)
	town.lamp(Vector3(-2.35,1.7,.7),"ffb25c",1.1,3.2)
	town.lamp(Vector3(.1,1.5,.9),"ffb870",.30,2.6)
	# 커다란 붉은 등
	big_lamp = Node3D.new()
	big_lamp.position = Vector3(-1.2,2.44,.42)
	big_lamp.scale = Vector3.ONE*.62
	front_.add_child(big_lamp)
	town.stage = big_lamp
	town.loose("rm_chochin",Vector3(0,-1.24,0))
	town.stage = front_
	small_life()
	town.lamp(Vector3(-1.25,1.8,1.),"ff8a5c",.16,1.8)
	town.pack()
	town.bins = kept

func puff(at: Vector3,size_in: Vector2,thick: float,seed_in: float) -> void:
	# 바깥에 피는 김. 노을빛을 받아 금빛이다.
	steam(at,size_in,thick,seed_in,"ffcf9a")
	var node := get_child(get_child_count()-1)
	remove_child(node)
	front_.add_child(node)

# 기와를 얹은 처마: 윗면, 처마 끝 막새, 서까래가 보이는 밑면, 양 끝 널
func eaves(x0: float,x1: float,y: float,out: float,drop: float) -> void:
	var slope := Vector3(0,-drop,out)
	var w := x1-x0
	town.face("rm_tile",Vector3(x0,y,0),Vector3.RIGHT,slope.normalized(),Vector2(w,slope.length()))
	town.face("rm_tile_end",slope+Vector3(x0,y+.05,.012),Vector3.RIGHT,Vector3.DOWN,Vector2(w,.156))
	town.face("rm_eave",Vector3(x0,y-.12,0),Vector3.RIGHT,slope.normalized(),Vector2(w,slope.length()))
	town.face("rm_beam",slope+Vector3(x0,y-.02,-.01),Vector3.RIGHT,Vector3.DOWN,Vector2(w,.11))
	for x: float in [x0,x1]:
		town.face("rm_beam",Vector3(x,y,0),slope.normalized(),Vector3.DOWN,Vector2(slope.length(),.14))
	town.crate("rm_tile","rm_tile",Vector3((x0+x1)*.5,y-.02,.05),.14,0.,false,Vector2(w,.12))
	for x: float in [x0+.3,(x0+x1)*.5+.32,x1-.25]:      # 처마를 받치는 까치발
		var leg := Vector3(0,.55,.62)
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x+.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),Vector3.RIGHT,leg.normalized(),Vector2(.08,leg.length()))

# 2층 창은 앞으로 60cm 나온다.
func bay() -> void:
	var c := Vector3(-1.62,4.18,0)
	var s := Vector2(2.3125,1.75)
	var out := .6
	town.face("rm_bay",c+Vector3(-s.x*.5,s.y,out),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("rm_bay_side",c+Vector3(-s.x*.5,s.y,0),Vector3.BACK,Vector3.DOWN,Vector2(out,s.y))
	town.face("rm_bay_side",c+Vector3(s.x*.5,s.y,out),Vector3.FORWARD,Vector3.DOWN,Vector2(out,s.y))
	town.face("rm_eave",c+Vector3(-s.x*.5,0,0),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,out))
	for x: float in [-1.,0.,1.]:
		town.crate("rm_beam","rm_beam",c+Vector3(x,-.13,out*.5+.04),out+.08,0.,false,Vector2(.12,.13))
	var y := c.y+s.y+.26
	var slope := Vector3(0,-.30,out+.28)
	town.face("rm_tile",Vector3(c.x-s.x*.5-.15,y,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.face("rm_tile_end",slope+Vector3(c.x-s.x*.5-.15,y+.05,.01),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x+.3,.156))
	town.face("rm_eave",Vector3(c.x-s.x*.5-.15,y-.1,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.crate("rm_uta","rm_beam",Vector3(.62,6.02,.08),.1)
	town.loose("plant0",c+Vector3(-.75,.42,out+.12)).scale = Vector3.ONE*.6

# ---- 움직임
func live(_delta: float,_at: Vector3) -> void:
	if folk==null and cast_ready():
		gather()
	if folk:
		folk.tick(_delta,to_local(_at),spread>.6 and to_local(_at).z<.3)
	orders()
	small_moves()
	var t := floorf(town.clock*15.)/15.
	big_lamp.rotation.z = .035*sin(t*1.1)+.012*sin(t*2.9)

# 점원이 받아 적고 → 줄에 집어 톡 밀고 → 주문표가 주방장 앞까지 미끄러져 가고 → 주방장이 떼어 본다.
func orders() -> void:
	var t: float = fposmod(town.clock+3.,TURN)
	var lap := floori((town.clock+3.)/TURN)
	var since: float = town.clock-said
	var met: bool = folk!=null and (folk.all.mate.turn>0. or folk.busy_until>town.clock)      # 내가 누구와 말하는 동안에는 주문을 부르지 않는다
	if met and folk.all.mate.turn>0.:
		pass
	elif said>=0. and since<1.6:
		town.play(greeter,"mate_bow",since)
	elif t<2.:
		town.play(greeter,"mate_note",t)
	elif t<3.66:
		town.play(greeter,"mate_pin",t-2.)
	else:
		town.play(greeter,"mate_wipe")
	# 점원이 밀어 보내며 주문을 부르고, 주방장이 떼어 보며 받는다. 손님을 맞는 동안에는 부르지 않는다.
	utter(welcome,since-.3 if said>=0. else -1.,2.)
	utter(order,t-3.1 if not met and (said<0. or since>3.2) else -1.,2.)
	var cook := t-6.2
	utter(aye,cook-1.2 if not met else -1.,1.3)
	var busy := cook>-.3 and cook<2.45
	town.play(chef,"chef_pluck" if cook>0. and cook<2.18 else "chef_toss",cook if cook>0. and cook<2.18 else -1.)
	chef.set_meta("heading",PI*.5*(smoothstep(-.3,0.,cook)*(1.-smoothstep(2.18,2.45,cook))) if busy else 0.)
	# 줄에는 늘 석 장이 밀려 있고, 맨 앞 장이 떨어지면 한 칸씩 당겨진다.
	for i in slips.size():
		var slip := slips[i]
		var turn_ := posmod(i-lap,slips.size())
		var shown := turn_<4 and not (turn_==3 and t<2.9) and not (turn_==0 and t>6.85)
		slip.visible = shown
		if not shown:
			continue
		var pull := smoothstep(7.1,7.5,t)
		var z := -1.42-.15*(turn_-pull)
		var sway := .05*sin(town.clock*2.1+i*1.7)
		if turn_==3:
			var go := clampf((t-3.2)/1.25,0.,1.)
			go = go*go*(3.-2.*go)
			z = lerpf(-3.42,z,go)
			sway += .75*sin(go*PI)*(1. if go<.8 else -.6)+.35*exp(-maxf(t-4.45,0.)*2.4)*sin((t-4.45)*13.)*float(t>4.45)
		else:
			sway += .30*exp(-maxf(t-4.42-.05*(3-turn_),0.)*3.)*sin((t-4.42)*14.)*float(t>4.42)+.25*exp(-maxf(t-7.5,0.)*3.)*sin((t-7.5)*13.)*float(t>7.5)
		slip.position.z = z+sway*.12
		slip.position.y = WIRE.y-.2+absf(sway)*.03
		slip.set_meta("sway",sway)

# ---- 사람들. 대사는 ramen_talk.json, 돌아보는 그림은 tools/pixel/own/manten.py
func cast_ready() -> bool: return greeter!=null and visible

func gather() -> void:
	folk = load("res://pixel/Folk.gd").new(self,"res://pixel/shops/ramen_talk.json")
	if town.filming and "ramen" in OS.get_cmdline_user_args():
		folk.asks = FILM.asks.map(func(t: float) -> float: return FILM.clock+t)
	var who := {}
	for node in town.cast:
		if is_ancestor_of(node):
			who[node.get_meta("clip")] = node
	var bite := [.94,.10]
	folk.add("suit",who.suit_eat,["mt_suit_out","mt_suit_in"],bite,{"swing":1.35})
	folk.add("girl",who.girl_eat,["mt_girl_out","mt_girl_in"],bite,{"swing":1.35})
	folk.add("grandpa",who.grandpa_sit,["mt_grandpa_out","mt_grandpa_in"],[],{"swing":1.35})
	folk.add("worker",who.worker_drink,["mt_worker_out","mt_worker_in"],[.84,.18],{"swing":1.35})
	# 돌아앉는 동안 상에 내려놓은 그릇
	var stood: Node3D = town.stage
	town.stage = self
	for k: Array in [["suit",-1.55,"bowl0"],["girl",-3.8,"bowl1"],["worker",-4.5,"bowl2"]]:
		folk.all[k[0]].bowl = piece(Vector3(BAR-.12,1.,k[1]),func() -> void: ware(k[2],Vector3.ZERO))
		folk.all[k[0]].bowl.visible = false
	# 통로에 되비친 빛. 돌아앉은 손님의 얼굴이 어둠에 묻히지 않게
	town.lamp_layers = LAYER
	town.lamp(Vector3(.95,1.75,-2.6),"ffcf98",.65,3.4)
	town.lamp_layers = 0
	town.stage = stood
	folk.add("student",who.student_talk,["mt_student_meet"],[],{"tall":1.36,"reach":2.6})
	folk.add("aunt",who.aunt_talk,["mt_aunt_meet"],[],{"tall":1.36,"reach":2.6})
	folk.add("mate",greeter,["mt_mate_meet"],[],{"swing":-1.1,"tall":1.66,"reach":2.7})
	folk.add("chef",chef,[],[],{"tall":1.78,"reach":2.8})
	folk.add("wokker",who.mt_wokker_toss,[],[],{"tall":1.76,"reach":2.8})

# ---- 소리. 때는 tools/pixel/own/manten.py 와 people.py 의 동작에서 밥이 떨어지고 면을 털고 후루룩하는 때와 같다.
func ground_of(_p: Vector3) -> String: return "concrete"

func noises(ears: Node3D) -> void:
	var habits := {"mt_wokker_toss":[["sizzle",[.17,.37,.57]],["clank",[.71,.84]]],"chef_toss":[["flick",[.53,.71]]],"suit_eat":[["slurp",[.38]]],"girl_eat":[["slurp",[.38]]],"worker_drink":[["bowl",[.84]]]}
	for who in town.cast:
		if is_ancestor_of(who):
			for h: Array in habits.get(who.get_meta("clip"),[]):
				ears.cue(self,who,h[0],h[1])
	ears.bed(self,"bed_wok",-3.,Vector3(-2.6,1.,-2.37),13.)
	ears.bed(self,"bed_boil",-7.,STOCK+Vector3(0,.5,0),9.)
	ears.bed(self,"bed_diners",-6.,Vector3(0,1.,-5.6),12.)
	# 점원이 주문표를 뜯고(2.2초) 줄에 집고(2.9초), 주방장이 떼어 본다(6.9초)
	for k: Array in [[2.2,-3.5,"page"],[2.9,-3.42,"tick"],[6.9,-1.42,"page"]]:
		ears.beat(self,Vector3(WIRE.x,1.7,k[1]),k[2],TURN,k[0]-3.,0.,5.)
	ears.beat(self,Vector3(BAR-.5,1.2,-3.6),"bowl",8.3,2.1,-2.)
	ears.beat(self,Vector3(-2.6,1.,-4.3),"bowl",5.7,4.4,-6.)
	for i in 3:
		ears.beat(self,Vector3(DRIP[i],.05,1.02),"drip",DROP_EVERY[i],.685-i*1.37,0.,5.)
	ears.door(self,Vector3(0,1.1,0),"door_slide","door_slide")
	ears.veil(self,.0,1.1)
