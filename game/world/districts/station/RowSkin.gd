class_name HareRowSkin
## N338~N318 점포가 함께 쓰는 재질. 스캔 파일이 없는 컴퓨터에서는 짜 둔 단색으로 돌아간다.
const PLAIN := {"stucco":"d6d1c5","stucco_foot":"c3b2a0","panel_stone":"b9a98f","white_coat":"e4dfd2","apron":"9d978b","ribs":"cfd0c6"}

static func of(tint: String) -> Material:
	if tint.begins_with("slat_"):
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://shaders/NorthShutter.gdshader")
		enamel.set_shader_parameter("enamel",Color(tint.trim_prefix("slat_")))
		return enamel
	if tint=="lace":
		var pane := ShaderMaterial.new()
		pane.shader = preload("res://shaders/LaceWindow.gdshader")
		return pane
	if tint.begins_with("siding_") or tint.begins_with("upright_"):
		# upright 는 판의 이음이 세로로 서는 외벽
		var face := ShaderMaterial.new()
		face.shader = preload("res://shaders/SplitSiding.gdshader")
		face.set_shader_parameter("tint",Color(tint.get_slice("_",1)))
		face.set_shader_parameter("upright",tint.begins_with("upright_"))
		return face
	if tint.begins_with("mosaic_") or tint.begins_with("ribbed_"):
		var fine := ShaderMaterial.new()
		fine.shader = preload("res://shaders/FineWall.gdshader")
		fine.set_shader_parameter("tint",Color(tint.get_slice("_",1)))
		if tint.begins_with("mosaic_"):
			fine.set_shader_parameter("grout",Color("67655f"))
		else:
			fine.set_shader_parameter("weave",1)
			fine.set_shader_parameter("cell",.063)
		return fine
	match tint:
		"eave_board": return board("33241d","7d583c",.36)
		"skirt_board": return board("40231a","6b4631",.24,.34)
		"char_board": return board("2b2725","5d554d",.22)
		"door_board": return board("523023","75492f",.10)
	if not PLAIN.has(tint):
		return null
	if not HareScans.ready(["spray_mortar","worn_cement","dirty_plaster","concrete_floor"]):
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color(PLAIN[tint])
		flat.roughness = .9
		return flat
	var mat: ShaderMaterial
	match tint:
		"stucco": mat = HareScans.wall("spray_mortar",1.6,"adaeac","d9dad8",Vector2(.19,.31))
		"stucco_foot": mat = HareScans.wall("spray_mortar",1.6,"a19b93","c1bab0",Vector2(.19,.31))
		"panel_stone": mat = HareScans.wall("worn_cement",2.7,"8d826f","c3b7a2",Vector2(.09,.26))
		"white_coat": mat = HareScans.wall("dirty_plaster",2.4,"cdc4b3","eeeae0",Vector2(.14,.42))
		"apron": mat = HareScans.wall("concrete_floor",2.2,"7c766b","aaa497",Vector2(.09,.125))
		_: mat = HareScans.wall("spray_mortar",3.,"bfc1b7","d9dad0",Vector2(.19,.31))
	mat.set_shader_parameter("grime",{"panel_stone":.46,"white_coat":.22,"stucco":.42}.get(tint,.4))
	return mat

static func board(paint: String,bare: String,worn: float,splash := 0.) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/AgedBoard.gdshader")
	mat.set_shader_parameter("paint",Color(paint))
	mat.set_shader_parameter("bare",Color(bare))
	mat.set_shader_parameter("worn",worn)
	mat.set_shader_parameter("splash",splash)
	return mat

## 점포와 차도 사이에 까는 녹슨 줄무늬 쇠판 한 장. 돋은 무늬는 서로 엇갈린 짧은 막대다.
static func tread(host: HareStructure,mid: Vector3,length: float,depth: float,tone: String,axes := Basis.IDENTITY) -> void:
	host.piece(mid,Vector3(length,.014,depth),tone,axes)
	var across := int(length/.05)-1
	var along := int(depth/.05)-1
	for i in across:
		for j in along:
			var stud := Vector3((i-(across-1)*.5)*.05,.009,(j-(along-1)*.5)*.05)
			host.piece(mid+axes*stud,Vector3(.031,.005,.009),"77564b",axes*Basis(Vector3.UP,.7 if (i+j)%2 else -.7))
