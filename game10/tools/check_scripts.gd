extends SceneTree
## 헤드리스 검사: res://game10 아래 .gd 를 전부 불러 문법·형 오류를 찾음.
## godot --headless --path . --script res://game10/tools/check_scripts.gd

var bad := 0


func _init() -> void:
	_walk("res://game10")
	_walk("res://autoload")
	print("check_scripts: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad else 0)


func _walk(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			var p := dir.path_join(f)
			var s = load(p)
			if s == null or not (s is GDScript) or not s.can_instantiate():
				bad += 1
				printerr("SCRIPT ERROR: cannot load %s" % p)
	for sub in d.get_directories():
		if sub != "data":
			_walk(dir.path_join(sub))
