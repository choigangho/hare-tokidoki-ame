class_name HareStairPath extends RefCounted
## 설계 평면에서 계단 중심을 다듬고, 같은 횡단선으로 디딤판·옆벽·난간을 만든다.
const CURB_HALF := 0.065
# 창턱 23 cm, 옆벽 반폭, 나머지는 곡선의 현과 접합 여유.
const WALL_MARGIN := 0.395
var center := PackedVector2Array()
var outer := PackedVector2Array()
var inner := PackedVector2Array()

func solve(samples: PackedVector2Array, approach: Vector2, width: float, houses: Array[PackedVector2Array]) -> void:
	var radius := width * 0.5 + WALL_MARGIN
	center = samples.duplicate()
	# 입구는 길에 고정한다. 위 끝은 벽을 피하는 방향으로만 움직인다.
	for iteration in range(36):
		var before := center.duplicate()
		for i in range(1, center.size()):
			var p := before[i].lerp(samples[i], 0.08)
			if i < center.size()-1:
				p = (before[i-1]+before[i+1])*0.4 + before[i]*0.18 + samples[i]*0.02
			for poly: PackedVector2Array in houses:
				var nearest := poly[0]
				for j in range(poly.size()):
					var foot := Geometry2D.get_closest_point_to_segment(p, poly[j-1], poly[j])
					if p.distance_squared_to(foot) < p.distance_squared_to(nearest):
						nearest = foot
				var away := p-nearest
				if away.length() < radius:
					if Geometry2D.is_point_in_polygon(p, poly):
						away = -away
					p = nearest + away.normalized()*radius
			center[i] = p
	outer.clear()
	inner.clear()
	for i in range(center.size()):
		var prev := approach if i == 0 else center[i-1]
		var tangent := center[mini(i+1, center.size()-1)] - prev
		var across := Vector2(tangent.y, -tangent.x).normalized()*width*0.5
		outer.append(center[i]+across)
		inner.append(center[i]-across)

# 디딤면·깎인 코·챌판을 한 메시로 묶는다. 홈과 때의 기준은 각 모서리까지의 수직 거리다.
static func step_faces(st: SurfaceTool,left: Vector3,right: Vector3,back_l: Vector3,back_r: Vector3,rise: float,last: bool) -> void:
	var along := left.direction_to(right)
	var forward := Vector3.UP.cross(along)
	var inward := left.direction_to(back_l).cross(Vector3.UP)
	var outward := Vector3.UP.cross(right.direction_to(back_r))
	var rear := back_l.direction_to(back_r).cross(Vector3.UP)
	var l := left.lerp(back_l,.012/forward.dot(back_l-left))
	var r := right.lerp(back_r,.012/forward.dot(back_r-right))
	var lip := Vector3.UP*.012
	var low := Vector3.UP*rise
	var vertices := PackedVector3Array([left-low,right-low,left-lip,right-lip,l,r,back_l,back_r])
	for j: int in [0,2,3,0,3,1,2,4,5,2,5,3,4,6,7,4,7,5]:
		var v := vertices[j]
		var depth := (v-left).dot(forward) if j>=4 else v.y-left.y
		var gap := (v-back_l).dot(rear) if j>=4 else v.y-left.y+rise
		if last and j>=4:
			gap = 1.
		st.set_uv(Vector2((v-left).dot(inward),depth))
		st.set_uv2(Vector2((v-right).dot(outward),gap))
		st.add_vertex(v)
