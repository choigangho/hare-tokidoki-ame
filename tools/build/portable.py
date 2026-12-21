"""본편의 실행 자료만 모은 로컬 점검용 압축 파일. Godot 4.8은 대상 컴퓨터에 별도로 필요하다."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse

ROOT = Path(__file__).resolve().parents[2]


def files():
    project = ROOT/'game'
    for folder in ('world','player','shaders','tests'):
        for path in (project/folder).rglob('*'):
            if path.suffix in ('.gd','.uid','.gdshader','.gdshaderinc','.tscn','.json','.jpg','.import'):
                yield path
    for name in ('main.tscn','project.godot','assets/.gdignore'):
        yield project/name
    yield ROOT/'docs/world/README.md'


def pack(dest):
    dest.parent.mkdir(exist_ok=True,parents=True)
    scratch = dest.with_suffix('.zip.tmp')
    with ZipFile(scratch,'w',ZIP_DEFLATED,compresslevel=3) as out:
        for path in sorted(files()):
            if not path.resolve().is_relative_to(ROOT) or not path.is_file():
                raise FileNotFoundError(path)
            out.write(path,path.relative_to(ROOT).as_posix())
        out.writestr('START.txt', 'Godot 4.8 / Mobile\r\n압축을 모두 풀고 Godot에서 game/project.godot를 열어 F5로 실행합니다.\r\nWASD 이동, 마우스 시점, R 복귀, Esc 마우스 해제.\r\n자세한 검사 방법과 지도 출처는 docs/world/README.md에 있습니다.\r\n'.encode('utf-8-sig'))
    with ZipFile(scratch) as archive:
        bad = archive.testzip()
        if bad:
            raise ValueError(bad)
    scratch.replace(dest)
    print(f'[town] {dest.name} {dest.stat().st_size/1e6:.1f} MB')


if __name__=='__main__':
    args = argparse.ArgumentParser()
    args.add_argument('dest',type=Path)
    pack(args.parse_args().dest)
