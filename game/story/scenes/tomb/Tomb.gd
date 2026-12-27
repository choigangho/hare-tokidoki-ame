extends HareStoryTroupe
## 2시 14분. 5년 전 이 방. 카메라는 움직이지 않고 자르지도 않는다.
## 기억에 남을 것: 이불 위에 놓인 창문 모양 불빛이 아래에서부터 줄어들다 없어지는 것. 아무도 깨지 않고, 아이만 본다.
## 누구의 눈: 방. 안 보여 주는 것: 무너지는 산, 방이 부서지는 것. 방은 멀쩡한 채로 묻힌다.
## 누구 이야기인지: 엄마가 아이를 "치사"라고 한 번 부른다. 블로그에 적힌 그 아이다.
## 소리: 코 고는 소리와 시계가 흙보다 먼저 있고 흙보다 오래 남는다. 자르는 때: 꼬마전구가 나가고 시계만 세 번 친 뒤.
const WAKE := 1.6
const EARTH := 6.
const FULL := 15.5
const OUT := 21.
## 누운 차례는 지금의 이불방(Below.gd)과 같다. 깨는 아이의 자리는 나중에 내가 눕는 자리다.
const WHO := ["guest_lady2","bucho","village_girl","guest_judge","clerk"]
var room := HareTombRoom.new()
var night: OmniLight3D
var street: SpotLight3D
var bead: MeshInstance3D
var cord := Node3D.new()
var crumbs: Array[Array] = []

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.42,.50,.72),.16)
	room.then = true
	room.mud = 0.
	add_child(room)
	length = 24.
	outdoors()
	# 천장에서 내려온 갓등. 꼬마전구만 켜 두었다.
	cord.position = Vector3(.98,2.4,-.35)
	stage.add_child(cord)
	var hang := func(at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
		var one := stage.box(at,size,mat)
		one.reparent(cord,false)
		return one
	hang.call(Vector3(0,-.32,0),Vector3(.012,.64,.012),stage.plain(Color(.08,.07,.06)))
	hang.call(Vector3(0,-.66,0),Vector3(.44,.05,.44),stage.plain(Color(.50,.44,.34),.9))
	hang.call(Vector3(0,-.70,0),Vector3(.36,.03,.36),stage.plain(Color(.62,.58,.48),.9))
	hang.call(Vector3(.10,-.88,0),Vector3(.004,.34,.004),stage.plain(Color(.6,.57,.5)))
	bead = hang.call(Vector3(0,-.735,0),Vector3(.035,.045,.035),stage.plain(Color(1.,.56,.22),1.,0.,3.))
	night = stage.bulb(Vector3.ZERO,Color(1.,.55,.24),.55,4.6,true)
	night.reparent(cord,false)
	night.position = Vector3(0,-.82,0)
	for i in WHO.size():
		var a := cast(WHO[i],Vector3.ZERO,0.)
		var turn: float = [24.,-30.,0.,38.,-8.][i]
		a.bend = {"Head":[[0.,Vector3(0,turn,0)]]}
		for one: Array in [["l",1.],["r",-1.]]:
			a.hold[one[0]] = [[-1.,99.,.01,func(_t: float) -> Vector3: return Vector3(one[1]*.17,.80,.10)]]
		# 자는 사람은 신을 신지 않는다. 이불 속은 솜으로 채워 발치가 비지 않게 한다.
		for part: String in ["shoe","sole"]:
			if a.person.materials.has(part):
				a.person.materials[part].set_shader_parameter("tone",Color("b98a6e"))
		var small := i==2
		var puff := SphereMesh.new()
		puff.radius = .5
		puff.height = 1.
		puff.radial_segments = 12
		puff.rings = 6
		var stuffed := MeshInstance3D.new()
		stuffed.mesh = puff
		stuffed.material_override = HareRough.coat(HareRough.LOOKS[["cloth","mat","paper","red","mat"][i]])
		stuffed.scale = Vector3(.90,.40 if small else .52,1.25 if small else 1.75)
		stuffed.position = Vector3(HareTombRoom.BEDS[i],.08,HareTombRoom.HEAD+(.76 if small else 1.03))
		stage.add_child(stuffed)
	# 아이가 깨어 앉았다가 도로 눕는다. 누운 채로도 창을 본다.
	var c: HareStoryActing = people.village_girl
	c.bend = {"spine_01":[[WAKE,Vector3.ZERO],[WAKE+1.6,Vector3(56,0,0)],[EARTH+6.6,Vector3(56,0,0)],[EARTH+8.2,Vector3.ZERO]],
		"spine_03":[[WAKE,Vector3.ZERO],[WAKE+1.6,Vector3(34,0,0)],[EARTH+6.6,Vector3(34,0,0)],[EARTH+8.2,Vector3.ZERO]],
		"Head":[[0.,Vector3(0,14,0)],[WAKE+1.,Vector3(0,14,0)],[WAKE+2.4,Vector3(0,0,0)],[EARTH-.6,Vector3(0,0,0)],[EARTH+.5,Vector3(-6,72,0)],[EARTH+5.2,Vector3(-6,72,0)],[EARTH+6.2,Vector3(4,58,0)],[EARTH+8.2,Vector3(0,24,0)]]}
	say(WAKE+1.8,WAKE+2.9,"village_girl","…엄마.")
	say(EARTH+1.8,EARTH+3.4,"village_girl","창문이 까매져.")
	say(EARTH+4.3,EARTH+6.6,"clerk","밤이니까 그렇지. 치사야, 자.")
	say(17.2,19.,"village_girl","엄마. 귀가 먹먹해.")
	shots = [[0.,func(t: float,_k: float) -> Dictionary:
		var hit := .9*exp(-maxf(t-EARTH,0.)*.28)*float(t>EARTH)*(1.-fade(t,FULL-1.,1.))
		return {"eye":Vector3(-.72,.98,2.30),"to":Vector3(.10,.78,-1.4),"fov":46.,"blur":0.,"shake":hit,"dark":maxf(1.-fade(t,.1,.9),float(t>length-.05))}]]
	var here := "res://story/scenes/tomb/sound/"
	cues = [[0.,here+"room.ogg",-3.],[EARTH-1.2,here+"earth.ogg",0.],[WAKE+.2,"cloth_soft",-2.],[EARTH+6.8,"cloth_soft",-3.],[OUT,here+"click.ogg",-6.]]

# 창밖. 맞은편 지붕과 가로등 하나
func outdoors() -> void:
	var dark := stage.plain(Color(.05,.06,.09),1.)
	stage.box(Vector3(0,1.4,-12.),Vector3(16,5.6,.1),stage.plain(Color(.07,.10,.19),1.,0.,.55))
	stage.box(Vector3(-1.9,.6,-8.),Vector3(4.6,2.1,2.),dark)
	stage.box(Vector3(-1.9,1.75,-8.),Vector3(5.2,.22,2.6),dark)
	stage.box(Vector3(-1.5,.95,-6.98),Vector3(.62,.5,.03),stage.plain(Color(1.,.72,.36),1.,0.,1.1))
	stage.box(Vector3(1.15,.9,-6.2),Vector3(.07,3.4,.07),dark)
	stage.box(Vector3(1.0,2.5,-6.1),Vector3(.34,.07,.16),stage.plain(Color(.85,.92,1.),1.,0.,2.4))
	street = stage.lamp(Vector3(.75,3.25,-5.6),Vector3(-.10,.15,-.1),Color(.72,.84,1.),26.,24.,12.,0.)
	var soil := stage.plain(Color(.12,.08,.055),1.)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 120:
		var one := stage.box(Vector3.ZERO,Vector3(1.2,.8,1.)*rng.randf_range(.02,.09),soil,rng.randf()*TAU)
		crumbs.append([one,EARTH+rng.randf_range(-.6,8.6),rng.randf_range(-.8,.8),rng.randf_range(-3.,3.)])

## 흙이 창을 덮은 높이. 처음에 한 번 쏟아지고, 천천히 차오른다.
func level(t: float) -> float:
	return .14*fade(t,EARTH,.5)+.26*fade(t,EARTH+1.2,3.2)+.60*clampf((t-EARTH-3.2)/(FULL-EARTH-3.2),0.,1.)

func act(t: float) -> void:
	pose_all(t)
	for i in WHO.size():
		var one: HareStoryPerson = people[WHO[i]].person
		var tall: float = HareStoryPerson.LOOKS[WHO[i]].tall
		one.transform = Transform3D(Basis(Vector3.RIGHT,-PI/2.).scaled_local(Vector3.ONE*tall),Vector3(HareTombRoom.BEDS[i],.13,HareTombRoom.HEAD+1.62*tall))
		var awake: bool = WHO[i]=="village_girl" and t>WAKE+.4
		one.face(speaking(WHO[i],t),(0. if fposmod(t,4.1)>.12 else 1.) if awake else 1.)
		# 이불이 숨을 따라 오르내린다.
		room.covers[i].scale.y = 1.+.045*sin(t*TAU/(3.6+i*.4)+i)
	room.mud = level(t)
	var much := fade(t,EARTH-.8,1.2)*exp(-maxf(t-EARTH-1.,0.)*.11)
	cord.rotation = Vector3(.05*sin(t*3.1)*much,0,.17*sin(t*3.35)*much)
	var on := t<OUT and not (t>OUT-1.6 and t<OUT-1.5) and not (t>OUT-.7 and t<OUT-.5)
	night.visible = on
	bead.visible = on
	street.light_energy = 26.*(1.-fade(t,FULL-1.5,1.4))
	for row: Array in crumbs:
		var k: float = t-row[1]
		var one: MeshInstance3D = row[0]
		one.visible = k>0. and k<.55 and level(t)<.97
		one.position = Vector3(row[2],1.95-4.9*k*k*.9,-2.62)
		one.rotation.x = k*float(row[3])
