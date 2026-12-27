class_name HareStoryAir extends Node
## 그 자리의 바탕 소리와 울림. HareBody 가 있으면 저절로 붙는다.
## 둘레를 광선으로 재서 바깥과 안을 나누고, 방 크기와 벽의 재료로 울림을 정한다.
## 장면은 place("room") 으로 자리를 바꾸고 hush(초) 로 소리를 끊는다.

## 자리 → 바깥 바탕, 안 바탕, 가끔 나는 소리들, 그 사이 초
const PLACES := {
	"none":["","",[],0.],
	"woods":["bed_woods","bed_deep",["creak","crumbs"],22.],
	"room":["bed_room","bed_room",[],0.],
	"office":["bed_office","bed_office",[],0.],
	"lobby":["bed_lobby","bed_lobby",[],0.],
	"playroom":["bed_room","bed_room",[],0.],
	"deep":["bed_deep","bed_deep",["drip","drip","creak","crumbs","drip"],9.]}
## 장면 파일 → 처음 자리
const SCENES := {"story/mountain":"woods","story/again":"woods","story/below":"deep","story/daily":"office","story/resort/tale":"room",
		"story/resort/Playroom":"playroom","story/resort":"lobby"}
const HARD := {"concrete":1.,"stone":.9,"tile":1.,"metal":.9,"wood":.55,"plaster":.6,"vinyl":.45,"plastic":.7,"damp":.8}
var body: HareBody
var here := "none"
var out := AudioStreamPlayer.new()
var inside := AudioStreamPlayer.new()
## 0 이면 바깥, 1 이면 사방이 막힌 데
var shut := 0.
var shut_goal := 0.
var wide := 4.
var hard := .3
var look_next := 0.
var odd_next := 6.
var level := 1.
var level_goal := 1.
var level_pace := 1.

static func of(from: Node) -> HareStoryAir:
	var one := from.get_tree().get_first_node_in_group("story_air") as HareStoryAir
	if one==null:
		# 바탕 소리를 두지 않은 장면에서 불러도 멈추지 않게 그 자리에 만든다.
		one = HareStoryAir.new()
		from.add_child(one)
	return one

func _ready() -> void:
	add_to_group("story_air")
	HareStoryBank.open_buses()
	for one: AudioStreamPlayer in [out,inside]:
		one.bus = &"StoryAir"
		one.volume_db = -80.
		add_child(one)
	if here=="none":
		place(guess())

func guess() -> String:
	var up: Node = body
	while up:
		var script: Script = up.get_script()
		if script:
			for key: String in SCENES:
				if script.resource_path.begins_with("res://"+key):
					return SCENES[key]
		up = up.get_parent()
	return "none"

func place(name_: String) -> void:
	if here==name_:
		return
	here = name_
	for pair: Array in [[out,PLACES[name_][0]],[inside,PLACES[name_][1]]]:
		var one: AudioStreamPlayer = pair[0]
		one.stop()
		if pair[1]!="":
			one.stream = HareStoryBank.bed(pair[1])
			one.volume_db = -80.
			one.play(randf()*one.stream.get_length())
	odd_next = float(PLACES[name_][3])*randf_range(.6,1.4)

## 바탕 소리를 끊는다. back(초) 을 부를 때까지 조용하다.
func hush(seconds := .08) -> void:
	level_goal = 0.
	level_pace = 1./maxf(seconds,.01)

func back(seconds := 4.) -> void:
	level_goal = 1.
	level_pace = 1./maxf(seconds,.01)

func _physics_process(dt: float) -> void:
	look_next -= dt
	if look_next<=0. and is_instance_valid(body) and body.is_inside_tree():
		look_next = .3
		feel()
	shut = move_toward(shut,shut_goal,dt*1.2)
	level = move_toward(level,level_goal,dt*level_pace)
	if out.playing:
		out.volume_db = HareStoryBank.gain(PLACES[here][0])+(linear_to_db(maxf(level*(1.-shut),.0001)) if PLACES[here][0]!=PLACES[here][1] else linear_to_db(maxf(level,.0001)))
	if inside.playing:
		inside.volume_db = HareStoryBank.gain(PLACES[here][1])+linear_to_db(maxf(level*shut,.0001)) if PLACES[here][0]!=PLACES[here][1] else -80.
	var echo := HareStoryBank.room_echo()
	echo.wet = lerpf(echo.wet,shut*hard*clampf(.05+wide*.022,.05,.2),dt*3.)
	echo.room_size = lerpf(echo.room_size,clampf(.12+wide*.07,.15,.8),dt*3.)
	echo.damping = lerpf(echo.damping,1.-hard*.7,dt*3.)
	if level_goal<1. or PLACES[here][2].is_empty() or shut<.5:
		return
	odd_next -= dt
	if odd_next<=0.:
		odd_next = float(PLACES[here][3])*randf_range(.4,1.9)
		var way := Vector3.FORWARD.rotated(Vector3.UP,randf()*TAU)*randf_range(2.5,7.)
		HareStoryBank.play(self,PLACES[here][2].pick_random(),-8.,body.global_position+way+Vector3.UP*randf_range(.3,2.))

# 위와 여덟 방향을 재어 얼마나 막혔는지, 얼마나 넓은지, 벽이 단단한지 본다.
func feel() -> void:
	var from := body.camera.global_position
	var walls := 0
	var far := 0.
	var stone := 0.
	var top := body.ray(from,from+Vector3.UP*12.)
	for i in range(8):
		var hit := body.ray(from,from+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)*14.)
		if hit.is_empty():
			far += 14.
			continue
		walls += 1
		far += from.distance_to(hit.position)
		stone += float(HARD.get(body.kind_of(hit.collider),.15))
	shut_goal = 1. if not top.is_empty() and walls>=4 else 0.
	wide = far/8.
	hard = lerpf(hard,stone/maxf(walls,1),.5)
