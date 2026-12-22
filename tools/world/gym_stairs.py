"""체육관 아래 샛길 LN059의 어귀와 문 앞 받침. 학교 밑 통로는 school_pass.py에 있다."""
import json
import numpy as np


def side_lane(key,pos):
    """LN059. 차도 옆에서 아래로 꺼진 다섯 단을 펴고 마지막 세 단으로 오른다."""
    x,h,z = pos.T
    if key=='R_conc_plain':
        # 문턱 판 아래로 비탈이 꺼진 세 집. 윗면과 폭은 그대로 둔다.
        out = pos.copy()
        for left,right,south,north,level in [(248.2,249.4,152.8,153.8,15.13),
                (253.3,254.6,154.9,156.,15.98),(263.2,264.5,159.,160.1,17.06)]:
            foot = (x>left)&(x<right)&(-z>south)&(-z<north)&(abs(h-level+.2)<.003)
            out[foot,1] = level-1.6
        return out
    hit = (x>242.98)&(x<247.94)&(-z>152.07)&(-z<154.51)
    if not hit.any():
        return pos
    out = pos.copy()
    if key=='R_roji':
        out[hit&(abs(h-13.73)<.002),1] = 14.58
    elif key=='R_conc_stair':
        # 계단과 길을 굽이의 원래 외곽선에 맞춘다. 몸통은 옹벽 밑으로 묻는다.
        out[hit&(h>13.86)&(h<14.51),1] = 14.60
        out[hit&(abs(h-14.645)<.002),1] = 14.717
        out[hit&(abs(h-14.798)<.002),1] = 14.834
    return out


def lane_pads():
    from thresholds import slab
    # 곡선 차도와 좁아진 골목 입구가 만나는 지점을 한 판으로 받친다.
    yield slab([242.62,0,0],[1,0,0],152.048,153.39,0,2.51,14.625,1.86)
    # 세 문 앞에는 비탈과 만나는 콘크리트 받침을 문틀 안까지 깊게 넣는다.
    for x,y,nx,nz,level,left,right,depth in [
            (248.9,153.036,-.373,-.928,15.141,-.68,.72,.66),
            (254.981,155.425,-.346,-.938,15.99,-.47,1.47,.78),
            (263.314,158.971,-.281,-.96,17.071,-1.31,.83,1.03)]:
        forward = np.array([nx,0,nz])/np.hypot(nx,nz)
        yield slab([x,0,-y],forward,left,right,-.094,depth,level,1.7)


def clear_buried(path):
    # 높이 없는 접지 음영 지도에 새 발판 밑 풀의 얼룩이 찍히지 않도록 한다.
    rows = json.loads(path.read_text())
    def buried(row):
        kind,x,h,z = row[:4]
        return (kind in ('sedge','bloom','ajisai','shrub') and
                242.62<x<245.13 and 152.048<-z<153.39 and h<14.60)
    kept = [row for row in rows if not buried(row)]
    path.write_text(json.dumps(kept,separators=(',',':')))
    print('[town12] 체육관 샛길 발판 아래 묻힌 풀',len(rows)-len(kept),'포기 제거')
