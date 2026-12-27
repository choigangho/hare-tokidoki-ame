class_name HareAgain extends HareTrek
## 휴가 둘째 날 낮, 혼자 다시 찾은 산. 새벽 산(HareSlope)과 똑같은 땅에 그날 판 자리(HareGrave)와 끌고 간 자국이 그대로 있다.
## 파 보니 자세가 다르다. 누운 풀을 따라 내려가 나무 속 잠자리와 둘째 집을 보는 사이 누가 창을 메우고, 배수관에서 아이 웃음이 올라온다.
## 돌아가다 파낸 구덩이 옆에서 아내 전화가 온다. 차로 가면 finished, 시체의 발목을 잡고 끌면 finished("carry").
## 켜기: Godot --path game res://story/again/Again.tscn
const OUT := HareSlope.POCKET.y
const FLOOR := OUT-.4
const FRONT := HareSlope.FRONT
const TREE := Vector3(-17.4,0,-30.3)
const TREE_R := 1.55
const CAR := Vector3(23.4,0,-33.2)
const PIPE := Vector3(-28.5,OUT+.62,-38.)
var slope := HareSlope.new()
var grave := HareGrave.new()
var sunken := HareSunkenHouse.new()
var bundle := HareBundle.new()
var car := HareStoryCar.new()
var sun: DirectionalLight3D
var fill: HareRough
var spill: HareRough
var plug: HareRough
var spade: HareRough
var board: HareRough
var digger: HareTaleMate
var indoors := 0.
var peeled := 0
var buried := 0.
var scoops := 0
var looked := {}
var inside_for := 0.
var card: Control
var ring_next := 0.
var ringing := false
var called := false
var hauled_from := Vector3.INF
var bird_next := 4.
var tape: AudioStreamPlayer3D
var hum: AudioStreamPlayer3D
## 파낸 구멍의 가운데와 그 둘레에서 내가 선 쪽
var pit := Vector3.ZERO

func ground(x: float,z: float) -> float:
	return slope.ground(x,z)

func on(x: float,z: float,up := 0.) -> Vector3:
	return Vector3(x,ground(x,z)+up,z)

func build() -> void:
	air.background_color = Color(.60,.63,.62)
	air.fog_light_color = Color(.60,.63,.62)
	air.fog_density = .012
	air.ambient_light_color = Color(.62,.68,.72)
	air.ambient_light_energy = 1.45
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,34,0)
	sun.light_color = Color(1.,.95,.84)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 34.
	add_child(sun)
	slope.later = true
	slope.build()
	slope.open_up(Rect2(-28.8,FRONT-.4,6.8,.8))
	add_child(slope)
	add_child(grave)
	var kept: Variant = HareStoryBag.deeds.get("grave",{})
	if kept is Dictionary and kept.has("pit") and slope.cut(Vector2(kept.pit.center[0],kept.pit.center[1]))>3.4:
		grave.restore(slope,kept.pit)
		traces(kept.track,kept.tiles)
	else:
		grave.pretend(slope)
		traces([[-3.6,-17.],[-2.8,-20.],[-2.2,-22.5]],[])
	pit = grave.hole_middle()
	slope.clear_round(pit,1.05)
	slope.spread(pit,1.9)
	sunken.build()
	sunken.position = Vector3(grave.center.x,grave.ridge,grave.center.y)
	add_child(sunken)
	add_child(bundle)
	bundle.build(Transform3D(Basis.IDENTITY,pit))
	bundle.still(true)
	bundle.visible = false
	for hill: MeshInstance3D in slope.find_children("*","MeshInstance3D",true,false):
		if hill.is_in_group("far_hills"):
			(hill.material_override as StandardMaterial3D).albedo_color = Color(.36,.42,.38)
	trail()
	rim()
	hollow_tree()
	second_house()
	drain()

# --- 그날의 자국 ---

func traces(track: Array,left: Array) -> void:
	for i in range(track.size()-1):
		var a := Vector3(track[i][0],0,track[i][1])
		var b := Vector3(track[i+1][0],0,track[i+1][1])
		slope.flatten(on(a.x,a.z),b-a,.5)
	for one: Array in left:
		form.slab("tile",Transform3D(Basis.from_euler(Vector3(.15,one[0]*7.,.1)),on(one[0],one[1],.04)),Vector3(.27,.03,.22),false)
	# 구덩이에서 골 쪽으로 누가 밟고 다닌 자국. 두 주 사이에 난 것이다.
	var from := Vector3(grave.hole.get_center().x-1.,0,grave.hole.get_center().y)
	var to := Vector3(HareSlope.GULLY[0].x,0,HareSlope.GULLY[0].z)
	for i in range(ceili(from.distance_to(to)/.4)+1):
		var p := from.move_toward(to,i*.4)
		slope.spread(on(p.x,p.z),.55)

# --- 새로 난 산책로 ---

func trail() -> void:
	car.transform = Transform3D(Basis(Vector3.UP,1.9),on(CAR.x,CAR.z))
	add_child(car)
	car.solid()
	# 통나무로 가장자리를 두르고 톱밥을 깔았다.
	for i in range(HareSlope.TRAIL.size()-1):
		var a: Vector3 = HareSlope.TRAIL[i]
		var b: Vector3 = HareSlope.TRAIL[i+1]
		var way := (b-a)*Vector3(1,0,1)
		var side := way.normalized().cross(Vector3.UP)*1.05
		for k in range(int(way.length()/1.6)):
			var p := a+way.normalized()*k*1.6
			var q := p+way.normalized()*1.5
			for s: float in [-1.,1.]:
				form.stick("bark",on(p.x+side.x*s,p.z+side.z*s,.05),on(q.x+side.x*s,q.z+side.z*s,.05),.13,.13,false)
	# 월요일에 깎을 데를 표시한 말뚝과 띠. 묻은 자리 바로 옆까지 왔다.
	for p: Vector2 in [Vector2(17.4,-29.7),Vector2(12.,-32.2),Vector2(8.6,-28.4),Vector2(5.2,-31.6),Vector2(2.4,-27.6)]:
		form.box("wood",on(p.x-.025,p.y-.025,-.2),Vector3(p.x+.025,ground(p.x,p.y)+.85,p.y+.025),false)
		form.box("yellow",on(p.x-.032,p.y-.032,.62),Vector3(p.x+.032,ground(p.x,p.y)+.8,p.y+.032),false)
	var tied := 0
	for one: Vector3 in slope.trunks:
		if tied<9 and one.z>.12 and Vector2(one.x-2.,one.y+28.).length()<9.5:
			tied += 1
			band(Vector3(one.x,ground(one.x,one.y)+1.25,one.y),one.z+.02)
	# 알림판
	var at := on(18.7,-29.6)
	for z: float in [-.55,.55]:
		form.box("wood",at+Vector3(-.04,-.2,z-.04),at+Vector3(.04,1.75,z+.04))
	form.box("white",at+Vector3(.04,.92,-.7),at+Vector3(.07,1.72,.7))
	words("새소리 산책로\\n\\n11월 30일 월요일부터\\n공사로 닫습니다\\n카사네 리조트".c_unescape(),Transform3D(Basis(Vector3.UP,PI*.5),at+Vector3(.08,1.33,0)),.085)
	# 갓길 쪽은 줄로 막아 두었다. 그 아래에 측량 차가 서 있다.
	for x: float in [-7.,-4.6,-2.2,.2]:
		var p := on(x,-18.6)
		form.box("wood",p+Vector3(-.03,-.3,-.03),p+Vector3(.03,1.05,.03))
		if x<0.:
			var q := on(x+2.4,-18.6)
			form.stick("yellow",p+Vector3.UP*.95,q+Vector3.UP*.95,.012,.07,false)
			form.stick("yellow",p+Vector3.UP*.6,q+Vector3.UP*.6,.012,.07,false)
	slope.wall_off(Vector3(-14,0,-18.7),Vector3(8,9,-18.5),"wood")

# 골 서쪽을 막아 선 비탈. 산의 땅은 여기까지다.
func rim() -> void:
	for i in range(14):
		var z := -46.+i*1.6
		var row := func(n: int,k: int) -> Vector3:
			var q := z+k*1.6
			return Vector3(-29.7-[0.,.7,2.,4.2][n]-.35*sin(q*1.3+n),minf(ground(-29.9,q),OUT)-.6 if n==0 else OUT+[0.,2.2,4.6,9.][n]+.4*sin(q*.9+n*2.),q)
		for n in range(3):
			form.quad(["soil","leaves","grass"][n],row.call(n+1,0),row.call(n+1,1),row.call(n,1),row.call(n,0))

func band(at: Vector3,r: float) -> void:
	for i in range(8):
		var a := Vector3(cos(i*TAU/8.),0,sin(i*TAU/8.))*r
		var b := Vector3(cos((i+1)*TAU/8.),0,sin((i+1)*TAU/8.))*r
		form.quad("yellow",at+a+Vector3.UP*.06,at+b+Vector3.UP*.06,at+b,at+a,false)
		form.quad("yellow",at+b+Vector3.UP*.06,at+a+Vector3.UP*.06,at+a,at+b,false)

func words(text: String,at: Transform3D,tall: float,ink := Color(.12,.13,.14)) -> Label3D:
	var made := Label3D.new()
	made.font = HareFonts.of(HareFonts.GOTHIC)
	made.text = text
	made.font_size = 64
	made.outline_size = 0
	made.pixel_size = tall/64.
	made.modulate = ink
	made.double_sided = false
	made.transform = at
	add_child(made)
	return made

# --- 큰 나무 속 ---

# 속이 썩어 빈 큰 나무. 골 쪽(+Z 는 산, 여기서는 -Z)으로 틈이 벌어져 허리를 굽히고 들어간다.
func bark_at(turn: float,y: float,inner: bool) -> Vector3:
	var flare := 1.+.55*exp(-maxf(y,0.)*1.5)*(.6+.4*sin(turn*5.+1.))
	var lump := 1.+.07*sin(turn*3.+y*.8)+.05*sin(turn*7.-y*1.7)
	var r := TREE_R*lump*(1. if inner else flare)*lerpf(1.,.62,smoothstep(1.8,7.,y))-(.26 if inner else 0.)
	if inner:
		r *= lerpf(1.,.5,smoothstep(1.5,3.4,y))
	return Vector3(cos(turn)*r,y,sin(turn)*r)

func hollow_tree() -> void:
	var foot := Vector3(TREE.x,ground(TREE.x,TREE.z)-.15,TREE.z)
	var rows := [-.6,.0,.45,.9,1.3,1.65,2.1,2.9,4.2,7.,12.]
	const ROUND := 18
	# 틈은 골의 바닥 쪽을 본다.
	var gate := atan2(-33.3-TREE.z,.3)
	for i in range(ROUND):
		var a := gate+(i+.5)*TAU/ROUND
		var b := gate+(i+1.5)*TAU/ROUND
		for k in range(rows.size()-1):
			var y0: float = rows[k]
			var y1: float = rows[k+1]
			var wide := [3,3,3,3,3,3,1,0,0,0][k]*.5 as float
			var off := absf(wrapf((i+1.)-ROUND*.5,-ROUND*.5,ROUND*.5))
			off = ROUND*.5-off
			var open := off<wide+.01
			if open:
				if y0<-.1:
					form.quad("soil",foot+bark_at(a,y1,false),foot+bark_at(b,y1,false),foot+bark_at(b,y0,false),foot+bark_at(a,y0,false))
				continue
			form.quad("bark",foot+bark_at(a,y1,false),foot+bark_at(b,y1,false),foot+bark_at(b,y0,false),foot+bark_at(a,y0,false))
			if y0<3.:
				form.quad("dark",foot+bark_at(b,y1,true),foot+bark_at(a,y1,true),foot+bark_at(a,y0,true),foot+bark_at(b,y0,true))
			# 틈의 옆면
			if off<wide+1.01 and off>=wide:
				var edge := a if wrapf(a-gate,-PI,PI)>0. else b
				var flip := edge==b
				var p := [foot+bark_at(edge,y1,false),foot+bark_at(edge,y1,true),foot+bark_at(edge,y0,true),foot+bark_at(edge,y0,false)]
				if flip:
					p.reverse()
				form.quad("bark",p[0],p[1],p[2],p[3])
				form.quad("bark",p[3],p[2],p[1],p[0],false)
	# 안쪽 바닥
	for i in range(ROUND):
		var a := i*TAU/ROUND
		var b := (i+1)*TAU/ROUND
		form.quad("leaves",foot+Vector3(0,.16,0),foot+Vector3(cos(a)*1.7,.12,sin(a)*1.7),foot+Vector3(cos(b)*1.7,.12,sin(b)*1.7),foot+Vector3(0,.16,0))
	# 굵은 뿌리
	for i in range(7):
		var a := gate+.9+i*.75
		var line := PackedVector3Array()
		var thick := PackedFloat32Array()
		for n in range(5):
			var far := 1.5+n*.62
			var p := Vector3(TREE.x+cos(a+.12*n)*far,0,TREE.z+sin(a+.12*n)*far)
			line.append(on(p.x,p.z,.22-.09*n))
			thick.append(.24-.045*n)
		form.root("bark",line,thick)
	# 침낭, 라디오, 물통, 초
	var y := foot.y+.16
	form.root("cloth",PackedVector3Array([Vector3(TREE.x-.75,y+.09,TREE.z+.75),Vector3(TREE.x-.1,y+.12,TREE.z+.85),Vector3(TREE.x+.65,y+.1,TREE.z+.7)]),PackedFloat32Array([.17,.2,.15]),false)
	form.box("iron",Vector3(TREE.x+.62,y,TREE.z-.12),Vector3(TREE.x+.94,y+.2,TREE.z+.02),false)
	form.box("black",Vector3(TREE.x+.66,y+.05,TREE.z-.13),Vector3(TREE.x+.78,y+.16,TREE.z-.12),false)
	form.stick("iron",Vector3(TREE.x+.9,y+.2,TREE.z-.05),Vector3(TREE.x+1.02,y+.62,TREE.z-.02),.012,.012,false)
	for p: Vector2 in [Vector2(-.95,.1),Vector2(-.85,-.1),Vector2(-1.,-.25)]:
		form.box("white",Vector3(TREE.x+p.x-.035,y,TREE.z+p.y-.035),Vector3(TREE.x+p.x+.035,y+.16,TREE.z+p.y+.035),false)
	# 벽에 못으로 박아 둔 지도와, 침낭 머리맡의 쪽지
	form.slab("paper",Transform3D(Basis(Vector3.UP,.5),Vector3(TREE.x+.55,y+1.02,TREE.z+.93)),Vector3(.5,.36,.01),false)
	form.slab("white",Transform3D(Basis(Vector3.UP,-.4),Vector3(TREE.x-.62,y+.29,TREE.z+.62)),Vector3(.14,.008,.2),false)
	lamp(Vector3(TREE.x,y+1.5,TREE.z),2.6,.55,Color(.75,.82,.9))

# --- 둘째 집. 진흙이 밀려와 반쯤 찬 채로 묻혀 있고, 죽은 남자가 밤마다 파고 들어왔다. ---

func second_house() -> void:
	var burrow := HareBurrow.new(form)
	var floor_at := func(x: float,_z: float) -> float: return FLOOR-(x+25.)*.02
	burrow.dig(Vector2(-27.2,-44.8),Vector2(-22.4,-41.2),floor_at,2.2,["mat","wall","dark"])
	# 벽이 꺾여 들어간 도코노마 자리
	burrow.dig(Vector2(-22.4,-44.),Vector2(-21.6,-42.4),HareBurrow.flat(FLOOR+.14),1.75,["wood","wall","dark"])
	burrow.dig(Vector2(-25.6,-41.2),Vector2(-24.,-40.8),HareBurrow.flat(OUT+.45),1.15,["wood","wood","wood"])
	burrow.pass_through(Vector2(-25.6,-40.8),Vector2(-24.,-40.4))
	burrow.dig(Vector2(-26.,-45.2),Vector2(-24.8,-44.8),HareBurrow.flat(FLOOR-.1),1.85,["wood","dark","dark"])
	# 한 단 낮은 흙바닥 부엌
	burrow.dig(Vector2(-27.2,-48.),Vector2(-23.2,-45.2),HareBurrow.flat(FLOOR-.28),2.35,["clay","wall","dark"])
	burrow.dig(Vector2(-23.2,-47.2),Vector2(-22.4,-46.),HareBurrow.flat(FLOOR-.28),1.5,["clay","wood","dark"])
	# 남자가 삽으로 판 굴. 부엌 벽을 뚫고 바깥 배수관 앞까지 이어진다.
	var down := func(_x: float,z: float) -> float: return lerpf(FLOOR-.28,OUT-.05,clampf((z+46.5)/5.,0.,1.))
	burrow.dig(Vector2(-28.8,-47.2),Vector2(-27.2,-46.),down,1.25,["soil","soil","soil"],.22)
	burrow.dig(Vector2(-28.8,-46.),Vector2(-27.6,-40.8),down,1.25,["soil","soil","soil"],.22)
	burrow.pass_through(Vector2(-28.8,-40.8),Vector2(-27.6,-40.4))
	burrow.build()
	for z: float in [-45.6,-44.,-42.4]:
		var y: float = down.call(0.,z)
		form.box("wood",Vector3(-28.72,y,z-.05),Vector3(-28.6,y+1.2,z+.05),false)
		form.box("wood",Vector3(-27.78,y,z-.05),Vector3(-27.66,y+1.2,z+.05),false)
		form.box("wood",Vector3(-28.75,y+1.13,z-.06),Vector3(-27.63,y+1.23,z+.06),false)
	front_wall()
	living()

func front_wall() -> void:
	var z := FRONT
	var low := OUT-.7
	var high := HareSlope.ROOFED+.35
	# 집의 앞벽. 창과 굴 어귀만 뚫려 있다.
	form.box("wall",Vector3(-27.4,low,z-.08),Vector3(-25.6,1.*(-.35),z))
	form.box("wall",Vector3(-24.,low,z-.08),Vector3(-22.,-.35,z))
	form.box("wall",Vector3(-25.6,low,z-.08),Vector3(-24.,OUT+.45,z))
	form.box("wall",Vector3(-25.6,OUT+1.6,z-.08),Vector3(-24.,-.35,z))
	for x: float in [-27.3,-25.66,-23.94,-22.1]:
		form.box("dark",Vector3(x-.06,low,z-.05),Vector3(x+.06,-.3,z+.04))
	# 굴 어귀 둘레와 처마 위의 흙
	form.box("soil",Vector3(-29.,low,z-.3),Vector3(-28.8,high,z+.1))
	form.box("soil",Vector3(-27.6,low,z-.3),Vector3(-27.4,-.2,z+.05))
	form.box("soil",Vector3(-28.8,OUT+1.18,z-.3),Vector3(-27.6,-.2,z+.05))
	form.box("soil",Vector3(-29.,-.3,z-.45),Vector3(-21.9,high,z-.05))
	form.slab("tile",Transform3D(Basis(Vector3.RIGHT,.4),Vector3(-24.7,-.18,z+.25)),Vector3(5.6,.1,1.2))
	for i in range(19):
		form.stick("tile",Vector3(-27.4+i*.3,.07,z-.3),Vector3(-27.4+i*.3,-.36,z+.8),.1,.07,false)
	form.box("dark",Vector3(-27.5,-.52,z),Vector3(-21.9,-.42,z+.12),false)
	form.box("soil",Vector3(-22.,low,z-.3),Vector3(-21.8,high,z+.3))
	for x in range(18):
		var a := -28.8+x*.4
		form.quad("soil",Vector3(a,OUT-.1,z-.05),Vector3(a+.4,OUT-.1,z-.05),Vector3(a+.4,ground(a+.4,z+.4)+.01,z+.42),Vector3(a,ground(a,z+.4)+.01,z+.42))
	# 창 앞에 파낸 흙더미와 젖혀 둔 창짝, 밀려 내려온 흙
	hump(form,Vector3(-23.,OUT-.1,z+.75),.95,.75,"soil")
	hump(form,Vector3(-26.8,OUT-.1,z+.35),.62,1.2,"soil")
	form.slab("dark",Transform3D(Basis.from_euler(Vector3(-.25,.15,0)),Vector3(-23.35,OUT+.5,z+.32)),Vector3(.8,1.1,.04),false)
	fill = piece(Vector3(-24.8,OUT+.42,z-.18),func(into: HareRough) -> void:
		into.box("soil",Vector3(-.8,0,-.16),Vector3(.8,1.2,.16)))
	fill.scale.y = .01
	spill = piece(Vector3(-24.8,FLOOR-.05,z-.45),func(into: HareRough) -> void: hump(into,Vector3.ZERO,1.05,1.25,"soil",false))
	spill.scale = Vector3(1,.01,1)
	hush(fill,true)
	hush(spill,true)
	plug = piece(Vector3(-28.2,OUT-.15,z+.12),func(into: HareRough) -> void: hump(into,Vector3.ZERO,.95,1.4,"soil"))
	spade = piece(Vector3(-23.55,OUT,z+1.1),func(into: HareRough) -> void:
		into.stick("wood",Vector3(0,.25,0),Vector3(.12,1.1,.05),.035,.035,false)
		into.box("iron",Vector3(-.1,-.08,-.015),Vector3(.1,.27,.015),false))
	hush(spade,true)

func hump(into: HareForm,at: Vector3,r: float,tall: float,kind: String,solid := true) -> void:
	var p := func(a: int,t: int) -> Vector3:
		var turn := (a%9)*TAU/9.
		var far: float = [r,r*.66,0.][t]*(1.+.16*sin(a%9*2.3+at.x*3.))
		return at+Vector3(cos(turn)*far,[-.05,tall*.68,tall][t],sin(turn)*far)
	for k in range(9):
		for t in range(2):
			into.quad(kind,p.call(k,t),p.call(k+1,t),p.call(k+1,t+1),p.call(k,t+1),solid)

func living() -> void:
	var y := FLOOR
	# 진흙이 구석부터 밀려와 살림을 반쯤 삼켰다.
	hump(form,Vector3(-22.5,y-.1,-41.5),1.3,1.7,"clay")
	hump(form,Vector3(-27.1,y-.1,-44.6),1.,1.25,"clay")
	hump(form,Vector3(-23.3,y-.4,-47.9),1.2,1.9,"clay")
	# 밥상. 밥그릇 넷 가운데 하나는 작다.
	var t := Vector3(-24.6,y,-43.3)
	form.slab("wood",Transform3D(Basis.from_euler(Vector3(.05,.3,-.06)),t+Vector3.UP*.31),Vector3(1.1,.05,.8))
	for p: Vector2 in [Vector2(-.42,-.28),Vector2(.42,-.28),Vector2(-.42,.28),Vector2(.42,.28)]:
		form.box("wood",t+Vector3(p.x-.03,0,p.y-.03),t+Vector3(p.x+.03,.29,p.y+.03),false)
		form.root("white",PackedVector3Array([t+Vector3(p.x*.7,.345,p.y*.6),t+Vector3(p.x*.7,.345+(.055 if p.x+p.y>.6 else .08),p.y*.6)]),PackedFloat32Array([.03,.05 if p.x+p.y>.6 else .072]),false)
	# 기운 장롱, 텔레비전, 멈춘 벽시계, 칠월에서 뜯다 만 달력
	form.slab("dark",Transform3D(Basis(Vector3.BACK,.09),Vector3(-26.75,y+.86,-42.4)),Vector3(.55,1.75,1.3))
	for h: float in [.5,.9,1.3]:
		form.box("iron",Vector3(-26.5+h*-.08,y+h,-42.5),Vector3(-26.44+h*-.08,y+h+.03,-42.3),false)
	form.box("wood",Vector3(-22.3,y+.14,-43.7),Vector3(-21.7,y+.5,-42.8))
	form.box("black",Vector3(-22.25,y+.5,-43.6),Vector3(-21.8,y+.95,-42.95))
	form.box("wood",Vector3(-24.2,y+1.42,-44.79),Vector3(-23.9,y+1.92,-44.7),false)
	form.box("white",Vector3(-24.16,y+1.6,-44.71),Vector3(-23.94,y+1.86,-44.68),false)
	form.stick("black",Vector3(-24.05,y+1.73,-44.67),Vector3(-23.99,y+1.76,-44.67),.012,.012,false)
	form.stick("black",Vector3(-24.05,y+1.73,-44.67),Vector3(-23.97,y+1.75,-44.67),.008,.008,false)
	# 아이 키를 잰 기둥과 책가방
	form.box("dark",Vector3(-26.16,y-.1,-44.82),Vector3(-26.02,y+2.1,-44.68))
	for h: float in [.82,.95,1.06,1.17]:
		form.box("white",Vector3(-26.15,y+h,-44.68),Vector3(-26.04,y+h+.012,-44.67),false)
	form.slab("red",Transform3D(Basis.from_euler(Vector3(-.3,.5,0)),Vector3(-23.05,y+.2,-44.4)),Vector3(.3,.36,.18),false)
	# 부엌: 개수대, 넘어진 냉장고, 흙 묻은 그릇
	var k := y-.28
	form.box("iron",Vector3(-27.15,k,-48.),Vector3(-25.2,k+.78,-47.5))
	form.box("black",Vector3(-26.7,k+.72,-47.92),Vector3(-26.,k+.785,-47.58),false)
	form.slab("white",Transform3D(Basis(Vector3.BACK,1.35),Vector3(-24.5,k+.34,-47.4)),Vector3(.6,1.5,.6))
	for i in range(6):
		form.slab("white",Transform3D(Basis.from_euler(Vector3(.2*i,i*1.7,.1)),Vector3(-26.4+i*.42,k+.03,-46.6+.3*sin(i*3.))),Vector3(.16,.02,.16),false)

# --- 배수관 어귀 ---

func drain() -> void:
	const R := .5
	const THICK := .09
	var p := func(i: int,r: float,x: float) -> Vector3:
		var a := (i+.5)*TAU/14.
		return PIPE+Vector3(x,sin(a)*r,cos(a)*r)
	for i in range(14):
		form.quad("concrete",p.call(i,R+THICK,.5),p.call(i,R+THICK,-1.6),p.call(i+1,R+THICK,-1.6),p.call(i+1,R+THICK,.5))
		form.quad("concrete",p.call(i+1,R+THICK,.5),p.call(i+1,R,.5),p.call(i,R,.5),p.call(i,R+THICK,.5))
		form.quad("moss",p.call(i+1,R,.5),p.call(i+1,R,-1.2),p.call(i,R,-1.2),p.call(i,R,.5),false)
		form.quad("black",p.call(i+1,R,-1.2),PIPE+Vector3(-1.2,0,0),PIPE+Vector3(-1.2,0,0),p.call(i,R,-1.2),false)
	for i in range(6):
		var z := -.4+i*.16
		var tall := sqrt(maxf(R*R-z*z,.01))
		form.stick("iron",PIPE+Vector3(.42,-tall,z),PIPE+Vector3(.42,tall,z),.028,.028)
	form.box("iron",PIPE+Vector3(.4,-.04,-.5),PIPE+Vector3(.44,.0,.5))
	form.box("yellow",PIPE+Vector3(.44,-.12,-.05),PIPE+Vector3(.49,-.02,.05),false)
	# 관이 나온 비탈과, 관 밑에 고인 물자국
	hump(form,PIPE+Vector3(-1.1,-.7,.75),.9,1.5,"soil")
	hump(form,PIPE+Vector3(-1.1,-.7,-.8),.8,1.35,"soil")
	hump(form,PIPE+Vector3(-1.3,.35,0),1.,.75,"grass",false)
	form.slab("moss",Transform3D(Basis(Vector3.BACK,.02),on(PIPE.x+1.2,PIPE.z,.02)),Vector3(1.4,.02,.7),false)
	# 새 표지판
	var at := on(PIPE.x+.9,PIPE.z+1.15)
	form.box("iron",at+Vector3(-.03,-.2,-.03),at+Vector3(.03,1.5,.03))
	form.slab("white",Transform3D(Basis(Vector3.UP,.75),at+Vector3(.03,1.3,.0)),Vector3(.04,.5,.86),false)
	words("배수관 1호\\n출구  리조트 놀이방 밑\\n모리베 토건".c_unescape(),Transform3D(Basis(Vector3.UP,.75+PI*.5),at+Vector3(.05,1.31,-.02)),.075)

# --- 차례 ---

func prepare() -> void:
	digger = HareTaleMate.new(self,"staff")
	var side := (Vector3(8,0,-29)-pit)*Vector3(1,0,1)
	var by := pit+side.normalized()*1.7
	stages = [
		{"name":"trail","goal":"그날 묻은 데를 찾는다","why":"월요일이면 이 숲을 다 깎는다","at":on(20.6,-31.6,.05),"yaw":1.45},
		{"name":"dig","goal":"얼마나 깊은지 파 본다","why":"얕으면 월요일에 굴착기가 먼저 찾는다","at":on(by.x,by.z,.05),"yaw":atan2(side.x,side.z),"beacon":pit+Vector3.UP*.8},
		{"name":"down","goal":"풀이 누운 쪽으로 내려가 본다","why":"나 말고 누가 여기를 다닌다","at":on(-9.2,-31.,.05),"yaw":1.2,"beacon":on(-12.,-33.,1.),"ready":unearthed},
		{"name":"tree","goal":"나무 속을 살펴본다","why":"누가 여기서 지냈다","at":on(-17.,-33.,.05),"yaw":PI,"beacon":on(TREE.x,TREE.z-1.4,1.)},
		{"name":"house","goal":"아래쪽 묻힌 집에 들어가 본다","why":"그 남자가 밤마다 파던 집이다","at":on(-23.,-37.4,.05),"yaw":.5,"beacon":Vector3(-24.8,OUT+1.1,FRONT+.4)},
		{"name":"inside","goal":"집 안을 둘러본다","why":"그 남자가 밤마다 파던 집이다","at":Vector3(-24.7,FLOOR+.05,-42.2),"yaw":0.},
		{"name":"flee","goal":"다른 데로 나간다","why":"누가 위에서 창을 메운다","at":Vector3(-25.4,FLOOR-.2,-45.9),"yaw":.6,"ready":smother},
		{"name":"pipe","goal":"배수관을 살펴본다","why":"관이 비탈 밑으로 곧게 내려간다","at":on(-26.6,-38.4,.05),"yaw":1.5,"beacon":PIPE+Vector3(.6,.1,0),"ready":unplug},
		{"name":"back","goal":"차로 돌아간다","why":"관 속에서 아이가 웃었다","at":on(-26.2,-37.6,.05),"yaw":-1.2,"beacon":pit+Vector3.UP},
		{"name":"race","goal":"빨리 차로 돌아간다","why":"애가 없어졌다","at":on(by.x,by.z,.05),"yaw":atan2(-side.x,-side.z),"beacon":car.position+Vector3.UP,"ready":rang},
	]
	var hold := func(n: int) -> Callable: return func() -> bool: return stage==n
	thing(pit,"흙 걷어 내기",peel,1.75,func() -> bool: return stage<=1 and peeled==0)
	thing(pit,"기와와 판자 들어내기",uncover,1.75,func() -> bool: return stage<=1 and peeled==1)
	thing(pit,"안을 비춰 보기",peer,1.75,func() -> bool: return stage<=1 and peeled==2)
	var foot := Vector3(TREE.x,ground(TREE.x,TREE.z),TREE.z)
	thing(foot+Vector3(.55,1.05,.9),"벽의 지도 보기",read_map,1.9)
	thing(foot+Vector3(-.62,.35,.62),"쪽지 읽기",read_note,1.6)
	thing(foot+Vector3(.78,.2,-.05),"라디오 켜기",radio,1.5)
	thing(Vector3(-24.8,OUT+.9,FRONT+.1),"창으로 들어가기",climb_in,1.7,func() -> bool: return body.global_position.z>FRONT and stage<=5)
	thing(Vector3(-24.8,OUT+.9,FRONT-.3),"밖으로 나가기",climb_out,1.4,func() -> bool: return stage==4 and body.global_position.z<FRONT)
	var y := FLOOR
	thing(Vector3(-24.6,y+.4,-43.3),"밥상 보기",notice.bind("table","밥그릇이 네 개다. 하나는 작다."),1.5)
	thing(Vector3(-24.05,y+1.72,-44.7),"벽시계 보기",notice.bind("clock","두 시 십사 분에 멈췄다."),1.7)
	thing(Vector3(-26.1,y+1.05,-44.7),"기둥의 눈금 보기",notice.bind("post","치사 아홉 살… 거기서 끝이다."),1.5)
	thing(Vector3(-22.,y+.75,-43.3),"텔레비전 켜 보기",notice.bind("tv","켜질 리가 없지."),1.5)
	thing(Vector3(-26.3,y+.5,-47.7),"개수대 보기",notice.bind("sink","흙을 여기까지 퍼냈네. 저 굴도 그 남자가 팠나 보다."),1.6)
	thing(Vector3(-28.2,OUT+.6,FRONT+.1),"흙 밀어내기",push_out,1.7,func() -> bool: return stage==6).slack = 1.4
	thing(PIPE+Vector3(.5,.1,0),"관에 귀 대기",listen,1.9,hold.call(7))
	thing(PIPE+Vector3(.9,.9,1.15),"표지판 보기",notice.bind("sign","놀이방? 우리 애가 노는 데 밑이잖아."),2.)
	thing(car.position+Vector3.UP,"차에 타기",drive_off,3.,func() -> bool: return stage==9).slack = 2.2
	zone(on(-16,-28,-3.),on(9,-28,8.)+Vector3(0,0,8),reach.bind("dig"))
	zones[-1].space = AABB(pit-Vector3(4.,3.,4.),Vector3(8,6,8))
	zone(Vector3(-20.,-2.,-34.6),Vector3(-15.,6.,-29.),reach.bind("tree"))
	zone(Vector3(-30.,-5.,-40.4),Vector3(-21.6,4.,-35.),reach.bind("house"))
	zone(Vector3(-16,0,-20.6),Vector3(9,12,-18.),func() -> void: think("갓길에는 측량 차와 경비가 있다. 이쪽은 안 돼."))
	zone(Vector3(8,0,-33),Vector3(13,12,-27),func() -> void: think("산책로에서 이렇게 가까웠나."))

func dim() -> bool:
	var p := body.global_position if body else Vector3.ZERO
	return under_roof(p) or stage==1 and peeled>=2

func under_roof(p: Vector3) -> bool:
	return p.z<FRONT-.1 and p.x<-21.4

# --- 묻은 자리 ---

func peel() -> void:
	reach("dig")
	HareStoryBank.play(self,"dig_hand")
	var from := [1.]
	work(2.4,func(t: float) -> void:
		scrape(pit+Vector3.UP*(.16-.1*t),t)
		# 여덟 번에 나눠 걷힌다.
		var to := 1.-floorf(t*8.)/8.
		if to<from[0]:
			grave.loosen(to/from[0]*.9)
			from[0] = to
			HareStoryBank.play(self,"dig_hand",-2.),func() -> void:
		grave.loosen(0.)
		peeled = 1
		think("반 삽 깊이도 안 된다."),.9)

func uncover() -> void:
	HareStoryBank.play(self,"tile_lift")
	board = piece(pit+Vector3(0,-.4,0),func(into: HareRough) -> void:
		into.box("wood",Vector3(-.4,-.012,-.12),Vector3(.4,.012,.12),false)
		# 밑면에 길게 난 손톱자국. 안쪽에서 긁은 것이라 뒤집어야 보인다.
		for i in range(11):
			var x := -.3+i*.056+.02*sin(i*4.)
			into.slab("white" if i%3 else "red",Transform3D(Basis(Vector3.UP,.16*sin(i*2.7)),Vector3(x,-.0135,.012*sin(i*5.))),Vector3(.006,.003,.13+.05*sin(i*1.9)),false)
		for x: float in [-.21,-.1,.13]:
			into.box("red",Vector3(x,-.0145,-.08),Vector3(x+.022,-.0125,-.055),false))
	hush(board,true)
	var opened := [false]
	work(5.2,func(t: float) -> void:
		watch(pit if t<.3 else pit+Vector3.UP*.5)
		if t<.3:
			scrape(pit+Vector3.UP*.05,t*1.6)
		if t>.27 and not opened[0]:
			opened[0] = true
			grave.burst()
			lay_body()
			HareStoryBank.play(self,"tile_lift")
			HareStoryBank.play(self,"wood_crack",-4.)
			board.visible = true
		if t<=.3:
			return
		# 마지막 판자를 들고 뒤집어 본다.
		var eye := body.now
		var held := eye.origin-eye.basis.z*.62-eye.basis.y*.12
		var turn := smoothstep(.45,.62,t)
		var gone := smoothstep(.93,1.,t)
		board.global_transform = Transform3D(eye.basis*Basis(Vector3.RIGHT,lerpf(.5,PI*.5+.15+PI,turn)),(pit-Vector3.UP*.1).lerp(held,smoothstep(.3,.45,t))+Vector3.DOWN*gone*.7)
		body.figure.grasp = [held-eye.basis.x*.38,held+eye.basis.x*.38]
		if turn>.5 and not said.has("nails"):
			said.nails = true
			HareStoryAir.of(self).hush(.4),func() -> void:
		var side := (body.global_position-pit).cross(Vector3.UP).normalized()
		board.global_transform = Transform3D(Basis.from_euler(Vector3(PI,.7,0)),on(pit.x+side.x*1.1,pit.z+side.z*1.1,.06))
		peeled = 2
		think("손톱자국이다. 안쪽에서 긁었어."),.55)

# 판자 바로 밑까지 올라와 두 팔을 위로 뻗은 채 굳어 있다.
func lay_body() -> void:
	bundle.visible = true
	# 내가 선 쪽을 보고 앉아 고개를 젖히고 있다.
	var by := body.global_position-pit if body else Vector3.BACK
	var turn := Basis(Vector3.UP,atan2(by.x,by.z))*Basis(Vector3.RIGHT,-.16)
	var at := Transform3D(turn,pit+Vector3.DOWN*.34-turn*Vector3(0,1.62,0))
	bundle.fold(at,1.75,2.1)
	bundle.arms(at,-.95,.55,.2)
	var head: RigidBody3D = bundle.parts["head"]
	head.transform = at*bundle.about(bundle.where("neck_01"),-.6)*(bundle.rests["head"] as Transform3D)

func peer() -> void:
	work(5.,func(t: float) -> void:
		watch(pit+Vector3.DOWN*.8)
		# 구멍에 고개를 대고 손전등으로 비춘다.
		var by := (body.global_position-pit)*Vector3(1,0,1)
		body.bend = smoothstep(0.,.25,t)*smoothstep(1.,.88,t)
		body.peer_at = pit+Vector3.UP*.34+by.normalized()*.16
		body.peer = body.bend
		body.figure.visible = body.peer<=.45
		torch.light_energy = lerpf(3.6,1.5,body.peer)
		if t>.45 and not said.has("pose"):
			think("…이런 자세로 두지 않았어."),func() -> void:
		body.peer = 0.
		torch.light_energy = 3.6
		body.figure.visible = true
		HareStoryAir.of(self).back(5.)
		HareStoryBank.play(self,"wood_crack",-3.,on(-11.,-32.,1.))
		await get_tree().create_timer(1.2,false,true).timeout
		reach("down"))

func watch(p: Vector3) -> void:
	var by := p-body.now.origin
	body.look.x = lerp_angle(body.look.x,atan2(-by.x,-by.z),.06)
	body.facing = body.look.x
	body.look.y = lerpf(body.look.y,clampf(atan2(by.y,Vector2(by.x,by.z).length()),-1.35,.4),.06)

func unearthed() -> void:
	peeled = 3
	if not grave.broken:
		grave.loosen(0.)
		grave.burst()
		lay_body()

# --- 나무 속 ---

func read_map() -> void:
	reach("tree")
	tell.found("pipe_map","손으로 그린 배수관 지도","윗동네 수문 → 산속 → 아랫동네 → 바다\n\n· 관은 하나로 이어져 있다. 어른도 기어서 들어갈 굵기\n· 2년 전부터 윗입구에 쇠창살. 자물쇠는 모리베 토건\n· 아랫동네 출구는 이제 리조트 놀이방 밑이다\n\n(귀퉁이에 빨간 연필로)  그날 밤 수문은 잠겨 있었다. 당번이던 내가 안다.","note")
	think("…그 남자가 여기서 지냈구나.")
	reach("house")

func read_note() -> void:
	tell.found("chisa_note","치사에게","오늘은 부엌까지 팠어.\n네 밥그릇을 찾았다. 하나도 안 깨졌더라.\n이제 두 걸음만 더 가면 네 방이야.\n조금만 더 기다려.\n\n아빠가","note")

func radio() -> void:
	HareStoryBank.play(self,"crumbs",-6.)
	chirp([[190,.05],[0,.05],[240,.04],[0,.12],[170,.06]],-26.)
	say("…카사네 리조트 2호점은 월요일 심의에서 정해집니다. 다음은 날씨입니다.",4.6,"라디오")

# --- 둘째 집 ---

func climb_in() -> void:
	if body.climb_to(Vector3(-24.8,FLOOR+.05,-41.75),1.3):
		reach("inside")

func climb_out() -> void:
	body.climb_to(on(-24.8,FRONT+.85,.05),1.3)

func notice(what: String,text: String) -> void:
	looked[what] = true
	say(text)

func smother() -> void:
	buried = 1.
	scoops = 9
	fill.scale.y = 1.
	spill.scale = Vector3.ONE
	hush(fill,false)
	spill.visible = true
	digger.hide()

# 위에서 누가 흙을 퍼 넣는다. 삽질 한 번마다 창이 아래에서부터 메워진다.
func bury() -> void:
	reach("flee")
	hush(fill,false)
	spill.visible = true
	digger.stand(Vector3(-24.75,ground(-24.75,FRONT+.75),FRONT+.75),180.)
	HareStoryAir.of(self).hush(.3)
	var lines := {1:["여기도 누가 파 놨네.","벽 너머"],3:["메워. 월요일 전에 싹 메우래.","멀리서"],6:["안에 누구 없겠지?","벽 너머"],8:["있으면 뭐. 조용해지겠지.","멀리서"]}
	while scoops<9:
		scoops += 1
		HareStoryBank.play(self,"dig_in",-2.,Vector3(-24.4,OUT+.4,FRONT+.9))
		await get_tree().create_timer(.55,false,true).timeout
		if over or stage>6:
			return
		HareStoryBank.play(self,"soil_fall",3.,Vector3(-24.8,OUT+.8,FRONT-.3))
		var to := scoops/9.
		var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(fill,"scale:y",maxf(to,.02),.35)
		tween.tween_property(spill,"scale",Vector3(.6+to*.4,maxf(to,.02),.6+to*.4),.4)
		tween.tween_property(self,"buried",to,.35)
		if scoops==2:
			think("누가 위에 있다.")
		if lines.has(scoops):
			say(lines[scoops][0],2.2,lines[scoops][1])
		await get_tree().create_timer(1.05,false,true).timeout
		if over or stage>6:
			return
	digger.hide()

func push_out() -> void:
	HareStoryBank.play(self,"dig_hand")
	var from := plug.position
	work(1.8,func(t: float) -> void:
		scrape(Vector3(-28.2,OUT+.55,FRONT-.05),t)
		plug.position = from+Vector3(0,-1.7*smoothstep(.3,1.,t),.5*smoothstep(.2,1.,t))
		if t>.45 and not said.has("give"):
			said.give = true
			HareStoryBank.play(self,"soil_fall",3.),func() -> void:
		unplug()
		reach("pipe"),.1)

func unplug() -> void:
	hush(plug,true)
	digger.hide()
	hush(spade,false)

# --- 배수관 ---

func listen() -> void:
	hum = HareStoryBank.loop(self,"bed_pipe",PIPE)
	HareStoryAir.of(self).hush(.5)
	beacon = Vector3.INF
	var played := [false,false]
	work(7.2,func(t: float) -> void:
		watch(PIPE+Vector3(0,-.1,1.4))
		body.bend = .62*smoothstep(0.,.15,t)*smoothstep(1.,.9,t)
		body.figure.grasp = [PIPE+Vector3(.46,.12,.24),PIPE+Vector3(.46,-.1,-.2)]
		if t>.28 and not played[0]:
			played[0] = true
			HareStoryBank.play(self,"pipe_laugh",4.)
		if t>.68 and not played[1]:
			played[1] = true
			HareStoryBank.play(self,"pipe_papa",4.),func() -> void:
		HareStoryAir.of(self).back(4.)
		create_tween().tween_property(hum,"volume_db",-60.,3.)
		say("…우리 애 목소리 같은데.")
		reach("back"))

# --- 전화와 갈림길 ---

func rang() -> void:
	called = true
	ringing = true

func answer() -> void:
	if not card or over:
		return
	card.queue_free()
	card = null
	speaker.stop()
	body.busy = 60.
	for line: Array in [["여보, 어디야? 애가 없어졌어.","아내"],["놀이방에 있던 거 아니야?","나"],["있었는데 없어. 다 뒤졌어. 직원들은 기다리래.","아내"],["경찰은?","나"],["경찰도 안 불러 준대. 빨리 와.","아내"]]:
		say(line[0],0.,line[1])
		await tell.quiet()
		if over:
			return
	called = true
	body.busy = 0.
	reach("race")
	await get_tree().create_timer(1.,false,true).timeout
	if not over:
		think("…이걸 보면 아무도 못 덮는다.")

func drive_off() -> void:
	body.busy = 9.
	HareStoryBank.play(self,"trunk",2.)
	finish()

# 구멍에서 발목을 잡아 끌어낸다. 몇 걸음 끌면 그대로 데려가는 것이다.
func pull_out() -> void:
	var out := (body.global_position-pit)*Vector3(1,0,1)
	out = out.normalized() if out.length()>.1 else Vector3.BACK
	var from := {}
	for label: String in bundle.parts:
		from[label] = bundle.parts[label].transform
	var feet := on(pit.x+out.x*1.15,pit.z+out.z*1.15,.2)
	var lie := Transform3D(Basis((-out).cross(Vector3.UP).normalized(),-out,Vector3.UP),feet)
	HareStoryBank.play(self,"rub_leaves",4.)
	var start := body.global_position
	work(3.,func(t: float) -> void:
		watch(pit)
		bundle.fold(lie,.12,.1)
		bundle.arms(lie,-1.2,.3)
		var w := smoothstep(.12,.95,t)
		for label: String in bundle.parts:
			bundle.parts[label].transform = (from[label] as Transform3D).interpolate_with(bundle.parts[label].transform,w)
			bundle.parts[label].position.y += sin(w*PI)*.45
		var two := bundle.grips()
		body.figure.grasp = [two[0],two[1]]
		var goal := on(pit.x+out.x*1.75,pit.z+out.z*1.75,.03)
		body.global_position = start.lerp(goal,smoothstep(.2,.9,t))
		body.velocity = Vector3.ZERO,func() -> void:
		bundle.still(false)
		hauled_from = bundle.middle()
		goal = "차까지 끌고 간다"
		why = "이걸 보면 아무도 못 덮는다"
		body.haul.begin(bundle),.5)

# --- 매 순간 ---

func step(dt: float) -> void:
	var here := body.global_position
	digger.now += dt
	if digger.who.visible:
		digger.acting.pose(digger.now)
	indoors = move_toward(indoors,1. if under_roof(here) else 0.,dt*1.2)
	air.ambient_light_energy = lerpf(1.45,lerpf(.42,.14,buried),indoors)
	air.fog_density = lerpf(.012,.006,indoors)
	air.fog_light_color = Color(.60,.63,.62).lerp(Color(.05,.05,.05),indoors)
	sun.light_energy = lerpf(1.5,.0 if buried>.9 else .5,indoors)
	body.collision_mask = 1|16
	if clock>bird_next and indoors<.5 and not (stage==1 and peeled>=1):
		bird_next = clock+dice.randf_range(3.,8.)
		body.sound.play("res://assets/audio/animals/sparrow_%d.ogg"%(dice.randi()%12),.12,dice.randf_range(.85,1.1))
	if over:
		return
	if stage==5:
		inside_for += dt
		if (looked.size()>=2 and inside_for>7. or inside_for>26.) and body.busy<=0. and here.z<-42.3:
			bury()
	if stage==8 and not ringing and Vector2(here.x-pit.x,here.z-pit.z).length()<3.4:
		ringing = true
		beacon = Vector3.INF
		goal = "전화를 받는다"
		why = ""
		card = phone([[15,"전화"],[26,"아내"]])
	if card:
		guide.hint = "E  전화 받기"
		offer = answer
		ring_next -= dt
		if ring_next<=0.:
			ring_next = 2.2
			chirp([[880,.12],[1108,.12],[880,.12],[1108,.12],[0,.2],[880,.12],[1108,.12],[880,.12],[1108,.12]],-16.)
	var near := Vector2(here.x-pit.x,here.z-pit.z).length()
	if stage==9 and called and body.act==HareBody.Act.WALK and body.busy<=0.:
		if not hauled_from.is_finite() and near<1.9 and (-body.now.basis.z).dot((pit-body.now.origin).normalized())>.55:
			guide.hint = "E  발목 잡고 끌어내기"
			offer = pull_out
		elif hauled_from.is_finite() and here.distance_to((bundle.grips()[0]+bundle.grips()[1])*.5)<1.35:
			guide.hint = "E  발목 잡고 끌기"
			offer = func() -> void: body.haul.begin(bundle)
	if body.act==HareBody.Act.HAUL:
		guide.hint = "WASD  끌기    E  놓기"
	if hauled_from.is_finite() and bundle.middle().distance_to(hauled_from)>2.6:
		over = true
		goal = ""
		why = ""
		finished.emit("carry")

func mark(what: String) -> Vector3:
	match what:
		"구덩이": return pit
		"차": return car.position+Vector3.UP
		"발목": return (bundle.grips()[0]+bundle.grips()[1])*.5
	for one in things:
		if (one.text as String).contains(what):
			return one.at
	return super(what)

func room() -> AABB:
	return AABB(Vector3(-31,-6,-50),Vector3(60,30,36))
