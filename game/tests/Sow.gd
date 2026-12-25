extends SceneTree
## 다 지어진 마을의 모양을 읽어 잡초, 마른 잎, 땅에 닿는 선의 자리를 뽑는다. 결과는 world/Sow.gd 가 놓는다.
## xvfb-run -a godot --path game --rendering-method gl_compatibility --rendering-driver opengl3 --script res://tests/Sow.gd -- --old-look --area E11 [--look] [--check]
## --look 은 쓰지 않고 어떤 물건에서 무엇을 찾았는지만 적는다. --check 는 적어 둔 자리가 지금 모양에 아직 붙어 있는지 본다.
## 구역마다 정하는 것(넓이, 씨앗 수, 피할 자리, 돌담 이름)은 assets/sow/areas.json 에 있다. 씨앗 수와 모양이 같으면 결과도 같다.
const HOME := "res://assets/sow/"
const SOLID := 1<<18
const GREEN := 1<<19
const CELL := .08
# 벽을 찾아보는 방향의 수
const TURNS := 16
var town: Node3D
var area: Dictionary
var box: Rect2
var space: PhysicsDirectSpaceState3D
var body := StaticBody3D.new()
var plants := StaticBody3D.new()
var owners: PackedStringArray = []
var stone: PackedByteArray = []
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var ask := PhysicsRayQueryParameters3D.new()
var tally := {}
var parts := []
var walk := PackedFloat32Array()

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback := "") -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

static func on_disk(file: String) -> String:
	return ProjectSettings.globalize_path(HOME+file)

func leave(code: int) -> void:
	# quit() 은 마을을 치우다 멈추는 일이 있다.
	if code:
		OS.kill(OS.get_process_id())
	print("[sow] 끝")
	OS.kill(OS.get_process_id())

func run() -> void:
	var began := Time.get_ticks_msec()
	var key := option("--area")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(on_disk("areas.json")))
	if not all.has(key):
		print("[sow] areas.json 에 없는 구역: ",key)
		leave(1)
		return
	area = all[key]
	var b: Array = area.box
	box = Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])
	rng.seed = int(area.seed)
	noise.seed = int(area.seed)
	noise.frequency = 1.
	for b2: StaticBody3D in [body,plants]:
		b2.collision_layer = SOLID if b2==body else GREEN
		root.add_child(b2)
	# 마을을 켜는 데 오래 걸리므로, 읽은 모양을 파일로 두고 규칙만 다시 돌릴 수 있다.
	var kept := option("--from")
	if kept!="":
		var data: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(kept))
		walk = data.walk
		for part: Array in data.parts:
			place_shape(part[0],part[1],part[2])
	else:
		HareSow.off = true
		town = load("res://world/Town.gd").new()
		root.add_child(town)
		root.disable_3d = true
		collect()
		read_walk()
		if option("--keep")!="":
			FileAccess.open(option("--keep"),FileAccess.WRITE).store_buffer(var_to_bytes({"walk":walk,"parts":parts}))
			print("[sow] 모양을 적어 둠 ",option("--keep"))
			leave(0)
			return
	await physics_frame
	await physics_frame
	space = body.get_world_3d().direct_space_state
	print("[sow] %s 모양 %d개를 읽음 %.0f초" % [key,owners.size(),(Time.get_ticks_msec()-began)*.001])
	if "--check" in OS.get_cmdline_user_args():
		check(key)
		leave(0)
		return
	var ground := read_ground()
	var feet := find_feet(ground)
	print("[sow] 길 높이의 선 %d" % feet.filter(func(f: Dictionary) -> bool: return not f.high).size())
	print("[sow] 닿는 선까지 %.0f초" % ((Time.get_ticks_msec()-began)*.001))
	var spots := {}
	sow_feet(feet,spots)
	sow_joints(feet,spots)
	sow_leaves(ground,spots)
	var runs := find_runs(feet)
	if "--look" in OS.get_cmdline_user_args():
		for text: String in tally:
			if tally[text]>40:
				print("[sow] ",text," ",tally[text])
	for kind: String in spots:
		print("[sow] %s %d" % [kind,spots[kind].size()/8])
	print("[sow] 물때 %d" % (runs.size()/6))
	print("[sow] 닿는 선 %d, 모두 %.0f초" % [feet.size(),(Time.get_ticks_msec()-began)*.001])
	if "--look" not in OS.get_cmdline_user_args():
		var line := PackedFloat32Array()
		for f: Dictionary in feet:
			if not f.high:
				line.append_array([f.at.x,f.at.y,f.at.z,f.out.x,f.out.y,f.damp,f.open])
		HareSow.write(key,{"feet":line,"runs":runs,"spots":spots},Vector3(box.get_center().x,snappedf(feet[0].at.y,1.),box.get_center().y))
	leave(0)

# ── 모양 모으기 ───────────────────────────────────────────────

# 잎과 꽃. 벽이나 바닥으로 치지 않고, 가까이에 새로 심지 않는다.
static func leafy(mat: Material) -> bool:
	if mat is ShaderMaterial and mat.shader:
		var name := (mat as ShaderMaterial).shader.resource_path.get_file().get_basename()
		return name in ["ScanLeaf","GroveLeaf","Canopy","BrushLeaf","Sprig","Flower","Petals","Kudzu","ForkLeaves","Cutout"]
	return false

static func ghost(mat: Material) -> bool:
	if mat==HareMarks.paint and mat:
		return true
	return mat is BaseMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED

func collect() -> void:
	var reach := box.grow(4.)
	for node: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if node.layers&HareCover.SCREEN or not node.is_visible_in_tree() or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var places: Array[Transform3D] = []
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = node.mesh
			places.append(node.global_transform)
		elif node is MultiMeshInstance3D and node.multimesh:
			mesh = node.multimesh.mesh
			for i in node.multimesh.instance_count:
				places.append(node.global_transform*node.multimesh.get_instance_transform(i))
		if not mesh or mesh is ArrayMesh and mesh.get_blend_shape_count()>0:
			continue
		# 멀리서만 보이는 가벼운 모양은 뺀다.
		if node.visibility_range_begin>0.:
			continue
		var tight := mesh.get_aabb()
		var faces := PackedVector3Array()
		var mat: Material = node.material_override if node.material_override else mesh.surface_get_material(0)
		if not mat and node is MeshInstance3D:
			mat = node.get_active_material(0)
		if ghost(mat):
			continue
		var kept := PackedVector3Array()
		for place in places:
			var span := place*tight
			if not reach.intersects(Rect2(span.position.x,span.position.z,span.size.x,span.size.z)):
				continue
			if faces.is_empty():
				faces = mesh.get_faces()
			var moved := place*faces
			if reach.encloses(Rect2(span.position.x,span.position.z,span.size.x,span.size.z)):
				kept.append_array(moved)
				continue
			for i in range(0,moved.size(),3):
				var x0 := minf(moved[i].x,minf(moved[i+1].x,moved[i+2].x))
				var x1 := maxf(moved[i].x,maxf(moved[i+1].x,moved[i+2].x))
				var z0 := minf(moved[i].z,minf(moved[i+1].z,moved[i+2].z))
				var z1 := maxf(moved[i].z,maxf(moved[i+1].z,moved[i+2].z))
				if x1>reach.position.x and x0<reach.end.x and z1>reach.position.y and z0<reach.end.y:
					kept.append_array([moved[i],moved[i+1],moved[i+2]])
		if kept.is_empty():
			continue
		var name := "%s/%s" % [node.get_parent().name,node.name]
		if option("--keep")!="":
			parts.append([name,leafy(mat),kept])
		else:
			place_shape(name,leafy(mat),kept)

func place_shape(name: String,green: bool,faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var to := plants if green else body
	to.shape_owner_add_shape(to.create_shape_owner(to),shape)
	if not green:
		owners.append(name)
		stone.append(1 if area.stone.any(func(text: String) -> bool: return name.match(text)) else 0)

# 칸마다 걷는 바닥의 높이. 길이 아니면 INF.
func read_walk() -> void:
	var wide := ceili(box.size.x/CELL)
	var deep := ceili(box.size.y/CELL)
	walk.resize(wide*deep)
	for j in deep:
		for i in wide:
			var h: float = town.walker.height_at(box.position+Vector2(i+.5,j+.5)*CELL)
			walk[j*wide+i] = h if is_finite(h) else INF

func ray(a: Vector3,b: Vector3,mask := SOLID) -> Dictionary:
	ask.from = a
	ask.to = b
	ask.collision_mask = mask
	return space.intersect_ray(ask)

func note(text: String,add := 1) -> void:
	tally[text] = tally.get(text,0)+add

# ── 바닥 ─────────────────────────────────────────────────────

# 칸마다 걷는 높이에서 위로 2.6 m 까지의 윗면. [높이, 물건]. 첫 칸은 길바닥이거나 그 옆의 땅이다.
func read_ground() -> Dictionary:
	var wide := ceili(box.size.x/CELL)
	var deep := ceili(box.size.y/CELL)
	var edge: Array[Vector3i] = []
	for j in deep:
		for i in wide:
			if is_finite(walk[j*wide+i]):
				edge.append(Vector3i(i,j,0))
	# 길에서 1.6 m 까지는 가장 가까운 길바닥의 높이를 빌린다.
	var most := int(float(area.get("beside",1.6))/CELL)
	var n := 0
	while n<edge.size():
		var c := edge[n]
		n += 1
		if c.z>=most:
			continue
		for d: Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var p := Vector2i(c.x+d.x,c.y+d.y)
			if p.x<0 or p.y<0 or p.x>=wide or p.y>=deep or is_finite(walk[p.y*wide+p.x]):
				continue
			walk[p.y*wide+p.x] = walk[c.y*wide+c.x]
			edge.append(Vector3i(p.x,p.y,c.z+1))
	for c in edge:
		if c.z==0 and c.x%12==0 and c.y%12==0:
			eyes.append(Vector3(box.position.x+(c.x+.5)*CELL,walk[c.y*wide+c.x]+1.55,box.position.y+(c.y+.5)*CELL))
	var tops := {}
	for c in edge:
		var flat := box.position+Vector2(c.x+.5,c.y+.5)*CELL
		var base := walk[c.y*wide+c.x]
		var found := []
		# 어깨 높이에서 내려다본다. 처마와 지붕은 넘긴다.
		var y := base+2.7
		var last := INF
		for k in 7:
			var hit := ray(Vector3(flat.x,y,flat.y),Vector3(flat.x,base-.7,flat.y))
			if not hit:
				break
			# 바로 위에 다른 면이 덮인 것은 포장 밑의 땅처럼 보이지 않는 면이다. 길바닥보다 낮은 것도 묻혀 있다.
			var hidden: bool = last-hit.position.y<.3 or c.z==0 and hit.position.y<base-.12
			if hit.normal.y>.75 and not hidden:
				found.append([hit.position.y,hit.shape,hit.normal])
			last = hit.position.y
			y = last-.015
		found.reverse()
		if found:
			tops[Vector2i(c.x,c.y)] = found
	print("[sow] 바닥 칸 %d" % tops.size())
	return {"tops":tops,"walk":walk,"wide":wide,"deep":deep}

# 하늘이 얼마나 트였는지(0~1). 머리 위가 막혔으면 비가 닿지 않는다.
func openness(at: Vector3) -> float:
	var free := 0
	for i in 8:
		var way := Vector3(cos(i*PI*.25)*.64,.77,sin(i*PI*.25)*.64)
		if not ray(at,at+way*7.):
			free += 1
	return free/8.

# 걷는 사람의 눈에 보이는 자리인지. 집 안이나 담 뒤는 빼서 자리를 아낀다.
var eyes: Array[Vector3] = []
var last_eye := 0
func seen_from_path(at: Vector3) -> bool:
	if last_eye<eyes.size() and at.distance_to(eyes[last_eye])<7. and not ray(at,eyes[last_eye]):
		return true
	for i in eyes.size():
		if at.distance_to(eyes[i])<7. and not ray(at,eyes[i]):
			last_eye = i
			return true
	return false

func roofed(at: Vector3) -> bool:
	return not ray(at,at+Vector3.UP*6.).is_empty()

# ── 땅에 닿는 선 ───────────────────────────────────────────────

func find_feet(ground: Dictionary) -> Array:
	var tops: Dictionary = ground.tops
	var seen := {}
	var feet := []
	for cell: Vector2i in tops:
		var flat := box.position+Vector2(cell.x+.5,cell.y+.5)*CELL
		var floor_y: float = ground.walk[cell.y*ground.wide+cell.x]
		for top: Array in tops[cell]:
			var p := Vector3(flat.x,top[0],flat.y)
			for k in TURNS:
				var way := Vector3.RIGHT.rotated(Vector3.UP,TAU*k/TURNS)
				var hit := ray(p+Vector3.UP*.05,p+Vector3.UP*.05+way*.15)
				if not hit or absf(hit.normal.y)>.7:
					continue
				var n: Vector3 = hit.normal
				if n.dot(way)>0.:
					n = -n
				var out := Vector2(n.x,n.z).normalized()
				# 스치듯 맞은 것은 버리고, 턱이 14 cm 는 서 있어야 담이나 물건으로 친다.
				if out.dot(Vector2(-way.x,-way.z))<.72:
					continue
				var upper := ray(p+Vector3.UP*.14,p+Vector3.UP*.14+way*.24)
				if not upper:
					continue
				var at := Vector3(hit.position.x,p.y,hit.position.z)
				var ticket := Vector4i(roundi(at.x/.08),roundi(at.z/.08),roundi(at.y/.12),posmod(roundi(out.angle()/(PI*.25)),8))
				if seen.has(ticket):
					continue
				seen[ticket] = true
				# 앞으로 한 뼘은 같은 높이로 이어져야 바닥이나 턱이다. 돌 하나의 배부른 윗면은 틈에서 따로 본다.
				var ahead := at+Vector3(out.x,0,out.y)*.10
				if not ray(ahead+Vector3.UP*.045,ahead-Vector3.UP*.045):
					continue
				var outer := at+Vector3(out.x,0,out.y)*.10+Vector3.UP*.08
				if not seen_from_path(outer):
					continue
				var covered := roofed(outer)
				var sky := openness(outer)
				# 그늘지고 비가 드는 자리일수록 축축하다. 북쪽을 보는 면은 볕이 들지 않는다.
				var damp := 0. if covered else clampf(1.15-sky+.25*maxf(0.,-out.y),0.,1.)
				var high: bool = at.y-floor_y>.45
				feet.append({"at":at,"out":out,"damp":damp,"open":sky,"dry":covered,"high":high,
					"low":not ray(p+Vector3.UP*.42,p+Vector3.UP*.42+way*.45),"wall":hit.shape,"base":top[1],"stone":stone[hit.shape]==1,"bed":stone[top[1]]==1})
				note("닿는 선 "+owners[hit.shape])
	var near := {}
	for f: Dictionary in feet:
		var c := Vector2i((Vector2(f.at.x,f.at.z)/.3).floor())
		if not near.has(c):
			near[c] = []
		near[c].append(f)
	return feet.filter(func(f: Dictionary) -> bool: return broad(f,near))

# 울타리 기둥처럼 가는 것의 발치에는 때가 네모난 조각으로 보인다. 같은 쪽을 보는 선이 두 뼘은 이어져야 남긴다.
func broad(f: Dictionary,near: Dictionary) -> bool:
	var side := Vector2(-f.out.y,f.out.x)
	var c := Vector2i((Vector2(f.at.x,f.at.z)/.3).floor())
	var least := 0.
	var most := 0.
	for x in range(-1,2):
		for y in range(-1,2):
			for g: Dictionary in near.get(c+Vector2i(x,y),[]):
				var way := Vector2(g.at.x-f.at.x,g.at.z-f.at.z)
				if way.length()<.32 and absf(g.at.y-f.at.y)<.09 and f.out.dot(g.out)>.5:
					least = minf(least,way.dot(side))
					most = maxf(most,way.dot(side))
	return most-least>.2

# ── 물이 흐르는 벽 ────────────────────────────────────────────

# 비를 맞는 돌담과 시멘트 담의 윗선. 빗물은 윗면에서 넘쳐 벽을 타고 내려온다. 처마 밑과 함석, 나무 벽은 뺀다.
# 한 줄은 윗선의 x y z, 벽이 바라보는 쪽 x z, 흐르는 정도.
func find_runs(feet: Array) -> PackedFloat32Array:
	var runs := PackedFloat32Array()
	var share := amount("runs")
	var seen := {}
	if share<=0.:
		return runs
	for f: Dictionary in feet:
		if not f.stone or avoided(f.at):
			continue
		var out := Vector3(f.out.x,0,f.out.y)
		var depth := 0.
		var top := 0.
		var lost := 0
		var face := Vector3.ZERO
		var last := ""
		var step := .05
		while step<4.5 and lost<4:
			var from: Vector3 = f.at+out*.12+Vector3.UP*step
			var hit := ray(from,from-out*(depth+.12+.10))
			# 돌 틈은 깊이 파여도 세 번까지 넘긴다.
			if hit and stone[hit.shape]==1:
				depth = maxf(0.,(from-hit.position).dot(out)-.12)
				last = owners[hit.shape]
				top = step
				face = hit.position
				lost = 0
			else:
				lost += 1
			step += .05
		if top<.35 or roofed(face+out*.05+Vector3.UP*.12):
			continue
		# 윗면이 있어야 물이 넘친다. 위로 갈수록 누워 멀어지는 흙비탈은 뺀다.
		var cap := ray(face-out*.07+Vector3.UP*.3,face-out*.07-Vector3.UP*.12)
		if not cap or cap.normal.y<.8:
			continue
		var cell := Vector4i(roundi(face.x/.08),roundi(face.z/.08),roundi(face.y/.3),posmod(roundi((f.out as Vector2).angle()/(PI*.5)),4))
		if seen.has(cell):
			continue
		seen[cell] = true
		# 물때를 스스로 그린 벽은 뺀다.
		if (area.get("stained",[]) as Array).any(func(name: String) -> bool: return last.match(name)):
			continue
		note("물때 "+last)
		var sky := openness(face+out*.08+Vector3.UP*.12)
		# 볕이 드는 남쪽 벽은 빨리 말라 때가 옅다.
		var flow := share*minf(sky*1.7,1.)*lerpf(.55,1.,clampf(.5-f.out.y*.5,0.,1.))
		if flow>.03:
			runs.append_array([face.x,face.y,face.z,out.x,out.z,flow])
	return runs

# ── 뿌리기 ───────────────────────────────────────────────────

func avoided(at: Vector3) -> bool:
	for a: Array in area.get("avoid",[]):
		if Vector2(at.x-a[0],at.z-a[1]).length()<a[2]:
			return true
	return false

# 손으로 심은 풀과 꽃이 가까이 있으면 비켜난다.
func planted(at: Vector3,radius: float) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = at
	q.collision_mask = GREEN
	return not space.intersect_shape(q,1).is_empty()

func amount(name: String) -> float:
	return float((area.get("amount",{}) as Dictionary).get(name,0.))

# 한 포기가 자라면 둘레에 더 난다. 두 겹의 얼룩이 겹친 곳에만 몰린다.
func patch(at: Vector3,shift: float) -> float:
	var broad := noise.get_noise_3d(at.x*.55+shift,at.y*.7,at.z*.55)*.5+.5
	var fine := noise.get_noise_3d(at.x*2.3,at.y*2.3+shift,at.z*2.3)*.5+.5
	return smoothstep(.42,.74,broad*.65+fine*.35)

func add(spots: Dictionary,kind: String,at: Vector3,up: Vector3,size: float) -> void:
	if not spots.has(kind):
		spots[kind] = PackedFloat32Array()
	spots[kind].append_array([at.x,at.y,at.z,up.x,up.y,up.z,size,rng.randf()])

# 담 밑과 물건 밑. 비가 들고 사람이 밟지 않는 구석에 난다.
func sow_feet(feet: Array,spots: Dictionary) -> void:
	for f: Dictionary in feet:
		var out := Vector3(f.out.x,0,f.out.y)
		var luck := rng.randf()
		# 담 위 좁은 턱은 벽 쪽 물건이 돌이나 시멘트일 때만
		if f.dry or f.high and not f.bed or not f.high and not f.stone:
			continue
		# 계단 앞면과 낮은 턱은 발이 닿는다. 옆이 막힌 구석에만 난다.
		if f.low and not f.high:
			var side := Vector3(-f.out.y,0,f.out.x)*.2
			var near: Vector3 = f.at+out*.04+Vector3.UP*.06
			if not ray(near,near+side) and not ray(near,near-side):
				continue
		var want := amount("ledge" if f.high else "foot")*patch(f.at,17. if f.high else 0.)*lerpf(.5,1.,f.damp)
		if luck>want:
			continue
		var at: Vector3 = f.at+out*rng.randf_range(.005,.035)
		if avoided(at) or planted(at,.12):
			continue
		var kind := "tuft" if rng.randf()<(.35 if f.high else .22) else "herb"
		add(spots,kind,at,(Vector3.UP+out*rng.randf_range(.15,.5)).normalized(),rng.randf_range(.45,1.)*lerpf(.8,1.15,want))

# 석축의 틈. 벽을 3 cm 씩 더듬어 올라가며, 아랫돌이 윗돌보다 튀어나와 흙이 앉을 턱을 찾는다.
func sow_joints(feet: Array,spots: Dictionary) -> void:
	var seats := 0
	for f: Dictionary in feet:
		if not f.stone or f.high:
			continue
		var out := Vector3(f.out.x,0,f.out.y)
		var before := INF
		for k in range(4,86):
			var y := k*.03
			var from: Vector3 = f.at+out*.45+Vector3.UP*y
			var hit := ray(from,from-out*.95)
			if not hit:
				before = INF
				continue
			var far := from.distance_to(hit.position)
			var step := far-before
			before = far
			if stone[hit.shape]==0 or step<.014 or step>.16:
				continue
			seats += 1
			var at: Vector3 = hit.position+out*.012-Vector3.UP*.012
			var want := amount("joint")*patch(at,41.)*lerpf(.45,1.,f.damp)*clampf(step/.035,.5,1.)
			if rng.randf()>want or avoided(at) or planted(at,.12) or roofed(at+out*.12):
				continue
			var kind := "tuft" if rng.randf()<.18 else "herb"
			add(spots,kind,at,(out*rng.randf_range(.7,1.1)+Vector3.UP*.8).normalized(),rng.randf_range(.35,.85))
	note("돌 틈의 턱",seats)

# 바람이 모으는 구석과 물길의 마른 잎. 나무나 덤불이 가까운 곳에만 있다.
func sow_leaves(ground: Dictionary,spots: Dictionary) -> void:
	var tops: Dictionary = ground.tops
	var cells := tops.keys()
	var share := amount("leaves")
	if share<=0.:
		return
	for cell: Vector2i in cells:
		if rng.randf()>.5*share:
			continue
		var top: Array = tops[cell][0]
		var p := Vector3(box.position.x+(cell.x+rng.randf())*CELL,top[0],box.position.y+(cell.y+rng.randf())*CELL)
		var shut := 0.
		for k in 8:
			var way := Vector3.RIGHT.rotated(Vector3.UP,TAU*k/8.)
			var hit := ray(p+Vector3.UP*.035,p+Vector3.UP*.035+way*.32)
			if hit and absf(hit.normal.y)<.7:
				shut += 1.-.6*(hit.position as Vector3).distance_to(p)/.32
		shut /= 8.
		if shut<.24:
			continue
		var near := shed(p)
		var want := smoothstep(.22,.62,shut)*near*lerpf(.15,1.,patch(p,73.))
		if rng.randf()>want or avoided(p) or roofed(p+Vector3.UP*.05) and shut<.4:
			continue
		var n: Vector3 = top[2]
		if not seen_from_path(p+Vector3.UP*.04):
			continue
		# 비탈에서는 칸 안에서도 높이가 달라 그 자리의 바닥에 다시 앉힌다.
		var floor_hit := ray(p+Vector3.UP*.08,p-Vector3.UP*.08)
		if not floor_hit:
			continue
		p.y = floor_hit.position.y
		add(spots,"leaf",p+n*.004,(n+Vector3(rng.randfn(0,.16),0,rng.randfn(0,.16))).normalized(),rng.randf_range(.75,1.2))

# 잎을 떨구는 나무와의 거리(1 바로 밑, 0 7 m 밖)
func shed(at: Vector3) -> float:
	var best := 0.
	for r: float in [1.2,3.,5.5]:
		var ball := SphereShape3D.new()
		ball.radius = r
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = ball
		q.transform.origin = at+Vector3.UP*r
		q.collision_mask = GREEN
		if not space.intersect_shape(q,1).is_empty():
			best = maxf(best,1.-r/7.)
			break
	return best

# ── 확인 ─────────────────────────────────────────────────────

func check(key: String) -> void:
	var kept := HareSow.read(key)
	var lost := 0
	var count := 0
	for kind: String in kept.spots:
		var row: PackedFloat32Array = kept.spots[kind]
		for i in range(0,row.size(),8):
			var at := Vector3(row[i],row[i+1],row[i+2])
			var up := Vector3(row[i+3],row[i+4],row[i+5])
			count += 1
			# 뿌리 자리에서 7 cm 안에 닿는 면이 있어야 한다.
			var side := Vector3(up.x,0,up.z).normalized()
			if not ray(at+up*.07,at-up*.07) and not ray(at+Vector3.UP*.06,at-Vector3.UP*.07) and not ray(at+side*.07,at-side*.07):
				lost += 1
				if lost<=12:
					print("[sow] 떠 있음 ",kind," ",at)
	print("[sow] %s %d포기 가운데 %d포기가 지금 모양에서 떨어져 있음%s" % [key,count,lost,"" if lost*50<count else ". 다시 뽑아야 함"])
