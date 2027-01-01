from pathlib import Path
from struct import pack
from random import Random
from math import sin, cos, pi
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

root = Path(__file__).parent
rng = Random(1986)
header = b'IFF FILE 2.5:TYPE FOLLOWED BY SIZE\0 JAMIE DOORNBOS & MAXIS 1' + bytes(4)


def chunk(tag, ident, data):
    return pack('>4sIHH64s', tag, len(data) + 76, ident, 16, b'') + data


def write(name, title, art, wall=True):
    indexed = art.quantize(254)
    palette = bytes(indexed.getpalette()).ljust(768, b'\0')
    catalog = pack('<hH', -3, 3) + b''.join(b'\1' + s.encode() + b'\0\0' for s in (title, '12', ''))
    data = header + chunk(b'STR#', 0, catalog) + chunk(b'PALT', 1, pack('<4I', 1, 256, 0, 0) + palette)
    for scale, ident in zip((4, 2, 1), (1, 1793, 2049) if wall else (1, 257, 513)):
        w = 64 // scale
        h = 240 // scale
        def pixels(size):
            return np.asarray(art.resize(size, Image.Resampling.LANCZOS).quantize(palette=indexed, dither=0))
        if wall:
            frames = []
            for side, (width, height) in enumerate(((w, h+w//2-1), (w, h+w//2), (2*w, h), (w//4, h-8//scale))):
                y, x = np.indices((height, width))
                if side == 0:
                    y -= (w-1-x)//2
                if side == 1:
                    y -= x//2
                rows = pixels((width, h))[y.clip(0, h-1), x]
                frame = pack('<IHH', 0, height, width)
                frames.append(frame + b''.join(bytes((4, width+4, 3, width)) + row.tobytes() for row in rows) + b'\5\0')
            offsets = [28 + sum(map(len, frames[:i])) for i in range(4)]
            data += chunk(b'SPR#', ident, pack('<7I', 504, 4, 1, *offsets) + b''.join(frames))
        else:
            body = pack('<4IHHI4H', 1000, 1, 1, 16, 2*w-1, w, 1, 1, 255, 0, 0)
            for y, row in enumerate(pixels((2*w, w))):
                skip = abs(w - 1 - 2*y)
                n = 2*(w-skip)-1
                body += pack('<3H', n+7, 0x6000+skip, 0xc000+n) + row[skip:skip+n].tobytes() + b'\0'
            data += chunk(b'SPR2', ident, body + b'\0\xa0')
    (root / ('palm-' + name + ('.wll' if wall else '.flr'))).write_bytes(data)


def velvet(w):
    y, x = np.indices((240, w))
    base = np.array([53, 19, 61]) + (4*np.cos(x/5) + 3*np.cos(x*2) - y/18)[:, :, None]
    for at, color in [(15, [25, 197, 200]), (22, [230, 15, 106]), (216, [220, 12, 88])]:
        distance = abs(y-at)
        base += np.exp(-distance[:, :, None]/5)*color
        base[distance <= 1] = [255, 175, 238] if at != 15 else [136, 255, 255]
    base[y > 223] = [24, 11, 33]
    base[y == 226] = [204, 139, 88]
    return Image.fromarray(base.clip(0, 255).astype('uint8'))


write('velvet', 'Electric Velvet', velvet(64))
mural = velvet(384)
d = ImageDraw.Draw(mural)
for y in range(30, 211):
    t = (y-30)/181
    span = int(145*(1-((y-120)/91)**2)**.5)
    if y < 78 or (y-78)%14 < 12-int(t*6):
        d.line((192-span, y, 192+span, y), (255, int(212*(1-t)**2+15), int(37+171*t)))
ink = (15, 6, 27)
for x, y, sign, size in [(59, 76, 1, 1), (99, 123, 1, .63), (322, 92, -1, 1.07)]:
    for j in range(221-y):
        a = x + sign*(.14*j-.0019*j*j)
        d.line((a-2-j*.022, y+j, a+2+j*.022, y+j), ink)
    for angle in [-2.89, -2.37, -1.85, -1.22, -.67, -.23, .36, .86, 2.25, 2.67]:
        length = rng.uniform(46, 67)*size
        for j in range(int(length)):
            t = j/length
            a = x + j*cos(angle)
            b = y + j*sin(angle) + length*.72*t*t
            h = (sin(t*pi)**.7)*size*rng.uniform(13, 30)
            d.line((a, b-2, a+cos(angle)*h*.65, b+h), ink, 2)
for i in range(6):
    write('dusk'+str(i+1), 'Pacific Sunset '+str(i+1), mural.crop((64*i, 0, 64*i+64, 240)))

bar = velvet(128)
d = ImageDraw.Draw(bar)
for shelf in (85, 142, 199):
    for j in range(51):
        d.line((0, shelf-j, 127, shelf-j), (225-4*j, 120-2*j, 70-j))
    for x in range(5, 128, 12):
        h = rng.randrange(18, 30)
        top = shelf-h
        c = rng.choice(['#197967', '#ba431a', '#703344', '#303c75', '#ac7712'])
        d.rounded_rectangle((x-4, top, x+4, shelf-2), 3, c, '#381329')
        d.rectangle((x-1, top-11, x+1, top+1), c)
        d.rectangle((x-2, top-12, x+2, top-10), '#ffc275')
        d.rectangle((x-3, top+6, x+3, top+13), '#efcd98')
        d.line((x-2, top+2, x-2, shelf-6), '#ffedd9')
    for j, c in enumerate(['#ffdb98', '#ff9351', '#843c37', '#2c1227', '#150916']):
        d.line((0, shelf+j, 127, shelf+j), c)
for i in range(2):
    write('bar'+str(i), 'Last Call '+str(i+1), bar.crop((64*i, 0, 64*i+64, 240)))
rim = velvet(64)
d = ImageDraw.Draw(rim)
for j in range(0, 240, 16):
    for k, c in enumerate(['#9b2054', '#fa308e', '#ffc7ef', '#ff6cb7', '#ce226d', '#701546']):
        d.line((0, j+k, 63, j+k), c)
write('rim', 'Footlights', rim)

y, x = np.indices((256, 512))
u = (x-256)/512 + y/256
v = (256-x)/512 + y/256
edge = np.minimum.reduce([u, v, 1-u, 1-v])
for style, title in [('canopy', 'Pink Cadillac'), ('onyx', 'Black Orchid'), ('wine', 'Merlot'), ('star', 'Star Treatment'), ('line', 'Blue Streak')]:
    sheen = (1+np.cos(2*pi*u))*4 + (1+np.cos(4*pi*v))*2
    art = [25, 12, 33] + sheen[:, :, None]*[1.65, .67, 1.6]
    if style == 'wine':
        art += [82, 0, 20]
    art += (np.exp(-abs(u-v-.39)*14)*11)[:, :, None]*[1.9, .7, 1.65]
    art[edge < .024] = [89, 49, 77]
    art[edge < .012] = [12, 7, 18]
    if style == 'canopy':
        for offset in (.10, .31, .69, .90):
            art += np.exp(-abs(u-offset)*12)[:, :, None]*[380, 15, 95]
            art[abs(u-offset) < .034] = [255, 174, 193]
    if style == 'line':
        for offset in (.43, .57):
            art[abs(v-offset) < .02] = [49, 184, 203]
    tile = Image.fromarray(art.clip(0, 255).astype('uint8'))
    if style == 'star':
        d = ImageDraw.Draw(tile)
        pts = []
        for i in range(16):
            r = 108 if i%4 == 0 else 68 if i%2 == 0 else 19
            pts.append((256+r*sin(i*pi/8), 128+r*cos(i*pi/8)*.5))
        d.polygon(pts, '#daa456', '#fff8c0', 3)
        d.ellipse((246, 122, 266, 134), '#fff9da')
    write(style, title, tile, False)


def tubes(panel, paths, color, width=6):
    light = Image.new("RGB", panel.size)
    d = ImageDraw.Draw(light)
    for path in paths:
        d.line(path, color, width, joint="curve")
    for radius, gain in [(10, .58), (3, .65)]:
        halo = light.filter(ImageFilter.GaussianBlur(radius))
        panel.paste(ImageChops.add(panel, halo.point(lambda x: x*gain)))
    panel.paste(ImageChops.add(panel, light))
    for path in paths:
        ImageDraw.Draw(panel).line(path, '#fff6db', max(2,width//3), joint="curve")

pink, aqua = '#ff0056', '#00fadc'
for name, title in [('front','Fan Club'), ('lantern','Rose Glass'), ('crown','Sky Room')]:
    panel = Image.new('RGB',(64,240),'#110b1b')
    d = ImageDraw.Draw(panel)
    for x in range(64):
        v = int(10+5*cos(x*pi/8)+6*sin(x*pi/64))
        d.line((x, 30, x, 215), (v+4, v, v+10))
    for y in (3, 32, 215, 234):
        d.line((0, y, 63, y), '#edab52', 3)
    if name != 'front':
        d.rectangle((8, 39, 55, 207), '#351126', '#ffbc62', 3)
        for y in range(44, 203):
            a = (y-44)/159
            d.line((13,y,50,y), (255,int(35+185*a),int(120-55*a)))
        for x in (16,20,40,47):
            d.line((x,44,x,202),'#ffd7af',2)
        for y in (73,172):
            d.rectangle((12,y,51,y+5),'#4a1d28')
        d.rectangle((30,43,33,203),'#5a2930')
        tubes(panel,[[(22,93),(22,157)],[(41,93),(41,157)]],'#ff8b20',5)
    else:
        for i in range(-3,4):
            x = 32+i*9
            y = 95+abs(i)*15
            d.line((32,209,x,y),'#ac753a',4)
            d.line((32,209,x,y),'#ffe698',2)
            d.ellipse((x-2,y-2,x+2,y+2),'#ffd572')
    tubes(panel,[[(0,13),(63,13)],[(0,24),(63,24)]],pink,7)
    tubes(panel,[[(0,225),(63,225)]],aqua if name=='crown' else pink,6)
    write(name,title,panel)

panel = Image.new('RGB',(256,240),'#100818')
d = ImageDraw.Draw(panel)
for side in (-1,1):
    for i in range(3):
        x=128+side*(104+9*i)
        d.rectangle((x-3,0,x+3,239),'#965821')
        d.line((x-1,0,x-1,239),'#ffdf86',3)
fan=[]
for sign in (-1,1):
    for i in range(3):
        y=9+i*44
        r=53+i*19
        fan.append([(128,212),(128+sign*r,y+21),(128,y)])
    for i in (0,1):
        fan.append([(128,151),(128+sign*(18+22*i),20+9*i)])
tubes(panel,fan,pink,5)
leaves=[[(123,231),(123,147)],[(133,231),(133,147)]]
for sign in (-1,1):
    for w,h in [(32,78),(69,29),(73,-22)]:
        leaves.append([(128+sign*int(w*t),145-int(h*t+82*t*(1-t))) for t in np.linspace(0,1,55)])
        leaves.append([(128+sign*int(w*t),145-int(h*t+26*t*(1-t))) for t in np.linspace(0,1,55)])
for path in leaves:
    d.line(path,'#081822',13)
tubes(panel,leaves,aqua,5)
for i in range(4):
    write('crest'+str(i+1),'Palm Royale '+str(i+1),panel.crop((i*64,0,i*64+64,240)))
