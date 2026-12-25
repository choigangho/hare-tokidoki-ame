class_name HareCards
## 먼 나무 한 그루를 그림 한 장으로 세운다. 나무마다 열두 방위와 네 높이에서 미리 찍어 두고(tools/cards/cards.py), 보는 쪽에 맞는 것을 고른다.
## 아래에서 올려다본 것부터 언덕에서 내려다본 것까지 담겨 있고, 해 그림자도 같은 그림이 해 쪽을 보고 드리운다.
const STORE := "res://generated/cards/"
const WAYS := 12
const ROWS := 4
## 맨 아래 높이와 한 칸(도)
const LOW := -20.
const STEP := 25.
## 1m 에 몇 칸을 쓸지. 작은 나무는 더 가까이에서 바뀌므로 촘촘하다.
const DENSE := {"oak":26.,"matsu":26.,"sugi":26.,"shii":30.,"momiji":32.,"young":40.}

## 그림이 없거나 --no-cards 로 켜면 비어 있고, 먼 나무는 가벼운 모형으로 선다.
static func read() -> Dictionary:
	var path := ProjectSettings.globalize_path(STORE+"cards.json")
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) and "--no-cards" not in OS.get_cmdline_user_args() else {}

## swap 은 모형에서 그림으로 바뀌는 거리의 처음과 끝. 모형 쪽 재질에도 같은 값을 준다(GroveFade.gdshaderinc).
static func stand(note: Dictionary,kind: String,box: AABB,swap: Vector2) -> QuadMesh:
	var folder := ProjectSettings.globalize_path(STORE+kind)
	var needle := kind.begins_with("sugi") or kind.begins_with("matsu")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/GroveCard.gdshader")
	var values := {"look":HarePictures.file(folder+"_look.png"),"form":HarePictures.file(folder+"_form.png"),
		"middle":Vector3(note.middle[0],note.middle[1],note.middle[2]),"half_size":Vector3(note.half[0],note.half[1],note.half[2]),
		"swap":swap,"sheet":Vector4(WAYS,ROWS,deg_to_rad(LOW),deg_to_rad(STEP)),"glow":note.thin,"gloss":.3 if needle else .36,"bend":.05 if needle else .035}
	for key: String in values:
		mat.set_shader_parameter(key,values[key])
	var quad := QuadMesh.new()
	quad.custom_aabb = box.grow(1.)
	quad.material = mat
	return quad
