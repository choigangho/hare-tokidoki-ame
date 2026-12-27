extends HareStoryTroupe
## 사장이 나온다. 안내대에서 실랑이하는 등 뒤로 노인 하나가 바닥의 흙 발자국을 읽으며 걸어온다.
## 누구의 눈: 바닥. 안 보여 주는 것: 사장이라는 말(직원의 허리가 대신 말한다). 소리: 직원이 말을 멈추면 슬리퍼 소리만 남는다.
## 자르는 때: 노인이 흙을 싼 손수건을 주머니에 넣고 돌아간 뒤, 지워진 한 자국을 보고.
const DOOR := Vector3(0,0,-20.6)
const STAND := Vector3(-11.35,0,-16.2)
const LOW := 14.6
const UP := 31.6
const WIDE := 35.6
## 발자국을 닦는 자리까지의 거리
const STOP := 10.30
var foyer := HareStoryFoyer.new()
var prints: Array[Node3D] = []
var wiped: Node3D
var cloth: MeshInstance3D
var way := Vector3.ZERO

func set_stage() -> void:
	add_child(foyer)
	add_child(stage)
	way = (STAND-DOOR).normalized()
	length = 48.
	trail()
	var turn := rad_to_deg(atan2(way.x,way.z))
	# 주인공. 산에서 막 돌아와 구두가 흙투성이다.
	var p := cast("father",STAND,-90.)
	for part: String in ["shoe","sole"]:
		(p.person.materials[part] as ShaderMaterial).set_shader_parameter("mud",1.)
		(p.person.materials[part] as ShaderMaterial).set_shader_parameter("tone",Color("5b3d25"))
	p.path = [[0.,STAND,-90.],[12.6,STAND,-90.],[13.6,STAND,turn+180.,1]]
	p.plant = [[0.,1.]]
	feet(p,0.,STAND,-90.)
	var back := Basis(Vector3.UP,deg_to_rad(turn+180.))
	p.steps.l.append([13.3,STAND+back*Vector3(.11,0,.03),turn+188.])
	p.steps.r.append([13.0,STAND+back*Vector3(-.11,0,-.04),turn+172.])
	p.bend = {"spine_01":[[0.,Vector3(9,0,0)],[12.6,Vector3(9,0,0)],[13.4,Vector3(2,0,0)]]}
	p.hold.r = [[0.,12.4,.4,func(_t: float) -> Vector3: return Vector3(-12.02,1.10,-16.42)]]
	p.hold.l = [[0.,12.4,.4,func(_t: float) -> Vector3: return Vector3(-12.02,1.10,-15.92)]]
	p.grip.r = [[0.,.1],[12.8,.5]]
	p.grip.l = [[0.,.1],[12.8,.5]]
	p.look = [[0.,12.4,.01,func(_t: float) -> Vector3: return spot("staff")],[12.9,99.,.4,func(t: float) -> Vector3: return spot("boss").lerp(STAND+Vector3(.25,.05,-.15),fade(t,42.6,.9))]]
	var m := cast("mother",STAND+Vector3(-.12,0,1.15),-100.,"Idle_Loop",.9)
	m.plant = [[0.,1.]]
	feet(m,0.,STAND+Vector3(-.12,0,1.15),-100.,.06)
	m.path = [[0.,STAND+Vector3(-.12,0,1.15),-100.],[13.2,STAND+Vector3(-.12,0,1.15),-100.],[14.4,STAND+Vector3(-.12,0,1.15),130.,1]]
	m.steps.l.append([14.2,STAND+Vector3(-.16,0,1.10),136.])
	m.steps.r.append([13.8,STAND+Vector3(-.06,0,1.22),124.])
	# 두 손을 가슴 앞에 모으고 있다.
	for one: Array in [["l",1.],["r",-1.]]:
		m.hold[one[0]] = [[-1.,99.,.01,func(_t: float) -> Vector3: return m.spot("spine_03")+m.person.global_basis.orthonormalized()*Vector3(one[1]*.035,-.10,.20)]]
		m.grip[one[0]] = [[0.,.9]]
	m.look = [[0.,13.4,.01,func(_t: float) -> Vector3: return spot("staff")],[13.8,43.4,.4,func(_t: float) -> Vector3: return spot("boss")],[43.8,99.,.4,func(_t: float) -> Vector3: return p.person.global_position+Vector3(.3,.1,-.1)]]
	# 직원. 말하다 말고 등 뒤를 보고, 허리를 접어 끝까지 펴지 않는다.
	var desk := Vector3(-13.30,0,-16.25)
	var s := cast("staff",desk,90.,"Idle_Loop",.3)
	s.plant = [[0.,1.]]
	feet(s,0.,desk,90.,.07)
	s.look = [[0.,7.7,.01,func(_t: float) -> Vector3: return spot("father")],[7.9,9.6,.18,func(_t: float) -> Vector3: return Vector3(-4.,1.4,-19.)]]
	s.bend = {"spine_01":[[7.7,Vector3(7,0,0)],[8.1,Vector3(-3,0,0)],[9.5,Vector3(-3,0,0)],[10.4,Vector3(46,0,0)]],"spine_03":[[9.5,Vector3.ZERO],[10.4,Vector3(20,0,0)]],"Head":[[9.5,Vector3.ZERO],[10.4,Vector3(14,0,0)]]}
	for one: Array in [["l",1.],["r",-1.]]:
		s.hold[one[0]] = [[-1.,7.8,.25,func(t: float) -> Vector3: return Vector3(-12.78,1.02+.02*sin(t*2.6),-16.25-one[1]*(.12+.03*sin(t*1.9)))],[8.2,99.,.3,func(_t: float) -> Vector3: return s.spot("pelvis")+s.person.global_basis.orthonormalized()*Vector3(one[1]*.20,-.10,.04)]]
		s.grip[one[0]] = [[0.,.25]]
	old_man(turn)
	say(1.4,3.6,"staff","카메라 담당자가 퇴근을 해서요.")
	say(4.2,5.8,"father","그럼 경찰 부르겠습니다.")
	say(6.4,7.75,"staff","아니, 저희도 지금 최대한")
	say(11.4,12.8,"boss","보여 드려.")
	say(28.9,31.1,"boss","산 쪽으로 갔다 오셨나 봐요.")
	say(33.4,34.4,"father","…예?")
	shots = [
		[0.,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-10.42,1.52,-15.50),"to":Vector3(-13.1,1.27,-16.32),"fov":36.,"blur":0.,"shake":.35,"dark":1.-fade(t,0.,.5)}],
		[LOW,func(_t: float,_k: float) -> Dictionary: return {"eye":STAND+Vector3(-.56,.21,.98),"to":Vector3(-8.4,.42,-17.25),"fov":40.,"blur":0.,"shake":.08}],
		[UP,func(_t: float,k: float) -> Dictionary: return {"eye":DOOR+way*(STOP+.05)+Vector3(0,.92,0),"to":STAND+Vector3(0,1.42,.12),"fov":lerpf(33.,31.,k),"blur":0.,"shake":.2}],
		[WIDE,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-2.3,3.3,-18.4),"to":Vector3(-9.0,.30,-16.9),"fov":46.,"blur":0.,"shake":.08,"dark":float(t>length-.08)}]]
	var here := "res://story/scenes/boss/sound/"
	cues = [[0.,here+"hall.ogg",-12.],[24.,here+"hall.ogg",-12.],[23.7,here+"wipe.ogg",-9.],[26.8,here+"fold.ogg",-14.]]
	for k in 15:
		cues.append([7.2+k*.84,here+"slip%d.ogg" % (k%3),-15.+k*.65])
	for k in 14:
		cues.append([WIDE+.5+k*.84,here+"slip%d.ogg" % (k%3),-8.-k*.8])

# 슬리퍼를 신은 노인. 뒷짐을 지고 발자국을 하나씩 보며 온다.
func old_man(turn: float) -> void:
	var halt := DOOR+way*STOP
	var b := cast("boss",DOOR,turn,"Walk_Loop",.2)
	b.clips = [[-1.,"Walk_Loop",.2,.62,.1],[20.3,"Idle_Loop",0.,.7,.5],[WIDE,"Walk_Loop",.3,.62,.01]]
	b.path = [[7.,DOOR+way*.3,turn],[19.4,halt-way*.55,turn],[20.6,halt,turn,1],[WIDE-.01,halt,turn],[WIDE,halt-way*.2,turn+180.],[WIDE+13.,DOOR+way*1.2,turn+184.]]
	b.plant = [[20.2,0.],[20.7,1.],[WIDE-.01,1.],[WIDE,0.]]
	var face := Basis(Vector3.UP,deg_to_rad(turn))
	b.steps.l = [[0.,halt+face*Vector3(.13,0,.10),turn+12.]]
	b.steps.r = [[0.,halt+face*Vector3(-.13,0,-.12),turn-10.]]
	b.sink = [[21.2,Vector3.ZERO],[23.,Vector3(0,-.63,.02)],[27.,Vector3(0,-.63,.02)],[28.3,Vector3(0,-.56,-.06)],[WIDE-.01,Vector3(0,-.56,-.06)],[WIDE,Vector3.ZERO]]
	b.bend = {"spine_01":[[20.6,Vector3(8,0,0)],[23.,Vector3(58,0,0)],[26.8,Vector3(58,0,0)],[28.3,Vector3(17,0,0)],[WIDE-.01,Vector3(17,0,0)],[WIDE,Vector3(8,0,0)]],"spine_03":[[21.2,Vector3(6,0,0)],[23.,Vector3(30,-12,0)],[26.8,Vector3(30,-12,0)],[28.3,Vector3(6,0,0)]]}
	b.look = [[0.,27.4,.01,func(t: float) -> Vector3: return b.place(t).origin+way*1.0],[27.7,WIDE-.02,.5,func(_t: float) -> Vector3: return spot("father")]]
	var hip := func(side: float) -> Vector3: return b.spot("pelvis")+b.person.global_basis.orthonormalized()*Vector3(side*.045,.04,-.17)
	b.hold.l = [[-1.,20.8,.5,func(_t: float) -> Vector3: return hip.call(1.)],[22.,WIDE-.02,.6,func(t: float) -> Vector3: return halt+face*Vector3(.22,.36,.20).lerp(Vector3(.17,.56,.26),fade(t,27.,1.2))]]
	b.hold.r = [[-1.,21.,.5,func(_t: float) -> Vector3: return hip.call(-1.)],[22.4,WIDE-.02,.7,func(t: float) -> Vector3: return rub(t)],
		[WIDE,WIDE+2.4,.01,func(t: float) -> Vector3: return b.spot("pelvis")+b.person.global_basis.orthonormalized()*Vector3(-.20,.02-.05*fade(t,WIDE+.8,.8),.12)]]
	b.grip.r = [[0.,.5],[22.,.5],[23.,.35],[26.8,.35],[27.4,.8]]
	b.grip.l = [[0.,.5],[23.,.2]]

func rub(t: float) -> Vector3:
	var at := wiped.global_position+Vector3(0,.055,0)
	var side := way.cross(Vector3.UP)
	at += (way*sin((t-23.4)*4.6)*.075+side*sin((t-23.4)*2.3)*.03)*fade(t,23.4,.2)*(1.-fade(t,26.3,.3))
	# 닦은 자리를 가운데로 모아 접어 무릎 앞으로 가져온다.
	return at.lerp(DOOR+way*(STOP+.34)+Vector3(0,.52,0)-side*.05,fade(t,26.7,.9))

func trail() -> void:
	# 구두 앞창과 굽이 따로 찍힌 발자국. 문에서 멀어질수록 옅다. 안쪽이 -X, 코가 +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector2(0,.062),Vector2(.047,.092),1.],[Vector2(.004,-.092),Vector2(.034,.040),1.]]:
		for k in 14:
			for a: float in [-1.,k,k+1.]:
				var on := Vector2(cos(a*TAU/14.),sin(a*TAU/14.)) if a>=0. else Vector2.ZERO
				var q: Vector2 = part[0]+on*(part[1] as Vector2)
				q.x -= .020*maxf(q.y,0.)*4.*maxf(on.x,0.)*.3
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x,0,q.y))
	var sole := st.commit()
	var side := way.cross(Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 18:
		var mat := stage.plain(Color(.17,.105,.06,lerpf(.95,.62,i/18.)),.95)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var node := MeshInstance3D.new()
		node.mesh = sole
		node.material_override = mat
		var left := -1. if i%2==0 else 1.
		node.transform = Transform3D(Basis(Vector3.UP,atan2(way.x,way.z)-left*.12).scaled(Vector3(-left,1,1)),DOOR+way*(.35+i*.615)+side*left*.095+Vector3(0,.004,0))
		stage.add_child(node)
		prints.append(node)
		# 떨어진 흙 부스러기
		for k in 5:
			var big := rng.randf_range(.005,.016)
			stage.box(node.position+Vector3(rng.randf_range(-.12,.12),big*.3,rng.randf_range(-.12,.12)),Vector3(big,big*.7,big),mat,rng.randf()*TAU).reparent(node)
	wiped = prints[17]
	cloth = stage.box(Vector3.ZERO,Vector3(.12,.012,.15),stage.plain(Color(.86,.85,.80),.9))

func act(t: float) -> void:
	# 올려다보는 컷은 노인의 눈이다.
	people.boss.person.visible = t<UP or t>=WIDE
	pose_all(t)
	cloth.visible = t>22.6 and t<WIDE+1.6
	var h := (people.boss as HareStoryActing).frame("middle_01_r")
	cloth.global_transform = Transform3D(Basis(Vector3.UP,atan2(way.x,way.z)).scaled(Vector3.ONE.lerp(Vector3(.6,2.2,.55),fade(t,26.7,.9))),h.origin+Vector3(0,-.035,0)*(1.-fade(t,26.7,.9)))
	var gone_ := fade(t,23.5,2.9)
	wiped.visible = gone_<.98
	for part in wiped.find_children("*","MeshInstance3D",true,false)+[wiped]:
		((part as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = .62*(1.-gone_)
