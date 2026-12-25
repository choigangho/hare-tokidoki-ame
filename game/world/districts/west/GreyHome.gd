extends "res://world/districts/west/SlopeHome.gd"
## 비탈길 아래쪽 굽이의 회색 비늘판벽 단층집(B2360). 묵은 석축 위에 앉고 옆으로 LN119 돌계단이 오른다(N228 N231 N236).
## 구운 이층 나무집을 걷어 내고(SlopeHome.strip) 다시 짓는다. 북쪽 뒷면과 동쪽 옆면은 사진이 없어 추정이다.
const Mason := preload("res://world/districts/hillside/BayLane.gd")
const Corner := preload("res://world/districts/hillside/OrchardCorner.gd")
const SIDING := "smooth_65717e"
const SEAM := "45494e"
const TRIM := "78838e"
const GLAZED := "tile_474f60"
const CLAY := "2a3040"
const BARGE := "3b3634"
const FRONT := .98
const LEFT := -.17
const RIGHT := 10.3
const BACK_Z := -5.0
const FOOT_TOP := 24.12
const TOP := 27.55
const LEDGE: Array[Vector2] = [Vector2(147.55,-104.70),Vector2(147.55,-103.30),Vector2(148.02,-102.98),Vector2(148.75,-102.88),Vector2(149.35,-102.98),Vector2(149.30,-103.90)]
const CREST := 28.95

var clay := SurfaceTool.new()

func at(x: float,z: float) -> Vector2:
	var p := Corner.street()*Vector3(x,0,z)
	return Vector2(p.x,p.z)

func build(concrete: Texture2D,hill: Node3D = null) -> void:
	grain = concrete
	name = "GreyHome"
	clay.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone_foot()
	stair_side()
	road_side()
	far_side()
	house_roof()
	if hill and hill.grey_flight:
		stone_steps(hill.grey_flight)
	low_roof()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Roof.gdshader")
	mat.set_shader_parameter("grain",grain)
	var tops := MeshInstance3D.new()
	tops.name = "GreyRoofs"
	tops.mesh = clay.commit()
	tops.material_override = mat
	add_child(tops)
	finish_parts()
	finish_tubes(pipes,14)

func stone_foot() -> void:
	var mason := Mason.new()
	add_child(mason)
	var rows := []
	for p: Array in [[LEFT,BACK_Z,23.6],[LEFT,FRONT,22.4],[3.6,FRONT,22.2],[7.0,FRONT,21.9],[RIGHT,FRONT,21.7],[RIGHT,-1.5,22.4]]:
		var spot2 := at(p[0],p[1])
		rows.append([Vector3(spot2.x,0,spot2.y),p[2],FOOT_TOP])
	mason.carve(rows,0.,2360,"GreyStones",func(_p: Vector2) -> float: return .8,[],[],true)
	stand(at(LEFT,FRONT),at(RIGHT,FRONT))
	block(.12,RIGHT-LEFT-.12,21.6,FOOT_TOP-.01,BACK_Z-FRONT,-.12,"smooth_6b6966")

## 가로 줄눈이 난 도장 금속 판벽
func panels(l: float,holes: Array,joints: Array) -> void:
	wall(.0,l,FOOT_TOP,TOP,-.2,.0,holes,SIDING)
	var cuts := [FOOT_TOP]
	var y := FOOT_TOP+.27
	while y<TOP-.1:
		var from := .0
		for hole: Rect2 in holes:
			if y>hole.position.y-.05 and y<hole.end.y+.05:
				block(from,hole.position.x-.06,y,y+.014,-.01,.007,SEAM)
				from = hole.end.x+.06
		block(from,l,y,y+.014,-.01,.007,SEAM)
		y += .27
	for x: float in joints:
		block(x-.022,x+.022,FOOT_TOP,TOP,-.01,.012,TRIM)
	block(.0,l,FOOT_TOP-.05,FOOT_TOP+.02,-.05,.035,TRIM)
	for x: float in [.0,l]:
		block(x-.03,x+.03,FOOT_TOP,TOP,-.03,.03,TRIM)

func stair_side() -> void:
	stand(at(LEFT,BACK_Z),at(LEFT,FRONT))
	var l := FRONT-BACK_Z
	var pane := Rect2(l-1.98,25.12,1.72,1.24)
	panels(l,[pane],[l-2.12])
	sash(pane,false)
	block(pane.position.x+1.0,pane.end.x-.05,pane.position.y+.05,pane.end.y-.05,-.079,-.074,"76838b")
	tube(pipes,home*Vector3(.35,25.7,.07),.035,3.5,"8a9196")

func road_side() -> void:
	stand(at(LEFT,FRONT),at(RIGHT,FRONT))
	var l := RIGHT-LEFT
	var wide := Rect2(3.35,25.0,2.55,1.30)
	var small := Rect2(7.35,25.35,1.45,.95)
	panels(l,[wide,small],[3.05,6.35])
	sash(wide)
	sash(small)
	block(4.05,4.09,25.0,26.3,-.08,.0,SILVER)
	# 창 밑의 낮은 쇠난간
	for y: float in [25.02,25.36]:
		block(3.35,5.90,y,y+.022,.12,.145,LEAD)
	for i in 24:
		block(3.37+.1085*i,3.384+.1085*i,25.02,25.37,.125,.14,LEAD)
	# 벽에서 조금 나온 온수기 칸과 배관
	block(6.55,7.12,24.2,25.05,.0,.34,"8d969a")
	block(6.53,7.14,25.05,25.08,.0,.37,TRIM)
	for u: float in [6.66,6.78,6.98]:
		tube(pipes,home*Vector3(u,23.6,.10),.018,1.2,"7a7f80")
	tube(pipes,home*Vector3(9.9,25.0,.07),.035,5.0,"8a9196")
	block(2.52,2.60,24.62,24.74,.0,.06,"5e6366")

func far_side() -> void:
	for ends: Array in [[at(RIGHT,FRONT),at(RIGHT,BACK_Z)],[at(RIGHT,BACK_Z),at(LEFT,BACK_Z)]]:
		stand(ends[0],ends[1])
		var l: float = ends[0].distance_to(ends[1])
		panels(l,[],[])
		if ends[0]!=at(RIGHT,FRONT):
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(home.basis.z)
		for p: Vector3 in [Vector3(0,TOP,0),Vector3(l*.5,CREST,0),Vector3(l,TOP,0)]:
			tool.add_vertex(home*p)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = part_material(SIDING)
		add_child(node)

## 기와 한 물매. d 는 처마 끝에서 용마루 쪽으로 잰 거리, 모임지붕인 끝은 d 만큼 줄어든다.
func slope(a: Vector2,b: Vector2,half: float,out: float,eave: float,ridge: float,hip_a: bool,hip_b: bool,skin: String,past := .45) -> void:
	stand(a,b)
	var l := a.distance_to(b)
	var fall := (ridge-eave)/half
	var tilt := atan(fall)
	var full := half+out
	var x0 := -out if hip_a else -past
	var x1 := l+out if hip_b else l+past
	var frame := home.basis*Basis(Vector3.RIGHT,tilt)
	var most := minf(full,(x1-x0)*.5) if hip_a and hip_b else full
	var up := Vector3(0,cos(tilt),sin(tilt))
	var ring := [Vector3(x0,ridge-fall*full,out),Vector3(x0+(most if hip_a else 0.),ridge-fall*(full-most),out-most),
		Vector3(x1-(most if hip_b else 0.),ridge-fall*(full-most),out-most),Vector3(x1,ridge-fall*full,out)]
	# 구운 집과 같은 기와 재질. 골과 겹친 줄은 셰이더가 만든다.
	for k: int in [0,1,2,0,2,3]:
		clay.set_normal((home.basis*up).normalized())
		clay.set_uv(Vector2(1,0))
		clay.set_color(Color(skin).srgb_to_linear())
		clay.add_vertex(home*(ring[k] as Vector3+Vector3(0,.03,0)))
	block(x0,x1,ridge-fall*full-.13,ridge-fall*full-.02,out-.05,out,BARGE)
	piece(home*Vector3(l*.5,eave-fall*out*.5-.07,out*.5),Vector3(l+out,.03,out/cos(tilt)),"4a4543",frame)

func house_roof() -> void:
	const OUT := .55
	var half := (FRONT-BACK_Z)*.5
	var a := at(LEFT,FRONT)
	var b := at(RIGHT,FRONT)
	var c := at(RIGHT,BACK_Z)
	var d := at(LEFT,BACK_Z)
	slope(a,b,half,OUT,TOP,CREST,true,false,CLAY)
	slope(c,d,half,OUT,TOP,CREST,false,true,CLAY)
	slope(d,a,half,OUT,TOP,CREST,true,true,CLAY)
	if not pipes.has(GLAZED):
		pipes[GLAZED] = []
	stand(a,b)
	var l := RIGHT-LEFT
	var low := TOP-(CREST-TOP)/half*OUT
	block(half,l+.46,CREST,CREST+.20,-half-.10,-half+.10,GLAZED)
	pipes[GLAZED].append(Transform3D(home.basis*Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(.085,l+.46-half,.085)),home*Vector3((half+l+.46)*.5,CREST+.21,-half)))
	block(half-.06,half+.05,CREST-.02,CREST+.38,-half-.15,-half+.15,GLAZED)
	for z: float in [OUT,-2.*half-OUT]:
		span(home*Vector3(-OUT,low+.09,z),home*Vector3(half,CREST+.09,-half),.17,.16,GLAZED)
	for side: float in [-1.,1.]:
		span(home*Vector3(l+.45,low-.05,-half+side*(half+OUT)),home*Vector3(l+.45,CREST-.02,-half),.05,.18,BARGE)

## 계단 디딤돌. 콘크리트 옆막이까지 한 덩이 돌로 덮고 디딤 높이는 그대로 둔다.
func stone_steps(record: Dictionary) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lips: Array = record.lips
	for i in range(1,lips.size()):
		var low: Array = lips[i]
		var high: Array = lips[i-1]
		var y: float = low[2]+.075
		var ring := [Vector2(low[0],-low[1]),Vector2(low[3],-low[4]),Vector2(high[3],-high[4]),Vector2(high[0],-high[1])]
		var side := (ring[1]-ring[0] as Vector2).normalized()*.09
		var ahead := Vector2(-low[6],low[7]).normalized()*.02
		ring[0] += ahead-side
		ring[1] += ahead+side
		ring[2] += side
		ring[3] -= side
		for j: int in [0,1,2,0,2,3]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(ring[j].x,y,ring[j].y))
		for j in 4:
			var p: Vector2 = ring[j]
			var q: Vector2 = ring[(j+1)%4]
			var way := (q-p).normalized()
			var out := Vector3(way.y,0,-way.x)
			var mid := (ring[0]+ring[2] as Vector2)*.5
			var order := [[p,y],[q,y],[q,y-1.1],[p,y],[q,y-1.1],[p,y-1.1]]
			if Vector2(out.x,out.z).dot((p+q)*.5-mid)<0.:
				out = -out
			# 앞면은 시곗바늘 방향이다.
			var turn := Vector3(q.x-p.x,0,q.y-p.y).cross(Vector3.DOWN)
			if turn.dot(out)>0.:
				order.reverse()
			tool.set_normal(out)
			for v: Array in order:
				tool.add_vertex(Vector3(v[0].x,v[1],v[0].y))
	var skin := part_material("smooth_5c5f63") as ShaderMaterial
	skin.set_shader_parameter("grime",.10)
	var node := MeshInstance3D.new()
	node.name = "GreySteps"
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)
	# 난간이 서 있던 자리는 석축에 붙은 낮은 돌턱이 막는다.
	var rail: Array = record.rails[0]
	var wall_at := Corner.wall()
	for i in rail.size()-1:
		var a := wall_at.affine_inverse()*Vector3(rail[i][0],rail[i][2],-rail[i][1])
		var b := wall_at.affine_inverse()*Vector3(rail[i+1][0],rail[i+1][2],-rail[i+1][1])
		var z := maxf(a.z,b.z)
		var top := maxf(a.y,b.y)+.20
		piece(wall_at*Vector3((a.x+b.x)*.5,top-1.0,z*.5),Vector3(absf(b.x-a.x)+.04,2.,z),"cut_585b5f",wall_at.basis)

	# 집 모퉁이의 패인 자리를 채운 돌단. 윗길 쪽은 바닥과 이어지고 아랫길 쪽은 무릎 높이로 드러난다.
	for i in LEDGE.size():
		var a: Vector2 = LEDGE[i]
		var b: Vector2 = LEDGE[(i+1)%LEDGE.size()]
		stand(b,a)
		block(.0,a.distance_to(b),22.3,23.70,-.25,.0,"cut_585b5f")
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_normal(Vector3.UP)
	for i in range(1,LEDGE.size()-1):
		for p: Vector2 in [LEDGE[0],LEDGE[i+1],LEDGE[i]]:
			top.add_vertex(Vector3(p.x,23.765,p.y))
	var lid := MeshInstance3D.new()
	lid.mesh = top.commit()
	lid.material_override = (skin.duplicate() as Material)
	add_child(lid)
	for i in range(1,4):
		# 갓돌은 윗면과 거의 같은 높이라 아랫길에서만 턱으로 보인다.
		stand(LEDGE[i+1],LEDGE[i])
		block(-.02,LEDGE[i].distance_to(LEDGE[i+1])+.02,23.64,23.77,-.30,.004,"smooth_5c5f63")

## 길 아래 판화 작업실(B2361)의 지붕. 처마가 길보다 조금 높아 길에서 검은 기와가 눈앞에 펼쳐진다.
func low_roof() -> void:
	const FAR_W := Vector2(149.38,-94.01)
	const FAR_E := Vector2(159.75,-100.07)
	const NEAR_W := Vector2(147.05,-98.16)
	const NEAR_E := Vector2(157.44,-104.15)
	slope(NEAR_E,NEAR_W,2.38,0.,23.31,24.26,false,false,CLAY,.02)
	slope(FAR_W,FAR_E,2.38,0.,23.31,24.26,false,false,CLAY,.02)
	if not pipes.has(GLAZED):
		pipes[GLAZED] = []
	stand(NEAR_E,NEAR_W)
	var l := NEAR_E.distance_to(NEAR_W)
	block(-.02,l+.02,24.24,24.44,-2.48,-2.28,GLAZED)
	pipes[GLAZED].append(Transform3D(home.basis*Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(.085,l,.085)),home*Vector3(l*.5,24.45,-2.38)))
	for x: float in [.0,l]:
		block(x-.06,x+.06,24.2,24.62,-2.53,-2.23,GLAZED)
	# 박공 밑을 막는 검은 판벽
	stand(NEAR_W,FAR_W)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(home.basis.z)
	for p: Vector3 in [Vector3(.1,22.9,-.35),Vector3(.1,23.3,-.35),Vector3(2.38,24.2,-.35),Vector3(.1,22.9,-.35),Vector3(2.38,24.2,-.35),Vector3(4.7,23.3,-.35),Vector3(.1,22.9,-.35),Vector3(4.7,23.3,-.35),Vector3(4.7,22.9,-.35)]:
		tool.add_vertex(home*p)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = part_material("4b4643")
	add_child(node)
