class_name Mark10
extends Node
## 걸으며 검수 표시(개발판에서만). F9 = 지금 자리·보는 방향을 적고 화면을 찍음.
## 결과: 프로젝트 폴더 review_marks/(git 제외) 에 mark_NN.png + marks.txt 한 줄, 같은 줄을 클립보드에.
## 클립보드 줄을 채팅에 붙이고 "여기 난간 뜸" 처럼 적으면 담당 생성기에서 고침.
## 좌표: 설계 m (x, y 남+, z 위) = Godot (x, −z, y). 방향 = 설계 북쪽(−y) 기준 시계 방향 도.

const DIR := "res://review_marks/"
var _n := 0
var _label: Label
var _msg_t := 0.0


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	if not FileAccess.file_exists(DIR + ".gdignore"):          # 사진을 고도가 가져오지 않게
		var gi := FileAccess.open(DIR + ".gdignore", FileAccess.WRITE)
		if gi: gi.close()
	var d := DirAccess.open(DIR)
	if d:
		for f: String in d.get_files():
			if f.begins_with("mark_") and f.ends_with(".png"):
				_n = maxi(_n, int(f.substr(5, f.length() - 9)))
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 24)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo and (e as InputEventKey).keycode == KEY_F9:
		_mark()


func _process(dt: float) -> void:
	if _msg_t > 0.0:
		_msg_t -= dt
		if _msg_t <= 0.0: _label.text = ""


func _mark() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var g := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var heading := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)     # 설계 북쪽(Godot −z) = 0°, 동쪽 = 90°
	var tilt := rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0)))
	var foot := p.global_position if p else g
	_n += 1
	var nm := "mark_%02d" % _n
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + nm + ".png"))
	var line := "[%s] 설계 x=%.1f y=%.1f z=%.1f (발 z=%.1f) 방향 %d° 숙임 %d° 시각 %s" % [
		nm, g.x, -g.z, g.y, foot.y, roundi(heading), roundi(tilt), Time.get_datetime_string_from_system(false, true)]
	var f := FileAccess.open(DIR + "marks.txt", FileAccess.READ_WRITE if FileAccess.file_exists(DIR + "marks.txt") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(line)
		f.close()
	DisplayServer.clipboard_set(line)
	print("[asa] 검수 표시 ", line)
	_label.text = "검수 표시 %s 저장 · 클립보드에 복사됨 (review_marks 폴더)" % nm
	_msg_t = 2.5
