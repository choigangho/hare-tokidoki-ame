class_name TrashBag
extends Usable
## 묶은 쓰레기 봉투: E 로 들고(손에 듦), 쓰레기통 앞에서 E 로 버림. 아무것도 안 보고 E 를 누르면 발 앞에 내려놓음.

var _mesh: Node3D


func _ready() -> void:
	super()
	reach = 1.6
	_mesh = Node3D.new()
	add_child(_mesh)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.92, 0.9, 0.92)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.35
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.42
	body.mesh = sm
	body.material_override = m
	body.position = Vector3(0, 0.2, 0)
	body.scale = Vector3(1.0, 1.0, 0.85)
	_mesh.add_child(body)
	var knot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.05
	cm.height = 0.1
	knot.mesh = cm
	knot.material_override = m
	knot.position = Vector3(0, 0.44, 0)
	_mesh.add_child(knot)


func focus_pos() -> Vector3:
	return global_position + Vector3.UP * 0.25


func label() -> String:
	return "쓰레기 봉투 들기"


func use() -> void:
	if Usable.held != null: return
	var pl: Node3D = Game.player
	if pl == null: return
	var cam: Node3D = pl.get_node("Head/Camera3D")
	Usable.held = self
	Sfx.play(self, "bag_pick", -6.0)
	remove_from_group("usable")
	reparent(cam, false)
	position = Vector3(0.28, -0.62, -0.55)
	rotation = Vector3.ZERO


## 손에서 내려놓기(바닥 높이는 아래로 쏜 선으로 찾음)
func drop() -> void:
	var pl: Node3D = Game.player
	var root := pl.get_parent()
	var fw := -pl.global_basis.z
	var p := pl.global_position + fw * 0.6
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 2.0)
	q.exclude = [pl.get_rid()]
	var hit := pl.get_world_3d().direct_space_state.intersect_ray(q)
	if hit: p = hit.position
	reparent(root, false)
	global_position = p
	rotation = Vector3.ZERO
	add_to_group("usable")
	Usable.held = null
	Sfx.play(self, "bag_drop", -6.0)


## 쓰레기통에 넣음: 통 입구로 날아 들어가며 사라짐
func throw_into(target: Vector3) -> void:
	var root := Game.player.get_parent()
	var gp := global_position
	reparent(root, false)
	global_position = gp
	Usable.held = null
	var tw := create_tween()
	tw.tween_property(self, "global_position", target + Vector3.UP * 0.25, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "global_position", target - Vector3.UP * 0.2, 0.2)
	tw.tween_callback(func(): Sfx.play(self, "bag_drop", -5.0, 0.08, target))
	tw.tween_callback(queue_free)
