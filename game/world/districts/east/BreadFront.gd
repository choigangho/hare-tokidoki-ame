extends "res://world/districts/east/ShopKit.gd"
## 상점가 어귀 빵집(B2558)의 앞면. 모양과 치수는 N295 H135를 벽면에 되비추어 쟀다.
## 업종과 상호(こむぎ坂)는 지어낸 것이고, 안쪽으로 물러난 깊이는 추정이다. 원래 벽 앞 50 cm 안에 세운다.
const LONG := 5.81
const F := .50
const OCHRE := "bfa67c"
const WHITE := "dedbd2"
const FRAME_TINT := "7d756b"
const SKIN_SAND := [12,0.,"p_mortar_spray",1.1]
const SLATE := "8d8f96"

var marks: HareMarks

func recipe(skin: String) -> Array:
	return SKIN_SAND if skin=="sand" else super.recipe(skin)

func stand(village: Node3D,at: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	load_type()
	scans = MOUTH_SCANS.merged({"coat": ["spray_mortar",.42,.25,.7]})
	wall = at
	marks = HareMarks.new(295)
	marks.name = "BreadMarks"
	add_child(marks)
	begin(2558)
	ledge(0.,LONG,5.56,1.1,.45)
	ledge(.5,3.5,2.66,.5,.35)
	shade(.4,4.9,5.56,1.5,.50)
	shade(.6,3.55,2.52,1.2,.35)
	lattice_wall()
	entrance()
	slabs()
	rim()
	small_things()
	done("BreadFront_")
	stains()
	marks.finish()

# 볼록한 판. 점은 길에서 보아 시계 반대로 주고, 모서리는 앞면보다 조금 어둡게 접는다.
func slab(skin: String,ring: Array,z0: float,z1: float,tint: String) -> void:
	var tone := Color(tint)
	var seed := dice.randf()
	var n := ring.size()
	var tool := tool_for(skin)
	for i in range(1,n-1):
		var a: Vector2 = ring[0]
		var c: Vector2 = ring[i]
		var d: Vector2 = ring[i+1]
		var m := maxi(1,ceili(maxf(a.distance_to(c),maxf(c.distance_to(d),a.distance_to(d)))/.35))
		var at := func(j: int,k: int) -> Vector2: return a+(c-a)*j/m+(d-a)*k/m
		for j in m:
			for k in m-j:
				var faces := [[at.call(j,k),at.call(j+1,k),at.call(j,k+1)]]
				if j+k<m-1:
					faces.append([at.call(j+1,k),at.call(j+1,k+1),at.call(j,k+1)])
				for face_points: Array in faces:
					for q: int in [0,2,1]:
						var p: Vector2 = face_points[q]
						dot_at(tool,Vector3(p.x,p.y,z1),Vector3.BACK,p,tone,seed)
	for i in n:
		var a: Vector2 = ring[i]
		var c: Vector2 = ring[(i+1)%n]
		var out := Vector3(c.y-a.y,a.x-c.x,0).normalized()
		var size := a.distance_to(c)
		quad(skin,[Vector3(a.x,a.y,z1),Vector3(a.x,a.y,z0),Vector3(c.x,c.y,z0),Vector3(c.x,c.y,z1)],[out,out,out,out],
			[Vector2(0,0),Vector2(z1-z0,0),Vector2(z1-z0,size),Vector2(0,size)],tone.darkened(.12),seed)

# 위층의 붉은 나무 살. 뒤로 어두운 창과 천이 비친다.
func lattice_wall() -> void:
	solid("plain",LONG*.5,4.1,.03,LONG,3.1,.04,"16110f",.002)
	for item: Array in [[1.35,4.5,.75,.9],[3.75,3.55,.62,.42]]:
		solid("plain",item[0],item[1],.055,item[2],item[3],.012,"4b4030",.002)
	for y: float in [2.72,3.02,3.46]:
		solid("wood",2.65,y,.085,4.4,.075,.04,"3a1d15",.006)
	solid("wood",2.60,5.26,.085,4.3,.06,.04,"2f1812",.006)
	for x: float in [.52,1.55,2.62,3.72,4.72]:
		solid("wood",x,4.08,.080,.085,2.85,.04,"351b13",.006)
	# 난간 자리의 두 단은 살 사이로 밝은 판이 보인다.
	for y: float in [2.87,3.24]:
		solid("wood",2.65,y,.062,4.3,.36 if y>3. else .24,.012,"7a5a44",.002)
	var x := .47
	while x<4.96:
		var tint: String = ["53301f","623a28","472619","6e4733","5a3324"][dice.randi()%5]
		solid("wood",x,4.13+dice.randf_range(-.004,.004),.135,.030,2.90,.050,tint,.004)
		x += .0635
	# 들어간 살 위로 테와 세모가 드리운 그늘, 위쪽의 회색 처마 안
	solid("coat",3.05,5.47,.24,3.6,.22,.46,"6f6a63",.006)

# 낮고 깊은 문간
func entrance() -> void:
	solid("mortar",1.95,.055,.27,3.25,.13,.50,"4a4a48",.01)
	solid("coat",.98,1.33,.05,.62,2.42,.05,WHITE,.004)
	solid("wood",.70,1.31,.13,.07,2.42,.14,"3a1e15",.006)
	solid("wood",1.86,2.50,.15,2.4,.07,.20,"33201a",.006)
	solid("plain",1.73,1.31,.045,.86,2.38,.03,"120f0d",.002)
	for i in 13:
		solid("wood",1.33+i*.068,1.31,.085,.030,2.36,.040,"35221a" if i%3 else "3e281d",.004)
	for y: float in [.20,1.18,2.42]:
		solid("wood",1.74,y,.070,.86,.07,.035,"2f1d16",.004)
	solid("wood",1.70,.17,.27,.98,.11,.34,"6b4029",.012)
	solid("sand",2.86,1.31,.05,1.42,2.42,.06,OCHRE,.004)
	shade(2.2,3.5,2.5,.8,.4)
	# 작은 창과 투명한 판 간판
	solid("wood",2.72,2.16,.095,.40,.46,.04,"33231b",.006)
	solid("plain",2.72,2.16,.118,.31,.37,.008,"cfc6b0",.002)
	# 지어낸 밀밭 그림: 하늘, 언덕, 이삭
	solid("plain",2.72,2.09,.123,.25,.13,.002,"8d7a52",.0005)
	solid("plain",2.67,2.19,.123,.13,.09,.002,"6f6a58",.0005)
	for i in 7:
		solid("plain",2.63+i*.030,2.12+.012*(i%3),.125,.006,.13+.02*(i%2),.002,"4c3f2a",.0005)
	pane(2.98,1.60,.150,.86,.52)
	for x: float in [2.60,3.36]:
		for y: float in [1.39,1.81]:
			stud(Vector3(x,y,.155),.011,Color("8d8c86"))
	cut_letters("こむぎ坂",2.63,1.55,.158,.165,.012,"241d18",.0,.012)
	paint("石窯パンと珈琲",2.99,1.45,.166,.045,"3a2f27")
	for y: float in [2.60]:
		solid("coat",2.05,y,.24,3.3,.17,.46,WHITE,.01)

func slabs() -> void:
	# 오른쪽 아래 흰 벽과 진열 창
	var low := .06
	slab("coat",[Vector2(3.55,low),Vector2(5.62,low),Vector2(5.62,2.72),Vector2(3.55,2.72)],.0,.40,WHITE)
	slab("coat",[Vector2(4.62,1.0),Vector2(5.62,1.30),Vector2(4.98,2.42),Vector2(4.70,2.2)],.38,.425,"dad6ca")
	solid("plain",4.20,1.71,.402,.66,.60,.006,"1b1613",.001)
	for x: float in [3.86,4.54]:
		solid("wood",x,1.71,.425,.045,.68,.055,"32211a",.005)
	for y: float in [1.39,2.03]:
		solid("wood",4.20,y,.425,.72,.045,.055,"32211a",.005)
	for y: float in [1.44,1.64,1.84]:
		solid("wood",4.20,y,.415,.62,.012,.03,"8d6a44",.002)
	pane(4.20,1.71,.450,.64,.60)
	# 왼쪽 위 흰 띠와 황토색 세모
	slab("coat",[Vector2(.20,2.7),Vector2(.50,2.7),Vector2(.50,4.5),Vector2(.20,4.5)],.0,.34,WHITE)
	slab("sand",[Vector2(.20,4.08),Vector2(2.38,5.58),Vector2(.20,5.58)],.0,F-.02,OCHRE)
	# 거꾸로 선 흰 세모
	slab("coat",[Vector2(3.79,5.58),Vector2(4.88,2.98),Vector2(5.62,4.75),Vector2(5.62,5.58)],.0,F-.05,WHITE)
	# 비스듬히 가로지르는 황토색 기둥
	slab("sand",[Vector2(3.36,.05),Vector2(4.42,.05),Vector2(5.62,2.90),Vector2(5.62,4.80)],.0,F+.05,OCHRE)
	# 왼쪽 회색 옹벽
	slab("mortar",[Vector2(-.02,-.10),Vector2(1.80,-.10),Vector2(.30,3.70),Vector2(-.02,3.70)],.0,F+.03,SLATE)

# 앞면을 두르는 굵은 틀과 처마 끝 기와
func rim() -> void:
	solid("coat",.09,4.62,.28,.22,2.10,.58,FRAME_TINT,.012)
	solid("coat",LONG-.10,2.78,.28,.21,5.70,.58,FRAME_TINT,.012)
	solid("coat",LONG*.5,5.70,.30,LONG+.04,.27,.64,FRAME_TINT,.014)
	solid("plain",LONG*.5,5.865,.33,LONG+.16,.05,.76,"2d2e2f",.008)
	for i in 21:
		var x := .06+i*.2845
		pipe([Vector3(x,5.915,-.05),Vector3(x,5.90,.73)],.048,"333536","plain",10)
		solid("plain",x+.142,5.90,.66,.20,.028,.10,"2a2b2c",.008)
	solid("old",LONG*.5,-.06,.30,LONG+.10,.20,.66,"85827a",.014)

func small_things() -> void:
	# 차림표 상자
	solid("wood",.60,1.52,F+.055,.36,.34,.05,"4a2b20",.006)
	solid("plain",.60,1.51,F+.084,.28,.25,.006,"e4d6c4",.002)
	paint("本日のパン",.60,1.59,F+.092,.036,"5a3327")
	for i in 4:
		solid("plain",.60,1.545-i*.035,F+.089,.20-.03*(i%2),.006,.002,"8a7466",.0005)
	# 은빛 꽃병과 나뭇가지
	pipe([Vector3(3.36,.12,.34),Vector3(3.36,1.10,.34)],.062,"a5a8a6","steel",16)
	for i in 15:
		var a := i*2.399
		var tip := Vector3(3.36+cos(a)*dice.randf_range(.08,.30),1.10+dice.randf_range(.28,.62),.34+sin(a)*dice.randf_range(.03,.14))
		var foot := Vector3(3.36+cos(a)*.03,1.06,.34+sin(a)*.03)
		pipe([foot,foot.lerp(tip,.55)+Vector3(0,.05,0),tip],.0035,"4d3d2a","wood",5)
		for k in 9:
			var p := foot.lerp(tip,.38+k*.075)+Vector3(dice.randf_range(-.045,.045),dice.randf_range(-.02,.05),dice.randf_range(-.03,.03))
			solid("plain",p.x,p.y,p.z,.050,.019,.003,["4e5b32","5d6a3b","6d7145"][dice.randi()%3],.001,Basis.from_euler(Vector3(dice.randf_range(-1.,1.),dice.randf_range(-1.,1.),dice.randf()*TAU)))
	# 대나무 가로대를 얹은 낮은 막이
	for x: float in [2.33,3.05]:
		solid("wood",x,.50,.40,.045,.86,.045,"3b241b",.006)
	solid("wood",2.69,.15,.40,.86,.05,.16,"5c3524",.008)
	pipe([Vector3(2.22,.78,.40),Vector3(3.18,.78,.40)],.021,"71753f","wood",10)
	for x: float in [2.48,2.80,3.02]:
		pipe([Vector3(x-.006,.78,.40),Vector3(x+.006,.78,.40)],.024,"5c6034","wood",10)
	# 갈대 굽도리와 물받이 나무 상자
	var x := 4.34
	while x<5.58:
		var high := .52+dice.randf()*.025
		if x>4.42+(high)*.42:
			solid("wood",x,.06+high*.5,.418,.021,high,.022,["9a6d3e","8a5d33","a77a49","7c522d"][dice.randi()%4],.005)
		x += .0235
	solid("wood",5.24,.45,.455,.17,.80,.07,"4b281c",.008)
	pipe([Vector3(5.24,.70,.50),Vector3(5.24,.70,.57),Vector3(5.24,.64,.58)],.013,"b08f4c","steel",8)
	solid("plain",4.98,1.52,.430,.15,.21,.004,"dccb4a",.001)
	solid("plain",4.98,1.55,.4335,.11,.08,.002,"35322c",.0005)
	pipe([Vector3(5.24,.55,.52),Vector3(5.26,.05,.54)],.006,"b78f6b","plain",6)

func stains() -> void:
	var out := wall.basis.z
	for i in 5:
		marks.put("drip",wall*Vector3(.2+i*.26,1.9-i*.32,F+.042),out,Vector2(.45,1.1),.10)
	for i in 4:
		marks.put("stain",wall*Vector3(3.8+i*.22,.35+i*.4,F+.062),out,Vector2(.5,.6),.12)
	marks.put("crack",wall*Vector3(.75,1.0,F+.042),out,Vector2(.4,.9),.5)
