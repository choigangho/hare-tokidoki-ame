extends "res://world/nature/Glory.gd"
## 목욕탕 동쪽 석축 위 작은 밭. +Z는 아랫길, +X는 내리막 방향.
const ORIGIN := Vector3(200.14,19.365,-121.716)
const ALONG := Vector3(.8780895,0,-.4784964)
const OUT := Vector3(.4784964,0,.8780895)
const PAINT := "52665d"
const BAYS := 5
const SPAN := 1.68

func blocked(at: Vector2,height: float) -> bool:
	if SchoolParking.BAY_RECT.has_point(at) and SchoolParking.car_at(at,height):return true
	if height<18.83 or at.x<199. or at.x>209. or at.y< -127. or at.y> -121.:
		return false
	var delta := Vector3(at.x,height,at.y)-ORIGIN
	var x := delta.dot(ALONG)
	var z := delta.dot(OUT)
	return x>-.25 and x<BAYS*SPAN+.25 and z>-.46 and z<.18

func trellis() -> void:
	position = ORIGIN
	basis = Basis(ALONG,Vector3.UP,OUT)
	leaves.rng.seed = 201124
	for j in range(BAYS+1):
		var x := j*SPAN
		piece(Vector3(x,.458,-.125),Vector3(.053,1.13,.053),PAINT)
		piece(Vector3(x,1.024,-.125),Vector3(.064,.025,.064),"839086")
		piece(Vector3(x,.034,-.125),Vector3(.118,.068,.121),"87867b")
		if j==BAYS:
			break
		for y: float in [.128,.973]:
			piece(Vector3(x+SPAN*.5,y,-.125),Vector3(SPAN,.042,.046),PAINT)
		for k in range(1,13):
			piece(Vector3(x+k*SPAN/13.,.55,-.122),Vector3(.012,.849,.012),PAINT)
		for k in range(1,5):
			piece(Vector3(x+SPAN*.5,.128+k*.169,-.13),Vector3(SPAN,.01,.012),PAINT)
		if j==2:
			continue
		for k in range(7):
			var root := Vector3(x+.15+.22*k,-.087,-.249)
			var h := .39+.78*(.5+.5*sin(x*2.+k*.53))
			climb(root,h,-.19,j*7+k)
	roadside()
	finish_vines()
	finish_parts()
	for child in get_children():
		if child is MultiMeshInstance3D:
			child.visibility_range_end = 78.

# 전봇대에서 시작해 높이가 갈라지는 도로의 능선을 따라 끝을 돌린다.
const SchoolParking := preload("res://world/districts/west/SchoolParking.gd")
var fork_edge: Array[Vector3] = [
	Vector3(216.14,14.84,-128.14),
	SchoolParking.bay_at(7.75,1.4),SchoolParking.bay_at(7.75,2.53),
	SchoolParking.bay_at(6.25,2.53),SchoolParking.bay_at(4.75,2.53),
	SchoolParking.bay_at(3.25,2.53),SchoolParking.bay_at(3.25,1.4),
	Vector3(220.31,13.99,-131.34),Vector3(220.84,13.90,-131.50),
	Vector3(221.24,13.85,-131.45),Vector3(221.82,13.41,-132.04)]
const FINISH := "c7c5b4"

# 연석과 두 가로대가 꺾이는 지점의 양쪽 모서리를 공유한다.
func ribbon(level: float,half: float,depth: float,tint: String) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	if depth>.2:
		mesh.set_smooth_group(-1)
	var previous := PackedVector3Array()
	for i in range(fork_edge.size()):
		var point := to_local(fork_edge[i])
		var before := point-to_local(fork_edge[maxi(0,i-1)])
		var after := to_local(fork_edge[mini(i+1,fork_edge.size()-1)])-point
		var a := before.cross(Vector3.UP).normalized()
		var b := after.cross(Vector3.UP).normalized()
		var side := (a+b)*(half/(1.+a.dot(b)))
		var top := point+Vector3.UP*level
		if level>.2 and i==fork_edge.size()-1:
			top.y += .26
		var drop := Vector3.UP*depth
		var corners := PackedVector3Array([top-side-drop,top-side,top+side,top+side-drop])
		if i==0 or i==fork_edge.size()-1:
			for j: int in [0,1,2,0,2,3]:
				mesh.add_vertex(corners[j if i==0 else 3-j])
		if i>0:
			for j in range(4):
				var k := (j+1)%4
				for vertex: Vector3 in [previous[j],corners[j],corners[k],previous[j],corners[k],previous[k]]:
					mesh.add_vertex(vertex)
		previous = corners
	mesh.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit()
	node.material_override = part_material(tint)
	node.visibility_range_end = 78.
	add_child(node)

func roadside() -> void:
	ribbon(.087,.097,.47,"908b7b")
	for h: float in [.418,.834]:
		ribbon(h,.026,.058,FINISH)
	for i: int in [0,2,3,4,5,6,8,10]:
		var point := to_local(fork_edge[i])
		var top := 1.11 if i==fork_edge.size()-1 else .85
		piece(point+Vector3.UP*top*.5,Vector3(.074,top,.074),FINISH)
		piece(point+Vector3.UP*.121,Vector3(.108,.069,.108),"81847c")
		piece(point+Vector3.UP*top,Vector3(.084,.032,.084),"87928c")
		if i==0 or i==fork_edge.size()-1:
			var cap := point+Vector3.UP*(top+.06)
			piece(cap,Vector3(.113,.112,.086),FINISH)
			piece(cap,Vector3(.12,.087,.072),"db8b37")
