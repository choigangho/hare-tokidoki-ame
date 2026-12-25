class_name HareWeatherSound extends Node3D
## 바람과 비의 소리. 세기는 날씨(Weather.gd)에서 읽고, 듣는 자리(트인 곳, 담 뒤, 지붕 밑, 방 안)에 따라 섞는다.
## 파일은 tools/audio/make_weather.py가 만든다. 녹음의 돌풍은 펴 두었으므로 세고 약해지는 흐름은 모두 여기서 낸다.
const FOLDER := "res://assets/audio/weather/"
const BEDS := ["gale","rumble","leaves","whistle","wire","rain_light","rain_heavy","canopy","roof","tile","tin","drops"]
# 지붕의 재질마다 두드리는 소리(Cover.gd의 번호 순서). 콘크리트와 그 밖의 지붕은 유리 지붕 소리를 작게 쓴다.
const DRUMS := ["roof","tile","tin"]
const SILENT := -60.
## 방마다 바깥 소리가 막히는 높이(Hz), 바깥 소리의 크기, 지붕 두드리는 소리의 크기, 틈바람의 크기(dB), 지붕의 소리
const ROOMS := {
	"kiriya":[900.,-13.,-24.,-14.,"tile"],     # 1층 가게, 유리문
	"science":[1100.,-13.,-17.,-9.,"roof"],    # 4층, 창이 많다
	"stairs":[700.,-15.,-22.,-6.,"roof"],      # 콘크리트 계단실, 방화문 틈
	"gym":[600.,-16.,-7.,-12.,"tin"],         # 넓은 철판 지붕
	"boiler":[420.,-20.,-20.,-13.,"tin"],     # 뒤채 아래층
	"backstairs":[420.,-20.,-26.,-8.,"roof"],  # 땅에 묻힌 계단
	"akiya":[1900.,-12.,-9.,-7.,"tile"],       # 덧문이 떨어지고 천장이 샌 빈집
}
const ROOM := [800.,-15.,-18.,-12.,"roof"]
## 방마다의 울림: 방의 크기 0~1, 고음이 먹는 정도 0~1, 울림의 몫 0~1
const ECHOES := {
	"kiriya":[.16,.75,.07],      # 나무와 천이 많은 작은 가게
	"science":[.42,.4,.16],      # 빈 교실
	"stairs":[.74,.2,.3],        # 콘크리트 계단실
	"gym":[.88,.35,.36],         # 큰 마루와 철판 지붕
	"boiler":[.4,.25,.24],
	"backstairs":[.5,.2,.3],
	"akiya":[.2,.7,.07],         # 다다미와 흙벽
}
const ECHO := [.4,.4,.16]
const OPEN_AIR := 20500.
# 나무마다 따로 들리는 거리(m)와 한꺼번에 우는 나무 수
const TREE_FAR := 42.
const TREES := 3
# 홈통 끝의 물소리가 들리는 거리(m)와 한꺼번에 나는 수
const SPOUT_FAR := 13.
const SPOUTS := 3
# 도랑에 흐르는 물소리가 들리는 거리(m)와 한꺼번에 나는 수
const BROOK_FAR := 9.
const BROOKS := 2
# 천둥. 소리의 빠르기(m/s)와 녹음 수
const AIRSPEED := 340.
const THUNDERS := 2

var town: Node3D
## 비 그림이 보일 때만 빗소리를 낸다(Air.gd).
var falling := false
var beds := {}
var shares := {}
var trees: Array[AudioStreamPlayer3D] = []
var roots := PackedVector3Array()
var drains: Array[AudioStreamPlayer3D] = []
var feet := PackedVector3Array()
var brooks: Array[AudioStreamPlayer3D] = []
var beds_of_water := PackedVector3Array()
var claps: Array[AudioStreamPlayer3D] = []
# 번쩍였지만 아직 소리가 닿지 않은 번개: 남은 초, 친 자리, 거리, 세기
var coming := []
var asked := false
var roofs: Image
## 지붕의 재질(Cover.gd). 없으면 모두 유리 지붕으로 친다.
var skins: Image
var crowns := PackedVector4Array()
var area := Vector4.ZERO
var bus := ""
var wait := 0.
# 듣는 자리. 0.2초마다 다시 살피고 소리는 매 프레임 부드럽게 따라간다.
var place := {"cover":0.,"eaves":0.,"shade":0.,"hall":0.,"ring":0.,"leaf":0.,"over":[0.,0.,0.],"by":[0.,0.,0.]}
var ring := [.2,.5,0.]
var rain := 0.
var cutoff := OPEN_AIR

func build(target: Node3D) -> void:
	town = target
	bus = channel()
	for file: String in BEDS:
		var bed := AudioStreamPlayer.new()
		bed.stream = clip(file)
		bed.volume_db = SILENT
		# 지붕 두드리는 소리는 건물을 타고 바로 들리므로 막지 않고 울리기만 한다.
		bed.bus = &"Place" if file in DRUMS else StringName(bus)
		add_child(bed)
		beds[file] = bed
		shares[file] = 0.
	for i in TREES:
		trees.append(voice(beds.leaves.stream,7.,TREE_FAR))
	var water := clip("spout")
	for i in SPOUTS:
		drains.append(voice(water,1.6,SPOUT_FAR))
	for i in BROOKS:
		brooks.append(voice(clip("trickle"),1.1,BROOK_FAR))
	for i in THUNDERS:
		var clap := voice(clip("thunder_%d"%i,false),1.,0.)
		# 크기는 거리에 맞춰 직접 정하고 방향만 쓴다.
		clap.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		clap.attenuation_filter_cutoff_hz = OPEN_AIR
		clap.max_polyphony = 2
		claps.append(clap)

func voice(stream: AudioStream,near: float,far: float) -> AudioStreamPlayer3D:
	var ear := AudioStreamPlayer3D.new()
	ear.stream = stream
	ear.bus = bus
	ear.unit_size = near
	ear.max_distance = far
	ear.max_db = -3.
	ear.volume_db = SILENT
	add_child(ear)
	return ear

## 홈통이 길에 물을 쏟는 자리를 적어 둔다. 홈통을 만든 쪽에서 부른다. 도랑(Runnel.gd)은 brooks 로 적는다.
static func spout(parent: Node3D,at: Vector3,group := "spouts") -> void:
	var foot := Marker3D.new()
	foot.position = at
	foot.add_to_group(group)
	parent.add_child(foot)

static func clip(file: String,endless := true) -> AudioStreamOggVorbis:
	var stream := AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(FOLDER+file+".ogg"))
	if stream:
		stream.loop = endless
	return stream

## 바깥 소리가 지나는 두 통로. Weather에서 방에 막히고, Place에서 자리의 울림을 얻어 나간다.
## 동물(Voices.gd)과 철길(RailSound.gd)도 Weather로 보낸다. 모습을 껐다 켜도(F8) 하나씩만 둔다.
static func channel() -> String:
	if AudioServer.get_bus_index("Place")<0:
		var hall := AudioEffectReverb.new()
		hall.dry = 1.
		hall.wet = 0.
		hall.predelay_feedback = 0.
		hall.hipass = .12
		# 태풍의 돌풍이 여러 소리와 겹쳐도 깨지지 않게 한다.
		var lid := AudioEffectHardLimiter.new()
		lid.ceiling_db = -2.
		add_channel("Place","Master",[hall,lid])
	if AudioServer.get_bus_index("Weather")<0:
		var sieve := AudioEffectLowPassFilter.new()
		sieve.cutoff_hz = OPEN_AIR
		sieve.resonance = .3
		add_channel("Weather","Place",[sieve])
	return "Weather"

static func add_channel(title: String,next: String,effects: Array) -> void:
	AudioServer.add_bus()
	var at := AudioServer.bus_count-1
	AudioServer.set_bus_name(at,title)
	AudioServer.set_bus_send(at,next)
	for effect: AudioEffect in effects:
		AudioServer.add_bus_effect(at,effect)

func set_cover(map: Image,where: Vector4) -> void:
	roofs = map
	area = where

func top(p: Vector2) -> float:
	if not roofs:
		return -INF
	var at := Vector2i(((p-Vector2(area.x,area.y))*area.z*roofs.get_width()).floor())
	return roofs.get_pixelv(at).r-16. if Rect2i(Vector2i.ZERO,roofs.get_size()).has_point(at) else -INF

## 지붕 소리마다의 크기 셋(유리, 기와, 양철)에 한 자리의 몫을 더한다.
func drum(p: Vector2,share: float,into: Array) -> void:
	var skin := 1
	if skins:
		var at := Vector2i(((p-Vector2(area.x,area.y))*area.z*skins.get_width()).floor())
		skin = roundi(skins.get_pixelv(at).g)
	if skin in [1,2,3]:
		into[skin-1] += share
	else:
		into[0] += share*.35

## 큰 나무의 가지 밑에 든 몫
func shelter(ear: Vector3) -> float:
	var most := 0.
	for crown in crowns:
		if absf(crown.x-ear.x)<crown.w and absf(crown.z-ear.z)<crown.w and ear.y>crown.y-1. and ear.y<crown.y+9.:
			most = maxf(most,1.-smoothstep(.55,1.,Vector2(crown.x-ear.x,crown.z-ear.z).length()/crown.w))
	return most

## 머리 위가 덮인 몫, 가까운 처마, 바람을 막는 담과 집을 지붕 높이 지도에서 잰다.
func survey(ear: Vector3,heading: Vector2) -> Dictionary:
	var flat := Vector2(ear.x,ear.z)
	var over := [0.,0.,0.]
	var by := [0.,0.,0.]
	var cover := 0.
	if top(flat)>ear.y+.3:
		cover = 1.
		drum(flat,1./9.,over)
	var near := 0.
	var hall := 0.
	var walls := 0.
	for i in 8:
		var way := Vector2.from_angle(TAU*i/8.)
		if top(flat+way*.7)>ear.y+.3:
			cover += 1.
			drum(flat+way*.7,1./9.,over)
		if top(flat+way*2.2)>ear.y+.3:
			near += 1.
			drum(flat+way*2.2,1./16.,by)
		if top(flat+way*4.)>ear.y+.3:
			hall += 1.
			drum(flat+way*4.,1./16.,by)
		# 소리를 되돌려 줄 만큼 높고 가까운 벽
		for reach: float in [1.4,2.2,3.2,4.5,6.]:
			if top(flat+way*reach)>ear.y+1.2:
				walls += 1.-reach/9.
				break
	# 불어오는 쪽으로 거슬러 올라가며 가장 높이 가린 것을 찾는다.
	var steep := 0.
	# 머리 위에서 이어지는 지붕은 바람을 막는 담으로 치지 않는다(상점가, 처마 밑).
	var under := top(flat)>ear.y+.3
	var far := 1.
	while far<24.:
		# 담 한 장도 건너뛰지 않게 가까이는 촘촘히 본다.
		far += .5 if far<9. else 1.5
		var rise := top(flat-heading*far)-ear.y
		under = under and rise>.3
		if not under:
			steep = maxf(steep,rise/far)
	return {"cover":cover/9.,"eaves":smoothstep(0.,3.,near),"shade":smoothstep(.12,1.1,steep),
		"hall":cover/9.*smoothstep(.55,1.,hall/8.),"ring":smoothstep(.25,.7,walls/8.),
		"leaf":shelter(ear)*(1.-cover/9.),"over":over,"by":by}

## 자리의 울림(방의 크기, 고음이 먹는 정도, 울림의 몫). 트인 곳은 0, 벽이 가까운 골목은 짧게, 지붕이 넓게 덮인 상점가는 길게 울린다.
static func echo(spot: Dictionary,room := "") -> Array:
	if room!="":
		return ECHOES.get(room,ECHO)
	var alley: Array = [.24,.55,.12*spot.ring]
	var arcade: Array = [.62,.42,.24]
	var out := []
	for i in 3:
		out.append(lerpf(alley[i],arcade[i],spot.hall))
	return out

## 소리마다의 크기(dB). 게임 상태를 읽지 않아 검사와 소리 견본에서도 그대로 쓴다.
## speed: 귓가의 풍속, mean: 평균 풍속, fall: 비가 내리는 몫 0~1, wet: 젖음, room: ROOMS의 한 줄(밖이면 빈 배열)
static func mix(speed: float,mean: float,pour: float,fall: float,wet: float,spot: Dictionary,room := []) -> Dictionary:
	var inside := not room.is_empty()
	var out: float = room[1] if inside else 0.
	var covered: float = 1. if inside else spot.cover
	# 평균 바람이 세질수록 폭풍답게 들린다. 산들바람과 장마에서는 0이다.
	var storm := smoothstep(4.,9.,mean)
	# 담 뒤와 지붕 밑에서는 바람이 약하게 닿는다. 폭풍은 담을 돌아 들이친다. 방 안에서는 창 너머의 바람을 그대로 셈한다.
	var v := maxf(.1,speed*(1. if inside else (1.-lerpf(.5,.28,storm)*spot.shade)*(1.-lerpf(.25,.1,storm)*covered)))
	# 밀려왔다 빠지는 폭을 귀에는 실제 풍속보다 크게 들려준다.
	v *= pow(clampf(speed/maxf(mean,.2),.25,2.5),.45*storm)
	var db := {}
	db.gale = 34.*log10(v/9.)-5.+out
	# 낮은 울림은 벽과 창을 잘 지난다.
	db.rumble = lerpf(SILENT,40.*log10(v/9.)-3.+out*.5,smoothstep(0.,.5,storm))
	db.leaves = 22.*log10(v/6.)-12.+out
	# 지붕과 처마의 빈틈에서는 바람이 더 운다.
	db.whistle = lerpf(SILENT,room[3] if inside else -13.+4.*maxf(covered,spot.eaves),smoothstep(5. if inside else 5.5,12.,v))
	db.wire = lerpf(SILENT,-12.+out,smoothstep(6.5,14.,v))
	# 돌풍이 빗줄기를 몰아치면 빗소리도 함께 일렁인다.
	var sway := clampf(lerpf(6.,11.,storm)*log10(maxf(speed,.2)/maxf(mean,.2)),-2.5-1.5*storm,2.5+2.*storm)*smoothstep(2.,7.,mean)
	var rained := linear_to_db(maxf(fall,.0001))+sway+out-9.*(0. if inside else covered)
	# 가지 밑에서는 빗줄기가 잎에 걸려 굵은 방울로 떨어진다.
	var leaf: float = 0. if inside else spot.get("leaf",0.)
	db.canopy = SILENT if leaf<.01 else rained-1.+linear_to_db(leaf)-lerpf(7.,0.,pow(pour,.6))
	rained -= 5.*leaf
	db.rain_light = rained-3.-lerpf(9.,0.,smoothstep(0.,.3,pour))-5.*smoothstep(.5,1.,pour)
	db.rain_heavy = rained-4.+linear_to_db(maxf(pow(pour,1.2),.0001))
	# 바람에 실린 비는 지붕을 훨씬 세게, 몰아치듯 두드린다.
	var beat := linear_to_db(maxf(fall,.0001))-lerpf(15.,0.,pow(pour,.7))+storm*(5.+sway*(.5 if inside else 1.))
	var over: Array = spot.get("over",[covered,0.,0.])
	var by: Array = spot.get("by",[0.,0.,0.])
	for i in DRUMS.size():
		# 머리 위가 아니라도 가까운 지붕이 우는 소리는 작게 들린다.
		var loud: float = -7.+linear_to_db(maxf(over[i]+.35*by[i]*(1.-covered),.0001))
		if inside:
			loud = room[2] if room[4]==DRUMS[i] else SILENT
		db[DRUMS[i]] = beat+loud
	# 비가 그쳐도 처마는 마를 때까지 듣는다. 퍼부을 때는 빗소리에 묻힌다.
	var drip := smoothstep(.1,.6,wet)*maxf(spot.eaves,covered)*(1.-.9*pour*fall)
	db.drops = SILENT if inside else linear_to_db(maxf(drip,.0001))-5.
	for key: String in db:
		db[key] = clampf(db[key],SILENT,0.)
	return db

func _process(delta: float) -> void:
	# 정지 화면을 찍을 때는 소리를 내지 않는다.
	if town.preview:
		return
	if not asked:
		asked = true
		var village := town.get_node_or_null("Districts")
		if village:
			roots = village.camphors
			crowns = village.crowns
		# 번쩍이는 순간은 하늘(HareSky)이 알려 준다.
		var above: Variant = town.get("sky")
		if above is Object and above.has_signal("struck"):
			above.connect("struck",struck)
		for foot: Node3D in get_tree().get_nodes_in_group("spouts"):
			feet.append(foot.global_position)
		for foot: Node3D in get_tree().get_nodes_in_group("brooks"):
			beds_of_water.append(foot.global_position)
	var sky: HareWeather = town.weather
	var ear: Vector3 = town.camera.global_position
	var room := []
	if town.rooms and town.rooms.inside():
		room = ROOMS.get(town.rooms.place,ROOM)
	wait -= delta
	var look := wait<=0.
	if look:
		wait = .2
		place = survey(ear,sky.heading)
	rain = move_toward(rain,1. if falling else 0.,delta/3.)
	var want := mix(sky.speed_at(ear),sky.wind,sky.pour,rain,sky.wet,place,room)
	var follow := 1.-exp(-delta/.35)
	for file: String in BEDS:
		shares[file] = lerpf(shares[file],heard(want[file]),follow)
		sound(beds[file],shares[file])
	# 틈의 소리는 바람이 셀수록 높아진다.
	var blow := smoothstep(5.,15.,sky.speed_at(ear))
	beds.whistle.pitch_scale = lerpf(.85,1.18,blow)
	beds.wire.pitch_scale = lerpf(.8,1.25,blow)
	resound(echo(place,town.rooms.place if room else ""),1.-exp(-delta/.6))
	var goal: float = room[0] if room else OPEN_AIR
	cutoff *= pow(goal/cutoff,1.-exp(-delta/.18))
	var at := AudioServer.get_bus_index(bus)
	(AudioServer.get_bus_effect(at,0) as AudioEffectLowPassFilter).cutoff_hz = cutoff
	# 다 열렸을 때는 거르지 않는다.
	AudioServer.set_bus_effect_enabled(at,0,cutoff<OPEN_AIR*.97)
	rustle(ear,sky,look,follow,room[1] if room else 0.)
	var out: float = room[1] if room else 0.
	pour_out(drains,feet,SPOUT_FAR,-4.+linear_to_db(maxf(pow(sky.flow,.7),.0001))+out,ear,look,follow)
	# 도랑의 졸졸거림은 물이 적어도 들리고, 퍼부을 때는 빗소리에 묻힌다.
	pour_out(brooks,beds_of_water,BROOK_FAR,-5.+linear_to_db(maxf(pow(sky.flow,.4),.0001))+out,ear,look,follow)
	thunder(ear,delta,room[1] if room else 0.)

func resound(goal: Array,follow: float) -> void:
	for i in 3:
		ring[i] = lerpf(ring[i],goal[i],follow)
	var at := AudioServer.get_bus_index("Place")
	var hall := AudioServer.get_bus_effect(at,0) as AudioEffectReverb
	hall.room_size = ring[0]
	hall.damping = ring[1]
	hall.wet = ring[2]
	# 벽까지 다녀오는 시간
	hall.predelay_msec = lerpf(20.,60.,ring[0])
	AudioServer.set_bus_effect_enabled(at,0,ring[2]>.004)

## 가까운 녹나무마다 그 나무에 닿은 돌풍을 낸다. 바람이 나무에서 나무로 옮겨 가는 것이 들린다.
func rustle(ear: Vector3,sky: HareWeather,look: bool,follow: float,out: float) -> void:
	if look:
		seat(trees,roots,Vector3.UP*5.,ear,TREE_FAR)
	for player in trees:
		var loud := heard(clampf(24.*log10(maxf(sky.speed_at(player.position),.1)/6.)-6.+out,SILENT,0.)) if player.get_meta("on",false) else 0.
		sound(player,lerpf(heard(player.volume_db),loud,follow))

## 가까운 홈통 끝에서 물이 쏟아지고, 가까운 도랑에서 물이 흐른다.
func pour_out(players: Array[AudioStreamPlayer3D],places: PackedVector3Array,far: float,db: float,ear: Vector3,look: bool,follow: float) -> void:
	if look:
		seat(players,places,Vector3.ZERO,ear,far)
	for player in players:
		var loud := heard(clampf(db,SILENT,0.)) if player.get_meta("on",false) else 0.
		sound(player,lerpf(heard(player.volume_db),loud,follow))

## 번개가 친 순간. 소리는 거리만큼 늦게 닿는다.
func struck(at: Vector3,far: float,power: float) -> void:
	coming.append([far/AIRSPEED,at,far,power])

func thunder(ear: Vector3,delta: float,out: float) -> void:
	for bolt: Array in coming.duplicate():
		bolt[0] -= delta
		if bolt[0]>0.:
			continue
		coming.erase(bolt)
		# 가까운 것은 앞이 또렷한 녹음, 먼 것은 길게 구르는 녹음
		var clap := claps[0 if bolt[2]<2200. else 1]
		clap.position = ear+(bolt[1]-ear).normalized()*20.
		clap.volume_db = roar(bolt[2],bolt[3])+out*.6
		clap.pitch_scale = lerpf(1.05,.78,smoothstep(900.,5200.,bolt[2]))*randf_range(.95,1.05)
		clap.play()

## 거리(m)와 세기에 따른 천둥의 크기(dB). 낮은 소리라 벽을 잘 지난다.
static func roar(far: float,power: float) -> float:
	return -2.-15.*log10(maxf(far,900.)/900.)-5.*(1.-power)

## 가까운 자리에 소리를 하나씩 앉힌다. 이미 나는 소리는 그대로 두고, 멀어진 것만 조용해진 뒤 다른 자리로 넘긴다.
func seat(players: Array[AudioStreamPlayer3D],places: PackedVector3Array,lift: Vector3,ear: Vector3,far: float) -> void:
	var near: Array[Vector3] = []
	for place_at in places:
		if place_at.distance_to(ear)<far:
			near.append(place_at+lift)
	near.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.distance_squared_to(ear)<b.distance_squared_to(ear))
	near = near.slice(0,players.size())
	for player in players:
		var kept := near.find(player.position)
		if kept>=0:
			near.remove_at(kept)
		player.set_meta("on",kept>=0)
	for player in players:
		if near and not player.get_meta("on") and not player.playing:
			player.position = near.pop_front()
			player.set_meta("on",true)

static func heard(db: float) -> float:
	return 0. if db<=SILENT else db_to_linear(db)

## 들리지 않는 소리는 멈춰 둔다. 다시 켤 때는 아무 데서나 이어 같은 대목이 되풀이되지 않는다.
static func sound(player: Node,loud: float) -> void:
	player.volume_db = maxf(linear_to_db(maxf(loud,.00001)),SILENT)
	if player.volume_db>-56. and not player.playing:
		player.play(randf()*player.stream.get_length())
	elif player.volume_db<-58. and player.playing:
		player.stop()

static func log10(x: float) -> float:
	return log(x)/log(10.)
