class_name HareResortRooms extends HareResortFurniture
## 안쪽 방들의 꾸밈: 노래방 무대가 있는 식당, 오락실, 카사네 마을 전시실, 객실 복도, 직원 층의 세탁실과 창고
const Y := HareResort.KIDS
const LOW := HareResort.STAFF
const UP := 7.8
## 인형 뽑기 기계(앞은 서쪽)
const CLAW := Vector3(19.1,Y,1.2)
const STAGE := Vector3(-12.1,Y+.28,.6)
const BUFFET := Vector3(12.7,Y,-.4)
## 마을 모형 탁자의 가운데
const MODEL := Vector3(-17.,0,-5.)
const VEND := Vector3(47.4,UP,-12.02)
var claw: HareResortClaw
## 모형의 단추 자리와 그것이 켜는 창들
var buttons: Array[Vector3] = []
var lights: Array[ShaderMaterial] = []
var party_lamps: Array[Light3D] = []

func _ready() -> void:
	dice.seed = 9
	dining()
	stage()
	buffet()
	arcade()
	exhibition()
	corridor()
	laundry()
	storage()
	pour_all()
	claw = HareResortClaw.new()
	claw.position = CLAW
	claw.rotation_degrees.y = -90.
	add_child(claw)

# --- 식당 ---

func dining() -> void:
	# 굵은 기둥과 들보, 천장에서 내린 종이등
	for x: float in [-9.4,0.,9.4]:
		box("veneer",Vector3(x-.2,Y,-1.2),Vector3(x+.2,-.2,-.8),Color(.8,.78,.75))
		box("darkstone",Vector3(x-.26,Y,-1.26),Vector3(x+.26,Y+.3,-.74))
		box("veneer",Vector3(x-.14,-.75,-4.9),Vector3(x+.14,-.3,5.9),Color(.7,.68,.66),false)
	for x: float in [-6.6,-2.4,2.4,6.6,11.4]:
		for z: float in [-3.,2.8]:
			drum(Vector3(x,Y+3.1,z))
	for x: float in [-6.,1.,8.]:
		party_lamps.append(lamp(Vector3(x,Y+2.7,.4),9.,1.7,Color(1.,.8,.56)))
	# 벽 허리판과 걸개
	for x: float in [-13.9,13.88]:
		box("veneer",Vector3(x,Y+.1,-4.9),Vector3(x+.02,Y+1.05,5.9),Color.WHITE,false)
		box("veneer",Vector3(x-.01,Y+1.05,-4.9),Vector3(x+.03,Y+1.1,5.9),Color(.7,.7,.7),false)
	for i in 5:
		var at := Vector3(-7.4+i*3.5,Y,2.9 if i%2 else 2.3)
		if i==1:
			continue
		table_for_four(at,i)
	for i in 4:
		table_for_four(Vector3(-6.3+i*4.6,Y,-3.1),i+9)
	# 물 자리와 쟁반 반납대
	box("veneer",Vector3(8.2,Y,5.2),Vector3(10.6,Y+.95,5.85),Color(.9,.88,.85))
	for i in 4:
		spun("glaze",turned(Vector3(8.6+i*.24,Y+.95,5.5)),[Vector2(.03,0),Vector2(.037,.1),Vector2(0,.1)],Color(.8,.9,.95),6)
	spun("steel",turned(Vector3(10.1,Y+.95,5.5)),[Vector2(.13,0),Vector2(.13,.34),Vector2(.05,.4),Vector2(0,.42)],Color.WHITE,8)
	palm(Vector3(-9.6,Y,5.3),1.8,Color(.27,.33,.35))
	palm(Vector3(13.3,Y,5.3),1.8,Color(.27,.33,.35))

func drum(at: Vector3) -> void:
	rod("dark",at+Vector3(0,.35,0),at+Vector3(0,2.2,0),.008)
	var cup := CylinderMesh.new()
	cup.top_radius = .3
	cup.bottom_radius = .3
	cup.height = .36
	cup.radial_segments = 8
	cup.rings = 0
	show_mesh(cup,paint(Color(1.,.84,.58),1.),Transform3D(Basis.IDENTITY,at+Vector3(0,.18,0)),false)
	for y: float in [0.,.36]:
		spun("veneer",turned(at+Vector3(0,y-.015,0)),[Vector2(.31,0),Vector2(.31,.03)],Color(.6,.6,.6),8)

func table_for_four(at: Vector3,n: int) -> void:
	soft("veneer",turned(at),Vector3(-.62,.68,-.42),Vector3(.62,.73,.42),.02,Color(1.2,1.15,1.05))
	for x: float in [-.5,.5]:
		plank("dark",turned(at),Vector3(x-.03,0,-.3),Vector3(x+.03,.68,.3),Color(2.,1.8,1.6))
	lump(turned(at),Vector3(-.62,0,-.42),Vector3(.62,.73,.42))
	for i in 4:
		var side := -1. if i<2 else 1.
		chair(turned(at+Vector3(-.32+.64*(i%2),0,side*(.72+.1*((i+n)%3))),0. if side<0. else 180.))
	# 먹다 만 접시와 컵
	for i in 4:
		if (i+n)%3==0:
			continue
		var p := at+Vector3(-.32+.64*(i%2),.73,-.22 if i<2 else .22)
		curry(p)
		spun("glaze",turned(p+Vector3(.2,0,.05)),[Vector2(.028,0),Vector2(.034,.09),Vector2(0,.09)],Color(.8,.9,.95),6)

func chair(at: Transform3D) -> void:
	for x: float in [-.17,.17]:
		plank("veneer",at,Vector3(x-.018,0,-.2),Vector3(x+.018,.84,-.165),Color(.75,.72,.7))
		plank("veneer",at,Vector3(x-.018,0,.14),Vector3(x+.018,.42,.175),Color(.75,.72,.7))
	soft("cloth",at,Vector3(-.2,.41,-.19),Vector3(.2,.47,.2),.03,Color(.5,.16,.13))
	soft("veneer",at,Vector3(-.19,.6,-.21),Vector3(.19,.84,-.175),.02,Color(.8,.77,.74))
	lump(at,Vector3(-.19,0,-.2),Vector3(.19,.5,.2))

func curry(at: Vector3) -> void:
	var home := turned(at,dice.randf()*90.)
	spun("glaze",home,[Vector2(.06,0),Vector2(.125,.022),Vector2(.115,.024),Vector2(0,.012)],Color(.94,.93,.9),10)
	spun("cloth",home*Transform3D(Basis.IDENTITY,Vector3(-.03,.012,0)),[Vector2(.065,0),Vector2(.045,.03),Vector2(0,.036)],Color(.97,.95,.88),7)
	spun("cloth",home*Transform3D(Basis.IDENTITY,Vector3(.035,.012,0)),[Vector2(.07,0),Vector2(.05,.018),Vector2(0,.02)],Color(.55,.3,.08),7)
	soft("cloth",home,Vector3(.05,.026,-.03),Vector3(.075,.046,-.005),.004,Color(.95,.5,.12))

## 노래방 무대. 금박 병풍, 낡은 텔레비전, 마이크와 탬버린
func stage() -> void:
	box("wood",Vector3(-13.9,Y,-1.8),Vector3(-10.3,Y+.28,3.2),Color(1.1,1.,.9))
	box("dark",Vector3(-10.3,Y,-1.8),Vector3(-10.27,Y+.28,3.2),Color(2.,.6,.5),false)
	for i in 6:
		var z := -1.5+i*.74
		var a := Vector3(-13.6 if i%2 else -13.3,Y+.28,z)
		var b := Vector3(-13.3 if i%2 else -13.6,Y+.28,z+.74)
		quad("brass",a,b,b+Vector3(0,1.7,0),a+Vector3(0,1.7,0),Color(1.15,1.05,.8),false,(a+b)*.5-Vector3(1,0,0))
	# 줄에 건 종이등
	for i in 7:
		var p := Vector3(-10.6,Y+2.75-.18*sin(i/6.*PI),-1.6+i*.76)
		spun("glaze",turned(p),[Vector2(.05,0),Vector2(.13,.07),Vector2(.13,.2),Vector2(.05,.27)],Color(.9,.22,.15) if i%2 else Color(.95,.9,.8),7)
	var set_at := turned(Vector3(-12.9,Y+.28,-1.1),65)
	plank("dark",set_at,Vector3(-.5,0,-.3),Vector3(.5,.5,.3),Color(1.4,1.3,1.2),true)
	soft("dark",set_at,Vector3(-.46,.5,-.32),Vector3(.46,1.16,.22),.05,Color(1.8,1.8,1.9))
	glow(set_at*Transform3D(Basis.IDENTITY,Vector3(0,.84,.225)),Vector2(.76,.52),Color(.12,.3,.75),1.)
	var said := words("北の港町",set_at*Transform3D(Basis.IDENTITY,Vector3(0,.78,.232)),.12,Color(1.,1.,1.))
	said.shaded = false
	for z: float in [-1.5,2.9]:
		plank("dark",turned(Vector3(-10.8,Y+.28,z),70),Vector3(-.2,0,-.18),Vector3(.2,.95,.18),Color(1.3,1.3,1.3),true)
		for y: float in [.3,.68]:
			spun("dark",Transform3D(Basis(Vector3.UP,deg_to_rad(70))*Basis(Vector3.RIGHT,PI/2.),Vector3(-10.8,Y+.28+y,z)+Vector3(sin(deg_to_rad(70.)),0,cos(deg_to_rad(70.)))*.185),[Vector2(.12,0),Vector2(.05,-.03),Vector2(0,-.03)],Color(3.,3.,3.),8)
	var stand := STAGE+Vector3(1.1,0,0)
	spun("dark",turned(stand),[Vector2(.14,0),Vector2(.14,.02),Vector2(0,.03)],Color.WHITE,8)
	rod("steel",stand,stand+Vector3(0,1.3,0),.012)
	party_lamps.append(lamp(BUFFET+Vector3(-1.4,2.4,0),6.,1.8,Color(1.,.84,.62)))
	party_lamps.append(lamp(Vector3(-11.4,Y+2.5,.7),5.,1.6,Color(1.,.6,.42)))

func buffet() -> void:
	var a := BUFFET-Vector3(.45,0,2.9)
	box("cloth",a,BUFFET+Vector3(.45,.82,2.9),Color(.93,.91,.86))
	box("cloth",a+Vector3(-.03,.62,-.03),BUFFET+Vector3(.48,.83,2.93),Color(.2,.32,.42))
	for i in 6:
		var at := BUFFET+Vector3(0,.83,-2.4+i*.95)
		plank("steel",turned(at),Vector3(-.28,0,-.36),Vector3(.28,.16,.36))
		plank("cloth",turned(at),Vector3(-.25,.14,-.33),Vector3(.25,.17,.33),[Color(.55,.3,.08),Color(.5,.26,.07),Color(.95,.93,.86)][i%3])
		plank("steel",Transform3D(Basis(Vector3.BACK,-1.),at+Vector3(.28,.17,0)),Vector3(-.0,0,-.36),Vector3(.5,.02,.36),Color(1.2,1.2,1.2))
		for k in 5:
			soft("cloth",turned(at+Vector3(dice.randf_range(-.18,.18),.165,dice.randf_range(-.26,.26)),k*40.),Vector3(-.025,0,-.02),Vector3(.025,.02,.02),.006,Color(.95,.5,.12) if i%3!=2 else Color(1.,.98,.92))
		plate(Transform3D(Basis(Vector3.UP,-PI/2.)*Basis(Vector3.RIGHT,-.35),at+Vector3(-.42,.06,0)),Vector2(.4,.12),Color(.97,.95,.88),Color(.2,.12,.08),[[["カレー(甘口)","カレー(中辛)","ごはん","カレー(和風)","カレー(洋風)","ごはん"][i],.055,.06]])

# --- 오락실 ---

func arcade() -> void:
	var low := Vector3(14,Y,-5)
	var high := Vector3(20,Y+3.,6)
	# 짙은 벽지에 네온 줄
	for x: float in [14.11,19.88]:
		box("cloth",Vector3(x,Y,low.z+.1),Vector3(x+.01,high.y,high.z-.1),Color(.34,.3,.55),false)
		for one: Array in [[1.75,Color(1.,.2,.55)],[1.95,Color(.15,.75,.9)]]:
			glow(turned(Vector3(x+(.02 if x<17. else -.01),Y+one[0],.5),90 if x<17. else -90),Vector2(10.6,.05),one[1],.8)
	for k in 2:
		lamp(Vector3(16.4,Y+2.3,-2.4+k*5.6),5.5,.9,[Color(1.,.45,.7),Color(.45,.8,1.)][k])
	# 옛날 오락기 넷
	for i in 4:
		cabinet(turned(Vector3(14.62,Y,-3.6+i*1.15),90),i)
	# 동전 밀기, 두더지 잡기, 아이가 타는 말
	pusher(turned(Vector3(19.1,Y,-1.4),-90))
	moles(turned(Vector3(19.2,Y,3.6),-90))
	pony(turned(Vector3(15.3,Y,4.4),130))
	box("dark",Vector3(19.4,Y,-4.7),Vector3(19.86,Y+1.7,-3.9),Color(3.,2.6,1.2))
	plate(turned(Vector3(19.38,Y+1.3,-4.3),-90),Vector2(.6,.3),Color(.95,.85,.3),Color(.3,.1,.1),[["両替",.16,.15]])
	plate(turned(Vector3(17.,Y+2.5,5.88),180),Vector2(2.,.36),Color(.12,.1,.3),Color(1.,.75,.3),[["ゲームコーナー",.2,.18]])

func cabinet(at: Transform3D,n: int) -> void:
	var tint: Color = [Color(.75,.16,.14),Color(.15,.3,.6),Color(.85,.6,.12),Color(.2,.5,.35)][n]
	for x: float in [-.33,.3]:
		plank("plastic",at,Vector3(x,0,-.4),Vector3(x+.03,1.7,.12),tint)
		plank("plastic",at,Vector3(x,0,.12),Vector3(x+.03,.95,.4),tint)
	plank("dark",at,Vector3(-.3,0,-.38),Vector3(.3,.82,.34),Color(1.6,1.6,1.7))
	soft("dark",at*Transform3D(Basis(Vector3.RIGHT,.22),Vector3(0,.86,.2)),Vector3(-.3,0,-.18),Vector3(.3,.05,.2),.01,Color(2.6,2.6,2.8))
	glow(at*Transform3D(Basis(Vector3.RIGHT,-.18),Vector3(0,1.22,.0)),Vector2(.54,.44),[Color(.1,.5,.25),Color(.5,.15,.4),Color(.1,.25,.6),Color(.55,.35,.08)][n],1.)
	# 화면 속 그림 몇 점
	for k in 7:
		glow(at*Transform3D(Basis(Vector3.RIGHT,-.18),Vector3(-.2+fmod(k*.137,.4),1.08+fmod(k*.211,.3),.03-(fmod(k*.211,.3)-.14)*.18)),Vector2(.04,.04),Color.from_hsv(k*.17,.5,1.),1.2)
	plank("plastic",at,Vector3(-.3,1.48,-.1),Vector3(.3,1.72,.12),tint*1.1)
	glow(at*Transform3D(Basis.IDENTITY,Vector3(0,1.6,.13)),Vector2(.52,.17),Color(1.,.85,.5),.8)
	rod("steel",at*Vector3(-.15,.92,.24),at*Vector3(-.14,1.02,.26),.008)
	spun("glaze",at*Transform3D(Basis.IDENTITY,Vector3(-.14,1.01,.26)),[Vector2(0,0),Vector2(.025,.02),Vector2(0,.045)],Color(.85,.1,.1),6)
	for k in 3:
		spun("glaze",at*Transform3D(Basis.IDENTITY,Vector3(.02+k*.08,.925-.002*k,.25)),[Vector2(.024,0),Vector2(.02,.018),Vector2(0,.02)],Color.from_hsv(k*.3,.8,.9),6)
	lump(at,Vector3(-.33,0,-.4),Vector3(.33,1.7,.38),"plastic")
	# 둥근 의자
	var seat := at*Transform3D(Basis.IDENTITY,Vector3(0,0,.85))
	rod("steel",seat*Vector3(0,0,0),seat*Vector3(0,.42,0),.03)
	spun("cloth",seat*Transform3D(Basis.IDENTITY,Vector3(0,.42,0)),[Vector2(.16,0),Vector2(.17,.05),Vector2(0,.07)],Color(.6,.1,.1),8)

func pusher(at: Transform3D) -> void:
	plank("plastic",at,Vector3(-.75,0,-.5),Vector3(.75,.85,.45),Color(.3,.16,.45),true)
	plank("brass",at,Vector3(-.77,.85,-.5),Vector3(.77,.9,.47))
	plank("steel",at,Vector3(-.68,.9,-.45),Vector3(.68,1.02,-.1))
	for i in 46:
		spun("brass",at*Transform3D(Basis(Vector3(1,0,.4).normalized(),dice.randf()*.2),Vector3(dice.randf_range(-.64,.64),.905+.012*(i%4)+(.12 if i%3==0 else 0.),dice.randf_range(-.08,.38) if i%3 else dice.randf_range(-.42,-.12))),[Vector2(.034,0),Vector2(.034,.007),Vector2(0,.007)],Color(1.3,1.2,.9),6)
	for x: float in [-.74,.7]:
		plank("plastic",at,Vector3(x,.9,-.5),Vector3(x+.04,1.7,-.4),Color(.3,.16,.45))
	plank("plastic",at,Vector3(-.75,1.62,-.5),Vector3(.75,1.9,-.1),Color(.85,.65,.15))
	var said := words("メダル",at*Transform3D(Basis.IDENTITY,Vector3(0,1.76,-.09)),.16,Color(.5,.05,.2))
	said.shaded = false

func moles(at: Transform3D) -> void:
	plank("plastic",at,Vector3(-.55,0,-.45),Vector3(.55,.72,.45),Color(.3,.6,.25),true)
	for i in 6:
		var p := Vector3(-.34+.34*(i%3),.72,-.18+.36*(i/3))
		spun("dark",at*Transform3D(Basis.IDENTITY,p),[Vector2(.12,.004),Vector2(0,.006)],Color.WHITE,8)
		if i in [1,3]:
			spun("plastic",at*Transform3D(Basis.IDENTITY,p),[Vector2(.09,0),Vector2(.095,.09),Vector2(.05,.17),Vector2(0,.18)],Color(.5,.3,.18),8)
			for x: float in [-.03,.03]:
				spun("dark",at*Transform3D(Basis.IDENTITY,p+Vector3(x,.11,.075)),[Vector2(.012,0),Vector2(0,.02)],Color.WHITE,4)
	plank("plastic",at,Vector3(-.55,.72,-.5),Vector3(.55,1.6,-.42),Color(.95,.8,.3))
	var said := words("もぐら たたき",at*Transform3D(Basis.IDENTITY,Vector3(0,1.32,-.41)),.13,Color(.3,.15,.05))
	said.shaded = false
	rod("wood",at*Vector3(.42,.76,.2),at*Vector3(.2,.76,.36),.015)
	soft("cloth",at*Transform3D(Basis.IDENTITY,Vector3(.42,.76,.2)),Vector3(-.05,-.03,-.09),Vector3(.05,.06,.09),.02,Color(.85,.2,.2))

func pony(at: Transform3D) -> void:
	plank("plastic",at,Vector3(-.3,0,-.5),Vector3(.3,.26,.5),Color(.85,.2,.2))
	rod("steel",at*Vector3(0,.26,0),at*Vector3(0,.5,0),.05)
	soft("plastic",at,Vector3(-.15,.5,-.38),Vector3(.15,.82,.3),.08,Color(.95,.93,.88))
	soft("plastic",at*Transform3D(Basis(Vector3.RIGHT,-.5),Vector3(0,.7,.24)),Vector3(-.09,0,-.1),Vector3(.09,.46,.1),.05,Color(.95,.93,.88))
	soft("plastic",at*Transform3D(Basis(Vector3.RIGHT,.35),Vector3(0,1.02,.42)),Vector3(-.08,0,-.08),Vector3(.08,.16,.26),.04,Color(.95,.93,.88))
	soft("plastic",at*Transform3D(Basis(Vector3.RIGHT,-.5),Vector3(0,.74,.14)),Vector3(-.03,0,-.06),Vector3(.03,.46,.02),.01,Color(.6,.35,.2))
	for z: float in [-.28,.2]:
		for x: float in [-.1,.1]:
			rod("plastic",at*Vector3(x,.56,z),at*Vector3(x*1.3,.3,z+(.14 if z>0. else -.1)),.04,Color(.95,.93,.88))
	plank("cloth",at,Vector3(-.16,.78,-.16),Vector3(.16,.86,.1),Color(.2,.35,.7))
	lump(at,Vector3(-.3,0,-.5),Vector3(.3,.85,.5),"plastic")

# --- 카사네 마을 전시실 ---

## 집마다 [x, z, 돌린 각도, 크기, 켜는 단추]. 모형의 북쪽(-Z)이 산이다.
const HOUSES := [[-.95,.38,8,1.,0],[-.62,.5,-6,.9,0],[-.72,.12,14,1.1,1],[-.3,.3,2,1.,1],[-.02,.52,-10,.9,1],[.34,.36,4,1.2,2],[.7,.5,12,.9,2],[.98,.3,-5,1.,2],[-.42,-.08,20,1.,3],[.06,.02,-4,1.1,3],[.5,.02,9,1.,3],[.86,-.02,-14,.9,4],[-.1,-.32,6,1.,4],[.36,-.34,-8,.9,4]]

func exhibition() -> void:
	# 벽마다 옛 사진과 설명판, 천장에서 비추는 작은 등
	box("cloth",Vector3(-19.89,0,-7.9),Vector3(-19.87,3.,-2.1),Color(.3,.36,.34),false)
	box("cloth",Vector3(-19.9,0,-7.89),Vector3(-14.1,3.,-7.87),Color(.3,.36,.34),false)
	for x: float in [-18.2,-15.8]:
		downlight(Vector3(x,2.98,-5.),1.3,50.,5.)
	downlight(Vector3(-19.1,2.98,-3.6),1.,46.,4.)
	plate(turned(Vector3(-17.,2.5,-7.86)),Vector2(3.2,.4),Color(.16,.2,.18),Color(.93,.9,.8),[["重根村の記憶　災害資料室",.2,.2]])
	for i in 4:
		photo(turned(Vector3(-19.+i*1.28,1.62,-7.86)),i)
	for i in 2:
		photo(turned(Vector3(-19.86,1.62,-6.9+i*1.25),90),i+4)
	# 이름이 적힌 검은 판
	plate(turned(Vector3(-19.86,1.55,-3.4),90),Vector2(1.7,1.5),Color(.1,.1,.11),Color(.85,.82,.74),[["犠牲者",.13,.17]])
	for i in 28:
		box("white",Vector3(-19.838,2.02-.105*(i%10),-2.75-.56*(i/10)),Vector3(-19.836,2.055-.105*(i%10),-2.45-.56*(i/10)-(.03*(i%3))),Color(.8,.77,.7),false)
	# 흰 국화 화병
	for k in 6:
		var p := Vector3(-19.55,.98,-3.4)
		rod("leaf",p,p+Vector3(.03*cos(k*1.),.22+.03*(k%3),.07*sin(k*1.)),.006,Color(.3,.45,.2),4)
		spun("cloth",turned(p+Vector3(.03*cos(k*1.),.22+.03*(k%3),.07*sin(k*1.))),[Vector2(0,-.01),Vector2(.045,.01),Vector2(.03,.035),Vector2(0,.04)],Color(.97,.96,.9),7)
	spun("glaze",turned(Vector3(-19.55,.78,-3.4)),[Vector2(.05,0),Vector2(.07,.1),Vector2(.045,.2)],Color(.35,.45,.55),8)
	box("veneer",Vector3(-19.86,0,-3.8),Vector3(-19.25,.78,-3.),Color(.7,.68,.66))
	# 파낸 물건을 넣은 유리장
	var shelf := Vector3(-15.4,0,-7.45)
	box("veneer",shelf-Vector3(.8,0,.35),shelf+Vector3(.8,.85,.35),Color(.75,.72,.7))
	box("cloth",shelf+Vector3(-.76,.85,-.31),shelf+Vector3(.76,.87,.31),Color(.5,.1,.1),false)
	var home := shelf+Vector3(0,.87,0)
	spun("glaze",turned(home+Vector3(-.5,0,0)),[Vector2(.04,0),Vector2(.1,.06),Vector2(.105,.08)],Color(.6,.68,.72),8)
	soft("dark",turned(home+Vector3(-.12,0,.02),18),Vector3(-.14,0,-.12),Vector3(.14,.03,.12),.01,Color(3.2,3.,2.8))
	soft("cloth",turned(home+Vector3(.26,0,.02),-20),Vector3(-.05,0,-.1),Vector3(.05,.055,.1),.02,Color(.75,.3,.28))
	soft("cloth",turned(home+Vector3(.42,0,.04),12),Vector3(-.05,0,-.1),Vector3(.05,.055,.1),.02,Color(.75,.3,.28))
	var cover := BoxMesh.new()
	cover.size = Vector3(1.58,.42,.66)
	show_mesh(cover,glass(Color(.8,.9,.95,.12)),Transform3D(Basis.IDENTITY,home+Vector3(0,.21,0)),false)
	block("tile",home+Vector3(-.79,0,-.33),home+Vector3(.79,.42,.33))
	model()

func photo(at: Transform3D,n: int) -> void:
	picture(at,Vector2(.92,.66),paint(Color(.5,.48,.42)))
	# 색 바랜 사진: 산, 지붕, 사람
	plank("cloth",at,Vector3(-.45,.02,.014),Vector3(.45,.32,.016),Color(.72,.7,.62))
	for i in 5:
		plank("cloth",at,Vector3(-.42+i*.17,-.12+.05*((i+n)%3),.016),Vector3(-.24+i*.17,.06+.05*((i+n)%3),.019),Color(.34,.32,.28)*(.8+.12*((i*n)%4)))
	for i in (n%3)+2:
		plank("cloth",at,Vector3(-.2+i*.11,-.3,.018),Vector3(-.14+i*.11,-.1-.02*(i%2),.021),Color(.2,.19,.17))
	plank("paper",at,Vector3(-.3,-.52,0),Vector3(.3,-.42,.01),Color(.9,.88,.8))

func model() -> void:
	var half := Vector2(1.35,.85)
	var top := MODEL+Vector3(0,.8,0)
	box("veneer",MODEL-Vector3(half.x,0,half.y),MODEL+Vector3(half.x,.72,half.y),Color(.7,.68,.66))
	box("dark",MODEL+Vector3(-half.x-.04,.72,-half.y-.04),MODEL+Vector3(half.x+.04,.8,half.y+.22),Color(1.8,1.6,1.4))
	# 앞으로 갈수록 낮아지는 비탈
	var ground := func(x: float,z: float) -> float: return .04+maxf(0.,(.62-z))*.24+.03*sin(x*3.+1.)+maxf(0.,-.4-z)*.7
	for i in 9:
		for k in 6:
			var p := []
			for c: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var x := lerpf(-half.x+.04,half.x-.04,(i+c.x)/9.)
				var z := lerpf(-half.y+.04,half.y-.04,(k+c.y)/6.)
				p.append(top+Vector3(x,ground.call(x,z),z))
			quad("leaf",p[0],p[1],p[2],p[3],Color(.42,.45,.28)*(.85+.1*((i*3+k)%3)) if k>0 else Color(.2,.3,.16),false,top-Vector3(0,1,0))
	for i in 5:
		var paint_ := paint(Color(1.,.8,.45),.0).duplicate() as ShaderMaterial
		paint_.set_shader_parameter("base",Color(.12,.11,.1))
		lights.append(paint_)
	for one: Array in HOUSES:
		house(top+Vector3(one[0],ground.call(one[0],one[1]),one[1]),one[2],one[3],lights[one[4]])
	# 골목과 계단, 맨 위의 신사
	for i in 11:
		var t := i/10.
		var x := sin(t*5.)*.42
		var z := lerpf(.72,-.52,t)
		plank("stone",turned(top+Vector3(x,ground.call(x,z)+.004,z),t*160.),Vector3(-.05,0,-.09),Vector3(.05,.012,.09),Color(1.1,1.08,1.))
	var hill := top+Vector3(.02,ground.call(.02,-.66)+.01,-.66)
	for x: float in [-.09,.09]:
		rod("cloth",hill+Vector3(x,0,.12),hill+Vector3(x*.9,.17,.12),.009,Color(.7,.16,.1),4)
	plank("cloth",turned(hill+Vector3(0,.16,.12)),Vector3(-.13,0,-.01),Vector3(.13,.022,.01),Color(.7,.16,.1))
	house(hill+Vector3(0,0,-.04),0.,1.1,paint(Color(.12,.11,.1)))
	for i in 9:
		var x := -1.2+i*.3
		if absf(x)>.2:
			spun("leaf",turned(top+Vector3(x,ground.call(x,-.72),-.72+.06*(i%2))),[Vector2(.08,0),Vector2(.05,.12),Vector2(0,.24)],Color(.16,.28,.14),6)
	# 단추 다섯과, 떼어 낸 자리 하나
	var names := ["入口","井戸","学校","上の段","段々畑","神社"]
	for i in 6:
		var p := MODEL+Vector3(-1.05+i*.42,.8,half.y+.12)
		plank("paper",turned(p),Vector3(-.13,0,-.005),Vector3(.13,.004,.075),Color(.9,.88,.8))
		var said := words(names[i],Transform3D(Basis(Vector3.RIGHT,-PI/2.),p+Vector3(0,.007,.035)),.05,Color(.15,.15,.15))
		said.shaded = false
		if i<5:
			spun("steel",turned(p+Vector3(0,0,-.055)),[Vector2(.035,0),Vector2(.033,.012)],Color.WHITE,8)
			spun("glaze",turned(p+Vector3(0,.012,-.055)),[Vector2(.025,0),Vector2(.022,.018),Vector2(0,.022)],Color(.85,.15,.12),8)
			buttons.append(p+Vector3(0,.03,-.055))
		else:
			# 드라이버로 비튼 자국과 빠져나온 전선
			spun("dark",turned(p+Vector3(0,.001,-.055)),[Vector2(.034,.0),Vector2(0,.002)],Color.WHITE,8)
			rod("cloth",p+Vector3(.0,.0,-.055),p+Vector3(.02,.04,-.045),.004,Color(.8,.15,.1),4)
			rod("cloth",p+Vector3(.0,.0,-.055),p+Vector3(-.018,.035,-.06),.004,Color(.2,.3,.8),4)
			buttons.append(p+Vector3(0,.03,-.055))
	block("wood",MODEL-Vector3(half.x+.04,0,half.y+.04),MODEL+Vector3(half.x+.04,.95,half.y+.2))

func house(at: Vector3,yaw: float,size: float,window_: ShaderMaterial) -> void:
	var home := turned(at,yaw)*Transform3D(Basis.from_scale(Vector3.ONE*size),Vector3.ZERO)
	plank("wood",home,Vector3(-.08,-.03,-.055),Vector3(.08,.07,.055),Color(1.3,1.15,1.))
	for side: float in [-1.,1.]:
		quad("dark",home*Vector3(-.1,.065,side*.085),home*Vector3(.1,.065,side*.085),home*Vector3(.085,.13,0),home*Vector3(-.085,.13,0),Color(2.6,2.7,3.),false,home*Vector3(0,.05,0))
	for x: float in [-.04,.035]:
		var flat := QuadMesh.new()
		flat.size = Vector2(.035,.03)*size
		show_mesh(flat,window_,home.orthonormalized()*Transform3D(Basis.IDENTITY,Vector3(x,.035,.0565)*size),false)

## 단추를 눌러 그 줄의 창에 불을 켠다.
func press_button(i: int) -> bool:
	if i>4:
		return false
	lights[i].set_shader_parameter("base",Color(1.,.8,.45))
	lights[i].set_shader_parameter("glow",2.2)
	return true

# --- 객실 복도 ---

func corridor() -> void:
	# 우리 방 앞
	for x: float in [29.35,38.,56.]:
		round_light(Vector3(x,UP+2.58,-11.3))
	var a := -12.09
	for i in 10:
		var x := 20.+i*HareResort.ROOM_WIDE
		# 문틀과 번호판, 문 앞의 작은 등
		for one: Array in [[.4,.48,0.,2.13],[1.42,1.5,0.,2.13],[.4,1.5,2.05,2.13]]:
			box("veneer",Vector3(x+one[0],UP+one[2],-10.58),Vector3(x+one[1],UP+one[3],-10.38),Color(.65,.63,.6),false)
		plate(turned(Vector3(x+1.78,UP+1.55,-10.5),180),Vector2(.22,.13),Color(.8,.68,.42),Color(.2,.12,.06),[[str(301+i),.08,.065]])
		if i!=2:
			spun("brass",Transform3D(Basis(Vector3.RIGHT,-PI/2.),Vector3(x+1.3,UP+1.,-10.56)),[Vector2(.03,0),Vector2(.035,.04),Vector2(0,.05)],Color.WHITE,6)
		if i%2==0 and i>0:
			sconce(turned(Vector3(x-.4,UP+1.85,-10.5),180),.42)
		# 산 쪽 창. 밤에는 까만 산에 불빛이 하나 있다.
		if i%2==1:
			mountain_window(turned(Vector3(x+.6,UP+1.55,a)),i)
	for z: float in [a,-10.52]:
		box("veneer",Vector3(20.1,UP,z-.02),Vector3(61.9,UP+.12,z+.02),Color(.6,.58,.55),false)
	# 구석의 자판기, 얼음 통, 쟁반을 내놓은 문 앞
	var at := turned(VEND+Vector3(0,0,.38))
	soft("glaze",at,Vector3(-.5,.06,-.36),Vector3(.5,1.83,.3),.02,Color(.2,.32,.5))
	glow(at*Transform3D(Basis.IDENTITY,Vector3(0,1.3,.303)),Vector2(.84,.86),Color(.93,.95,.93),1.1)
	for j in 3:
		for i in 7:
			spun("glaze",at*Transform3D(Basis.IDENTITY,Vector3(-.36+i*.12,.92+j*.29,.33)),[Vector2(.03,0),Vector2(.032,.13),Vector2(.013,.18),Vector2(0,.18)],Color.from_hsv(fmod((i+j*3)*.137,1.),.5,.8),6)
	plank("dark",at,Vector3(-.36,.2,.3),Vector3(.3,.42,.31))
	lump(at,Vector3(-.5,0,-.36),Vector3(.5,1.83,.33),"metal")
	lamp(VEND+Vector3(0,1.3,1.1),3.4,.8,Color(.85,.93,1.))
	var tray := Vector3(38.4,UP+.02,-10.95)
	plank("dark",turned(tray,12),Vector3(-.24,0,-.17),Vector3(.24,.02,.17),Color(2.,.5,.4))
	curry(tray+Vector3(-.08,.02,0))
	curry(tray+Vector3(.12,.02,.04))

func round_light(at: Vector3) -> void:
	spun("white",Transform3D(Basis(Vector3.RIGHT,PI),at),[Vector2(.17,-.02),Vector2(.16,.05),Vector2(0,.07)],Color(1.3,1.2,1.),8)
	lamp(at-Vector3(0,.25,0),5.5,1.3,Color(1.,.84,.62))

func mountain_window(at: Transform3D,n: int) -> void:
	picture(at,Vector2(1.5,1.1),night)
	var ridge := [.02,.14,.22,.17,.28,.2,.1]
	for i in 6:
		var x := -.75+i*.25
		quad("dark",at*Vector3(x,-.55,.016),at*Vector3(x+.25,-.55,.016),at*Vector3(x+.25,ridge[(i+1+n)%7],.016),at*Vector3(x,ridge[(i+n)%7],.016),Color(1.2,1.5,1.5),false,at*Vector3(x,0,-1))
	for x: float in [-.02]:
		plank("veneer",at,Vector3(x,-.55,.014),Vector3(x+.04,.55,.03),Color(.65,.63,.6))
	# 산 중턱에 켜진 단 하나의 불
	glow(at*Transform3D(Basis.IDENTITY,Vector3(.31-.05*n*.3,-.12,.0175)),Vector2(.022,.022),Color(1.,.8,.4),2.6)

static var night := HareResortKit.paint(Color(.035,.05,.1),.25)

# --- 직원 층 ---

## 세탁실: 줄지어 걸린 제복. 소매마다 흙이 묻어 있다.
func laundry() -> void:
	for z: float in [-3.4,-1.2]:
		rod("steel",Vector3(-13.6,LOW+1.9,z),Vector3(-5.4,LOW+1.9,z),.02)
		for x: float in [-13.6,-5.4]:
			rod("steel",Vector3(x,LOW,z),Vector3(x,LOW+1.9,z),.02)
		for i in 13:
			var at := turned(Vector3(-13.2+i*.6,LOW+1.02,z),dice.randf_range(-14.,14.)+90.)
			var tint := Color(.08,.33,.33) if i%4 else Color(.3,.1,.16)
			soft("cloth",at,Vector3(-.21,.0,-.05),Vector3(.21,.8,.05),.04,tint)
			for side: float in [-1.,1.]:
				soft("cloth",at*Transform3D(Basis(Vector3.BACK,side*.12),Vector3(side*.22,.76,0)),Vector3(-.05,-.62,-.05),Vector3(.05,0,.05),.03,tint*.9)
				soft("soil",at*Transform3D(Basis(Vector3.BACK,side*.12),Vector3(side*.22,.76,0)),Vector3(-.053,-.63,-.053),Vector3(.053,-.44,.053),.03,Color(1.6,1.25,1.))
	# 세탁기 넷과 흙물이 고인 배수구
	for i in 4:
		var at := turned(Vector3(-12.9+i*1.05,LOW,3.4),180)
		soft("white",at,Vector3(-.42,0,-.4),Vector3(.42,1.1,.4),.04)
		var face := at*Transform3D(Basis(Vector3.RIGHT,PI/2.),Vector3(0,.55,.4))
		spun("steel",face,[Vector2(.3,0),Vector2(.27,.04),Vector2(.22,.03)],Color.WHITE,8)
		spun("dark",face,[Vector2(.22,.02),Vector2(0,.03)],Color(2.4,1.7,1.2),8)
		lump(at,Vector3(-.42,0,-.4),Vector3(.42,1.1,.4),"metal")
	spun("dark",turned(Vector3(-11.3,LOW+.004,1.9)),[Vector2(.0,.004),Vector2(.9,.0)],Color(2.4,1.6,1.1),8)

## 창고: 주인이 찾아가지 않은 짐. 가방마다 이름과 사람 수를 적은 꼬리표가 있다.
func storage() -> void:
	for x: float in [7.2,10.2,13.]:
		for y: float in [.1,.85,1.6]:
			plank("steel",turned(Vector3(x,LOW,.0)),Vector3(-.3,y-.03,-3.2),Vector3(.3,y,3.2),Color(.75,.75,.75))
		for z: float in [-3.2,0.,3.2]:
			for s: float in [-.28,.28]:
				rod("steel",Vector3(x+s,LOW,z),Vector3(x+s,LOW+2.1,z),.016)
		lump(turned(Vector3(x,LOW,0.)),Vector3(-.3,0,-3.2),Vector3(.3,2.1,3.2),"metal")
		var z := -2.9
		while z<2.9:
			for y: float in [.1,.85]:
				if dice.randf()<.86:
					suitcase(turned(Vector3(x,LOW+y,z),90.+dice.randf_range(-9.,9.)),dice.randf_range(.42,.62))
			z += .66
		# 맨 위 칸에는 아이 것
		for i in 6:
			var p := Vector3(x,LOW+1.6,-2.6+i*1.05)
			match i%3:
				0:
					soft("cloth",turned(p,i*31.),Vector3(-.14,0,-.09),Vector3(.14,.36,.09),.05,Color.from_hsv(i*.21+x,.55,.7))
				1:
					for s: float in [-.05,.06]:
						soft("cloth",turned(p+Vector3(0,0,s),80.),Vector3(-.035,0,-.08),Vector3(.035,.06,.08),.02,Color(.85,.35,.4))
				_:
					spun("cloth",turned(p),[Vector2(.17,0),Vector2(.17,.015),Vector2(.09,.02),Vector2(.08,.1),Vector2(0,.12)],Color(.9,.82,.5),8)

func suitcase(at: Transform3D,tall: float) -> void:
	var tint := Color.from_hsv(dice.randf(),.45,dice.randf_range(.3,.65))
	soft("cloth",at,Vector3(-.2,.0,-.13),Vector3(.2,tall,.13),.03,tint)
	plank("dark",at,Vector3(-.07,tall,-.02),Vector3(.07,tall+.05,.02),Color(2.,2.,2.))
	plank("paper",at*Transform3D(Basis(Vector3.BACK,.2),Vector3(.1,tall-.04,.135)),Vector3(-.045,-.12,0),Vector3(.045,0,.004),Color(.95,.92,.8))
