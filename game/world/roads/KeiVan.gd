class_name HareKeiVan extends Node3D
## 상표 없는 상자형 경차. 앞은 -Z, 바닥 가운데가 원점이다. 길이 3.4 m, 폭 1.48 m, 높이 1.9 m.
# 창의 아래와 위. 이 사이의 차체는 모서리 기둥만 남기고 비워 안이 보인다.
const SILL := 1.04
const BROW := 1.63
# 높이마다 앞 끝, 뒤 끝, 폭의 절반, 모서리 반지름
const RINGS := [[.24,1.60,1.62,.66,.10],[.32,1.68,1.68,.715,.13],[.62,1.70,1.70,.735,.15],[.93,1.66,1.70,.735,.16],
	[1.00,1.58,1.69,.725,.16],[SILL,1.55,1.6875,.721,.159],[1.40,1.28,1.665,.685,.15],[BROW,1.111,1.638,.654,.142],[1.70,1.06,1.63,.645,.14],[1.80,.96,1.58,.61,.14],[1.86,.80,1.46,.52,.14],[1.885,.55,1.2,.36,.12]]

func at(y: float) -> Array:
	for i in range(1,RINGS.size()):
		if y<=RINGS[i][0]:
			var t := inverse_lerp(RINGS[i-1][0],RINGS[i][0],y)
			var out := []
			for k in 5:
				out.append(lerpf(RINGS[i-1][k],RINGS[i][k],t))
			return out
	return RINGS[-1]

func build(paint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ARC := 6
	var n := 4*ARC
	for ring: Array in RINGS:
		for k in n:
			var q := k/ARC
			var a := PI*.5*(q+float(k%ARC)/(ARC-1))
			var r: float = ring[4]
			var cx: float = (ring[3]-r)*(1. if q in [0,3] else -1.)
			var cz: float = ring[2]-r if q in [0,1] else -(ring[1]-r)
			st.add_vertex(Vector3(cx+cos(a)*r,ring[0],cz+sin(a)*r))
	for i in RINGS.size()-1:
		for k in n:
			if RINGS[i][0]>=SILL and RINGS[i][0]<BROW and k%ARC==ARC-1:
				continue
			var a := i*n+k
			var b := i*n+(k+1)%n
			for v: int in [a,b,a+n,b,b+n,a+n]:
				st.add_index(v)
	var top := (RINGS.size()-1)*n
	for k in range(1,n-1):
		for v: int in [top,top+k,top+k+1]:
			st.add_index(v)
	st.generate_normals()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = paint
	skin.roughness = .28
	skin.metallic_specular = .5
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = skin
	add_child(body)
	var glass := flat(Color(.07,.10,.10,.34),.06)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rubber := flat(Color("1c1c1c"),.8)
	var trim := flat(Color("2b2d2c"),.55)
	var silver := flat(Color("7d807e"),.4)
	for side: float in [-1.,1.]:
		for run: Array in [[-1.22,-.39],[-.39,.58],[.58,1.50]]:
			side_pane(side,(run[0] as float)+.045,(run[1] as float)-.045,SILL,BROW,glass)
		# 창 사이 기둥
		for z: float in [-.39,.58]:
			side_pane(side,z-.05,z+.05,SILL,BROW,skin)
		# 문 틈과 손잡이, 뒷문 레일
		for z: float in [-.39,.58]:
			side_pane(side,z-.006,z+.006,.36,1.66,trim)
		side_pane(side,.58,1.58,.985,1.005,trim)
		for z: float in [-.52,.44]:
			block(Vector3(side*.742,.90,z),Vector3(.02,.035,.15),trim)
		block(Vector3(side*.80,1.10,-1.18),Vector3(.13,.17,.09),skin)
		block(Vector3(side*.70,.27,.02),Vector3(.05,.10,1.72),trim)
		for z: float in [-1.12,1.12]:
			wheel(Vector3(side*.672,.27,z),rubber,silver)
	end_pane(-1.,.59,SILL,BROW,glass)
	end_pane(1.,.59,SILL,BROW,glass)
	cabin()
	# 앞뒤 등, 빈 번호판, 범퍼
	for side: float in [-1.,1.]:
		# 앞등은 차체 모서리를 따라 감긴다.
		lamp(side,flat(Color("3a3d3d"),.3),.10,.68,.90,.004)
		lamp(side,flat(Color("c9cfd0"),.08),.13,.70,.88,.007)
		block(Vector3(side*.66,.86,1.665),Vector3(.13,.32,.09),flat(Color("8e211c"),.2))
	# 앞 범퍼와 그 밑의 공기구멍
	for side: float in [-1.,1.]:
		lamp(side,trim,-.285,.27,.30,.030)
		lamp(side,skin,-.285,.30,.475,.026)
		lamp(side,trim,-.285,.475,.487,.012)
	block(Vector3(0,.36,1.68),Vector3(1.20,.17,.08),skin)
	block(Vector3(0,.60,-1.705),Vector3(.62,.09,.03),trim)
	block(Vector3(.0,.40,-1.735),Vector3(.33,.165,.012),flat(Color("d8b83c"),.5))
	block(Vector3(.0,.74,1.708),Vector3(.33,.165,.012),flat(Color("d8b83c"),.5))
	block(Vector3(0,1.72,1.60),Vector3(.30,.04,.05),flat(Color("8e211c"),.3))
	block(Vector3(0,.22,0),Vector3(1.24,.12,2.9),trim)

## 창으로 들여다보이는 좌석과 운전대. 운전석은 오른쪽이다.
func cabin() -> void:
	var cloth := flat(Color("4a4c4e"),.9)
	var plastic := flat(Color("2c2e2f"),.7)
	var lining := flat(Color("8d8b84"),.9)
	block(Vector3(0,.50,.10),Vector3(1.34,.03,3.0),plastic)
	block(Vector3(0,1.735,.30),Vector3(1.10,.02,2.2),lining)
	for side: float in [-1.,1.]:
		block(Vector3(side*.685,.78,.22),Vector3(.03,.50,2.5),lining)
	# 등받이와 방석, 머리받이의 옆모습(x 앞, y 위)
	var back := PackedVector2Array([Vector2(-.10,.72),Vector2(-.27,1.22),Vector2(-.25,1.28),Vector2(-.19,1.29),Vector2(-.15,1.24),Vector2(.0,.80),Vector2(-.02,.72)])
	var base := PackedVector2Array([Vector2(-.10,.60),Vector2(-.10,.76),Vector2(.33,.80),Vector2(.40,.76),Vector2(.40,.62)])
	var rest := PackedVector2Array([Vector2(-.27,1.32),Vector2(-.30,1.45),Vector2(-.27,1.49),Vector2(-.21,1.48),Vector2(-.19,1.33)])
	for row: Array in [[-.42,[-.33,.33],.24],[.72,[-.31,.31],.29]]:
		for x: float in row[1]:
			for part: Array in [[back,row[2]],[base,row[2]],[rest,.12]]:
				var node := MeshInstance3D.new()
				node.mesh = HareSlab.mesh(part[0],part[1],cloth)
				node.transform = Transform3D(Basis(Vector3.UP,PI*.5),Vector3(x,0,row[0]))
				add_child(node)
	block(Vector3(0,.90,-1.24),Vector3(1.30,.26,.34),plastic)
	block(Vector3(.33,1.05,-1.17),Vector3(.36,.07,.18),plastic)
	var wheel_ring := TorusMesh.new()
	wheel_ring.inner_radius = .165
	wheel_ring.outer_radius = .190
	wheel_ring.rings = 28
	wheel_ring.ring_segments = 8
	var turn := MeshInstance3D.new()
	turn.mesh = wheel_ring
	turn.material_override = plastic
	turn.transform = Transform3D(Basis(Vector3.RIGHT,.95),Vector3(.33,1.08,-.93))
	add_child(turn)
	block(Vector3(.33,1.03,-1.00),Vector3(.05,.05,.20),plastic)
	block(Vector3(0,1.55,-1.03),Vector3(.20,.055,.02),plastic)

func flat(tint: Color,rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func block(p: Vector3,size: Vector3,mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.mesh = box
	node.position = p
	node.material_override = mat
	add_child(node)

func sheet(points: Array,normal: Vector3,mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(normal)
	for i in points.size()/2-1:
		var turn: bool = (points[i*2+1]-points[i*2]).cross(points[i*2+2]-points[i*2]).dot(normal)>0
		for k: int in ([0,2,1,1,2,3] if turn else [0,1,2,1,3,2]):
			st.add_vertex(points[i*2+k])
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	add_child(node)

func side_pane(side: float,z0: float,z1: float,low: float,high: float,mat: Material) -> void:
	var points := []
	for i in 7:
		var y := lerpf(low,high,i/6.)
		var ring := at(y)
		# 앞 기둥이 눕는 만큼 앞창도 뒤로 물러난다.
		var front := maxf(z0,-(ring[1]-.24))
		points.append(Vector3(side*(ring[3]+.006),y,front))
		points.append(Vector3(side*(ring[3]+.006),y,z1))
	sheet(points,Vector3(side,.14,0).normalized(),mat)

func end_pane(facing: float,half: float,low: float,high: float,mat: Material) -> void:
	var points := []
	for i in 7:
		var y := lerpf(low,high,i/6.)
		var ring := at(y)
		var z: float = facing*((ring[2] if facing>0 else ring[1])+.006)
		var w := minf(half,ring[3]-ring[4]+.02)
		points.append(Vector3(-w,y,z))
		points.append(Vector3(w,y,z))
	sheet(points,Vector3(0,.5 if facing<0 else .1,facing).normalized(),mat)

## 앞면 가운데 쪽 far 에서 옆면으로 돌아가는 얇은 판
func lamp(side: float,mat: Material,far: float,low: float,high: float,gap: float) -> void:
	var points := []
	for k in 9:
		for y: float in [low,high]:
			var ring := at(y)
			var r: float = ring[4]
			var turn := PI*.5*clampf((k-3)/5.,0.,1.)*.8
			var x: float = ring[3]-r+sin(turn)*(r+gap)-(.30-far)*(1.-minf(k,3.)/3.)
			points.append(Vector3(side*x,y,-(ring[1]-r+cos(turn)*(r+gap))))
	sheet(points,Vector3(side*.35,.1,-1.).normalized(),mat)

func wheel(p: Vector3,rubber: Material,silver: Material) -> void:
	for part: Array in [[.27,.15,rubber,0.],[.175,.155,silver,.006],[.06,.16,rubber,.008]]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = part[1]
		disc.radial_segments = 28
		disc.rings = 1
		var node := MeshInstance3D.new()
		node.mesh = disc
		node.position = p+Vector3(signf(p.x)*part[3],0,0)
		node.rotation.z = PI*.5
		node.material_override = part[2]
		add_child(node)
	# 바퀴집
	var arch := CylinderMesh.new()
	arch.top_radius = .335
	arch.bottom_radius = .335
	arch.height = .02
	arch.radial_segments = 28
	var dark := MeshInstance3D.new()
	dark.mesh = arch
	dark.position = Vector3(signf(p.x)*.730,p.y+.03,p.z)
	dark.rotation.z = PI*.5
	dark.material_override = flat(Color("151515"),.95)
	add_child(dark)
