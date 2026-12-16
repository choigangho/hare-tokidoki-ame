extends "res://world/buildings/Border.gd"
## 切り花. 통 안쪽의 줄기에서 잎과 꽃이 갈라진다. 한 진열창을 한 번에 그린다.
const GREEN := Color("456348")
const LIME := Color("8b9e5a")

func bunch(base: Vector3,h: float,tint: Color,count: int) -> void:
	for i in count:
		var angle := i*2.4+rng.randf_range(-.23,.23)
		var out := Vector3.RIGHT.rotated(Vector3.UP,angle)
		var radius := sqrt(float(i)/count)
		var top := base+out*radius*.183+Vector3.UP*(h-.125*radius+rng.randf_range(-.06,.06))
		var root := base+out*.054
		var mid := root.lerp(top,.6)-out*.033
		var side := out.cross(Vector3.UP)
		for width: Vector3 in [side*.004,out*.004]:
			face(root-width,root+width,mid+width,GREEN,LIME)
			face(root-width,mid+width,mid-width,GREEN,LIME)
			face(mid-width,mid+width,top+width,GREEN,LIME)
			face(mid-width,top+width,top-width,GREEN,LIME)
		leaf(root.lerp(mid,.47),out,.139,.121,.027,GREEN.lerp(LIME,rng.randf()))
		leaf(mid,side,.081,.064,.019,LIME)
		var normal := (out*.75+Vector3(.0,.82,.58)).normalized()
		var axis := normal.cross(Vector3.UP).normalized()
		var hue := tint.lerp(Color("fff0d6"),rng.randf()*.31)
		var size_m := rng.randf_range(.043,.069)
		for j in 10:
			var dir := axis.rotated(normal,j*TAU/10.)
			var wing := normal.cross(dir)*size_m*.224
			var center := top+dir*size_m*.155
			var outer := top+dir*size_m+normal*rng.randf_range(.004,.024)
			face(center-wing*.29,outer-wing,outer+wing,hue.darkened(.32),hue)
			face(center-wing*.29,center+wing*.29,outer+wing,hue.darkened(.32),hue)
			face(top+normal*.011,center,center+wing*.75,Color("995625"),Color("f4ba4c"))
