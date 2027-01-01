extends Node3D
## 상점가의 소리. 거리에 하나만 있고, 가게는 noises(ears) 를 두어 제 소리를 맡긴다(shops/Book.gd 가 본보기).
##   ears.cue(가게, 사람, "page", [.22,.38], -4.)     그 사람의 동작이 그만큼 지났을 때마다 그 자리에서 난다
##   ears.beat(가게, 자리, "tick", 1., .5, -14.)       몇 초마다 한 번(간격, 첫 때)
##   ears.bed(가게, "bed_room", -28.)                가게 안에 들어서면 깔리는 바탕. 자리를 주면 거기서 난다
## 발소리는 내 자리가 옮겨 간 만큼 저절로 난다. 가게의 ground_of(p) 가 바닥을 알려 준다(wood concrete …, 삐걱대는 단은 creak).
## 크기는 여기 LOUD 만 고친다. 소리가 들리는 영상은 tools/pixel/hear.sh.
const HERE := "res://pixel/sound/"
const STORE := "res://assets/audio/story/"
const VOICE := "res://assets/audio/"
# 이름: 크기(dB). 파일은 모두 가장 큰 자리가 -20dBFS 로 같다
const LOUD := {"page":-1.,"shut":0.,"pull":-3.,"put":-3.,"tick":-11.,"creak":-3.,"cloth_soft":-6.,"wood_close":-3.,"wood_open":-3.,
	"step_wood":-3.,"step_concrete":-7.,"step_soft":-2.,
	"sizzle":-4.,"clank":-9.,"slurp":-7.,"bowl":-5.,"flick":-8.,"drip":-12.,"door_slide":-3.}
const CHANCE := {"page":.7,"slurp":.5}      # 늘 나면 부산한 것
# 책장은 서가에 막혀 가까운 것만 들린다. 여럿이 함께 넘겨도 부스럭거리는 방이 되지 않게
const REACH := {"page":4.6,"cloth_soft":4.5,"pull":5.5,"put":6.,"slurp":6.}
const STRIDE := .72
var town: Control
var shelf := {}          # 이름 → 소리 벌
var last := {}           # 이름 → 방금 낸 벌의 번호
var cues: Array = []
var beats: Array = []
var beds: Array = []
var doors: Array = []
var veils: Array = []
var at := Vector3.INF    # 내 귀
var walked := .4
var then := -1.
var dice := RandomNumberGenerator.new()
var room: AudioEffectReverb
var low: AudioEffectLowPassFilter
var tape: AudioEffectCapture
var reel: FileAccess

static func of(town_in: Control) -> Node3D:
	if DisplayServer.get_name()=="headless" or "--shots" in OS.get_cmdline_user_args():
		return null
	if not town_in.has_meta("ears"):
		var ears: Node3D = load("res://pixel/Ears.gd").new()
		ears.town = town_in
		town_in.set_meta("ears",ears)
		town_in.street.add_child(ears)
	return town_in.get_meta("ears")

func _ready() -> void:
	process_priority = 5      # 거리가 나를 옮긴 다음에 듣는다
	dice.seed = 71
	town.world.audio_listener_enable_3d = true
	for title: String in ["Shop","Hush"]:       # Hush 는 다른 층이나 벽 너머에서 나는 소리
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,title)
	low = AudioEffectLowPassFilter.new()
	low.cutoff_hz = 900.
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Hush"),low)
	AudioServer.set_bus_send(AudioServer.get_bus_index("Hush"),"Shop")
	room = AudioEffectReverb.new()
	room.predelay_feedback = 0.
	room.hipass = .15
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Shop"),room)
	bed(null,"bed_lobby",-27.)       # 멀리서 웅성대는 시장
	var args := OS.get_cmdline_user_args()
	if "--hear" in args:
		tape = AudioEffectCapture.new()
		tape.buffer_length = 2.
		AudioServer.add_bus_effect(0,tape)
		reel = FileAccess.open(args[args.find("--hear")+1],FileAccess.WRITE)

func stock(title: String) -> Array:
	if title in shelf:
		return shelf[title]
	var found: Array = []
	for path: String in [HERE+title,STORE+title,VOICE+title]:
		for i in range(-1,12):
			var file := ProjectSettings.globalize_path(path+("" if i<0 else "_%d"%i)+".ogg")
			if FileAccess.file_exists(file):
				found.append(AudioStreamOggVorbis.load_from_file(file))
		if found:
			break
	if not found:
		push_warning("소리 없음: "+title)
	shelf[title] = found
	return found

# ---- 가게가 맡기는 것
func cue(shop: Node3D,who: Node3D,title: String,when: Array,db := 0.) -> void:
	cues.append([shop,who,title,when,db,-1.,who.get_meta("clip")])

func beat(shop: Node3D,where: Vector3,title: String,every: float,first := 0.,db := 0.,far := 7.) -> void:
	beats.append([shop,where,title,every,first,db,far])

func bed(shop: Node3D,title: String,db: float,where := Vector3.INF,reach := 6.) -> void:
	var all := stock(title)
	if not all:
		return
	var stream: AudioStreamOggVorbis = all[0].duplicate()
	stream.loop = true
	var node: Node
	if where==Vector3.INF:
		node = AudioStreamPlayer.new()
		add_child(node)
	else:
		node = AudioStreamPlayer3D.new()
		node.unit_size = 1.1
		node.max_distance = reach
		node.attenuation_filter_cutoff_hz = 20500.
		shop.add_child(node)
		node.position = where
	node.stream = stream
	node.bus = "Shop"
	node.volume_db = -70.
	beds.append([shop,node,db,where])

func door(shop: Node3D,where: Vector3,opened: String,shut_: String) -> void:
	doors.append([shop,where,opened,shut_,0.])

# 문에 건 천. 그 줄(z)을 지나갈 때마다 스친다
func veil(shop: Node3D,z: float,half: float) -> void:
	veils.append([shop,z,half,INF])

# ---- 소리 내기
func wide_of(shop: Node3D,where: Vector3) -> float:
	# 거리와 가게 안 사이는 문이 열린 만큼만 새고, 층이 다르면 천장이 막는다.
	var ear := shop.to_local(at)
	var out := 0.
	if (ear.z>0.)!=(where.z>.1):
		out -= lerpf(20.,5.,shop.gap)
	if absf(ear.y-1.6-where.y+.8)>2.2:
		out -= 11.
	return out

func ring(shop: Node3D,where: Vector3,title: String,db := 0.,far := 8.) -> void:
	var from := shop.to_global(where)
	if at.distance_to(from)>far:
		return
	var all := stock(title)
	if not all:
		return
	var node := AudioStreamPlayer3D.new()
	var cut := wide_of(shop,where)
	node.stream = all[choose(title,all.size())]
	node.volume_db = LOUD.get(title.get_file(),-2.)+db+cut+dice.randf_range(-1.5,1.)
	node.pitch_scale = dice.randf_range(.95,1.05)
	node.unit_size = 1.3
	node.max_distance = far
	node.attenuation_filter_cutoff_hz = 20500.
	node.bus = "Hush" if cut<-9. else "Shop"
	add_child(node)
	node.global_position = from
	node.finished.connect(node.queue_free)
	node.play()
	if tape:
		print("소리 %6.1f초 %s %.1fm %+.0fdB"%[Engine.get_process_frames()/15.,title,at.distance_to(from),node.volume_db])

func choose(title: String,n: int) -> int:
	# 같은 벌이 잇따라 나지 않게
	var k := dice.randi()%n
	if n>1 and k==last.get(title,-1):
		k = (k+1)%n
	last[title] = k
	return k

func own_(title: String,db := 0.) -> void:
	var all := stock(title)
	if not all:
		return
	var node := AudioStreamPlayer.new()
	node.stream = all[choose(title,all.size())]
	node.volume_db = LOUD.get(title,-2.)+db+dice.randf_range(-1.5,1.)
	node.pitch_scale = dice.randf_range(.94,1.05)
	node.bus = "Shop"
	add_child(node)
	node.finished.connect(node.queue_free)
	node.play()

# 비탈의 저녁(--quiet)에서는 QuietSound.gd 가 소리를 맡는다. 시장의 웅성임과 발소리는 거리 안에서만 난다
func far_() -> bool: return town.quiet!=null and town.quiet.sound!=null and not town.host and not town.in_street(at)

# ---- 늘 하는 일
func _process(delta: float) -> void:
	var ear: Vector3 = town.eye.global_position
	var now: float = town.clock
	var gone := (ear-at)*Vector3(1,0,1) if at!=Vector3.INF else Vector3.ZERO
	at = ear
	var host: Node3D = town.host
	walk(gone.length(),delta,host)
	if then>=0. and now>then and now-then<1.:
		for c: Array in cues:
			var who: Node3D = c[1]
			if who.get_meta("clip")!=c[6]:      # 하던 일을 멈추고 나를 보는 동안에는 나지 않는다
				c[5] = -1.
				continue
			var clip: Array = town.people.clips[who.get_meta("clip")]
			var turn_: float = fposmod(now*clip[2]/clip[0]+who.get_meta("start"),1.)
			for w: float in c[3]:
				if c[5]>=0. and fposmod(turn_-c[5],1.)<.5 and fposmod(w-c[5],1.)<=fposmod(turn_-c[5],1.) and fposmod(w-c[5],1.)>0.:
					if dice.randf()<CHANCE.get(c[2],1.):
						ring(c[0],c[0].to_local(who.global_position)+Vector3(0,.8,0),c[2],c[4],REACH.get(c[2],8.))
			c[5] = turn_
		for b: Array in beats:
			if floorf((now-b[4])/b[3])>floorf((then-b[4])/b[3]):
				ring(b[0],b[1],b[2],b[5],b[6])
	then = now
	for d: Array in doors:
		var g: float = d[0].gap
		if d[4]<=.03 and g>.03:
			ring(d[0],d[1],d[2],0.,12.)
		elif d[4]>=.12 and g<.12:
			ring(d[0],d[1],d[3],0.,12.)
		d[4] = g
	for v: Array in veils:
		var me: Vector3 = v[0].to_local(ear)
		var past: float = me.z-v[1]
		if v[3]*past<0. and absf(past)<.5 and absf(me.x)<v[2] and me.y<3.:
			own_("cloth_soft",4.)
		v[3] = past
	for b: Array in beds:
		var shop: Node3D = b[0]
		var goal: float = b[2]
		if shop==null:
			goal += -9. if host and host.to_local(at).z<-1.5 else 0.
			if far_(): goal = -70.
		elif b[3]==Vector3.INF:
			goal = goal if host==shop else -70.
		else:
			goal += wide_of(shop,b[3])
		var player: Node = b[1]
		player.volume_db = linear_to_db(lerpf(db_to_linear(player.volume_db),db_to_linear(goal),1.-exp(-delta*3.)))
		if not player.playing:
			player.play()
	# 지붕 덮인 거리는 넓게 울리고, 책이나 사람으로 찬 방은 짧고 먹먹하다.
	var small := 1. if host else 0.
	room.room_size = lerpf(room.room_size,lerpf(.72,.22,small),1.-exp(-delta*3.))
	room.damping = lerpf(room.damping,lerpf(.5,.85,small),1.-exp(-delta*3.))
	room.wet = lerpf(room.wet,lerpf(.16,.07,small),1.-exp(-delta*3.))
	if tape:
		var n := tape.get_frames_available()
		if n>0:
			reel.store_buffer(tape.get_buffer(n).to_byte_array())
			reel.flush()

func walk(step: float,delta: float,host: Node3D) -> void:
	if far_(): return
	if step>1.5:      # 걸은 것이 아니라 옮겨진 것
		return
	if step<.12*delta:
		walked = minf(walked,STRIDE*.6)
		return
	walked += step
	var stairs: bool = host!=null and host.has_method("ground_of") and host.ground_of(host.to_local(at))=="creak"
	if walked<(STRIDE*.72 if stairs else STRIDE):
		return
	walked = 0.
	var pace := clampf(step/delta,.4,3.)
	var kind := "concrete"
	if host:
		kind = host.ground_of(host.to_local(at)) if host.has_method("ground_of") else "wood"
	own_("step_wood" if kind=="creak" else "step_"+kind,-3.+2.*minf(pace,2.))
	if kind=="creak" or kind=="wood" and dice.randf()<.12:
		own_("creak",0. if kind=="creak" else -6.)
