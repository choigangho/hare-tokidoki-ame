extends RefCounted
## 합: 나기와 상대가 한 시간표 위에서 주고받는다. 막고, 바로 치고, 상대가 또 덤비면 걷어 내고, 잡아 두었다가 끝낸다.
## 한 합은 마디 몇 개다. 마디 끝에서 상대가 뒤로 밀려나고(link), 나기는 팔을 내린 채 거기까지 다시 걸어가 때리기를 누르면 다음 마디가 이어진다.
##   link   [상대가 밀려나는 때, 나기가 걷기 시작하는 때, 다음 마디가 시작하는 때, 밀리는 거리]
##   n, f   [초, 다가가는 법, 자세 이름]      나기와 상대의 자세
##   gap    [초, 다가가는 법, 미터]           둘 사이
##   walk   [초, 다가가는 법, 미터]           둘이 함께 나기가 보는 쪽으로 밀려간 거리
##   yaw    [초, 다가가는 법, 도]             나기가 몸을 돌린 정도(0 이면 상대를 본다)
##   touch  [시작, 끝, 누구, 손, 상대 뼈]     그동안 손을 그 뼈에 갖다 댄다
##   on     [초, 무엇, …]                    hit 뼈,뼈,세기 / guard 뼈 / air / slow 빠르기,길이 / ground / third / end
const Moves := preload("res://pixel/move/Moves.gd")
const Acts := preload("res://pixel/move/Acts.gd")      # 장면째 짠 합
const N := {
	"rest":{},
	"walk":{"hip":[0,.88,.05],"lf":[.12,0,.24],"rf":[-.12,.05,-.22],"rt":[.4,-.2,0]},
	# 막기: 한 팔만 들고 나머지는 늘어뜨린 채
	"out":{"rot":[0,.12,0],"head":[0,-.1,0],"lh":[.36,.13,.3],"le":[1,-.9,.1],"fist":[.8]},
	"in":{"rot":[0,-.4,0],"head":[0,.4,0],"lh":[-.06,.08,.38],"le":[.8,-.9,0],"fist":[.3]},
	"low":{"hip":[0,.84,-.04],"rot":[.12,-.2,0],"head":[-.05,.2,0],"lh":[.16,-.42,.42],"le":[1,-.2,0],"fist":[.3]},
	"grip":{"rot":[0,-.1,0],"lh":[.16,.02,.44],"le":[.8,-.7,0],"fist":[.9]},
	"over":{"rot":[.0,.35,0],"spine":[0,.2,0],"head":[0,-.35,0],"lh":[.26,.34,-.12],"le":[1,.4,-.3],"fist":[.8]},
	"duck":{"hip":[.16,.6,.06],"rot":[.32,-.35,-.2],"spine":[.3,-.1,-.12],"head":[-.45,.4,.15],"lh":[.26,-.42,.16],"rh":[-.28,-.4,.12],"lf":[.3,0,.16],"rf":[-.14,0,-.16]},
	"brace":{"hip":[0,.76,-.1],"rot":[.12,.0,0],"spine":[.1,0,0],"lh":[.14,.06,.32],"rh":[-.14,.02,.3],"le":[1,-.7,0],"re":[-1,-.7,0],"lf":[.14,0,.24],"rf":[-.16,0,-.36],"rt":[.4,-.4,0],"fist":[1.]},
	# 치기
	"load_r":{"hip":[-.02,.84,-.02],"rot":[.02,-.6,0],"spine":[0,-.2,0],"head":[0,.75,0],"rh":[-.32,-.22,-.02],"re":[-.7,-.4,-.7],"lh":[.22,-.3,.2],"fist":[1.]},
	"load_l":{"hip":[.02,.86,0],"rot":[0,.6,0],"spine":[0,.2,0],"head":[0,-.75,0],"lh":[.2,-.05,.02],"le":[1,-.2,-.4],"rh":[-.24,-.4,.1],"fist":[1.]},
	"gut_r":{"hip":[.02,.76,.2],"rot":[.14,.66,0],"spine":[.08,.3,0],"head":[-.1,-.9,0],"rh":[-.42,-.2,.42],"re":[-.7,-.8,-.2],"lh":[.26,-.44,.0],"lf":[.14,0,.3],"rf":[-.13,0,-.3],"rt":[.6,-.2,0],"fist":[1.]},
	"gut_l":{"hip":[-.02,.78,.18],"rot":[.12,-.66,0],"spine":[.08,-.3,0],"head":[-.1,.9,0],"lh":[.42,-.2,.42],"le":[.7,-.8,-.2],"rh":[-.26,-.44,.0],"lf":[.14,0,.28],"rf":[-.13,0,-.26],"rt":[.5,-.2,0],"fist":[1.]},
	"face_r":{"hip":[.02,.86,.14],"rot":[.05,.6,0],"spine":[.05,.3,0],"head":[-.05,-.85,0],"rh":[-.48,.14,.36],"re":[-.5,-1,0],"lh":[.26,-.46,.0],"lf":[.13,0,.24],"rf":[-.12,0,-.22],"rt":[.5,-.1,0],"fist":[1.]},
	"back_l":{"hip":[0,.88,.08],"rot":[0,-.3,0],"spine":[0,-.1,0],"head":[0,.4,0],"lh":[.3,.16,.5],"le":[.8,-.7,-.2],"fist":[1.]},
	"elbow_r":{"hip":[.02,.84,.22],"rot":[.06,1.05,0],"spine":[.05,.35,0],"head":[0,-1.2,0],"rh":[-.02,.06,.16],"re":[-1,.25,.5],"lh":[.24,-.4,.08],"lf":[.13,0,.32],"rf":[-.12,0,-.2],"rt":[.6,-.1,0],"fist":[1.]},
	"elbow_back":{"hip":[0,.82,-.12],"rot":[-.05,-.4,0],"spine":[-.05,-.25,0],"head":[0,.3,0],"rh":[-.2,-.22,-.02],"re":[-.3,.0,-1.],"lh":[.26,-.44,.08],"rf":[-.14,0,-.26],"fist":[1.]},
	"knee_load":{"hip":[0,.86,.02],"rot":[.06,-.25,0],"rf":[-.12,.12,-.3],"rt":[.7,0,0],"lh":[.2,-.05,.42],"rh":[-.2,-.1,.42],"fist":[.8]},
	"knee":{"hip":[.04,.95,.2],"rot":[-.26,.22,.05],"spine":[.1,.1,0],"head":[.1,-.2,0],"rf":[-.06,.66,.14],"rk":[-.1,.7,1],"rt":[.7,0,0],"lh":[.18,-.3,.3],"rh":[-.18,-.34,.28],"fist":[.9]},
	"shin":{"hip":[.06,.87,.0],"rot":[-.1,.35,.12],"head":[.05,-.35,-.1],"rf":[-.06,.44,.78],"rk":[-.4,.4,1],"rt":[-.1,.7,0],"lh":[.28,-.46,.04],"rh":[-.3,-.44,.0]},
	"arm_out":{"hip":[0,.86,.02],"rot":[.02,-.25,0],"spine":[0,-.3,0],"head":[0,-.7,0],"rh":[-.6,.12,-.06],"re":[0,-.8,-.4],"lh":[.22,-.3,.16],"fist":[1.]},
	# 다리를 옆구리에 끼고 선다
	"trap":{"hip":[0,.86,0],"rot":[0,-.25,0],"head":[0,.25,0],"lh":[.22,-.26,.24],"le":[1,-.4,-.5],"lf":[.15,0,.1],"rf":[-.14,0,-.14],"fist":[.9]},
	"shove":{"hip":[.02,.8,.24],"rot":[.08,.5,0],"spine":[.06,.3,0],"head":[-.1,-.7,0],"rh":[-.42,-.0,.42],"re":[-.7,-.8,0],"lh":[.34,-.36,-.06],"lf":[.14,0,.36],"rf":[-.14,0,-.34],"rt":[.6,-.2,0],"fist":[.1]},
	"palm":{"hip":[0,.88,.05],"rot":[0,.25,0],"head":[0,-.25,0],"rh":[-.3,.0,.42],"re":[-.7,-.7,0],"fist":[.05]},
	# 뒤에서 오는 것을 차면서도 앞 손은 그대로
	"both":{"hip":[.05,.86,.16],"rot":[.42,.3,.05],"spine":[-.12,.3,0],"head":[-.35,-.55,0],"rh":[-.4,-.1,.44],"re":[-.7,-.8,-.2],"lh":[.28,-.42,-.04],"lf":[.12,0,.2],"rf":[-.05,1.02,-.82],"rk":[-.4,0,1],"rt":[.7,0,0],"fist":[1.]},
	"both_load":{"hip":[.05,.84,.18],"rot":[.2,.5,.03],"spine":[.04,.3,0],"head":[-.15,-.8,0],"rh":[-.42,-.18,.42],"re":[-.7,-.8,-.2],"lh":[.26,-.44,.0],"lf":[.13,0,.24],"rf":[-.1,.5,.05],"rk":[-.1,.4,1],"fist":[1.]},
	# 돌려차기: 왼쪽으로 돌며, 뒤에 남은 오른다리가 무릎부터 올라와 바깥에서 안으로 크게 휘둘린다. 무릎이 펴지며 발등이 꽂힌다. 뒤꿈치가 먼저 가지 않는다
	"k_wind":{"hip":[.03,.77,.02],"rot":[.1,-.25,0],"spine":[.1,-.3,0],"head":[-.05,.3,0],"lh":[.16,-.3,.24],"le":[1,-.3,-.3],"rh":[-.36,-.36,-.1],"re":[-.7,-.2,-.8],"lf":[.12,0,.1],"rf":[-.2,0,-.16],"rt":[.3,-.3,0],"fist":[.8]},
	"k_turn":{"hip":[.08,.76,.04],"rot":[.16,.3,-.12],"spine":[.12,.5,-.05],"head":[-.05,1.05,0],"lh":[.42,-.24,-.04],"le":[.9,-.2,-.5],"rh":[-.12,-.22,.34],"re":[-1,-.2,.1],"lf":[.07,0,.04],"lt":[0,.5,0],"rf":[-.24,.03,-.3],"rt":[.75,-.3,0],"fist":[.9]},
	"k_cock":{"hip":[.1,.86,.03],"rot":[.05,.25,-.55],"spine":[.08,.3,-.1],"head":[0,.15,.3],"lh":[.3,-.12,.2],"le":[.9,-.5,-.2],"rh":[-.34,-.2,.2],"re":[-1,-.3,-.2],"lf":[.06,0,.02],"lt":[0,.9,0],"rf":[-.46,.86,-.14],"rk":[-.75,.35,.8],"rt":[.7,0,0],"point":[1.],"fist":[.9]},
	"k_instep":{"hip":[.17,.92,.04],"rot":[-.06,.1,-1.12],"spine":[.05,.1,-.12],"head":[0,-1.,.55],"lh":[.2,-.08,.26],"le":[.9,-.6,-.1],"rh":[-.36,-.42,-.2],"re":[-.8,-.1,-.7],"lf":[.05,0,.0],"lt":[0,1.5,0],"rf":[-.78,1.84,.16],"rk":[-.1,.1,1],"rt":[.95,0,0],"point":[1.],"fist":[.9]},
	"k_fold":{"hip":[.1,.87,.03],"rot":[.05,.1,-.6],"spine":[.08,.05,-.1],"head":[0,-.8,.35],"lh":[.26,-.2,.2],"rh":[-.36,-.36,.0],"lf":[.05,0,.02],"lt":[0,1.1,0],"rf":[-.44,.78,.0],"rk":[-.6,.3,.9],"rt":[.7,0,0],"point":[1.],"fist":[.9]},
	"k_land":{"hip":[-.04,.72,.1],"rot":[.14,.1,0],"spine":[.12,.0,0],"head":[-.2,-.55,0],"lh":[.34,-.42,.04],"rh":[-.36,-.4,.12],"lf":[.18,0,-.2],"lt":[.1,.5,0],"rf":[-.26,0,.34],"rt":[0,-.4,0],"lk":[.4,0,1],"rk":[-.4,0,1],"fist":[.8]},
}
const F := {
	"guard":{},
	"wind_r":{"hip":[-.05,.8,-.1],"rot":[-.04,-.95,0],"spine":[0,-.3,0],"head":[0,1.,0],"rh":[-.5,.1,-.16],"lh":[.12,-.02,.42],"re":[-1,.2,-.5]},
	"hook_r":{"hip":[.03,.78,.16],"rot":[.12,.55,0],"spine":[.08,.3,0],"head":[0,-.5,0],"rh":[-.48,.12,.36],"re":[-1,.1,-.2],"lh":[.3,-.3,.0],"lf":[.12,0,.34],"rt":[.7,-.2,0]},
	"wind_l":{"hip":[.05,.8,-.08],"rot":[-.02,.8,0],"spine":[0,.25,0],"head":[0,-.9,0],"lh":[.44,.06,-.1],"le":[1,.1,-.5],"rh":[-.12,-.04,.4]},
	"punch_l":{"hip":[-.03,.78,.16],"rot":[.12,-.6,0],"spine":[.08,-.3,0],"head":[0,.6,0],"lh":[.46,.1,.38],"le":[.6,-1,0],"rh":[-.3,-.24,.05],"lf":[.13,0,.34]},
	"held":{"hip":[0,.78,.12],"rot":[.16,-.3,.08],"spine":[.12,-.15,.1],"head":[-.1,.2,.1],"lh":[.42,.06,.4],"rh":[-.35,-.1,.12],"lf":[.15,0,.3]},
	"held_r":{"hip":[0,.78,.12],"rot":[.16,.35,-.08],"spine":[.12,.15,-.1],"head":[-.1,-.2,-.1],"rh":[-.42,.06,.4],"lh":[.35,-.1,.12],"lf":[.15,0,.3]},
	"boot_w":{"hip":[.05,.88,-.1],"rot":[-.1,-.1,0],"rf":[-.12,.6,.12],"rk":[-.1,.5,1],"lh":[.3,-.1,.3],"rh":[-.34,-.1,.2]},
	"boot":{"hip":[.05,.92,.1],"rot":[-.4,.1,0],"head":[.2,0,0],"rf":[-.08,.9,.95],"rt":[-.5,0,0],"lh":[.42,-.2,-.1],"rh":[-.42,-.2,-.1]},
	"hop":{"hip":[.03,.86,.0],"rot":[-.3,.15,.05],"spine":[.2,0,.05],"head":[.05,.2,-.1],"rf":[-.1,.9,.9],"rt":[-.5,0,0],"lh":[.55,.05,.05],"rh":[-.55,.0,.1],"lf":[.12,.0,.06],"fist":[.2]},
	"high_w":{"hip":[0,.92,-.06],"rot":[-.25,-.2,0],"spine":[-.25,0,0],"head":[.25,.1,0],"lh":[.2,.5,.0],"rh":[-.16,.56,-.06],"le":[1,.4,0],"re":[-1,.4,0]},
	"high":{"hip":[0,.82,.16],"rot":[.22,.1,0],"spine":[.2,.1,0],"head":[-.3,0,0],"lh":[.24,-.05,.3],"rh":[-.12,.3,.44],"re":[-1,.3,0],"lf":[.14,0,.32]},
	"hurt_g":{"hip":[0,.76,-.16],"rot":[.5,0,0],"spine":[.6,0,0],"head":[-.15,0,0],"lh":[.16,-.4,.32],"rh":[-.16,-.4,.32],"lf":[.18,0,.1],"rf":[-.18,0,-.2]},
	"hurt_l":{"hip":[.05,.82,-.12],"rot":[-.14,.55,.12],"spine":[-.15,.4,.15],"head":[-.1,.95,.25],"lh":[.44,-.14,.08],"rh":[-.32,-.1,.3],"rf":[-.18,0,-.3]},
	"hurt_r":{"hip":[-.05,.82,-.12],"rot":[-.14,-.6,-.12],"spine":[-.12,-.45,-.15],"head":[-.1,-1.,-.25],"lh":[.3,-.1,.32],"rh":[-.44,-.14,.08],"rf":[-.18,0,-.3]},
	"hurt_u":{"hip":[0,.88,-.16],"rot":[-.35,0,0],"spine":[-.35,0,0],"head":[-.6,0,0],"lh":[.44,.0,.12],"rh":[-.44,.0,.12],"rf":[-.18,0,-.34]},
	"hurt_k":{"hip":[-.08,.66,.02],"rot":[.3,-.2,-.22],"spine":[.3,0,-.1],"head":[-.3,0,0],"lh":[.3,-.4,.2],"rh":[-.2,-.5,.3],"lf":[.2,0,.18],"rf":[-.24,0,-.34],"rt":[.6,-.3,0]},
	"miss":{"hip":[-.03,.74,.24],"rot":[.4,-1.15,0],"spine":[.3,-.4,0],"head":[-.2,.3,0],"lh":[-.1,-.1,.46],"rh":[-.35,-.2,-.1],"lf":[.14,0,.42]},
	"dizzy":{"hip":[.05,.8,-.06],"rot":[.22,.2,.12],"spine":[.3,0,.1],"head":[.4,.1,.2],"lh":[.28,-.42,.14],"rh":[-.28,-.42,.14]},
	"smash_w":{"hip":[0,.92,-.12],"rot":[-.38,0,0],"spine":[-.35,0,0],"head":[.3,0,0],"lh":[.1,.56,-.08],"rh":[-.1,.56,-.08],"le":[1,.4,0],"re":[-1,.4,0]},
	"smash":{"hip":[0,.6,.3],"rot":[.7,0,0],"spine":[.7,0,0],"head":[-.6,0,0],"lh":[.08,-.32,.46],"rh":[-.08,-.32,.46],"lf":[.2,0,.42],"rf":[-.2,0,-.3]},
	"stare":{"hip":[0,.88,0],"rot":[.05,0,0],"head":[.35,0,0],"lh":[.36,-.36,.12],"rh":[-.36,-.36,.12]},
	"kneel":{"hip":[0,.5,-.04],"rot":[.45,0,0],"spine":[.5,0,0],"head":[.3,0,0],"lh":[.2,-.46,.3],"rh":[-.24,-.5,.24],"lf":[.18,0,.24],"rf":[-.18,.02,-.42],"rt":[1.1,0,0]},
}
const LIST := {
	# 막고 두 대, 잡아서 두 대, 찬 다리를 끼고 한참 서 있다가 끝낸다
	"hold":{"link":[[.79,1.06,1.06,2.7],[1.73,2.,2.06,3.]],
		"n":[[0,"io","rest"],[.2,"io","rest"],[.3,"snap","out"],[.4,"io","out"],[.5,"snap","gut_r"],[.62,"io","gut_r"],[.76,"snap","elbow_r"],[.9,"io","elbow_r"],
			[1.12,"io","rest"],[1.28,"snap","in"],[1.4,"io","in"],[1.5,"snap","back_l"],[1.58,"io","load_r"],[1.7,"snap","face_r"],[1.84,"io","face_r"],[2.,"io","rest"],
			[2.3,"io","rest"],[2.44,"snap","trap"],[2.96,"io","trap"],[3.06,"in","load_r"],[3.16,"snap","shove"],[3.6,"io","shove"],[4.05,"io","rest"]],
		"f":[[0,"io","guard"],[.18,"out","wind_r"],[.3,"in","hook_r"],[.42,"io","hook_r"],[.53,"snap","hurt_g"],[.68,"io","hurt_g"],[.79,"snap","hurt_l"],[.94,"io","hurt_l"],
			[1.14,"io","wind_l"],[1.28,"in","punch_l"],[1.42,"io","punch_l"],[1.53,"snap","hurt_r"],[1.64,"io","held"],[1.73,"snap","hurt_l"],[1.95,"io","hurt_l"],
			[2.1,"io","guard"],[2.28,"out","boot_w"],[2.44,"in","boot"],[2.6,"io","hop"],[2.78,"io","hop"],[2.96,"io","hop"],[3.14,"io","hop"]],
		"gap":[[0,"io",1.15],[.3,"io",1.],[.5,"out",.92],[.76,"out",.86],[1.02,"io",1.25],[1.28,"io",1.],[1.7,"io",.92],[2.1,"io",1.4],[2.44,"io",1.12],[3.,"io",1.08],[3.16,"out",.92]],
		"walk":[[0,"io",0.],[.5,"out",.16],[.76,"out",.36],[1.28,"io",.4],[1.7,"out",.62],[2.44,"io",.66],[3.16,"snap",.95],[3.6,"io",.98]],
		"yaw":[[0,"io",0.],[3.5,"io",0.],[4.05,"io",100.]],
		"touch":[[.24,.44,"f","r","lowerarm_l"],[.45,.6,"n","r","spine_02"],[1.24,1.4,"f","l","hand_l"],[1.46,1.55,"n","l","Head"],[1.66,1.82,"n","r","Head"],[2.44,3.06,"n","l","calf_r"],[3.12,3.17,"n","r","spine_03"]],
		"on":[[.12,"air"],[.3,"guard","lowerarm_l"],[.5,"hit","spine_02",1],[.77,"hit","Head",2],[1.16,"air"],[1.28,"guard","hand_l"],[1.51,"hit","Head",1],[1.71,"hit","Head",2],[2.3,"air"],[2.45,"guard","calf_r"],[2.5,"slow",.55,.3],[3.17,"end"]]},
	# 등을 보인 채 막고, 숙여 지나 보내고, 주먹을 박아 둔 채 뒤에서 오는 상대를 찬다
	"behind":{"link":[[.99,1.24,1.24,2.7],[2.7,2.92,2.76,2.8]],
		"n":[[0,"io","rest"],[.32,"io","rest"],[.44,"snap","over"],[.56,"io","over"],[.68,"snap","elbow_back"],[.8,"io","elbow_back"],[.9,"io","arm_out"],[1.02,"io","arm_out"],[1.16,"io","rest"],
			[1.38,"io","rest"],[1.5,"snap","duck"],[1.66,"io","duck"],[1.8,"snap","gut_r"],[2.2,"io","gut_r"],[2.32,"out","both_load"],[2.42,"snap","both"],[2.56,"io","both"],[2.68,"snap","shove"],[2.8,"io","shove"],
			[2.86,"io","rest"],[2.98,"snap","out"],[3.1,"io","out"],[3.3,"io","k_wind"],[3.43,"in","k_cock"],[3.52,"","k_instep"],[3.62,"","k_instep"],[3.72,"","k_fold"],[3.86,"out","k_land"],[4.1,"io","k_land"],[4.55,"io","rest"]],
		"f":[[0,"io","guard"],[.26,"out","high_w"],[.44,"in","high"],[.58,"io","high"],[.71,"snap","hurt_g"],[.88,"io","hurt_g"],[1.,"snap","hurt_r"],[1.16,"io","hurt_r"],
			[1.34,"io","wind_l"],[1.5,"in","punch_l"],[1.6,"out","miss"],[1.74,"io","miss"],[1.83,"snap","hurt_g"],[2.6,"io","hurt_g"],[2.76,"io","wind_r"],[2.98,"in","hook_r"],[3.14,"io","hook_r"],[3.4,"io","dizzy"]],
		"gap":[[0,"io",1.5],[.3,"io",1.05],[.68,"out",.8],[.96,"io",.86],[1.22,"io",1.25],[1.5,"io",.95],[1.8,"out",.86],[2.6,"io",.86],[2.98,"io",1.],[3.5,"io",.98]],
		"walk":[[0,"io",0.],[.68,"io",.05],[.96,"out",.25],[1.8,"out",.5],[2.98,"io",.55],[3.5,"io",.72]],
		"yaw":[[0,"io",175.],[.7,"io",175.],[.98,"in",360.],[3.1,"io",360.],[3.3,"io",338.],[3.43,"in",384.],[3.52,"",434.],[3.62,"",446.],[3.86,"out",400.],[4.55,"io",360.]],
		"touch":[[.36,.56,"f","r","lowerarm_l"],[.93,1.02,"n","r","Head"],[1.75,2.5,"n","r","spine_02"],[2.92,3.12,"f","r","lowerarm_l"]],
		"on":[[.26,"air"],[.45,"guard","lowerarm_l"],[.69,"hit","spine_02",1],[.97,"hit","Head",2],[1.42,"air"],[1.5,"slow",.5,.12],[1.81,"hit","spine_02",2],[1.84,"slow",.5,.2],[1.7,"third"],[2.42,"kicked"],[2.68,"hit","spine_02",2],[2.86,"air"],[2.98,"guard","lowerarm_l"],[3.4,"air"],[3.52,"end"]],"trail":[3.42,3.66]},
	# 왼손 하나로 걷어 내며 걸어 들어가고, 손목을 쥐고 멈춘다. 빠르게 세 대, 마지막은 손바닥을 얹고 민다
	"walkin":{"link":[[1.49,1.7,1.7,2.8],[2.43,2.7,2.8,3.2]],
		"n":[[0,"io","rest"],[.14,"io","walk"],[.28,"snap","out"],[.38,"io","out"],[.52,"snap","in"],[.62,"io","in"],[.76,"snap","out"],[.86,"io","out"],[1.,"snap","grip"],[1.34,"io","grip"],[1.46,"snap","knee"],[1.6,"io","knee"],[1.7,"io","rest"],
			[1.96,"io","walk"],[2.08,"snap","gut_r"],[2.16,"io","load_l"],[2.25,"snap","back_l"],[2.31,"io","load_r"],[2.41,"snap","face_r"],[2.56,"io","face_r"],[2.8,"io","rest"],
			[3.06,"io","palm"],[3.42,"io","palm"],[3.52,"snap","shove"],[3.92,"io","shove"],[4.4,"io","rest"]],
		"f":[[0,"io","guard"],[.16,"out","wind_r"],[.28,"in","hook_r"],[.4,"io","wind_l"],[.52,"in","punch_l"],[.64,"io","wind_r"],[.76,"in","hook_r"],[.88,"io","wind_l"],[1.,"in","punch_l"],[1.14,"io","held"],[1.36,"io","held"],[1.49,"snap","hurt_g"],[1.7,"io","guard"],
			[2.02,"io","guard"],[2.11,"snap","hurt_g"],[2.2,"io","hurt_g"],[2.28,"snap","hurt_r"],[2.35,"io","hurt_r"],[2.44,"snap","hurt_l"],[2.6,"io","hurt_l"],[2.8,"io","dizzy"],[3.5,"io","dizzy"]],
		"gap":[[0,"io",1.2],[.28,"io",1.],[1.,"io",.98],[1.46,"out",.84],[1.7,"io",1.35],[2.08,"io",.9],[2.8,"io",1.3],[3.06,"io",.95],[3.52,"out",.92]],
		"walk":[[0,"io",0.],[.28,"io",.3],[.52,"io",.6],[.76,"io",.92],[1.,"io",1.2],[1.4,"io",1.22],[1.7,"io",1.3],[2.08,"io",1.62],[2.41,"out",1.85],[2.8,"io",1.9],[3.06,"io",2.2],[3.42,"io",2.24],[3.52,"snap",2.5]],
		"yaw":[[0,"io",0.],[4.4,"io",0.]],
		"touch":[[.22,.36,"f","r","lowerarm_l"],[.46,.6,"f","l","hand_l"],[.7,.84,"f","r","lowerarm_l"],[.98,1.46,"n","l","hand_l"],[2.03,2.12,"n","r","spine_02"],[2.2,2.29,"n","l","Head"],[2.36,2.46,"n","r","Head"],[3.,3.52,"n","r","spine_03"]],
		"on":[[.1,"air"],[.28,"guard","lowerarm_l"],[.52,"guard","hand_l"],[.76,"guard","lowerarm_l"],[1.,"guard","hand_l"],[1.04,"slow",.45,.3],[1.47,"hit","spine_01",2],[2.09,"hit","spine_02",1],[2.26,"hit","Head",1],[2.42,"hit","Head",2],[3.12,"slow",.6,.3],[3.53,"end"]]},
	# 덩치: 안 통한다. 밀려났다가 다시 걸어 들어가 무너뜨린다
	"giant":{"link":[[2.12,2.2,2.2,0.],[3.33,3.6,3.6,1.8]],
		"n":[[0,"io","rest"],[.5,"io","rest"],[.7,"out","duck"],[.86,"io","duck"],[.98,"snap","shin"],[1.1,"io","load_r"],[1.22,"snap","gut_r"],[1.34,"io","load_l"],[1.44,"snap","gut_l"],[1.62,"io","gut_l"],[1.78,"io","rest"],[1.9,"snap","brace"],[2.12,"io","brace"],
			[2.34,"io","rest"],[2.56,"io","walk"],[2.7,"snap","out"],[2.82,"io","out"],[2.92,"snap","gut_r"],[3.02,"io","load_l"],[3.1,"snap","gut_l"],[3.2,"io","load_r"],[3.3,"snap","elbow_r"],[3.44,"io","elbow_r"],
			[3.6,"io","rest"],[3.74,"snap","duck"],[3.9,"io","knee_load"],[4.02,"snap","knee"],[4.27,"io","k_wind"],[4.41,"in","k_cock"],[4.5,"","k_instep"],[4.6,"","k_instep"],[4.7,"","k_fold"],[4.84,"out","k_land"],[5.05,"io","k_land"],[5.4,"io","rest"]],
		"f":[[0,"io","guard"],[.44,"io","smash_w"],[.6,"io","smash_w"],[.74,"in","smash"],[.94,"io","smash"],[1.01,"snap","hurt_k"],[1.18,"io","stare"],[1.6,"io","stare"],[1.76,"out","wind_r"],[1.9,"in","hook_r"],[2.1,"io","hook_r"],
			[2.4,"io","guard"],[2.54,"out","wind_r"],[2.7,"in","hook_r"],[2.84,"io","hook_r"],[2.95,"snap","hurt_g"],[3.06,"io","hurt_g"],[3.13,"snap","hurt_g"],[3.24,"io","dizzy"],[3.33,"snap","hurt_l"],[3.48,"io","hurt_l"],
			[3.62,"out","wind_l"],[3.76,"in","punch_l"],[3.86,"out","miss"],[3.98,"io","miss"],[4.05,"snap","hurt_u"],[4.3,"io","dizzy"],[4.52,"snap","hurt_r"],[4.75,"io","hurt_r"],[5.15,"io","kneel"]],
		"gap":[[0,"io",1.7],[.7,"io",1.25],[.98,"io",1.12],[1.22,"out",1.02],[1.76,"io",1.05],[1.9,"io",1.12],[2.12,"out",1.75],[2.34,"io",1.75],[2.7,"io",1.12],[2.92,"out",1.],[3.3,"out",.98],[3.74,"io",1.12],[4.02,"out",.95],[4.3,"io",1.02],[4.5,"io",1.],[4.8,"out",1.9]],
		"walk":[[0,"io",0.],[1.86,"io",.1],[2.12,"out",-.62],[2.7,"io",0.],[3.3,"out",.35],[4.02,"out",.55],[4.4,"io",.6]],
		"yaw":[[0,"io",0.],[4.05,"io",0.],[4.27,"io",-22.],[4.41,"in",24.],[4.5,"",74.],[4.6,"",86.],[4.84,"out",40.],[5.4,"io",0.]],
		"touch":[[1.18,1.3,"n","r","spine_01"],[1.4,1.6,"n","l","spine_01"],[2.64,2.8,"f","r","lowerarm_l"],[2.88,2.98,"n","r","spine_01"],[3.06,3.16,"n","l","spine_01"]],
		"on":[[.62,"air"],[.74,"ground"],[.99,"hit","calf_r",1],[1.23,"hit","spine_01",0],[1.45,"hit","spine_01",0],[1.8,"air"],[1.9,"guard","hand_l",2],[2.6,"air"],[2.7,"guard","lowerarm_l"],[2.93,"hit","spine_01",1],[3.11,"hit","spine_01",1],[3.31,"hit","Head",2],[3.7,"air"],[3.76,"slow",.5,.12],[4.03,"hit","spine_02",2],[4.38,"air"],[4.5,"hit","Head",3],[5.3,"worn"]],"trail":[4.4,4.64]},
}
## 마무리 차기. 등을 보이고 선 데서 왼쪽(위에서 보아 시계 반대쪽)으로 돌아, 오른발 발등을 바깥에서 안으로 꽂는다. 맞는 때는 INSTEP
const INSTEP := .56
const FINISH := [[0.,"io","rest"],[.2,"out","k_wind"],[.28,"io","k_wind"],[.4,"in","k_turn"],[.48,"","k_cock"],[INSTEP,"","k_instep"],[.68,"","k_instep"],[.78,"","k_fold"],[.94,"out","k_land"],[1.5,"io","k_land"]]
const SPIN := [[0.,"io",0.],[.2,"out",-20.],[.28,"io",-22.],[.4,"in",82.],[.48,"",178.],[INSTEP,"",239.],[.68,"",264.],[.94,"out",222.],[1.5,"io",218.]]
static func kick(t_: float,into: PackedFloat32Array) -> float:
	if not made.has("FINISH"): made.FINISH = track(FINISH,N,Moves.REST)
	Moves.sample(made.FINISH,t_,into)
	return deg_to_rad(value(SPIN,t_))

static func track(keys: Array,poses: Dictionary,base: Dictionary) -> Array:
	var all := []
	for k: Array in keys:
		var d: Dictionary = base.duplicate(); d.merge(poses[k[2]],true)
		all.append([k[0],k[1],Moves.still(d)])
	return all

static var made := {}
static var last := 0
var game: Node3D
var n: Node3D
var f: Node3D
var third: Node3D
var third_from := Vector3.ZERO
var third_t := 0.
var name := ""
var s := {}
var t := 0.
var fired := 0
var piece := 0
var t0 := 0.
var loose := false           # 상대가 떨어져 나간 뒤
var at := Vector3.ZERO        # 시작할 때 나기 자리
var axis := Vector3.FORWARD   # 나기에게서 상대 쪽
var gap0 := 1.
var yaw0 := 0.
var ending := false
var side := Vector3.RIGHT
var left := Vector3.LEFT       # axis 의 왼쪽
var hung: Node3D               # 멈춘 시간 속에 떠 있는 사람
var walking := {}

static func said(what: String) -> Dictionary: return LIST[what] if LIST.has(what) else Acts.LIST[what]

static func bake(what: String) -> Dictionary:
	if made.has(what): return made[what]
	var s0: Dictionary = said(what); var got := {}
	got.n = track(s0.n,N.merged(Acts.N),Moves.REST); got.f = track(s0.f,F.merged(Acts.F),Moves.GUARD)
	got.on = s0.on.duplicate(); got.on.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
	made[what] = got
	return got

static func value(keys: Array,x: float) -> float:
	var i := 0
	while i<keys.size()-1 and keys[i+1][0]<=x: i += 1
	if i==keys.size()-1 or x<=keys[0][0]: return keys[i][2]
	return lerpf(keys[i][2],keys[i+1][2],Moves.bend(keys[i+1][1],clampf((x-keys[i][0])/(keys[i+1][0]-keys[i][0]),0.,1.)))

static func choose(f_: Node3D,back: bool) -> String:
	if f_.duel.size(): return f_.duel.name
	if f_.big: return "giant"
	if back: return "behind"
	last += 1
	return ["hold","behind","walkin"][(last-1)%3]

func begin(g: Node3D,foe: Node3D,what: String,from := 0.) -> void:
	if foe.duel.size(): what = foe.duel.name; piece = foe.duel.piece; from = said(what).link[piece-1][2]
	game = g; n = g.nagi; f = foe; name = what; s = said(what); t = from; t0 = from; f.duel = {}
	var u := f.position-n.position; u.y = 0.
	axis = u.normalized() if u.length()>.05 else n.ahead()
	gap0 = clampf(u.length(),.7,3.4)-value(s.gap,t)*wide(); at = n.position-axis*value(s.walk,t)
	yaw0 = angle_difference(atan2(axis.x,axis.z)+deg_to_rad(value(s.yaw,t)),n.yaw)
	side = axis.cross(Vector3.UP); if side.dot(g.cam.position-n.position)<0.: side = -side
	left = Vector3.UP.cross(axis)
	n.side_on = side
	for w: Node3D in [n,f]:
		w.state = "cine"; w.stop = 0.; w.speed = Vector3.ZERO; w.knock = Vector3.ZERO; w.jolt = 0.
		w.puppet.extra = Vector3.ZERO; w.puppet.lean = Vector3.ZERO; w.puppet.hold(.16); w.move = {}; w.title = ""
	n.target = f; n.counter = 0.; f.open = 0.
	if g.turn==f: g.turn = null
	var on: Array = bake(name).on
	while fired<on.size() and on[fired][0]<t: fired += 1
	while piece<s.link.size() and s.link[piece][0]<t: piece += 1
	n.bout = self; n.rival = f
	n.cine = {"run":step}
	if s.has("hang"): hang()
	if s.has("cam"): film()

## 정해 둔 눈 자리로 찍는다. 눈이 벽 속이면 평소 눈 그대로 둔다
func film() -> void:
	for k: Array in s.cam:
		if k[0]>=t and game.yard.push(spot(k,2),.15)[1]!=Vector3.ZERO: return
	game.cam.shots.clear()
	game.cam.shot(99.,func(_x: float) -> Array:
		var i := 0
		while i<s.cam.size()-1 and s.cam[i+1][0]<=t: i += 1
		var a: Array = s.cam[i]; var b: Array = s.cam[mini(i+1,s.cam.size()-1)]
		var x := 0. if b[1]=="cut" or b==a else Moves.bend(b[1],clampf((t-a[0])/(b[0]-a[0]),0.,1.))
		var c: float = game.clock
		var sway := Vector3(sin(c*1.7),sin(c*2.3+1.),sin(c*1.3+2.))*.012
		return [spot(a,2).lerp(spot(b,2),x)+sway,spot(a,5).lerp(spot(b,5),x)+sway*.6,lerpf(a[8],b[8],x)])

func spot(k: Array,i: int) -> Vector3: return at+axis*k[i]+Vector3(0,k[i+1],0)+left*k[i+2]

func hang() -> void:
	for o: Node3D in game.foes:
		if o!=f and not o.beaten and not o.big and o.state in ["free","act"]: hung = o
	if not hung: return
	if game.turn==hung: game.turn = null
	hung.state = "cine"; hung.speed = Vector3.ZERO; hung.knock = Vector3.ZERO; hung.puppet.extra = Vector3.ZERO; hung.puppet.hold(0.)
	hung.position = at+axis*s.hang[0]+Vector3(0,s.hang[1],0)+left*s.hang[2]; hung.yaw = atan2(axis.x,axis.z)+.5
	hung.puppet.pose = Moves.track_one(F.merged(Acts.F)["soar"],Moves.GUARD)

## 걷거나 뛰는 동안은 자세 대신 걸음
func pace(w: Node3D,who: String,keys: Array) -> void:
	for k: Array in s.get("feet",[]):
		if k[2]==who and t>=k[0] and t<k[1]:
			if k[3]=="walk": w.puppet.walk(k[4],.12)
			else: w.puppet.use(k[3],.1,k[4])
			walking[who] = true; return
	if walking.get(who,false): walking[who] = false; w.puppet.hold(.12)
	Moves.sample(keys,t,w.puppet.pose)

func wide() -> float: return 1. if f.size<1.1 else 1.12

func step(d: float) -> void:
	if piece<s.link.size() and t>=s.link[piece][0]:
		if not loose: drive()
		if t>=s.link[piece][1]: return leave()
	t += d
	var b := bake(name); var since: float = maxf(0.,1.-smoothstep(0.,.28,t-t0))
	# 자리
	var here := at+axis*value(s.walk,t)
	n.yaw = atan2(axis.x,axis.z)+deg_to_rad(value(s.yaw,t))+yaw0*since
	n.position = Vector3(here.x,n.position.y,here.z); n.position.y = n.floor_y()
	if not ending and not loose:
		var way := axis.rotated(Vector3.UP,deg_to_rad(value(s.round,t))) if s.has("round") else axis
		var there := here+way*(value(s.gap,t)*wide()+gap0*since)
		f.position = Vector3(there.x,f.position.y,there.z); f.position.y = f.floor_y()+(value(s.lift,t) if s.has("lift") else 0.)
		if s.has("flip"): f.puppet.extra = Vector3(deg_to_rad(value(s.flip,t)),0,0)
		f.yaw = lerp_angle(f.yaw,atan2(-way.x,-way.z),1.-exp(-d*14.))
		pace(f,"f",b.f)
		for w: Node3D in [n,f]:                      # 벽에 닿으면 둘이 함께 밀린다
			var p: Array = game.yard.push(w.position,w.wide*w.size)
			if p[1]!=Vector3.ZERO: at += (p[0]-w.position)*Vector3(1,0,1)
	pace(n,"n",b.n)
	if hung: hung.position.y -= d*.05; hung.yaw += d*.03
	hands()
	if third: come(d)
	if s.has("trail") and t>s.trail[0] and t<s.trail[1]:
		game.fx.streak("bout",n.puppet.spot("foot_r"),Color(1.,.62,.2),.17)
		if game.odd(.03): game.fx.ghost(n.puppet)
	while fired<b.on.size() and t>=b.on[fired][0]:
		var e: Array = b.on[fired]; fired += 1; event(e)
		if n.state!="cine": return
	if t>=s.n[-1][0]: leave()

## 손을 상대 몸이나 막는 팔에 실제로 댄다
func hands() -> void:
	for w: Node3D in [n,f]:
		for k: String in ["l","r"]: w.puppet.reach[k][1] = 0.
	if loose or ending: return
	for h: Array in s.touch:
		if t<h[0]-.05 or t>h[1]+.08: continue
		var w := smoothstep(h[0]-.05,h[0]+.03,t)*(1.-smoothstep(h[1],h[1]+.08,t))
		var me: Node3D = n if h[2]=="n" else f; var it: Node3D = f if h[2]=="n" else n
		var to: Vector3 = it.puppet.spot(h[4]); var from: Vector3 = me.puppet.spot("upperarm_"+h[3])
		var skin := .13 if h[4]=="Head" else (.15 if h[4].begins_with("spine") else .05)
		if h[4]=="Head": to.y += .06
		to -= (to-from).normalized()*skin*it.size
		me.puppet.reach[h[3]] = [to,w*.95]

func event(e: Array) -> void:
	match e[1]:
		"air": game.sound("whoosh",f.position,-9.,.9)
		"slow": game.slowly(e[2],e[3])
		"guard":
			var p: Vector3 = n.puppet.spot(e[2]) if e[2]!="calf_r" else f.puppet.spot(e[2]); var big: bool = e.size()>3
			game.fx.flash(p,.8 if not big else 1.5,Color(1.,.93,.8)); game.fx.burst(p,-axis+Vector3(0,.5,0),9 if not big else 24,5.,Color(1.,.9,.7))
			game.freeze(.045 if not big else .1); game.shake(.14 if not big else .5); game.sound("parry" if big else "clack",p,-3. if big else -4.,game.dice.randf_range(.72,.86))
			if big: game.fx.dust(n.position,10,2.,.6); game.sound("hit",p,-1.,.7)
		"hit":
			var k: int = e[3]; var p: Vector3 = f.puppet.spot(e[2])-axis*.16*f.size
			game.fx.flash(p,[.5,.9,1.3,2.1][k]); game.fx.burst(p,axis+Vector3(0,.4,0),[4,12,20,40][k],[3.,6.,8.,10.][k])
			game.freeze([.03,.05,.085,.17][k]); game.shake([.06,.16,.3,.75][k])
			game.sound("thud" if k==0 else ("hit_big" if k>1 else "hit"),p,[-8.,-3.,-3.,2.][k],game.dice.randf_range(.94,1.1))
			if k==3: game.over.impact(2.); game.fx.ring(p,2.6,.35,Color(1.,.72,.35),axis)
			f.hp = maxf(1.,f.hp-[0.,4.,7.,20.][k]); f.plate.emission_energy_multiplier = 1.2*k
		"ground": game.ground_hit(f.position-axis*.95,1.)
		"third":
			for o: Node3D in game.foes:
				if o!=f and not o.beaten and not o.big and o.state in ["free","act"] and o.position.distance_to(n.position)<9. and (not third or o.position.distance_to(n.position)<third.position.distance_to(n.position)): third = o
			if third: third.state = "cine"; third.speed = Vector3.ZERO; third.knock = Vector3.ZERO; third_from = third.position; third_t = 0.; third.puppet.extra = Vector3.ZERO; third.plate.emission_energy_multiplier = 3.; if game.turn==third: game.turn = null
		"kicked":
			if third:
				third.state = "free"; third.take("blow",-axis,99.,.12); big_hit(third.heart(),-axis); third = null
		"end":
			ending = true; f.state = "free"
			var way := axis if name!="behind" else (axis+side*-.35).normalized()
			big_hit(f.heart() if name!="behind" else f.puppet.spot("Head"),way)
			f.take("blow",way,999.,.14)
			if not s.get("quick",false): game.slowly(.25,.4)
		"toss":      # 어깨 너머로 던져진다
			ending = true; f.state = "free"; f.hp = 0.; f.beaten = true
			var flip: Vector3 = f.puppet.extra; f.fly(axis*float(e[2])+Vector3(0,e[3],0),Vector3(5.5,1.2,.6),0.); f.puppet.extra = flip
			game.sound("whoosh",f.position,0.,.7); game.shake(.25)
		"worn":
			f.hp = minf(f.hp,f.full*.3); f.state = "free"; f.play("reel",.3); f.open = 6.; n.rival = null

func big_hit(p: Vector3,way: Vector3) -> void:
	game.fx.flash(p,1.9); game.fx.burst(p,way+Vector3(0,.35,0),34,9.); game.fx.ring(p,1.8,.3,Color(1.,.72,.35),way)
	game.freeze(.12); game.shake(.55); game.over.impact(2.); game.sound("hit_big",p,1.,game.dice.randf_range(.9,1.))

## 뒤에서 끼어드는 상대: 달려와 주먹을 든 채 발에 걸린다
func come(d: float) -> void:
	third_t += d
	var to := n.position-axis*1.12; var e := clampf(third_t/.68,0.,1.)
	var p := third_from.lerp(to,e); third.position = Vector3(p.x,third.position.y,p.z); third.position.y = third.floor_y()
	third.face(n.position,d,14.)
	if third_t<.46: third.puppet.use("Sprint_Loop",.1,1.)
	else:
		if not third.puppet.keyed: third.puppet.hold(.1)
		Moves.sample(Moves.baked("swing"),lerpf(.3,.55,(third_t-.46)/.24),third.puppet.pose)

## 마디 끝: 상대가 비틀거리며 밀려난다. 나기는 팔을 내리고 그만큼 다시 걸어간다
func drive() -> void:
	loose = true
	var far: float = s.link[piece][3]
	f.state = "free"; f.duel = {"name":name,"piece":piece+1}; f.duel_for = 0.
	if far>0.: f.play("driven",.06); f.slide = axis*far*2.9; game.fx.dust(f.position,8,1.6,.6)
	else: f.puppet.hold(.2)

func leave() -> void:
	for w: Node3D in [n,f]:
		for k: String in ["l","r"]: w.puppet.reach[k][1] = 0.
	if third: third.state = "free"; third = null
	if hung: hung.state = "free"; hung.fly(axis*2.5,Vector3(.6,0,0),0.); hung = null
	if s.has("cam") and game.cam.shots.size(): game.cam.done()
	if f.state=="cine": f.state = "free"
	n.bout = null; n.state = "free"; n.speed = Vector3.ZERO; n.linger = 1.
	if not loose: n.rival = null
	game.next_turn = maxf(game.next_turn,1.7)
