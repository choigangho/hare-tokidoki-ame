@tool
extends EditorScenePostImport
## .vrm 가져오기 뒤처리(가져오기 설정의 Post Import Script 에 지정).
## 사용자 요청(2026-12-09): 얼굴이 너무 애니처럼 보이지 않게 → 툰(MToon) 재질을 빛 받는 StandardMaterial3D 로 바꾸고 외곽선은 뺌.
## 바탕 텍스처·색·투명(머리카락 끝 등)만 옮김. 8 GB 맥: 그림자 셰이딩 단계·림라이트 계산이 없어 오히려 가벼움.

## 인물별 옷 색 곱하기(VRoid 기본 무늬를 살린 채 색만 바꿈). 키 = 파일 이름, 재질 이름 일부 → 곱할 색
const TINT := {
	"shiori": {"Shoes": Color(0.16, 0.14, 0.13)},   # 검은 신발. 치마는 JK 체크 그림 그대로(2026-12-12). 단편판 몸엔 안 씀
	"sekine": {"SKIN": Color(0.952, 0.864, 0.807), "Shoes": Color(0.16, 0.14, 0.13)},   # VRoid 기본 흰 살 → 시오리와 같은 따뜻한 살색, 검은 신발
	"soma": {"SKIN": Color(0.952, 0.864, 0.807), "Shoes": Color(0.16, 0.14, 0.13)},
	"soma2036": {"SKIN": Color(0.952, 0.864, 0.807)},
	"takano": {"SKIN": Color(0.952, 0.864, 0.807)},
	"jiisan": {"SKIN": Color(0.952, 0.864, 0.807)},
}

## 인물별 옷 텍스처 바꾸기: 재질 이름 일부 → 그림(tools/chars/make_vest.py 등이 만듦)
const TEX := {
	"shiori": {   # 본편 몸: 여름 교복(2026-12-12)이라 조끼 그림(tops_vest.png)은 빼고 VRoid 흰 셔츠 그대로
		"VestKnit": UNI + "knit.png", "VestRib": UNI + "rib.png", "SkirtPleat": UNI + "skirt.png", "ShirtCloth": UNI + "shirt.png"},   # 새 교복(tools/chars/make_uniform.py)
	"sekine": {"VestKnit": UNI + "knit.png", "VestRib": UNI + "rib.png", "ShirtCloth": "res://game10/chars/sekine/uniform/shirt_hq.png",   # 블렌더 셔츠 전용 UV 에 구운 그림(tools/chars/blender/shirt_hq.py BAKE)
		 "SlacksCloth": "res://game10/chars/sekine/uniform/slacks_hq.png"},   # 블렌더 바지 전용 UV 에 구운 그림(tools/chars/blender/pants_hq.py BAKE)
	"soma": {"VestKnit": UNI + "knit.png", "VestRib": UNI + "rib.png", "ShirtCloth": "res://game10/chars/soma/uniform/shirt_hq.png", "SlacksCloth": "res://game10/chars/soma/uniform/slacks_hq.png"},
}
const UNI := "res://game10/chars/shiori/uniform/"
## 올록볼록(노멀맵): 재질 이름 일부 → [그림, 세기]
const NRM := {
	"shiori": {"VestKnit": [UNI + "knit_n.png", 1.0], "VestRib": [UNI + "rib_n.png", 1.0], "SkirtPleat": [UNI + "skirt_n.png", 0.6], "ShirtCloth": [UNI + "shirt_n.png", 0.7]},
	"sekine": {"VestKnit": [UNI + "knit_n.png", 1.0], "VestRib": [UNI + "rib_n.png", 1.0], "SlacksCloth": ["res://game10/chars/sekine/uniform/slacks_hq_n.png", 1.0]},
	"soma": {"VestKnit": [UNI + "knit_n.png", 1.0], "VestRib": [UNI + "rib_n.png", 1.0], "SlacksCloth": ["res://game10/chars/soma/uniform/slacks_hq_n.png", 1.0]},
}

func _post_import(scene: Node) -> Object:
	var cid := get_source_file().get_file().get_basename()
	var film := "/shiori_film/" in get_source_file()      # 단편판 몸(새 교복): 치마는 SkirtKeep 이 맡음. 본편 몸은 예전 그대로
	var tint: Dictionary = {} if film else TINT.get(cid, {})       # 단편판 몸은 제 색 그대로
	var keep_skirt_on := film or cid == "shiori"          # 본편 시오리도 VRoid 치마라 단편판처럼 SkirtKeep 으로 앞자락 잡음(2026-12-12)
	var tex: Dictionary = TEX.get(cid, {}).duplicate()
	if cid == "shiori" and not film:          # 본편 몸: 블라우스는 블렌더로 다시 만든 것(tools/chars/blender/shirt_hq.py SHIRT_MAT=Tops), 치마는 VRoid 치마에 JK 체크(tools/chars/make_jk_skirt.py),
		tex["Tops"] = UNI + "blouse_hq.png"   # 리본만 Sketchfab "Jk School Uniform"(Style3D CG, CC BY 4.0) 것(tools/chars/blender/put_bow.py). 단편판 몸은 그대로
		tex["Bottoms"] = UNI + "skirt_jk.png"
		tex["JKBow"] = UNI + "jk.png"
	var nrm: Dictionary = NRM.get(cid, {})
	var n := 0
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s)
			if src is ShaderMaterial:
				var d := _lit(src as ShaderMaterial)
				for key: String in tint:
					if d.resource_name.containsn(key):
						d.albedo_color = d.albedo_color * (tint[key] as Color)
				for key: String in tex:
					if d.resource_name.containsn(key) and ResourceLoader.exists(String(tex[key])):
						d.albedo_texture = load(String(tex[key]))
				for key: String in nrm:
					if d.resource_name.containsn(key) and ResourceLoader.exists(String(nrm[key][0])):
						d.normal_enabled = true
						d.normal_texture = load(String(nrm[key][0]))
						d.normal_scale = nrm[key][1]
						d.roughness = 0.95
						d.metallic_specular = 0.25
						d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if d.resource_name.containsn("JKBow"):
					d.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED   # 리본 그림엔 투명 칸이 없음
				if d.resource_name.containsn("SkirtPleat") or d.resource_name.containsn("VestRib") or d.resource_name.containsn("VestKnit"):
					d.cull_mode = BaseMaterial3D.CULL_DISABLED        # 치마·조끼 안쪽
				if cid in ["sekine", "soma", "soma2036", "takano", "jiisan", "obasan", "obaachan", "kodomo"] and (d.resource_name.containsn("FaceBrow") or d.resource_name.containsn("FaceEyeline")):
					d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA        # 눈썹·쌍꺼풀 선은 그림이 반투명(안 그러면 까만 조각)
				if d.resource_name.containsn("SafeShorts"):
					d.albedo_texture = null
					d.albedo_color = Color(0.035, 0.04, 0.07)
				if d.resource_name.containsn("ShirtButton"):
					d.albedo_texture = null
					d.albedo_color = Color(0.82, 0.83, 0.86)
					d.roughness = 0.35
				m.set_surface_override_material(s, d)
				n += 1
	print("[vrm] 툰 재질 %d 칸 → 빛 받는 재질" % n)
	# 가슴 흔들림 뼈(J_Sec_*_Bust)는 빼서 가슴이 처지거나 출렁이지 않게. 머리카락·치마 흔들림은 남김
	var sec: Node = scene.get_node_or_null("secondary")
	var sb = sec.get("spring_bones") if sec != null else null
	if sb is Array:
		var keep: Array = []
		for b in sb:
			var joints := ",".join(PackedStringArray(b.get("joint_nodes"))) if b != null else ""
			if b != null and (joints.containsn("bust") or String(b.get("comment")).containsn("bust")):
				continue
			if keep_skirt_on and b != null and joints.contains("_Skirt"):            # 치마는 SkirtKeep 이 맡음(양쪽 다리에 밀려 구겨지던 것)
				continue
			keep.append(b)
		if keep.size() != sb.size():
			print("[vrm] 가슴 흔들림 뼈 %d 묶음 뺌" % (sb.size() - keep.size()))
			var typed: Array = sb.duplicate()
			typed.clear()
			typed.append_array(keep)
			sec.set("spring_bones", typed)
	for sk in scene.find_children("*", "Skeleton3D", true, false):
		if keep_skirt_on and (sk as Skeleton3D).find_bone("J_Sec_L_SkirtFront_01") >= 0:
			var keep_skirt := SkeletonModifier3D.new()
			keep_skirt.set_script(load("res://game10/SkirtKeep.gd"))
			keep_skirt.name = "SkirtKeep"
			sk.add_child(keep_skirt)
			keep_skirt.owner = scene
	return scene

func _lit(src: ShaderMaterial) -> StandardMaterial3D:
	var d := StandardMaterial3D.new()
	d.roughness = 0.85
	d.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var tex: Texture2D = null
	var col := Color.WHITE
	var plist: Array = src.shader.get_shader_uniform_list() if src.shader != null else []
	for p in plist:
		var nm := String(p["name"])
		var v = src.get_shader_parameter(nm)
		if v is Texture2D and tex == null and (nm.containsn("maintex") or nm.containsn("base_color") or nm.containsn("albedo")):
			tex = v
		elif v is Color and (nm == "_Color" or nm.containsn("base_color") or nm.containsn("litfactor")):
			col = v
	d.albedo_texture = tex
	d.albedo_color = col
	if col.a < 0.999 or String(src.resource_name).containsn("hair") or String(src.resource_name).containsn("transparent"):
		d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR    # 머리카락 끝·속눈썹: 잘라 내기(정렬 문제 없음, 가벼움)
		d.alpha_scissor_threshold = 0.5
	if String(src.resource_name).containsn("face") or String(src.resource_name).containsn("skin") or String(src.resource_name).containsn("body"):
		d.subsurf_scatter_enabled = false                           # 피부 산란은 맥에서 fps 보고 결정
		d.roughness = 0.7
	# 피부색은 VRoid 에서 따뜻한 살색(#EECBB3)으로 정함: 빛 받는 재질은 MToon 그림자색(분홍)이 빠져 흰 피부가 하얗게 뜸
	d.cull_mode = BaseMaterial3D.CULL_BACK
	d.resource_name = String(src.resource_name)
	return d
