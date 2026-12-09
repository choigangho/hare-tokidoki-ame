extends SceneTree
## 헤드리스 검사: 장·단계마다 켜지는 장면 소품이 규칙(PropSet10)과 맞는지, 장별로 목록을 찍음.
##   godot --headless --path . --script res://game10/tools/check_props.gd [-- --strict] [-- --list]
## 데이터: game10/data/ 가 있으면 그것, 없으면 저장소 원본(ue/Asagiri/Story/story.json, assets/props_v10/props_v10.json).
## 실패(종료 1): 거리 소품이 꺼짐 / 장면 밖·다른 해에 켜짐 / 구간 안인데 꺼짐 / 장면표 단계에 장면 id 없음.
## 경고(--strict 면 실패): 배치표 장면이 장면표에 없음, 배치된 소품이 어느 장에도 안 나옴.

var bad := 0
var warn := 0
var strict := false
var list := false


func _first(paths: Array) -> Variant:
	for p in paths:
		if FileAccess.file_exists(p):
			var o = JSON.parse_string(FileAccess.get_file_as_string(p))
			if o != null:
				return o
	return null


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--strict": strict = true
		if a == "--list": list = true
	var story = _first(["res://game10/data/story/story.json", "res://ue/Asagiri/Story/story.json"])
	var pj = _first(["res://game10/data/props_v10.json", "res://assets/props_v10/props_v10.json"])
	if not (story is Dictionary and pj is Dictionary):
		printerr("check_props: story.json / props_v10.json 못 읽음")
		quit(1); return
	var era_props: Dictionary = story.get("era_props", {})
	var props: Dictionary = pj.get("props", {})
	var places: Dictionary = {}                 # 이름 → [장면…]
	for p in pj.get("place", []):
		var n := String(p["prop"])
		if not places.has(n): places[n] = []
		if not (places[n] as Array).has(String(p.get("scene", ""))):
			(places[n] as Array).append(String(p.get("scene", "")))
	var story_scenes := {}
	var seen_prop := {}
	for ci in story.get("chapters", []).size():
		var c: Dictionary = story["chapters"][ci]
		var era := int(c.get("era", 2026))
		var sc := PropSet10.scenes_of_steps(c.get("steps", []))
		var last := ""
		var cid := String(c.get("id", ci))
		for i in sc.size():
			if sc[i] == "":
				bad += 1; printerr("FAIL %s 단계 %d: 장면 id 없음" % [cid, i]); continue
			story_scenes[sc[i]] = true
			if sc[i] == last: continue
			last = sc[i]
			var on: Array = []
			for n in places:
				var show := PropSet10.should_show(n, props.get(n, {}), places[n], era_props, sc[i], era)
				var span_ok := _expect(n, props.get(n, {}), places[n], era_props, sc[i], era)
				if show != span_ok:
					bad += 1
					printerr("FAIL %s 단계 %d 장면 %s: %s %s(기대 %s)" % [cid, i, sc[i], n, "켜짐" if show else "꺼짐", "켜짐" if span_ok else "꺼짐"])
				if show:
					on.append(n); seen_prop[n] = true
			if list:
				var vis: Array = on.filter(func(n): return not (places[n] as Array).has("street") or (places[n] as Array).size() > 1 or true)
				var non_street: Array = vis.filter(func(n): return not (places[n] as Array == ["street"]))
				print("%s 단계 %d 장면 %s (%d): %s" % [cid, i, sc[i], era, ", ".join(non_street)])
	# 경고
	for n in places:
		for s in places[n]:
			if s != "street" and not story_scenes.has(s):
				_w("배치표 %s 의 장면 %s 가 장면표에 없음" % [n, s])
		if not seen_prop.has(n):
			_w("%s 는 어느 장면에서도 안 켜짐" % n)
	print("check_props: %s (경고 %d)" % ["OK" if bad == 0 and not (strict and warn > 0) else "FAILED(%d)" % bad, warn])
	quit(1 if (bad > 0 or (strict and warn > 0)) else 0)


func _w(m: String) -> void:
	warn += 1
	print("WARN " + m)


## 규칙을 PropSet10 과 따로(느슨하게) 다시 적은 기대값: 거리 소품은 켜짐, 다른 소품은 장면 구간·해.
func _expect(n: String, pr: Dictionary, pl: Array, era_props: Dictionary, scene: String, era: int) -> bool:
	if pl == ["street"]:
		return true
	for y in era_props:
		if (era_props[y] as Array).has(n) and int(y) != era:
			return false
	var allowed: Array = pl.duplicate(); allowed.append_array(pr.get("scenes", []))
	var ch := scene.get_slice("_", 0)
	var num := int(scene.get_slice("_", 1))
	var lo := 9999; var hi := -1
	for s in allowed:
		if String(s).get_slice("_", 0) == ch and String(s).contains("_"):
			var k := int(String(s).get_slice("_", 1))
			lo = mini(lo, k); hi = maxi(hi, k)
	return num >= lo and num <= hi
