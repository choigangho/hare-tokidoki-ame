class_name HarePictures
## 파일에서 읽은 그림을 마을 전체가 나눠 쓴다. 구역마다 같은 벽돌과 기와를 따로 올리면
## 그래픽 메모리를 1 GB 넘게 더 쓴다. 아무도 쓰지 않게 되면 저절로 비워진다.
static var shelf: Dictionary = {}

## 파일이 없으면 null. normals 는 법선 그림의 작은 단계를 다시 고른다.
static func file(path: String,normals := false) -> ImageTexture:
	var key := path+("|n" if normals else "")
	var ready := known(key)
	if ready:
		return ready
	var image := Image.load_from_file(path)
	if not image:
		return null
	image.generate_mipmaps(normals)
	var picture := keep(key,image)
	picture.set_meta("file",path)
	return picture

static func gen(key: String,channel: String) -> ImageTexture:
	return file(ProjectSettings.globalize_path("res://assets/textures/gen/%s_%s.png" % [key,channel]),channel!="Color")

static func known(key: String) -> ImageTexture:
	var held: WeakRef = shelf.get(key)
	return held.get_ref() if held else null

static func keep(key: String,image: Image) -> ImageTexture:
	var picture := ImageTexture.create_from_image(image)
	shelf[key] = weakref(picture)
	return picture
