extends "res://world/roads/CarPark.gd"
## N238 서쪽의 흰 2층 건물(B2397). 옛 몸채의 박공지붕을 납작한 흰 윗띠로 감싸고 동쪽 벽에 갈색 바깥 계단을 붙인다.
## 좌표 틀은 선로 쪽 앞면(railway/Trackside.gd)과 같다: x 벽을 따라 동쪽, z 선로 쪽, y 해발. 치수는 N238 H270 방위로 쟀다.
const LONG := 15.5
const FACE := LONG+.42
const SIDING := "2#dedcd4"
const BROWN := "6d4836"
const LANDING := 10.90

func raise(village: Node3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	var axis := Vector3(225.6-213.2,0,-96.8+87.5).normalized()
	wall = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(213.2,0,-87.5))
	# 지붕을 가린 흰 윗띠와 납작한 지붕
	b(LONG*.5+.28,14.16,-2.07,LONG+1.0,1.76,6.28,SIDING)
	b(LONG*.5+.28,15.06,-2.07,LONG+1.10,.06,6.38,"2#b9b7ae")
	for i in 7:
		b(FACE+.142,14.14,-4.55+i*.80,.006,1.70,.012,"a9a79f")
	# 동쪽 벽. 90cm 폭의 흰 판을 세워 이었다.
	b(FACE-.20,10.52,-1.85,.40,5.66,5.70,SIDING)
	for i in 6:
		b(FACE+.003,10.55,-4.05+i*.90,.006,5.5,.012,"a5a39b")
	b(FACE+.02,7.86,-1.85,.06,.42,5.72,"2#a29d92")
	# 1층 문과 계량기, 배관
	b(FACE+.02,8.72,-2.55,.05,1.86,.80,"4b4138")
	b(FACE+.04,8.72,-2.55,.03,1.74,.68,"2#a18f70")
	b(FACE+.07,9.35,-3.45,.14,.44,.32,"9b9d98")
	b(FACE+.07,8.80,-3.45,.12,.34,.26,"b8b7ae")
	for z: float in [-3.75,-4.45]:
		bar(Vector3(FACE+.06,7.9,z),Vector3(FACE+.06,13.2,z),.07,"cfcdc4")
	stair()
	close("RailOffice_")

# 벽을 따라 북쪽으로 오르는 갈색 철계단과 2층 문 앞의 참
func stair() -> void:
	const NEAR := .70
	const TOP := -2.55
	const STEPS := 17
	var low := 7.72
	for side: float in [.10,.86]:
		bar(Vector3(FACE+side,low+.05,NEAR),Vector3(FACE+side,LANDING-.06,TOP),.05,BROWN)
		bar(Vector3(FACE+side,low-.09,NEAR),Vector3(FACE+side,LANDING-.20,TOP),.05,BROWN)
		bar(Vector3(FACE+side,low-.02,NEAR),Vector3(FACE+side,LANDING-.13,TOP),.09,BROWN)
	for i in STEPS:
		var t := (i+.5)/STEPS
		b(FACE+.48,lerpf(low,LANDING,t)+.02,lerpf(NEAR,TOP,t),.74,.035,.25,"7b5542")
	for h: float in [.50,.95]:
		bar(Vector3(FACE+.88,low+h,NEAR),Vector3(FACE+.88,LANDING+h,TOP),.045,BROWN)
	for i in 6:
		var t := i/5.
		var y := lerpf(low,LANDING,t)
		b(FACE+.88,y+.46,lerpf(NEAR,TOP,t),.04,.98,.04,BROWN)
	b(FACE+.48,LANDING-.05,-3.30,.98,.12,1.50,"2#c9c6bc")
	b(FACE+.94,LANDING+.02,-3.30,.05,.34,1.50,SIDING)
	for i in 13:
		b(FACE+.92,LANDING+.62,-4.0+i*.117,.018,.86,.018,"d9d7cf")
	bar(Vector3(FACE+.92,LANDING+1.06,-4.05),Vector3(FACE+.92,LANDING+1.06,-2.55),.045,"d9d7cf")
	b(FACE+.48,LANDING+1.05,-4.04,.94,2.1,.04,"2#cdd0ce")
	b(FACE+.03,LANDING+1.0,-3.3,.06,1.95,.82,"5a5046")
	# 참을 받친 기둥
	bar(Vector3(FACE+.88,7.7,-4.0),Vector3(FACE+.88,LANDING-.1,-4.0),.08,"cfcdc4")
	# 계단 밑의 디딤돌
	b(FACE+.50,7.68,.98,.95,.34,.44,"2#8f897c")
	b(FACE+.50,7.60,1.30,.95,.22,.30,"2#9a9487")
