class_name HareAhead
## 지난번에 켤 때 읽은 그림과 소품을, 마을을 짓는 동안 남는 코어가 같은 차례로 미리 읽어 둔다.
## 차례가 달라지거나 목록에 없는 것은 쓰는 쪽이 전처럼 스스로 읽는다. 끌 때는 --no-ahead
const LIST := "user://ahead.txt"
# 읽어 두고 아직 쓰지 않은 것이 이만큼 쌓이면 쉰다. 한꺼번에 올려 램을 채우지 않게 한다.
const ROOM := 40
# 앞질러 읽지 못한 것 / 읽는 중 / 다 읽음 / 가져감
enum {WAITING,READING,READY,TAKEN}
static var crew: Array[Thread] = []
static var lock := Mutex.new()
static var names := PackedStringArray()
static var place := {}
static var states := PackedByteArray()
static var found := []
static var next := 0
static var piled := 0
static var over := false
static var asked := {}
static var helped := 0

static func start() -> void:
	if crew or HareVault.off or "--no-ahead" in OS.get_cmdline_user_args() or HarePictures.gather or not FileAccess.file_exists(LIST):
		return
	names = FileAccess.get_file_as_string(LIST).split("\n",false)
	states.resize(names.size())
	found.resize(names.size())
	for i in names.size():
		place[names[i]] = i
	for i in clampi(OS.get_processor_count()-2,1,6):
		var hand := Thread.new()
		hand.start(work)
		crew.append(hand)

static func work() -> void:
	while true:
		lock.lock()
		while next<names.size() and states[next]!=WAITING:
			next += 1
		if over or next>=names.size():
			lock.unlock()
			return
		if piled>=ROOM:
			lock.unlock()
			OS.delay_msec(2)
			continue
		var i := next
		next += 1
		piled += 1
		states[i] = READING
		lock.unlock()
		var parts := names[i].split("|")
		var what: Variant = HarePictures.read(ProjectSettings.globalize_path(parts[1]),parts[2]=="n") if parts[0]=="그림" else HareStreetProps.read(parts[1])
		lock.lock()
		found[i] = what
		states[i] = READY
		lock.unlock()

## 미리 읽어 둔 것. 없으면 null
static func take(name: String) -> Variant:
	asked[name] = true
	if not crew or not place.has(name):
		return null
	var i: int = place[name]
	while true:
		lock.lock()
		var state := states[i]
		if state==READING:
			lock.unlock()
			OS.delay_usec(100)
			continue
		states[i] = TAKEN
		var what: Variant = found[i]
		found[i] = null
		if state==READY:
			piled -= 1
			helped += 1
		lock.unlock()
		return what
	return null

## 마을을 다 지은 뒤 이번에 읽은 차례를 적어 둔다.
static func close() -> void:
	lock.lock()
	over = true
	lock.unlock()
	for hand in crew:
		hand.wait_to_finish()
	if crew:
		print("[ahead] 그림과 소품 %d개 가운데 %d개를 미리 읽음" % [asked.size(),helped])
	crew.clear()
	found.clear()
	place.clear()
	var text := "\n".join(asked.keys())
	if text!="" and not HareVault.off and DisplayServer.get_name()!="headless" and text!="\n".join(names):
		var file := FileAccess.open(LIST,FileAccess.WRITE)
		if file:
			file.store_string(text)
	names.clear()
	asked.clear()
