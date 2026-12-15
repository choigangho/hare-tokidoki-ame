extends "res://Avenue12.gd"
## 공원에서 건널목까지. 선로 쪽 배수 덮개와 울타리도 같은 굽이를 따른다.
const JOINS := [Vector2(9.18,21.24),Vector2(44.82,20.99),Vector2(127.03,37.78),Vector2(164.46,55.1)]
# 선로와 난간 사이 흙면을 따라 심는다. 역 앞 시야에는 키 작은 풀만 둔다.
const TREES := [
	["kusu",61.43,2.99,-14.32,0.68,-0.27],["kaki",69.35,2.98,-16.02,0.80,-2.69],
	["kaki",80.32,3.03,-18.35,0.56,-0.25],["kaki",127.84,3.26,-32.03,0.52,-1.57],
	["sedge",59.22,2.82,-16.88,0.74,2.15],["sedge",60.19,2.82,-17.28,1.13,-1.46],
	["meadow",62.23,2.87,-17.08,1.12,-0.73],["meadow",63.26,2.90,-17.07,1.09,-2.89],
	["sedge",64.24,2.91,-17.13,1.05,1.22],["meadow",69.20,2.93,-17.93,0.80,1.06],
	["sedge",80.14,3.02,-19.01,1.16,-2.33],["sedge",81.15,3.04,-19.16,0.96,1.39],
	["meadow",82.07,3.12,-19.67,1.07,1.12],["meadow",86.82,3.09,-21.24,1.14,1.86],
	["meadow",87.83,3.11,-21.32,1.03,2.45],["meadow",89.76,3.18,-21.92,0.85,-2.72],
	["shrub",91.73,3.20,-22.37,0.82,1.46],["sedge",92.62,3.21,-22.85,0.80,2.82],
	["ajisai",97.50,3.21,-24.13,1.34,1.58],["ajisai",98.57,3.23,-23.94,1.18,-1.75],
	["meadow",99.51,3.25,-24.30,0.91,-3.00],["sedge",101.42,3.23,-25.02,1.08,-1.66],
	["meadow",105.23,3.25,-26.22,1.02,1.57],["meadow",107.31,3.22,-26.35,1.03,-2.64],
	["shrub",121.83,3.30,-31.03,0.79,3.09],["shrub",122.76,3.26,-31.36,1.03,-0.04],
	["shrub",123.84,3.21,-31.25,1.03,-1.37],["shrub",126.73,3.29,-32.20,0.93,2.12],
	["meadow",127.61,3.32,-32.73,1.17,-0.05],["sedge",130.04,3.35,-33.34,0.99,1.11],
	["ajisai",130.80,3.32,-34.15,1.25,-2.12],["sedge",139.11,3.40,-37.76,0.93,1.73],
	["ajisai",140.14,3.44,-37.88,1.35,1.94],["ajisai",141.09,3.44,-38.25,1.17,1.71],
	["sedge",142.81,3.48,-39.35,1.17,1.67],["sedge",93.83,3.17,-22.07,1.12,-0.37],
	["sedge",93.86,3.18,-22.38,1.12,-0.19],["sedge",96.27,3.18,-22.58,1.12,-2.64],
	["sedge",96.29,3.22,-22.86,1.12,2.16]]
var covers := PackedVector3Array()
var guard := PackedVector3Array()
var shop_line := PackedVector3Array()
var track_line := PackedVector3Array()

func build(roads: Array,walker: Walk,asphalt: Texture2D) -> void:
	grain = asphalt
	for j in range(1,JOINS.size()):
		var before := line.size()
		for road: Dictionary in roads:
			var pts: Array = road.pts
			if pts.is_empty() or Vector2(pts[0][0],pts[0][1]).distance_to(JOINS[j])>.02:
				continue
			if Vector2(pts[-1][0],pts[-1][1]).distance_to(JOINS[j-1])>.02:
				continue
			for k in range(pts.size()-1 if j==1 else pts.size()-2,-1,-1):
				line.append(walker.point(pts[k]))
			break
		if line.size()==before:
			push_error("[town12] 서쪽 상점길 중심선 누락")
			return
	for i in range(line.size()-1):
		var p := line[i]
		if p.x>152.:
			break
		var u := (p-line[maxi(0,i-1)]).cross(Vector3.DOWN).normalized()
		var v := (line[i+1]-p).cross(Vector3.DOWN).normalized()
		var side := (u+v)/(1.+u.dot(v))
		# 얼음 가게 계단 앞에서 보행 폭을 확보하고 건널목의 기존 도색으로 돌아간다.
		var pinch := smoothstep(41.,60.,p.x)*(1.-smoothstep(68.,81.,p.x))
		var width := lerpf(2.22,2.62,smoothstep(116.,141.,p.x))-.53*pinch
		shop_line.append(p+side*(width+.98*smoothstep(150.,152.8,p.x)))
		if p.x<148.:
			track_line.append(p-side*(3.11+.18*pinch+.73*smoothstep(141.,149.,p.x)))
		if p.x>=57. and p.x<149.:
			var foot := p-side*4.025
			# 5장 역 지하도 앞의 대기 공간. 선로 쪽으로 돌아 나와 건물 쪽 접근로를 비운다.
			if foot.x>=93.4 and foot.x<96.8:
				if guard[-1].x<93.4:
					guard.append_array(PackedVector3Array([
						Vector3(93.42,3.20,-23.83),Vector3(93.56,3.24,-22.54),
						Vector3(93.70,3.12,-21.04),Vector3(95.,3.12,-21.29),
						Vector3(96.45,3.12,-21.64),Vector3(96.58,3.21,-23.21),
						Vector3(96.74,3.24,-24.76)]))
			else:
				guard.append(foot)
		if p.x<142.:
			var cover := p-side*3.65
			if i>0:
				channel(covers[-1],cover,i)
			covers.append(cover)
	shop_line.append(Vector3(151.248,3.659,-52.25))
	track_line.append(Vector3(150.369,3.598,-43.698))
	for edge: PackedVector3Array in [shop_line,track_line]:
		for i in range(1,edge.size()):
			span(edge[i-1]+Vector3.UP*.009,edge[i]+Vector3.UP*.009,.145,.012,PAINT)
	finish_parts()

func channel(a: Vector3,b: Vector3,i: int) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.DOWN).normalized()
	var up := Vector3.UP
	span(a-up*.021,b-up*.021,.411,.054,"474640")
	for sign_side: float in [-1.,1.]:
		var shift := side*.185*sign_side
		span(a+shift-up*.021,b+shift-up*.021,.042,.068,"88867c")
	for j in 2:
		var start := a.lerp(b,j*.5)+axis*.008
		var end := a.lerp(b,(j+1)*.5)-axis*.008
		if i%8==3 and j==0:
			for k in 12:
				var at := start.lerp(end,(k+.5)/12.)+up*.012
				span(at-side*.16,at+side*.16,.019,.012,"74807c")
		else:
			span(start-up*.013,end-up*.013,.314,.056,"b2ae9e" if i%7 else "88867c")
			for sign_side: float in [-1.,1.]:
				var at := (start+end)*.5+side*.114*sign_side+up*.016
				span(at-axis*.041,at+axis*.041,.023,.004,"474640")
