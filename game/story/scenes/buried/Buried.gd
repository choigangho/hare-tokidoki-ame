extends HareStoryTroupe
## 끝. 손으로 다시 파낸 구덩이 바닥, 아내가 누운 자리에서 올려다본다. 한 번만 자른다.
## 누구의 눈: 묻힌 사람. 안 보여 주는 것: 아내와 아이, 삽이 떨어지는 순간. 그것이 언제인지도 모르게 먼저 까매진다.
## 소리: 말이 끝나면 굴 소리까지 끊긴다. 한참 뒤에 제 숨, 흙, 위에서 멀리 치는 손뼉 두 번.
## 숨 참기(가족과 가는 길)를 그가 마지막으로 한다. 자르는 때: 못 참고 들이쉬는 그 숨의 한가운데.
const CUT := 19.4
const END := 61.6
var shrine := HareShrine.new()
var small: Node3D
var tool: Node3D
var lamp: OmniLight3D

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.62,.58,.66),.34)
	add_child(shrine)
	length = END
	# 노인이 켠 등 하나가 뒤에서 들어온다.
	for one in shrine.lights:
		one.light_energy *= .45
	lamp = stage.bulb(Vector3(-1.5,1.9,3.2),Color(1.,.72,.42),2.6,8.,true)
	small = shoe_of("child")
	var maker := HareBodyShovel.new()
	tool = maker.build()
	add_child(tool)
	maker.free()
	var a := cast("father",Vector3(-.12,0,.92),180.,"Idle_Loop",.3)
	a.sink = [[0.,Vector3(0,-.62,0)]]
	feet(a,0.,Vector3(-.12,0,.92),180.,.13)
	a.bend = {"spine_01":[[0.,Vector3(26,0,0)],[9.,Vector3(24,0,0)],[17.2,Vector3(24,0,0)],[17.6,Vector3(19,0,0)]],
		"spine_03":[[0.,Vector3(14,0,0)],[17.2,Vector3(14,0,0)],[17.6,Vector3(8,0,0)]],
		"Head":[[0.,Vector3(22,0,0)],[17.2,Vector3(22,0,0)],[17.7,Vector3(12,0,0)]]}
	# 작은 신 한 짝의 흙을 엄지로 닦는다. 말을 들으면 손이 먼저 멎는다.
	a.hold.l = [[-1.,END,.1,func(t: float) -> Vector3: return held(t)+Vector3(-.16,-.05,.05)]]
	a.hold.r = [[-1.,END,.1,func(t: float) -> Vector3: return held(t)+Vector3(.13+.02*rub(t),-.04+.03*rub(t),.05)]]
	a.grip.l = [[0.,.6]]
	a.grip.r = [[0.,.5]]
	var b := cast("boss",Vector3(1.5,0,4.6),-158.,"Walk_Loop",.0)
	b.clips = [[-1.,"Idle_Loop",.0,.7,.1],[6.,"Walk_Loop",.0,.55,.4],[11.2,"Idle_Loop",.4,.6,.6]]
	b.path = [[6.,Vector3(1.75,0,5.0),-155.],[11.2,Vector3(.52,0,1.72),-160.],[12.,Vector3(.52,0,1.70),-168.,1]]
	b.plant = [[6.,0.],[11.3,0.],[11.8,1.]]
	feet(b,11.4,Vector3(.52,0,1.70),-168.,.09)
	b.bend = {"Head":[[11.,Vector3.ZERO],[13.,Vector3(17,-10,0)]]}
	b.hold.r = [[-1.,END,.1,func(t: float) -> Vector3: return grip_at(t)]]
	b.grip.r = [[0.,.95]]
	say(15.4,17.,"boss","…다 파셨어요?")
	shots = [[0.,up]]
	var here := "res://story/scenes/buried/sound/"
	cues = [[0.,here+"den.ogg",-10.],[.3,here+"cry.ogg",-6.],[CUT+5.,here+"under.ogg",-3.]]
	for k in 8:
		cues.append([6.4+k*.66,"res://assets/audio/sfx/step_concrete_%d.ogg" % (k%4),-24.+k*1.3])

func rub(t: float) -> float:
	return sin(t*3.6)*(1.-fade(t,16.2,.25))*fade(t,1.,1.)

func held(t: float) -> Vector3:
	return Vector3(-.10,.20+.006*sin(t*2.1),.46)

func grip_at(t: float) -> Vector3:
	var b: HareStoryActing = people.boss
	return b.place(t)*Vector3(-.30,.98,.16)

func up(t: float,_k: float) -> Dictionary:
	return {"eye":Vector3(.04,-.52,-.50),"to":Vector3(.10,.66,1.0),"fov":43.,"blur":0.,"shake":.0,"dark":1. if t>=CUT else 1.-fade(t,.6,2.4)}

func act(t: float) -> void:
	pose_all(t)
	small.transform = Transform3D(Basis(Vector3.UP,1.45)*Basis(Vector3.BACK,.35),held(t)+Vector3(-.03,.0,-.05)).scaled_local(Vector3.ONE*.66)
	var hand := (people.boss as HareStoryActing).spot("middle_01_r")
	# 짚고 선 삽. 날이 아래다.
	tool.global_transform = Transform3D(Basis(Vector3.UP,.3),Vector3(hand.x,.03+maxf(hand.y-1.02,0.),hand.z))
	lamp.light_energy = 2.6*(1.+.04*sin(t*9.))
