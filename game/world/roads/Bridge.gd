class_name HareBridge extends "res://world/buildings/Shop.gd"
## 학교 쪽 길의 끝에서 상점길 쪽으로 +X. 상판 끝에서 같은 방향으로 곧장 상점길까지 내려간다.
## N290 H315에서 단 앞선 14점을 맞춰 단높이 15~16 cm, 디딤 약 29 cm, 폭 약 2.6 m, 아랫단 28개를 읽었다.
## 윗단 수와 상판 높이는 게임 지형에 맞춘 값이다. 사진의 계단은 서쪽 집에 거의 붙지만 카메라 가게 문 앞을 걸을 수 있게
## 폭은 2.5 m로 두고 동쪽 집과 함께 0.56 m 떼었다. 계단머리와 길가 기둥은 N241·N247·N254에서 쟀다.
const TOP := 9.58
const LOW := 3.36
# 계단 발치에서 이만큼은 밑이 창고처럼 막혀 있다. 이보다 안쪽은 원래도 동쪽이 막힌 자투리다.
const STORE := 7.2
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
const RAIL := "b3cdc9"
const RIM := "a9c7c4"
const SLAB := "898782"
const TILE := "tile"
const DECK := "deck"
const WOOD := "6d6e73"
const FRAME := "474a53"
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
# N239. 의자 셋은 등을 두르고 계단 쪽 하나는 바깥으로 뻗는다. 사진의 모서리를 바닥에 되비추어 쟀다.
# 등에서 의자 안쪽까지, 의자 폭, 의자 길이.
const SEAT_IN := .61
const SEAT_W := .43
const SEAT_L := 1.06
var length := 0.0

var grain: Texture2D
var approach := PackedVector2Array()

func part_material(tint: String) -> Material:
	if grain and tint in [TILE,STEP,DECK]:
		var tile := ShaderMaterial.new()
		tile.shader = preload("res://shaders/StairTile.gdshader")
		tile.set_shader_parameter("grain",grain)
		tile.set_shader_parameter("bridge_inverse",global_transform.affine_inverse())
		tile.set_shader_parameter("rise",RISE)
		tile.set_shader_parameter("base",LOW)
		if tint==TILE:
			tile.set_shader_parameter("cell",.196)
		tile.set_shader_parameter("deck",tint==DECK)
		tile.set_shader_parameter("calm",.6)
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
	grime()
	finish_parts()

# 밑면의 강판 이음마다 점점이 밴 녹과 옆판에 흘러내린 물때(N253 H000~H090)
func grime() -> void:
	var marks := HareMarks.new(253)
	marks.name = "BridgeMarks"
	add_child(marks)
	# 자국은 마을 좌표로 놓으므로 육교의 자리를 되돌린다.
	marks.transform = transform.affine_inverse()
	var rng := RandomNumberGenerator.new()
	rng.seed = 253
	var far := length+BEND
	var seams := SurfaceTool.new()
	seams.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rust := SurfaceTool.new()
	rust.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := 8.2
	while x<far:
		var half := (rim_at(x,1.)-rim_at(x,-1.))*.5
		var mid := (rim_at(x,1.)+rim_at(x,-1.))*.5
		# 밑면을 따라 꺾이는 이음 줄. 둘레에 녹을 뿌린다.
		var edge := [Vector2(mid-half+.16,-.68),Vector2(mid-half*.35,-.84),Vector2(mid+half*.35,-.84),Vector2(mid+half-.16,-.68)]
		for k in 3:
			var p: Vector2 = edge[k]
			var q: Vector2 = edge[k+1]
			var down := Vector3(0,-absf(q.x-p.x),(q.y-p.y)*signf(q.x-p.x)).normalized()
			var ends: Array = []
			for corner: Array in [[p,-1.],[p,1.],[q,1.],[q,-1.]]:
				ends.append(Vector3(x+corner[1]*.004,TOP+corner[0].y,corner[0].x)+down*.004)
			facet(seams,ends,down)
			for n in (5 if k==1 else 7)+rng.randi()%4:
				var on := p.lerp(q,rng.randf())
				blotch(rust,rng,Vector3(x+rng.randfn(0.,.025),TOP+on.y,on.x)+down*.007,down)
		x += rng.randf_range(1.7,2.3)
	for item: Array in [["BridgeSeams",seams,"262220"],["BridgeRust",rust,"24150e"]]:
		var node := MeshInstance3D.new()
		node.name = item[0]
		node.mesh = (item[1] as SurfaceTool).commit()
		node.material_override = part_material(item[2])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	for i in 34:
		var side := -1. if i%2 else 1.
		var d := rng.randf_range(4.5,far)
		var ahead := edge_at(d+.05,side)-edge_at(d-.05,side)
		var out := Vector3(-ahead.z*side,0,ahead.x*side).normalized()
		var at := edge_at(d,side)+out*.062+Vector3.UP*.01
		marks.put("drip",global_transform*at,global_transform.basis*out,Vector2(rng.randf_range(.18,.45),rng.randf_range(.25,.48)),rng.randf_range(.25,.6))
	marks.finish()

# 칠이 들떠 녹이 밴 자리 하나. 둘레가 들쭉날쭉한 작은 조각이다.
func blotch(tool: SurfaceTool,rng: RandomNumberGenerator,at: Vector3,down: Vector3) -> void:
	var u := Vector3.RIGHT
	var v := down.cross(u)
	var size := rng.randf_range(.010,.024)*(2.2 if rng.randf()<.15 else 1.)
	var long := rng.randf_range(1.,2.2)
	var turn := rng.randf()*TAU
	var ring: Array = []
	for i in 8:
		var a := TAU*i/8.
		var r := size*rng.randf_range(.55,1.25)
		var flat := Vector2(cos(a)*r*long,sin(a)*r).rotated(turn)
		ring.append(at+u*flat.x+v*flat.y)
	for i in 8:
		facet(tool,[at,ring[i],ring[(i+1)%8],at],down)

func half_at(x: float) -> float:
	return HALF+BULGE*smoothstep(6.,1.6,absf(x-PIER))

# 상판 가장자리. 계단머리로 갈수록 기둥 폭까지 벌어진다.
func rim_at(x: float,side: float) -> float:
	var head := (HEAD_W if side>0 else HEAD_E)+side*.05
	return lerpf(side*half_at(x),head,smoothstep(length+START-FLARE,length+START-.5,x))

func edge_at(x: float,side: float) -> Vector3:
	return Vector3(x,TOP,rim_at(x,side))

# 넓어지는 곡선을 따라가는 난간. 살마다 한 번 꺾이고, 꺾이는 높이가 물결처럼 이어진다(N239).
func curved_fence(side: float,from: float,to: float) -> void:
	var line := PackedVector3Array()
	var count := ceili((to-from)/.12)
	for i in count+1:
		line.append(edge_at(lerpf(from,to,float(i)/count),side))
	var total := 0.
	for i in count:
		total += line[i].distance_to(line[i+1])
	for i in range(0,count,2):
		var a := line[i]
		var b := line[mini(i+2,count)]
		span(a+Vector3.UP*.075,b+Vector3.UP*.075,.15,.17,PAINT)
		span(a+Vector3.UP*1.12,b+Vector3.UP*1.12,.15,.055,RIM)
		span(a+Vector3.UP*1.085,b+Vector3.UP*1.085,.07,.03,RAIL)
	var gap := total/roundi(total/.143)
	var walked := 0.
	var next := 0.
	var index := 0
	for i in count:
		var step := line[i].distance_to(line[i+1])
		var u := line[i].direction_to(line[i+1])
		var axes := Basis(u,Vector3.UP,u.cross(Vector3.UP))
		while next<=walked+step+.0001:
			var p := line[i]+u*(next-walked)
			if index%11==0:
				piece(p+Vector3.UP*.60,Vector3(.105,1.0,.075),RAIL,axes)
			else:
				# 안쪽에서 보아 오른쪽으로 갈수록 내려간다.
				var knee := .60+.31*cos(next*3.05*side)
				var shift := u*side*.036
				piece(p-shift+Vector3.UP*(1.09+knee+.035)*.5,Vector3(.028,1.055-knee,.032),RAIL,axes)
				piece(p+shift+Vector3.UP*(.15+knee-.035)*.5,Vector3(.028,knee-.185,.032),RAIL,axes)
				span(p-shift*1.25+Vector3.UP*(knee+.052),p+shift*1.25+Vector3.UP*(knee-.052),.036,.036,RAIL)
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
	if r<=.3:
		tube(tubes,Vector3(x,(top+2.2)*.5,0),r,top-2.2,PAINT)
		return
	# 큰길 쪽 굵은 기둥은 위가 누렇게 바랬고 밑으로 갈수록 희다(N253 H000).
	const PARTS := 40
	var tall := (top-2.2)/PARTS
	for i in PARTS:
		var tint := Color("d9d9d3").lerp(Color("d3c69f"),smoothstep(.10,1.,(i+.5)/PARTS))
		tube(tubes,Vector3(x,2.2+(i+.5)*tall,0),r,tall+.002,tint.to_html(false))

func deck() -> void:
	var far := length+START
	shell(.28,far)
	for side: float in [-1.,1.]:
		curved_fence(side,.60,far)
	var tubes := {}
	pier(tubes,PIER,.36,TOP-.86)
	for x: float in [5.75,7.05]:
		pier(tubes,x,.19,TOP-.80)
	finish_tubes(tubes,20)
	lamp()
	seats()
	# 학교 비탈의 잘린 면을 막고 양쪽 비탈과 맞닿는 교대.
	piece(Vector3(.91,6.21,.88),Vector3(3.35,5.39,4.58),SLAB)
	piece(Vector3(2.37,8.81,.88),Vector3(1.47,.29,4.58),CONCRETE)
	# 선로 쪽 앞면은 RailAbut.gd가 비스듬한 콘크리트 한 장으로 덮는다.

# 반지름과 높이를 차례로 적은 옆모습을 한 바퀴 돌린다.
func turned(profile: Array,at: Vector3,mat: Material) -> void:
	const SIDES := 24
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in profile.size():
		var p: Vector2 = profile[k]
		var before: Vector2 = profile[maxi(k-1,0)]
		var after: Vector2 = profile[mini(k+1,profile.size()-1)]
		var slope := (after-before).normalized()
		for i in SIDES+1:
			var way := Vector3(cos(TAU*i/SIDES),0,sin(TAU*i/SIDES))
			tool.set_normal((way*slope.y-Vector3.UP*slope.x).normalized())
			tool.set_uv(Vector2(float(i)/SIDES,p.y))
			tool.add_vertex(way*p.x+Vector3.UP*p.y)
	for k in profile.size()-1:
		for i in SIDES:
			var a := k*(SIDES+1)+i
			var c := a+SIDES+1
			for q: int in [a,a+1,c,a+1,c+1,c]:
				tool.add_index(q)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.position = at
	add_child(node)

func hoop(at: Vector3,radius: float,thick: float,mat: Material) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = radius-thick
	ring.outer_radius = radius+thick
	ring.rings = 40
	ring.ring_segments = 8
	var node := MeshInstance3D.new()
	node.mesh = ring
	node.material_override = mat
	node.position = at
	add_child(node)

# 등 윗대의 꼬인 자리. 골이 나선으로 감겨 올라간다(N239 H090).
func twisted(at: Vector3,low: float,high: float,mat: Material) -> void:
	const SIDES := 20
	const ROWS := 60
	var skin := func(i: int,k: int) -> Vector3:
		var turn := TAU*i/SIDES
		var t := float(k)/ROWS
		var deep := .0085*smoothstep(0.,.08,t)*smoothstep(1.,.92,t)
		var r := .050+deep*cos(turn-TAU*t*(high-low)/.14)
		return Vector3(cos(turn)*r,lerpf(low,high,t),sin(turn)*r)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in ROWS+1:
		for i in SIDES+1:
			var along: Vector3 = skin.call(i+1,k)-skin.call(i-1,k)
			var up: Vector3 = skin.call(i,mini(k+1,ROWS))-skin.call(i,maxi(k-1,0))
			tool.set_normal(up.cross(along).normalized())
			tool.set_uv(Vector2(float(i)/SIDES,float(k)/ROWS))
			tool.add_vertex(skin.call(i,k))
	for k in ROWS:
		for i in SIDES:
			var a := k*(SIDES+1)+i
			var c := a+SIDES+1
			for q: int in [a,a+1,c,a+1,c+1,c]:
				tool.add_index(q)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.position = at
	add_child(node)

# 넓은 자리 한가운데의 장식등. 항아리 모양 밑동, 꼬인 윗대, 달걀 모양 갓과 가는 테를 N239에서 읽었다.
func lamp() -> void:
	var base := Vector3(PIER,TOP,0)
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("c3dbcf")
	pale.roughness = .5
	var shape := [Vector2(.23,.0),Vector2(.23,.03),Vector2(.215,.09),Vector2(.165,.17),Vector2(.115,.23),Vector2(.095,.27),
		Vector2(.10,.36),Vector2(.105,.56),Vector2(.095,.62),Vector2(.118,.64),Vector2(.118,.67),Vector2(.08,.72),Vector2(.066,.95),
		Vector2(.078,.98),Vector2(.066,1.01),Vector2(.062,1.12),Vector2(.074,1.15),Vector2(.060,1.18),Vector2(.050,3.55)]
	turned(shape,base,pale)
	twisted(base,3.53,4.02,pale)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("3b3a40")
	dark.roughness = .55
	turned([Vector2(.050,3.98),Vector2(.050,4.22),Vector2(.09,4.245),Vector2(.135,4.30),Vector2(.142,4.33),Vector2(.13,4.345)],base,dark)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("efece0")
	glow.roughness = .3
	var egg := []
	for i in 15:
		var turn := lerpf(-1.1,PI*.5,i/14.)
		egg.append(Vector2(maxf(cos(turn),.0)*(.243 if turn<0. else .238),4.55+sin(turn)*(.27 if turn<0. else .30)))
	turned(egg,base,glow)
	HareLamps.mark(self,base+Vector3.UP*4.57,Vector3(.43,.56,.43))
	hoop(base+Vector3.UP*4.49,.34,.006,dark)
	for i in 3:
		hoop(base+Vector3.UP*(4.70+i*.028),.196-i*.014,.0025,dark)
	# 갓을 세로로 나눈 가는 살 넷
	for i in 4:
		var way := Vector3(cos(TAU*(i+.35)/4.),0,sin(TAU*(i+.35)/4.))
		for k in range(4,14):
			var p: Vector2 = egg[k]
			var q: Vector2 = egg[k+1]
			var from := base+way*(p.x+.001)+Vector3.UP*p.y
			var to := base+way*(q.x+.001)+Vector3.UP*q.y
			span(from,to,.005,.005,"4a494c")
	# 밑동을 두른 둥근 보호대 세 겹
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("aeb4bb")
	steel.roughness = .38
	steel.metallic = .35
	for h: float in [.20,.47,.75]:
		hoop(base+Vector3.UP*h,.46,.014,steel)
	for i in 8:
		var way := Vector3(cos(TAU*(i+.5)/8),0,sin(TAU*(i+.5)/8))
		piece(base+way*.46+Vector3.UP*.375,Vector3(.022,.75,.022),SHADE,Basis(Vector3.UP,-TAU*(i+.5)/8))
		if i%2==0:
			span(base+way*.09+Vector3.UP*.655,base+way*.46+Vector3.UP*.75,.05,.012,RIM)

# 등을 두른 등받이 없는 나무 의자. 앉는 살은 긴 쪽으로 놓인다.
func seats() -> void:
	for q in 4:
		var turn := Basis(Vector3.UP,q*PI*.5)
		var home := Vector3(PIER,TOP,0)
		if q==1:
			# 계단 쪽 의자는 긴 쪽이 등을 향한다.
			turn = Basis.IDENTITY
			home += Vector3(1.08,0,-.08-SEAT_IN-SEAT_W*.5)
		var at := func(x: float,y: float,z: float) -> Vector3: return home+turn*Vector3(x,y,z)
		var middle := SEAT_IN+SEAT_W*.5
		for i in 8:
			piece(at.call(0,.405,SEAT_IN+.03+i*(SEAT_W-.06)/7.),Vector3(SEAT_L-.12,.03,.040),["76777b","6b6c71","7f7f81","707176"][(i*3+q)%4],turn)
		for side: float in [-1.,1.]:
			var x := side*(SEAT_L*.5-.04)
			piece(at.call(x,.405,middle),Vector3(.085,.075,SEAT_W+.02),FRAME,turn)
			# 끝살은 모서리가 둥글게 닳았다.
			piece(at.call(x,.443,middle),Vector3(.060,.012,SEAT_W-.01),FRAME,turn)
			for leg: float in [-1.,1.]:
				piece(at.call(x,.19,middle+leg*(SEAT_W*.5-.02)),Vector3(.07,.38,.075),FRAME,turn)
			piece(at.call(x,.13,middle),Vector3(.045,.05,SEAT_W-.08),WOOD,turn)
		piece(at.call(0,.355,middle),Vector3(SEAT_L-.16,.05,.05),WOOD,turn)

# 등과 의자가 막는 자리. 어깨가 걸리지 않게 18 cm 여유를 둔다.
func seated(x: float,z: float) -> bool:
	const ROOM := .18
	x -= PIER
	var far := SEAT_IN+SEAT_W+ROOM
	var wide := SEAT_L*.5+ROOM
	return (absf(x)<wide and absf(z)<far) or (x<0. and x> -far and absf(z)<wide) or (x>0. and x<1.08+wide and absf(z+.08)<SEAT_W*.5+ROOM)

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
					# 가장자리 타일 줄을 그릴 수 있게 왼쪽 끝에서의 거리와 폭을 넘긴다.
					var at_x: float = p[q].x
					tool.set_uv(Vector2(p[q].z-rim_at(at_x,-1),rim_at(at_x,1)-rim_at(at_x,-1)))
					tool.add_vertex(p[q])
		var node := MeshInstance3D.new()
		node.name = "DeckTop" if part==0 else "DeckShell"
		node.mesh = tool.commit()
		node.material_override = part_material(DECK if part==0 else PAINT)
		add_child(node)

func stairs() -> void:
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
		# 아랫단은 양옆 판 사이로 밑면이 한 뼘 들어가 있다(N247 H225). 윗단 밑은 haunch()가 막는다.
		if flight==1:
			var low := Vector3.UP*(DEPTH-.32)
			span(a-low,b-low,half*2+.02,.30,PAINT)
		for side: float in [-1,1]:
			var z := Vector3.BACK*side*(half+SKIRT*.5)
			fence(a+z,b+z)
			if flight==1:
				span(a+z-Vector3.UP*.40,b+z-Vector3.UP*.40,SKIRT,.92,PAINT)
			else:
				span(a+z-Vector3.UP*.26,b+z-Vector3.UP*.26,SKIRT,.72,PAINT)
	var center := length+(LAND_A+LAND_B)*.5
	var broad := (HEAD_HALF+SKIRT)*2
	piece(Vector3(center,MID-.14,HEAD_MID),Vector3(REST+.004,.28,HEAD_HALF*2),TILE)
	piece(Vector3(center,MID-.52,HEAD_MID),Vector3(REST+.12,.50,broad),PAINT)
	# 참과 아랫단 보가 꺾이는 이음매의 틈을 어두운 받침으로 가린다.
	for at: Array in [[LAND_B,SHIFT,(WIDE+SKIRT)*2]]:
		piece(Vector3(length+(at[0] as float),MID-.79,at[1]),Vector3(.26,.13,(at[2] as float)-.03),"2f2c29")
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
	haunch()
	columns()
	foot()
	under_stairs()

# 상판이 계단머리로 갈수록 깊어지는 흰 강판 상자(N254 H045, N247 H225). 옆판은 상판 옆면보다 조금 들어가고
# 밑면은 차도 위에서 꺾여 계단참 밑까지 한 번에 내려간다.
const BEND := START-2.5
func haunch() -> void:
	const INSET := .05
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := PackedFloat32Array()
	for i in 17:
		xs.append(length+lerpf(BEND,LAND_A,i/16.))
	xs.append(length+LAND_B)
	# 상판 옆면이 끝나고 계단 옆판이 시작하는 자리에 틈이 비치지 않게 바로 앞뒤를 끊는다.
	xs.append_array([length+START-.002,length+START+.002])
	xs.sort()
	var last: Array = []
	for x: float in xs:
		var d := x-length
		var low := lerpf(TOP-.85,MID-DEPTH,clampf((d-BEND)/(LAND_A-BEND),0.,1.))
		var high := (TOP if d<START else step_height(x))-lerpf(.12,.40,smoothstep(.10,.45,absf(d-START)))
		var ring := []
		for side: float in [-1.,1.]:
			var z := rim_at(x,side)+side*(.06-INSET) if d<START else (HEAD_MID+side*(HEAD_HALF+SKIRT-INSET))
			# 꺾이기 시작하는 곳에서는 둥글게 말린 상판 옆면 밑으로 숨는다.
			z -= side*.20*(1.-smoothstep(BEND,BEND+.35,d))
			ring.append([Vector3(x,high,z),Vector3(x,low,z)])
		if last:
			for k in 2:
				var side := -1. if k==0 else 1.
				facet(tool,[last[k][0],ring[k][0],ring[k][1],last[k][1]],Vector3(0,0,side))
			facet(tool,[last[0][1],ring[0][1],ring[1][1],last[1][1]],Vector3.DOWN)
		last = ring
	facet(tool,[last[0][0],last[1][0],last[1][1],last[0][1]],Vector3.RIGHT)
	var node := MeshInstance3D.new()
	node.name = "Haunch"
	node.mesh = tool.commit()
	node.material_override = part_material(PAINT)
	add_child(node)
	# 서쪽 옆판의 작은 환기구
	piece(Vector3(length+LAND_A-1.55,MID+.35,HEAD_W+SKIRT-INSET+.004),Vector3(.30,.13,.012),"23282b")
	# 강판 이음을 따라 번진 녹(N247 H225)
	for d: float in [BEND+.04,LAND_A+.02]:
		var y := (TOP-.85 if d<START else MID-DEPTH)-.012
		var near := HEAD_MID-HEAD_HALF-SKIRT+INSET
		var far := HEAD_MID+HEAD_HALF+SKIRT-INSET
		if d<START:
			near = rim_at(length+d,-1.)-.01+.20
			far = rim_at(length+d,1.)+.01-.20
		piece(Vector3(length+d,y,(near+far)*.5),Vector3(.030,.010,absf(far-near)-.12),"5a4636")

func facet(tool: SurfaceTool,p: Array,out: Vector3) -> void:
	var normal: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
	var order := [0,1,2,0,2,3]
	if normal.dot(out)<0.:
		normal = -normal
		order.reverse()
	for q: int in order:
		tool.set_normal(normal)
		tool.add_vertex(p[q])

func columns() -> void:
	# N247 H180. 길가의 흰 원기둥 두 개가 계단머리의 양 끝을 받친다.
	var tubes := {}
	for at: Vector2 in COLUMNS:
		var top := step_height(length+at.x)-.45
		tube(tubes,Vector3(length+at.x,(top+2.6)*.5,at.y),COLUMN,top-2.6,PAINT)
		tube(tubes,Vector3(length+at.x,3.62,at.y),COLUMN+.017,.09,SHADE)
	finish_tubes(tubes,20)

# 계단 밑 낮은 자리(N247 H180). 이곳은 머리가 닿아 원래 걷지 못한다. 쌓아 둔 상자와 울타리는 BridgeGoods.gd가 놓는다.
func under_stairs() -> void:
	# 서쪽 옆과 안쪽을 막은 그을린 널벽. 뒤쪽 가게의 불빛이 계단 밑으로 비치지 않는다.
	var boards := int((STORE-1.3)/.24)
	for i in boards:
		var d := END-STORE+(i+.5)*.24
		var high := step_height(length+d)-DEPTH+.10-(LOW-.06)
		piece(Vector3(length+d,LOW-.06+high*.5,SHIFT+WIDE+.04),Vector3(.232,high,.05),["2a2622","2f2a25","26231f"][i%3])
	var depth := length+END-3.2
	var tall := step_height(depth)-DEPTH+.10-(LOW-.06)
	piece(Vector3(depth,LOW-.06+tall*.5,SHIFT),Vector3(.05,tall,WIDE*2.),"211e1b")

func foot() -> void:
	var x := length+END
	# 난간이 끝나는 돌기둥. 동쪽 기둥의 빨간 판은 StairCorner.gd에서 붙인다.
	for side: float in [-1,1]:
		var z := SHIFT+side*(WIDE+SKIRT*.5+.02)
		piece(Vector3(x-.06,LOW+.40,z),Vector3(.46,1.10,.27),CONCRETE)
		piece(Vector3(x-.06,LOW+.965,z),Vector3(.50,.05,.31),"c2bdad")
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
	if on_upper and absf(feet-TOP)<.3 and seated(x,z):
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
	if d>END-STORE and d<=END and absf(z-SHIFT)<WIDE+SKIRT+.12 and feet<LOW+1.:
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
	# 북동쪽은 광장의 가드레일(Plaza.gd)이 잇는다. 흰 난간이 가까이 있을 때만 연결한다.
	var sides := [road] if bank.distance_to(start)>2.1 else [bank,road]
	if road.distance_to(Vector3(.6,TOP,HALF))>1.25:
		push_error("[town] 육교 입구 도로 난간 좌표 확인 필요")
		return
	var link := preload("res://world/buildings/Structure.gd").new()
	add_child(link)
	for anchor: Vector3 in sides:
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
