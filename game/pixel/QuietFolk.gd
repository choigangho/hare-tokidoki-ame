extends RefCounted
# 걸어 다닐 때 한적한 자리에 나오는 사람의 그림. 한 사람 한 동작은 열여섯 방향을 다 담으면 그래픽 메모리를 100~280MB 먹는데,
# 화면에는 늘 한 방향만 나온다. 그림을 방향마다 잘라 램에 눌러 두고(몇 MB), 지금 보이는 방향 하나만 올린다. 점은 하나도 줄지 않는다.
# 새 방향이 풀릴 때까지는(한두 장) 앞 방향을 그대로 보여 주어 사람이 사라지는 순간이 없다.
var town: Control
var packs := {}      # 동작 → [너비, 높이, [방향마다 [그림, 면의 방향]]]
var cutting := {}      # 자르는 중인 동작 → 일의 번호
var fetching := {}      # 사람 → [일의 번호, 동작, 방향]
var parcel := {}
var lock := Mutex.new()

func build(town_in: Control) -> void: town = town_in

func leave(key: Variant,what: Variant) -> void:
	lock.lock()
	parcel[key] = what
	lock.unlock()

func collect(key: Variant) -> Variant:
	lock.lock()
	var what: Variant = parcel[key]
	parcel.erase(key)
	lock.unlock()
	return what

# first 는 지금 보이는 방향. 나머지를 누르기 전에 그것부터 내놓아 사람이 일찍 나온다
func cut(clip: String,rows: int,first: int) -> void:
	var art: Image = town.raw("p_"+clip)
	art.convert(Image.FORMAT_RGBA8)
	var lean: Image = town.raw("p_"+clip+".norm")
	if lean: lean.convert(Image.FORMAT_RG8)
	var w := art.get_width()
	var h := art.get_height()/rows
	var now_ := Rect2i(0,first*h,w,h)
	var face := art.get_region(now_)
	face.generate_mipmaps()
	leave("first "+clip,[face,lean.get_region(now_) if lean else null,first])
	var list := []
	for r in rows:
		var box := Rect2i(0,r*h,w,h)
		list.append([art.get_region(box).get_data().compress(FileAccess.COMPRESSION_ZSTD),lean.get_region(box).get_data().compress(FileAccess.COMPRESSION_ZSTD) if lean else PackedByteArray()])
	leave(clip,[w,h,list])

func open(who: int,pack: Array,row: int) -> void:
	var w: int = pack[0]
	var h: int = pack[1]
	var one: Array = pack[2][row]
	var art := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,(one[0] as PackedByteArray).decompress(w*h*4,FileAccess.COMPRESSION_ZSTD))
	art.generate_mipmaps()
	var lean: Image = null
	if one[1]: lean = Image.create_from_data(w,h,false,Image.FORMAT_RG8,(one[1] as PackedByteArray).decompress(w*h*2,FileAccess.COMPRESSION_ZSTD))
	leave(who,[art,lean])

func dress(node: MeshInstance3D,clip: String) -> void:
	var c: Array = town.people.clips[clip]
	var many: float = c[7] if c.size()>7 else 1.
	var ppm := float(town.people.ppm)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/dot.gdshader")
	for k: Array in [["sheet",Vector2(c[0],1)],["dots",Vector2(c[5],c[6])],["bumpy",1.],["fine",float(town.fine)],["ppm",float(town.sizes.get("p_"+clip,96.))],["reach",town.village.reach],["open_sky",3.5]]: mat.set_shader_parameter(k[0],k[1])
	var quad := QuadMesh.new()
	quad.size = Vector2(c[5],c[6])/ppm/many
	quad.center_offset = Vector3(c[3]+c[5]*.5-town.people.cell[0]*many*.5,(town.people.cell[1]-town.people.foot)*many-c[4]-c[6]*.5,0)/ppm/many
	if node.material_override: town.extra.erase(node.material_override)
	town.extra.append(mat)
	node.material_override = mat
	node.mesh = quad
	node.set_meta("worn",clip)
	node.remove_meta("art")

func show(node: MeshInstance3D,clip: String,row: int,got: Array) -> void:
	if node.get_meta("worn","")!=clip: dress(node,clip)
	if node.has_meta("art"):      # 같은 크기라 새로 만들지 않고 갈아 끼운다
		node.get_meta("art").update(got[0])
		if got[1]: node.get_meta("lean").update(got[1])
	else:
		for k: Array in [["art","art",got[0]],["lean","bump",got[1]]]:
			if not k[2]: continue
			var tex := ImageTexture.create_from_image(k[2])
			node.set_meta(k[0],tex)
			node.material_override.set_shader_parameter(k[1],tex)
	node.set_meta("row",row)

# 아직 그림이 없는 사람 가운데 가장 가까운 이
func nearest() -> Node3D:
	var best: Node3D = null
	for node: Node3D in town.cast:
		if not node.has_meta("quiet") or packs.has(node.get_meta("clip")) or cutting.has(node.get_meta("clip")): continue
		if not best or node.global_position.distance_squared_to(town.eye.position)<best.global_position.distance_squared_to(town.eye.position): best = node
	return best

# Street.gd 의 pose 와 같은 셈으로 방향과 칸을 고른다
func pose(node: MeshInstance3D,now: float) -> void:
	var clip: String = node.get_meta("clip")
	var c: Array = town.people.clips[clip]
	var to: Vector3 = town.eye.position-node.global_position
	var yaw := atan2(to.x,to.z)
	node.global_rotation = Vector3(0,yaw,0)
	var turned: float = (node.get_meta("heading")-yaw)/TAU*c[1]
	var row := posmod(roundi(turned),int(c[1]))
	# 두 방향의 가운데에 서면 그림이 오락가락하지 않게 조금 버틴다
	if node.get_meta("worn","")==clip and absf(wrapf(turned-float(node.get_meta("row")),-c[1]*.5,c[1]*.5))<.56: row = node.get_meta("row")
	var who := node.get_instance_id()
	if fetching.has(who):
		var job: Array = fetching[who]
		if WorkerThreadPool.is_task_completed(job[0]):
			WorkerThreadPool.wait_for_task_completion(job[0])
			fetching.erase(who)
			show(node,job[1],job[2],collect(who))
	elif not packs.has(clip):
		if cutting.has(clip):
			if WorkerThreadPool.is_task_completed(cutting[clip]):
				WorkerThreadPool.wait_for_task_completion(cutting[clip])
				cutting.erase(clip)
				packs[clip] = collect(clip)
			lock.lock()
			var early := parcel.has("first "+clip)
			lock.unlock()
			if early:
				var got: Array = collect("first "+clip)
				show(node,clip,got[2],got)
		elif cutting.size()<2 and nearest()==node:      # 자르는 동안만 그림 전체를 든다. 한꺼번에 많이 하면 램이 튄다
			cutting[clip] = WorkerThreadPool.add_task(cut.bind(clip,int(c[1]),row))
	elif node.get_meta("worn","")!=clip or node.get_meta("row")!=row:
		fetching[who] = [WorkerThreadPool.add_task(open.bind(who,packs[clip],row),true),clip,row]
	if not node.material_override: return
	var worn: Array = town.people.clips[node.get_meta("worn")]
	var since: float = node.get_meta("since")
	var t: float = since*worn[2] if since>=0. else now*worn[2]+node.get_meta("start")*worn[0]
	node.set_instance_shader_parameter("cell_at",Vector2(posmod(int(t),int(worn[0])),0))

func _notification(what: int) -> void:
	if what==NOTIFICATION_PREDELETE:
		for id: int in cutting.values()+fetching.values().map(func(j: Array) -> int: return j[0]): WorkerThreadPool.wait_for_task_completion(id)
