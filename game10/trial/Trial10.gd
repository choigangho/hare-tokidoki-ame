class_name Trial10
extends RefCounted
## 대사 없는 시험판 틀. 장면표는 game10/trial/trial.json(tools/godot10/make_trial.py 가 만듦).
## 켜는 법: godot --path . -- --trial[=장면id]   (예: --trial=t1b)
## 감독(Director10)은 모르는 단계를 여기로 넘김. 화면에 길 표시·점수·느낌표 없음. 플레이어가 본 것은 조용히 log 에 쌓임.
## 장면 코드는 장면마다 따로 파일(예: Bunker10.gd). 빼기로 한 장면(첫 아침·미행)은 git 기록(PR 30)에 있음.

const DIR_TRIAL := "res://game10/trial/trial.json"

static var log := {}


static func wanted() -> bool:
	for a in OS.get_cmdline_user_args():
		if a == "--trial" or a.begins_with("--trial="):
			return true
	return false


## --trial 이면 시험판 장들만 돌림(장면표의 하늘·인물 표는 그대로 씀).
static func load_chapters() -> Array:
	if not wanted():
		return []
	var o = U.json(DIR_TRIAL)
	if not (o is Dictionary):
		push_error("[trial] trial.json 없음 — python3 tools/godot10/make_trial.py")
		return []
	var cs: Array = o.get("chapters", [])
	var first := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trial="):
			first = a.substr(8)
	var from_i := 0
	for i in cs.size():
		if str(cs[i].get("id", "")) == first:
			from_i = i
	print("[trial] 시험판 %d 장면(%s 부터)" % [cs.size(), cs[from_i].get("id", "?") if cs.size() else "-"])
	return cs.slice(from_i)


static func on_chapter(_dir: Director10) -> void:
	pass


## 0 = 모름, 1 = 진행 중, 2 = 끝
static func handle_step(dir: Director10, step: Dictionary, t: float, dt: float) -> int:
	var first := t <= dt + 0.0001
	match str(step.get("t", "")):
		"bunker":
			return Bunker10.run(dir, step, t, first, dt)
		"trial_report":
			if first:
				var f := FileAccess.open("user://trial_log.json", FileAccess.WRITE)
				if f:
					f.store_string(JSON.stringify(log))
				print("[trial] 기록 %s" % JSON.stringify(log))
			return 2
	return 0


static func update(_dir: Director10, _dt: float) -> void:
	pass          # 장면이 매 프레임 할 일은 각 장면 파일의 run 이 함
