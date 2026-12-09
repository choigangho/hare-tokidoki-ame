extends Node
## 저장(autoload 「Save10」). 두 칸으로 나눔(언리얼 초안 UAsaSave 와 같은 뜻):
##   play = 이어 걷기(user://play.json) — 「처음부터」 하면 지움
##   meta = 엔딩 봤음·본 장 목록(user://meta.json) — 처음부터 해도 남음
## 필름 카메라 상태도 play 에 들어감(FilmCamera.write_save / read_save).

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


func has_play() -> bool:
	return not play.is_empty()


func save_play(d: Dictionary) -> void:
	play = d.duplicate(true)
	_write(PLAY, play)
	saved.emit()


func clear_play() -> void:
	play = {}
	if FileAccess.file_exists(PLAY):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PLAY))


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
