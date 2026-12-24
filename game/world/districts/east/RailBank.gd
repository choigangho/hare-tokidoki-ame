extends "res://world/buildings/Structure.gd"
## 선로 위 길을 받치는 낡은 돌담과 흰 난간. N232·N264·N268·N272·N293 사진에서 읽었다.
## 줄눈을 바른 막돌담이고 육교 옆만 콘크리트다. 돌의 크기와 난간 높이는 사진 비례로 추정했다. 서쪽(x<230)은 아스트라 구역이라 여기서 끝난다.
const START_X := 230.2
const STONES := ["62543f","554a3a","6d5f48","4b4437","70644e","5a5040"]
const GAP := "332f26"
const WHITE := "e2e4df"
const POST := "85827a"
const PLAIN_X := 244.6
const YELLOW := "d99a1e"
const IRON := "45413b"
var line := PackedVector2Array()
var rng := RandomNumberGenerator.new()

func build(edge: PackedVector2Array,height: Callable,grain: Texture2D) -> void:
	for i in range(1,edge.size()):
		var a := edge[i-1]
		var c := edge[i]
		if a.distance_to(c)<.01:
			continue
		if a.x>c.x:
			push_error("[town] 선로 위 길 난간의 방향 확인 필요")
			return
		if c.x<START_X:
			continue
		if line.is_empty():
			line.append(a.lerp(c,clampf((START_X-a.x)/(c.x-a.x),0.,1.)))
		line.append(c)
	if line.size()<2:
		push_error("[town] 선로 위 길 난간 없음")
		return
	rng.seed = 264
	face(height,grain)
	guard_rail(height)
	trackside()
	weeds()
	var scrub := preload("res://world/districts/east/RailScrub.gd").new()
	scrub.name = "RailScrub"
	add_child(scrub)
	scrub.grow(self,height)
	# 서쪽 비탈과 만나는 끝은 돌담을 꺾어 흙이 보이지 않게 막는다.
	var u := (line[1]-line[0]).normalized()
	var out := Vector2(-u.y,u.x)
	var top := road(line[0],out,height)
	var from := Vector3(line[0].x,0,line[0].y)
	var reach := Vector3(out.x,0,out.y)
	var side := Basis(reach,Vector3.UP,reach.cross(Vector3.UP))
	for k in 12:
		var high := lerpf(top-.12,4.7,k/11.)
		var p := from+reach*(.15+k*.25)
		piece(p+Vector3.UP*(3.8+high)*.5,Vector3(.26,high-3.8,.26),GAP,side)
		var y := 3.8
		while y<high-.08:
			var h := minf(rng.randf_range(.19,.30),high-y)
			piece(p+Vector3.UP*(y+h*.5),Vector3(.24,h-.02,.36),STONES[rng.randi()%6],side)
			y += h
	finish_parts()

func road(at: Vector2,out: Vector2,height: Callable) -> float:
	for d: float in [.35,.5,.7,.9,1.2]:
		var h: float = height.call(at-out*d)
		if is_finite(h) and h>6.:
			return h
	push_error("[town] 선로 위 길 높이 없음 "+str(at))
	return 8.

# 난간 줄을 따라 d만큼 선로 쪽으로 나간 자리. x로 줄의 위치를 고른다.
func spot(x: float,d: float) -> Vector3:
	for i in range(1,line.size()):
		if line[i].x>=x or i==line.size()-1:
			var a := line[i-1]
			var c := line[i]
			var u := (c-a).normalized()
			var p := a.lerp(c,(x-a.x)/(c.x-a.x))+Vector2(-u.y,u.x)*d
			return Vector3(p.x,foot(x),p.y)
	return Vector3.ZERO

func foot(x: float) -> float:
	return 3.93+.35*clampf((x-213.)/36.,0.,1.)

# 밑으로 갈수록 선로 쪽으로 휘어 나오는 한 장의 벽
func face(height: Callable,grain: Texture2D) -> void:
	const ROWS := 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.
	var columns := 0
	for i in range(1,line.size()):
		var a := line[i-1]
		var c := line[i]
		var out := Vector2(-(c-a).y,(c-a).x).normalized()
		var steps := 2
		for k in steps+(1 if i==line.size()-1 else 0):
			var p := a.lerp(c,float(k)/steps)
			var top := road(p,out,height)-.10
			var low := foot(p.x)-.25
			var plain := smoothstep(PLAIN_X-.35,PLAIN_X+.35,p.x)
			for j in ROWS+1:
				var t := float(j)/ROWS
				var d := .30+pow(1.-t,1.5)*lerpf(.95,1.25,plain)
				d += rng.randf_range(-.035,.035)*(1.-plain)*sin(PI*t)
				st.set_uv(Vector2(along+a.distance_to(c)*k/steps,(top-low)*t))
				st.set_color(Color(plain,(1.-t),0.))
				st.add_vertex(Vector3(p.x+out.x*d,lerpf(low,top,t),p.y+out.y*d))
			columns += 1
		along += a.distance_to(c)
	for i in columns-1:
		for j in ROWS:
			var q := i*(ROWS+1)+j
			for k: int in [0,1,ROWS+1,1,ROWS+2,ROWS+1]:
				st.add_index(q+k)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RailWall.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("rock_dark",Vector3(.088,.074,.052))
	mat.set_shader_parameter("rock_light",Vector3(.158,.136,.102))
	mat.set_shader_parameter("smooth_tone",Vector3(.135,.132,.120))
	mat.set_shader_parameter("streaks",.55)
	var node := MeshInstance3D.new()
	node.name = "Face"
	node.mesh = st.commit()
	node.material_override = mat
	add_child(node)

# 길 끝의 콘크리트 갓돌과 흰 가드레일. 기둥은 벽 바깥에 매단 받침 위에 선다.
func guard_rail(height: Callable) -> void:
	for i in range(1,line.size()):
		var a := line[i-1]
		var c := line[i]
		var u := (c-a).normalized()
		var out := Vector2(-u.y,u.x)
		var away := Vector3(out.x,0,out.y)
		var along := Vector3(u.x,0,u.y)
		var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP))
		var from := Vector3(a.x,road(a,out,height),a.y)+away*.10
		var to := Vector3(c.x,road(c,out,height),c.y)+away*.10
		span(from-Vector3.UP*.05,to-Vector3.UP*.05,.50,.20,"85827a")
		# 물결 모양 강판: 두 줄이 길 쪽으로 볼록하고 가운데가 들어간다.
		for y: float in [.545,.735]:
			span(from+Vector3.UP*y-away*.02,to+Vector3.UP*y-away*.02,.055,.085,WHITE)
			span(from+Vector3.UP*(y+(.06 if y>.6 else -.06))+away*.005,to+Vector3.UP*(y+(.06 if y>.6 else -.06))+away*.005,.03,.05,"cfd2cd")
		span(from+Vector3.UP*.64+away*.02,to+Vector3.UP*.64+away*.02,.03,.13,"c3c6c1")
		# 지도 선은 1 m 간격이다. 두 칸마다 기둥 하나를 세운다.
		if i%2==0:
			var p := from.lerp(to,.5)+away*.20
			piece(p+Vector3.UP*.33,Vector3(.10,.92,.10),WHITE,turn)
			piece(p+away*.06-Vector3.UP*.25,Vector3(.38,.32,.42),POST,turn)
			piece(p+away*.06-Vector3.UP*.43,Vector3(.24,.10,.34),"5f5b50",turn)

# 옹벽 밑의 철도 물건. 자리는 N232의 방위와 벽까지의 거리로 잡았다(추정).
func trackside() -> void:
	var u := (line[-1]-line[0]).normalized()
	var along := Vector3(u.x,0,u.y)
	var out := Vector3(-u.y,0,u.x)
	var tubes := {}
	# 노란 신호 작업대
	var base := spot(240.4,2.35)
	for d: float in [-.32,.32]:
		var side := base+out*d
		span(side-along*.35,side-along*.35+Vector3.UP*4.2,.075,.075,YELLOW)
		span(side+along*.72,side+along*.18+Vector3.UP*4.2,.075,.075,YELLOW)
		for k in 9:
			var t := (k+.6)/10.
			var y := 4.2*t
			var end := lerpf(.72,.18,t)
			if k%2==0 or k>6:
				span(side-along*.35+Vector3.UP*y,side+along*end+Vector3.UP*y,.045,.05,YELLOW)
		span(side-along*.35+Vector3.UP*3.45,side+along*.18+Vector3.UP*4.15,.035,.035,YELLOW)
	for x: float in [-.35,.2]:
		for y: float in [.9,1.75,2.6,3.4,3.8,4.18]:
			span(base+along*(x if x<0 else lerpf(.72,.18,y/4.2))-out*.32+Vector3.UP*y,base+along*(x if x<0 else lerpf(.72,.18,y/4.2))+out*.32+Vector3.UP*y,.04,.04,YELLOW)
	piece(base-along*.06+Vector3.UP*3.36,Vector3(.62,.05,.70),"b98a2c",Basis(along,Vector3.UP,along.cross(Vector3.UP)))
	# 육교 쪽 전봇대와 땅으로 내린 버팀줄
	var pole := spot(242.8,2.7)
	tube(tubes,pole+Vector3.UP*2.85,.135,6.1,"6f6a61")
	for y: float in [4.35,4.75,3.6]:
		tube(tubes,pole+Vector3.UP*y,.145,.05,"a7a49a")
	for y: float in [4.75,4.35]:
		var end := pole+along*(3.1+(4.75-y))-out*.35+Vector3.UP*.1
		var top := pole+Vector3.UP*y
		span(top,end,.022,.022,IRON)
		piece(top.lerp(end,.34),Vector3(.09,.13,.09),"d6d1c4")
	# 서쪽 기둥 하나와 두 기둥을 잇는 낮은 통신선
	var west := spot(234.6,2.9)
	tube(tubes,west+Vector3.UP*2.55,.11,5.5,"5b4d40")
	piece(west+Vector3.UP*2.1+along*.1,Vector3(.16,.34,.14),"4a4742")
	for y: float in [1.55,2.35,3.6,4.35]:
		var prev := west+Vector3.UP*y
		for k in range(1,9):
			var t := k/8.
			var next := (west+Vector3.UP*y).lerp(pole+Vector3.UP*y,t)-Vector3.UP*.22*sin(PI*t)
			span(prev,next,.018,.018,IRON)
			prev = next
		span(pole+Vector3.UP*y,spot(248.4,2.5)+Vector3.UP*(y-.25),.018,.018,IRON)
	# 벽에 기대 둔 낡은 침목
	for item: Array in [[233.9,.0],[234.35,.10],[235.7,-.06],[236.05,.05],[237.2,.02]]:
		var foot_at := spot(item[0],1.95)
		var head := spot(item[0]+.35+item[1],.92)+Vector3.UP*2.75
		span(foot_at-Vector3.UP*.1,head,.21,.13,"2f2d2a")
	# 선로 옆 흰 케이블 덮개
	for k in 16:
		var x := 231.+k*1.08
		if x+1.08>line[-1].x:
			break
		var lift := .10+.05*sin(k*2.1)
		span(spot(x,2.95)+Vector3.UP*lift,spot(x+1.08,2.95)+Vector3.UP*(.10+.05*sin((k+1)*2.1)),.17,.11,"a9a79c")
	finish_tubes(tubes,14)

func weeds() -> void:
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	var spots: Array[Transform3D] = []
	for i in 95:
		var x := rng.randf_range(231.,PLAIN_X)
		var d := 1.25+1.5*pow(rng.randf(),1.6)
		var size := rng.randf_range(.9,1.75)*(1.25-.25*d)
		spots.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),spot(x,d)-Vector3.UP*.02))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = grass
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Weeds"
	node.multimesh = batch
	add_child(node)
	# 자갈 가장자리와 흙 사이의 틈으로 바다 바닥이 비치지 않게 받친다.
	for i in range(1,line.size()):
		var a := spot(line[i-1].x,3.1)
		var c := spot(line[i].x,3.1)
		span(a-Vector3.UP*.1,c-Vector3.UP*.1,2.2,.2,"57523f")
	finish_parts()
