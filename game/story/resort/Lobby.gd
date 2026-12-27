class_name HareResortLobby extends HareResortFurniture
## 로비와 현관. 방 껍데기는 Resort.gd 가 세우고 여기서는 천장 턱, 안내대, 의자, 화분, 표지판, 등을 놓는다.
## 로비는 x -14~14, z -21~-2, 천장 4.4m. 현관 문은 북쪽(z -21), 바다는 남쪽이다.
const HIGH := 4.4
const DROP := .42
const SEA := Color(.2,.33,.4)
const SAND := Color(.63,.54,.42)

func _ready() -> void:
	dice.seed = 5
	ceiling()
	walls()
	columns()
	front_desk()
	lounge()
	centre()
	entrance()
	signs()
	pour_all()
	var mirror := ReflectionProbe.new()
	mirror.position = Vector3(0,2.2,-11.5)
	mirror.size = Vector3(28.4,4.8,19.4)
	mirror.box_projection = true
	mirror.interior = true
	mirror.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	mirror.intensity = .8
	add_child(mirror)

# 벽을 따라 내려온 천장 턱과 그 위에 숨은 간접등, 가운데는 높은 천장.
func ceiling() -> void:
	var under := HIGH-DROP
	for one: Array in [[-13.9,-20.9,13.9,-18.2],[-13.9,-4.6,13.9,-2.12],[-13.9,-18.2,-10.2,-4.6],[10.2,-18.2,13.9,-4.6]]:
		box("board",Vector3(one[0],under,one[1]),Vector3(one[2],under+.12,one[3]),Color.WHITE,false)
	for one: Array in [[-10.2,-18.2,10.2,-18.14],[-10.2,-4.66,10.2,-4.6],[-10.2,-18.2,-10.14,-4.6],[10.14,-18.2,10.2,-4.6]]:
		box("veneer",Vector3(one[0],under-.02,one[1]),Vector3(one[2],under+.2,one[3]),Color.WHITE,false)
	var warm := Color(1.,.78,.5)
	for z: float in [-18.32,-4.48]:
		glow(Transform3D(Basis(Vector3.RIGHT,-PI/2.),Vector3(0,under+.17,z)),Vector2(20.3,.05),warm,2.4)
	for x: float in [-10.32,10.32]:
		glow(Transform3D(Basis(Vector3.RIGHT,-PI/2.),Vector3(x,under+.17,-11.4)),Vector2(.05,13.4),warm,2.4)
	for x: float in [-7.4,-2.5,2.5,7.4]:
		for z: float in [-17.6,-5.2]:
			lamp(Vector3(x,HIGH-.22,z),5.,1.1,Color(1.,.8,.56))
	for z: float in [-14.4,-11.4,-8.4]:
		for x: float in [-9.6,9.6]:
			lamp(Vector3(x,HIGH-.22,z),5.,.9,Color(1.,.8,.56))
	# 높은 천장의 나무 살
	var x := -9.9
	while x<9.95:
		box("veneer",Vector3(x,HIGH-.12,-17.8),Vector3(x+.05,HIGH-.02,-5.),Color(.95,.95,.95),false)
		x += .3
	for one: Array in [[-4.6,-14.4],[0.,-14.4],[4.6,-14.4],[-4.6,-9.6],[0.,-9.6],[4.6,-9.6]]:
		pendant(Vector3(one[0],HIGH-.12,one[1]))
	var n := 0
	for spot: Vector2 in [Vector2(-12.4,-18.6),Vector2(-12.4,-16.2),Vector2(-12.4,-13.8),Vector2(0,-19.6),Vector2(5.,-19.6),Vector2(-5.,-19.6),Vector2(9.6,-19.6),Vector2(12.1,-15.),Vector2(12.1,-12.),Vector2(12.1,-8.6),Vector2(-12.1,-10.),Vector2(-12.1,-5.),Vector2(-3.,-3.4),Vector2(2.7,-3.4),Vector2(6.,-3.4),Vector2(10.8,-3.4),Vector2(-8.4,-3.4)]:
		downlight(Vector3(spot.x,under,spot.y),3.2,50.,6.5,n in [0,2,3,8])
		n += 1
	dome(Vector3(-10.9,under,-12.4))
	dome(Vector3(11.4,under,-19.4))

func pendant(at: Vector3) -> void:
	rod("dark",at,at-Vector3(0,.75,0),.006,Color.WHITE,6)
	var shade := CylinderMesh.new()
	shade.top_radius = .3
	shade.bottom_radius = .34
	shade.height = .24
	shade.cap_top = false
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(.93,.87,.75)
	paint.emission_enabled = true
	paint.emission = Color(1.,.76,.47)
	paint.emission_energy_multiplier = .75
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	show_mesh(shade,paint,Transform3D(Basis.IDENTITY,at-Vector3(0,.87,0)),false)
	for y: float in [.752,.985]:
		spun("brass",Transform3D(Basis.IDENTITY,at-Vector3(0,y,0)),[Vector2(.302 if y<.8 else .341,0),Vector2(.307 if y<.8 else .346,0),Vector2(.307 if y<.8 else .346,.012),Vector2(.302 if y<.8 else .341,.012)],Color.WHITE,28)
	lamp(at-Vector3(0,1.05,0),7.5,1.7,Color(1.,.85,.66))

# 허리 높이까지 나무 판, 그 위는 벽지. 문 자리는 비운다.
func walls() -> void:
	var gaps := {"n":[[-1.2,1.2]],"w":[[-17.45,-16.55],[-6.2,-3.8]],"e":[[-13.1,-10.9]]}
	for side: String in gaps:
		var span: Array = [-13.9,13.9] if side=="n" else [-20.9,-2.1]
		var from: float = span[0]
		for cut: Array in gaps[side]+[[span[1],span[1]]]:
			panel(side,from,cut[0])
			if cut[1]>cut[0]:
				frame_door(side,cut[0],cut[1],2.1 if cut[1]-cut[0]<1. else 2.4)
			from = cut[1]

func on_wall(side: String,s: float,y: float,out: float) -> Vector3:
	return Vector3(s,y,-20.9+out) if side=="n" else (Vector3(-13.9+out,y,s) if side=="w" else Vector3(13.9-out,y,s))

func slab(kind: String,side: String,a: float,b: float,y0: float,y1: float,out: float,tint := Color.WHITE) -> void:
	var p := on_wall(side,a,y0,0.)
	var q := on_wall(side,b,y1,out)
	box(kind,p.min(q),p.max(q),tint,false)

func panel(side: String,a: float,b: float) -> void:
	if b-a<.05:
		return
	slab("veneer",side,a,b,.12,1.,.018)
	slab("darkstone",side,a,b,0.,.12,.024)
	slab("veneer",side,a,b,1.,1.045,.034,Color(.75,.75,.75))
	slab("veneer",side,a,b,HIGH-DROP-.09,HIGH-DROP,.03,Color(.8,.8,.8))

func frame_door(side: String,a: float,b: float,tall: float) -> void:
	slab("veneer",side,a-.09,a,0.,tall+.09,.045,Color(.7,.7,.7))
	slab("veneer",side,b,b+.09,0.,tall+.09,.045,Color(.7,.7,.7))
	slab("veneer",side,a,b,tall,tall+.09,.045,Color(.7,.7,.7))

func columns() -> void:
	for x: float in [-7.,7.]:
		for z: float in [-15.,-8.6]:
			box("marble",Vector3(x-.34,.14,z-.34),Vector3(x+.34,HIGH,z+.34))
			box("darkstone",Vector3(x-.37,0,z-.37),Vector3(x+.37,.14,z+.37))
			for y: float in [.14,2.55]:
				for c: Array in [[-.35,-.35,.35,-.34],[-.35,.34,.35,.35],[-.35,-.34,-.34,.34],[.34,-.34,.35,.34]]:
					box("brass",Vector3(x+c[0],y,z+c[1]),Vector3(x+c[2],y+.018,z+c[3]),Color.WHITE,false)

# 안내대: 손님 쪽 높은 돌 선반과 안쪽 낮은 책상, 뒤에는 열쇠함과 나무 벽.
func front_desk() -> void:
	var a := -19.2
	var b := -13.2
	box("veneer",Vector3(-12.62,.1,a),Vector3(-12.3,1.02,b))
	box("darkstone",Vector3(-12.6,0,a+.03),Vector3(-12.36,.1,b-.03))
	soft("darkstone",Transform3D.IDENTITY,Vector3(-12.72,1.02,a-.06),Vector3(-12.16,1.07,b+.06),.012)
	block("wood",Vector3(-12.72,0,a),Vector3(-12.2,1.07,b))
	soft("veneer",Transform3D.IDENTITY,Vector3(-13.12,.7,a+.05),Vector3(-12.6,.74,b-.05),.01)
	for z: float in [a+.02,b-.06]:
		box("veneer",Vector3(-13.12,0,z),Vector3(-12.6,.74,z+.04))
	glow(Transform3D(Basis(Vector3.UP,PI/2.),Vector3(-12.297,.99,(a+b)*.5)),Vector2(b-a-.1,.02),Color(1.,.76,.48),2.)
	lamp(Vector3(-11.9,.8,-17.6),2.2,.35,Color(1.,.76,.48))
	lamp(Vector3(-11.9,.8,-14.8),2.2,.35,Color(1.,.76,.48))
	for i in range(int((b-a)/.12)):
		box("veneer",Vector3(-12.3,.12,a+.03+i*.12),Vector3(-12.275,.96,a+.09+i*.12),Color(.82,.82,.82),false)
	# 단말기 둘, 전화, 종, 필기구
	for z: float in [-17.9,-14.6]:
		var at := turned(Vector3(-12.86,.74,z),-90)
		plank("dark",at,Vector3(-.12,0,-.07),Vector3(.12,.012,.09))
		rod("dark",at*Vector3(0,.01,0),at*Vector3(0,.16,0),.016)
		plank("dark",at*Transform3D(Basis(Vector3.RIGHT,-.12),Vector3(0,.12,.02)),Vector3(-.26,0,0),Vector3(.26,.31,.028))
		plank("dark",at,Vector3(-.2,0,.12),Vector3(.2,.015,.24),Color(1.6,1.6,1.6))
	var phone := turned(Vector3(-12.85,.74,-16.3),-90)
	soft("dark",phone,Vector3(-.09,0,-.1),Vector3(.09,.05,.1),.012,Color(2.,2.,2.))
	soft("dark",phone,Vector3(-.085,.05,-.09),Vector3(-.035,.085,.09),.015,Color(1.4,1.4,1.4))
	var bell := Transform3D(Basis.IDENTITY,Vector3(-12.36,1.07,-15.6))
	spun("dark",bell,[Vector2(0,0),Vector2(.045,0),Vector2(.045,.01),Vector2(.03,.014)])
	spun("brass",bell,[Vector2(.04,.012),Vector2(.038,.028),Vector2(.026,.042),Vector2(.008,.048),Vector2(.005,.056),Vector2(.0,.058)])
	var stand := turned(Vector3(-12.4,1.07,-17.1),90)
	plank("veneer",stand,Vector3(-.13,0,-.06),Vector3(.13,.012,.06))
	plate(stand*Transform3D(Basis(Vector3.RIGHT,-.25),Vector3(0,.09,0)),Vector2(.22,.15),Color(.95,.93,.88),Color(.16,.13,.1),[["チェックイン 15:00",.022,.05],["チェックアウト 10:00",.022,.095]])
	vase(Vector3(-12.42,1.07,-13.7))
	# 뒤 벽: 문(z -17) 옆으로 돌 벽과 열쇠함
	box("darkstone",Vector3(-13.9,1.045,-16.3),Vector3(-13.86,3.5,-13.2),Color.WHITE,false)
	box("darkstone",Vector3(-13.9,1.045,-20.4),Vector3(-13.86,3.5,-17.7),Color.WHITE,false)
	var said := words("フロント",turned(Vector3(-13.84,2.75,-14.75),90),.24,Color(.86,.72,.46))
	said.outline_size = 0
	words("FRONT",turned(Vector3(-13.84,2.47,-14.75),90),.09,Color(.86,.72,.46))
	keys(turned(Vector3(-13.86,1.25,-14.75),90))
	clock(turned(Vector3(-13.84,2.55,-19.05),90))
	for z: float in [-14.75,-19.05]:
		downlight(Vector3(-13.35,HIGH-DROP,z),1.1,40.,4.)
	chair(turned(Vector3(-13.35,0,-15.4),70))

func keys(at: Transform3D) -> void:
	plank("veneer",at,Vector3(-.92,0,0),Vector3(.92,.92,.02),Color(.7,.7,.7))
	for i in range(11):
		var x := -.92+i*.184
		plank("veneer",at,Vector3(x-.006,0,.02),Vector3(x+.006,.92,.16))
	for j in range(6):
		var y := j*.182
		plank("veneer",at,Vector3(-.92,y,.02),Vector3(.92,y+.012,.16))
	for i in range(10):
		for j in range(5):
			if dice.randf()<.62:
				var p := at*Transform3D(Basis(Vector3.FORWARD,dice.randf_range(-.08,.08)),Vector3(-.83+i*.184,j*.182+.012,.09))
				soft("brass",p,Vector3(-.018,0,-.05),Vector3(.018,.09,-.035),.004)
			if dice.randf()<.3:
				plank("paper",at,Vector3(-.88+i*.184,j*.182+.013,.05),Vector3(-.78+i*.184,j*.182+.1,.052),Color(.93,.91,.86))

func clock(at: Transform3D) -> void:
	var face := at*Transform3D(Basis(Vector3.RIGHT,PI/2.),Vector3.ZERO)
	spun("brass",face,[Vector2(.23,0),Vector2(.24,.03),Vector2(.225,.045),Vector2(.215,.03)],Color.WHITE,40)
	spun("paper",face,[Vector2(.22,.022),Vector2(0,.022)],Color(.94,.92,.86),32)
	for i in range(12):
		var turn := at*Transform3D(Basis(Vector3.FORWARD,i*TAU/12.),Vector3.ZERO)
		plank("dark",turn,Vector3(-.005 if i%3 else -.008,.16,.024),Vector3(.005 if i%3 else .008,.195,.027))
	for hand: Array in [[(15.+10./60.)/12.,.1,.009],[10./60.,.155,.006]]:
		plank("dark",at*Transform3D(Basis(Vector3.FORWARD,hand[0]*TAU),Vector3.ZERO),Vector3(-hand[2],-.02,.028),Vector3(hand[2],hand[1],.032))

func vase(at: Vector3) -> void:
	var home := Transform3D(Basis.IDENTITY,at)
	spun("glaze",home,[Vector2(0,0),Vector2(.05,0),Vector2(.085,.07),Vector2(.08,.13),Vector2(.035,.2),Vector2(.04,.225),Vector2(.032,.225)],Color(.3,.42,.43),24)
	for i in range(9):
		var out := Vector3(cos(i*2.4),0,sin(i*2.4))
		var top := at+Vector3(0,.42+dice.randf()*.18,0)+out*dice.randf_range(.05,.15)
		rod("leaf",at+Vector3(0,.2,0),top,.0025,Color(.25,.36,.15),5)
		for k in range(3):
			frond(at.lerp(top,.5+k*.15)+Vector3(0,.1,0),(out+Vector3.UP*.4+Vector3(dice.randf()-.5,0,dice.randf()-.5)).normalized(),Vector3.UP,.09,Color(.2,.36,.15))
		if i<6:
			blossom(top,(out*.5+Vector3.UP).normalized(),.05,Color(.93,.9,.84) if i%2 else Color(.86,.55,.5))

func chair(at: Transform3D) -> void:
	for i in range(5):
		var way := Vector3(cos(i*TAU/5.),0,sin(i*TAU/5.))
		rod("dark",at*Vector3(0,.09,0),at*(way*.25+Vector3(0,.05,0)),.014)
	rod("steel",at*Vector3(0,.08,0),at*Vector3(0,.44,0),.022)
	soft("cloth",at,Vector3(-.23,.43,-.22),Vector3(.23,.5,.22),.03,Color(.12,.13,.15),.012)
	soft("cloth",at*Transform3D(Basis(Vector3.RIGHT,-.12),Vector3(0,.58,-.22)),Vector3(-.21,0,-.03),Vector3(.21,.42,.03),.028,Color(.12,.13,.15))
	rod("dark",at*Vector3(0,.42,-.16),at*Vector3(0,.66,-.27),.014)

func lounge() -> void:
	# 깔개 위에 바다를 보는 긴 의자와 마주 놓은 의자. 마루로 나가는 문(x 6) 앞은 비운다.
	for one: Array in [[-4.4,SEA,true],[2.,SAND,false],[-10.4,SAND,false],[11.,SEA,false]]:
		var x: float = one[0]
		var cloth: Color = one[1]
		var wide := 2.35 if absf(x)<6. else 1.55
		box("rug",Vector3(x-wide,.002,-8.3),Vector3(x+wide,.012,-4.1),Color.WHITE,false)
		sofa(turned(Vector3(x,.01,-7.55)),3 if absf(x)<6. else 2,cloth)
		low_table(turned(Vector3(x,.01,-6.05)),Vector2(1.15 if absf(x)<6. else .8,.62))
		if absf(x)<6.:
			for way: float in [-1.,1.]:
				sofa(turned(Vector3(x+way*1.62,.01,-5.95+way*.06),-way*90.+way*7.),1,(SAND if cloth==SEA else SEA))
			magazines(Vector3(x+.22,.4,-6.0))
			sweets(Vector3(x-.3,.4,-6.1))
	for one: Array in [[-7.85,-8.6,1.95],[7.85,-8.6,2.1],[-13.2,-12.3,1.9],[13.3,-3.,2.1],[-13.3,-2.75,1.7],[-1.2,-8.3,1.55],[13.35,-14.2,1.8]]:
		palm(Vector3(one[0],0,one[1]),one[2],Color(.86,.84,.78) if one[2]>1.8 else Color(.27,.33,.35))
	# 창에서 드는 하늘빛
	for x: float in [-9.,-3.,3.,9.]:
		lamp(Vector3(x,2.3,-2.6),8.,.9,Color(.8,.9,1.)).add_to_group("resort_daylight")
	# 창가 커튼
	for one: Vector2 in [Vector2(-13.85,-12.75),Vector2(12.75,13.85)]:
		curtain(Vector3(one.x,HIGH-DROP-.02,-2.24),Vector3(one.y,HIGH-DROP-.02,-2.24),HIGH-DROP-.05,Color(.72,.66,.54))
	rod("brass",Vector3(-13.9,HIGH-DROP-.03,-2.24),Vector3(13.9,HIGH-DROP-.03,-2.24),.014)

# 로비 한가운데 둥근 탁자와 큰 꽃꽂이
func centre() -> void:
	var home := Transform3D(Basis.IDENTITY,Vector3(0,0,-12.))
	spun("rug",home,[Vector2(2.1,.001),Vector2(2.1,.012),Vector2(0,.012)],Color.WHITE,48)
	spun("veneer",home,[Vector2(0,.0),Vector2(.42,.012),Vector2(.42,.05),Vector2(.2,.09),Vector2(.11,.2),Vector2(.11,.55),Vector2(.24,.68),Vector2(.3,.7)],Color(.75,.75,.75),32)
	spun("darkstone",home,[Vector2(.3,.7),Vector2(.7,.7),Vector2(.72,.715),Vector2(.72,.735),Vector2(.705,.745),Vector2(0,.745)],Color.WHITE,48)
	lump(home,Vector3(-.55,0,-.55),Vector3(.55,.745,.55))
	var jar := Transform3D(Basis.IDENTITY,Vector3(0,.745,-12.))
	spun("glaze",jar,[Vector2(0,0),Vector2(.13,0),Vector2(.15,.02),Vector2(.24,.2),Vector2(.23,.32),Vector2(.12,.44),Vector2(.11,.48),Vector2(.14,.52),Vector2(.125,.52),Vector2(.1,.47)],Color(.2,.31,.34),36)
	for i in range(34):
		var out := Vector3(cos(i*2.4),0,sin(i*2.4))
		var lean := sqrt((i+.5)/34.)
		var top := jar.origin+Vector3(0,.5+(1.-lean*lean)*.75+dice.randf()*.12,0)+out*lean*.58
		var from := jar.origin+Vector3(0,.48,0)+out*.05
		rod("leaf",from,top,.005,Color(.24,.33,.14),5)
		for k in range(5):
			var way := (out.rotated(Vector3.UP,k*1.9)+Vector3.UP*.35).normalized()
			frond(from.lerp(top,.35+k*.13),way,(top-from).normalized(),.2+dice.randf()*.08,Color(.17,.31,.12).lerp(Color(.3,.42,.16),dice.randf()))
		if i%3!=2:
			var tint: Color = [Color(.94,.9,.82),Color(.88,.58,.5),Color(.93,.78,.42)][(i/3)%3]
			blossom(top,(out*lean+Vector3.UP*.7).normalized(),dice.randf_range(.055,.085),tint)

## 겹꽃 한 송이. 바깥 꽃잎은 눕고 안쪽은 선다.
func blossom(at: Vector3,up: Vector3,r: float,tint: Color) -> void:
	var x := up.cross(Vector3(.3,.1,.9)).normalized()
	var z := x.cross(up)
	for ring in range(3):
		for k in range(8-ring*2):
			var turn := (k+ring*.5)*TAU/(8-ring*2)
			var flat := x*cos(turn)+z*sin(turn)
			var out := (flat*(1.-ring*.3)+up*(.25+ring*.45)).normalized()
			var side := out.cross(up).normalized()*r*.34
			var a := at
			var b := at+out*r*.62*(1.-ring*.18)
			var c := at+out*r*(1.-ring*.18)-up*r*.12
			var made := pot("leaf",at)
			var n := (up+flat*.4).normalized()
			var one := tint*(.86+.07*ring)
			tri(made,one*.8,[a,b-side,b+side],[n,n,n])
			tri(made,one,[b-side,c-side*.5,b+side],[n,n,n])
			tri(made,one,[c-side*.5,c+side*.5,b+side],[n,n,n])

func magazines(at: Vector3) -> void:
	for i in range(4):
		var p := turned(at+Vector3(0,i*.006,0),dice.randf_range(-12,14)+(90 if i==3 else 0))
		plank("paper",p,Vector3(-.105,0,-.14),Vector3(.105,.006,.14),[Color(.2,.36,.45),Color(.85,.78,.62),Color(.62,.27,.2),Color(.9,.89,.85)][i])

func sweets(at: Vector3) -> void:
	var p := Transform3D(Basis.IDENTITY,at)
	spun("glaze",p,[Vector2(0,.004),Vector2(.1,.004),Vector2(.13,.03),Vector2(.135,.03),Vector2(.105,0),Vector2(0,0)],Color(.32,.24,.2),28)
	for i in range(7):
		soft("paper",turned(at+Vector3(cos(i*2.4)*.055,.006+i*.002,sin(i*2.4)*.055),i*50.),Vector3(-.02,0,-.012),Vector3(.02,.014,.012),.006,[Color(.8,.25,.2),Color(.95,.9,.8),Color(.3,.5,.35)][i%3])

func entrance() -> void:
	# 현관 바닥 깔개, 열어 둔 유리문, 우산꽂이, 짐수레, 안내지 꽂이
	box("dark",Vector3(-1.6,.001,-23.6),Vector3(1.6,.012,-21.3),Color(1.7,1.6,1.5),false)
	for i in range(28):
		box("dark",Vector3(-1.56,.012,-23.55+i*.08),Vector3(1.56,.017,-23.51+i*.08),Color(2.6,2.4,2.2),false)
	for z: float in [-23.96,-21.06]:
		for way: float in [-1.,1.]:
			var x := way*1.72
			var flat := BoxMesh.new()
			flat.size = Vector3(1.02,2.3,.012)
			var paint := StandardMaterial3D.new()
			paint.albedo_color = Color(.75,.88,.92,.2)
			paint.roughness = .04
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			show_mesh(flat,paint,Transform3D(Basis.IDENTITY,Vector3(x,1.17,z+.14)),false)
			for one: Array in [[-.54,0.,.54,.07],[-.54,2.3,.54,2.36],[-.54,.07,-.49,2.3],[.49,.07,.54,2.3]]:
				box("steel",Vector3(x+one[0],one[1],z+.12),Vector3(x+one[2],one[3],z+.16),Color.WHITE,false)
		box("steel",Vector3(-2.3,2.36,z+.1),Vector3(2.3,2.52,z+.2),Color.WHITE,false)
	for x: float in [-1.4,1.4]:
		downlight(Vector3(x,3.2,-22.5),1.6,52.,5.)
	umbrellas(Vector3(2.35,0,-20.45))
	trolley(turned(Vector3(-4.6,0,-20.15),4))
	leaflets(turned(Vector3(4.3,0,-20.72)))
	bench(turned(Vector3(8.9,0,-20.4)),1.9,SEA)
	palm(Vector3(-2.35,0,-20.4),1.75)
	palm(Vector3(6.9,0,-20.4),1.6,Color(.27,.33,.35))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://story/resort/sea_picture.gdshader")
	paint.set_shader_parameter("grain",grain[2])
	picture(turned(Vector3(8.9,2.05,-20.88)),Vector2(2.7,1.25),paint)
	var other := paint.duplicate() as ShaderMaterial
	other.set_shader_parameter("seed",3.7)
	other.set_shader_parameter("horizon",.6)
	for x: float in [-10.6,-7.6]:
		picture(turned(Vector3(x,2.05,-20.88)),Vector2(1.1,1.5),other if x<-9. else paint)
	for x: float in [-10.6,-7.6,8.2]:
		downlight(Vector3(x,HIGH-DROP,-20.1),1.8,38.,5.)

func umbrellas(at: Vector3) -> void:
	for y: float in [.06,.5]:
		for one: Array in [[-.3,-.16,.3,-.145],[-.3,.145,.3,.16],[-.3,-.145,-.285,.145],[.285,-.145,.3,.145]]:
			box("steel",at+Vector3(one[0],y,one[1]),at+Vector3(one[2],y+.018,one[3]),Color.WHITE,false)
	for x: float in [-.29,.29]:
		for z: float in [-.15,.15]:
			rod("steel",at+Vector3(x,0,z),at+Vector3(x,.52,z),.009)
	box("steel",at+Vector3(-.29,.02,-.15),at+Vector3(.29,.035,.15),Color(.7,.7,.7),false)
	lump(Transform3D(Basis.IDENTITY,at),Vector3(-.3,0,-.16),Vector3(.3,.52,.16),"metal")
	for i in range(5):
		var foot := at+Vector3(-.22+i*.11,.04,dice.randf_range(-.08,.08))
		var top := foot+Vector3(dice.randf_range(-.05,.05),.74,dice.randf_range(-.05,.05))
		var tint: Color = [Color(.09,.11,.2),Color(.8,.82,.82),Color(.09,.09,.1),Color(.35,.1,.12),Color(.8,.82,.82)][i]
		rod("steel",foot,top,.005,Color.WHITE,6)
		rod("cloth",foot+(top-foot)*.12,foot+(top-foot)*.82,.02,tint,8)
		rod("dark",top,top+Vector3(0,.09,0),.011,Color.WHITE,8)

func trolley(at: Transform3D) -> void:
	soft("rug",at,Vector3(-.55,.2,-.3),Vector3(.55,.235,.3),.01)
	for x: float in [-.5,.5]:
		for z: float in [-.26,.26]:
			rod("brass",at*Vector3(x,.22,z),at*Vector3(x,1.55,z),.016)
			spun("dark",at*Transform3D(Basis(Vector3.FORWARD,PI/2.),Vector3(x-.02,.075,z)),[Vector2(0,0),Vector2(.075,0),Vector2(.075,.04),Vector2(0,.04)],Color.WHITE,18)
			rod("steel",at*Vector3(x,.1,z),at*Vector3(x,.21,z),.012)
	for z: float in [-.26,.26]:
		var before := at*Vector3(-.5,1.55,z)
		for k in range(1,13):
			var p := at*Vector3(-cos(k/12.*PI)*.5,1.55+sin(k/12.*PI)*.28,z)
			rod("brass",before,p,.016)
			before = p
	rod("brass",at*Vector3(0,1.83,-.26),at*Vector3(0,1.83,.26),.014)
	lump(at,Vector3(-.55,0,-.3),Vector3(.55,.24,.3),"metal")
	lump(at,Vector3(-.55,0,-.3),Vector3(-.47,1.6,.3),"metal")
	lump(at,Vector3(.47,0,-.3),Vector3(.55,1.6,.3),"metal")
	# 실려 있는 여행 가방 둘
	for one: Array in [[Vector3(-.2,.24,0),Vector3(.44,.66,.26),Color(.16,.24,.3)],[Vector3(.27,.24,.02),Vector3(.36,.5,.22),Color(.5,.2,.14)]]:
		var c: Vector3 = one[0]
		var s: Vector3 = one[1]
		soft("plastic",at,c+Vector3(-s.x*.5,.04,-s.z*.5),c+Vector3(s.x*.5,s.y,s.z*.5),.045,one[2])
		for k in range(5):
			var x := lerpf(-s.x*.36,s.x*.36,k/4.)
			soft("plastic",at,c+Vector3(x-.012,.09,-s.z*.5-.006),c+Vector3(x+.012,s.y-.05,s.z*.5+.006),.006,(one[2] as Color)*.85)
		rod("dark",at*(c+Vector3(-.08,s.y+.02,0)),at*(c+Vector3(.08,s.y+.02,0)),.011)

func leaflets(at: Transform3D) -> void:
	plank("veneer",at,Vector3(-.42,0,-.14),Vector3(.42,1.5,-.11))
	for x: float in [-.42,.4]:
		plank("veneer",at,Vector3(x,0,-.14),Vector3(x+.02,1.5,.12))
	lump(at,Vector3(-.42,0,-.14),Vector3(.42,1.5,.12))
	for j in range(4):
		var y := .35+j*.28
		plank("veneer",at,Vector3(-.4,y,-.11),Vector3(.4,y+.012,.1-j*.03))
		for i in range(6):
			var lean := at*Transform3D(Basis(Vector3.RIGHT,-.22),Vector3(-.335+i*.134,y+.012,.045-j*.03))
			var tint := Color.from_hsv(dice.randf(),dice.randf_range(.25,.6),dice.randf_range(.5,.9))
			plank("paper",lean,Vector3(-.055,0,0),Vector3(.055,.21,.012),Color(.93,.92,.87))
			plank("paper",lean,Vector3(-.05,.07,.012),Vector3(.05,.2,.013),tint)

func signs() -> void:
	var at := turned(Vector3(13.88,1.95,-15.3),-90)
	plate(at,Vector2(1.5,1.35),Color(.2,.14,.1),Color(.92,.84,.68),[["館内のご案内",.1,.17],["3F",.09,.42,.14],["客室",.075,.42,.42],["1F",.09,.62,.14],["ロビー・フロント・売店",.075,.62,.42],["B1",.09,.82,.14],["キッズひろば・レストラン・プール",.06,.82,.42],["階段は右手です",.055,1.13]])
	way_out(turned(Vector3(0,2.72,-20.86)))
	way_out(turned(Vector3(13.86,2.75,-12.),-90))
	var shop := words("売店",turned(Vector3(-13.84,2.78,-5.),90),.2,Color(.86,.72,.46))
	shop.outline_size = 0
	sconce(turned(Vector3(13.88,1.95,-9.4),-90))
	sconce(turned(Vector3(13.88,1.95,-6.4),-90))
	sconce(turned(Vector3(-13.88,1.95,-11.),90))
	extinguisher(turned(Vector3(13.78,0,-10.2),-90))
	extinguisher(turned(Vector3(-13.78,0,-9.6),90))
