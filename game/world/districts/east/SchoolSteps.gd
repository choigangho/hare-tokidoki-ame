extends "res://world/districts/east/BigSteps.gd"
## 학교 쪽 화강암 계단. N110·N107·N103 사진에서 읽었다.
## 닳은 긴 돌을 이어 놓은 스물두 단, 왼쪽의 갓돌, 오른쪽의 좁은 턱, 아래 양옆의 돌기둥이다.
## 단의 자리는 tools/world/school_front.py의 lips를 따른다. 왼쪽 시멘트 비탈은 GateHouse.gd에서 깐다.
const PILLARS := [Vector2(281.72,184.98),Vector2(276.85,183.08)]
const CURB := ["7d7a74","88857e","726f69","8f8b83"]

func build_steps_up(record: Dictionary,village: Node3D,height: Callable) -> void:
	level_of = height
	if record.is_empty():
		return
	var lips: Array = record.lips
	granite(lips,village,"SchoolGranite")
	var rng := RandomNumberGenerator.new()
	rng.seed = 107
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		# 갓돌은 세 단마다 하나씩 비탈을 따라 놓였다.
		var wide := .24 if side==0 else .20
		var i := 0
		while i<lips.size()-1:
			var j := mini(i+rng.randi_range(3,5),lips.size()-1)
			var a := foot_of(lips[i],side)
			var c := foot_of(lips[j],side)
			var out := (foot_of(lips[i],side)-foot_of(lips[i],1-side)).normalized()
			a += out*(wide*.5-.02)
			c += out*(wide*.5-.02)
			var turn := Basis.looking_at(c-a)
			Stones.block(st,Transform3D(turn,(a+c)*.5+Vector3.UP*(-.06+rng.randf_range(-.008,.008))),Vector3(wide,.36,a.distance_to(c)+.004),Color(CURB[rng.randi()%4]),rng,.016)
			i = j
	# 돌기둥 둘. 새긴 글은 지어내지 않고 비워 둔다.
	for k in 2:
		var p: Vector2 = PILLARS[k]
		var y := 18.84
		var axes := Basis(Vector3.UP,.355)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+1.55,-p.y)),Vector3(.35,3.12,.35),Color("8d8983"),rng,.016)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+3.13,-p.y)),Vector3(.27,.07,.27),Color("8a867f"),rng,.022)
		Stones.block(st,Transform3D(axes,Vector3(p.x,y+.03,-p.y)),Vector3(.66,.24,.66),Color("77736c"),rng,.026)
		feet.append(Vector3(p.x,y,-p.y))
	Stones.blocks_done(st,self,village,"SchoolCurbs",true)
