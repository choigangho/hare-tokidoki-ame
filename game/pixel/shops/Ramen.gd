extends "res://pixel/Shop.gd"
## 라멘집 満天丸. 그을린 삼나무 아래층에 2층 창이 앞으로 나온 집이고, 안은 앞뒤로 길쭉하다.
## 왼쪽은 거리로 창을 낸 주방과 긴 카운터, 오른쪽은 네 사람 탁자가 한 줄로 놓이고, 서쪽 벽을 따라 서랍 계단이 2층으로 오른다.
## 옆 골목(1.5m)을 집 안으로 들여 넓혔다. 2층은 의자에 앉는 자리이고, 내민 창의 바닥이 그대로 거리를 내려다보는 상이 된다.
const WALK := [Vector2(-26.9,1.2),Vector2(-26.85,4.),Vector2(-26.95,4.75),Vector2(-27.3,6.2),Vector2(-27.6,8.6),Vector2(-27.6,10.6),Vector2(-27.6,8.6),Vector2(-27.3,5.4),Vector2(-27.5,4.85),Vector2(-29.55,4.85),Vector2(-29.55,9.3),Vector2(-27.7,9.3),Vector2(-27.6,5.4),Vector2(-25.4,5.36),Vector2(-24.4,5.36),Vector2(-25.4,5.36),Vector2(-25.4,9.35),Vector2(-27.6,9.35),Vector2(-29.55,9.3),Vector2(-29.55,4.85),Vector2(-27.3,4.85),Vector2(-26.9,4.75),Vector2(-26.85,3.2),Vector2(-26.9,1.),Vector2(-30.,0.)]
# 앞면 그림에서 문이 난 자리(m): 왼쪽 끝, 위, 너비, 높이, 그리고 방의 깊이
const DOOR := [2.4375,5.,1.625,2.,7.4]
# 거리에서 들어와 탁자 줄을 지나고, 서랍 계단으로 2층에 올라 내민 창까지 가는 영상. asks 는 말을 거는(E) 때
const FILM := {"clock":31.,"asks":[9.6],"take":[[0.,Vector3(-27.6,1.6,-1.6),Vector3(-26.9,3.6,4.2)],[3.,Vector3(-26.95,1.6,1.4),Vector3(-26.9,1.9,5.)],[5.6,Vector3(-26.85,1.6,4.3),Vector3(-27.1,1.4,9.)],[8.4,Vector3(-27.3,1.6,5.6),Vector3(-28.2,1.2,8.6)],[10.,Vector3(-27.4,1.6,6.1),Vector3(-26.6,1.48,5.75)],[14.6,Vector3(-27.4,1.6,6.2),Vector3(-26.6,1.48,5.8)],[17.,Vector3(-27.5,1.6,7.),Vector3(-28.4,1.1,8.9)],[21.,Vector3(-27.6,1.6,9.),Vector3(-27.,1.2,10.6)],[24.,Vector3(-27.6,1.6,9.4),Vector3(-28.6,1.1,6.6)],[28.,Vector3(-27.5,1.6,6.4),Vector3(-29.4,1.5,4.9)],[29.2,Vector3(-27.4,1.6,4.95),Vector3(-29.5,1.55,4.8)],[30.6,Vector3(-28.4,1.6,4.86),Vector3(-29.7,1.7,5.2)],[32.2,Vector3(-29.5,1.6,5.),Vector3(-29.5,2.4,7.4)],[33.6,Vector3(-29.55,1.75,5.5),Vector3(-29.5,3.2,8.)],[38.4,Vector3(-29.55,5.,8.8),Vector3(-29.2,4.9,11.)],[40.4,Vector3(-29.1,5.1,9.3),Vector3(-26.8,4.7,9.5)],[43.,Vector3(-27.8,5.1,9.3),Vector3(-26.4,4.5,7.)],[47.,Vector3(-27.6,5.1,7.8),Vector3(-26.,4.6,4.4)],[51.,Vector3(-27.6,5.1,5.7),Vector3(-25.6,4.6,4.4)],[54.,Vector3(-26.4,5.1,5.36),Vector3(-24.6,4.5,4.6)],[57.,Vector3(-25.4,5.1,5.36),Vector3(-24.9,4.4,6.6)],[61.,Vector3(-25.38,5.1,7.4),Vector3(-24.9,4.6,9.6)],[65.,Vector3(-25.4,5.1,9.2),Vector3(-26.4,4.6,6.)],[70.,Vector3(-25.6,5.1,9.35),Vector3(-26.8,4.7,4.6)]]}
const LEFT := -3.1       # 주방 바깥벽
const RIGHT := 3.1
const STAIR := 2.25      # 서랍 계단의 옆면. 여기서 서쪽 벽까지가 계단이다
const F2 := 3.5          # 2층 바닥
const TOP := 6.2
const FOOT := -1.2       # 첫 단
const HEAD := -4.7       # 마지막 단
const WELL := -1.9       # 2층 바닥이 뚫리기 시작하는 곳
const UP := 16           # 2층의 빛 층
const BAY := [-2.78,.75] # 내민 창의 왼쪽과 오른쪽
# 발 디딜 자리 [x0, x1, za, zb, za 의 높이, zb 의 높이, 단 수]
const WAYS := [
	[-.45,.85,-1.3,-.2,0.,0.,0],[-.45,2.95,-.86,-.36,0.,0.,0],[.12,.86,-5.2,-.8,0.,0.,0],[.56,.88,-6.9,-5.1,0.,0.,0],[2.42,2.95,-1.3,-.36,0.,0.,0],
	[2.42,2.95,HEAD-.05,FOOT,F2,0.,15],[-1.5,2.95,-5.5,HEAD-.03,F2,F2,0],[.4,1.3,-5.5,-1.,F2,F2,0],[-2.9,2.95,-1.3,-.98,F2,F2,0],[2.1,2.95,-1.6,-.6,F2,F2,0],[-1.72,-1.18,-5.4,-1.,F2,F2,0]]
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

var up_: Node3D           # 2층
var far_up: MeshInstance3D
var floors: Array = []
var lift_: Array[Node3D] = []      # 음식 승강기 안의 그릇: 아래층, 위층
var lamps_up: Array[Node3D] = []

func height(w: Array,z: float) -> float:
	if not w[6]:
		return w[4]
	var t: float = clampf((z-w[2])/(w[3]-w[2]),0.,1.)*w[6]
	return lerpf(w[4],w[5],minf(floorf(t)+smoothstep(.1,.7,t-floorf(t)),w[6])/w[6])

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
	return near and p.z>-deep and p.y<7. and p.x>LEFT and p.x<RIGHT and (p.z<-.3 or p.z<.5 and p.y<3. and absf(p.x)<wide*.5+.3)

func allows(p: Vector3) -> bool:
	if p.z>-.35 and p.y<3.:
		return absf(p.x)<leaf*(ease_door(gap))-.26
	if p.y<2.6 and p.z<=-piston()+.45:
		return false
	return not under(p).is_empty()

func stand(p: Vector3) -> float:
	var h := under(p)
	return h[0] if h else F2 if p.y>4.4 else 0.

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
	town.face("rm_right",Vector3(1.6,tall,-deep),Vector3.RIGHT,Vector3.DOWN,Vector2(RIGHT-1.6,tall),Vector2(.17,0))
	town.face("rm_floor",Vector3(LEFT,.02,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(w,deep),Vector2.ZERO,null,Vector2i(1,n))
	if "--loft=a" in OS.get_cmdline_user_args():
		for k: Array in [[LEFT,STAIR,-deep,-4.55],[-.75,STAIR,-4.55,-1.55],[LEFT,STAIR,-1.55,0.]]:
			town.face("rm_ceil",Vector3(k[0],tall,k[2]),Vector3.RIGHT,Vector3.BACK,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(k[0]-LEFT,k[2]+deep),null,Vector2i(1,maxi(1,int((k[3]-k[2])/.07))))
	else:
		town.face("rm_ceil",Vector3(LEFT,tall,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(STAIR-LEFT,deep),Vector2.ZERO,null,Vector2i(1,n))
	for k: Array in [[WELL,0.],[-deep,HEAD]]:      # 계단 위는 뚫려 있다
		town.face("rm_ceil",Vector3(STAIR,tall,k[0]),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-STAIR,k[1]-k[0]))
	for z: float in [-.9,-2.1,-3.3,-4.5,-6.]:
		var to_ := RIGHT if z>WELL or z<HEAD else STAIR
		box("rm_beam","rm_beam",Vector3((LEFT+to_)*.5,tall-.17,z),.12,0.,0.,Vector2(to_-LEFT,.17))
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
func roll_(title: String,a: Vector3,b: Vector3,r: float,cut := true) -> void:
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
	if not cut:
		return
	for e: Array in [[a,-1.],[b,1.]]:
		var side_: Vector3 = w*e[1]
		town.face("mt_cut",e[0]+d*e[1]*.001+(u-side_)*r*.98,side_,-u,Vector2(r,r)*1.96,Vector2.ZERO,null,Vector2i.ONE,true)

# 끝벽: 냉장고 옆에 쌓은 면 상자와 선반, 천장의 형광등
func racks() -> void:
	for i in 6:
		block("mt_box",Vector3(-2.22+.012*sin(i*2.),.02+.156*i,BACK+.02),Vector3.RIGHT,Vector3.BACK,Vector3(.625,.150,.40))
	stack(Vector3(-2.05,.96,BACK+.22),5)
	stack(Vector3(-1.80,.96,BACK+.22),7)
	hatch(Vector3(-1.95,1.20,BACK+.02),Vector2(.62,.70),.27)
	lift_.append(piece(Vector3(-1.95,1.33,BACK+.17),func() -> void:
		dish(Vector3.ZERO,.9)
		top("mt_soup0",Vector3(0,.060,0),.088)))
	block("rm_ledge",Vector3(-2.30,1.93,BACK),Vector3.RIGHT,Vector3.BACK,Vector3(.70,.03,.26))
	for i in 2:
		lathe("mt_can",Vector3(-2.2+i*.18,1.96,BACK+.13),[[0.,.075],[.19,.075],[.20,.07],[.201,0.]],i*2.)
	for i in 3:
		lathe(["mt_brown","mt_tare","mt_brown"][i],Vector3(-1.88+i*.11,1.96,BACK+.13),[[0.,.042],[.17,.042],[.22,.016],[.29,.015],[.295,0.]],i*1.3)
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
		var tag := thing("rm_tag%d"%i,Vector3(STAIR-.04,2.0,-1.5-i*.17),.03,true)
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

# 음식 승강기의 문. at 은 밑변 가운데의 뒤, 안은 비어 있다
func hatch(at: Vector3,s: Vector2,thick: float) -> void:
	var o := at+Vector3(-s.x*.5,0,0)
	town.face("mt_soot",o+Vector3(0,s.y,.004),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)
	for x: float in [0.,s.x-.012]:
		block("mt_steel",o+Vector3(x,0,0),Vector3.RIGHT,Vector3.BACK,Vector3(.012,s.y,thick))
	for y: float in [.10,s.y-.03]:
		block("mt_steel",o+Vector3(0,y,0),Vector3.RIGHT,Vector3.BACK,Vector3(s.x,.02,thick))
	for x: float in [.12,s.x-.12]:
		rod(o+Vector3(x,.12,.02),o+Vector3(x,s.y-.03,.02),.014)
	town.face("mu_lift",o+Vector3(0,s.y,thick+.002),Vector3.RIGHT,Vector3.DOWN,s,Vector2.ZERO,null,Vector2i.ONE,true)

func steps_() -> void:
	const N := 15
	var rise := F2/N
	var w := RIGHT-STAIR
	for i in N:
		var y := rise*(i+1)
		var z := FOOT-.25*i
		town.face("mu_beam",Vector3(STAIR,y-.03,z-.02),Vector3.RIGHT,Vector3.DOWN,Vector2(w,rise-.03),Vector2(i*.31,.1))
		if i==N-1:
			break
		block("mu_tread",Vector3(STAIR-.012,y-.03,z-.27),Vector3.RIGHT,Vector3.BACK,Vector3(w+.012,.03,.29))
		var h := minf(y-.03,tall)      # 옆면은 단마다 서랍을 짜 넣은 장
		town.face("mu_tansu",Vector3(STAIR,h,z-.25),Vector3.BACK,Vector3.DOWN,Vector2(.25,h),Vector2(3.25-.25*i,3.5-h))
	rod(Vector3(RIGHT-.06,.92,FOOT+.1),Vector3(RIGHT-.06,F2+.92,HEAD),.045,"mu_frame")
	for i in 5:
		var p := Vector3(RIGHT-.06,.92,FOOT+.1).lerp(Vector3(RIGHT-.06,F2+.92,HEAD),.05+i*.225)
		rod(p,p+Vector3(.06,-.04,0),.02)

func aisle() -> void:
	steps_()
	# 들머리: 우산통, 식권 기계, 2층을 가리키는 나무패
	thing("rm_umbrellas",Vector3(1.22,0,-.3),.05)
	box("rm_ticket","rm_ticket_side",Vector3(1.32,0,-1.35),.5,-PI*.5,.03)
	box("mu_guide","rm_beam",Vector3(2.66,2.12,WELL+.72),.02,0.,.0)
	for x: float in [2.35,2.97]:
		rod(Vector3(x,2.38,WELL+.72),Vector3(x,tall,WELL+.72),.012)
	# 벽을 등진 한 줄의 네 사람 탁자
	board_(Vector3(1.66,.02,-2.46),0.,[[-1,1,"mu_nurse_noodle",.0],[-1,-1,"mu_clerk_noodle",.3]],1)
	board_(Vector3(1.66,.02,-4.32),0.,[[1,1,"mu_captain_broth",.2],[1,-1,"mu_wife_chat",.0]],2)
	board_(Vector3(1.66,.02,-6.18),0.,[[-1,-1,"mu_driver_noodle",.1]],0)
	for z: float in [-2.46,-4.32,-6.18]:
		hang(Vector3(1.66,1.98,z),"ffc690",.78,2.7)
	# 거리 쪽 진열창의 뒤판
	town.face("rm_right",Vector3(RIGHT,tall,-.34),Vector3.LEFT,Vector3.DOWN,Vector2(RIGHT-1.75,tall),Vector2(1.6,0))
	town.face("rm_beam",Vector3(1.75,tall,-.34),Vector3.BACK,Vector3.DOWN,Vector2(.34,tall))
	town.lamp(Vector3(2.6,2.1,-.8),"ffbf80",.5,2.6)
	town.lamp(Vector3(.4,2.3,-.8),"ffb070",.42,3.)

# 네 사람 탁자와 의자. seats 의 한 사람은 [x 쪽 ±1, z 쪽 ±1, 동작, 어긋나는 때]. 빈자리에도 의자는 반듯이 넣어 둔다
func board_(at: Vector3,turned: float,seats: Array,fare: int,w := 1.1,all := true) -> void:
	var b := Basis(Vector3.UP,turned)
	var o := func(x: float,y: float,z: float) -> Vector3: return at+b*Vector3(x,y,z)
	block("mu_table",o.call(-w*.5,.685,-.35),b.x,b.z,Vector3(w,.034,.70))
	town.face("mu_table",o.call(-w*.5,.72,-.35),b.x,b.z,Vector2(w,.70),Vector2.ZERO,null,Vector2i.ONE,true)
	for z: float in [-.30,.27]:
		block("mu_frame",o.call(-w*.5+.05,.62,z),b.x,b.z,Vector3(w-.1,.065,.03))
	for x: float in [-w*.5+.06,w*.5-.06]:
		for z: float in [-.29,.29]:
			rod(o.call(x,0,z),o.call(x,.685,z),.048,"mu_frame")
	var taken := {}
	for k: Array in seats:
		taken[Vector2i(k[0],k[1])] = true
	for sx: int in ([-1,1] if all else [0]):
		for sz: int in [-1,1]:
			var sat: bool = taken.has(Vector2i(sx,sz))
			chair_(o.call(sx*.27,0,sz*(.58 if sat else .46)),turned+(PI if sz>0 else 0.))
			if sat:
				ware("water",o.call(sx*.27+.17,.72,sz*.24))
	for k: Array in seats:
		town.actor(k[2],o.call(k[0]*.27,0,k[1]*.58),turned+(PI if k[1]>0 else 0.),k[3])
	ware("set",o.call(w*.5-.12,.72,0))
	match fare:
		1:
			plate_("mu_gyoza",o.call(-.03,.72,.02),turned)
		2:
			plate_("mu_gyoza",o.call(.08,.72,-.12),turned+.2)
			ware("beer",o.call(-.12,.72,.05))
		3:
			lathe("mt_white",o.call(-.05,.72,.03),[[0.,.05],[.02,.09],[.022,.09]],0.)
			lathe("mu_rice",o.call(-.05,.735,.03),[[0.,.078],[.03,.06],[.05,.03],[.055,0.]],1.)
	if taken.size()<3:
		ware("jug",o.call(-w*.5+.14,.72,-.02))

func plate_(title: String,at: Vector3,turned: float) -> void:
	var b := Basis(Vector3.UP,turned)
	block("mu_plate",at+b*Vector3(-.12,0,-.07),b.x,b.z,Vector3(.24,.018,.14))
	for i in 5:
		block(title,at+b*Vector3(-.095+i*.038,.018,-.045),b.x,b.z,Vector3(.032,.028,.09))

# 등받이가 낮은 나무 의자. 붉은 비닐 방석은 카운터 걸상과 같은 천이다
func chair_(at: Vector3,turned: float) -> void:
	var b := Basis(Vector3.UP,turned)
	var o := func(x: float,y: float,z: float) -> Vector3: return at+b*Vector3(x,y,z)
	block("mu_vinyl",o.call(-.18,.43,-.17),b.x,b.z,Vector3(.36,.035,.35))
	block("mu_frame",o.call(-.19,.395,-.19),b.x,b.z,Vector3(.38,.035,.38))
	for x: float in [-.165,.165]:
		rod(o.call(x,0,.165),o.call(x,.40,.165),.034,"mu_frame")
		rod(o.call(x,0,-.175),o.call(x,.82,-.225),.034,"mu_frame")
		rod(o.call(x,.16,.165),o.call(x,.16,-.175),.02,"mu_frame")
	block("mu_frame",o.call(-.185,.70,-.235),b.x,b.z,Vector3(.37,.12,.022))
	for x: float in [-.07,0.,.07]:
		rod(o.call(x,.43,-.19),o.call(x,.70,-.218),.016,"mu_frame")

func nook() -> void:
	# 맨 안쪽: 창호를 곁에 둔 탁자 하나. 저녁 해가 든다
	box("rm_beam","rm_beam",Vector3((STAIR-1.2)*.5,2.32,BACK-.12),.1,0.,.0,Vector2(STAIR+1.2,.16))
	board_(Vector3(-.35,.02,-6.2),PI*.5,[],3)
	ware("bowl1",Vector3(-.58,.74,-6.0))
	ware("beer",Vector3(-.10,.74,-6.42))
	person("student_talk",Vector3(-.88,.0,-5.93),PI*.5,.2)
	person("aunt_talk",Vector3(.19,.0,-6.47),-PI*.5,.6)
	steam(Vector3(-.58,.84,-6.0),Vector2(.4,.5),.45,11.)
	hang(Vector3(-.35,2.,-6.2),"ffc27a",.9,3.2)
	town.lamp(Vector3(-.3,1.5,-deep+.45),"ffb050",1.2,3.6)
	# 상인방에 매단 텔레비전
	box("rm_beam","rm_beam",Vector3(1.0,2.00,BACK+.12),.4,0.,.0,Vector2(.72,.04))
	for x: float in [.68,1.32]:
		for z: float in [-.04,.28]:
			rod(Vector3(x,2.04,BACK+z),Vector3(x,tall,BACK+z),.014)
	var tv := thing("rm_tv0",Vector3(.98,2.04,BACK+.26),.04,true)
	tv.rotation.y = -.1
	var reel: Array = []
	for i in 8:
		reel.append("rm_tv%d"%i)
	for i in 5:
		reel.append("rm_tv7" if i%2 else "rm_tv0")
	town.frames[tv] = [reel,6.]
	town.lamp(Vector3(.9,2.1,BACK+.7),"b8c890",.3,2.)

# ---- 2층. 천장은 낮은 널, 벽은 그을린 흙벽. 네 사람 탁자가 두 줄이고 맨 앞은 내민 창이다
func upstairs() -> void:
	up_ = Node3D.new()
	add_child(up_)
	floors = [front_,up_]
	town.stage = up_
	town.bins = {}
	town.lamp_layers = UP
	for a in OS.get_cmdline_user_args():      # 구조 안 견주기
		if a.begins_with("--loft="):
			var plan: RefCounted = load("res://pixel/shops/RamenUp.gd").new(self)
			plan.build(a.trim_prefix("--loft="))
			town.pack()
			paint_(up_)
			plan.clay(up_)
			lift_.append(piece(Vector3(0,-3.,0),func() -> void: pass))
			var fill := OmniLight3D.new()
			fill.position = Vector3(.6,5.6,-3.2)
			fill.omni_range = 9.
			fill.omni_attenuation = .5
			fill.light_energy = .45
			fill.light_cull_mask = UP
			up_.add_child(fill)
			for pos: Vector3 in [Vector3(0,5.1,-.1)]:
				far_up = MeshInstance3D.new()
				far_up.position = pos
				front_.add_child(far_up)
			return
	for k: Array in [[LEFT,STAIR,-deep,0.],[STAIR,RIGHT,-deep,HEAD],[STAIR,RIGHT,WELL,0.]]:
		town.face("mu_floor",Vector3(k[0],F2,k[2]),Vector3.RIGHT,Vector3.BACK,Vector2(k[1]-k[0],k[3]-k[2]),Vector2(k[0]+4.,k[2]+9.))
	town.face("rm_ceil",Vector3(LEFT,TOP,-deep),Vector3.RIGHT,Vector3.BACK,Vector2(RIGHT-LEFT,deep))
	# 뚫린 자리의 옆면
	town.face("mu_beam",Vector3(STAIR,F2,WELL),Vector3.FORWARD,Vector3.DOWN,Vector2(WELL-HEAD,F2-tall))
	town.face("mu_beam",Vector3(RIGHT,F2,WELL),Vector3.LEFT,Vector3.DOWN,Vector2(RIGHT-STAIR,F2-tall))
	wall_("mu_plaster",Vector2(LEFT,0),Vector2(LEFT,-deep),F2,TOP)
	wall_("mu_plaster",Vector2(RIGHT,-deep),Vector2(RIGHT,0),tall,TOP)
	wall_("mu_plaster",Vector2(LEFT,-deep),Vector2(RIGHT,-deep),F2,TOP)
	wall_("mu_plaster",Vector2(RIGHT,-.05),Vector2(LEFT,-.05),F2,TOP,[[RIGHT-2.85,RIGHT-2.15,4.87,5.69],[RIGHT-.72,RIGHT+2.75,4.22,5.90]])
	for k: Array in [[Vector2(LEFT+.02,0),Vector2(LEFT+.02,-deep)],[Vector2(RIGHT-.02,-deep),Vector2(RIGHT-.02,HEAD)],[Vector2(RIGHT-.02,WELL),Vector2(RIGHT-.02,0)],[Vector2(LEFT,-deep+.02),Vector2(RIGHT,-deep+.02)],[Vector2(RIGHT,-.07),Vector2(.72,-.07)]]:
		wall_("mu_dado",k[0],k[1],F2,F2+.9375)
	wall_("mu_dado",Vector2(BAY[1]-.03,-.07),Vector2(LEFT,-.07),F2,4.16)
	# 기둥과 들보. 가운데를 가로지르는 두 개는 휜 통나무 그대로다
	for x: float in [LEFT+.06,RIGHT-.06]:
		for z: float in [-.1,-2.55,HEAD-.1,-deep+.07]:
			block("mu_beam",Vector3(x-.065,F2 if z>WELL or z<HEAD else F2,z-.065),Vector3.RIGHT,Vector3.BACK,Vector3(.13,TOP-F2,.13))
	for z: float in [-.12,-deep+.06]:
		block("mu_beam",Vector3(LEFT,TOP-.16,z-.06),Vector3.RIGHT,Vector3.BACK,Vector3(RIGHT-LEFT,.16,.12))
	for z: float in [-2.55,HEAD-.1]:
		for i in 6:
			var a := LEFT+i*(RIGHT-LEFT)/6.
			var e := LEFT+(i+1)*(RIGHT-LEFT)/6.
			roll_("mu_beam",Vector3(a,TOP-.15+.05*sin(a*1.1+z),z),Vector3(e+.01,TOP-.15+.05*sin(e*1.1+z),z),.115,false)
	# 내민 창: 창틀 안쪽, 천장, 그리고 상이 되는 바닥
	var w: float = BAY[1]-BAY[0]
	town.face("mu_bay_in",Vector3(BAY[1],5.93,.555),Vector3.LEFT,Vector3.DOWN,Vector2(w,1.75))
	town.face("mu_bay_side",Vector3(BAY[0]+.03,5.93,.56),Vector3.FORWARD,Vector3.DOWN,Vector2(.62,1.75))
	town.face("mu_bay_side",Vector3(BAY[1]-.03,5.93,-.06),Vector3.BACK,Vector3.DOWN,Vector2(.62,1.75))
	town.face("rm_ceil",Vector3(BAY[0],5.90,-.05),Vector3.RIGHT,Vector3.BACK,Vector2(w,.62))
	block("rm_countertop",Vector3(BAY[0]+.03,4.185,-.36),Vector3.RIGHT,Vector3.BACK,Vector3(w-.06,.035,.91))
	block("mu_frame",Vector3(BAY[0]+.03,4.09,-.10),Vector3.RIGHT,Vector3.BACK,Vector3(w-.06,.095,.05))
	for x: float in [BAY[0]+.10,-1.,BAY[1]-.12]:
		rod(Vector3(x,F2+.12,-.08),Vector3(x,4.14,-.30),.05,"mu_frame")
	var view := [["mu_teacher_gaze",.1],["mu_guest_gaze",.4],["",0.],["mu_student_dig",.2]]
	for i in 4:
		var x := -2.36+i*.90
		var sat: bool = view[i][0]!=""
		chair_(Vector3(x,F2,-.60 if sat else -.44),0.)
		if sat:
			town.actor(view[i][0],Vector3(x,F2,-.60),0.,view[i][1])
			ware("water",Vector3(x+.2,4.22,-.16))
	ware("bowl2",Vector3(-2.40,4.22,-.12))
	plate_("mu_gyoza",Vector3(.38,4.22,-.16),0.)
	ware("set",Vector3(-1.02,4.22,.18))
	town.loose("plant0",Vector3(-2.52,4.22,.36)).scale = Vector3.ONE*.55
	lamps_up_()
	# 탁자. 왼쪽 벽을 따라 둘, 가운데 둘, 안쪽 둘, 난간 곁의 두 사람 자리
	board_(Vector3(-2.5,F2,-2.20),0.,[[1,1,"mu_boy_noodle",.0],[1,-1,"mu_girl_laugh",.2]],1)
	board_(Vector3(-2.5,F2,-3.86),0.,[],0)
	board_(Vector3(-.40,F2,-2.20),0.,[[-1,1,"mu_painter_broth",.1],[1,1,"mu_driver_noodle",.5],[-1,-1,"mu_captain_broth",.6]],2)
	board_(Vector3(-.40,F2,-3.86),0.,[[1,-1,"mu_clerk_noodle",.7]],3)
	board_(Vector3(.10,F2,-6.45),0.,[[-1,-1,"mu_wife_chat",.4],[1,1,"mu_nurse_noodle",.6]],1)
	board_(Vector3(2.30,F2,-6.45),0.,[],0)
	board_(Vector3(1.80,F2,-3.2),0.,[[0,-1,"mu_worker_noodle",.3]],3,.62,false)
	# 계단 둘레의 난간
	rail_(Vector3(STAIR,F2,WELL),Vector3(STAIR,F2,HEAD+.02))
	rail_(Vector3(STAIR,F2,WELL),Vector3(RIGHT-.05,F2,WELL))
	# 음식 승강기와 그릇장
	block("mt_steel",Vector3(-2.42,F2,-6.12),Vector3.RIGHT,Vector3.BACK,Vector3(.94,.92,.52))
	hatch(Vector3(-1.95,F2+.92,-6.10),Vector2(.94,1.06),.50)
	block("mt_steel",Vector3(-2.42,F2+1.98,-6.12),Vector3.RIGHT,Vector3.BACK,Vector3(.94,TOP-F2-1.98,.52))
	lift_.append(piece(Vector3(-1.95,F2+1.04,-5.86),func() -> void:
		dish(Vector3.ZERO)
		top("mt_soup0",Vector3(0,.066,0),.098)))
	town.actor("mu_maid_carry",Vector3(-2.02,F2,-5.12),PI,0.)
	block("mu_frame",Vector3(LEFT+.02,F2,-6.6),Vector3.RIGHT,Vector3.BACK,Vector3(.42,.86,1.3))
	block("mu_table",Vector3(LEFT+.02,F2+.86,-6.62),Vector3.RIGHT,Vector3.BACK,Vector3(.45,.03,1.34))
	for i in 3:
		stack(Vector3(LEFT+.22,F2+.89,-6.42+i*.26),[5,7,4][i])
	ware("jug",Vector3(LEFT+.22,F2+.89,-5.62))
	# 층계참 앞 구석: 손님이 떠다 마시는 물
	block("mu_frame",Vector3(RIGHT-.98,F2,-.42),Vector3.RIGHT,Vector3.BACK,Vector3(.90,.74,.34))
	block("mu_table",Vector3(RIGHT-1.0,F2+.74,-.43),Vector3.RIGHT,Vector3.BACK,Vector3(.94,.03,.37))
	ware("jug",Vector3(RIGHT-.80,F2+.77,-.25))
	for i in 7:
		ware("water",Vector3(RIGHT-.56+(i%4)*.085,F2+.77,-.30+.09*(i/4)))
	# 벽: 처음 문을 열던 날의 사진, 붓글씨 차림표, 창호
	block("mu_frame",Vector3(LEFT,F2+1.36,-2.61),Vector3.FORWARD,Vector3.RIGHT,Vector3(.88,.58,.025))
	town.face("mu_photo",Vector3(LEFT+.03,F2+1.93,-2.62),Vector3.FORWARD,Vector3.DOWN,Vector2(.86,.56),Vector2.ZERO,null,Vector2i.ONE,true)
	for i in 6:
		town.crate("mu_menu%d"%i,"mt_white",Vector3(LEFT+.025,F2+1.22,-1.35-i*.0-(i*.33 if i<3 else 2.3+(i-3)*.33)),.006,PI*.5)
	for i in 4:
		town.crate("mu_menu%d"%[3,0,4,1][i],"mt_white",Vector3(-1.05+i*.33,F2+1.22,-deep+.03),.006)
	town.face("rm_nook",Vector3(1.05,F2+2.28,-deep+.03),Vector3.RIGHT,Vector3.DOWN,Vector2(1.5,1.4375),Vector2(.28,.45))
	town.crate("rm_clock","rm_beam",Vector3(RIGHT-.05,F2+1.45,-5.7),.09,-PI*.5)
	town.pack()
	paint_(up_)
	town.lamp_layers = UP
	town.lamp(Vector3(1.8,F2+1.5,-deep+.5),"ffb050",1.0,3.2)
	town.lamp(Vector3(2.7,F2+1.2,-3.6),"ffc890",.55,3.)
	town.lamp(Vector3(-1.95,F2+1.9,-5.2),"f4ead8",.45,2.2)
	# 열린 두 칸으로 비껴드는 저녁볕
	var ray := SpotLight3D.new()
	ray.transform = Transform3D(Basis.IDENTITY,Vector3(1.9,6.9,4.6)).looking_at(Vector3(-1.5,F2+.3,-2.4),Vector3.UP)
	ray.light_color = Color("ffbe80")
	ray.light_energy = 3.2
	ray.spot_range = 13.
	ray.spot_angle = 24.
	ray.spot_attenuation = .1
	ray.spot_angle_attenuation = .3
	ray.light_cull_mask = UP
	ray.shadow_caster_mask = UP
	ray.shadow_enabled = true
	ray.shadow_bias = .02
	ray.light_volumetric_fog_energy = .8
	up_.add_child(ray)
	# 멀리서 방을 꺼 두었을 때 창을 메우는 불빛
	far_up = MeshInstance3D.new()
	far_up.mesh = QuadMesh.new()
	far_up.mesh.size = Vector2(6.1,2.)
	far_up.material_override = StandardMaterial3D.new()
	far_up.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	far_up.material_override.albedo_color = Color("ffc27a").darkened(.62)
	far_up.position = Vector3(0,5.1,-.1)
	front_.add_child(far_up)

# 네 귀가 위층 바닥에 걸리는 벽. a 에서 b 로 가는 벽을 오른쪽이 b 가 되게 본다. gaps 는 [시작, 끝, 아래, 위]
func wall_(title: String,a: Vector2,b: Vector2,y0: float,y1: float,gaps := []) -> void:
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

func rail_(a: Vector3,b: Vector3) -> void:
	var u := Vector3.UP
	rod(a+u*.90,b+u*.90,.06,"mu_frame")
	rod(a+u*.10,b+u*.10,.035,"mu_frame")
	var n := int(a.distance_to(b)/.12)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		rod(p,p+u*(.98 if i%n==0 else .90),.075 if i%n==0 else .022,"mu_frame")

func lamps_up_() -> void:
	for k: Array in [[-2.38,-2.20,.62,true],[-2.38,-3.86,.52,false],[-.40,-2.20,.9,false],[-.40,-3.86,.9,true],[.10,-6.45,.9,false],[2.30,-6.45,.7,false],[-1.0,-.35,.75,false]]:
		var node := Node3D.new()
		node.position = Vector3(k[0],TOP-.02,k[1])
		up_.add_child(node)
		town.stage = node
		var kept: Dictionary = town.bins
		town.bins = {}
		rod(Vector3(0,-.74,0),Vector3.ZERO,.012,"metal")
		town.pack()
		town.bins = kept
		town.loose("rm_lamp",Vector3(0,-1.02,0))
		town.lamp(Vector3(0,-1.10,.03),"ffc690",k[2]*1.3,3.4,k[3])
		for child in node.get_children():
			if child is GeometryInstance3D:
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.stage = up_
		lamps_up.append(node)

func paint_(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			skins.erase(child)      # 위층은 아래층의 어스름을 따르지 않는다
		if child is GeometryInstance3D:
			child.layers = UP
			child.set_instance_shader_parameter("fold",Vector4(0,0,1.75,-2.))
		paint_(child)

# 가까이 가야 보이는 것들
func worn() -> void:
	town.face("rm_steps",Vector3(.18,.027,-2.05),Vector3.RIGHT,Vector3.BACK,Vector2(.5625,1.875))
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
	town.crate("rm_vent","metal",Vector3(1.30,4.02,.03),.06)
	blade = Node3D.new()
	blade.position = Vector3(1.30,4.30,.075)
	front_.add_child(blade)
	town.stage = blade
	town.loose("rm_blade",Vector3(0,-.219,0),false)
	town.stage = front_
	town.loose("rm_grill",Vector3(1.30,4.02,.10),false)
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
	eaves(-3.35,3.25,2.80,.98,.44)
	town.crate("rm_sign","rm_beam",Vector3(-.4,2.95,.09),.12)
	for x: float in [-.4]:       # 간판을 비추는 등 하나
		town.face("metal",Vector3(x-.012,3.86,.10),Vector3.BACK,Vector3.DOWN,Vector2(.42,.025))
		town.crate("metal","metal",Vector3(x,3.76,.50),.12,0.,false,Vector2(.16,.09))
		town.lamp(Vector3(x,3.62,.5),"ffd2a0",.34,1.8)
	town.face("mu_front",Vector3(1.75,7.,0),Vector3.RIGHT,Vector3.DOWN,Vector2(1.5,7.))
	showcase()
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
	upstairs()
	town.stage = front_
	town.bins = kept

# 견본 진열창: 유리 안 두 칸 선반에 밀랍으로 만든 그릇이 앉아 있다
func showcase() -> void:
	town.face("mu_plaster",Vector3(1.99,2.26,-.30),Vector3.RIGHT,Vector3.DOWN,Vector2(1.02,1.13),Vector2(0,1.2))
	for x: float in [1.99,3.0]:
		block("mu_frame",Vector3(x-.01,1.12,-.30),Vector3.RIGHT,Vector3.BACK,Vector3(.02,1.14,.30))
	block("mu_frame",Vector3(1.99,2.24,-.30),Vector3.RIGHT,Vector3.BACK,Vector3(1.02,.02,.30))
	for y: float in [1.12,1.66]:
		block("rm_ledge",Vector3(1.99,y,-.30),Vector3.RIGHT,Vector3.BACK,Vector3(1.02,.022,.27))
	for i in 3:
		ware("bowl%d"%i,Vector3(2.18+i*.32,1.143,-.15))
		block("mt_white",Vector3(2.13+i*.32,1.143,-.045),Vector3.RIGHT,Vector3.BACK,Vector3(.10,.045,.006))
	plate_("mu_gyoza",Vector3(2.20,1.683,-.15),0.)
	lathe("mt_white",Vector3(2.52,1.683,-.15),[[0.,.05],[.02,.09],[.022,.09]],0.)
	lathe("mu_rice",Vector3(2.52,1.698,-.15),[[0.,.078],[.03,.06],[.05,.03],[.055,0.]],1.)
	ware("beer",Vector3(2.84,1.683,-.15))
	block("mt_tube",Vector3(2.05,2.205,-.06),Vector3.RIGHT,Vector3.BACK,Vector3(.9,.025,.025))
	town.lamp(Vector3(2.5,2.1,-.02),"ffe6c0",.55,1.3)
	town.crate("mu_sign","rm_beam",Vector3(1.79,.95,.05),.03)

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
	for x: float in [x0+.3,-.68,1.75,x1-.2]:      # 처마를 받치는 까치발
		var leg := Vector3(0,.55,.62)
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x+.04,y-.86,.02),leg.normalized(),Vector3(0,-.62,.55).normalized(),Vector2(leg.length(),.09))
		town.face("rm_beam",Vector3(x-.04,y-.86,.02),Vector3.RIGHT,leg.normalized(),Vector2(.08,leg.length()))

# 2층 창은 앞으로 60cm 나온다.
func bay() -> void:
	var s := Vector2(BAY[1]-BAY[0],1.75)
	var c := Vector3((BAY[0]+BAY[1])*.5,4.18,0)
	var out := .6
	town.face("mu_bay",c+Vector3(-s.x*.5,s.y,out),Vector3.RIGHT,Vector3.DOWN,s)
	town.face("mu_bay_side",c+Vector3(-s.x*.5,s.y,0),Vector3.BACK,Vector3.DOWN,Vector2(out,s.y))
	town.face("mu_bay_side",c+Vector3(s.x*.5,s.y,out),Vector3.FORWARD,Vector3.DOWN,Vector2(out,s.y))
	town.face("rm_eave",c+Vector3(-s.x*.5,0,0),Vector3.RIGHT,Vector3.BACK,Vector2(s.x,out))
	for i in 5:
		town.crate("rm_beam","rm_beam",c+Vector3(-1.58+i*.79,-.13,out*.5+.04),out+.08,0.,false,Vector2(.12,.13))
	# 난간은 살 하나하나를 세운다
	var z := out+.075
	for y: float in [.02,.24,.46]:
		block("mu_frame",c+Vector3(-s.x*.5-.03,y,z-.025),Vector3.RIGHT,Vector3.BACK,Vector3(s.x+.06,.05 if y!=.24 else .03,.05))
	for i in 38:
		block("mu_frame",c+Vector3(-s.x*.5+i*(s.x-.03)/37.,.05,z-.012),Vector3.RIGHT,Vector3.BACK,Vector3(.045 if i in [0,37] else .026,.43 if i not in [0,37] else .50,.026))
	for x: float in [-s.x*.5-.03,s.x*.5-.02]:
		for y: float in [.02,.46]:
			block("mu_frame",c+Vector3(x,y,0),Vector3.RIGHT,Vector3.BACK,Vector3(.05,.05,z))
	var y := c.y+s.y+.26
	var slope := Vector3(0,-.30,out+.28)
	town.face("rm_tile",Vector3(c.x-s.x*.5-.15,y,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.face("rm_tile_end",slope+Vector3(c.x-s.x*.5-.15,y+.05,.01),Vector3.RIGHT,Vector3.DOWN,Vector2(s.x+.3,.156))
	town.face("rm_eave",Vector3(c.x-s.x*.5-.15,y-.1,0),Vector3.RIGHT,slope.normalized(),Vector2(s.x+.3,slope.length()))
	town.loose("plant0",c+Vector3(-1.2,.50,out+.05)).scale = Vector3.ONE*.55
	town.lamp(c+Vector3(.4,.9,out+.9),"ffc080",.35,2.6)

# ---- 움직임
func live(_delta: float,_at: Vector3) -> void:
	if folk==null and cast_ready() and not "--reel" in OS.get_cmdline_user_args():      # 홍보 컷에서는 말풍선도, 나를 돌아보는 일도 없이 먹던 대로
		gather()
	if folk:
		folk.tick(_delta,to_local(_at),spread>.6 and to_local(_at).z<.3 and to_local(_at).y<2.7)
	carried()
	orders()
	small_moves()
	var t := floorf(town.clock*15.)/15.
	big_lamp.rotation.z = .035*sin(t*1.1)+.012*sin(t*2.9)

# 그릇은 아래층에서 떠나 위층에 닿고, 점원이 손을 뻗은 순간 쟁반으로 옮겨 간다(nikai.py 의 carry)
func carried() -> void:
	var c: Array = town.people.clips["mu_maid_carry"]
	var p := fposmod(town.clock*c[2],float(c[0]))/float(c[0])
	lift_[0].visible = p>.42 and p<.76
	lift_[0].position.y = 1.33+.50*smoothstep(.66,.76,p)
	lift_[1].visible = p<.375 or p>.84
	lift_[1].position.y = F2+1.04-.30*(1.-smoothstep(.84,.94,p) if p>.5 else 0.)
	for i in lamps_up.size():
		lamps_up[i].rotation.z = .008*sin(floorf(town.clock*15.)/15.*.8+i*2.3)
	far_up.visible = false

func tick(delta: float,at: Vector3) -> void:
	super(delta,at)
	if not near:
		far_up.visible = true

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
func ground_of(p: Vector3) -> String: return "creak" if p.x>STAIR and p.z<FOOT and p.z>HEAD else "wood" if p.y>4. else "concrete"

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
