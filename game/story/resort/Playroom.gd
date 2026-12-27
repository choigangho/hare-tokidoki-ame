class_name HarePlayroom extends HareResortKit
## 리조트의 큰 놀이방. 스펀지 기둥 틀 3층, 통, 볼풀, 통 미끄럼틀이 있고 두 길이 숨어 있다.
## 바닥 가운데 뒤쪽 벽이 z 0, 복도 쪽 유리벽이 z 13 이다. 틀은 1.2m 칸 12×5×3 이다.
## 길을 바꾸려면 LEVELS(칸이 속한 구역)와 LINKS(칸 사이)를 고친다. 같은 구역끼리는 뚫려 있고 다른 구역 사이는 그물이다.
## 숨은 길 1: 위층 뒤쪽 통 → 왼쪽 끝 구멍 → 50cm 구멍 → 아래층 뒤 구석(G) → 벽 속 통이 콘크리트로 바뀐다.
## 숨은 길 2: 볼풀 뒷벽 아래, 공에 덮인 낮은 구멍 → 45도로 오르는 손잡이 비탈. 위에 무엇이 있는지는 정하지 않았다.
const C := 1.2
const X0 := -7.2
const Z0 := .12
const DECK := .07
const WIDE := 9.
const DEEP := 13.
const HIGH := 4.6
const PIPE := .39
const LEVELS := [
	["GGGGIIIIPPPP","GGGGIIIIPPPP","HHHHHHHHPPPP","HHHHHHHHVVJJ","HHHHHHHHVVJJ"],
	["FFFFKKAA....","FFFFKKAA....","AAAAAAAA....","AAAAAAAA..DD","AAAAAAAA..DD"],
	["EEEEEE......","EE..........","BBBBBB....CC","BBBBBB....CC","BBBB......CC"],
]
## 층, 칸, 이웃 칸, 사이에 있는 것(open 뚫림, net 그물, pad 막힌 판, 숫자는 그 지름(cm)의 둥근 구멍, roll 세워 둔 롤러 사이)
const LINKS := [
	[0,2,4,2,5,"open"],[0,6,4,6,5,"open"],[0,8,4,8,5,"open"],[0,9,4,9,5,"open"],[0,7,3,8,3,"open"],[0,9,4,10,4,"open"],[0,8,3,8,2,"low"],[0,9,3,9,2,"low"],
	[0,3,3,4,3,"net"],[0,3,4,4,4,"pad"],[0,1,2,1,3,"pad"],[0,5,2,5,3,"pad"],[0,6,2,6,3,"pad"],[0,2,3,2,4,"net"],[0,3,2,4,2,"roll"],
	[0,5,1,5,2,60],[0,5,0,6,0,"pad"],[0,6,1,7,1,"net"],
	[0,0,1,0,2,"pad"],[0,3,1,3,2,"pad"],[0,2,1,3,1,"pad"],[0,2,0,3,0,"roll"],[0,1,0,2,0,"pad"],[0,0,0,1,0,"net"],
	[1,5,4,5,5,"open"],[1,7,4,7,5,"open"],[1,5,4,6,4,"net"],[1,3,3,4,3,"pad"],[1,3,2,4,2,60],[1,5,2,5,3,"pad"],[1,1,2,1,3,"net"],[1,6,3,7,3,"roll"],
	[1,4,1,4,2,55],[1,3,0,4,0,"pad"],[1,3,1,4,1,"pad"],[1,0,1,0,2,"pad"],[1,1,1,1,2,"pad"],[1,5,0,6,0,"pad"],[1,5,1,6,1,"net"],
	[1,0,1,1,1,"pad"],[1,1,0,2,0,53],[1,1,1,2,1,"pad"],[1,2,0,3,0,"net"],[1,10,3,10,2,"open"],
	[2,5,3,6,3,"pipe"],[2,5,2,6,2,"pipe"],[2,5,0,6,0,"pipe"],[2,9,3,10,3,"pipe"],[2,1,4,1,5,"pipe"],[2,4,2,4,3,"pad"],[2,1,1,1,2,"pad"],[2,2,0,3,0,60],[2,1,2,1,3,"net"],
]
## 바닥판에 난 구멍: 층, 칸, 구멍이 붙는 쪽(칸 가운데에서)
const HOLES := [[2,2,3,Vector2(0,0)],[2,4,0,Vector2(0,1)],[2,0,1,Vector2(0,0)],[1,3,1,Vector2(0,0)],[2,11,4,Vector2(0,0)],[1,11,3,Vector2(0,0)]]
const YELLOW := Color(.96,.66,.0)
const PAINTS := [Color(.10,.46,.24),Color(.93,.44,.10),Color(.10,.27,.62),Color(.74,.10,.09),Color(.93,.62,.08),Color(.86,.45,.60),Color(.42,.70,.72)]
## 통은 빛이 비쳐 판보다 밝다.
const TUBES := [Color(.14,.6,.26),Color(.98,.5,.1),Color(.14,.38,.82),Color(.88,.16,.12),Color(.97,.74,.1)]
const PIT := Rect2(X0+8*C,Z0,4*C,3*C)
const PIT_WALL := .62
## 볼풀 앞쪽 바닥 높이. 뒷벽 쪽으로 깊어진다.
const SHELF := .2
## 숨은 길의 가운데 줄
const DEEP_WAY := [Vector3(-6.6,.43,.12),Vector3(-6.6,.43,-1.1),Vector3(-6.5,.38,-2.5),Vector3(-5.7,.2,-3.9),Vector3(-4.2,-.1,-4.7),Vector3(-2.6,-.55,-5.2),
		Vector3(-1.2,-1.1,-6.2),Vector3(-.5,-1.8,-7.8),Vector3(-.6,-2.5,-9.6),Vector3(-1.5,-3.1,-11.2),Vector3(-2.9,-3.55,-12.5),Vector3(-4.4,-3.9,-13.6)]
const END := Vector3(-4.4,-4.38,-13.6)
## 볼풀 뒤 비탈
const EGG_X := 5.4
const EGG_HALF := .475
const EGG_RISE := 3.1
const EGG_LIP := .54

var alone := true
var body: HareBody
var air: Environment
var balls: HareBallPit
var curtains: Array[Node3D] = []
var pieces := {}
var dice := RandomNumberGenerator.new()
var daylight := -1.

func _ready() -> void:
	dice.seed = 3
	shell()
	frame()
	tubes()
	slides()
	pit()
	deep_way()
	egg_way()
	furniture()
	pour_all()
	pour_foam()
	lights()
	balls = HareBallPit.new()
	add_child(balls)
	if alone:
		stand_alone()

func stand_alone() -> void:
	var world := WorldEnvironment.new()
	air = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(.02,.02,.02)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.ssao_enabled = true
	air.ssao_radius = .7
	air.ssao_intensity = 2.4
	world.environment = air
	add_child(world)
	var words_in := OS.get_cmdline_user_args()
	if "--look" in words_in:
		shed(1.)
		look_round(words_in[words_in.find("--look")+1])
		return
	var walker := HareBody.new()
	add_child(walker)
	walker.place(Vector3(3.6,.03,11.6),.25)
	meet(walker)
	var guide := HareBodyGuide.new()
	guide.body = walker
	add_child(guide)
	guide.lines.text += " · L 휴대폰 불빛"
	for pair: Array in [["--play","BodyPlay"],["--check","CheckBody"]]:
		if pair[0] in words_in:
			var pilot: Node = load("res://tests/"+pair[1]+".gd").new()
			pilot.set("yard",self)
			add_child(pilot)

func meet(walker: HareBody) -> void:
	body = walker
	balls.body = walker
	var phone := HarePhoneLight.new()
	phone.body = walker
	add_child(phone)
	if not air:
		for thing: WorldEnvironment in get_tree().root.find_children("*","WorldEnvironment",true,false):
			air = thing.environment

func starts() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(3.6,.03,11.6),Vector3(-7.5,.03,9.),Vector3(EGG_X,.03,-.5),Vector3(EGG_X,EGG_RISE+.03,-7.),END+Vector3.UP*.05,Vector3(3.6,.03,5.)]
	for level in range(3):
		for spot: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(3,0),Vector2i(5,0),Vector2i(5,3),Vector2i(7,1),Vector2i(1,3),Vector2i(10,4),Vector2i(11,3)]:
			if region(level,spot.x,spot.y) not in [".","P"]:
				out.append(Vector3(X0+(spot.x+.5)*C,level*C+.03,Z0+(spot.y+.5)*C))
	return out

func room() -> AABB:
	return AABB(Vector3(-WIDE-.1,-4.6,-15.6),Vector3(WIDE*2.+.2,12.4,DEEP+15.8))

# --- 방 ---

func shader(file: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://story/resort/"+file+".gdshader")
	made.set_shader_parameter("grain",grain[0])
	return made

func shell() -> void:
	skins["floor"] = shader("mat")
	skins["floor"].set_shader_parameter("bumps",grain[1])
	skins["ceiling"] = shader("ceiling")
	var a := Vector3(-WIDE,0,0)
	var b := Vector3(WIDE,HIGH,DEEP)
	flat("floor",Vector3(a.x,0,a.z),Vector3(b.x,0,a.z),Vector3(b.x,0,b.z),Vector3(a.x,0,b.z),"vinyl")
	flat("ceiling",Vector3(a.x,HIGH,b.z),Vector3(b.x,HIGH,b.z),Vector3(b.x,HIGH,a.z),Vector3(a.x,HIGH,a.z),"plaster")
	var cream := Color(1.02,.95,.78)
	# 뒷벽. 숨은 통과 볼풀 구멍 둘만 뚫는다.
	var mouth := Rect2(-7.2,0,1.2,1.13)
	var hole := Rect2(EGG_X-EGG_HALF,0,EGG_HALF*2.,EGG_LIP)
	var cuts := [mouth,hole]
	var from := a.x
	for cut: Rect2 in cuts:
		quad("plaster",Vector3(from,HIGH,0),Vector3(cut.position.x,HIGH,0),Vector3(cut.position.x,0,0),Vector3(from,0,0),cream)
		quad("plaster",Vector3(cut.position.x,HIGH,0),Vector3(cut.end.x,HIGH,0),Vector3(cut.end.x,cut.end.y,0),Vector3(cut.position.x,cut.end.y,0),cream)
		from = cut.end.x
	quad("plaster",Vector3(from,HIGH,0),Vector3(b.x,HIGH,0),Vector3(b.x,0,0),Vector3(from,0,0),cream)
	for x: float in [a.x,b.x]:
		quad("plaster",Vector3(x,HIGH,0),Vector3(x,HIGH,DEEP),Vector3(x,0,DEEP),Vector3(x,0,0),cream)
		pads(Vector3(x,0,6.4),Vector3(x,0,DEEP),Vector3(-signf(x),0,0))
		mural(x)
	for x: Vector2 in [Vector2(-WIDE,X0-.1),Vector2(-X0+.1,WIDE)]:
		pads(Vector3(x.x,0,0),Vector3(x.y,0,0),Vector3.BACK)
	front_wall()

func flat(kind: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,surface: String) -> void:
	# 등 하나가 비추는 면이 너무 커지지 않게 나눈다.
	for i in range(4):
		for k in range(3):
			var at := func(u: float,v: float) -> Vector3: return a.lerp(b,u/4.).lerp(d.lerp(c,u/4.),v/3.)
			var made := pot(kind,Vector3(i*CHUNK+1.,900.,k*CHUNK+1.))
			made.set_normal((c-a).cross(b-a).normalized())
			made.set_uv(Vector2.ZERO)
			var p := [at.call(i,k),at.call(i+1,k),at.call(i+1,k+1),at.call(i,k+1)]
			for n in [0,1,2,0,2,3]:
				made.add_vertex(p[n])
	wall(surface,a,b,c,d)

func skin(kind: String) -> Material:
	return skins[kind] if skins.has(kind) else super(kind)

## 벽 아래 쿠션판. 30cm 폭으로 색이 번갈아 선다.
func pads(a: Vector3,b: Vector3,out: Vector3) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.34))
	var tints := [PAINTS[3],PAINTS[0],PAINTS[4]]
	for i in range(count):
		cushion(a.lerp(b,i/float(count)),a.lerp(b,(i+1)/float(count)),1.25,out*.055,tints[i%3])

## 모서리가 둥근 비닐 쿠션. a-b 는 바닥 줄, out 은 두께 방향
func cushion(a: Vector3,b: Vector3,tall: float,out: Vector3,tint: Color,solid := true) -> void:
	var side := (b-a).normalized()*.018
	var up := Vector3.UP*.018
	var h := Vector3.UP*tall
	var home := (a+b+h)*.5
	var inner := [a+side+up+out,b-side+up+out,b-side+h-up+out,a+side+h-up+out]
	var rim := [a+side*.2+up*.2+out*.5,b-side*.2+up*.2+out*.5,b-side*.2+h-up*.2+out*.5,a+side*.2+h-up*.2+out*.5]
	var base := [a,b,b+h,a+h]
	quad("vinyl",inner[3],inner[2],inner[1],inner[0],tint,false,home)
	for i in range(4):
		var n := (i+1)%4
		quad("vinyl",inner[i],inner[n],rim[n],rim[i],tint*.9,false,home)
		quad("vinyl",rim[i],rim[n],base[n],base[i],tint*.55,false,home)
	if solid:
		wall("vinyl",inner[3],inner[2],inner[1],inner[0])
		wall("vinyl",inner[3],inner[2],base[2],base[3])

func mural(x: float) -> void:
	var picture := load("res://story/resort/art/mural.jpg") as Texture2D
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = picture
	paint.roughness = .85
	paint.normal_enabled = true
	paint.normal_texture = grain[1]
	paint.normal_scale = .15
	var board := QuadMesh.new()
	board.size = Vector2(6.5,2.6)
	show_mesh(board,paint,Transform3D(Basis.looking_at(Vector3(signf(x),0,0)),Vector3(x-signf(x)*.006,2.62,9.7)))

const DOOR := Vector2(2.8,4.4)

# 복도 쪽은 식당에서 아이가 보이게 유리로 되어 있다.
func front_wall() -> void:
	var z := DEEP
	var wood := Color(.85,.72,.6)
	for part: Vector2 in [Vector2(-WIDE,DOOR.x),Vector2(DOOR.y,WIDE)]:
		box("wood",Vector3(part.x,0,z-.12),Vector3(part.y,.75,z),wood)
		box("wood",Vector3(part.x,2.35,z-.12),Vector3(part.y,2.5,z),wood)
		var many := maxi(1,roundi((part.y-part.x)/1.6))
		for i in range(many+1):
			var x := lerpf(part.x,part.y-.09,i/float(many))
			box("wood",Vector3(x,.75,z-.11),Vector3(x+.09,2.35,z-.01),wood)
		var glass := BoxMesh.new()
		glass.size = Vector3(part.y-part.x,1.6,.012)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(.8,.9,.92,.14)
		paint.roughness = .05
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		show_mesh(glass,paint,Transform3D(Basis.IDENTITY,Vector3((part.x+part.y)*.5,1.55,z-.06)),false)
		block("tile",Vector3(part.x,.75,z-.1),Vector3(part.y,2.35,z-.02))
	box("wood",Vector3(DOOR.x,2.1,z-.12),Vector3(DOOR.y,2.5,z),wood)
	box("plaster",Vector3(-WIDE,2.5,z-.1),Vector3(WIDE,HIGH,z),Color(1.02,.95,.78))
	if alone:
		block("tile",Vector3(DOOR.x,0,z),Vector3(DOOR.y,2.1,z+.05))
		box("wood",Vector3(DOOR.x,0,z+.3),Vector3(DOOR.y,2.1,z+.35),wood*.6)

# --- 놀이틀 ---

func region(level: int,i: int,k: int) -> String:
	if level<0 or level>2 or i<0 or i>11 or k<0 or k>4:
		return "."
	return LEVELS[level][k][i]

func hash2(i: int,k: int,n: int) -> int:
	return absi((i*73856093)^(k*19349663)^(n*83492791))

func frame() -> void:
	var links := {}
	for one: Array in LINKS:
		links[[one[0],Vector2i(one[1],one[2]),Vector2i(one[3],one[4])]] = one[5]
	for level in range(3):
		for k in range(-1,5):
			for i in range(-1,12):
				var me := region(level,i,k)
				for step: Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
					var other := region(level,i+step.x,k+step.y)
					if me=="." and other==".":
						continue
					var a := Vector2i(i,k)
					var b := a+step
					var kind: Variant = links.get([level,a,b],links.get([level,b,a],"open" if me==other else "net"))
					between(level,a,step,kind,me,other)
				if me!=".":
					deck(level,i,k)
	posts()

func between(level: int,a: Vector2i,step: Vector2i,kind: Variant,me: String,other: String) -> void:
	var low := Vector3(X0+(a.x+step.x)*C,level*C,Z0+(a.y+step.y)*C)
	var along := Vector3(0,0,C) if step.x else Vector3(C,0,0)
	var out := Vector3(1,0,0) if step.x else Vector3(0,0,1)
	var tall := C-DECK
	var tint: Color = PAINTS[hash2(a.x+level*3,a.y,step.x)%PAINTS.size()]
	if a.y<0:
		# 뒷벽 쪽은 그물 대신 쿠션판이다.
		if not (level==0 and a.x==0) and not me+other=="P." and not (level==0 and other=="P"):
			cushion(low+along,low,tall,Vector3(0,0,.03),tint)
		return
	# 볼풀 둘레는 낮은 벽을 세운다.
	if level==0 and (me=="P")!=(other=="P"):
		var rail := out*.08
		box("vinyl",low-rail,low+along+rail+Vector3.UP*PIT_WALL,PAINTS[2])
		if str(kind)=="low":
			return
		net(low+Vector3.UP*PIT_WALL,along,tall-PIT_WALL+DECK)
		return
	if kind is int:
		plate(low,along,out,tall,tint,kind*.005,kind*.005+.02)
	elif kind=="pipe":
		plate(low,along,out,tall,tint,PIPE,PIPE+.02)
	elif kind=="pad":
		plate(low,along,out,tall,tint,0.,0.)
	elif kind=="roll":
		for side: float in [.17,C-.17]:
			roller(low+along.normalized()*side,low+along.normalized()*side+Vector3.UP*tall,.16,tint)
	elif kind=="net":
		net(low,along,C)

## 네모 판에 둥근 구멍을 뚫을 때 쓰는 각도. 판의 네 귀를 꼭 지나가야 귀퉁이가 잘리지 않는다.
func turns(low: Vector2,high: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in range(32):
		out.append(k*TAU/32.)
	for corner: Vector2 in [low,high,Vector2(low.x,high.y),Vector2(high.x,low.y)]:
		out.append(fposmod(corner.angle(),TAU))
	out.sort()
	out.append(out[0]+TAU)
	return out

## 비닐 판. r 이 있으면 둥근 구멍을 뚫는다.
func plate(low: Vector3,along: Vector3,out: Vector3,tall: float,tint: Color,r: float,high: float) -> void:
	var half := out*.03
	var side := along.normalized()
	var wide := along.length()
	var home := low+along*.5+Vector3.UP*.5
	if r<=0.:
		for face: float in [-1.,1.]:
			quad("vinyl",low+half*face+Vector3.UP*tall,low+along+half*face+Vector3.UP*tall,low+along+half*face,low+half*face,tint,true,home)
			# 누빈 자국
			for n in range(1,3):
				var y := Vector3.UP*tall*n/3.
				quad("vinyl",low+half*face*1.03+y+Vector3.UP*.006,low+along+half*face*1.03+y+Vector3.UP*.006,low+along+half*face*1.03+y,low+half*face*1.03+y,tint*.45,false,home)
		return
	var middle := Vector2(wide*.5,high)
	var bends := turns(-middle,Vector2(wide,tall)-middle)
	for k in range(bends.size()-1):
		var ring := []
		for a: float in [bends[k],bends[k+1]]:
			var way := Vector2(cos(a),sin(a))
			var far := INF
			for edge: Vector2 in [Vector2(wide-middle.x,way.x),Vector2(-middle.x,way.x),Vector2(tall-middle.y,way.y),Vector2(-middle.y,way.y)]:
				if edge.x*edge.y>.00001:
					far = minf(far,edge.x/edge.y)
			ring.append(middle+way*r)
			ring.append(middle+way*maxf(far,r))
		var spot := func(p: Vector2,face: float) -> Vector3: return low+side*p.x+Vector3.UP*p.y+half*face
		for face: float in [-1.,1.]:
			quad("vinyl",spot.call(ring[0],face),spot.call(ring[2],face),spot.call(ring[3],face),spot.call(ring[1],face),tint,true,home)
		quad("vinyl",spot.call(ring[0],-1.),spot.call(ring[2],-1.),spot.call(ring[2],1.),spot.call(ring[0],1.),YELLOW*.9,true,home)
		# 구멍 둘레 테
		for face: float in [-1.35,1.35]:
			var grow := func(p: Vector2) -> Vector2: return middle+(p-middle)*(1.+.035/r)
			quad("vinyl",spot.call(ring[0],face),spot.call(ring[2],face),spot.call(grow.call(ring[2]),face*.8),spot.call(grow.call(ring[0]),face*.8),YELLOW,false,home)

func net(low: Vector3,along: Vector3,tall: float) -> void:
	hang(low,along,Vector3.UP*tall)

## 그물 한 장. 가운데가 조금 늘어져 배가 부르다.
func hang(low: Vector3,u: Vector3,v: Vector3) -> void:
	if not skins.has("net"):
		skins["net"] = shader("net")
	var made := pot("net",low+(u+v)*.5)
	var out := u.cross(v).normalized()*(.03 if hash2(int(low.x*10),int(low.z*10),int(low.y*10))%2 else -.03)
	var parts := 4
	var spot := func(a: int,b: int) -> Vector3:
		var s := a/float(parts)
		var t := b/float(parts)
		return low+u*s+v*t+out*sin(s*PI)*sin(t*PI)
	made.set_normal(u.cross(v).normalized())
	for a in range(parts):
		for b in range(parts):
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				made.set_uv(Vector2((a+c.x)*u.length()/parts,(b+c.y)*v.length()/parts))
				made.add_vertex(spot.call(a+c.x,b+c.y))
	wall("net",low,low+u,low+u+v,low+v)

func deck(level: int,i: int,k: int) -> void:
	var low := Vector3(X0+i*C,level*C,Z0+k*C)
	if region(level+1,i,k)==".":
		# 위층이 없으면 그물 지붕
		if not (level==0 and region(1,i,k)=="." and region(2,i,k)!="."):
			var y := C*(level+1) if region(level,i,k) not in ["P","V"] else C*2.
			hang(Vector3(low.x,y,low.z),Vector3(C,0,0),Vector3(0,0,C))
	if level==0:
		return
	var tint: Color = PAINTS[hash2(i,k,level+7)%PAINTS.size()]
	var hole := Rect2()
	for one: Array in HOLES:
		if one[0]==level and one[1]==i and one[2]==k:
			var size := Vector2(.86,.86) if one[3]==Vector2.ZERO else Vector2(.9,.64)
			hole = Rect2(Vector2(C,C)*.5-size*.5+one[3]*(Vector2(C,C)-size)*.46,size)
	var y1 := low.y-DECK
	if hole.size==Vector2.ZERO:
		box("vinyl",Vector3(low.x+.012,y1,low.z+.012),Vector3(low.x+C-.012,low.y,low.z+C-.012),tint)
		block("vinyl",Vector3(low.x,y1,low.z),Vector3(low.x+C,low.y,low.z+C))
		return
	for part: Rect2 in [Rect2(0,0,C,hole.position.y),Rect2(0,hole.end.y,C,C-hole.end.y),Rect2(0,hole.position.y,hole.position.x,hole.size.y),Rect2(hole.end.x,hole.position.y,C-hole.end.x,hole.size.y)]:
		if part.size.x>.005 and part.size.y>.005:
			box("vinyl",Vector3(low.x+part.position.x,y1,low.z+part.position.y),Vector3(low.x+part.end.x,low.y,low.z+part.end.y),tint)
	var rim := [Vector2(hole.position.x,hole.position.y),Vector2(hole.end.x,hole.position.y),hole.end,Vector2(hole.position.x,hole.end.y)]
	for n in range(4):
		foam(low+Vector3(rim[n].x,-.03,rim[n].y),low+Vector3(rim[(n+1)%4].x,-.03,rim[(n+1)%4].y),.04,PAINTS[3])

# 스펀지를 끼운 쇠파이프. 짧은 토막으로 이어지고 사이가 조금 벌어져 있다.
func foam(a: Vector3,b: Vector3,r: float,tint: Color) -> void:
	var count := maxi(1,roundi(a.distance_to(b)/.4))
	var up := (b-a).normalized()
	var x := up.cross(Vector3(.3,.2,.9)).normalized()
	for i in range(count):
		var p := a.lerp(b,i/float(count))+up*.004
		var q := a.lerp(b,(i+1)/float(count))-up*.004
		var turn := Basis(up,dice.randf()*TAU)
		var size := r*dice.randf_range(.96,1.05)
		var worn := tint*dice.randf_range(.84,1.05)
		if p.y<1.1 and dice.randf()<.3:
			worn = worn.lerp(Color(.6,.5,.3),.22)
		if not pieces.has("foam"):
			pieces["foam"] = []
		pieces["foam"].append([Transform3D(turn*Basis(x*size,up*p.distance_to(q),x.cross(up)*size),(p+q)*.5),worn])

func roller(a: Vector3,b: Vector3,r: float,tint: Color) -> void:
	foam(a,b,r,tint)
	var up := (b-a).normalized()
	var x := up.cross(Vector3(.3,.2,.9)).normalized()*r
	var z := x.cross(up)
	for k in range(10):
		var p := x*cos(k*TAU/10.)+z*sin(k*TAU/10.)
		var q := x*cos((k+1)*TAU/10.)+z*sin((k+1)*TAU/10.)
		wall("vinyl",a+p,a+q,b+q,b+p)

func used(level: int,i: int,k: int) -> bool:
	return region(level,i,k)!="." or (level==1 and region(0,i,k) in ["P","V"])

func posts() -> void:
	for level in range(3):
		for i in range(13):
			for k in range(6):
				var near := 0
				for one: Vector2i in [Vector2i(0,0),Vector2i(-1,0),Vector2i(0,-1),Vector2i(-1,-1)]:
					near += int(used(level,i+one.x,k+one.y))
				if near==0:
					continue
				var low := Vector3(X0+i*C,level*C,Z0+k*C)
				# 볼풀과 어귀 한가운데에는 기둥이 없다.
				var inside := near==4 and region(0,i,k) in ["P","V"] and region(0,i-1,k-1) in ["P","V"] and region(0,i-1,k) in ["P","V"] and region(0,i,k-1) in ["P","V"] and level<2
				if not inside:
					var tint: Color = YELLOW if hash2(i,k,level)%6 else PAINTS[[0,3,5][hash2(i,k,9)%3]]
					foam(low,low+Vector3.UP*C,.055,tint)
					var p := []
					for n in range(6):
						p.append(low+Vector3(cos(n*TAU/6.),0,sin(n*TAU/6.))*.055)
					for n in range(6):
						wall("vinyl",p[n],p[(n+1)%6],p[(n+1)%6]+Vector3.UP*C,p[n]+Vector3.UP*C)
				for step: Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
					var here := used(level,i,k) or used(level,i-step.y,k-step.x)
					if not here:
						continue
					var over := used(level+1,i,k) or used(level+1,i-step.y,k-step.x)
					var open_top := level==0 and region(0,i,k) in ["P","V"] and region(0,i-step.y,k-step.x) in ["P","V"]
					if open_top or (level==1 and not over and region(1,i,k)=="." and region(1,i-step.y,k-step.x)=="." and region(0,i,k) in ["P","V"] and region(0,i-step.y,k-step.x) in ["P","V"]):
						continue
					var y := Vector3.UP*(C-.04)
					foam(low+y,low+y+Vector3(step.x*C,0,step.y*C),.05,YELLOW)

func pour_foam() -> void:
	var rod := SurfaceTool.new()
	rod.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 끝이 조금 말려 들어간 토막
	var rings := [Vector2(.9,-.5),Vector2(1.,-.485),Vector2(1.,.485),Vector2(.9,.5)]
	var shade := [.45,1.,1.,.45]
	for n in range(3):
		for k in range(14):
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var a := (k+c.x)*TAU/14.
				var ring: Vector2 = rings[n+c.y]
				rod.set_normal(Vector3(cos(a),0,sin(a)))
				rod.set_color(Color.WHITE*shade[n+c.y])
				rod.set_uv(Vector2((k+c.x)/14.,ring.y))
				rod.add_vertex(Vector3(cos(a)*ring.x,ring.y,sin(a)*ring.x))
	var mesh := rod.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .62
	paint.albedo_texture = grain[0]
	paint.normal_enabled = true
	paint.normal_texture = grain[1]
	paint.normal_scale = .12
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE*3.
	# 등이 닿는 범위에 맞춰 조각을 묶는다.
	var bins := {}
	for one: Array in pieces.get("foam",[]):
		var cell := Vector3i((one[0].origin/3.6).floor())
		if not bins.has(cell):
			bins[cell] = []
		bins[cell].append(one)
	for cell: Vector3i in bins:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = mesh
		many.instance_count = bins[cell].size()
		for i in range(bins[cell].size()):
			many.set_instance_transform(i,bins[cell][i][0])
			many.set_instance_color(i,bins[cell][i][1])
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.material_override = paint
		add_child(shown)

# --- 통 ---

func smooth(knots: Array,step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(knots.size()-1):
		var a: Vector3 = knots[i]
		var b: Vector3 = knots[i+1]
		var before: Vector3 = knots[i-1] if i>0 else a*2.-b
		var after: Vector3 = knots[i+2] if i+2<knots.size() else b*2.-a
		var count := maxi(1,roundi(a.distance_to(b)/step))
		for n in range(count):
			out.append(a.cubic_interpolate(b,before,after,n/float(count)))
	out.append(knots[-1])
	return out

## look(길이) 는 [반지름, 색, 창 반지름, 콘크리트로 바뀐 정도, 표면] 을 준다.
func tube(path: PackedVector3Array,look: Callable,glow: float,rough := 0.) -> void:
	var around := 24
	var paint := shader("tube")
	paint.set_shader_parameter("glow",glow)
	var gone := 0.
	var rows := []
	var noise := FastNoiseLite.new()
	noise.frequency = 1.1
	for i in range(path.size()):
		if i>0:
			gone += path[i].distance_to(path[i-1])
		var along := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var x := along.cross(Vector3.UP).normalized()
		var y := x.cross(along)
		var said: Array = look.call(gone)
		var ring := PackedVector3Array()
		for k in range(around+1):
			var a := (k%around)*TAU/around
			var way := x*cos(a)+y*sin(a)
			var r: float = said[0]*(1.+noise.get_noise_3dv((path[i]+way)*1.)*rough*said[3])
			ring.append(path[i]+way*r)
		rows.append([ring,said,gone,along])
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rows.size()-1):
		var said: Array = rows[i][1]
		for k in range(around):
			for skin_no in range(2):
				# 바깥 껍질은 통 두께만큼 크다. 벽 속 통에는 필요 없다.
				if skin_no==1 and rough>0.:
					continue
				for c: Vector2i in ([Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)] if skin_no==0 else [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]):
					var row: Array = rows[i+c.y]
					var p: Vector3 = row[0][k+c.x]
					var way := (p-path[i+c.y]).normalized()
					var a := (k+c.x)*TAU/around
					# 창은 양옆에 하나씩: 둘레 길이를 가까운 창 가운데에서 잰다.
					var turn := wrapf(a+PI/2.,0.,PI)-PI/2. if k+c.x<around else 0.
					if k%12==5 and c.x==1:
						turn = PI/2.
					elif k%12==6 and c.x==0:
						turn = -PI/2.
					made.set_normal(way*(-1. if skin_no==0 else 1.))
					made.set_color(Color((said[1] as Color).srgb_to_linear(),row[1][0]))
					made.set_uv(Vector2(row[2],turn*row[1][0]))
					made.set_uv2(Vector2(said[2],row[1][3]))
					made.add_vertex(p+way*(.012 if skin_no==1 else 0.))
			wall(said[4],rows[i][0][k],rows[i][0][k+1],rows[i+1][0][k+1],rows[i+1][0][k])
	show_mesh(made.commit(),paint)
	if rough>0.:
		return
	joints(path,rows,look)

const SEG := 1.2

# 토막이 만나는 테두리와 볼트, 창의 둥근 투명 덮개
func joints(path: PackedVector3Array,rows: Array,look: Callable) -> void:
	var total: float = rows[-1][2]
	var spot := func(s: float) -> Array:
		for i in range(1,rows.size()):
			if rows[i][2]>=s-.0001:
				var t := inverse_lerp(rows[i-1][2],rows[i][2],s)
				return [path[i-1].lerp(path[i],t),(rows[i][3]+rows[i-1][3]).normalized()]
		return [path[-1],rows[-1][3]]
	var bolt := CylinderMesh.new()
	bolt.top_radius = .011
	bolt.bottom_radius = .013
	bolt.height = .1
	bolt.radial_segments = 8
	var s := 0.
	while s<total+.01:
		var here: Array = spot.call(minf(s,total))
		var said: Array = look.call(minf(s,total))
		var band := TorusMesh.new()
		band.inner_radius = said[0]+.004
		band.outer_radius = said[0]+.055
		band.rings = 28
		band.ring_segments = 8
		var up: Vector3 = here[1]
		var x := up.cross(Vector3(.1,.9,.2)).normalized()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = (said[1] as Color)*.8
		paint.roughness = .35
		show_mesh(band,paint,Transform3D(Basis(x,up,x.cross(up)),here[0]))
		for k in range(8):
			var way := x.rotated(up,k*TAU/8.)
			show_mesh(bolt,skin("steel"),Transform3D(Basis(x,up,x.cross(up)),here[0]+way*(said[0]+.038)),false)
		if said[2]>0. and s+SEG*.5<total:
			var mid: Array = spot.call(s+SEG*.5)
			for side: float in [-1.,1.]:
				bubble(mid[0]+(mid[1] as Vector3).cross(Vector3.UP).normalized()*side*(said[0]-.02),(mid[1] as Vector3).cross(Vector3.UP).normalized()*side,said[2])
		s += SEG

func bubble(at: Vector3,out: Vector3,r: float) -> void:
	var dome := SphereMesh.new()
	dome.radius = r+.01
	dome.height = r*.9
	dome.is_hemisphere = true
	dome.radial_segments = 24
	dome.rings = 8
	if not skins.has("bubble"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(.86,.92,.94,.17)
		paint.albedo_texture = grain[0]
		paint.uv1_scale = Vector3(4,2,1)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = .16
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		skins["bubble"] = paint
	var x := out.cross(Vector3.UP).normalized()
	var turn := Basis(x,out,x.cross(out))
	show_mesh(dome,skins["bubble"],Transform3D(turn,at),false)
	var ring := TorusMesh.new()
	ring.inner_radius = r-.008
	ring.outer_radius = r+.03
	ring.rings = 24
	ring.ring_segments = 8
	show_mesh(ring,foam_black(),Transform3D(turn*Basis.from_scale(Vector3(1,.7,1)),at+out*.012))

func foam_black() -> Material:
	if not skins.has("rubber"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(.05,.05,.055)
		paint.roughness = .6
		skins["rubber"] = paint
	return skins["rubber"]

func cell(level: int,i: float,k: float) -> Vector3:
	return Vector3(X0+i*C,level*C+PIPE+.02,Z0+k*C)

func tubes() -> void:
	# 어귀 위를 가로지르는 긴 통
	var hues := [TUBES[2],TUBES[4],TUBES[3],TUBES[0]]
	tube(smooth([cell(2,6,3.5),cell(2,10,3.5)],.12),func(s: float) -> Array: return [PIPE,hues[int(s/SEG)%4],.2,0.,"plastic"],.42)
	# 뒤로 돌아 들어가는 반 바퀴 통. 창이 없어 방향을 잃는다.
	var bend := []
	for n in range(13):
		var a := lerpf(PI/2.,-PI/2.,n/12.)
		bend.append(cell(2,6,1.5)+Vector3(cos(a)*C+.12,0,sin(a)*C))
	bend.push_front(cell(2,6,2.5))
	bend.append(cell(2,6,.5))
	tube(smooth(bend,.12),func(s: float) -> Array: return [PIPE,[TUBES[1],TUBES[2]][int(s/SEG)%2],0.,0.,"plastic"],.34)

# --- 미끄럼틀과 롤러 계단 ---

func slides() -> void:
	# 3층에서 내려오는 통 미끄럼틀. 나오기 직전까지 안이 안 보인다.
	var top := cell(2,1.5,5)
	var way := smooth([top,top+Vector3(0,-.03,.35),top+Vector3(.12,-.55,1.25),top+Vector3(.6,-1.35,2.5),top+Vector3(1.15,-2.1,3.7),top+Vector3(1.35,-2.35,4.35),top+Vector3(1.4,-2.37,4.75)],.12)
	tube(way,func(s: float) -> Array: return [PIPE,[TUBES[0],TUBES[0],TUBES[3]][int(s/SEG)%3],0.,0.,"plastic"],.36)
	var end := way[-1]
	box("vinyl",Vector3(end.x-.8,0,end.z-.1),Vector3(end.x+.8,.06,end.z+1.7),PAINTS[3])
	for at: float in [.38,.68]:
		var p: Vector3 = way[int(way.size()*at)]
		foam(Vector3(p.x-.48,0,p.z),Vector3(p.x-.48,p.y,p.z),.05,YELLOW)
		foam(Vector3(p.x+.48,0,p.z),Vector3(p.x+.48,p.y,p.z),.05,YELLOW)
		foam(Vector3(p.x-.48,p.y-PIPE-.07,p.z),Vector3(p.x+.48,p.y-PIPE-.07,p.z),.05,YELLOW)
	# 2층에서 내려오는 물결 미끄럼틀
	var x := X0+7.5*C
	var z := Z0+5*C
	var line := PackedVector2Array()
	for n in range(25):
		var t := n/24.
		line.append(Vector2(z+t*2.5,lerpf(C-.01,.16,smoothstep(0.,1.,t)*.45+t*.55)+sin(t*TAU*1.5)*.05*sin(t*PI)))
	for n in range(24):
		var a := line[n]
		var b := line[n+1]
		var shape := [Vector2(-.52,.2),Vector2(-.47,.02),Vector2(-.05,0),Vector2(0,.05),Vector2(.05,0),Vector2(.47,.02),Vector2(.52,.2)]
		for m in range(6):
			quad("plastic",Vector3(x+shape[m].x,a.y+shape[m].y,a.x),Vector3(x+shape[m+1].x,a.y+shape[m+1].y,a.x),Vector3(x+shape[m+1].x,b.y+shape[m+1].y,b.x),Vector3(x+shape[m].x,b.y+shape[m].y,b.x),Color(.12,.35,.74),true,Vector3(x,.6,z+1.))
		for side: float in [-.52,.52]:
			quad("plastic",Vector3(x+side,a.y+.2,a.x),Vector3(x+side,b.y+.2,b.x),Vector3(x+side*1.02,maxf(0.,b.y-.12),b.x),Vector3(x+side*1.02,maxf(0.,a.y-.12),a.x),Color(.10,.3,.66),true,Vector3(x,.6,z+1.))
	box("vinyl",Vector3(x-.7,0,z+2.5),Vector3(x+.7,.05,z+3.6),PAINTS[2])
	# 롤러 계단
	x = X0+5.5*C
	var tints := [PAINTS[3],PAINTS[4],PAINTS[0],PAINTS[2]]
	for n in range(4):
		var y := C-(n+1)*.24
		var at := z+.19+n*.37
		roller(Vector3(x-.55,y-.17,at),Vector3(x+.55,y-.17,at),.17,tints[n])
		box("vinyl",Vector3(x-.55,0,at-.2),Vector3(x+.55,y-.1,at+.14),PAINTS[2]*.7)
	for side: float in [-.6,.6]:
		foam(Vector3(x+side,0,z+1.62),Vector3(x+side,1.,z+1.62),.05,YELLOW)
		foam(Vector3(x+side,1.,z+1.62),Vector3(x+side,C*1.7,z),.05,YELLOW)
		var a := Vector3(x+side,0,z)
		hang(a,Vector3(0,0,1.62),Vector3(0,1.,0))
	box("vinyl",Vector3(x-.7,0,z+1.72),Vector3(x+.7,.05,z+2.7),PAINTS[0])

# --- 볼풀 ---

func pit() -> void:
	var a := PIT.position
	var b := PIT.end
	box("vinyl",Vector3(a.x+.08,.0,a.y),Vector3(b.x-.08,.03,b.y-.08),PAINTS[2])
	quad("vinyl",Vector3(a.x,SHELF,b.y),Vector3(b.x,SHELF,b.y),Vector3(b.x,SHELF,1.7),Vector3(a.x,SHELF,1.7),PAINTS[2])
	quad("vinyl",Vector3(a.x,SHELF,1.7),Vector3(b.x,SHELF,1.7),Vector3(b.x,.03,.9),Vector3(a.x,.03,.9),PAINTS[2])
	box("vinyl",Vector3(b.x-.08,0,a.y),Vector3(b.x+.08,PIT_WALL,b.y),PAINTS[2])
	# 뒷벽은 쿠션판인데 가운데 하나가 아래로 짧다.
	for n in range(8):
		var x0 := a.x+.08+n*(PIT.size.x-.16)/8.
		var x1 := a.x+.08+(n+1)*(PIT.size.x-.16)/8.
		var over := x1>EGG_X-EGG_HALF and x0<EGG_X+EGG_HALF
		if not over:
			cushion(Vector3(x1,0,0),Vector3(x0,0,0),1.7,Vector3(0,0,.07),PAINTS[(n*2)%5])
	cushion(Vector3(EGG_X+.62,EGG_LIP,0),Vector3(EGG_X-.62,EGG_LIP,0),1.7-EGG_LIP,Vector3(0,0,.07),PAINTS[1])
	# 어귀의 디딤 쿠션
	box("vinyl",Vector3(a.x+.35,0,b.y+.1),Vector3(a.x+1.9,.3,b.y+.5),PAINTS[4])

# --- 숨은 길 1. 놀이터 통이 어느새 콘크리트 관이 된다. ---

func deep_look(s: float) -> Array:
	var r := .39
	# 두 군데가 유독 좁다.
	r -= .105*exp(-pow((s-5.6)/.55,2.))+.1*exp(-pow((s-10.4)/.7,2.))
	r = lerpf(r,r+.05,smoothstep(12.,17.,s))
	var turned := smoothstep(2.4,11.5,s)
	return [r,TUBES[2].lerp(PAINTS[6]*.8,smoothstep(1.2,4.,s)),0.,turned,"plastic" if turned<.42 else ("concrete" if s<13. else "damp")]

func deep_way() -> void:
	var mouth := Vector3(X0,0,.0)
	plate(Vector3(X0,0,.03),Vector3(C,0,0),Vector3.BACK,C-DECK,PAINTS[2],PIPE,.43)
	tube(smooth(DEEP_WAY,.1),deep_look,.12,.16)
	# 어귀를 가리는 비닐 자락
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in range(6):
		for c: Vector2 in [Vector2(-.5,0),Vector2(.5,0),Vector2(.5,1),Vector2(-.5,0),Vector2(.5,1),Vector2(-.5,1)]:
			strip.set_normal(Vector3.BACK)
			strip.set_color(Color.WHITE)
			strip.add_vertex(Vector3(c.x*.17,-(n+c.y)*.14,0))
	var sheet := strip.commit()
	for n in range(6):
		var hinge := Node3D.new()
		hinge.position = Vector3(X0+.16+n*.176,.9,.1+(n%2)*.008)
		add_child(hinge)
		var paint := (skin("vinyl") as StandardMaterial3D).duplicate()
		paint.albedo_color = PAINTS[2]*.75 if n%2 else PAINTS[2]*.6
		var shown := MeshInstance3D.new()
		shown.mesh = sheet
		shown.material_override = paint
		hinge.add_child(shown)
		curtains.append(hinge)
	# 처음 일어설 수 있는 자리. 여기서 어디로 이어지는지는 정하지 않아 비워 둔다.
	var e := END
	var stone := Color(.62,.6,.56)
	var low := e+Vector3(-1.5,0,-2.)
	var high := e+Vector3(1.1,2.15,.0)
	box("concrete",Vector3(low.x-.2,low.y-.2,low.z-.2),Vector3(high.x+.2,low.y,high.z+.25),stone)
	box("concrete",Vector3(low.x-.2,high.y,low.z-.2),Vector3(high.x+.2,high.y+.2,high.z+.25),stone)
	box("concrete",Vector3(low.x-.2,low.y,low.z-.2),Vector3(high.x+.2,high.y,low.z),stone)
	for x: float in [low.x-.2,high.x]:
		box("concrete",Vector3(x,low.y,low.z),Vector3(x+.2,high.y,high.z+.2),stone)
	round_wall(Vector3(low.x,low.y,high.z-.02),high.x-low.x,high.y-low.y,Vector2(e.x-low.x,DEEP_WAY[-1].y-low.y),.44,stone)

## 둥근 구멍이 난 콘크리트 벽(한 겹)
func round_wall(low: Vector3,wide: float,tall: float,middle: Vector2,r: float,tint: Color) -> void:
	var bends := turns(-middle,Vector2(wide,tall)-middle)
	for k in range(bends.size()-1):
		var ring := []
		for a: float in [bends[k],bends[k+1]]:
			var way := Vector2(cos(a),sin(a))
			var far := INF
			for edge: Vector2 in [Vector2(wide-middle.x,way.x),Vector2(-middle.x,way.x),Vector2(tall-middle.y,way.y),Vector2(-middle.y,way.y)]:
				if edge.x*edge.y>.00001:
					far = minf(far,edge.x/edge.y)
			ring.append(middle+way*minf(r,far))
			ring.append(middle+way*far)
		quad("concrete",low+Vector3(ring[1].x,ring[1].y,0),low+Vector3(ring[3].x,ring[3].y,0),low+Vector3(ring[2].x,ring[2].y,0),low+Vector3(ring[0].x,ring[0].y,0),tint)

# --- 숨은 길 2. 볼풀 뒤에서 45도로 오르는 콘크리트 비탈 ---

func egg_way() -> void:
	var x0 := EGG_X-EGG_HALF
	var x1 := EGG_X+EGG_HALF
	var duct := 1.25
	var clear := 1.05*sqrt(2.)
	var foot := -.95
	var bend := foot+clear-duct
	var top := foot-EGG_RISE
	var out := top+clear
	var a := x0-.2
	var b := x1+.2
	var stone := Color(.8,.78,.74)
	box("concrete",Vector3(a,-.3,foot),Vector3(b,0,.0),stone)
	quad("concrete",Vector3(a,-.2,foot+.2),Vector3(b,-.2,foot+.2),Vector3(b,EGG_RISE,top),Vector3(a,EGG_RISE,top),stone*.8)
	quad("concrete",Vector3(a,duct,-.01),Vector3(b,duct,-.01),Vector3(b,duct,bend),Vector3(a,duct,bend),stone)
	quad("concrete",Vector3(a,duct,bend),Vector3(b,duct,bend),Vector3(b,EGG_RISE-.02,out+.02),Vector3(a,EGG_RISE-.02,out+.02),stone)
	quad("concrete",Vector3(x0,duct,-.012),Vector3(x1,duct,-.012),Vector3(x1,EGG_LIP,-.012),Vector3(x0,EGG_LIP,-.012),stone)
	for x: float in [x0,x1]:
		quad("concrete",Vector3(x,0,0),Vector3(x,duct,0),Vector3(x,duct,bend),Vector3(x,0,foot),stone)
		quad("concrete",Vector3(x,0,foot),Vector3(x,duct,bend),Vector3(x,EGG_RISE,out),Vector3(x,EGG_RISE,top),stone)
	add_child(HareBodyHold.staples(Vector3(EGG_X,0,foot),Vector3.BACK,EGG_RISE*sqrt(2.),PI/4.,Vector3(EGG_X,EGG_RISE,top-.42)))
	# 위: 아직 정하지 않아 막힌 작은 방
	var r := 1.3
	var y := EGG_RISE
	var back := top-2.4
	var front := out+.35
	box("concrete",Vector3(EGG_X-r,y-.2,back),Vector3(EGG_X+r,y,top),stone)
	box("concrete",Vector3(EGG_X-r,y-.2,top),Vector3(x0,y,front),stone)
	box("concrete",Vector3(x1,y-.2,top),Vector3(EGG_X+r,y,front),stone)
	box("concrete",Vector3(x0,y-.2,out),Vector3(x1,y,front),stone)
	box("concrete",Vector3(EGG_X-r,y+2.1,back),Vector3(EGG_X+r,y+2.3,front),stone)
	for z: Vector2 in [Vector2(back-.1,back),Vector2(front,front+.1)]:
		box("concrete",Vector3(EGG_X-r,y,z.x),Vector3(EGG_X+r,y+2.1,z.y),stone)
	for x: float in [EGG_X-r-.1,EGG_X+r]:
		box("concrete",Vector3(x,y,back),Vector3(x+.1,y+2.1,front),stone)

# --- 바깥 물건 ---

func furniture() -> void:
	# 신발장과 긴 의자
	box("wood",Vector3(5.2,0,12.5),Vector3(8.6,.08,12.86),Color(1.1,1.,.9))
	for n in range(4):
		box("wood",Vector3(5.2,.08+n*.3,12.5),Vector3(8.6,.1+n*.3,12.86),Color(1.1,1.,.9))
	for n in range(9):
		box("wood",Vector3(5.2+n*.42,.08,12.5),Vector3(5.22+n*.42,1.,12.86),Color(1.1,1.,.9))
	for n in range(7):
		var at := Vector3(5.3+(n*5%8)*.42,.1+(n*7%3)*.3,12.52)
		for side: float in [0.,.12]:
			box("vinyl",at+Vector3(side,0,0),at+Vector3(side+.085,.07,.22),[PAINTS[3],Color(.15,.15,.17),PAINTS[5],Color(.8,.8,.78)][n%4],false)
	box("vinyl",Vector3(-8.7,0,12.3),Vector3(-5.4,.42,12.84),PAINTS[0])
	# 말랑한 블록
	for one: Array in [[Vector3(-1.6,0,10.6),Vector3(.9,.3,.45),2],[Vector3(-.4,0,11.2),Vector3(.45,.45,.45),4],[Vector3(-1.5,.3,10.62),Vector3(.45,.3,.42),3],[Vector3(.5,0,10.3),Vector3(.6,.3,.6),5],[Vector3(8.,0,9.),Vector3(.6,.6,.6),1],[Vector3(8.1,.6,9.1),Vector3(.45,.3,.45),6]]:
		box("vinyl",one[0],one[0]+one[1],PAINTS[one[2]])
	# 안내판, 비상구, 시계, 천장의 둥근 카메라
	var face := Basis(Vector3.UP,PI)
	box("white",Vector3(4.6,1.05,12.84),Vector3(5.,1.75,12.86),Color(1.1,1.1,1.05),false)
	words("おやくそく\n・くつをぬいで あそぼう\n・大人のかたと いっしょに\n・ボールは なげないでね\n・ひる12時〜2時は おやすみ",Transform3D(face,Vector3(4.8,1.4,12.835)),.034,Color(.1,.2,.45))
	box("plastic",Vector3(3.2,2.56,12.84),Vector3(4.,2.8,12.9),Color(.05,.5,.25),false)
	words("非常口",Transform3D(face,Vector3(3.6,2.68,12.835)),.15,Color(.95,1.,.95))
	words("なみっこ ひろば",Transform3D(Basis.IDENTITY,Vector3(0,3.98,.02)),.5,Color(.1,.3,.6))
	var cam := SphereMesh.new()
	cam.radius = .07
	cam.height = .14
	for x: float in [-8.2,8.2]:
		show_mesh(cam,foam_black(),Transform3D(Basis.IDENTITY,Vector3(x,HIGH-.02,12.2)))

# --- 빛 ---

func lights() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = .085
	disc.bottom_radius = .085
	disc.height = .012
	var bright := StandardMaterial3D.new()
	bright.albedo_color = Color.WHITE
	bright.emission_enabled = true
	bright.emission = Color(1.,.93,.8)
	bright.emission_energy_multiplier = 5.
	for i in range(7):
		for k in range(5):
			show_mesh(disc,bright,Transform3D(Basis.IDENTITY,Vector3(-7.8+i*2.6,HIGH-.006,1.3+k*2.6)),false)
	for x: float in [-6.2,0.2,6.2]:
		for z: float in [3.4,9.6]:
			var down := SpotLight3D.new()
			down.position = Vector3(x,HIGH-.06,z)
			down.rotation_degrees.x = -90.
			down.spot_range = 8.5
			down.spot_angle = 74.
			down.spot_angle_attenuation = .55
			down.spot_attenuation = .8
			down.light_energy = 3.1
			down.light_size = .12
			down.light_color = Color(1.,.91,.77)
			down.shadow_enabled = true
			down.shadow_blur = 1.8
			add_child(down)
	# 바닥과 벽에서 되튄 빛
	for x: float in [-5.,5.]:
		var back := lamp(Vector3(x,2.3,9.),13.,.75,Color(1.,.84,.62))
		back.omni_attenuation = .6

## 땅속으로 들어갈수록 방에서 새어 오던 빛이 사라진다.
func shed(part: float) -> void:
	if absf(part-daylight)<.002 or not air:
		return
	daylight = part
	air.ambient_light_color = Color(1.,.9,.74)
	air.ambient_light_energy = lerpf(.006,.3,part) if alone else lerpf(.006,.38,part)

func _process(_dt: float) -> void:
	if not body:
		return
	var p := to_local(body.camera.global_position)
	var part := 1.
	if p.z<.1:
		part = smoothstep(-5.2,.0,p.z) if p.x<2. else smoothstep(-1.6,.0,p.z)
	if alone or p.z<.5:
		shed(part*part)
	for n in range(curtains.size()):
		var hinge := curtains[n]
		var at := to_local(body.global_position)
		var push := clampf(1.-absf(at.z-.1)/.75,0.,1.)*float(absf(at.x-hinge.position.x)<.42 and at.y<1.)
		var way := -1. if at.z>.1 else 1.
		hinge.rotation.x = lerpf(hinge.rotation.x,-way*push*1.25+.03*sin(n*2.4),.12)

# --- 사진만 찍기: -- --look 폴더 [이름] ---

const VIEWS := {
	"entry":[Vector3(3.6,1.55,12.4),Vector3(-.6,1.3,4.)],"left":[Vector3(-7.6,1.5,12.),Vector3(-2.,1.4,3.)],"pit":[Vector3(3.2,1.6,7.6),Vector3(5.,.5,1.)],
	"l1":[Vector3(-.6,2.05,5.3),Vector3(-5.,1.7,3.6)],"tube":[Vector3(-.2,2.85,4.32),Vector3(4.,2.8,4.32)],"nook":[Vector3(-5.2,.75,1.9),Vector3(-6.8,.4,.1)],
	"deep":[Vector3(-6.6,.5,-.4),Vector3(-6.5,.4,-2.6)],"deep2":[Vector3(-4.6,.1,-4.55),Vector3(-2.6,-.5,-5.3)],"high":[Vector3(0,4.3,12.6),Vector3(0,1.2,2.)],
}

func look_round(folder: String) -> void:
	var eye := Camera3D.new()
	eye.fov = 74.
	eye.near = .03
	add_child(eye)
	eye.make_current()
	var words_in := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	for label: String in VIEWS:
		if words_in.size()>words_in.find("--look")+2 and not label in words_in:
			continue
		eye.look_at_from_position(VIEWS[label][0],VIEWS[label][1])
		if label.begins_with("deep"):
			var beam := SpotLight3D.new()
			beam.light_energy = 1.2
			beam.spot_range = 7.
			beam.spot_angle = 38.
			eye.add_child(beam)
			shed(0.)
		await get_tree().process_frame
		for i in range(2):
			RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.9)
	OS.kill(OS.get_process_id())
