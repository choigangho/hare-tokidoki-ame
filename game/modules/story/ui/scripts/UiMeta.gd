extends Node
## UI 쪽 저장 보조(autoload 「UiMeta」). 장 저장 슬롯은 뼈대의 Save10(modules/story/Save10.gd, user://save_<n>.json)이 맡고,
## 여기는 그 옆에 붙는 두 칸만 가짐:
##   play = 필름 카메라 상태(user://play.json, FilmCamera.write_save / read_save) — 「처음부터」 하면 지움
##   meta = 엔딩 봤음·본 장 목록(user://meta.json) — 처음부터 해도 남음
## 「이어 걷기」가 있는지는 Save10 슬롯 0(장 시작 자동 저장)으로 판단.

const PLAY := "user://play.json"
const META := "user://meta.json"

var play: Dictionary = {}     # chapter_id, chapter, step, note_done[], has_camera, film_loaded, frames_left, taken[], counter_intro_done
var meta: Dictionary = {"ending_seen": false, "ending_count": 0, "chapters_seen": []}

signal saved   # 저장 표시(오른쪽 아래 우산)를 띄우는 데 씀


func _ready() -> void:
	play = _read(PLAY)
	var m := _read(META)
	if not m.is_empty():
		meta.merge(m, true)


const SAVE10 := "res://modules/story/Save10.gd"


func _save10() -> Script:
	return load(SAVE10) if ResourceLoader.exists(SAVE10) else null


func has_play() -> bool:
	var s := _save10()
	if s:
		return s.has(0)
	return not play.is_empty()


## 이어 걷기: 감독에 continue_game() 이 없을 때 Save10 슬롯 0 으로 직접 불러옴.
func load_play(director: Object) -> bool:
	var s := _save10()
	return s != null and director != null and s.load_into(0, director)


## 저장 표시(오른쪽 아래 우산)만 띄움 — 뼈대가 Save10.save() 뒤에 불러 주면 됨.
func notify_saved() -> void:
	saved.emit()


func save_play(d: Dictionary) -> void:
	play = d.duplicate(true)
	_write(PLAY, play)
	saved.emit()


func clear_play() -> void:
	play = {}
	for p: String in [PLAY, "user://save_0.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func mark_ending() -> void:
	meta.ending_seen = true
	meta.ending_count = int(meta.ending_count) + 1
	_write(META, meta)


func mark_chapter_seen(id: String) -> void:
	var seen: Array = meta.chapters_seen
	if not seen.has(id):
		seen.append(id)
		_write(META, meta)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d, "\t"))
