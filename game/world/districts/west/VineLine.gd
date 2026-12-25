extends RefCounted
## 덩굴 비탈길(N084)과 갈림길(N065)의 선과 높이. 값은 VineLane.json이고 tools/world/vine_lane.py가 같은 값으로 바닥을 굽는다.
## s는 아래 굽이에서 오르는 거리, d는 길 가운데에서 오른쪽으로 잰 거리다. 왼쪽이 단, 오른쪽이 비탈띠다.
var rows: Array
var runs := [0.]
var data: Dictionary

func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world/districts/west/VineLane.json"))
	rows = data.axis.map(func(p: Array) -> Vector3: return Vector3(p[0],p[2],-p[1]))
	for i in range(1,rows.size()):
		runs.append(runs[-1]+Vector2(rows[i].x-rows[i-1].x,rows[i].z-rows[i-1].z).length())

func length() -> float:
	return runs[-1]

func along(s: float) -> Vector3:
	var i := clampi(runs.bsearch(s)-1,0,rows.size()-2)
	return (rows[i] as Vector3).lerp(rows[i+1],(s-runs[i])/(runs[i+1]-runs[i]))

func ahead(s: float) -> Vector3:
	var way := along(minf(s+.5,length()))-along(maxf(s-.5,0.))
	return Vector3(way.x,0,way.z).normalized()

func right_of(s: float) -> Vector3:
	var way := ahead(s)
	return Vector3(-way.z,0,way.x)

func spot(s: float,d: float,lift := 0.) -> Vector3:
	return along(s)+right_of(s)*d+Vector3.UP*lift

## 단 위에 더 솟은 높이. 디딤판은 길보다 덜 기운다.
func rise(s: float) -> float:
	for q: Dictionary in [data.low,data.high]:
		var k: float = (s-q.start)/q.going
		if k>=0. and k<q.count:
			return q.riser*(1.-(k-floorf(k)))
	return 0.

func risers() -> Array:
	var list := []
	for q: Dictionary in [data.low,data.high]:
		for k in int(q.count):
			list.append(q.start+k*q.going)
	return list

static func table(all: Dictionary,s: float,d: float) -> float:
	var ds: Array = all.d
	var j := clampf(s/3.,0.,all.rows.size()-1.001)
	var i := 0
	while i<ds.size()-2 and d>ds[i+1]:
		i += 1
	var t := clampf((d-ds[i])/(ds[i+1]-ds[i]),0.,1.)
	var a: Array = all.rows[int(j)]
	var c: Array = all.rows[int(j)+1]
	return lerpf(lerpf(a[i],a[i+1],t),lerpf(c[i],c[i+1],t),j-int(j))

## 구운 흙의 높이. 길 바탕에서 잰다.
func ground(s: float,d: float) -> float:
	return table(data.left_ground if d<0. else data.right_ground,clampf(s,0.,length()),d)

## 갈림길 오른쪽 길. t는 따라간 비율, u는 왼쪽 0에서 오른쪽 1까지
func fork_spot(t: float,u: float) -> Vector3:
	var ends := []
	for line: Array in [data.branch_left,data.branch_right]:
		var k := clampf(t,0.,1.)*(line.size()-1)
		var i := mini(int(k),line.size()-2)
		var a: Array = line[i]
		var c: Array = line[i+1]
		ends.append(Vector2(lerpf(a[0],c[0],k-i),lerpf(a[1],c[1],k-i)))
	var p: Vector2 = ends[0].lerp(ends[1],u)
	var at := Vector2(p.x,-p.y)
	var low: float = data.branch_level[0]
	var high: float = data.branch_level[1]
	return Vector3(at.x,lerpf(base_at(at),lerpf(low,high,t),smoothstep(0.,.55,t)),at.y)

func base_at(p: Vector2) -> float:
	var best := INF
	var y := 0.
	for i in rows.size()-1:
		var a := Vector2(rows[i].x,rows[i].z)
		var way := Vector2(rows[i+1].x,rows[i+1].z)-a
		var t := clampf((p-a).dot(way)/way.length_squared(),0.,1.)
		var far := p.distance_squared_to(a+way*t)
		if far<best:
			best = far
			y = lerpf(rows[i].y,rows[i+1].y,t)
	return y

func side(d: float,from: float,to: float,gap: float,lift := 0.) -> PackedVector3Array:
	var line := PackedVector3Array()
	var n := maxi(1,ceili(absf(to-from)/gap))
	for i in n+1:
		line.append(spot(lerpf(from,to,float(i)/n),d,lift))
	return line
