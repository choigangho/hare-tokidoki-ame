class_name HareRoam extends HareStream
## 마을을 한 번 켜 둔 채 자리를 옮겨 다니며 찍을 때 쓰는 불러오기(Shots.gd --stay). 게임에서는 쓰지 않는다.
## 자리마다 둘레의 모형만 올리고 나머지는 디스크에 내려놓는다. 남기는 기준은 Shots.gd 의 thin 과 같아 따로 켜서 찍은 것과 견줄 수 있다.
## 걷지 않으므로 여유를 두지 않고, 한 자리를 그리는 동안 다음 자리의 모형을 뒤에서 읽어 둔다.
var reach := 45.
var big := .5
var at := Vector2.ZERO
# 스스로 움직이거나 모양을 바꾸는 것은 떼지 않고 숨기기만 한다. [물체, 상자, 원래 보였는지]
var shown: Array = []

## 상자에서 at 까지 남은 거리. 0보다 작으면 이 자리에 둔다.
func beyond(box: AABB,from: Vector2) -> float:
	var flat := Vector2(maxf(0.,maxf(box.position.x-from.x,from.x-box.end.x)),maxf(0.,maxf(box.position.z-from.y,from.y-box.end.z)))
	return flat.length()-reach-box.size.length()*big

func gap(piece: Piece,_from: Vector3) -> float:
	return room(piece,at)

func room(piece: Piece,from: Vector2) -> float:
	var least := INF
	for one: Array in piece.singles+piece.groups:
		least = minf(least,beyond(one[2],from))
	return least

func collect(town: Node3D) -> void:
	var found := {}
	var solid := {}
	var afloat := town.get_node_or_null("Afloat")
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		var group: MultiMesh = node.multimesh if node is MultiMeshInstance3D else null
		var mesh: Mesh = node.mesh if node is MeshInstance3D else group.mesh if group else null
		if not mesh or node.layers&HareCover.SCREEN or node.get_parent() is Camera3D:
			continue
		var box := node.global_transform*node.get_aabb()
		if not mesh is ArrayMesh or (mesh as ArrayMesh).get_blend_shape_count()>0 or node.get_script() or moves(node,town) or afloat and node in afloat.sources:
			shown.append([node,box,node.visible])
			solid[mesh] = true
			continue
		if not found.has(mesh):
			found[mesh] = Piece.new()
		if group:
			found[mesh].groups.append([node,group,box])
		else:
			found[mesh].singles.append([node,[],box])
	let_go(found)
	for mesh: ArrayMesh in found:
		var piece: Piece = found[mesh]
		var users := {}
		for one: Array in piece.groups:
			users[one[1]] = true
		piece.kept = solid.has(mesh) or weigh(mesh)<SMALL or mesh.get_reference_count()>EXTRA+piece.singles.size()+users.size()
		piece.mesh = mesh
		pieces.append(piece)

# 첫 화면 전에 장면에서 떼면 그 물건의 셰이더를 준비하지 않는다.
func fold(town: Node3D,camera: Camera3D) -> void:
	super.fold(town,camera)
	curtain.queue_free()
	hide_far(Vector2.INF)

func hide_far(from: Vector2) -> void:
	for one: Array in shown:
		if is_instance_valid(one[0]):
			one[0].visible = one[2] and from.is_finite() and beyond(one[1],from)<0.

## 두 지도가 끝난 뒤에 부른다. 모두 디스크에 적고 비운다.
func open() -> void:
	at = Vector2(1e6,1e6)
	for piece in pieces:
		piece.near = INF
	if not store():
		push_error("[roam] 모형을 디스크에 적지 못함")
		return
	reader.start(read)
	settled = true
	print("[roam] 모형 %d개 %d MB 를 내려놓음" % [pieces.size(),total>>20])
	opened.emit()

## 이 자리에 있을 것만 장면에 둔다. 돌려준 값은 [올린 수, 내린 수]
func stand(from: Vector2) -> Array[int]:
	at = from
	var moved: Array[int] = [0,0]
	# 먼저 비우고 나서 올려야 두 자리 몫이 한꺼번에 램에 있지 않다.
	for piece in pieces:
		if piece.state!=1 and room(piece,from)>=0.:
			if piece.state==2:
				continue
			put_down(piece)
			moved[1] += 1
	for piece in pieces:
		if piece.state==1 and room(piece,from)<0.:
			ask(piece)
			moved[0] += 1
	wait()
	for piece in pieces:
		if piece.state==0:
			if room(piece,from)>=0.:
				# 미리 읽었지만 쓰지 않게 된 것
				put_down(piece)
			else:
				place(piece)
	hide_far(from)
	return moved

## 다음 자리에서 새로 쓸 모형을 뒤에서 읽어 둔다. 올리는 것은 stand 가 한다.
func ahead(from: Vector2) -> void:
	for piece in pieces:
		if piece.state==1 and not piece.kept and room(piece,from)<0.:
			ask(piece)

# 같은 모형을 쓰는 물건도 저마다 가까운 것만 보인다.
func place(piece: Piece) -> void:
	for one: Array in piece.singles+piece.groups:
		if is_instance_valid(one[0]):
			one[0].layers = one[0].get_meta("layers",one[0].layers)
			if beyond(one[2],at)>=0.:
				one[0].set_meta("layers",one[0].layers)
				one[0].layers = 0

func _process(_delta: float) -> void:
	pass

func leave() -> void:
	queue_free()
