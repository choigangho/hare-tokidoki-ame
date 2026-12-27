class_name HareStoryMurmur extends Node
## 대사가 나오는 동안 나는 "흥 응 흥" 웅얼거림. 말 대신 이것만 들린다. 소리는 tools/story/flow/hum.py 가 만든다.
##     var hum := HareStoryMurmur.new(); add_child(hum); hum.talk("대사","과장",2.)
## [남녀, 높이, 빠르기, 크기 dB]
const CAST := {
	"나":["m",1.,1.,0.],"husband":["m",1.,1.,0.],"father":["m",1.,1.,0.],
	"아내":["f",1.,1.05,0.],"엄마":["f",1.,1.05,0.],"mother":["f",1.,1.05,0.],
	"아이":["f",1.42,1.15,-1.],"아들":["f",1.42,1.15,-1.],"child":["f",1.42,1.15,-1.],
	"과장":["m",.93,.88,0.],"부장":["m",.80,1.05,2.],"사장":["m",.74,.78,0.],"boss":["m",.74,.78,0.],
	"직원":["m",1.13,1.15,0.],"지배인":["m",.97,.92,0.],"staff":["m",1.13,1.15,0.],"경찰":["m",.88,1.,1.],"officer":["m",.88,1.,1.],
	"동료":["f",.92,1.15,0.],"벽 너머":["m",.9,.95,-7.],"멀리서":["m",.95,1.,-9.],"거래처":["m",1.06,1.1,1.],"전화":["f",.9,1.,-3.],"휴대폰":["f",1.5,1.,-5.]}
const HERE := "res://assets/audio/voice/"
static var shelf := {}
var player := AudioStreamPlayer.new()
var kind := "m"
var pitch := 1.
var gap := .19
var left := 0.
var wait := 0.
var ending := 6
var closed := true
var dice := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# 그 방의 울림이 목소리에도 묻는다.
	HareStoryBank.open_buses()
	player.bus = &"StoryBody"
	add_child(player)

static func sound(name_: String) -> AudioStreamWAV:
	if not shelf.has(name_):
		shelf[name_] = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(HERE+name_+".wav"))
	return shelf[name_]

## 이만큼(초) 웅얼거린다. 물음은 끝이 올라가고, 느낌표는 크고 빠르다.
func talk(text: String,who: String,seconds: float) -> void:
	hush()
	# 이름표에 없는 사람도 이름마다 늘 같은 목소리가 난다.
	var row: Array = CAST.get(who,["m",.9+(who.hash()%7)*.04,1.,0.])
	kind = row[0]
	pitch = row[1]
	var loud := text.contains("!")
	gap = .185/row[2]*(.85 if loud else 1.)
	player.volume_db = -9.+row[3]+(4. if loud else 0.)
	ending = 7 if text.strip_edges().ends_with("?") else 6
	dice.seed = text.hash()
	left = maxf(seconds,.2)
	wait = 0.
	closed = false

func hush() -> void:
	left = 0.
	closed = true

func _process(dt: float) -> void:
	if closed:
		return
	left -= dt
	wait -= dt
	if wait>0.:
		return
	var last := left<gap*1.6
	player.stream = sound(kind+str(ending if last else dice.randi_range(0,5)))
	player.pitch_scale = pitch*dice.randf_range(.95,1.06)
	player.play()
	# 두세 마디마다 숨을 쉰다.
	wait = gap*dice.randf_range(.9,1.15)+(gap*.7 if dice.randf()<.22 else 0.)
	closed = last
