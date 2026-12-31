"""The public overview is vector data only. Private aerial sheets stay in cache."""
from inspect_roads import *
from tiles import squares,more
from math import ceil

def overview(d):
    im=Image.new('RGB',(2080,1580),'#f8f7f1')
    draw=ImageDraw.Draw(im)
    def tr(p):return (112+2*p[0],1400-2*p[1])
    def font(n):
        for face in ['/System/Library/Fonts/AppleSDGothicNeo.ttc','/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc']:
            if Path(face).exists():return ImageFont.truetype(face,n)
        raise RuntimeError('Korean font missing')
    def label(x,y,msg,size=22):draw.text((x,y),msg,'#203748',font(size))
    label(52,19,'오노미치  /  길 뼈대',41)
    label(1805,28,'100 m',20)
    draw.line((1805,62,2005,62),'#203748',4)
    for x in range(0,931,100):
        draw.line([tr((x,-56)),tr((x,640))],'#dfdfd9')
        label(tr((x,0))[0]-12,1516,str(x),17)
    for y in range(0,641,100):
        draw.line([tr((-26,y)),tr((930,y))],'#dfdfd9')
        label(15,tr((0,y))[1]-9,str(y),17)
    draw.line([tr(p) for p in [(-26,-56),(380,-56),(380,100),(930,100),(930,640),(370,640),(370,340),(-26,340),(-26,-56)]],'#87979e',2)
    for k,z,p,*_ in d['houses']:draw.polygon(list(map(tr,p)),fill='#e4e2da')
    for e in d['edges']:
        rows=e['rows']
        length=0
        for a,b in zip(rows,rows[1:]):
            color=palette['계단' if e['kind']=='골목' and b[7] else e['kind']]
            start,end=np.array(tr(a)),np.array(tr(b))
            s=np.linalg.norm(end-start)
            dashed=a[8] or b[8] or e['estimated'] and not any(r[8] for r in rows)
            parts=max(1,ceil(s))
            for i in range(parts):
                if not dashed or (length+s*i/parts)%9<5.8:
                    draw.line([tuple(start+(end-start)*t/parts) for t in [i,i+1]],color,4)
            length+=s
    for i,(key,color) in enumerate(palette.items()):
        x=85+(i%3)*205;y=140+(i//3)*54
        draw.line((x,y,x+45,y),color,6)
        label(x+58,y-16,key,25)
    for x in range(85,130,12):draw.line((x,250,x+6,250),'#203748',4)
    label(143,234,'추정이 포함된 부분',24)
    label(85,292,'위쪽이 북쪽  ·  단위 m',20)
    label(1060,1465,'국토지리원  /  © OpenStreetMap contributors',21)
    im.save(Path(__file__).with_name('map.png'))

def sheets(cache,d):
    cache=private_dir(cache)
    for key,lines in more(cache).items():gsi[key].extend(lines)
    footprints=sh.STRtree([surface_bounds(e) for e in d['edges']])
    for eastward in (False,True):
        w=5+int(eastward)
        size=345
        sheet=Image.new('RGB',(w*size,w*size))
        for j,(x,y) in enumerate(squares(eastward)):
            src=Image.open(cache/f'{x}_{y}.jpg')
            im=src.crop((0,0,src.width//2,src.height//2)).resize((size,size))
            draw=ImageDraw.Draw(im,'RGBA')
            def tr(p):return ((p[0]-x)*size/100,(y+100-p[1])*size/100)
            for index in sorted(footprints.query(box(x,y,x+100,y+100))):
                e=d['edges'][index]
                for key in ('junction','paving'):
                    if key in e:draw.polygon(list(map(tr,e[key])),'#ffce3980')
                if 'on_paving' in e:continue
                lo=int(e.get('shared_start',False))
                hi=-1 if e.get('shared_end') else None
                for part in bands(e)[lo:hi]:
                    draw.polygon(list(map(tr,part.exterior.coords)),'#ffce3970')
                for col in (3,5):
                    draw.line([tr(p[col:col+2]) for p in e['rows'][lo:hi]],'#ffce39',1)
            for k in ['2201','2221']:
                for line in gsi[k]:draw.line(list(map(tr,line)),'#44ffffbd',1)
            draw.text((3,2),f'{x},{y}','white',stroke_width=1,stroke_fill='black')
            sheet.paste(im,(j%w*size,(w-1-j//w)*size))
        sheet.save(cache/f'after-{int(eastward)}.jpg',quality=95)

if __name__=='__main__':
    data=read(Path(__file__).with_name('roads.json'))
    overview(data)
    if len(sys.argv)>1:sheets(Path(sys.argv[1]),data)
