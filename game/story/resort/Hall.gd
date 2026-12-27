class_name HareResortHall extends HareResortFurniture
## 놀이방 앞 복도와 계단실. 껍데기는 Resort.gd 가 세운다.
## 복도는 x -14~14, z -8~-5, 천장 3m. 북쪽(z -8)은 놀이방 유리벽, 남쪽(z -5)은 식당으로 트여 있다.
const FLOOR := HareResort.KIDS
const HIGH := FLOOR+3.
const FLOORS := {HareResort.STAFF:"B2",HareResort.KIDS:"B1",HareResort.ROAD:"1F",4.6:"2F",7.8:"3F"}

func _ready() -> void:
	dice.seed = 9
	ceiling()
	trims()
	shoes()
	machines()
	notices()
	stairwell()
	pour_all()

func ceiling() -> void:
	box("board",Vector3(-13.9,HIGH-.08,-7.9),Vector3(13.9,HIGH-.02,-5.),Color.WHITE,false)
	for i in range(9):
		downlight(Vector3(-12.+i*3.,HIGH-.08,-6.5),2.6,56.,5.,i in [0,4,8])
	for x: float in [-9.,-3.,3.,9.]:
		lamp(Vector3(x,HIGH-.7,-6.4),5.,.55,Color(1.,.86,.68))
	dome(Vector3(-7.5,HIGH-.08,-7.2))
	dome(Vector3(12.4,HIGH-.08,-5.6))

func trims() -> void:
	# 북쪽 벽 두 토막, 양 끝 벽, 남쪽 벽 두 토막의 허리판과 손잡이 봉
	for one: Array in [[-13.9,-8.98,-7.9,1.],[8.98,13.9,-7.9,1.],[-13.9,-11.08,-5.1,-1.],[11.08,13.9,-5.1,-1.]]:
		var z: float = one[2]
		var out: float = one[3]
		board(Vector3(one[0],FLOOR,z),Vector3(one[1],FLOOR,z+out*.018))
		if out<0.:
			rail(Vector3(one[0]+.1,FLOOR+.86,z+out*.07),Vector3(one[1]-.1,FLOOR+.86,z+out*.07),Vector3(0,0,-out*.06))
	board(Vector3(-13.9,FLOOR,-7.9),Vector3(-13.882,FLOOR,-5.1))
	board(Vector3(13.882,FLOOR,-7.9),Vector3(13.9,FLOOR,-7.4))
	board(Vector3(13.882,FLOOR,-5.6),Vector3(13.9,FLOOR,-5.1))
	# 식당과 나누는 낮은 칸막이와 화초. 사이사이로 드나든다.
	for x: float in [-8.4,-2.8,2.8,8.4]:
		box("veneer",Vector3(x-1.3,FLOOR,-4.96),Vector3(x+1.3,FLOOR+.62,-4.6))
		soft("darkstone",Transform3D.IDENTITY,Vector3(x-1.33,FLOOR+.62,-4.99),Vector3(x+1.33,FLOOR+.65,-4.57),.008)
		box("soil",Vector3(x-1.2,FLOOR+.65,-4.88),Vector3(x+1.2,FLOOR+.66,-4.68),Color.WHITE,false)
		for i in range(15):
			var at := Vector3(x-1.12+i*.16,FLOOR+.66,-4.78+dice.randf_range(-.05,.05))
			for k in range(9):
				var turn := k*2.4+dice.randf()
				var way := Vector3(cos(turn)*.6,dice.randf_range(.7,1.5),sin(turn)*.6).normalized()
				frond(at,way,Vector3(-sin(turn),.1,cos(turn)),dice.randf_range(.18,.34),Color(.16,.3,.11).lerp(Color(.34,.46,.2),dice.randf()))

func board(a: Vector3,b: Vector3) -> void:
	var p := a.min(b)
	var q := a.max(b)
	box("veneer",Vector3(p.x,FLOOR+.1,p.z),Vector3(q.x,FLOOR+.95,q.z),Color.WHITE,false)
	var grow := Vector3(.012 if q.x-p.x<.1 else 0.,0,.012 if q.z-p.z<.1 else 0.)
	box("darkstone",Vector3(p.x,FLOOR,p.z)-grow*.4,Vector3(q.x,FLOOR+.1,q.z)+grow*.4,Color.WHITE,false)
	box("veneer",Vector3(p.x,FLOOR+.95,p.z)-grow,Vector3(q.x,FLOOR+.99,q.z)+grow,Color(.75,.75,.75),false)

func rail(a: Vector3,b: Vector3,back: Vector3) -> void:
	rod("veneer",a,b,.019,Color(.85,.85,.85),12)
	var count := maxi(2,ceili(a.distance_to(b)/1.1)+1)
	for i in range(count):
		var p := a.lerp(b,lerpf(.04,.96,i/float(count-1)))
		rod("steel",p,p-Vector3(0,.045,0),.007,Color.WHITE,8)
		rod("steel",p-Vector3(0,.045,0),p-Vector3(0,.045,0)+back,.007,Color.WHITE,8)

# 신발장: 칸마다 신발이 들었거나 비었다. 아이 신발이 많다.
func shoes() -> void:
	var at := turned(Vector3(-11.45,FLOOR,-7.7))
	var wide := 4.4
	var h := wide*.5
	var deep := .34
	plank("veneer",at,Vector3(-h,0,-.16),Vector3(h,1.2,-.14))
	for i in range(17):
		var x := -h+i*wide/16.
		plank("veneer",at,Vector3(x-.008,.04,-.14),Vector3(x+.008,1.2,deep-.16))
	for j in range(6):
		plank("veneer",at,Vector3(-h-.01,.04+j*.232,-.14),Vector3(h+.01,.056+j*.232,deep-.155))
	box("dark",Vector3(-11.45-h,FLOOR,-7.8),Vector3(-11.45+h,FLOOR+.04,-7.56),Color.WHITE,false)
	lump(at,Vector3(-h,0,-.16),Vector3(h,1.2,deep-.15))
	for i in range(16):
		for j in range(5):
			if dice.randf()<.3:
				var small := j<3
				var tint: Color = [Color(.75,.2,.22),Color(.2,.36,.62),Color(.92,.9,.86),Color(.9,.6,.68),Color(.15,.15,.17),Color(.93,.75,.25)][dice.randi()%6]
				for way: float in [-1.,1.]:
					shoe(at*turned(Vector3(-h+(i+.5)*wide/16.+way*.056,.057+j*.232,.02),dice.randf_range(-7,7)),.155 if small else .24,tint)
	# 매트 위에 벗어 둔 작은 신발 한 켤레. 하나는 옆으로 누웠다.
	shoe(turned(Vector3(-8.35,FLOOR+.004,-7.25),18),.155,Color(.2,.36,.62))
	shoe(Transform3D(Basis(Vector3.UP,-.5)*Basis(Vector3.BACK,1.35),Vector3(-8.13,FLOOR+.034,-7.16)),.155,Color(.2,.36,.62))
	bench(turned(Vector3(-7.4,FLOOR,-5.35),180),1.5,Color(.62,.3,.2))

func shoe(at: Transform3D,long: float,tint: Color) -> void:
	var w := long*.19
	soft("plastic",at,Vector3(-w,0,-long*.5),Vector3(w,long*.11,long*.5),w*.45,Color(.9,.89,.86))
	soft("cloth",at,Vector3(-w*.92,long*.08,-long*.02),Vector3(w*.92,long*.3,long*.48),w*.8,tint)
	for way: float in [-1.,1.]:
		soft("cloth",at,Vector3(minf(way*w*.55,way*w*.92),long*.08,-long*.47),Vector3(maxf(way*w*.55,way*w*.92),long*.36,long*.12),w*.17,tint)
	soft("cloth",at,Vector3(-w*.9,long*.08,-long*.49),Vector3(w*.9,long*.38,-long*.36),w*.25,tint)

# 서쪽 끝의 음료 자판기 둘과 재활용 통
func machines() -> void:
	for one: Array in [[-7.2,Color(.86,.87,.86),0],[-6.05,Color(.2,.32,.5),4]]:
		var at := turned(Vector3(-13.5,FLOOR,one[0]),90)
		vending(at,one[1],one[2])

func vending(at: Transform3D,tint: Color,start: int) -> void:
	soft("glaze",at,Vector3(-.52,.06,-.36),Vector3(.52,1.83,.36),.02,tint)
	soft("dark",at,Vector3(-.48,0,-.32),Vector3(.48,.08,.32),.01)
	lump(at,Vector3(-.52,0,-.36),Vector3(.52,1.83,.36),"metal")
	# 불 켜진 진열창과 세 줄 음료
	glow(at*Transform3D(Basis.IDENTITY,Vector3(-.03,1.29,.362)),Vector2(.86,.9),Color(.93,.95,.93),1.15)
	plank("steel",at,Vector3(-.47,.82,.355),Vector3(.41,.84,.44))
	for j in range(3):
		var y := .86+j*.3
		plank("steel",at,Vector3(-.46,y-.012,.362),Vector3(.4,y,.43))
		for i in range(9):
			var spot := at*Transform3D(Basis.IDENTITY,Vector3(-.41+i*.095,y,.398))
			var hue := Color.from_hsv(fmod((i/2+j*3+start)*.137,1.),.65 if (i+j)%4 else .1,.75)
			if j==0:
				spun("glaze",spot,[Vector2(0,0),Vector2(.03,0),Vector2(.033,.008),Vector2(.033,.105),Vector2(.027,.118),Vector2(0,.116)],hue,14)
			else:
				spun("glaze",spot,[Vector2(0,0),Vector2(.032,0),Vector2(.033,.13),Vector2(.028,.16),Vector2(.013,.185),Vector2(.013,.205),Vector2(0,.205)],hue,14)
				spun("paper",spot,[Vector2(.0142,.188),Vector2(.0142,.208),Vector2(0,.208)],Color(.92,.92,.9),12)
			plank("dark",at,Vector3(-.43+i*.095,y-.045,.43),Vector3(-.39+i*.095,y-.018,.436))
			glow(at*Transform3D(Basis.IDENTITY,Vector3(-.41+i*.095,y-.032,.4375)),Vector2(.022,.012),Color(.3,.75,.95),1.)
	var cover := BoxMesh.new()
	cover.size = Vector3(.88,.94,.008)
	var clear := StandardMaterial3D.new()
	clear.albedo_color = Color(.9,.95,1.,.08)
	clear.roughness = .03
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	show_mesh(cover,clear,at*Transform3D(Basis.IDENTITY,Vector3(-.03,1.3,.455)),false)
	# 돈 넣는 곳, 거스름돈, 꺼내는 곳
	plank("steel",at,Vector3(.2,.5,.36),Vector3(.4,.76,.372))
	plank("dark",at,Vector3(.24,.7,.372),Vector3(.36,.708,.375))
	plank("dark",at,Vector3(.33,.6,.372),Vector3(.338,.64,.375))
	glow(at*Transform3D(Basis.IDENTITY,Vector3(.28,.655,.3745)),Vector2(.08,.022),Color(.9,.25,.12),1.)
	plank("dark",at,Vector3(-.4,.2,.36),Vector3(.2,.42,.366))
	plank("dark",at,Vector3(-.39,.24,.366),Vector3(.19,.41,.375),Color(2.4,2.4,2.4))
	var said := words("つめた〜い",at*Transform3D(Basis.IDENTITY,Vector3(-.2,.79,.362)),.04,Color(.1,.35,.65))
	said.shaded = false
	lamp(at*Vector3(0,1.3,.8),2.6,.5,Color(.9,.96,1.))

func notices() -> void:
	# 놀이방 어귀 위의 이름판과 약속판
	var name_at := turned(Vector3(0,HIGH-.24,-7.88))
	plate(name_at,Vector2(2.6,.3),Color(.95,.9,.76),Color(.15,.35,.55),[["キッズひろば",.2,.15]])
	plate(turned(Vector3(11.2,FLOOR+1.62,-7.88)),Vector2(1.15,1.05),Color(.96,.94,.86),Color(.2,.24,.3),[["おやくそく",.12,.15],["くつを ぬいで あそんでね",.062,.34],["おとなの ひとと いっしょにね",.062,.47],["ボールを そとに ださないでね",.062,.6],["たべものは もちこまないでね",.062,.73],["ご利用時間 9:00〜20:00",.055,.92]])
	extinguisher(turned(Vector3(9.6,FLOOR,-7.78)))
	way_out(turned(Vector3(13.86,HIGH-.32,-6.5),-90))
	plate(turned(Vector3(-11.45,FLOOR+1.75,-7.88)),Vector2(1.5,.3),Color(.2,.14,.1),Color(.92,.84,.68),[["くつばこ",.15,.15]])
	palm(Vector3(12.9,FLOOR,-7.45),1.75)
	palm(Vector3(-13.35,FLOOR,-5.4),1.35,Color(.27,.33,.35))
	for x: float in [-12.6,12.6]:
		sconce(turned(Vector3(x,FLOOR+1.9,-5.12),180),.6)

# 계단실: 층 번호, 벽 손잡이, 난간대, 벽 등
func stairwell() -> void:
	var levels := HareResort.LEVELS
	for i in range(levels.size()):
		var y: float = levels[i]
		var next: float = levels[i+1] if i+1<levels.size() else 10.6
		var sign_at := turned(Vector3(19.88,y+1.75,-10.6),-90)
		plate(sign_at,Vector2(.62,.62),Color(.2,.14,.1),Color(.92,.84,.68),[[FLOORS[y],.3,.31]])
		way_out(turned(Vector3(17.,y+2.35 if next-y>2.9 else y+2.2,-5.12),180)) if y==HareResort.ROAD else null
		for one: Vector3 in [Vector3(18.4,next-.22,-8.),Vector3(18.6,next-.22,-16.)]:
			round_light(one)
		# 벽 허리판
		box("veneer",Vector3(19.87,y+.1,-20.9),Vector3(19.89,y+.95,-5.1),Color.WHITE,false)
		box("darkstone",Vector3(19.865,y,-20.9),Vector3(19.89,y+.1,-5.1),Color.WHITE,false)
		box("veneer",Vector3(19.855,y+.95,-20.9),Vector3(19.89,y+.99,-5.1),Color(.75,.75,.75),false)
		if i>0:
			rod("veneer",Vector3(17.27,y+1.,-20.9),Vector3(17.27,y+1.,-13.2),.024,Color(.85,.85,.85),12)
			var z := -20.8
			while z<-13.1:
				rod("steel",Vector3(17.27,y,z),Vector3(17.27,y+1.,z),.014,Color.WHITE,8)
				z += 1.27
		if i+1<levels.size():
			slope_rails(y,next)

func slope_rails(low: float,high: float) -> void:
	var half := roundi((high-low)/.32)
	var rise := (high-low)/(half*2)
	var run := minf(.33,6./half)
	var start := -13.2
	var turn := low+half*rise
	rail(Vector3(14.18,low+.9,start),Vector3(14.18,turn+.9,start-half*run),Vector3(-.07,0,0))
	rail(Vector3(15.57,low+.9,start-.3),Vector3(15.57,turn+.9,start-half*run),Vector3(.07,0,0))
	rail(Vector3(15.83,turn+.9,start-half*run),Vector3(15.83,high+.9,start-.3),Vector3(-.07,0,0))

func round_light(at: Vector3) -> void:
	var shade := SphereMesh.new()
	shade.radius = .19
	shade.height = .14
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(.95,.93,.88)
	paint.emission_enabled = true
	paint.emission = Color(1.,.88,.7)
	paint.emission_energy_multiplier = 1.4
	show_mesh(shade,paint,Transform3D(Basis.IDENTITY,at),false)
	spun("brass",Transform3D(Basis(Vector3.RIGHT,PI),at),[Vector2(.185,0),Vector2(.2,0),Vector2(.2,-.03),Vector2(0,-.03)],Color.WHITE,28)
	lamp(at-Vector3(0,.25,0),8.,2.4,Color(1.,.88,.7))
