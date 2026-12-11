class_name SoundRain10 extends SoundPart10
## 빗소리 4겹: 세기·지붕 밑·우산·실내에 따라 섞음. 값은 표 rain 구역.

var loops := {}               # 이름 → AudioStreamPlayer
var cfg := {}
var cover := 0.0
var cover_s := 0.0
var cover_t := 0.0
var umb_a := 0.0


func setup() -> void:
	cfg = SoundTable10.sec("rain")
	for k: String in cfg.get("loops", []):
		var st := SoundLib10.pick(k)
		if st == null:
			continue
		if st is AudioStreamWAV:
			SoundLib10.make_loop(st)
		var pl := AudioStreamPlayer.new()
		pl.stream = st
		pl.volume_db = -80.0
		pl.bus = SoundTable10.bus("ambient")
		add_child(pl)
		pl.play()
		loops[k] = pl


func _set_vol(k: String, v: float) -> void:
	if loops.has(k):
		(loops[k] as AudioStreamPlayer).volume_db = linear_to_db(maxf(0.001, v))


func _g(k: String) -> float:
	return SoundTable10.f(cfg.get(k, {}), "gain", 1.0)


func tick(dt: float) -> void:
	var d := Director10.shared
	var rain := (0.0 if d.mute else d.rain) if d else 0.0
	var pl := Player10.shared
	# 머리 위 지붕·처마면 빗소리를 낮춤 — 몇 번에 한 번 위로 선 하나
	cover_t -= dt
	if cover_t <= 0.0 and pl:
		cover_t = SoundTable10.f(cfg, "cover_check_sec", 0.3)
		var p := pl.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.UP * SoundTable10.f(cfg, "cover_ray_up", 15.0))
		q.exclude = [pl.get_rid()]
		cover = 0.0 if snd.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1.0
	var umb := pl != null and pl.hands != null and pl.hands.target == "umbrella"
	umb_a = U.interp(umb_a, 1.0 if (umb and cover < 0.5) else 0.0, dt, SoundTable10.f(cfg, "umbrella_follow", 3.0))
	cover_s = U.interp(cover_s, cover, dt, SoundTable10.f(cfg, "cover_follow", 2.0))
	var out := lerpf(1.0, SoundTable10.f(cfg, "out_cover_min", 0.35), cover_s) * lerpf(1.0, SoundTable10.f(cfg, "out_room_min", 0.45), snd.room_in)
	var hv := smoothstep(SoundTable10.f(cfg, "heavy_from", 0.35), SoundTable10.f(cfg, "heavy_to", 0.9), rain)
	var lt: Dictionary = cfg.get("light", {})
	_set_vol("rain_light", minf(rain * SoundTable10.f(lt, "boost", 2.0), 1.0) * (1.0 - SoundTable10.f(lt, "heavy_cut", 0.6) * hv) * out * _g("light"))
	_set_vol("rain_heavy", hv * out * _g("heavy"))
	_set_vol("rain_roof", rain * cover_s * _g("roof"))
	_set_vol("rain_umbrella", rain * umb_a * _g("umbrella"))
