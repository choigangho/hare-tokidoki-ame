extends RefCounted
## 노란 점자 블록. 한 장이 30cm 네모이고, 곧은 길은 줄 블록 한 줄, 멈추거나 꺾이는 자리는 점 블록을 두 장 깊이(60cm)로 깐다.
## 자리를 정한 기준(국토교통성 1985년 설치 지침, 오사카시 설치 매뉴얼):
##   벽과 벽 앞의 물건에서 60cm 뗀다. 길 한가운데에도, 벽에 붙여서도 깔지 않는다.
##   턱과 첫 단에서는 30cm 앞에 점 블록 두 줄. 줄은 되도록 곧게, 꺾는 수는 적게.
const ONE := .3
var quad: Callable      # (그림, 네 귀, 미터로 잰 그림 자리)
var lift: Callable      # (x, z) 의 바닥 높이

func _init(quad_in: Callable,lift_in: Callable) -> void:
	quad = quad_in
	lift = lift_in

func tile(title: String,at: Vector2,d: Vector2,long: float,wide: float,shift: float) -> void:
	# at 은 뒤쪽 변의 가운데, d 는 걷는 쪽
	var o := Vector2(-d.y,d.x)*wide*.5
	var p := [at-o,at+d*long-o,at+d*long+o,at+o].map(func(q: Vector2) -> Vector3: return Vector3(q.x,lift.call(q.x,q.y)+.011,q.y))
	quad.call(title,p,[Vector2(shift,0.),Vector2(shift+ONE,0.),Vector2(shift+ONE,ONE),Vector2(shift,ONE)])

# 줄 블록 한 줄
func line(a: Vector2,b: Vector2) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/ONE))
	var d := (b-a).normalized()
	for i in n: tile("pz_tact",a+(b-a)*(float(i)/n),d,a.distance_to(b)/n,ONE,(i%6)*ONE)

# 점 블록. 걷는 쪽으로 deep 장, 옆으로 across 장
func stop(mid: Vector2,d: Vector2,deep := 2,across := 2) -> void:
	var o := Vector2(-d.y,d.x)
	for i in deep:
		for j in across: tile("pz_dots",mid+d*(i-deep*.5)*ONE+o*(j-across*.5+.5)*ONE,d,ONE,ONE,0.)

# 점 블록을 놓은 꺾이는 점들을 줄 블록으로 잇는다
func route(ps: Array) -> void:
	for i in ps.size()-1:
		var d: Vector2 = ((ps[i+1] as Vector2)-ps[i]).normalized()
		line(ps[i]+d*ONE,ps[i+1]-d*ONE)
