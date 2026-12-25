extends SceneTree
## 구운 빛을 게임이 읽는 압축으로 바꾼다(tools/light/bounce.py 가 부른다). 인자: 원본 결과
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var file := FileAccess.open(args[1],FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(args[0]).compress(FileAccess.COMPRESSION_ZSTD))
	file.close()
	quit()
