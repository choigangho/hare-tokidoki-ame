"""학교 v9e-3 간단 3D 모델 (three.js HTML). 배치·레벨은 school_shiomidai3.py에서 그대로 가져옴.
실행: python3 tools/plan/school_3d.py docs/design/plan  → school_v9e3_3d.html"""
import sys, os, json, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "school_shiomidai3.py")).read().split("fig = plt.figure")[0]
src = src.replace('sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"', '"."')
exec(src)
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"

# 지형: 원지형 + 조성(운동장/1F/뒤뜰 레벨)
XA, XB, ZA, ZB, ST = 0.0, 160.0, 92.0, 235.0, 1.0
xs = np.arange(XA, XB + 0.01, ST); zs = np.arange(ZA, ZB + 0.01, ST)
def nat(x, z): return float(H_PRE[int(np.clip((z - Z0) / RES, 0, NZ - 1)), int(np.clip((x - X0) / RES, 0, NX - 1))])
def graded(x, z):
    h = nat(x, z)
    if 22 <= x <= 158:
        if 126 <= z < 152.5: return LG
        if 152.5 <= z < 153: return L0
        if 153 <= z < 209: return L0
        if z >= 209: return L1
    if 121.5 <= z <= 124.5 and 20 <= x <= 160: return 26.2   # 学校前の道
    return h
HG = [[round(graded(x, z), 2) for x in xs] for z in zs]

B = []
TOP = L0 + 3 * FH
X = []   # 기타 상자 [x0,x1,y0,y1,z0,z1,색,불투명도]
for zh, n, u0, u1, v0, v1, lv, fl, col in BLK:
    p = np.array(to_xz(u0, u1, v0, v1)); x0, x1, z0, z1 = p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()
    if "渡り" in zh:
        # A안: 앞 절반(z<190)은 비워 골목(1F 통로)으로, 뒤 절반은 2F 복도(中庭 옆)로 남김
        B.append(dict(n="渡り廊下 2F", x0=x0, x1=x1, z0=190.0, z1=z1, y0=L0, y1=L1 + FH + 0.6, col=col, floors=0, hall=False))
        # 2층 구름다리: 일반교실동(x≤104) ↔ A동(x≥116), 골목 위 12 m 경간
        bx0, bx1, bz0, bz1, yf = 103.5, 116.5, 170.0, 174.0, L0 + FH   # 2층, 경간 12 m
        X += [[bx0, bx1, yf - 0.5, yf, bz0, bz1, "#d6d2c8", 1],                       # 바닥판
              [bx0, bx1, yf, yf + 1.1, bz0, bz0 + 0.15, "#e8e5de", 1], [bx0, bx1, yf, yf + 1.1, bz1 - 0.15, bz1, "#e8e5de", 1],  # 腰壁
              [bx0, bx1, yf + 1.1, yf + 2.7, bz0, bz0 + 0.06, "#7f9db5", 0.45], [bx0, bx1, yf + 1.1, yf + 2.7, bz1 - 0.06, bz1, "#7f9db5", 0.45],
              [bx0, bx1, yf + 2.7, yf + FH - 0.6, bz0, bz0 + 0.15, "#e8e5de", 1], [bx0, bx1, yf + 2.7, yf + FH - 0.6, bz1 - 0.15, bz1, "#e8e5de", 1],  # 창 위 벽(완전 실내)
              [bx0, bx1, yf + FH - 0.6, yf + FH, bz0, bz1, "#d6d2c8", 1]]          # 2층 천장 = 3층 통로 바닥(34.6)
        yu = yf + FH   # 위 단: 3층 높이 옥상 통로, 지붕 없음
        for zz0, zz1 in ((bz0, bz0 + 0.2), (bz1 - 0.2, bz1)):
            X += [[bx0, bx1, yu, yu + 0.5, zz0, zz1, "#e8e5de", 1],                   # 낮은 턱
                  [bx0, bx1, yu + 0.5, yu + 1.25, zz0 + 0.07, zz1 - 0.07, "#5c6b5e", 0.35],   # 철망
                  [bx0, bx1, yu + 1.25, yu + 1.33, zz0, zz1, "#4a554b", 1]]           # 윗 난간 = 가슴 높이 1.25~1.3 m
            X += [[x_, x_ + 0.08, yu + 0.5, yu + 1.25, zz0, zz1, "#4a554b", 1] for x_ in np.arange(bx0 + 0.5, bx1, 2.0)]   # 기둥
        continue
    if "体育館" in zh: y0, y1 = L0, L1 + 9.0
    elif "給食" in zh: y0, y1 = L1, L1 + 4.5
    elif "管理" in n: y0, y1 = L0, TOP + 0.6
    else: y0, y1 = L0, L0 + fl * FH + 0.6
    B.append(dict(n=n.split("\n")[0], x0=x0, x1=x1, z0=z0, z1=z1, y0=y0, y1=y1, col=col, floors=0 if ("体育館" in zh or "給食" in zh or "階段" in zh or "渡り" in zh) else fl,
                  hall="階段" in zh))
# 中庭 아래 1F 덩어리 + 中庭 바닥
pc = np.array(to_xz(45, 80, 24, 42)); B.append(dict(n="中庭(2F)", x0=pc[:, 0].min(), x1=pc[:, 0].max(), z0=pc[:, 1].min(), z1=pc[:, 1].max(), y0=L0, y1=L1, col="#b9b3a3", floors=0, hall=False, court=True))
S = []
for zh, n, u0, u1, v0, v1, lv, col in SITE:
    if "中庭" in zh: continue
    p = np.array(to_xz(u0, u1, v0, v1)); p[:, 0] = np.clip(p[:, 0], 22, 158); p[:, 1] = np.clip(p[:, 1], 126, 233)
    S.append(dict(n=n.split("\n")[0], x0=p[:, 0].min(), x1=p[:, 0].max(), z0=p[:, 1].min(), z1=p[:, 1].max(), y=lv, col=col))
STAIRS = [(U0 - b, U0 - a) for a, b in STAIRS_U]
VAL = [(round(vcx(VALLEYS["E"], z), 2), z) for z in np.arange(96, 113, 2.0)]
KO = [("教室棟 A 3F", "A동 (특별교실) 3층"), ("普通教室棟 B 3F", "B동 일반교실 3층"), ("普通教室棟 3F", "일반교실동 3층"),
      ("管理棟 (1F 묻힘, 2~3F)", "관리동 (교무실)"), ("大階段ホール 12 m", "큰계단 홀 (현관)"), ("体育館", "체육관"), ("食堂·部室棟", "식당·동아리방"),
      ("中庭(2F)", "안뜰 (2층 높이)"), ("渡り廊下 2F", "연결복도 2층"), ("グラウンド", "운동장"), ("園路", "진입로"), ("樹林·円形階段", "숲·원형계단"),
      ("기단 테라스 (L0)", "테라스"), ("녹지 마당", "녹지 마당"), ("뒤뜰 (2F 昇降口)", "뒤뜰 (2층 현관)")]
def ko(t):
    for a_, b_ in KO: t = t.replace(a_, b_)
    return t
for d_ in B + S: d_["n"] = ko(d_["n"])
DATA = dict(X=X, bridge=[110, 172, L0 + FH], xs=[XA, XB, ST], zs=[ZA, ZB, ST], H=HG, B=B, S=S, stairs=STAIRS, L0=L0, L1=L1, LG=LG, FH=FH,
            gate=[U0 - GATE_U, 125.0], dome=[72, 172, TOP + 0.6], round=[U0 - ROUND_U, V0 - ROUND_V], terraceZ=[V0 - 80, V0 - 77])

HTML = r"""<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>학교 v9e-3 3D</title>
<style>:root{--bg:#e9e6df;--fg:#222;--panel:rgba(255,255,255,.88)}
@media (prefers-color-scheme:dark){:root{--bg:#1d1d1b;--fg:#eee;--panel:rgba(30,30,28,.88)}}
html,body{margin:0;height:100%;background:var(--bg);color:var(--fg);font:13px/1.45 -apple-system,"Hiragino Sans","Apple SD Gothic Neo",sans-serif;overflow:hidden}
#ui{position:absolute;left:12px;top:12px;max-width:330px;background:var(--panel);padding:10px 12px;border-radius:8px}
#ui h1{font-size:14px;margin:0 0 6px}#ui button{margin:2px 4px 2px 0;font:inherit;padding:3px 8px}
#ui small{opacity:.75}</style></head><body>
<div id="ui"><h1>학교 v9e-3 — 시오미다이 초등학교 배치 참고</h1>
<div>운동장 __LG__ · 1층 테라스 __L0__ · 안뜰/뒤뜰(2층) __L1__ m</div>
<div style="margin-top:6px"><button data-v="axis">골짜기에서</button><button data-v="bird">조감</button><button data-v="gate">정문</button><button data-v="court">안뜰</button><button data-v="back">뒤(남)</button><button data-v="bridge">구름다리</button><button data-v="deck">다리 위</button></div>
<small>드래그 회전 · 휠 확대 · 우클릭 이동. 북 = 화면 안쪽 -z</small></div>
<script type="importmap">{"imports":{"three":"https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js","three/addons/":"https://cdn.jsdelivr.net/npm/three@0.160.0/examples/jsm/"}}</script>
<script type="module">
import * as THREE from "three"; import {OrbitControls} from "three/addons/controls/OrbitControls.js";
const D = __DATA__;
const R = new THREE.WebGLRenderer({antialias:true}); R.setPixelRatio(Math.min(devicePixelRatio,2)); R.setSize(innerWidth,innerHeight); R.shadowMap.enabled=true; R.shadowMap.type=THREE.PCFSoftShadowMap; document.body.appendChild(R.domElement);
const scene = new THREE.Scene(); scene.background = new THREE.Color(0xcfdbe6); scene.fog = new THREE.Fog(0xcfdbe6, 250, 600);
const cam = new THREE.PerspectiveCamera(45, innerWidth/innerHeight, 0.5, 2000);
const ctl = new OrbitControls(cam, R.domElement); ctl.enableDamping = true;
scene.add(new THREE.HemisphereLight(0xffffff, 0x8a8370, 0.9));
const sun = new THREE.DirectionalLight(0xfff3dd, 1.6); sun.position.set(60, 120, 160); sun.target.position.set(90,25,170);
sun.castShadow = true; sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.4; sun.shadow.mapSize.set(2048,2048); Object.assign(sun.shadow.camera,{left:-120,right:120,top:120,bottom:-120,near:10,far:500}); scene.add(sun, sun.target);
// 지형
const [xa,xb,st]=D.xs,[za,zb]=D.zs, nx=D.H[0].length, nz=D.H.length;
const g = new THREE.PlaneGeometry(xb-xa, zb-za, nx-1, nz-1); g.rotateX(-Math.PI/2);
const pos = g.attributes.position, col=[];
for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const k=j*nx+i; const h=D.H[j][i]; pos.setXYZ(k, xa+i*st, h, za+j*st);
  const t=Math.min(1,Math.max(0,(h-15)/15)); col.push(0.55+0.2*t,0.6+0.12*t,0.45+0.05*t);}
g.setAttribute("color", new THREE.Float32BufferAttribute(col,3)); g.computeVertexNormals();
const terr = new THREE.Mesh(g, new THREE.MeshLambertMaterial({vertexColors:true})); terr.receiveShadow=true; scene.add(terr);
const box=(x0,x1,y0,y1,z0,z1,c,o={})=>{const m=new THREE.Mesh(new THREE.BoxGeometry(x1-x0,y1-y0,z1-z0), new THREE.MeshLambertMaterial({color:c,...o})); m.position.set((x0+x1)/2,(y0+y1)/2,(z0+z1)/2); m.castShadow=m.receiveShadow=true; scene.add(m); return m;};
// 바닥 영역
for(const s of D.S) box(s.x0,s.x1,s.y-0.02,s.y+0.06,s.z0,s.z1,s.col);
// 건물
for(const b of D.B){
  if(b.court){ box(b.x0,b.x1,b.y0,b.y1,b.z0,b.z1,0xb9b3a3); box(b.x0,b.x1,b.y1,b.y1+0.1,b.z0,b.z1,0xe7dfba); continue; }
  const wall = b.hall?0xd9c3a5:0xeeece6;
  box(b.x0,b.x1,b.y0,b.y1,b.z0,b.z1,wall);
  box(b.x0-0.2,b.x1+0.2,b.y1-0.6,b.y1,b.z0-0.2,b.z1+0.2,0xdedad2);   // パラペット
  if(b.floors){ for(let f=0;f<b.floors;f++){ const y=b.y0+f*D.FH+1.0;
      for(const z of [b.z0-0.06,b.z1+0.06]) box(b.x0+1.5,b.x1-1.5,y,y+1.7,z-0.05,z+0.05,0x3b4652);
      box(b.x0+1.5,b.x1-1.5,y+2.3,y+2.45,b.z0-0.6,b.z0,0xcfcac0); } }   // 북측 庇
  if(b.hall){ box(b.x0+1,b.x1-1,b.y0+0.5,b.y1-1.5,b.z0-0.06,b.z0+0.02,0x6f8fa8,{transparent:true,opacity:.8});   // 홀 유리면(谷 쪽)
    // 大階段: 1F→2F 일직선 (홀 안, 반투명 벽 대신 계단만 보이게 지붕 위에 표시하지 않음)
  }
}
// 테라스 계단 무리
for(const [a,b] of D.stairs){ for(let k=0;k<4;k++){ const y=D.LG+(D.L0-D.LG)*(k+1)/4; box(a,b,D.LG,y,D.terraceZ[0]-1.2+k*0.35,D.terraceZ[0]-1.2+(k+1)*0.35,0xc8c2b4);} }
// 大階段 (홀 내부, 단면 보기용으로 홀 서쪽 벽을 반투명하게)
const hall=D.B.find(b=>b.hall); if(hall){ const n=13; for(let k=0;k<n;k++){ const z0=hall.z0+8+k*0.55; box(hall.x0+1,hall.x1-1,D.L0,D.L0+(D.L1-D.L0)*(k+1)/n,z0,z0+0.55,0x9a6a40);} }
// 地学 돔
const dm=new THREE.Mesh(new THREE.SphereGeometry(2.6,24,12,0,Math.PI*2,0,Math.PI/2), new THREE.MeshLambertMaterial({color:0xf4f4f0})); dm.position.set(D.dome[0],D.dome[2],D.dome[1]); dm.castShadow=true; scene.add(dm);
// 正門 기둥, 樹林
for(const dx of [-3,3]) box(D.gate[0]+dx-0.3,D.gate[0]+dx+0.3,D.LG,D.LG+2.2,D.gate[1]-0.3,D.gate[1]+0.3,0x777064);
const tr = D.S.find(s=>s.n.startsWith("숲")); if(tr){ const rnd=(()=>{let s=7;return()=>(s=(s*16807)%2147483647)/2147483647})();
  for(let i=0;i<40;i++){ const x=tr.x0+2+rnd()*(tr.x1-tr.x0-4), z=tr.z0+2+rnd()*(tr.z1-tr.z0-4), h=5+rnd()*4;
    box(x-0.2,x+0.2,tr.y,tr.y+h*0.4,z-0.2,z+0.2,0x6b5a45); const c=new THREE.Mesh(new THREE.SphereGeometry(1.6+rnd(),8,6), new THREE.MeshLambertMaterial({color:0x5f7d4a})); c.position.set(x,tr.y+h*0.6,z); c.castShadow=true; scene.add(c);} }
// 学校前の道 위 담장
for(const [x0,x1] of [[22,D.gate[0]-3],[D.gate[0]+3,158]]) box(x0,x1,D.LG,D.LG+1.4,125.6,125.9,0x8f8a80,{transparent:true,opacity:.55});
// 라벨
const LBL=[];const label=(t,x,y,z)=>{const c=document.createElement("canvas"),s=c.getContext("2d");c.width=512;c.height=96;s.font="bold 40px Hiragino Sans, sans-serif";s.fillStyle="rgba(255,255,255,.85)";s.fillRect(0,0,s.measureText(t).width+24,60);s.fillStyle="#222";s.fillText(t,12,44);
  const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(c),depthTest:false}));sp.scale.set(24,4.5,1);sp.position.set(x+5,y,z);scene.add(sp);LBL.push(sp);};
for(const b of D.B) label(b.n,(b.x0+b.x1)/2,b.y1+3,(b.z0+b.z1)/2);
for(const s of D.S) if(/운동장|테라스|숲/.test(s.n)) label(s.n,(s.x0+s.x1)/2,s.y+2,(s.z0+s.z1)/2);
label("정문",D.gate[0],D.LG+4,D.gate[1]); label("골짜기 끝",62,22,108);
// 시점
const V={axis:[[62,22,96],[62,30,175]], bird:[[200,110,60],[90,26,180]], gate:[[D.gate[0]-4,D.LG+1.6,121],[62,30,170]], court:[[86,D.L1+1.6,193],[86,D.L1+4,215]], back:[[150,70,300],[90,28,180]], bridge:[[110,D.L0+1.6,150],[110,D.L0+5.5,180]], deck:[[104.5,D.L0+2*D.FH+1.6,172],[160,D.L0+2*D.FH+1.0,172]]};
for(const [x0,x1,y0,y1,z0,z1,c,o] of D.X) box(x0,x1,y0,y1,z0,z1,c,o<1?{transparent:true,opacity:o}:{});
label("구름다리 2단: 2층 복도 + 3층 옥상 통로",D.bridge[0],D.bridge[2]+7,D.bridge[1]);
const go=k=>{const [p,t]=V[k]; cam.position.set(...p); ctl.target.set(...t); ctl.update();};
document.querySelectorAll("#ui button").forEach(b=>b.onclick=()=>go(b.dataset.v)); go("bird");
addEventListener("resize",()=>{cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix();R.setSize(innerWidth,innerHeight);});
(function loop(){requestAnimationFrame(loop);ctl.update();for(const sp of LBL)sp.visible=sp.position.distanceTo(cam.position)>45;R.render(scene,cam);})();
</script></body></html>"""
html = HTML.replace("__DATA__", json.dumps(DATA, ensure_ascii=False, default=float)).replace("__LG__", f"{LG}").replace("__L0__", f"{L0}").replace("__L1__", f"{L1}")
os.makedirs(OUT, exist_ok=True); open(os.path.join(OUT, "school_v9e3_3d.html"), "w").write(html); print("saved", len(html))
