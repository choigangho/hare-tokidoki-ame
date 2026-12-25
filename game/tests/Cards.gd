extends SceneTree
## 숲의 나무를 열두 방위와 네 높이에서 찍는다. 먼 나무는 모형 대신 이 그림을 세운다(world/nature/Cards.gd).
## tools/cards/cards.py 가 켜고, 나온 그림을 한 장으로 묶는다. 그래픽카드가 없어도 되지만 화면(xvfb)은 있어야 한다.
## --out 폴더 [--kinds oak0,oak1] / --press 폴더 (묶은 그림을 BC7 로 압축해 generated/pictures 에 둔다)
const KINDS := ["oak0","oak1","oak2","oak3","matsu0","matsu1","sugi0","sugi2","shii0","shii1","momiji0","momiji1","young0","young1"]
## 한 칸을 몇 배로 크게 찍어 줄일지
const FINE := 2
# 재질의 무늬 셈이 끝난 뒤에 이어 붙인다. 0 은 색, 1 은 면의 방향과 깊이, 2 는 그늘과 잎의 얇기
const CURVE := "vec4 card_light(vec4 c) { return vec4(mix(c.rgb/12.92,pow((c.rgb+.055)/1.055,vec3(2.4)),step(.04045,c.rgb)),c.a); }\n"
const TAIL := "
	vec3 said = ALBEDO;
	if (card_part==1) said = vec3(normalize(NORMAL).xy*.5+.5,clamp((VERTEX.z+card_reach*2.)/card_reach*.5+.5,0.,1.));
	if (card_part==2) said = vec3(AO,card_leaf,clamp(dot(card_back,vec3(1.))/max(dot(ALBEDO,vec3(1.5,1.35,.55)),.001)/mix(.55,1.,AO)*.4,0.,1.));
	if (card_part==0) said = mix(said*12.92,1.055*pow(max(said,vec3(0.)),vec3(1./2.4))-.055,step(.0031308,said));
	ALBEDO = said;
"

func _initialize() -> void:
	call_deferred("run")

func option(flag: String,fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(flag)
	return args[i+1] if i>=0 and i+1<args.size() else fallback

func bare(source: ShaderMaterial,leaf: bool) -> ShaderMaterial:
	var code := source.shader.code
	var mode := code.find("render_mode")
	code = code.replace("render_mode ","render_mode unshaded, ") if mode>=0 else code.replace("shader_type spatial;","shader_type spatial;\nrender_mode unshaded;")
	code = code.replace("void vertex()","uniform int card_part = 0;\nuniform float card_reach = 1.;\nuniform float card_leaf = 0.;\nvoid vertex()")
	# 비스듬한 면을 곱게 읽는 거르개는 그래픽카드 없이 돌릴 때 몇 배 느리다. 크게 찍어 줄이므로 필요 없다.
	code = code.replace("_anisotropic","").replace("BACKLIGHT","card_back").replace("void fragment() {","void fragment() {\n\tvec3 card_back = vec3(0.);")
	# 이 화면에서는 엔진이 색을 눈에 맞춘 값 그대로 다룬다. 게임처럼 빛의 양으로 바꿔 셈한 뒤 되돌려 담는다.
	for sample in ["texture(foliage,UV)","texture(bark,UV)","three(bark,place*1.3,w)","three(moss,place*2.6,w)"]:
		code = code.replace(sample,"card_light("+sample+")")
	code = code.replace("void vertex()",CURVE+"void vertex()")
	var end := code.rfind("}")
	var made := Shader.new()
	made.code = code.substr(0,end)+TAIL+code.substr(end)
	var coat := source.duplicate() as ShaderMaterial
	coat.shader = made
	coat.set_shader_parameter("bend",0.)
	coat.set_shader_parameter("tint",(source.get_shader_parameter("tint") as Color).srgb_to_linear())
	coat.set_shader_parameter("card_leaf",1. if leaf else 0.)
	return coat

func press(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(HarePictures.STORE)
	for name in DirAccess.get_files_at(folder):
		if not name.ends_with(".png"):
			continue
		var store := FileAccess.get_md5(folder.path_join(name))
		if FileAccess.file_exists(HarePictures.STORE+store):
			continue
		var image := Image.load_from_file(folder.path_join(name))
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		if not HarePictures.store_away(store,image):
			push_error("[cards] 압축하지 못함 "+name)
	quit()

func run() -> void:
	if option("--press","")!="":
		press(option("--press",""))
		return
	var out := option("--out","")
	DirAccess.make_dir_recursive_absolute(out)
	root.disable_3d = true
	var room := SubViewport.new()
	room.own_world_3d = true
	room.transparent_bg = true
	room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(room)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.keep_aspect = Camera3D.KEEP_HEIGHT
	room.add_child(eye)
	var thing := MeshInstance3D.new()
	room.add_child(thing)
	var grove := HareGrove.new()
	var only := option("--kinds","")
	var notes := {}
	for kind: String in (Array(only.split(",")) if only!="" else KINDS):
		var mesh := grove.model(kind)
		var middle := mesh.get_aabb().get_center()
		var points := PackedVector3Array()
		for i in mesh.get_surface_count():
			points.append_array(mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
		# 칸의 반 폭, 반 높이, 가운데에서 가장 먼 거리. 어느 방위에서도 들어온다.
		var wide := 0.
		var tall := 0.
		var reach := 0.
		for p in points:
			var q := p-middle
			var flat := Vector2(q.x,q.z).length()
			wide = maxf(wide,flat)
			reach = maxf(reach,q.length())
			for row in HareCards.ROWS:
				var tip := deg_to_rad(HareCards.LOW+HareCards.STEP*row)
				tall = maxf(tall,absf(q.y)*cos(tip)+flat*absf(sin(tip)))
		var dense: float = HareCards.DENSE.get(kind.rstrip("0123456789"))
		# 둘레에 여덟 칸씩 비워 옆 그림이 번지지 않게 한다.
		var cell := Vector2i(ceili((wide*2.*dense+16.)/8.)*8,ceili((tall*2.*dense+16.)/8.)*8)
		wide = cell.x*.5/dense
		tall = cell.y*.5/dense
		var coats: Array[ShaderMaterial] = []
		for i in mesh.get_surface_count():
			var old := mesh.surface_get_material(i) as ShaderMaterial
			var coat := bare(old,old.shader.resource_path.get_file()=="GroveLeaf.gdshader")
			coat.set_shader_parameter("card_reach",reach)
			mesh.surface_set_material(i,coat)
			coats.append(coat)
		thing.mesh = mesh
		room.size = cell*FINE
		eye.size = tall*2.
		eye.near = reach*.5
		eye.far = reach*3.5
		for part in 3:
			for coat in coats:
				coat.set_shader_parameter("card_part",part)
			for row in HareCards.ROWS:
				for way in HareCards.WAYS:
					var tip := deg_to_rad(HareCards.LOW+HareCards.STEP*row)
					var turn := TAU*way/HareCards.WAYS
					var toward := Vector3(cos(tip)*cos(turn),sin(tip),cos(tip)*sin(turn))
					eye.look_at_from_position(middle+toward*reach*2.,middle)
					room.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
					room.get_texture().get_image().save_png(out.path_join("%s_%d_%d_%d.png" % [kind,part,row,way]))
		notes[kind] = {"middle":[middle.x,middle.y,middle.z],"half":[wide,tall,reach],"cell":[cell.x,cell.y]}
		print("[cards] ",kind," 칸 ",cell," 반지름 %.1f" % reach)
	FileAccess.open(out.path_join("cards.json"),FileAccess.WRITE).store_string(JSON.stringify(notes))
	grove.free()
	quit()
