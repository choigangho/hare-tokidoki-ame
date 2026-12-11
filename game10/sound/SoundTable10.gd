class_name SoundTable10 extends RefCounted
## 소리 이벤트 표(events.json) 읽기. 크기는 dB, 파일 찾는 곳·버스 이름·울림·발소리·손·문 값이 전부 여기.
## 코드는 이름·구역만 부르고 숫자는 표에서 가져옴.

const PATH := "res://game10/sound/events.json"
static var data := {}
static var loaded := false


static func _load() -> void:
	if loaded:
		return
	loaded = true
	var j = U.json(PATH)
	if j is Dictionary:
		data = j
	else:
		push_error("[asa] 소리 표를 못 읽음: " + PATH)


## 구역 하나(없으면 빈 사전)
static func sec(k: String) -> Dictionary:
	_load()
	var v = data.get(k)
	return v as Dictionary if v is Dictionary else {}


static func bus(k: String) -> StringName:
	return StringName(String(sec("buses").get(k, k.capitalize())))


static func alias(n: String) -> String:
	return String(sec("fx_alias").get(n, n))


static func fx_dirs() -> Array:
	var out: Array = []
	for d: String in sec("fx_dirs"):
		out.append(d.replace("{DATA}", U.DATA))
	return out


## 사전에서 숫자 꺼내기(없으면 def)
static func f(d: Dictionary, k: String, def := 0.0) -> float:
	return U.num(d, k, def)


## 두 dB 사이에서 선형으로 무작위(원래 코드가 선형 볼륨을 무작위로 골랐음)
static func rand_db(range_db: Array) -> float:
	var lo := db_to_linear(float(range_db[0]))
	var hi := db_to_linear(float(range_db[1]))
	return linear_to_db(randf_range(lo, hi))
