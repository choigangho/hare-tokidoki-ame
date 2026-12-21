extends RefCounted
## RD039. N271과 같은 평면 좌표로 기록한 석축 하단, 반대편 턱, 높이(m).
const ROAD := [
	[16.35,.26,1.30,-2.01],[17.35,.14,1.19,-2.09],[18.7,.05,1.11,-2.18],
	[19.7,.02,1.01,-2.24],[20.6,-.045,.89,-2.29],[21.7,-.136,.723,-2.36],
	[22.65,-.083,.835,-2.44],[24.,.36,1.30,-2.56],[25.63,.99,1.97,-2.73],
	[27.14,1.38,2.315,-2.89],[28.1,1.59,2.53,-3.02],[29.7,1.75,2.765,-3.21],
	[30.6,1.92,2.91,-3.32],[31.61,1.92,3.,-3.32],[32.2,2.08,3.12,-3.4],
	[33.1,2.18,3.20,-3.51],[34.3,2.39,3.42,-3.64],[35.8,2.91,3.94,-3.79],
	[37.1,3.68,4.87,-3.95],[38.,4.65,6.08,-4.08]
]
# 사진 번호, 거리, 횡위치, 발 높이, 방위 보정(도). 네 방향은 하나의 카메라를 공유한다.
const CAM := [
	[267,14.75,.765,-1.88,2.5],[261,17.35,.61,-2.09,4.],[255,19.7,.391,-2.24,5.9],
	[249,28.1,2.02,-3.02,2.7],[243,31.,2.143,-3.32,2.1],[240,32.37,2.69,-3.421,8.1]
]
const METAL := "737d87"
const ROCK := "807567"
var route: Array[Vector2] = []
var steps: Array[Vector2] = []
var noses: Array[Vector3] = []

func build(scene,l: Vector2,r: Vector2,z: float) -> void:
	route.clear()
	route.append(scene.at(9.45,.96))
	for row in scene.SECTIONS.slice(-3):
		route.append(scene.at(row[0],(row[1]+row[2])*.5))
	for row in ROAD:
		var a: Vector2 = scene.at(row[0],row[1])
		var b: Vector2 = scene.at(row[0],row[2])
		var h: float = row[3]
		scene.strip(l,r,b,a,z,h,"605c5d")
		scene.beam((l+r)*.5,(a+b)*.5,-12.,h-.26,1.15,ROCK)
		for pair in [[l,a,.12,"494748"],[r,b,-.14,"988e80"]]:
			var offset: Vector2 = scene.SIDE*pair[2]
			scene.quad(scene.xyz(pair[0],z+.007),scene.xyz(pair[1],h+.007),scene.xyz(pair[1]+offset,h+.007),scene.xyz(pair[0]+offset,z+.007),pair[3])
		if row[0]!=31.61:
			var top := 2.61 if row[0]<=19.7 else (3.19 if row[0]<=30.6 else 1.97)
			scene.wall(l,a,z,h,top,ROCK)
			if row[0]>19.7 and row[0]<=30.6:
				scene.quad(scene.xyz(l,z+top),scene.xyz(a,h+top),scene.xyz(a-scene.SIDE*.71,h+top+1.18),scene.xyz(l-scene.SIDE*.71,z+top+1.18),"65734e")
		scene.wall(r,b,z,h,.04 if row[0]<=21.7 else 1.32,METAL if row[0]>21.7 else "a89d89")
		if row[0]>21.7:
			scene.block(b,Vector2(.04,.04),h,h+1.36,METAL)
		if row[0]==31.61:
			stairs(scene)
			route.append_array(steps)
			var back := steps.duplicate()
			back.reverse()
			route.append_array(back)
		route.append((a+b)*.5)
		l = a
		r = b
		z = h
	route[-1] = route[-1].lerp(route[-2],.42)
	houses(scene)

func houses(scene) -> void:
	# N267·261의 낮은 집과 N255 정면에서 보이는 담 끝.
	scene.beam(scene.at(7.1,4.36),scene.at(15.64,4.32),-11.,-4.63,7.24,"786f5d")
	scene.beam(scene.at(15.52,4.33),scene.at(20.21,3.58),-8.,2.34,4.11,"d6c5b5")
	scene.beam(scene.at(15.76,4.33),scene.at(20.48,3.58),2.34,2.51,4.57,"615c59")
	scene.beam(scene.at(15.57,2.15),scene.at(19.87,1.44),-2.27,-2.17,.57,"86786a")
	scene.beam(scene.at(15.51,-1.78),scene.at(21.5,-2.39),.23,3.84,3.61,"b4aa9c")
	scene.beam(scene.at(21.7,.723),scene.at(21.7,2.06),-4.45,-1.04,.063,METAL)
	scene.beam(scene.at(20.4,2.12),scene.at(21.71,2.12),-4.53,-2.56,2.16,"958c7f")
	scene.beam(scene.at(15.38,4.1),scene.at(23.1,4.09),-12.,-4.35,6.7,"807764")
	scene.beam(scene.at(22.,4.42),scene.at(31.92,6.41),-12.,-.74,4.74,"654d40")
	var near_a: Vector2 = scene.at(21.8,1.74)
	var near_b: Vector2 = scene.at(32.39,3.89)
	for d in [0.,5.62]:
		var offset: Vector2 = scene.SIDE*d
		scene.quad(scene.xyz(near_a+offset,-.78),scene.xyz(near_b+offset,-.78),scene.xyz(near_b+scene.SIDE*2.81,.36),scene.xyz(near_a+scene.SIDE*2.81,.36),"68666a")
	scene.beam(near_a,near_b,-.91,-.77,.12,"504b49")
	scene.beam(scene.at(31.94,-.36),scene.at(36.28,.63),-1.61,2.32,4.44,"d7be95")
	scene.beam(scene.at(31.71,-.36),scene.at(36.6,.63),2.32,2.54,4.91,"575963")
	scene.beam(scene.at(40.45,-.86),scene.at(40.54,5.25),-12.,-.89,3.53,"aea59b")
	scene.beam(scene.at(40.31,-1.13),scene.at(40.49,5.51),-.89,-.55,3.85,"666970")
	scene.beam(scene.at(33.1,6.98),scene.at(38.51,8.85),-10.,-2.24,4.32,"755c4b")
	scene.beam(scene.at(32.83,6.98),scene.at(38.82,8.85),-2.24,-1.99,4.91,"5b5961")
	scene.beam(scene.at(43.8,9.),scene.at(44.2,19.),-19.,-3.44,5.14,"9e9e98")
	scene.beam(scene.at(43.8,9.),scene.at(44.2,19.),-3.44,-3.1,5.37,"696b72")
	scene.beam(scene.at(23.,6.),scene.at(39.,8.5),-13.,-6.12,10.7,ROCK)
	scene.beam(scene.at(37.,4.),scene.at(39.8,7.8),-12.,-4.42,4.76,"77745b")

func stairs(scene) -> void:
	# LN136. N243 사진에서 첫 참 아래의 단 앞선을 판독했다.
	steps.clear()
	noses.clear()
	var r := 1.391
	var z := -3.32
	var left := 30.6
	var right := 31.61
	scene.strip(scene.at(left,1.92),scene.at(right,1.92),scene.at(right,r),scene.at(left,r),z,z,ROCK)
	steps.append(scene.at(31.,2.143))
	for i in 12:
		var a: Vector2 = scene.at(left,r)
		var b: Vector2 = scene.at(right,r)
		r -= .206
		scene.quad(scene.xyz(a,z),scene.xyz(b,z),scene.xyz(b,z+.129),scene.xyz(a,z+.129),ROCK)
		z += .129
		scene.strip(a,b,scene.at(right,r),scene.at(left,r),z,z,"ada191")
		noses.append(scene.xyz((a+b)*.5,z))
		steps.append(scene.at(31.08,r+.103))
	for s in [left,right]:
		scene.wall(scene.at(s,1.92),scene.at(s,r),-3.32,z,3.21 if s==left else 1.78,ROCK)
		scene.wall(scene.at(s,r),scene.at(s,r-.92),z,z,2.06,ROCK)
	scene.strip(scene.at(left,r),scene.at(right,r),scene.at(right,r-.92),scene.at(left,r-.92),z,z,ROCK)
	scene.rail(scene.at(right-.052,1.76),scene.at(right-.052,1.21),-3.22,-1.19,"837f79")
	scene.rail(scene.at(right-.052,1.21),scene.at(right-.052,-1.28),-1.19,-.91,"837f79")
	scene.beam(scene.at(left,r-.92),scene.at(right,r-.92),z-.2,z+2.26,.13,ROCK)
	steps.append(scene.at(31.08,r-.63))

func views(scene) -> Array:
	var shots := []
	for row in CAM:
		for h in [45,135,225,315]:
			shots.append([scene.at(row[1],row[2]),float(h)+row[4],row[3],"N%d_%03d" % [row[0],h]])
	return shots

func check(scene) -> int:
	# 서쪽 왕복에서 돌아온 N271의 실제 발 위치와 높이로 계속 걷는다.
	if scene.foot.distance_to(route[0])>.01:
		return 1
	for direction in 2:
		for target in route:
			while scene.foot.distance_to(target)>.001:
				if not scene.move_to(scene.foot.move_toward(target,.02)):
					push_error("N271–N240 막힘 %s → %s" % [scene.foot,target])
					return 1
		route.reverse()
	print("N271–N240 and N243 stairs round trips OK")
	return photo_checks(scene)

# H045·225에서 y=580,480,380의 석축과 바깥 턱. 역방향은 화면 좌우가 바뀐다.
const EDGES := {
	267: [[212,440,232,402,244,358],[144,362,170,348,194,340]],
	255: [[206,422,220,372,234,326],[128,386,160,356,190,332]],
	243: [[292,524,302,474,318,424],[142,386,190,376,232,366]]
}

func photo_checks(scene) -> int:
	var errors := 0
	var sections: Array = scene.SECTIONS.slice(-4)+ROAD
	for view in CAM:
		if not EDGES.has(view[0]):
			continue
		var eye: Vector3 = scene.xyz(scene.at(view[1],view[2]),view[3]+scene.EYE)
		for k in 2:
			var heading := 45+180*k
			var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-heading-view[4]),0.)).inverse()
			var peak := 0.
			for side in [1,2]:
				for j in 3:
					var slope := (260.-100.*j)/320.
					var prev := Vector3.ZERO
					var found := false
					for s in sections:
						var ray: Vector3 = inv*(scene.xyz(scene.at(s[0],s[side]),s[3])-eye)
						# 화면의 가로줄을 지나는 평면과 길 경계의 교차점을 먼저 구한다.
						var a := prev.y-prev.z*slope
						var b := ray.y-ray.z*slope
						if prev!=Vector3.ZERO and a*b<=0. and a!=b:
							var hit := prev.lerp(ray,a/(a-b))
							if hit.z<0.:
								var x := 320.-320.*hit.x/hit.z
								var target: float = EDGES[view[0]][k][j*2+(side-1 if k==0 else 2-side)]
								peak = maxf(peak,absf(x-target))
								found = true
								break
						prev = ray
					if not found:
						errors += 1
			print("N%d H%03d lane peak %.1f px" % [view[0],heading,peak])
			if peak>25.:
				errors += 1
		if view[0]==243:
			var inv := Basis.from_euler(Vector3(deg_to_rad(-25.),deg_to_rad(13.-315.-view[4]),0.)).inverse()
			var rows := [570,500,444,394,358,322,289,260,234,214,195,180]
			var peak := 0.
			for i in rows.size():
				var ray: Vector3 = inv*(noses[i]-eye)
				peak = maxf(peak,absf(320.+320.*ray.y/ray.z-rows[i]))
			print("N243 H315 stair peak %.1f px" % peak)
			if peak>10.:
				errors += 1
	return errors
