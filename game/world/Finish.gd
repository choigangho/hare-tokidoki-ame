class_name HareFinish extends RefCounted
## 마을 재질의 공통 마감. 구역 파일이 만든 재질을 그대로 두고, 화면에 나온 뒤 같은 기준을 덧입힌다.
## 색만 있던 면에는 결과 요철을, 셰이더 면에는 무늬를 따라 도는 빛을, 모든 면에는 같은 젖음을 준다.
## 투명하거나 스스로 빛나는 것, 움직이는 것, 잎은 건드리지 않는다.
# 하늘이 안 보이는 곳의 밝기. 낮과 밤
const DAY_LOW := .32
const NIGHT_LOW := .60
const SHARED := "res://shaders/Finish.gdshaderinc"
const COAT := "res://shaders/PartCoat.gdshaderinc"
# 마감한 글 끝에 붙이는 표시
const MARK := "// hare-finish "
const DAYLIGHT := "res://shaders/Daylight.gdshaderinc"
# 빛 계산. 밝기가 화면 버퍼의 한계를 넘지 않게 막는다.
const LIGHT := "res://shaders/FinishLight.gdshaderinc"
const LEAF := preload("res://shaders/Canopy.gdshader")
const PANE := preload("res://shaders/NightPane.gdshader")
const GRAIN := "res://assets/textures/gen/finish_grain.png"
const DETAIL := "res://assets/textures/gen/finish_detail.png"
const PARTS := "res://assets/textures/gen/finish_parts.webp"
# 메가스캔을 받은 컴퓨터에서 대신 쓰는 것
# 재료의 결을 입힌 면에는 공통 잔 요철을 이만큼만 남긴다. 다 얹으면 쇠와 시멘트에도 나뭇결 같은 세로 줄이 진다.
const PLAIN := .2
const PARTS_SCAN := "finish_parts.webp"
# 살아 움직이는 것은 저마다의 털과 깃 표현을 지킨다.
const ALIVE := ["Bird","BirdDown","CatEye","CatFur","CatSkin","Goldfish","HillCat","Kite","PaperKite","Plumage","Runnel"]
# 등, 불 켠 가게 안, 제 빛을 따로 셈하는 바닥과 바다. 낮의 밝기를 곱하지 않는다.
const LAMPLIT := ["Window","NightPane","SoupGlass","BathGlass","ShopPeek","PaperLight","Barber","Crust","StreetSlab","Channel","Goldfish","GoldfishFin","CatEye"]
# 윤기의 단계(Finish.gdshaderinc). 적지 않은 셰이더는 제 거칠기로 어림한다. 이름 뒤의 숫자는 kind 다.
const SHEEN := {"Joinery":2.,"AgedBoard":2.,"SplitSiding":2.,"Facade":2.,"Roof":2.,"FaceBrick":2.,"RainRow":2.,"TailorShutter":2.5,"StairTile":2.5,
	"ShopFront#3":2.,"ShopFront#4":2.,"ShopFront#7":2.,"ShopSkin#1":2.,"ShopSkin#9":2.4,
	"Appliance":3.,"WallTile":-1.,"NorthShutter":0.,"ShopSkin#0":3.,"ShopSkin#2":3.,"ShopSkin#4":3.,"ShopSkin#8":3.,"ShopSkin#20":3.,
	"StreetSlab":-1.,"Laundry":-1.,"DyedCloth":-1.,"Indigo":-1.,"Pennant":-1.,"StitchedShade":-1.,"LemonCloth":-1.,"ShopSkin#6":-1.,"Petals":-1.,"Print":-1.}
# 세월의 흔적을 더한 판. 한 골목에서 견주어 보는 중이라 --aged 로만 켠다.
static var aged := "--aged" in OS.get_cmdline_user_args()
# 색만 있는 부재에 입히는 결. --no-grain 으로 한꺼번에 끈다.
static var grained := not "--no-grain" in OS.get_cmdline_user_args()
var coated: Array[ShaderMaterial] = []
# 공통 마감은 입지 않지만 지붕 밑에서 함께 어두워지는 것. 깃발, 천, 자국, 짐승
var shaded: Array[ShaderMaterial] = []
var dimmed: Dictionary = {}
var swaps: Dictionary = {}
var paints: Dictionary = {}
var fitted: Dictionary = {}
var detail := relief()
var ways: Texture2D
var ways_area := Vector4()
# 원래 글마다 마감을 덧입힌 셰이더. 바꿀 것이 없는 글은 null
var codes: Dictionary = {}
# 글을 그 자리에서 바꾼 셰이더와 그것을 만든 묶음(codes 나 dimmed)
var refitted: Dictionary = {}
var restore: Array = []
# 반투명 골판과 그물의 낮 밝기
var veils: Dictionary = {}
var day := 1.
# 비를 막지 않는 잎과 얇은 겹. 비를 가리는 지붕을 찾을 때 뺀다. 유리 지붕은 비를 막으므로 넣지 않는다.
var airy: Array[GeometryInstance3D] = []
# 지붕의 유리와 등이 비치는 바닥(StreetSlab.gdshader)
static var polished: Array[ShaderMaterial] = []
# 그 바닥에 비치는 가게 유리(가운데, 반 폭, 반 높이)
static var windows := []
var leafy := false
var glassy := false

# assets 는 엔진이 들여오지 않는 폴더라 그림을 바로 읽는다.
static func relief() -> Texture2D:
	return HarePictures.file(ProjectSettings.globalize_path(GRAIN if aged else DETAIL))

## 색만 있는 부재에 입히는 재질 네 겹. 요철과 거칠기(tools/finish/parts.py)
static var grain_sheet: Texture2DArray
static func grains() -> Texture2DArray:
	if not grain_sheet:
		var scan := HareScans.path(PARTS_SCAN)
		var whole := Image.load_from_file(scan if not HareScans.off and FileAccess.file_exists(scan) else ProjectSettings.globalize_path(PARTS))
		var wide := whole.get_width()
		var layers: Array[Image] = []
		for i in whole.get_height()/wide:
			var one := whole.get_region(Rect2i(0,i*wide,wide,wide))
			one.generate_mipmaps()
			layers.append(one)
		grain_sheet = Texture2DArray.new()
		grain_sheet.create_from_images(layers)
	return grain_sheet

## 길바닥의 높이와 길 가장자리까지의 거리
func read_ways() -> void:
	var path := "res://generated/tread.bin"
	if not FileAccess.file_exists(path):
		push_warning("[look] 닳음 지도가 없음")
		return
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.slice(0,4).get_string_from_ascii()!="TD12":
		push_error("[look] 닳음 지도 형식 오류")
		return
	var w := raw.decode_u32(12)
	var h := raw.decode_u32(16)
	var per_m := float(raw.decode_u32(20))
	var data := raw.slice(24).decompress(w*h*4,FileAccess.COMPRESSION_DEFLATE)
	if data.size()!=w*h*4:
		push_error("[look] 닳음 지도 압축 해제 실패")
		return
	ways = ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RGH,data))
	ways_area = Vector4(raw.decode_s32(4)-.5/per_m,raw.decode_s32(8)-.5/per_m,per_m/w,per_m/h)

## 마을을 세우기 전에 셰이더부터 마감한 글로 바꾼다. 나중에 바꾸면 원본과 마감한 것의 번역본이
## 첫 화면에서 함께 램에 올라 있다. 빈 화면을 세 번 넘겨 원본을 그 자리에서 비운다.
func prepare() -> void:
	for file in DirAccess.get_files_at("res://shaders/"):
		# 학교 옆문 길의 덧칠(SchoolSideGate.gd pave)은 마감 없이 그대로 그린다.
		if file=="SchoolSlope.gdshader":
			continue
		if file.get_extension()=="gdshader" and ResourceLoader.has_cached("res://shaders/"+file):
			var trial := ShaderMaterial.new()
			trial.shader = load("res://shaders/"+file)
			# 공통 셰이더(Surface)처럼 처음부터 마감이 든 것과 비를 스스로 받는 것(Litter)은 글을 그대로 둔다.
			if trial.shader.code.contains("shader_type spatial") and not trial.shader.code.contains("uniform vec4 finish_area") and not trial.shader.code.contains("/Finish.gdshaderinc") and not trial.shader.code.contains("/Daylight.gdshaderinc"):
				coat(trial)
	for held: Array in [coated,shaded]:
		held.clear()
	swaps.clear()
	fitted.clear()
	for i in 3:
		RenderingServer.force_draw(false)

## root 아래 모든 물체에 마감을 입힌다. 구역이 쥐고 있는 셰이더 재질은 그대로 쓰고 셰이더만 바꾼다.
func apply(root: Node) -> int:
	var count := 0
	if aged:
		read_ways()
	for node: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if not (node is MeshInstance3D or node is MultiMeshInstance3D):
			continue
		var before := count
		name_kinds(node,root)
		leafy = false
		glassy = false
		if node.material_override:
			var fresh := coat(node.material_override)
			if fresh:
				if fresh!=node.material_override:
					restore.append([node,-1,node.material_override])
					node.material_override = fresh
				count += 1
		elif node is MeshInstance3D:
			var shape := (node as MeshInstance3D).mesh
			for i in (shape.get_surface_count() if shape else 0):
				var old: Material = (node as MeshInstance3D).get_active_material(i)
				var fresh := coat(old)
				if fresh:
					if fresh!=old:
						restore.append([node,i,(node as MeshInstance3D).get_surface_override_material(i)])
						(node as MeshInstance3D).set_surface_override_material(i,fresh)
					count += 1
		else:
			# 여러 번 놓은 물체는 메시의 재질을 바로 바꾼다. 같은 메시를 나눠 쓰는 곳도 함께 바뀐다.
			var group := (node as MultiMeshInstance3D).multimesh
			var shape := group.mesh if group else null
			for i in (shape.get_surface_count() if shape else 0):
				var old := shape.surface_get_material(i)
				var fresh := coat(old)
				if fresh:
					if fresh!=old:
						restore.append([shape,-2-i,old])
						shape.surface_set_material(i,fresh)
					count += 1
		if leafy or (count==before and not glassy):
			airy.append(node)
	return count

## 위에서 내려다본 지붕 높이. 처마와 상점가 지붕 밑은 비에 젖지 않는다.
func set_cover(map: Texture2D,area: Vector4) -> void:
	for mat in coated:
		mat.set_shader_parameter("finish_cover",map)
		mat.set_shader_parameter("finish_area",area)

## 하늘빛이 드는 정도. 지붕 밑과 좁은 틈이 어둑해진다.
func set_sky(map: Texture3D,strength: float) -> void:
	for mat: ShaderMaterial in coated+shaded:
		if map:
			mat.set_shader_parameter("finish_sky",map)
		mat.set_shader_parameter("finish_sky_on",strength)

## 돌벽 줄눈의 깊이(Carve.gdshaderinc). 게임에서는 늘 1이고, 견주거나 잴 때만 0으로 끈다.
func set_carve(depth: float) -> void:
	for mat in coated:
		if mat.shader.code.contains("Carve.gdshaderinc"):
			mat.set_shader_parameter("carve",depth)

func undo() -> void:
	set_day(1.)
	for i in range(restore.size()-1,-1,-1):
		var item: Array = restore[i]
		if not is_instance_valid(item[0]):
			continue
		if item[0] is Shader:
			item[0].code = item[2]
		elif item[0] is ShaderMaterial:
			item[0].shader = item[2]
		elif item[0] is Mesh:
			item[0].surface_set_material(-2-int(item[1]),item[2])
		elif item[1]==-1:
			item[0].material_override = item[2]
		else:
			item[0].set_surface_override_material(item[1],item[2])
	restore.clear()
	refitted.clear()
	codes.clear()
	dimmed.clear()

## 색만 칠한 재질에 무슨 재료인지 적는다(SurfaceKinds.gd). 구역이 스스로 적어 둔 것은 그대로 둔다.
func name_kinds(node: GeometryInstance3D,root: Node) -> void:
	var home := node.get_parent()
	while home and home!=root and not home.get_script():
		home = home.get_parent()
	var owner: Script = home.get_script() if home else null
	if not owner:
		return
	var file := owner.resource_path.get_file()
	if not HareSurfaceKinds.OF.has(file):
		return
	var shape: Mesh = node.mesh if node is MeshInstance3D else node.multimesh.mesh if node.multimesh else null
	for i in (shape.get_surface_count() if shape else 0):
		var mat := (node.material_override if node.material_override else node.get_active_material(i) if node is MeshInstance3D else shape.surface_get_material(i)) as StandardMaterial3D
		if mat and not mat.albedo_texture and not mat.vertex_color_use_as_albedo and not mat.has_meta("part"):
			var kind := HareSurfaceKinds.of(file,mat.albedo_color.to_html(false))
			if kind!=-1.:
				mat.set_meta("part",kind)

func coat(before: Material) -> ShaderMaterial:
	if not before:
		return null
	if before is StandardMaterial3D:
		veil(before)
	if before is ShaderMaterial and before.shader==LEAF:
		leafy = true
		return null
	# 신사 뒤 숲은 자기 셰이더로 젖는다. 잎은 비를 막지 않는 것으로 친다.
	if before is ShaderMaterial and before.shader and before.shader.resource_path.get_file().begins_with("Grove"):
		if before not in coated:
			coated.append(before)
		# 흙바닥까지 빼면 그보다 낮은 옛 땅이 찍혀, 튀는 빗물이 낙엽 밑에 묻힌다.
		if before.shader.resource_path.get_file()=="GroveFloor.gdshader":
			glassy = true
		else:
			leafy = true
		return null
	if before is ShaderMaterial and before.shader==PANE:
		glassy = true
		return null
	# 덧붙인 자국은 셰이더를 그대로 두고 비에 젖는 정도만 받는다.
	if before==HareMarks.paint:
		if before not in coated:
			coated.append(before)
			dim(before)
		glassy = true
		return null
	if before is StandardMaterial3D and before.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and not before.albedo_texture:
		glassy = true
		return null
	if swaps.has(before):
		return swaps[before]
	var after: ShaderMaterial = null
	if before is ShaderMaterial:
		after = extend(before)
		if not after:
			dim(before)
	elif before is StandardMaterial3D:
		after = replace(before)
	swaps[before] = after
	if after:
		# 같은 메시를 나눠 쓰는 다른 물체에서 다시 만나도 한 번만 입힌다.
		swaps[after] = after
	if after and after not in fitted:
		fitted[after] = true
		after.set_shader_parameter("finish_detail",detail)
		if not HareSow.off and not before.has_meta("own_edges"):
			after.set_shader_parameter("finish_touch",HareSow.sheet_of())
		if aged:
			after.set_shader_parameter("finish_tread",ways)
			after.set_shader_parameter("finish_ways",ways_area)
		coated.append(after)
	return after

# 하늘빛이 비쳐 환한 반투명 골판과 그물. 등이 아니므로 밤에는 함께 어두워진다. 더 밝은 것은 등으로 친다.
func veil(mat: StandardMaterial3D) -> void:
	if mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED or veils.has(mat):
		return
	if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
		veils[mat] = mat.albedo_color
	elif mat.emission_enabled and mat.emission_energy_multiplier<.6:
		veils[mat] = mat.emission_energy_multiplier
	if veils.has(mat):
		shine(mat)

## 낮의 밝기(한낮 1, 한밤 0에 가까움). 셰이더 쪽은 전역 값 wx_day 를 읽는다.
func set_day(bright: float) -> void:
	if absf(bright-day)<.002:
		return
	day = bright
	for mat: StandardMaterial3D in veils:
		shine(mat)
	# 눈이 어둠에 익어, 달그늘에 든 골목 바닥도 겨우 읽힌다.
	RenderingServer.global_shader_parameter_set("wx_under",lerpf(NIGHT_LOW,DAY_LOW,smoothstep(.05,.30,day)))

func shine(mat: StandardMaterial3D) -> void:
	if veils[mat] is Color:
		var c: Color = (veils[mat] as Color).srgb_to_linear()*day
		c.a = veils[mat].a
		mat.albedo_color = c.linear_to_srgb()
	else:
		mat.emission_energy_multiplier = veils[mat]*day

# 스스로 밝힌 색(EMISSION)이 있는 셰이더의 끝에 낮의 밝기를 곱한다. 등과 불 켠 가게 안은 그대로 둔다.
static func daylit(source: Shader,code: String) -> String:
	if source.resource_path.get_file().get_basename() in LAMPLIT or not code.contains("EMISSION") or code.contains("wx_day"):
		return code
	var end := last_line(code)
	if end<0:
		return code
	var head := code.find(";",code.find("shader_type"))+1
	return code.substr(0,head)+"\nglobal uniform float wx_day;\n"+code.substr(head,end-head)+"\n\tEMISSION *= wx_day;\n"+code.substr(end)

# 구역 셰이더의 fragment 끝에 공통 마감을 이어 붙인다. 원래 무늬 계산은 그대로 쓴다.
func extend(source: ShaderMaterial) -> ShaderMaterial:
	if not source.shader:
		return null
	# 글이 같은 셰이더를 나눠 쓰면 파일 이름이 바뀌므로 먼저 적어 둔다.
	var kind := source.shader.resource_path.get_file().get_basename()
	if not refit(source,codes,func(code: String) -> String:
			return "" if source.shader.resource_path.get_file().get_basename() in ALIVE else joined(daylit(source.shader,code),source.shader.resource_path.get_base_dir())):
		return null
	# 풀밭과 자갈 마당, 선로 바닥에는 물이 고이지 않는다.
	if kind in ["Court","TrackBed"] or kind=="Ground" and source.get_shader_parameter("soil"):
		source.set_shader_parameter("finish_drain",1.)
	var parts: Variant = source.get_shader_parameter("kind")
	if source.shader.code.contains("parts_on") or source.shader.code.contains("#define PART_KIND"):
		source.set_shader_parameter("parts",grains())
		source.set_shader_parameter("parts_on",1. if grained else 0.)
		if kind!="ShopSkin" or parts in [0,1,4,7,8,13,20]:
			source.set_meta("plain",true)
			source.set_shader_parameter("finish_relief",PLAIN if grained else 1.)
	source.set_shader_parameter("finish_sheen",SHEEN.get("%s#%s" % [kind,parts],SHEEN.get(kind,0.)))
	# 고르게 칠한 무광 철판(ShopKit.gd satin)
	if source.get_shader_parameter("neat"):
		source.set_shader_parameter("finish_sheen",1.)
	return source

# 셰이더의 글을 그 자리에서 바꾼다. 새 셰이더를 따로 만들면 아무도 쓰지 않는 원본의 번역본이
# 하나에 6 MB씩 램에 남는다. 글이 똑같은 셰이더는 처음 것 하나를 나눠 쓴다. 바꿀 것이 없으면 false
func refit(source: ShaderMaterial,made: Dictionary,write: Callable) -> bool:
	var shader := source.shader
	if refitted.has(shader):
		return refitted[shader]==made
	var code := shader.code
	# 마감한 글을 구역 파일이 고쳐 만든 셰이더. 다시 입히지 않는다.
	if code.contains(MARK):
		if code.contains(MARK+"codes" if made==codes else MARK+"dimmed"):
			if made.has(code):
				restore.append([source,0,shader])
				source.shader = made[code]
			else:
				made[code] = shader
				refitted[shader] = made
			return true
		return false
	if not made.has(code):
		var text: String = write.call(code)
		if text!="":
			text += "\n"+MARK+("codes" if made==codes else "dimmed")+"\n"
		made[code] = shader if text!="" else null
		if text!="":
			restore.append([shader,0,code])
			shader.code = text
			refitted[shader] = made
			return true
	if not made[code]:
		return false
	restore.append([source,0,shader])
	source.shader = made[code]
	return true

# 마감을 입히지 못하는 셰이더에도 하늘빛이 드는 정도만 이어 붙인다.
func dim(source: ShaderMaterial) -> void:
	if not source.shader or source in shaded:
		return
	if refit(source,dimmed,func(code: String) -> String:
			var end := last_line(code)
			var plain := not code.contains("unshaded") and not code.contains("shader_type sky") and not code.contains("shader_type canvas_item")
			if end<0 or not plain or code.contains("AO") or code.contains("finish_day"):
				return ""
			var lit := daylit(source.shader,code)
			end = last_line(lit)
			var text := lit.substr(0,end)+"\n\tAO = finish_daylight(VERTEX,NORMAL,INV_VIEW_MATRIX);\n"+lit.substr(end)
			var head := text.find(";",text.find("shader_type"))+1
			text = text.substr(0,head)+"\n#include \"%s\"\n" % DAYLIGHT+text.substr(head)
			return rooted(text,source.shader.resource_path.get_base_dir())):
		shaded.append(source)

# fragment 가 끝나는 중괄호의 자리
static func last_line(code: String) -> int:
	var start := code.find("void fragment")
	if start<0:
		return -1
	var depth := 0
	for i in range(code.find("{",start),code.length()):
		if code[i]=="{":
			depth += 1
		elif code[i]=="}":
			depth -= 1
			if depth==0:
				return i
	return -1

# 옆에 있는 파일을 이름만으로 부른 셰이더도 읽히게 온전한 경로로 바꾼다.
static func rooted(text: String,folder: String) -> String:
	if not folder.begins_with("res://"):
		return text
	return RegEx.create_from_string('#include "(?!res://)').sub(text,'#include "'+folder+"/",true)

func joined(code: String,folder: String) -> String:
	for word: String in ["unshaded","ALPHA","BACKLIGHT","TIME","shader_type sky","light()","Breeze.gdshaderinc","blend_"]:
		if code.contains(word):
			return ""
	var end := last_line(code)
	if end<0:
		return ""
	var glossy := not code.contains("ROUGHNESS")
	# 평평한 구역 셰이더에 재료의 결을 더한다(PartCoat.gdshaderinc).
	var part := code.contains("#define PART_KIND")
	var tail := ("\n\tfinish_part(int(PART_KIND),VERTEX,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ROUGHNESS,SPECULAR);" if part else "")+"\n\tfinish_surface(VERTEX,VIEW,INV_VIEW_MATRIX,VIEW_MATRIX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR,TIME);\n\tfinish_shine = SPECULAR;\n\tfinish_day = finish_daylight(VERTEX,NORMAL,INV_VIEW_MATRIX);\n\tvec4 finish_roofed;\n\tvec4 finish_street;\n\tfinish_gi = finish_bounced(VERTEX,NORMAL,INV_VIEW_MATRIX,finish_roofed,finish_street);\n\tAO = min(finish_day*(1.-.85*finish_roofed.a),1.);\n\tIRRADIANCE = vec4(finish_street.rgb/max(AO,.1),finish_street.a);\n\tRADIANCE = finish_roofed;\n\tfinish_sun = finish_sunlit(VERTEX,finish_mirrored(VIEWPORT_SIZE,PROJECTION_MATRIX),finish_day,finish_roofed.a);\n\tALBEDO *= mix(vec3(1.),finish_bounce,clamp(1.-finish_day,0.,1.)*finish_sky_on);\n"
	var text := code.substr(0,end)+("\n\tROUGHNESS = .85;" if glossy else "")+tail+code.substr(end)
	var head := text.find(";",text.find("shader_type"))+1
	text = text.substr(0,head)+("\n#define AGED" if aged else "")+"\n#include \"%s\"\n" % SHARED+("#include \"%s\"\n" % COAT if part else "")+text.substr(head)+"\n#include \"%s\"\n" % LIGHT
	return rooted(text,folder)

# 색 하나로 칠한 면은 공통 셰이더로 바꾼다. 유리는 색과 매끈함으로 가려낸다.
func replace(source: StandardMaterial3D) -> ShaderMaterial:
	if source.backlight_enabled or source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or source.emission_enabled \
			or source.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED or source.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED:
		return null
	# 값이 똑같은 칠은 재질 하나를 나눠 쓴다. 상자마다 재질을 따로 만든 곳이 많다.
	var key := [source.albedo_color,source.roughness,source.metallic,source.metallic_specular,source.cull_mode,source.albedo_texture,
			source.normal_texture if source.normal_enabled else null,source.normal_scale,source.uv1_scale,source.uv1_offset,source.uv1_triplanar,
			source.uv1_world_triplanar,source.vertex_color_use_as_albedo,source.vertex_color_is_srgb,source.get_meta("part",-1.)]
	if paints.has(key):
		return paints[key]
	var after := ShaderMaterial.new()
	paints[key] = after
	var needs := PackedStringArray()
	if source.albedo_texture:
		needs.append("SKIN")
		after.set_shader_parameter("skin",source.albedo_texture)
		after.set_shader_parameter("mapping",1 if not source.uv1_triplanar else 2 if source.uv1_world_triplanar else 3)
		after.set_shader_parameter("uv_scale",source.uv1_scale)
		after.set_shader_parameter("uv_offset",source.uv1_offset)
		if source.normal_enabled and source.normal_texture:
			needs.append("DENTS")
			after.set_shader_parameter("dents",source.normal_texture)
			after.set_shader_parameter("dent_depth",source.normal_scale)
		elif grained and source.metallic_specular>0. and (source.has_meta("part") or is_mortar(source.albedo_texture)):
			# 색 그림만 있고 평평한 시멘트와 회벽(학교, 신사, 담), 재료를 적어 둔 소품
			grade(after,needs,source)
		var kept := marks_of(source.albedo_texture) if aged else null
		if kept:
			needs.append("MARKS")
			after.set_shader_parameter("marks",kept)
	elif is_glass(source) and not source.has_meta("part"):
		needs.append("GLASS")
	elif grained and source.metallic_specular>0.:
		# 색만 있는 부재. 털과 천처럼 비침을 꺼 둔 것은 뺀다.
		grade(after,needs,source)
	after.shader = surface(needs,source.cull_mode==BaseMaterial3D.CULL_DISABLED)
	if soaks(source.albedo_texture):
		after.set_shader_parameter("finish_drain",1.)
	after.set_shader_parameter("finish_sheen",sheen_of(source))
	after.set_shader_parameter("tint",source.albedo_color)
	after.set_shader_parameter("rough",source.roughness)
	after.set_shader_parameter("metal",source.metallic)
	after.set_shader_parameter("shine",source.metallic_specular)
	after.set_shader_parameter("vertex_tint",source.vertex_color_use_as_albedo)
	after.set_shader_parameter("vertex_srgb",source.vertex_color_is_srgb)
	return after

# 재료의 결을 더한다. 어느 재료인지는 메타 "part" 로 정하고, 없으면 Surface.gdshader 가 색과 크기로 고른다.
func grade(after: ShaderMaterial,needs: PackedStringArray,source: StandardMaterial3D) -> void:
	needs.append("PARTS")
	after.set_shader_parameter("parts",grains())
	after.set_shader_parameter("part",source.get_meta("part",-1.))
	after.set_meta("plain",true)
	after.set_shader_parameter("finish_relief",PLAIN)

const MORTAR := ["concrete","plaster","mortar","p_conc"]
static func is_mortar(picture: Texture2D) -> bool:
	var name: String = (picture.get_meta("file","") as String).get_file().to_lower()
	return MORTAR.any(func(word: String) -> bool: return name.contains(word))

# 나무 그림은 바탕값이 무뎌도 중간 윤기를 준다. 털과 천처럼 비침을 꺼 둔 것은 그대로 둔다.
static func sheen_of(source: StandardMaterial3D) -> float:
	if source.metallic_specular<=0.:
		return -1.
	if not source.albedo_texture:
		return 0.
	var name: String = (source.albedo_texture.get_meta("file","") as String).get_file().to_lower()
	return 2. if ["wood","siding","sugi","timber"].any(func(word: String) -> bool: return name.contains(word)) else 0.

## 윤기를 켜고 끈다(0~1). 견줄 때 쓴다.
func set_sheen(strength: float) -> void:
	for mat in coated:
		mat.set_shader_parameter("finish_sheen_on",strength)

## 색만 있는 부재의 결을 켜고 끈다(0~1). 견주거나 잴 때 쓴다.
func set_grain(strength: float) -> void:
	for mat in coated:
		if mat.get_shader_parameter("parts"):
			mat.set_shader_parameter("parts_on",strength)
		if mat.has_meta("plain"):
			mat.set_shader_parameter("finish_relief",lerpf(1.,PLAIN,strength))

# 흙과 자갈, 낙엽과 풀의 그림. 빗물이 스며들어 고이지도 거울처럼 비치지도 않는다.
const SOAKING := ["soil","mud","gravel","litter","moss","grass","earth"]
static func soaks(picture: Texture2D) -> bool:
	if not picture:
		return false
	var name: String = (picture.get_meta("file","") as String).get_file().to_lower()
	return SOAKING.any(func(word: String) -> bool: return name.contains(word))

# 색 그림과 짝으로 만들어 둔 거칠기 그림
static func marks_of(picture: Texture2D) -> Texture2D:
	var path: String = picture.get_meta("file","")
	for tail: String in ["_Color.png","_Color.jpg"]:
		if path.ends_with(tail):
			var pair := path.trim_suffix(tail)+"_ORM.jpg"
			return HarePictures.file(pair) if FileAccess.file_exists(pair) else null
	return null

static func is_glass(source: StandardMaterial3D) -> bool:
	var c := source.albedo_color
	return not source.albedo_texture and c.to_html(false) in ["5d6462","4a4f55","4a5250"]

# 공통 셰이더에서 필요한 부분만 켠 것. 종류마다 하나만 만든다.
var surfaces: Dictionary = {}
func surface(needs: PackedStringArray,both_sides: bool) -> Shader:
	var key := "+".join(needs)+("|" if both_sides else "")
	if not surfaces.has(key):
		var head := "shader_type spatial;\n"
		if both_sides:
			head += "render_mode cull_disabled;\n#define TURN\n"
		if aged:
			head += "#define AGED\n"
		for word in needs:
			head += "#define "+word+"\n"
		var shader := Shader.new()
		shader.code = HareSwap.text((preload("res://shaders/Surface.gdshader") as Shader).code,["shader_type spatial;\n",head])
		surfaces[key] = shader
	return surfaces[key]
