extends Node3D
## Jointed silhouettes. Local front is +Z, with the feet fixed to the landing.
const HAIR := "292634"
const SKIN := "e8b392"
const CLOTH := "ce5136"
const INK := "273547"
var maker: Node
var torso: Node3D
var head: Node3D
var sleeve: Node3D
var forearm: Node3D
var scarf: Node3D
var hem: Node3D
var umbrella: Node3D
var kitten: Node3D
var tail: Array[Node3D] = []


func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func oval(parent: Node3D,at: Vector3,size: Vector3,color: String) -> Node3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 12
	shape.rings = 7
	var node: Node3D = maker.part(parent,shape,at,color)
	node.scale = size
	return node

func taper(parent: Node3D,at: Vector3,top: float,bottom: float,h: float,color: String,thin := 1.) -> Node3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 16
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = h
	var node: Node3D = maker.part(parent,shape,at,color)
	node.scale.z = thin
	return node

func build(scene: Node) -> void:
	maker = scene
	var woman := joint(self,Vector3(-3.94,1.625,-2.14))
	woman.rotation.y = .88
	for side: float in [-1.,1.]:
		var ankle := joint(woman,Vector3(.082*side,0,side*.044))
		ankle.rotation.y = side*.19
		oval(ankle,Vector3(0,.055,.045),Vector3(.113,.109,.236),HAIR)
		taper(ankle,Vector3(0,.27,0),.057,.035,.41,INK)
		taper(ankle,Vector3(0,.117,0),.043,.043,.07,"faf0d4")
	torso = joint(woman,Vector3(0,1,0))
	hem = joint(torso,Vector3(0,.045,0))
	taper(hem,Vector3(0,-.348,0),.123,.269,.694,INK,.74)
	taper(hem,Vector3(0,-.682,0),.267,.27,.022,"496375",.74)
	taper(torso,Vector3(0,.105,0),.169,.185,.35,CLOTH,.73)
	oval(torso,Vector3(0,.272,0),Vector3(.396,.18,.24),CLOTH)
	taper(torso,Vector3(0,.367,0),.055,.064,.154,SKIN)
	head = joint(torso,Vector3(0,.395,0))
	oval(head,Vector3(0,.093,.014),Vector3(.207,.26,.204),SKIN)
	oval(head,Vector3(0,.126,-.038),Vector3(.245,.277,.228),HAIR)
	oval(head,Vector3(.003,.194,.018),Vector3(.243,.15,.231),HAIR).rotation.z = -.18
	oval(head,Vector3(0,.167,-.135),Vector3(.138,.144,.136),HAIR)
	for side: float in [-1.,1.]:
		oval(head,Vector3(.094*side,.103,.029),Vector3(.044,.184,.111),HAIR)
	taper(torso,Vector3(0,.349,0),.112,.15,.084,"ffe1a7",.92)
	scarf = joint(torso,Vector3(-.093,.356,-.06))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(.079,.016,.44)
	maker.part(scarf,cloth,Vector3(0,0,-.21),"efb94e")
	sleeve = joint(torso,Vector3(-.167,.275,0))
	taper(sleeve,Vector3(0,-.14,0),.065,.052,.283,CLOTH)
	forearm = joint(sleeve,Vector3(0,-.27,0))
	taper(forearm,Vector3(0,-.113,0),.051,.058,.228,CLOTH)
	oval(forearm,Vector3(0,-.26,0),Vector3(.077,.129,.075),SKIN)
	var arm := joint(torso,Vector3(.176,.272,0))
	taper(arm,Vector3(0,-.145,0),.066,.054,.289,CLOTH).rotation.x = -.12
	var wrist := joint(arm,Vector3(0,-.28,.03))
	taper(wrist,Vector3(0,0,.104),.058,.049,.218,CLOTH).rotation.x = PI*.5
	oval(wrist,Vector3(0,0,.23),Vector3(.074,.088,.099),SKIN)
	umbrella = joint(wrist,Vector3(0,0,.23))
	umbrella.rotation.z = .085
	taper(umbrella,Vector3(0,.365,0),.009,.009,1.29,HAIR)
	var canopy := joint(umbrella,Vector3(-.03,.898,-.04))
	taper(canopy,Vector3.ZERO,.16,.58,.147,"e29335")
	taper(canopy,Vector3(0,.088,0),.018,.165,.035,"ffc464")
	taper(canopy,Vector3(0,-.085,0),.58,.594,.024,"c8602d")
	# A seated cat in the raised bed, facing the stairs.
	var cat := joint(self,Vector3(-2.11,.93,-.81))
	cat.rotation.y = -.03
	oval(cat,Vector3(0,.16,0),Vector3(.21,.338,.234),HAIR)
	for x: float in [-.046,.046]:
		oval(cat,Vector3(x,.092,.088),Vector3(.064,.19,.061),HAIR)
		oval(cat,Vector3(x,.027,.112),Vector3(.064,.054,.076),PLAIN)
	kitten = joint(cat,Vector3(0,.324,.043))
	oval(kitten,Vector3.ZERO,Vector3(.217,.174,.173),HAIR)
	for x: float in [-.071,.071]:
		taper(kitten,Vector3(x,.086,0),0.,.045,.109,HAIR,.72).rotation.z = -x*3.
	var base := joint(cat,Vector3(0,.073,-.065))
	for i in 10:
		base = joint(base,Vector3(0,0,-.034))
		oval(base,Vector3.ZERO,Vector3(.039,.039,.068),HAIR if i<8 else PLAIN)
		tail.append(base)

const PLAIN := "f6dfb6"

func animate(t: float,wind: float,raining: bool) -> void:
	var breath := sin(t*1.96)
	var sway := sin(.74*t)
	var gesture := smoothstep(.32,.94,sin(.72*t-.3))
	torso.rotation.z = .042*sway
	torso.position = Vector3(.034*sway,1.+.004*breath,0)
	head.rotation = Vector3(.13+.12*sin(t*.94)+.1*gesture,.52*sin(.77*t)-.13,.035*breath)
	sleeve.rotation = Vector3(-.11-.64*gesture,0,-.12-.12*gesture)
	forearm.rotation = Vector3(-.22-1.88*gesture,0,.48*gesture)
	scarf.rotation = Vector3(-.69+.18*sin(t*3.2)*wind,.79+.17*sin(t*2.2)*wind,0)
	hem.rotation = Vector3(.032*sin(t*2.)*wind,0,.039*sin(t*2.45)*wind)
	umbrella.visible = raining
	kitten.rotation.y = .89*sin(t*.86)+.17*sin(3.*t)
	kitten.rotation.z = .14*cos(t*1.55)
	for i in tail.size():
		tail[i].rotation.y = .115+.14*sin(t*2.-.32*i)
		tail[i].rotation.x = .105+.115*cos(t*1.7-.32*i)
