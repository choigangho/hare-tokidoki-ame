extends RefCounted
## 단 끝에 모인 마른 잎과 잔돌. 난간이나 보행 충돌에는 포함하지 않는다.
var rng := RandomNumberGenerator.new()
var batches: Dictionary = {}
const TINT := ["a28a4b","866a3e","947549","716738","987049","686838"]

func scatter(lips: Array,ground: Callable) -> void:
	for row: Array in lips:
		var a := Vector3(row[0],row[2],-row[1])
		var b := Vector3(row[3],row[5],-row[4])
		var uphill := Vector3(row[6],0,-row[7])
		# 같은 나무 밑의 연속한 몇 단에 몰리도록 한다.
		rng.seed = hash(a)
		var shade := sin(a.x*.95+a.z*.47)+cos(a.z*1.32-a.x*.26)
		if shade<-.52 or rng.randf()>.66:
			continue
		var toward := a.direction_to(b)
		if rng.randf()<.5:
			a = b
			toward = -toward
		var offset := rng.randf_range(.11,.29)
		for j in range(rng.randi_range(3,8)):
			var across := clampf(rng.randfn(offset,.117),.1,.63)
			var at := a+toward*across+uphill*rng.randf_range(.156,.26)
			var ok := true
			for depth: float in [-.04,0.,.04]:
				var test := at+uphill*depth
				var h: float = ground.call(Vector2(test.x,test.z))
				if not is_finite(h) or absf(h-at.y)>.012:
					ok = false
					break
			if not ok:
				continue
			deposit(at)

# 울타리 아래와 길가에 몰린 잎. 가운데 통행선과 배수로는 비운다.
func verge(frame: Transform3D,ground: Callable) -> void:
	if not ground.is_valid():
		return
	rng.seed = hash(frame.origin)
	for i in 140:
		var x := rng.randf_range(1.17,5.92)
		var z := .16+absf(rng.randfn(0.,.18))
		if i%4==0:
			z = 1.63-z
		if z<.59 and (absf(x-3.46)<.2 or absf(x-4.98)<.2):
			continue
		var at := frame*Vector3(x,0,z)
		var height: float = ground.call(Vector2(at.x,at.z))
		if is_finite(height) and absf(height-at.y)<.5:
			at.y = height
			deposit(at)

func deposit(at: Vector3) -> void:
	var tile := Vector2i(floori(at.x/32.),floori(at.z/32.))
	if not batches.has(tile):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[tile] = surface
	var batch: SurfaceTool = batches[tile]
	var dry := rng.randf()<.58
	var tint := Color(TINT[rng.randi_range(0,TINT.size()-1)] if dry else "736754").srgb_to_linear()
	var axis := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
	var crosswise := axis.cross(Vector3.UP)
	var radius := rng.randf_range(.027,.054) if dry else rng.randf_range(.006,.016)
	var width := radius*(rng.randf_range(.33,.63) if dry else .84)
	var anchor := at+Vector3.UP*rng.randf_range(.002,.0038)
	var peak := anchor+Vector3.UP*(radius*.21 if dry else width*.75)
	for side: float in [-1.,1.]:
		var edge := [anchor-axis*radius,anchor-axis*radius*.39+crosswise*width*side,
			anchor+axis*radius*.3+crosswise*width*.83*side,anchor+axis*radius+Vector3.UP*radius*.13]
		for k in range(3):
			var u: Vector3 = edge[k]
			var v: Vector3 = edge[k+1]
			var n := (u-peak).cross(v-peak).normalized()
			batch.set_normal(n*side)
			batch.set_color(tint.lightened(.028))
			batch.add_vertex(peak)
			batch.set_color(tint.darkened(.22))
			batch.add_vertex(u if side<0 else v)
			batch.add_vertex(v if side<0 else u)

func finish(parent: Node) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.roughness = .96
	for batch: SurfaceTool in batches.values():
		batch.set_material(mat)
		var node := MeshInstance3D.new()
		node.mesh = batch.commit()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 23.
		node.visibility_range_end_margin = 3.
		parent.add_child(node)
