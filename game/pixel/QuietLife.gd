extends "res://pixel/homes/Lane.gd"
# 한적한 자리(Quiet.gd)를 채우는 것: 할머니, 부부, 고등학생 딸이 사는 집의 장마 갠 저녁.
# 툇마루에서 콩 까는 할머니와 수박 먹는 딸, 빨래 걷는 어머니, 텃밭에 물 주는 아버지, 부엌에서 새는 김, 그 너머로 겹겹이 선 집과 숲.
const F := 18.02
var dice := RandomNumberGenerator.new()
var quiet: RefCounted
var midway: GDScript = load("res://pixel/Midway1.gd")
var village: RefCounted
var through: Array = []    # --quiet-souls=x,가로,빠르기/… : 긴 영상에서 끝에 닿아도 되돌리지 않고 한 번만 지나간다
var souls: Array = []      # [사람, 처음 x, 길을 가로지르는 자리, 빠르기, 도는 길이]
var stay: Array = []
var smoke: Array = []
var works: RefCounted      # 배수로, 전봇대, 사당(QuietYard.gd)
var yard: RefCounted       # 가정집 마당(QuietHome.gd)
var plot: RefCounted       # 의원 동쪽의 텃밭(QuietPlot.gd)
var shop: RefCounted       # 학교 앞 구멍가게와 교문 길(QuietSchool.gd)
var dye: RefCounted        # 서쪽 끝의 염색집(QuietDye.gd)
var bath: RefCounted       # 옆집 목욕탕(QuietBath.gd)
var tofu: RefCounted       # 그 옆 두부 가게(QuietTofu.gd)
var vents: Array = []      # 김이 더 나는 자리(steam 의 줄과 같은 꼴)
var white: RefCounted
var camphor: RefCounted
var bank: RefCounted
var later: Array = []      # 목욕탕의 사람: [동작, 자리, 보는 쪽]
var puffs: Array = []
var node: Node3D

func build(quiet_in: RefCounted) -> void:
	quiet = quiet_in
	village = quiet.town.village
	dice.seed = 77
	start(village,Vector3(-91.03,0.,-74.25),.2)
	node = Node3D.new()
	node.name = "quiet_life"
	town.street.add_child(node)
	var was_: Array = [town.stage,town.bins]
	town.stage = node
	town.bins = {}
	yard = load("res://pixel/QuietHome.gd").new()
	yard.build(self)
	alley()
	roofs()
	hillside()
	works = load("res://pixel/QuietYard.gd").new()
	works.build(self)
	bath = load("res://pixel/QuietBath.gd").new()
	bath.build(self)
	tofu = load("res://pixel/QuietTofu.gd").new()
	tofu.build(self)
	load("res://pixel/QuietClinic.gd").new().build(self)      # 네거리 모퉁이의 의원
	load("res://pixel/QuietKoshi.gd").new().build(self)       # 골목의 나무 격자문 집
	load("res://pixel/QuietRow.gd").new().build(self)         # 골목 양옆의 살림집
	load("res://pixel/QuietVacant.gd").new().build(self)      # 가정집 서쪽의 빈집
	load("res://pixel/QuietBoat.gd").new().build(self)        # 그 서쪽, 은퇴한 배 목수네
	load("res://pixel/QuietRadio.gd").new().build(self)      # 길 아래쪽의 라디오집
	load("res://pixel/QuietPrint.gd").new().build(self)      # 그 서쪽의 판화 작업실
	dye = load("res://pixel/QuietDye.gd").new()
	dye.build(self)      # 길이 꺾이는 서쪽 끝의 염색집
	plot = load("res://pixel/QuietPlot.gd").new()
	plot.build(self)      # 의원 동쪽의 텃밭과 앞길
	shop = load("res://pixel/QuietSchool.gd").new()
	shop.build(self)      # 학교 앞 구멍가게
	load("res://pixel/QuietPath.gd").new().build(self)      # 그 앞을 지나 교문까지 오르는 길
	white = load("res://pixel/QuietWhite.gd").new()
	white.build(self)      # 텃밭 길 끝의 흰 이층집과 그 앞길
	camphor = load("res://pixel/QuietCamphor.gd").new()
	camphor.build(self)      # 큰 계단 옆의 녹나무 쉼터
	bank = load("res://pixel/QuietBank.gd").new()
	bank.build(self)      # 학교 밑의 긴 축대
	load("res://pixel/QuietBridge.gd").new().build(self)      # 시장에서 건너오는 육교 가운데의 쉼터
	load("res://pixel/QuietDown.gd").new().build(self)      # 시장 쪽 계단 어귀
	load("res://pixel/QuietUnder.gd").new().build(self)      # 그 밑의 보도와 자전거 대는 곳
	load("res://pixel/QuietTruck.gd").new().build(self)      # 상점가 입구 앞의 라멘 트럭
	load("res://pixel/QuietGate.gd").new().build(self)      # 육교를 건너면 나오는 돌마당
	load("res://pixel/QuietPark.gd").new().build(self)      # 그 아래 비탈 사람들의 주차장
	load("res://pixel/QuietCycle.gd").new().build(self)      # 주차장 서쪽의 자전거 맡기는 집
	load("res://pixel/QuietBread.gd").new().build(self)      # 둥근 화덕 모양의 빵집
	load("res://pixel/QuietSoroban.gd").new().build(self)      # 그 옆 모퉁이의 주산 교실
	load("res://pixel/QuietSeat.gd").new().build(self)      # 벽돌집 앞의 전철 보는 자리
	load("res://pixel/QuietSpring.gd").new().build(self)      # 계단 골목 어귀의 샘물과 돌부처
	load("res://pixel/QuietCorner.gd").new().build(self)      # 두부 가게 동쪽의 네거리
	town.pack()
	town.stage = was_[0]
	town.bins = was_[1]
	for part in node.find_children("*","MeshInstance3D",true,false): part.material_override = village.airy(part.material_override)
	folk()
	steam()

func spot(x: float,t: float) -> Vector3: return Vector3(x,midway.road(x),lerpf(midway.sea(x),midway.hill(x)+.3,t))
func front(x: float) -> float: return -74.25-(x+91.03)*tan(.2)      # 집 앞벽의 z

# 양쪽에서 보이는 천 한 장
func cloth(title: String,o: Vector3,x: Vector3,down: Vector3,size_in: Vector2) -> void:
	var t := [Vector2(0,0),Vector2(size_in.x,0),size_in,Vector2(0,size_in.y)]
	var q := [o,o+x*size_in.x,o+x*size_in.x+down*size_in.y,o+down*size_in.y]
	kit.quad(title,q,t)
	kit.quad(title,[q[1],q[0],q[3],q[2]],[t[1],t[0],t[3],t[2]])

func pots(o: Vector3,wide: float,n: int,big := 1.) -> void:
	for i in n:
		var title: String = ["plant0","plant1","plant2","qt_fern","qt_grass0","bw_bush0","bw_bush1"][dice.randi()%7]
		var q := o+Vector3((float(i)/maxi(n-1,1)-.5)*wide+dice.randfn()*.04,0.,dice.randf()*.12)
		if not title.begins_with("plant"): kit.turn(["ot_pot_clay","ot_pot_glaze","ot_pot_conc"][dice.randi()%3],q,[[.20,.0],[.20,.14],[.17,.14],[.0,.10]],8)
		var node: MeshInstance3D = town.loose(title,q+Vector3.UP*(.14 if not title.begins_with("plant") else 0.))
		node.scale = Vector3.ONE*dice.randf_range(.75,1.1)*big*(.42 if title.begins_with("bw") else 1.)

func bike(title: String,o: Vector3,way: float) -> void:
	var b: MeshInstance3D = town.loose(title,o,false)
	b.rotation.y = way
	var back: MeshInstance3D = town.loose(title,o-Vector3(0,0,.01),false)
	back.rotation.y = way+PI
	back.scale.x = -1.

func alley() -> void:
	# 이웃집 담 밑과 난간 곁의 화분 몇 개, 소화기 상자. 길에는 이만큼만 둔다
	for g: Array in [[-104.8,1.6,4],[-73.0,.9,3]]: pots(Vector3(g[0],midway.road(g[0])+(.15 if g[0]<-100. else -.02),midway.hill(g[0])+.52),g[1],g[2])
	# 전봇대 옆의 것은 길보다 떠 보여서 낮은 널 받침에 올렸다
	kit.stand(Vector3(-104.8,midway.road(-104.8),midway.hill(-104.8)+.58),atan2(midway.hill(-104.)-midway.hill(-105.6),-1.6)+PI)
	for d: float in [-.30,-.175,-.05,.075,.20]: kit.box("wb_pine",-1.06,1.06,.115,.15,d,d+.105)
	for u: float in [-.92,-.03,.86]: kit.box("cf_beam",u,u+.07,-.08,.115,-.29,.29)
	pots(Vector3(-110.4,20.84,midway.hill(-110.4)-.24),1.6,4)
	var kept: Dictionary = town.bins      # 배 목수의 일터와 빈집 담 위의 것은 치웠다. 주사위는 그대로 굴려 다른 것이 바뀌지 않는다
	var many := node.get_child_count()
	town.bins = {}
	pots(Vector3(-103.4,20.84,midway.hill(-103.4)-.24),1.2,3)
	pots(Vector3(-95.9,19.62,midway.hill(-95.9)-.24),1.6,4)
	town.bins = kept
	for i in range(node.get_child_count()-1,many-1,-1):
		var gone: Node = node.get_child(i)
		town.boards.erase(gone)
		node.remove_child(gone)
		gone.free()
	kit.stand(Vector3(-93.0,midway.road(-93.0),midway.hill(-93.0)+.42),0.)
	kit.box("cf_red",-.16,.16,.42,1.02,-.24,-.04)
	kit.box("cf_white",-.12,.12,.62,.80,-.245,-.24)
	kit.box("cf_iron",-.03,.03,-.05,.42,-.16,-.10)
	kit.stand(Vector3(-91.03,0.,-74.25),.2)

func roofs() -> void:
	# 목욕탕 지붕 위의 빨래 널대. 해를 등지고 검은 그림자로 선다
	kit.stand(Vector3(-84.2,15.9,-61.2),0.)
	for u: float in [0.,1.9,3.8]:
		for d: float in [0.,1.8]: kit.beam("cf_beam",kit.p(u,-.6,d),kit.p(u,2.2 if d>0. else 1.9,d),.09,.09)
	for i in 9: kit.box("of_step",-.1,3.9,.78,.82,i*.2,.17+i*.2)
	for d: float in [0.,1.8]: kit.beam("cf_beam",kit.p(-.1,1.35,d),kit.p(3.9,1.35,d),.05,.05)
	kit.beam("of_alu",kit.p(-.3,2.1,.9),kit.p(4.1,2.1,.9),.035,.035)
	for u: float in [0.,3.8]: kit.beam("cf_beam",kit.p(u,.8,.9),kit.p(u,2.15,.9),.06,.06)
	var u := .15
	for c: Array in [["bw_wash0",1.0,1.1],["bw_wash1",.7,.7],["bw_futon",.95,.9],["bw_wash2",.6,.7]]:
		cloth(c[0],kit.p(u,2.12,.9),kit.right,Vector3.DOWN,Vector2(c[1],c[2]))
		u += c[1]+.08
	for k: Array in [[-78.6,16.4,-65.,2.0],[-73.,19.5,-64.8,2.2]]:
		kit.stand(Vector3(k[0],k[1],k[2]),PI*.5+dice.randfn()*.5)
		aerial(0.,-.2,0.,k[3])
	town.frames[town.loose("cat4",Vector3(-81.2,16.45,-66.2))] = [["cat4","cat5","cat6","cat7","cat0","cat1"],4.]

# 멀리 겹친 집 한 채: 벽, 맞배지붕, 서쪽(길에서 보는 쪽)과 남쪽에 불 켜진 창
func hut(o: Vector3,way: float,wide: float,deep_: float,high: float,k: int) -> void:
	var wall: String = ["hu_cream","sl_white","mw_char","hu_clap","sl_sand","mw_moss","hu_grey","mw_tin"][k%8]
	kit.stand(o,way)
	kit.slab(wall,[Vector2(0,high),Vector2(wide,high),Vector2(wide,-3.),Vector2(0,-3.)],0.,high)
	for e: Array in [[0.,-1.],[wide,1.]]: kit.flank(wall,e[0],-3.,high,0.,deep_,e[1])
	gable(["mw_tile","mw_tileb","hu_tinr","sl_tilek","hu_tin"][k%5],0.,wide,deep_,high,high+deep_*.27,.45,wall,.4)
	var n := maxi(1,int(wide/2.4))
	for floor_ in (2 if high>4.5 else 1):
		for i in n:
			var h := Rect2(wide*(i+.5)/n-.7,high-1.75-floor_*2.7,1.4,1.)
			if dice.randf()<.72: board(["sl_wide","sl_pair","hu_winw","bw_win","bw_kitchen"][dice.randi()%5],h,-.03)
			else: board("ot_bankwin0",h,-.03)
		var side := turned(0.,false)
		if deep_>3.: town.face("sl_pair" if dice.randf()<.7 else "bw_bay",side.p(-deep_*.5-.6,high-.7-floor_*2.7,-.03),side.right,Vector3.DOWN,Vector2(1.2,1.),Vector2.ZERO,null,Vector2i.ONE,true)
	if k%2==0: aerial(wide*.6,high+deep_*.2,deep_*.5,1.8)

# 흰 이층집(homes/B2396.gd)과 큰 계단, 녹나무 쉼터의 둘레. 마을의 제집이 서 있어 멀리 겹친 집을 또 세우면 벽을 뚫고 나온다
const OPEN := Rect2(-41.,-92.,37.,50.)
func near_(x: float,z: float,w: float) -> bool: return OPEN.intersects(Rect2(x,z-6.,w,7.))

func hillside() -> void:
	# 바다 쪽: 지붕이 아래로 층층이 내려간다
	for r in 6:
		var z := -68.+r*7.
		var top := 19.4-r*1.1
		var x := (-52. if r==0 else -60. if r<3 else -84.)+dice.randf()*3.
		if x<-80.: top -= 1.5
		while x<-2.:
			var w := dice.randf_range(5.,8.5)
			var kept: Dictionary = town.bins
			if r>=3 or r<2 and x<-38. or near_(x,z,w) or midway.blocks(x,z,w*.5+1.5) or midway.crowds(x,z,w): town.bins = {}      # 네거리와 계단 골목을 막던 집은 세우지 않는다. 셋째 줄부터는 땅이 더 낮아 큰길과 육교에서 허공에 떠 보이므로 모두 뺀다(주사위는 그대로 굴려 다른 집이 옮겨 가지 않는다)
			hut(Vector3(x,top-3.1,z+dice.randfn()*.8),PI*0.+dice.randfn()*.10,w,dice.randf_range(4.5,6.),2.6+dice.randf()*.9,dice.randi())
			town.bins = kept
			x += w+dice.randf_range(1.2,3.2)
	# 산 쪽: 집 너머로 위로 쌓인다
	for r in 4:
		var x := -71.+r*2.
		while x<-14.:
			var w := dice.randf_range(5.5,8.)
			var kept: Dictionary = town.bins
			if x<-33.5 and x+w>-63.5 or near_(x,-84.-r*8.5,w): town.bins = {}      # 학교로 오르는 길 위에 떠 있던 집은 세우지 않는다
			hut(Vector3(x,20.5+r*4.3+dice.randfn()*.4,-84.-r*8.5+dice.randfn()),dice.randfn()*.12,w,5.5,3.0+(2.6 if dice.randf()<.4 else 0.),dice.randi())
			town.bins = kept
			x += w+dice.randf_range(1.6,4.5)
	var puff := [[],[],[],[],[]]
	for g: Array in [[-66.,20.,-79.,2.4,0],[-60.,21.5,-80.5,2.9,1],[-54.,20.,-79.,2.4,0],[-63.,27.,-91.,3.4,0],[-50.,28.,-92.,3.6,1],[-41.,25.5,-89.,3.2,0],[-57.,33.,-101.,3.8,0],[-37.,33.,-102.,4.2,0],[-70.,31.,-100.,3.8,0],[-46.,37.,-110.,4.6,0],[-30.,38.,-111.,5.,0],[-66.,12.2,-58.5,1.9,1],[-52.,12.,-57.,2.2,0],[-74.,11.,-51.,2.1,0],[-40.,12.,-60.,2.6,1],[-58.,9.5,-42.,2.4,0],[-34.,10.,-50.,2.7,0],[-86.,12.,-58.,1.8,0]]:
		var many := int(g[3]*g[3]*34.)
		for i in many:      # 구름처럼 뭉친 잎: 겉에만 달고 위쪽일수록 밝은 다발
			var n := Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
			var lump := 1.+.22*sin(n.x*5.+g[0])*cos(n.z*4.+g[2])
			var face := (n+Vector3(dice.randfn(),dice.randfn(),dice.randfn())*.35).normalized()
			var x := face.cross(Vector3(dice.randfn(),dice.randfn(),dice.randfn())).normalized()
			var o: Vector3 = Vector3(g[0],g[1],g[2])+n*Vector3(1.1,.9,1.1)*g[3]*lump*dice.randf_range(.82,1.)
			var tone := clampi(int(1.3+n.y*1.4+dice.randfn()*.3),0,2)
			if midway.blocks(g[0],g[2],g[3]+.8) or g[0]>-65. and g[0]<-34. and g[2]<-78.: continue      # 학교 길 위에 떠 있던 나무도
			puff[tone if g[4]==0 else 3+mini(tone,1)].append(Transform3D(Basis(x,face.cross(x).normalized(),face)*2.1,o))
	for k in 3: quiet.scatter("qt_pine%d"%k,puff[k],false)
	for k in 2: quiet.scatter("qt_leaf%d"%k,puff[3+k],false)

func folk() -> void:
	town.stage = town.street
	kit.stand(Vector3(-91.03,0.,-74.25),.2)
	# 길을 가는 사람. 하굣길의 학생 둘은 앞서 걷고, 노인과 장 본 이는 마주 온다
	for k: Array in [["fam_pal_walk",-91.4,.40,.98,24.],["fam_pal2_walk",-91.0,.68,.98,24.],["grandpa_walk",-86.5,.25,.42,12.5],["fam_aunt_walk",-69.0,.14,-.62,26.],["worker_walk",-72.5,.10,-.62,20.],["ba_goer_walk",-79.4,.30,.80,11.]]:
		souls.append([town.actor(k[0],spot(k[1],k[2]),PI*.5*signf(k[3]),dice.randf()),k[1],k[2],k[3],k[4]])
	# 식구들
	for k: Array in [["fam_gran_shell",kit.p(15.35,F,-.98),.35],["fam_girl_melon",kit.p(16.68,F,-.98),.0],
		["fam_mom_hang",kit.p(12.75,F,yard.rim(12.75)+1.55),.2],["fam_dad_pour",kit.p(16.6,F,yard.rim(16.6)+2.45),.1]]:
		stay.append(town.actor(k[0],k[1],k[2],dice.randf()))
	for k: Array in later: stay.append(town.actor(k[0],k[1],k[2],dice.randf()))
	for node: MeshInstance3D in stay: node.set_meta("reach",48.)      # 다 들고 있으면 램이 14GB 를 넘는다
	town.loose("cat2",spot(-79.7,.84))

# 김과 연기: 부엌 연통, 목욕탕 굴뚝. 점으로 성기게 찍은 뭉치가 오르며 커지고 흩어진다
func steam() -> void:
	for k: Array in [[kit.p(10.22,21.1,-.2),12,1.9,.22,.75],[Vector3(-84.8,21.7,-62.3),26,5.6,.6,2.4],[Vector3(-81.5,17.9,-65.),18,3.2,.4,1.6],[kit.p(9.2,20.1,-.1),7,1.1,.16,.5],[Vector3(-55.,15.,-50.),12,4.,.4,1.6],[Vector3(-44.,27.,-86.),12,4.,.4,1.6]]+vents:
		for i in k[1]: puffs.append([k[0],float(i)/k[1],k[2],k[3],k[4],dice.randf()*TAU])
	for n in 3:
		var list := []
		for i in puffs.size(): list.append(Transform3D())
		smoke.append(quiet.scatter("qt_puff%d"%n,list,false))

func tick(now: float) -> void:
	if not through:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--quiet-souls="): through = Array(a.trim_prefix("--quiet-souls=").split("/"))
	works.tick(now)
	yard.tick(now)
	bath.tick(now)
	tofu.tick(now)
	dye.tick(now)
	plot.tick(now)
	white.tick(now)
	camphor.tick(now)
	for s: Array in souls:
		var gone: float = (now-20.)*absf(s[3])
		var x: float = s[1]+signf(s[3])*fposmod(gone,s[4])
		if quiet.walk:      # 걸어 다니며 볼 때는 끝에서 사라지지 않고 돌아서 온다
			var back: bool = fposmod(gone,s[4]*2.)>s[4]
			x = s[1]+signf(s[3])*pingpong(gone,s[4])
			s[0].set_meta("heading",PI*.5*signf(s[3])*(-1. if back else 1.))
		if through:
			var g: PackedFloat64Array = (through[souls.find(s)] as String).split_floats(",")
			x = g[0]+g[2]*(now-20.)
			s[2] = g[1]
			s[0].set_meta("heading",PI*.5*signf(g[2]))
			s[0].visible = x<midway.E-.6
		s[0].position = spot(minf(x,midway.E-.6),s[2])
	for node: MeshInstance3D in souls.map(func(s: Array) -> MeshInstance3D: return s[0])+stay:
		if node.material_override and not node.has_meta("airy") and not node.has_meta("quiet"):
			node.material_override = village.airy(node.material_override)
			node.set_meta("airy",true)
	var used := [0,0,0]
	for p: Array in puffs:
		var t := fposmod(now*.16+p[1],1.)
		var o: Vector3 = p[0]+Vector3(-t*t*p[2]*.55+sin(t*6.+p[5])*.12*p[4],t*p[2],sin(t*4.+p[5]*2.)*.10*p[4])
		var n := mini(2,int(t*3.))
		var to: Vector3 = town.eye.position-o
		smoke[n].set_instance_transform(used[n],Transform3D(Basis(Vector3.UP,atan2(to.x,to.z))*lerpf(p[3],p[4],t)*2.,o))
		used[n] += 1
	for n in 3: smoke[n].visible_instance_count = used[n]
