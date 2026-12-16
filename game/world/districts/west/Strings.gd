extends "res://world/buildings/Structure.gd"
## 악기점 유리 안쪽. 기타 옆판과 앞뒤 울림판은 같은 곡선으로 자른다.
const RIB := "603729"
const EDGE := "ebce91"
const DARK := "322523"
const WIRE := "d1b990"
const PROFILE := [Vector2(0,0),Vector2(.128,.028),Vector2(.189,.102),Vector2(.184,.189),
	Vector2(.122,.284),Vector2(.14,.36),Vector2(.134,.421),Vector2(.078,.472),Vector2(0,.487)]
var discs := {}

func display() -> void:
	piece(Vector3(7.29,1.758,.211),Vector3(2.563,.094,.189),RIB)
	for i in 3:
		var root := Vector3(6.471+i*.812,.731,.45)
		var scale_factor := [1.06,.91,1.06][i] as float
		guitar(root,scale_factor,["c98943","ad5133","e0ad60"][i])
		var peg := root+Vector3.UP*.941*scale_factor
		piece(Vector3(root.x,1.73,.328),Vector3(.051,.081,.425),DARK)
		for side: float in [-1.,1.]:
			piece(Vector3(peg.x+side*.036,(peg.y+1.734)*.5,.406),Vector3(.014,1.754-peg.y,.014),DARK)
			piece(peg+Vector3(side*.036,0,.449-root.z),Vector3(.018,.02,.108),DARK)
		piece(Vector3(root.x,.425,.627),Vector3(.026,.105,.022),DARK)
		piece(Vector3(root.x,.39,.627),Vector3(.158,.024,.095),DARK)
		piece(Vector3(root.x,.522,.627),Vector3(.262,.099,.027),EDGE)
		piece(Vector3(root.x,.52,.642),Vector3(.162,.01,.008),DARK)
	finish_tubes(discs,32)
	finish_parts()

func guitar(root: Vector3,s: float,tint: String) -> void:
	var rim := PackedVector2Array()
	for j in PROFILE.size()-1:
		var a: Vector2 = PROFILE[maxi(0,j-1)]
		var d: Vector2 = PROFILE[mini(PROFILE.size()-1,j+2)]
		for k in 6:
			var b: Vector2 = PROFILE[j]
			var c: Vector2 = PROFILE[j+1]
			rim.append(b.cubic_interpolate(c,a,d,k/6.)*s)
	rim.append(PROFILE[-1]*s)
	for j in range(rim.size()-2,0,-1):
		rim.append(Vector2(-rim[j].x,rim[j].y))
	var plate := SurfaceTool.new()
	plate.begin(Mesh.PRIMITIVE_TRIANGLES)
	plate.set_material(part_material(tint))
	var faces := Geometry2D.triangulate_polygon(rim)
	for side: float in [-1.,1.]:
		faces.reverse()
		for i in faces:
			plate.set_normal(Vector3.BACK*side)
			plate.add_vertex(root+Vector3(rim[i].x,rim[i].y,.051*s*side))
	var body := MeshInstance3D.new()
	body.mesh = plate.commit()
	add_child(body)
	for j in rim.size():
		var p := root+Vector3(rim[j-1].x,rim[j-1].y,0)
		var q := root+Vector3(rim[j].x,rim[j].y,0)
		var v := q-p
		var axes := Basis(Vector3.BACK,atan2(v.y,v.x))
		piece((p+q)*.5,Vector3(v.length()+.002,.006,.102*s),RIB,axes)
		piece((p+q)*.5+Vector3.BACK*.052*s,Vector3(v.length()+.002,.006,.005),EDGE,axes)
	var hole := root+Vector3(0,.293,.054)*s
	tube(discs,hole,.062*s,.006,RIB,0.,PI*.5)
	tube(discs,hole+Vector3.BACK*.004,.055*s,.005,EDGE,0.,PI*.5)
	tube(discs,hole+Vector3.BACK*.008,.049*s,.005,"1b1511",0.,PI*.5)
	piece(root+Vector3(0,.154,.062)*s,Vector3(.157,.033,.019)*s,DARK)
	piece(root+Vector3(0,.626,.046)*s,Vector3(.052,.527,.046)*s,DARK)
	piece(root+Vector3(0,.944,.042)*s,Vector3(.078,.147,.044)*s,RIB)
	for i in 18:
		var y := .877-.667*(1.-pow(2.,-i/12.))
		piece(root+Vector3(0,y,.07)*s,Vector3(.056,.003,.004)*s,WIRE)
	for i in 6:
		piece(root+Vector3(.007*(i-2.5),.521,.075)*s,Vector3(.0016,.736,.002)*s,WIRE)
		piece(root+Vector3(.047*(-1 if i%2 else 1),.905+floori(i*.5)*.041,.044)*s,Vector3(.04,.02,.023)*s,EDGE)
