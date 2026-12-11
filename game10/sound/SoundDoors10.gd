class_name SoundDoors10 extends SoundPart10
## 문(그룹 "doors" 의 Door10 을 지켜봄): 열림·닫힘·끼임 소리. 문 종류(metal·slide·wood)는 태그 낱말로. 표 doors 구역.

var prev := {}                # 문 → 지난 amount
var scan_t := 0.0
var cfg := {}


func setup() -> void:
	cfg = SoundTable10.sec("doors")


func _kind(d: Node) -> String:
	var t := String(d.get("tag")).to_lower()
	for rule: Array in cfg.get("kinds", []):
		for k: String in rule[1]:
			if k in t:
				return String(rule[0])
	return String(cfg.get("default_kind", "wood"))


func tick(_dt: float) -> void:
	scan_t -= _dt
	if scan_t > 0.0:
		return
	scan_t = SoundTable10.f(cfg, "scan_sec", 0.05)
	var pl := Player10.shared
	if pl == null:
		return
	var rng := SoundTable10.f(cfg, "range", 25.0)
	var o_from := SoundTable10.f(cfg, "open_from", 0.01)
	var c_below := SoundTable10.f(cfg, "close_below", 0.04)
	for d: Node in get_tree().get_nodes_in_group("doors"):
		var n3 := d as Node3D
		if n3 == null or n3.global_position.distance_to(pl.global_position) > rng:
			continue
		var a := float(d.get("amount"))
		var was := float(prev.get(d, a))
		prev[d] = a
		var at: Vector3 = d.call("center") if d.has_method("center") else n3.global_position
		var kind := _kind(d)
		if was <= o_from and a > o_from:
			snd.play_db(kind + "_open", SoundTable10.f(cfg, "open_db"), at)
		elif was > c_below and a <= c_below:
			snd.play_db(kind + "_close", SoundTable10.f(cfg, "close_db"), at)
		if bool(d.get("jammed")) and float(d.get("jam_t")) > SoundTable10.f(cfg, "stuck_after", 0.3) and not d.has_meta("snd_jam"):
			d.set_meta("snd_jam", true)
			snd.play_db("door_stuck", SoundTable10.f(cfg, "stuck_db"), at)
