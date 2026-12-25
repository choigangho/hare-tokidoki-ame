"""구운 결과의 지문. 재료가 그대로면 굽기를 건너뛰고, 다른 곳에서 구워 둔 묶음이 있으면 받아 쓴다.
묶음은 공유 폴더(/mnt/project-files/bake, HARE_SHELF 로 바꿈)에 town-지문.tgz, forest-지문.tgz, cards-지문.tgz, pictures-지문.tar, meshes-지문.tar 로 둔다."""
import hashlib
import json
import os
import subprocess
import sys
import tarfile
import time
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'game/generated'
SHELF = Path(os.environ.get('HARE_SHELF','/mnt/project-files/bake'))
KEEP = {'town':6,'forest':2,'cards':4,'pictures':2,'meshes':3}
WEEKS = 14*24*3600
PLAIN = ('.py','.json','.gd','.gdshader')
# 굽는 데 읽는 파일. bake.py 가 여기 없는 저장소 파일을 열면 멈춘다(watch).
SOURCES = {
    'town': ('tools/world/**/*','tools/terrain/**/*','tools/finish/*.py',
             # 소품을 만드는 나머지 파일은 굽기가 읽지 않는다.
             'tools/mesh/facade.py','tools/mesh/glb.py','tools/mesh/mat_plan.json','game/world/**/*.json',
             'game/assets/map/world_v11.json','game/assets/map/mesh/finish/SM_Finish_C1.glb'),
    'forest': ('tools/trees/*',),
    # 먼 나무 그림(tools/cards/cards.py). 나무의 색을 정하는 Grove.gd 는 자주 바뀌어 넣지 않는다. 색을 바꾸면 --again 으로 다시 찍는다.
    'cards': ('tools/trees/*','tools/cards/*.py','game/tests/Cards.gd','game/world/nature/Cards.gd',
              'game/shaders/GroveLeaf.gdshader','game/shaders/GroveBark.gdshader'),
}


def sources(kind):
    found = {path for pattern in SOURCES[kind] for path in ROOT.glob(pattern)}
    return sorted(path.relative_to(ROOT).as_posix() for path in found
                  if path.is_file() and '__pycache__' not in path.parts and path!=Path(__file__).resolve())


def fingerprint(files):
    """이름과 내용의 지문. 윈도우가 줄 끝을 바꿔 받아도 같다."""
    total = hashlib.sha256()
    for name,path in files:
        raw = path.read_bytes()
        if path.suffix in PLAIN:
            raw = raw.replace(b'\r\n',b'\n')
        total.update(name.encode()+b'\0'+hashlib.sha256(raw).digest())
    return total.hexdigest()[:20]


def key(kind):
    return fingerprint([(name,ROOT/name) for name in sources(kind)])


def watch():
    """재료 목록에 빠진 파일이 있으면 바뀌어도 모르고 건너뛰게 되므로, 여는 순간 멈춘다."""
    known = {__file__,*(str(ROOT/name) for kind in SOURCES for name in sources(kind))}
    root, made = str(ROOT)+os.sep, str(OUT)+os.sep

    def seen(event,args):
        if event!='open' or not isinstance(args[0],(str,Path)):
            return
        path = os.path.abspath(args[0])
        if path.startswith(root) and not path.startswith(made) and '__pycache__' not in path and path not in known and os.path.isfile(path):
            raise SystemExit(f'굽기가 재료 목록에 없는 파일을 읽음: {path}\ntools/world/shelf.py 의 SOURCES 에 더하세요')
    sys.addaudithook(seen)


def digest(path):
    with path.open('rb') as file:
        return hashlib.file_digest(file,'sha256').hexdigest()


def stamp(kind):
    return OUT/f'{kind}.key'


def sound(folder,kind,want):
    """folder 의 결과가 지문 want 로 구운 것이고 파일도 모두 그대로인가."""
    try:
        note = json.loads((folder/f'{kind}.key').read_text(encoding='utf-8'))
        return note['key']==want and all(digest(folder/name)==mark for name,mark in note['files'].items())
    except (OSError,ValueError,KeyError):
        return False


def seal(kind,want,names):
    note = dict(key=want,files={name:digest(OUT/name) for name in names})
    stamp(kind).write_text(json.dumps(note,indent=1),encoding='utf-8')


def unpack(bundle,kind,want):
    """묶음을 옆에 풀어 지문과 파일을 모두 확인한 뒤에만 옮긴다."""
    OUT.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=OUT) as scratch:
        folder = Path(scratch)
        try:
            with tarfile.open(bundle) as tar:
                tar.extractall(folder,filter='data')
        except (OSError,EOFError,tarfile.TarError) as error:
            print('[bake] 묶음을 풀지 못함',bundle.name,error)
            return False
        if not sound(folder,kind,want):
            print('[bake] 묶음이 지금 재료와 맞지 않음',bundle.name)
            return False
        stamp(kind).unlink(missing_ok=True)
        for name in json.loads((folder/f'{kind}.key').read_text(encoding='utf-8'))['files']:
            (OUT/name).parent.mkdir(parents=True,exist_ok=True)
            os.replace(folder/name,OUT/name)
        os.replace(folder/f'{kind}.key',stamp(kind))
    return True


def ready(kind,want):
    """구울 필요가 없으면 참. 이미 있거나 공유 폴더에서 받았다."""
    bundle = SHELF/f'{kind}-{want}.tgz'
    if sound(OUT,kind,want):
        print(f'[bake] {kind} 재료가 그대로라 건너뜀')
        if not bundle.is_file():
            # 커밋하기 전에 구운 것은 커밋한 뒤 다시 부를 때 올린다.
            share(kind,want)
        return True
    if bundle.is_file() and unpack(bundle,kind,want):
        os.utime(bundle)
        print('[bake] 구워 둔 것을 받음',bundle.name)
        return True
    return False


def settled(kind):
    """커밋한 재료로 구운 것만 나눠 쓴다. 고치는 중인 것까지 올리면 쓸 묶음이 밀려난다."""
    listed = subprocess.run(['git','status','--porcelain','--untracked-files=all','--',*[f':(glob){pattern}' for pattern in SOURCES[kind]]],
                            cwd=ROOT,capture_output=True,text=True)
    return listed.returncode==0 and not listed.stdout.strip()


def latest(kind):
    return sorted(SHELF.glob(f'{kind}-*.t*'),key=lambda path:path.stat().st_mtime,reverse=True)


def pictures():
    """tests/Press.gd 가 압축한 그림을 주고받는다. 이름이 원본 그림의 지문이라 재료를 따로 견줄 필요가 없다."""
    store = OUT/'pictures'
    store.mkdir(parents=True,exist_ok=True)
    try:
        there = set()
        for bundle in latest('pictures')[:1]:
            with tarfile.open(bundle) as tar:
                there = set(tar.getnames())
                lack = [part for part in tar.getmembers() if not (store/part.name).exists()]
                tar.extractall(store,lack,filter='data')
            if lack:
                print('[bake] 압축한 그림을 받음',len(lack),'장')
        # 두 주 넘은 것은 빼서 안 쓰는 그림이 쌓이지 않게 한다. 아직 쓰는 그림이면 Press.gd 가 다시 만든다.
        fresh = sorted(path for path in store.iterdir() if time.time()-path.stat().st_mtime<WEEKS)
        if SHELF.is_dir() and not there.issuperset(path.name for path in fresh):
            want = hashlib.sha256('\n'.join(path.name for path in fresh).encode()).hexdigest()[:20]
            half = SHELF/f'.pictures-{want}-{os.getpid()}'
            with tarfile.open(half,'w') as tar:
                for path in fresh:
                    tar.add(path,path.name)
            os.replace(half,SHELF/f'pictures-{want}.tar')
            for old in latest('pictures')[KEEP['pictures']:]:
                old.unlink(missing_ok=True)
            print('[bake] 압축한 그림을 올림',len(fresh),'장')
    except (OSError,EOFError,tarfile.TarError) as error:
        print('[bake] 압축한 그림을 주고받지 못함. Press.gd 로 만들면 됨',error)


def meshes():
    """켜면서 지어 둔 모형(game/world/Vault.gd)을 주고받는다. 이름이 코드와 값의 지문이라 낡은 것이 섞여도 쓰이지 않는다."""
    store, mark = OUT/'meshes', OUT/'meshes.key'
    store.mkdir(parents=True,exist_ok=True)
    try:
        seen = mark.read_text(encoding='utf-8').split() if mark.is_file() else []
        there = set()
        for bundle in latest('meshes')[:KEEP['meshes']]:
            if bundle.name in seen and there:
                continue
            with tarfile.open(bundle) as tar:
                there |= set(tar.getnames())
                lack = [part for part in tar.getmembers() if not (store/part.name).exists()] if bundle.name not in seen else []
                tar.extractall(store,lack,filter='data')
            if lack:
                print('[bake] 지어 둔 모형을 받음',len(lack),'개')
        # 마을을 끝까지 켰을 때 쓴 것만 남기고 나눈다.
        listed = store/'used.txt'
        used = set(listed.read_text(encoding='utf-8').split()) if listed.is_file() else set()
        for path in store.iterdir():
            if path!=listed and path.name not in used and time.time()-path.stat().st_mtime>WEEKS:
                path.unlink()
        used = sorted(name for name in used if (store/name).is_file())
        if SHELF.is_dir() and not there.issuperset(used):
            want = hashlib.sha256('\n'.join(used).encode()).hexdigest()[:20]
            half = SHELF/f'.meshes-{want}-{os.getpid()}'
            with tarfile.open(half,'w') as tar:
                for name in used:
                    tar.add(store/name,name)
            os.replace(half,SHELF/f'meshes-{want}.tar')
            for old in latest('meshes')[KEEP['meshes']:]:
                old.unlink(missing_ok=True)
            print('[bake] 지어 둔 모형을 올림',len(used),'개')
        mark.write_text('\n'.join(path.name for path in latest('meshes')),encoding='utf-8')
    except (OSError,EOFError,tarfile.TarError) as error:
        print('[bake] 지어 둔 모형을 주고받지 못함. 켜면서 새로 지음',error)


def share(kind,want):
    """공유 폴더가 있는 곳에서만 올리고 오래된 묶음을 지운다."""
    if not SHELF.parent.is_dir() or not settled(kind):
        return
    SHELF.mkdir(exist_ok=True)
    half = SHELF/f'.{kind}-{want}-{os.getpid()}'
    try:
        with tarfile.open(half,'w:gz',compresslevel=1) as tar:
            for name in [f'{kind}.key',*json.loads(stamp(kind).read_text(encoding='utf-8'))['files']]:
                tar.add(OUT/name,name)
        os.replace(half,SHELF/f'{kind}-{want}.tgz')
        for old in latest(kind)[KEEP[kind]:]:
            old.unlink(missing_ok=True)
        print('[bake] 다른 곳에서도 쓰게 올림',f'{kind}-{want}.tgz')
    except OSError as error:
        half.unlink(missing_ok=True)
        print('[bake] 올리지 못함. 여기서 쓰는 데는 문제없음',error)


if __name__=='__main__':
    # 공유 폴더가 없는 컴퓨터에서 받을 묶음의 이름. 받아서 HARE_SHELF 폴더에 두면 bake.py 가 알아서 쓴다.
    for kind in SOURCES:
        print(f'{kind}-{key(kind)}.tgz')
    for bundle in latest('pictures')[:1]+latest('meshes')[:1]:
        print(bundle.name)


def lend_light():
    """구운 튕긴 빛(tools/light/town.py)을 공유 폴더에 둔다. 마을이 조금 바뀌어도 그대로 쓰므로 재료의 지문을 견주지 않는다."""
    parts = sorted((OUT/'light').glob('*.bin'))
    if not parts or not SHELF.parent.is_dir():
        return
    SHELF.mkdir(exist_ok=True)
    half = SHELF/f'.light-{os.getpid()}'
    with tarfile.open(half,'w') as tar:
        for path in parts:
            tar.add(path,path.name)
    os.replace(half,SHELF/f'light-{fingerprint([(path.name,path) for path in parts])}.tar')
    for old in latest('light')[2:]:
        old.unlink(missing_ok=True)
    print('[bake] 튕긴 빛을 올림',len(parts),'조각')


def borrow_light():
    """공유 폴더에 새로 구운 튕긴 빛이 있으면 받는다. 없어도 마을은 그대로 켜진다."""
    store, mark = OUT/'light', OUT/'light.key'
    try:
        for bundle in latest('light')[:1]:
            if mark.is_file() and mark.read_text(encoding='utf-8')==bundle.name:
                return
            store.mkdir(parents=True,exist_ok=True)
            with tarfile.open(bundle) as tar:
                tar.extractall(store,filter='data')
            mark.write_text(bundle.name,encoding='utf-8')
            print('[bake] 튕긴 빛을 받음',bundle.name)
    except (OSError,EOFError,tarfile.TarError) as error:
        print('[bake] 튕긴 빛을 받지 못함',error)
