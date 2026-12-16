class_name Ladder10
extends RefCounted
## 사다리 자리표(tools/finish/ladders.py → modules/story/data/finish/ladders.json). Finish10.build() 가 읽고 Player10 이 오르내림.
## 항목: foot(사다리 앞 땅) · land(위에 올라선 자리) · at(사다리 면, 땅 높이) · d(위쪽 디딤 방향, 수평 단위) — 모두 Godot 좌표.

static var list: Array[Dictionary] = []


static func _g(a: Array) -> Vector3:
	## 설계 m (x, y 남+, z 위) → Godot (x, z, −y)
	var z := float(a[2]) if a.size() > 2 else 0.0
	return Vector3(float(a[0]), z, -float(a[1]))


static func load_table(path: String) -> int:
	list.clear()
	var tab = U.json(path)
	if not tab is Array: return 0
	for e in tab:
		if not e is Dictionary: continue
		var d: Dictionary = e
		var foot := _g(d["foot"])
		var land := _g(d["land"])
		var at2: Array = d["at"]
		var dd: Array = d["d"]
		var dir := Vector3(float(dd[0]), 0.0, -float(dd[1])).normalized()
		list.append({"id": String(d.get("id", "")), "foot": foot, "land": land,
			"at": Vector3(float(at2[0]), foot.y, -float(at2[1])), "d": dir})
	return list.size()
