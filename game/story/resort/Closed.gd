class_name HareResortClosed extends HareResortKit
## 밤의 놀이방. 어귀마다 접는 문을 쳐 두었는데 볼풀 쪽만 누가 들추고 들어갔다.
## 놀이방의 자식으로 붙이면 막히고, 떼면 다시 열린다.
const C := HarePlayroom.C

func _ready() -> void:
	var x0 := HarePlayroom.X0
	var z0 := HarePlayroom.Z0
	for one: Array in [[2,5,0],[6,5,0],[5,5,1],[7,5,1]]:
		gate(Vector3(x0+one[0]*C+.05,one[2]*C,z0+one[1]*C+.09),Vector3(C-.1,0,0),one[2]==0)
	gate(Vector3(x0+8*C,0,z0+3*C+.06),Vector3(0,0,C-.1),false)
	gate(Vector3(x0+10*C,0,z0+4*C+.05),Vector3(0,0,C-.1),false)
	# 들춰진 문. 한쪽 끈만 걸려 비스듬히 늘어졌다.
	var hung := Vector3(x0+8*C+.08,.0,z0+5*C+.09)
	slats(hung,Vector3(.42,-.0,.1),1.02)
	pour_all()

func gate(at: Vector3,along: Vector3,told: bool) -> void:
	slats(at,along,1.06)
	var out := along.cross(Vector3.UP).normalized()*.03
	block("vinyl",(at-out).min(at+along+out),(at-out).max(at+along+out)+Vector3.UP*1.1)
	if told:
		var middle := at+along*.5+Vector3(0,.62,.05)
		box("paper",middle-Vector3(.3,.13,.0),middle+Vector3(.3,.13,.012),Color(1.,.96,.86),false)
		words("本日は終了しました",Transform3D(Basis.IDENTITY,middle+Vector3(0,.0,.016)),.055,Color(.6,.12,.1))

# 마름모로 접히는 살과 위아래 가로대
func slats(at: Vector3,along: Vector3,tall: float) -> void:
	var side := along.normalized()
	var many := maxi(1,roundi(along.length()/.27))
	for i in many:
		var a := at+along*i/many
		var b := at+along*(i+1)/many
		for k in 3:
			var y := .08+k*(tall-.12)/3.
			var up := (tall-.12)/3.
			bar(a+Vector3.UP*y,b+Vector3.UP*(y+up),Color(.86,.8,.62))
			bar(b+Vector3.UP*y,a+Vector3.UP*(y+up),Color(.78,.72,.55))
	for x: float in [0.,1.]:
		var p := at+along*x
		box("wood",p-Vector3(.02,0,.02),p+Vector3(.02,tall,.02),Color(.9,.8,.6),false)
	bar(at+Vector3.UP*tall,at+along+Vector3.UP*tall,Color(.86,.8,.62))

func bar(a: Vector3,b: Vector3,tint: Color) -> void:
	var way := (b-a).normalized()
	var out := way.cross(Vector3(way.z,0,-way.x) if absf(way.y)<.9 else Vector3.RIGHT)
	var flat := Vector3(0,.014,0)
	quad("wood",a-flat,b-flat,b+flat,a+flat,tint,false,(a+b)*.5+out.normalized())
	quad("wood",b-flat,a-flat,a+flat,b+flat,tint*.8,false,(a+b)*.5-out.normalized())
