class_name ReviewStore10 extends RefCounted
## 지적 게임: 지적(핀)·조각 도장·점수를 파일로 둠.
##   <폴더>/pins/<id>.json  지적 하나에 파일 하나(스레드가 읽음)   <폴더>/shots/<id>.jpg  그때 화면(가운데 빨간 고리 = 찍은 자리)
##   <폴더>/stamps.json     조각 합격 도장
## 폴더 = 환경변수 HARE_REVIEW_DIR, 없으면 ~/hare-cache/review-pins. 보내기(F9) = tools/review/send.sh 가 깃 가지 review-pins 로 밀어 올림.
## 스레드의 답(고쳤다·하는 중)은 저장소 tools/review/fixed/<id>.json — 고친 코드와 같이 들어오므로 새 판을 받으면 초록으로 바뀜.
## 점수·걸어본 곳은 이 컴퓨터에만(user://review_state.json).

const KINDS: Array[Dictionary] = [
	{"k": "weird", "name": "이상함", "col": Color(1.0, 0.36, 0.3), "pt": 10},
	{"k": "gap", "name": "뚫림·뜸", "col": Color(1.0, 0.62, 0.15), "pt": 10},
	{"k": "scale", "name": "크기·비례", "col": Color(0.95, 0.85, 0.2), "pt": 10},
	{"k": "block", "name": "막힘·못 감", "col": Color(0.75, 0.45, 1.0), "pt": 10},
	{"k": "empty", "name": "허전·밋밋", "col": Color(0.4, 0.75, 1.0), "pt": 10},
	{"k": "good", "name": "여기 좋음", "col": Color(0.35, 0.9, 0.5), "pt": 10},
]
const RANKS: Array = [
	[0, "지나가는 행인"], [50, "동네 참견꾼"], [150, "깐깐한 반장"], [300, "공포의 감리"],
	[600, "저승사자 감리"], [1000, "준공검사의 신"], [2000, "마을의 주인"],
]

var dir := ""
var pins: Array[Dictionary] = []
var fixed := {}                 # id → {status, note, by, _hash}
var stamps := {}                # 조각 id → {t, ok}
var state := {"score": 0, "count": 0, "best_combo": 0, "cells": [], "sent": {}, "miles": []}
var build := ""                 # 지금 판(깃 커밋 짧은 이름)


static func kind_i(k: String) -> int:
	for i in KINDS.size():
		if KINDS[i]["k"] == k: return i
	return 0


static func rank_of(score: int) -> String:
	var r := ""
	for a: Array in RANKS:
		if score >= int(a[0]): r = a[1]
	return r


static func next_rank(score: int) -> Array:
	for a: Array in RANKS:
		if score < int(a[0]): return a
	return []


func open_dir() -> void:
	dir = OS.get_environment("HARE_REVIEW_DIR")
	if dir == "":
		var home := OS.get_environment("HOME")
		if home == "": home = OS.get_environment("USERPROFILE")
		dir = home.path_join("hare-cache/review-pins")
	DirAccess.make_dir_recursive_absolute(dir.path_join("pins"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("shots"))
	var out: Array = []
	if OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--short", "HEAD"], out) == OK and out.size():
		build = String(out[0]).strip_edges()
	_load()


func _read(path: String):
	if not FileAccess.file_exists(path): return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _write(path: String, v) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("[review] 못 씀: %s" % path)
		return false
	f.store_string(JSON.stringify(v, "  ", false))
	f.close()
	return true


func _load() -> void:
	pins.clear()
	var d := DirAccess.open(dir.path_join("pins"))
	if d:
		var fl := d.get_files()
		fl.sort()
		for fn: String in fl:
			if not fn.ends_with(".json"): continue
			var p = _read(dir.path_join("pins").path_join(fn))
			if p is Dictionary and (p as Dictionary).has("id"): pins.append(p)
	var s = _read(dir.path_join("stamps.json"))
	if s is Dictionary: stamps = s
	var st = _read("user://review_state.json")
	if st is Dictionary:
		for k in (st as Dictionary): state[k] = st[k]
	load_fixed()


## 스레드가 적어 둔 답(저장소 tools/review/fixed/<id>.json)
func load_fixed() -> void:
	fixed.clear()
	var fd := ProjectSettings.globalize_path("res://tools/review/fixed")
	var d := DirAccess.open(fd)
	if d == null: return
	for fn: String in d.get_files():
		if not fn.ends_with(".json"): continue
		var txt := FileAccess.get_file_as_string(fd.path_join(fn))
		var v = JSON.parse_string(txt)
		if v is Dictionary:
			var vd: Dictionary = v
			vd["_hash"] = String(vd.get("time", str(txt.hash())))      # 답의 판 번호(사용자가 "아직 이상" 하면 이 값이 rejected 에)
			fixed[fn.get_basename()] = vd


## 화면에 보일 상태: new(열림) · doing(하는 중) · fixed(고쳤대요 → 확인 필요) · closed(확인 끝) · gone(지움)
func status_of(p: Dictionary) -> String:
	var s := String(p.get("status", "new"))
	if s == "closed" or s == "gone": return s
	var f = fixed.get(String(p["id"]))
	if f is Dictionary:
		var fd: Dictionary = f
		if String(fd["_hash"]) in (p.get("rejected", []) as Array): return "new"
		var fs := String(fd.get("status", "fixed"))
		return fs if fs in ["doing", "fixed"] else "fixed"
	return "new"


## 처리 상태 묶음(목록·점수판): unsent(안 보냄) · wait(보냄, 아직 답 없음) · doing · fixed · closed
func group_of(p: Dictionary) -> String:
	var st := status_of(p)
	if st != "new": return st
	return "wait" if (state["sent"] as Dictionary).has(p["id"]) else "unsent"


## 지난번 켰을 때 뒤로 새로 온 답(고쳤대요·하는 중). 본 것은 state.seen_replies 에 id → 답 판 번호.
func new_replies() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var seen: Dictionary = state.get("seen_replies", {})
	for p in pins:
		var st := status_of(p)
		if st != "fixed" and st != "doing": continue
		var h := "%s:%s" % [st, String((fixed[p["id"]] as Dictionary)["_hash"])]
		if String(seen.get(p["id"], "")) != h: r.append(p)
	return r


func mark_replies_seen() -> void:
	var seen: Dictionary = state.get("seen_replies", {})
	for p in pins:
		var st := status_of(p)
		if st == "fixed" or st == "doing": seen[p["id"]] = "%s:%s" % [st, String((fixed[p["id"]] as Dictionary)["_hash"])]
	state["seen_replies"] = seen
	save_state()


func reply_of(p: Dictionary) -> String:
	var f = fixed.get(String(p["id"]))
	if f is Dictionary: return String((f as Dictionary).get("note", ""))
	return ""


func new_id() -> String:
	var t := Time.get_datetime_dict_from_system()
	var base := "p%02d%02d-%02d%02d%02d" % [t["month"], t["day"], t["hour"], t["minute"], t["second"]]
	var id := base
	var n := 1
	while FileAccess.file_exists(dir.path_join("pins/%s.json" % id)):
		n += 1
		id = "%s-%d" % [base, n]
	return id


func add_pin(p: Dictionary, shot: Image) -> void:
	p["status"] = "new"
	p["time"] = Time.get_datetime_string_from_system(false, true)
	p["build"] = build
	if shot:
		var sp := "shots/%s.jpg" % p["id"]
		if shot.save_jpg(dir.path_join(sp), 0.88) == OK: p["shot"] = sp
	save_pin(p)
	pins.append(p)
	state["count"] = int(state["count"]) + 1


func save_pin(p: Dictionary) -> void:
	_write(dir.path_join("pins/%s.json" % p["id"]), p)


func log_pin(p: Dictionary, line: String) -> void:
	var lg: Array = p.get("log", [])
	lg.append("%s %s" % [Time.get_datetime_string_from_system(false, true), line])
	p["log"] = lg
	save_pin(p)


## 방금 꽂은(아직 안 보낸) 지적은 파일째 지움, 보낸 것은 gone 으로 남김(스레드가 알게).
func remove_pin(p: Dictionary) -> void:
	if (state["sent"] as Dictionary).has(p["id"]):
		p["status"] = "gone"
		log_pin(p, "사용자가 지움")
	else:
		DirAccess.remove_absolute(dir.path_join("pins/%s.json" % p["id"]))
		if p.has("shot"): DirAccess.remove_absolute(dir.path_join(String(p["shot"])))
		pins.erase(p)


func unsent() -> int:
	var n := 0
	var sent: Dictionary = state["sent"]
	for p in pins:
		if String(sent.get(p["id"], "")) != str(JSON.stringify(p).hash()): n += 1
	return n


func mark_sent() -> void:
	var sent := {}
	for p in pins: sent[p["id"]] = str(JSON.stringify(p).hash())
	state["sent"] = sent
	save_state()


func set_stamp(chunk: String, on: bool) -> void:
	if on: stamps[chunk] = {"ok": true, "time": Time.get_datetime_string_from_system(false, true), "build": build}
	else: stamps.erase(chunk)
	_write(dir.path_join("stamps.json"), stamps)


func save_state() -> void:
	_write("user://review_state.json", state)
