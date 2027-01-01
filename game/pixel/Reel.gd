extends RefCounted
## X 에 올릴 30초 영상. 놀 때 돌아갈 필요가 없으니 컷마다 렌즈·빛·물건을 따로 꾸민다(게임에는 영향 없음).
## 켜기: -- --reel 폴더 컷:장 컷:처음-끝 … (--longer, --gloom 과 함께). 장은 1초에 RATE. 마무리는 tools/pixel/reel.py
## 컷: clock 거리의 시각, fov 화각, take [시각, 눈, 보는 자리], focus 초점 거리(m), depth 초점이 맞는 폭(m), blur 흐림, glow 번짐
const RATE := 30.
const CUTS := {
	# 콘티(2026-12-31): 1인칭과 바깥 카메라가 한 시각 위에서 주고받는다. clock 이 모두 같은 시작에서 이어진다
	"b01":{"clock":49.60,"fov":30.,"focus":6.,"depth":8.,"blur":.03,"glow":.6,"wet":true,"take":[[0.,Vector3(-39.700,1.300,-3.000),Vector3(-34.600,1.800,-2.750)],[3.,Vector3(-39.300,1.500,-2.500),Vector3(-34.300,1.750,-2.150)]],"cast":[{"path":[[0.00,-32.900,.45],[10.00,-23.400,.45]],"clips":[[-3.2000,"nagi_under"],[3.7333,"nagi_shut"],[5.3333,"nagi_folded"]],"own":true,"shade":1,"tint":"3d4a68","lit":.12,"hand":Vector3(0.,1.24,.25)},{"path":[[0.00,-25.2,-1.35],[10.00,-33.7,-1.7]],"clips":[[0.0000,"girl_folded"],[4.2667,"girl_open"],[5.8667,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12},{"path":[[0.00,-19.5,-1.0],[10.00,-29.0,-1.0]],"clips":[[-9.,"coat_walk"]]},{"path":[[0.00,-22.,-.6],[10.00,-12.5,-.6]],"clips":[[-9.,"aunt_walk"]]},{"path":[[0.00,-24.,-.2],[10.00,-14.5,-.2]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-38.0,2.7,-1.5),"ffc08a",1.5,2.8],[Vector3(-36.2,2.35,-1.35),"ffb070",2.6,3.4],[Vector3(-35.2,3.2,-4.6),"ff9c50",1.6,3.6],[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5]]},
	"b02":{"clock":52.60,"fov":48.,"focus":3.,"depth":4.,"blur":.04,"glow":.6,"wet":true,"take":[[0.,Vector3(-34.400,1.050,0.850),Vector3(-26.000,1.900,0.400)],[1.8,Vector3(-31.000,1.450,0.600),Vector3(-22.000,1.800,0.400)],[3.,Vector3(-27.500,1.600,0.450),Vector3(-18.000,1.700,0.400)]],"cast":[{"path":[[-3.00,-32.900,.45],[7.00,-23.400,.45]],"clips":[[-6.2000,"nagi_under"],[0.7333,"nagi_shut"],[2.3333,"nagi_folded"]],"own":true,"shade":1,"tint":"3d4a68","lit":.12,"hand":Vector3(0.,1.24,.25)},{"path":[[-3.00,-25.2,-1.35],[7.00,-33.7,-1.7]],"clips":[[-3.0000,"girl_folded"],[1.2667,"girl_open"],[2.8667,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12},{"path":[[-3.00,-19.5,-1.0],[7.00,-29.0,-1.0]],"clips":[[-9.,"coat_walk"]]},{"path":[[-3.00,-22.,-.6],[7.00,-12.5,-.6]],"clips":[[-9.,"aunt_walk"]]},{"path":[[-3.00,-24.,-.2],[7.00,-14.5,-.2]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5]]},
	"b03":{"clock":55.60,"fov":60.,"focus":4.,"depth":7.,"blur":.03,"glow":.55,"pov":true,"wet":true,"take":[[0.,Vector3(-27.400,1.600,0.450),Vector3(-19.000,1.700,0.400)],[1.2,Vector3(-27.100,1.600,0.800),Vector3(-23.000,1.700,3.400)],[2.2,Vector3(-26.920,1.600,1.600),Vector3(-26.700,1.750,5.000)],[3.,Vector3(-26.880,1.600,2.550),Vector3(-26.850,1.650,6.000)]],"cast":[{"path":[[-6.00,-25.2,-1.35],[4.00,-33.7,-1.7]],"clips":[[-6.0000,"girl_folded"],[-1.7333,"girl_open"],[-0.1333,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12},{"path":[[-6.00,-19.5,-1.0],[4.00,-29.0,-1.0]],"clips":[[-9.,"coat_walk"]]},{"path":[[-6.00,-22.,-.6],[4.00,-12.5,-.6]],"clips":[[-9.,"aunt_walk"]]},{"path":[[-6.00,-24.,-.2],[4.00,-14.5,-.2]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5]]},
	"b04":{"clock":58.60,"fov":44.,"focus":2.7,"depth":2.4,"through":true,"blur":.05,"glow":.45,"wet":true,"inside":true,"take":[[0.0,Vector3(-27.45,1.2,6.7),Vector3(-26.8,1.3,3.0)],[2.25,Vector3(-27.3,1.3,6.45),Vector3(-26.8,1.42,3.0)]],"cast":[{"path":[[0.,-26.88,2.6],[2.25,-26.86,4.62]],"clips":[[0.,"nagi_folded"]],"own":true},{"path":[[-9.00,-25.2,-1.35],[1.00,-33.7,-1.7]],"clips":[[-9.0000,"girl_folded"],[-4.7333,"girl_open"],[-3.1333,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12},{"path":[[-9.00,-19.5,-1.0],[1.00,-29.0,-1.0]],"clips":[[-9.,"coat_walk"]]},{"path":[[-9.00,-22.,-.6],[1.00,-12.5,-.6]],"clips":[[-9.,"aunt_walk"]]},{"path":[[-9.00,-24.,-.2],[1.00,-14.5,-.2]],"clips":[[-9.,"student_walk"]]}]},
	"b05":{"clock":60.10,"fov":58.,"focus":3.4,"depth":3.6,"blur":.04,"glow":.4,"pov":true,"inside":true,"take":[[0.,Vector3(-26.880,1.600,2.750),Vector3(-26.850,1.700,6.400)],[1.0,Vector3(-26.860,1.600,3.500),Vector3(-26.850,1.600,7.500)],[2.,Vector3(-26.880,1.600,4.300),Vector3(-26.600,1.450,8.600)],[3.,Vector3(-27.100,1.600,4.850),Vector3(-26.200,1.420,7.600)]],"cast":[]},
	"b06":{"clock":63.10,"fov":46.,"focus":2.2,"depth":2.6,"blur":.05,"glow":.3,"inside":true,"thin":.26,"take":[[0.0,Vector3(-24.1,1.62,5.55),Vector3(-27.4,1.3,5.2)],[2.25,Vector3(-24.1,1.62,5.65),Vector3(-28.2,1.3,5.2)]],"cast":[{"path":[[0.,-27.2,4.9],[2.25,-29.3,4.9]],"clips":[[0.,"nagi_folded"]],"own":true}],"lamps":[[Vector3(-25.5,1.75,4.75),"ffd0a0",.18,1.8],[Vector3(-24.3,1.2,6.4),"ff7a30",.3,1.8]]},
	"b07":{"clock":65.35,"fov":62.,"focus":3.2,"depth":5.,"blur":.03,"glow":.4,"inside":true,"stairs":true,"take":[[0.,Vector3.ZERO,Vector3.ZERO],[10.6,Vector3.ZERO,Vector3.ZERO]],"cast":[]},
	"b08":{"clock":75.85,"fov":58.,"focus":3.6,"depth":3.6,"blur":.04,"glow":.45,"inside":true,"take":[[0.,Vector3(-27.870,5.600,5.180),Vector3(-27.500,4.900,8.600)],[2.25,Vector3(-27.770,5.500,5.280),Vector3(-27.300,4.750,8.600)]],"cast":[{"path":[[0.,-29.2,9.3],[2.25,-27.7,9.35]],"clips":[[0.,"nagi_folded"]],"own":true,"y":3.5}]},
	"b09":{"clock":78.10,"fov":62.,"focus":5.,"depth":8.,"blur":.03,"glow":.45,"pov":true,"inside":true,"wet":true,"dawn":[1.8,5.2],"take":[[0.0,Vector3(-27.66,5.1,7.7),Vector3(-27.0,5.0,4.2)],[1.3,Vector3(-27.52,5.1,5.95),Vector3(-26.85,4.95,3.2)],[2.1,Vector3(-26.98,5.1,5.3),Vector3(-26.70,4.8,2.2)],[2.8,Vector3(-26.68,5.05,4.72),Vector3(-26.70,4.2,1.0)],[3.75,Vector3(-26.68,4.93,4.22),Vector3(-26.75,1.8,-0.9)]],"cast":[{"path":[[0,-31.5,0.9],[4,-26.7,0.9]],"clips":[[-9.,"coat_walk"]]},{"path":[[0,-11.5,0.9],[4,-16.3,0.9]],"clips":[[-9.,"aunt_walk"]]},{"path":[[0,-30.6,-1.4],[4,-25.8,-1.4]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5]]},
	"b10":{"clock":81.85,"fov":40.,"focus":9.,"depth":10.,"blur":.04,"glow":.6,"wet":true,"dawn":[-1.95,1.45],"take":[[0.0,Vector3(-28.7,2.5,-1.3),Vector3(-26.4,4.75,4.6)],[3.75,Vector3(-37.6,2.0,-1.6),Vector3(-27.4,3.1,3.2)]],"cast":[{"path":[[0.,-26.42,3.86]],"clips":[[0.,"nagi_gaze"]],"turn":3.3,"y":3.5,"waist":.70},{"path":[[-3.75,-31.5,0.9],[0.25,-26.7,0.9]],"clips":[[-9.,"coat_walk"]]},{"path":[[-3.75,-11.5,0.9],[0.25,-16.3,0.9]],"clips":[[-9.,"aunt_walk"]]},{"path":[[-3.75,-23.5,-0.4],[0.25,-18.7,-0.4]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5]]},
	# 시장을 두루 보여 주는 영상(2026-12-31 17:47 사용자: 주인공 없이, 천천히, 만든 것을 다). 거리의 사람은 늘 다니는 행인이다
	"d01":{"row":[4.,40.],"warm":3.2,"clock":49.6,"fov":58.,"focus":9.,"depth":16.,"blur":.02,"glow":.6,"wet":true,"glide":true,"part":1.2,"crowd":{"seed":4,"n":90,"want":[3,7,13],"long":10.5},"take":[[0.,Vector3(4.6,2.75,.7),Vector3(18.,2.85,.35)],[5.,Vector3(8.8,2.7,.6),Vector3(22.,2.75,.35)],[10.,Vector3(13.,2.62,.5),Vector3(26.,2.7,.35)]]},
	"d02":{"clock":49.6,"rain":1.3,"wind":Vector4(.5,.866,4.6,.75),"fov":46.,"focus":4.6,"depth":6.,"blur":.022,"glow":.6,"wet":true,"glide":true,"take":[[0.,Vector3(-18.2,.95,1.9),Vector3(-12.9,.75,-4.6)],[7.5,Vector3(-15.1,.42,-.15),Vector3(-12.2,.62,-4.9)]],"cast":[],"lamps":[[Vector3(-13.4,2.9,-6.6),"9fbcf0",2.6,6.5],[Vector3(-11.0,2.7,-5.6),"ffbe7c",1.3,3.4],[Vector3(-16.6,2.2,-2.6),"ffb068",1.2,3.6],[Vector3(-9.6,2.2,-2.7),"ffa858",1.1,3.6]]},
	"d03":{"clock":49.6,"fov":34.,"focus":2.9,"depth":2.2,"blur":.06,"glow":.7,"wet":true,"glide":true,"take":[[0.,Vector3(-38.6,1.75,-2.0),Vector3(-36.3,1.72,.45)],[7.,Vector3(-33.6,1.75,-1.9),Vector3(-31.0,1.72,.45)]],"cast":[{"path":[[0.,-36.9,.45],[7.,-31.9,.45]],"clips":[[-9.,"aunt_walk"]],"as":["student","ym_mess",0,["",-1]],"brolly":0,"um":"4a6670"},{"path":[[0.,-24.,-1.3],[7.,-29.6,-1.4]],"clips":[[-9.,"coat_walk"]]},{"path":[[0.,-27.,1.6],[7.,-21.8,1.5]],"clips":[[-9.,"student_walk"]]}],"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5]]},
	"d04":{"dry":true,"row":[-15.,8.],"clock":67.6,"fov":56.,"focus":4.5,"depth":6.,"blur":.03,"glow":.5,"wet":true,"glide":true,"part":3.,"crowd":{"seed":5,"n":60,"want":[1,3,6],"long":10.5},"take":[[0.,Vector3(-14.,1.55,-1.8),Vector3(-9.6,1.75,4.2)],[10.5,Vector3(-3.6,1.55,-1.8),Vector3(.8,1.75,4.2)]]},
	"d05":{"free":Rect2(17.,0.,14.,5.),"row":[16.,42.],"clock":76.6,"fov":56.,"focus":4.5,"depth":6.,"blur":.03,"glow":.5,"wet":true,"glide":true,"part":3.,"crowd":{"seed":6,"n":60,"want":[1,3,6],"long":10.5},"take":[[0.,Vector3(18.,1.55,2.5),Vector3(22.4,1.75,-3.4)],[10.5,Vector3(28.6,1.55,2.5),Vector3(33.,1.75,-3.4)]]},
	"d06":{"clock":85.6,"fov":56.,"focus":3.6,"depth":3.6,"blur":.04,"glow":.4,"wet":true,"inside":true,"glide":true,"take":[[0.,Vector3(-27.0,1.72,4.7),Vector3(-26.4,1.5,9.)],[5.8,Vector3(-27.45,1.7,6.6),Vector3(-25.4,1.4,9.4)],[10.5,Vector3(-27.4,1.6,8.0),Vector3(-24.4,1.35,7.4)]]},
	"d07":{"clock":94.6,"thin":.26,"fov":50.,"focus":1.6,"depth":1.1,"blur":.08,"glow":.22,"inside":true,"take":[[0.,Vector3(-25.8,1.5,4.62),Vector3(-24.75,1.38,5.7)],[5.,Vector3(-25.6,1.5,4.6),Vector3(-24.65,1.38,5.7)]],"lamps":[[Vector3(-25.5,1.75,4.75),"ffd0a0",.18,1.8],[Vector3(-24.3,1.2,6.4),"ff7a30",.3,1.8]]},
	"d08":{"clock":99.6,"fov":62.,"focus":3.2,"depth":5.,"blur":.03,"glow":.4,"inside":true,"stairs":true,"bare":true,"take":[[0.,Vector3.ZERO,Vector3.ZERO],[3.6,Vector3.ZERO,Vector3.ZERO]]},
	# 2층에서 드론이 되어 창으로 나가, 낮게 날며 1층을, 떠올라 2층까지
	"d09":{"row":[-27.,34.],"clock":103.2,"fov":60.,"focus":7.,"depth":14.,"blur":.02,"glow":.5,"wet":true,"inside":true,"glide":true,"dawn":[15.5,22.],"part":1.9,"crowd":{"seed":7,"n":60,"want":[1,3,6],"long":24.,"eye":Vector3(-12.,1.6,.4),"to":Vector3(0.,1.4,.4)},"take":[[0.,Vector3(-27.75,5.35,9.6),Vector3(-27.2,4.75,4.2)],[3.3,Vector3(-27.6,5.2,7.2),Vector3(-26.95,4.85,2.)],[5.6,Vector3(-26.98,5.1,4.8),Vector3(-26.5,4.6,-1.)],[7.,Vector3(-26.7,5.0,2.5),Vector3(-23.,3.4,-2.)],[8.5,Vector3(-24.4,2.9,.6),Vector3(-17.,1.1,-1.4)],[10.,Vector3(-20.6,1.5,.3),Vector3(-13.4,.95,-2.6)],[12.6,Vector3(-13.4,1.35,.1),Vector3(-6.6,1.05,3.4)],[15.2,Vector3(-6.,1.35,.7),Vector3(1.,1.0,-2.6)],[17.2,Vector3(-.4,1.6,.4),Vector3(8.6,1.4,.4)],[19.4,Vector3(4.6,4.7,.4),Vector3(14.6,4.0,.4)],[24.,Vector3(11.,5.7,.4),Vector3(22.,4.3,.4)]]},
	# 2층 창으로 나가 거리를 날다가, 솟아오르는 동안 지붕과 2층이 걷혀 단면이 된다
	"d10":{"row":[-27.,44.],"clock":103.2,"fov":60.,"focus":8.,"depth":18.,"blur":.012,"glow":.5,"wet":true,"norain":true,"inside":true,"glide":true,"peek":17.,"part":1.9,"slice":[[0.00,12.],[16.01,12.],[20.39,2.25],[31.80,2.25]],"crowd":{"seed":7,"n":80,"want":[1,4,9],"long":29.,"eye":Vector3(-12.,1.6,.4),"to":Vector3(0.,1.4,.4)},"take":[[0.00,Vector3(-27.75,5.35,9.6),Vector3(-27.2,4.75,4.2)],[3.62,Vector3(-27.6,5.2,7.2),Vector3(-26.95,4.85,2.)],[6.14,Vector3(-26.98,5.1,4.8),Vector3(-26.5,4.6,-1.)],[7.68,Vector3(-26.7,5.0,2.5),Vector3(-23.,3.4,-2.)],[9.32,Vector3(-24.4,2.9,.6),Vector3(-17.,1.1,-1.4)],[10.96,Vector3(-20.6,1.5,.3),Vector3(-13.4,.95,-2.6)],[13.82,Vector3(-13.6,1.45,.2),Vector3(-5.4,1.25,.6)],[16.45,Vector3(-8.6,2.4,.4),Vector3(.6,1.3,.4)],[20.39,Vector3(-.6,8.8,.4),Vector3(8.6,.4,.4)],[31.80,Vector3(27.,9.4,.4),Vector3(36.6,0.,.4)]]},
	# 드론 하나로 끊지 않고(2026-12-31 19:30 사용자): 단면 → 라멘집 앞 → 천을 밀고 1층 → 계단 → 2층 → 창밖 → 동상 → 꽃집 → 비 새는 골목 → 거리 → 카메라 가게의 초점유리
	# fly 는 [때, x, y, z, 보는 쪽(도, 0 은 +x, 90 은 +z), 고개(도)], pace 는 모든 때에 곱하는 수
	"one":{"pace":.88,"row":[-27.,44.],"high":2.75,"warm":1.9,"clock":76.6,"zoom":[[0.,46.],[22.,46.],[29.,56.],[37.,56.],[39.,50.],[45.,58.],[87.,58.],[91.,40.],[92.5,40.],[95.,58.],[146.5,58.],[151.,34.]],"fov":46.,"focus":9.,"depth":18.,"blur":.012,"glow":.5,"wet":true,"inside":true,"glide":true,"drone":true,"peek":17.,"part":1.3,"aside":[[25.,45.,-36.,-19.,-3.],[27.,34.,-46.,-36.,3.2],[78.,97.,-46.,-34.,3.4],[94.,127.,-21.,-8.,-1.7,2.6],[133.,142.,20.,34.,-1.8]],"yard":Vector4(3.3,2.9,4.34,6.5),
		"slice":[[0.,.04],[.3,.04],[3.4,2.25],[16.5,2.25],[19.,5.4],[21.,5.4],[27.,12.]],
		"crowd":{"seed":7,"n":80,"want":[1,4,9],"long":29.,"eye":Vector3(-12.,1.6,.4),"to":Vector3(0.,1.4,.4)},
		"cast":[{"stand":[-39.0,-.35,2.2],"act":"snap","clips":[[0.,""]],"as":["student","ym_mess",0,["",-1]],"brolly":0,"um":"4a6670"},{"stand":[-37.6,-1.25,-.95],"act":"pose","clips":[[0.,""]],"as":["dress","yf_bob",0,["",-1]],"brolly":0,"um":"a8505a"},
			{"stand":[6.4,1.9,1.45],"act":"wave","clips":[[0.,""]],"as":["belly","mm_part",0,["",-1]]},{"stand":[8.0,1.7,-1.6],"act":"wave","clips":[[0.,""]],"as":["skirt","mf_perm",2,["",-1]]},
			{"stand":[17.0,-1.6,2.6],"act":"snap","clips":[[0.,""]],"as":["tee","ym_glass",1,["",-1]]},{"stand":[17.9,-2.5,-.95],"act":"pose","clips":[[0.,""]],"as":["blouse","yf_long",0,["",-1]]}],
		"dim":.3,"lamps":[[Vector3(-38.0,2.9,-.4),"ffc08a",1.3,3.4],[Vector3(-36.2,2.35,-1.35),"ffb070",2.0,3.4],[Vector3(-35.2,3.2,-4.6),"ff9c50",1.6,3.6],[Vector3(-39.6,3.0,-4.2),"7fa6ea",1.6,4.2],[Vector3(-13.4,2.9,-6.6),"9fbcf0",2.6,6.5]],
		"fly":[[0.,22.,10.,0.4,180,-45],[3.,17.5,9.5,0.4,180,-44],[14.5,-13.,9.3,0.2,180,-42],[17.,-18.5,9.2,-1.2,150,-42],[19.5,-23.5,8.8,-2.4,105,-40],[22.,-29.,8.8,-2.2,55,-32],[24.5,-36.,8.,-0.4,14,-20],[27.5,-43.2,4.4,1.3,1,-4],
			[30.,-44.,2.9,1.4,0,1],[33.,-39.,2.6,1.2,0,1],[35.5,-32.6,1.9,-0.6,18,3],[38.,-28.7,1.45,-2.4,76,6],[41.,-27.7,1.5,-2.35,83,6],[43.3,-26.95,1.6,1.,90,2],[45.1,-26.88,1.6,3.2,90,0],[46.2,-26.87,1.6,3.8,90,0],[47.5,-26.86,1.6,4.4,88,-1],[48.4,-26.7,1.6,4.7,72,-4],[50.2,-25.95,1.5,4.68,48,-6],[52.5,-25.65,1.5,4.65,46,-6],[55.,-26.45,1.52,5.9,8,-6],[57.5,-26.5,1.5,6.6,-40,-4],[59.6,-27.3,1.86,6.9,26,-8],[61.5,-27.6,1.9,6.3,80,-6],[63.3,-28.4,1.95,5.1,126,-2],[64.6,-29.1,1.85,4.95,112,6],[65.4,-29.42,1.95,5.35,94,14],[68.,-29.46,4.3,8.1,88,8],[69.2,-29.35,5.05,8.95,62,-4],[71.,-28.85,5.2,9.35,18,-9],[73.,-28.1,5.3,9.3,-32,-11],[75.3,-27.6,5.2,7.2,-82,-8],[77.3,-26.98,5.1,4.9,-82,-10],[79.,-26.9,5.,2.6,-112,-15],
			[80.8,-28.5,3.9,0.9,-165,-10],[83.5,-33.,3.2,1.,-150,-8],[85.8,-37.8,3.4,1.5,-100,-11],[87.8,-41.2,3.,0.,-50,-9],[89.8,-40.7,2.05,-2.5,-10,0],[92.,-39.3,1.75,-2.75,-2,3],[94.,-40.4,1.8,-1.9,2,0],[95.8,-40.2,2.3,.4,2,-3],[98.5,-31.,2.3,0.6,0,-2],
			[102.3,-20.5,2.2,0.4,12,-3],[104.3,-16.6,1.8,1.,50,-4],[106.,-14.85,1.6,2.3,86,-4],[108.,-14.9,1.6,4.6,86,-3],[110.,-14.92,1.6,6.5,55,-5],[112.5,-14.92,1.6,7.4,15,-6],[115.,-14.95,1.6,8.,-40,-3],[117.,-14.95,1.6,7.2,-76,0],
			[119.5,-14.9,1.6,4.4,-86,0],[121.5,-14.6,1.55,2.2,-78,-3],[123.5,-13.7,1.6,1.1,-66,-3],[125.3,-11.8,1.8,.6,-28,-2],[127.5,-8.,2.2,0.2,0,-3],[135.5,21.80,2.2,0.6,4,-3],[137.6,26.80,1.8,1.4,50,-3],[139.2,28.30,1.6,2.5,88,-4],
			[141.,28.20,1.6,4.6,68,-16],[142.8,28.15,0.97,6.1,38,-8],[144.6,28.55,0.74,6.7,-10,-3],[146.6,28.85,0.74,6.7,-62,6],[151.,29.00,0.86,6.3,-68,8]]},
	# 교차 편집판(2026-12-31 20:04 사용자): 드론을 뼈대로 두고 소리와 움직임이 이어지는 자리에서만 넘긴다. like 는 바탕이 되는 컷, 행인은 카메라를 피해 밀지 않고 free 자리만 처음에 비운다
	"e01":{"like":"one","crowd":{"seed":9,"n":120,"want":[2,9,16],"long":8.,"eye":Vector3(2.,1.6,.4),"to":Vector3(-8.,1.4,.4)},"slice":[[0.,2.25],[9.2,2.25],[11.2,5.4],[12.4,5.4],[16.,12.]],"fly":[[0.,4.,8.8,.4,180,-46],[8.5,-15.,9.3,.2,180,-42],[10.3,-20.,9.2,-1.4,146,-42],[12.,-25.,8.9,-2.4,104,-40],[13.6,-31.,10.4,-1.8,52,-38],[15.4,-37.4,8.4,-.4,12,-22],[17.2,-43.,4.3,1.3,1,-4],[19.2,-44.,2.9,1.4,0,1]],"zoom":[[0.,46.],[13.,46.],[18.,56.]]},
	"e02":{"like":"d03","fov":28.,"focus":2.4,"take":[[0.,Vector3(-37.9,1.95,-1.7),Vector3(-36.3,1.9,.45)],[7.,Vector3(-32.9,1.95,-1.6),Vector3(-31.3,1.9,.45)]]},
	"e03":{"like":"one","aisle":[[-42.,-30.,-.7,1.6]],"free":Rect2(-34.,-3.2,10.,6.9),"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-39.5,2.5,1.1,0,1],[2.6,-32.8,1.95,-.6,20,3],[4.8,-28.7,1.5,-2.4,76,6],[7.,-27.9,1.5,-2.3,83,6]],"zoom":[[0.,56.],[4.,50.]]},
	"e04":{"like":"one","free":Rect2(-30.,-3.2,8.,6.9),"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-25.3,1.52,2.9,66,-3],[3.,-24.95,1.52,2.95,72,-3]],"zoom":[[0.,40.],[3.,36.]]},
	"e05":{"like":"one","aisle":[[-30.,-24.,1.4,3.3]],"free":Rect2(-30.,.2,6.5,3.6),"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-26.95,1.6,2.1,90,1],[1.3,-26.88,1.6,3.3,90,0],[2.4,-26.87,1.6,3.9,90,0],[3.6,-26.86,1.6,4.45,86,-1],[4.6,-26.6,1.58,4.72,68,-4],[6.4,-25.8,1.5,4.68,47,-6],[8.2,-25.6,1.55,4.85,50,-6],[9.4,-25.25,1.75,5.4,60,-9],[10.5,-25.05,2.4,6.1,84,-20],[11.6,-24.85,3.3,6.9,136,-40],[12.8,-24.7,4.6,7.3,170,-25],[14.2,-24.8,5.2,7.35,182,-13],[16.,-25.05,5.25,7.3,186,-12]],"zoom":[[0.,58.],[1.,58.]]},
	"e06":{"like":"one","slice":[[0.,12.],[1.,12.]],"fly":[[0.,-27.3,5.15,6.9,-80,-6],[1.8,-26.95,5.1,4.9,-86,-8],[3.2,-26.75,4.9,2.6,-96,-12]],"zoom":[[0.,58.],[1.,58.]]},
	"e07":{"like":"one","free":Rect2(-46.,-3.6,14.,7.5),"focus":2.,"depth":1.4,"blur":.05,"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-37.4,1.7,-1.9,-54,10],[4.,-36.75,1.98,-2.0,-74,3]],"zoom":[[0.,30.],[4.,21.]]},
	"e08":{"like":"one","free":Rect2(-46.,-3.6,14.,7.5),"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-40.7,1.75,-1.9,2,-1],[4.,-41.3,1.85,-.9,-6,-1]],"zoom":[[0.,44.],[4.,48.]]},
	"e09":{"like":"one","slice":[[0.,12.],[1.,12.]],"fly":[[0.,28.15,1.0,6.05,40,-6],[2.5,28.4,.8,6.6,14,-4],[5.5,28.6,.76,6.7,-14,-2]],"zoom":[[0.,52.],[5.,46.]]},
	"e10":{"like":"one","aisle":[[-18.,-11.5,1.4,3.3]],"free":Rect2(-20.,-1.,11.,5.),"slice":[[0.,12.],[1.,12.]],"fly":[[0.,-14.3,.95,2.7,42,-6],[1.8,-14.75,1.35,2.6,76,-4],[3.6,-14.9,1.6,4.6,84,-3],[5.4,-14.92,1.6,6.2,56,-5],[7.,-14.92,1.6,6.9,30,-6]],"zoom":[[0.,44.],[2.,58.]]},
	"e11":{"like":"one","aisle":[[2.,7.5,-.5,1.4]],"slice":[[0.,12.],[1.,12.]],"fly":[[0.,3.2,1.45,.2,24,0],[4.5,4.6,1.45,.3,20,0]],"zoom":[[0.,44.],[4.,42.]]},
	"e12":{"like":"one","focus":2.,"depth":2.,"slice":[[0.,12.],[1.,12.]],"fly":[[0.,28.85,.78,6.6,-64,6],[4.,29.0,.86,6.2,-68,8]],"zoom":[[0.,46.],[4.,24.]]},
	"e13":{"like":"one","aisle":[[11.,26.,-.5,1.3]],"free":Rect2(12.,-2.,12.,4.),"slice":[[0.,12.],[1.4,12.],[4.8,2.25],[8.6,2.25]],"fly":[[0.,25.,1.9,.4,180,0],[2.,21.5,3.6,.4,180,-10],[4.8,14.,8.,.4,180,-38],[8.6,4.,8.8,.4,180,-46]],"zoom":[[0.,56.],[5.,46.]]},
	# 단면: 2층과 지붕을 걷어 1층 가게들을 한눈에
	"cutaway":{"row":[-16.,44.],"clock":76.6,"fov":46.,"focus":13.,"depth":20.,"blur":.008,"glow":.5,"wet":true,"norain":true,"glide":true,"peek":19.,"slice":[[0.,.04],[.5,.04],[4.0,2.25],[16.,2.25]],"crowd":{"seed":6,"n":80,"want":[1,6,14],"long":16.,"eye":Vector3(-2.,1.6,.4),"to":Vector3(8.,1.4,.4)},"take":[[0.,Vector3(-19.,10.6,.4),Vector3(-9.,0.,.4)],[4.,Vector3(-15.5,9.6,.4),Vector3(-5.8,0.,.4)],[16.,Vector3(17.,9.2,.4),Vector3(26.6,0.,.4)]]},
	# 단면을 훑다가 지붕이 닫히는 사이로 내려와 사람 눈높이의 거리가 된다
	"land":{"row":[-16.,44.],"clock":76.6,"fov":46.,"focus":13.,"depth":20.,"blur":.008,"glow":.5,"wet":true,"norain":true,"glide":true,"peek":19.,"part":2.5,"slice":[[0.,.04],[.3,.04],[3.2,2.25],[10.6,2.25],[15.,12.]],"crowd":{"seed":6,"n":80,"want":[1,6,14],"long":21.,"eye":Vector3(-2.,1.6,.4),"to":Vector3(8.,1.4,.4)},"take":[[0.,Vector3(-19.,10.4,.4),Vector3(-9.,0.,.4)],[3.4,Vector3(-14.5,9.5,.4),Vector3(-4.8,0.,.4)],[10.,Vector3(1.,9.2,.4),Vector3(10.6,0.,.4)],[12.2,Vector3(4.6,5.3,.45),Vector3(15.6,1.3,.4)],[14.,Vector3(7.2,2.95,.5),Vector3(20.4,2.5,.35)],[21.,Vector3(14.4,2.62,.5),Vector3(27.6,2.7,.35)]]},
	# 라멘집 한 채가 바닥에서 1층, 2층, 지붕까지 쌓인다
	"stack":{"row":[-30.,-8.],"clock":76.6,"fov":46.,"focus":13.,"depth":20.,"blur":.008,"glow":.5,"wet":true,"norain":true,"glide":true,"peek":19.,"yard":Vector4(3.3,2.9,4.34,6.5),"slice":[[0.00,.04],[.15,.04],[2.09,2.25],[4.05,2.25],[5.89,5.4],[11.04,5.4]],"crowd":{"seed":6,"n":80,"want":[1,6,14],"long":9.,"eye":Vector3(-24.,1.6,.4),"to":Vector3(-30.,1.4,.4)},"take":[[0.00,Vector3(-21.4,8.2,-3.0),Vector3(-26.7,.6,7.4)],[4.91,Vector3(-23.6,8.6,-3.2),Vector3(-26.9,1.2,7.4)],[11.04,Vector3(-27.6,10.2,-4.6),Vector3(-27.0,3.6,7.2)]]},
	# 여는 컷 셋: 비 맞는 동상, 어귀의 아케이드 전경, 천장을 훑으며 안으로
	"folk":{"clock":49.60,"fov":50.,"focus":9.,"depth":14.,"blur":.02,"glow":.55,"wet":true,"take":[[0.,Vector3(-23.6,1.58,-1.3),Vector3(-29.,1.40,.9)],[4.,Vector3(-23.6,1.58,-1.3),Vector3(-29.,1.40,.9)]],"crowd":{"seed":4,"n":90,"want":[3,5,3],"umbrella":3,"long":4}},      # 비 오는 어귀를 드나드는 행인. crowd 의 본보기
	"statue":{"clock":49.6,"fov":30.,"focus":2.9,"depth":1.7,"blur":.07,"glow":.6,"wet":true,"take":[[0.,Vector3(-39.55,1.2,-3.75),Vector3(-36.0,1.78,-3.05)],[3.2,Vector3(-38.95,1.72,-2.35),Vector3(-36.0,1.92,-2.85)]],"cast":[],"lamps":[[Vector3(-38.0,2.7,-1.5),"ffc08a",1.5,2.8],[Vector3(-36.2,2.35,-1.35),"ffb070",2.6,3.4],[Vector3(-35.2,3.2,-4.6),"ff9c50",1.6,3.6],[Vector3(-38.6,3.0,-5.2),"7fa6ea",1.6,4.2]]},
	"mouth":{"clock":49.6,"fov":46.,"focus":12.,"depth":18.,"blur":.03,"glow":.6,"wet":true,"take":[[0.,Vector3(-43.5,.6,1.6),Vector3(-30.,2.75,.2)],[3.6,Vector3(-42.,3.2,1.2),Vector3(-28.,3.45,.2)]],"cast":[],"lamps":[[Vector3(-41.2,1.5,.9),"ffc288",.75,2.9],[Vector3(-39.2,1.9,-2.2),"8fb4f0",1.3,3.4],[Vector3(-37.9,2.3,-1.7),"ffb878",1.2,3.2]]},
	# 시장 안 왼쪽 골목에서 비가 옆으로 새어 들고, 돌 틈부터 젖은 바닥
	# 우산 천에 맞아 튀고, 살을 타고 흘러 살 끝에서 떨어지는 비. 어귀 밖을 걷는 행인을 옆에서 따라간다
	"brolly":{"clock":49.6,"fov":36.,"focus":2.05,"depth":1.5,"blur":.05,"glow":.6,"wet":true,"wind":Vector4(.88,-.475,3.8,.75),"take":[[0.,Vector3(-34.9,1.72,2.15),Vector3(-34.8,1.90,0.)],[5.,Vector3(-38.75,1.96,2.1),Vector3(-39.15,1.86,0.)]],
		"cast":[{"path":[[0.,-34.6,0.],[6.,-39.7,0.]],"clips":[[-9.,"aunt_walk"]],"as":["student","ym_mess",0,["",-1]],"brolly":0,"um":"7d2f34"}],
		"lamps":[[Vector3(-33.6,2.7,-1.6),"ffbe84",1.9,3.8],[Vector3(-36.6,2.8,-1.7),"ffc890",1.9,3.8],[Vector3(-39.6,2.8,-1.6),"ffbe84",1.8,3.8],[Vector3(-36.8,3.4,2.4),"8fb0ea",1.0,4.6]]},
	# 서쪽 어귀의 젖어 드는 바닥
	"door":{"clock":49.6,"fov":46.,"focus":7.,"depth":9.,"blur":.02,"glow":.5,"wet":true,"take":[[0.,Vector3(-37.4,2.6,.9),Vector3(-26.5,.7,.4)],[4.,Vector3(-32.4,1.6,1.3),Vector3(-26.6,.1,-.3)]]},
	"doord":{"like":"door","wet":false},      # 같은 자리의 맑은 저녁(--gloom 없이)
	"leak":{"clock":49.6,"rain":1.3,"wind":Vector4(.5,.866,4.6,.75),"fov":46.,"focus":4.6,"depth":6.,"blur":.022,"glow":.6,"wet":true,"take":[[0.,Vector3(-18.2,.95,1.9),Vector3(-12.9,.75,-4.6)],[5.,Vector3(-15.2,.42,-.1),Vector3(-12.2,.62,-4.9)]],"cast":[],
		"lamps":[[Vector3(-13.4,2.9,-6.6),"9fbcf0",2.6,6.5],[Vector3(-11.0,2.7,-5.6),"ffbe7c",1.3,3.4],[Vector3(-16.6,2.2,-2.6),"ffb068",1.2,3.6],[Vector3(-9.6,2.2,-2.7),"ffa858",1.1,3.6]]},
	"roof":{"clock":49.6,"fov":52.,"focus":14.,"depth":26.,"blur":.02,"glow":.5,"wet":true,"take":[[0.,Vector3(-28.7,1.2,.4),Vector3(-19.9,5.0,.4)],[2.4,Vector3(-26.1,2.1,.4),Vector3(-15.,4.5,.4)]],"cast":[]},
	# 닫는 컷: 지붕 밑에서 비 오는 바깥을 내다본다. 한 사람이 우산을 펴며 나간다
	"out":{"clock":49.6,"rain":1.6,"fov":40.,"focus":6.5,"depth":5.,"blur":.06,"glow":.6,"wet":true,"take":[[0.,Vector3(-22.6,.55,.9),Vector3(-36.,2.0,-.3)],[3.4,Vector3(-23.6,.75,.9),Vector3(-36.,2.15,-.3)]],
		"cast":[{"path":[[0.,-28.2,-.35],[6.,-33.3,-.5]],"clips":[[0.,"girl_folded"],[.5333,"girl_open"],[2.1333,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12}],
		"lamps":[[Vector3(-26.4,1.7,-2.3),"ffa24a",2.0,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.0,4.5],[Vector3(-31.4,2.8,.8),"8fb0ea",1.8,5.5],[Vector3(-37.,3.,-1.6),"ffb070",1.6,4.5]]},
	# 빗속의 우산. 등 뒤에서 낮게 따라간다. 우산은 다음 컷에서 접혀 있다(등 뒤에서 접으면 고깔처럼 보임). 마주 오던 사람은 나가면서 편다
	"rain":{"clock":49.6,"fov":34.,"focus":6.2,"depth":5.,"blur":.065,"glow":.7,"wet":true,"take":[[0.,Vector3(-38.1,.42,1.05),Vector3(-25.6,2.35,.45)],[5.2,Vector3(-33.6,.62,1.0),Vector3(-21.1,2.55,.45)]],
		"cast":[{"path":[[0.,-32.0,.45],[6.,-26.3,.45]],"clips":[[0.,"nagi_under"],[2.6667,"nagi_shut"],[4.2667,"nagi_folded"]],"own":true,"shade":1,"tint":"3d4a68","lit":.12},
			{"path":[[0.,-26.6,-1.55],[6.,-31.7,-1.7]],"clips":[[0.,"girl_folded"],[1.6,"girl_open"],[3.2,"girl_under"]],"own":true,"shade":1,"tint":"85735e","lit":.12},
			{"path":[[0.,-28.4,2.7]],"clips":[[0.,"suit_idle"]],"turn":-1.2}],
		"lamps":[[Vector3(-32.2,1.9,.9),"f0dcc8",1.2,5.5],[Vector3(-28.6,2.2,2.7),"ff5a30",1.0,3.6],[Vector3(-26.4,1.7,-2.3),"ffa24a",2.4,4.5],[Vector3(-25.2,1.7,2.9),"ffa850",2.2,4.5],[Vector3(-20.,2.,-1.8),"ffb060",2.,5.],[Vector3(-35.2,3.0,-.9),"8fb0ea",2.0,5.5],[Vector3(-31.4,3.2,2.1),"f4dcc0",1.0,3.8],[Vector3(-37.5,3.,3.2),"7fa6e0",.9,5.]]},
	# 라멘집 앞에 멈춰 올려다본다. 길 건너에서 천천히 다가간다
	"front":{"clock":60.,"fov":42.,"focus":5.6,"depth":3.2,"blur":.07,"glow":.5,"shut":true,"take":[[0.,Vector3(-28.3,1.28,-2.75),Vector3(-27.5,1.98,4.2)],[4.2,Vector3(-27.3,1.36,-2.0),Vector3(-26.95,2.02,4.2)]],
		"cast":[{"path":[[0.0,-30.079,1.35],[2.133,-28.02,1.49],[2.275,-27.889,1.49],[2.417,-27.795,1.49],[2.558,-27.739,1.49],[2.7,-27.72,1.49]],"clips":[[0.,"nagi_folded"],[2.131,"nagi_stop"],[2.698,"nagi_gaze"]],"turn":.12,"own":true}],
		"lamps":[[Vector3(-27.1,2.35,3.1),"ffb064",1.1,3.2],[Vector3(-28.35,2.3,3.2),"ff8a4a",.35,2.],[Vector3(-25.1,2.3,3.2),"ff5a30",1.1,2.4],[Vector3(-28.6,1.9,-.1),"ffbe84",1.1,3.2],[Vector3(-29.8,2.8,.6),"7ea2e0",1.0,4.]]},
	# 내 눈으로 천을 걷고 들어간다
	"enter":{"clock":31.,"fov":58.,"focus":3.4,"depth":3.6,"blur":.04,"glow":.4,"pov":true,"inside":true,"take":[[0.,Vector3(-26.95,1.6,1.9),Vector3(-26.85,1.75,5.6)],[1.0,Vector3(-26.88,1.6,3.0),Vector3(-26.85,1.62,7.)],[2.0,Vector3(-26.85,1.6,4.05),Vector3(-26.8,1.5,8.)],[3.2,Vector3(-26.9,1.6,4.66),Vector3(-26.4,1.42,8.6)]]},
	"flags":{"clock":49.6,"fov":31.,"focus":22.,"depth":44.,"blur":.02,"take":[[0.,Vector3(-31.4,1.5,.4),Vector3(-16.4,4.05,.4)],[4.,Vector3(-30.,1.5,.4),Vector3(-15.,4.05,.4)]],"lamps":[[Vector3(-20.5,4.6,.4),"ffd6a0",1.5,6.],[Vector3(.4,4.6,.4),"ffd6a0",1.8,6.],[Vector3(21.4,4.6,.4),"ffd6a0",1.8,6.]]},
	"street":{"clock":49.6,"fov":24.,"focus":16.,"depth":9.,"blur":.08,"take":[[0.,Vector3(-39.,1.35,.9),Vector3(-10.,2.2,.4)],[4.,Vector3(-37.,1.35,.9),Vector3(-9.,2.2,.4)]]},
	"ramen":{"clock":31.,"fov":46.,"focus":6.,"depth":3.,"blur":.09,"take":[[0.,Vector3(-28.6,1.25,-2.7),Vector3(-27.6,1.95,4.2)],[4.,Vector3(-26.2,1.25,-2.7),Vector3(-26.4,1.95,4.2)]]},
	"noodle":{"clock":32.05,"thin":.26,"fov":50.,"focus":1.6,"depth":1.1,"blur":.08,"glow":.22,"take":[[0.,Vector3(-25.8,1.5,4.62),Vector3(-24.75,1.38,5.7)],[4.,Vector3(-25.6,1.5,4.6),Vector3(-24.65,1.38,5.7)]],"lamps":[[Vector3(-25.5,1.75,4.75),"ffd0a0",.18,1.8],[Vector3(-24.3,1.2,6.4),"ff7a30",.3,1.8]]},
	"bowl":{"clock":32.,"fov":44.,"focus":1.7,"depth":1.2,"blur":.09,"glow":.5,"take":[[0.,Vector3(-26.45,1.5,6.7),Vector3(-24.95,1.40,5.2)],[4.,Vector3(-26.4,1.5,6.4),Vector3(-24.9,1.40,5.1)]],"lamps":[[Vector3(-25.5,2.0,5.4),"ffb868",.6,2.2],[Vector3(-24.6,1.6,4.5),"7ea2dc",.7,2.2]]},
	"counter":{"clock":34.,"fov":42.,"focus":2.6,"depth":1.6,"blur":.1,"take":[[0.,Vector3(-27.5,1.5,7.6),Vector3(-25.6,1.35,5.6)],[4.,Vector3(-27.4,1.5,7.2),Vector3(-25.6,1.35,5.4)]]},
	"upstairs":{"clock":40.,"fov":58.,"focus":3.6,"depth":3.6,"blur":.05,"glow":.45,"ease":true,"take":[[0.,Vector3(-27.87,4.95,5.18),Vector3(-27.02,5.65,8.60)],[3.2,Vector3(-27.77,5.50,5.28),Vector3(-26.97,4.75,8.60)]]},
	"taiyaki":{"clock":25.,"fov":38.,"focus":1.9,"depth":1.,"blur":.1,"take":[[0.,Vector3(-20.4,1.5,-1.7),Vector3(-19.2,1.12,-3.7)],[3.,Vector3(-19.9,1.45,-1.8),Vector3(-19.1,1.12,-3.7)]]},
	"skewer":{"clock":16.,"fov":33.,"focus":2.5,"depth":1.5,"blur":.10,"glow":.4,"sparks":Vector3(16.35,1.12,4.25),"take":[[0.,Vector3(17.75,1.42,1.95),Vector3(16.45,1.38,4.3)],[4.,Vector3(17.35,1.42,2.1),Vector3(16.4,1.38,4.3)]],"lamps":[[Vector3(16.35,1.35,3.95),"ff7a2c",.22,1.6],[Vector3(18.3,2.3,2.0),"7a9ad0",1.0,2.6]]},
	"book":{"clock":30.,"fov":52.,"focus":5.,"depth":3.,"blur":.06,"take":[[0.,Vector3(13.9,1.6,-4.4),Vector3(14.4,1.4,-7.6)],[3.,Vector3(13.9,1.6,-5.),Vector3(14.5,1.3,-7.6)]]},
	"sunset":{"clock":47.,"fov":40.,"focus":10.,"depth":8.,"blur":.07,"take":[[0.,Vector3(-14.,.7,.8),Vector3(-34.,2.7,.6)],[5.,Vector3(-15.,.9,.8),Vector3(-34.,2.9,.6)]]},
	"after":{"clock":49.6,"fov":34.,"focus":9.,"depth":7.,"blur":.09,"take":[[0.,Vector3(-44.,.42,.7),Vector3(-30.,2.15,.45)],[4.,Vector3(-42.6,.46,.7),Vector3(-29.,2.1,.45)]]}}

# 편집판의 컷은 edit.json 에 적는다. 소리(tools/pixel/score_cut.py)와 잇기(tools/pixel/cut.py)도 같은 표를 읽는다
static func table() -> Dictionary:
	var out := CUTS.duplicate()
	for file: String in ["edit","edit_shops","edit_stills"]:
		if FileAccess.file_exists("res://pixel/%s.json"%file): out.merge(JSON.parse_string(FileAccess.get_file_as_string("res://pixel/%s.json"%file)).cuts,true)
	return out

# 매듭 [때, 값] 을 되튀지 않게 부드럽게 잇는다. 카메라의 빠르기(ramp)와 세상의 빠르기(time)에 쓴다
static func ease_(k: Array,t: float) -> float:
	if t<=k[0][0]: return k[0][1]
	if t>=k[-1][0]: return k[-1][1]
	var i := 0
	while t>k[i+1][0]: i += 1
	var s := func(j: int) -> float: return (k[j+1][1]-k[j][1])/(k[j+1][0]-k[j][0]) if j>=0 and j<k.size()-1 else 0.
	var m := func(j: int) -> float:
		if j==0: return s.call(0)
		if j==k.size()-1: return s.call(j-1)
		var a: float = s.call(j-1)
		var b: float = s.call(j)
		return 2.*a*b/(a+b) if a*b>0. else 0.
	var h: float = k[i+1][0]-k[i][0]
	var u: float = (t-k[i][0])/h
	return k[i][1]*(1.+2.*u)*(1.-u)*(1.-u)+h*m.call(i)*u*(1.-u)*(1.-u)+k[i+1][1]*u*u*(3.-2.*u)+h*m.call(i+1)*u*u*(u-1.)

# 여러 값을 한 줄에 적은 매듭 [때, 값, 값 …]
static func keys_(k: Array,t: float,n: int) -> float: return ease_(k.map(func(q: Array) -> Array: return [q[0],q[n]]),t)

# 영상 속의 영상. {"cut":찍어 둔 컷, "at":[x,y,z] 한가운데(세계 좌표), "yaw":앞면이 보는 쪽(도, fly 와 같은 식), "tilt":위로 젖힌 도, "size":[너비,높이], "from":그 컷의 몇 초부터, "start":이 컷의 몇 초에 틀기 시작하는지, "still":멈춘 장, "loop":되풀이 길이}
var screens_ := []
func hang(town: Control,cut: Dictionary) -> void:
	for k: Array in screens_: k[0].queue_free()
	screens_ = []
	for n: Node3D in town.cast:      # away: 이 컷에서 자리를 비울 사람(동작 이름)
		var gone: bool = n.get_meta("clip","") in cut.get("away",[])
		if gone!=n.get_meta("gone",false): n.position.y += -40. if gone else 40.; n.set_meta("gone",gone)
	for k: Dictionary in cut.get("screens",[]):
		var node := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(k.size[0],k.size[1])
		node.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = load("res://pixel/film.gdshader")
		for title: String in ["bright","turned","tube_","pale"]: if k.has(title) and not k[title] is Array: mat.set_shader_parameter(title,k[title])
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.street.add_child(node)
		var a := deg_to_rad(k.yaw)
		var b := deg_to_rad(k.get("tilt",0.))
		node.look_at_from_position(Vector3(k.at[0],k.at[1],k.at[2]),Vector3(k.at[0],k.at[1],k.at[2])-Vector3(cos(a)*cos(b),sin(b),sin(a)*cos(b)))
		screens_.append([node,mat,k,-1,null])
func show_(folder: String,t: float,hop: int) -> void:
	for s: Array in screens_:
		var k: Dictionary = s[2]
		var u: float = maxf(t-k.get("start",0.),0.)
		if k.has("loop"): u = fposmod(u,k.loop)
		if k.has("still"): u = 0.
		var n := int((u+k.get("from",0.)+k.get("still",0.))*RATE+.01)
		n -= n%hop
		while n>0 and not FileAccess.file_exists("%s/%s_%04d.png"%[folder,k.cut,n]): n -= 1
		if k.has("mosaic"):
			var wide := 0.
			for g: Array in k.mosaic: if t>=g[0]: wide = g[1]
			s[1].set_shader_parameter("mosaic",wide)
		if k.has("bright") and k.bright is Array: s[1].set_shader_parameter("bright",ease_(k.bright,t))
		if k.has("pale") and k.pale is Array: s[1].set_shader_parameter("pale",ease_(k.pale,t))
		if k.has("show"): s[0].visible = t>=k.show      # 이때부터 보인다
		if n==s[3]: continue
		s[3] = n
		var im := Image.load_from_file("%s/%s_%04d.png"%[folder,k.cut,n])
		if im==null: continue
		if s[4]==null: s[4] = ImageTexture.create_from_image(im)
		else: s[4].update(im)
		s[1].set_shader_parameter("film",s[4])

# 장난감 가게 2층의 상에 놓이는 시장 모형. 진짜 시장의 모양을 그대로 40분의 1로 줄여 앉히므로, 내려가다 진짜로 바뀌어도 이음새가 없다
const MINI := 1./40.
static func small() -> Transform3D: return Transform3D(Basis(Vector3.UP,PI*.5).scaled(Vector3.ONE*MINI),Vector3(-.76,3.79,-4.98))*Transform3D(Basis.IDENTITY,Vector3(42.,0.,-.4))
var mini_: Node3D
func shrink_(town: Control) -> void:
	if mini_: return
	mini_ = Node3D.new()
	var to := small()
	var list := []
	for node: Node in town.street.find_children("*","MeshInstance3D",true,false):
		var m := node as MeshInstance3D
		if m.mesh==null or m in town.cast or town.passers and town.passers.is_ancestor_of(m) or not m.is_visible_in_tree() or m.is_queued_for_deletion(): continue
		var box: AABB = m.global_transform*m.get_aabb()
		if box.end.x<-43. or box.position.x>41. or box.position.z<-13. or box.end.z>14. or box.size.x>90. or box.size.z>40.: continue
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader.resource_path.get_file() in ["steam.gdshader","mote.gdshader","rain.gdshader","sheen.gdshader","passer.gdshader","film.gdshader"]: continue
		list.append(m)
	town.street.add_child(mini_)
	for m: MeshInstance3D in list:
		var k := MeshInstance3D.new()
		k.mesh = m.mesh
		k.material_override = m.material_override
		for i in m.get_surface_override_material_count(): k.set_surface_override_material(i,m.get_surface_override_material(i))
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.layers = 2048
		mini_.add_child(k)
		k.global_transform = to*m.global_transform
		for title: String in ["fold","mist","cell_at"]:
			var v: Variant = m.get_instance_shader_parameter(title)
			if v!=null: k.set_instance_shader_parameter(title,v)
	for i in 13:      # 지붕 밑의 등
		var l := OmniLight3D.new()
		l.light_color = Color("ffc890")
		l.light_energy = .16
		l.omni_range = .16
		l.light_cull_mask = 2048
		l.light_volumetric_fog_energy = 0.
		mini_.add_child(l)
		l.global_position = to*Vector3(-27.+i*5.4,3.4,.4)
	print("모형 조각 ",list.size())

# 카메라 길을 미리 훑어 보일 사람을 모두 올려 둔다. 멀리서만 보이는 사람은 작은 그림으로
func muster(town: Control,cut: Dictionary,first: int,last: int) -> void:
	var near_ := {}
	var high_: float = town.get_viewport().get_visible_rect().size.y
	for i in range(first,last+4,4):
		aim(town,cut,maxf(ease_(cut.ramp,i/RATE) if cut.has("ramp") else i/RATE,0.))
		town.eye.force_update_transform()
		for node: MeshInstance3D in town.cast:
			if node.get_parent()==town.street or cut.has("shop") and not town.shop_of(cut.shop).is_ancestor_of(node): continue
			var at := node.global_position+Vector3(0,.9,0)
			var d: float = at.distance_to(town.eye.position)
			if d>60. or town.eye.to_local(at).z>1.: continue
			var side: Vector3 = town.eye.basis.x
			if d<3. or town.eye.is_position_in_frustum(at) or town.eye.is_position_in_frustum(at-side) or town.eye.is_position_in_frustum(at+side) or town.eye.is_position_in_frustum(at+town.eye.basis.y) or town.eye.is_position_in_frustum(at-town.eye.basis.y):
				near_[node] = minf(near_.get(node,INF),d*tan(deg_to_rad(town.eye.fov*.5)))
	var best := {}
	for node: MeshInstance3D in near_: best[node.get_meta("clip")] = minf(best.get(node.get_meta("clip"),INF),near_[node])
	var was: Dictionary = town.shrink
	town.shrink = {}
	for clip: String in best:
		var c: Array = town.people.clips[clip]
		var fine: float = float(town.people.ppm)*(c[7] if c.size()>7 else 1.)      # 1m 의 그림 점과 화면 점을 견준다
		var over := fine/maxf(high_/(2.*maxf(best[clip],.3)),1.)
		town.shrink[clip] = 8 if over>10. else 4 if over>5. else 2 if over>2.5 else 1
		if was.get(clip,1)!=town.shrink[clip]: town.skins.erase("p_"+clip)
	for node: MeshInstance3D in town.cast: if node.get_parent()!=town.street and (not near_.has(node) or was.get(node.get_meta("clip"),1)!=town.shrink[node.get_meta("clip")]):
		if node.get_meta("worn","")!="": town.skins.erase("p_"+node.get_meta("worn"))
		node.material_override = null
		node.mesh = null
		node.set_meta("worn","")
	town.keep = near_
	print("올린 사람 ",near_.size()," 동작 ",best.size()," 줄인 정도 ",town.shrink.values().count(1)," ",town.shrink.values().count(2)," ",town.shrink.values().count(4)," ",town.shrink.values().count(8))

func aim(town: Control,cut: Dictionary,t: float) -> void:
	var take: Array = cut.take
	var k := 0
	while k<take.size()-2 and t>take[k+1][0]: k += 1
	var u := smoothstep(0.,1.,clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)) if cut.get("ease",false) else clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)
	town.eye.fov = cut.fov
	if cut.has("zoom"):
		var z: Array = cut.zoom
		var j := 0
		while j<z.size()-2 and t>z[j+1][0]: j += 1
		town.eye.fov = lerpf(z[j][1],z[j+1][1],smoothstep(z[j][0],z[j+1][0],t))
	if mitt: mitt.visible = false
	if cut.has("near"): town.eye.near = ease_(cut.near,t)
	if cut.has("stairs"):
		climb(town,t)
		return
	if cut.get("glide",false):      # 흔들림 없이 미끄러지는 카메라. 매듭 사이는 둥글게, 양 끝은 천천히
		var film: GDScript = load("res://pixel/Film.gd")
		var m := maxi(k-1,0)
		var n := mini(k+2,take.size()-1)
		var tape_: RefCounted = film.new()
		town.eye.position = tape_.spline(take[m][1],take[k][1],take[k+1][1],take[n][1],take[m][0],take[k][0],take[k+1][0],take[n][0],t)
		town.eye.look_at(tape_.spline(take[m][2],take[k][2],take[k+1][2],take[n][2],take[m][0],take[k][0],take[k+1][0],take[n][0],t))
		if cut.has("roll"): town.eye.rotate_object_local(Vector3.FORWARD,deg_to_rad(ease_(cut.roll,t)))
		return
	if cut.get("pov",false):      # 걷는 눈: 매듭을 둥글게 잇고 걸음마다 조금 오르내린다
		var tape: RefCounted = load("res://pixel/Film.gd").new()
		tape.lens = cut.fov
		tape.place(town,take,t)
		return
	town.eye.position = take[k][1].lerp(take[k+1][1],u)
	town.eye.look_at(take[k][2].lerp(take[k+1][2],u))

# 라멘집 계단 열다섯 단을 자르지 않고 오르는 눈(사용자 2026-12-31 "올라가는 모션을 빼지 말라고"). 한 단에 .52초.
# 발을 디디면 조금 가라앉았다가 밀어 올리고, 좌우로 무게가 옮고, 도는 자리에서는 고개가 몸보다 먼저 간다
const TREAD := .52
const TURN_IN := 1.3
func climb(town: Control,t: float) -> void:
	var q := clampf((t-TURN_IN)/TREAD,0.,15.)
	var p := q-floorf(q)
	var ease_ := smoothstep(0.,1.,clampf(t/TURN_IN,0.,1.))
	var off := smoothstep(0.,1.,clampf((t-TURN_IN-15.*TREAD)/1.3,0.,1.))
	var on := 1. if q>0. and q<15. else 0.
	var at := Vector3(lerpf(-29.15,-29.48,ease_),1.6,lerpf(4.86,5.15,ease_))
	at.z += .25*(floorf(q)+lerpf(p,smoothstep(0.,1.,p),.45))
	at.y += 3.5/15.*(floorf(q)+smoothstep(.14,.92,p))-.030*sin(PI*clampf(p/.34,0.,1.))*on
	at.x += .026*sin(PI*q)*on
	at += Vector3(.42,0,.42)*off
	at.y += .014*sin(t*TAU*1.8)*(1.-on)
	var turn := lerpf(-1.25,0.,smoothstep(0.,.95,t))+1.95*smoothstep(TURN_IN+13.4*TREAD,TURN_IN+15.*TREAD+1.2,t)
	var lift := .30*smoothstep(.1,.8,t)-.20*smoothstep(1.2,2.4,t)+.12*smoothstep(4.2,5.6,t)-.24*smoothstep(7.2,9.0,t)      # 위를 한 번 보고, 디딜 단을 보고, 끝에서 방을 본다
	lift += .012*sin(TAU*(p-.1))*on
	town.eye.position = at
	town.eye.basis = Basis.looking_at(Vector3(sin(turn)*cos(lift),sin(lift),cos(turn)*cos(lift)))*Basis(Vector3.BACK,.009*sin(PI*q)*on)
	if not now_.get("bare",false): rail(town,at,q,t)

# 난간을 짚는 오른손. 두 단에 한 번 앞을 새로 쥐고, 쥔 동안에는 그 자리에 있어 몸이 손을 지나간다
var mitt: MeshInstance3D
func rail(town: Control,at: Vector3,q: float,t: float) -> void:
	if mitt==null:
		var size_in: Vector2 = town.extent("hand")/Vector2(4,1)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		town.face("hand",Vector3(-size_in.x*.5,.125,0),Vector3.RIGHT,Vector3.DOWN,size_in,Vector2.ZERO,tool,Vector2i.ONE,true)
		mitt = MeshInstance3D.new()
		mitt.mesh = tool.commit()
		mitt.material_override = town.skin("hand")
		mitt.layers = 4|8|16
		mitt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mitt.extra_cull_margin = 1.
		town.stage.add_child(mitt)
	const AHEAD := .80
	var lap := minf(floorf(q/2.),5.)
	var c := q/2.-lap
	var go := smoothstep(.70,1.,c) if lap<5. else 0.      # 여섯째로 쥔 자리가 마지막. 그다음은 기둥이라 손을 뗀다
	var z := 5.15+.5*(lap+go)+AHEAD
	var far := smoothstep(TURN_IN-.45,TURN_IN,t)*(1.-smoothstep(11.1,12.1,q))      # 처음에 뻗고, 위의 기둥에 닿기 전에 떼어 내린다
	var grip := Vector3(-29.89,.92+(z-5.3)*.972+.03+.07*sin(PI*go)*(1. if go<1. else 0.),z)
	var elbow := at+Vector3(-.25,-.52,.04)
	grip = (elbow+Vector3(-.05,-.35,.1)).lerp(grip,far)
	var up := (grip-elbow).normalized()
	var face_ := (at+Vector3(0,.15,-.1)-grip)
	face_ = (face_-up*face_.dot(up)).normalized()
	mitt.visible = far>.02
	mitt.global_transform = Transform3D(Basis(up.cross(face_),up,face_),grip+face_*.03)
	mitt.set_instance_shader_parameter("cell_at",Vector2(1 if (go>.05 and go<.9) or far<.9 else 3,0))

func lens(town: Control,cut: Dictionary) -> void:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = cut.focus+cut.depth*.5
	a.dof_blur_far_transition = cut.depth*1.5
	a.dof_blur_near_enabled = true
	a.dof_blur_near_distance = maxf(cut.focus-cut.depth*.5,.1)
	a.dof_blur_near_transition = cut.depth*.5
	a.dof_blur_amount = cut.blur
	town.eye.attributes = a
	town.mood.glow_intensity = cut.get("glow",.55)

# 컷마다 세우는 것: 우산 든 사람, 등, 웅덩이, 불티
var set_: Node3D
var actors: Array = []
var now_: Dictionary      # 지금 찍는 컷
func dress(town: Control,cut: Dictionary) -> void:
	if set_: set_.queue_free()
	for a: Array in actors:
		town.cast.erase(a[0])
		a[0].queue_free()
	actors = []
	set_ = Node3D.new()
	town.stage.add_child(set_)
	for shop in town.shops: for node in shop.cloths: if "guest" in node: node.guest = Vector3.INF
	for f in guests: town.passers.drop(f[0])
	guests = []
	for k: Dictionary in cut.get("cast",[]):
		var as_: Array = k["as"] if k.has("as") else GUESTS.get(k.clips[0][1],[])
		if as_ and town.passers:      # 장마철 옷의 새 행인(Passers.gd)이 같은 길을 걷는다
			town.passers.dice.seed = hash(as_)      # 나눠 찍어도 같은 사람이 같은 머리색과 가방을 든다
			var f: RefCounted = town.passers.place(as_[0],as_[1],as_[2],as_[3].duplicate(),Vector2.ZERO,0.)
			f.puppet = true
			if k.has("brolly"):      # 편 우산을 쥔 손(0 은 +x 쪽)
				f.gear[k.brolly] = "furled"
				f.held[k.brolly] = 0
				f.shade = true
				f.fold = 23. if k.has("open") else 0.
				f.set_meta("um",k.get("um","3d4a68"))
				f.brolly = Brolly.make(town,String(f.get_meta("um")),1.6)
				town.passers.add_child(f.brolly[0])
			guests.append([f,k])
			continue
		var node: MeshInstance3D = town.actor(k.clips[0][1],Vector3(k.path[0][1],0,k.path[0][2]),0.)
		var brolly: Array = Brolly.make(town,k.tint,1.+k.lit*5.) if k.has("shade") else []
		if brolly: set_.add_child(brolly[0])
		actors.append([node,k,brolly,tread()])
	var warm: Array = cut.get("lamps",[]).duplicate()
	if cut.has("row"):      # 시장 안쪽 길가에 번갈아 놓는 가게 불빛 [어디부터, 어디까지]
		var x: float = cut.row[0]
		var side := 0
		while x<cut.row[1]:
			warm.append([Vector3(x,cut.get("high",2.1),[3.1,-2.3][side]),["ffa858","ffc284"][side],cut.get("warm",2.4),5.8])
			x += 3.4
			side = 1-side
	for k: Array in warm:
		var l := OmniLight3D.new()
		l.position = k[0]
		l.light_color = Color(k[1])
		l.light_energy = k[2]
		l.omni_range = k[3]
		l.light_volumetric_fog_energy = .8
		set_.add_child(l)
	if cut.has("train") and town.village and "train" in town.village and town.village.train: town.village.train.call_at(cut.clock+cut.train)      # 그 시각에 전철 머리가 동상 뒤를 지난다
	if town.passers:
		town.passers.off = cut.has("cast") and not cut.has("crowd")
		if cut.has("cast"):
			for f in town.passers.folk.duplicate():
				if not guests.any(func(g: Array) -> bool: return g[0]==f): town.passers.drop(f)
		if squall: town.set_meta("wind",squall)
	if cut.has("cast"):
		for w: Node3D in town.walkers:
			w.set_meta("lane",80.)
			w.position.z = 80.      # 늘 다니던 사람은 이 컷에서 비켜 둔다
	for mat: ShaderMaterial in town.threads:
		mat.set_shader_parameter("neon",0.)
		if mat.get_shader_parameter("kind")==1: mat.set_shader_parameter("tint",Color("a9bdd6"))
		mat.set_shader_parameter("spare",.78)
		if mat.get_shader_parameter("kind")!=0: mat.set_shader_parameter("dry",0. if cut.get("wet",false) else 1.)
	if cut.get("wet",false): puddles(town)
	pour(town,cut)
	if bead_: bead_.visible = false
	if phone_: phone_.queue_free()
	phone_ = null
	if cut.has("phone"): hold_phone(town,cut.phone)
	if cut.has("soak") and squall:
		for node: Node in town.find_children("*","MeshInstance3D",true,false):
			if (node as MeshInstance3D).material_override==town.skins.get("clay_"+cut.soak): squall.soak(node)
	for node: Node in town.find_children("*","MeshInstance3D",true,false):      # 동상과 바위도 비에 젖는다
		var m: Material = (node as MeshInstance3D).material_override
		if m is ShaderMaterial and m.shader.resource_path.ends_with("clay.gdshader") and node.get_parent()!=phone_: m.set_shader_parameter("wet",1.)
	for shop in town.shops:
		shop.hold = 0. if cut.get("shut",false) else -1.
		if cut.get("inside",false) and shop.trade=="ramen":      # 천 밑으로 납작한 그림 말고 진짜 방이 보이게
			shop.hold = 1.
			shop.gap = 1.
			shop.spread = 1.
			shop.set_meta("clear",.09)
	if cut.has("thin"):      # 김이 렌즈를 덮는 컷은 옅게
		for shop in town.shops: for node: Node in shop.find_children("*","MeshInstance3D",true,false):
			var mat: Material = (node as MeshInstance3D).material_override
			if mat is ShaderMaterial and mat.shader.resource_path.ends_with("steam.gdshader"): mat.set_shader_parameter("thick",cut.thin)
	if cut.has("sparks"):
		sparks(cut.sparks)
		for shop in town.shops:
			if shop.trade=="skewer": for m: ShaderMaterial in shop.smoke: m.set_shader_parameter("thick",.45)

# 손에 든 폰 {"at":[x,y,z] 화면 한가운데, "yaw":화면이 보는 쪽, "size":[너비,높이]}. 화면의 그림은 screens 가 얹는다
var phone_: Node3D
func hold_phone(town: Control,k: Dictionary) -> void:
	phone_ = Node3D.new()
	town.street.add_child(phone_)
	var a := deg_to_rad(k.yaw)
	var at := Vector3(k.at[0],k.at[1],k.at[2])
	phone_.look_at_from_position(at,at-Vector3(cos(a),0,sin(a)))
	for part: Array in [[Vector3(k.size[0]+.026,k.size[1]+.010,.009),Vector3(0,0,-.0056),"15161b"],[Vector3(k.size[0]+.030,k.size[1]+.014,.005),Vector3(0,0,-.0062),"8d8f98"]]:
		var bit := MeshInstance3D.new()
		bit.mesh = BoxMesh.new()
		bit.mesh.size = part[0]
		bit.position = part[1]
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(part[2])
		m.roughness = .45
		bit.material_override = m
		phone_.add_child(bit)
	var paint := PackedColorArray()
	for i in 18: paint.append(Color(["b98262","9c694d","6b4636"][i%3]))
	var w: float = k.size[0]*.5
	var h: float = k.size[1]*.5
	# 오른손: 앞으로 넘어온 엄지, 뒤를 받친 손바닥, 뒤에서 위로 보이는 손가락, 소매로 이어지는 팔 [굵기, 처음, 끝]
	for bone: Array in [[.0078,Vector3(w+.018,-h*.40,.005),Vector3(w+.0135,h*.10,.006)],[.0082,Vector3(w+.026,-h*1.0,-.006),Vector3(w+.018,-h*.40,.005)],[.024,Vector3(w+.022,-h*1.25,-.030),Vector3(w+.018,h*.30,-.034)],[.0088,Vector3(w+.020,h*.55,-.030),Vector3(w-.030,h+.013,-.010)],[.025,Vector3(w+.026,-h*1.3,-.028),Vector3(w+.075,-h*4.,.050)]]:
		var bit := MeshInstance3D.new()
		bit.mesh = CapsuleMesh.new()
		bit.mesh.radius = bone[0]
		bit.mesh.height = bone[1].distance_to(bone[2])+bone[0]*2.
		var up: Vector3 = (bone[2]-bone[1]).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		bit.transform = Transform3D(Basis(side,up,side.cross(up)),(bone[1]+bone[2])*.5)
		var m := ShaderMaterial.new()
		m.shader = load("res://pixel/clay.gdshader")
		m.set_shader_parameter("paint",paint)
		for pair: Array in [["fine",float(town.fine)],["ppm",1100.],["carve",0.],["grain",.05],["wax",.10],["open_sky",.7]]: m.set_shader_parameter(pair[0],pair[1])
		bit.material_override = m
		phone_.add_child(bit)
	var glow := OmniLight3D.new()      # 화면 빛이 손과 얼굴에
	glow.light_color = Color("b8cdf0")
	glow.light_energy = .22
	glow.omni_range = .9
	glow.position = Vector3(0,0,.12)
	phone_.add_child(glow)

# 맺혔다 떨어지는 물방울 {"at":[x,y,z], "grow":맺히기 시작, "fall":떨어지는 때, "slow":떨어지는 빠르기, "size":m}
var bead_: MeshInstance3D
func drip(town: Control,k: Dictionary,t: float) -> void:
	if bead_==null:
		bead_ = MeshInstance3D.new()
		bead_.mesh = SphereMesh.new()
		bead_.mesh.radius = .5
		bead_.mesh.height = 1.
		bead_.material_override = ShaderMaterial.new()
		bead_.material_override.shader = load("res://pixel/bead.gdshader")
		bead_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.street.add_child(bead_)
	var u := clampf((t-k.grow)/(k.fall-k.grow),0.,1.)
	var f: float = maxf(t-k.fall,0.)*k.slow
	bead_.visible = t>k.grow
	bead_.scale = Vector3.ONE*maxf(k.size*(.25+.75*pow(u,.7)),.0001)*(1.+.05*sin(t*9.)*(1.-u))
	bead_.position = Vector3(k.at[0],k.at[1],k.at[2])-Vector3(0,bead_.scale.y*.55+4.9*f*f,0)
	bead_.material_override.set_shader_parameter("neck",1.-smoothstep(0.,.10,f))

# 비: 빗줄기 세 겹, 바닥과 우산에서 튀는 물, 처마 물, 땅에 깔린 물안개. 어귀의 불빛과 그 컷의 등에 비친다
const GLOWS := [[Vector3(-27.,3.6,.5),"ffc890",2.6,9.],[Vector3(-28.6,1.6,3.0),"ff6a38",.8,4.],[Vector3(-28.4,2.4,-2.6),"ffb060",.9,4.],[Vector3(-33.5,2.6,-3.9),"ffc070",.7,4.]]
const ALLEY := Vector4(-15.9,-10.2,-3.3,2.9)      # 시장 안 왼쪽 골목: 비가 새어 드는 자리(wet.gdshader 의 leak)
const MOUTH := Vector4(-28.95,4.2,-3.3,4.1)      # 서쪽 어귀: 지붕이 시작되는 x, 젖어 드는 깊이, 길의 양쪽 끝 z
const SPOUTS := [[-15.35,-9.,-3.,.75],[-11.55,-9.,-3.,1.],[-10.75,-9.,-3.,.35],[-14.7,-9.,-3.,.25]]      # 그 골목의 처마에서 넘치는 물
var squall: Node3D
var pouring := 1.      # 단면에서 지붕이 닫히는 동안 비가 옅게 시작한다
func pour(town: Control,cut: Dictionary) -> void:
	for node: Node in town.stage.get_children():
		if node is MultiMeshInstance3D and node.material_override in town.threads and node.material_override.get_shader_parameter("kind")!=0: node.hide()
	for mat: ShaderMaterial in town.skins.values()+town.extra: if mat.shader.resource_path.ends_with("wet.gdshader"):
		mat.set_shader_parameter("rainy",1. if cut.get("wet",false) else 0.)
		mat.set_shader_parameter("mouth",(Vector4(cut.mouth[0],cut.mouth[1],cut.mouth[2],cut.mouth[3]) if cut.has("mouth") else MOUTH) if cut.get("wet",false) else Vector4.ZERO)
		mat.set_shader_parameter("leak",ALLEY if cut.get("wet",false) else Vector4.ZERO)
	if squall: squall.clear()
	if not cut.get("wet",false) or cut.get("norain",false): return
	if not squall:
		squall = load("res://pixel/Squall.gd").new()
		town.stage.add_child(squall)
		for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		squall.survey(Rect2(-62,-18,122,36),[[Rect2(-29.4,-3.4,86.,7.7),7.],[Rect2(-30.1,4.1,6.9,9.),7.2],[Rect2(-16.7,4.1,5.2,7.6),6.],[Rect2(27.1,4.1,4.2,7.6),6.]])      # 상점가의 유리 지붕과 라멘집 지붕(2층 방 안에 비가 들지 않게)
	squall.pour({"lamps":GLOWS+cut.get("lamps",[]).map(func(k: Array) -> Array: return [k[0],k[1],k[2]*cut.get("dim",1.),k[3]]),"focus":cut.focus,"blur":cut.blur,"gain":cut.get("rain",1.),"wind":cut.get("wind",Vector4(.55,.835,3.4,.8)),"spouts":SPOUTS,"mouth":MOUTH,"gap":[ALLEY.x,ALLEY.y,-9.,-3.]} if not cut.get("dry",false) else {"lamps":GLOWS+cut.get("lamps",[]),"focus":cut.focus,"blur":cut.blur,"wind":cut.get("wind",Vector4(.55,.835,3.4,.8)),"spouts":SPOUTS})

# 비가 개며 해가 드는 정도(0 비, 1 노을). 하늘, 해, 안개, 빗줄기가 한 컷 안에서 함께 바뀐다
func brighten(town: Control,u: float) -> void:
	RenderingServer.global_shader_parameter_set("px_gloom",1.-u)
	var sun: DirectionalLight3D = town.sunlight
	sun.light_color = Color("86a0cc").lerp(Color("ffb884"),smoothstep(.15,.6,u))
	sun.light_energy = lerpf(.07,2.*float(now_.get("sun",1.)),u*u)
	sun.shadow_enabled = u>.02
	sun.light_volumetric_fog_energy = lerpf(.3,1.1,u)
	town.mood.volumetric_fog_albedo = Color("b9c6da").lerp(Color("e6d6cc"),u)
	town.mood.volumetric_fog_emission = Color("0b0f18").lerp(Color("15131a"),u)
	if squall: for node: Node in squall.get_children():
		if node is MultiMeshInstance3D: node.multimesh.visible_instance_count = roundi(node.multimesh.instance_count*clampf(1.-u*1.25,0.,1.)*pouring)

func fall(town: Control,t: float) -> void:
	if now_.has("wet_in"): pouring *= ease_(now_.wet_in,t)      # 벽이 걷힌 방으로 들어갈 때는 비가 따라 들지 않게
	if town.gloomy: brighten(town,smoothstep(now_.dawn[0],now_.dawn[1],t) if now_.has("dawn") else 0.)
	for mat: ShaderMaterial in town.skins.values()+town.extra:
		if mat.shader.resource_path.ends_with("wet.gdshader"): mat.set_shader_parameter("now",t+20.)
	if not squall: return
	var shades := []      # 배우와 행인의 우산. 카메라에서 가까운 여덟만
	for a: Array in actors: if a[2] and a[2][0].visible: shades.append(a[2][0])
	if town.passers: for f in town.passers.folk: if f.brolly and f.brolly[0].visible: shades.append(f.brolly[0])
	shades.sort_custom(func(a: Node3D,b: Node3D) -> bool: return a.global_position.distance_squared_to(town.eye.position)<b.global_position.distance_squared_to(town.eye.position))
	shades = shades.slice(0,8)
	if now_.get("wet",false): for node: Node3D in shades: squall.wear(node)
	for node in squall.caps:      # 우산에 튀는 물은 방울이 한 점보다 작아지는 먼 데서 하얗게 뭉친다. 지붕이 걷힌 동안은 비가 없으니 끈다
		if not is_instance_valid(node): continue
		var far_: float = node.global_position.distance_to(town.eye.position)
		node.visible = pouring>.5 and far_<17.
		node.material_override.set_shader_parameter("gain",smoothstep(17.,5.,far_))
	squall.tick(t+20.,shades.map(func(node: Node3D) -> Vector3: return node.global_transform*Vector3(0,.74,0)))

# 발밑의 옅은 그늘. 없으면 젖은 바닥에서 사람이 떠 보인다
func tread() -> MeshInstance3D:
	var img := Image.create(24,24,false,Image.FORMAT_RGBA8)
	for y in 24: for x in 24:
		var d := Vector2(x-11.5,y-11.5).length()/12.
		img.set_pixel(x,y,Color(.015,.014,.02,.72*pow(clampf(1.-d,0.,1.),.8)))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_texture = ImageTexture.create_from_image(img)
	var out := MeshInstance3D.new()
	out.mesh = PlaneMesh.new()
	out.mesh.size = Vector2(.62,.5)
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(out)
	return out

const Brolly := preload("res://pixel/Brolly.gd")
var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/brolly.json"))

# 내민 창에 기대선 사람은 상 위만 그린다. 창 바닥 밑으로 다리가 비치지 않게 low(발에서 잰 높이) 아래를 잘라 낸 판
func bust(quad: QuadMesh,low: float) -> ArrayMesh:
	var w := quad.size.x*.5
	var top_ := quad.center_offset.y+quad.size.y*.5
	var v := (top_-low)/quad.size.y
	var x := quad.center_offset.x
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in [[-w,top_,0.,0.],[w,top_,1.,0.],[w,low,1.,v],[-w,top_,0.,0.],[w,low,1.,v],[-w,low,0.,v]]:
		tool.set_normal(Vector3.BACK)
		tool.set_tangent(Plane(1,0,0,1))
		tool.set_uv(Vector2(c[2],c[3]))
		tool.add_vertex(Vector3(x+c[0],c[1],0))
	return tool.commit()

# 옛 행인의 길을 걷는 새 행인 [몸, 머리, 옷, 든 것]
const GUESTS := {"coat_walk":["office","ym_side",0,["brief",0]],"aunt_walk":["dress","yf_long",0,["tote",-1]],"student_walk":["student","ym_mess",0,["pack",-1]]}
var guests: Array = []
func shades_() -> Array: return guests.filter(func(g: Array) -> bool: return g[1].has("brolly") and not g[0].brolly.is_empty()).map(func(g: Array) -> Node3D: return g[0].brolly[0])

var real_ := 0.      # 컷의 진짜 때(세상이 멎어도 흐른다)
func stroll(town: Control,t: float) -> void:
	for g: Array in guests:
		var f: RefCounted = g[0]
		if g[1].has("stand"):      # 서서 한 동작: stand [x, z, 보는 쪽], act 동작(snap 찍기, pose 찍히기)
			f.at = Vector2(g[1].stand[0],g[1].stand[1]) if real_<g[1].get("until",INF) else Vector2(900.,900.)      # until: 이때부터는 그 사람의 눈으로 본다
			f.heading = g[1].stand[2]
			f.vel = Vector2.ZERO
			f.act = g[1].act
			f.act_t = fposmod(t,6.)+.5
			f.act_len = 7.
			continue
		if g[1].has("open"):      # 이때부터 1.2초 동안 우산을 편다
			f.fold = 23.*town.passers.unfurl(clampf((t-g[1].open)/1.2,0.,1.))
		if g[1].path.size()>2:      # 굽은 길: 매듭마다 [때, x, z]. 걸음은 실제로 간 길이만큼
			var way_ := func(s: float) -> Vector2: return Vector2(keys_(g[1].path,s,1),keys_(g[1].path,s,2))
			var from_: float = g[1].path[0][0]
			f.at = way_.call(t)
			var ahead: Vector2 = way_.call(t+.12)-way_.call(t-.12)
			f.vel = ahead/.24
			f.heading = atan2(ahead.x,ahead.y)
			var gone_ := 0.
			var steps_ := maxi(int((t-from_)/.1),1)
			for i in steps_: gone_ += (way_.call(lerpf(from_,t,(i+1.)/steps_))-way_.call(lerpf(from_,t,float(i)/steps_))).length()
			f.phase = gone_/(float(town.passers.book.bodies[f.body].step)*f.size_)+f.rank
			if g[1].has("climb"): f.y = town.footing(Vector3(f.at.x,1.9+f.y,f.at.y))
			continue
		var a: Array = g[1].path[0]
		var b: Array = g[1].path[-1]
		var way := Vector2(b[1]-a[1],b[2]-a[2])
		f.at = Vector2(a[1],a[2])+way*((t-a[0])/(b[0]-a[0]))      # 길의 끝을 지나서도 같은 걸음으로 간다
		f.vel = way/(b[0]-a[0])
		f.heading = atan2(way.x,way.y)
		f.phase = f.vel.length()*(t-a[0])/(float(town.passers.book.bodies[f.body].step)*f.size_)+f.rank

func walk(town: Control,t: float) -> void:
	stroll(town,t)
	for a: Array in actors:
		var k: Dictionary = a[1]
		var p: Array = k.path
		var i := 0
		while i<p.size()-2 and t>p[i+1][0]: i += 1
		var from: Array = p[i]
		var to: Array = p[mini(i+1,p.size()-1)]
		var u := clampf((t-from[0])/maxf(to[0]-from[0],.01),-1.,1.) if p.size()>1 else 0.
		var way := Vector2(to[1]-from[1],to[2]-from[2])
		a[0].position = Vector3(from[1],k.get("y",0.),from[2])+Vector3(way.x,0,way.y)*u
		var heading := atan2(way.x,way.y) if way.length()>.01 else 0.
		if k.has("turn") and (p.size()==1 or t>=p[-1][0]): heading = lerp_angle(heading,k.turn,1. if p.size()==1 else smoothstep(0.,.5,t-p[-1][0]))
		a[0].set_meta("heading",heading)
		a[3].position = a[0].position+Vector3(0,.028,0)
		if k.has("y"): a[0].layers = 16      # 라멘집 2층의 등은 이 층만 비춘다
		var clip: Array = k.clips[0]
		for c: Array in k.clips: if t>=c[0]: clip = c
		if now_.get("through",false) and a==actors[0]:      # 문의 천은 카메라가 아니라 이 사람의 머리에 밀린다
			for shop in town.shops: if shop.trade=="ramen": for node in shop.cloths: node.guest = a[0].position+Vector3(0,1.58,0)
		town.play(a[0],clip[1],t-clip[0] if k.get("own",false) else -1.)      # own: 동작마다 첫 장부터(발이 땅에서 미끄러지지 않게)
		if k.has("waist") and a[0].mesh is QuadMesh: a[0].mesh = bust(a[0].mesh,k.waist)
		if a[2]:
			# 손 그림과 같은 표(tools/pixel/own/reel.py 의 table)에서 우산의 자리, 방향, 접힌 정도를 읽는다
			var rows: Array = grips.get(clip[1],[])
			a[2][0].visible = not rows.is_empty()
			if rows.is_empty(): continue
			var beat: float = (t-clip[0] if k.get("own",false) else town.clock)*30.
			var g: Array = rows[posmod(int(beat+.001),rows.size())]
			Brolly.stand(a[2],a[0].position,heading,Vector3(g[0],g[1],g[2]),Vector3(g[3],g[4],g[5]),g.slice(6),(func(held: float) -> Basis: return squall.lean(t+20.,held)) if squall else Callable())

var soaked := false
func puddles(town: Control) -> void:
	if soaked: return
	soaked = true
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = .5*.006      # 바닥 그림이 1 m 에 192점이라 절반
	for title: String in ["pz_slab","pz_fan","pz_tar"]:
		var mat: ShaderMaterial = town.skin(title)
		var size_: Vector2i = Vector2i(mat.get_shader_parameter("dots"))
		var map := noise.get_seamless_image(size_.x,size_.y)
		for y in size_.y: for x in size_.x:
			var v := map.get_pixel(x,y).r
			map.set_pixel(x,y,Color.WHITE*(.97 if v>.56 else .60+.40*v))
		map.generate_mipmaps()
		for m: ShaderMaterial in [mat]+town.extra: if m.shader.resource_path.ends_with("wet.gdshader"): m.set_shader_parameter("wet",ImageTexture.create_from_image(map))

func sparks(at: Vector3) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = 46
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i in 46:
		many.set_instance_transform(i,Transform3D.IDENTITY)
		many.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at
	node.custom_aabb = AABB(Vector3(-2,-1,-2),Vector3(4,4,4))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/spark.gdshader")
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(node)

# 카메라가 지나갈 길에서 행인이 양옆으로 비켜 걷는다. 가까울수록 넓게
func part(town: Control,room: float) -> void:
	if not town.passers: return
	var eye := Vector2(town.eye.position.x,town.eye.position.z)
	for f in town.passers.folk:
		if guests.any(func(g: Array) -> bool: return g[0]==f): continue
		var off: Vector2 = f.at-eye
		if off.length()>15.: continue
		var want := room*smoothstep(15.,6.,off.length())
		if absf(off.y)<want: f.at.y = move_toward(f.at.y,clampf(eye.y+want*(1. if off.y>=0. else -1.),-2.8,3.5),.9/RATE)

# 단면: 높이 h 위의 모든 것(지붕, 2층, 벽)을 잘라 낸다. cut.slice 는 [때(초), 높이(m)] 의 줄, 자른 자리에 빛나는 점 줄이 선다.
# 셰이더 파일은 그대로 두고, 이 컷을 찍을 때만 모든 재질의 fragment 첫머리에 자르는 줄을 넣는다. 그림자도 함께 잘려 위에서 빛이 든다
const SLICE := """
	vec3 sl_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	sl_w.y += (fract(sin(dot(floor(sl_w.xz * 24.) + floor(sl_w.y * 24.) * 7., vec2(12.99, 78.23))) * 43758.5) - .5) * px_slice.y;
	if (sl_w.y > px_slice.x || (sl_w.z < px_yard.x && sl_w.y > px_yard.y) || (sl_w.z < px_yard.z && sl_w.y > px_yard.w)) discard;
	float sl_e = sl_w.x + (fract(sin(dot(floor(sl_w.xy * 16.), vec2(12.99, 78.23))) * 43758.5) - .5) * (px_band.z == 0. ? .5 : .9);
	bool sl_two = px_band.z == 0.;      // px_band.z 가 0 이면 길 양쪽을 x 와 y 사이에서만 연다(옆으로 지나가는 컷)
	float sl_d = sl_two ? (sl_w.z > 0. ? sl_w.z - 4.2 : -sl_w.z - 3.4) : sl_w.z * px_band.z - 3.4;      // 앞벽에서 가게 안쪽으로 들어간 깊이. px_band: 어디까지, 그 어느 쪽, 북쪽 줄이면 -1, 이 x 까지만(0 이면 끔)
	bool sl_low = sl_w.z < 0. && sl_w.x > 1.4 && sl_w.x < 6.55 && sl_w.y > 2.85 || sl_two && sl_w.z > 0. && sl_w.x > 8.9 && sl_w.x < 14.9 && sl_w.y > 2.26;      // 약국은 단층이라 간판 위는 둔다
	if (px_band.w > .5 && (sl_two ? sl_e > px_band.x && sl_e < px_band.y : sl_w.x < px_band.w && (sl_e - px_band.x) * px_band.y > 0.) && !sl_low && (sl_d > -.08 && sl_d < .62 && sl_w.y > .14 || sl_d > -1.6 && sl_d < .62 && sl_w.y > 2.35)) discard;
"""
var sliced_ := {}
var hung_ := []
var bulbs_ := []
func slicing(town: Control) -> void:
	if sliced_.is_empty(): RenderingServer.global_shader_parameter_add("px_slice",RenderingServer.GLOBAL_VAR_TYPE_VEC4,Vector4(99.,0.,0.,0.))
	if sliced_.is_empty(): RenderingServer.global_shader_parameter_add("px_yard",RenderingServer.GLOBAL_VAR_TYPE_VEC4,Vector4(-999.,99.,-999.,99.))      # 이 z 앞쪽(거리)은 이 높이에서 늘 자른다: 아케이드가 카메라를 가리지 않게
	if sliced_.is_empty(): RenderingServer.global_shader_parameter_add("px_band",RenderingServer.GLOBAL_VAR_TYPE_VEC4,Vector4.ZERO)      # 길가 벽 걷기: 북쪽 줄의 앞벽을 x 가 이보다 큰 곳에서 걷어 두 층의 속을 보인다
	var mats: Array = town.skins.values()+town.extra+town.threads
	for node: Node in town.find_children("*","GeometryInstance3D",true,false):
		mats.append((node as GeometryInstance3D).material_override)
		if node is MeshInstance3D and node.mesh: for i in node.mesh.get_surface_count(): mats.append(node.get_active_material(i))
	for mat: Material in mats:
		if not mat is ShaderMaterial or mat.shader==null or mat.shader in sliced_: continue
		var name_: String = mat.shader.resource_path.get_file()
		sliced_[mat.shader] = true
		if name_ in ["rain.gdshader","sky.gdshader","speech.gdshader","palette.gdshader","land.gdshader"] or "px_slice" in mat.shader.code or not "void fragment() {" in mat.shader.code or not "shader_type spatial" in mat.shader.code: continue
		var code: String = mat.shader.code
		code = code.replace("void fragment() {","global uniform vec4 px_slice;\nglobal uniform vec4 px_yard;\nglobal uniform vec4 px_band;\nvoid fragment() {"+SLICE)
		code = code.replace("	ROUGHNESS = 1.;\n}","	ROUGHNESS = 1.;\n	EMISSION += vec3(1., .62, .26) * px_slice.z * smoothstep(px_slice.x - .05, px_slice.x - .02, sl_w.y) * (1. - abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y)) + ALBEDO * px_slice.w * smoothstep(-.05, .1, abs(px_slice.x - sl_w.y));\n}")
		mat.shader.code = code

func slice_(town: Control,cut: Dictionary,t: float) -> void:
	var line: Array = cut.slice
	var k := 0
	while k<line.size()-2 and t>line[k+1][0]: k += 1
	var u := smoothstep(0.,1.,clampf((t-line[k][0])/(line[k+1][0]-line[k][0]),0.,1.))
	var h := lerpf(line[k][1],line[k+1][1],u)
	var moving: float = 1. if absf(line[k+1][1]-line[k][1])>.01 and u>0. and u<1. else 0.
	RenderingServer.global_shader_parameter_set("px_slice",Vector4(h,.02+.34*moving,.16+1.1*moving,.15*smoothstep(11.5,8.,h)))
	town.tip_up = .55*smoothstep(11.5,8.,h)
	RenderingServer.global_shader_parameter_set("px_band",Vector4(ease_(cut.peel,t),1.,-1.,float(cut.get("peel_to",999.))) if cut.has("peel") else Vector4(keys_(cut.open,t,1),keys_(cut.open,t,2),0.,1.) if cut.has("open") else Vector4.ZERO)      # open: [때, 서쪽 끝, 동쪽 끝]
	if cut.has("yard"): RenderingServer.global_shader_parameter_set("px_yard",cut.yard+Vector4(0.,1.,0.,1.)*9.*smoothstep(5.4,12.,h))      # 다시 닫힐 때는 거리 쪽도 함께 올라온다
	pouring = smoothstep(8.5,12.,h)
	if squall: squall.visible = h>8.5
	if cut.has("drone") and not cut.has("near"): town.eye.near = 1.6 if town.eye.position.y>3.6 and town.eye.position.x<-33. else .06      # 전깃줄이 렌즈 바로 앞을 스치지 않게
	if cut.has("drone"): for shop in town.shops: for node in shop.cloths: if "guest" in node: node.guest = town.eye.position-town.eye.basis.z*.28 if town.eye.position.y<2.5 else Vector3(0,50,0)      # 손 없이 천만 밀린다
	for node: Node3D in hung_: node.visible = h>7.
	for l: OmniLight3D in bulbs_: l.light_energy = 1.7*smoothstep(11.5,8.,h)

func flown(town: Control,cut: Dictionary) -> Dictionary:      # fly 를 take 로 풀고 때를 pace 만큼 줄인다
	if cut.has("like"):
		var base: Dictionary = table()[cut.like].duplicate(true)
		if base.has("like"): base = flown(town,base)
		if cut.has("take"): base.erase("fly")
		for title: String in ["part","aside","pace"]: base.erase(title)
		if base.has("crowd"):      # 행인은 이 컷의 첫 눈으로 고른다
			for title: String in ["eye","to"]: base.crowd.erase(title)
			base.crowd.long = 6.
		base.merge(cut,true)
		cut = base
		if cut.get("empty",false): cut.erase("crowd")      # 가게 안만 보이는 컷
		if cut.has("aisle") and cut.has("crowd"): cut.crowd.aisle = cut.aisle      # 카메라가 지나갈 길. 행인은 처음부터 그 양옆으로 다닌다
	if cut.get("free") is Array: cut.free = Rect2(cut.free[0],cut.free[1],cut.free[2],cut.free[3])
	if cut.get("wind") is Array: cut.wind = Vector4(cut.wind[0],cut.wind[1],cut.wind[2],cut.wind[3])
	if cut.has("lamps") and cut.lamps.size()>0 and cut.lamps[0][0] is Array: cut.lamps = cut.lamps.map(func(k: Array) -> Array: return [Vector3(k[0][0],k[0][1],k[0][2]),k[1],k[2],k[3]])
	if cut.get("yard") is Array: cut.yard = Vector4(cut.yard[0],cut.yard[1],cut.yard[2],cut.yard[3])
	if cut.has("take") and cut.take[0][1] is Array: cut.take = cut.take.map(func(k: Array) -> Array: return [k[0],Vector3(k[1][0],k[1][1],k[1][2]),Vector3(k[2][0],k[2][1],k[2][2])])
	if cut.has("look"):      # 가게 안의 물건: [때, [눈], [볼 곳]] 을 그 가게의 안쪽 좌표로 적는다
		var home: Node3D = town.shop_of(cut.shop)
		cut.erase("fly")
		cut.take = cut.look.map(func(k: Array) -> Array: return [k[0],home.to_global(Vector3(k[1][0],k[1][1],k[1][2])),home.to_global(Vector3(k[2][0],k[2][1],k[2][2]))])
	if not cut.has("fly"): return cut
	var out := cut.duplicate(true)
	out.take = cut.fly.map(func(k: Array) -> Array:
		var at := Vector3(k[1],k[2],k[3])
		var a := deg_to_rad(k[4])
		var b := deg_to_rad(k[5])
		return [k[0]*cut.get("pace",1.),at,at+4.*Vector3(cos(a)*cos(b),sin(b),sin(a)*cos(b))])
	for title: String in ["slice","zoom"]: for k: Array in out.get(title,[]): k[0] *= cut.get("pace",1.)
	for k: Array in out.get("aside",[]):
		k[0] *= cut.pace
		k[1] *= cut.pace
	return out

var flash_: OmniLight3D
var shun_ := []
var wide_ := 0
func coarse(town: Control,wide: int) -> void:
	if wide==wide_: return
	wide_ = wide
	var fine_ := wide==0
	town.grain(fine_)
	if not fine_:
		var dots := Vector2i(wide,wide*9/16)
		town.world.size = dots
		town.below.size = dots
		town.last.set_shader_parameter("dots",Vector2(dots))
		for mat: ShaderMaterial in town.skins.values()+town.threads+town.extra: mat.set_shader_parameter("fine",1.)
		town.last.set_shader_parameter("dither",.022)

# 사진을 여러 번 고쳐 찍을 때: --serve=폴더 를 붙이면 꺼지지 않고 그 폴더의 job.json {"list":[컷:장…],"size":[가로,세로],"out":폴더} 을 기다려 찍고 지운다. 켜는 데 드는 1분을 아낀다
func play(town: Control,args: PackedStringArray) -> void:
	var desk := ""
	for a: String in args: if a.begins_with("--serve="): desk = a.trim_prefix("--serve=")
	if desk=="":
		await run_(town,args)
		return
	RenderingServer.render_loop_enabled = false
	FileAccess.open(desk+"/ready",FileAccess.WRITE).store_string("1")
	while true:
		var path := desk+"/job.json"
		if not FileAccess.file_exists(path):
			OS.delay_msec(100)
			await town.get_tree().process_frame
			continue
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		town.get_window().size = Vector2i(job.size[0],job.size[1])
		town.FINE = Vector2i(job.size[0],job.size[1])
		town.grain(true)
		await town.get_tree().process_frame
		await run_(town,PackedStringArray(["--reel",job.out]+job.list))
		RenderingServer.render_loop_enabled = false
		DirAccess.remove_absolute(path)
		printerr("끝 ",job.list," 그림 %d MB"%(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1e6))
func run_(town: Control,args: PackedStringArray) -> void:
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_HEXAGON)
	var k := args.find("--reel")
	for want: String in args.slice(k+2):
		if want.begins_with("--"): break
		var part := want.split(":")
		var cut: Dictionary = flown(town,table()[part[0]])
		var span := part[1].split("-")
		var first := int(span[0])
		var last := int(span[-1])
		RenderingServer.render_loop_enabled = false
		now_ = cut
		for node: Node in town.wild: if node is Node3D: node.visible = not cut.get("still",false)
		town.tight = float(cut.get("tight",9.)) if cut.get("still",false) else 99.      # 가게 안만 보이는 사진은 마을과 바닥의 비침을 그리지 않는다
		var t0 := Time.get_ticks_msec()
		lens(town,cut)
		dress(town,cut)
		hang(town,cut)
		coarse(town,0)
		if flash_: flash_.light_energy = 0.
		if cut.has("mini"): shrink_(town)
		if mini_: mini_.visible = cut.has("mini")
		if cut.has("slice"):
			slicing(town)
			town.mood.tonemap_exposure = 1.
			RenderingServer.global_shader_parameter_set("px_yard",cut.get("yard",Vector4(-999.,99.,-999.,99.)))
			town.peek = cut.get("peek",16.)
			for shop in town.shops:
				if not shop.has_meta("sliced"):
					var bulb := OmniLight3D.new()      # 천장과 함께 잘려 나간 등 대신 가게 속을 고르게 비춘다
					bulb.position = Vector3(0,3.5,-shop.deep*.5)
					bulb.light_color = Color(shop.light).lerp(Color("ffd9a8"),.6)
					bulb.light_energy = 2.2
					bulb.light_cull_mask = 0xFFFF8      # 거리의 사람과 바닥(1, 2, 4)은 비추지 않는다. 흰 옷이 날아간다
					bulbs_.append(bulb)
					bulb.omni_range = 6.4
					bulb.omni_attenuation = .7
					bulb.light_volumetric_fog_energy = 0.
					shop.add_child(bulb)
					for node: Node in shop.find_children("*","MeshInstance3D",true,false):      # 위에서 보면 등은 허공에 뜬 조각이다
						var title: Variant = town.skins.find_key(node.material_override)
						if title and (String(title).ends_with("_lamp") or String(title).ends_with("_bulb") or "_shade" in String(title) or title=="rm_pend") or shop.trade=="bag" and node.material_override is ShaderMaterial and node.material_override.shader.resource_path.get_file() in ["sheen.gdshader","mote.gdshader"]: hung_.append(node)
				shop.hold = 1.
				shop.gap = 1.
				shop.spread = 1.
				shop.set_meta("sliced",true)
				shop.set_meta("clear",.02)
		else:
			town.tip_up = 0.
			if not sliced_.is_empty(): RenderingServer.global_shader_parameter_set("px_slice",Vector4(99.,0.,0.,0.))
		if cut.has("crowd") and town.passers:      # 저절로 걸어 다니는 행인. 눈과 화각을 안 적으면 컷의 첫 자리로 고른다(Passers.gd 의 crowd)
			var how: Dictionary = {"eye":cut.take[0][1],"to":cut.take[0][2],"fov":cut.fov}
			how.merge(cut.crowd,true)
			if cut.has("free"): how.free = cut.free
			var since: float = (first-(10 if "--quick" in OS.get_cmdline_user_args() else 45))/RATE+1.5+float(how.get("lead",0.))
			var shun := []
			shun_ = shun
			if cut.has("shun"):      # [몇 초부터, 까지]: 그동안 카메라 바로 앞에 설 행인을 한 번 미리 걸려 보고 찾아, 처음부터 세우지 않는다
				town.passers.crowd(how,since)
				how.skip = town.passers.picked
				for i in range(first-(10 if "--quick" in OS.get_cmdline_user_args() else 45),int(cut.shun[1]*RATE)):
					town.passers.clock += 1./RATE
					town.passers.step(1./RATE)
					if i<cut.shun[0]*RATE: continue
					aim(town,cut,i/RATE)
					var see: Transform3D = town.eye.transform
					for f in town.passers.folk:
						var r: Vector3 = see.affine_inverse()*Vector3(f.at.x,see.origin.y,f.at.y)
						if r.z<.4 and r.z>-3.2 and absf(r.x)<1.5 and f.serial not in shun: shun.append(f.serial)
				print("비킨 행인 ",shun)
			if cut.has("clear"):      # [z 부터, 까지, 카메라에서 좌우 몇 m]: 컷 내내 이 줄에 들어서는 행인을 미리 다 찾아 처음부터(나중에 들어오는 사람은 들어올 때) 뺀다. 빠지면 남은 사람의 걸음이 조금 달라지므로 더 없을 때까지 되풀이한다
				for again in 6:
					var was_: int = shun.size()
					town.passers.crowd(how,since)
					how.skip = town.passers.picked
					for i in range(first-(10 if "--quick" in OS.get_cmdline_user_args() else 45),last+1):
						for f in town.passers.folk.duplicate(): if f.serial in shun: town.passers.drop(f)
						town.passers.clock += 1./RATE
						town.passers.step(1./RATE)
						aim(town,cut,maxf(i/RATE,0.))
						for f in town.passers.folk: if f.at.y>cut.clear[0] and f.at.y<cut.clear[1] and absf(f.at.x-town.eye.position.x)<cut.clear[2] and f.serial not in shun: shun.append(f.serial)
					if shun.size()==was_: break
				print("앞줄에서 뺀 행인 ",shun.size(),", 남은 사람 ",town.passers.folk.size())
			town.passers.crowd(how,since)
			for f in town.passers.folk.duplicate(): if f.serial in shun: town.passers.drop(f)
			if cut.has("free"):      # 카메라 앞을 막을 자리에서 시작하는 행인은 뺀다. 나눠 찍을 때는 자리가 달라지니 한 번에 찍을 것
				for f in town.passers.folk.duplicate(): if cut.free.has_point(f.at): town.passers.drop(f)
		# 문과 방, 사람이 자리를 잡게 앞의 한 걸음 반을 그리지 않고 흘린다
		var early := 10 if "--quick" in OS.get_cmdline_user_args() else 45      # --quick: 콘티용 한 장
		town.clock = cut.clock+(first-early)/RATE
		var hop := 1
		var world := (first-early-1)/RATE
		town.keep = {}
		town.eye.near = .06
		printerr("차림 ",Time.get_ticks_msec()-t0)
		muster(town,cut,first,last)
		printerr("사람 ",Time.get_ticks_msec()-t0)
		for arg: String in OS.get_cmdline_user_args(): if arg.begins_with("--hop="): hop = int(arg.trim_prefix("--hop="))      # 움직임만 볼 때 몇 장마다 하나씩
		if cut.has("hop"): hop = int(cut.hop)
		for i in range(first-early,last+1):
			var t := maxf(ease_(cut.ramp,maxf(i,0)/RATE) if cut.has("ramp") else i/RATE,0.)      # 카메라가 가는 때
			var fast: float = maxf(ease_(cut.time,i/RATE),.0001) if cut.has("time") else 1.      # 세상의 빠르기. 0 이면 빗방울까지 멈춘다
			Engine.time_scale = fast
			world += fast/RATE
			aim(town,cut,t)
			real_ = i/RATE
			if phone_: phone_.visible = real_>=cut.phone.get("from",0.)
			if cut.has("clear") and town.passers: for f in town.passers.folk.duplicate(): if f.serial in shun_: town.passers.drop(f)
			walk(town,world)
			if cut.has("part") and town.eye.position.y<3. and absf(town.eye.position.z)<3.3: part(town,cut.part)
			for go: Array in cut.get("aside",[]): if town.passers and i/RATE>go[0] and i/RATE<go[1]:      # 볼 것 앞을 가리는 행인은 그동안 길의 한쪽으로 걷는다 [부터, 까지, x, x, z]
				for f in town.passers.folk: if f.at.x>go[2] and f.at.x<go[3] and absf(f.at.y)<4. and not guests.any(func(g: Array) -> bool: return g[0]==f): f.at.y = move_toward(f.at.y,go[4],(go[5] if go.size()>5 else 1.1)/RATE)
			if cut.has("slice"): slice_(town,cut,t)
			fall(town,world)
			show_(args[k+1],i/RATE,hop)
			if cut.has("lens"):      # 초점: [때, 거리, 깊이, 흐림]
				var a: CameraAttributesPractical = town.eye.attributes
				var focus := keys_(cut.lens,i/RATE,1)
				var deep := keys_(cut.lens,i/RATE,2)
				a.dof_blur_far_distance = focus+deep*.5
				a.dof_blur_far_transition = deep*1.5
				a.dof_blur_near_distance = maxf(focus-deep*.5,.002)
				a.dof_blur_near_transition = deep*.5
				a.dof_blur_amount = keys_(cut.lens,i/RATE,3)
			if cut.has("drop"): drip(town,cut.drop,i/RATE)
			if cut.has("expose"): town.mood.tonemap_exposure = ease_(cut.expose,i/RATE)
			if cut.has("vivid"):      # 전경의 힘: [때, 대비, 물든 정도, 안개, 바닥의 비침]
				town.mood.adjustment_enabled = true
				town.mood.adjustment_contrast = keys_(cut.vivid,i/RATE,1)
				town.mood.adjustment_saturation = keys_(cut.vivid,i/RATE,2)
				town.mood.volumetric_fog_density = keys_(cut.vivid,i/RATE,3)
				for title: String in ["pz_slab","pz_fan","pz_tar","ar_pave"]: town.skin(title).set_shader_parameter("polish",keys_(cut.vivid,i/RATE,4))
			else: town.mood.adjustment_enabled = false
			if cut.has("grain"):      # 도트의 굵기: [때, 가로 점 수]. 0 이면 고운 화면
				var wide := 0
				for g: Array in cut.grain: if i/RATE>=g[0]: wide = int(g[1])
				coarse(town,wide)
			if cut.has("flash"):      # 플래시 [때, x, y, z, 세기]
				if flash_==null:
					flash_ = OmniLight3D.new()
					flash_.omni_range = 9.
					flash_.light_volumetric_fog_energy = 0.
					town.street.add_child(flash_)
				flash_.position = Vector3(cut.flash[1],cut.flash[2],cut.flash[3])
				var since: float = i/RATE-cut.flash[0]
				flash_.light_energy = cut.flash[4]*exp(-since*5.) if since>=0. else 0.
			var draw := i>=first-(5 if first!=last else int(cut.get("settle",6))) and (i<first or (i-first)%hop==0)
			for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draw and (v==town.world or not cut.get("still",false)) else SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled = draw or cut.has("hop") and i>=first      # 건너뛰는 장에도 김과 천의 시계는 가게 한다(마을은 안 그린다)
			if RenderingServer.render_loop_enabled: await RenderingServer.frame_post_draw
			if draw: printerr("  장 ",i," ",Time.get_ticks_msec()-t0)
			else: await town.get_tree().process_frame
			if i>=first and (i-first)%hop==0: town.get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png"%[args[k+1],part[0],i])
