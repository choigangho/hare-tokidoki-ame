extends RefCounted
## 말풍선을 보는 짧은 컷. 켜기: -- --talk 폴더 orbit:처음-끝 … (장은 1초에 30). 놀 때는 쓰이지 않는다.
const RATE := 30.
const WORDS := [[.35,"막차까지 이십 분 남았어요."],[3.7,"우산 없으시면, 같이 쓰고 가요."]]
var girl: MeshInstance3D
var mate: MeshInstance3D
var speech: Node3D

func play(town: Control,args: PackedStringArray) -> void:
	for w: Node3D in town.walkers: w.hide()
	speech = town.voices()
	var k := args.find("--talk")
	for want: String in args.slice(k+2):
		if want.begins_with("--"): break
		var part := want.split(":")
		var span := part[1].split("-")
		var first := int(span[0])
		var last := int(span[-1])
		told = -1
		stage_(town,part[0])
		RenderingServer.render_loop_enabled = false
		town.clock = 49.6
		var lead := 6 if first==0 else mini(first,45)
		for i in range(0 if first>0 else -lead,last+1):
			var t := i/RATE
			call(part[0],town,t)
			var draw := i>=first-5 if part[0]!="cards" else i%10>=4
			for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draw else SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled = draw
			if draw: await RenderingServer.frame_post_draw
			else: await town.get_tree().process_frame
			if i>=first and (part[0]!="cards" or i%10==9): town.get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png"%[args[k+1],part[0],i])

const SPOT := Vector3(-24.6,0,.5)
func stage_(town: Control,_title: String) -> void:
	speech.clear()
	if girl: return
	girl = town.actor("suit_idle",SPOT,0.)
	for l: Array in [[Vector3(-23.6,2.1,2.),"ffc890",1.3,3.6],[Vector3(-25.8,2.2,-.9),"ffb070",1.1,3.6]]:
		var lamp := OmniLight3D.new()
		lamp.position = l[0]
		lamp.light_color = Color(l[1])
		lamp.light_energy = l[2]
		lamp.omni_range = l[3]
		town.stage.add_child(lamp)

# 사람 둘레를 반 바퀴
var told := -1
func orbit(town: Control,t: float) -> void:
	var u := smoothstep(0.,1.,clampf((t-.6)/5.8,0.,1.))
	eye_at(town,lerpf(-1.62,1.62,u),1.75-.12*sin(u*PI),1.5)
	girl.set_meta("heading",0.)
	girl.remove_meta("face")
	for i in WORDS.size():
		if i>told and t>=WORDS[i][0]:
			told = i
			speech.say(WORDS[i][1],girl,{"mouth":Vector3(0,1.47,0),"head":.24,"look":"suit"},town.clock)

func low(town: Control,t: float) -> void:      # 낮은 데서 올려다본다
	orbit(town,t)
	town.eye.position = SPOT+Vector3(-1.1,.35,.9)
	town.eye.look_at(SPOT+Vector3(0,1.45,0))

# 라멘집 카운터: 셋이 잇달아 말한다. 겹치지 않고 화면 안에 드는지 본다
func seats(town: Control,t: float) -> void:
	var shop: Node3D = town.shop_of("ramen")
	shop.hold = 1.
	shop.gap = 1.
	shop.spread = 1.
	town.eye.fov = 66.
	town.eye.position = Vector3(-27.4,1.6,7.4)
	town.eye.look_at(Vector3(-25.6,1.35,6.4+.5*t))
	if not shop.folk: return
	shop.folk.busy_until = town.clock+9.
	if shop.folk.hint: shop.folk.hint.hide()
	for k: Array in [[.3,"suit","막차까지 이십 분 남았어요."],[.9,"girl","물 좀 더 주세요."],[1.3,"grandpa","서서 먹을 거야?"],[1.7,"chef","면은 사십 초."]]:
		if t>=k[0] and t<k[0]+.02: shop.folk.bubble(k[2],shop.folk.all[k[1]],town.clock)

# 닫힌 가게 밖: 벽 너머의 말은 보이지 않아야 한다. 길에 선 사람은 화면 가장자리에 걸려 있다
func wall(town: Control,t: float) -> void:
	seats(town,t)
	var shop: Node3D = town.shop_of("ramen")
	shop.hold = 0.
	town.eye.position = Vector3(-32.5,1.6,2.4)
	town.eye.look_at(Vector3(-26.,1.5,3.6))
	if t>=.5 and t<.52: speech.say("우산 없으시면, 같이 쓰고 가요.",girl,{"mouth":Vector3(0,1.47,0),"head":.24,"look":"suit"},town.clock)

# 라멘집 사람 아홉을 한 사람씩 가까이서. 열 장마다 다음 사람이고, 글자는 다 나와 있다
const CARDS := [["suit","mt_suit_out","막차까지 이십 분 남았어요.",-1.35,1.05],["girl","mt_girl_in","여기 앉으면 솥 소리가 들려요.",1.35,1.0],["grandpa","mt_grandpa_out","저 등은 내가 달았어.",-1.35,1.0],
	["worker","mt_worker_in","밤길 조심해.",1.35,1.05],["mate","mt_mate_meet","주문표는 저 줄로 가요.",.35,1.36],["chef","chef_toss","면은 사십 초.",.5,1.5],
	["wokker","mt_wokker_toss","한 걸음만 뒤로. 기름 튀어.",-.5,1.5],["student","mt_student_meet","내일 시험이에요.",.9,1.05],["aunt","mt_aunt_meet","얘는 배고프면 말이 없어요.",-.9,1.02]]
func cards(town: Control,t: float) -> void:
	var i := mini(int(t*RATE+.5)/10,CARDS.size()-1)
	var k: Array = CARDS[i]
	town.play(girl,k[1],(9.5 if "_toss" not in k[1] else 2.)/town.people.clips[k[1]][2])
	girl.set_meta("heading",k[3])
	girl.set_meta("face",-k[3]*.4 if "_toss" not in k[1] else k[3])
	town.eye.fov = 40.
	town.eye.position = SPOT+Vector3(0,k[4]+.16,1.9)
	town.eye.look_at(SPOT+Vector3(0,k[4]+.16,0))
	if i>told:
		told = i
		speech.say(k[2],girl,{"mouth":Vector3(0,k[4],0),"head":.21,"look":k[0],"stay":9.},town.clock-4.)

func eye_at(town: Control,angle: float,far: float,tall: float) -> void:
	town.eye.fov = 58.
	town.eye.position = SPOT+Vector3(sin(angle)*far,tall,cos(angle)*far)
	town.eye.look_at(SPOT+Vector3(0,1.52,0))
