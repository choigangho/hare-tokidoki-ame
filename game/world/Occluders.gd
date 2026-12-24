class_name HareOccluders extends OccluderInstance3D
## 집과 비탈 뒤에 완전히 숨은 물건을 그리지 않게 한다. 면은 tools/world/occluders.py 가 굽는다.
## 집 안에서는 바깥벽의 안쪽 면이 창밖을 막으므로 끈다.
const PAIRS := ["Land","Roads","Homes"]
var town: Node3D

func build(target: Node3D) -> bool:
	town = target
	var path := "res://generated/occluders.bin"
	if not FileAccess.file_exists(path):
		push_warning("[town] 가림 자료가 없어 숨은 물건도 모두 그립니다. tools/world/bake.py 실행 필요")
		return false
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.size()<72 or raw.slice(0,4).get_string_from_ascii()!="OC13":
		push_warning("[town] 가림 자료가 옛 형식이라 쓰지 않습니다. python3 tools/world/occluders.py 실행 필요")
		return false
	# 집이나 땅만 새로 구웠다면 옛 벽이 보여야 할 것을 숨길 수 있다. 지문까지는 check.py --full 이 견준다.
	for i in PAIRS.size():
		var file := FileAccess.open("res://generated/"+PAIRS[i]+".glb",FileAccess.READ)
		if not file or file.get_length()!=raw.decode_u32(12+i*20):
			push_warning("[town] 가림 자료와 집·땅의 짝이 맞지 않아 쓰지 않습니다. python3 tools/world/occluders.py 실행 필요")
			return false
	var points := raw.decode_u32(4)*12
	var data := raw.slice(72).decompress(points+raw.decode_u32(8)*4,FileAccess.COMPRESSION_DEFLATE)
	if data.is_empty():
		push_error("[town] 가림 자료 압축 해제 실패")
		return false
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(data.slice(0,points).to_vector3_array(),data.slice(points).to_int32_array())
	occluder = shape
	switch(true)
	return true

func switch(on: bool) -> void:
	get_viewport().use_occlusion_culling = on
	set_process(on)

func _process(_delta: float) -> void:
	var open: bool = not (town.rooms and town.rooms.inside())
	if get_viewport().use_occlusion_culling!=open:
		get_viewport().use_occlusion_culling = open
