class_name SoundBunker10 extends SoundPart10
## 방공호: 형광등·손전등·물방울. 장면에서 Sound10 의 light_switch·light_off·light_flicker·torch 로 부름. 표 lights·bunker 구역.
## light_switch(자리, 켜짐?) — 켜짐이면 점등관 깜빡 → 웅 소리 고리, 아니면 깜빡이다 죽음. 방공호 안에선 가끔 물방울(멀리서).

var lit := false
var at := Vector3.ZERO
var flick_t := 12.0
var drip_t := 6.0
var lc := {}
var bc := {}


func setup() -> void:
	lc = SoundTable10.sec("lights")
	bc = SoundTable10.sec("bunker")
	flick_t = SoundTable10.f(lc, "flicker_first_sec", 12.0)
	drip_t = SoundTable10.f(bc, "drip_first_sec", 6.0)


func light_switch(pos: Vector3, works := true) -> void:
	snd.play_db("fluo_switch", SoundTable10.f(lc, "fluo_switch_db"), pos)
	at = pos + Vector3.UP * SoundTable10.f(lc, "light_height", 0.4)
	if works:
		snd.play_db("fluo_start", SoundTable10.f(lc, "fluo_start_db"), at)
		lit = true
		snd.set_bed(String(lc.get("hum_bed", "fluo_hum")), SoundTable10.f(lc, "hum_vol"), SoundTable10.f(lc, "hum_in_sec", 2.5))
	else:
		snd.play_db("fluo_fail", SoundTable10.f(lc, "fluo_fail_db"), at)


func light_off(pos: Vector3) -> void:
	snd.play_db("fluo_switch", SoundTable10.f(lc, "fluo_switch_db"), pos)
	if lit:
		snd.play_db("fluo_off", SoundTable10.f(lc, "fluo_off_db"), at)
	lit = false
	snd.set_bed(String(lc.get("hum_bed", "fluo_hum")), 0.0, SoundTable10.f(lc, "hum_out_sec", 0.15))


func light_flicker(pos = null) -> void:
	snd.play_db("fluo_flicker", SoundTable10.f(lc, "fluo_flicker_db"), pos if pos is Vector3 else at)


func torch(on := true, dead := false) -> void:
	var db := SoundTable10.f(lc, "torch_click_db" if on else "torch_off_db")   # 헛딸깍(dead)도 같은 크기
	snd.play_db("torch_dead" if dead else "torch_click", db)


func tick(dt: float) -> void:
	if lit:
		flick_t -= dt
		if flick_t <= 0.0:
			var r: Array = lc.get("flicker_sec", [10.0, 30.0])
			flick_t = randf_range(float(r[0]), float(r[1]))
			if randf() < SoundTable10.f(lc, "flicker_chance", 0.4):
				light_flicker()
	if snd.room_cur != "bunker":
		return
	drip_t -= dt
	if drip_t <= 0.0:
		var r2: Array = bc.get("drip_sec", [4.0, 11.0])
		drip_t = randf_range(float(r2[0]), float(r2[1]))
		var pl := Player10.shared
		if pl:
			var a := randf() * TAU
			var rad := SoundTable10.f(bc, "drip_radius", 3.0)
			snd.play_db(String(bc.get("drip_event", "drip")), SoundTable10.rand_db(bc.get("drip_db", [-12.0, -6.0])),
				pl.global_position + Vector3(cos(a) * rad, SoundTable10.f(bc, "drip_height", 1.8), sin(a) * rad))
