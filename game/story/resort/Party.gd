class_name HareResortParty extends HareResortFurniture
## 개관 2주년 잔치로 꾸민 로비. 로비와 같은 자리에 겹쳐 세운다.
const TABLES := [Vector2(5.2,-13.6),Vector2(-5.2,-12.2),Vector2(6.2,-9.0),Vector2(-4.2,-8.6)]

func _ready() -> void:
	dice.seed = 12
	banner()
	for at: Vector2 in TABLES:
		table(Vector3(at.x,0,at.y))
	buffet()
	stage()
	pour_all()

## 천장에서 늘어뜨린 천. 가운데가 조금 처진다.
func banner() -> void:
	var z := -15.6
	var last := Vector3.INF
	for i in 13:
		var x := lerpf(-3.4,3.4,i/12.)
		var p := Vector3(x,3.52-.1*sin(i/12.*PI),z+.03*sin(i*1.3))
		if last!=Vector3.INF:
			quad("cloth",last,p,p-Vector3(0,.62,0),last-Vector3(0,.62,0),Color(.62,.1,.1),false)
		last = p
	words("開館二周年　感謝の集い",turned(Vector3(0,3.1,z-.05),180),.3,Color(.97,.9,.66))
	words("開館二周年　感謝の集い",Transform3D(Basis.IDENTITY,Vector3(0,3.1,z+.05)),.3,Color(.97,.9,.66))
	for x: float in [-3.4,3.4]:
		rod("brass",Vector3(x,3.52,z),Vector3(x,4.2,z),.008)

## 서서 먹는 높은 상. 흰 보를 씌워 다리 쪽을 묶었다.
func table(at: Vector3) -> void:
	spun("cloth",Transform3D(Basis.IDENTITY,at),[Vector2(.34,.0),Vector2(.2,.34),Vector2(.13,.55),Vector2(.24,.8),Vector2(.4,1.),Vector2(.42,1.05),Vector2(.0,1.055)],Color(.93,.91,.86),12)
	block("vinyl",at+Vector3(-.36,0,-.36),at+Vector3(.36,1.05,.36))
	spun("cloth",Transform3D(Basis.IDENTITY,at),[Vector2(.15,.52),Vector2(.165,.55),Vector2(.15,.58)],Color(.62,.1,.1),10)
	for i in 5:
		var a := i*TAU/5.+dice.randf()*.5
		var p := at+Vector3(cos(a)*.27,1.055,sin(a)*.27)
		if i%2:
			beer(p,dice.randf_range(.03,.09))
		else:
			dish(p,i)

func beer(at: Vector3,full: float) -> void:
	spun("glaze",Transform3D(Basis.IDENTITY,at),[Vector2(.022,0),Vector2(.026,full)],Color(.86,.58,.14),6)
	spun("glaze",Transform3D(Basis.IDENTITY,at),[Vector2(.026,full),Vector2(.027,full+.018),Vector2(0,full+.02)],Color(.95,.93,.86),6)

func dish(at: Vector3,n: int) -> void:
	spun("glaze",Transform3D(Basis.IDENTITY,at),[Vector2(.05,0),Vector2(.095,.016),Vector2(.09,.018),Vector2(0,.008)],Color(.92,.92,.9),10)
	for k in 4:
		var p := at+Vector3(cos(k*1.7+n)*.045,.012,sin(k*1.7+n)*.045)
		soft("cloth",turned(p,k*50.),Vector3(-.018,0,-.012),Vector3(.018,.022,.012),.006,[Color(.85,.45,.3),Color(.93,.9,.82),Color(.3,.42,.16),Color(.72,.5,.2)][(k+n)%4])

## 벽 쪽 긴 음식상
func buffet() -> void:
	var low := Vector3(8.2,0,-17.6)
	box("cloth",low,low+Vector3(4.4,.78,.8),Color(.93,.91,.86))
	box("cloth",low+Vector3(-.04,.6,-.04),low+Vector3(4.44,.79,.84),Color(.62,.1,.1))
	for i in 6:
		var at := low+Vector3(.45+i*.7,.79,.4)
		if i%3==1:
			# 뚜껑을 반쯤 연 은색 그릇
			plank("steel",Transform3D(Basis.IDENTITY,at),Vector3(-.24,0,-.2),Vector3(.24,.14,.2))
			plank("steel",Transform3D(Basis(Vector3.RIGHT,-.9),at+Vector3(0,.15,-.2)),Vector3(-.24,0,0),Vector3(.24,.02,.36),Color(1.2,1.2,1.2))
			plank("cloth",Transform3D(Basis.IDENTITY,at),Vector3(-.21,.12,-.17),Vector3(.21,.145,.17),Color(.55,.32,.1))
		else:
			spun("glaze",Transform3D(Basis.IDENTITY,at),[Vector2(.1,0),Vector2(.24,.03),Vector2(0,.02)],Color(.9,.9,.88),12)
			for k in 9:
				var p := at+Vector3(cos(k*2.4)*.022*k,.03,sin(k*2.4)*.022*k)
				soft("cloth",turned(p,k*40.),Vector3(-.03,0,-.02),Vector3(.03,.035,.02),.01,[Color(.9,.5,.36),Color(.95,.93,.85),Color(.75,.2,.16)][(k+i)%3])
	words("カレーライス",Transform3D(Basis(Vector3.RIGHT,-.3),low+Vector3(1.15,.86,.79)),.06,Color(.2,.12,.08))

## 마이크를 세운 낮은 단
func stage() -> void:
	box("carpet",Vector3(-1.6,0,-20.3),Vector3(-4.6,.16,-18.9),Color(1.6,.5,.45))
	var at := Vector3(-3.1,.16,-19.2)
	spun("dark",Transform3D(Basis.IDENTITY,at),[Vector2(.13,0),Vector2(.13,.02),Vector2(0,.03)],Color.WHITE,8)
	rod("steel",at,at+Vector3(0,1.38,0),.01)
	rod("dark",at+Vector3(0,1.38,0),at+Vector3(0,1.46,.1),.026)
