class_name PropSet10
extends RefCounted
## 장면 소품 켜고 끄기 규칙(순수 계산: 노드 없이 헤드리스로 검사 가능).
##
## 장면 id = 장면표의 "c3_09" 꼴. 단계(step)마다 장면이 하나 있음:
##   단계의 "scene" 키가 있으면 그것, 없으면 대사·컷 키 "k"(예 c3_01_cut0)의 앞 "c3_01", 둘 다 없으면 앞 단계의 장면을 이어받고,
##   장 첫머리 단계들은 그 장에서 처음 나오는 장면을 따름.
## 소품이 보이는 때(모두 만족):
##   1) 장면 "street" 소품(전봇대·커브미러 등 거리 소품) → 언제나 보임.
##   2) 그 외 → 지금 장면이 소품의 "보이는 구간" 안일 때만. 구간 = 배치표 place[].scene 과 props[이름].scenes 를 모아
##      장(c3 …)마다 가장 앞 번호부터 가장 뒤 번호까지(예 노점 c4_04·c4_07 → c4_04~c4_07 사이 내내).
##   3) 해(era) 제한: story.era_props 에 이름이 있으면 그 해의 장에서만(2026 장면에 2036 소품 금지).

const SCENE_RE := "^(c\\d+)_(\\d+)"
static var _re: RegEx


static func _rx() -> RegEx:
	if _re == null:
		_re = RegEx.new()
		_re.compile(SCENE_RE)
	return _re


## "c3_01_cut0" → "c3_01", 아니면 "".
static func scene_id(s: String) -> String:
	var m := _rx().search(s)
	return "" if m == null else m.get_string()


## 장의 단계 목록 → 단계마다 장면 id(길이 = steps.size()).
static func scenes_of_steps(steps: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for st in steps:
		var sc := ""
		if st is Dictionary:
			sc = scene_id(str(st.get("scene", "")))
			if sc == "":
				sc = scene_id(str(st.get("k", "")))
		if sc != "":
			cur = sc
		out.append(cur)
	# 첫머리 빈 칸은 처음 나오는 장면으로
	var first := ""
	for s in out:
		if s != "":
			first = s; break
	for i in out.size():
		if out[i] == "":
			out[i] = first
		else:
			break
	return out


## 소품 이름 → {장 접두: [가장 앞 번호, 가장 뒤 번호]}. 거리 소품(street 만)은 빈 사전 + "street" 표시.
static func spans(props: Dictionary, place_scene: Array) -> Dictionary:
	var ids: Array = place_scene.duplicate()
	ids.append_array(props.get("scenes", []))
	var sp := {}
	for x in ids:
		var m := _rx().search(str(x))
		if m == null:
			continue
		var ch := m.get_string(1)
		var n := int(m.get_string(2))
		if not sp.has(ch):
			sp[ch] = [n, n]
		else:
			sp[ch][0] = mini(sp[ch][0], n)
			sp[ch][1] = maxi(sp[ch][1], n)
	return sp


## name 소품(배치 장면 목록 place_scenes)이 장면 scene·해 era 에서 보여야 하나.
## era_props = story.era_props({"2026":[이름…], "2036":[…]}), props = props_v10.props[이름]
static func should_show(name: String, props: Dictionary, place_scenes: Array, era_props: Dictionary, scene: String, era: int) -> bool:
	var scene_tagged := false
	for s in place_scenes:
		if str(s) != "street":
			scene_tagged = true
	if not scene_tagged and (props.get("scenes", []) as Array).all(func(s): return str(s) == "street"):
		return true                                  # 거리 소품: 항상(해 제한은 거리 소품에 없음)
	# 해 제한
	for y in era_props:
		if (era_props[y] as Array).has(name) and int(y) != era:
			return false
	var m := _rx().search(scene)
	if m == null:
		return false
	var sp := spans(props, place_scenes)
	var span = sp.get(m.get_string(1))
	if span == null:
		return false
	var n := int(m.get_string(2))
	return n >= span[0] and n <= span[1]
