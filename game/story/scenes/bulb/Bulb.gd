extends HareStoryTroupe
## 정원에서 구근을 심는 할아버지와 아들. 처음에는 구덩이 바닥에서 올려다보고, 덮인 뒤에는 흙 위의 손만 본다.
## 누구의 눈: 묻히는 것. 기억에 남을 것: 흙을 두 번 토닥이는 손(첫날 밤의 남자, 신사의 사장과 똑같은 손짓, 똑같은 소리).
## 안 보여 주는 것: 이 사람이 누구인지. 같은 올려다보기는 신사와 끝에서 다시 나온다.
## 리조트를 숨기고 틀기 때문에 정원만 따로 짓는다. 자리는 리조트와 같다.
const BED := HareResortGrounds.Y+.2
const PIT := Vector3(-19.62,BED,15.36)
const DEEP := .30
const TOP := 18.4
const PAT := 21.4

class Patch extends HareResortGrounds:
	## 땅바닥. 밑에서 올려다볼 때는 가린다.
	var low: Array[Node] = []
	func _ready() -> void:
		pass
	func lay() -> void:
		dice.seed = 77
		garden()
		var kinds := []
		for key: Array in pots:
			kinds.append(key[0])
		var first := get_child_count()
		pour_all()
		for i in kinds.size():
			if kinds[i] in ["soil","grass","dark","darkstone","stone"]:
				low.append(get_child(first+i))

var patch := Patch.new()
var bulb := Node3D.new()
var hole := Node3D.new()
var clods: Array[Array] = []
var lid: Array[Array] = []
var mound: MeshInstance3D
var soil: StandardMaterial3D

func set_stage() -> void:
	add_child(stage)
	patch.lay()
	add_child(patch)
	sky()
	soil = stage.plain(Color(.16,.105,.070),1.)
	pit()
	length = 33.6
	var b := cast("boss",PIT+Vector3(-.02,-.2,.50),180.,"Crouch_Idle_Loop")
	b.bend = {"spine_01":[[0.,Vector3(26,0,0)],[TOP-.1,Vector3(26,0,0)],[TOP,Vector3(18,0,0)]],"spine_03":[[0.,Vector3(22,0,0)],[TOP-.1,Vector3(22,0,0)],[TOP,Vector3(16,0,0)]]}
	b.look = [[0.,3.2,.01,func(_t: float) -> Vector3: return PIT],[3.4,12.6,.5,func(_t: float) -> Vector3: return spot("child")],[12.8,99.,.6,func(_t: float) -> Vector3: return PIT]]
	b.hold.r = [[-1.,15.4,.01,func(t: float) -> Vector3: return PIT+Vector3(-.25,.05,.06).lerp(Vector3(-.005,-.03,.06),fade(t,12.8,1.7)-fade(t,14.6,.8))],[15.41,TOP-.02,.35,func(t: float) -> Vector3: return PIT+Vector3(-.19+.09*sin((t-15.4)*3.6),.03,.08)],
		[TOP-.01,99.,.01,func(t: float) -> Transform3D: return flat(PIT+press(t,-1.),-1.)]]
	b.hold.l = [[-1.,15.,.01,func(_t: float) -> Vector3: return PIT+Vector3(.27,.07,.16)],[15.01,TOP-.02,.35,func(t: float) -> Vector3: return PIT+Vector3(.19-.09*sin((t-15.2)*3.6),.03,.08)],[TOP-.01,99.,.01,func(t: float) -> Transform3D: return flat(PIT+press(t,1.),1.)]]
	b.grip.r = [[0.,.8],[14.5,.8],[14.8,.2]]
	b.grip.l = [[0.,.25]]
	var c := cast("child",PIT+Vector3(.50,-.2,.36),222.,"Crouch_Idle_Loop",.4)
	c.bend = {"spine_01":[[0.,Vector3(13,0,0)],[TOP-.1,Vector3(13,0,0)],[TOP,Vector3(24,0,0)],[24.4,Vector3(24,0,0)],[25.2,Vector3(38,0,0)],[27.2,Vector3(38,0,0)],[28.,Vector3(18,0,0)]],"spine_03":[[0.,Vector3(20,0,0)]]}
	c.look = [[0.,99.,.01,func(t: float) -> Vector3: return PIT.lerp(spot("boss"),fade(t,1.,.4)-fade(t,6.6,.5)+fade(t,9.4,.4)-fade(t,12.4,.5))]]
	# 할아버지가 하는 대로 따라 토닥인다.
	c.hold.r = [[24.2,27.4,.6,func(t: float) -> Transform3D: return flat(PIT+Vector3(.13,.085+.05*(1.-taps(t,25.6)),.03),-1.,Vector3(-.75,0,-.65))]]
	c.grip.r = [[0.,.6],[24.4,.05]]
	say(1.,2.9,"child","할아버지, 꽃을 왜 묻어요?")
	say(3.8,6.8,"boss","구근은 가을에 묻어야 해요. 그래야 봄에 뭐가 나오지.")
	say(7.8,9.5,"child","깜깜한데 안 무서워요?")
	say(10.2,12.4,"boss","셋을 같이 묻으면 괜찮아.")
	say(27.4,28.4,"boss","잘하네.")
	say(29.2,30.8,"child","봄에 또 와도 돼요?")
	say(31.4,33.,"boss","그럼. 계속 있어도 돼.")
	shots = [
		[0.,func(t: float,k: float) -> Dictionary: return {"eye":PIT+Vector3(.02,-DEEP+.035,-.035),"to":PIT+Vector3(.15,.60,.36),"fov":lerpf(82.,78.,k),"blur":0.,"shake":.10,"dark":maxf(1.-fade(t,0.,.8),fade(t,TOP-.9,.6))}],
		# 얼굴은 화면 밖에 있다. 흙과 손뿐
		[TOP,func(t: float,k: float) -> Dictionary: return {"eye":PIT+Vector3(.34,.44,-.86).lerp(Vector3(.30,.40,-.78),k),"to":PIT+Vector3(.03,.045,.04),"fov":31.,"blur":0.,"shake":.12,"dark":maxf(1.-fade(t,TOP,.35),float(t>length-.12))}]]
	var here := "res://story/scenes/bulb/sound/"
	cues = [[0.,here+"garden.ogg",-2.],[30.,here+"garden.ogg",-2.],[13.4,"cloth_soft",0.],[14.5,"crumbs",0.],[15.5,"soil_fall",-4.],[16.2,"soil_fall",-1.],[16.9,"soil_fall",1.],[17.5,"soil_fall",2.],[19.,"dig_hand",-6.],[20.,"dig_hand",-7.],[PAT,"pat",0.],[25.6,"pat",-9.]]

## 토닥임 두 번. 소리(pat)의 두 박자와 같은 0.44초 사이. 1 이면 닿았다.
func taps(t: float,at: float) -> float:
	return maxf(exp(-pow((t-at)/.10,2.)),exp(-pow((t-at-.44)/.10,2.)))

## 손바닥을 아래로 편 손. at 은 손목
func flat(at: Vector3,side: float,ahead := Vector3(0,0,-1)) -> Transform3D:
	var fingers := (ahead+Vector3(-side*.38 if ahead.x==0. else 0.,-.16,0)).normalized()
	var x := Vector3.UP
	fingers = (fingers-x*fingers.dot(x)*.4).normalized()
	x = (x-fingers*x.dot(fingers)).normalized()
	var turn := Basis(x,fingers,x.cross(fingers))
	if side>0.:
		turn.x = -turn.x
		turn.z = -turn.z
	return Transform3D(turn,at)

func press(t: float,side: float) -> Vector3:
	# 흙을 두 번 그러모으고, 멈췄다가, 두 번 토닥이고, 손을 거둔다.
	var rake := (sin((t-TOP-.2)*TAU/1.1)*.5+.5)*(1.-fade(t,PAT-1.1,.4))
	var out := lerpf(.085,.20,rake)
	var up := lerpf(.055,.135,fade(t,PAT-.7,.4))-.055*taps(t,PAT)
	return Vector3(side*out*(1.-.35*fade(t,PAT-.8,.4)),up,.12+.05*rake).lerp(Vector3(side*.30,.10,.42),fade(t,PAT+1.6,1.2))

func pit() -> void:
	# 아래에서만 보이는 구덩이 벽. 뿌리와 돌이 비어져 나와 있다.
	stage.add_child(hole)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var n := 18
	var ring := []
	for r in 7:
		var row := []
		for i in n:
			var a := TAU*i/n
			var wide := lerpf(.115,.215,pow(r/6.,.8))*rng.randf_range(.92,1.08)
			row.append(PIT+Vector3(cos(a)*wide,lerpf(-DEEP,.045,r/6.)+rng.randf_range(-.008,.008),sin(a)*wide))
		ring.append(row)
	for r in 6:
		for i in n:
			var j := (i+1)%n
			for p: Vector3 in [ring[r][i],ring[r+1][i],ring[r+1][j],ring[r][i],ring[r+1][j],ring[r][j]]:
				tool.add_vertex(p)
	tool.generate_normals()
	var wall := MeshInstance3D.new()
	wall.mesh = tool.commit()
	var dirt := stage.plain(Color(.19,.125,.085),1.)
	dirt.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = dirt
	hole.add_child(wall)
	var pale := stage.plain(Color(.46,.36,.25),.9)
	var grey := stage.plain(Color(.34,.32,.29),.8)
	for i in 16:
		var a := rng.randf()*TAU
		var up := rng.randf_range(.08,.27)
		var at := PIT+Vector3(cos(a),0,sin(a))*lerpf(.12,.20,up/.3)+Vector3(0,up-DEEP,0)
		if i%3==0:
			stage.box(at,Vector3.ONE*rng.randf_range(.012,.030),grey,a).reparent(hole,false)
		else:
			var root := stage.box(at,Vector3(.0035,rng.randf_range(.04,.10),.0035),pale)
			root.rotation = Vector3(rng.randf_range(-1.,1.),a,rng.randf_range(-1.,1.))
			root.reparent(hole,false)
	# 떨어지는 흙과, 눈앞에 쌓여 하늘을 막는 흙
	for i in 90:
		var one := stage.box(Vector3.ZERO,Vector3(1,.8,1.1)*rng.randf_range(.010,.034),soil,rng.randf()*TAU)
		clods.append([one,15.45+rng.randf()*2.2,Vector3(rng.randf_range(-.15,.15),0,rng.randf_range(-.15,.15)),rng.randf_range(2.,9.)])
	for i in 70:
		var a := i*2.4
		var r := .012*sqrt(i)*1.25
		var one := stage.box(PIT+Vector3(cos(a)*r,-DEEP+.105+.0006*i,sin(a)*r-.01),Vector3(1,.7,1.2)*rng.randf_range(.022,.036),soil,rng.randf()*TAU)
		one.rotation.x = rng.randf_range(-.5,.5)
		lid.append([one,15.75+1.75*pow(1.-i/70.,.7)+rng.randf()*.25])
	# 덮은 뒤의 둥근 흙
	var heap := SphereMesh.new()
	heap.radius = .175
	heap.height = .10
	heap.radial_segments = 14
	heap.rings = 5
	heap.is_hemisphere = false
	mound = MeshInstance3D.new()
	mound.mesh = heap
	mound.material_override = soil
	mound.position = PIT
	stage.add_child(mound)
	for i in 46:
		var a := i*2.4
		var r := .035*sqrt(i)
		var crumb := stage.box(PIT+Vector3(cos(a)*r,.049*sqrt(maxf(0.,1.-pow(minf(r/.175,1.),2.)))+.001,sin(a)*r),Vector3(1,.7,1.2)*rng.randf_range(.008,.019),soil,rng.randf()*TAU)
		crumb.set_meta("home",crumb.position)
		crumb.add_to_group("heap")
		crumb.reparent(mound,false)
		crumb.position = crumb.get_meta("home")-PIT
	stage.add_child(bulb)
	var skin := stage.plain(Color(.50,.29,.15),.55)
	for row: Array in [[Vector3.ZERO,.036,.066],[Vector3(0,.032,0),.016,.046]]:
		var ball := SphereMesh.new()
		ball.radius = row[1]
		ball.height = row[2]
		ball.radial_segments = 9
		ball.rings = 5
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.position = row[0]
		node.material_override = skin
		bulb.add_child(node)
	for i in 6:
		stage.box(Vector3(cos(i*1.05)*.010,-.040,sin(i*1.05)*.010),Vector3(.0025,.026,.0025),pale).reparent(bulb,false)

## 리조트의 늦가을 낮(Resort.gd 의 hour(1))과 같은 빛
func sky() -> void:
	stage.day(Color(1.,.95,.86),1.5,Vector3(-.78,.75,0))

func act(t: float) -> void:
	pose_all(t)
	var under := t<TOP
	hole.visible = under
	mound.visible = not under
	for one: Node3D in patch.low:
		one.visible = not under
	# 두드릴 때마다 조금씩 내려앉는다.
	mound.scale = Vector3(1.,1.-.10*fade(t,PAT,.08)-.08*fade(t,PAT+.44,.08)-.03*fade(t,25.6,.5),1.)
	bulb.visible = under
	var palm: Vector3 = (people.boss as HareStoryActing).spot("middle_01_r")+Vector3(0,-.045,-.02)
	bulb.position = palm.lerp(PIT+Vector3(-.035,-DEEP+.085,.045),fade(t,14.45,.22))
	bulb.rotation = Vector3(.25,0,-.2)
	for row: Array in clods:
		var k: float = t-row[1]
		var one: MeshInstance3D = row[0]
		one.visible = under and k>0. and k<.42
		one.position = PIT+(row[2] as Vector3)*(1.-k*.7)+Vector3(0,.10-4.9*k*k*.55,0)
		one.rotation = Vector3(k*float(row[3]),k*3.,0)
	for row: Array in lid:
		(row[0] as MeshInstance3D).visible = under and t>row[1]
