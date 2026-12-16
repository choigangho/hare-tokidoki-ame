extends Node
## Story director: exploration (interactables, reach goals), placement, waits.
## Chapter scripts are plain async functions that call into this node.

signal explore_ended(id: String)

var _exploring := false
var _until := {}
var _handlers := {}
var _reach: Array = []
var _target: Interactable = null
var _handling := false

func player() -> Node3D:
	return Game.player

# ------------------------------------------------------------------ anchors
func anchor(name: String) -> Anchor:
	for a in get_tree().get_nodes_in_group("anchor"):
		if a.anchor_name == name:
			return a
	push_error("anchor not found: " + name)
	return null

## pos("bus_stop") or pos(["bus_stop", dx, dz]) — offset in the anchor's local x/z.
func pos(where) -> Vector3:
	if where is Vector3:
		return where
	if where is String:
		return anchor(where).global_position
	var a := anchor(where[0])
	return a.global_transform * Vector3(where[1], 0, where[2])

func place(where, face = null) -> void:
	var p := pos(where)
	var y = NAN
	if face != null:
		var t := pos(face)
		y = atan2(-(t.x - p.x), -(t.z - p.z))
	elif where is String or where is Array:
		var a := anchor(where if where is String else where[0])
		y = a.global_rotation.y
	player().place(p, y)

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func hold() -> void:
	player().enabled = false

func free_walk() -> void:
	player().enabled = true
	player().look_enabled = true

# ------------------------------------------------------------------ exploration
## targets: {id: Callable or String}. until: ids that end exploration. reach: [{where, r, id}].
func explore(targets := {}, until := [], reach := [], objective = null) -> String:
	if objective != null:
		UI.objective(objective)
	_handlers = targets
	_until = {}
	for u in until:
		_until[u] = true
	_reach = []
	for r in reach:
		_reach.append({"p": pos(r.where), "r": r.get("r", 2.0), "id": r.get("id", "reach")})
	_exploring = true
	free_walk()
	var id: String = await explore_ended
	return id

func reach(where, r := 2.0, objective = null, targets := {}) -> void:
	await explore(targets, [], [{"where": where, "r": r, "id": "reach"}], objective)

func _end(id: String) -> void:
	_exploring = false
	_handlers = {}
	_until = {}
	_reach = []
	_target = null
	UI.prompt("")
	explore_ended.emit(id)

func _process(_dt: float) -> void:
	if not _exploring or _handling or UI.is_busy() or player() == null:
		if _target:
			_target = null; UI.prompt("")
		return
	var p := player().global_position
	for r in _reach:
		if Vector2(p.x - r.p.x, p.z - r.p.z).length() < r.r and abs(p.y - r.p.y) < 2.5:
			_end(r.id)
			return
	var cam: Camera3D = player().cam
	var eye := cam.global_position
	var fw := -cam.global_transform.basis.z
	var best: Interactable = null
	var best_score := INF
	for it in get_tree().get_nodes_in_group("interactable"):
		if not (it.id in _until or it.id in _handlers) or not it.active_in(Game.era()):
			continue
		var d: Vector3 = it.global_position - eye
		var hd := Vector2(d.x, d.z).length()
		if hd > it.radius + 1.3 or abs(d.y) > 2.6:
			continue
		var ang := fw.angle_to(d)
		if ang > (1.0 if hd < 1.1 else 0.75):
			continue
		if not _visible(eye, it.global_position):
			continue
		var score := ang + hd * 0.08
		if score < best_score:
			best_score = score; best = it
	if best != _target:
		_target = best
		UI.prompt("[E] " + best.label if best else "")

func _visible(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player().get_rid()]
	var hit := player().get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.position.distance_to(to) < 0.45

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interact") and _exploring and _target and not _handling and not UI.is_busy():
		var id := _target.id
		if id in _until:
			_end(id)
			return
		var h = _handlers.get(id)
		_handling = true
		UI.prompt("")
		if h is String:
			await UI.narr(h)
		elif h is Callable:
			await h.call()
		_handling = false
		_target = null
