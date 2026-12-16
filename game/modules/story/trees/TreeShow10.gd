extends Node3D
## 나무 견본 사진(마을 없이): 종·변형을 줄지어 세우고 정해 둔 자리에서 찍고 끝냄. 검사용.
##   godot --path . res://modules/story/trees/TreeShow10.tscn -- --show-out=/tmp/trees [--only=kusu,sakura] [--lod=1] [--wet=1]
## 줄: 종마다 한 줄(z), 변형은 x 로 나란히. 사진: 전체 1장 + 종마다 한 장(+ 가까이 줄기·잎).

var out := "/tmp/treeshow"
var only: Array = []
var lod := 0
var shots: Array = []      # [위치, 볼 점, 이름]
var cam: Camera3D
var t := 0.0
var k := -1


func _ready() -> void:
	var wet := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--show-out="): out = a.substr(11)
		elif a.begins_with("--only="): only = Array(a.substr(7).split(","))
		elif a.begins_with("--lod="): lod = int(a.substr(6))
		elif a.begins_with("--wet="): wet = float(a.substr(6))
	RenderingServer.global_shader_parameter_set("rain_wet", wet)
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	var sky := Sky.new(); var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.45, 0.58, 0.75); ps.sky_horizon_color = Color(0.78, 0.8, 0.8)
	ps.ground_horizon_color = Color(0.6, 0.6, 0.55); ps.ground_bottom_color = Color(0.3, 0.3, 0.27)
	sky.sky_material = ps
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-35), 0)
	sun.light_energy = 1.25; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.42, 0.4, 0.33); gm.roughness = 1.0
	g.material_override = gm; add_child(g)
	cam = Camera3D.new(); cam.fov = 55; cam.far = 600; add_child(cam)
	var man = U.json(Trees10.DIR + "trees.json")
	var tr := Trees10.new(); add_child(tr)
	var z := 0.0
	var all_min := Vector3(1e9, 0, 1e9); var all_max := Vector3(-1e9, 0, -1e9)
	for sp: String in man["species"]:
		if not only.is_empty() and not only.has(sp): continue
		tr._load_species(sp, String(man["species"][sp]["file"]))
		var vs: Array = man["species"][sp]["variants"]
		var maxR := 1.0; var maxH := 1.0
		for v: Dictionary in vs: maxR = maxf(maxR, float(v["R"])); maxH = maxf(maxH, float(v["H"]))
		z -= maxR + 1.5
		var x := 0.0
		for i in vs.size():
			var R := float(vs[i]["R"])
			x += R + 1.0
			var mi := MeshInstance3D.new()
			mi.mesh = tr._mesh.get("%s/v%d_lod%d" % [sp, i, lod])
			mi.position = Vector3(x, 0, z)
			add_child(mi)
			x += R + 1.0
		var c := Vector3(x * 0.5, maxH * 0.45, z)
		var dist := maxf(x * 0.75, maxH * 1.25) + 4.0
		shots.append([c + Vector3(0, maxH * 0.05, dist), c, sp])
		var v0 := vs[vs.size() - 1] as Dictionary
		var vx := x - float(v0["R"]) - 1.0
		shots.append([Vector3(vx + 1.2, 1.5, z + float(v0["R"]) * 0.2 + 3.5), Vector3(vx, minf(float(v0["H"]) * 0.35, 4.0), z), sp + "_under"])
		all_min = all_min.min(Vector3(0, 0, z - maxR)); all_max = all_max.max(Vector3(x, maxH, z + maxR))
		z -= maxR + 1.5
	var cc := (all_min + all_max) * 0.5
	shots.push_front([Vector3(cc.x - 20, 28, all_max.z + 35), cc, "all"])


func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	var n := floori((t - 1.0) / 1.2)
	if n >= shots.size(): get_tree().quit(); return
	if n != k:
		k = n
		cam.global_position = shots[n][0]
		cam.look_at(shots[n][1], Vector3.UP)
	var l := (t - 1.0) - n * 1.2
	if l > 0.9 and l - dt <= 0.9:
		var img := get_viewport().get_texture().get_image()
		img.save_png(out.path_join("%s.png" % shots[n][2]))
		print("[treeshow] ", shots[n][2])
