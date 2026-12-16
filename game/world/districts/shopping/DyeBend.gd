extends "res://world/nature/BankPlants.gd"
## 염색 공방 맞은편 집의 두 벽면. 돌담과 집 사이에 남은 폭만 쓴다.
func ledge(upper: bool) -> void:
	var along := (Vector3(6,0,-4.11) if upper else Vector3(7.38,0,-2.29)).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	position = Vector3(130.95,27.45,-100.54) if upper else Vector3(136.95,27.45,-104.65)
	leaves.rng.seed = 2351 if upper else 2352
	var herbs := HareBorder.new().build(false,false)
	var flowers := HareBorder.new().build(true,false)
	if upper:
		trough(1.83,.45,1.31,flowers)
		trough(3.03,.42,.93,herbs)
		trough(5.31,.44,1.5,herbs)
		spill(4.9,.75,-.01,9,.73)
		spill(5.83,.74,-.01,4,.34)
	else:
		trough(.85,.32,.95,flowers)
		trough(6.95,.31,.84,herbs)
		spill(.87,.69,-.19,8,1.15)
		spill(4.46,.39,.03,11,1.54)
		spill(5.22,.42,.04,3,.59)
	finish_bank()

func trough(x: float,z: float,width: float,plant: ArrayMesh) -> void:
	var center := Vector3(x,0,z)
	for side: float in [-1.,1.]:
		piece(center+Vector3(side*(width*.5-.078),.033,0),Vector3(.092,.078,.31),"514438")
		piece(center+Vector3(0,.156,side*.134),Vector3(width,.201,.028),"815139")
		piece(center+Vector3(side*(width*.5-.016),.156,0),Vector3(.032,.201,.24),"6b4633")
	piece(center+Vector3(0,.13,0),Vector3(width-.06,.152,.25),"46372c")
	var count := ceili(width/.33)
	for i in count:
		var bush := MeshInstance3D.new()
		bush.mesh = plant
		bush.position = center+Vector3(width*((i+.5)/count-.5),.197,0)
		bush.rotation.y = leaves.rng.randf()*TAU
		bush.scale = Vector3.ONE*leaves.rng.randf_range(.69,1.02)
		add_child(bush)

# 좁아지는 갓돌의 앞선에 맞춰 줄기마다 시작 깊이를 바꾼다.
func spill(x: float,z: float,slope: float,count: int,drop: float) -> void:
	for i in count:
		var t := (i+.5)/count
		var dx := (t-.5)*count*.097
		var root := Vector3(x+dx,.015,z+dx*slope+.012)
		var length_m := drop*(.38+.62*sin(PI*t))*leaves.rng.randf_range(.46,1.14)
		tendril(self,root,length_m,leaves.rng.randf()*TAU,true)
