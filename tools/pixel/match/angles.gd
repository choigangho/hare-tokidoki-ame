extends SceneTree
## godot --headless --path game --script /…/angles.gd -- 재생.json 관절.jsonl
## 원본에서 보이지 않는 방향까지 실제로 관측했다는 뜻이 아니다. 나기가 재생한 뼈의 상태다.
const Reel = preload("res://pixel/move/Reel.gd")
const Nagi = preload("res://pixel/move/Nagi.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not FileAccess.file_exists(args[0]) or not args[1].ends_with(".jsonl"):
		push_error("재생 JSON과 출력 JSONL 경로가 필요합니다.")
		quit(1)
		return
	var tape: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if not output:
		push_error("관절 자료를 저장할 수 없습니다.")
		quit(1)
		return
	var stage := Node3D.new()
	root.add_child(stage)
	var actor := Nagi.new()
	actor.game = stage
	stage.add_child(actor)
	actor.puppet.hold(0.0)
	var sk: Skeleton3D = actor.puppet.skeleton
	var dt := 1.0 / float(tape.fps)
	for i in tape.n.size():
		var joints := {}
		if not tape.n[i].is_empty():
			Reel.pose_actor(actor, tape, i, 0, dt)
			for b in sk.get_bone_count():
				var world := sk.global_transform * sk.get_bone_global_pose(b)
				var rest := sk.get_bone_rest(b).basis.get_rotation_quaternion()
				var local := rest.inverse() * sk.get_bone_pose_rotation(b)
				var q := world.basis.orthonormalized().get_rotation_quaternion()
				var p := world.origin
				joints[sk.get_bone_name(b)] = [p.x, p.y, p.z, q.x, q.y, q.z, q.w, local.x, local.y, local.z, local.w]
		var frame: int = tape.source[i] if tape.has("source") else i
		output.store_line(JSON.stringify({"frame":frame, "cut":i in tape.cuts, "bones":joints}))
	output.close()
	stage.free()
	var puppet = load("res://pixel/move/Puppet.gd")
	if is_instance_valid(puppet.source): puppet.source.free()
	quit()
