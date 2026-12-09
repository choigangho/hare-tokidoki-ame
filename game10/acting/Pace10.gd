class_name Pace10 extends Node
## 발 디딤 신호 + 걸음 맞추기 — AsaPace 옮김.
## 2036 전: 시오리가 3 m 안에 있으면 걸음이 그녀 쪽(걷기×0.88)으로 묶임.
## 2036: 같은 길(pace_paths.json)에 6초 넘게 떨어졌다 들어서면 처음 한 번 4초 묶고 3초에 풂.

signal step(who: Node3D, pos: Vector3, surface: String, speed: float)

static var shared: Pace10

const NEAR_R := 3.0
const ROAD_R := 2.5
const HER_RATIO := 0.88

var era := 2026
var roads: Array = []        # [{id, pts: PackedVector3Array}]
var roads_loaded := false
var echoed := {}
var echo_t := -1.0
var echo_hold := 4.0
var echo_fade := 3.0
var w := 0.0
var off_t := 1e3
var on_road := ""
var prev_road := ""
var scan_t := 0.0
var last_bob := 0.0
var last_cos := {}           # Figure10 → float


func _init() -> void:
	shared = self
	process_physics_priority = 20      # 플레이어 움직인 뒤


func set_era(e: int) -> void:
	era = e
	echoed.clear()
	echo_t = -1.0
	w = 0.0
	off_t = 1e3
	on_road = ""
	prev_road = ""
	scan_t = 0.0
	if era >= 2036:
		_load_roads()


func echo(hold := 4.0, fade := 3.0) -> void:
	echo_hold = hold
	echo_fade = fade
	echo_t = 0.0


func _load_roads() -> void:
	if roads_loaded:
		return
	roads_loaded = true
	var o = U.json(U.DATA + "story/pace_paths.json")
	if not (o is Dictionary):
		push_warning("[asa] pace_paths.json 없음 — 2036 걸음 맞추기 꺼짐")
		return
	for r in o.get("roads", []):
		var pts := PackedVector3Array()
		for p in r.get("pts", []):
			if p is Array and p.size() >= 3:
				pts.append(U.p(p))
		if pts.size() >= 2:
			roads.append({"id": str(r.get("id", "")), "pts": pts})
	print("[asa] 같은 길 %d 구간" % roads.size())


func _fire(who: Node3D, at: Vector3, speed: float) -> void:
	if step.get_connections().is_empty():
		return
	var space := who.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at - Vector3.UP * 1.2)
	if who is CollisionObject3D:
		q.exclude = [who.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var surf := ""
	var c = hit.get("collider")
	if c is Object and c.has_meta("surface"):
		surf = str(c.get_meta("surface"))
	step.emit(who, hit["position"], surf, speed)


func _physics_process(dt: float) -> void:
	var p := Player10.shared
	if p == null or not is_instance_valid(p):
		return
	var feet := p.global_position
	# 플레이어: 카메라 흔들림 바닥(sin(bob) 최저점)마다
	var sp := Vector2(p.velocity.x, p.velocity.z).length()
	var ph0 := 1.5 * PI
	var was := floori((last_bob - ph0) / TAU)
	var now := floori((p.bob - ph0) / TAU)
	if now != was and sp > 0.3 and p.is_on_floor():
		_fire(p, feet, sp)
	last_bob = p.bob
	# 인형: 다리 흔들기 끝(cos(phase) 부호 바뀜) + 시오리가 옆에 있나
	var shiori_near := false
	for n in get_tree().get_nodes_in_group("figures"):
		var f := n as Figure10
		if f == null:
			continue
		if not f.is_visible_in_tree():
			last_cos.erase(f)
			continue
		var cs := cos(f.phase)
		if last_cos.has(f) and (float(last_cos[f]) < 0.0) != (cs < 0.0) and f.cur_speed > 0.3:
			_fire(f, f.global_position, f.cur_speed)
		last_cos[f] = cs
		if f.id == "shiori" and U.dist2d(f.global_position, feet) < NEAR_R and absf(f.global_position.y - feet.y) < 2.5:
			shiori_near = true
	# 걸음 맞추기
	var want := 0.0
	var rate := 1.0
	if era < 2036:
		want = 1.0 if shiori_near else 0.0
		rate = 1.0 if shiori_near else 0.67
	else:
		scan_t -= dt
		if scan_t <= 0.0:
			scan_t = 0.5
			on_road = ""
			for r in roads:
				var pts: PackedVector3Array = r["pts"]
				for i in pts.size() - 1:
					var c := Geometry3D.get_closest_point_to_segment(feet, pts[i], pts[i + 1])
					if U.dist2d(c, feet) < ROAD_R and absf(c.y - feet.y) < 3.0:
						on_road = r["id"]
						break
				if on_road != "":
					break
		var enter := on_road != "" and prev_road == ""
		if enter and off_t >= 6.0 and echo_t < 0.0 and not echoed.has(on_road):
			echoed[on_road] = true
			echo()
			print("[asa] 같은 길 %s" % on_road)
		off_t = off_t + dt if on_road == "" else 0.0
		prev_road = on_road
		if echo_t >= 0.0:
			echo_t += dt
			want = 1.0 if echo_t < echo_hold else clampf(1.0 - (echo_t - echo_hold) / echo_fade, 0.0, 1.0)
			rate = 1.0 if echo_t < echo_hold else 10.0
			if echo_t > echo_hold + echo_fade:
				echo_t = -1.0
	w = move_toward(w, want, dt * rate)
	var her := p.walk_speed * HER_RATIO
	p.pace_cap = lerpf(p.run_speed, her, smoothstep(0.0, 1.0, w)) if w > 0.01 else 0.0
