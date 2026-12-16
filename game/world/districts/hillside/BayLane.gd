extends "res://world/buildings/Structure.gd"
## 해협 계단 위 갈림길부터 염색집까지. x는 내리막 거리, +z는 바다 쪽.
const RUN := Vector3(11.34,0,-12.75)
const LEVELS := [29.13,29.12,29.11,29.08,29.05,28.99,28.90,28.78,28.65,28.50,28.34,28.18,28.02,27.85,27.68,27.50,27.32,27.15]
const PAINT := "819792"
const IRON := "444d4c"

func grade(x: float) -> float:
	var t := x*(LEVELS.size()-1)/RUN.length()
	var i := clampi(floori(t),0,LEVELS.size()-2)
	return lerpf(LEVELS[i],LEVELS[i+1],t-i)

func build(beds: Array) -> PackedVector3Array:
	name = "BayLane"
	position = Vector3(118.54,0,-84.34)
	var axis := RUN.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	# 처마 밑 측구. 도로와 벽 사이가 넓어지는 만큼 뒷턱을 넓힌다.
	for i in range(1,10):
		var a := maxf(1.12,i*RUN.length()/17.)
		var b := minf(9.72,(i+1)*RUN.length()/17.)
		var p := Vector3(a,grade(a),1.53)
		var q := Vector3(b,grade(b),1.53)
		span(p+Vector3(0,-.053,-.12),q+Vector3(0,-.053,-.12),.087,.15,"918e85")
		span(p,q,.16,.016,"343737")
		var w := .17+.03*b
		var offset := Vector3(0,-.041,.08+w/2)
		span(p+offset,q+offset,w,.153,"827f76")
	for x: float in [1.5,4.96,9.29]:
		for j in 12:
			var u := x+j*.041
			piece(Vector3(u,grade(u)+.017,1.53),Vector3(.019,.019,.186),IRON)
	# 염색집 앞 배수로와 이어지는 짧은 콘크리트 턱. 양끝 기둥도 같은 선을 쓴다.
	var edge := PackedVector3Array()
	var pipes := {}
	var prev := Vector3.ZERO
	for x: float in [9.54,10.49,11.44]:
		var foot := Vector3(x,grade(x),1.439)
		edge.append(to_global(foot))
		if not prev.is_zero_approx():
			span(prev-Vector3.UP*.24,foot-Vector3.UP*.24,.224,.63,"827f76")
			for h: float in [.32,.59,.88]:
				var delta := foot-prev
				tube(pipes,(foot+prev)*.5+Vector3.UP*h,.028 if h>.8 else .017,delta.length(),PAINT,-delta.angle_to(Vector3.UP))
		piece(foot+Vector3.UP*.08,Vector3(.143,.039,.143),IRON)
		tube(pipes,foot+Vector3.UP*.49,.038,.85,PAINT)
		tube(pipes,foot+Vector3.UP*.917,.042,.016,IRON)
		prev = foot
	window_guards()
	terrace(beds)
	finish_tubes(pipes)
	finish_parts()
	return edge

func window_guards() -> void:
	# 윗층 창턱이 골목 높이에 닿는 두 칸. 벽이 길에서 조금씩 멀어진다.
	var frame := Basis(Vector3.UP,-.03)
	for x: float in [2.19,4.08]:
		var sill := Vector3(x,29.15,1.769+.03*x)
		for j in 10:
			piece(sill+frame*Vector3((j-4.5)*.082,.435,-.173),Vector3(.024,.83,.032),"695344",frame)
		for h: float in [.104,.786]:
			piece(sill+frame*Vector3(0,h,-.15),Vector3(.91,.051,.046),"493a32",frame)
			for u: float in [-.408,.408]:
				piece(sill+frame*Vector3(u,h,-.07),Vector3(.042,.051,.164),IRON,frame)
		piece(sill+frame*Vector3(0,.865,-.17),Vector3(.942,.038,.074),"806653",frame)

func terrace(beds: Array) -> void:
	# 돌담 위 화단은 빗물 홈통과 아래쪽 외부 계단을 비운다.
	for x: float in [8.83,10.07,12.85,14.09]:
		piece(Vector3(x,29.81,-1.88),Vector3(1.18,.24,.45),"825a45")
		piece(Vector3(x,29.926,-1.88),Vector3(1.21,.045,.48),"a17a60")
		piece(Vector3(x,29.952,-1.88),Vector3(1.136,.012,.414),"463631")
		for j in 3:
			var p := to_global(Vector3(x+.36*(j-1),29.884,-1.88+.042*sin(x+j)))
			var bloom := j==1 or (j==0 and x>12.)
			beds.append(["ajisai" if bloom else "shrub",p.x,p.y,p.z,.43+.087*cos(x*2+j),x*3+j])
