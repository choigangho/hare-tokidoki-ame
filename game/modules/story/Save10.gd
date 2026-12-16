class_name Save10
## 저장 슬롯. 장이 시작될 때 자동 저장(슬롯 0), 고른 슬롯 1~3 은 UI 가 부름.
## 내용: 장 번호·해·노트(찍은 것/남은 것)·사진 수·저장 시각. 사진 png 는 user://photos/ 그대로.
## 파일 user://save_<n>.json, 스팀이 있으면 같은 이름으로 클라우드에도.

const SLOTS := 4


static func path(slot: int) -> String:
	return "user://save_%d.json" % slot


static func save(slot: int, d: Director10) -> void:
	if d == null or d.chap < 0:
		return
	var o := {
		"version": 1, "chapter": d.chap, "era": d.cur_era, "time": Time.get_datetime_string_from_system(),
		"note_done": Array(d.note_done), "note_todo": Array(d.note_todo), "photos": d.photos.size(),
		"title": String(d.chapters[d.chap].get("title", "")) if d.chap < d.chapters.size() else "",
	}
	var txt := JSON.stringify(o, " ")
	var f := FileAccess.open(path(slot), FileAccess.WRITE)
	if f:
		f.store_string(txt)
		f.close()
	Steam10.cloud_write("save_%d.json" % slot, txt.to_utf8_buffer())


static func read(slot: int) -> Dictionary:
	var txt := ""
	if FileAccess.file_exists(path(slot)):
		txt = FileAccess.get_file_as_string(path(slot))
	else:
		txt = Steam10.cloud_read("save_%d.json" % slot).get_string_from_utf8()
	var o = JSON.parse_string(txt) if txt != "" else null
	return o if o is Dictionary else {}


static func has(slot: int) -> bool:
	return not read(slot).is_empty()


## 이어 하기: 그 장 처음부터, 노트는 저장된 대로
static func load_into(slot: int, d: Director10) -> bool:
	var o := read(slot)
	if o.is_empty() or d == null:
		return false
	d.jump_chapter(int(o.get("chapter", 0)))
	d.note_done = PackedStringArray(o.get("note_done", []))
	if o.has("note_todo") and not (o["note_todo"] as Array).is_empty():
		d.note_todo = PackedStringArray(o["note_todo"])
	d.photos.clear()
	for i in int(o.get("photos", 0)):
		var p := "user://photos/photo_%02d.png" % (i + 1)
		if FileAccess.file_exists(p):
			d.photos.append(ImageTexture.create_from_image(Image.load_from_file(p)))
	return true
