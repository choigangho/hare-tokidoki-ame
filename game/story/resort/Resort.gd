class_name HareResort extends HareResortKit
## 바닷가 비탈에 지은 리조트의 전체 배치. 상자 모양이고 걸어 다닐 수 있다. 놀이방만 따로 정밀하게 짓는다(Playroom.gd).
## +Z 가 바다, -Z 가 산이다. 찻길(y 0)에서 로비로 들어가고 바다 쪽으로 층이 내려간다.
## 실행: godot --path game res://story/resort/Resort.tscn      배치 그림: 뒤에 -- --plan 폴더
const ROAD := 0.
const KIDS := -5.6
const STAFF := -9.8
const THICK := .1
const GLASS := Color(.75,.88,.92,.22)
## 이름, 낮은 구석, 높은 구석, 바닥, 벽, 바다 쪽이 유리인가
const ROOMS := [
	["로비",Vector3(-14,ROAD,-21),Vector3(14,4.4,-2),"marble","linen",true],
	["현관",Vector3(-3,ROAD,-24),Vector3(3,3.2,-21),"marble","linen",false],
	["사무실",Vector3(-20,ROAD,-21),Vector3(-14,3,-14),"carpet","white",false],
	["CCTV실",Vector3(-20,ROAD,-14),Vector3(-14,3,-8),"carpet","white",false],
	["전시실",Vector3(-20,ROAD,-8),Vector3(-14,3,-2),"wood","plaster",true],
	["지하 복도",Vector3(-14,KIDS,-8),Vector3(14,-2.6,-5),"hallrug","linen",false],
	["식당",Vector3(-14,KIDS,-5),Vector3(14,-.2,6),"wood","linen",true],
	["오락실",Vector3(14,KIDS,-5),Vector3(20,-2.6,6),"rug","white",false],
	["직원 복도",Vector3(-14,STAFF,-8),Vector3(14,-6.8,-5.5),"concrete","concrete",false],
	["세탁실",Vector3(-14,STAFF,-5.5),Vector3(-4,-6.8,4),"concrete","concrete",false],
	["창고",Vector3(6,STAFF,-5.5),Vector3(14,-6.8,4),"concrete","concrete",false],
	["산 쪽 복도",Vector3(-14,STAFF,-20),Vector3(-11.6,-7,-8),"concrete","concrete",false],
	["객실 복도",Vector3(20,7.8,-12.2),Vector3(62,10.4,-10.4),"carpet","plaster",false],
]
## 문: 가운데 바닥, 너비, 높이, X 로 난 벽인가(아니면 Z 로 난 벽)
const DOORS := [
	[Vector3(0,ROAD,-24),2.4,2.4,true],[Vector3(0,ROAD,-21),2.4,2.4,true],
	[Vector3(-14,ROAD,-17),.9,2.1,false],[Vector3(-17,ROAD,-14),.9,2.1,true],[Vector3(-14,ROAD,-5),2.4,2.4,false],
	[Vector3(14,ROAD,-12),2.2,2.4,false],[Vector3(6,ROAD,-2),1.8,2.2,true],
	[Vector3(14,KIDS,-6.5),1.8,2.2,false],[Vector3(0,KIDS,-5),22.,2.6,true],[Vector3(0,KIDS,-8),17.8,2.5,true],[Vector3(6,KIDS,6),1.8,2.2,true],
	[Vector3(17,KIDS,-5),.9,2.1,true],[Vector3(17,KIDS,6),.9,2.1,true],
	[Vector3(14,STAFF,-6.7),1.2,2.1,false],[Vector3(-9,STAFF,-5.5),1.6,2.1,true],[Vector3(10,STAFF,-5.5),.9,2.1,true],
	[Vector3(-12.8,STAFF,-8),1.2,2.1,true],
	[Vector3(20,7.8,-11.3),1.6,2.1,false],[Vector3(29.35,7.8,-10.4),1.,2.05,true],
]
## 등과 가구를 따로 놓은 방(Lobby.gd, Hall.gd)
const DRESSED := ["로비","현관","지하 복도","식당","오락실","전시실"]
const ROOM_WIDE := 4.2
var body: HareBody
var playroom: HarePlayroom
var front: HareResortFront
var grounds: HareResortGrounds
var rooms: HareResortRooms
var shot := false
## 이야기(tale/Tale.gd)가 세울 때는 몸과 안내를 여기서 만들지 않는다.
var told := false
var air: Environment
var tone: ProceduralSkyMaterial
var sun: DirectionalLight3D
## 배치 그림에 진하게 그릴 벽
var walls := []

func _ready() -> void:
	sky()
	land()
	for one: Array in ROOMS:
		room(one[1],one[2],one[3],one[4],one[5],not one[0] in DRESSED)
	stairs()
	guest_wing()
	insides()
	pour_all()
	add_child(HareResortLobby.new())
	add_child(HareResortHall.new())
	front = HareResortFront.new()
	add_child(front)
	grounds = HareResortGrounds.new()
	add_child(grounds)
	rooms = HareResortRooms.new()
	add_child(rooms)
	playroom = HarePlayroom.new()
	playroom.alone = false
	playroom.position = Vector3(0,KIDS,-21)
	add_child(playroom)
	if told:
		return
	var words_in := OS.get_cmdline_user_args()
	if "--plan" in words_in:
		draw_plan(words_in[words_in.find("--plan")+1])
		return
	if "--look" in words_in:
		look_round(words_in[words_in.find("--look")+1])
		return
	body = HareBody.new()
	add_child(body)
	body.place(Vector3(0,.05,-29),PI)
	playroom.meet(body)
	var guide := HareBodyGuide.new()
	guide.body = body
	add_child(guide)
	if "--play" in words_in:
		var pilot: Node = load("res://tests/BodyPlay.gd").new()
		pilot.set("yard",self)
		add_child(pilot)

# 놀이방은 무겁다. 보일 수 없는 로비 위층에 있을 때는 그리지 않는다.
func _process(_dt: float) -> void:
	if body:
		playroom.visible = body.global_position.y<KIDS+3.6

func sky() -> void:
	var world := WorldEnvironment.new()
	air = Environment.new()
	air.background_mode = Environment.BG_SKY
	tone = ProceduralSkyMaterial.new()
	tone.sky_top_color = Color(.25,.45,.72)
	tone.sky_horizon_color = Color(.72,.82,.88)
	tone.ground_horizon_color = Color(.6,.7,.75)
	tone.ground_bottom_color = Color(.2,.3,.35)
	air.sky = Sky.new()
	air.sky.sky_material = tone
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(.75,.78,.82)
	air.ambient_light_energy = .38
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.ssao_enabled = not told
	air.ssr_enabled = not told
	air.ssr_max_steps = 48
	world.environment = air
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,150,0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.,.95,.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.
	add_child(sun)

# --- 땅: 산, 찻길, 비탈, 수영장 마당, 모래밭, 바다 ---

func land() -> void:
	var wide := Vector2(-60,80)
	var line := [Vector2(-90,26),Vector2(-60,14),Vector2(-42,3.),Vector2(-37.5,ROAD)]
	for i in range(3):
		strip("grass",wide,line[i],line[i+1])
	strip("asphalt",wide,Vector2(-37.5,ROAD),Vector2(-30.5,ROAD))
	strip("stone",wide,Vector2(-30.5,ROAD),Vector2(-24,ROAD))
	# 건물 양옆은 찻길 높이에서 마당까지 비탈로 내려간다.
	for side: Vector2 in [Vector2(-60,-14),Vector2(64,80)]:
		strip("grass",side,Vector2(-24,ROAD),Vector2(6,KIDS))
	strip("grass",Vector2(20,64),Vector2(-24,ROAD),Vector2(6,KIDS))
	strip("stone",Vector2(-22,20),Vector2(-24,ROAD-.02),Vector2(-21,ROAD-.02))
	# 식당 지붕은 로비에서 나가는 바다 쪽 마루다.
	box("wood",Vector3(-14,-.05,-2),Vector3(14,ROAD,6))
	for rail: Array in [[Vector3(-14,0,5.85),Vector3(14,1.,6)],[Vector3(-14,0,-2),Vector3(-13.85,1.,6)],[Vector3(13.85,0,-2),Vector3(14,1.,6)]]:
		pane(rail[0],rail[1])
	strip("stone",wide,Vector2(6,KIDS),Vector2(12,KIDS))
	for part: Vector2 in [Vector2(-60,-10),Vector2(12,80)]:
		strip("stone",part,Vector2(12,KIDS),Vector2(20,KIDS))
	strip("stone",wide,Vector2(20,KIDS),Vector2(25,KIDS))
	# 수영장. 끝이 바다로 이어져 보이게 난간을 낮춘다.
	var low := KIDS-1.2
	strip("tile",Vector2(-10,12),Vector2(12,low),Vector2(20,low))
	for z: float in [12.,20.]:
		quad("tile",Vector3(-10,low,z),Vector3(12,low,z),Vector3(12,KIDS,z),Vector3(-10,KIDS,z))
	for x: float in [-10.,12.]:
		quad("tile",Vector3(x,low,12),Vector3(x,low,20),Vector3(x,KIDS,20),Vector3(x,KIDS,12))
	sheet(Vector3(-10,KIDS-.12,12),Vector3(12,KIDS-.12,20),Color(.1,.42,.5,.72))
	box("white",Vector3(-60,KIDS,25),Vector3(80,KIDS+.95,25.2))
	strip("grass",wide,Vector2(25.2,KIDS),Vector2(50,-15.6))
	strip("sand",wide,Vector2(50,-15.6),Vector2(78,-18))
	sheet(Vector3(-600,-16.6,60),Vector3(600,-16.6,900),Color(.05,.2,.28,1.))
	block("dirt",Vector3(-60,-19,70),Vector3(80,-8,70.5))
	for x: float in [-60.,80.]:
		block("dirt",Vector3(x-.2,-20,-90),Vector3(x+.2,40,80))
	block("dirt",Vector3(-60,0,-60),Vector3(80,40,-59.5))

## 하늘과 밖에서 드는 빛. day 1 낮, .4 저녁, 0 밤
func hour(day: float) -> void:
	tone.sky_top_color = Color(.01,.015,.04).lerp(Color(.25,.45,.72),day)
	tone.sky_horizon_color = Color(.03,.04,.08).lerp(Color(.72,.82,.88) if day>.6 else Color(.95,.5,.25),day)
	tone.ground_horizon_color = tone.sky_horizon_color*.8
	tone.ground_bottom_color = Color(.01,.015,.02).lerp(Color(.2,.3,.35),day)
	sun.light_energy = 1.3*day
	sun.visible = day>.05
	sun.light_color = Color(1.,.95,.86) if day>.6 else Color(1.,.62,.36)
	air.ambient_light_energy = lerpf(.13,.38,day)
	air.ambient_light_color = Color(.45,.52,.75).lerp(Color(.75,.78,.82),day)
	front.hour(day)
	grounds.evening(day<.8)
	playroom.outside = air.ambient_light_energy
	playroom.daylight = -1.
	for one: Light3D in get_tree().get_nodes_in_group("resort_daylight"):
		one.visible = day>.2

func strip(kind: String,x: Vector2,a: Vector2,b: Vector2) -> void:
	var step := 10.
	var at := x.x
	while at<x.y-.01:
		var next := minf(at+step,x.y)
		quad(kind,Vector3(at,a.y,a.x),Vector3(next,a.y,a.x),Vector3(next,b.y,b.x),Vector3(at,b.y,b.x))
		at = next

func sheet(low: Vector3,high: Vector3,tint: Color) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(high.x-low.x,high.z-low.z)
	show_mesh(flat,glass(tint) if tint.a<1. else paint(tint,0.,9,.12),Transform3D(Basis.IDENTITY,(low+high)*.5),false)

# --- 방 ---

func room(low: Vector3,high: Vector3,floor_kind: String,wall_kind: String,view: bool,lit := true) -> void:
	box(floor_kind,Vector3(low.x,low.y-.2,low.z),Vector3(high.x,low.y,high.z))
	box("white",Vector3(low.x,high.y,low.z),Vector3(high.x,high.y+.15,high.z))
	side(wall_kind,true,low.z,low.x,high.x,low.y,high.y,THICK)
	if view:
		window(low.x,high.x,low.y,high.y,high.z)
	else:
		side(wall_kind,true,high.z,low.x,high.x,low.y,high.y,-THICK)
	side(wall_kind,false,low.x,low.z,high.z,low.y,high.y,THICK)
	side(wall_kind,false,high.x,low.z,high.z,low.y,high.y,-THICK)
	if not lit:
		return
	var many := maxi(1,roundi((high.x-low.x)/9.))
	for i in range(many):
		lamp(Vector3(lerpf(low.x,high.x,(i+.5)/many),high.y-.4,(low.z+high.z)*.5),maxf(6.,(high.z-low.z)*.9),.9 if low.y>STAFF+.1 else .55)

func piece(kind: String,along_x: bool,at: float,thick: float,a: float,b: float,y0: float,y1: float) -> void:
	if b-a<.01 or y1-y0<.01:
		return
	var p := minf(at,at+thick)
	var q := maxf(at,at+thick)
	if y1-y0>1.8:
		walls.append([Vector3(a,y0,p),Vector3(b,y0,q)] if along_x else [Vector3(p,y0,a),Vector3(q,y0,b)])
	if along_x:
		box(kind,Vector3(a,y0,p),Vector3(b,y1,q))
	else:
		box(kind,Vector3(p,y0,a),Vector3(q,y1,b))

func openings(along_x: bool,at: float,a: float,b: float,y0: float) -> Array:
	var cuts := []
	for door: Array in DOORS:
		var p: Vector3 = door[0]
		if door[3]==along_x and absf((p.z if along_x else p.x)-at)<.01 and absf(p.y-y0)<.01:
			var middle := p.x if along_x else p.z
			if middle>a and middle<b:
				cuts.append([middle-door[1]*.5,middle+door[1]*.5,p.y+door[2]])
	cuts.sort_custom(func(m: Array,n: Array) -> bool: return m[0]<n[0])
	return cuts

func side(kind: String,along_x: bool,at: float,a: float,b: float,y0: float,y1: float,thick: float) -> void:
	var from := a
	for cut: Array in openings(along_x,at,a,b,y0):
		piece(kind,along_x,at,thick,from,cut[0],y0,y1)
		piece(kind,along_x,at,thick,cut[0],cut[1],cut[2],y1)
		from = cut[1]
	piece(kind,along_x,at,thick,from,b,y0,y1)

func window(a: float,b: float,y0: float,y1: float,z: float) -> void:
	var from := a
	var cuts := openings(true,z,a,b,y0)
	cuts.append([b,b,y1])
	for cut: Array in cuts:
		pane(Vector3(from,y0,z),Vector3(cut[0],y1-.35,z))
		if cut[1]>cut[0]:
			pane(Vector3(cut[0],cut[2],z),Vector3(cut[1],y1-.35,z))
		from = cut[1]
	box("white",Vector3(a,y1-.35,z-.1),Vector3(b,y1,z))
	var bars := maxi(2,roundi((b-a)/2.))
	for i in range(bars+1):
		var x := lerpf(a,b-.06,i/float(bars))
		var clear := true
		for cut: Array in cuts:
			clear = clear and (x+.06<cut[0] or x>cut[1])
		if clear:
			box("steel",Vector3(x,y0,z-.08),Vector3(x+.06,y1-.35,z+.02))

func pane(low: Vector3,high: Vector3) -> void:
	if high.x-low.x<.02 or high.y-low.y<.02:
		return
	var flat := BoxMesh.new()
	flat.size = Vector3(high.x-low.x,high.y-low.y,maxf(.012,high.z-low.z))
	show_mesh(flat,clear_glass(),Transform3D(Basis.IDENTITY,(low+high)*.5),false)
	block("tile",low-Vector3(0,0,.03),high+Vector3(0,0,.03))

func clear_glass() -> Material:
	return glass(GLASS)

# --- 계단실. 직원 층부터 객실 층까지 한 통으로 이어진다. ---

const WELL := Rect2(14,-21,6,16)
const LEVELS := [STAFF,KIDS,ROAD,4.6,7.8]

func stairs() -> void:
	var top := 10.6
	for i in range(LEVELS.size()):
		var y: float = LEVELS[i]
		var next: float = LEVELS[i+1] if i+1<LEVELS.size() else top
		side("linen",false,14.,-21,-5,y,next,THICK)
		side("linen",false,20.,-21,-5,y,next,-THICK)
		side("linen",true,-21.,14,20,y,next,THICK)
		side("linen",true,-5.,14,20,y,next,-THICK)
		# 층마다 바닥: 문 앞 마당과 복도 쪽만 있고 계단 자리는 뚫려 있다.
		box("terrazzo",Vector3(14,y-.2,-13.2),Vector3(20,y,-5))
		box("terrazzo",Vector3(17.3,y-.2,-21),Vector3(20,y,-13.2))
		box("white",Vector3(14,y-.215,-13.2),Vector3(20,y-.2,-5),Color.WHITE,false)
		box("white",Vector3(17.3,y-.215,-21),Vector3(20,y-.2,-13.2),Color.WHITE,false)
		if i==0:
			box("terrazzo",Vector3(14,y-.2,-21),Vector3(17.3,y,-13.2))
		if i+1<LEVELS.size():
			flight(y,next)
		if i>0:
			pane(Vector3(17.24,y+.06,-20.9),Vector3(17.3,y+.98,-13.2))
	box("white",Vector3(14,top,-21),Vector3(20,top+.15,-5))

func flight(low: float,high: float) -> void:
	var count := roundi((high-low)/.32)*2
	var half := count/2
	var rise := (high-low)/count
	var run := minf(.33,6./half)
	var start := -13.2
	for i in range(half):
		var top := low+(i+1)*rise
		var z := start-i*run
		box("terrazzo",Vector3(14.1,maxf(top-.4,low-.2),z-run),Vector3(15.65,top,z),Color.WHITE,false)
		box("dark",Vector3(14.12,top,z-.05),Vector3(15.63,top+.004,z-.012),Color(1.5,1.4,1.3),false)
		top = low+(half+i+1)*rise
		z = start-half*run+i*run
		box("terrazzo",Vector3(15.75,top-.4,z),Vector3(17.24,top,z+run),Color.WHITE,false)
		box("dark",Vector3(15.77,top,z+.012),Vector3(17.22,top+.004,z+.05),Color(1.5,1.4,1.3),false)
	var turn := low+half*rise
	box("terrazzo",Vector3(14.1,turn-.2,-20.9),Vector3(17.24,turn,start-half*run))
	# 발은 단 모서리를 이은 비탈을 밟는다. 단마다 걸리지 않는다.
	var foot := start-half*run
	wall("stone",Vector3(14.1,low,start+run),Vector3(15.65,low,start+run),Vector3(15.65,turn,foot+run),Vector3(14.1,turn,foot+run))
	wall("stone",Vector3(14.1,turn,foot+run),Vector3(15.65,turn,foot+run),Vector3(15.65,turn,foot),Vector3(14.1,turn,foot))
	wall("stone",Vector3(15.75,turn,foot),Vector3(17.24,turn,foot),Vector3(17.24,high,start),Vector3(15.75,high,start))
	# 계단 밑면은 매끈하게 바른다.
	quad("white",Vector3(14.1,low-.41,start),Vector3(15.65,low-.41,start),Vector3(15.65,turn-.41,foot),Vector3(14.1,turn-.41,foot),Color.WHITE,false)
	quad("white",Vector3(15.75,turn-.41,foot),Vector3(17.24,turn-.41,foot),Vector3(17.24,high-.41,start),Vector3(15.75,high-.41,start),Color.WHITE,false)
	box("linen",Vector3(15.65,low,start-half*run),Vector3(15.75,high+.9,start-.3))

# --- 객실 동. 한 층만 들어가 보고 나머지는 겉모습이다. ---

func guest_wing() -> void:
	for i in range(10):
		var x := 20.+i*ROOM_WIDE
		for floor_no in range(-1,5):
			var y := 1.4+floor_no*3.2
			box("white",Vector3(x,y-.25,-10.4),Vector3(x+ROOM_WIDE,y,-.4))
			box("white",Vector3(x,y,-.55),Vector3(x+ROOM_WIDE,y+1.,-.4))
			if y<7.7 or y>7.9:
				box("white",Vector3(x,y,-10.4),Vector3(x+ROOM_WIDE,y+2.95,-2.))
				glass_front(Vector3(x+.5,y+.05,-1.98),Vector3(x+ROOM_WIDE-.5,y+2.3,-1.98))
			box("white",Vector3(x-.08,y,-10.4),Vector3(x+.08,y+2.95,-.4))
	for y: float in [-1.8,1.4,4.6,11.]:
		box("white",Vector3(20,y-.25,-12.3),Vector3(62,y+2.95,-10.4))
	box("white",Vector3(20,13.95,-12.4),Vector3(62.1,14.4,-.3))
	box("white",Vector3(62,-2,-12.4),Vector3(62.2,14.,-.4))
	# 묵는 방 한 칸(셋째 문)과 닫힌 문들
	for i in range(10):
		var x := 20.+i*ROOM_WIDE
		var y := 7.8
		if i!=2:
			box("plaster",Vector3(x,y,-10.4),Vector3(x+ROOM_WIDE,y+2.95,-10.3))
			box("white",Vector3(x,y,-2.05),Vector3(x+ROOM_WIDE,y+2.95,-2.))
		box("wood",Vector3(x+.5,y,-10.56),Vector3(x+1.4,y+2.05,-10.5)) if i!=2 else guest_room(x,y)

func glass_front(low: Vector3,high: Vector3) -> void:
	var flat := QuadMesh.new()
	flat.size = Vector2(high.x-low.x,high.y-low.y)
	show_mesh(flat,paint(Color(.12,.17,.2)),Transform3D(Basis.IDENTITY,(low+high)*.5+Vector3(0,0,.01)),false)

func guest_room(x: float,y: float) -> void:
	var b := x+ROOM_WIDE
	box("plaster",Vector3(x+1.45,y,-10.4),Vector3(b,y+2.6,-10.3))
	box("plaster",Vector3(x+.45,y+2.05,-10.4),Vector3(x+1.45,y+2.6,-10.3))
	box("plaster",Vector3(x,y,-10.4),Vector3(x+.45,y+2.6,-10.3))
	box("white",Vector3(x,y+2.6,-10.4),Vector3(b,y+2.95,-2.))
	box("carpet",Vector3(x+.08,y,-10.4),Vector3(b-.08,y+.01,-2.))
	# 욕실, 침대 둘, 낮은 탁자, 발코니 창
	box("white",Vector3(x+1.7,y,-10.3),Vector3(b-.1,y+2.6,-7.9))
	for z: float in [-7.4,-5.7]:
		box("wood",Vector3(b-2.2,y+.2,z),Vector3(b-.15,y+.29,z+1.3))
		box("white",Vector3(b-2.2,y+.29,z),Vector3(b-.15,y+.5,z+1.3))
		for leg: Vector2 in [Vector2(-2.16,.04),Vector2(-2.16,1.18),Vector2(-.27,.04),Vector2(-.27,1.18)]:
			box("wood",Vector3(b+leg.x,y,z+leg.y),Vector3(b+leg.x+.08,y+.2,z+leg.y+.08),Color(.8,.8,.8))
		box("dark",Vector3(b-.2,y,z+.1),Vector3(b-.16,y+.2,z+1.2),Color.WHITE,false)
	box("wood",Vector3(x+.1,y,-7.),Vector3(x+.55,y+.7,-4.2))
	box("wood",Vector3(x+1.2,y,-3.7),Vector3(x+2.,y+.4,-3.))
	pane(Vector3(x+2.1,y,-2.),Vector3(b-.1,y+2.3,-2.))
	box("white",Vector3(x,y+2.3,-2.1),Vector3(b,y+2.6,-2.))
	lamp(Vector3(x+2.,y+2.2,-5.),6.,.8)
	# 오래된 관광호텔처럼: 나무 띠벽, 색 바랜 이불, 두꺼운 커튼, 텔레비전, 그림
	var dull := false
	box("plaster",Vector3(b-.1,y+.9,-7.9),Vector3(b-.075,y+2.6,-2.1),Color(.86,.80,.66),dull)
	box("plaster",Vector3(x+.075,y+.9,-10.3),Vector3(x+.1,y+2.6,-2.1),Color(.86,.80,.66),dull)
	box("plaster",Vector3(x+1.7,y+.9,-7.9),Vector3(b-.1,y+2.6,-7.88),Color(.86,.80,.66),dull)
	box("wood",Vector3(b-.13,y,-7.88),Vector3(b-.08,y+.9,-2.1),Color.WHITE,dull)
	box("wood",Vector3(x+.08,y,-10.3),Vector3(x+.12,y+.9,-2.1),Color.WHITE,dull)
	box("wood",Vector3(x+1.7,y,-7.9),Vector3(b-.1,y+.9,-7.86),Color.WHITE,dull)
	box("wood",Vector3(x+2.2,y,-7.88),Vector3(x+3.,y+2.,-7.84),Color(.8,.7,.6),dull)
	for z: float in [-7.4,-5.7]:
		box("carpet",Vector3(b-1.7,y+.5,z-.02),Vector3(b-.75,y+.53,z+1.32),Color(.75,.42,.30),dull)
		box("white",Vector3(b-.6,y+.5,z+.3),Vector3(b-.2,y+.64,z+1.),Color.WHITE,dull)
		box("wood",Vector3(b-.2,y+.25,z),Vector3(b-.1,y+1.05,z+1.3),Color.WHITE,dull)
	box("wood",Vector3(b-.6,y,-6.05),Vector3(b-.15,y+.5,-5.75),Color.WHITE,dull)
	box("plaster",Vector3(b-.45,y+.62,-5.98),Vector3(b-.29,y+.84,-5.82),Color(1.,.85,.5),dull)
	box("asphalt",Vector3(x+.14,y+.7,-5.),Vector3(x+.5,y+1.2,-4.35),Color(.35,.35,.36),dull)
	box("asphalt",Vector3(x+.5,y+.76,-4.93),Vector3(x+.505,y+1.14,-4.5),Color(.1,.16,.16),dull)
	box("wood",Vector3(b-.11,y+1.35,-4.),Vector3(b-.08,y+1.95,-3.),Color.WHITE,dull)
	box("plaster",Vector3(b-.12,y+1.41,-3.94),Vector3(b-.1,y+1.89,-3.06),Color(.3,.5,.55),dull)
	for side: Array in [[x+1.2,x+2.1],[b-.55,b-.1]]:
		box("carpet",Vector3(side[0],y+.05,-2.2),Vector3(side[1],y+2.4,-2.12),Color(.62,.5,.34),dull)

# --- 방 안의 큰 물건만 ---

func insides() -> void:
	# CCTV 화면 벽
	box("wood",Vector3(-19.8,0,-12.6),Vector3(-19.,.72,-9.2))
	for i in range(8):
		box("asphalt",Vector3(-19.88,1.1+(i/4)*.5,-12.5+(i%4)*.8),Vector3(-19.82,1.54+(i/4)*.5,-11.78+(i%4)*.8),Color(.4,.5,.6),false)
	box("asphalt",Vector3(-19.55,.72,-11.6),Vector3(-19.2,.75,-10.9),Color(.5,.5,.5),false)
	box("plaster",Vector3(-19.5,.72,-10.5),Vector3(-19.25,.8,-10.2),Color(.9,.85,.7),false)
	box("wood",Vector3(-19.95,0,-8.55),Vector3(-18.2,2.,-8.15),Color(.75,.75,.72))
	for i in range(6):
		box("plaster",Vector3(-19.8+i*.26,1.2,-8.65),Vector3(-19.6+i*.26,1.55,-8.5),[Color(.3,.4,.6),Color(.7,.3,.25),Color(.8,.75,.6)][i%3],false)
	# 산 쪽 복도 끝의 닫힌 철문. 뒤는 아직 정하지 않았다.
	box("steel",Vector3(-13.4,STAFF,-19.9),Vector3(-12.2,STAFF+2.05,-19.82))

# --- 정해진 자리 사진 --- 실행: -- --look 폴더 [이름 …]

const VIEWS := {
	"front":[Vector3(-13,1.6,-34.5),Vector3(3,2.4,-22)],"road":[Vector3(6,1.6,-31.5),Vector3(-20,2.6,-36)],
	"pool":[Vector3(-12.6,KIDS+1.9,22.8),Vector3(5.,KIDS+.4,12.)],"pool2":[Vector3(13.,KIDS+1.6,8.),Vector3(-6.,KIDS+.8,20.)],"garden":[Vector3(-15.4,KIDS+1.7,9.4),Vector3(-26.,KIDS+.4,16.)],"beach":[Vector3(-7.,-14.4,51.),Vector3(6.,-15.9,58.)],"deck":[Vector3(-2,1.7,2.),Vector3(-4,-1.6,22.)],
	"dine":[Vector3(6.,KIDS+1.7,-3.9),Vector3(-12.,KIDS+1.,1.)],"buffet":[Vector3(9.,KIDS+1.6,3.4),Vector3(13.,KIDS+.7,-1.)],"arcade":[Vector3(17.2,KIDS+1.6,-4.6),Vector3(17.,KIDS+1.,4.)],"claw":[Vector3(17.6,KIDS+1.5,1.2),Vector3(19.1,KIDS+1.3,1.2)],
	"show":[Vector3(-14.5,1.7,-3.),Vector3(-18.,.9,-6.)],"model":[Vector3(-17.,1.75,-3.2),Vector3(-17.,.8,-5.3)],"wing":[Vector3(21.,9.4,-11.),Vector3(50.,8.9,-11.5)],"wing2":[Vector3(44.,9.4,-10.9),Vector3(39.,9.2,-12.)],"laundry":[Vector3(-9.,STAFF+1.6,-5.2),Vector3(-11.,STAFF+.9,2.)],"storage":[Vector3(9.,STAFF+1.6,-5.),Vector3(10.4,STAFF+.9,2.)],
	"enter":[Vector3(0,1.6,-20.4),Vector3(-1.2,1.3,-4.)],"desk":[Vector3(-7.9,1.6,-12.6),Vector3(-13.6,1.3,-17.4)],"lounge":[Vector3(1.2,1.6,-10.6),Vector3(-6.4,.7,-4.6)],
	"door":[Vector3(4.6,1.6,-9.4),Vector3(-.6,1.2,-22.)],"hall":[Vector3(12.4,KIDS+1.55,-6.4),Vector3(-6.,KIDS+1.2,-7.)],"hall2":[Vector3(-3.,KIDS+1.55,-5.6),Vector3(-14.,KIDS+1.1,-7.4)],"lockers":[Vector3(-8.2,KIDS+1.5,-5.4),Vector3(-12.6,KIDS+.7,-8.)],
	"stair":[Vector3(18.6,1.6,-9.),Vector3(15.6,.6,-18.)],"stair2":[Vector3(15.2,-1.2,-19.9),Vector3(17.4,-4.2,-12.)],"east":[Vector3(3.6,1.6,-8.6),Vector3(14.,1.5,-14.6)],
}

func look_round(folder: String) -> void:
	RenderingServer.render_loop_enabled = false
	var asked := OS.get_cmdline_user_args()
	asked = asked.slice(asked.find("--look")+2)
	var eye := Camera3D.new()
	add_child(eye)
	eye.fov = 70.
	eye.near = .03
	eye.make_current()
	for label: String in VIEWS:
		if asked.is_empty() or label in asked:
			eye.look_at_from_position(VIEWS[label][0],VIEWS[label][1])
			await shoot(folder.path_join(label+".png"))
	OS.kill(OS.get_process_id())

# --- 배치 그림 ---

## 이름표: 글, 자리(높이는 층 바닥)
const NAMES := [
	["로비",Vector3(0,ROAD,-11)],["현관",Vector3(0,ROAD,-22.5)],["사무실",Vector3(-17,ROAD,-17.5)],["CCTV실",Vector3(-17,ROAD,-11)],["전시실",Vector3(-17,ROAD,-5)],["바다 쪽 마루",Vector3(0,ROAD,2.4)],["찻길",Vector3(-24,ROAD,-33.6)],["계단",Vector3(17,ROAD,-9)],
	["놀이방",Vector3(0,KIDS,-11.4)],["볼풀",Vector3(4.8,KIDS,-19.)],["식당",Vector3(0,KIDS,.6)],["오락실",Vector3(17,KIDS,.5)],["수영장",Vector3(1,KIDS,16)],["숨은 통로",Vector3(-6.4,KIDS,-28.6)],["45도 통로",Vector3(8.6,KIDS,-24.6)],["계단",Vector3(17,KIDS,-9)],
	["직원 복도",Vector3(0,STAFF,-6.8)],["세탁실",Vector3(-9,STAFF,-1)],["창고",Vector3(10,STAFF,-1)],["산 쪽 복도 (끝은 닫힌 철문)",Vector3(-6.6,STAFF,-15)],["계단",Vector3(17,STAFF,-9)],["숨은 통로 끝",Vector3(-4.6,STAFF,-38.4)],
	["객실 복도",Vector3(44,7.8,-11.3)],["묵는 방",Vector3(30.5,7.8,-3.4)],["계단",Vector3(17,7.8,-9)],
]
const PLANS := [[ROAD,Vector2(-1,-13)],[KIDS,Vector2(-1,-6)],[STAFF,Vector2(-1,-16)],[7.8,Vector2(36,-8)]]

func draw_plan(folder: String) -> void:
	RenderingServer.render_loop_enabled = false
	var eye := Camera3D.new()
	add_child(eye)
	eye.make_current()
	eye.near = .1
	eye.far = 1000.
	eye.fov = 58.
	for view: Array in [["sea",Vector3(-42,8,62),Vector3(12,-2,0)],["lobby",Vector3(-9,1.7,-19),Vector3(4,.9,0)],["dine",Vector3(-6,KIDS+1.6,4.6),Vector3(1.5,KIDS+1.3,-12)]]:
		eye.look_at_from_position(view[1],view[2])
		await shoot(folder.path_join(view[0]+".png"))
	for thing in find_children("*","DirectionalLight3D",false,false)+find_children("*","OmniLight3D",true,false)+find_children("*","SpotLight3D",true,false):
		thing.visible = false
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(.09,.1,.12)
	air.ambient_light_energy = 1.1
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(.95,.93,.86)
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for one: Array in walls:
		var bar := BoxMesh.new()
		bar.size = (one[1]-one[0]).max(Vector3(.16,.02,.16))
		show_mesh(bar,ink,Transform3D(Basis.IDENTITY,(one[0]+one[1])*.5+Vector3.UP*1.3))
	var tags: Array[Label3D] = []
	for one: Array in NAMES:
		var tag := words(one[0],Transform3D(Basis(Vector3.RIGHT,-PI/2.),one[1]+Vector3.UP*1.35),1.5,Color.WHITE)
		tag.shaded = false
		tag.outline_size = 34
		tag.outline_modulate = Color(.05,.07,.1)
		tag.no_depth_test = true
		tags.append(tag)
	for i in range(PLANS.size()):
		var y: float = PLANS[i][0]
		for tag in tags:
			tag.visible = absf(tag.position.y-y-1.35)<.1
		eye.size = 52. if i in [0,1] else 47.
		eye.position = Vector3(PLANS[i][1].x,y+1.45,PLANS[i][1].y)
		eye.rotation_degrees = Vector3(-90,0,0)
		eye.near = .01
		eye.far = 3.2
		await shoot(folder.path_join("plan%d.png"%i))
	for tag in tags:
		tag.visible = false
	eye.size = 34.
	eye.position = Vector3(-3.4,-3.,-9)
	eye.rotation_degrees = Vector3(0,90,0)
	eye.far = 12.
	await shoot(folder.path_join("section.png"))
	OS.kill(OS.get_process_id())

func shoot(path: String) -> void:
	await get_tree().process_frame
	# 반사 상자는 여섯 면을 한 장에 하나씩 찍는다.
	for i in range(2 if shot else 9):
		RenderingServer.force_draw(false)
	shot = true
	get_viewport().get_texture().get_image().save_png(path)
