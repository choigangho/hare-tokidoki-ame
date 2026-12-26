extends Node
## 켜 둔 게임(Live.gd)에서 사람이 직접 둘러보고, 그동안에도 시킨 일을 차례로 한다.
## 창을 누르면 마우스로 둘러보고 WASD 로 걷는다. Esc 나 다른 창을 누르면 마우스를 놓는다. 스스로 마우스를 잡지 않는다.
## 사람이 걷는 동안의 at 과 shot 은 따로 둔 카메라로 해서 보던 화면을 건드리지 않는다.
const Walk := preload("res://player/Walk.gd")
const Bare := preload("res://tests/Bare.gd")
var live: SceneTree
var desk := ""
var waited := 0.
var busy := false
var playing := false
var before := Vector3.ZERO
# 사람이 마지막으로 서 있던 자리와 화각. 아직 걷지 않았으면 비어 있다.
var kept := []
# 사람이 걷는 동안 찍을 자리
var spot := []

func _ready() -> void:
	live = get_tree()
	get_window().focus_exited.connect(release)
	# 켜질 때는 다른 창의 글쇠를 뺏지 않다가, 다 켜진 뒤에는 눌러서 쓸 수 있게 한다.
	get_window().unfocusable = false

func _input(event: InputEvent) -> void:
	if not live.town:
		return
	if event is InputEventMouseButton and event.pressed and not playing:
		take()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and playing:
		var camera: Camera3D = live.town.camera
		camera.rotation = Vector3(clampf(camera.rotation.x-event.relative.y*.0024,-1.4,1.4),camera.rotation.y-event.relative.x*.0024,0)
	elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		release()

func take() -> void:
	var walker: Walk = live.town.walker
	var camera: Camera3D = live.town.camera
	walker.lamp_posts.clear()
	for node: Node in live.town.get_children():
		if node.has_meta("feet"):
			walker.lamp_posts.append_array(node.get_meta("feet"))
	var flat := footing(Vector2(camera.position.x,camera.position.z))
	walker.foot_y = walker.height_at(flat)
	walker.eye = Vector3(flat.x,walker.foot_y+walker.EYE,flat.y)
	walker.speed = Vector2.ZERO
	before = walker.eye
	camera.fov = live.town.walking_fov
	playing = true
	Engine.max_fps = 60

func release() -> void:
	if not playing:
		return
	playing = false
	Engine.max_fps = 30
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	kept = [live.town.camera.global_transform,live.town.camera.fov]

## 카메라가 담 위나 지붕에 있으면 가까운 걸을 수 있는 자리를 찾는다.
func footing(from: Vector2) -> Vector2:
	var walker: Walk = live.town.walker
	for ring in 40:
		for k in (1 if ring==0 else 16):
			var at := from+Vector2.from_angle(TAU*k/16.)*ring*.25
			var h := walker.height_at(at)
			if not is_finite(h) or absf(h-live.town.camera.position.y)>4.5:
				continue
			walker.foot_y = h
			if not walker.near_obstacle(at):
				return at
	return live.town.place.at

## 마을의 walk_direction 은 --agent-render 일 때 멈춰 있으므로 따로 읽는다.
func heading() -> Vector3:
	var side := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var back := float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	return Vector3(side,0,back).normalized().rotated(Vector3.UP,live.town.camera.rotation.y)

func _physics_process(delta: float) -> void:
	if not playing:
		return
	var walker: Walk = live.town.walker
	before = walker.eye
	var foot := walker.foot_y
	walker.move(heading(),delta)
	# 이 구역만 세웠으므로 빈 데로 나가지 않게 막는다.
	var home: Vector2 = live.town.place.at
	var far := home.distance_to(Vector2(walker.eye.x,walker.eye.z))
	if far>float(live.town.place.reach)*.8 and far>home.distance_to(Vector2(before.x,before.z)):
		walker.eye = before
		walker.foot_y = foot
		walker.speed = Vector2.ZERO

func _process(delta: float) -> void:
	if playing:
		live.town.camera.position = before.lerp(live.town.walker.eye,Engine.get_physics_interpolation_fraction())
	waited += delta
	if waited>.2 and not busy and live.town:
		waited = 0.
		var path := desk.path_join("todo.txt")
		if FileAccess.file_exists(path):
			var lines := FileAccess.get_file_as_string(path).split("\n",false)
			DirAccess.remove_absolute(path)
			work(lines)

func work(lines: PackedStringArray) -> void:
	busy = true
	for line in lines:
		var p := line.strip_edges().split(" ",false)
		if p.is_empty():
			continue
		var t := Time.get_ticks_msec()
		match p[0]:
			"at":
				spot = Array(p.slice(1))
				if not playing:
					live.stand(spot)
			"air":
				live.air(p[1],float(p[2]))
			"again":
				await live.town.again(Array(p.slice(1)))
				live.air(live.now.kind,live.now.hour)
				await live.frames(2)
			"area":
				release()
				kept = []
				await live.enter(p[1])
			"shot":
				var big := int(p[2]) if p.size()>2 else 1280
				# 그래픽카드가 없는 클라우드는 한 장에 5초쯤 걸리므로 넉 장이면 된다.
				var count := int(p[3]) if p.size()>3 else 24
				if playing and spot:
					await aside(p[1],big,count)
				else:
					await live.shoot(p[1],big,count)
			"bare":
				# 눈 둘레에서 색만 칠한 면을 적는다.
				Bare.save(live.town,live.town.camera.global_position,p[1],float(p[2]) if p.size()>2 else 60.)
			"quit":
				live.tell("끔")
				OS.kill(OS.get_process_id())
		live.tell("%s  %.1f초" % [line.strip_edges(),(Time.get_ticks_msec()-t)*.001])
	# 사람이 걷다 놓아둔 자리로 화면을 되돌린다.
	if kept and not playing:
		live.town.camera.global_transform = kept[0]
		live.town.camera.fov = kept[1]
	live.tell("끝")
	busy = false

## 보던 화면은 그대로 두고 다른 카메라로 찍는다. 비는 사람 둘레에만 내리므로 먼 자리의 비는 담기지 않는다.
func aside(path: String,big: int,count: int) -> void:
	var main := get_viewport()
	var own: Camera3D = live.town.camera
	var side := SubViewport.new()
	side.size = Vector2i(big,big)
	side.msaa_3d = main.msaa_3d
	side.screen_space_aa = main.screen_space_aa
	side.use_taa = main.use_taa
	side.positional_shadow_atlas_size = main.positional_shadow_atlas_size
	side.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var eye := Camera3D.new()
	eye.near = own.near
	eye.far = own.far
	eye.cull_mask = own.cull_mask
	eye.attributes = own.attributes
	eye.environment = own.environment
	eye.compositor = own.compositor
	side.add_child(eye)
	add_child(side)
	eye.fov = float(spot[5])
	eye.global_transform = live.stance(spot)
	eye.make_current()
	await live.frames(count)
	side.get_texture().get_image().save_jpg(path,.93)
	side.queue_free()
