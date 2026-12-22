extends "res://world/buildings/Structure.gd"
## 선로 위 길을 받치는 낡은 돌담과 흰 난간. N264·N268·N272·N293의 북쪽 사진에서 읽었다.
## 돌의 크기와 난간 높이는 사진 비례로 추정했다. 서쪽(x<230)은 아스트라 구역이라 여기서 끝난다.
const START_X := 230.2
const STONES := ["62543f","554a3a","6d5f48","4b4437","70644e","5a5040"]
const GAP := "332f26"
const WHITE := "e2e4df"
const POST := "a9a79d"

func build(edge: PackedVector2Array,height: Callable) -> void:
	var line := PackedVector2Array()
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 264
	for i in range(1,line.size()):
		wall(line[i-1],line[i],rng,height)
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

func wall(a: Vector2,c: Vector2,rng: RandomNumberGenerator,height: Callable) -> void:
	var u := (c-a).normalized()
	var out := Vector2(-u.y,u.x)
	var length := a.distance_to(c)
	var along := Vector3(u.x,0,u.y)
	var away := Vector3(out.x,0,out.y)
	var turn := Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var ha := road(a,out,height)
	var hc := road(c,out,height)
	const LOW := 4.3
	var count := maxi(1,roundi(length/1.2))
	for i in count:
		var t := (i+.5)/count
		var top := lerpf(ha,hc,t)-.10
		var p := Vector3(a.x,0,a.y)+along*length*t
		# 벽은 아래로 갈수록 바깥으로 나온다.
		var lean := Basis(along,Vector3.UP,along.cross(Vector3.UP))*Basis(Vector3.RIGHT,(-.10 if turn.z.dot(away)>0 else .10))
		piece(p+away*.24+Vector3.UP*(top+LOW)*.5,Vector3(length/count+.06,top-LOW,.36),GAP,lean)
	var tallest := maxf(ha,hc)-.10
	var y := LOW-.1
	while y<tallest:
		var course := rng.randf_range(.19,.30)
		var x := 0.
		while x<length:
			var w := rng.randf_range(.20,.44)
			if length-x-w<.18:
				w = length-x
			var mid := x+w*.5
			if w>.03:
				var top := lerpf(ha,hc,mid/length)-.10
				if y+.06<top:
					var h := minf(course,top-y)
					var bulge := .44+(top-y-h*.5)*.10+rng.randf_range(-.03,.04)
					piece(Vector3(a.x,y+h*.5,a.y)+along*mid+away*bulge,Vector3(w-.02,h-.02,.20),
						STONES[rng.randi()%6],turn*Basis(Vector3.FORWARD,rng.randf_range(-.09,.09)))
			x += w
		y += course
	# 자갈 가장자리와 흙 사이의 틈으로 바다 바닥이 비치지 않게 받친다.
	var foot := 3.93+.35*clampf((a.x+c.x-426.)/72.,0.,1.)
	span(Vector3(a.x,foot-.1,a.y)+away*3.1,Vector3(c.x,foot-.1,c.y)+away*3.1,2.2,.2,"57523f")
	# 길 끝의 콘크리트 갓돌, 받침 기둥, 흰 널 난간
	var from := Vector3(a.x,ha,a.y)+away*.12
	var to := Vector3(c.x,hc,c.y)+away*.12
	span(from-Vector3.UP*.02,to-Vector3.UP*.02,.46,.22,"98958a")
	span(from+Vector3.UP*.62+away*.10,to+Vector3.UP*.62+away*.10,.05,.30,WHITE)
	span(from+Vector3.UP*.62+away*.13,to+Vector3.UP*.62+away*.13,.03,.06,"c3c6c1")
	var posts := maxi(1,roundi(length/2.))
	for i in posts:
		var p := from.lerp(to,(i+.5)/posts)
		piece(p+Vector3.UP*.38,Vector3(.13,.80,.13),WHITE,turn)
		piece(p+away*.16-Vector3.UP*.22,Vector3(.34,.36,.34),POST,turn)
