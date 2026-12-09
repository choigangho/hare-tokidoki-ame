class_name LoadingScreen
extends UiScreen
## 준비 중 — 어두운 바탕, 오른쪽 아래 우산(save_umbrella.png)이 천천히 흔들림.
## 처음 켤 때만 가운데 한 줄 + 필름 구멍 줄 진행(셰이더 준비). progress < 0 이면 진행 줄 없음.

var first_run := false
var progress := -1.0
var boot := false              # 게임 켤 때(마을 불러오기): 아래 가운데 필름 구멍 진행 줄 + 「불러오는 중」
var fade := 1.0                # 다 되면 0 으로(0.4초) — 뒤의 시작 화면이 비쳐 나옴


func _paint() -> void:
	modulate.a = fade
	draw_rect(Rect2(0, 0, W, H), Color("#14171A"))
	if boot:
		_boot_bar()
	if first_run:
		var f := UiKit.serif()
		var a := UiKit.t("UI_LOAD_FIRST", "처음 한 번만, 그림을 준비하고 있어요.")
		var b := UiKit.t("UI_LOAD_FIRST2", "몇 분 걸릴 수 있습니다.")
		text(a, Vector2(0, 470), f, 26, Color(UiKit.LIGHT, 0.85), HORIZONTAL_ALIGNMENT_CENTER, W)
		text(b, Vector2(0, 516), UiKit.sans(), 17, UiKit.RAIN, HORIZONTAL_ALIGNMENT_CENTER, W)
		if progress >= 0.0:
			var strip := UiKit.tex("perf_strip.png")
			if strip:
				var r := Rect2((W - 360) / 2, 572, 360, 14)
				draw_texture_rect(strip, r, false, Color(UiKit.LIGHT, 0.18))
				var p := clampf(progress, 0.0, 1.0)
				draw_texture_rect_region(strip, Rect2(r.position, Vector2(360 * p, 14)), Rect2(0, 0, strip.get_width() * p, strip.get_height()), UiKit.AMBER)
	umbrella(self, Vector2(W - 72 - 32, H - 60 - 6), t, Color(UiKit.LIGHT, 0.8))


## 켤 때 진행 줄: 필름 구멍 줄(360×14)이 왼쪽부터 호박색으로 참. 줄 끝에 작은 빛이 숨 쉼.
func _boot_bar() -> void:
	var strip := UiKit.tex("perf_strip.png")
	var r := Rect2((W - 480) / 2, H - 150, 480, 18)
	var p := clampf(progress, 0.0, 1.0)
	if strip:
		draw_texture_rect(strip, r, false, Color(UiKit.LIGHT, 0.16))
		draw_texture_rect_region(strip, Rect2(r.position, Vector2(r.size.x * p, r.size.y)),
			Rect2(0, 0, strip.get_width() * p, strip.get_height()), UiKit.AMBER)
	else:
		draw_rect(r, Color(UiKit.LIGHT, 0.12))
		draw_rect(Rect2(r.position, Vector2(r.size.x * p, r.size.y)), UiKit.AMBER)
	var glow := 0.35 + 0.25 * sin(t * 3.0)
	draw_circle(Vector2(r.position.x + r.size.x * p, r.get_center().y), 5.0, Color(UiKit.AMBER, glow))
	var label := "%s  %d%%" % [UiKit.t("UI_LOAD_BOOT", "마을을 불러오는 중"), int(round(p * 100.0))]
	text(label, Vector2(0, r.end.y + 22), UiKit.sans(), 17, Color(UiKit.RAIN, 0.9), HORIZONTAL_ALIGNMENT_CENTER, W)


## 우산 하나(저장 표시와 같은 그림). 아래쪽을 축으로 ±4° 흔들림(움직임 줄이기면 멈춤).
static func umbrella(ci: CanvasItem, foot: Vector2, time: float, col: Color) -> void:
	var tx := UiKit.tex("save_umbrella.png")
	if tx == null:
		return
	var s := ci.get_node_or_null("/root/UiSettings")
	var ang := 0.0 if (s and s.less_motion) else deg_to_rad(4.0 * sin(time * 1.3))
	var sc: Vector2 = (ci as Control).size / Vector2(1920, 1080) if ci is Control else Vector2.ONE
	ci.draw_set_transform_matrix(Transform2D(0.0, sc, 0.0, Vector2.ZERO) * Transform2D(ang, foot) * Transform2D(0.0, Vector2(-32, -58)))
	ci.draw_texture_rect(tx, Rect2(0, 0, 64, 64), false, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, sc)
