class_name HarePictures
## 파일에서 읽은 그림을 마을 전체가 나눠 쓴다. 구역마다 같은 벽돌과 기와를 따로 올리면
## 그래픽 메모리를 1 GB 넘게 더 쓴다. 아무도 쓰지 않게 되면 저절로 비워진다.
## 법선 그림은 읽을 때 BC5 로, 색 그림은 미리 만들어 둔 BC7 로 올려 메모리를 4분의 1만 쓴다.
## BC7 은 만드는 데 한 장에 1초쯤 걸려 tests/Press.gd 가 generated/pictures 에 만들어 둔다. 없으면 압축하지 않고 쓴다.
const STORE := "res://generated/pictures/"
static var shelf: Dictionary = {}
# 미리 만들어 둔 것이 없어 압축하지 못한 색 그림. 저장할 이름과 그림. Press.gd 가 켤 때만 모은다.
static var missing: Dictionary = {}
static var used: Dictionary = {}
static var gather := false
# 압축하지 않은 그림과 견줄 때만 --raw-pictures 로 끈다.
static var plain := "--raw-pictures" in OS.get_cmdline_user_args()

## 파일이 없으면 null. normals 는 법선 그림의 작은 단계를 다시 고른다.
static func file(path: String,normals := false) -> ImageTexture:
	var key := path+("|n" if normals else "")
	var ready := known(key)
	if ready:
		return ready
	var ahead: Variant = HareAhead.take("그림|"+ProjectSettings.localize_path(path)+("|n" if normals else "|"))
	var got: Array = ahead if ahead else read(path,normals)
	if not got[0]:
		return null
	if got[1]!="":
		used[got[1]] = true
	if got[2] and gather:
		missing[got[1]] = got[0]
	var picture := keep(key,got[0])
	picture.set_meta("file",path)
	return picture

## [그림, 미리 압축한 것의 이름, 압축한 것이 없었는지]. 여러 코어에서 함께 부르므로 모음(static)은 건드리지 않는다.
static func read(path: String,normals: bool) -> Array:
	var store := "" if normals else FileAccess.get_md5(path)
	var image := unpack(store)
	if image:
		return [image,store,false]
	image = Image.load_from_file(path)
	if not image:
		return [null,store,false]
	image.generate_mipmaps(normals)
	return [pressed(image,true) if normals else image,store,not normals]

static func gen(key: String,channel: String) -> ImageTexture:
	return file(ProjectSettings.globalize_path("res://assets/textures/gen/%s_%s.png" % [key,channel]),channel!="Color")

static func known(key: String) -> ImageTexture:
	var held: WeakRef = shelf.get(key)
	return held.get_ref() if held else null

static func keep(key: String,image: Image) -> ImageTexture:
	var picture := ImageTexture.create_from_image(image)
	shelf[key] = weakref(picture)
	return picture

## 코드에서 손본 그림을 압축한 것. 작은 단계까지 만든 뒤에 부른다.
static func pressed(image: Image,normals := false) -> Image:
	if plain or not fits(image):
		return image
	if normals:
		image.compress_from_channels(Image.COMPRESS_S3TC,Image.USED_CHANNELS_RG)
		return image
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(image.get_data())
	var store := context.finish().hex_encode()
	var ready := stored(store)
	if not ready and gather:
		missing[store] = image
	return ready if ready else image

# 압축은 네 칸씩 묶으므로 크기가 맞지 않는 그림은 그대로 쓴다.
static func fits(image: Image) -> bool:
	return image.has_mipmaps() and not image.is_compressed() and image.get_width()%4==0 and image.get_height()%4==0

static func stored(store: String) -> Image:
	if plain or store=="":
		return null
	used[store] = true
	return unpack(store)

static func unpack(store: String) -> Image:
	if plain or store=="":
		return null
	var raw := FileAccess.get_file_as_bytes(STORE+store) if FileAccess.file_exists(STORE+store) else PackedByteArray()
	if raw.size()<16 or raw.slice(0,4).get_string_from_ascii()!="PC70":
		return null
	var size := raw.decode_u32(12)
	var data := raw.slice(16).decompress(size,FileAccess.COMPRESSION_ZSTD)
	if data.size()!=size:
		return null
	return Image.create_from_data(raw.decode_u32(4),raw.decode_u32(8),true,Image.FORMAT_BPTC_RGBA,data)

static func store_away(store: String,image: Image) -> bool:
	var small := image.duplicate() as Image
	if not fits(small) or small.compress_from_channels(Image.COMPRESS_BPTC,Image.USED_CHANNELS_RGBA)!=OK:
		return false
	var data := small.get_data()
	var head := PackedByteArray()
	head.resize(16)
	head.encode_u32(4,small.get_width())
	head.encode_u32(8,small.get_height())
	head.encode_u32(12,data.size())
	for i in 4:
		head[i] = "PC70".unicode_at(i)
	head.append_array(data.compress(FileAccess.COMPRESSION_ZSTD))
	var out := FileAccess.open(STORE+store,FileAccess.WRITE)
	return out!=null and out.store_buffer(head)
