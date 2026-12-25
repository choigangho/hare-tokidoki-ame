extends SceneTree
## F6 단면 수정 중 사용하는 국소 검사. 전체 마을 보행은 check.gd로 별도 확인.
const Lane := preload("res://world/districts/hillside/BayLane.gd")

func _initialize() -> void:
	run.call_deferred()

func material(key: String) -> Material:
	if key=="ridge_stone":
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/Masonry.gdshader")
		return mat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.from_string(key,Color.GRAY)
	return mat

func run() -> void:
	var lane := Lane.new()
	root.add_child(lane)
	lane.finish = material
	var edges := lane.shaded_turn([],Callable())
	var inv := lane.shade_frame().affine_inverse()
	var args := OS.get_cmdline_user_args()
	var expected := .87 if args.is_empty() else args[0].to_float()
	var width := 0.
	var ok := edges.size()==2 and edges[0].size()==8 and edges[1].size()==8
	if ok:
		for i in range(8):
			var a := inv*edges[0][i]
			var b := inv*edges[1][i]
			ok = ok and a.is_finite() and b.is_finite() and b.z-a.z>.58
			if i>0:
				ok = ok and a.x>(inv*edges[0][i-1]).x and b.x>(inv*edges[1][i-1]).x
			if i==4:
				width = b.z-a.z
				ok = ok and absf(a.x-3.86)<.001 and absf(width-expected)<.001
			if i>0:
				# 각 단면의 판자담 기둥이 실제 충돌선 끝에 닿는지 검사한다.
				var matched := false
				for part: Transform3D in lane.pieces["493c31"]:
					if part.origin.distance_to(edges[0][i]+Vector3.UP*.54)<.001:
						matched = true
						break
				ok = ok and matched
	var wall := lane.part_material("east_bank") as ShaderMaterial
	ok = ok and lane.pieces["east_bank"].size()==8 and wall!=null and wall.get_shader_parameter("east_bank")==true
	print("F6 폭 %.3fm · 단면 8 · %s" % [width,"통과" if ok else "실패"])
	quit(0 if ok else 1)
