extends HareStoryTroupe
## 묻고 돌아온 새벽의 세면실. 세면대 너머로 문이 보이는 자리에서 한 번도 자르지 않는다.
## 붉은 물은 안 내려가고, 등 뒤의 문틈에 아들이 서 있다. 남자보다 보는 사람이 먼저 안다.
## 누구의 눈: 세면대. 안 보여 주는 것: 아내(목소리만). 끝: 불을 끄고 나간 뒤 세면대에 남은 붉은 테와 이 하나.
## 문은 뒷벽(z 0)의 x -.80~-.06, 경첩은 왼쪽. 세면대는 오른쪽 벽에 붙어 있고 남자는 +X 를 본다.
const BOWL := Vector3(.66,.82,1.02)
const MAN := Vector3(.17,0,1.02)
const GAP := Vector3(-.13,0,-.17)
const SHUT_OFF := 11.
const PULL := 66.
const OUT := 78.
var door := Node3D.new()
var tube: MeshInstance3D
var glow: SpotLight3D
var soft: OmniLight3D
var dawn: OmniLight3D
var water: MeshInstance3D
var ink: StandardMaterial3D
var stream: MeshInstance3D
var ring: HareStoryStain
var splash: Array[HareStoryStain] = []
var tooth: MeshInstance3D
var clump := Node3D.new()

func set_stage() -> void:
	add_child(stage)
	stage.indoors(Color(.36,.46,.70),.10)
	build()
	length = 86.
	var p := cast("husband",MAN,90.)
	p.person.bleed(["hand_l","hand_r","cuff_l","cuff_r"],.8,1.1)
	p.person.set_every("mud",.35)
	p.clips = [[-1.,"Idle_Loop",0.,.1,.1],[17.,"Idle_Loop",0.,.38,1.],[60.4,"Idle_Loop",0.,.2,1.],[76.3,"Walk_Loop",.2,.6,.4],[80.,"Idle_Loop",0.,.8,.3]]
	# 뒷목을 문지르는 버릇은 사슴이라고 말할 때 한 번만 나온다.
	# 부르면 어깨부터 굳고, 세면대를 등으로 가리며 돌아선다.
	p.path = [[0.,MAN,90.],[17.4,MAN,90.],[19.2,MAN+Vector3(-.03,0,-.02),206.],[60.4,MAN+Vector3(-.03,0,-.02),206.],[62.4,MAN,90.],[76.0,MAN,90.],[77.2,MAN+Vector3(-.12,0,-.05),200.],[79.6,Vector3(-.40,0,-.75),195.]]
	p.plant = [[0.,1.],[76.2,1.],[76.6,0.]]
	for one: Array in [["l",-1.],["r",1.]]:
		p.steps[one[0]] = [[0.,MAN+Vector3(-.02,0,-one[1]*-.11),90.-one[1]*6.]]
	p.steps.l.append([18.2,MAN+Vector3(.05,0,-.13),200.])
	p.steps.r.append([18.9,MAN+Vector3(-.17,0,-.02),214.])
	p.steps.r.append([61.2,MAN+Vector3(-.02,0,.11),84.])
	p.steps.l.append([61.8,MAN+Vector3(-.02,0,-.11),96.])
	p.bend = {
		"spine_01":[[0.,Vector3(27,0,0)],[11.6,Vector3(27,0,0)],[13.,Vector3(17,0,0)],[16.,Vector3(20,0,0)],[17.2,Vector3(9,0,0)],[18.8,Vector3(2,0,0)],[53.4,Vector3(2,0,0)],[54.8,Vector3(17,0,0)],[58.6,Vector3(17,0,0)],[60.,Vector3(3,0,0)],[62.2,Vector3(6,0,0)],[64.4,Vector3(24,0,0)],[69.4,Vector3(26,0,0)],[71.4,Vector3(10,0,0)],[76.,Vector3(4,0,0)]],
		"spine_03":[[0.,Vector3(17,0,0)],[12.,Vector3(17,0,0)],[14.,Vector3(10,0,0)],[17.4,Vector3(5,0,0)],[18.8,Vector3(3,0,0)],[54.8,Vector3(9,0,0)],[60.,Vector3(3,0,0)],[64.4,Vector3(14,0,0)],[69.4,Vector3(14,0,0)],[71.4,Vector3(5,0,0)]],
		"Head":[[0.,Vector3(6,0,0)],[14.6,Vector3(4,0,0)],[15.,Vector3(-4,0,0)],[16.4,Vector3(-4,0,0)],[17.2,Vector3(0,0,0)]]}
	p.look = [[16.6,27.4,.8,func(_t: float) -> Vector3: return spot("child")],
		# 아내의 목소리가 나는 쪽. 다음에는 아이를 보지 못하고 바닥을 본다.
		[27.8,38.4,.6,func(_t: float) -> Vector3: return Vector3(-1.5,1.5,-2.6)],
		[39.2,42.4,.6,func(_t: float) -> Vector3: return spot("child")],[42.6,49.6,.9,func(_t: float) -> Vector3: return Vector3(-.5,.2,.1)],
		[50.,61.2,.7,func(_t: float) -> Vector3: return spot("child")],[62.6,76.4,.8,func(t: float) -> Vector3: return BOWL+Vector3(0,-.05,.06*fade(t,71.,1.))]]
	for one: Array in [["l",-1.],["r",1.]]:
		var s: float = one[1]
		p.hold[one[0]] = [[-1.,17.2,.9,func(t: float) -> Vector3: return wash(t,s)]]
		p.grip[one[0]] = [[0.,.45],[16.8,.45],[18.,.25]]
	# 이를 받는 손. 바지에 두 번 닦고 내민다.
	p.hold.r.append([51.4,60.6,.7,func(t: float) -> Vector3: return p.spot("pelvis")+Vector3(-.10,-.12+.07*sin((t-51.4)*5.5)*(1.-fade(t,53.2,.3)),-.16) if t<53.9 else (p.spot("pelvis")+Vector3(-.10,-.12,-.16)).lerp(meet(),fade(t,53.9,1.1))-Vector3(0,0,-.10)*fade(t,58.6,1.)])
	p.grip.r.append_array([[53.8,.3],[55.,.05],[57.4,.05],[58.2,.9],[72.2,.9],[72.8,.4]])
	# 배수구에 손가락을 넣어 엉킨 것을 끌어 올린다.
	p.hold.l.append([63.4,76.2,.9,func(t: float) -> Vector3: return BOWL+Vector3(-.10,lerpf(.13,.02,fade(t,64.4,1.)-fade(t,PULL+1.5,1.8))+.012*sin(t*9.)*fade(t,65.2,.3)*(1.-fade(t,PULL+1.3,.3)),-.02-.07*fade(t,PULL+3.4,1.2))])
	p.grip.l.append_array([[64.6,.5],[65.6,1.]])
	# 이는 세면대 가에 놓는다.
	p.hold.r.append([70.6,74.6,.8,func(t: float) -> Vector3: return tooth_at()+Vector3(-.10,.12-.045*(fade(t,72.,.6)-fade(t,72.9,.7)),.03)])
	p.hold.r.append([OUT-.9,OUT+.3,.5,func(_t: float) -> Vector3: return Vector3(-.02,1.18,.10)])
	var c := cast("child",GAP+Vector3(-.02,0,-1.2),0.)
	c.clips = [[-1.,"Walk_Loop",.3,.5,.1],[6.6,"Idle_Loop",.7,.8,.5],[59.4,"Walk_Loop",.2,.5,.4]]
	c.path = [[4.4,GAP+Vector3(-.34,0,-1.1),12.],[6.6,GAP,14.,1],[20.6,GAP,14.],[22.2,GAP+Vector3(-.12,0,.14),30.,1],[59.2,GAP+Vector3(-.12,0,.14),30.],[60.2,GAP+Vector3(-.16,0,.05),190.],[63.,GAP+Vector3(-.5,0,-1.5),200.]]
	c.plant = [[6.4,0.],[6.9,1.],[59.1,1.],[59.5,0.]]
	feet(c,0.,GAP,14.,.06)
	feet(c,21.4,GAP+Vector3(-.12,0,.14),30.,.06)
	c.look = [[6.8,59.,.6,func(t: float) -> Vector3: return (BOWL+Vector3(0,.1,0)).lerp(spot("husband"),fade(t,15.4,.6)-fade(t,23.0,.5)+fade(t,25.4,.6))]]
	c.bend = {"Head":[[41.,Vector3.ZERO],[43.,Vector3(0,0,9)],[48.,Vector3(0,0,9)],[49.,Vector3.ZERO]]}
	# 문틀을 짚은 손, 그리고 이를 꼭 쥐고 있던 손
	c.hold.l = [[6.8,20.8,.5,func(_t: float) -> Vector3: return Vector3(-.045,.80,-.05)]]
	c.hold.r = [[22.6,58.6,.7,func(t: float) -> Vector3: return (c.spot("spine_03")+Vector3(.02,-.02,.17)).lerp(meet()+Vector3(-.02,.045,-.06),fade(t,53.4,1.2)-fade(t,57.6,.8))]]
	c.grip.l = [[0.,.3]]
	c.grip.r = [[0.,.9],[56.2,.9],[56.8,.1],[58.,.4]]
	say(14.6,15.7,"child","아빠.")
	say(19.8,21.2,"husband","…왜 안 자.")
	say(22.4,23.8,"child","물이 빨개.")
	say(25.6,27.2,"husband","…흙이야. 흙 묻어서.")
	say(28.6,29.8,"mother","여보? 왔어?")
	say(30.6,31.6,"husband","어. 씻고 갈게.")
	say(32.4,34.,"mother","차에서 무슨 소리 나던데.")
	say(35.4,37.2,"husband","…오다가 사슴 쳤어.")
	say(39.6,41.2,"child","사슴 죽었어?")
	say(42.8,43.8,"husband","…응.")
	say(45.2,46.8,"child","묻어 줬어?")
	say(49.6,51.2,"husband","…응. 묻어 줬어.")
	say(52.4,53.6,"child","다행이다.")
	say(55.,56.5,"child","이거. 내 이.")
	say(57.,59.2,"child","아침에 지붕에 던지자.")
	shots = [[0.,view]]
	var here := "res://story/scenes/home/sound/"
	cues = [[0.,here+"room.ogg",-14.],[30.,here+"room.ogg",-14.],[60.,here+"room.ogg",-14.],[0.,here+"water.ogg",0.],[SHUT_OFF,here+"tap.ogg",-8.],[13.2,"drip",0.],[14.3,"drip",-2.],[16.2,"drip",0.],[24.4,"drip",-2.],[38.2,"drip",0.],[44.4,"drip",-1.],[48.,"drip",1.],
		[17.6,"cloth",-2.],[51.8,"cloth",-4.],[52.6,"cloth",-4.],[61.,"cloth",-4.],[65.2,"wade",-9.],[PULL,"basin_drain",0.],[73.,here+"tooth.ogg",-7.],[OUT,here+"click.ogg",-9.]]
	for row: Array in [[4.6,-9.],[5.4,-8.],[6.2,-8.],[60.4,-7.],[61.1,-8.],[61.9,-9.],[62.7,-12.],[76.7,-4.],[77.5,-4.],[78.6,-5.],[79.4,-7.],[80.2,-10.],[81.,-13.]]:
		cues.append([row[0],"step_wood",row[1]])

## 여든 초 동안 카메라는 세면대 쪽으로 한 뼘씩만 다가간다.
func view(t: float,_k: float) -> Dictionary:
	var near := fade(t,2.,26.)*.30+fade(t,61.,14.)*.70
	return {"eye":Vector3(-.40,1.56,2.66).lerp(Vector3(.20,1.20,1.56),near),"to":Vector3(.16,1.07,.60).lerp(BOWL+Vector3(-.10,-.05,.05),near*near),"fov":54.-15.*near,"blur":0.,"shake":.12,"dark":maxf(1.-fade(t,.1,.5),float(t>length-.7))}

func meet() -> Vector3:
	return Vector3(-.17,.90,.40)

func tooth_at() -> Vector3:
	return BOWL+Vector3(-.205,.004,.13)

func wash(t: float,side: float) -> Vector3:
	# 물을 잠근 뒤에는 두 손을 물에 둔 채 가만히 본다.
	var busy := 1.-fade(t,10.4,.5)
	var held := Vector3(-.13,.10+side*.014+.014*sin(t*5.3)*busy,side*.035+side*sin(t*7.5)*.04*busy)
	return BOWL+held.lerp(Vector3(-.20,.09,side*.17),fade(t,10.6,.8)-0.) if side<0. or t>12. else BOWL+held.lerp(Vector3(.17,.24,.03),fade(t,10.3,.5)-fade(t,11.3,.7))

## 판에 파인 둥근 그릇. 가운데가 배수구다.
func basin(mat: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	# [둘레 비율, 깊이]. 첫 줄은 네모난 판의 가장자리
	var rows := [[1.7,-.03],[1.7,0.],[1.03,0.],[1.,-.006],[.94,-.045],[.80,-.100],[.52,-.135],[.13,-.148],[.11,-.18]]
	var at := func(row: int,i: int) -> Vector3:
		var a := TAU*i/n
		var d := Vector2(cos(a),sin(a))
		if row<2:
			d /= maxf(absf(d.x),absf(d.y))
			return Vector3(d.x*.27,rows[row][1],d.y*.44)
		return Vector3(d.x*.205*rows[row][0],rows[row][1],d.y*.27*rows[row][0])
	for r in rows.size()-1:
		for i in n:
			for v: Array in [[r,i],[r,i+1],[r+1,i],[r,i+1],[r+1,i+1],[r+1,i]]:
				tool.set_smooth_group(0 if r>=3 else 1+r)
				tool.add_vertex(at.call(v[0],v[1]))
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.position = BOWL
	stage.add_child(node)

func build() -> void:
	var tile := stage.surface("p_shikkui",.8,Color(.62,.70,.68),.35)
	var wall := stage.plain(Color(.50,.48,.43),.95)
	var white := stage.plain(Color(.80,.81,.79),.18)
	var steel := stage.plain(Color(.60,.61,.62),.22,.9)
	var wood := stage.plain(Color(.30,.21,.14),.45)
	var dark := stage.plain(Color(.20,.13,.09),.5)
	# 세면실. 허리까지 타일이고 그 위는 벽
	stage.box(Vector3(.05,-.05,1.4),Vector3(2.2,.1,3.2),stage.plain(Color(.36,.40,.39),.5))
	for one: Array in [[Vector3(1.0,1.25,1.4),Vector3(.1,2.6,2.9)],[Vector3(-1.05,1.25,1.4),Vector3(.1,2.6,2.9)],[Vector3(.46,1.25,-.05),Vector3(1.04,2.6,.1)],[Vector3(-.93,1.25,-.05),Vector3(.26,2.6,.1)],[Vector3(-.43,2.28,-.05),Vector3(.80,.54,.1)]]:
		stage.box(one[0],one[1],wall)
	stage.box(Vector3(.0,2.5,1.4),Vector3(2.2,.1,2.9),wall)
	stage.box(Vector3(.945,.62,1.4),Vector3(.02,1.24,2.8),tile)
	stage.box(Vector3(.46,.62,.005),Vector3(1.04,1.24,.02),tile)
	var grout := stage.plain(Color(.40,.46,.45),.9)
	for i in 12:
		stage.box(Vector3(.934,.62,.15+i*.155),Vector3(.003,1.24,.006),grout)
		if i<8:
			stage.box(Vector3(.933,.11+i*.155,1.4),Vector3(.003,.006,2.8),grout)
			stage.box(Vector3(.46,.11+i*.155,.016),Vector3(1.02,.006,.003),grout)
			stage.box(Vector3(.02+i*.155,.62,.016),Vector3(.006,1.24,.003),grout)
	# 문틀과 문. 손 한 뼘쯤 열려 있다.
	for x: float in [-.835,-.035]:
		stage.box(Vector3(x,1.,-.05),Vector3(.05,2.04,.15),dark)
	stage.box(Vector3(-.435,2.02,-.05),Vector3(.85,.05,.15),dark)
	door.position = Vector3(-.81,0,-.01)
	stage.add_child(door)
	for row: Array in [[Vector3(.37,1.,0),Vector3(.74,1.98,.035),wood],[Vector3(.37,1.45,.02),Vector3(.50,.70,.01),stage.plain(Color(.34,.25,.17),.5)],[Vector3(.37,.55,.02),Vector3(.50,.76,.01),stage.plain(Color(.34,.25,.17),.5)],[Vector3(.68,1.,.05),Vector3(.10,.025,.03),steel],[Vector3(.68,1.,-.05),Vector3(.10,.025,.03),steel]]:
		stage.box(row[0],row[1],row[2]).reparent(door,false)
	# 복도. 바닥과 건너편 벽, 아이 키만 한 데 붙은 그림
	stage.box(Vector3(-.6,-.05,-1.3),Vector3(3.,.1,2.5),wood)
	stage.box(Vector3(-.6,1.25,-2.4),Vector3(3.,2.6,.1),wall)
	stage.box(Vector3(.6,1.25,-1.3),Vector3(.1,2.6,2.4),wall)
	stage.box(Vector3(-.24,1.32,-2.34),Vector3(.30,.22,.01),stage.plain(Color(.66,.62,.50),.9))
	stage.box(Vector3(-.27,1.33,-2.33),Vector3(.09,.09,.01),stage.plain(Color(.60,.24,.14),.9))
	# 세면대와 거울장, 컵과 칫솔 셋
	basin(white)
	var chest := stage.plain(Color(.58,.57,.52),.5)
	stage.box(BOWL+Vector3(0,-.50,0),Vector3(.46,.60,.80),chest)
	for row: Array in [[Vector3(-.225,-.11,0),Vector3(.02,.18,.80)],[Vector3(0,-.11,-.39),Vector3(.46,.18,.02)],[Vector3(0,-.11,.39),Vector3(.46,.18,.02)]]:
		stage.box(BOWL+row[0],row[1],chest)
	for z: float in [-.2,.2]:
		stage.box(BOWL+Vector3(-.235,-.42,z*.98),Vector3(.02,.66,.37),stage.plain(Color(.64,.63,.58),.45))
		stage.box(BOWL+Vector3(-.25,-.18,z*.2),Vector3(.015,.08,.012),steel)
	stage.box(Vector3(.90,1.52,1.02),Vector3(.13,.62,.80),stage.plain(Color(.66,.66,.62),.4))
	stage.box(Vector3(.832,1.52,1.02),Vector3(.006,.58,.76),stage.plain(Color(.30,.34,.36),.05,.9))
	for row: Array in [[Vector3(.20,.06,-.02),Vector3(.045,.12,.045),steel],[Vector3(.13,.125,-.02),Vector3(.18,.028,.032),steel],[Vector3(.052,.105,-.02),Vector3(.024,.030,.024),steel],[Vector3(.20,.145,-.02),Vector3(.03,.025,.09),steel],
		[Vector3(.20,.045,-.34),Vector3(.06,.09,.06),stage.plain(Color(.40,.62,.66),.3)],[Vector3(.19,.11,-.35),Vector3(.010,.13,.012),stage.plain(Color(.75,.30,.24),.4)],[Vector3(.21,.11,-.33),Vector3(.010,.14,.012),stage.plain(Color(.28,.42,.66),.4)],[Vector3(.205,.095,-.36),Vector3(.010,.10,.012),stage.plain(Color(.85,.68,.20),.4)],
		[Vector3(.17,.022,.33),Vector3(.075,.035,.055),stage.plain(Color(.82,.80,.70),.5)]]:
		stage.box(BOWL+row[0],row[1],row[2])
	# 수건
	stage.box(Vector3(.925,1.05,.30),Vector3(.02,.02,.44),steel)
	stage.box(Vector3(.905,.86,.30),Vector3(.03,.40,.32),stage.plain(Color(.62,.60,.54),1.))
	# 물
	ink = stage.plain(Color(.30,.03,.02,.9),.04)
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.
	disc.bottom_radius = 1.
	disc.height = .001
	disc.radial_segments = 28
	water.mesh = disc
	water.material_override = ink
	stage.add_child(water)
	var clear := stage.plain(Color(.80,.88,.90,.45),.05)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stream = stage.box(Vector3.ZERO,Vector3(.013,1.,.013),clear)
	# 물이 빠지고도 남는 붉은 테와 튄 방울
	ring = HareStoryStain.pool(.36,4.)
	ring.position = BOWL+Vector3(0,-.128,0)
	stage.add_child(ring)
	for i in 3:
		var one := HareStoryStain.drops(.15,7.+i)
		one.position = BOWL+[Vector3(-.19,.003,.33),Vector3(.02,.003,.36),Vector3(-.19,.003,-.32)][i]
		stage.add_child(one)
		splash.append(one)
	tooth = MeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radius = .0085
	bead.height = .016
	bead.radial_segments = 6
	bead.rings = 3
	tooth.mesh = bead
	tooth.material_override = stage.plain(Color(.96,.93,.84),.25,0.,.12)
	stage.add_child(tooth)
	# 배수구에서 나온 머리카락과 진흙 뭉치
	stage.add_child(clump)
	var hair := stage.plain(Color(.050,.034,.026),.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var long := rng.randf_range(.05,.15)
		var bit := stage.box(Vector3(rng.randf_range(-.012,.012),-long*.5,rng.randf_range(-.012,.012)),Vector3(.0035,long,.0035),hair)
		bit.rotation = Vector3(rng.randf_range(-.25,.25),0,rng.randf_range(-.25,.25))
		bit.reparent(clump,false)
	for i in 7:
		stage.box(Vector3(rng.randf_range(-.014,.014),-rng.randf_range(.0,.05),rng.randf_range(-.014,.014)),Vector3.ONE*rng.randf_range(.010,.024),stage.plain(Color(.10,.045,.03),.4),rng.randf()*TAU).reparent(clump,false)
	# 세면대 위 형광등 하나. 문틈으로 새어 나가 아이 얼굴에 닿는다.
	tube = stage.box(Vector3(.86,1.90,1.02),Vector3(.05,.05,.62),stage.plain(Color(.86,.96,.92),.5,0.,5.))
	glow = stage.lamp(Vector3(.70,1.86,1.10),Vector3(.10,.55,.75),Color(.86,.98,.92),3.2,78.,5.,0.)
	soft = stage.bulb(Vector3(.45,1.95,1.5),Color(.84,.96,.92),.85,3.2)
	dawn = stage.bulb(Vector3(-.55,1.9,2.4),Color(.50,.66,1.),.95,3.4)

func act(t: float) -> void:
	# 아이가 밀면 문이 조금 더 열린다. 나갈 때 활짝 열고 간다.
	door.rotation.y = -deg_to_rad(41.+22.*fade(t,21.2,1.)+26.*fade(t,77.,1.))
	people.child.person.visible = t>4.2 and t<63.5
	people.husband.person.visible = t<82.5
	var lit := t<OUT
	tube.material_override.emission_energy_multiplier = 5. if lit else 0.
	glow.visible = lit
	soft.visible = lit
	dawn.visible = not lit
	# 물 높이와 붉기
	var high := lerpf(-.115,-.040,fade(t,-2.,13.))-.10*fade(t,PULL+2.2,6.)
	var wide := clampf((high+.148)/.10,0.,1.)
	water.visible = high>-.136
	water.position = BOWL+Vector3(0,high+.0012*sin(t*9.)*(1.-fade(t,SHUT_OFF,1.5)),0)
	water.scale = Vector3(.205,1.,.27)*lerpf(.45,.955,sqrt(wide))
	ink.albedo_color = Color(.30,.07,.05,.60).lerp(Color(.25,.0,.002,.97),fade(t,0.,10.))
	stream.visible = t<SHUT_OFF+.15
	var from := BOWL.y+.09
	stream.position = Vector3(BOWL.x+.052,(from+water.position.y)*.5,BOWL.z-.02)
	stream.scale = Vector3(1.,from-water.position.y,1.)
	ring.visible = t>PULL+4.
	ring.fresh = .75
	for one in splash:
		one.grow = fade(t,-1.,9.)
	var man: HareStoryActing = people.husband
	man.person.bleed(["hand_l","hand_r","cuff_l","cuff_r"],.8-.4*fade(t,0.,10.),1.1-.75*fade(t,0.,11.))
	pose_all(t)
	clump.visible = t>PULL+1.4 and man.person.visible
	clump.position = man.spot("middle_03_l")+Vector3(0,-.01,0)
	clump.rotation = Vector3(.12*sin(t*3.1),0,.10*sin(t*2.6))
	tooth.visible = t>54.6 and (t<58. or t>72.6)
	tooth.position = tooth_at()+Vector3(0,.006,0) if t>70. else people.child.spot("middle_01_r").lerp(man.spot("middle_01_r"),fade(t,56.6,.2))+Vector3(0,.022,0)
