"""본편의 실행 자료만 모은 로컬 점검용 압축 파일. Godot 4.8은 대상 컴퓨터에 별도로 필요하다."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import argparse

ROOT = Path(__file__).resolve().parents[2]


# 맥 전용 Fab 파일은 묶지 않고 배포판에서 쓸 대체 재질을 검사한다.
LOCAL_FALLBACKS = {
    'assets/fab/DriedAsphalt/T_tkdhffqaw_1K_B.jpg': 'assets/textures/cc0/Asphalt031/Asphalt031_1K-JPG_Color.jpg',
    'assets/fab/RustyCorrugated/T_teckfepq_1k_B.png': 'assets/textures/cc0/CorrugatedSteel005/CorrugatedSteel005_1K-JPG_Color.jpg',
    'assets/fab/StoneSurface/T_rfyhr1p0_1K_B.jpg': 'assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg',
    'assets/fab/ConcreteBlock/T_ugsifevlw_1K_B.jpg': 'assets/textures/cc0/Concrete048/Concrete048_1K-JPG_Color.jpg',
    'assets/fab/Gravel/T_omfrI0_1K_B.jpg': 'assets/textures/cc0/Gravel023/Gravel023_1K-JPG_Color.jpg',
}


def files():
    """실행 자료와, 색 그림에 짝으로 있는 거칠기 그림(Finish.gd 가 읽는다)"""
    seen = set()
    for path in listed():
        if path not in seen:
            seen.add(path)
            yield path
        if '_Color.' in path.name:
            pair = path.with_name(path.name.split('_Color.')[0]+'_ORM.jpg')
            if pair.is_file() and pair not in seen:
                seen.add(pair)
                yield pair


def listed():
    project = ROOT/'game'
    for folder in ('world','player','shaders','tests','prints'):
        for path in (project/folder).rglob('*'):
            if path.suffix in ('.gd','.uid','.gdshader','.gdshaderinc','.tscn','.json','.jpg','.import'):
                yield path
    for name in ('main.tscn','project.godot','generated/.gdignore','assets/.gdignore'):
        yield project/name
    yield ROOT/'docs/world/README.md'
    for name in ('Land.glb','Coast.glb','EastPagoda.glb','Roads.glb','Homes.glb','trees.json','walk.bin','east_pagoda_walk.bin','east_pagoda_meta.json','tread.bin','occluders.bin','routes.json','stoops.json','hill.json','contact.bin','channel.bin','relief.bin','harbor.bin','west.bin','west_trees.json','shade.bin','window_view.bin','trail.bin'):
        yield project/'generated'/name
    # 신사 뒤 숲(Grove.gd)
    for name in ('oak0','oak1','oak2','oak3','matsu0','matsu1','sugi0','sugi1','sugi2'):
        for size in ('','_far','_close','_thin'):
            yield project/f'generated/forest/{name}{size}.glb'
    for name in ('shii0','shii1','momiji0','momiji1','young0','young1'):
        for size in ('','_far','_thin'):
            yield project/f'generated/forest/{name}{size}.glb'
    for name in ('shrub0','shrub1','fern0','fern1','fern2','take0','take1','take2','tuft0','tuft1','tuft2','litter0','litter1','litter2','twigs0','twigs1','stone0','stone1','stone2'):
        yield project/f'generated/forest/{name}.glb'
        if not name.startswith(('fern','twigs')):
            yield project/f'generated/forest/{name}_thin.glb'
    for name in ('bark_sugi','bark_shii','bark_matsu','moss','floor','twig_shii','twig_momiji','twig_sugi','twig_matsu','twig_fern','twig_take','blade','litter'):
        for channel in ('Color','Normal'):
            yield project/f'generated/forest/{name}_{channel}.png'
    # 먼 나무 그림(tools/cards/cards.py). 굽지 않은 곳에서는 가벼운 모형으로 묶는다.
    yield from sorted((project/'generated/cards').glob('*.*'))
    for path in ('Ground037/Ground037_1K-JPG_Color.jpg','Ground037/Ground037_1K-JPG_NormalGL.jpg','Concrete048/Concrete048_1K-JPG_Color.jpg','Concrete048/Concrete048_1K-JPG_NormalGL.jpg'):
        yield project/'assets/textures/cc0'/path
    world = project/'assets/map'
    yield world/'world_v11.json'
    yield world/'mesh/SM_Paths.glb'
    yield world/'mesh/finish/SM_Finish_C1.glb'
    for tree in ('kusu','kaki','sakura','shrub'):
        yield world/'trees'/f'TR_{tree}.glb'
    for key in ('camera_old','club_camera','bicycle','gomi_station','busstop_shelter','film_new','postbox_round','wedding_frame_easel','umbrella_black_closed','umbrella_vinyl_closed'):
        yield project/'assets/props'/f'SM_P_{key}.glb'
    # 두 구역이 함께 쓰는 거리 소품(StreetProps.gd)
    yield from sorted((project/'assets/props/street').glob('*.glb'))
    # 뽑아 둔 잡초와 마른 잎의 자리
    yield from sorted((project/'assets/sow').glob('*'))
    for name in ('ShipporiMincho-Regular-JIS.ttf','OFL_ShipporiMincho.txt','PretendardJP-Medium.otf','OFL_Pretendard.txt'):
        yield project/'assets/fonts'/name
    yield project/'assets/textures/gen'/'p_conc_broom_Color.png'
    for channel in ('Color','NormalGL'):
        yield project/'assets/textures/gen'/f'p_tw_brick_english_{channel}.png'
    for animal in ('cat_tabby','cat_calico','cat_ginger','cat_grey','cat_black','kite','goldfish',
                   'bird_sparrow','bird_pigeon','bird_gull','bird_whiteeye','bird_wagtail','bird_swallow',
                   'insect_reddragon','insect_bluedragon','insect_whitefly','insect_bluefly','insect_swallowfly'):
        yield project/'assets/animals'/f'{animal}.glb'
    # 실내(world/rooms)
    for path in sorted((project/'assets/rooms').iterdir()):
        if path.suffix in ('.glb','.png','.jpg','.json','.bin'):
            yield path
    # 동물 소리(Voices.gd)
    yield from sorted((project/'assets/audio/animals').glob('*.ogg'))
    yield project/'assets/audio/animals/CREDITS.md'
    # 바람과 비 소리(weather/Sound.gd)
    yield from sorted((project/'assets/audio/weather').iterdir())
    # 상점가에서 튕긴 빛(Bounce.gd)
    yield project/'assets/light/arcade.bin'
    # 1인칭 몸(player/body)과 발소리
    yield project/'assets/characters/body/UAL1_Standard.glb'
    yield project/'assets/audio/sfx/bag_drop.ogg'
    yield from sorted((project/'assets/audio/town10/steps').glob('*.ogg'))
    # 새 게임 소리(story/sound)
    yield from sorted((project/'assets/audio/story').iterdir())
    # 마을 길 둘레에서 튕긴 빛(TownLight.gd)
    yield from sorted((project/'generated/light').glob('*.bin'))
    # 켜면서 지어 둔 모형. 없으면 처음 켤 때 짓는다.
    listed = project/'generated/meshes/used.txt'
    if listed.is_file():
        yield from (path for name in listed.read_text(encoding='utf-8').split() if (path := project/'generated/meshes'/name).is_file())
    # 공통 마감(Finish.gd)의 요철
    yield project/'assets/sky/air.png'
    yield project/'assets/textures/gen/finish_detail.png'
    yield project/'assets/textures/gen/finish_grain.png'
    yield project/'assets/textures/gen/finish_parts.webp'
    yield project/'assets/textures/gen/surface_marks.png'
    for channel in ('Color','NormalGL'):
        yield project/'assets/textures/gen'/f'kusu_bark_{channel}.png'
    # 낡은 석축의 화강암 알갱이(StoneFace.gd)
    for channel in ('Color','NormalGL'):
        yield project/'assets/textures/gen'/f'gravel_{channel}.png'
    # BackLane.gd의 벽과 바닥
    for key in ('p_kakunami','p_siding_wood','p_wood_fade','p_siding_rib','p_mortar_spray','p_mortar_old','p_tw_n45_akacha','paving','p_conc_broom'):
        for channel in ('Color','NormalGL'):
            yield project/'assets/textures/gen'/f'{key}_{channel}.png'
    # LaneShore.gd와 LaneMouth.gd의 벽·돌·천막
    for key in ('p_siding_stone','p_lithin','p_spandrel','p_stone_riser','p_shikkui','p_conc_broom','p_tw_brick_stretcher','p_asphalt_patched','p_block_cmu','p_granite_tread','p_tin_rust','p_stone_rubble'):
        for channel in ('Color','NormalGL'):
            yield project/'assets/textures/gen'/f'{key}_{channel}.png'
    # 골목 석축과 모서리돌, TeaLane.gd의 문 유리(tools/world/lane_skins.py)
    for key in ('p_stone_yatsumi','p_stone_ishigaki','p_stone_quoin','p_block_stained','p_fence_rust','p_bank_mortar','p_stone_aged','p_stone_grain','p_conc_pebbled','p_conc_streaked','p_asphalt_worn','p_glass_leaf'):
        for channel in ('Color','NormalGL'):
            yield project/'assets/textures/gen'/f'{key}_{channel}.png'
    # ShopKit.gd의 타일과 모르타르
    for key in ('p_tw_border_beige','p_mortar_spray','p_mortar_old'):
        for channel in ('Color','NormalGL'):
            yield project/'assets/textures/gen'/f'{key}_{channel}.png'
    # ShrineBack.gd의 덤불 잔가지
    yield project/'assets/textures/gen/p_sprig_Color.png'
    # PlazaHouse.gd의 기와
    for channel in ('Color','NormalGL'):
        yield project/'assets/textures/gen'/f'p_kawara_ibushi_{channel}.png'
    # BayLane.gd의 골목 바닥 알갱이
    yield project/'assets/textures/gen/asphalt_Color.png'
    # N142 모퉁이의 닳은 콘크리트와 아스팔트 덧댐
    for name in ('p_asphalt_patched_Color','p_conc_rough_Color'):
        yield project/'assets/textures/gen'/f'{name}.png'
    # TeaLane.gd의 자갈 공터
    yield project/'assets/textures/gen/gravel_Color.png'
    cc0 = project/'assets/textures/cc0'
    yield cc0/'SOURCES.md'
    yield cc0/'CorrugatedSteel005/CorrugatedSteel005_1K-JPG_Color.jpg'
    for key in ('Asphalt031','Asphalt026C','Gravel023','Rocks006','Concrete034','Concrete048','Rock020','Ground037','Plaster001','Wood098','WoodSiding009'):
        yield cc0/key/f'{key}_1K-JPG_Color.jpg'
    # [구역 E01]
    # [구역 E02]
    # [구역 E06] 자기 구역 줄 바로 아래에만 더한다(AGENTS.md 여러 구역 동시 작업)
    # [구역 E11]
    # [구역 E14]
    for key in ('p_tile_square','p_tw_m50_beige','p_alc'):
        for channel in ('Color','NormalGL'):
            yield project/'assets/textures/gen'/f'{key}_{channel}.png'
    # [구역 E15]
    # [구역 E25]
    # [구역 E35]
    # [구역 E42]
    # [구역 끝]


def pack(dest):
    dest.parent.mkdir(exist_ok=True,parents=True)
    scratch = dest.with_suffix('.zip.tmp')
    with ZipFile(scratch,'w',ZIP_DEFLATED,compresslevel=3) as out:
        for path in sorted(files()):
            if not path.resolve().is_relative_to(ROOT) or not path.is_file():
                raise FileNotFoundError(path)
            out.write(path,path.relative_to(ROOT).as_posix())
        out.writestr('START.txt', 'Godot 4.8 / Forward+\r\n압축을 모두 풀고 Godot에서 game/project.godot를 열어 F5로 실행합니다.\r\nWASD 이동, 마우스 시점, R 복귀, Esc 마우스 해제.\r\n자세한 검사 방법과 지도 출처는 docs/world/README.md에 있습니다.\r\n'.encode('utf-8-sig'))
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
