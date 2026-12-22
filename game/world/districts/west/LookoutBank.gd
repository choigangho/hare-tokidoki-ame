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

# N171과 N178 사이. 난간 너머 낮은 풀과 관목이 겹치되 멀리 있는 능선은 드러난다.
static func trail_verge(hill: Node3D,beds: Array,rail: Array) -> void:
	for row: Array in rail:
		var p := Vector3(row[0],row[2],-row[1])
		if p.x<125.1 or p.x>133.4:
			continue
		var reach := .86+.17*sin(p.x*3.7)
		var root := p+Vector3(.24+.65*(1.-smoothstep(125.1,126.8,p.x)),-1.64,reach)
		var tip := root+Vector3(.09*cos(p.x),1.69+.29*sin(p.x*2.7)-.22*exp(-pow(p.x-128.4,2.)),-.08)
		hill.span(root,tip,.044,.035,"544334")
		for j in 3:
			var angle := p.x*2.1+j*2.4
			var sprig := tip+Vector3(.23*cos(angle),.21*j-.13,.23*sin(angle))
			hill.span(tip,sprig,.017,.018,"64533d")
			beds.append(["shrub",sprig.x,sprig.y-.17,sprig.z,.51+.12*sin(angle),angle])
		beds.append(["fern",p.x+.06,p.y-.14,p.z+.38,.46+.08*sin(p.x*4.),p.x])
