"""가림 자료(occluders.bin)와 짝이 되는 집·땅 파일을 확인한다. 검사에서도 쓰므로 NumPy 없이 돈다."""
import hashlib
import struct

PAIRS = ('Land','Roads','Homes')


def marks(folder):
    """짝이 되는 집·땅 파일의 크기와 지문. 어긋난 자료로 보여야 할 것을 숨기지 않게 한다."""
    return b''.join(struct.pack('<I',len(raw))+hashlib.md5(raw).digest()
                    for raw in ((folder/f'{name}.glb').read_bytes() for name in PAIRS))


def fresh(folder):
    raw = (folder/'occluders.bin').read_bytes()
    return raw[:4]==b'OC13' and raw[12:72]==marks(folder)
