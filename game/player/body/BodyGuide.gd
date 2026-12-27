class_name HareBodyGuide extends CanvasLayer
## 조작 안내와 바깥 시점(V). H 로 안내를 접는다.
const KEYS := "WASD 걷기 · Shift 달리기 · Space 뛰기, 짚고 넘기 · C 웅크리기(달리다 누르면 미끄러짐) · Z 엎드리기 · E 붙잡기 · V 바깥에서 보기 · H 안내 접기"
var body: HareBody
var lines: Label
var prompt: Label
var watcher: Camera3D
var far := 2.6
var told := 0.

func _ready() -> void:
	var font := HareFonts.of(HareFonts.GOTHIC)
	lines = label(font,15)
	lines.text = KEYS
	lines.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	lines.offset_top = -52
	lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt = label(font,20)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -240
	prompt.offset_right = 240
	prompt.offset_top = -120

func label(font: Font,points: int) -> Label:
	var made := Label.new()
	made.add_theme_font_override("font",font)
	made.add_theme_font_size_override("font_size",points)
	made.add_theme_color_override("font_shadow_color",Color(0,0,0,.7))
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(made)
	return made

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_H:
			lines.visible = not lines.visible
		elif event.physical_keycode==KEY_V:
			# 미리 나무에 넣어 두면 앞 장면의 카메라가 사라질 때 이것이 켜져, 이야기 속에서 제 등이 보인다.
			if not watcher:
				watcher = Camera3D.new()
				watcher.fov = 60.
				watcher.near = .05
				add_child(watcher)
			var on := not watcher.current
			body.figure.show_outside(on)
			(watcher if on else body.camera).make_current()

func _process(dt: float) -> void:
	var line := ""
	if body.act==HareBody.Act.HOLD:
		line = "W·S 오르내리기   A·D 흔들기   Space 뛰어내리기" if body.hold.rope else "W·S 오르내리기   Space 뛰어내리기"
		if body.hold.slant():
			line = "W·S 오르내리기"
	elif body.act in [HareBody.Act.WALK,HareBody.Act.AIR]:
		var near := body.near_hold()
		if near:
			line = "E  밧줄 잡기" if near.rope else ("E  손잡이 잡기" if near.slant() else "E  사다리 잡기")
		elif body.shovel.near():
			line = "E  삽 들기"
		elif body.shovel.held:
			line = "F 또는 왼쪽 단추  땅 파기   E  꽂아 두기"
		elif body.ledge.is_finite() and body.act==HareBody.Act.WALK:
			line = "E  오르기"
	if body.notice!="":
		told = maxf(1.6,body.notice.length()*.16)
		prompt.text = body.notice
		body.notice = ""
	told -= dt
	if told<=0.:
		prompt.text = line
	if watcher and watcher.current:
		var eye := body.global_position+Vector3.UP*maxf(.5,body.eye_tall*.8)
		var back := Basis.from_euler(Vector3(body.look.y*.6-.18,body.look.x+.5,0)).z
		watcher.global_position = eye+back*far*body.sweep(eye,back*far,.12)
		watcher.look_at(eye)
