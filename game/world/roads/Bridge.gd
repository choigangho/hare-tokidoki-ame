class_name HareBridge extends "res://world/buildings/Shop.gd"
## 학교 쪽 길의 끝에서 상점길 쪽으로 +X. 상판 끝에서 같은 방향으로 곧장 상점길까지 내려간다.
## N290 H315에서 단 앞선 14점을 맞춰 단높이 15~16 cm, 디딤 약 29 cm, 폭 약 2.6 m, 아랫단 28개를 읽었다.
## 윗단 수와 상판 높이는 게임 지형에 맞춘 값이다. 사진의 계단은 서쪽 집에 거의 붙지만 카메라 가게 문 앞을 걸을 수 있게
## 폭은 2.5 m로 두고 동쪽 집과 함께 0.56 m 떼었다. 계단머리와 길가 기둥은 N241·N247·N254에서 쟀다.
const TOP := 9.58
const LOW := 3.36
const HALF := 1.10
const UPPER := 12
const LOWER := 28
const TREAD := .2857
const REST := 1.20
# 아래 X는 모두 상판 중심선의 끝(length)에서 잰 거리다.
const END := 9.0
const LAND_B := END-LOWER*TREAD
const LAND_A := LAND_B-REST
const START := LAND_A-UPPER*TREAD
const RISE := (TOP-LOW)/(UPPER+LOWER)
const MID := TOP-UPPER*RISE
const SHIFT := -.25
const WIDE := 1.25
const SKIRT := .15
# 계단 윗선에서 아랫면까지의 수직 두께. 이 아래로는 걸어서 지나간다.
const DEPTH := .84
const PAINT := "cdd5da"
const SHADE := "aab1ad"
const RAIL := "c3d3d4"
const RIM := "d6d9d2"
const SLAB := "898782"
const TILE := "tile"
const STEP := "step"
const DARK := "4f534e"
const CONCRETE := "b4ad9a"
# 계단머리와 윗단은 아랫단보다 서쪽으로 넓고, 양 끝을 연석 곁의 원기둥이 받친다.
const HEAD_E := -1.50
const HEAD_W := 1.80
const HEAD_MID := (HEAD_E+HEAD_W)*.5
const HEAD_HALF := (HEAD_W-HEAD_E)*.5
const FLARE := 4.2
const COLUMN := .28
const COLUMNS := [Vector2(-2.05,-1.60),Vector2(-1.55,1.90)]
# 선로 옆 기둥 위에서 상판이 양쪽으로 둥글게 넓어진다. N268 기둥과 난간 끝의 방위 차로 크기를 추정했다.
const PIER := 14.45
const BULGE := 2.2
const LAMP := .34
var length := 0.0

var grain: Texture2D
var approach := PackedVector2Array()

func part_material(tint: String) -> Material:
	if grain and tint in [TILE,STEP]:
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://shaders/StairTile.gdshader")
		tile.set_shader_parameter("grain",grain)
		tile.set_shader_parameter("bridge_inverse",global_transform.affine_inverse())
		tile.set_shader_parameter("rise",RISE)
		tile.set_shader_parameter("base",LOW)
		if tint==TILE:
			tile.set_shader_parameter("cell",.196)
		return tile
	if grain and tint in [SLAB,CONCRETE,PAINT,SHADE,RAIL]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/BridgeFinish.gdshader")
		mat.set_shader_parameter("grain",grain)
		mat.set_shader_parameter("bridge_inverse",global_transform.affine_inverse())
		mat.set_shader_parameter("corner",length+LAND_A)
		mat.set_shader_parameter("painted",tint in [PAINT,SHADE,RAIL])
		mat.set_shader_parameter("tint",Color(tint))
		return mat
	return super.part_material(tint)

func build(record: Dictionary,surface: Texture2D) -> void:
	grain = surface
	var a: Array = record.pts[0]
	var b: Array = record.pts[-1]
	position = Vector3(a[0],0,-float(a[1]))
	var axis := Vector3(b[0],0,-float(b[1]))-position
	length = axis.length()
	axis = axis.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	deck()
	stairs()
	handrail()
	details()
	finish_parts()

func half_at(x: float) -> float:
	return HALF+BULGE*smoothstep(6.,1.6,absf(x-PIER))

# 상판 가장자리. 계단머리로 갈수록 기둥 폭까지 벌어진다.
func rim_at(x: float,side: float) -> float:
	var head := (HEAD_W if side>0 else HEAD_E)+side*.05
	return lerpf(side*half_at(x),head,smoothstep(length+START-FLARE,length+START-.5,x))

func edge_at(x: float,side: float) -> Vector3:
	return Vector3(x,TOP,rim_at(x,side))

# 넓어지는 곡선을 따라가는 난간. 살은 가운데가 S자로 휜다.
func curved_fence(side: float,from: float,to: float) -> void:
	var line := PackedVector3Array()
	var count := ceili((to-from)/.12)
	for i in count+1:
		line.append(edge_at(lerpf(from,to,float(i)/count),side))
	var total := 0.
	for i in count:
		total += line[i].distance_to(line[i+1])
	for i in range(0,count,4):
		var a := line[i]
		var b := line[mini(i+4,count)]
		span(a+Vector3.UP*.06,b+Vector3.UP*.06,.115,.13,PAINT)
		span(a+Vector3.UP*1.13,b+Vector3.UP*1.13,.10,.05,RIM)
		span(a+Vector3.UP*.21,b+Vector3.UP*.21,.042,.041,RAIL)
	var gap := total/roundi(total/.152)
	var walked := 0.
	var next := 0.
	var index := 0
	for i in count:
		var step := line[i].distance_to(line[i+1])
		var u := line[i].direction_to(line[i+1])
		while next<=walked+step+.0001:
			var p := line[i]+u*(next-walked)
			if index%10==0:
				piece(p+Vector3.UP*.565,Vector3(.07,1.13,.07),RAIL,Basis(u,Vector3.UP,u.cross(Vector3.UP)))
			else:
				var way := 1. if index%2 else -1.
				var knots := [p+Vector3.UP*.21,p+Vector3.UP*.47,p+u*way*.045+Vector3.UP*.60,p-u*way*.045+Vector3.UP*.76,p+Vector3.UP*.89,p+Vector3.UP*1.11]
				for k in 5:
					var a: Vector3 = knots[k]
					var b: Vector3 = knots[k+1]
					if absf(a.x-b.x)+absf(a.z-b.z)<.001:
						piece((a+b)*.5,Vector3(.024,b.y-a.y,.024),RAIL)
					else:
						span(a,b,.024,.024,RAIL)
			index += 1
			next += gap
		walked += step

func fence(a: Vector3,b: Vector3) -> void:
	span(a+Vector3.UP*0.06,b+Vector3.UP*0.06,0.115,0.13,PAINT)
	span(a+Vector3.UP*1.13,b+Vector3.UP*1.13,0.128,0.05,RIM)
	span(a+Vector3.UP*1.075,b+Vector3.UP*1.075,0.05,0.06,RAIL)
	span(a+Vector3.UP*0.25,b+Vector3.UP*0.25,0.042,0.041,RAIL)
	var intervals := maxi(1,ceili(a.distance_to(b)/1.52))
	for i in range(intervals*10+1):
		var p := a.lerp(b,float(i)/(intervals*10))
		if i%10 == 0:
			piece(p+Vector3.UP*0.565,Vector3(0.085,1.13,0.085),RAIL)
			piece(p+Vector3.UP*0.155,Vector3(0.12,0.06,0.12),SHADE)
		else:
			piece(p+Vector3.UP*0.66,Vector3(0.026,0.84,0.026),RAIL)

func pier(tubes: Dictionary,x: float,r: float,top: float) -> void:
	tube(tubes,Vector3(x,(top+2.2)*.5,0),r,top-2.2,PAINT)
	tube(tubes,Vector3(x,top-.05,0),r+.10,.10,SHADE)

func deck() -> void:
	var far := length+START
	shell(.28,far)
	for side: float in [-1.,1.]:
		curved_fence(side,.60,far)
	for j in range(1,9):
		var h := (rim_at(j*3,1)-rim_at(j*3,-1))*.5-.08
		piece(Vector3(j*3,TOP+.005,(rim_at(j*3,1)+rim_at(j*3,-1))*.5),Vector3(.022,.005,h*2),DARK)
	var tubes := {}
	pier(tubes,PIER,.36,TOP-.86)
	for x: float in [5.75,7.05]:
		pier(tubes,x,.19,TOP-.80)
	# 가운데 기둥의 푸른 번호판. 숫자는 비운다.
	for side: float in [-1.,1.]:
		piece(Vector3(PIER+.2,5.35,side*.335),Vector3(.26,.34,.02),"35568f",Basis(Vector3.UP,side*.0))
	# 넓은 자리 한가운데의 둥근 등
	tube(tubes,Vector3(PIER,TOP+1.75,0),.045,3.5,SHADE)
	tube(tubes,Vector3(PIER,TOP+.12,0),.10,.24,SHADE)
	tube(tubes,Vector3(PIER,TOP+3.52,0),.13,.08,DARK)
	finish_tubes(tubes,20)
	var globe := SphereMesh.new()
	globe.radius = .21
	globe.height = .42
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("efece0")
	glow.roughness = .35
	globe.material = glow
	var node := MeshInstance3D.new()
	node.mesh = globe
	node.position = Vector3(PIER,TOP+3.75,0)
	add_child(node)
	# 전차선 위로 나온 검은 보호판
	for side: float in [-1.,1.]:
		for k in 4:
			var x := 8.2+k*1.18
			var z := half_at(x)
			var turn := Basis(Vector3.RIGHT,side*.30)
			piece(Vector3(x,TOP-.50,side*(z+.52)),Vector3(.86,.035,1.12),"24292b",turn)
			for dx: float in [-.36,.36]:
				span(Vector3(x+dx,TOP-.16,side*(z+.02)),Vector3(x+dx,TOP-.62,side*(z+.98)),.035,.035,DARK)
	# 학교 비탈의 잘린 면을 막고 양쪽 비탈과 맞닿는 교대.
	piece(Vector3(1.31,6.21,.88),Vector3(4.15,5.39,4.58),SLAB)
	piece(Vector3(2.77,8.81,.88),Vector3(1.47,.29,4.72),CONCRETE)
	# 기단은 비스듬한 기존 돌담의 뒤쪽을 채우며 선로 쪽에서 흙 아래가 보이지 않게 한다.
	piece(Vector3(4.03,4.50,.91),Vector3(2.42,1.38,4.01),SLAB,Basis(Vector3.UP,.146))
	piece(Vector3(4.04,5.18,.91),Vector3(2.49,.19,4.08),CONCRETE,Basis(Vector3.UP,.146))
	piece(Vector3(4.67,3.87,.73),Vector3(1.45,.84,4.21),DARK,Basis(Vector3.UP,.146))
	for sign_z: float in [-1.,1.]:
		var wing := .88+sign_z*2.22
		piece(Vector3(2.4,6.21,wing),Vector3(2.35,5.18,.31),CONCRETE)
		piece(Vector3(2.82,8.38,wing),Vector3(1.63,.77,.37),SLAB)
	for z: float in [-1.11,-.16,.79,1.74,2.69]:
		for y: float in [5.16,6.74,8.32]:
			piece(Vector3(3.392,y,z),Vector3(.022,.092,.092),DARK)

# 상판의 윗면·옆판·아랫면. 옆판 아래는 안쪽으로 둥글게 말린다.
func shell(from: float,to: float) -> void:
	var count := ceili((to-from)/.2)
	for part in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings: Array[PackedVector2Array] = []
		var xs := PackedFloat32Array()
		for i in count+1:
			var x := lerpf(from,to,float(i)/count)
			xs.append(x)
			var h := (rim_at(x,1)-rim_at(x,-1))*.5
			var mid := (rim_at(x,1)+rim_at(x,-1))*.5
			if part==0:
				rings.append(PackedVector2Array([Vector2(mid-h+.04,TOP+.004),Vector2(mid+h-.04,TOP+.004)]))
			else:
				var o := h+.06
				var ring := PackedVector2Array([Vector2(o-.12,TOP+.02),Vector2(o,TOP+.02),Vector2(o,TOP-.48),Vector2(o-.06,TOP-.60),
					Vector2(o-.22,TOP-.68),Vector2(h*.35,TOP-.84),Vector2(-h*.35,TOP-.84),Vector2(-o+.22,TOP-.68),
					Vector2(-o+.06,TOP-.60),Vector2(-o,TOP-.48),Vector2(-o,TOP+.02),Vector2(-o+.12,TOP+.02)])
				for k in ring.size():
					ring[k].x += mid
				rings.append(ring)
		for i in count:
			for k in rings[i].size()-1:
				var p := [Vector3(xs[i],rings[i][k].y,rings[i][k].x),Vector3(xs[i+1],rings[i+1][k].y,rings[i+1][k].x),
					Vector3(xs[i+1],rings[i+1][k+1].y,rings[i+1][k+1].x),Vector3(xs[i],rings[i][k+1].y,rings[i][k+1].x)]
				var normal: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
				# 윗면은 위로, 나머지는 상판 가운데에서 바깥으로 향한다.
				var out: Vector3 = Vector3.UP if part==0 else ((p[0]+p[2])*.5-Vector3((xs[i]+xs[i+1])*.5,TOP-.35,(rim_at(xs[i],1)+rim_at(xs[i],-1))*.5))
				var order := [0,1,2,0,2,3]
				if normal.dot(out)<0:
					normal = -normal
					order.reverse()
				for q: int in order:
					tool.set_normal(normal)
					tool.add_vertex(p[q])
		var node := MeshInstance3D.new()
		node.name = "DeckTop" if part==0 else "DeckShell"
		node.mesh = tool.commit()
		node.material_override = part_material(TILE if part==0 else PAINT)
		add_child(node)

func stairs() -> void:
	var skin := SKIRT+.02
	for flight in 2:
		var x := length+(START if flight==0 else LAND_B)
		var high := TOP if flight==0 else MID
		var count := UPPER if flight==0 else LOWER
		var half := HEAD_HALF if flight==0 else WIDE
		var mid := HEAD_MID if flight==0 else SHIFT
		var run := count*TREAD
		for i in count:
			var h := high-(i+1)*RISE
			# 마지막 단은 바닥과 같은 높이라 판을 두지 않고 챌면만 남는다.
			if flight==1 and i==count-1:
				continue
			piece(Vector3(x+(i+.5)*TREAD,h-.14,mid),Vector3(TREAD+.004,.28,half*2),STEP)
			piece(Vector3(x+(i+1)*TREAD-.018,h+.002,mid),Vector3(.034,.007,half*2),DARK)
		# 첫 단 챌면은 위 바닥의 옆면이다. 상자형 거더와 양옆 판을 경사에 맞춘다.
		var a := Vector3(x,high,mid)
		var b := Vector3(x+run,high-count*RISE,mid)
		var low := Vector3.UP*(DEPTH-.24)
		span(a-low,b-low,half*2+.02,.38,PAINT)
		for side: float in [-1,1]:
			var z := Vector3.BACK*side*(half+SKIRT*.5)
			fence(a+z,b+z)
			span(a+z-Vector3.UP*.30,b+z-Vector3.UP*.30,SKIRT,.80,PAINT)
			span(a+z-Vector3.UP*.72,b+z-Vector3.UP*.72,skin+.03,.035,SHADE)
	var center := length+(LAND_A+LAND_B)*.5
	var broad := (HEAD_HALF+SKIRT)*2
	piece(Vector3(center,MID-.14,HEAD_MID),Vector3(REST+.004,.28,HEAD_HALF*2),TILE)
	piece(Vector3(center,MID-.52,HEAD_MID),Vector3(REST+.12,.50,broad),PAINT)
	for side: float in [-1,1]:
		var z := HEAD_MID+side*(HEAD_HALF+SKIRT*.5)
		var from := Vector3(length+LAND_A,MID,z)
		fence(from,Vector3(length+LAND_B,MID,z))
		span(from-Vector3.UP*.3,Vector3(length+LAND_B,MID-.3,z),SKIRT,.80,PAINT)
	# 아랫단보다 넓은 참의 서쪽 끝은 짧은 난간으로 막는다.
	var a := Vector3(length+LAND_B,MID,SHIFT+WIDE+SKIRT*.5)
	var b := Vector3(length+LAND_B,MID,HEAD_W+SKIRT*.5)
	fence(a,b)
	span(a-Vector3.UP*.3,b-Vector3.UP*.3,SKIRT,.80,PAINT)
	columns()
	foot()

func columns() -> void:
	# N247 H180. 길가의 흰 원기둥 두 개가 계단머리의 양 끝을 받친다.
	var tubes := {}
	for at: Vector2 in COLUMNS:
		var top := step_height(length+at.x)-.35
		tube(tubes,Vector3(length+at.x,(top+2.6)*.5,at.y),COLUMN,top-2.6,PAINT)
		tube(tubes,Vector3(length+at.x,3.62,at.y),COLUMN+.017,.09,SHADE)
	# 동쪽 기둥의 푸른 번호판. 숫자는 비운다.
	piece(Vector3(length+COLUMNS[0].x-COLUMN,5.0,COLUMNS[0].y),Vector3(.02,.24,.26),"35568f")
	finish_tubes(tubes,20)

func foot() -> void:
	var x := length+END
	# 난간이 끝나는 돌기둥. 동쪽 기둥에 안내판이 붙는다.
	for side: float in [-1,1]:
		var z := SHIFT+side*(WIDE+SKIRT*.5+.02)
		piece(Vector3(x-.06,LOW+.40,z),Vector3(.46,1.10,.27),CONCRETE)
		piece(Vector3(x-.06,LOW+.965,z),Vector3(.50,.05,.31),"c2bdad")
	piece(Vector3(x+.178,LOW+.55,SHIFT-WIDE-.095),Vector3(.012,.40,.17),"9d3a2c")
	for i in 4:
		piece(Vector3(x+.186,LOW+.68-.075*i,SHIFT-WIDE-.095),Vector3(.006,.022,.11),"e2d6c0")
	# 발치의 옅은 타일과 격자 배수구
	piece(Vector3(x+.42,LOW-.09,SHIFT),Vector3(.86,.2,WIDE*2+.24),TILE)
	piece(Vector3(x+.99,LOW-.095,SHIFT),Vector3(.29,.2,WIDE*2+.3),"6b6c69")
	for i in 46:
		piece(Vector3(x+.99,LOW+.008,SHIFT-WIDE-.12+i*.061),Vector3(.25,.012,.018),"343835")
	for i in 3:
		piece(Vector3(x+.91+i*.08,LOW+.011,SHIFT),Vector3(.016,.012,WIDE*2+.26),"3c403d")

func step_height(x: float) -> float:
	var d := x-length
	if d<LAND_B:
		return lerpf(TOP,MID,clampf((d-START)/(LAND_A-START),0,1))
	return lerpf(MID,LOW,clampf((d-LAND_B)/(END-LAND_B),0,1))

func floor_for(flat: Vector2, feet: float, ground: float) -> float:
	var local := to_local(Vector3(flat.x,0,flat.y))
	var x := local.x
	var z := local.z
	if absf(feet-TOP)<.6 and x> -1.6 and x<1.9 and absf(z)<1.94:
		var pt := Vector2(x,z)
		for i in range(0,approach.size(),2):
			var near := Geometry2D.get_closest_point_to_segment(pt,approach[i],approach[i+1])
			if pt.distance_squared_to(near)<.29*.29:
				return -INF
	if x < -0.2 or x > length+END+.45 or absf(z)>maxf(half_at(x),HEAD_W)+1.1:
		return ground
	var d := x-length
	# 돌기둥 옆으로 들어서는 폭은 계단 안쪽과 같다.
	var lower := d>=LAND_A+.2 and d<=END
	var on_lower := lower and absf(z-SHIFT)<WIDE-.23
	var on_upper := x>=.25 and d<LAND_A+.4 and z>rim_at(x,-1)+.23 and z<rim_at(x,1)-.23
	var on_rest := d>=LAND_A and d<LAND_B-.23 and z>HEAD_E+.18 and z<HEAD_W-.18
	var level := step_height(x)
	if on_upper and absf(feet-TOP)<.3 and Vector2(x-PIER,z).length()<LAMP:
		return -INF
	if (on_lower or on_upper or on_rest) and absf(feet-level)<=0.30:
		return level
	if Vector2(x-PIER,z).length()<.62:
		return -INF
	for at: Vector2 in COLUMNS:
		if Vector2(d,z).distance_squared_to(at)<.56*.56 and feet<MID-1.:
			return -INF
	# 상판 밑의 차도와 계단 밑의 골목은 독립된 높이를 유지한다. 낮은 거더 밑은 막는다.
	# 발치를 지나면 양옆 돌기둥만 남는다.
	if d>END and d<END+.42:
		return -INF if absf(absf(z-SHIFT)-WIDE-.095)<.36 else ground
	if d>LAND_A and d<=END and absf(z-SHIFT)<WIDE+SKIRT+.22 and level-DEPTH-feet<1.82:
		return -INF
	return ground

# 상판에서 발치까지 양쪽에 이어지는 손잡이. 참 끝에서 아랫단 폭으로 꺾인다.
func grip_path(side: float) -> PackedVector3Array:
	var z := (HEAD_W if side>0 else HEAD_E)-side*.084
	var out := SHIFT+side*(WIDE-.10)
	return PackedVector3Array([Vector3(length+START-.3,TOP+.66,z),Vector3(length+START-.3,TOP+.85,z),
		Vector3(length+START,TOP+.85,z),Vector3(length+LAND_A,MID+.85,z),
		Vector3(length+LAND_B-.12,MID+.85,z),Vector3(length+LAND_B,MID+.85,out),
		Vector3(length+END-.34,step_height(length+END-.34)+.85,out)])

func handrail() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("b5b8ad")
	steel.roughness = .38
	steel.metallic = .45
	var pipe := CylinderMesh.new()
	pipe.radial_segments = 12
	pipe.top_radius = .024
	pipe.bottom_radius = .024
	pipe.height = 1.
	var elbow := SphereMesh.new()
	elbow.radial_segments = 12
	elbow.rings = 6
	elbow.radius = .025
	elbow.height = .05
	var tubes: Array[Transform3D] = []
	var ends: Array[Transform3D] = []
	for side: float in [-1.,1.]:
		var path := grip_path(side)
		span(path[0],Vector3(length+START-.3,TOP+.66,rim_at(length+START-.3,side)),.041,.041,SHADE)
		for i in path.size():
			var at := path[i]
			ends.append(Transform3D(Basis.IDENTITY,at))
			if i==0:
				continue
			var start := path[i-1]
			var dir := start.direction_to(at)
			var axis := Basis.IDENTITY if absf(dir.y)>.999 else Basis(Vector3.UP.cross(dir).normalized(),Vector3.UP.angle_to(dir))
			tubes.append(Transform3D(axis*Basis.from_scale(Vector3(1,start.distance_to(at),1)),(start+at)*.5))
		for i: int in [1,2,3,5]:
			var line_a := path[i]
			var line_b := path[i+1]
			var offset := Vector3(0,0,side*(.134 if i<4 else .16))
			var spans := maxi(1,ceili(line_a.distance_to(line_b)/1.52))
			for j in range(spans+1):
				if j==0 and i in [2,3]:
					continue
				var at := line_a.lerp(line_b,float(j)/spans)
				piece(at-Vector3.UP*.063,Vector3(.032,.127,.032),SHADE)
				span(at-Vector3.UP*.11,at-Vector3.UP*.11+offset,.04,.034,SHADE)
				piece(at-Vector3.UP*.11+offset,Vector3(.073,.095,.073),SHADE)
	for mesh: Mesh in [pipe,elbow]:
		var group := MultiMesh.new()
		group.mesh = mesh
		group.transform_format = MultiMesh.TRANSFORM_3D
		var items := tubes if mesh==pipe else ends
		group.instance_count = items.size()
		for i in items.size():
			group.set_instance_transform(i,items[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = group
		node.material_override = steel
		add_child(node)

func details() -> void:
	# 층계가 시작되는 곳마다 마모된 밝은 끝선
	piece(Vector3(length+START-.04,TOP+.006,HEAD_MID),Vector3(.069,.01,HEAD_HALF*2),"c8b77d")
	piece(Vector3(length+LAND_B-.04,MID+.004,SHIFT),Vector3(.069,.01,WIDE*2),"c8b77d")

func join_approach(rails: Array,road_end: Vector2) -> void:
	# 흰색 길가 난간과 녹색 도로 난간의 실제 끝점을 육교 입구에 연결한다.
	var start := Vector3(.60,TOP,-HALF)
	var bank := Vector3.INF
	for line: PackedVector3Array in rails:
		if line.is_empty():
			continue
		var end := to_local(line[-1])
		if end.distance_to(start)<bank.distance_to(start):
			bank = end
	var road := to_local(Vector3(road_end.x,9.53,road_end.y))
	if bank.distance_to(start)>2.1 or road.distance_to(Vector3(.6,TOP,HALF))>1.25:
		push_error("[town] 육교 입구 도로 난간 좌표 확인 필요")
		return
	var link := preload("res://world/buildings/Structure.gd").new()
	add_child(link)
	for anchor: Vector3 in [bank,road]:
		var target := Vector3(.60,TOP,signf(anchor.z)*HALF)
		approach.append(Vector2(anchor.x,anchor.z))
		approach.append(Vector2(target.x,target.z))
		var white := anchor.z<0
		var tint := "cecbb7" if white else RAIL
		var height := .855 if white else 1.075
		link.span(anchor-Vector3.UP*.09,target-Vector3.UP*.09,.17,.30,"969285")
		for h: float in [height-.55,height-.28,height]:
			link.span(anchor+Vector3.UP*h,target+Vector3.UP*h,.044,.05,tint)
		if white:
			link.piece(anchor.lerp(target,.5)+Vector3.UP*.45,Vector3(.066,.88,.066),tint)
	link.finish_parts()
