@tool
extends EditorScenePostImport
## .vrm 가져오기 뒤처리(가져오기 설정의 Post Import Script 에 지정).
## 사용자 요청(2026-12-09): 얼굴이 너무 애니처럼 보이지 않게 → 툰(MToon) 재질을 빛 받는 StandardMaterial3D 로 바꾸고 외곽선은 뺌.
## 바탕 텍스처·색·투명(머리카락 끝 등)만 옮김. 8 GB 맥: 그림자 셰이딩 단계·림라이트 계산이 없어 오히려 가벼움.

func _post_import(scene: Node) -> Object:
	var n := 0
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s)
			if src is ShaderMaterial:
				m.set_surface_override_material(s, _lit(src as ShaderMaterial))
				n += 1
	print("[vrm] 툰 재질 %d 칸 → 빛 받는 재질" % n)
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
	d.cull_mode = BaseMaterial3D.CULL_BACK
	d.resource_name = String(src.resource_name)
	return d
