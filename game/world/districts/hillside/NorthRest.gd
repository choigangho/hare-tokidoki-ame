extends "res://world/buildings/Shop.gd"
## 북서쪽 산길 끝. 마루 앞의 두 기둥 사이로 건너편 능선과 골짜기가 보인다.
const BASE := Vector3(-12.12,63.46,-288.57)
const CENTER := BASE+Vector3.LEFT*.32
const REST := CENTER+Vector3(-.08,1.31,0)
const VIEW := REST+Vector3(-35.,-3.1,-3.8)
const POST := "735039"
const DARK := "4b3d32"
const STEEL := "455554"
const BOARDS := ["99765a","a38261","937359","b18a64"]

var stone_paving: Material

static func by_seat(eye: Vector3) -> bool:
	var d := eye-CENTER
	return absf(d.y-1.56)<.26 and absf(d.z)<1.13 and absf(d.x)<1.36

static func blocked(at: Vector2) -> bool:
	var x := at.x-BASE.x
	var z := at.y-BASE.z
	if absf(x-(CENTER.x-BASE.x))<.54 and absf(z)<1.04:
		return true
	if absf(absf(x)-1.55)<.34 and absf(absf(z)-1.61)<.34:
		return true
	if x< -2.27 or (x<2.96 and absf(z)>1.74):
		return true
	return x>2.31 and x<3.02 and absf(z)>.68

func part_material(tint: String) -> Material:
	if tint=="flags":
		return stone_paving
	if timber and (tint in BOARDS or tint==POST or tint==DARK):
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D,stone: Material,paving: Material,bounds: Array,rails: Array) -> void:
	timber = wood
	stone_paving = paving
	position = BASE
	var w := float(bounds[2])-float(bounds[0])
	var d := float(bounds[3])-float(bounds[1])
	var foundation := MeshInstance3D.new()
	var wall := BoxMesh.new()
	wall.size = Vector3(w-.16,5.27,d-.15)
	wall.material = stone
	foundation.mesh = wall
	foundation.position.y = -2.91
	add_child(foundation)
	piece(Vector3(0,-.179,0),Vector3(w-.042,.24,d-.04),DARK)
	for j in 32:
		piece(Vector3((j-15.5)*w/32.,-.038,0),Vector3(w/32.-.005,.076,d),BOARDS[(j*17+j/5)%4])
	var entry := Vector3((bounds[5]+bounds[7])*.5-BASE.x,-.315,-(bounds[6]+bounds[8])*.5-BASE.z)
	var step := float(bounds[8]-bounds[6])*.25
	piece(entry-Vector3.UP*.042,Vector3(bounds[7]-bounds[5],.63,bounds[8]-bounds[6]),DARK)
	for j in 4:
		piece(entry+Vector3(0,.276,(j-1.5)*step),Vector3(bounds[7]-bounds[5],.078,step-.008),"flags")
	for s: float in [-1.,1.]:
		guard(Vector3(-2.53,0,s*1.98),Vector3(2.53,0,s*1.98),4)
		guard(Vector3(2.53,0,s*1.98),Vector3(2.53,0,s*.93),1)
		var post: Array = rails[0][-1] if s>0. else rails[1][0]
		var end := Vector3(post[0],post[2],-post[1])-BASE
		guard(Vector3(2.53,0,s*.93),end,1)
	guard(Vector3(-2.53,0,-1.98),Vector3(-2.53,0,1.98),3)
	for s: float in [-1.,1.]:
		for t: float in [-1.,1.]:
			var foot := Vector3(s*1.55,0,t*1.61)
			piece(foot+Vector3.UP*.091,Vector3(.233,.182,.233),"918979")
			piece(foot+Vector3.UP*1.29,Vector3(.155,2.29,.155),POST)
			piece(foot+Vector3.UP*.225,Vector3(.169,.115,.169),STEEL)
			for axis: Vector3 in [Vector3.LEFT*s,Vector3.FORWARD*t]:
				span(foot+Vector3.UP*1.91,foot+axis*.446+Vector3.UP*2.35,.095,.096,POST)
		piece(Vector3(0,2.38,s*1.61),Vector3(3.74,.174,.158),DARK)
		piece(Vector3(s*1.55,2.52,0),Vector3(.154,.161,4.02),POST)
	# 양쪽에서 비를 흘리는 낮은 박공지붕. 서까래 끝과 금속 이음은 같은 경사를 쓴다.
	var ridge := Vector3(0,3.22,0)
	for s: float in [-1.,1.]:
		var edge := Vector3(s*2.08,2.57,0)
		span(ridge,edge,4.45,.094,"45595b")
		piece(edge,Vector3(.093,.164,4.48),DARK)
		for i in 15:
			var off := Vector3.BACK*(i-7)*.311
			span(ridge+off+Vector3.UP*.056,edge+off+Vector3.UP*.056,.033,.032,"617071")
			span(ridge+off-Vector3.UP*.098,edge+off-Vector3.UP*.098,.072,.11,POST)
	piece(ridge+Vector3.UP*.067,Vector3(.177,.111,4.56),STEEL)
	piece(ridge-Vector3.UP*.18,Vector3(.151,.178,4.3),POST)
	for s: float in [-1.,1.]:
		piece(Vector3(0,2.76,s*1.61),Vector3(.126,.64,.126),POST)
	for i in 4:
		piece(CENTER-BASE+Vector3((i-1.5)*.113,.424,0),Vector3(.105,.057,1.59),BOARDS[i])
	for s: float in [-1.,1.]:
		var leg := CENTER-BASE+Vector3.BACK*.574*s
		piece(leg+Vector3.UP*.21,Vector3(.344,.372,.093),POST)
		piece(leg+Vector3.UP*.034,Vector3(.407,.068,.123),STEEL)
		piece(leg+Vector3.UP*.36,Vector3(.469,.077,.086),DARK)
	piece(CENTER-BASE+Vector3.UP*.22,Vector3(.07,.105,1.36),DARK)
	var chime := preload("res://world/districts/hillside/ReedHouse.gd").new()
	add_child(chime)
	chime.rotation.y = .91
	chime.position = Vector3(-2.08,2.028,-1.29)-chime.basis*chime.KNOT
	piece(Vector3(-2.08,2.431,-1.29),Vector3(.006,.2,.006),DARK)
	chime.bell()
	chime.finish_parts()
	chime.finish_tubes(chime.tubes)
	finish_parts()

func guard(a: Vector3,b: Vector3,count: int) -> void:
	for i in count:
		if i==0 and a.x<0 and b.x<0:
			continue
		var p := a.lerp(b,float(i)/count)
		piece(p+Vector3.UP*.44,Vector3(.073,.88,.073),POST)
		piece(p+Vector3.UP*.067,Vector3(.084,.134,.084),STEEL)
	span(a+Vector3.UP*.88,b+Vector3.UP*.88,.092,.065,POST)
	for j in 3:
		var up := Vector3.UP*(.21+j*.214)
		span(a+up,b+up,.017,.017,STEEL)
