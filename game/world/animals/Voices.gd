class_name HareVoices extends Node3D
## 동물 소리. 파일은 tools/audio/make_animals.py가 만들고, 여기서는 어디서 얼마나 크게 낼지 정한다.
## 날씨 소리(weather/Sound.gd)와 같은 통로로 보내 방 안에서 막히고 자리에 맞게 울린다.
## 매미는 실제 녹나무에서 울다가 사람이 나무 밑에 오면 뚝 그치고, 떠나면 다시 운다.
const Walk := preload("res://player/Walk.gd")
const FOLDER := "res://assets/audio/animals/"
## 파일 수, unit(m)에서의 크기(dB), unit, 들리는 끝(m), 높낮이 흔들림
const SOUNDS := {
	"sparrow":[12,-2.,3.,34.,.07],"wagtail":[6,-4.,3.,36.,.04],"swallow":[8,-9.,4.,46.,.05],
	"pigeon":[4,-4.,2.6,24.,.05],"gull":[7,-6.,9.,120.,.06],"gull_long":[1,-8.,9.,140.,.05],
	"flock":[3,-11.,4.,42.,.06],"wing":[2,-12.,3.,26.,.08],"flit":[3,-12.,2.2,16.,.1],
	"meow":[2,-9.,2.2,18.,.04]}
const POOL := 14
const CICADA_NEAR := 4.2
const CICADA_FAR := 75.
const CICADAS := 14
var walker: Walk
var ears: Array[AudioStreamPlayer3D] = []
var purrs := {}
var trees: Array[Dictionary] = []
var clips := {}
var last := {}
var seconds := 0.
var said := {}                  # 검사용: 소리마다 낸 횟수
var rng := RandomNumberGenerator.new()

func build(town_walker: Walk,camphors: PackedVector3Array) -> void:
	walker = town_walker
	rng.seed = 730
	for kind: String in SOUNDS:
		var bank: Array[AudioStream] = []
		for i in int(SOUNDS[kind][0]):
			bank.append(clip("gull_7" if kind=="gull_long" else "%s_%d"%[kind,i]))
		clips[kind] = bank
	for i in POOL:
		var ear := AudioStreamPlayer3D.new()
		ear.bus = &"Weather"
		ear.attenuation_filter_db = -10.
		ear.attenuation_filter_cutoff_hz = 9000.
		add_child(ear)
		ears.append(ear)
	roost(camphors)

static func clip(file: String) -> AudioStream:
	return AudioStreamOggVorbis.load_from_file(FOLDER+file+".ogg")

static func endless(file: String) -> AudioStream:
	var stream := clip(file).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	return stream

## kind 소리를 at 에서 한 번 낸다. which 를 주면 그 파일만 쓴다. 너무 멀거나 자리가 없으면 내지 않는다.
func say(kind: String,at: Vector3,gain := 0.,which := -1) -> bool:
	var row: Array = SOUNDS[kind]
	if at.distance_to(walker.eye)>float(row[3]):
		return false
	for ear in ears:
		if ear.playing:
			continue
		var bank: Array = clips[kind]
		var pick := which if which>=0 else rng.randi()%bank.size()
		# 같은 울음이 바로 되풀이되지 않게 한다
		if which<0 and bank.size()>1 and pick==int(last.get(kind,-1)):
			pick = (pick+1)%bank.size()
		last[kind] = pick
		ear.stream = bank[pick]
		ear.position = at
		ear.volume_db = float(row[1])+gain+rng.randf_range(-2.5,1.)
		ear.max_db = float(row[1])+4.
		ear.unit_size = row[2]
		ear.max_distance = row[3]
		ear.pitch_scale = 1.+rng.randf_range(-1.,1.)*float(row[4])
		ear.play()
		said[kind] = int(said.get(kind,0))+1
		return true
	return false

# 고양이 골골송 ---------------------------------------------------------------

## want 이면 cat 에게서 골골 소리가 서서히 커지고, 아니면 잦아든다.
func purr(cat: Node3D,want: bool,delta: float) -> void:
	if not purrs.has(cat):
		if not want:
			return
		var ear := AudioStreamPlayer3D.new()
		ear.bus = &"Weather"
		ear.stream = endless("purr")
		ear.unit_size = .8
		ear.max_distance = 6.
		ear.max_db = -3.
		ear.volume_db = -50.
		cat.add_child(ear)
		purrs[cat] = ear
	var player: AudioStreamPlayer3D = purrs[cat]
	player.volume_db = move_toward(player.volume_db,-4. if want else -50.,delta*(16. if want else 24.))
	if want and not player.playing:
		player.play(rng.randf()*8.)
	elif not want and player.playing and player.volume_db<-49.:
		player.stop()

# 매미 --------------------------------------------------------------------

func roost(camphors: PackedVector3Array) -> void:
	for tree in camphors:
		if trees.size()>=CICADAS:
			break
		var apart := true
		for other in trees:
			if (other.ear as Node3D).position.distance_to(tree)<48.:
				apart = false
		if not apart:
			continue
		var i := trees.size()
		var ear := AudioStreamPlayer3D.new()
		ear.bus = &"Weather"
		ear.stream = endless("cicada_%d"%(i%3))
		ear.position = tree+Vector3.UP*4.5
		ear.unit_size = 9.
		ear.max_distance = CICADA_FAR
		# 매미 소리는 5 kHz 둘레에 몰려 있어 거리에 따른 고음 깎기를 끈다
		ear.attenuation_filter_cutoff_hz = 20500.
		ear.max_db = -14.
		ear.volume_db = -60.
		ear.pitch_scale = 1.+.03*sin(i*2.3)
		add_child(ear)
		trees.append({"ear":ear,"foot":tree,"hush":0.,"seed":i*19.})

## 매미 한 나무가 지금 내야 할 크기. 1분쯤 울고 십여 초 쉬며, 울음은 천천히 차오른다.
static func swell(t: float) -> float:
	var turn := fposmod(t,78.)
	var rise := smoothstep(0.,7.,turn)*(1.-smoothstep(58.,64.,turn))
	return lerpf(-60.,-16.+2.*sin(t*.37),pow(rise,.35))

func _process(delta: float) -> void:
	if walker==null:
		return
	seconds += delta
	for tree in trees:
		var ear: AudioStreamPlayer3D = tree.ear
		var gap := (tree.foot as Vector3).distance_to(walker.eye-Vector3.UP*walker.EYE)
		if gap>CICADA_FAR:
			if ear.playing:
				ear.stop()
			ear.volume_db = -60.
			continue
		if gap<CICADA_NEAR:
			tree.hush = 14.
		tree.hush -= delta
		var want := -60. if tree.hush>0. else swell(seconds+float(tree.seed))
		# 놀라면 금세 그치고, 다시 울 때는 서서히 커진다
		ear.volume_db = move_toward(ear.volume_db,want,delta*(75. if want<ear.volume_db else 14.))
		if ear.volume_db>-58. and not ear.playing:
			ear.play(rng.randf()*5.)
		elif ear.volume_db<-59. and ear.playing:
			ear.stop()
