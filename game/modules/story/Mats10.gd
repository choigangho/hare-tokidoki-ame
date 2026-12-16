class_name Mats10
extends RefCounted
## 재질 칸(glb 재질 이름) → 표면 재질. 계획표 tools/ue/mat_plan.json(sync 가 data/mat_plan.json 으로 복사) +
## Fab 메가스캔 텍스처 표(data/fab_index.json, sync 가 FabLibrary 에서 만듦). 텍스처가 없으면 계획 색 단색.
## 칸 이름 앞 R_ 는 길(SM_Paths) 표시라 떼고 찾음. 젖는 바닥(WET)·쇠 칠(X_*)·유리·등은 따로 손봄.

const SHADER := preload("res://modules/story/shaders/surface.gdshader")
## 젖는 바닥 폴더 → 물먹음(언리얼 wet_mats.py 의 WET 와 같음)
const WET := {"Asphalt_Road": 0.7, "Dried_Asphalt": 0.75, "Cracked_Asphalt": 0.75, "Concrete_Floor": 0.9}
## 계획표에 fab 이 없을 때 쓰는 옛 표(ue_dress.py DRESS 중 계획표와 다른 것만 sync 가 data/dress.json 으로 뽑음)
const LAMPS := ["W_lamp", "H_lamp", "B_clock"]
## Fab 텍스처가 없을 때 쓰는 대체 표면(fam 별, tools/finish/make_tex.py)
const FALLBACK := "res://modules/story/finish/tex/%s_%s.png"

var plan := {}
var rules := {}
var dress := {}
var fab := {}
var _cache := {}
var _fallback := 0


func _init() -> void:
	# 저장소 원본을 먼저(맥 data/ 사본은 sync 를 다시 돌려야 바뀌어 새 칸이 빠졌음, 2026-12-13), 없으면(내보낸 게임) data/ 사본
	var p = U.json("res://tools/ue/mat_plan.json") if FileAccess.file_exists("res://tools/ue/mat_plan.json") else null
	if not (p is Dictionary): p = U.json(U.DATA + "mat_plan.json")
	if p is Dictionary:
		plan = p.get("slots", {})
		rules = p.get("rules", {})
	var d = U.json(U.DATA + "dress.json")
	if d is Dictionary: dress = d
	# Fab 메가스캔은 기본으로 끔(사용자 2026-12-13 "fab 없는게 나음") — 코드로 만든 대체 표면(modules/story/finish/tex)이 기본. 켜려면 `-- --fab`
	if "--fab" in OS.get_cmdline_user_args():
		var f = U.json(U.DATA + "fab_index.json")
		if f is Dictionary: fab = f


func slot_of(name: String) -> String:
	if name.ends_with("~v"): name = name.trim_suffix("~v")       # 마감 조각(정점 색 씀)
	if name.begins_with("R_") and not plan.has(name): return name.substr(2)
	return name


func folder_of(slot: String) -> String:
	var e: Dictionary = plan.get(slot, {})
	var f = e.get("fab")
	if f is String and fab.has(f): return f
	var d = dress.get(slot)
	if d is String and fab.has(d): return d
	return f if f is String else ""


func get_mat(name: String) -> Material:
	if _cache.has(name): return _cache[name]
	var slot := slot_of(name)
	if name.ends_with("~v") and plan.has(slot + "~v"): slot += "~v"     # 마감 조각만 따로 쓰는 칸(낱돌은 줄눈 없는 표면 등)
	var e: Dictionary = plan.get(slot, {})
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var col := Color(String(e.get("col", "#8a8a86")))
	m.set_shader_parameter("target", col)
	m.set_shader_parameter("rough_target", float(e.get("rough", 0.85)))
	m.set_shader_parameter("balance", float(e.get("balance", rules.get("balance", 0.85))))
	m.set_shader_parameter("macro_m", float(rules.get("macro_m", 9.0)))
	m.set_shader_parameter("macro_amt", float(e.get("macro", rules.get("macro_amt", 0.08))))
	m.set_shader_parameter("rot90", float(e.get("rot90", 0)))
	m.set_shader_parameter("normal_str", float(e.get("normal", 1.0)))
	m.set_shader_parameter("world_proj", float(e.get("world", 0)))
	var folder := folder_of(slot)
	if folder != "" and fab.has(folder) and not slot.begins_with("X_") and slot != "W_grating":
		var t: Dictionary = fab[folder]
		var ok := true
		for k in ["B", "N", "ORM"]:
			if not t.has(k) or not ResourceLoader.exists(String(t[k])): ok = false
		if ok:
			m.set_shader_parameter("tex_b", load(String(t["B"])))
			m.set_shader_parameter("tex_n", load(String(t["N"])))
			m.set_shader_parameter("tex_orm", load(String(t["ORM"])))
			m.set_shader_parameter("has_tex", true)
			m.set_shader_parameter("tile_m", float(t.get("size_m", 2.0)) * float(e.get("scale", 1.0)))
		if WET.has(folder): m.set_shader_parameter("porosity", WET[folder])
	elif e.get("fam") is String and ResourceLoader.exists(FALLBACK % [e["fam"], "B"]):
		# Fab 이 없는 곳(클라우드): tools/finish/make_tex.py 대체 표면(계획 색으로 맞춤)
		var fam: String = e["fam"]
		m.set_shader_parameter("tex_b", load(FALLBACK % [fam, "B"]))
		m.set_shader_parameter("tex_n", load(FALLBACK % [fam, "N"]))
		m.set_shader_parameter("tex_orm", load(FALLBACK % [fam, "ORM"]))
		m.set_shader_parameter("has_tex", true)
		m.set_shader_parameter("balance", 1.0)
		m.set_shader_parameter("tile_m", 2.0 if fam in ["grass", "dirt", "gravel"] else 1.2)
		if e.get("group") in ["길", "땅"] and fam in ["asphalt", "concrete", "pave", "gravel", "dirt"]: m.set_shader_parameter("porosity", 0.6)
	elif e.get("fam") in ["asphalt", "concrete", "mortar", "stone", "gravel"] and e.get("group") in ["길", "땅"]:
		m.set_shader_parameter("porosity", 0.6)     # 텍스처 없는 길·땅도 젖게(단색 블록아웃)
	if slot in LAMPS: m.set_shader_parameter("emission", 0.6)
	if name.ends_with("~v"): m.set_shader_parameter("use_vcol", true)
	if slot in ["H_glass", "B_glass"]: m.set_shader_parameter("win_glow", 0.9)
	if e.is_empty(): _fallback += 1
	_cache[name] = m
	return m


## 노드 아래 모든 메시의 재질 칸을 계획 재질로 바꿈
func dress_tree(n: Node) -> int:
	var k := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(s)
			var nm := sm.resource_name if sm else ""
			if nm == "": continue
			mi.set_surface_override_material(s, get_mat(nm))
			k += 1
	return k
