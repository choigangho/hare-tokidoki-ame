class_name Usable
extends Node3D
## 손으로 쓰는 물건(문·스위치·수도꼭지). Player 가 바라보는 가까운 하나를 골라 [E] 로 씀.
## Town9 가 hero_<ver>.json 의 "use" 목록으로 만듦. 위치·방향은 모두 세계 좌표.

@export var id := ""
@export var reach := 1.8
var state := false

static var _mats := {}
static var held: Usable = null   # 지금 손에 든 것(쓰레기 봉투 등)


func _ready() -> void:
	add_to_group("usable")


func focus_pos() -> Vector3:
	return global_position


func label() -> String:
	return "쓰기"


func use() -> void:
	set_state(not state)


func set_state(v: bool, _instant := false) -> void:
	state = v


## t(가로 방향)·위·면 바깥쪽으로 기저를 세움(오른손 좌표가 되게 Z 는 계산).
static func frame(t: Vector3) -> Basis:
	var x := Vector3(t.x, 0.0, t.z).normalized()
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


static func mat(k: String, col := Color(1, 1, 1)) -> Material:
	var key := k + col.to_html()
	if _mats.has(key): return _mats[key]
	var m: Material = StyleC.mat(k)
	if col != Color(1, 1, 1) and m is BaseMaterial3D:
		m = m.duplicate()
		var bm := m as BaseMaterial3D
		bm.albedo_color = Color(bm.albedo_color.r * col.r, bm.albedo_color.g * col.g, bm.albedo_color.b * col.b, bm.albedo_color.a)
	_mats[key] = m
	return m


static func add_box(parent: Node3D, k: String, pos: Vector3, size: Vector3, col := Color(1, 1, 1)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat(k, col)
	parent.add_child(mi)
	return mi


static func add_body(parent: Node3D, pos: Vector3, size: Vector3) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	b.add_child(cs)
	parent.add_child(b)
	return b
