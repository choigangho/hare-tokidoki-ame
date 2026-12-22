extends RefCounted
## N112 전망 계단. 윗집으로 갈라지는 계단 입구는 비우고 석축 뒤 비탈에 심는다.

static func plant(beds: Array) -> void:
	# 잎에 가려진 뿌리 높이는 석축 위 경사에서 추정했다.
	for i in 19:
		var t := i/18.
		var x := 100.43+6.99*t
		var z := -173.59-2.52*t-.18*cos(2.41*i)
		var y := 64.69-3.61*t+.27*sin(4.3*t)
		beds.append(["shrub",x,y-.35,z,.75+.18*cos(i*1.79),i*2.37])
		if i%3!=1:
			beds.append(["fern",x-.08,y-.39,z+.39,.42+.1*sin(i),i*1.71])
		if i%4==2:
			beds.append(["kusu",x-.21,y-.06,z-1.28,.59+.10*sin(i),i*.97])
