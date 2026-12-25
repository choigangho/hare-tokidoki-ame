class_name HareFar extends Node3D
## 멀리 보이는 구역의 집과 담을 가벼운 모형 하나로 대신한다. --far 로 켠다. tools/far/bake.py 가 미리 만들어 둔 네모만 바뀐다.
## 다가가면 SWAP.y 에서 SWAP.x 사이에서 점점이 사라진다. 자세한 물건은 그 뒤에 다 가려진 거리에서만 빠지므로 비는 순간이 없다.
## 자세한 물건의 그리는 거리를 줄여 두면 HareStream(--stream)이 알아서 램에서 내려놓는다.
const FOLDER := "res://generated/far/"
# 네모 하나의 폭(m)
const CELL := 40.
const SWAP := Vector2(60.,70.)
const PAINT := preload("res://shaders/FarModel.gdshader")
# [물건, 원래 그리는 거리]
var cut: Array = []

static func wanted() -> bool:
	return "--far" in OS.get_cmdline_user_args() and DirAccess.dir_exists_absolute(FOLDER)

## 모형으로 대신할 물건을 네모마다 고른다. 찍을 때와 게임에서 같은 것을 고른다.
## 잎, 전선, 비치는 것, 스스로 움직이는 것은 그대로 두고, 먼 데서는 어차피 안 그리는 작은 것은 넣지 않는다.
static func gather(town: Node,cells: Array[Vector2i]) -> Dictionary:
	var out := {}
	for cell in cells:
		out[cell] = []
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		var mesh := shape_of(node)
		if not mesh or node.get_script() or not node.is_visible_in_tree():
			continue
		if node.visibility_range_end>0. and node.visibility_range_end<SWAP.y or node.visibility_range_begin>SWAP.y+10.:
			continue
		var box := node.global_transform*node.get_aabb()
		var middle := box.get_center()
		var cell := Vector2i(floori(middle.x/CELL),floori(middle.z/CELL))
		if out.has(cell) and maxf(box.size.x,box.size.z)<=CELL and box.size.length()>=.25 and solid(node,mesh) and not HareFar.moves(node,town):
			out[cell].append(node)
	return out

static func shape_of(node: GeometryInstance3D) -> Mesh:
	if node is MeshInstance3D:
		return node.mesh
	return node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else null

static func moves(node: Node,town: Node) -> bool:
	var at := node.get_parent()
	while at and at!=town:
		if at.is_processing() or at.is_physics_processing():
			return true
		at = at.get_parent()
	return false

static func solid(node: GeometryInstance3D,mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		var paint: Material = node.material_override
		if not paint:
			paint = (node as MeshInstance3D).get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i)
		if paint is BaseMaterial3D and paint.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
		if paint is ShaderMaterial and paint.shader:
			if paint.shader.resource_path.get_file().begins_with("Grove"):
				return false
			for word: String in ["Breeze","discard","ALPHA","blend_"]:
				if paint.shader.code.contains(word):
					return false
	return true

func build(town: Node3D,finish: HareFinish) -> void:
	name = "Far"
	var models := {}
	var cells: Array[Vector2i] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension()=="res":
			var parts := file.get_basename().split("_")
			var cell := Vector2i(int(parts[0]),int(parts[1]))
			cells.append(cell)
			models[cell] = load(FOLDER+file)
	var found := gather(town,cells)
	for cell in cells:
		var model: ArrayMesh = models[cell]
		var paint: ShaderMaterial = model.surface_get_material(0)
		paint.set_shader_parameter("swap",SWAP)
		finish.coat(paint)
		var node := MeshInstance3D.new()
		node.name = "Cell_%d_%d" % [cell.x,cell.y]
		node.mesh = model
		# 그리는 거리는 상자 가운데에서 잰다. 가장 가까운 모서리가 나타날 거리부터 그린다.
		node.visibility_range_begin = maxf(SWAP.x-model.get_aabb().size.length()*.5,.01)
		add_child(node)
		for piece: GeometryInstance3D in found[cell]:
			var end := SWAP.y+(piece.global_transform*piece.get_aabb()).size.length()*.5
			if piece.visibility_range_end<=0. or piece.visibility_range_end>end:
				cut.append([piece,piece.visibility_range_end])
				piece.visibility_range_end = end
	print("[far] 네모 %d개, 물건 %d개를 먼 데서 가벼운 모형으로 대신함" % [cells.size(),cut.size()])

func leave() -> void:
	for one: Array in cut:
		if is_instance_valid(one[0]):
			one[0].visibility_range_end = one[1]
	queue_free()
