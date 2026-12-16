class_name HareLocal extends "res://world/buildings/Structure.gd"
## 바다 쪽 본선을 달리는 두 칸짜리 보통열차. +X가 진행 방향이다.
const CREAM := "eee2bf"
const DARK := "283735"
const TEAL := "166260"
const SEAL := "1e292b"
const METAL := "918e80"
const STRIPE := "e79443"
const LENGTH := 17.6

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in ["416775","344d55","30434a"]:
		mat.roughness = .22
		mat.metallic = .28
	elif tint in ["fff4ca","db392a"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 2.3
	return mat

func build(front: bool) -> void:
	# 차량의 지붕과 어깨는 여섯 단면으로 모서리를 둥글게 잇는다.
	piece(Vector3(0,1.96,0),Vector3(17.4,2.27,2.72),CREAM)
	piece(Vector3(0,.894,0),Vector3(17.45,.23,2.74),TEAL)
	piece(Vector3(0,.715,0),Vector3(17.24,.18,2.51),DARK)
	for i in range(6):
		var width := 2.*(1.06+sqrt(.31*.31-pow(.05*i,2)))
		piece(Vector3(0,3.12+i*.05,0),Vector3(17.42,.056,width),METAL)
	for x: float in [-5.,0.,5.]:
		piece(Vector3(x,3.456,0),Vector3(2.25,.171,1.73),"aaa99e")
		for i in range(7):
			piece(Vector3(x-.81+.27*i,3.55,0),Vector3(.16,.025,1.24),"696f6b")
	for x: float in [-3.9,-1.9,.38,2.81,4.7]:
		piece(Vector3(x,.49,0),Vector3(1.58,.52,1.95),"444947")
	for x: float in [-6.09,6.09]:
		piece(Vector3(x,.46,0),Vector3(3.18,.41,2.02),SEAL)
		for off: float in [-.96,.96]:
			for sign_side: float in [-1.,1.]:
				var wheel := MeshInstance3D.new()
				var tire := CylinderMesh.new()
				tire.top_radius = .394
				tire.bottom_radius = .394
				tire.height = .135
				tire.radial_segments = 20
				tire.rings = 1
				wheel.mesh = tire
				wheel.material_override = part_material("393d3b")
				wheel.rotation.x = PI/2
				wheel.position = Vector3(x+off,.394,sign_side*.534)
				add_child(wheel)
				piece(Vector3(x+off,.383,sign_side*1.055),Vector3(.42,.23,.15),METAL)
	for s: float in [-1.,1.]:
		piece(Vector3(0,1.352,s*1.366),Vector3(17.4,.544,.03),TEAL)
		piece(Vector3(0,1.661,s*1.368),Vector3(17.4,.062,.03),STRIPE)
		piece(Vector3(0,3.067,s*1.37),Vector3(17.45,.05,.065),DARK)
		for i in range(8):
			var x := (i-3.5)*1.36
			piece(Vector3(x,2.325,s*1.38),Vector3(1.256,1.056,.048),SEAL)
			piece(Vector3(x,2.325,s*1.407),Vector3(1.158,.959,.018),"416775" if i%3 else "344d55")
			piece(Vector3(x,2.614,s*1.421),Vector3(1.178,.032,.018),METAL)
			if (i+int(front))%4==0:
				piece(Vector3(x,2.703,s*1.423),Vector3(1.15,.183,.02),"b4af96")
		for end: float in [-1.,1.]:
			var x := end*6.31
			piece(Vector3(x,1.913,s*1.398),Vector3(1.47,2.085,.04),DARK)
			for side: float in [-1.,1.]:
				var cx := x+side*.355
				piece(Vector3(cx,1.92,s*1.426),Vector3(.684,2.03,.03),"c6c3b6")
				piece(Vector3(cx,2.321,s*1.445),Vector3(.49,.934,.02),"30434a")
				piece(Vector3(cx,1.386,s*1.45),Vector3(.68,.45,.021),TEAL)
			piece(Vector3(end*7.88,2.322,s*1.391),Vector3(1.03,.985,.068),"344d55")
	# 운전실 앞창, 행선 표시 유리, 두 줄의 전조등과 후미등
	var nose := 1. if front else -1.
	piece(Vector3(nose*8.71,2.31,0),Vector3(.046,1.454,2.56),DARK)
	piece(Vector3(nose*8.72,1.346,0),Vector3(.066,.551,2.73),TEAL)
	piece(Vector3(nose*8.732,1.658,0),Vector3(.066,.062,2.73),STRIPE)
	piece(Vector3(nose*8.74,2.91,0),Vector3(.033,.223,1.05),"171d1c")
	piece(Vector3(nose*8.77,2.91,0),Vector3(.024,.081,.55),"e7b468")
	piece(Vector3(nose*8.7,.565,0),Vector3(.19,.46,2.3),DARK)
	for s: float in [-1.,1.]:
		piece(Vector3(nose*8.754,2.236,s*.625),Vector3(.044,.987,1.16),"416775")
		span(Vector3(nose*8.794,1.8,s*.95),Vector3(nose*8.794,2.28,s*.47),.025,.025,SEAL)
		piece(Vector3(nose*8.759,1.31,s*.96),Vector3(.083,.26,.55),SEAL)
		piece(Vector3(nose*8.813,1.31,s*.96),Vector3(.037,.15,.344),"fff4ca" if front else "db392a")
	piece(Vector3(-nose*8.85,1.87,0),Vector3(.36,2.34,1.42),SEAL)
	finish_parts()
