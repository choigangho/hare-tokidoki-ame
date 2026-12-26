class_name HarePartGrain
## 색만 칠한 구조재에 재료의 결을 준다(shaders/PartGrain.gdshader). 색은 부르는 쪽이 정한 그대로 쓰고 때나 얼룩은 더하지 않는다.
## 구역 파일은 part_material 에서 재료마다 색을 적은 표를 넘긴다. 표에 없는 색이면 null 이라 원래 재질을 쓰면 된다.
##   var grained := HarePartGrain.pick(GRAINS,tint)
##   return grained if grained else super.part_material(tint)
## 재료마다 [스캔, 없을 때 그린 그림, 결 길이, 결 폭(m), 요철, 색에 비치는 정도, 거칠기, 거칠기 폭, 비침, 이어짐]
const KINDS := {
	# 대패질한 널과 기둥, 칠한 문틀
	"wood":["slate_planks","p_wood_fade",1.6,1.6,2.6,.8,.66,.9,.42,false],
	# 볕에 바래고 결이 일어난 널
	"old_wood":["slate_planks","p_wood_grey",1.3,1.3,3.6,1.,.80,.8,.36,false],
	# 여러 번 칠해 결이 얕게 남은 널과 비늘판
	"painted_wood":["slate_planks","p_siding_wood",1.6,1.6,1.8,.35,.55,.8,.48,false],
	# 고운 흙손 자국이 남은 회벽
	"plaster":["stucco_ochre","p_shikkui",.9,.9,.7,.22,.82,.5,.36,true],
	# 뿜칠한 모르타르 벽
	"spray":["spray_mortar","p_mortar_spray",.45,.45,1.,.30,.88,.5,.34,true],
	# 거푸집에서 떼어 낸 시멘트
	"cement":["pitted_concrete","p_conc_rough",1.7,1.7,.65,.40,.84,.6,.34,true],
	# 낱장 벽돌. 장마다 색이 달라 보이지 않게 밝고 어두운 자리는 거의 옮기지 않는다.
	"brick":["rough_concrete","p_stone_grain",.42,.42,.75,.08,.78,.6,.36,false],
	# 다듬은 화강암
	"stone":["step_granite","p_granite_tread",1.2,1.2,1.1,.60,.80,.6,.40,false],
	# 칠한 철판과 쇠붙이. 칠의 잔물결에 볕이 고르지 않게 비친다.
	"painted":["thick_paint","p_paint_metal",.8,.8,.35,.06,.42,.5,.55,false],
	# 유약 바른 기와와 타일
	"glazed":["enamel_metal","p_tile_square",.6,.6,1.6,.12,.46,.8,.48,false],
	# 불투명하게 칠한 창유리. 결 없이 둘레가 또렷이 비친다. 거칠기 .03 아래는 공통 마감도 결을 얹지 않는다.
	"pane":["thick_paint","p_paint_metal",1.6,1.6,.015,0.,.028,0.,1.,false],
}
# 널 그림 가운데 이음매가 없는 한 장
const BOARDS := {"slate_planks":Vector2(.808,.058)}
static var made: Dictionary = {}

static func pick(table: Dictionary,tint: String) -> ShaderMaterial:
	for kind: String in table:
		if tint in table[kind]:
			return of(kind,tint)
	return null

static func of(kind: String,tint: String) -> ShaderMaterial:
	var key := kind+tint
	var held: WeakRef = made.get(key)
	if held and held.get_ref():
		return held.get_ref()
	var row: Array = KINDS[kind]
	var scan := HareScans.ready([row[0]])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PartGrain.gdshader")
	mat.set_shader_parameter("skin",HareScans.picture(row[0],"Color") if scan else HarePictures.gen(row[1],"Color"))
	mat.set_shader_parameter("dents",HareScans.picture(row[0],"NormalGL") if scan else HarePictures.gen(row[1],"NormalGL"))
	if scan:
		mat.set_shader_parameter("marks",HareScans.picture(row[0],"ORM"))
	if scan and row[0] in BOARDS:
		mat.set_shader_parameter("board",BOARDS[row[0]])
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("span",Vector2(row[2],row[3]))
	mat.set_shader_parameter("dent_depth",row[4] if scan else minf(row[4],1.))
	mat.set_shader_parameter("shade",row[5])
	mat.set_shader_parameter("gloss",row[6])
	mat.set_shader_parameter("gloss_swing",row[7])
	mat.set_shader_parameter("shine",row[8])
	mat.set_shader_parameter("joined_up",row[9])
	made[key] = weakref(mat)
	return mat
