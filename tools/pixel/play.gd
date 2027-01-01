extends SceneTree
# 사람이 하듯 자판과 마우스 입력만 넣어 거리를 걸으며 찍는다. 눈의 자리는 건드리지 않는다: 걷기·부딪힘·문·말은 모두 놀 때의 코드가 한다.
#   길만 보기(12초): godot --headless --path game --fixed-fps 30 --script 이파일 -- --plan=ramen
#   그림: godot --path game --fixed-fps 30 --resolution 640x360 --audio-driver Dummy --script 이파일 -- --plan=ramen --out=폴더 [--from=0 --to=900 --every=1]
#   소리: godot --path game --fixed-fps 30 --write-movie 폴더/a.avi --script 이파일 -- --plan=ramen --mute-picture   (그림은 안 그리고 소리만 남는다)
# 입력과 난수가 같으면 걸음도 같아서, 그림과 소리를 따로 받아도 맞는다.
# PLAN 한 줄: [할 일, …]
#   ["go",[x,z],보는 자리 또는 null]   W 를 누른 채 그 자리까지(옆으로 벗어나면 마우스로 방향을 고친다)
#   ["see",[x,높이,z],초]              멈춰 서서 그쪽을 본다
#   ["wait",초]                        그대로 있는다
#   ["hold",[x,높이,z],초,"L"]         그쪽을 보며 마우스 단추를 누르고 있는다(L 왼쪽, R 오른쪽). 넷째 뒤에 숫자를 주면 먼저 그만큼 바라본 다음에 누른다
#   ["till",상태,[x,높이,z],한도]       라멘집의 한 끼(Meal.gd)가 그 상태가 될 때까지 그쪽을 본다
#   자리 앞에 "in" 을 붙이면 라멘집 안의 좌표다: ["in",x,높이,z]
#   ["key","S",초]                     자판 하나를 누르고 있는다
var PLANS := {}
var town: Control
var down := {}
var hand := Vector2.ZERO      # 지금 마우스가 움직이는 빠르기(라디안/초)
var dice := RandomNumberGenerator.new()
var out := ""
var from := 0
var to_ := 99999
var every := 1
var n := 0
var stops: PackedStringArray = []      # --at=120,455 처럼 몇 장만 골라 찍을 때. 그 앞의 --lead=2 장은 안개를 가라앉히려고 그리기만 한다
var seen_ := {}

func ask(k: String,or_ := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k): return a.trim_prefix(k)
	return or_

func press(code: Key,on: bool) -> void:
	if down.get(code,false)==on: return
	down[code] = on
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = on
	Input.parse_input_event(e)

func click(which: MouseButton,on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = on
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if which==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if on else 0
	Input.parse_input_event(e)

func spot(a: Array) -> Vector3: return town.shop_of("ramen").to_global(Vector3(a[1],a[2],a[3])) if a[0] is String else Vector3(a[0],a[1],a[2])

func still() -> void:
	for code: Key in [KEY_W,KEY_A,KEY_S,KEY_D]: press(code,false)

func aim(at: Vector3) -> Vector2:
	var d: Vector3 = at-town.eye.position
	return Vector2(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))

# 손목이 마우스를 미는 것처럼: 늦게 출발해 빨라졌다가 목표 앞에서 느려진다. 가는 떨림이 조금 남는다
func push(want: Vector2,quick: float) -> void:
	var dt := 1./30.
	var off := Vector2(wrapf(want.x-town.turn.x,-PI,PI),want.y-town.turn.y)
	hand += (off*quick*quick-hand*2.*quick)*dt*.92
	hand = hand.limit_length(2.6)
	var e := InputEventMouseMotion.new()
	e.relative = -(hand*dt)/.0022
	if DisplayServer.get_name()=="headless": town.turn = Vector2(town.turn.x+hand.x*dt,clampf(town.turn.y+hand.y*dt,-1.2,1.2))      # 창이 없으면 마우스가 잡히지 않는다. 길만 볼 때
	else: Input.parse_input_event(e)

func frame() -> void:
	var k := n-from
	var wanted := out!="" and n<=to_ and k>=-5 and (posmod(k,every)==0 or posmod(k,every)>every-5)      # 안개가 자리 잡게 몇 장 먼저 그린다
	var keep_ := k>=0 and k%every==0
	if stops:
		keep_ = str(n) in stops
		wanted = out!="" and range(n,n+1+int(ask("--lead=","2"))).any(func(i: int) -> bool: return str(i) in stops)
	if out=="" : await process_frame
	else:
		for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
		RenderingServer.render_loop_enabled = wanted
		if wanted: await RenderingServer.frame_post_draw
		else:
			if n%10==0: RenderingServer.force_draw(false)      # 그리지 않는 동안에도 올리던 그림을 비워 램이 쌓이지 않게
			await process_frame
		if wanted and keep_: town.get_viewport().get_texture().get_image().save_png("%s/%05d.png"%[out,n])
	n += 1
	for b: RefCounted in town.voices().all:
		if b.words!=seen_.get(b.who,""):
			seen_[b.who] = b.words
			print("말 %.1f초 %s: %s (%s)"%[n/30.,b.look if "look" in b else "",b.words.replace("\n"," "),b.to])
	if n%30==0 and "--minds" in OS.get_cmdline_user_args() and town.host:
		for one: RefCounted in town.host.folk.all.values():
			if town.voices().mind(one.node)>.03: print("   마음 ",one.name," %.2f 말하는중 %s 돌아봄 %.1f 숨 %.1f"%[town.voices().mind(one.node),one.talking,one.turn,one.wait])
	if n%30==0: print("초 %d 보는쪽 %.0f° 자리 %.2f %.2f %.2f 가게 %s"%[n/30,rad_to_deg(town.turn.x),town.eye.position.x,town.eye.position.y,town.eye.position.z,town.host.trade if town.host else "-"])

func act(job: Array) -> void:
	match job[0]:
		"go":
			var to := Vector2(job[1][0],job[1][1])
			var was := INF
			var stuck := 0
			while true:
				var me := Vector2(town.eye.position.x,town.eye.position.z)
				var far := me.distance_to(to)
				if far<.12 or far<.5 and far>was: break
				stuck = stuck+1 if absf(was-far)<.002 else 0
				if stuck>45: print("BAD 막힘 ",me," → ",to); break
				was = far
				var way := atan2(-(to.x-me.x),-(to.y-me.y))
				var look := Vector2(way,-.05)
				if job.size()>2 and job[2]: look = aim(spot(job[2]))
				push(look,4.2)
				# 몸이 보는 쪽과 갈 쪽의 차이만큼 자판을 고른다(옆을 보며 걸으면 W 에 A 나 D 가 붙는다)
				var slip := wrapf(way-town.turn.x,-PI,PI)
				press(KEY_W,absf(slip)<1.18)
				press(KEY_S,absf(slip)>1.96)
				press(KEY_A,slip>.39 and slip<2.75)
				press(KEY_D,slip<-.39 and slip>-2.75)
				await frame()
		"see":
			still()
			for i in int(job[2]*30.):
				push(aim(spot(job[1])),job[3] if job.size()>3 else 4.6)
				await frame()
		"hold":
			still()
			for i in int((job[4] if job.size()>4 else 0.)*30.):
				push(aim(spot(job[1])),5.)
				await frame()
			var b := MOUSE_BUTTON_RIGHT if job.size()>3 and job[3]=="R" else MOUSE_BUTTON_LEFT
			click(b,true)
			for i in maxi(2,int(job[2]*30.)):
				push(aim(spot(job[1])),5.)
				await frame()
			click(b,false)
			await frame()
		"till":
			still()
			for i in int(job[3]*30.):
				var meal: RefCounted = town.shop_of("ramen").meal
				if meal and meal.state==int(job[1]): break
				if i==int(job[3]*30.)-1: print("BAD 안 바뀜 ",job[1]," 지금 ",meal.state)
				push(aim(spot(job[2])),3.6)
				await frame()
		"wait":
			still()
			for i in int(job[1]*30.):
				push(town.turn,5.)
				await frame()
		"key":
			press(OS.find_keycode_from_string(job[1]),true)
			for i in int(job[2]*30.):
				if job.size()>3: push(aim(spot(job[3])),4.)
				await frame()
			press(OS.find_keycode_from_string(job[1]),false)

func _init() -> void:
	PLANS = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/play.json"))
	var plan: Dictionary = PLANS[ask("--plan=","ramen")]
	town = load("res://pixel/Street.tscn").instantiate()
	town.filming = ask("--out=")!=""      # 사람 그림을 그 자리에서 읽는다. 찍는 장은 늦게 와도 되니 비어 보이지 않게
	root.add_child(town)
	await process_frame
	town.eye.position = Vector3(plan.at[0],1.6,plan.at[1])
	town.turn = aim(Vector3(plan.face[0],plan.face[1],plan.face[2]))
	town.clock = plan.get("clock",0.)
	out = ask("--out=")
	from = int(ask("--from=","0"))
	to_ = int(ask("--to=","99999"))
	every = int(ask("--every=","1"))
	if ask("--at="): stops = ask("--at=").split(",")
	if "--mute-picture" in OS.get_cmdline_user_args():
		for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if "--who" in OS.get_cmdline_user_args():
		for s: Node3D in town.shops: print("가게 ",s.trade," ",s.global_position)
		await process_frame
		for one: RefCounted in town.shop_of("ramen").folk.all.values(): print(one.name," ",one.node.global_position)
	if out:      # 그래픽카드 없이 찍을 때의 짐을 던다: 먼 등의 그림자와, 바닥에 비친 그림 속의 등 그림자
		for l: Light3D in root.find_children("*","OmniLight3D",true,false)+root.find_children("*","SpotLight3D",true,false):
			l.distance_fade_enabled = true
			l.distance_fade_begin = 90.
			l.distance_fade_length = 10.
			l.distance_fade_shadow = 12.
		town.below.positional_shadow_atlas_size = 0
	for job: Array in plan.jobs:
		if n>to_: break
		await act(job)
	still()
	print("장 ",n)
	if "--mute-picture" in OS.get_cmdline_user_args(): quit()      # 소리 파일을 마저 닫아야 한다
	else: OS.kill(OS.get_process_id())
