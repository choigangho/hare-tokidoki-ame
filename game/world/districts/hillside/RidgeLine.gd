extends "res://world/districts/school/SchoolLine.gd"
## 난간 바깥 비탈의 가는 인입주. 집 쪽으로 건너는 선은 처마 밑과 창 사이에 고정한다.
const BANK := [Vector3(97.82,39.30,-98.78),Vector3(89.65,40.95,-105.29),Vector3(76.48,41.17,-107.57)]
const BRANCHES := [
	[Vector3(97.46,43.54,-100.72),Vector3(98.10,42.46,-98.33)],
	[Vector3(88.28,45.68,-108.62),Vector3(88.02,42.37,-103.04)],
	[Vector3(77.53,44.76,-111.36),Vector3(76.29,39.43,-103.86)]]

func build_ridge() -> void:
	begin_line()
	var last := PackedVector3Array()
	for i in BANK.size():
		var base: Vector3 = BANK[i]
		var direction: Vector3 = BANK[mini(i+1,BANK.size()-1)]-BANK[maxi(i-1,0)]
		direction.y = 0.
		var frame := Basis.looking_at(direction)
		var face := frame.x
		# 7.5 m 몸통의 위아래 지름 차는 약 10 cm.
		round_part(base+Vector3.UP*3.36,.128,7.5,CONCRETE)
		round_part(base-Vector3.UP*.065,.164,.52,"85847e")
		round_part(base+Vector3.UP*7.11,.081,.026,STEEL)
		var label_at := base+Vector3.UP*2.12+face*.118
		round_part(base+Vector3.UP*2.12,.116,.026,STEEL)
		piece(label_at,Vector3(.014,.18,.12),"ddd9ca",frame)
		piece(label_at+face*.009+Vector3.UP*.064,Vector3(.006,.047,.117),"49645f",frame)
		letter(str(47+i),label_at+face*.011-Vector3.UP*.021,.067,CORD,atan2(face.x,face.z),9.)
		var current := PackedVector3Array()
		for j in 3:
			var h: float = [6.82,6.48,5.82][j]
			var anchor := base+Vector3.UP*h
			var pin := anchor+face*(.221 if j!=1 else -.221)
			round_part(anchor,.132-.00666*h,.048,STEEL)
			span(anchor,pin,.044,.052,STEEL)
			round_part(pin,.043,.117,PALE if j<2 else CORD)
			current.append(pin)
			if i>0:
				cable(last[j],pin,last[j].distance_to(pin)*(.024+j*.006),.016 if j<2 else .032,1 if j==2 and i==2 else 0)
		last = current
		for j in 2:
			var hook: Vector3 = BRANCHES[i][j]
			piece(hook,Vector3(.123,.155,.131),STEEL)
			cable(current[j],hook,.18+.06*j,.019)
		if i==0:
			# 박공 환기창 옆 기둥을 따라 내려가 들보 아래로 꺾이는 검은 배관.
			var box: Vector3 = BRANCHES[0][1]
			var end := box-Vector3.UP*.67
			round_part((box+end)*.5,.017,box.y-end.y,CORD)
			span(end,end+Vector3(.25,0,.51),.032,.032,CORD)
			for h: float in [.19,.47]:
				piece(box-Vector3.UP*h,Vector3(.057,.028,.12),STEEL)
		if i==1:
			# 굽이 안쪽을 비추는 작은 갓등.
			var root_at := base+Vector3.UP*4.32
			var shade := root_at+face*.82+Vector3.UP*.17
			round_part(root_at,.106,.069,STEEL)
			span(root_at,shade,.044,.051,STEEL)
			piece(shade,Vector3(.53,.082,.152),STEEL,frame)
			piece(shade-Vector3.UP*.058,Vector3(.45,.041,.134),PALE,frame)
	finish_line()
