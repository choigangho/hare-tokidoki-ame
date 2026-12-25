extends SceneTree
## 색만 있는 면을 뽑는다. 화면 없이(--headless) 켜면 MultiMesh 자리를 못 읽어 넓이가 틀리므로 이렇게 켠다.
## xvfb-run -a godot --path game --rendering-method gl_compatibility --rendering-driver opengl3 --script res://tests/Plain.gd -- --points 자리.txt --out 목록.tsv
## 자리마다 25 m 안의 면이 눈에 차지하는 크기(입체각)를 더한다. 가림은 셈하지 않는다.
const REACH := 25.
var eyes := PackedVector3Array()
var names: PackedStringArray = []
var rows: Dictionary = {}

func _initialize() -> void:
	begin.call_deferred()

func option(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	return args[args.find(flag)+1]

func begin() -> void:
	RenderingServer.render_loop_enabled = false
	var town: Node3D = load("res://world/Town.gd").new()
	root.add_child(town)
	for line in FileAccess.get_file_as_string(option("--points")).split("\n",false):
		var p := line.split(" ")
		var at := Vector2(float(p[2]),float(p[3]))
		var y: float = town.walker.height_at(at)
		if not is_finite(y):
			for i in 48:
				y = town.walker.height_at(at+Vector2.from_angle(TAU*i/12.)*(1+i/12)*.5)
				if is_finite(y):
					break
		if is_finite(y):
			eyes.append(Vector3(at.x,y+1.6,at.y))
			names.append(p[0])
	for g: GeometryInstance3D in town.find_children("*","GeometryInstance3D",true,false):
		if not g.is_visible_in_tree():
			continue
		if g is MeshInstance3D and g.mesh:
			look(g,g.mesh,[g.global_transform])
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			var all: Array = []
			for i in g.multimesh.instance_count:
				all.append(g.global_transform*g.multimesh.get_instance_transform(i))
			look(g,g.multimesh.mesh,all)
	var out := FileAccess.open(option("--out"),FileAccess.WRITE)
	for key: Array in rows:
		var r: Dictionary = rows[key]
		var best := ""
		var top := 0.
		for i: int in r.by:
			if r.by[i]>top:
				top = r.by[i]
				best = names[i]
		out.store_line("\t".join([key[0],key[1],key[2],"%.4f"%r.seen,"%.2f"%r.area,best,"%.4f"%top,r.by.size(),r.node]))
	out.close()
	OS.kill(OS.get_process_id())

func owner_of(n: Node) -> String:
	while n:
		if n.get_script():
			return n.get_script().resource_path.get_file()
		n = n.get_parent()
	return "-"

func kind_of(m: Material) -> String:
	if m is StandardMaterial3D:
		if m.transparency!=0 or m.emission_enabled:
			return ""
		return "std+tex" if m.albedo_texture else "std" + (" vertex" if m.vertex_color_use_as_albedo else "")
	if m is ShaderMaterial and m.shader:
		var code: String = m.shader.code
		if "void finish_surface" in code or "Finish.gdshaderinc" in code:
			code = code.replace("#include \"res://shaders/Finish.gdshaderinc\"","")
		var surf := code.contains("uniform vec4 tint") and code.contains("dent_depth")
		if surf:
			return "std+tex" if code.contains("#define SKIN") else "std vertex" if m.get_shader_parameter("vertex_tint") else "std"
		var at := code.find("shader_type")
		return "shader %d" % hash(code)+(" tex" if code.contains("sampler2D") else " plain") if at>=0 else ""
	return "none" if not m else ""

func tone(m: Material) -> String:
	if m is StandardMaterial3D:
		return "%s r%.2f m%.1f" % [m.albedo_color.to_html(false),m.roughness,m.metallic]
	if m is ShaderMaterial:
		var t: Variant = m.get_shader_parameter("tint")
		return "%s r%s m%s %s" % [(t as Color).to_html(false) if t is Color else str(t),m.get_shader_parameter("rough"),m.get_shader_parameter("metal"),m.shader.resource_path.get_file()]
	return "-"

func look(g: GeometryInstance3D,mesh: Mesh,places: Array) -> void:
	var near: Array = []
	for t: Transform3D in places:
		var box := t*mesh.get_aabb()
		var hits: Array = []
		for i in eyes.size():
			var q := eyes[i].clamp(box.position,box.end)
			if q.distance_to(eyes[i])<REACH:
				hits.append(i)
		if hits:
			near.append([t,hits])
	if not near:
		return
	for s in mesh.get_surface_count():
		var m: Material = g.material_override
		if not m:
			m = g.get_active_material(s) if g is MeshInstance3D else mesh.surface_get_material(s)
		var kind := kind_of(m)
		if kind=="" or kind.ends_with("tex"):
			continue
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[0]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var count := idx.size()/3
		var step := maxi(1,count/400)
		var key := [owner_of(g),kind,tone(m)]
		if not rows.has(key):
			rows[key] = {"seen":0.,"area":0.,"by":{},"node":str(g.name)}
		var r: Dictionary = rows[key]
		for item: Array in near:
			var t: Transform3D = item[0]
			for k in range(0,count,step):
				var p := t*v[idx[k*3]]
				var q := t*v[idx[k*3+1]]
				var w := t*v[idx[k*3+2]]
				var c := (q-p).cross(w-p)*.5*step
				var mid := (p+q+w)/3.
				r.area += c.length()
				for i: int in item[1]:
					var d := eyes[i]-mid
					var l := maxf(d.length(),1.)
					if l>REACH:
						continue
					# 앞면은 시계 방향이라 법선이 반대다.
					var face := -c.dot(d)/(l*l*l)
					if face>0.:
						r.seen += face
						r.by[i] = r.by.get(i,0.)+face
