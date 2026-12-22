class_name HareTrackside extends "res://world/buildings/Structure.gd"
## B2397의 선로 쪽은 비탈보다 높은 바닥이다. 기존 턱 세 곳에 격자창과 발을 맞춘다.
const TRIM := "533d31"
const WOOD := "88624a"
const BRONZE := "535553"

func build(house: Dictionary) -> void:
	var a: Array = house.poly[1]
	var b: Array = house.poly[0]
	position = Vector3(a[0],house.z+.45,-float(a[1]))
	var axis := position.direction_to(Vector3(b[0],position.y,-float(b[1])))
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var length_m := Vector2(b[0]-a[0],b[1]-a[1]).length()
	piece(Vector3(length_m*.5,2.128,.742),Vector3(length_m,.093,.125),BRONZE)
	for i in range(3):
		var start: float = [.25,5.41,10.58][i]
		var end: float = [3.05,8.49,13.43][i]
		var center := (start+end)*.5
		var width := end-start
		window(center,width,i)
		# 기초 통풍구
		piece(Vector3(center,-.298,.065),Vector3(.584,.207,.039),"867c69")
		piece(Vector3(center,-.298,.086),Vector3(.497,.153,.01),"353633")
		for j in range(9):
			piece(Vector3(center+.054*(j-4),-.298,.099),Vector3(.015,.159,.018),BRONZE)
		var panel := end+.979
		# 옛 출입구의 파란 천 아래를 판벽으로 닫고 상부는 채광창으로 쓴다.
		piece(Vector3(panel,.67,.111),Vector3(1.65,1.34,.055),TRIM)
		for j in range(14):
			piece(Vector3(panel+(j-6.5)*.117,.68,.147),Vector3(.111,1.27,.026),[WOOD,"78523e","815b42"][(j*5+i)%3])
		for y: float in [.079,1.313]:
			piece(Vector3(panel,y,.161),Vector3(1.7,.068,.062),TRIM)
		for j in range(9):
			piece(Vector3(panel+(j-4)*.168,1.627,.128),Vector3(.022,.593,.027),TRIM)
		var pipe_x := end+.18
		piece(Vector3(pipe_x,2.056,.742),Vector3(.126,.096,.123),BRONZE)
		span(Vector3(pipe_x,2.03,.742),Vector3(pipe_x,1.874,.391),.081,.081,BRONZE)
		piece(Vector3(pipe_x,.945,.391),Vector3(.081,1.899,.081),BRONZE)
		span(Vector3(pipe_x,.041,.39),Vector3(pipe_x,-.056,.124),.081,.081,BRONZE)
		var base: float = [-1.62,-1.25,-.985][i]
		piece(Vector3(pipe_x,base*.5,.127),Vector3(.081,-base,.081),BRONZE)
		for y: float in [1.65,.254,-.55]:
			var depth := .39 if y>0 else .127
			piece(Vector3(pipe_x,y,depth),Vector3(.102,.059,.097),"909184")
			piece(Vector3(pipe_x,y,depth*.5),Vector3(.044,.045,depth),BRONZE)
	# N305·N307에서 보이는 흰 상부와 가로창. 비탈 쪽 문과 기초는 유지한다.
	var mid := length_m*.5
	piece(Vector3(mid,3.98,.39),Vector3(length_m,3.47,1.16),"dddcd4")
	piece(Vector3(mid,5.74,.37),Vector3(length_m+.15,.14,1.37),"a49e93")
	for x: float in [4.39,10.75]:
		piece(Vector3(x,4.04,1.),Vector3(3.61,1.48,.087),"514f4c")
		for j in 4:
			piece(Vector3(x+(j-1.5)*.88,4.04,1.055),Vector3(.81,1.34,.029),"444d55" if j%2 else "56616a")
		piece(Vector3(x,3.28,1.04),Vector3(3.74,.077,.23),"b7b2a8")
	finish_parts()

func window(x: float,w: float,i: int) -> void:
	piece(Vector3(x,1.196,.088),Vector3(w,1.3,.073),TRIM)
	for j in range(4):
		var mid := x+(j-1.5)*w*.25
		piece(Vector3(mid,1.214,.134),Vector3(w*.25-.042,1.169,.018),["687775","505e5c","75817d"][(i+j)%3])
		for k in range(5):
			piece(Vector3(mid+(k-2)*w*.043,1.214,.174),Vector3(.021,1.225,.052),TRIM)
	for h: float in [.598,.97,1.575,1.823]:
		piece(Vector3(x,h,.176),Vector3(w+.07,.044,.066),WOOD)
	piece(Vector3(x,.532,.197),Vector3(w+.077,.071,.287),TRIM)
	piece(Vector3(x,.378,.32),Vector3(w+.016,.142,.039),WOOD)
	for j in range(4):
		piece(Vector3(x+(j-1.5)*w*.294,.224,.206),Vector3(.049,.047,.322),TRIM,Basis(Vector3.RIGHT,-.82))
	if i==1:
		return
	# 양 끝 창의 갈대발은 서로 다른 높이로 걷어 놓는다.
	var count := 18 if i==0 else 36
	var mid := x+(.414 if i==0 else -.353)
	for j in range(count):
		piece(Vector3(mid,1.868-j*.024,.238),Vector3(1.573,.023,.024),"c29e64" if j%3 else "ad8951")
	piece(Vector3(mid,1.86-count*.024,.246),Vector3(1.61,.067,.071),"a58251")
	for j in range(5):
		piece(Vector3(mid+(j-2)*.344,1.87-count*.012,.256),Vector3(.01,count*.024,.009),TRIM)
