class_name SoundHands10 extends SoundPart10
## 손동작 소리(Hands10 을 지켜봄, 손 코드는 안 고침). 표 hands.acts = 동작 → [[초, 소리, dB]…], hands.poses = [이전, 새, 소리, dB].
## 초는 Hands10.ACTS 키 시간(손이 닿는 순간)에 맞춤. 손은 귀 바로 앞이라 2D 로.

var cfg := {}
var act := ""
var t := 0.0
var fired := 0
var pose := "none"


func setup() -> void:
	cfg = SoundTable10.sec("hands")


func tick(dt: float) -> void:
	var pl := Player10.shared
	if pl == null or pl.hands == null:
		return
	var h := pl.hands
	var acts: Dictionary = cfg.get("acts", {})
	if h.act_name != act:
		act = h.act_name
		t = 0.0
		fired = 0
	if act != "" and acts.has(act):
		t += dt
		var cues: Array = acts[act]
		while fired < cues.size() and t >= float(cues[fired][0]):
			var c: Array = cues[fired]
			snd.play_db(String(c[1]), float(c[2]))
			fired += 1
	if h.cur != pose:
		var was := pose
		pose = h.cur
		if "umbrella" in was and "umbrella" in pose:
			return                # 우산 ↔ 어깨 걸침은 접지 않음
		for c: Array in cfg.get("poses", []):
			if (c[0] == "*" or c[0] == was) and (c[1] == "*" or c[1] == pose):
				snd.play_db(String(c[2]), float(c[3]))
