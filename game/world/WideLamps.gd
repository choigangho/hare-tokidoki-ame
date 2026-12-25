class_name HareWideLamps extends Node3D
## 상점가의 형광등과 불 켠 가게 유리에서 나오는 넓은 빛. 점에서 나온 빛보다 벽 위쪽이 고르게 밝고 가까운 물건이 부드럽게 물든다.
## 고화질에서만 켜고, 그동안 지붕 밑의 점 등(arcade_lamps)은 끈다.
# 점 등에 곱하는 배수. 더 올리면 바닥이 사진보다 누렇게 뜬다.
const TUBE := 1.5
const SHOP := 2.
var town: Node3D
var on := false
# 이웃한 형광등을 몇 개씩 한 줄로 묶는지. 묶을수록 한 점에 닿는 등이 줄어 가볍다.
var bundle := 4
var tubes: Array[AreaLight3D] = []
var shops: Array[AreaLight3D] = []

func build(target: Node3D) -> void:
	town = target
	var arcade: Node3D = town.get_node_or_null("Arcade")
	if not arcade:
		return
	var row: Array[float] = []
	var at: float = arcade.WEST+2.2
	while at<arcade.EAST:
		row.append(at)
		at += arcade.LAMP_STEP
	for k in range(0,row.size(),bundle):
		var from: float = row[k]
		var to: float = row[mini(k+bundle,row.size())-1]
		var middle := (from+to)*.5
		for side: float in [-1.,1.]:
			var lean := -atan2(arcade.RIM-arcade.EAVE,(arcade.GLASS_N-arcade.NORTH) if side<0 else (arcade.GLASS_S-arcade.SOUTH))
			arcade.turn_at(from)
			var a: Vector3 = arcade.wall*arcade.under(from,side,.55,.13)
			arcade.turn_at(to)
			var b: Vector3 = arcade.wall*arcade.under(to,side,.55,.13)
			arcade.turn_at(middle)
			var turn: Basis = arcade.wall.basis*Basis(Vector3.RIGHT,lean)
			if (turn*Vector3.UP).y<0.:
				turn = turn*Basis(Vector3.RIGHT,PI)
			# 넓은 빛은 제 -Z 쪽을 비춘다.
			# 닿는 거리는 하나씩 비추던 때(11m)와 밝기가 같아지는 값이다.
			var tube := panel(Vector2(to-from+arcade.LAMP_LONG,.12),Transform3D(turn*Basis(Vector3.RIGHT,-PI*.5),(a+b)*.5),10.2)
			tube.set_meta("count",roundi((to-from)/arcade.LAMP_STEP)+1)
			tubes.append(tube)
	arcade.wall = arcade.straight
	for lit: Array in HareFinish.windows:
		var half: float = (lit[1] as Vector3).length()
		var side: Vector3 = lit[1]/half
		var pane := panel(Vector2(half,float(lit[2]))*2.,Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),lit[0]),7.)
		pane.light_color = Color("ffc68a")
		shops.append(pane)
	wear(false)

func panel(size: Vector2,place: Transform3D,reach: float) -> AreaLight3D:
	var pane := AreaLight3D.new()
	pane.area_size = size
	pane.area_range = reach
	pane.area_normalize_energy = true
	pane.light_specular = .5
	pane.shadow_enabled = false
	pane.distance_fade_enabled = true
	# 거리는 가운데에서 재므로 긴 줄은 반 길이만큼 더 멀리서 끈다.
	pane.distance_fade_begin = 32.+size.x*.5
	pane.distance_fade_length = 10.
	add_child(pane)
	pane.global_transform = place
	return pane

func wear(enabled: bool) -> void:
	on = enabled
	visible = on and not tubes.is_empty()
	for lamp: OmniLight3D in town.get_tree().get_nodes_in_group("arcade_lamps"):
		lamp.visible = not visible

## 점 등의 빛깔과 밝기, 가게 불의 세기를 따라간다.
func follow(lamp: OmniLight3D,glow: float) -> void:
	for tube in tubes:
		tube.light_color = lamp.light_color
		tube.light_energy = TUBE*lamp.light_energy*float(tube.get_meta("count"))
	for pane in shops:
		pane.light_energy = SHOP*glow
