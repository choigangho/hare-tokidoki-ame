extends "res://world/buildings/Structure.gd"
## 녹나무 맞은편 윗골목. 차도 쪽 시야는 열어 두고 뒤편 화단은 낮게 두른다.
const STEEL := "586963"
const CAP := "87958a"
const STONE := "969184"

func build() -> void:
	position = Vector3(220,22.46,-155)
	var corner := Vector3(-1.59,0,-1.52)
	guard(Vector3(-1.37,0,.96),corner,2)
	guard(corner,Vector3(-.94,0,-2.31),1)
	# 뒤편 비탈에 묻히는 기초와 물끊기 갓.
	for i in range(7):
		var x := -.746+.4*i
		piece(Vector3(x,-.128,-2.394),Vector3(.397,.93,.215),STONE)
	piece(Vector3(.454,.35,-2.394),Vector3(2.82,.055,.245),"b0a998")
	# 윗집 쪽의 짧은 손잡이는 마지막 단에서 수평으로 꺾는다.
	var last := Vector3.ZERO
	for p: Vector3 in [Vector3(1.944,.16,-2.32),Vector3(1.944,.48,-3.12),Vector3(1.944,.48,-4.74)]:
		piece(p+Vector3.UP*.411,Vector3(.043,.84,.043),STEEL)
		piece(p+Vector3.UP*.018,Vector3(.112,.041,.112),CAP)
		if last!=Vector3.ZERO:
			span(last+Vector3.UP*.827,p+Vector3.UP*.827,.058,.045,"85634a")
		last = p
	# 돌 담장 뒤 흙이 내려가는 자리에는 낮은 화단을 잇는다.
	piece(Vector3(.454,-.015,-2.77),Vector3(2.78,.61,.54),"674e39")
	piece(Vector3(.454,-.08,-3.08),Vector3(2.81,.83,.08),STONE)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true,false)
	var grass := preload("res://world/buildings/Border.gd").new().build(false,false)
	for i in range(10):
		var plant := MeshInstance3D.new()
		plant.mesh = flowers if i in [0,1,4,7,8] else grass
		plant.position = Vector3(-.806+i*.278,.284,-2.75-.072*sin(1.7*i))
		plant.rotation.y = i*2.4
		plant.scale = Vector3.ONE*(1.07+.18*cos(i*1.57))
		add_child(plant)
	finish_parts()

func guard(a: Vector3,b: Vector3,count: int) -> void:
	span(a-Vector3.UP*.274,b-Vector3.UP*.274,.18,.762,STONE)
	for h: float in [.232,.957]:
		span(a+Vector3.UP*h,b+Vector3.UP*h,.054,.047,STEEL)
	for i in range(count*8+1):
		var at := a.lerp(b,float(i)/(count*8))
		if i%8==0:
			piece(at+Vector3.UP*.519,Vector3(.059,.912,.059),STEEL)
			piece(at+Vector3.UP*.984,Vector3(.066,.024,.066),CAP)
		else:
			piece(at+Vector3.UP*.594,Vector3(.019,.723,.019),STEEL)
