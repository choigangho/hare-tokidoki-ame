extends "res://world/f6/F6.gd"
## 원래 F6를 중심으로 전체 지도의 기본 면을 붙인다. 지도 좌표는 동, 북, 높이(m).
const DATA := "res://.layout/"
const POINTS := [
	[0.,0.,315.,-15.], [104.,30.,58.,0.], [188.,58.,6.,2.],
	[262.,75.875,90.,0.], [208.,-32.,249.,0.], [240.,132.,9.,6.],
	[277.125,210.125,72.,2.], [73.5,111.,212.,-10.], [311.,209.,68.,-3.]
]
var grid: PackedByteArray
var start: Vector2
var dims: Vector2i
var density: int
var origin: Vector2
var altitude: float
var angle: float
var town := Node3D.new()

func map_floor(loc: Vector2) -> float:
	var p := Vector2i(((loc-start)*density).round())
	if p.x<0 or p.y<0 or p.x>=dims.x or p.y>=dims.y:
		return INF
	var cm := grid.decode_s16((p.x+p.y*dims.x)*2)
	return INF if cm==-32768 else cm*.01-altitude

func floor_at(p: Vector2,current: float) -> float:
	if p.x>=-32. and p.x<=18.5 and p.y>=-1.5 and p.y<=20.6:
		var h := super(p,current)
		if is_finite(h):
			return h
		if p.x<17. and p.y>-1.2 and p.x> -5. and p.y<2.:
			return INF
	var mapped := map_floor(p.rotated(angle)+origin)
	return mapped if absf(mapped-current)<.295 else INF

func close_sample() -> void:
	# 원본 바깥의 임시 연결부. LN011 접점까지 약 2.36m를 14단으로 나눈다.
	var left := point(0,0)
	var right := point(0,2)
	var top := Vector2(-25.86,19.76)
	for i in 14:
		var z := 1.76+i*.169
		var center := ((point(0,0)+point(0,2))*.5).lerp(top,(i+1)/14.)
		var a := center-Vector2(.48,0.)
		var b := center+Vector2(.48,0.)
		strip(left,right,b,a,z+.169,z+.169,"bcb6a9")
		quad(xyz(left,z-.4),xyz(right,z-.4),xyz(right,z+.169),xyz(left,z+.169),STONE)
		for p: Vector2 in [a,b]:
			block(p,Vector2(.08,.37),z-1.,z+.23,STONE)
		left = a
		right = b
	var end := ROAD.size()-1
	strip(point(end,0),point(end,2),Vector2(18.21,3.48),Vector2(18.21,1.95),-1.31,-1.12,PAVING)
	# F6의 기존 배경판을 길 바로 아래로만 제한한다.
	for i in end:
		var a := (point(i,0)+point(i,2))*.5
		var b := (point(i+1,0)+point(i+1,2))*.5
		beam(a,b,-4.,minf(ROAD[i][4],ROAD[i+1][4])-.43,5.9,"77705e")

func load_map() -> bool:
	var f := FileAccess.open(DATA+"town.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="MAP1":
		return false
	var offset := f.get_buffer(8)
	start = Vector2(offset.decode_s32(0),offset.decode_s32(4))
	dims = Vector2i(f.get_32(),f.get_32())
	density = f.get_32()
	origin = Vector2(f.get_float(),f.get_float())
	altitude = f.get_float()
	angle = deg_to_rad(f.get_float())
	grid = f.get_buffer(dims.x*dims.y*2)
	add_child(town)
	town.rotation.y = -angle
	town.position = xyz((-origin).rotated(-angle),-altitude)
	for i in f.get_32():
		var paint := "%06x" % f.get_32()
		var count := f.get_32()
		var n := f.get_32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(n*4).to_int32_array()
		var obj := ArrayMesh.new()
		obj.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh(obj,paint,Vector3.ZERO).reparent(town,false)
	return f.get_position()==f.get_length()

func trees() -> void:
	var rows = JSON.parse_string(FileAccess.get_file_as_string(DATA+"trees.json"))
	var trunk := CylinderMesh.new()
	trunk.radial_segments = 6
	var crown := SphereMesh.new()
	crown.radial_segments = 10
	crown.rings = 5
	for row in rows:
		var xy := Vector2(row[1],-row[3])
		var p := (xy-origin).rotated(-angle)
		if Rect2(-33,-5,52,22).has_point(p):
			continue
		var h: float = row[2]-altitude
		var r: float = row[4]
		match row[0]:
			"kusu": r *= 2.36
			"sakura": r *= 1.96
			"kaki": r *= 1.31
			"shrub": r *= .51
			_: continue
		mesh(trunk,"604d40",xyz(p,h+r*.65)).scale = Vector3(.17,.98,.17)*r
		var ball := mesh(crown,"546747" if row[0]=="kusu" else "758644",xyz(p,h+r*1.86))
		ball.scale = Vector3(1.93,2.13,1.76)*r
		ball.rotation.y = row[5]

func jump(i: int) -> bool:
	var data: Array = POINTS[i]
	var xy := Vector2(data[0],data[1])
	foot = Vector2.ZERO if i==0 else (xy-origin).rotated(-angle)
	level = 0. if i==0 else map_floor(xy)
	yaw = data[2] if i==0 else data[2]+13.+rad_to_deg(angle)
	pitch = data[3]
	if not is_finite(level) or not move_to(foot):
		return false
	pose()
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode>=KEY_1 and event.keycode<=KEY_9:
		jump(event.keycode-KEY_1)
		return
	super(event)

func _ready() -> void:
	if not load_map():
		push_error("먼저 python3 tools/world/simple.py 로 전체 지도를 생성하세요.")
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	super()
	if reviewing:
		return
	cam.far = 1080.
	cam.environment.fog_enabled = true
	cam.environment.fog_light_color = Color("cbd8dc")
	cam.environment.fog_density = .0038
	trees()
	if args.has("--village-check") or args.has("--village-shots"):
		reviewing = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var errors := 0
		for i in POINTS.size():
			if not jump(i):
				push_error("시작 지점 %s" % (i+1))
				errors += 1
				continue
			if args.has("--village-shots"):
				await shot(i+1)
			if i>0 and not walk_back_and_forth():
				push_error("8m 왕복 실패 %s %s" % [i+1, foot])
				errors += 1
		errors += check_links()
		if args.has("--village-shots"):
			cam.environment.fog_density = .00046
			cam.fov = 67.
			for child in get_children():
				if child is DirectionalLight3D:
					child.directional_shadow_max_distance = 570.
			cam.position = xyz((Vector2(170,-113)-origin).rotated(-angle),217.)
			cam.look_at(xyz((Vector2(170,106)-origin).rotated(-angle),0.))
			await shot(0)
		print("Village starts ",POINTS.size()," errors ",errors)
		get_tree().quit(1 if errors else 0)

func shot(i: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://village_%02d.png" % i)

func walk_back_and_forth() -> bool:
	var from := foot
	var forward := Vector2.DOWN.rotated(deg_to_rad(13.-yaw))
	for i in 640:
		var distance := mini(i+1,639-i)*.025
		if not move_to(from+forward*distance):
			return false
	return true

func check_links() -> int:
	var errors := 0
	for path in [[Vector2(15.5,1.91),Vector2(17,2.15),Vector2(20,3.7),Vector2(24,6.3)],
			[Vector2(-26.,13.8),Vector2(-26.25,15.),Vector2(-25.86,19.76),Vector2(-25.25,21.)]]:
		foot = path[0]
		level = -1.3 if foot.x>0. else 1.7
		for direction in 2:
			for target: Vector2 in path:
				while foot.distance_to(target)>.001:
					if not move_to(foot.move_toward(target,.025)):
						push_error("경계 막힘 %s %s" % [foot,level])
						errors += 1
						break
				if foot.distance_to(target)>.001:
					break
			path.reverse()
	return errors
