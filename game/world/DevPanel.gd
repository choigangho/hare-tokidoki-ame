class_name HareDevPanel extends CanvasLayer
## 만드는 사람이 쓰는 조작 화면. F1 로 여닫고 F2 로 화면을 저장한다. 게임 메뉴가 아니다.
## 값은 모두 마을이 이미 가진 기능(Town, Sky, Weather, Look)을 불러 바꾼다. 단축키로 바꾼 것도 여기에 그대로 보인다.
const Walk := preload("res://player/Walk.gd")
# 서는 자리(x, z), 방위(북 0·동 90), 위아래. 막힌 자리면 가까운 빈 곳에 선다.
const SPOTS := {
	"상점가 입구":[Vector2(265,-75),247.,3.],
	"상점가 지붕 밑":[Vector2(325,-96.6),248.,4.],
	"霧屋 앞":[Vector2(263.95,-80.81),238.,2.],
	"역 앞":[Vector2(106,20),48.,2.],
	"부두":[Vector2(284,2),215.,-3.],
	"큰길":[Vector2(317,-122.8),90.,0.],
	"학교길 큰 계단":[Vector2(231.8,-127.4),345.,3.],
	"참배길 찻집 골목":[Vector2(275.83,-164.8),262.,2.],
	"신사 마당":[Vector2(268.6,-203.4),49.,2.],
	"신사 뒤 숲길":[Vector2(238.5,-218.),350.,3.],
	"고갯길":[Vector2(296.6,-264.2),250.,-2.],
	"언덕 전망":[Vector2(94,-174.875),173.7,-12.],
	"서부 능선":[Vector2(212.4,-256.9),250.,0.],
}
# 이름이 없는 새 방은 HareRooms.PLACES 의 이름 그대로 나온다.
const ROOMS := {"science":"지학실","stairs":"학교 계단","kiriya":"霧屋 안","boiler":"보일러실","backstairs":"뒷계단","gym":"체육관","akiya":"빈집"}
const SKIES := {"clear":"맑음","cloudy":"흐림","drizzle":"보슬비","baiu":"장맛비","shower":"소나기","typhoon":"태풍","after":"비 갠 뒤","fog":"바다 안개"}
const TIMES := {"새벽":5.,"아침":6.6,"낮":12.,"해 질 녘":18.4,"해 진 뒤":19.4,"밤":21.}
# 고화질에서 그리는 크기와 다듬기를 한 칸씩 올리는 차례
const STEPS := [[1.5,Viewport.MSAA_4X],[1.5,Viewport.MSAA_8X],[2.,Viewport.MSAA_4X],[2.,Viewport.MSAA_8X]]
# 그래픽 메모리가 넘치면 게임이 멈춘다. 이만큼(GB)은 남긴다.
const SPARE := .6
const WIDE := 400.
var town: Node3D
var opened := false
var shooting := false
var page := Control.new()
var list := VBoxContainer.new()
var strip := Label.new()
var report := Label.new()
var place := Label.new()
var notice := Label.new()
var keep_strip := false
# 화면의 단추와 실제 값을 맞추는 일. 0.25초마다 부른다.
var links: Array[Callable] = []
var since := 0.
var slowest := 0.
var told := 0.
# 메모리가 모자란다고 알린 크기와 다듬기, 알린 때. 곧바로 한 번 더 누르면 그대로 올린다.
var warned := []
var warned_at := -INF
# 처음 켰을 때의 값. '처음 설정'이 되돌린다.
var first := {}

func build(target: Node3D) -> void:
	town = target
	layer = 50
	first = {"fine":town.fine_detail,"finest":town.finest,"compact":town.compact_shadows,"fxaa":get_viewport().screen_space_aa}
	var look := Theme.new()
	look.default_font = HareFonts.of(HareFonts.GOTHIC)
	look.default_font_size = 14
	# 꺼진 칸도 어두운 바탕에서 보이게 한다.
	look.set_color("checkbox_unchecked_color","CheckBox",Color(3.2,3.4,3.5))
	look.set_color("checkbox_checked_color","CheckBox",Color("f0c88a"))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(.36,.39,.40)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	look.set_stylebox("slider","HSlider",track)
	page.theme = look
	page.hide()
	add_child(page)
	# 창 밖을 누르면 닫고 다시 걷는다.
	var outside := Control.new()
	outside.set_anchors_preset(Control.PRESET_FULL_RECT)
	outside.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			show_page(false))
	page.add_child(outside)
	var board := PanelContainer.new()
	board.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	board.custom_minimum_size.x = WIDE
	board.add_theme_stylebox_override("panel",card(.88,12))
	page.add_child(board)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",6)
	# 굴림 막대가 단추를 덮지 않게 비운다.
	var gap := MarginContainer.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.add_theme_constant_override("margin_right",14)
	gap.add_child(list)
	scroll.add_child(gap)
	for label: Label in [strip,notice]:
		label.theme = look
		label.add_theme_stylebox_override("normal",card(.62,7))
		label.hide()
		add_child(label)
	fill()
	tell("F1  개발자 화면     F2  화면 저장",12.)

func card(alpha: float,gap: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(.07,.08,.085,alpha)
	box.set_content_margin_all(gap)
	return box

func fill() -> void:
	title("상태")
	list.add_child(report)
	list.add_child(place)
	var tools := row()
	press(tools,"자리 복사",func() -> void:
		DisplayServer.clipboard_set(where())
		tell("자리를 복사했습니다"))
	press(tools,"화면 저장 (F2)",shoot)
	press(tools,"저장 폴더",func() -> void: OS.shell_open(folder()))
	tick(list,"창을 닫아도 속도 표시",func() -> bool: return keep_strip,func(on: bool) -> void: keep_strip = on)

	title("그래픽")
	var sets := row()
	press(sets,"한 단계 올리기",step_up)
	press(sets,"전부 최대",best)
	press(sets,"처음 설정",restore)
	press(sets,"가볍게",light)
	tick(list,"고화질 (G)",func() -> bool: return town.fine_detail,func(on: bool) -> void: town.set_fine_detail(on))
	var view := get_viewport()
	var sizes := row("그리는 크기")
	for scale: float in [.75,1.,1.5,2.]:
		choice(sizes,"%s배" % str(scale).trim_suffix(".0"),func() -> bool: return is_equal_approx(view.scaling_3d_scale,scale),raise.bind(scale,-1))
	var edges := row("가장자리 다듬기")
	for level: Array in [["끔",Viewport.MSAA_DISABLED],["2배",Viewport.MSAA_2X],["4배",Viewport.MSAA_4X],["8배",Viewport.MSAA_8X]]:
		choice(edges,level[0],func() -> bool: return view.msaa_3d==level[1],raise.bind(-1.,level[1]))
	var ticks := GridContainer.new()
	ticks.columns = 2
	list.add_child(ticks)
	tick(ticks,"그림자 낮추기 (F6)",func() -> bool: return town.compact_shadows,func(on: bool) -> void: town.set_compact_shadows(on))
	tick(ticks,"새 재질과 조명 (F8)",func() -> bool: return town.fresh_look!=null,func(on: bool) -> void:
		if on!=(town.fresh_look!=null):
			town.toggle_look())
	tick(ticks,"구석 그늘",func() -> bool: return town.camera.environment.ssao_enabled,func(on: bool) -> void:
		if town.fresh_look and HareLook.deep:
			town.fresh_look.depth(on))
	tick(ticks,"튕긴 빛",func() -> bool: return town.fresh_look!=null and town.fresh_look.spread.made and town.fresh_look.spread.on,func(on: bool) -> void:
		if town.fresh_look:
			town.fresh_look.spread.on = on
			town.fresh_look.spread.wear())
	tick(ticks,"닿는 자리 그림자",func() -> bool: return town.sunlight.shadow_contact_shadows_allow,func(on: bool) -> void: town.sunlight.shadow_contact_shadows_allow = on)
	tick(ticks,"화면 가장자리 흐림(FXAA)",func() -> bool: return view.screen_space_aa==Viewport.SCREEN_SPACE_AA_FXAA,func(on: bool) -> void:
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_DISABLED)
	for part: Array in [["rain","빗줄기와 비침"],["haze","낮은 안개"],["lamps","창 불빛과 번짐"]]:
		tick(ticks,part[1],func() -> bool: return part[0] in HareAir.wanted,mood.bind(part[0]))
	tick(ticks,"창문 속 방",func() -> bool: return HareInteriors.on,func(on: bool) -> void: HareInteriors.turn(on))
	tick(ticks,"텔레비전 불빛과 빗방울",func() -> bool: return HareInteriors.stirring,func(on: bool) -> void: HareInteriors.stir(on))
	if town.sow:
		tick(ticks,"잡초·낙엽·땅 이음",func() -> bool: return town.sow.shown,func(on: bool) -> void: town.sow.show_all(on))
	tick(ticks,"가로등 빛 원뿔과 깜빡임",func() -> bool: return HareLamps.airy,func(on: bool) -> void:
		HareLamps.airy = on
		if town.fresh_look:
			town.fresh_look.lamps.set_airy(on))
	tick(ticks,"유리에 비치는 둘레",func() -> bool: return HareLook.glass,HareLook.set_glass)
	if town.sunbeams:
		tick(ticks,"볕 줄기",func() -> bool: return town.sunbeams.visible,func(on: bool) -> void: town.sunbeams.visible = on)
	tick(ticks,"화면 주사율에 맞추기",func() -> bool: return DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED,func(on: bool) -> void:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED))
	tick(ticks,"전체 화면",func() -> bool: return DisplayServer.window_get_mode()>=DisplayServer.WINDOW_MODE_FULLSCREEN,func(on: bool) -> void:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))

	title("장소")
	var spots := row()
	press(spots,"처음 자리 (R)",func() -> void:
		if can_move():
			town.reset())
	for key: String in SPOTS:
		press(spots,key,go.bind(key))
	if town.rooms:
		title("실내")
		var rooms := row()
		for key: String in HareRooms.PLACES:
			press(rooms,ROOMS.get(key,key),go_inside.bind(key))

	title("날씨")
	var skies := row()
	for key: String in SKIES:
		choice(skies,SKIES[key],func() -> bool: return town.weather.kind==key,set_sky.bind(key))
	slide("비 세기",0.,1.,.05,func() -> float: return town.weather.pour,func(value: float) -> void:
		town.weather.steady_pour = true
		town.weather.pour = value
		if town.fresh_look:
			town.fresh_look.air.set_pour(value))
	slide("바람 (m/s)",0.,15.,.5,func() -> float: return town.weather.wind,func(value: float) -> void:
		var from: float = HareWeather.KINDS[town.weather.kind].from
		town.weather.steady_wind = Vector2(value,from)
		town.weather.wind = value)
	press(row(),"비와 바람을 날씨에 맡기기",func() -> void:
		town.weather.steady_pour = false
		town.weather.steady_wind = Vector2(-1,0)
		town.weather.settle())

	title("시간")
	var times := row()
	for key: String in TIMES:
		choice(times,key,func() -> bool: return absf(town.sky.hour-TIMES[key])<.05,func() -> void: town.sky.set_hour(TIMES[key],true))
	choice(times,"날씨대로",func() -> bool: return town.sky.hour<0.,func() -> void:
		town.sky.day_minutes = 0.
		town.sky.set_hour(-1.,true))
	slide("시각",0.,23.9,.1,func() -> float: return town.sky.hour if town.sky.hour>=0. else 12.,func(value: float) -> void: town.sky.set_hour(value,true))
	tick(list,"시간 흐르게 (하루 20분)",func() -> bool: return town.sky.day_minutes>0.,func(on: bool) -> void:
		town.sky.day_minutes = 20. if on else 0.
		if on and town.sky.hour<0.:
			town.sky.set_hour(12.,true))

	title("조작")
	var keys := Label.new()
	keys.text = "WASD 걷기 · 마우스 둘러보기 · E 앉기와 문\nF1 이나 바깥을 누르면 닫고 다시 걷기"
	keys.modulate.a = .7
	list.add_child(keys)

func title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",Color("f0c88a"))
	list.add_child(label)

func row(text := "") -> HFlowContainer:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation",5)
	line.add_theme_constant_override("v_separation",5)
	list.add_child(line)
	if text!="":
		var label := Label.new()
		label.text = text
		label.custom_minimum_size.x = 104
		line.add_child(label)
	return line

# 방향키와 띄어쓰기는 걷는 데 쓰므로 단추가 초점을 잡지 않는다.
func press(line: Control,text: String,act: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(act)
	line.add_child(button)
	return button

func choice(line: Control,text: String,now: Callable,act: Callable) -> void:
	var button := press(line,text,act)
	button.toggle_mode = true
	button.pressed.connect(sync)
	links.append(func() -> void: button.set_pressed_no_signal(now.call()))

func tick(line: Control,text: String,now: Callable,act: Callable) -> void:
	var box := CheckBox.new()
	box.text = text
	box.focus_mode = Control.FOCUS_NONE
	box.toggled.connect(act)
	line.add_child(box)
	links.append(func() -> void: box.set_pressed_no_signal(now.call()))

func slide(text: String,low: float,high: float,step: float,now: Callable,act: Callable) -> void:
	var line := HBoxContainer.new()
	var label := Label.new()
	label.custom_minimum_size.x = 132
	line.add_child(label)
	var bar := HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.focus_mode = Control.FOCUS_NONE
	bar.scrollable = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value_changed.connect(act)
	line.add_child(bar)
	list.add_child(line)
	links.append(func() -> void:
		bar.set_value_no_signal(now.call())
		label.text = "%s  %.1f" % [text,now.call()] if step<.5 and high>1. or step>=.5 else "%s  %.2f" % [text,now.call()])

func sync() -> void:
	for link in links:
		link.call()

func show_page(on: bool) -> void:
	opened = on
	page.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),on or keep_strip)
	if on:
		sync()

func _input(event: InputEvent) -> void:
	if town.preview or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode==KEY_F1:
		show_page(not opened)
	elif event.keycode==KEY_F2:
		shoot()

func _process(delta: float) -> void:
	visible = not town.preview and not shooting
	if not visible:
		return
	slowest = maxf(slowest,delta)
	told -= delta
	notice.visible = told>0.
	since += delta
	if since<.25:
		return
	since = 0.
	# 큰 화면에서는 글씨도 함께 키운다.
	var window := get_viewport().get_visible_rect().size
	var big := clampf(window.y/900.,1.,2.4)
	page.scale = Vector2.ONE*big
	page.size = window/big
	for label: Label in [strip,notice]:
		label.scale = page.scale
	strip.position = Vector2(12,12)
	notice.position = Vector2(window.x-notice.size.x*big-12,12)
	strip.visible = keep_strip and not opened
	if strip.visible:
		strip.text = speed()
	if opened:
		sync()
		report.text = "%s\n%s · %s" % [speed(),RenderingServer.get_video_adapter_name(),"%d×%d" % [window.x,window.y]]
		place.text = where()
	slowest = 0.

func speed() -> String:
	var view := get_viewport().get_viewport_rid()
	return "초당 %d장 · 한 장 %.1fms (가장 느린 것 %.1f)\n그래픽카드 %.1fms · 그래픽 메모리 %.2fGB\n그리기 %d번 · 삼각형 %.1f백만" % [
		Engine.get_frames_per_second(),1000./maxf(1.,Engine.get_frames_per_second()),slowest*1000.,
		RenderingServer.viewport_get_measured_render_time_gpu(view),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1073741824.,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1e6]

## 지금 자리와 보는 쪽, 날씨. 고칠 곳을 알릴 때 그대로 붙인다.
func where() -> String:
	var at: Vector3 = town.walker.eye
	var turn: Vector3 = town.camera.rotation_degrees
	var inside: String = " · 실내 "+ROOMS.get(town.rooms.place,town.rooms.place) if town.rooms and town.rooms.inside() else ""
	return "자리 (%.1f, %.1f, %.1f) · 방위 %d · 위아래 %d\n%s%s%s" % [at.x,town.walker.foot_y,at.z,roundi(fposmod(-turn.y,360.)),roundi(turn.x),
		SKIES.get(town.weather.kind,town.weather.kind)," %.1f시" % town.sky.hour if town.sky.hour>=0. else "",inside]

func tell(text: String,time := 4.) -> void:
	notice.text = text
	notice.reset_size()
	told = time

# 문을 드나드는 동안에는 옮기지 않는다.
func can_move() -> bool:
	return not (town.rooms and town.rooms.busy)

func go(key: String) -> void:
	if not can_move():
		return
	var spot: Array = SPOTS[key]
	var at := free_spot(spot[0])
	if not at.is_finite():
		tell("설 자리를 찾지 못했습니다: "+key)
		return
	# 방에서 나오고 벤치에서 일어난 뒤 옮긴다.
	town.reset()
	var walker: Walk = town.walker
	walker.foot_y = walker.height_at(at)
	walker.eye = Vector3(at.x,walker.foot_y+Walk.EYE,at.y)
	town.previous_eye = walker.eye
	town.camera.position = walker.eye
	town.camera.rotation = Vector3(deg_to_rad(spot[2]),-deg_to_rad(spot[1]),0)

func go_inside(key: String) -> void:
	if not can_move():
		return
	town.reset()
	town.rooms.enter(key)

func free_spot(near: Vector2) -> Vector2:
	for ring in 13:
		for i in maxi(1,ring*6):
			var at := near+Vector2.from_angle(TAU*i/maxi(1,ring*6))*ring*.25
			if is_finite(town.walker.height_at(at)) and not town.walker.near_obstacle(at):
				return at
	return Vector2.INF

# 기다리지 않고 볼 수 있게 하늘과 바람, 젖은 정도를 한 번에 바꾼다.
func set_sky(kind: String) -> void:
	town.set_weather(kind)
	town.weather.settle()
	town.sky.turn(town.sky.index,true)
	if town.fresh_look:
		town.fresh_look.air.set_pour(town.weather.pour)

func mood(on: bool,part: String) -> void:
	var parts := HareAir.wanted
	if on and part not in parts:
		parts.append(part)
	elif not on and part in parts:
		parts.remove_at(parts.find(part))
	HareAir.wanted = parts
	if town.fresh_look:
		town.fresh_look.air.show_part(part,on)

## 그래픽카드에 남은 메모리(GB). 다른 앱이 쓰는 몫까지 빼야 해서 엔비디아 도구에 묻는다. 모르면 -1
func room_left() -> float:
	var out := []
	if OS.execute("nvidia-smi",["--query-gpu=memory.free","--format=csv,noheader,nounits"],out)!=0 or out.is_empty():
		return -1.
	var line: String = out[0].strip_edges().get_slice("\n",0)
	return line.to_float()/1024. if line.is_valid_float() else -1.

## 화면을 그릴 판에 드는 메모리(GB)의 어림. 점 하나에 다듬기 한 겹마다 16바이트, 겹과 상관없이 40바이트로 셈한다.
func canvas_cost(scale: float,edge: int) -> float:
	var size := get_viewport().get_visible_rect().size
	return size.x*size.y*scale*scale*((1<<edge)*16.+40.)/1073741824.

## 그리는 크기와 다듬기를 바꾼다. 음수면 지금 값을 둔다. 메모리가 모자랄 것 같으면 먼저 알리고 바꾸지 않는다.
func raise(scale: float,edge: int) -> bool:
	var view := get_viewport()
	if scale<0.:
		scale = view.scaling_3d_scale
	if edge<0:
		edge = view.msaa_3d
	var more := canvas_cost(scale,edge)-canvas_cost(view.scaling_3d_scale,view.msaa_3d)
	var now := Time.get_ticks_msec()*.001
	if more>0. and not (warned==[scale,edge] and now-warned_at<8.):
		var left := room_left()
		if left>=0. and left-more<SPARE:
			warned = [scale,edge]
			warned_at = now
			tell("그래픽 메모리가 모자라 게임이 멈출 수 있습니다\n남은 것 %.1fGB · 더 드는 것 약 %.1fGB\n그래도 올리려면 8초 안에 한 번 더 누르세요" % [left,more],8.)
			return false
	if not warned.is_empty():
		told = 0.
	warned = []
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale<1. else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = scale
	view.msaa_3d = edge as Viewport.MSAA
	return true

## 고화질부터 한 칸씩 올린다. 올릴 때마다 속도와 메모리를 보고 정할 수 있다.
func step_up() -> void:
	if not town.fine_detail:
		town.set_fine_detail(true)
		tell("고화질을 켰습니다")
		return
	var view := get_viewport()
	var now := canvas_cost(view.scaling_3d_scale,view.msaa_3d)
	for step: Array in STEPS:
		if canvas_cost(step[0],step[1])>now*1.01:
			if raise(step[0],step[1]):
				tell("그리는 크기 %s배 · 다듬기 %d배" % [str(step[0]).trim_suffix(".0"),1<<int(step[1])])
			return
	tell("더 올릴 단계가 없습니다")

## 있는 효과를 모두 켜고 그리는 크기와 다듬기를 끝까지 올린다. 메모리가 모자라면 고화질까지만 켜고 알린다.
func best() -> void:
	effects(true)
	town.finest = true
	town.set_compact_shadows(false)
	town.set_fine_detail(true)
	raise(2.,Viewport.MSAA_8X)
	get_viewport().screen_space_aa = first.fxaa

func light() -> void:
	town.finest = first.finest
	town.set_fine_detail(false)
	town.set_compact_shadows(true)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.
	get_viewport().msaa_3d = Viewport.MSAA_2X

func restore() -> void:
	effects(true)
	town.finest = first.finest
	# 껐다 켜야 직접 고른 크기와 다듬기까지 돌아온다.
	town.set_fine_detail(not first.fine)
	town.set_fine_detail(first.fine)
	town.set_compact_shadows(first.compact)
	get_viewport().screen_space_aa = first.fxaa

func effects(on: bool) -> void:
	if not town.fresh_look:
		town.toggle_look()
	for part: String in HareAir.NAMES:
		mood(on,part)
	if HareLook.deep:
		town.fresh_look.depth(on)
	if town.sunbeams:
		town.sunbeams.visible = on

static func folder() -> String:
	var at := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if at=="":
		at = OS.get_user_data_dir()
	at = at.path_join("hare-tokidoki-ame")
	DirAccess.make_dir_recursive_absolute(at)
	return at

## 이 창을 빼고 화면을 저장한다. 자리와 날씨는 같은 이름의 글 파일에 적는다.
func shoot() -> void:
	if shooting:
		return
	shooting = true
	hide()
	for i in 2:
		await RenderingServer.frame_post_draw
	var name := Time.get_datetime_string_from_system().replace(":","").replace("T","_")
	var path := folder().path_join(name+".png")
	var done := get_viewport().get_texture().get_image().save_png(path)
	var note := FileAccess.open(path.get_basename()+".txt",FileAccess.WRITE)
	if note:
		note.store_string(where()+"\n"+speed()+"\n")
	shooting = false
	tell("저장했습니다  "+path if done==OK else "저장하지 못했습니다  "+path,6.)
