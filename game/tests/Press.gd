extends SceneTree
## 마을에서 쓰는 색 그림을 BC7 로 압축해 generated/pictures 에 만들어 둔다. 새로 생기거나 바뀐 그림만 다시 만들고 안 쓰는 것은 지운다.
## Godot --headless --path game --script res://tests/Press.gd
const Town := preload("res://world/Town.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(HarePictures.STORE)
	HarePictures.gather = true
	var town := Town.new()
	root.add_child(town)
	if not town.has_node("Districts"):
		push_error("[press] 전체 마을이 필요합니다")
		quit(1)
		return
	var start := Time.get_ticks_msec()
	var done := 0
	var plain := 0
	for store: String in HarePictures.missing:
		if HarePictures.store_away(store,HarePictures.missing[store]):
			done += 1
		else:
			plain += 1
	for name in DirAccess.get_files_at(HarePictures.STORE):
		if not HarePictures.used.has(name):
			DirAccess.remove_absolute(HarePictures.STORE+name)
	print("[press] 새로 %d장, 크기가 맞지 않아 그대로 쓰는 것 %d장, 모두 %d장, %.0f초" % [done,plain,DirAccess.get_files_at(HarePictures.STORE).size(),(Time.get_ticks_msec()-start)*.001])
	quit()
