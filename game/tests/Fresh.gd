extends RefCounted
## 켜 둔 게임에 고친 코드와 셰이더를 읽힌다. 바뀐 파일을 스스로 찾고, 물려받은 코드는 바탕부터 차례로 읽는다.
## 살아 움직이는 코드(걷기, 마을 뼈대, 시험 도구)는 건드리지 않고 다시 켜야 한다고 알린다.
const LIVE := ["res://world/Town.gd","res://world/Alley.gd","res://player/","res://tests/"]

static func files(folder: String,ending: String) -> PackedStringArray:
	var out := PackedStringArray()
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(ending):
			out.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		out.append_array(files(folder.path_join(name),ending))
	return out

static func depth(code: Script) -> int:
	var n := 0
	while code.get_base_script():
		code = code.get_base_script()
		n += 1
	return n

## 오류가 있으면 옛 코드로 되돌리고 false 를 준다. 그때는 다시 짓지 않아 화면이 그대로 남는다.
static func read() -> bool:
	var changed := {}
	var kept := {}
	var all: Array[GDScript] = []
	for path in files("res://world/",".gd"):
		if not ResourceLoader.has_cached(path):
			continue
		var code: GDScript = load(path)
		all.append(code)
		var fresh := FileAccess.get_file_as_string(path)
		if fresh==code.source_code:
			continue
		if path in LIVE:
			print("[fresh] 다시 켜야 함 ",path)
			continue
		kept[code] = code.source_code
		code.source_code = fresh
		changed[code] = true
	all.sort_custom(func(a: GDScript,b: GDScript) -> bool: return depth(a)<depth(b))
	var count := 0
	var bad := false
	for code in all:
		if not changed.has(code) and not changed.has(code.get_base_script()):
			continue
		if code.resource_path in LIVE:
			continue
		changed[code] = true
		count += 1
		if code.reload(true)!=OK:
			push_error("[fresh] 고친 코드에 오류 "+code.resource_path)
			bad = true
	if bad:
		for code: GDScript in kept:
			code.source_code = kept[code]
		for code in all:
			if changed.has(code):
				code.reload(true)
		return false
	var paints := 0
	# 함께 부르는 조각을 먼저 바꾸면 그것을 쓰는 셰이더가 따라 바뀐다.
	for path in files("res://shaders/",".gdshaderinc"):
		if ResourceLoader.has_cached(path):
			var part: ShaderInclude = load(path)
			var fresh := FileAccess.get_file_as_string(path)
			if part.code!=fresh:
				part.code = fresh
				paints += 1
	for path in files("res://shaders/",".gdshader"):
		if ResourceLoader.has_cached(path):
			var shader: Shader = load(path)
			var fresh := FileAccess.get_file_as_string(path)
			if shader.code!=fresh:
				shader.code = fresh
				paints += 1
	# 구역 도구는 지금 도는 중이므로 한 박자 뒤에 읽는다.
	var area: GDScript = load("res://tests/Area.gd")
	var next := FileAccess.get_file_as_string("res://tests/Area.gd")
	if next!=area.source_code:
		(func() -> void:
			area.source_code = next
			print("[fresh] 구역 도구 ",area.reload(true))).call_deferred()
	print("[fresh] 코드 %d개, 셰이더 %d개" % [count,paints])
	return true
