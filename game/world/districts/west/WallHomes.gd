extends "res://world/districts/west/SlopeHome.gd"
## 좁은 비탈길 돌담 위의 두 집. 블록담 뒤의 붉은 기와 회벽 집(B2352)과 담 끝에 바로 올라선 검은 판벽 집(B2348).
## 구운 집은 갈색 판벽 3층이라 걷어 내고(SlopeHome.strip) 사진의 단층으로 짓는다. 길에서 안 보이는 뒷면은 추정이다.
const LANE_ZERO := Vector2(118.54,-84.34)
const LANE_WAY := Vector2(.66457,-.74722)
const LANE_OUT := Vector2(.74722,.66457)
const DEEP_FOOT := 29.4
const STUCCO := "smooth_8d8e88"
const PLANK := "3e4147"
const ALUMI := "d3d8dc"

## BayLane 과 같은 자리말. x 는 내리막 거리, z 는 바다 쪽이다.
func spot_at(x: float,z: float) -> Vector2:
	return LANE_ZERO+LANE_WAY*x+LANE_OUT*z

func build(concrete: Texture2D) -> void:
	grain = concrete
	name = "WallHomes"
	cream_house()
	black_house()
	finish_parts()
	finish_tubes(pipes,14)

## 흰 알루미늄 창. 짝마다 가는 살이 서고 안쪽에 옅은 커튼이 비친다.
func white_sash(x0: float,x1: float,y0: float,y1: float,leaves: int) -> void:
	block(x0,x1,y0,y1,-.13,-.09,"pane_46525b")
	var wide := (x1-x0)/leaves
	for i in leaves:
		if i%2==0:
			block(x0+wide*i+.05,x0+wide*(i+.55),y0+.04,y1-.04,-.09,-.085,"pane_9aa7b0")
		block(x0+wide*i-.022,x0+wide*i+.026,y0,y1,-.09,.015 if i%2==0 else -.02,ALUMI)
	block(x1-.03,x1+.02,y0,y1,-.09,.015,ALUMI)
	for y: float in [y0,y1]:
		block(x0-.03,x1+.03,y-.028,y+.028,-.11,.03,ALUMI)

func side_walls(x0: float,x1: float,z0: float,z1: float,eave: float,ridge: float,tint: String,hole := Rect2()) -> void:
	for ends: Array in [[spot_at(x0,z1),spot_at(x0,z0)],[spot_at(x1,z0),spot_at(x1,z1)]]:
		stand(ends[0],ends[1])
		var l := z0-z1
		if hole.has_area() and ends[0]==spot_at(x0,z1):
			wall(.0,l,DEEP_FOOT,eave,-.2,.0,[hole],tint)
		else:
			block(.0,l,DEEP_FOOT,eave,-.2,.0,tint)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(home.basis.z)
		for p: Vector3 in [Vector3(0,eave,0),Vector3(l*.5,ridge,0),Vector3(l,eave,0)]:
			tool.add_vertex(home*p)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = part_material(tint)
		add_child(node)
		for side: float in [-1.,1.]:
			span(home*Vector3(l*.5+side*(l*.5+.48),eave-.2,.42),home*Vector3(l*.5,ridge-.02,.42),.045,.17,SOFFIT)

func cream_house() -> void:
	const X0 := -1.55
	const X1 := 7.45
	const FRONT := -.95
	const BACK := -8.6
	const TOP := 33.42
	const PEAK := 35.15
	stand(spot_at(X0,FRONT),spot_at(X1,FRONT))
	var l := X1-X0
	var panes := [Rect2(.35,31.86,1.75,1.30),Rect2(3.70,31.86,1.90,1.30),Rect2(5.90,31.86,2.35,1.30)]
	wall(.0,l,DEEP_FOOT,TOP,-.2,.0,panes,STUCCO)
	for i in 3:
		var pane: Rect2 = panes[i]
		white_sash(pane.position.x,pane.end.x,pane.position.y,pane.end.y,[2,2,4][i])
	tube(pipes,home*Vector3(l-.12,31.5,.05),.034,3.8,"a9b2ba")
	for i in 19:
		var x := .1+(l-.2)*i/18.
		block(x-.025,x+.025,TOP-.17,TOP-.08,.0,.46,SOFFIT)
	side_walls(X0,X1,FRONT,BACK,TOP,PEAK,STUCCO,Rect2(5.4,31.86,1.55,1.30))
	stand(spot_at(X0,BACK),spot_at(X0,FRONT))
	white_sash(5.4,6.95,31.86,33.16,2)
	stand(spot_at(X1,BACK),spot_at(X0,BACK))
	block(.0,l,DEEP_FOOT,TOP,-.2,.0,STUCCO)
	pitched([[spot_at(X0,FRONT),spot_at(X1,FRONT)],[spot_at(X1,BACK),spot_at(X0,BACK)]],(FRONT-BACK)*.5,TOP,PEAK,"tile_64464a",LEAD)

func black_house() -> void:
	const X0 := 7.85
	const X1 := 14.55
	const FRONT := -.45
	const BACK := -7.6
	const TOP := 32.95
	const PEAK := 34.45
	const FRAME := "46413f"
	const IRON := "26272a"
	# 담이 휘는 만큼 집 끝도 조금 물러난다.
	var a := spot_at(X0,FRONT)
	var b := spot_at(X1,FRONT-.85)
	stand(a,b)
	var l := a.distance_to(b)
	block(.0,l,DEEP_FOOT,31.50,-.2,.0,PLANK)
	for i in 58:
		var x := .06+.09*i
		if x<l-1.62:
			block(x,x+.074,30.68,31.50,.0,.016,PLANK)
	block(.0,l-1.6,31.49,31.55,-.02,.05,FRAME)
	# 창틀과 창 사이의 회벽
	block(.0,l-1.6,31.55,TOP,-.2,-.03,"smooth_7c776f")
	block(.0,l-1.6,32.68,32.76,-.03,.03,FRAME)
	for pane: Array in [[1.05,2.60,4],[3.05,3.75,2],[4.10,4.95,2]]:
		var x0: float = pane[0]
		var x1: float = pane[1]
		var leaves: int = pane[2]
		block(x0,x1,31.58,32.68,-.03,-.01,"pane_a9b0b2")
		for i in leaves+1:
			var x := lerpf(x0,x1,float(i)/leaves)
			block(x-.022,x+.022,31.55,32.70,-.02,.03,FRAME)
		block(x0,x1,32.1,32.13,-.02,.02,FRAME)
		# 배가 나온 검은 쇠창살
		for y: float in [31.62,31.80,32.12]:
			var out := .16 if y<32. else .10
			block(x0-.04,x1+.04,y-.008,y+.008,out,out+.016,IRON)
			for x: float in [x0-.04,x1+.04]:
				block(x-.008,x+.008,y-.008,y+.008,.0,out+.016,IRON)
		var bars := roundi((x1-x0)/.12)
		for i in bars+1:
			var x := lerpf(x0-.03,x1+.03,float(i)/bars)
			for part: Array in [[Vector2(31.60,.04),Vector2(31.66,.16)],[Vector2(31.66,.16),Vector2(31.80,.165)],[Vector2(31.80,.165),Vector2(32.14,.10)]]:
				span(home*Vector3(x,part[0].x,part[0].y),home*Vector3(x,part[1].x,part[1].y),.011,.011,IRON)
	for x: float in [.0,.85,2.82,3.92,l-1.62]:
		block(x-.045,x+.045,30.66,TOP,-.03,.035,FRAME)
	# 볕에 바랜 판자를 댄 끝 칸
	for i in 15:
		block(l-1.58,l,30.66+.155*i,30.80+.155*i,-.01,.02+.008*(i%2),"6d6a66")
	block(l-1.6,l,31.5,TOP,-.2,.0,"5d5a57")
	white_sash(l-1.15,l-.35,31.62,32.55,2)
	block(l-1.25,l-.25,32.60,32.63,.0,.42,SOFFIT)
	side_walls(X0,X1,FRONT-.92,BACK,TOP,PEAK,PLANK)
	stand(spot_at(X1,BACK),spot_at(X0,BACK))
	block(.0,X1-X0,DEEP_FOOT,TOP,-.2,.0,PLANK)
	pitched([[a,b],[spot_at(X1,BACK),spot_at(X0,BACK)]],(FRONT-BACK)*.5-.25,TOP,PEAK,"tile_45484d","tile_45484d","4b4c4e")
	# 담 위로 나온 받침목
	stand(a,b)
	for x: float in [.72,2.15,3.25,4.05]:
		block(x-.07,x+.07,30.655,30.79,-.05,.37+.13*x-.09*maxf(0.,x-3.)+.24,"66645f")
	# 처마에서 길가 도랑까지 내려오는 흰 홈통
	var line := [Vector3(l-1.72,32.86,.42),Vector3(l-1.72,32.62,.07),Vector3(l-1.72,30.70,.07),Vector3(l-1.72,30.62,.76),Vector3(l-1.68,28.75,.80),Vector3(l-1.45,28.25,.92)]
	for i in line.size()-1:
		var p: Vector3 = home*line[i]
		var q: Vector3 = home*line[i+1]
		var way := (q-p).normalized()
		var side := way.cross(home.basis.z).normalized() if absf(way.dot(home.basis.z))<.95 else way.cross(Vector3.UP).normalized()
		if not pipes.has("a9b2ba"):
			pipes["a9b2ba"] = []
		pipes["a9b2ba"].append(Transform3D(Basis(side,way,side.cross(way))*Basis.from_scale(Vector3(.036,p.distance_to(q)+.03,.036)),(p+q)*.5))
