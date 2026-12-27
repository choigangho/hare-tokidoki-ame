class_name HareStoryBag extends RefCounted
## 주머니. 주운 것과 해 본 일을 장면이 바뀌어도 기억한다. 저장과 되돌리기는 Story.gd 가 한다.
##     HareStoryTell.of(self).found("notebook","수첩","…")   펴 보이고 주머니에 넣는다
##     HareStoryBag.has("notebook")      HareStoryBag.did("cat")      HareStoryBag.mark("cat")
## 이름은 온 게임에서 하나뿐이어야 한다.
## [{"id","name","text","look"}]
static var things: Array = []
## 주머니에 보이지 않는, 해 본 일
static var deeds: Dictionary = {}

static func has(id: String) -> bool:
	for one: Dictionary in things:
		if one.id==id:
			return true
	return false

static func put(id: String,name_: String,text: String,look := "paper") -> void:
	if not has(id):
		things.append({"id":id,"name":name_,"text":text,"look":look})

static func drop(id: String) -> void:
	things = things.filter(func(one: Dictionary) -> bool: return one.id!=id)

static func did(what: String) -> bool:
	return deeds.has(what)

static func mark(what: String) -> void:
	deeds[what] = true

static func save() -> Dictionary:
	return {"things":things.duplicate(true),"deeds":deeds.duplicate()}

static func load_(from: Variant) -> void:
	var kept: Dictionary = from if from is Dictionary else {}
	things = (kept.get("things",[]) as Array).duplicate(true)
	deeds = (kept.get("deeds",{}) as Dictionary).duplicate()
