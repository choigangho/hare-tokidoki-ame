extends HareStoryFilm
## 밤 주차장. 웬 남자가 가족사진을 내밀며 매달리고, 뿌리치다 남자가 바퀴 막이에 머리를 부딪혀 죽고, 트렁크에 싣는다.
## 두 사람의 모습과 대사는 임시다(lines.json).
const HEAD_SPOT := Vector3(2.10,.12,-1.78)
var lot := HareStoryLot.new()
var car := HareStoryCar.new()
var man := HareStoryPerson.make("stranger")
var me := HareStoryPerson.make("husband")
var m: HareStoryActing
var p: HareStoryActing
var photo := MeshInstance3D.new()
var key := MeshInstance3D.new()

func set_stage() -> void:
	add_child(lot)
	add_child(car)
	for row: Array in [["wagon",Color("8b8f90"),-2.6],["mini",Color("39424d"),7.75]]:
		var other: Node3D = load("res://world/roads/CityCar.gd").new()
		other.make(row[0],row[1])
		other.position = Vector3(row[2],0,-.35)
		add_child(other)
	add_child(man)
	add_child(me)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.127,.089)
	photo.mesh = sheet
	var print_ := StandardMaterial3D.new()
	print_.albedo_texture = load("res://story/scenes/parking/family.jpg")
	print_.roughness = .32
	print_.cull_mode = BaseMaterial3D.CULL_DISABLED
	photo.material_override = print_
	add_child(photo)
	var fob := BoxMesh.new()
	fob.size = Vector3(.035,.065,.013)
	key.mesh = fob
	key.material_override = lot.plain(Color(.03,.03,.03),.35)
	add_child(key)
	words.add_theme_font_override("font",HareFonts.of("PretendardJP-Medium.otf"))
	read_lines("res://story/scenes/parking/lines.json")
	length = 58.5
	play_me()
	play_man()
	film()
	sound()

# ---------------------------------------------------------------- 주인공
func play_me() -> void:
	p = HareStoryActing.new(me)
	p.clips = [[-1.,"Walk_Loop",0.,1.02,.1],[6.05,"Idle_Loop",.2,1.,.55],[37.3,"Walk_Loop",.1,.85,.4],[39.0,"Fixing_Kneeling",.95,.12,.01],
		[44.5,"Idle_Loop",0.,1.,.01],[48.,"Walk_Loop",0.,-.72,.01],[52.2,"Idle_Loop",0.,1.,.01]]
	p.path = [[-.6,Vector3(3.3,0,7.9),193.],[5.9,Vector3(1.90,0,1.85),193.],[6.6,Vector3(1.75,0,1.40),182.,1],[10.3,Vector3(1.75,0,1.40),182.],[11.1,Vector3(1.72,0,1.47),176.,1],
		[22.9,Vector3(1.72,0,1.47),176.],[24.2,Vector3(1.60,0,1.42),208.,1],[26.3,Vector3(1.60,0,1.42),208.],[26.9,Vector3(1.78,0,1.32),172.,1],[27.3,Vector3(1.88,0,1.12),172.,1],
		[37.2,Vector3(1.88,0,1.12),172.],[38.9,Vector3(1.55,0,-.40),190.],[38.99,Vector3(1.55,0,-.40),190.],[39.,Vector3(1.42,0,-1.12),84.],[44.49,Vector3(1.42,0,-1.12),84.],
		[44.5,Vector3(.05,0,2.86),180.],[47.99,Vector3(.05,0,2.86),180.],[48.,Vector3(3.3,0,3.05),90.],[52.19,Vector3(.35,0,3.05),90.],[52.2,Vector3(.05,0,2.74),180.],[58.5,Vector3(.05,0,2.74),180.]]
	p.plant = [[6.3,0.],[6.7,1.],[37.2,1.],[37.5,0.],[44.4,0.],[44.5,1.],[47.99,1.],[48.,0.],[52.19,0.],[52.2,1.]]
	p.steps.l = [[0.,Vector3(1.64,0,1.42),185.],[11.0,Vector3(1.62,0,1.58),182.],[23.9,Vector3(1.50,0,1.50),205.],[26.8,Vector3(1.68,0,1.05),178.],[44.4,Vector3(-.05,0,2.88),186.],[52.2,Vector3(-.10,0,2.72),188.]]
	p.steps.r = [[0.,Vector3(1.86,0,1.38),178.],[10.8,Vector3(1.88,0,1.50),168.],[24.2,Vector3(1.72,0,1.44),200.],[27.15,Vector3(1.98,0,.98),165.],[44.4,Vector3(.16,0,2.84),174.],[52.2,Vector3(.20,0,2.84),172.]]
	p.sink = [[26.4,Vector3.ZERO],[26.95,Vector3(0,-.05,.02)],[27.3,Vector3(0,-.07,.06)],[28.4,Vector3(0,-.01,0)],[47.9,Vector3.ZERO],[48.,Vector3(0,-.10,0)],[52.1,Vector3(0,-.10,0)],[52.2,Vector3(0,-.06,0)],[54.6,Vector3(0,-.05,0)],[55.3,Vector3.ZERO]]
	p.bend = {
		"spine_01":[[10.9,Vector3.ZERO],[11.5,Vector3(-7,0,0)],[16.,Vector3(-4,0,0)],[20.,Vector3(-6,0,0)],[23.4,Vector3(-3,8,0)],[26.5,Vector3(-6,14,0)],[26.95,Vector3(8,-4,0)],[27.25,Vector3(17,-6,0)],[28.6,Vector3(4,0,0)],[33.,Vector3(2,0,0)],[39.,Vector3(4,0,0)],[41.4,Vector3(4,0,0)],[42.2,Vector3(-11,0,0)],[44.4,Vector3(-13,0,0)],[44.5,Vector3(5,0,0)],[47.9,Vector3(9,0,0)],[48.,Vector3(34,0,0)],[52.1,Vector3(34,0,0)],[52.2,Vector3(24,0,0)],[53.7,Vector3(21,0,0)],[54.6,Vector3(6,0,0)]],
		"spine_03":[[23.,Vector3.ZERO],[24.4,Vector3(0,12,0)],[26.4,Vector3(0,20,0)],[26.95,Vector3(6,-12,0)],[27.25,Vector3(12,-10,0)],[28.8,Vector3(3,0,0)],[47.9,Vector3(6,0,0)],[48.,Vector3(14,0,0)],[52.1,Vector3(14,0,0)],[52.2,Vector3(9,0,0)],[53.7,Vector3(8,0,0)],[54.6,Vector3(3,0,0)]]}
	p.look = [[7.0,9.6,.4,func(_t: float) -> Vector3: return Vector3(1.0,.9,-.6)],[9.9,13.6,.35,func(_t: float) -> Vector3: return m.spot("Head")+Vector3(0,.08,0)],
		[13.9,19.8,.5,func(_t: float) -> Vector3: return photo.position],[20.1,22.7,.4,func(_t: float) -> Vector3: return m.spot("Head")+Vector3(0,.08,0)],
		[23.1,24.9,.5,func(_t: float) -> Vector3: return Vector3(.5,1.1,-1.)],[25.2,36.8,.3,func(_t: float) -> Vector3: return m.spot("Head")],
		[39.,41.7,.01,func(_t: float) -> Vector3: return m.spot("Head")],[42.0,43.2,.35,func(_t: float) -> Vector3: return Vector3(5.,.95,.1)],[43.3,44.4,.3,func(_t: float) -> Vector3: return Vector3(6.,1.15,-2.4)],
		[44.5,46.9,.01,func(_t: float) -> Vector3: return Vector3(0,.45,1.6)],[47.0,48.,.35,func(_t: float) -> Vector3: return Vector3(4.,.6,.6)],[52.2,55.8,.01,func(_t: float) -> Vector3: return Vector3(0,.5,1.5)]]
	# 오른손: 주머니에서 열쇠, 잡힌 손목, 밀치기. 왼손: 막기, 밀치기
	p.hold.r = [[6.7,8.7,.45,func(t: float) -> Vector3: return Vector3(1.90,.98,1.36).lerp(Vector3(2.02,1.0,.92),HareStoryActing.ease_in((t-7.1)/.5))],
		[11.15,26.5,.3,func(t: float) -> Vector3: return wrist(t)],
		[26.72,27.48,.16,func(t: float) -> Vector3: return push(t,.10)],
		[39.,44.4,.01,func(t: float) -> Vector3: return touch(t,.20)],
		[45.2,46.2,.3,func(_t: float) -> Vector3: return lid_edge(.16)],[48.,52.19,.01,func(t: float) -> Vector3: return grab(t,.13)],
		[52.2,53.7,.01,func(t: float) -> Vector3: return Vector3(.30,.74+.02*sin(t*5.),2.02+.05*sin(t*3.))],[54.9,56.6,.35,func(_t: float) -> Vector3: return lid_edge(.16)]]
	p.hold.l = [[14.6,22.8,.7,func(t: float) -> Vector3: return Vector3(1.58,1.22+.01*sin(t*2.),1.10)],[26.72,27.48,.16,func(t: float) -> Vector3: return push(t,-.10)],
		[39.,44.4,.01,func(t: float) -> Vector3: return touch(t,-.04)],
		[48.,52.19,.01,func(t: float) -> Vector3: return grab(t,-.13)],[52.2,53.8,.01,func(t: float) -> Vector3: return Vector3(-.18,.72+.02*sin(t*5.+1.),2.0+.05*sin(t*3.))]]
	p.grip.r = [[0.,.45],[6.9,.8],[8.6,.7],[26.4,.6],[26.8,.05],[28.,.35],[39.,.25],[41.6,.2],[42.,.7],[44.5,.35],[48.,1.],[52.1,1.],[52.2,.3],[55.,.6]]
	p.grip.l = [[0.,.45],[14.8,.15],[26.4,.3],[26.8,.05],[28.,.35],[39.,.3],[44.5,.4],[48.,1.],[52.1,1.],[52.2,.3]]

func wrist(t: float) -> Vector3:
	# 남자가 쥐고 흔드는 손목. 주인공이 몸을 빼면 끌려간다.
	var pull := HareStoryActing.ease_in((t-23.2)/1.)*(1.-HareStoryActing.ease_in((t-26.3)/.25))
	var tug := sin(t*4.1)*.018+sin(t*9.7)*.008
	return Vector3(1.99,1.06,1.10)+Vector3(-.10,.06,.06)*pull+Vector3(tug*.4,tug*.6,tug)

func push(t: float,side: float) -> Vector3:
	var k := HareStoryActing.ease_in((t-26.82)/.24)
	return Vector3(1.86+side,1.24,1.02).lerp(Vector3(1.98+side*.9,1.30,.48),k)

func touch(t: float,far: float) -> Vector3:
	var chest := m.spot("spine_03")+Vector3(-.12,.13,.02+far)
	var shake := Vector3(0,.012,.02)*sin(t*13.)*(HareStoryActing.ease_in((t-39.8)/.3)-HareStoryActing.ease_in((t-41.0)/.3))
	var back := HareStoryActing.ease_in((t-41.5)/.35)
	return (chest+shake).lerp(Vector3(1.62,.62,-1.10+far*.8),back)

func lid_edge(side: float) -> Vector3:
	return car.lid.global_transform*Vector3(side,-.20,.70)

func grab(t: float,side: float) -> Vector3:
	return p.place(t).origin+Vector3(.40+.03*sin(t*4.5),.60+.02*sin(t*9.),side)

# ---------------------------------------------------------------- 남자
func play_man() -> void:
	m = HareStoryActing.new(man)
	m.clips = [[-1.,"Idle_Loop",.7,1.,.1],[8.7,"Walk_Loop",.2,1.42,.4],[11.05,"Idle_Talking_Loop",.4,.8,.45],[26.8,"Hit_Chest",.02,.9,.1],[28.0,"Death01",.52,1.,.22],[48.,"Death01",2.3,0.,.01],[52.2,"Sitting_Idle_Loop",.3,0.,.01]]
	m.path = [[-1.,Vector3(1.52,0,-2.45),8.],[8.7,Vector3(1.52,0,-2.45),8.],[11.1,Vector3(1.99,0,.44),4.],[23.4,Vector3(1.97,0,.46),0.],[24.3,Vector3(1.88,0,.64),-6.,1],[26.8,Vector3(1.88,0,.64),-6.],[27.25,Vector3(1.98,0,.18),0.],[28.05,Vector3(2.10,0,-.52),0.],[58.5,Vector3(2.10,0,-.52),0.]]
	m.plant = [[11.,0.],[11.4,1.],[28.02,1.],[28.2,0.]]
	m.steps.l = [[0.,Vector3(2.11,0,.52),12.],[23.8,Vector3(2.0,0,.74),4.],[27.18,Vector3(2.10,0,.02),14.],[27.95,Vector3(2.24,0,-.42),20.]]
	m.steps.r = [[0.,Vector3(1.86,0,.36),-8.],[24.1,Vector3(1.76,0,.54),-10.],[27.0,Vector3(1.82,0,.30),-12.],[27.55,Vector3(1.88,0,-.44),-14.]]
	m.bend = {
		"pelvis":[[26.8,Vector3.ZERO],[27.2,Vector3(-9,0,0)],[27.9,Vector3(-13,4,0)],[28.3,Vector3.ZERO]],
		"spine_01":[[8.7,Vector3(6,0,0)],[11.3,Vector3(9,0,0)],[16.,Vector3(9,0,3)],[23.2,Vector3(11,0,0)],[24.4,Vector3(16,6,0)],[26.8,Vector3(15,6,0)],[27.15,Vector3(-6,0,0)],[28.,Vector3(4,0,0)],[28.4,Vector3.ZERO],[52.1,Vector3.ZERO],[52.2,Vector3(24,0,0)]],
		"spine_03":[[0.,Vector3(8,0,0)],[11.3,Vector3(6,0,0)],[26.8,Vector3(6,0,0)],[27.1,Vector3(-5,0,0)],[27.9,Vector3(9,-8,0)],[28.4,Vector3.ZERO],[52.1,Vector3.ZERO],[52.2,Vector3(16,0,0)]],
		"neck_01":[[28.4,Vector3.ZERO],[28.62,Vector3(12,0,0)],[28.72,Vector3(9,0,0)],[52.1,Vector3(22,0,0)],[52.2,Vector3(24,0,0)]],
		"Head":[[26.85,Vector3.ZERO],[27.05,Vector3(16,0,0)],[27.8,Vector3(4,0,0)],[28.5,Vector3(10,0,0)],[28.64,Vector3(4,0,0)],[28.78,Vector3(6,10,0)],[29.2,Vector3(-4,26,6)],[48.,Vector3(-20,20,0)],[52.2,Vector3(14,16,0)]]}
	m.look = [[0.,26.7,.3,func(_t: float) -> Vector3: return p.spot("Head")+Vector3(0,.08,0)]]
	m.hold.l = [[10.95,26.55,.3,func(t: float) -> Vector3: return wrist(t)+Vector3(.02,.035,-.075)],[27.0,28.15,.2,func(t: float) -> Vector3: return Vector3(2.62,1.38+.12*sin(t*9.),.25-(t-27.)*.62)],[48.,52.19,.01,func(t: float) -> Vector3: return grab(t,-.12)+Vector3(.05,-.02,0)]]
	m.hold.r = [[12.4,26.85,.55,func(t: float) -> Transform3D: return show_photo(t)],[27.0,28.1,.2,func(t: float) -> Vector3: return Vector3(1.42,1.22+.15*sin(t*8.+2.),.42-(t-27.)*.70)],[48.,52.19,.01,func(t: float) -> Vector3: return grab(t,.12)+Vector3(.05,-.02,0)]]
	m.grip.l = [[0.,.5],[10.9,.2],[11.3,.72],[26.5,.75],[26.75,.15],[29.,.3],[31.,.42]]
	m.grip.r = [[0.,.5],[12.2,.5],[12.6,.2],[26.9,.2],[27.1,.12],[29.,.35]]

func show_photo(t: float) -> Transform3D:
	# 손이 떨리고, 말할 때마다 더 가까이 들이민다.
	var near := .05*maxf(0.,sin((t-13.6)*1.9))+.09*HareStoryActing.ease_in((t-20.2)/.5)
	var shiver := Vector3(sin(t*31.),sin(t*37.+1.),sin(t*27.))*.0016
	var palm := Vector3(.22,.16,.96).normalized()
	var up := Vector3(.30,.94,.12)
	up = (up-palm*up.dot(palm)).normalized()
	var turn := Basis(-palm,up,(-palm).cross(up))
	return Transform3D(turn,Vector3(1.60,1.10,.90+near)+shiver)

func film_photo(t: float) -> void:
	photo.visible = t>12.3 and t<44.4
	if t<26.95:
		var h := m.frame("hand_r")
		photo.position = h.origin+h.basis.y*.160+h.basis.z*.014-h.basis.x*.030
		var face := h.basis*Basis(Vector3.UP,0.)
		# 사진 앞면은 주인공 쪽(+Z)을 본다.
		var up := h.basis.y
		var front := -h.basis.x
		face = Basis(up.cross(front),up,front)
		photo.basis = face*Basis(Vector3.BACK,.10)
		return
	# 놓친 사진이 나부끼다 젖은 바닥에 떨어진다.
	var k := clampf((t-26.95)/3.05,0.,1.)
	var land := Vector3(1.62,.004,.30)
	var sway := (1.-k)
	photo.position = Vector3(1.80,1.35,.75).lerp(land,k)+Vector3(sin(t*5.1)*.10*sway,0,cos(t*4.3)*.08*sway)
	photo.position.y = lerpf(1.35,.004,k)
	photo.basis = Basis(Vector3.UP,.6+sway*2.2)*Basis(Vector3.RIGHT,-PI*.5+sin(t*6.3)*.75*sway)*Basis(Vector3.BACK,sin(t*5.)*.5*sway)

# ---------------------------------------------------------------- 그 순간의 모습
func act(t: float) -> void:
	var opened := HareStoryActing.ease_in((t-45.2)/.9)*(1.-pow(clampf((t-55.6)/.55,0.,1.),2.2))
	if t>=48. and t<52.2:
		opened = 1.
	car.open_trunk(opened)
	var blink := 1. if (t>7.55 and t<7.75) or (t>7.95 and t<8.15) else 0.
	car.lights(0.,0.,blink*7.)
	flash(blink)
	p.pose(t)
	m.pose(t)
	# 남자는 주인공 손을 붙잡고, 주인공은 남자를 보므로 한 번 더 맞춘다.
	if t>9. and t<52.2:
		p.pose(t)
	if t>=48. and t<52.2:
		drag(t)
	elif t>=52.2:
		load_trunk(t)
	film_photo(t)
	key.visible = t>6.9 and t<11.
	if key.visible:
		var h := p.frame("hand_r")
		key.transform = Transform3D(h.basis,h.origin+h.basis.y*.085-h.basis.x*.030)
	var open_eyes := 0. if t<28.66 else .35
	var wink := func(at: float) -> float: return 1. if fposmod(at,3.7)<.11 or fposmod(at,5.3)<.10 else 0.
	man.face(speaking("stranger",t)+(.16 if t>27. else 0.),wink.call(t+1.3) if t<28.6 else open_eyes)
	me.face(.12 if t>27.2 and t<48. else 0.,wink.call(t))
	lot.ground.set_shader_parameter("blood",Vector4(HEAD_SPOT.x-.16,HEAD_SPOT.z+.20,.015+.20*(1.-exp(-maxf(t-29.6,0.)/7.)),-1.1) if t>29.6 else Vector4.ZERO)

var winkers: Array[OmniLight3D] = []
func flash(much: float) -> void:
	if winkers.is_empty():
		for x: float in [-.78,.78]:
			for z: float in [-2.05,2.15]:
				var one := OmniLight3D.new()
				one.position = Vector3(x*1.12,.72,z*1.05)
				one.light_color = Color(1.,.50,.10)
				one.omni_range = 5.5
				one.shadow_enabled = false
				add_child(one)
				winkers.append(one)
	for one in winkers:
		one.visible = much>0.
		one.light_energy = 1.7*much

func drag(t: float) -> void:
	# 두 손목을 잡혀 등으로 끌린다. 윗몸은 조금 들리고 발뒤꿈치가 바닥을 긁는다.
	var lead := p.place(t).origin
	var tilt := Basis(Vector3.UP,PI*.5)*Basis(Vector3.RIGHT,deg_to_rad(10.))
	var s := man.scale.x
	man.transform = Transform3D(tilt.scaled(Vector3.ONE*s),Vector3(lead.x+2.02,.0,lead.z)+Vector3(.02*sin(t*4.5),0,.02*sin(t*2.2)))
	for side: String in ["l","r"]:
		m.reach("upperarm_"+side,"lowerarm_"+side,"hand_"+side,grab(t,-.12 if side=="l" else .12)+Vector3(.06,-.03,0),1.)
	m.bones.force_update_all_bone_transforms()

func load_trunk(t: float) -> void:
	# 짐칸에 모로 누워 무릎을 접었다.
	var push_ := HareStoryActing.ease_in((t-52.4)/1.5)
	var s := man.scale.x
	var lie := Basis(Vector3.UP,deg_to_rad(-8.))*Basis(Vector3.BACK,deg_to_rad(86.))
	man.transform = Transform3D(lie.scaled(Vector3.ONE*s),Vector3(.92,.60,1.60-.08*push_))
	for side: String in ["l","r"]:
		m.twist(m.id["thigh_"+side],Basis(Vector3.RIGHT,deg_to_rad(-34.)))
		m.twist(m.id["calf_"+side],Basis(Vector3.RIGHT,deg_to_rad(26.)))
	m.bones.force_update_all_bone_transforms()

# ---------------------------------------------------------------- 카메라
func film() -> void:
	shots = [
		[0.,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(9.6,3.9,-2.5).lerp(Vector3(9.2,3.75,-2.4),k),"to":Vector3(1.3,.75,3.2),"fov":36.,"blur":0.,"dark":1.-HareStoryActing.ease_in(k*5.),"shake":.2}],
		[6.,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(2.62,1.62,3.75).lerp(Vector3(2.50,1.58,3.35),k),"to":Vector3(1.38,1.12,-1.2),"fov":36.,"focus":2.3,"blur":.03}],
		[9.2,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.02,1.62,2.50).lerp(Vector3(1.06,1.61,2.40),k),"to":Vector3(1.86,1.30,-.3).lerp(Vector3(1.86,1.38,.4),HareStoryActing.ease_in(k*1.6)),"fov":40.,"focus":lerpf(3.4,1.8,HareStoryActing.ease_in(k*1.7))}],
		[13.5,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.26,1.47,.02).lerp(Vector3(1.32,1.48,.10),k),"to":p.spot("Head")+Vector3(.06,.02,0),"fov":30.,"focus":1.5}],
		[16.7,func(_t: float,_k: float) -> Dictionary: return {"eye":Vector3(1.60,1.50,1.33),"to":photo.position+Vector3(0,-.012,0),"fov":27.,"focus":eye_gap(Vector3(1.60,1.50,1.33)),"blur":.06,"shake":.35}],
		[20.,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(4.35,1.38,1.75).lerp(Vector3(4.05,1.38,1.68),k),"to":Vector3(1.78,1.22,1.02),"fov":31.,"focus":2.4}],
		[26.2,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(4.35,1.25,2.10),"to":Vector3(1.95,1.02,.75).lerp(Vector3(2.05,.90,.05),HareStoryActing.ease_in((t-26.9)/.8)),"fov":44.,"blur":.02,"shake":1.6}],
		[28.0,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(2.98,.20,-2.62)+Vector3(0,sin(t*70.),0)*.010*exp(-maxf(t-28.66,0.)*9.)*float(t>28.66),"to":Vector3(2.06,.98,-.75).lerp(Vector3(2.06,.30,-1.2),HareStoryActing.ease_in((t-28.2)/.45)),"fov":50.,"focus":1.5,"blur":.04}],
		[29.2,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(1.86,.34,.92).lerp(Vector3(1.84,.32,.86),k),"to":Vector3(1.64,.03,.32),"fov":30.,"focus":.72,"blur":.07}],
		[32.4,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(7.6,3.7,-2.6).lerp(Vector3(7.4,3.6,-2.5),k),"to":Vector3(1.9,.35,.35),"fov":32.,"blur":0.,"shake":.15}],
		[39.,func(t: float,k: float) -> Dictionary: return {"eye":Vector3(3.42,.62,-.42).lerp(Vector3(3.28,.60,-.48),k),"to":Vector3(1.62,.62+.20*HareStoryActing.ease_in((t-41.4)/.9),-1.22),"fov":38.,"focus":1.85,"blur":.04}],
		[44.5,func(_t: float,_k: float) -> Dictionary: return {"eye":Vector3(-.10,.66,1.10),"to":Vector3(.02,1.18,2.9),"fov":66.,"focus":1.9,"blur":.02,"shake":.15}],
		[48.,func(_t: float,k: float) -> Dictionary: return {"eye":Vector3(-1.15,.30,4.75).lerp(Vector3(-1.05,.30,4.65),k),"to":Vector3(1.6,.42,3.0),"fov":40.,"focus":3.2,"blur":.03,"shake":.3}],
		[52.2,func(t: float,_k: float) -> Dictionary: return {"eye":Vector3(-.36,.70,1.08),"to":Vector3(.10,1.10,2.7),"fov":70.,"focus":1.7,"blur":.02,"shake":.15,"dark":HareStoryActing.ease_in((t-57.)/.8)}]]

func eye_gap(eye: Vector3) -> float:
	return eye.distance_to(photo.position)

func sound() -> void:
	var here := "res://story/scenes/parking/sound/"
	var step := "res://assets/audio/sfx/step_concrete_%d.ogg"
	cues = [[0.,here+"night.ogg",-20.],[0.,here+"hum.ogg",-20.,lot.hum_at]]
	for k in 9:
		cues.append([.18+k*.655,step % (k%4),-11.+k*.6])
	for k in 5:
		cues.append([9.0+k*.47,step % ((k+1)%4),-8.+k])
	cues.append_array([[7.0,here+"cloth.ogg",-12.],[7.55,here+"unlock.ogg",-8.],[11.1,here+"cloth.ogg",-3.],[12.5,here+"paper.ogg",-8.],[17.2,here+"paper.ogg",-10.],[20.3,here+"paper.ogg",-8.],[23.3,here+"cloth.ogg",-4.],[24.6,here+"cloth.ogg",-7.],
		[26.35,here+"cloth.ogg",0.],[26.9,here+"shove.ogg",-2.],[27.05,step % 1,-3.],[27.5,step % 3,-2.],[27.9,step % 2,-1.],[28.55,here+"fall.ogg",-1.],[28.66,here+"skull.ogg",2.],[30.0,here+"paper.ogg",-13.],
		[37.4,step % 0,-9.],[38.2,step % 2,-9.],[39.8,here+"cloth.ogg",-7.],[41.5,here+"cloth.ogg",-10.],[45.1,here+"latch.ogg",-3.],[48.,here+"drag.ogg",-4.],
		[48.4,step % 3,-9.],[49.3,step % 0,-9.],[50.2,step % 1,-9.],[51.1,step % 2,-9.],[52.3,here+"cloth.ogg",-3.],[53.1,here+"fall.ogg",-10.],[56.12,here+"lid.ogg",2.]])
