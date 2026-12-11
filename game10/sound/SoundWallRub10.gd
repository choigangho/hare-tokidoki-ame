class_name SoundWallRub10 extends SoundPart10
## 벽 쓸림: 어깨 높이에서 좌우로 짧은 선 2개. 벽이 가깝고 걷고 있으면 wall_rub 고리를 그 자리에서. 표 wall_rub 구역.

var rub: AudioStreamPlayer3D
var vol := 0.0
var t := 0.0
var hit := false
var at := Vector3.ZERO
var cfg := {}


func setup() -> void:
	cfg = SoundTable10.sec("wall_rub")


func tick(dt: float) -> void:
	var pl := Player10.shared
	if pl == null:
		return
	if rub == null:
		var st := SoundLib10.pick(String(cfg.get("event", "wall_rub")))
		if st == null:
			return
		SoundLib10.make_loop(st)
		rub = AudioStreamPlayer3D.new()
		rub.stream = st
		rub.bus = SoundTable10.bus("sfx")
		rub.unit_size = SoundTable10.f(cfg, "unit_size", 2.0)
		rub.volume_db = -80.0
		add_child(rub)
	t -= dt
	if t <= 0.0:
		t = SoundTable10.f(cfg, "check_sec", 0.08)
		hit = false
		var b := pl.global_transform.basis
		var o := pl.global_position + Vector3.UP * SoundTable10.f(cfg, "probe_height", 1.3)
		for side: float in [-1.0, 1.0]:
			var q := PhysicsRayQueryParameters3D.create(o, o + b.x * side * (Player10.RADIUS + SoundTable10.f(cfg, "probe_extra", 0.07)))
			q.exclude = [pl.get_rid()]
			var h := snd.get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				hit = true
				at = h["position"]
				break
	var sp := Vector2(pl.velocity.x, pl.velocity.z).length()
	var to := smoothstep(SoundTable10.f(cfg, "speed_lo", 0.3), SoundTable10.f(cfg, "speed_hi", 1.6), sp) * SoundTable10.f(cfg, "max_gain", 0.7) if hit else 0.0
	vol = U.approach(vol, to, dt, SoundTable10.f(cfg, "follow", 4.0))
	if hit:
		rub.global_position = at
	rub.volume_db = linear_to_db(maxf(0.0001, vol))
	rub.pitch_scale = lerpf(SoundTable10.f(cfg, "pitch_lo", 0.9), SoundTable10.f(cfg, "pitch_hi", 1.1), clampf(sp / SoundTable10.f(cfg, "pitch_speed", 2.5), 0.0, 1.0))
	if vol > 0.002 and not rub.playing:
		rub.play(randf() * SoundTable10.f(cfg, "start_jitter_sec", 1.5))
	elif vol <= 0.002 and rub.playing:
		rub.stop()
