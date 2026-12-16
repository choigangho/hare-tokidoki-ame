extends "res://world/buildings/Structure.gd"
## 선로 위 좁은 참. 계단 바로 앞을 비우고 바깥쪽 날개에 두 사람이 앉을 자리를 둔다.
const ALONG := Vector3(.9287,0,-.371)
const FACE := Vector3(.371,0,.9287)
const BASE := Vector3(352.25,7.798,-166.56)
const CENTER := BASE-ALONG*1.86+FACE*.55
const REST := CENTER+Vector3.UP*1.19+FACE*.04
const VIEW := REST+FACE*10.-ALONG*7.-Vector3.UP*1.75
const BOARDS := ["986448","a97650","8a5c42","996946"]
const IRON := "3d5656"

static func by_seat(eye: Vector3) -> bool:
	var d := eye-CENTER
	return absf(d.y-1.56)<.3 and absf(d.dot(ALONG))<1.12 and d.dot(FACE)>.18 and d.dot(FACE)<1.39

static func blocked(p: Vector2) -> bool:
	var offset := Vector3(p.x,0,p.y)-CENTER
	return absf(offset.dot(ALONG))<.925 and absf(offset.dot(FACE))<.446

func build() -> void:
	transform = Transform3D(Basis(ALONG,Vector3.UP,FACE),CENTER)
	for i in range(4):
		piece(Vector3(0,.425,i*.113-.17),Vector3(1.34,.045,.099),BOARDS[i])
	for i in range(3):
		piece(Vector3(0,.56+i*.122,-.209-i*.017),Vector3(1.34,.108,.034),BOARDS[i],Basis(Vector3.RIGHT,-.14))
	for x: float in [-.49,.49]:
		piece(Vector3(x,.37,0),Vector3(.052,.06,.48),IRON)
		span(Vector3(x,.37,-.17),Vector3(x,.862,-.24),.044,.042,IRON)
		for z: float in [-.166,.166]:
			piece(Vector3(x,.18,z),Vector3(.051,.36,.051),IRON)
			piece(Vector3(x,.02,z),Vector3(.105,.046,.099),"666760")
			piece(Vector3(x,.448,z),Vector3(.014,.004,.014),"706154")
	finish_parts()
