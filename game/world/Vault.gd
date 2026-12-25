class_name HareVault
## 만드는 데 오래 걸리는 모형을 파일로 두었다가 다음에 켤 때 그대로 읽는다.
## 파일 이름은 만드는 코드와 넣는 값의 지문이다. 코드나 값이 바뀌면 이름이 달라져 그 모형만 다시 만든다.
## 쓰는 법은 docs/DEV.md. 파일은 game/generated/meshes 에 두고 저장소에는 올리지 않는다.
const FOLDER := "res://generated/meshes/"
## 저장하는 꼴이 바뀌면 올린다.
const FORM := 1
# 늘 새로 만들어 견줄 때는 --no-vault 로 끈다.
static var off := "--no-vault" in OS.get_cmdline_user_args()
static var used := {}
static var made := 0

## code 는 모형을 만드는 코드, given 은 모양을 정하는 값 모두다. given 에 노드나 함수는 넣지 못한다.
## 값에 담지 못한 것이 있으면 저장한 옛 모양이 나오므로, 빠뜨리지 않는 것이 이 도구의 전부다.
static func mesh(code: Array,given: Variant,make: Callable) -> ArrayMesh:
	var name := ticket(code,given)
	if name=="":
		return make.call()
	var kept: Variant = fetch(name)
	if kept!=null:
		var shape := ArrayMesh.new()
		shape.set("_surfaces",kept)
		return shape
	var fresh: ArrayMesh = make.call()
	keep(name,plain(fresh))
	return fresh

## 모형이 아닌 계산 결과(점, 숫자, 사전)를 같은 식으로 남긴다.
static func value(code: Array,given: Variant,make: Callable) -> Variant:
	var name := ticket(code,given)
	if name=="":
		return make.call()
	var kept: Variant = fetch(name)
	if kept==null:
		kept = make.call()
		keep(name,kept)
	return kept

static func ticket(code: Array,given: Variant) -> String:
	if off:
		return ""
	var marks := [FORM,Engine.get_version_info().hash]
	for script: Script in code:
		while script:
			# 내보낸 게임에는 코드 글이 없어 바뀐 것을 알 수 없다.
			if script.source_code=="":
				return ""
			marks.append(script.source_code.md5_text())
			script = script.get_base_script()
	marks.append(given)
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	sum.update(var_to_bytes(marks))
	return sum.finish().hex_encode()

# 재질은 부르는 쪽이 다시 입힌다. 꼭짓점은 엔진이 담아 둔 바이트 그대로라 한 점도 달라지지 않는다.
static func plain(shape: ArrayMesh) -> Array:
	var out := []
	for surface: Dictionary in shape.get("_surfaces"):
		surface = surface.duplicate()
		surface.erase("material")
		out.append(surface)
	return out

static func fetch(name: String) -> Variant:
	var file := FileAccess.open_compressed(FOLDER+name,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not file:
		return null
	var kept: Variant = file.get_var()
	# 쓰다 끊긴 파일은 버리고 다시 만든다.
	if file.get_error()!=OK or not kept is Dictionary or not kept.has("it"):
		return null
	used[name] = true
	return kept.it

static func keep(name: String,what: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	# 두 게임이 함께 켜져도 반쯤 쓴 파일을 읽지 않게 다 쓴 뒤에 이름을 바꾼다.
	var half := "%s.%s-%d" % [FOLDER,name,OS.get_process_id()]
	var file := FileAccess.open_compressed(half,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if not file:
		return
	file.store_var({"it":what})
	file.close()
	DirAccess.rename_absolute(half,FOLDER+name)
	used[name] = true
	made += 1

## 이번에 쓴 이름을 적어 둔다. tools/world/shelf.py 가 이것을 보고 나눠 쓸 묶음을 만들고 안 쓰는 것을 지운다.
static func close() -> void:
	if off or used.is_empty():
		return
	var names := used.keys()
	names.sort()
	var file := FileAccess.open(FOLDER+"used.txt",FileAccess.WRITE)
	if file:
		file.store_string("\n".join(names))
	print("[vault] 저장해 둔 모형 %d개를 쓰고 %d개를 새로 만듦" % [used.size()-made,made])
