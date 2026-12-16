extends "res://world/districts/hillside/RidgeLaundry.gd"
const Laundry := preload("res://world/districts/hillside/RidgeLaundry.gd")
## LN047에서 한 층 낮은 B2263. 등진 옹벽 쪽에는 높은 창, 계단 쪽에는 빨래를 널 자리를 둔다.

func back_wall(glass: Material) -> void:
	var side := Vector3(-17.,0,-10.63).normalized()
	transform = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),Vector3(82.17,46.4,-131.84))
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	window(1.78,4.39,1.74,1.17,.53,false)
	window(4.23,4.71,.84,.62,.72,true)
	window(7.35,4.54,1.65,.88,.24,true)
	window(11.01,4.57,1.29,.93,.87,true)
	window(14.88,4.47,1.83,1.02,.14,false)
	window(18.06,4.66,1.21,.67,.72,true)
	finish_windows(glass)
	# 창밖 빗물 가리개와 세로살. 부엌 쪽은 시선을 가리는 짧은 발을 단다.
	for x: float in [1.78,14.88]:
		piece(Vector3(x,5.128,.159),Vector3(2.12,.047,.366),ZINC,Basis(Vector3.RIGHT,.17))
		for h: float in [3.81,4.25]:
			piece(Vector3(x,h,.226),Vector3(1.92,.039,.034),DARK)
			for dx: float in [-.94,.94]:
				piece(Vector3(x+dx,h,.112),Vector3(.036,.035,.24),DARK)
		for i in 15:
			piece(Vector3(x+(i-7)*.126,4.03,.222),Vector3(.017,.426,.02),DARK)
	for i in 22:
		piece(Vector3(1.26,5.034-i*.046,.176),Vector3(1.01,.039,.029),OAK if i%5==0 else "956f49")
	for x: float in [.84,1.69]:
		piece(Vector3(x,4.545,.194),Vector3(.013,1.069,.013),DARK)
	for x: float in [3.26,9.21,16.74]:
		var center := Vector3(x,4.83,.062)
		piece(center,Vector3(.367,.311,.133),DARK)
		for i in 6:
			piece(center+Vector3(0,i*.046-.122,.091),Vector3(.362,.025,.12),ZINC,Basis(Vector3.RIGHT,.39))
		piece(center+Vector3(0,.139,.088),Vector3(.415,.042,.199),ZINC,Basis(Vector3.RIGHT,.21))
	# 물받이에서 벽으로 돌아 들어와 아래층까지 잇는다.
	for x: float in [.349,10.02,19.52]:
		tube(pipes,Vector3(x,2.728,.107),.044,5.05,ZINC)
		span(Vector3(x,5.242,.107),Vector3(x,5.56,.648),.083,.083,ZINC)
		tube(pipes,Vector3(x,5.546,.648),.077,.101,ZINC)
		for h: float in [.84,2.57,4.35]:
			piece(Vector3(x,h,.082),Vector3(.117,.053,.174),DARK)
	finish_tubes(pipes)
	finish_parts()
	var terrace := Laundry.new()
	add_child(terrace)
	side = Vector3(1.416,0,-2.266).normalized()
	terrace.global_transform = Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),Vector3(80.184,49.8,-128.247))
	balcony(terrace,glass)
	for node: Node in [self,terrace]:
		for child: Node in node.get_children():
			if child is GeometryInstance3D:
				child.visibility_range_end = 62.
				child.visibility_range_end_margin = 5.

func balcony(row: Laundry,glass: Material) -> void:
	row.panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	row.window(1.29,1.077,1.81,1.998,.47,false)
	row.finish_windows(glass)
	# 평면에서 재면 앞 난간은 벽과 약간 비스듬하다. 양 모서리에 맞춰 옆 난간도 돌린다.
	var corners := [Vector3(.27,0,.11),Vector3(.16,0,1.21),Vector3(2.63,0,1.16),Vector3(2.64,0,.12)]
	for i in 3:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[i+1]
		for h: float in [.324,1.086]:
			row.span(a+Vector3.UP*h,b+Vector3.UP*h,.041,.042,DARK)
		var count := ceili(a.distance_to(b)/.135)
		for j in count+1:
			if j==count and i<2:
				continue
			var p := a.lerp(b,float(j)/count)
			var wide := j==0 or j==count or (i==1 and j==count/2)
			var w := .043 if wide else .016
			row.piece(p+Vector3.UP*(.538 if wide else .7),Vector3(w,1.103 if wide else .76,w),DARK)
	for x: float in [.24,2.43]:
		row.piece(Vector3(x,2.246,.31),Vector3(.037,.041,.64),ZINC)
		row.span(Vector3(x,1.98,.013),Vector3(x,2.232,.489),.034,.031,DARK)
		row.piece(Vector3(x,2.165,.525),Vector3(.043,.205,.036),DARK)
	row.tube(row.pipes,Vector3(1.34,2.094,.525),.017,2.49,ZINC,PI/2.)
	row.cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	row.towel(.66,.48,.815,Color("eed7b4"),Color("ba6553"))
	row.towel(1.39,.744,1.055,Color("6b889a"),Color("ece1c9"))
	row.towel(2.14,.424,.802,Color("efe4cf"),Color("478486"))
	row.finish_cloth()
	row.finish_tubes(row.pipes)
	row.finish_parts()
