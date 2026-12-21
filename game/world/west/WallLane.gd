extends RefCounted
## N276과 N237에서 각각 카메라 전방, 왼쪽 끝, 오른쪽 끝, 높이(m).
## H270/H090은 개별 사진의 표기 방향이다. 평면에 맞춘 실제 회전은 별도다.
const PRESS := [
	[0.,-.72,.68,1.81],[.79,-.49,.54,1.84],[1.24,-.36,.46,1.86],
	[1.92,-.18,.52,1.89],[2.90,.13,.76,1.94],[4.21,.57,1.17,1.99],
	[5.8,1.07,1.86,2.]
]
const TURN := [
	[.56,-.59,.58,-.98],[.79,-.56,.25,-.87],[1.24,-.60,.18,-.8],
	[1.92,-.67,.11,-.7],[2.90,-.85,-.09,-.59],[4.21,-1.21,-.33,-.45],
	[5.4,-1.75,-.73,-.33]
]
const CAMERAS := [
	[Vector2(-27.14,16.46),288.,1.81,"N276_270"],
	[Vector2(-67.5,28.35),107.,-.98,"N237_090"]
]
# 중간 촬영점 없음. RD032와 RD029의 방향 변화와 고도만 참고한 임시 단면.
# 좌우의 위치를 별도로 두어 분기 RD031을 이어 붙일 공간을 둔다.
const MIDDLE := [
	[-35.2,19.32,-34.63,20.13,1.95],
	[-38.75,22.03,-38.2,22.71,1.83],
	[-42.85,25.37,-42.16,26.16,1.44],
	[-46.03,27.21,-45.83,28.11,.96],
	[-48.01,27.29,-48.11,28.47,.62],
	[-49.25,27.11,-49.33,28.23,.53],
	[-52.37,26.07,-52.67,26.97,.39],
	[-55.1,25.87,-55.13,26.82,.31],
	[-58.4,26.25,-58.28,27.22,.22],
	[-60.25,26.94,-59.87,27.89,.07]
]
var crossing := preload("res://world/west/Crossing.gd").new()
var sections: Array[Array] = []

func from_photo(index: int, row: Array) -> Array:
	var view: Array = CAMERAS[index]
	var forward := Vector2.DOWN.rotated(deg_to_rad(13.-view[1]))
	var center: Vector2 = view[0]+forward*row[0]
	var a: Vector2 = center+forward.orthogonal()*row[1]
	var b: Vector2 = center+forward.orthogonal()*row[2]
	return [a,b,row[3]] if index==0 else [b,a,row[3]]

func build(scene) -> void:
	sections.clear()
	sections.append([scene.point(0,0),scene.point(0,2),scene.ROAD[0][4]])
	for row in PRESS:
		sections.append(from_photo(0,row))
	for row in MIDDLE:
		sections.append([Vector2(row[0],row[1]),Vector2(row[2],row[3]),row[4]])
	for i in range(TURN.size()-1,-1,-1):
		sections.append(from_photo(1,TURN[i]))
	for i in range(1,sections.size()):
		var prev := sections[i-1]
		var curr := sections[i]
		var a: Vector2 = prev[0]
		var b: Vector2 = prev[1]
		var d: Vector2 = curr[0]
		var c: Vector2 = curr[1]
		var z: float = prev[2]
		var h: float = curr[2]
		scene.strip(a,b,c,d,z,h,"625954")
		# RD031 분기 양쪽의 벽 위치는 서로 반대다. 전환 위치는 임시.
		if i>=13:
			a = prev[1]
			b = prev[0]
			d = curr[1]
			c = curr[0]
		var metal := "924f3d" if i>=21 else "a2acaa"
		scene.wall(b,c,z,h,1.56 if i<18 else 1.84,metal)
		scene.block(c,Vector2(.045,.045),h-.05,h+(1.56 if i<18 else 1.84),metal)
		if i<10:
			scene.wall(a,d,z,h,1.08,"807367")
			scene.quad(scene.xyz(a,z+1.08),scene.xyz(d,h+1.08),scene.xyz(d,h+1.99),scene.xyz(a,z+1.99),"d7cbb4")
			scene.rail(a,d,z+2.,h+2.,scene.CAP)
			scene.beam(a,d,maxf(z,h)+1.98,maxf(z,h)+2.06,.18,scene.CAP)
		else:
			scene.wall(a,d,z,h,3.04,"928779")
			scene.wall(a,d,z+3.04,h+3.04,.48,"b9ae9c")
		var outward := (c-d).normalized()
		if i<23 and (i%2==0 or i==1 or i==3):
			canopy(scene,c+outward*1.27,h,i)
		if i<12 and i%3==0:
			canopy(scene,d-outward*1.64,h+.56,i)
		scene.beam((a+b)*.5,(c+d)*.5,-18.,minf(z,h)-1.4,5.8,"797765")
	crossing.build(scene,CAMERAS[1])

func canopy(scene,p: Vector2,z: float,i: int) -> void:
	var crown := SphereMesh.new()
	crown.radial_segments = 9
	crown.rings = 5
	scene.block(p,Vector2(.15,.15),z-2.,z+2.8,"5b4a3b")
	scene.mesh(crown,"51664a" if i%4 else "73804c",scene.xyz(p,z+2.02)).scale = Vector3(3.03,2.23,2.89)
	scene.mesh(crown,"536044",scene.xyz(p,z+4.2)).scale = Vector3(5.18,3.66,4.78)

func check(scene) -> int:
	# 동쪽 N271 계단 앞에서 출발해 F6를 통과한다. 중간에 위치나 높이를 초기화하지 않는다.
	var route := [scene.at(9.45,.96)]
	for i in range(6,-1,-1):
		var row: Array = scene.SECTIONS[i]
		route.append(scene.at(row[0],(row[1]+row[2])*.5))
	for i in range(scene.ROAD.size()-1,0,-1):
		route.append((scene.point(i,0)+scene.point(i,2))*.5)
	for section in sections:
		route.append((section[0]+section[1])*.5)
	route.append(crossing.center)
	scene.foot = route[0]
	scene.level = -1.59
	for direction in 2:
		for target: Vector2 in route:
			while scene.foot.distance_to(target)>.001:
				if not scene.move_to(scene.foot.move_toward(target,.02)):
					push_error("N271–F6–N237 막힘 %s → %s" % [scene.foot,target])
					return 1
		if direction==0 and crossing.check(scene)!=0:
			return 1
		route.reverse()
	print("N271–F6–N237 round trip OK")
	return check_edges(scene)

# 640×640 P-25. 왼쪽 벽 하단과 철판 담 하단만 비교한다.
const EDGES := [
	[[575,207,440],[485,255,403],[385,304,389]],
	[[575,192,378],[485,214,352],[385,233,332]]
]

func check_edges(scene) -> int:
	var errors := 0
	for i in CAMERAS.size():
		var view: Array = CAMERAS[i]
		var inverse := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-view[1]),0.)).inverse()
		var eye: Vector3 = scene.xyz(view[0],view[2]+scene.EYE)
		var peak := 0.
		for sample in EDGES[i]:
			for side in 2:
				var previous := Vector2.ZERO
				var found := false
				for row in (PRESS if i==0 else TURN):
					var p := from_photo(i,row)
					var ray: Vector3 = inverse*(scene.xyz(p[side if i==0 else 1-side],p[2])-eye)
					if ray.z>=0.:
						continue
					var uv := Vector2(320.,320.)+Vector2(ray.x,-ray.y)*320./(-ray.z)
					if previous.y>=sample[0] and uv.y<=sample[0]:
						var x := lerpf(previous.x,uv.x,inverse_lerp(previous.y,uv.y,sample[0]))
						peak = maxf(peak,absf(x-sample[1+side]))
						found = true
						break
					previous = uv
				if not found:
					errors += 1
		print("%s road edge peak %.1f px" % [view[3],peak])
		if peak>22.:
			errors += 1
	return errors
