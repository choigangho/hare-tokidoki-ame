extends Node
## 배우의 자식으로 붙인 뒤 start(alley.get_node("BendSteps"), 초, 하행, 네발)를 호출한다.
## 배우의 앞은 -Z다. 주민처럼 +Z를 보는 모델은 배우 아래에서 Y축으로 반 바퀴 돌린다.
## 예시: var walker := preload("res://world/actors/StairWalker.gd").new()
##       actor.add_child(walker)
##       walker.start(alley.get_node("BendSteps"), 6.0)
## 시작 시 첫 단 중심으로 이동하며 마지막 단에서 arrived를 한 번 보낸다.
## pause와 resume은 현재 자세를 유지한다. stop은 도착 신호 없이 중단하고 새 start를 기다린다.
## 메시 입력은 LN144처럼 높이마다 수평 사각형이 하나인 고정 계단에만 쓴다.
## 배우의 위치와 뼈를 직접 바꾸므로 별도의 보행 애니메이션·물리 이동과 동시에 쓰지 않는다.
## 접근로와 계단참 이후의 이동, 다른 배우와의 충돌·회피는 호출자가 처리한다.
const Route := preload("res://world/actors/StairRoute.gd")
const Motion := preload("res://world/actors/StairMotion.gd")

signal arrived

var route := PackedVector3Array()
var pose: Dictionary = {}
var progress := 0.0
var _treads: Array = []
var _seconds := 0.0
var _quadruped := false


# LN144의 단마다 한 높이에 있는 수평 삼각형 두 개를 모은다. 깎인 코와 챌판은 제외한다.
static func treads(flight: MeshInstance3D) -> Array[PackedVector3Array]:
	var result: Array[PackedVector3Array] = []
	if not is_instance_valid(flight) or not flight.is_inside_tree() or flight.mesh == null:
		return result
	var faces := flight.global_transform * flight.mesh.get_faces()
	var levels: Dictionary[float, PackedVector2Array] = {}
	for i in range(0, faces.size(), 3):
		var y := faces[i].y
		if y != faces[i+1].y or y != faces[i+2].y:
			continue
		if not levels.has(y):
			levels[y] = PackedVector2Array()
		for j in range(i, i+3):
			levels[y].append(Vector2(faces[j].x, faces[j].z))
	var heights := levels.keys()
	heights.sort()
	for y: float in heights:
		var hull := Geometry2D.convex_hull(levels[y])
		if hull.size() != 5:
			return []
		var top := PackedVector3Array()
		for i in 4:
			top.append(Vector3(hull[i].x, y, hull[i].y))
		result.append(top)
	return result


func _ready() -> void:
	set_physics_process(false)


## 입력 오류 시 진행 중인 경로와 자세는 그대로 둔다.
func start(flight: MeshInstance3D, seconds: float, descending := false, quadruped := false) -> bool:
	return start_treads(treads(flight), seconds, descending, quadruped)


## 분기하는 계단은 오를 길의 윗면만 아래에서 위 순서로 전달한다.
## 각 면은 월드 좌표로 둘레를 따라 놓은 PackedVector3Array다. 하행도 입력 순서는 같다.
func start_treads(ordered_treads: Array, seconds: float, descending := false, quadruped := false) -> bool:
	if not is_inside_tree() or not get_parent() is Node3D or not is_finite(seconds) or seconds <= 0.0:
		return false
	var path := Route.plan(ordered_treads)
	if path.size() < 2:
		return false
	if descending:
		path.reverse()
	_treads = ordered_treads.duplicate(true)
	route = path
	_seconds = seconds
	_quadruped = quadruped
	progress = 0.0
	pose = Motion.apply(get_parent(), route, progress, _quadruped, _treads)
	set_physics_process(true)
	return true


func pause() -> void:
	set_physics_process(false)


func resume() -> void:
	if not route.is_empty() and progress < 1.0:
		set_physics_process(true)


func stop() -> void:
	pause()
	route = PackedVector3Array()
	_treads = []
	pose = {}
	progress = 0.0


func _physics_process(delta: float) -> void:
	if route.is_empty() or not is_physics_processing():
		return
	progress += delta / _seconds
	if progress >= 1.0 - 1e-9:
		progress = 1.0
	pose = Motion.apply(get_parent(), route, progress, _quadruped, _treads)
	if progress >= 1.0:
		pause()
		arrived.emit()
