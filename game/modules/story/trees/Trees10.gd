class_name Trees10
extends Node3D
## 마을 나무(tools/trees/make_trees.py → modules/story/data/trees/): 범위 안 나무 자리(scenery.json zone=play)·이유물 큰 나무(features.json)·
## 따로 둔 나무(trees.json extra)를 종·변형별 MultiMesh 로 세움. 가까이 lod0, 멀리 lod1(삼각형 약 1/3).
## 경계 가까운 배경 나무(zone bg_near)는 lod2(줄기·큰 가지 + 성긴 큰 카드) 하나, 그림자·충돌 없음.
## 공간을 CELL m 칸으로 나눠 칸마다 MultiMesh(보이는 거리 판정이 칸 단위라서). 밑동마다 원기둥 충돌.

const DIR := U.DATA + "trees/"
var dir := DIR            # v11 은 assets/map/trees/
var extra_only := false   # v11: trees.json 의 extra 만 심음(v10 scenery·features 안 읽음)
const CELL := 24.0

var report := {}
var _mesh := {}          # "종/v0_lod0" → Mesh(재질 입힌 것)
var _mats := {}          # 원래 재질 이름 → ShaderMaterial


static func available() -> bool:
	return FileAccess.file_exists(DIR + "trees.json")


func _hash(s: String) -> int:
	return absi(s.hash())


## 종 하나 불러 노드 이름별 메시에 나무 셰이더 입힘
func _load_species(sp: String, file: String) -> bool:
	var path := dir + file
	if not ResourceLoader.exists(path): return false
	var root := (load(path) as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh
		if m == null: continue
		for s in m.get_surface_count():
			var src := m.surface_get_material(s) as BaseMaterial3D
			if src == null: continue
			var nm := src.resource_name
			if not _mats.has(nm):
				var sm := ShaderMaterial.new()
				if nm.begins_with("TRleaf"):
					sm.shader = preload("res://modules/story/trees/tree_leaf.gdshader")
					sm.set_shader_parameter("tex_leaf", src.albedo_texture)
					sm.set_shader_parameter("rough", src.roughness)
				else:
					sm.shader = preload("res://modules/story/trees/tree_bark.gdshader")
					sm.set_shader_parameter("tex_bark", src.albedo_texture)
					sm.set_shader_parameter("tex_bark_n", src.normal_texture)
				_mats[nm] = sm
			m.surface_set_material(s, _mats[nm])
		_mesh[sp + "/" + String(mi.name)] = m
	root.free()
	return true


## 나무 하나 → [종, 변형 번호] (같은 id 면 언제나 같은 답)
func _pick(man: Dictionary, kind: String, tag: String, id: String, h: float) -> Array:
	var kinds: Dictionary = man["kinds"]
	var key := kind
	if tag == "chinju" and kind == "kusu": key = "chinju_kusu"
	if not kinds.has(key): key = "zouki" if kind != "" else "shrub"
	var c := ""
	if kind.begins_with("sp:") and man["species"].has(kind.substr(3)): c = kind.substr(3)     # make_scenery 가 집·길을 보고 고른 종
	else:
		var cands: Array = kinds[key]
		c = String(cands[_hash(id) % cands.size()])
	if c.contains(":"): return [c.get_slice(":", 0), int(c.get_slice(":", 1))]
	var vs: Array = man["species"][c]["variants"]
	var best := 0; var bd := 1e9
	for i in vs.size():          # 키가 가장 가까운 변형, 비슷하면(25 % 안) 해시로 섞음
		var d := absf(float(vs[i]["H"]) - h) / maxf(h, 1.0) + float((_hash(id + str(i)) % 100)) * 0.0025
		if d < bd: bd = d; best = i
	return [c, best]


func build() -> Dictionary:
	var man = U.json(dir + "trees.json")
	if not man is Dictionary: report["trees"] = "없음"; return report
	for sp: String in man["species"]:
		_load_species(sp, String(man["species"][sp]["file"]))
	var list: Array = []             # [id, kind, tag, 자리 Vector3, 키, 배경(lod2 만)]
	var sc = null if extra_only else U.json(U.DATA + "scenery.json")
	if sc is Dictionary:
		for t: Dictionary in sc.get("trees", []):
			var zone := String(t.get("zone", ""))
			if zone != "play" and zone != "bg_near": continue     # bg_near = 경계 가까운 배경(make_scenery 가 덩어리에서 뺌)
			list.append([String(t["id"]), String(t["kind"]), String(t.get("tag", "")), U.p(t["at_cm"]), float(t.get("h_cm", 600)) / 100.0, zone == "bg_near"])
	var fh := {}                     # make_scenery 가 길 위로 수관을 올리려 키운 이유물 나무 키
	var fs := {}                     # 〃 집을 안 뚫게 고른 종
	var fa := {}                     # 〃 옮긴 자리(언리얼 cm)
	if sc is Dictionary:
		for e: Dictionary in sc.get("feature_trees", []):
			fh[String(e["id"])] = float(e["h_cm"]) / 100.0
			if e.get("sp") != null: fs[String(e["id"])] = String(e["sp"])
			if e.get("at_cm") != null: fa[String(e["id"])] = e["at_cm"]
	var f = null if extra_only else U.json(U.DATA + "features.json")
	if f is Array:
		for e: Dictionary in f:
			var ty := String(e.get("type", ""))
			if ty in ["big_tree", "kaki"]:
				var fid := String(e.get("id", ty))
				var hh := float(fh.get(fid, float(e.get("h_cm", 1400 if ty == "big_tree" else 550)) / 100.0))
				var fk := "old_kusu" if fid.to_lower().contains("kusu") else ty      # 이름에 kusu = 묵은 큰 녹나무(판뿌리)
				if fs.has(fid): fk = "sp:" + String(fs[fid])
				list.append([fid, fk, "feature", U.p(fa.get(fid, e["at_cm"])), hh, false])
	var space := get_world_3d().direct_space_state
	for e: Dictionary in man.get("extra", []):
		if not bool(e.get("on", true)): continue
		var at := Vector3(float(e["x"]), float(e.get("z", -999)), -float(e["y"]))
		if at.y < -900:             # 높이 없으면 땅에 내림
			var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 120, at.z), Vector3(at.x, -30, at.z))
			var hit := space.intersect_ray(q)
			at.y = float(hit["position"].y) if not hit.is_empty() else 0.0
		list.append([String(e["id"]), String(e["kind"]), String(e.get("tag", "extra")), at, float(e["h"]), false])
	var buckets := {}                # "종/v/lod/칸x/칸z" → [Transform3D]
	var body := StaticBody3D.new(); body.name = "TreeTrunks"; add_child(body)
	var count := {}
	var tris := 0
	for t: Array in list:
		var id: String = t[0]
		var pk := _pick(man, t[1], t[2], id, t[4])
		var sp: String = pk[0]; var vi: int = pk[1]
		var vm: Dictionary = man["species"][sp]["variants"][vi]
		var H := float(vm["H"])
		var s := clampf(float(t[4]) / H, 0.65, 1.45)
		var hs := _hash(id)
		var wide := 0.9 + float(hs % 21) / 100.0
		var yaw := float(hs % 360) * PI / 180.0
		var at: Vector3 = t[3]
		at.y -= 0.12
		var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s * wide, s, s * wide)), at)
		var cx := floori(at.x / CELL); var cz := floori(at.z / CELL)
		if t[5]:                     # 배경: lod2 하나, 충돌 없음
			var kb := "%s/%d/2/%d/%d" % [sp, vi, cx, cz]
			if not buckets.has(kb): buckets[kb] = []
			buckets[kb].append(xf)
			count["bg_near"] = int(count.get("bg_near", 0)) + 1
			continue
		for lod in 2:
			var key := "%s/%d/%d/%d/%d" % [sp, vi, lod, cx, cz]
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(xf)
		tris += int(vm["tris"][0])
		count[sp] = int(count.get(sp, 0)) + 1
		var tr := float(vm.get("trunk_r", 0.0)) * s * wide
		if tr > 0.04:
			var cs := CollisionShape3D.new()
			var c := CylinderShape3D.new(); c.radius = tr; c.height = 3.0
			cs.shape = c; cs.position = at + Vector3(0, 1.5, 0)
			cs.set_meta("surface", "wood")
			body.add_child(cs)
	for key: String in buckets:
		var p := key.split("/")
		var sp := p[0]; var vi := int(p[1]); var lod := int(p[2])
		var mesh: Mesh = _mesh.get("%s/v%d_lod%d" % [sp, vi, lod])
		if mesh == null: continue
		var H := float(man["species"][sp]["variants"][vi]["H"])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var xs: Array = buckets[key]
		mm.instance_count = xs.size()
		for i in xs.size(): mm.set_instance_transform(i, xs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Tree_" + key.replace("/", "_")
		mmi.multimesh = mm
		var shadow := bool(man["species"][sp].get("shadow", true)) and lod < 2
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var near := clampf(H * 3.0, 22.0, 60.0) + CELL * 0.5      # 칸 가운데 기준이라 칸 반만큼 더
		if lod == 2: pass                 # 배경은 늘 같은 모양
		elif lod == 0:
			mmi.visibility_range_end = near
			mmi.visibility_range_end_margin = 4.0
		else:
			mmi.visibility_range_begin = near
			mmi.visibility_range_begin_margin = 4.0
		add_child(mmi)
	report = {"trees": list.size(), "species": count, "tris_lod0_all": tris, "buckets": buckets.size()}
	return report
