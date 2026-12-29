extends RefCounted
## 상점가 서쪽 어귀의 문. 원본 N296·N297 처럼 흰 골판을 댄 낮은 세모 간판이 지붕 앞으로 내밀고, 풀색 쌍기둥이 받친다(2026-12-29 22:46 사용자: 싱크로율 더 높게).
## RoofHyogo.gd 의 mouth() 가 부른다. 천장과 천창은 지금 켠 지붕의 것을 앞으로 늘여 쓴다. 그림은 tools/pixel/own/plaza.py 의 gate()
const OUT := 2.62       # 지붕 끝에서 내민 길이
const LOW := 6.42
const THICK := .30

func build(roof: RefCounted,west: float) -> void:
	var town: Control = roof.town
	var mid: float = roof.MID
	var s: Vector2 = town.extent("pz_gable")
	var half := s.x*.5
	var end := s.y*33./74.      # 양 끝의 높이
	var x := west-OUT
	var back := x+THICK
	if roof.has_method("skylight"):
		roof.sides(back,west)
		roof.skylight(back,west)
		for side in 2:
			var o: float = roof.out_of(side)
			var skin := [Vector2(roof.OPEN_+.08,7.86),Vector2(3.35,7.52),Vector2(roof.HALF+.14,6.90)]
			for i in 2: roof.strip("mo_steel",back,west,Vector2(mid+o*skin[i].x,skin[i].y),Vector2(mid+o*skin[i+1].x,skin[i+1].y))
	town.face("pz_gable",Vector3(x,LOW+s.y,mid-half),Vector3.BACK,Vector3.DOWN,s)
	# 뒷면은 안쪽에서 올려다보이는 널. 윗면은 함석 덮개, 밑면은 풀색 들보
	for o: float in [-1.,1.]:
		var top := Vector3(back,LOW+s.y-.03,mid)
		var side := Vector3(back,LOW+end-.03,mid+o*half)
		var foot := Vector3(back,LOW,mid+o*half)
		if o<0.: roof.quad("pz_lining",top,side,foot,Vector3(back,LOW,mid))
		else: roof.quad("pz_lining",side,top,Vector3(back,LOW,mid),foot)
		var a := Vector3(x-.05,top.y+.05,mid)
		var b := Vector3(x-.05,side.y+.05,mid+o*(half+.03))
		var d := Vector3(THICK+.10,0,0)
		if o<0.: roof.quad("mo_steel",b+d,a+d,a,b)
		else: roof.quad("mo_steel",a+d,b+d,b,a)
		roof.rod(a,b,.075,"mo_steel")
		town.face("pz_white",Vector3(x if o>0. else back,LOW+end,mid+o*half),Vector3(o,0,0),Vector3.DOWN,Vector2(THICK,end))
	town.face("pz_green",Vector3(x,LOW,mid-half),Vector3.RIGHT,Vector3.BACK,Vector2(THICK,s.x),Vector2.ZERO,null,Vector2i(1,6))
	roof.rod(Vector3(x-.03,LOW+.05,mid-half),Vector3(x-.03,LOW+.05,mid+half),.10,"pz_green")
	# 도톰한 먹빛 글자. 가운데 줄에 다섯 자
	for i in 5:
		var g: Vector2 = town.extent("pz_g%d"%i)
		var at := Vector3(x,LOW+.44+g.y,mid+(i-2)*.90-g.x*.5)
		for k in 6: town.face("pz_g%d"%i,at-Vector3(.03+k*.018,0,0),Vector3.BACK,Vector3.DOWN,g)
	# 모서리의 풀색 쌍기둥. 북쪽 기둥에는 붉은 소화 배관이 붙는다
	for o: float in [-1.,1.]:
		var z: float = mid+o*3.52
		for q: float in [-.13,.13]:
			post(town,"pz_green",Vector3(x+.36,0,z+q),LOW+.02,.078)
			post(town,"pz_steel",Vector3(x+.36,0,z+q),.60 if q*o<0. else .10,.094)
		for y: float in [.9,2.4,3.9,5.4]: roof.rod(Vector3(x+.36,y,z-.13),Vector3(x+.36,y,z+.13),.07,"pz_green")
		roof.rod(Vector3(x+.36,6.1,z),Vector3(x+.36,6.44,z-o*.9),.09,"pz_green")
		town.solid.append(Rect2(x+.22,z-.24,.28,.48))
	for o: float in [-2.3,2.3]:      # 간판을 비추는 작은 등
		roof.rod(Vector3(x-.02,LOW+1.62,mid+o),Vector3(x-.62,LOW+1.86,mid+o),.032,"mo_steel")
		town.lamp(Vector3(x-1.1,LOW+1.5,mid+o),"fff0d6",.55,4.5)
	town.lamp(Vector3(x+1.3,5.9,mid),"ffe9c6",.6,6.)

func post(town: Control,title: String,at: Vector3,high: float,r: float) -> void:
	var w := 2.*r*tan(PI/12.)
	for i in 12:
		var b := Basis(Vector3.UP,TAU*i/12.)
		town.face(title,at+b*Vector3(-w*.5,high,r),b.x,Vector3.DOWN,Vector2(w,high),Vector2(i*.012,0))
