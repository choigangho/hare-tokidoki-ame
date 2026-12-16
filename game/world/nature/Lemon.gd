class_name HareLemon extends "res://world/buildings/Border.gd"
## 햇빛을 향해 가지가 벌어진 낮은 과수. 여름이라 아직 껍질에 녹색이 많다.

func branch(a: Vector3,b: Vector3,r: float) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.FORWARD).normalized()*r
	for i in range(5):
		var p := side.rotated(axis,TAU*i/5)
		var q := side.rotated(axis,TAU*(i+1)/5)
		face(a+p,a+q,b+p*.52,Color("493423"),Color("604a36"))
		face(a+q,b+p*.52,b+q*.52,Color("503e29"),Color("72543b"))

func fruit(at: Vector3) -> void:
	var hue := Color("85a533").lerp(Color("eed652"),rng.randf())
	for i in range(6):
		var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6)*.038
		var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/6)*.038
		var mid := at-Vector3.UP*.048
		face(at,mid+a,mid+b,hue.lightened(.1),hue)
		face(mid-Vector3.UP*.056,mid+a,mid+b,hue.darkened(.55),hue)

func tree(distant: bool) -> ArrayMesh:
	rng.seed = 6403
	var fork := Vector3(.08,.53,.035)
	branch(Vector3.DOWN*.23,fork,.083)
	for i in range(6):
		var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var knee := fork+out*.33+Vector3.UP*rng.randf_range(.18,.57)
		branch(fork,knee,.042)
		for j in range(4):
			var dir := out.rotated(Vector3.UP,(j-1.5)*.48)
			var crown := knee+dir*(.47-.125*j)+Vector3.UP*(.16+j*.154)
			branch(knee,crown,.019)
			var tint := Color("34582a").lerp(Color("83a442"),rng.randf_range(.08,.68))
			for k in range(6 if distant else 23):
				var axis := Vector3.RIGHT.rotated(Vector3.UP,k*2.39996+i)
				var depth := rng.randf()
				var tip := crown+axis*depth*.23+Vector3.UP*(1.-depth)*.205
				if not distant and k%3==0:
					branch(crown,tip,.007)
					if k==0 or k==15:
						fruit(tip)
				leaf(tip,axis,.09-depth*.18,.24 if distant else .168,.108 if distant else .052,tint)
				if not distant:
					leaf(crown,axis,.14-depth*.19,.237,.073,tint.darkened(.21))
	return mesh_from_faces(.53,0. if distant else .037,1.45)
