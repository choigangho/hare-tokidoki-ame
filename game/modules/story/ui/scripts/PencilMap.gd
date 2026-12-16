class_name PencilMap
extends Node
## 연필 지도 — 독립 노드(그룹 「pencil_map」). 장면표·감독 코드를 건드리지 않고 아래 API 만 부르면 됨.
##   PencilMap.shared()                 노드를 장면 트리에 하나만 만들어 돌려줌
##   begin_recording() / end_recording() 2026: 플레이어가 걷는 길이 세키네 연필 지도에 저절로 그려짐
##   record_point(world_pos)            (직접 찍고 싶을 때. 데이터 좌표 x=월드 x, y=-월드 z)
##   unlock_shiori()                    2036 상자에서 시오리의 연필 지도가 나옴
##   open_mine() / open_overlay() / close()   지도 화면 열기(겹치기는 시오리 지도가 나온 뒤)
##   save_state() / load_state(d)       저장(기본은 user://pencil_map.json 에 알아서)
## 신호: opened(mode) · closed · extra_found(id, weather) — 겹쳐서 처음 드러난 선마다 한 번
## 데이터: modules/story/ui/map/map_lines.json (tools/ui/make_map_data.py 로 만듦). UI_v10.md 의 일지 그림체.

signal opened(mode: String)
signal closed
signal extra_found(id: String, weather: String)

const DATA := "res://modules/story/ui/map/map_lines.json"
const SAVE := "user://pencil_map.json"
const STEP := 1.6          # m — 이만큼 걸을 때마다 한 점
const JUMP := 14.0         # m — 이보다 멀리 뛰면 새 선(워프·장면 전환)
const NEAR := 3.2          # m — 시오리 선이 내 선과 이만큼 가까우면 「이미 걸은 길」

static var _inst: PencilMap

var lines: Dictionary = {}
var strokes: Array[PackedVector2Array] = []   # 세키네가 걸은 길(데이터 좌표 m)
var recording := false
var shiori_unlocked := false
var found: PackedStringArray = []             # 이미 드러난 시오리의 선 id
var persist := true
var _dirty := false
var _save_t := 0.0
var _view: Control


static func shared(tree: SceneTree = null) -> PencilMap:
	if is_instance_valid(_inst):
		return _inst
	var t := tree if tree else Engine.get_main_loop() as SceneTree
	var n := PencilMap.new()
	n.name = "PencilMap"
	t.root.add_child(n)
	return n


func _ready() -> void:
	_inst = self
	add_to_group("pencil_map")
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_lines()
	if persist:
		_load_file()


func load_lines() -> void:
	if not lines.is_empty():
		return
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f:
		var j: Variant = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			lines = j


# ── 기록 ──

func begin_recording() -> void:
	recording = true
	strokes.append(PackedVector2Array())


func end_recording() -> void:
	recording = false
	_flush()


func _process(dt: float) -> void:
	if recording:
		var pl := UiKit.player() as Node3D
		if pl:
			record_point(pl.global_position)
	if _dirty:
		_save_t += dt
		if _save_t > 20.0:
			_flush()


func record_point(wp: Vector3) -> void:
	var p := Vector2(wp.x, -wp.z)
	if strokes.is_empty():
		strokes.append(PackedVector2Array())
	var s := strokes[strokes.size() - 1]
	if s.size() > 0:
		var d := s[s.size() - 1].distance_to(p)
		if d < STEP:
			return
		if d > JUMP:
			strokes.append(PackedVector2Array())
			s = strokes[strokes.size() - 1]
	s.append(p)
	strokes[strokes.size() - 1] = s
	_dirty = true


## 시험·테스트용: 2026 주행로를 걸은 것처럼 채움
func fill_demo() -> void:
	load_lines()
	var by := {}
	for l: Dictionary in lines.get("base", []):
		by[l.id] = l
	for id: String in lines.get("demo", []):
		if by.has(id):
			var s := PackedVector2Array()
			for q: Array in by[id].pts:
				s.append(Vector2(q[0], q[1]))
			strokes.append(s)
	_dirty = true


# ── 시오리 지도 ──

func unlock_shiori() -> void:
	shiori_unlocked = true
	_flush()


## 시오리의 덧그린 선 중 세키네 선과 겹치지 않는(= 지도에 없는) 것
func new_extras() -> Array:
	var out := []
	for e: Dictionary in lines.get("extras", []):
		if not _walked(e.pts):
			out.append(e)
	return out


func _walked(pts: Array) -> bool:
	var near := 0
	for q: Array in pts:
		var p := Vector2(q[0], q[1])
		for s in strokes:
			for i in range(s.size()):
				if s[i].distance_to(p) < NEAR:
					near += 1
					break
			if near > 0 and near * 2 >= pts.size():
				return true
	return near * 2 >= pts.size()


func mark_found(id: String) -> void:
	if found.has(id):
		return
	found.append(id)
	for e: Dictionary in lines.get("extras", []):
		if e.id == id:
			extra_found.emit(id, e.weather)
	_dirty = true
	_flush()


# ── 화면 ──

func open_mine() -> void:
	_open("mine")


func open_overlay(force := false) -> bool:
	if not shiori_unlocked and not force:
		return false
	_open("overlay")
	return true


func is_open() -> bool:
	return is_instance_valid(_view)


func close() -> void:
	if is_open():
		_view.close()


func _open(mode: String) -> void:
	if is_open():
		return
	load_lines()
	var layer := CanvasLayer.new()
	layer.layer = 25
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var v: Control = load("res://modules/story/ui/scripts/PencilMapView.gd").new()
	v.map = self
	v.mode = mode
	layer.add_child(v)
	add_child(layer)
	_view = v
	v.closed.connect(func() -> void:
		layer.queue_free()
		_view = null
		closed.emit())
	opened.emit(mode)


# ── 저장 ──

func save_state() -> Dictionary:
	var ss := []
	for s in strokes:
		var a := []
		for p in s:
			a.append(snappedf(p.x, 0.1)); a.append(snappedf(p.y, 0.1))
		ss.append(a)
	return {"strokes": ss, "shiori": shiori_unlocked, "found": Array(found)}


func load_state(d: Dictionary) -> void:
	strokes.clear()
	for a: Array in d.get("strokes", []):
		var s := PackedVector2Array()
		for i in range(0, a.size() - 1, 2):
			s.append(Vector2(a[i], a[i + 1]))
		strokes.append(s)
	shiori_unlocked = bool(d.get("shiori", false))
	found = PackedStringArray(d.get("found", []))


func _flush() -> void:
	_dirty = false
	_save_t = 0.0
	if not persist:
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save_state()))


func _load_file() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if j is Dictionary:
		load_state(j)
