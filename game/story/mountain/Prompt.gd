class_name HareStoryPrompt extends HareBodyGuide
## 이야기 장면의 안내. 지금 할 수 있는 것 한 줄만 보이고, 조작 설명은 처음 잠깐만 보인다(H 로 다시 본다).
var hint := ""
var shown_for := 14.
var veil: ColorRect
var words: Label

func _ready() -> void:
	super()
	lines.text = "WASD 걷기 · Shift 달리기 · Space 뛰기, 짚고 오르기 · C 웅크리기 · Z 엎드리기 · E 하기 · L 손전등 · H 안내"
	veil = ColorRect.new()
	veil.color = Color(0,0,0,0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	words = label(HareFonts.of(HareFonts.MINCHO),26)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.visible = false

func _process(dt: float) -> void:
	super(dt)
	if shown_for>0.:
		shown_for -= dt
		if shown_for<=0.:
			lines.visible = false
	if told<=0. and hint!="":
		prompt.text = hint
	elif told<=0. and body.shovel.held and body.act==HareBody.Act.WALK:
		prompt.text = ""
