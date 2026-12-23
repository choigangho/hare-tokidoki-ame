class_name HareBamboo extends "res://world/buildings/Border.gd"
## 담 너머로 휘는 왕대 한 무더기. 줄기마다 마디가 있고 위쪽 가지에서 가는 잎이 아래로 늘어진다.

func branch(a: Vector3,b: Vector3,r: float,s: float,low: Color,high: Color,sides := 6) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.FORWARD).normalized()
	for i in sides:
		var p := side.rotated(axis,TAU*i/sides)
		var q := side.rotated(axis,TAU*(i+1)/sides)
		wall_face(a+p*r,a+q*r,b+p*s,(p+q)*.5,low,high)
		wall_face(a+q*r,b+q*s,b+p*s,(p+q)*.5,low,high)

# 줄기는 위를 보는 법선으로 바꾸지 않아야 둥글게 보인다.
func wall_face(a: Vector3,b: Vector3,c: Vector3,out: Vector3,low: Color,high: Color) -> void:
	vertices.append_array(PackedVector3Array([a,b,c] if (b-a).cross(c-a).dot(out)<0. else [a,c,b]))
	colors.append_array(PackedColorArray([low,high,high]))
	normals.append_array(PackedVector3Array([out,out,out]))

# 가는 잎 한 장. 두 조각이 가운데 줄에서 접힌다.
func blade(root: Vector3,way: Vector3,long: float,width: float,tint: Color) -> void:
	var side := way.cross(Vector3.UP).normalized()*width
	var mid := root+way*long*.42
	var tip := root+way*long-Vector3.UP*long*.16
	face(root,mid+side,tip,tint.darkened(.42),tint)
	face(root,tip,mid-side,tint.darkened(.34),tint.darkened(.08))

func grove(distant: bool) -> ArrayMesh:
	rng.seed = 1712
	for c in 5:
		var foot := Vector3(rng.randf_range(-.75,.75),-.5,rng.randf_range(-.75,.75))
		var high := rng.randf_range(6.6,9.4)
		var bend := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.7,1.9)
		var spot := func(t: float) -> Vector3: return foot+Vector3.UP*(high+.5)*(t-.10*t*t*t*t)+bend*pow(t,2.6)
		var green := Color("7c9150").lerp(Color("a7a45c"),rng.randf())
		var joints := 9 if distant else 21
		for i in joints:
			var t := float(i)/joints
			var u := float(i+1)/joints
			branch(spot.call(t),spot.call(u),lerpf(.040,.006,t),lerpf(.040,.006,u),green.darkened(.30),green)
		var sprays := 26 if distant else 46
		for i in sprays:
			var t := lerpf(.24,.995,pow((i+.5)/sprays,.72))
			var root: Vector3 = spot.call(t)
			var out := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996+c)
			var reach := lerpf(1.35,.34,t)*rng.randf_range(.65,1.2)
			var knee := root+out*reach*.55+Vector3.UP*reach*.36
			var tip := root+out*reach+Vector3.UP*reach*.14
			if not distant:
				branch(root,knee,.007,.004,green.darkened(.25),green,3)
				branch(knee,tip,.004,.002,green.darkened(.25),green,3)
			var tint := Color("4c7a29").lerp(Color("93b545"),rng.randf_range(.05,.95))
			var count := 9 if distant else 18
			for k in count:
				var s := rng.randf_range(.18,1.06)
				var at := root.lerp(knee,s*2.) if s<.5 else knee.lerp(tip,s*2.-1.)
				at += Vector3(rng.randf_range(-.13,.13),rng.randf_range(-.15,.07),rng.randf_range(-.13,.13))
				var way := (out*rng.randf_range(.1,.9)+Vector3(rng.randf_range(-.8,.8),rng.randf_range(-.85,-.05),rng.randf_range(-.8,.8))).normalized()
				blade(at,way,rng.randf_range(.17,.29)*(1.75 if distant else 1.),.030 if distant else .0135,tint.lerp(Color("bcc45c"),rng.randf()*.3))
	return mesh_from_faces(.62,0. if distant else .05,9.)
