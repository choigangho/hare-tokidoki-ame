extends "res://world/buildings/Shop.gd"
## B2559의 블라인드 앞. 기와 처마와 염색 가게를 피해 기존 첫 네 칸에만 놓는다.
const Fish := preload("res://world/nature/Goldfish.gd")
const FRAME := "413833"
const OAK := "886145"
const JADE := "345b56"
const LIGHT := "f9edc3"
const RED := "a44332"
var cases: Array[Vector2] = [Vector2(2.365,4.11)]

func part_material(tint: String) -> Material:
	if timber and tint in [FRAME,OAK]:
		return joinery(tint)
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in [LIGHT,PAPER,RED]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .95 if tint==LIGHT else .48
	return mat

func build(house: Dictionary) -> void:
	var a: Array = house.poly[0]
	var b: Array = house.poly[3]
	position = Vector3(a[0],house.z,-float(a[1]))
	var axis := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	load_type()
	piece(Vector3(2.365,1.57,.076),Vector3(4.16,2.3,.045),FRAME)
	piece(Vector3(2.365,.29,.205),Vector3(4.12,.79,.331),FRAME)
	for i in range(28):
		piece(Vector3(.38+i*.147,.293,.375),Vector3(.139,.735,.019),OAK if i%4 else "74523e")
	piece(Vector3(2.365,1.133,.211),Vector3(.079,.81,.38),FRAME)
	for x: float in [.326,4.404]:
		piece(Vector3(x,1.54,.211),Vector3(.079,2.35,.38),FRAME)
	for y: float in [.694,1.565,2.34,2.68]:
		piece(Vector3(2.365,y,.234),Vector3(4.18,.081,.408),OAK)
	piece(Vector3(2.365,1.95,.147),Vector3(4.09,.69,.054),"604334")
	for j in range(16):
		piece(Vector3(.446+.256*j,1.95,.183),Vector3(.247,.69,.021),OAK)
		piece(Vector3(.446+.256*j,2.505,.184),Vector3(.021,.24,.029),JADE)
	piece(Vector3(2.365,2.505,.148),Vector3(4.09,.256,.041),PAPER)
	piece(Vector3(2.365,1.965,.263),Vector3(2.91,.594,.086),FRAME)
	piece(Vector3(2.365,1.965,.314),Vector3(2.83,.526,.027),PAPER)
	letter("み な と 金 魚 店",Vector3(2.365,1.97,.337),.332,RED)
	for x: float in [.66,4.07]:
		piece(Vector3(x,1.985,.27),Vector3(.22,.49,.062),JADE)
		letter("め\nだ\nか" if x<1. else "水\n草",Vector3(x,1.985,.308),.111,PAPER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2559
	for x: float in Fish.CENTERS:
		tank(x,rng)
	var fish := Fish.new()
	add_child(fish)
	fish.build()
	finish_parts()
	for node in get_children():
		if node is MultiMeshInstance3D and node!=fish:
			node.visibility_range_end = 53.

func tank(cx: float,rng: RandomNumberGenerator) -> void:
	var panel := QuadMesh.new()
	panel.size = Vector2(1.94,.794)
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/FishTank.gdshader")
	panel.material = water
	var back := MeshInstance3D.new()
	back.mesh = panel
	back.position = Vector3(cx,1.13,.105)
	back.visibility_range_end = 53.
	add_child(back)
	for dx: float in [-.96,.96]:
		piece(Vector3(cx+dx,1.13,.237),Vector3(.049,.805,.29),JADE)
	piece(Vector3(cx,1.512,.232),Vector3(1.88,.022,.071),LIGHT)
	piece(Vector3(cx,1.479,.365),Vector3(1.88,.009,.01),"9ed8bd")
	riverbed(cx,rng)
	var pane := MeshInstance3D.new()
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.34,.78,.76,.09)
	glass.roughness = .15
	pane.mesh = panel
	pane.material_override = glass
	pane.position = Vector3(cx,1.13,.386)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.visibility_range_end = 28.
	add_child(pane)

func riverbed(cx: float,rng: RandomNumberGenerator) -> void:
	var gravel := MultiMeshInstance3D.new()
	var stone := SphereMesh.new()
	stone.radius = 1.
	stone.height = 2.
	stone.radial_segments = 8
	stone.rings = 4
	var clay := StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = .84
	stone.material = clay
	var pebbles := MultiMesh.new()
	pebbles.transform_format = MultiMesh.TRANSFORM_3D
	pebbles.use_colors = true
	pebbles.mesh = stone
	pebbles.instance_count = 230
	for i in range(pebbles.instance_count):
		var p := Vector3(cx+rng.randf_range(-.91,.91),rng.randf_range(.73,.747),rng.randf_range(.142,.34))
		var turn := Basis(Vector3.UP,rng.randf()*PI)
		var radii := Vector3(.042,rng.randf_range(.013,.029),rng.randf_range(.022,.039))
		pebbles.set_instance_transform(i,Transform3D(turn*Basis.from_scale(radii),p))
		pebbles.set_instance_color(i,Color("695349").lerp(Color("e2ce98"),rng.randf()))
	gravel.multimesh = pebbles
	gravel.visibility_range_end = 18.
	gravel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gravel)
	# 긴 잎은 중앙의 물고기 동선 바깥에 둔다.
	var weed := SurfaceTool.new()
	weed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(32):
		var x := cx+(-.85 if i<16 else .85)+rng.randf_range(-.053,.053)
		var foot := Vector3(x,.733,rng.randf_range(.16,.32))
		var reach := rng.randf_range(.13,.49)
		var phase := rng.randf()*TAU
		var tint := Color("17644c").lerp(Color("96bd48"),rng.randf())
		var last := foot
		var half := Vector3.RIGHT*.003
		for j in range(1,13):
			var t := j/12.
			var tip := foot+Vector3(.047*t*sin(t*7.+phase),reach*t,.015*sin(t*8.+phase))
			var edge := Vector3.RIGHT.rotated(Vector3.UP,sin(phase+t*6.))*(.014*sin(PI*t)+.001)
			weed.set_color(tint.darkened(.63*(1.-t)))
			for pt: Vector3 in [last-half,last+half,tip+edge,last-half,tip+edge,tip-edge]:
				weed.add_vertex(pt)
			half = edge
			last = tip
	var plant := MeshInstance3D.new()
	plant.mesh = weed.commit()
	var leaf := StandardMaterial3D.new()
	leaf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf.vertex_color_use_as_albedo = true
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	plant.material_override = leaf
	plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plant.visibility_range_end = 28.
	add_child(plant)
