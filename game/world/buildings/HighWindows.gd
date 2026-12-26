extends "res://world/buildings/Shop.gd"
## B2354. 해협 계단 위 도로에서 바로 보이는 2층 북서벽.
const DARK := "463933"
const BOARD := "785647"
const TRIM := "615045"
const METAL := "596360"
const ORIGIN := Vector3(118.94,25.55,-81.52)
const WEST := Vector3(-.74360,0,.66862)
const OUT := Vector3(-.66862,0,-.74360)
const AREA := Rect2(110.,-78.,4.,4.)
const OUTER := 1.36
const CENTER := (.12+OUTER)*.5
const START := 8.13
const RUN := .26
const RISE := .18
const FOOT := 4.40
const LANDING := START+4*RUN
const TOP := FOOT+5*RISE
const STEEL := "68728c"
const EDGE := "8f98ab"
# 발에 쓸려 칠이 희끗하게 닳은 참과 디딤판
const TREAD := "a4a9aa"
const SIDING := "aaa399"
const GROOVE := "4b4740"
const PANE := "15191c"
var pavement: Material

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"plaster":["bab6ac","d5c9b6","c0b7a5"],
	"painted":["504e4c","444443","413f3e","383936","514f4e","514e4b","e5e4dc","b9b8b0","3a3136","423c39","8e867d","736a60"],
	"stone":["93928b","8b8980"]}

static func floor_at(at: Vector2) -> float:
	var d := Vector3(at.x,0,at.y)-ORIGIN
	var x := d.dot(WEST)
	var z := d.dot(OUT)
	if x<7.5 or x>10.3 or z<.12 or z>OUTER:
		return -INF
	if x<START:
		return ORIGIN.y+FOOT+(x-START)*.10
	return ORIGIN.y+FOOT+RISE*mini(5,1+floori((x-START)/RUN))

static func point(x: float,y: float,z: float) -> Vector3:
	return ORIGIN+WEST*x+Vector3.UP*y+OUT*z

static func boundary() -> PackedVector3Array:
	return PackedVector3Array([point(START,FOOT,OUTER),point(LANDING,TOP,OUTER),
		point(10.3,TOP,OUTER),point(10.3,TOP,.12),point(LANDING,TOP,.12),
		point(START,FOOT,.12),point(7.5,FOOT,.12)])

var windows := preload("res://world/buildings/AlleyWindow.gd").new()

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="817e74":
		return pavement
	if tint in [STEEL,EDGE,TREAD]:
		# 바랜 회하늘빛 칠. 칠 밑의 잔 요철과 물때를 얹어 플라스틱처럼 고르게 보이지 않게 한다(N284 H090).
		var smith := preload("res://world/districts/east/GateStone.gd").new()
		var worn: ShaderMaterial = smith.grit_skin(.55,.30 if tint==TREAD else .14,.30,.9 if tint==TREAD else .5,"worn_cement",.55 if tint==TREAD else .28)
		smith.free()
		worn.set_shader_parameter("tint",{STEEL:Vector3(.47,.53,.575),EDGE:Vector3(.58,.64,.685),TREAD:Vector3(.76,.77,.75)}[tint])
		return worn
	if pavement is ShaderMaterial and tint==METAL:
		var painted := pavement.duplicate() as ShaderMaterial
		painted.set_shader_parameter("surface_type",4)
		painted.set_shader_parameter("paint",Color(tint))
		return painted
	if tint==SIDING:
		return HarePartGrain.of("painted_wood","8f897d")
	if tint in ["dedcd3","c9c6ba","8d8984"]:
		# 뿜칠한 벽과 처마 밑 판. 나뭇결이 보이지 않게 고운 시멘트 결만 옅게 준다.
		var maker := preload("res://world/districts/east/GateStone.gd").new()
		var coat: ShaderMaterial = maker.grit_skin(.8,.25,.22,.7,"worn_cement",.22)
		maker.free()
		coat.set_shader_parameter("tint",Vector3(.80,.77,.71) if tint!="8d8984" else Vector3(.72,.70,.68))
		return coat
	if tint in [BOARD,TRIM,DARK]:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D,concrete: Material) -> void:
	pavement = concrete
	transform = Transform3D(Basis(WEST,Vector3.UP,OUT),ORIGIN)
	timber = wood
	# 찻길과 붙는 구간만 판벽을 두르고 옹벽이 꺾이는 곳에서 마친다.
	piece(Vector3(5.13,3.98,.018),Vector3(10.26,1.54,.048),DARK)
	for i in 57:
		piece(Vector3(.09+i*.18,3.98,.05),Vector3(.174,1.54,.039),TRIM if i%7 in [1,4] else BOARD)
	piece(Vector3(5.13,4.75,.045),Vector3(10.27,.072,.114),DARK)
	piece(Vector3(5.13,4.793,.058),Vector3(10.29,.017,.135),METAL,Basis(Vector3.RIGHT,.15))
	for x: float in [.045,3.54,7.24,10.21]:
		piece(Vector3(x,4.52,.041),Vector3(.092,2.54,.071),TRIM)
	windows.wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	windows.panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	light(1.76,2.38,true)
	light(5.04,1.42,false)
	upper_entry()
	upper_bay()
	west_return()
	add_child(windows.finish())
	utility_wall()
	drain()
	flowers()
	finish_parts()
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 52.
		node.visibility_range_end_margin = 5.

# 참 바닥에 앉은 흙때와 가장자리, 용접 자리에서 번진 녹(N284 H090)
func deck_marks() -> void:
	var marks := HareMarks.new(2840)
	marks.name = "DeckMarks"
	add_child(marks)
	marks.transform = transform.affine_inverse()
	var dice := RandomNumberGenerator.new()
	dice.seed = 2840
	for i in 16:
		var at := Vector3(dice.randf_range(LANDING+.12,10.2),TOP-.003,dice.randf_range(.22,OUTER-.10))
		marks.put("lichen" if i%2 else "stain",transform*at,Vector3.UP,Vector2.ONE*dice.randf_range(.22,.52),dice.randf_range(.35,.7),dice.randf()*TAU,Color("4a4038"))
	for i in 12:
		# 칠이 들떠 녹이 비친 자리는 난간 밑과 앞 가장자리에 몰려 있다.
		var at := Vector3(dice.randf_range(LANDING+.06,10.24),TOP-.002,OUTER-dice.randf_range(.05,.16)) if i%3 else Vector3(10.24-dice.randf()*.08,TOP-.002,dice.randf_range(.2,OUTER-.1))
		marks.put("lichen",transform*at,Vector3.UP,Vector2.ONE*dice.randf_range(.08,.20),1.,dice.randf()*TAU,Color("5e3521"))
	for i in 11:
		marks.put("rust",transform*Vector3(dice.randf_range(LANDING+.1,10.2),TOP-dice.randf_range(.02,.06),OUTER-.018),OUT,Vector2(dice.randf_range(.06,.16),dice.randf_range(.08,.16)),dice.randf_range(.4,.9))
	for i in 7:
		marks.put("rust",transform*Vector3(10.302,TOP-dice.randf_range(.02,.06),dice.randf_range(.2,OUTER-.1)),WEST,Vector2(dice.randf_range(.06,.18),dice.randf_range(.08,.16)),dice.randf_range(.5,1.))
	marks.finish()

# N289. 아랫집 지붕과 윗길 사이 철제 계단. 길에서 오른쪽으로 돌아 진입한다.
func upper_entry() -> void:
	var mid := (LANDING+10.3)*.5
	piece(Vector3(mid,TOP-.07,CENTER),Vector3(10.3-LANDING,.14,OUTER-.06),STEEL)
	piece(Vector3(mid,TOP+.001,CENTER),Vector3(10.27-LANDING,.004,OUTER-.09),TREAD)
	# 참 둘레의 ㄷ자 강재. 위아래 날개가 바깥으로 나온다.
	for y: float in [TOP-.006,TOP-.205]:
		piece(Vector3(mid,y,OUTER+.002),Vector3(10.36-LANDING,.014,.07),EDGE if y>TOP-.1 else STEEL)
		piece(Vector3(10.318,y,CENTER),Vector3(.07,.014,OUTER-.06),EDGE if y>TOP-.1 else STEEL)
	piece(Vector3(mid,TOP-.105,OUTER-.028),Vector3(10.33-LANDING,.20,.016),STEEL)
	piece(Vector3(10.292,TOP-.105,CENTER),Vector3(.016,.20,OUTER-.06),STEEL)
	# 물이 고이는 아래 날개와 참 가장자리에 벗겨진 칠과 녹
	var dice := RandomNumberGenerator.new()
	dice.seed = 284
	for i in 34:
		var low := i%3>0
		var wide := dice.randf_range(.02,.11)
		piece(Vector3(dice.randf_range(LANDING+.06,10.26),TOP-(.187 if low else .012)+dice.randf_range(-.006,.014),OUTER-.019),Vector3(wide,dice.randf_range(.008,.03),.003),["5b3b2c","6d4a35","48332a"][i%3])
	deck_marks()
	# 계단 발치의 노란 말뚝과 문 옆 우편함(N284 H045·H090)
	piece(Vector3(START-.10,FOOT+.30,OUTER+.07),Vector3(.036,.66,.036),"b8932c")
	HareStreetProps.attach(self,[["mailbox",HareStreetProps.spot(Vector3(mid-.70,TOP+.925,.16),Vector3(.75,.64,.75)),"b4b8bd"]])
	for x: float in [LANDING+.04,10.25]:
		piece(Vector3(x,4.71,OUTER-.05),Vector3(.064,1.16,.064),STEEL)
		span(Vector3(x,4.48,.14),Vector3(x,TOP-.1,OUTER-.1),.06,.06,METAL)
	for i in 4:
		var x := START+RUN*i
		var y := FOOT+RISE*(i+1)
		piece(Vector3(x+RUN*.5,y-.024,CENTER),Vector3(RUN+.012,.048,OUTER-.138),TREAD)
		piece(Vector3(x+.026,y,CENTER),Vector3(.05,.007,OUTER-.146),EDGE)
	for z: float in [.12,OUTER]:
		span(Vector3(START,FOOT+.04,z),Vector3(LANDING,TOP-.14,z),.052,.166,STEEL)
		for i in [0,2,4]:
			piece(Vector3(START+.04+RUN*i,FOOT+.52+RISE*i,z),Vector3(.039,1.01,.039),STEEL)
		# 디딤마다 가는 살을 하나씩 세운다.
		for i in 8:
			var x := START+.10+i*.13
			var y := FOOT+RISE*(x-START)/RUN
			piece(Vector3(x,y+.55,z),Vector3(.017,.92,.017),STEEL)
		for h: float in [.10,1.02]:
			span(Vector3(START+.04,FOOT+h,z),Vector3(LANDING+.04,TOP+h-RISE,z),.039,.04,EDGE)
	for h: float in [TOP+.085,TOP+.84]:
		piece(Vector3(mid,h,OUTER),Vector3(1.14,.045,.045),STEEL)
		piece(Vector3(10.28,h,CENTER),Vector3(.045,.045,OUTER-.09),STEEL)
	for i in 9:
		piece(Vector3(10.28-.117*i,TOP+.42,OUTER),Vector3(.018,.86,.018),STEEL)
		piece(Vector3(10.28,TOP+.42,.14+(OUTER-.24)*i/8.),Vector3(.018,.86,.018),STEEL)
	# N284. 미장 현관 안에서 세로 무늬창과 문 위 채광창을 따로 낸다.
	piece(Vector3(9.22,TOP+1.33,.079),Vector3(2.28,2.66,.078),"dedcd3")
	var door := mid+.077
	piece(Vector3(door,TOP+1.04,.165),Vector3(.81,2.1,.077),METAL)
	piece(Vector3(door,TOP+1.025,.211),Vector3(.746,2.01,.036),"e5e4dc")
	for i in 7:
		piece(Vector3(door+.034,TOP+.46+i*.213,.235),Vector3(.53,.138,.014),"b9b8b0")
		piece(Vector3(door+.034,TOP+.46+i*.213,.239),Vector3(.50,.108,.014),PANE)
	piece(Vector3(door-.31,TOP+.98,.289),Vector3(.026,.31,.028),METAL)
	for y: float in [.84,1.12]:
		piece(Vector3(door-.31,TOP+y,.253),Vector3(.043,.041,.092),EDGE)
	piece(Vector3(door,TOP+.21,.246),Vector3(.345,.075,.044),METAL)
	piece(Vector3(door,TOP+.213,.27),Vector3(.289,.023,.008),DARK)
	piece(Vector3(door,TOP+.26,.272),Vector3(.366,.021,.093),EDGE,Basis(Vector3.RIGHT,.18))
	piece(Vector3(door,TOP+2.234,.175),Vector3(.812,.31,.084),METAL)
	piece(Vector3(door,TOP+2.234,.214),Vector3(.745,.232,.014),PANE)
	var side_light := door-.56
	piece(Vector3(side_light,TOP+1.19,.175),Vector3(.214,1.82,.084),METAL)
	piece(Vector3(side_light,TOP+1.19,.214),Vector3(.167,1.75,.014),PANE)
	# 베이지색 잔살이 촘촘히 맞물리고 틈만 검게 보이는 격자
	for x: float in [-.076,-.026,.026,.076]:
		piece(Vector3(side_light+x,TOP+1.19,.232),Vector3(.012,1.74,.018),"b3a98f")
	for i in 40:
		var y := TOP+.345+i*.0433
		for k in 3:
			var x := side_light+(k-1)*.051
			piece(Vector3(x+(.009 if (i+k)%2 else -.009),y,.236),Vector3(.036,.020,.016),"bdb399" if (i+k)%3 else "a89d83")
	for i in 4:
		for z: float in [.206,OUTER-.086]:
			piece(Vector3(START+.023+i*RUN,FOOT+.006+RISE*(i+1),z),Vector3(.016,.008,.019),METAL)
	# 얇은 가로 외장재와 처마 그늘 속 물끊기.
	for i in range(-1,19):
		var y := 4.94+i*.184
		piece(Vector3(9.99,y,.018),Vector3(5.36,.184,.047),SIDING,Basis(Vector3.RIGHT,-.10))
		piece(Vector3(9.99,y-.094,.036),Vector3(5.36,.011,.030),GROOVE)
	# 계단 옆 미닫이창은 배관 위에 두고 창턱에 물끊기를 낸다.
	piece(Vector3(11.83,6.61,.065),Vector3(.72,.82,.081),DARK)
	for i in 2:
		var x := 11.66+.34*i
		windows.panel(x,6.61,.114+i*.019,.304,.742,i*.39,4)
		piece(Vector3(x-.161,6.61,.107+i*.019),Vector3(.028,.787,.046),DARK)
	piece(Vector3(11.83,6.185,.095),Vector3(.78,.04,.137),METAL,Basis(Vector3.RIGHT,.1))
	piece(Vector3(6.38,8.28,.04),Vector3(12.72,.117,.104),TRIM)
	# 현관 위 처마는 사진처럼 얕게 내고 평판으로 막는다.
	# 창문 아래 돌출부는 얕은 판벽으로 감싸 파이프가 벽을 뚫지 않게 한다.
	piece(Vector3(7.55,6.37,.166),Vector3(.98,3.73,.29),"c9c6ba")
	for j in 20:
		piece(Vector3(7.55,4.94+j*.17,.331),Vector3(.99,.168,.041),SIDING,Basis(Vector3.RIGHT,-.10))
		piece(Vector3(7.55,4.94+j*.17-.086,.347),Vector3(.99,.010,.028),GROOVE)
	for x: float in [7.02,8.065]:
		piece(Vector3(x,6.715,.18),Vector3(.09,2.86,.34),"c9c6ba")
	var overhang := Basis(Vector3.RIGHT,.115)
	piece(Vector3(10.79,7.92,.59),Vector3(8.16,.086,1.23),"8d8984",overhang)
	piece(Vector3(10.79,7.84,1.2),Vector3(8.22,.085,.074),"423c39")
	# 기와 끝을 가리는 짙은 물받이(N284 H090, N289 H045)
	piece(Vector3(10.79,7.895,1.252),Vector3(8.24,.135,.060),"3a3136")
	for i in 34:
		piece(Vector3(6.8+i*.243,7.985,.59),Vector3(.246,.042,1.24),"504e4c",overhang)
		piece(Vector3(6.8+i*.243,8.024,.59),Vector3(.066,.047,1.25),"413f3e",overhang)
	# 회벽에 단 검은 벽등. 받침에서 팔이 나와 네모난 갓을 받친다.
	var lamp := Vector3(mid-1.02,TOP+1.86,.118)
	piece(lamp+Vector3(0,-.02,.012),Vector3(.075,.20,.024),"1d1b1a")
	piece(lamp+Vector3(0,-.10,.075),Vector3(.022,.022,.13),"1d1b1a")
	piece(lamp+Vector3(0,-.075,.13),Vector3(.075,.03,.075),"1d1b1a")
	piece(lamp+Vector3(0,.0,.13),Vector3(.085,.125,.085),"8d8468")
	for x: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			piece(lamp+Vector3(x*.046,.0,.13+z*.046),Vector3(.013,.14,.013),"1d1b1a")
	for i in 4:
		piece(lamp+Vector3(0,.072+i*.021,.13),Vector3(1,0,1)*(.140-i*.032)+Vector3(0,.022,0),"1d1b1a")

func light(x: float,w: float,screen: bool) -> void:
	var y := 5.212
	piece(Vector3(x,y,.032),Vector3(w+.106,.733,.079),DARK)
	windows.panel(x,y,.074,w,.63,x*.1,4)
	for side: float in [-1.,1.]:
		var z := .09+side*.008
		for edge: float in [-1.,1.]:
			windows.bar(x+side*w*.25,y+edge*.30,z,w*.5,.032,.026,"938c7d")
			windows.bar(x+side*(w*.25+edge*(w*.25-.014)),y,z,.028,.59,.024,"81786b")
	piece(Vector3(x,4.866,.087),Vector3(w+.18,.057,.186),TRIM)
	piece(Vector3(x,5.61,.137),Vector3(w+.28,.032,.294),METAL,Basis(Vector3.RIGHT,.19))
	piece(Vector3(x,5.562,.278),Vector3(w+.29,.048,.023),METAL)
	if screen:
		# 두 장을 서로 다른 높이로 걷어 올린다.
		for side: float in [-1.,1.]:
			var at := x+side*w*.25
			var drop := .68 if side<0 else .435
			windows.panel(at,5.53-drop*.5,.184,w*.5-.022,drop,.45,2)
			for top: float in [5.53,5.53-drop]:
				windows.bar(at,top,.184,w*.5-.01,.033,.042,"946339")
			for offset: float in [-.47,-.16,.16,.47]:
				windows.bar(at+offset,5.555-drop*.5,.19,.009,drop+.07,.01,"65442c")
	else:
		for h: float in [5.,5.426]:
			piece(Vector3(x,h,.138),Vector3(w+.08,.032,.083),DARK)
		var count := ceili(w/.108)
		for i in count+1:
			piece(Vector3(x+w*(float(i)/count-.5),y,.18),Vector3(.024,.661,.033),TRIM)

# 낮은 담 너머로 보이는 서쪽 끝. N284의 환기구와 작은 계량기, 노출 배관.
func utility_wall() -> void:
	for x: float in [10.74,11.83,12.45]:
		piece(Vector3(x,4.22,.028),Vector3(.41,.69,.085),METAL)
		piece(Vector3(x,4.22,.076),Vector3(.352,.632,.021),"283539")
		piece(Vector3(x,4.856,.057),Vector3(.275,.218,.101),TRIM)
		for i in 5:
			piece(Vector3(x,4.78+i*.039,.132),Vector3(.292,.018,.086),"98775b",Basis(Vector3.RIGHT,.32))
	var tubes := {}
	for x: float in [11.39,11.51]:
		tube(tubes,Vector3(x,3.766,.087),.014,1.05,METAL)
		for h: float in [3.56,4.09]:
			piece(Vector3(x,h,.046),Vector3(.048,.031,.114),METAL)
	HareStreetProps.attach(self,[["meter_square",HareStreetProps.spot(Vector3(11.45,4.23,.03),Vector3(1.,.75,1.)),"a2a7a0"]])
	tube(tubes,Vector3(11.04,4.015,.131),.056,2.07,METAL)
	for h: float in [3.57,4.81]:
		tube(tubes,Vector3(11.04,h,.131),.063,.044,"929790")
		piece(Vector3(11.04,h,.066),Vector3(.036,.04,.131),METAL)
	tube(tubes,Vector3(11.04,5.057,.131),.098,.035,"929790")
	finish_tubes(tubes,10)

func drain() -> void:
	# 물받이에서 판벽 물끊기 바깥으로 빼고 배수 덮개에 묻는다.
	var tubes := {}
	var x := .241
	tube(tubes,Vector3(x,7.505,.138),.077,.105,METAL)
	tube(tubes,Vector3(x,5.5,.19),.042,3.81,METAL)
	tube(tubes,Vector3(x,7.442,.164),.042,.121,METAL,0.,-.55)
	for h: float in [3.81,4.93,6.14,7.31]:
		tube(tubes,Vector3(x,h,.19),.049,.036,"85877d")
		piece(Vector3(x,h,.091),Vector3(.114,.041,.183),METAL)
	finish_tubes(tubes)
	# 도로의 종단 경사를 따라 콘크리트 덮개와 철제 격자를 잇는다.
	var levels := [3.66,3.72,3.81,3.89,3.99,4.10,4.19,4.28,4.38,4.48,4.57,4.59]
	for i in 11:
		var length := 1. if i<10 else .26
		var rise: float = levels[i+1]-levels[i]
		var axes := Basis(Vector3.BACK,atan2(rise,length))
		var mid := Vector3(i+length*.5,(levels[i]+levels[i+1])*.5,.256)
		var width := Vector2(length,rise).length()
		piece(mid-Vector3.UP*.047,Vector3(width,.11,.302),"383936",axes)
		# 2층 벽과 아스팔트 사이에 흙이 비치지 않게 덮개 옆을 메운다.
		var apron := .5
		piece(mid+Vector3.BACK*(.148+apron*.5)-Vector3.UP*.029,Vector3(width+.004,.106,apron),"817e74",axes)
		var slots := 1 if i==10 else 2
		var step := width/slots
		for j in slots:
			var base := mid+axes.x*(step*(j+.5)-width*.5)
			if j==1 and i in [2,8]:
				for side: float in [-1.,1.]:
					piece(base+Vector3.BACK*.133*side,Vector3(step-.008,.05,.034),METAL,axes)
				for k in 13:
					piece(base+axes.x*(k-6)*step/13.,Vector3(.014,.05,.24),METAL,axes)
			else:
				piece(base,Vector3(step-.007,.049,.301),"8b8980" if i%3 else "93928b",axes)
				if i<10 and i+j>0:
					piece(base+axes.x*.167+axes.y*.025,Vector3(.037,.002,.096),"383936",axes)

func flowers() -> void:
	var pot := HareBorder.new().build(true)
	for site: Vector3 in [Vector3(.69,3.708,.73),Vector3(1.13,3.747,.91),Vector3(1.51,3.778,.59)]:
		var node := MeshInstance3D.new()
		node.mesh = pot
		node.position = Vector3(site.x,site.y,.266)
		node.rotation.y = site.x*5.
		node.scale = Vector3.ONE*site.z
		add_child(node)

# N284. 철제 계단 너머 이웃집은 윗층이 골목 쪽으로 내민다.
func upper_bay() -> void:
	var face := 6.6
	# 긴 기와 처마를 가로지르는 부분은 이웃집 윗벽 안에서 닫는다.
	piece(Vector3(5.05,7.31,.87),Vector3(3.1,1.64,.4),"d5c9b6")
	piece(Vector3(5.05,6.46,.86),Vector3(3.17,.084,.48),"928576")
	piece(Vector3(5.05,4.32,.728),Vector3(3.1,.32,.062),"88857b")
	for x: float in [3.66,4.61,5.48,6.41]:
		piece(Vector3(x,5.47,.716),Vector3(.021,1.94,.019),"b8b1a4")
	piece(Vector3(5.05,5.91,.355),Vector3(3.1,4.56,.71),"d5c9b6")
	piece(Vector3(5.05,8.21,.56),Vector3(3.45,.145,1.4),"514e4b")
	piece(Vector3(5.05,8.13,1.24),Vector3(3.52,.105,.105),METAL)
	piece(Vector3(face+.024,6.11,.58),Vector3(.056,3.64,.047),"beb29d")
	for z: float in [.07,.68]:
		piece(Vector3(face+.041,6.12,z),Vector3(.067,3.93,.072),"8e867d")
	piece(Vector3(face+.26,5.11,.42),Vector3(.53,.06,1.04),"736a60")
	piece(Vector3(face+.189,5.43,.42),Vector3(.33,.58,.86),"c0b7a5")
	for i in 11:
		piece(Vector3(face+.361,5.43,.10+i*.051),Vector3(.016,.433,.023),"686463")
	for y: float in [5.37,5.52]:
		piece(Vector3(face+.37,y,.353),Vector3(.019,.014,.59),"aca398")
	var pipes := {}
	tube(pipes,Vector3(face+.088,6.34,.656),.042,3.57,"958e86")
	finish_tubes(pipes)

# 남서 끝에서 좁아지는 집터를 따라 판벽을 접는다. 가려진 뒤쪽 깊이는 추정.
func west_return() -> void:
	var x0 := 11.13
	var axis := Vector3(3.21,0,1.42).normalized()
	var side := axis.cross(Vector3.UP)
	var frame := Basis(axis,Vector3.UP,side)
	var start := Vector3(x0,0,.125)
	var length := 3.51
	var mid := start+axis*length*.5
	var end := start+axis*length
	piece(mid+Vector3.UP*3.87-side*.95,Vector3(length,8.22,1.86),"bab6ac",frame)
	for i in 33:
		piece(mid+Vector3.UP*(2.15+.181*i),Vector3(length,.181,.051),SIDING,frame*Basis(Vector3.RIGHT,-.10))
		piece(mid+Vector3.UP*(2.15+.181*i-.092)+side*.018,Vector3(length,.011,.030),GROOVE,frame)
	var pitch := frame*Basis(Vector3.RIGHT,.23)
	piece(mid-side*.92+Vector3.UP*8.286,Vector3(length+.33,.112,2.57),"444443",pitch)
	piece(mid+side*.326+Vector3.UP*7.986,Vector3(length+.37,.11,.099),TRIM,frame)
	for i in 25:
		piece(start+axis*(i*.152-.069)-side*.92+Vector3.UP*8.348,Vector3(.047,.034,2.56),"514f4e",pitch)
	var window := start+axis*1.89+Vector3.UP*6.73
	piece(window+side*.06,Vector3(.88,.925,.081),DARK,frame)
	for i in [-1,1]:
		piece(window+side*.112+axis*(.203*i),Vector3(.369,.825,.026),"394449",frame)
	piece(window+side*.145-Vector3.UP*.484,Vector3(1.,.051,.19),METAL,frame)
	var pipes := {}
	for x: float in [.13,2.18,3.39]:
		var pipe := start+axis*x+side*.087
		tube(pipes,pipe+Vector3.UP*4.34,.039,3.01,METAL)
		span(pipe+Vector3.UP*5.84,pipe+Vector3.UP*5.91-side*.095,.076,.076,METAL)
		for y: float in [3.44,5.45]:
			tube(pipes,pipe+Vector3.UP*y,.05,.041,EDGE)
	for x: float in [.44,1.62,2.81]:
		var p := start+axis*x+side*.07
		piece(p+Vector3.UP*3.67,Vector3(.49,.72,.097),"3e4041",frame)
		piece(p+Vector3.UP*4.34,Vector3(.32,.18,.134),TRIM,frame)
	tube(pipes,end+Vector3.UP*4.93+side*.067,.056,5.06,TRIM)
	finish_tubes(pipes)
