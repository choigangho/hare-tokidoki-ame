class_name HareSow extends Node3D
## 자리의 모양을 읽어 뽑아 둔 잡초와 마른 잎을 놓고, 담과 물건이 땅에 닿는 선을 흙때와 이끼로 잇는다.
## 자리는 tests/Sow.gd 가 뽑아 assets/sow/구역.bin 에 둔다. 규칙과 쓰는 법은 docs/world/SOW.md.
## 걷는 판정은 만들지 않는다. 셰이더도 새로 만들지 않는다. 풀은 ScanLeaf·Flower, 잎은 공통 칠, 닿는 선은 공통 마감이 그린다.
const HOME := "res://assets/sow/"
const MAGIC := "SOW3"
# 한 덩어리로 묶는 넓이(m). 카메라 밖의 덩어리는 그리지 않는다.
const TILE := 14.
# 이보다 먼 풀과 잎은 그리지 않는다(m).
const REACH := {"herb":26.,"tuft":30.,"leaf":18.}
# 스캔한 길가 풀(curb_weeds)에서 쓸 모양. 잎이 작고 옆으로 퍼진 것과 곧게 선 것
const HERBS := [5,6,8,10,16,18]
const TUFTS := [1,3,14]
const DRY := ["8a6b3c","6f4d2c","94713f","5b4029","7d6a3a","a0823f"]
# 둘레의 닿는 선을 적는 그림. 한 칸 8cm, 폭 82m. 걷는 사람을 따라 옮긴다.
const PIXELS := 1024
const STEP := .08
# 이만큼 걸으면 그림을 새로 적는다(m).
const MOVE := 14.
static var off := "--no-sow" in OS.get_cmdline_user_args()
static var trace: ImageTexture
var town: Node3D
var feet: Array[PackedFloat32Array] = []
var runs: Array[PackedFloat32Array] = []
var boxes: Array[Rect2] = []
var center := Vector2(INF,INF)
var shown := true
var task := -1
var sheet: Image
var corner := Vector2.ZERO
# 지금 그림의 자리(wx_touch)
var reading := Vector4.ZERO

static func on_disk(file: String) -> String:
	return ProjectSettings.globalize_path(HOME+file)

# 자리는 2mm, 방향과 정도는 1/16000 단위의 두 바이트로 줄여 적는다.
static func pack(row: PackedFloat32Array,wide: int,from: Vector3) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(row.size()*2)
	for i in row.size():
		var k := i%wide
		out.encode_s16(i*2,clampi(roundi((row[i]-from[k])*500. if k<3 else row[i]*16000.),-32768,32767))
	return out

static func unpack(raw: PackedByteArray,wide: int,from: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(raw.size()/2)
	for i in out.size():
		var k := i%wide
		out[i] = raw.decode_s16(i*2)*.002+from[k] if k<3 else raw.decode_s16(i*2)/16000.
	return out

## data 는 {feet: 닿는 선(x y z 바깥x 바깥z 축축함 트임), runs: 물이 넘쳐 흐르는 담 윗선(x y z 바깥x 바깥z 정도), spots: {종류: x y z 위x 위y 위z 크기 난수}}
static func write(key: String,data: Dictionary,from: Vector3) -> void:
	var small := {"from":from,"feet":pack(data.feet,7,from),"runs":pack(data.runs,6,from),"spots":{}}
	for kind: String in data.spots:
		small.spots[kind] = pack(data.spots[kind],8,from)
	var raw := var_to_bytes(small)
	var file := FileAccess.open(on_disk(key+".bin"),FileAccess.WRITE)
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_32(raw.size())
	file.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE))

static func read(key: String) -> Dictionary:
	var raw := FileAccess.get_file_as_bytes(on_disk(key+".bin"))
	if raw.size()<8 or raw.slice(0,4).get_string_from_ascii()!=MAGIC:
		push_error("[sow] 읽을 수 없음: "+key)
		return {}
	var small: Dictionary = bytes_to_var(raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE))
	var data := {"feet":unpack(small.feet,7,small.from),"runs":unpack(small.runs,6,small.from),"spots":{}}
	for kind: String in small.spots:
		data.spots[kind] = unpack(small.spots[kind],8,small.from)
	return data

func build(target: Node3D) -> void:
	town = target
	var count := 0
	for file in DirAccess.get_files_at(on_disk("")):
		if not file.ends_with(".bin"):
			continue
		var data := read(file.get_basename())
		if data.is_empty():
			continue
		var row: PackedFloat32Array = data.feet
		if row.size():
			var span := Rect2(row[0],row[2],0,0)
			for i in range(0,row.size(),7):
				span = span.expand(Vector2(row[i],row[i+2]))
			feet.append(row)
			runs.append(data.runs)
			boxes.append(span.grow(1.))
		for kind: String in data.spots:
			count += data.spots[kind].size()/8
			lay(kind,data.spots[kind])
	print("[sow] 풀과 잎 %d, 닿는 선 %d곳" % [count,feet.size()])

## 켜고 끄기. 풀과 잎, 땅에 닿는 선이 함께 바뀐다.
func show_all(on: bool) -> void:
	shown = on
	visible = on
	RenderingServer.global_shader_parameter_set("wx_touch",reading if on else Vector4.ZERO)

# ── 풀과 잎 ───────────────────────────────────────────────────

func lay(kind: String,row: PackedFloat32Array) -> void:
	var tiles := {}
	for i in range(0,row.size(),8):
		var tile := Vector2i(floori(row[i]/TILE),floori(row[i+2]/TILE))
		if not tiles.has(tile):
			tiles[tile] = []
		var up := Vector3(row[i+3],row[i+4],row[i+5])
		var turn := Basis(Quaternion(Vector3.UP,up.normalized()))*Basis(Vector3.UP,row[i+7]*TAU*7.)
		tiles[tile].append([Transform3D(turn.scaled_local(Vector3.ONE*row[i+6]),Vector3(row[i],row[i+1],row[i+2])),row[i+7]])
	var scanned := kind!="leaf" and HareScans.ready(["curb_weeds"])
	for tile: Vector2i in tiles:
		var spots: Array = tiles[tile]
		var looks: Array = (HERBS if kind=="herb" else TUFTS) if scanned else [0,1,2]
		for n in looks.size():
			var mine := []
			for spot: Array in spots:
				if int(spot[1]*997.)%looks.size()==n:
					mine.append(spot)
			if mine:
				batch(kind,looks[n],mine,scanned)

func batch(kind: String,look: int,mine: Array,scanned: bool) -> void:
	var steps := []
	if scanned:
		var forms: Array = HareScans.forms("curb_weeds")
		steps = (forms[look] as Array).slice(0,2)
	else:
		steps = [leaf_shape(look)] if kind=="leaf" else [plant_shape(kind,look,1),plant_shape(kind,look,2)]
	for k in steps.size():
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = kind=="leaf"
		group.mesh = steps[k]
		group.instance_count = mine.size()
		for i in mine.size():
			group.set_instance_transform(i,mine[i][0])
			if kind=="leaf":
				group.set_instance_color(i,Color(DRY[int(mine[i][1]*5003.)%DRY.size()]).srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.name = "Sow_%s_%d_%d" % [kind,look,k]
		node.multimesh = group
		if scanned:
			node.material_override = HareScans.leaf("curb_weeds","86a070",.012)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind=="leaf" or k==1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var near := 7.+TILE*.5
		node.visibility_range_begin = near if k==1 else 0.
		node.visibility_range_end = near if k==0 and steps.size()>1 else REACH[kind]+TILE*.5
		add_child(node)

# 스캔이 없는 컴퓨터에서 쓰는 풀. 꽃 도구의 잎(Flowers.gd)을 빌린다.
static var made := {}
static func plant_shape(kind: String,look: int,tier: int) -> ArrayMesh:
	var ticket := [kind,look,tier]
	if made.has(ticket):
		return made[ticket]
	var maker := HareFlowers.new()
	maker.tier = tier
	maker.luck.seed = hash([kind,look])
	maker.tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luck := maker.luck
	var tall := kind=="tuft"
	for i in (22 if tall else 15):
		var turn := i*2.39996+luck.randf()*.6
		var rise := luck.randf_range(.9,2.2) if tall else luck.randf_range(.12,.9)
		var way := Vector3(cos(turn),rise,sin(turn)).normalized()
		var tone := HareFlowers.paint(["55722f","6d8a3c","48642b","7f9147"][luck.randi()%4])
		var long := luck.randf_range(.07,.17) if tall else luck.randf_range(.035,.08)
		maker.blade(way*.004,way,Vector3(-way.x,1.2,-way.z).normalized(),long,long*(.07 if tall else .5),luck.randf_range(.3,.8),.2,Vector2(1,luck.randf()),tone,2 if tier==1 else 1)
	if not HareFlowers.coat:
		HareFlowers.coat = ShaderMaterial.new()
		HareFlowers.coat.shader = preload("res://shaders/Flower.gdshader")
	maker.tool.set_material(HareFlowers.coat)
	maker.tool.index()
	made[ticket] = maker.tool.commit()
	return made[ticket]

# 말라서 가장자리가 말려 올라간 잎 한 장. 잎맥에서 접히고 끝이 비틀린다.
static func leaf_shape(look: int) -> ArrayMesh:
	if made.has(look):
		return made[look]
	var luck := RandomNumberGenerator.new()
	luck.seed = 40+look
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := .034+.008*look
	var wide: float = [.42,.60,.33][look]
	var curl: float = [.45,.28,.75][look]
	var rows := 6
	var points := []
	for r in rows+1:
		var t := float(r)/rows
		var half := long*wide*pow(sin(PI*pow(t,.85)),.8)
		var lift := long*(.10+curl*(t-.45)*(t-.45))
		var twist := (t-.5)*curl*.9
		for s: float in [-1.,-.5,0.,.5,1.]:
			var p := Vector3(s*half,lift+half*curl*s*s*luck.randf_range(.75,1.15),(t*2.-1.)*long)
			points.append(p.rotated(Vector3.BACK,twist))
	for r in rows:
		for c in 4:
			var i := r*5+c
			for n: int in [i,i+1,i+5,i+1,i+6,i+5]:
				var s := absf(n%5-2.)*.5
				tool.set_color(Color.WHITE*lerpf(1.12,.72,s) if n%5!=2 else Color.WHITE*.8)
				tool.add_vertex(points[n])
	tool.index()
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = false
	paint.roughness = .9
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	made[look] = tool.commit()
	return made[look]

# ── 땅에 닿는 선 ───────────────────────────────────────────────

## 공통 마감이 읽는 그림. 왼쪽 절반은 닿는 선, 오른쪽 절반은 물때다.
## 닿는 선: 붉은 칸은 닿는 바닥의 높이, 푸른 칸은 벽까지의 거리, 파란 칸은 축축한 정도, 알파는 비가 드는지.
## 물때: 담 윗선의 높이와 흐르는 정도를 두 단까지. 석축 위에 담이 한 단 더 선 자리가 있다.
static func sheet_of() -> ImageTexture:
	if not trace:
		var blank := Image.create_empty(PIXELS*2,PIXELS,false,Image.FORMAT_RGBAH)
		blank.fill(Color(-99.,9.,0.,0.))
		trace = ImageTexture.create_from_image(blank)
	return trace

func _process(_delta: float) -> void:
	if feet.is_empty():
		return
	if task>=0:
		if not WorkerThreadPool.is_task_completed(task):
			return
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		trace.update(sheet)
		reading = Vector4(corner.x,corner.y,1./(PIXELS*STEP),1.)
		if shown:
			RenderingServer.global_shader_parameter_set("wx_touch",reading)
		return
	if not shown:
		return
	var eye: Vector3 = town.camera.global_position
	var flat := Vector2(eye.x,eye.z)
	if flat.distance_to(center)<MOVE:
		return
	center = flat
	corner = (flat/STEP).round()*STEP-Vector2.ONE*PIXELS*STEP*.5
	sheet_of()
	task = WorkerThreadPool.add_task(draw_sheet)

func _exit_tree() -> void:
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)

# 닿는 점마다 둘레 칸에 벽까지의 거리를 적는다. 가까운 벽이 이긴다.
func draw_sheet() -> void:
	var view := Rect2(corner,Vector2.ONE*PIXELS*STEP)
	var blank := Image.create_empty(PIXELS*2,PIXELS,false,Image.FORMAT_RGBAF)
	blank.fill(Color(-99.,9.,0.,0.))
	blank.fill_rect(Rect2i(PIXELS,0,PIXELS,PIXELS),Color(0.,0.,0.,0.))
	var data := blank.get_data().to_float32_array()
	for n in feet.size():
		if not view.intersects(boxes[n]):
			continue
		draw_runs(runs[n],data)
		var row := feet[n]
		for k in range(0,row.size(),7):
			var at := Vector2(row[k],row[k+2])
			var spot := (at-corner)/STEP-Vector2.ONE*.5
			var c := Vector2i(spot.round())
			if c.x<9 or c.y<9 or c.x>PIXELS-10 or c.y>PIXELS-10:
				continue
			var out := Vector2(row[k+3],row[k+4])
			for y in range(c.y-8,c.y+9):
				for x in range(c.x-8,c.x+9):
					var way := (Vector2(x,y)-spot)*STEP
					var ahead := way.dot(out)
					var beside := maxf(0.,absf(way.dot(Vector2(-out.y,out.x)))-.05)
					# 벽 속으로는 한 칸만 적는다. 얇은 담 너머의 바닥까지 이 높이로 덮지 않게 한다.
					var gap := absf(ahead)+beside if ahead>-.12 else 9.
					var j := (y*PIXELS*2+x)*4
					if gap<data[j+1]:
						data[j] = row[k+1]
						data[j+1] = gap
						data[j+2] = row[k+5]
						data[j+3] = clampf(row[k+6]*1.4,0.,1.)
	sheet = Image.create_from_data(PIXELS*2,PIXELS,false,Image.FORMAT_RGBAF,data.to_byte_array())
	sheet.convert(Image.FORMAT_RGBAH)

# 담의 두께 쪽으로 두 뼘 칠한다. 뒤로 기운 석축은 위로 갈수록 벽이 물러난다.
func draw_runs(row: PackedFloat32Array,data: PackedFloat32Array) -> void:
	for k in range(0,row.size(),6):
		var spot := (Vector2(row[k],row[k+2])-corner)/STEP-Vector2.ONE*.5
		var out := Vector2(row[k+3],row[k+4])
		var side := Vector2(-out.y,out.x)
		if spot.x<9. or spot.y<9. or spot.x>PIXELS-10. or spot.y>PIXELS-10.:
			continue
		for a in range(-2,6):
			for b in range(-1,2):
				var c := Vector2i((spot+out*a+side*b).round())
				var j := (c.y*PIXELS*2+c.x+PIXELS)*4
				var top := row[k+1]
				# 낮은 단을 앞 칸에, 높은 단을 뒤 칸에 둔다. 칸 사이가 섞여도 높이가 틀어지지 않게 정도를 곱해 적는다.
				var flow := row[k+5]
				var low := data[j]/data[j+1] if data[j+1]>0. else top
				if absf(low-top)<.3:
					data[j+1] = maxf(data[j+1],flow)
					data[j] = top*data[j+1]
				elif top>low:
					data[j+3] = maxf(data[j+3],flow)
					data[j+2] = top*data[j+3]
				else:
					data[j+2] = data[j]
					data[j+3] = data[j+1]
					data[j] = top*flow
					data[j+1] = flow
