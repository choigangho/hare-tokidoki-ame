class_name Steam10
## 스팀 자리. GodotSteam(GDExtension, 싱글턴 "Steam")이 깔려 있을 때만 움직이고, 없으면 아무것도 안 함.
## 넣는 법(출시 준비 때): 에셋 라이브러리 "GodotSteam GDExtension 4.4+" → addons/godotsteam, 앱 ID 는 project.godot 의 steam/app_id.
## 업적 이름(스팀웍스에 같은 이름으로 등록): ACH 표.

const ACH := {
	"ACH_CHAPTER_1": "1장을 마침", "ACH_CHAPTER_2": "2장을 마침", "ACH_CHAPTER_3": "3장을 마침",
	"ACH_CHAPTER_4": "4장을 마침", "ACH_CHAPTER_5": "5장을 마침", "ACH_CHAPTER_6": "6장을 마침",
	"ACH_END": "끝까지", "ACH_NOTEBOOK": "노트의 사진을 모두 찍음",
}

static var on := false
static var steam: Object = null


static func init() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var app_id := int(ProjectSettings.get_setting("steam/app_id", 0))
	if app_id <= 0:
		print("[steam] app_id 없음 — 꺼 둠")
		return
	steam = Engine.get_singleton("Steam")
	var r = steam.call("steamInitEx", app_id, true)      # true = 콜백을 엔진이 매 프레임 돌림
	on = r is Dictionary and int(r.get("status", 1)) == 0
	print("[steam] 켜짐" if on else "[steam] 초기화 실패 %s" % str(r))


static func unlock(id: String) -> void:
	if not on or not ACH.has(id):
		return
	steam.call("setAchievement", id)
	steam.call("storeStats")


## 장 i 를 시작하면 i-1 장을 마친 것(장면표 0장은 머리말이라 셈에서 뺌)
static func on_chapter(i: int, total: int) -> void:
	if i >= 2 and i - 1 <= 6:
		unlock("ACH_CHAPTER_%d" % (i - 1))
	if i >= total:
		unlock("ACH_END")


## 클라우드 저장: 스팀이 있으면 원격 저장소에도 같은 이름으로 씀
static func cloud_write(name: String, data: PackedByteArray) -> void:
	if on:
		steam.call("fileWrite", name, data)


static func cloud_read(name: String) -> PackedByteArray:
	if not on or not bool(steam.call("fileExists", name)):
		return PackedByteArray()
	var r = steam.call("fileRead", name, int(steam.call("getFileSize", name)))
	return r.get("buf", PackedByteArray()) if r is Dictionary else PackedByteArray()
