extends "res://world/buildings/Shop.gd"
## 마을 정류장 양면 표지. 시각표는 연출용이다.
const RED := "ad4634"
const STEEL := "405f5a"
const CAP := "779189"

func build(pole: Vector3,title: String,line: String,font: FontFile) -> void:
	typeface = font
	var pipes := {}
	tube(pipes,pole+Vector3.UP*.101,.233,.229,"908d80")
	tube(pipes,pole+Vector3.UP*1.145,.042,2.17,STEEL)
	var disc := pole+Vector3.UP*2.145
	tube(pipes,disc,.384,.082,RED,0.,PI*.5)
	tube(pipes,disc,.344,.092,PAPER,0.,PI*.5)
	for side: float in [-1.,1.]:
		var yaw := 0. if side>0 else PI
		letter(title,disc+Vector3.BACK*.052*side,.167 if title.length()==3 else .134,INK,yaw,32.)
		letter("バス",disc+Vector3(0,.172,.052*side),.087,RED,yaw,23.)
		letter(line,disc+Vector3(0,-.177,.052*side),.07,STEEL,yaw,21.)
		var at := pole+Vector3(0,1.15,side*.069)
		piece(at,Vector3(.383,.631,.048),STEEL)
		piece(at+Vector3.BACK*.027*side,Vector3(.344,.584,.012),PAPER)
		letter("時 刻 表",at+Vector3(0,.24,.034*side),.06,INK,yaw,10.)
		for j in 9:
			piece(at+Vector3(0,.189-j*.052,.035*side),Vector3(.31,.006,.002),RED if j==0 else CAP)
		letter("7　12　42\n8　08　35\n9　10　40\n10　15　45\n11　15　45\n12　15　45\n13　15　45\n14　15　45",at+Vector3(0,-.019,.039*side),.036,INK,yaw,6.)
	finish_parts()
	finish_tubes(pipes,32)
