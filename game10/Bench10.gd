class_name Bench10 extends Node
## 성능 기준선 측정 — 마을 고정 자리를 차례로 돌며 fps·메모리·draw·삼각형을 재서 JSON·CSV 로 남기고 끔.
## 명령줄(끝 `--` 뒤):  --bench[=자리표.json] --bench-out=폴더 --bench-secs=5 --bench-warm=3 --bench-label=이름 --bench-shots
## 자리표 기본 res://game10/bench_spots.json. 쓰는 법: docs/design/v10/BENCH_v10.md
## 클라우드(GPU 없음)는 숫자가 의미 없음 — 형식만 확인. 맥에서 잼.

const DEFAULT_SPOTS := "res://game10/bench_spots.json"

var spots: Array = []
var out_dir := "user://bench"
var secs := 5.0
var warm := 3.0
var label := ""
var shots := false
var idx := 0
var t := 0.0
var ft: PackedFloat32Array = PackedFloat32Array()
var results: Array = []
var started_at := ""
var args_note := ""


## Director10.begin() 이 부름. --bench 가 없으면 null.
static func attach(dir: Node, default_spots: String = DEFAULT_SPOTS) -> Bench10:
	var path := ""
	var on := false
	var b := Bench10.new()
	for a in OS.get_cmdline_user_args():
		if a == "--bench":
			on = true
		elif a.begins_with("--bench="):
			on = true; path = a.substr(8)
		elif a.begins_with("--bench-out="):
			b.out_dir = a.substr(12)
		elif a.begins_with("--bench-secs="):
			b.secs = maxf(1.0, float(a.substr(13)))
		elif a.begins_with("--bench-warm="):
			b.warm = maxf(0.5, float(a.substr(13)))
		elif a.begins_with("--bench-label="):
			b.label = a.substr(14)
		elif a == "--bench-shots":
			b.shots = true
	if not on:
		b.free()
		return null
	if not b._load_spots(path if path != "" else default_spots):
		b.free()
		dir.get_tree().quit(2)
		return null
	dir.add_child(b)
	return b


func _load_spots(path: String) -> bool:
	if not FileAccess.file_exists(path):
		push_error("[asa] bench 자리표 없음: " + path)
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or not d.has("spots"):
		push_error("[asa] bench 자리표 형식 오류: " + path)
		return false
	spots = d["spots"]
	args_note = path
	return true


func _ready() -> void:
	# 상한·수직 동기 끔(안 그러면 모니터 주사율에서 멈춰 보임)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	started_at = Time.get_datetime_string_from_system(false, true)
	print("[asa] bench 시작: 자리 %d곳, 자리마다 준비 %.1f초 + 측정 %.1f초" % [spots.size(), warm, secs])


## 설계 좌표(x 동, y 북, z 위, m) → Godot (x, z, -y)
static func gp(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[2]), -float(a[1]))


func _process(dt: float) -> void:
	var dr := Director10.shared
	if dr == null or dr.player() == null:
		return
	if idx >= spots.size():
		return
	var pl := dr.player()
	var s: Dictionary = spots[idx]
	var pos := gp(s["pos"])
	var d := gp(s["look"]) - pos
	pl.lock_move = true
	pl.frozen = true
	pl.place(pos, U.yaw_of(d))
	pl.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	t += dt
	if t >= warm:
		ft.append(dt)
	if t >= warm + secs:
		_finish_spot(s)
		idx += 1; t = 0.0; ft = PackedFloat32Array()
		if idx >= spots.size():
			_write_all()
			get_tree().quit(0)


func _finish_spot(s: Dictionary) -> void:
	var n := ft.size()
	var sorted := ft.duplicate(); sorted.sort()
	var sum := 0.0
	for v in ft: sum += v
	var avg_fps := n / maxf(sum, 0.0001)
	# 1% 최저 = 가장 느린 1% 프레임의 평균 시간의 역수
	var k := maxi(1, int(ceil(n * 0.01)))
	var worst_sum := 0.0
	for i in k: worst_sum += sorted[n - 1 - i]
	var low1 := k / maxf(worst_sum, 0.0001)
	var med_ms := (sorted[n / 2] * 1000.0) if n > 0 else 0.0
	var r := {
		"name": s.get("name", "spot%d" % idx),
		"frames": n,
		"fps_avg": snappedf(avg_fps, 0.1),
		"fps_1pct_low": snappedf(low1, 0.1),
		"fps_min": snappedf(1.0 / maxf(sorted[n - 1], 0.0001), 0.1) if n > 0 else 0.0,
		"frame_ms_median": snappedf(med_ms, 0.01),
		"frame_ms_p99": snappedf(sorted[mini(n - 1, int(n * 0.99))] * 1000.0, 0.01) if n > 0 else 0.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"triangles": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"mem_static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"texture_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"buffer_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}
	results.append(r)
	print("[asa] bench %s fps=%.1f 1%%최저=%.1f draws=%d tris=%d 메모리=%.0fMB 영상=%.0fMB" % [
		r["name"], r["fps_avg"], r["fps_1pct_low"], r["draw_calls"], r["triangles"], r["mem_static_mb"], r["video_mem_mb"]])
	if shots:
		var img := get_viewport().get_texture().get_image()
		if img:
			DirAccess.make_dir_recursive_absolute(out_dir)
			img.save_png(out_dir.path_join("bench_%02d_%s.png" % [idx, r["name"]]))


func _meta() -> Dictionary:
	var vp := get_viewport()
	var dr := Director10.shared
	return {
		"label": label,
		"date": started_at,
		"spots_file": args_note,
		"godot": Engine.get_version_info().get("string", ""),
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"os": OS.get_name(),
		"display_driver": DisplayServer.get_name(),
		"resolution": [vp.size.x, vp.size.y],
		"scaling_3d": vp.scaling_3d_scale,
		"quality": dr.quality if dr else -1,
		"warm_s": warm,
		"measure_s": secs,
		"real_gpu": DisplayServer.get_name() != "headless" and not RenderingServer.get_video_adapter_name().to_lower().contains("llvmpipe"),
	}


func _write_all() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var base := "bench" if label == "" else "bench_" + label.validate_filename()
	var doc := {"meta": _meta(), "spots": results}
	var jp := out_dir.path_join(base + ".json")
	var f := FileAccess.open(jp, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "  "))
	f.close()
	var cp := out_dir.path_join(base + ".csv")
	var c := FileAccess.open(cp, FileAccess.WRITE)
	var cols: Array = ["name", "frames", "fps_avg", "fps_1pct_low", "fps_min", "frame_ms_median", "frame_ms_p99",
		"draw_calls", "triangles", "objects", "mem_static_mb", "video_mem_mb", "texture_mem_mb", "buffer_mem_mb", "nodes"]
	c.store_line(",".join(cols))
	for r in results:
		var row: PackedStringArray = []
		for k in cols: row.append(str(r[k]))
		c.store_line(",".join(row))
	c.close()
	print("[asa] bench 끝: %s , %s" % [ProjectSettings.globalize_path(jp), ProjectSettings.globalize_path(cp)])
	if not doc["meta"]["real_gpu"]:
		print("[asa] bench 주의: GPU 없는 환경(소프트웨어 렌더) — fps·1%최저는 의미 없음, 형식 확인용")
