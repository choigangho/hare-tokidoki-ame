class_name HareBrush
## 거리 사진에 보이는 덤불을 직접 만든 모형. 잎 한 장 한 장이 면이다. 스캔 파일이 없어도 선다.
## 종류: evergreen 잔잎 상록 떨기, round 가지 끝에 잎이 모이는 둥근 떨기, sasa 조릿대, dry 마른 대, maple 단풍 든 가지.
const KINDS := {
	"evergreen": {"leaf": [.044,.021], "tones": ["2c4a25","37592b","456a36","547a40","8b7a45"], "stem": "5a4a38"},
	"round": {"leaf": [.050,.023], "tones": ["6a9336","7ea644","94b957","5b8230","a8743f"], "stem": "6b5a42"},
	"sasa": {"leaf": [.19,.021], "tones": ["64873a","789a48","527431","93ad5c"], "stem": "8b9a55"},
	"maple": {"leaf": [.052,.040], "tones": ["7d4c26","8f602e","6d3b25","5f5a30","a07a3e"], "stem": "5a4636"},
	"dry": {"leaf": [.15,.015], "tones": ["a38d62","86734c","b5a077","75654a"], "stem": "94805a"},
}
static var made := {}
static var coat: ShaderMaterial

## 자리마다 모양 셋을 돌려 쓰고 near 미터보다 멀면 잎을 줄이고 키운 모양으로 바꾼다. 걷는 판정은 만들지 않는다.
static func scatter(parent: Node3D,kind: String,spots: Array[Transform3D],reach := 70.,near := 12.) -> void:
	if not coat:
		coat = ShaderMaterial.new()
		coat.shader = preload("res://shaders/BrushLeaf.gdshader")
	for n in 3:
		var mine: Array[Transform3D] = []
		for i in range(n,spots.size(),3):
			mine.append(spots[i])
		if not mine:
			continue
		for far in 2:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = shape(kind,n,far==1)
			batch.instance_count = mine.size()
			for i in mine.size():
				batch.set_instance_transform(i,mine[i])
			var node := MultiMeshInstance3D.new()
			node.name = "Brush_%s_%d_%d" % [kind,n,far]
			node.multimesh = batch
			node.material_override = coat
			node.visibility_range_begin = near if far else 0.
			node.visibility_range_end = reach if far else near
			parent.add_child(node)

static func shape(kind: String,turn: int,far: bool) -> ArrayMesh:
	var ticket := [kind,turn,far]
	if made.has(ticket):
		return made[ticket]
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([kind,turn])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="sasa" or kind=="dry":
		cane(tool,luck,KINDS[kind],kind=="dry",far)
	else:
		twig(tool,luck,KINDS[kind],kind=="round",far)
	made[ticket] = tool.commit()
	return made[ticket]

# 위로 뻗는 잔가지. 곁가지마다 잎이 어긋나게 돋고 끝에는 여러 장이 모인다.
static func twig(tool: SurfaceTool,luck: RandomNumberGenerator,look: Dictionary,tufted: bool,far: bool) -> void:
	var main := bough(Vector3.ZERO,Vector3(luck.randf_range(-.2,.2),1.,luck.randf_range(-.2,.2)).normalized(),.40,luck)
	stalk(tool,main,.004,look.stem)
	for s in 8:
		var from: Vector3 = main[1].lerp(main[2],s/7.*1.) if s>3 else main[0].lerp(main[1],.35+s/3.*.65)
		var way := Vector3(cos(s*2.4+luck.randf()),luck.randf_range(.35,1.),sin(s*2.4+luck.randf())).normalized()
		var side := bough(from,way,luck.randf_range(.13,.22),luck)
		if not far:
			stalk(tool,side,.0022,look.stem)
		var step := 3 if far else 1
		for i in range(0,11,step):
			var end := i>=(4 if tufted else 7)
			var f := 1. if end else (i+1)/(5. if tufted else 8.)
			var at: Vector3 = side[0].lerp(side[1],f*2.) if f<.5 else side[1].lerp(side[2],f*2.-1.)
			var spin := i*2.4+s
			var out := (Vector3(cos(spin),0,sin(spin))*(.95 if end else .8)+way*(.45 if end else .55)+Vector3(0,.12,0)).normalized()
			leaf(tool,luck,at,out,look,1.65 if far else 1.)

# 곧은 대와 늘어진 긴 잎. 마른 대는 비스듬히 눕고 잎이 아래로 처진다.
static func cane(tool: SurfaceTool,luck: RandomNumberGenerator,look: Dictionary,dead: bool,far: bool) -> void:
	for c in (6 if dead else 3):
		var lean := Vector3(luck.randf_range(-.32,.32),1.,luck.randf_range(-.32,.32))
		var foot := Vector3(luck.randf_range(-.12,.12),0,luck.randf_range(-.12,.12))
		var stem := bough(foot,lean.normalized(),luck.randf_range(.75,1.25),luck)
		stalk(tool,stem,.0045,look.stem)
		for s in (3 if dead else 9):
			var f := luck.randf_range(.25 if dead else .35,1.)
			var at: Vector3 = stem[0].lerp(stem[1],f*2.) if f<.5 else stem[1].lerp(stem[2],f*2.-1.)
			var side := luck.randf()*TAU
			for i in range(0,5,3 if far else 1):
				var turn := side+(i-2)*.42
				var out := Vector3(cos(turn),luck.randf_range(-1.1,-.1) if dead else luck.randf_range(-.35,.55),sin(turn)).normalized()
				leaf(tool,luck,at+out*.02,out,look,1.6 if far else 1.,.55)

static func bough(from: Vector3,way: Vector3,length: float,luck: RandomNumberGenerator) -> Array:
	var mid := from+way*length*.5+Vector3(luck.randf_range(-.06,.06),0,luck.randf_range(-.06,.06))*length
	return [from,mid,mid+(way+Vector3(0,-.12,0)).normalized()*length*.5]

static func stalk(tool: SurfaceTool,line: Array,radius: float,tone: String) -> void:
	tool.set_color(Color(tone).srgb_to_linear())
	tool.set_uv(Vector2(-1,0))
	var side := (line[2]-line[0] as Vector3).cross(Vector3(.3,.1,1.)).normalized()
	var other := (line[2]-line[0] as Vector3).cross(side).normalized()
	for k in 2:
		for i in 3:
			var a := side.rotated(other.cross(side),i*TAU/3.)
			var b := side.rotated(other.cross(side),(i+1)*TAU/3.)
			var thin := 1.-k*.35
			var row := [line[k]+a*radius*thin,line[k]+b*radius*thin,line[k+1]+a*radius*(thin-.35),line[k+1]+b*radius*(thin-.35)]
			for n: int in [0,2,1,1,2,3]:
				tool.set_normal(a if n%2==0 else b)
				tool.add_vertex(row[n])

# 여섯 점으로 만든 타원꼴 잎. 양옆 법선을 벌려 가운데가 접힌 것처럼 빛을 받는다.
static func leaf(tool: SurfaceTool,luck: RandomNumberGenerator,at: Vector3,out: Vector3,look: Dictionary,grow: float,droop := .12) -> void:
	var long: float = look.leaf[0]*luck.randf_range(.75,1.15)*grow
	var half: float = look.leaf[1]*.5*luck.randf_range(.85,1.15)*grow
	var side := out.cross(Vector3.UP)
	side = side.normalized() if side.length()>.05 else Vector3.RIGHT
	side = side.rotated(out,luck.randf_range(-.5,.5))
	var up := side.cross(out).normalized()
	var fall := Vector3(0,-long*droop,0)
	var tones: Array = look.tones
	# 마지막 색은 드물게 섞이는 묵은 잎이나 새순이다.
	var tone := Color(tones[-1] if luck.randf()<.09 else tones[luck.randi()%(tones.size()-1)]).srgb_to_linear()
	var row := [at,at+out*long*.34-side*half+fall*.12,at+out*long*.34+side*half+fall*.12,
		at+out*long*.72-side*half*.78+fall*.5,at+out*long*.72+side*half*.78+fall*.5,at+out*long+fall]
	var uv := [Vector2(.5,0),Vector2(0,.34),Vector2(1,.34),Vector2(.1,.72),Vector2(.9,.72),Vector2(.5,1)]
	var tilt := [0.,-.45,.45,-.45,.45,0.]
	for n: int in [0,1,2,1,3,2,2,3,4,3,5,4]:
		tool.set_color(tone)
		tool.set_uv(uv[n])
		tool.set_normal((up+side*tilt[n]).normalized())
		tool.add_vertex(row[n])
