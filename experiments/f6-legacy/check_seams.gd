extends SceneTree

# 배치에 넘기는 실제 상자 좌표에서 계단 양쪽에 빈 구간이 있는지 확인한다.
class Probe extends "res://world/districts/harbor/GardenSteps.gd":
	func finish_parts() -> void:
		pass

	func solid(point: Vector3) -> bool:
		for tint in ["tread", "938e80", "817e74", "58483d"]:
			for box: Transform3D in pieces[tint]:
				var local := (box.affine_inverse()*point).abs()
				if maxf(local.x,maxf(local.y,local.z))<=.50001:
					return true
		return false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var steps := Probe.new()
	root.add_child(steps)
	steps.build(func(_tint): return StandardMaterial3D.new(),null,null)
	var holes := 0
	for i in 100:
		var t := lerpf(steps.BED_START,steps.LENGTH,(i+.5)/100.)
		for side: float in [-1.,1.]:
			for j in 130:
				var p := Vector3(side*(.55+j*.002),t*steps.BED_GRADE-.035,-t)
				if not steps.solid(p):
					holes += 1
					if holes==1:
						push_error("첫 틈 "+str(p))
	print("계단 양쪽 빈 표본 ",holes," / 26000")
	steps.free()
	quit(1 if holes else 0)
