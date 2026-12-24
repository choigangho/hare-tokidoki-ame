"""맥에서 한계 시험(tests/Limit.gd)을 돌리며 메모리를 지켜본다. 맥이 버거워지면 그 묶음만 끄고 다음 묶음으로 간다.

python3 tools/agent/limit.py /tmp/hare-limit
python3 tools/agent/limit.py /tmp/hare-limit --groups MSAA_2배,폴리곤
묶음마다 게임을 새로 켠다. 메모리를 많이 쓰는 것이 다른 단계의 결과를 끊지 않고, 앞에서 쓴 메모리가 섞이지 않는다.
끄는 때: 남은 메모리가 --free 퍼센트 아래로 세 번 이어지거나, 스왑이 처음보다 --swap GB 넘게 늘거나, --minutes 가 지났을 때.
"""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
GROUPS = {
    '빛': ['--only-stack','구석 그늘,화면 반사,입체 안개,창마다 등,가까이 되비치는 빛,비침 상자 촘촘히,먼 모형 그대로'],
    '그림자': ['--only-stack','번지는 해 그림자,등불 그림자'],
    'MSAA_2배': ['--msaa','2','--only-stack','구석 그늘,화면 반사'],
    'MSAA_4배': ['--msaa','4','--only-stack','구석 그늘,화면 반사'],
    '겹치기': ['--only','겹치기','--stack','16'],
    '폴리곤': ['--only','없음','--heavy','--airs','0'],
    '되비치는_빛': ['--only','되비치는 빛'],
}


def read(name):
    return subprocess.run(['sysctl','-n',name],capture_output=True,text=True).stdout.strip()


def swap_gb():
    found = re.search(r'used = ([\d.]+)M',read('vm.swapusage'))
    return float(found.group(1))/1024 if found else 0.


def free_percent():
    text = read('kern.memorystatus_level')
    return int(text) if text.isdigit() else 100


def gather(folder):
    """조금씩 어긋나게 찍은 여러 장을 밝기 그대로 평균 내 한 장으로 남긴다."""
    import numpy as np
    from PIL import Image
    curve = (np.arange(256)/255.)**2.2
    for sheets in sorted(folder.glob('*_겹치기')):
        files = sorted(sheets.glob('*.png'))
        if not files:
            continue
        total = 0.
        for file in files:
            with Image.open(file) as image:
                total = total+curve[np.asarray(image.convert('RGB'))]
        mean = (total/len(files))**(1/2.2)*255
        Image.fromarray(mean.round().astype('uint8')).save(folder/f'{sheets.name}.png')
        shutil.rmtree(sheets)
        print(f'[limit] {sheets.name}: {len(files)}장')


def baking():
    return subprocess.run(['pgrep','-f','tools/world/bake.py'],capture_output=True).returncode==0


def rest(minutes):
    """다른 굽기가 끝나고 메모리가 돌아올 때까지 기다린다."""
    end = time.monotonic()+minutes*60
    while baking() or free_percent()<40:
        if time.monotonic()>end:
            return False
        time.sleep(5)
    return True


def climb(name,options,extra):
    """묶음 하나를 새로 켜서 잰다."""
    folder = options.out/name
    folder.mkdir(parents=True,exist_ok=True)
    log = folder/'limit.log'
    first = swap_gb()
    start = time.monotonic()
    # Limit.gd 는 같은 옵션이 둘이면 앞의 것을 읽으므로, 직접 준 옵션을 앞에 둔다.
    command = [sys.executable,str(HERE/'render.py'),'--renderer','forward_plus','--resolution',options.resolution,
               '--timeout',str(options.minutes*60+30),'--script','res://tests/Limit.gd','--','--out',str(folder.resolve()),*extra,*GROUPS[name]]
    why = ''
    low = 0
    least = 100
    most = 0.
    history = []
    with log.open('w') as out:
        # 따로 묶어 띄워, 끌 때 이 시험이 띄운 것만 끈다.
        child = subprocess.Popen(command,stdout=out,stderr=subprocess.STDOUT,start_new_session=True)
        try:
            while child.poll() is None:
                time.sleep(1)
                free = free_percent()
                grown = swap_gb()-first
                least = min(least,free)
                most = max(most,grown)
                history.append([round(time.monotonic()-start),free,round(grown,2)])
                low = low+1 if free<options.free else 0
                if low>=3:
                    why = f'남은 메모리 {free}%'
                elif grown>options.swap:
                    why = f'스왑이 {grown:.1f}GB 늘어남'
                elif time.monotonic()-start>options.minutes*60:
                    why = '시간이 다 됨'
                if why:
                    break
        finally:
            if child.poll() is None:
                os.killpg(child.pid,signal.SIGKILL)
                child.wait()
    (folder/'memory.json').write_text(json.dumps(history))
    lines = [line for line in log.read_text(errors='replace').splitlines() if line.startswith('[limit]') or 'SCRIPT ERROR' in line or 'SHADER ERROR' in line]
    print('\n'.join(lines))
    gather(folder)
    print(f'[limit] {name}: 가장 적게 남은 메모리 {least}%, 늘어난 스왑 {most:.1f}GB, {(time.monotonic()-start)/60:.1f}분')
    if why:
        print(f'[limit] {name} 멈춤: {why}. 마지막으로 시작한 단계에서 버거워진 것입니다.')
    if baking():
        print(f'[limit] {name}: 재는 동안 다른 작업이 마을을 굽고 있었습니다. 이 묶음은 다시 재세요.')


def main():
    parser = argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('out',type=Path)
    parser.add_argument('--groups',default=','.join(GROUPS),help='재는 묶음. 기본은 모두')
    parser.add_argument('--free',type=int,default=12)
    parser.add_argument('--swap',type=float,default=2.)
    parser.add_argument('--minutes',type=float,default=12.,help='묶음 하나에 쓰는 시간')
    parser.add_argument('--resolution',default='960x540')
    # -- 뒤에 적은 것은 Limit.gd 로 그대로 넘긴다.
    given = sys.argv[1:]
    cut = given.index('--') if '--' in given else len(given)
    extra = given[cut+1:]
    options = parser.parse_args(given[:cut])
    if sys.platform!='darwin':
        parser.error('맥에서만 씁니다.')
    names = options.groups.split(',')
    for name in names:
        if name not in GROUPS:
            parser.error(f'{name} 묶음은 없습니다. 있는 것: '+', '.join(GROUPS))
    for name in names:
        if not rest(5):
            print(f'[limit] {name} 건너뜀: 다른 작업이 굽고 있거나 남은 메모리가 {free_percent()}%입니다.')
            continue
        print(f'[limit] === {name}',flush=True)
        climb(name,options,extra)


if __name__=='__main__':
    main()
