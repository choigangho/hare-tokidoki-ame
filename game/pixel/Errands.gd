extends Object
## 행인이 왜 나왔는지. 사람을 먼저 뽑고 동작을 뿌리는 대신, 볼일을 먼저 뽑고 거기서 사람·갈 곳·걸음·짐·멈추는 까닭이 나온다.
## 움직이고 그리는 일은 Passers.gd 가 한다. 볼일을 더하려면 KINDS 에 한 줄, 사이를 더하려면 TIES 에 한 줄을 더한다.

# when: 아침, 낮, 저녁에 나오는 만큼. who: 어울리는 몸. shops: 들어갈 가게. visit: 들어가는 수 [적게, 많게]. gaze: 진열창 앞에 서는 수.
# pace: 걸음의 배. back: 온 길로 돌아갈 만큼. local: 이 동네 사람(서로 알 수 있다). pair: 둘이 나올 만큼. gear: 처음 든 것
const KINDS := {
	"장보기":{"when":[.7,1.2,1.5],"who":["mama","skirt","granny","blouse","elder","belly","parka","raincoat"],"shops":["Butcher","Tea","Sake","Taiyaki","Flower","Pharmacy","Oden"],"visit":[2,3],"gaze":[0,1],"pace":.94,"back":.6,"local":true,"pair":.22,"gear":[["tote",-1],["purse",6],["cross",-1],["",0]]},
	"귀갓길":{"when":[.1,.3,1.5],"who":["office","office","blouse","parka","tee"],"shops":["Skewer","Sake","Taiyaki","Book","Ramen"],"visit":[0,1],"gaze":[0,0],"pace":1.10,"back":0.,"local":true,"pair":.22,"gear":[]},
	"출근길":{"when":[1.6,.1,0.],"who":["office","office","blouse","parka"],"shops":[],"visit":[0,0],"gaze":[0,0],"pace":1.20,"back":0.,"local":true,"pair":.05,"gear":[]},
	"하굣길":{"when":[.9,.3,1.1],"who":["student","schoolf"],"shops":["Taiyaki","Dagashi","Arcade","Toy","Book","Record"],"visit":[0,1],"gaze":[0,2],"pace":1.,"back":0.,"local":true,"pair":.68,"gear":[]},
	"산책":{"when":[1.2,.8,.8],"who":["elder","granny","camp","mama","belly"],"shops":["Tea","Goldfish","Book"],"visit":[0,1],"gaze":[1,2],"pace":.84,"back":.7,"local":true,"pair":.34,"gear":[]},
	"약속":{"when":[.2,.7,.8],"who":["dress","blouse","tee","camp","schoolf","skirt"],"shops":[],"visit":[0,0],"gaze":[0,0],"pace":1.,"back":0.,"local":false,"pair":0.,"gear":[["tote",-1],["cross",-1],["purse",6]]},
	"구경":{"when":[.4,1.3,1.],"who":["dress","tee","camp","raincoat","skirt","blouse"],"shops":["Camera","Goldfish","Toy","Curio","Umbrella","Bag","Record"],"visit":[0,2],"gaze":[1,3],"pace":.90,"back":.25,"local":false,"pair":.62,"gear":[["pack",-1],["cross",-1],["tote",-1]]},
	"배달":{"when":[1.,.8,.6],"who":["keeper"],"shops":["Tea","Sake","Oden","Skewer","Ramen","Barber"],"visit":[1,1],"gaze":[0,0],"pace":1.14,"back":1.,"local":true,"pair":0.,"gear":[["box",0]]}}

# 함께 나온 둘. gap: 어깨 사이(m), lag: 뒤로 처지는 만큼, talk: 말수
const TIES := {
	"부부":{"two":[["elder","granny"],["belly","mama"],["belly","skirt"]],"on":["장보기","산책"],"gap":.56,"lag":.28,"talk":.45},
	"모녀":{"two":[["mama","schoolf"],["skirt","schoolf"]],"on":["장보기","구경"],"gap":.52,"lag":0.,"talk":1.},
	"이웃":{"two":[["mama","granny"],["mama","skirt"],["belly","camp"]],"on":["장보기","산책"],"gap":.60,"lag":0.,"talk":1.3},
	"동료":{"two":[["office","office"],["blouse","office"]],"on":["귀갓길","출근길"],"gap":.66,"lag":0.,"talk":.8},
	"친구":{"two":[["schoolf","schoolf"],["schoolf","student"],["student","student"],["dress","blouse"],["tee","tee"]],"on":["하굣길","구경"],"gap":.54,"lag":0.,"talk":1.4},
	"연인":{"two":[["tee","dress"],["camp","dress"]],"on":["구경"],"gap":.46,"lag":0.,"talk":1.}}

# 가게에서 사 들고 나오는 것
const BUYS := {"Butcher":["plastic",0],"Tea":["paper",0],"Sake":["paper",0],"Taiyaki":["paper",0],"Flower":["flowers",6],"Pharmacy":["paper",0],"Oden":["plastic",0],"Skewer":["plastic",0],"Book":["paper",0],"Record":["paper",0],"Dagashi":["plastic",0],"Goldfish":["plastic",0],"Toy":["box",0],"Bag":["box",0],"Curio":["paper",0]}

static func choose(dice: RandomNumberGenerator,hour: int,wet: bool,alive: Dictionary) -> String:
	var best := ""
	var most := -INF
	for id: String in KINDS:
		var w: float = KINDS[id].when[hour]*(.35 if wet and id in ["산책","구경"] else 1.)
		if w<=0.: continue
		var score := log(maxf(dice.randf(),.0001))/w-float(alive.get(id,0))*.06/w      # 무게대로 하나. 지금 많은 볼일은 조금 덜 나온다
		if score>most:
			most = score
			best = id
	return best

## 이 볼일로 함께 나올 둘 [사이, 몸, 몸]들
static func couples(errand: String) -> Array:
	var out := []
	for id: String in TIES:
		if errand in TIES[id].on:
			for two: Array in TIES[id].two: out.append([id,two[0],two[1]])
	return out
