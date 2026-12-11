class_name SoundRooms10 extends SoundPart10
## 방 울림: interiors_out.json 방을 바닥·쓰임으로 나눠, 들어가면 SFX·Voice 울림과 Ambient 저역 통과를 바꿈. 값은 표 rooms 구역.

var rooms: Array = []         # [{rect:Rect2(설계 m), z0, z1, kind, name}]
var cfg := {}
var room_t := 0.0
var wet := 0.0
var size := 0.0


func setup() -> void:
	cfg = SoundTable10.sec("rooms")
	var ij = U.json(U.DATA + "interiors_out.json")
	if not ij is Dictionary:
		return
	var zb := SoundTable10.f(cfg, "room_z_below", 0.3)
	var za := SoundTable10.f(cfg, "room_z_above", 3.0)
	for r: Dictionary in ij.get("rooms", []):
		var rc: Array = r.get("rect", [])
		if rc.size() < 4:
			continue
		var fl := String(r.get("floor", ""))
		var bld := String(r.get("bld", ""))
		var nm := String(r.get("name", ""))
		var kind := "wood"
		if bld == "underground" or "防空壕" in nm: kind = "bunker"
		elif "tatami" in fl: kind = "tatami"
		elif "school" in fl: kind = "school"
		elif "tile" in fl or "terrazzo" in fl or "浴" in nm: kind = "tile"
		elif "conc" in fl or "dark" in fl: kind = "conc"
		var x0 := minf(float(rc[0]), float(rc[2]))
		var y0 := minf(float(rc[1]), float(rc[3]))
		var z := float(r.get("z", 0.0))
		rooms.append({"rect": Rect2(x0, y0, absf(float(rc[2]) - float(rc[0])), absf(float(rc[3]) - float(rc[1]))),
			"z0": z - zb, "z1": z + za, "kind": kind, "name": nm})
	snd.count_rooms = rooms.size()


## 지금 서 있는 방(설계 m: Godot (x, z, −y) 거꾸로). 겹치면 바닥이 가장 높은(=발 바로 밑) 방.
func room_at(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, -p.z)
	var best := {}
	for r: Dictionary in rooms:
		if p.y >= float(r["z0"]) and p.y <= float(r["z1"]) and (r["rect"] as Rect2).has_point(q):
			if best.is_empty() or float(r["z0"]) > float(best["z0"]):
				best = r
	return best


func tick(dt: float) -> void:
	var pl := Player10.shared
	room_t -= dt
	if room_t <= 0.0 and pl:
		room_t = SoundTable10.f(cfg, "check_sec", 0.25)
		var r := room_at(pl.global_position)
		snd.room_cur = String(r.get("kind", "outdoor"))
		snd.room_name = String(r.get("name", ""))
	var kinds: Dictionary = cfg.get("kinds", {})
	var k: Dictionary = kinds.get(snd.room_cur, kinds.get("outdoor", {}))
	var follow := SoundTable10.f(cfg, "follow", 2.5)
	snd.room_in = U.interp(snd.room_in, 0.0 if snd.room_cur == "outdoor" else 1.0, dt, follow)
	wet = U.interp(wet, SoundTable10.f(k, "wet"), dt, follow)
	size = U.interp(size, SoundTable10.f(k, "size"), dt, follow)
	for b: StringName in [SoundTable10.bus("sfx"), SoundTable10.bus("voice")]:
		var bi := AudioServer.get_bus_index(b)
		if bi < 0 or AudioServer.get_bus_effect_count(bi) < 1:
			continue
		var rv := AudioServer.get_bus_effect(bi, 0) as AudioEffectReverb
		if rv:
			rv.wet = wet
			rv.room_size = maxf(SoundTable10.f(cfg, "min_room_size", 0.05), size)
			rv.damping = SoundTable10.f(k, "damp", 0.5)
	var ai := AudioServer.get_bus_index(SoundTable10.bus("ambient"))
	if ai >= 0 and AudioServer.get_bus_effect_count(ai) >= 1:
		var lp := AudioServer.get_bus_effect(ai, 0) as AudioEffectLowPassFilter
		if lp:
			lp.cutoff_hz = lerpf(SoundTable10.f(cfg, "lowpass_out_hz", 20000.0), SoundTable10.f(cfg, "lowpass_in_hz", 1400.0), snd.room_in)
