extends "res://world/buildings/Structure.gd"
## 삼거리 공동주택의 두 창 앞. 창을 열고 손을 뻗을 수 있는 얕은 빨래 건조대.
const IRON := "555953"
const ZINC := "9e9d90"

func build(house: Dictionary) -> void:
	var a: Array = house.poly[3]
	var b: Array = house.poly[2]
	position = Vector3(a[0],house.z+.2,-float(a[1]))
	var axis := (Vector3(b[0],position.y,-float(b[1]))-position).normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	for x: float in [.81,3.71,6.61]:
		span(Vector3(x,3.23,0),Vector3(x,3.53,.71),.051,.048,IRON)
		span(Vector3(x,3.53,0),Vector3(x,3.53,.74),.05,.058,IRON)
		piece(Vector3(x,3.965,.68),Vector3(.034,.87,.034),IRON)
		span(Vector3(x,5.2,0),Vector3(x,5.59,.63),.036,.034,IRON)
		span(Vector3(x,5.59,0),Vector3(x,5.59,.68),.033,.041,IRON)
	for y: float in [3.56,4.38,5.61]:
		var z := .57 if y>5 else .68
		span(Vector3(.69,y,z),Vector3(6.73,y,z),.043,.041,ZINC)
	for i in range(39):
		piece(Vector3(.88+i*.149,3.96,.68),Vector3(.019,.79,.018),IRON)
	for j in range(6):
		var x := 1.32+j*.62 if j<3 else 4.97+(j-3)*.49
		var tint: String = ["e3dfca","a6b7bc","e3dfca","ac7865","e9e1c9","6e8890"][j]
		var w := .54 if j<3 else .391
		var h := .94+.11*sin(4.*j)
		var angle := .038*sin(j+1.)
		var at := Vector3(x,5.61,.57)
		var turn := Basis(Vector3.RIGHT,angle)
		piece(at+turn*Vector3(0,-h*.5,.022),Vector3(w,h,.021),tint,turn)
		piece(at+turn*Vector3(0,-h+.085,.035),Vector3(w,.029,.006),"708086" if j%2==0 else "dedacb",turn)
		piece(at+Vector3(0,-.127,-.02),Vector3(w,.3,.02),tint)
		for side: int in [-1,1]:
			piece(at+Vector3(side*w*.39,.012,0),Vector3(.026,.091,.073),"549293")
	# 선홈통은 계량기와 창문을 피해 건물 끝을 따라 내려온다.
	for x: float in [.23,7.13]:
		piece(Vector3(x,4.24,.102),Vector3(.086,8.88,.086),ZINC)
		for j in range(6):
			piece(Vector3(x,.41+j*1.54,.079),Vector3(.109,.046,.162),IRON)
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 86.
