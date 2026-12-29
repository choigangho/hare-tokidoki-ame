extends RefCounted
## 아케이드 지붕: 널 천장, 흐린 유리, 쇠 지붕틀, 처마 띠장식, 까치발, 은방울등. 폭과 높이는 옛 지붕 그대로라 가게는 손대지 않는다.
const NORTH := Vector2(-3.4,6.85)      # z, 높이
const SOUTH := Vector2(4.2,6.85)
const RISE := [Vector2(-1.2,7.8),Vector2(2.,7.8)]      # 널 천장이 끝나고 유리가 서는 데
const RIDGE := Vector2(.4,8.75)
const BAY := 3.7
var town: Control
var lanes: RefCounted

func bar(p: Vector3,q: Vector3,w: float) -> void:
	lanes.bar("ap_iron",p,q,w)

func at(x: float,p: Vector2) -> Vector3: return Vector3(x,p.y,p.x)

func build(owner_in: Control,west: float,east: float,north: Array,south: Array) -> void:
	town = owner_in
	lanes = town.lanes
	var long := east-west
	for side in 2:
		var p: Vector2 = [NORTH,SOUTH][side]
		var q: Vector2 = RISE[side]
		var out := signf(p.x-.4)
		var d := Vector3(0,q.y-p.y,q.x-p.x)
		town.face("ap_ceil",at(west,p),Vector3.RIGHT,d.normalized(),Vector2(long,d.length()))
		town.face("hu_seam",Vector3(east,p.y+.07,p.x),Vector3.LEFT,d.normalized(),Vector2(long,d.length()))
		town.face("hu_post",Vector3(west,p.y+.10,p.x+out*.05),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.22))
		# 유리 턱과 유리
		var foot := q+Vector2(0,.25)
		var e := Vector3(0,RIDGE.y-foot.y,RIDGE.x-foot.x)
		town.face("ap_glass",at(west,foot),Vector3.RIGHT,e.normalized(),Vector2(long,e.length()))
		town.face("beam",at(west,q+Vector2(0,.27)),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.4))
		town.face("beam",Vector3(west,p.y+.1,p.x-out*.06),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.3))
		town.face("ap_lace",Vector3(west,p.y-.18,p.x-out*.07),Vector3.RIGHT,Vector3.DOWN,Vector2(long,.375))
		# 기둥 위를 잇는 도리
		bar(Vector3(west,6.62,p.x-out*.3),Vector3(east,6.62,p.x-out*.3),.13)
		# 법랑 갓을 씌운 등
		var x := west+2.
		var n := 0
		while x<east-2.4:
			var c := at(x,p)+d*.55+Vector3.DOWN*.16
			for f: float in [-1.,1.]:
				town.face("ap_shade",c+Vector3(-.05,.10,f*.05),Vector3.RIGHT,Vector3(0,-.10,f*.09).normalized(),Vector2(2.5,.135))
				bar(c+Vector3(1.2+f*.9,.09,0),c+Vector3(1.2+f*.9,.34,0),.025)
			for f: Array in [[Vector3(0,.03,-.03),Vector3.DOWN],[Vector3(0,.03,.03),Vector3.DOWN],[Vector3(0,-.03,-.03),Vector3.BACK]]:
				town.face("ap_tube",c+f[0],Vector3.RIGHT,f[1],Vector2(2.375,.06))
			if side==0:
				town.lamp(Vector3(x+1.2,6.2,.4),"ffc07a",.62 if x<10. else .45,8.5)
			x += 5.5
			n += 1
	# 지붕틀: 서까래, 당김대, 가운데 달대와 빗대
	var x := west+.45
	var k := 0
	while x<east:
		for side in 2:
			var p: Vector2 = [NORTH,SOUTH][side]
			var q: Vector2 = RISE[side]
			bar(at(x,p+Vector2(0,-.07)),at(x,q+Vector2(0,-.07)),.11)
			bar(at(x,q+Vector2(0,.18)),at(x,RIDGE+Vector2(0,-.07)),.10)
			if k%2==0:
				bar(at(x,q+Vector2(0,-.07)),Vector3(x,6.98,.4),.045)
		if k%2==0:
			bar(Vector3(x,6.92,NORTH.x+.05),Vector3(x,6.92,SOUTH.x-.05),.05)
			bar(Vector3(x,6.86,.4),at(x,RIDGE),.06)
			bar(Vector3(x,6.80,.4),Vector3(x,6.98,.4),.13)
		else:
			bar(at(x,RISE[0]),at(x,RISE[1]),.05)
		x += BAY
		k += 1
	bar(Vector3(west,RIDGE.y-.05,.4),Vector3(east,RIDGE.y-.05,.4),.12)
	# 기둥마다 까치발 넷 가운데 셋과 은방울등
	for side in 2:
		var out := -1. if side==0 else 1.
		var z: float = [NORTH.x+.3,SOUTH.x-.3][side]
		var s: Vector2 = town.extent("ap_brace")
		var i := 0
		for px: float in [north,south][side]:
			for way: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3(0,0,-out)]:
				town.face("ap_brace",Vector3(px,6.56,z)+way*.11,way,Vector3.DOWN,s)
			# 기둥 밑동의 쇠 신발
			town.crate("ap_iron","ap_iron",Vector3(px,0,z),.30,0.,true,Vector2(.30,.34))
			var tip := Vector3(px,4.62,z-out*.52)
			bar(Vector3(px,4.45,z-out*.1),tip,.035)
			bar(Vector3(px,4.12,z-out*.1),Vector3(px,4.55,z-out*.40),.025)
			for w: float in ([-.16,.16] if i%2 else [0.]):
				bar(tip,tip+Vector3(w,.0,0),.03) if w!=0. else null
				town.loose("ap_bell",tip+Vector3(w,-.50,0))
			i += 1
