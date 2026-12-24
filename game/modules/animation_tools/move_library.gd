class_name MoveLibrary
## 걷기·서기 동작 묶음. 공개하는 ual.res(CC0) 위에, 로컬에만 두는 Mixamo 동작이 있으면 얹는다.
## Mixamo 는 파일 재배포가 금지라 원본과 변환본 모두 저장소에 올리지 않는다(.gitignore).
const BASE := "res://modules/story/anim/ual.res"
const LOCAL := "res://modules/story/anim/mixamo/moves.res"

static func open() -> AnimationLibrary:
	if not ResourceLoader.exists(BASE):
		return null
	var base := load(BASE) as AnimationLibrary
	if not ResourceLoader.exists(LOCAL):
		return base
	var out := AnimationLibrary.new()
	for lib: AnimationLibrary in [base, load(LOCAL) as AnimationLibrary]:
		for nm: StringName in lib.get_animation_list():
			if out.has_animation(nm):
				out.remove_animation(nm)
			out.add_animation(nm, lib.get_animation(nm))
	return out
