"""v12의 실행 자료만 모은 로컬 점검용 압축 파일. Godot 4.8은 대상 컴퓨터에 별도로 필요하다."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse

ROOT = Path(__file__).resolve().parents[2]


def files():
    project = ROOT/'v12'
    for pattern in ('*.gd','*.gd.uid','*.gdshader','*.gdshaderinc','prints/*.jpg','prints/*.jpg.import','*.tscn','project.godot','README.md','baked/.gdignore'):
        yield from project.glob(pattern)
    for name in ('Land.glb','Coast.glb','Roads.glb','Homes.glb','trees.json','walk.bin','routes.json','stoops.json','hill.json','contact.bin','channel.bin','relief.bin','harbor.bin','west.bin','west_trees.json','shade.bin','window_view.bin','trail.bin'):
        yield project/'baked'/name
    world = ROOT/'game10/data/v11'
    yield world/'world_v11.json'
    yield world/'mesh/SM_Paths.glb'
    yield world/'mesh/finish/SM_Finish_C1.glb'
    for tree in ('kusu','kaki','sakura','shrub'):
        yield world/'trees'/f'TR_{tree}.glb'
    for key in ('camera_old','wedding_frame_easel','umbrella_black_closed','umbrella_vinyl_closed'):
        yield ROOT/'assets/props_v10'/f'SM_P_{key}.glb'
    for name in ('ShipporiMincho-Regular-JIS.ttf','OFL_ShipporiMincho.txt'):
        yield ROOT/'game10/ui/fonts'/name
    cc0 = ROOT/'assets/textures/cc0'
    yield cc0/'SOURCES.md'
    for key in ('Asphalt031','Asphalt026C'):
        path = cc0/key/f'{key}_1K-JPG_Color.jpg'
        if path.is_file():
            yield path
    for key in ('Concrete034','Concrete048','Rock020','Ground037','Plaster001','Wood098','WoodSiding009'):
        yield cc0/key/f'{key}_1K-JPG_Color.jpg'


def pack(dest):
    dest.parent.mkdir(exist_ok=True,parents=True)
    scratch = dest.with_suffix('.zip.tmp')
    with ZipFile(scratch,'w',ZIP_DEFLATED,compresslevel=3) as out:
        for path in sorted(files()):
            if not path.resolve().is_relative_to(ROOT) or not path.is_file():
                raise FileNotFoundError(path)
            out.write(path,path.relative_to(ROOT).as_posix())
        out.writestr('START.txt', 'Godot 4.8 / Mobile\r\n압축을 모두 풀고 Godot에서 v12/project.godot를 열어 F5로 실행합니다.\r\nWASD 이동, 마우스 시점, R 복귀, Esc 마우스 해제.\r\n자세한 검사 방법과 지도 출처는 v12/README.md에 있습니다.\r\n'.encode('utf-8-sig'))
    with ZipFile(scratch) as archive:
        bad = archive.testzip()
        if bad:
            raise ValueError(bad)
    scratch.replace(dest)
    print(f'[town12] {dest.name} {dest.stat().st_size/1e6:.1f} MB')


if __name__=='__main__':
    args = argparse.ArgumentParser()
    args.add_argument('dest',type=Path)
    pack(args.parse_args().dest)
