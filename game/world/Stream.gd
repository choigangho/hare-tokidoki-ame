class_name HareStream extends Node
## 멀어서 어차피 그리지 않는 물건의 모형을 디스크로 내려놓고, 다가가면 보이기 전에 다시 불러온다.
## 물건마다 정해 둔 그리는 거리(visibility_range_end)에 여유를 더한 곳에서만 바꾸므로 화면에 나오던 것은 빠지지 않는다.
## 발 디딜 곳과 부딪힘은 Walk.gd 의 지도가 맡아, 모형을 내려놓아도 늘 그대로다.
## --stream 으로 켠다. --stream-area x,z,반지름 을 주면 그 둘레에 있는 물건만 맡는다.

# 그리는 거리보다 이만큼 앞에서 불러오고, 이만큼 뒤에서 내려놓는다(m). 틈을 두어 한자리를 오가도 되풀이하지 않는다.
const AHEAD := 30.
const BEHIND := 45.
# 이보다 작은 모형은 디스크에 적지 않고 장면에서만 떼어 둔다(바이트).
const SMALL := 8000
# 셀 때 이 코드가 잠깐 쥐고 있는 몫
const EXTRA := 3
# 한 프레임에 살피는 모형 수와 그래픽카드로 올리는 데 쓰는 시간(마이크로초)
const SCAN := 600
const SPEND := 1500
# 한 프레임에 이보다 멀리 옮기면 걸은 것이 아니라 자리를 건너뛴 것이다(m).
const LEAP := 12.
# 켤 때 한 프레임에 장면에 돌려놓는 모형 수. 셰이더 준비가 한꺼번에 몰리지 않게 나눈다.
const BATCH := 150
# 새로 준비한 셰이더 없이 이만큼 그리면 다 된 것으로 본다. 아무리 길어도 이 시간(밀리초)만 기다린다.
const QUIET := 20
const LONGEST := 20000
const FOLDER := "user://stream"

class Piece:
	var size := 0
	var offset := 0
	# 0 올라와 있음, 1 내려놓음, 2 읽는 중
	var state := 0
	var paints: Array[Material] = []
	var shadow: ArrayMesh
	# 마감(Finish.gd)을 벗길 때 되돌릴 재질 [면, 재질]
	var bare: Array = []
	# 이 모형을 이름으로 찾아 나눠 쓰는 모음 [모음, 이름]
	var names: Array = []
	var bounds := AABB()
	var near := 0.
	# [물체, 겉에 덧입힌 재질들]
	var singles: Array = []
	# [물체, 여러 개를 놓은 묶음]
	var groups: Array = []
	# 놓은 자리까지 내려놓는 묶음(엔진이 자리 하나에 200바이트쯤 쥔다) [묶음, 놓은 수, 그리는 수]
	var plots: Array = []
	# 디스크에 적기 전까지 쥐고 있는 원본. kept 면 적지 않고 계속 쥔다.
	var mesh: ArrayMesh
	var kept := false
	# 물체마다 가운데와 그리는 거리
	var spots := PackedVector4Array()

signal opened
var settled := false
var curtain := CanvasLayer.new()
var pieces: Array[Piece] = []
var eye: Camera3D
var look: HareLook
var finish: HareFinish
var path := ""
var next := 0
var was := Vector3.INF
var held := 0
var plotted := 0
var total := 0
# 지금까지 불러온 수와, 늦어서 이미 보일 거리에 든 뒤에야 불러온 수
var loads := 0
var late := 0

var reader := Thread.new()
var bell := Semaphore.new()
var lock := Mutex.new()
var asked: Array[Piece] = []
var ready_made: Array = []
var over := false

static func wanted() -> bool:
	return "--stream" in OS.get_cmdline_user_args()

## 마을을 다 세우고 재질을 입힌 뒤, 첫 화면을 그리기 전에 부른다. 맡을 물건을 장면에서 떼어 두어
## 첫 화면에서 온 마을의 셰이더를 한꺼번에 준비하지 않게 한다.
## 지붕 지도와 하늘빛 지도(Cover.gd, SkyMap.gd)는 이미 자기 세계에 본을 세워 두어 떼어도 그대로 찍힌다.
func fold(town: Node3D,camera: Camera3D) -> void:
	eye = camera
	look = town.get("fresh_look")
	if look:
		finish = look.finish
		look.air.survey()
	collect(town)
	for piece in pieces:
		detach(piece)
	set_process(false)
	var sheet := ColorRect.new()
	sheet.color = Color("15181a")
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.layer = 90
	curtain.add_child(sheet)
	add_child(curtain)

## 두 지도가 끝나면 부른다. 먼 것은 디스크에 적어 내려놓고, 가까운 것부터 조금씩 장면에 돌려놓는다.
func open() -> void:
	var began := Time.get_ticks_msec()
	was = eye.global_position
	for piece in pieces:
		piece.near = gap(piece,was)
	if not store():
		for piece in pieces:
			if piece.mesh:
				attach(piece,piece.mesh)
				piece.mesh = null
		pieces.clear()
		curtain.queue_free()
		settled = true
		opened.emit()
		return
	reader.start(read)
	print("[stream] 모형 %d개 %d MB(놓은 자리 %d곳) 가운데 %d개 %d MB 내려놓음, %.1f초" % [pieces.size(),total>>20,plotted,pieces.filter(func(piece: Piece) -> bool: return piece.state==1).size(),(total-held)>>20,(Time.get_ticks_msec()-began)*.001])
	var line := pieces.filter(func(piece: Piece) -> bool: return piece.state==0)
	line.sort_custom(func(a: Piece,b: Piece) -> bool: return a.near<b.near)
	while line:
		for piece: Piece in line.slice(0,BATCH):
			attach(piece,piece.mesh)
			if not piece.kept:
				piece.mesh = null
		line = line.slice(BATCH)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	set_process(true)
	await prepare()
	if not is_inside_tree():
		return
	curtain.queue_free()
	settled = true
	opened.emit()

## 셰이더 준비가 잦아들 때까지 가림막 뒤에서 그려 둔다. 걷기 시작한 뒤에 멈칫하지 않게 한다.
func prepare() -> void:
	var began := Time.get_ticks_msec()
	var before := -1
	var quiet := 0
	while quiet<QUIET and Time.get_ticks_msec()-began<LONGEST:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var made := compiled()
		quiet = quiet+1 if made==before else 0
		before = made
	# 물건을 떼어 둔 동안 찍힌 반사 상자(Look.gd)를 다 돌아온 모습으로 새로 찍는다.
	if look:
		while look.waited>=0 and is_inside_tree():
			await get_tree().process_frame
		look.stale = true
		await get_tree().process_frame
		while is_inside_tree() and is_instance_valid(look) and (look.stale or look.waited>=0) and Time.get_ticks_msec()-began<LONGEST*2:
			await get_tree().process_frame
		if not is_inside_tree():
			return
	print("[stream] 셰이더 %d개 준비, %.1f초" % [before,(Time.get_ticks_msec()-began)*.001])

static func compiled() -> int:
	var made := 0
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		made += RenderingServer.get_rendering_info(kind)
	return made

func collect(town: Node3D) -> void:
	var area := PackedFloat64Array()
	var args := OS.get_cmdline_user_args()
	var i := args.find("--stream-area")
	if i>=0 and i+1<args.size():
		area = args[i+1].split_floats(",")
	var found := {}
	var stay := {}
	# 물에 비친 모습이 같은 모형을 빌려 쓴다(Afloat.gd).
	var afloat := town.get_node_or_null("Afloat")
	var floating: Array = afloat.sources if afloat else []
	var shared := 0
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		var group: MultiMesh = node.multimesh if node is MultiMeshInstance3D else null
		var mesh := (node.mesh if node is MeshInstance3D else group.mesh if group else null) as ArrayMesh
		if not mesh or stay.has(mesh):
			continue
		if node in floating:
			stay[mesh] = true
			found.erase(mesh)
			continue
		var box := node.global_transform*node.get_aabb()
		var middle := box.get_center()
		if node.visibility_range_end<=0. or node.layers&HareCover.SCREEN or node.get_script() or moves(node,town) or mesh.get_blend_shape_count()>0 \
				or not middle.is_finite() or area.size()==3 and Vector2(middle.x-area[0],middle.z-area[1]).length()>area[2]:
			stay[mesh] = true
			found.erase(mesh)
			continue
		if not found.has(mesh):
			found[mesh] = Piece.new()
		var piece: Piece = found[mesh]
		piece.spots.append(Vector4(middle.x,middle.y,middle.z,node.visibility_range_end+node.visibility_range_end_margin))
		if group:
			piece.groups.append([node,group])
		else:
			piece.singles.append([node,[]])
	let_go(found)
	for mesh: ArrayMesh in found:
		var piece: Piece = found[mesh]
		# 다른 곳에서도 쥐고 있는 모형은 놓아도 램이 비지 않고, 쥔 쪽이 고쳐 쓸 수도 있다.
		var users := {}
		for one: Array in piece.groups:
			users[one[1]] = true
		if weigh(mesh)<SMALL:
			piece.kept = true
		elif mesh.get_reference_count()>EXTRA+piece.singles.size()+users.size():
			shared += weigh(mesh)
			piece.kept = true
		piece.mesh = mesh
		pieces.append(piece)
	if shared:
		print("[stream] 다른 곳에서도 쥐고 있어 램에 남긴 모형 ",shared>>20," MB")

# 마감은 되돌릴 때 쓰려고 모형을 쥐고 있다. 그대로 두면 내려놓아도 램이 비지 않아 재질만 받아 둔다.
func let_go(found: Dictionary) -> void:
	if finish:
		finish.restore = finish.restore.filter(func(item: Array) -> bool:
			if not (item[0] is ArrayMesh and found.has(item[0])):
				return true
			(found[item[0]] as Piece).bare.append([item[1],item[2]])
			return false)
	# 소품과 꽃의 모음도 켜는 동안에만 쓴다. 그 뒤에 또 찾으면 새로 만든다.
	for shelf: Dictionary in [HareStreetProps.meshes,HareFlowers.made]:
		for key: Variant in shelf.keys():
			if shelf[key] is ArrayMesh and found.has(shelf[key]):
				(found[shelf[key]] as Piece).names.append([shelf,key])
				shelf.erase(key)

func give_back(piece: Piece) -> void:
	var mesh: Mesh = piece.groups[0][1].mesh if piece.groups else piece.singles[0][0].mesh if is_instance_valid(piece.singles[0][0]) else null
	if not mesh:
		return
	for one: Array in piece.names:
		one[0][one[1]] = mesh
	if finish:
		for item: Array in piece.bare:
			finish.restore.append([mesh,item[0],item[1]])

## 배나 열차처럼 움직이는 것에 딸린 물건은 자리가 바뀌므로 맡지 않는다.
static func moves(node: Node,town: Node) -> bool:
	var at := node.get_parent()
	while at and at!=town:
		if at.is_processing() or at.is_physics_processing():
			return true
		at = at.get_parent()
	return false

func store() -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# 지난번에 갑자기 꺼져 남은 파일을 치운다. 다른 창이 열어 둔 것은 윈도우에서는 지워지지 않고, 맥과 리눅스에서는 지워도 계속 읽힌다.
	for old in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(old))
	path = FOLDER.path_join("%d.bin" % OS.get_process_id())
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file:
		push_warning("[stream] 모형을 적어 둘 파일을 만들지 못해 모두 올려 둡니다.")
		return false
	for piece in pieces:
		var spread := plots_of(piece)
		if piece.kept and spread.is_empty():
			continue
		var layers: Array = []
		if not piece.kept:
			var mesh := piece.mesh
			layers = mesh.get("_surfaces")
			for layer: Dictionary in layers:
				piece.paints.append(layer.get("material"))
				layer.erase("material")
			piece.shadow = mesh.shadow_mesh
			piece.bounds = mesh.custom_aabb
		var raw := var_to_bytes([layers,spread])
		piece.offset = file.get_position()
		piece.size = raw.size()
		if not file.store_buffer(raw):
			push_warning("[stream] 디스크가 모자라 모형을 모두 올려 둡니다.")
			return false
		total += piece.size
	file.close()
	for piece in pieces:
		if piece.near>AHEAD:
			drop(piece)
		else:
			held += piece.size
	return true

# 묶음이 놓은 자리들. 다른 코드도 쥐고 있는 묶음(켜지는 전구 등)은 언제 고쳐 쓸지 몰라 그대로 둔다.
func plots_of(piece: Piece) -> Array:
	var spread := []
	var seen := {}
	for one: Array in piece.groups:
		seen[one[1]] = seen.get(one[1],0)+1
	for group: MultiMesh in seen:
		var places := group.buffer
		# 창 없이 켜면 엔진이 자리를 담아 두지 않는다.
		if places and group.get_reference_count()<=EXTRA+seen[group]:
			piece.plots.append([group,group.instance_count,group.visible_instance_count])
			spread.append(places)
			plotted += group.instance_count
	return spread

static func weigh(mesh: ArrayMesh) -> int:
	var bytes := 0
	for i in mesh.get_surface_count():
		bytes += mesh.surface_get_array_len(i)*20+mesh.surface_get_array_index_len(i)*2
	return bytes

## 그리는 거리의 끝에서 얼마나 떨어져 있는지. 0보다 작으면 보일 수 있다.
func gap(piece: Piece,from: Vector3) -> float:
	var least := INF
	for spot in piece.spots:
		least = minf(least,from.distance_to(Vector3(spot.x,spot.y,spot.z))-spot.w)
	return least

func detach(piece: Piece) -> void:
	for one: Array in piece.singles:
		var node: MeshInstance3D = one[0]
		var coats: Array[Material] = []
		for i in node.get_surface_override_material_count():
			coats.append(node.get_surface_override_material(i))
		one[1] = coats
		node.mesh = null
	for one: Array in piece.groups:
		one[0].multimesh = null

func attach(piece: Piece,mesh: ArrayMesh) -> void:
	for one: Array in piece.singles:
		if not is_instance_valid(one[0]):
			continue
		var node: MeshInstance3D = one[0]
		node.mesh = mesh
		for i in one[1].size():
			if one[1][i]:
				node.set_surface_override_material(i,one[1][i])
	for one: Array in piece.groups:
		one[1].mesh = mesh
		if is_instance_valid(one[0]):
			one[0].multimesh = one[1]

func put_down(piece: Piece) -> void:
	detach(piece)
	drop(piece)
	held -= piece.size

func drop(piece: Piece) -> void:
	piece.state = 1
	for plot: Array in piece.plots:
		plot[0].visible_instance_count = -1
		plot[0].instance_count = 0
	if piece.kept:
		return
	piece.mesh = null
	for one: Array in piece.groups:
		one[1].mesh = null

func pick_up(piece: Piece,blob: Array) -> void:
	var mesh := piece.mesh
	if not piece.kept:
		mesh = ArrayMesh.new()
		var raw: Array = blob[0]
		for i in raw.size():
			if piece.paints[i]:
				raw[i].material = piece.paints[i]
		mesh.set("_surfaces",raw)
		mesh.custom_aabb = piece.bounds
		mesh.shadow_mesh = piece.shadow
	# 자리를 넣을 때 엔진이 모형의 크기를 보므로 모형부터 건다.
	for one: Array in piece.groups:
		one[1].mesh = mesh
	for i in piece.plots.size():
		var plot: Array = piece.plots[i]
		plot[0].instance_count = plot[1]
		plot[0].buffer = blob[1][i]
		plot[0].visible_instance_count = plot[2]
	attach(piece,mesh)
	piece.state = 0
	held += piece.size
	loads += 1
	if gap(piece,eye.global_position)<0.:
		late += 1

func ask(piece: Piece,hurry := false) -> void:
	piece.state = 2
	lock.lock()
	if piece.size==0:
		ready_made.append([piece,[]])
		lock.unlock()
		return
	if hurry:
		asked.push_front(piece)
	else:
		asked.append(piece)
	lock.unlock()
	bell.post()

func read() -> void:
	var file := FileAccess.open(path,FileAccess.READ)
	while true:
		bell.wait()
		if over:
			return
		lock.lock()
		var piece: Piece = asked.pop_front() if asked else null
		lock.unlock()
		if not piece:
			continue
		file.seek(piece.offset)
		var raw: Array = bytes_to_var(file.get_buffer(piece.size))
		lock.lock()
		ready_made.append([piece,raw])
		lock.unlock()

func take() -> Array:
	lock.lock()
	var one: Array = ready_made.pop_front() if ready_made else []
	lock.unlock()
	return one

func _process(_delta: float) -> void:
	if not eye or pieces.is_empty():
		return
	var here := eye.global_position
	if here.distance_to(was)>LEAP:
		arrive()
	was = here
	for i in mini(SCAN,pieces.size()):
		next = (next+1)%pieces.size()
		var piece := pieces[next]
		if piece.state==2:
			continue
		var far := gap(piece,here)
		if piece.state==0 and far>BEHIND:
			put_down(piece)
		elif piece.state==1 and far<AHEAD:
			ask(piece,far<AHEAD*.5)
	var began := Time.get_ticks_usec()
	while Time.get_ticks_usec()-began<SPEND:
		var one := take()
		if one.is_empty():
			break
		pick_up(one[0],one[1])

## 지금 자리에서 보일 수 있는 것을 모두 불러올 때까지 기다린다. 자리를 건너뛰었을 때와 촬영 전에 쓴다.
func arrive() -> void:
	was = eye.global_position
	for piece in pieces:
		if piece.state==1 and gap(piece,was)<AHEAD:
			ask(piece)
	wait()

func wait() -> void:
	var walked := late
	while pieces.any(func(piece: Piece) -> bool: return piece.state==2):
		var one := take()
		if one.is_empty():
			OS.delay_usec(200)
		else:
			pick_up(one[0],one[1])
	# 건너뛴 자리에서 급히 부른 것은 늦은 것으로 세지 않는다.
	late = walked

## 모두 되돌려 놓고 그만둔다.
func leave() -> void:
	if not settled:
		for piece in pieces:
			if piece.mesh and piece.state==0:
				attach(piece,piece.mesh)
	for piece in pieces:
		if piece.state==1:
			ask(piece)
	wait()
	for piece in pieces:
		give_back(piece)
	queue_free()

func _exit_tree() -> void:
	if reader.is_started():
		over = true
		bell.post()
		reader.wait_to_finish()
	if path!="":
		DirAccess.remove_absolute(path)
