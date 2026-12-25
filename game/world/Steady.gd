class_name HareSteady extends Node
## 그래픽카드가 버거우면 안쪽을 그리는 크기를 잠깐 줄이고, 한가해지면 되돌린다. --steady 로 켠다.
## 크기를 바꿀 때마다 그림판을 새로 만들므로 자주 바꾸지 않는다. 몇 단계만 두고, 내린 뒤에는 한참 지켜보고 올린다.

# 한 장에 쓰는 그래픽카드 시간(ms). 이보다 오래 걸리면 내린다. 1초에 30장
const HEAVY := 33.
# 한 단계 올렸을 때 이보다 덜 걸릴 것 같으면 올린다.
const EASY := 28.
# 원래 크기에 곱하는 몫. 마지막 단계에서는 고화질의 77%가 62%가 되어 멀리 있는 전선이 조금 끊긴다.
const STEPS := [1.,.9,.8]
const DOWN_AFTER := .7
const UP_AFTER := 4.
# 바꾼 직후의 흔들린 값은 버린다(초).
const REST := .5

var step := 0
var full := 1.
var spent := 0.
var slow := 0.
var calm := 0.
var rest := REST
var view: Viewport

static func wanted() -> bool:
	return "--steady" in OS.get_cmdline_user_args()

func _ready() -> void:
	view = get_viewport()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	full = view.scaling_3d_scale

## 이번 프레임의 그래픽카드 시간을 받아 단계를 정한다. 바뀌면 true
func weigh(ms: float,delta: float) -> bool:
	if rest>0.:
		rest -= delta
		spent = ms
		return false
	# 한 장만 튀는 것에는 움직이지 않는다.
	spent = lerpf(spent,ms,1.-exp(-delta*5.))
	slow = slow+delta if spent>HEAVY else 0.
	# 화소 수에 매인 몫을 8할로 본다.
	var more: float = 1.+.8*(pow(STEPS[step-1]/STEPS[step],2.)-1.) if step>0 else 1.
	calm = calm+delta if step>0 and spent*more<EASY else 0.
	var to := step
	if slow>DOWN_AFTER:
		to = mini(step+1,STEPS.size()-1)
	elif calm>UP_AFTER:
		to = step-1
	if to==step:
		return false
	step = to
	slow = 0.
	calm = 0.
	rest = REST
	return true

func _process(delta: float) -> void:
	# 고화질을 켜고 끄거나 F1 화면에서 크기를 고르면 그 값을 새 기준으로 삼는다.
	if not is_equal_approx(view.scaling_3d_scale,full*STEPS[step]):
		full = view.scaling_3d_scale
		step = 0
		rest = REST
	if weigh(RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()),delta):
		view.scaling_3d_scale = full*STEPS[step]
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if view.scaling_3d_scale<1. else Viewport.SCALING_3D_MODE_BILINEAR
		print("[steady] 그리는 크기 %d%%" % roundi(view.scaling_3d_scale*100.))
