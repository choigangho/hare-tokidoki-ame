extends RefCounted
## 돌담 틈의 덩굴과 좁은 비탈 화단. 줄기, 잎맥, 꽃받침을 한 메시로 묶는다.
var mesh := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func facet(a: Vector3,b: Vector3,c: Vector3,n: Vector3,tone: Color,tip: Color) -> void:
	mesh.set_normal(n.normalized())
	mesh.set_color(tone)
	mesh.add_vertex(a)
	mesh.set_color(tip)
	mesh.add_vertex(b)
	mesh.add_vertex(c)

func stem(a: Vector3,b: Vector3,r: float) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.BACK).normalized()*r
	var green := Color("344826").srgb_to_linear()
	for i in 3:
		var arm := side.rotated(axis,TAU*i/3.)
		var next := arm.rotated(axis,TAU/3.)
		facet(a+arm,b+arm,b+next,arm+next,green,green)
		facet(a+arm,b+next,a+next,arm+next,green,green)

func leaf(a: Vector3,dir: Vector3,length: float,normal: Vector3) -> void:
	var wide := dir.cross(normal).normalized()
	var light := Color("265038").lerp(Color("8ea53e"),rng.randf()).srgb_to_linear()
	var mid := a+length*(dir*.45+normal*.14)
	var tip := a+length*(dir-normal*.22)
	for sign_x: float in [-1.,1.]:
		var side := wide*sign_x
		var corner := mid+length*(side*.315-normal*.052)
		var end := tip.lerp(corner,.49)+side*.047*length
		var n := (normal+side*.38).normalized()
		facet(a,mid,corner,n,light*.27,light*.72)
		facet(mid,end,corner,n,light*.56,light)
		facet(mid,tip,end,n+dir*.38,light*.63,light*1.22)
		facet(mid+normal*.001,a,mid+side*.003,n,light*1.8,light*.5)

func bloom(center: Vector3,r: float) -> void:
	var base := Color("476ad9").lerp(Color("c598eb"),rng.randf()).srgb_to_linear()
	for i in 46:
		var height := 1.-1.4*(i+.5)/46.
		var up := Vector3(sqrt(1.-height*height),height,0).rotated(Vector3.UP,2.4*i)
		var bud := center+up*r*rng.randf_range(.87,1.05)
		var side := up.cross(Vector3.UP).normalized()
		var petal := base.lerp(Color(.77,.89,1.),rng.randf_range(0.,.36))*(.64+.39*height)
		for j in 4:
			var axis := side.rotated(up,PI*.5*j+i)
			var tip := bud+(axis+up*.31)*r*.296
			var wing := up.cross(axis)*r*.124
			var mid := bud.lerp(tip,.68)
			facet(bud,mid-wing,tip,up-axis*.32,petal*.42,petal)
			facet(bud,tip,mid+wing,up+axis*.18,petal*.48,petal*1.18)

func build(parent: Node3D) -> void:
	rng.seed = 288
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 21:
		var t := .13+float(j)*.128
		var root := Vector3(-.973,.16+.6*t,-t)
		var top := root+Vector3(rng.randf_range(-.15,.14),rng.randf_range(.29,.59),rng.randf_range(-.11,.11))
		stem(root,top,.005)
		for k in 10:
			var dir := Vector3(1.,rng.randf_range(-.12,.48),0.).rotated(Vector3.UP,j*1.3+k*2.38)
			leaf(root.lerp(top,.15+k*.078),dir,rng.randf_range(.13,.235),Vector3.UP)
		if j%3!=1:
			bloom(top,rng.randf_range(.078,.119))
	# 가지가 내려오며 돌의 틈을 비스듬히 따른다.
	for origin: float in [-2.45,-1.53,-.45,.17]:
		for j in 4:
			var p := Vector3(.756,2.754,origin+j*.056)
			var steps := rng.randi_range(6,24)
			for i in steps:
				var q := p+Vector3(0.,-.054,.034*sin(.72*i+origin*4.+j))
				stem(p,q,.0023)
				var d := Vector3(-.23,-.52,1. if i%2 else -1.)
				leaf(q,d,rng.randf_range(.042,.094),Vector3.LEFT)
				p = q
	var node := MeshInstance3D.new()
	node.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ForkLeaves.gdshader")
	node.material_override = mat
	node.visibility_range_end = 22.
	parent.add_child(node)
