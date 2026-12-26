class_name HareDistricts extends Node3D
## 전체 마을을 48m 칸으로 그린다. 색은 굽는 단계에서 정점마다 담았다.
const PARTS := ["Land","Roads","Homes"]
const RANGE := {"Soil": 680.0, "Entry": 67.0, "Laundry": 67.0, "Appliance": 67.0, "Detail": 67.0, "Facade": 290.0, "Roof": 340.0, "Paving": 265.0, "Wall": 250.0}
const TEXTURES := {"Timber":"Concrete048", "School":"Concrete048", "Court":"Gravel023", "Shrine":"Concrete048", "Wall":"Concrete048", "Facade":"Plaster001", "Paving":"Concrete034", "Soil":"Ground037"}
var materials: Dictionary = {}
var pots := PackedVector3Array()
# 매미가 우는 녹나무 밑동
var camphors := PackedVector3Array()
# 잎에 비가 듣는 큰 나무의 밑동과 가지가 뻗은 반지름(m)
var crowns := PackedVector4Array()
const REACH := {"kusu":7.,"sakura":5.5,"kaki":2.4,"bamboo":1.6}
var contact_texture: Texture2D
var contact_map: Vector4
var signed_margin := false
var surfaces: Dictionary = {}
var cell_count := 0
# 한 번 읽은 나무. 심는 곳마다 다시 읽으면 잎 그림과 모양이 그만큼 겹쳐 올라간다.
var species_lods: Dictionary = {}
var local_folder := ""
# 구역만 세울 때 나무를 심을 둘레
var local_at := Vector2(94.,-72.)
var local_reach := 100.

func build() -> bool:
	var folder := ProjectSettings.globalize_path("res://generated/")
	var meshes := folder if local_folder.is_empty() else local_folder
	if not FileAccess.file_exists(folder+"trees.json"):
		return false
	for key: String in PARTS:
		if not FileAccess.file_exists(meshes.path_join(key+".glb")):
			push_warning("[town] 전체 마을 자료가 없어 첫 구역만 표시합니다. tools/world/bake.py 실행 필요")
			return false
	load_contact(folder+"contact.bin")
	for key: String in PARTS:
		if not read_part(meshes.path_join(key+".glb")):
			return false
	if not local_folder.is_empty() and FileAccess.file_exists(meshes.path_join("Coast.glb")):
		if not read_part(meshes.path_join("Coast.glb")):
			return false
	if local_folder.is_empty() and FileAccess.file_exists(folder+"Coast.glb"):
		read_part(folder+"Coast.glb")
		var water := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		# 실제 해안선 자료 밖에도 수평선까지 물빛을 잇는다.
		plane.size = Vector2(7400,7400)
		var channel := ShaderMaterial.new()
		channel.shader = preload("res://shaders/Channel.gdshader")
		var distance_map := gray_map("channel.bin","CH12",456)
		if distance_map:
			channel.set_shader_parameter("shore",distance_map)
		var relief := gray_map("relief.bin","RF12",456)
		if relief:
			channel.set_shader_parameter("relief",relief)
		channel.set_shader_parameter("ways",HareSwell.table())
		plane.material = channel
		water.name = "Sea"
		water.mesh = plane
		water.layers = HareCover.SEA
		water.position = Vector3(175,0.25,400)
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water)
		var ferry := preload("res://world/districts/harbor/Ferry.gd").new()
		ferry.name = "Ferry"
		add_child(ferry)
		ferry.build(channel)
		var tug := preload("res://world/districts/harbor/Tug.gd").new()
		tug.name = "Tug"
		add_child(tug)
		tug.build(channel)
	if local_folder.is_empty() and FileAccess.file_exists(folder+"EastPagoda.glb"):
		preload("res://world/districts/east/EastPagoda.gd").attach(self, folder+"EastPagoda.glb")
	grove(folder+"trees.json")
	print("[town] ", "전체 마을" if local_folder.is_empty() else "F6", " 묶음 ",cell_count)
	return true

func read_part(path: String) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("[town] 구역을 읽지 못함 " + path)
		return false
	var names: Array = state.json.meshes
	var meshes := state.get_meshes()
	for i in range(meshes.size()):
		var label: String = names[i].name
		var kind := label.get_slice("_",0)
		var node := MeshInstance3D.new()
		node.name = label
		node.mesh = (meshes[i] as GLTFMesh).mesh.get_mesh()
		if kind in ["Paving","Masonry","Soil"]:
			node.mesh = preload("res://world/districts/hillside/F6Section.gd").lower_surface(node.mesh)
		if kind in ["Body","Detail","Facade","Roof","Window","Wall","Appliance","Entry"]:
			node.mesh = preload("res://world/districts/west/SlopeHome.gd").strip(node.mesh)
		node.mesh = preload("res://world/districts/west/SlopeHome.gd").strip_porch(node.mesh)
		if kind!="Paving":
			# 흙은 길바닥 높이까지 남겨 구멍이 나지 않게 한다.
			node.mesh = preload("res://world/districts/west/SlopeHome.gd").strip_bank(node.mesh,29.95 if kind=="Soil" else 28.9)
		node.material_override = finish(kind)
		if label in ["Paving_3_-4","Paving_4_-4"]:
			preload("res://world/districts/west/SchoolSideGate.gd").pave(node,materials)
		node.visibility_range_end = RANGE.get(kind, 340.0)
		node.visibility_range_end_margin = 6.0
		if kind == "Coast":
			node.visibility_range_end = 2950.0
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind in ["Detail","Appliance"]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		cell_count += 1
	return true

func finish(kind: String) -> Material:
	if materials.has(kind):
		return materials[kind]
	if kind=="Entry":
		var entry := ShaderMaterial.new()
		entry.shader = preload("res://shaders/Entry.gdshader")
		entry.set_shader_parameter("timber",surface_texture("Wood098"))
		materials[kind] = entry
		return entry
	if kind=="Laundry":
		var cloth := ShaderMaterial.new()
		cloth.shader = preload("res://shaders/Laundry.gdshader")
		materials[kind] = cloth
		return cloth
	if kind=="Wharf":
		var wharf := ShaderMaterial.new()
		wharf.shader = preload("res://shaders/Wharf.gdshader")
		wharf.set_shader_parameter("stone",surface_texture("Concrete048"))
		wharf.set_shader_parameter("grit",surface_texture("Ground037"))
		materials[kind] = wharf
		return wharf
	if kind in ["QuayDeck","QuayBench"]:
		var quay := ShaderMaterial.new()
		quay.shader = preload("res://shaders/Quay.gdshader")
		quay.set_shader_parameter("seat",kind=="QuayBench")
		quay.set_shader_parameter("cement",surface_texture("Concrete048"))
		quay.set_shader_parameter("wood",surface_texture("Wood098"))
		quay.set_shader_parameter("soil",surface_texture("Ground037"))
		materials[kind] = quay
		return quay
	if kind=="Court":
		var court := ShaderMaterial.new()
		court.shader = preload("res://shaders/Court.gdshader")
		court.set_shader_parameter("gravel",surface_texture(TEXTURES.Court))
		court.set_shader_parameter("earth",surface_texture(TEXTURES.Soil))
		court.set_shader_parameter("grain",surface_texture("Concrete048"))
		materials[kind] = court
		return court
	if kind=="Ballast" and ballast_texture():
		var bed := ShaderMaterial.new()
		bed.shader = preload("res://shaders/TrackBed.gdshader")
		bed.set_shader_parameter("stones",ballast_texture())
		bed.set_shader_parameter("base",true)
		bed.set_shader_parameter("tone",Color(.70,.60,.52))
		materials[kind] = bed
		return bed
	if kind=="Coast":
		var coast := ShaderMaterial.new()
		coast.shader = preload("res://shaders/Coast.gdshader")
		var shade := gray_map("harbor.bin","HB12",1152)
		if shade:
			coast.set_shader_parameter("harbor",shade)
		var west := gray_map("west.bin","WR12",1024)
		if west:
			coast.set_shader_parameter("west",west)
		materials[kind] = coast
		return coast
	if contact_texture and kind in ["Paving","Soil"]:
		var ground := ShaderMaterial.new()
		ground.shader = preload("res://shaders/Ground.gdshader")
		ground.set_shader_parameter("contact_map",contact_map)
		ground.set_shader_parameter("soil",kind=="Soil")
		if kind=="Soil":
			ground.set_shader_parameter("bedrock",surface_texture("Rock020"))
			SandCourt.fit(ground)
			ground.set_shader_parameter("orchard_trail",PackedVector2Array(preload("res://world/districts/hillside/OrchardTrail.gd").LINE))
			ground.set_shader_parameter("chime_path",PackedVector2Array(preload("res://world/districts/west/ChimeLane.gd").PARK))
			ground.set_shader_parameter("park_trail",PackedVector2Array(preload("res://world/districts/west/RailShade.gd").PATH))
			ground.set_shader_parameter("station_path",PackedVector2Array(preload("res://world/districts/station/StationGarden.gd").TRAIL))
		if kind=="Paving":
			ground.set_shader_parameter("cement_tex",surface_texture("Concrete048"))
		ground.set_shader_parameter("contact_tex",contact_texture)
		ground.set_shader_parameter("signed_margin",signed_margin)
		ground.set_shader_parameter("earth_tex",surface_texture(TEXTURES.Soil))
		ground.set_shader_parameter("surface_tex",surface_texture(TEXTURES[kind]))
		if kind=="Paving" and FileAccess.file_exists(texture_path("Asphalt031")) and FileAccess.file_exists(texture_path("Asphalt026C")):
			ground.set_shader_parameter("asphalt",surface_texture("Asphalt031"))
			ground.set_shader_parameter("weathering",surface_texture("Asphalt026C"))
			ground.set_shader_parameter("has_asphalt",true)
			if HareScans.ready(["coarse_asphalt"]):
				ground.set_shader_parameter("scan_skin",HareScans.picture("coarse_asphalt","Color"))
				ground.set_shader_parameter("scan_dent",HareScans.picture("coarse_asphalt","NormalGL"))
				ground.set_shader_parameter("has_scan",true)
			if HareScans.ready(["pebbledash_dark"]):
				ground.set_shader_parameter("grit_skin",HareScans.picture("pebbledash_dark","Color"))
				ground.set_shader_parameter("grit_dent",HareScans.picture("pebbledash_dark","NormalGL"))
				ground.set_shader_parameter("has_grit",true)
		if kind=="Soil":
			var paths := gray_map("trail.bin","TR12",1040)
			if paths:
				ground.set_shader_parameter("trail",paths)
		materials[kind] = ground
		return ground
	if kind in ["Masonry","Blockwork"]:
		var stone := ShaderMaterial.new()
		stone.shader = preload("res://shaders/Blockwork.gdshader") if kind=="Blockwork" else preload("res://shaders/Masonry.gdshader")
		stone.set_shader_parameter("grain",surface_texture("Rock020"))
		materials[kind] = stone
		return stone
	if kind == "Drain":
		var drain := ShaderMaterial.new()
		drain.shader = preload("res://shaders/Drain.gdshader")
		drain.set_shader_parameter("grain",surface_texture("Concrete048"))
		materials[kind] = drain
		return drain
	if kind == "Stoop":
		var step := ShaderMaterial.new()
		step.shader = preload("res://shaders/Stoop.gdshader")
		step.set_shader_parameter("grain",surface_texture("Concrete048"))
		materials[kind] = step
		return step
	if kind == "Roof":
		var roof := ShaderMaterial.new()
		roof.shader = preload("res://shaders/Roof.gdshader")
		roof.set_shader_parameter("grain",surface_texture("Concrete048"))
		materials[kind] = roof
		return roof
	if kind == "Appliance":
		var plate := ShaderMaterial.new()
		plate.shader = preload("res://shaders/Appliance.gdshader")
		materials[kind] = plate
		return plate
	if kind == "Window":
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://shaders/Window.gdshader")
		var horizon := gray_map("window_view.bin","WV12",128)
		if horizon:
			glass.set_shader_parameter("skyline",horizon)
			glass.set_shader_parameter("rows",float(horizon.get_height()))
		HareInteriors.wire(glass)
		materials[kind] = glass
		return glass
	if kind == "Facade":
		var wall := ShaderMaterial.new()
		wall.shader = preload("res://shaders/Facade.gdshader")
		wall.set_shader_parameter("plaster",surface_texture("Plaster001"))
		wall.set_shader_parameter("wood",surface_texture("Wood098"))
		var shade := gray_map("shade.bin","WS12",4096)
		if shade:
			wall.set_shader_parameter("shade_map",shade)
		materials[kind] = wall
		return wall
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.87
	if kind in TEXTURES:
		var key: String = TEXTURES[kind]
		mat.albedo_texture = surface_texture(key)
		if mat.albedo_texture:
			mat.albedo_color = Color(1.35,1.35,1.35)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if kind=="Detail":
		mat.set_meta("part",-2.)
	materials[kind] = mat
	return mat

func grove(file: String) -> void:
	var trees: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
	var west := file.get_base_dir().path_join("west_trees.json")
	if FileAccess.file_exists(west):
		var slope: Array = JSON.parse_string(FileAccess.get_file_as_string(west))
		trees.append_array(slope)
	trees.append_array(preload("res://world/districts/west/WestBend.gd").TREES)
	trees.append_array(preload("res://world/districts/west/WestVerge.gd").TREES)
	trees.append_array(preload("res://world/roads/WestAvenue.gd").TREES)
	trees.append_array(preload("res://world/roads/Underpass.gd").TREES)
	trees.append_array(preload("res://world/districts/station/StationGarden.gd").TREES)
	trees.append_array(preload("res://world/districts/station/StationEdge.gd").TREES)
	trees.append_array(preload("res://world/nature/Citrus.gd").TREES)
	trees.append_array(preload("res://world/districts/shopping/Repairs.gd").TREES)
	# 목욕탕 돌담과 윗밭 사이 오목한 비탈.
	trees.append(["kaki",210.8,16.12,-129.3,.82,1.63])
	plant_groups(trees)

func plant_groups(trees: Array) -> void:
	var batches: Dictionary = {}
	for tree: Array in trees:
		var p := Vector3(tree[1],tree[2],tree[3])
		if not local_folder.is_empty() and Vector2(p.x,p.z).distance_to(local_at)>local_reach:
			continue
		if p.x>83. and p.x<88. and absf(p.z+142.)<3. and preload("res://world/districts/hillside/RainRow.gd").on_steps(p):
			continue
		if p.x>87. and p.x<90. and absf(p.z+147.6)<1.4 and preload("res://world/districts/hillside/OrchardTrail.gd").distance_to_path(Vector2(p.x,p.z))<.78:
			continue
		if preload("res://world/districts/station/StationPlatform.gd").under_roof(p):
			continue
		if is_finite(preload("res://world/districts/hillside/Overlook.gd").floor_at(Vector2(p.x,p.z))):
			continue
		var species: String = tree[0]
		# 학교 뒤 담 위의 울타리는 PassProps.gd의 동백이 대신한다.
		if species=="shrub" and p.x>239.9 and p.x<241.1 and p.z<-179.2 and p.z>-185.6:
			continue
		# 신사 뒤 숲(Grove.gd)이 새로 심는 자리
		if HareGrove.covers(Vector2(p.x,p.z)) and HareGrove.ready():
			continue
		if species=="kusu":
			camphors.append(p)
		# F6 윗계단 양옆 감나무의 가지가 보행 높이를 침범하지 않도록 옮긴다.
		if species=="kaki" and p.distance_squared_to(Vector3(87.475,32.154,-75.802))<.01:
			p = Vector3(86.13,32.24,-75.81)
		elif species=="kaki" and p.distance_squared_to(Vector3(92.096,34.908,-81.986))<.01:
			p = Vector3(93.18,34.61,-81.57)
		# B2317의 지붕과 통로를 비우고, 감나무와 관목은 공원 가장자리로 옮긴다.
		if species=="kaki" and p.distance_squared_to(Vector3(51.607,3.186,-4.046))<.01:
			p = Vector3(-21.,2.86,12.3)
		elif species=="shrub" and p.distance_squared_to(Vector3(52.038,3.08,.56))<.01:
			p = Vector3(-18.8,2.83,16.28)
		if species=="shrub" and p.distance_squared_to(Vector3(78.848,3.016,-16.487))<.01:
			species = "ajisai"
		# 선로 쪽 수국집의 옛 흙길 위 두 포기는 새 측구를 비운다.
		if species=="sedge" and Rect2(197.98,-25.92,.25,.28).has_point(Vector2(p.x,p.z)):
			continue
		# 공원에서 피아노 골목으로 올라가는 측구 위의 옛 풀 두 포기.
		if species=="sedge" and absf(p.x+4.22)<.05 and absf(p.z+27.62)<.06:
			continue
		if species=="shrub" and p.distance_squared_to(Vector3(72.157,36.462,-91.078))<.01:
			p.x += .43
		if species=="sedge" and p.x>293. and p.x<364. and p.z< -265.:
			var patch := sin(p.x*1.37+p.z*.72)+cos(p.z*1.14-p.x*.51)
			if patch<-.45:
				species = "fern"
			elif patch>.88:
				species = "meadow"
		# 지금까지 본 동부 원본 사진(507지점 중 135지점)에는 핀 수국이 없다. 잎만 있는 떨기로 심는다. 서부는 담당이 사진을 보고 정한다.
		if species=="ajisai" and p.x>=230.:
			species = "leafy"
		if species=="bloom":
			pots.append(p)
		var cell := 19.0 if species in ["sedge","foxtail","lemon","fern","meadow"] else 52.0
		if species=="shrub":
			cell = 23.
		# 꽃은 가까이서 자세한 모형으로 바뀌므로 좁게 묶는다.
		if species in ["ajisai","bloom","leafy"]:
			cell = 6.
		if species in ["kaki","kusu","sakura"]:
			cell = 32.0
		var key := "%s_%d_%d" % [species,floori(p.x/cell),floori(p.z/cell)]
		if not batches.has(key):
			batches[key] = []
		var turn: float = tree[5]
		var extent: Vector3 = tree[4] if tree[4] is Vector3 else Vector3.ONE*float(tree[4])
		if species in ["kusu","kaki","sakura"]:
			extent = preload("res://world/districts/west/NorthRow.gd").canopy(p,extent)
		if species=="kusu" or species=="kaki":
			extent = preload("res://world/districts/west/SchoolParking.gd").canopy(p,extent)
		if species=="shrub" and p.distance_squared_to(Vector3(231.327,2.949,-53.802))<.01:
			p = Vector3(230.05,3.05,-54.04)
			extent *= .58
		if species=="kaki" and p.distance_squared_to(Vector3(257.03,3.387,-25.224))<.01:
			p = Vector3(260.,2.93,-25.)
		# 수국 울타리 안의 녹나무는 보도 쪽으로 늘어지는 가지를 올린다.
		if species=="kusu" and p.distance_squared_to(Vector3(201.362,2.86,-32.866))<.01:
			extent *= Vector3(.92,1.36,.92)
		# 꽃집 옆 보도에서 낮은 가지 아래로 지나갈 수 있게 줄기를 높인다.
		if species=="kusu" and p.distance_squared_to(Vector3(212.,2.85,-46.))<.01:
			extent *= Vector3(.94,1.51,.94)
		# 시장 흙길 끝에서 창문 앞 관목을 낮추고 감나무 곁가지 아래를 비운다.
		if species=="shrub" and p.distance_squared_to(Vector3(221.1,2.996,-31.489))<.01:
			extent *= .49
		if species=="kaki" and p.distance_squared_to(Vector3(222.372,2.828,-25.306))<.01:
			extent *= Vector3(.86,1.29,.86)
		# 항구 삼거리 위 감나무는 길가에 처진 가지를 올리고 전선 쪽 폭을 줄인다.
		if species=="kaki" and p.distance_squared_to(preload("res://world/districts/harbor/PortPass.gd").TREE)<.01:
			extent *= Vector3(.79,1.28,.79)
		# 역 남쪽 흙길에 처진 벚꽃 가지 아래로 눈높이만큼 여유를 둔다.
		if species=="sakura" and p.distance_squared_to(Vector3(126.022,4.06,5.586))<.01:
			extent *= Vector3(.9,1.40,.9)
		if REACH.has(species):
			crowns.append(Vector4(p.x,p.y,p.z,REACH[species]*extent.x))
		# 전망 마루 아래의 두 녹나무. 높은 쪽 나무는 오른편에 남겨 항구를 감싼다.
		if species=="kusu":
			if p.distance_squared_to(Vector3(106.383,55.774,-164.665))<.01:
				extent *= Vector3(.70,.49,.70)
			elif p.distance_squared_to(Vector3(103.902,55.228,-153.716))<.01:
				extent *= Vector3(.79,.54,.79)
			elif p.distance_squared_to(Vector3(90.339,62.322,-163.761))<.01:
				turn += .38
		# 윗골목 뒤뜰의 녹나무는 비탈 아래에서 자라 잔디 쪽 가지를 높인다.
		if species=="kusu" and p.x==215 and p.z==-159:
			turn = -1.1
			extent *= Vector3(.9,1.39,.9)
		# 육교 북쪽 광장. 사진(N198 H000)처럼 계단과 뒤쪽 집이 보이게 쉼터 녹나무를 좁히고 낮춘다.
		if species=="kusu" and p.distance_squared_to(Vector3(245.3,11.23,-133.5))<.01:
			extent *= Vector3(.52,.78,.52)
		# LN039의 급한 오르막에서 잎이 눈높이에 걸리던 세 그루. 뿌리는 그대로 둔다.
		if species in ["kusu","kaki"] and p.x>=218 and p.x<=222:
			if p.x==220 and p.z==-147:
				turn = .89
				extent *= Vector3(.78,1.32,.78)
			elif p.x==218 and p.z==-153:
				turn = -1.19
				extent *= Vector3(.78,1.23,.78)
			elif p.x==222 and p.z==-141:
				turn = -2.23
				extent *= Vector3(.78,1.32,.78)
		batches[key].append(Transform3D(Basis(Vector3.UP,turn).scaled(extent),p))
	for key: String in batches:
		var species := key.get_slice("_",0)
		if species in ["ajisai","bloom","leafy"]:
			HareFlowers.stand(self,{"ajisai": "clump","bloom": "potted","leafy": "leafy"}[species],batches[key],absi(hash(key))%3)
			continue
		if not species_lods.has(species):
			species_lods[species] = tree_lods(species)
		var variants: Array = species_lods[species]
		for level in range(variants.size()):
			var group := MultiMesh.new()
			group.transform_format = MultiMesh.TRANSFORM_3D
			group.mesh = variants[level]
			var items: Array = batches[key]
			group.instance_count = items.size()
			for j in range(items.size()):
				group.set_instance_transform(j,items[j])
			var node := MultiMeshInstance3D.new()
			node.multimesh = group
			var split := 32 if species=="lemon" else 42
			node.visibility_range_begin = 0 if level == 0 else split
			if species in ["fern","meadow","sedge","foxtail"]:
				node.visibility_range_end = 27.
				node.visibility_range_end_margin = 2.
			else:
				node.visibility_range_end = split if level==0 else 138.
			if variants.size()==3:
				node.visibility_range_begin = [0.,31.,88.][level]
				node.visibility_range_end = [31.,88.,470.][level]
			if level==variants.size()-1 and level>0:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			# 가까운 나무도 그림자는 한 단계 간단한 모양으로 드리운다. 햇빛 그림자는 네 번 그리므로 잎이 많은 나무일수록 크게 준다.
			if level==0 and variants.size()>1 and heavy(variants[0]):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var plain := MultiMesh.new()
				plain.transform_format = MultiMesh.TRANSFORM_3D
				plain.mesh = variants[1]
				plain.instance_count = items.size()
				for j in items.size():
					plain.set_instance_transform(j,items[j])
				var shade := MultiMeshInstance3D.new()
				shade.multimesh = plain
				shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				shade.visibility_range_end = node.visibility_range_end
				add_child(shade)

func heavy(mesh: Mesh) -> bool:
	var faces := 0
	for i in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(i)
		faces += (data[Mesh.ARRAY_INDEX].size() if data[Mesh.ARRAY_INDEX] else data[Mesh.ARRAY_VERTEX].size())/3
	return faces>1500

func tree_lods(species: String) -> Array[Mesh]:
	if species=="fern":
		return [preload("res://world/nature/Understory.gd").new().fern()]
	if species=="foxtail":
		return [preload("res://world/nature/Understory.gd").new().foxtail()]
	if species=="meadow":
		return [preload("res://world/nature/Understory.gd").new().meadow()]
	if species=="lemon":
		return [preload("res://world/nature/Lemon.gd").new().tree(false), preload("res://world/nature/Lemon.gd").new().tree(true)]
	if species=="bamboo":
		return [preload("res://world/nature/Bamboo.gd").new().grove(false), preload("res://world/nature/Bamboo.gd").new().grove(true)]
	if species=="sedge":
		return [preload("res://world/buildings/Border.gd").new().build(false)]
	var path := ProjectSettings.globalize_path("res://assets/map/trees/TR_%s.glb" % species).simplify_path()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var result: Array[Mesh] = []
	if doc.append_from_file(path,state) != OK:
		push_error("[town] 수목 읽기 실패 " + species)
		return result
	for idx: int in ([0,1,2] if species in ["kaki","kusu","sakura"] else [1,2]):
		var mesh := (state.get_meshes()[idx] as GLTFMesh).mesh.get_mesh()
		prepare_tree(mesh,idx<2)
		result.append(mesh)
	return result

# 줄기와 잎이 함께 들어 있는 모델은 잎에만 적용한다. 멀고 가까운 모델이 바뀌어도 잎빛이 같다.
static func prepare_tree(mesh: Mesh, moving: bool) -> void:
	for i in range(mesh.get_surface_count()):
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		mat.vertex_color_use_as_albedo = false
		mat.roughness = .93
		if mat.resource_name=="TRbark_kusu":
			camphor_bark(mat)
		if not mat.resource_name.begins_with("TRleaf"):
			continue
		var leaf := ShaderMaterial.new()
		leaf.shader = preload("res://shaders/Canopy.gdshader")
		leaf.set_shader_parameter("foliage",mat.albedo_texture)
		# 먼 나무는 흔들리지 않는다.
		leaf.set_shader_parameter("canopy_height",maxf(.1,mesh.get_aabb().end.y) if moving else 1e4)
		leaf.set_shader_parameter("cutoff",mat.alpha_scissor_threshold)
		mesh.surface_set_material(i,leaf)

# 녹나무 껍질(tools/finish/bark.py). 모형에 든 그림은 반쯤이 평평해 줄기가 플라스틱처럼 보인다.
static func camphor_bark(mat: StandardMaterial3D) -> StandardMaterial3D:
	mat.albedo_texture = HarePictures.gen("kusu_bark","Color")
	mat.normal_enabled = true
	mat.normal_texture = HarePictures.gen("kusu_bark","NormalGL")
	mat.roughness = .93
	return mat

func ballast_texture() -> Texture2D:
	return surface_texture("Rocks006" if FileAccess.file_exists(texture_path("Rocks006")) else "Gravel023")

func texture_path(key: String) -> String:
	return ProjectSettings.globalize_path("res://assets/textures/cc0/%s/%s_1K-JPG_Color.jpg" % [key,key]).simplify_path()

func surface_texture(key: String) -> Texture2D:
	if surfaces.has(key):
		return surfaces[key]
	var img := HarePictures.file(texture_path(key))
	if not img:
		return null
	surfaces[key] = img
	return surfaces[key]

func gray_map(file: String,header: String,width: int) -> Texture2D:
	var path := "res://generated/"+file
	if not FileAccess.file_exists(path):
		return null
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.size()<12 or raw.slice(0,4).get_string_from_ascii()!=header:
		push_warning("[town] "+file+" 형식 오류")
		return null
	var w := raw.decode_u32(4)
	var h := raw.decode_u32(8)
	if (w!=width and not (header=="TR12" and w==800) and not (header=="HB12" and w==1024)) or h<1 or h>8192:
		push_warning("[town] "+file+" 크기 오류")
		return null
	var data := raw.slice(12).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
	if data.size()!=w*h:
		push_warning("[town] "+file+" 읽기 실패")
		return null
	return ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_R8,data))

func load_contact(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_bytes(path)
	var tag := raw.slice(0,4).get_string_from_ascii()
	if raw.size()<24 or tag not in ["GR12","GP12","GY12"]:
		push_warning("[town] 접촉 음영 형식 오류")
		return
	var w := raw.decode_u32(12)
	var h := raw.decode_u32(16)
	var scale_m := float(raw.decode_u32(20))
	var channels := 2 if tag=="GR12" else 4
	var data := raw.slice(24).decompress(w*h*channels,FileAccess.COMPRESSION_DEFLATE)
	if data.size()!=w*h*channels or scale_m<=0:
		push_warning("[town] 접촉 음영 읽기 실패")
		return
	var img := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8 if channels==4 else Image.FORMAT_RG8,data)
	img.generate_mipmaps()
	signed_margin = tag=="GY12"
	contact_texture = ImageTexture.create_from_image(img)
	contact_map = Vector4(raw.decode_s32(4)-0.5/scale_m,raw.decode_s32(8)-0.5/scale_m,scale_m/w,scale_m/h)
