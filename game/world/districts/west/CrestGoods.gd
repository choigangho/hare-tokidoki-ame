extends Node3D
## 서부 능선 산책길(N042·N039·N038·F125·N041)의 소품. 모양은 tools/mesh/street_crest.py 가 만든다.
## 석축·집·바닥은 건물 쪽 파일이 맡고, 여기서는 붙이거나 세우는 물건만 놓는다.
## 관은 기둥 앞쪽(길 쪽)으로 이만큼 나와 물린다.
const RAIL_OUT := .058

## 산책길의 흰 쇠관 난간. points 는 기둥이 서는 바닥의 자리이고, 길은 가는 방향의 왼쪽에 있다.
## rusty 는 윗관을 녹슨 것으로 바꿀 칸의 번호다. 두 점은 2 m 안팎으로 벌린다.
static func rail(gear: HareStreetProps,points: Array[Vector3],rusty: Array[int] = []) -> void:
	for i in points.size():
		var way := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var along := Vector3(way.x,0,way.z).normalized()
		var face := along.cross(Vector3.DOWN)
		gear.put("lane_walk_post",Transform3D(Basis(Vector3.UP.cross(face),Vector3.UP,face),points[i]))
	for i in points.size()-1:
		var a := points[i]
		var step := points[i+1]-a
		var out := Vector3(step.x,0,step.z).normalized().cross(Vector3.DOWN)
		# 관은 기울이되 기둥에 물리는 높이는 그대로다. 길이만 x 로 늘인다.
		var tilt := Basis(-step*.5,Vector3.UP,out)
		gear.put("lane_walk_rail_rust" if i in rusty else "lane_walk_rail",Transform3D(tilt,points[i+1]+out*RAIL_OUT))
