class_name HareStoryFoyer extends HareResort
## 장면에 쓰는 로비와 안내대 뒤 사무실만 세운다. 리조트의 나머지 층과 놀이방은 만들지 않는다.
func _ready() -> void:
	sky()
	for one: Array in ROOMS:
		if one[0] in ["로비","현관","사무실"]:
			room(one[1],one[2],one[3],one[4],one[5],one[0]=="사무실")
	pour_all()
	add_child(HareResortLobby.new())
