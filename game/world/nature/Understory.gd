extends "res://world/buildings/Border.gd"
## 돌담 그늘의 고사리와 햇볕 드는 둔덕의 작은 흰 꽃.
func fern() -> ArrayMesh:
	rng.seed = 115
	for j in range(8):
		var front := Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)
		var width := front.cross(Vector3.UP)
		var reach := rng.randf_range(.19,.37)
		var rise := rng.randf_range(.25,.47)
		var prev := Vector3.ZERO
		var tint := Color("395734").lerp(Color("96b544"),rng.randf()*.78)
		for i in range(1,9):
			var t := i/8.
			var root := front*reach*t*t+Vector3.UP*rise*(2.53*t-1.62*t*t)
			var edge := width*.004
			face(prev-edge,prev+edge,root,tint.darkened(.32),tint)
			if i>=2:
				for side: float in [-1.,1.]:
					var axis := (front*side*.09+front*.38+side*width).normalized()
					var tip := root+axis*(.041+.058*sin(t*PI))+Vector3.UP*(.025-.03*t)
					var mid := root.lerp(tip,.46)
					var crosswise := (root-prev).normalized()*(.009+.013*sin(t*PI))
					face(root,mid-crosswise,tip,tint.darkened(.44),tint)
					face(root,mid+crosswise,tip,tint.darkened(.29),tint)
			prev = root
	return mesh_from_faces(.072,.029,.26)

func meadow() -> ArrayMesh:
	rng.seed = 982
	for j in range(23):
		var unit := Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)
		var tint := Color("48642c").lerp(Color("a2a955"),rng.randf()*.79)
		leaf(unit*.061,unit,rng.randf_range(.15,.32),rng.randf_range(.066,.224),.021,tint)
	for j in range(6):
		var off := Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)*rng.randf_range(.05,.19)
		var top := off+Vector3.UP*rng.randf_range(.245,.435)
		var side := off.normalized().cross(Vector3.UP)*.003
		face(-side,side,top,Color("304424"),Color("819844"))
		var axis := (Vector3.UP+off*3.).normalized()
		for k in range(7):
			var radial := axis.cross(Vector3.FORWARD).normalized().rotated(axis,TAU*k/7.)
			var edge := radial.cross(axis)*.0078
			var tip := top+radial*.024+axis*rng.randf_range(.002,.009)
			face(top,tip-edge,tip+edge,Color("dba840"),Color("fff6e2"))
	return mesh_from_faces(.07,.048,.29)

# 선로 울타리를 뚫고 자란 늦가을 잡초. 가는 줄기가 갈색으로 마르고 밑동에만 푸른 기가 남는다.
func dry_weed() -> ArrayMesh:
	rng.seed = 317
	for i in 26:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var tint := Color("5d6332").lerp(Color("8d7a49"),rng.randf())
		leaf(axis*rng.randf_range(.01,.07),axis,rng.randf_range(.16,.42),rng.randf_range(.04,.17),.008,tint)
	for i in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996+.7)
		var side := axis.cross(Vector3.UP)*.0028
		var root := axis*rng.randf_range(.01,.05)
		var top := root+axis*rng.randf_range(.03,.13)+Vector3.UP*rng.randf_range(.38,.58)
		var stalk := Color("6b5836").lerp(Color("947a52"),rng.randf())
		face(root-side,root+side,top+side*.5,stalk.darkened(.35),stalk)
		face(root-side,top+side*.5,top-side*.5,stalk.darkened(.35),stalk)
		# 줄기 위쪽에 성글게 붙은 마른 잔가지
		for k in 5:
			var from := root.lerp(top,.52+k*.11)
			var out := Vector3.RIGHT.rotated(Vector3.UP,k*2.1+i)
			var tip := from+out*rng.randf_range(.03,.06)+Vector3.UP*rng.randf_range(.025,.06)
			var wide := out.cross(Vector3.UP)*.006
			face(from,tip-wide,tip+wide,stalk.darkened(.2),stalk.lightened(.08))
	return mesh_from_faces(.07,.045,.45)

# 선로 둑의 강아지풀. 이삭은 줄기 쪽에서 휘어지고 끝으로 갈수록 가늘어진다.
func foxtail() -> ArrayMesh:
	rng.seed = 486
	for i in 16:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var tint := Color("57712d").lerp(Color("b6ad52"),rng.randf()*.57)
		leaf(axis*.044,axis,rng.randf_range(.19,.36),rng.randf_range(.091,.246),.014,tint)
	for i in 5:
		var reach := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var side := reach.cross(Vector3.UP)
		var root := reach*.038
		var shoulder := root+Vector3.UP*rng.randf_range(.18,.32)
		var neck := shoulder+reach*rng.randf_range(.061,.161)+Vector3.UP*.163
		var tint := Color("afae49").lerp(Color("e3c480"),rng.randf())
		for a: Vector3 in [shoulder,neck]:
			var w := side*.0023
			face(root-w,root+w,a+w,Color("5c7033"),Color("a6ab55"))
			face(root-w,a+w,a-w,Color("5c7033"),Color("a6ab55"))
			root = a
		var prev := neck
		var width := .003
		for j in range(1,5):
			var t := j*.25
			var end := neck+reach*.086*t+Vector3.UP*(.068*t-.054*t*t)
			var r := .001+.009*sin(t*PI)
			for across: Vector3 in [side,Vector3.UP]:
				face(prev-across*width,prev+across*width,end+across*r,tint.darkened(.23),tint)
				face(prev-across*width,end+across*r,end-across*r,tint.darkened(.23),tint)
			prev = end
			width = r
	return mesh_from_faces(.04,.068,.51)
