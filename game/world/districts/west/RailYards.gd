extends "res://world/nature/Glory.gd"
## 선로와 공원 쪽 네 면. 각 면은 지도 윤곽의 두 꼭짓점이 기준이다.
const FACES := [[Vector2(19.98,10.2),Vector2(28.94,5.69)],
	[Vector2(30.19,7.52),Vector2(37.06,4.01)],
	[Vector2(37.69,5.23),Vector2(45.42,1.47)],
	[Vector2(17.09,4.46),Vector2(19.98,10.2)]]
const AREA := Rect2(14.,.2,33.,12.)
const CLAY := "995941"
const RIM := "b47956"
const BRASS := "a58d60"
const METAL := "868988"
const CEMENT := "988f7f"
var zones: Array[Transform3D] = []
var plants := []

func occupied(at: Vector2) -> bool:
	for i in zones.size():
		var p := zones[i]*Vector3(at.x,0,at.y)
		if p.z<0. or p.z>.97:
			continue
		match i:
			0:
				if p.x>.11 and p.x<4.34:
					return true
			1:
				if p.x>.34 and p.x<3.84:
					return true
			2:
				if p.x>.19 and p.x<5.56:
					return true
			3:
				if p.x>.42 and p.x<6.22:
					return true
	return false

func dress() -> Array:
	for i in FACES.size():
		var a: Vector2 = FACES[i][0]
		var b: Vector2 = FACES[i][1]
		var axis := Vector3(b.x-a.x,0,b.y-a.y).normalized()
		var tr := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(a.x,3.25,a.y))
		zones.append(tr.affine_inverse())
		var row := HareGlory.new()
		add_child(row)
		row.transform = tr
		match i:
			0:
				washing(row)
				box(row,.38,2.72,.47)
			1:
				vines(row)
			2:
				back_door(row)
			3:
				blind(row,4.81,1.86,1.16)
				box(row,3.53,5.98,.46)
				screen(row)
		row.finish_parts()
		for child in row.get_children():
			if child is GeometryInstance3D:
				child.visibility_range_end = 55.
				child.visibility_range_end_margin = 5.
	return plants

func box(row: HareGlory,start: float,end: float,z: float) -> void:
	var mid := (start+end)*.5
	var length_m := end-start
	row.piece(Vector3(mid,.094,z),Vector3(length_m,.219,.342),CLAY)
	row.piece(Vector3(mid,.213,z),Vector3(length_m+.042,.044,.386),RIM)
	row.piece(Vector3(mid,.239,z),Vector3(length_m-.042,.012,.305),SOIL)
	for i in ceili(length_m/.27):
		var at := row.to_global(Vector3(lerpf(start+.121,end-.121,i/ceilf(length_m/.27)),.229,z+.052*sin(i)))
		plants.append(["meadow" if i%4 else "sedge",at.x,at.y,at.z,.84+.174*sin(1.87*i),i*1.93])

func drying_rack(row: HareGlory) -> void:
	var laundry := preload("res://world/districts/hillside/RidgeLaundry.gd").new()
	row.add_child(laundry)
	laundry.position.y = 3.13
	laundry.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [.63,2.84]:
		laundry.piece(Vector3(x,2.099,.261),Vector3(.042,.052,.657),FRAME)
		laundry.span(Vector3(x,1.703,0),Vector3(x,2.08,.49),.04,.038,METAL)
	var tubes := {}
	laundry.tube(tubes,Vector3(1.735,2.094,.525),.018,2.68,METAL,PI*.5)
	laundry.finish_tubes(tubes)
	laundry.towel(1.027,.43,.741,Color("efdfc2"),Color("b17859"))
	laundry.towel(1.6,.506,.856,Color("7799a5"),Color("dfdccc"))
	laundry.towel(2.32,.591,.69,Color("ede5d2"),Color("629385"))
	laundry.finish_cloth()
	laundry.finish_parts()

func washing(row: HareGlory) -> void:
	drying_rack(row)
	# 실외기 아래 받침과 창 옆 배수관.
	for x: float in [3.11,3.66]:
		row.piece(Vector3(x,.073,.237),Vector3(.099,.146,.412),CEMENT)
	row.span(Vector3(3.953,.13,.214),Vector3(4.1,.13,.214),.04,.04,METAL)
	row.span(Vector3(4.1,.13,.214),Vector3(4.1,.03,.414),.04,.04,METAL)

func blind(row: HareGlory,x: float,w: float,h: float) -> void:
	for i in ceili(h/.026):
		row.piece(Vector3(x,2.452-i*.026,.201+i*.002),Vector3(w,.023,.017),"b69a6a" if i%3 else "a78652")
	for side: float in [-.43,-.23,.23,.43]:
		row.span(Vector3(x+side*w,2.469,.218),Vector3(x+side*w,2.45-h,.218+h*.077),.009,.009,"6d5636")
	row.piece(Vector3(x,2.453-h,.203+h*.077),Vector3(w+.045,.049,.052),"94744d")
	for side: float in [-.39,.39]:
		row.piece(Vector3(x+side*w,2.466,.113),Vector3(.035,.035,.249),FRAME)

func vines(row: HareGlory) -> void:
	row.leaves.rng.seed = 2305
	box(row,.613,3.49,.422)
	for x: float in [.668,2.061,3.428]:
		row.span(Vector3(x,.192,.503),Vector3(x,2.732,.256),.034,.036,GREEN)
		row.piece(Vector3(x,2.727,.144),Vector3(.039,.039,.323),FRAME)
	for i in 7:
		row.piece(Vector3(2.054,.467+i*.363,.478-i*.035),Vector3(2.87,.018,.018),"7d7958")
	for i in 13:
		var x := .73+i*.219
		var p := Vector3(x,.244,.511)
		row.span(p,p+Vector3(0,2.49,-.245),.005,.006,"b8ac95")
		row.climb(p,1.63+.87*sin(i*1.37)+.17*cos(3.*i),.098,i)
	row.finish_vines()

func screen(row: HareGlory) -> void:
	for x: float in [.662,2.98]:
		row.piece(Vector3(x,.598,.764),Vector3(.067,1.226,.064),FRAME)
		row.piece(Vector3(x,.049,.764),Vector3(.131,.115,.122),CEMENT)
	for j in 9:
		row.piece(Vector3(1.821,.176+j*.119,.802),Vector3(2.412,.088,.023),WOOD if j%3 else "866549")
	row.piece(Vector3(1.821,1.203,.768),Vector3(2.462,.044,.136),FRAME)

func back_door(row: HareGlory) -> void:
	# 담장 옆 짧은 수전과 감은 호스. 기존 계량기 아래는 비워 둔다.
	row.piece(Vector3(3.247,.403,.243),Vector3(.112,.825,.116),METAL)
	row.piece(Vector3(3.247,.774,.361),Vector3(.052,.05,.212),BRASS)
	row.piece(Vector3(3.247,.743,.461),Vector3(.055,.088,.046),BRASS)
	row.piece(Vector3(3.247,.82,.343),Vector3(.113,.033,.035),BRASS)
	row.piece(Vector3(3.247,.054,.429),Vector3(.53,.117,.461),CEMENT)
	row.piece(Vector3(3.247,.116,.433),Vector3(.438,.014,.374),FRAME)
	for j in 8:
		row.piece(Vector3(3.068+j*.051,.126,.433),Vector3(.023,.013,.361),METAL)
	var hook := Vector3(3.876,.769,.172)
	row.piece(hook,Vector3(.046,.055,.372),FRAME)
	for i in 4:
		var c := hook+Vector3(0,-.251,-.068+.037*i)
		var radius := .259+.009*sin(i)
		var last := c+Vector3.UP*radius
		for j in range(1,25):
			var p := c+Vector3.UP.rotated(Vector3.BACK,TAU*j/24.)*radius
			row.span(last,p,.025,.026,"3b766e")
			last = p
	row.span(hook+Vector3(.26,-.25,0),Vector3(4.128,.062,.33),.026,.027,"3b766e")
	for j in 4:
		var p := row.to_global(Vector3(.671+j*.393,0,.461+.171*sin(j)))
		plants.append(["bloom",p.x,p.y,p.z,.8+.15*cos(3.*j),j*2.9])
