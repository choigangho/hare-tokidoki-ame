class_name SoundLib10 extends RefCounted
## 소리 이름 → 파일. <이름>.ogg|wav 또는 <이름>_0, _1 …(변형). 처음 찾은 폴더 것만. 같은 것 두 번 연속 안 나게.

static var cache := {}        # 이름 → Array[AudioStream] (없으면 빈 배열)
static var last := {}         # 이름 → 지난번 고른 번호


static func waves(n: String) -> Array:
	if cache.has(n):
		return cache[n]
	var a: Array[AudioStream] = []
	for dir: String in SoundTable10.fx_dirs():
		for ext: String in [".ogg", ".wav"]:
			if ResourceLoader.exists(dir + n + ext):
				a.append(load(dir + n + ext))
		for i in 12:
			var got := false
			for ext: String in [".ogg", ".wav"]:
				if ResourceLoader.exists(dir + "%s_%d%s" % [n, i, ext]):
					a.append(load(dir + "%s_%d%s" % [n, i, ext]))
					got = true
			if not got:
				break
		if not a.is_empty():
			break
	cache[n] = a
	return a


static func pick(n: String) -> AudioStream:
	var a := waves(n)
	if a.is_empty():
		return null
	var i := randi() % a.size()
	if a.size() > 1 and i == int(last.get(n, -1)):
		i = (i + 1) % a.size()
	last[n] = i
	return a[i]


## wav 이면 처음~끝 고리로
static func make_loop(st: AudioStream) -> void:
	if st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
