extends "res://world/buildings/Shop.gd"
## 서쪽 물가. 작은 건어물 가게와 셔터를 내린 얼음 가게가 긴 앞마루를 나누어 쓴다.
const WOOD := "79523a"
const TRIM := "4a362a"
const BLUE := "254e63"
const MILK := "f4ecd6"
const RED := "bf392e"
const GLASS := "364747"

func part_material(tint: String) -> Material:
	if tint in [WOOD,TRIM] and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	# 면이 서로 다른 두 건물을 따라 각자 문틀의 기준축을 잡는다.
	var left := Transform3D(Basis(Vector3.UP,-.045),Vector3(53.63,4.006,-28.56))
	var right := Transform3D(Basis(Vector3.UP,.0344),Vector3(60.9,4.006,-28.27))
	for i in 8:
		piece(Vector3(60.303+i*.078,4.93,-28.211),Vector3(.063,1.85,.048),WOOD)
	for y: float in [4.24,5.62]:
		piece(Vector3(60.58,y,-28.246),Vector3(.74,.09,.049),TRIM)
	dry_goods(left)
	ice(right)
	tea_window(Transform3D(Basis(Vector3.UP,.1004),Vector3(66.58,3.6,-27.96)))
	finish_parts()
	for item in get_children():
		if item is MultiMeshInstance3D:
			item.visibility_range_end = 67.
			item.visibility_range_end_margin = 5.

func dry_goods(f: Transform3D) -> void:
	var frame := f.basis
	# 2짝 미닫이의 중앙 살은 깊이를 엇갈리게 둔다.
	for j in 2:
		var at := f*Vector3(1.204+j*.899,1.064,.113+.035*j)
		piece(at,Vector3(.904,2.05,.049),TRIM,frame)
		piece(at+frame*Vector3(0,.16,.03),Vector3(.804,1.616,.023),GLASS,frame)
		for i in 9:
			piece(at+frame*Vector3((i-4)*.093,.16,.054),Vector3(.023,1.64,.036),WOOD,frame)
		for y: float in [-.64,.09,.922]:
			piece(at+frame*Vector3(0,y,.058),Vector3(.904,.044,.037),WOOD,frame)
		piece(at+frame*Vector3(.369 if j==0 else -.369,-.08,.091),Vector3(.028,.224,.032),"b59866",frame)
	piece(f*Vector3(1.65,.036,.13),Vector3(1.91,.074,.278),TRIM,frame)
	piece(f*Vector3(1.65,2.12,.19),Vector3(2.1,.084,.16),WOOD,frame)
	# 쪽빛 천 세 폭과 염색하지 않은 흰 줄.
	for i in 3:
		var at := f*Vector3(1.046+.608*i,1.861,.311)
		piece(at,Vector3(.597,.511,.012),BLUE,frame)
		piece(at-frame.y*.199+frame.z*.009,Vector3(.597,.012,.007),MILK,frame)
		letter("干物屋"[i],at+frame.z*.015,.258,MILK,-.045,28.)
	piece(f*Vector3(1.65,2.158,.31),Vector3(2.17,.03,.027),TRIM,frame)
	for x: float in [.62,2.68]:
		piece(f*Vector3(x,2.155,.155),Vector3(.028,.032,.35),TRIM,frame)
	# 가게 안은 어둡게 두고 폭이 좁은 진열창 너머 선반과 종이 포장만 보인다.
	piece(f*Vector3(4.434,1.23,.13),Vector3(2.96,1.62,.111),TRIM,frame)
	piece(f*Vector3(4.434,1.23,.191),Vector3(2.84,1.493,.016),GLASS,frame)
	for j in 2:
		var h := .54+.456*j
		piece(f*Vector3(4.434,h,.265),Vector3(2.86,.044,.17),WOOD,frame)
		for i in 8:
			var x := 3.23+i*.344
			var kind := (floori(i*.5)+j*2)%3
			var box_h := [.215,.307,.175][kind] as float
			var width := [.263,.19,.301][kind] as float
			var pack := f*Vector3(x,h+.021+box_h*.5,.247)
			piece(pack,Vector3(width,box_h,.092),["936543","454039","b38853"][kind],frame)
			piece(pack+frame.z*.05,Vector3(width*.74,.084,.009),"d7c39c",frame)
			letter(["煮干","昆布","鰹節"][kind],pack+frame.z*.056,.054,TRIM,-.045,8.)
	for i in 5:
		piece(f*Vector3(3.013+.71*i,1.23,.335),Vector3(.05,1.616,.065),WOOD,frame)
	for h: float in [.44,1.462,2.004]:
		piece(f*Vector3(4.434,h,.335),Vector3(2.94,.056,.067),WOOD,frame)
	piece(f*Vector3(4.434,.413,.222),Vector3(3.06,.062,.481),TRIM,frame)
	piece(f*Vector3(4.434,2.249,.204),Vector3(2.91,.347,.086),WOOD,frame)
	letter("浜 千 鳥　乾 物 店",f*Vector3(4.434,2.253,.254),.224,PAPER,-.045,45.)

func ice(f: Transform3D) -> void:
	var frame := f.basis
	# 셔터 가로살 위에 바랜 칠로 상호를 남긴다.
	letter("みなと製氷",f*Vector3(1.994,1.54,.112),.367,BLUE,.0344,45.)
	letter("氷 柱　・　砕 氷",f*Vector3(1.994,1.15,.113),.144,BLUE,.0344,29.)
	for x: float in [.67,3.3]:
		piece(f*Vector3(x,1.51,.109),Vector3(.317,.027,.015),BLUE,frame)
	for x: float in [1.04,3.04]:
		piece(f*Vector3(x,.23,.129),Vector3(.242,.056,.034),TRIM,frame)
	var board := f*Vector3(.217,3.20,.493)
	piece(board,Vector3(.092,1.06,.959),BLUE,frame)
	for h: float in [-.31,.31]:
		piece(board+frame*Vector3(0,h,-.495),Vector3(.117,.075,.241),TRIM,frame)
	for side: float in [-1.,1.]:
		var at := board+frame.x*.055*side
		piece(at,Vector3(.021,.974,.885),MILK,frame)
		letter("氷",at+frame.x*.017*side+frame.y*.056,.674,RED,.0344+side*PI*.5,54.)
		for i in 16:
			var z := (i-7.5)*.054
			var h := -.36+.043*sin(15.*z)
			piece(at+frame*Vector3(.016*side,h,z),Vector3(.009,.075,.055),BLUE,frame)

# 작은 남색 천 옆 판벽에 찻집 창을 낸다. 대발 두 폭은 말아 올린 길이가 서로 다르다.
func tea_window(f: Transform3D) -> void:
	var frame := f.basis
	piece(f*Vector3(1.53,1.53,.086),Vector3(2.58,1.49,.082),TRIM,frame)
	piece(f*Vector3(1.53,1.53,.135),Vector3(2.43,1.35,.026),"263434",frame)
	for i in 23:
		var x := .32+.11*i
		piece(f*Vector3(x,1.53,.167),Vector3(.049 if i%11==0 else .024,1.39,.041),WOOD,frame)
	for h: float in [.85,1.17,1.75,2.211]:
		piece(f*Vector3(1.53,h,.178),Vector3(2.5,.043,.034),WOOD,frame)
	piece(f*Vector3(1.53,.794,.176),Vector3(2.74,.075,.34),TRIM,frame)
	for j in 2:
		var center := .9+1.263*j
		var count := 27 if j==0 else 19
		for i in count:
			var color := "ad8652" if (7*i+j)%5<2 else "c29f67"
			piece(f*Vector3(center,2.356-i*.029,.276),Vector3(1.242,.026,.017),color,frame)
		for k in 5:
			var x := center+(k-2)*.269
			piece(f*Vector3(x,2.371-count*.0145,.29),Vector3(.012,count*.029,.012),TRIM,frame)
		for h: float in [2.382,2.357-count*.029]:
			piece(f*Vector3(center,h,.277),Vector3(1.263,.038,.044),WOOD,frame)
		for offset: float in [-.54,.54]:
			piece(f*Vector3(center+offset,2.38,.15),Vector3(.032,.039,.277),TRIM,frame)
	var pipes := {}
	var lamp := f*Vector3(.23,2.061,.517)
	tube(pipes,lamp+Vector3.UP*.508,.009,.511,TRIM)
	for i in 17:
		var radius := .099+.062*sin(PI*(i+.5)/17.)
		tube(pipes,lamp+Vector3.UP*(i-8)*.027,radius,.028,"b3472b" if i%2 else "c05434")
	for sign_side: float in [-1.,1.]:
		tube(pipes,lamp+Vector3.UP*sign_side*.244,.093,.044,TRIM)
	finish_tubes(pipes,20)
	letter("茶",lamp+frame.z*.164,.161,MILK,.1004,20.)
