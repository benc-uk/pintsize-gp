"""Draw the game's pixel type, title mark and vehicle atlas at their native resolution."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1] / 'game' / 'art'
ART.mkdir(parents=True, exist_ok=True)
INK = '#161333'
WHITE = '#fff9e4'
GOLD = '#ffdc42'
CYAN = '#5bf5fc'
NEAREST = Image.Resampling.NEAREST


def star(d, x, y, size, colour=WHITE):
    d.polygon([(x, y-size), (x+1, y-1), (x+size, y), (x+1, y+1), (x, y+size),
               (x-1, y+1), (x-size, y), (x-1, y-1)], colour)


def disc(d, x, y, r, fill, outline=None, width=1):
    d.ellipse((x-r, y-r, x+r, y+r), fill, outline, width)


def paste(im, sprite, x, y, angle=0):
    if angle:
        sprite = sprite.rotate(angle, resample=NEAREST, expand=True)
    im.paste(sprite, (int(x)-sprite.width//2, int(y)-sprite.height//2), sprite)


def make_font():
    # One 5-bit word per scanline. The atlas uses ASCII cell indices.
    letters = {
        'A': [14, 17, 17, 31, 17, 17, 17], 'B': [30, 17, 17, 30, 17, 17, 30],
        'C': [15, 16, 16, 16, 16, 16, 15], 'D': [30, 17, 17, 17, 17, 17, 30],
        'E': [31, 16, 16, 30, 16, 16, 31], 'F': [31, 16, 16, 30, 16, 16, 16],
        'G': [15, 16, 16, 23, 17, 17, 15], 'H': [17, 17, 17, 31, 17, 17, 17],
        'I': [31, 4, 4, 4, 4, 4, 31], 'J': [31, 2, 2, 2, 2, 18, 12],
        'K': [17, 18, 20, 24, 20, 18, 17], 'L': [16, 16, 16, 16, 16, 16, 31],
        'M': [17, 27, 21, 21, 17, 17, 17], 'N': [17, 25, 25, 21, 19, 19, 17],
        'O': [14, 17, 17, 17, 17, 17, 14], 'P': [30, 17, 17, 30, 16, 16, 16],
        'Q': [14, 17, 17, 17, 21, 18, 13], 'R': [30, 17, 17, 30, 20, 18, 17],
        'S': [15, 16, 16, 14, 1, 1, 30], 'T': [31, 4, 4, 4, 4, 4, 4],
        'U': [17, 17, 17, 17, 17, 17, 14], 'V': [17, 17, 17, 17, 17, 10, 4],
        'W': [17, 17, 17, 21, 21, 27, 17], 'X': [17, 17, 10, 4, 10, 17, 17],
        'Y': [17, 17, 10, 4, 4, 4, 4], 'Z': [31, 1, 2, 4, 8, 16, 31],
        '0': [14, 17, 19, 21, 25, 17, 14], '1': [4, 12, 4, 4, 4, 4, 14],
        '2': [30, 1, 1, 14, 16, 16, 31], '3': [30, 1, 1, 14, 1, 1, 30],
        '4': [2, 6, 10, 18, 31, 2, 2], '5': [31, 16, 16, 30, 1, 1, 30],
        '6': [14, 16, 16, 30, 17, 17, 14], '7': [31, 1, 2, 4, 8, 8, 8],
        '8': [14, 17, 17, 14, 17, 17, 14], '9': [14, 17, 17, 15, 1, 1, 14],
        ':': [0, 4, 4, 0, 4, 4, 0], '.': [0, 0, 0, 0, 0, 6, 6],
        '-': [0, 0, 0, 14, 0, 0, 0], '/': [1, 1, 2, 4, 8, 16, 16],
        '+': [0, 4, 4, 31, 4, 4, 0], '!': [4, 4, 4, 4, 4, 0, 4],
        '?': [14, 17, 1, 2, 4, 0, 4], '>': [8, 12, 14, 15, 14, 12, 8],
        '<': [2, 6, 14, 30, 14, 6, 2], '^': [4, 14, 31, 4, 4, 4, 4],
        'v': [4, 4, 4, 4, 31, 14, 4], '[': [0, 4, 12, 31, 12, 4, 0],
        ']': [0, 4, 6, 31, 6, 4, 0], '*': [4, 4, 14, 31, 14, 4, 4],
        "'": [4, 4, 8, 0, 0, 0, 0], '%': [25, 26, 2, 4, 8, 11, 19],
    }
    font = Image.new('RGBA', (16*6, 8*8))
    for c, rows in letters.items():
        for y, row in enumerate(rows):
            for x in range(5):
                if row & (16 >> x):
                    font.putpixel((ord(c) % 16 * 6 + x, ord(c) // 16 * 8 + y), (255,)*4)
    font.save(ART / 'type.png')


def make_logo():
    glyphs = {
        'P': (32, [(0,40),(0,0),(26,0),(32,6),(32,22),(26,28),(12,28),(12,40)],
              [(12,9),(20,9),(21,10),(21,18),(20,19),(12,19)]),
        'I': (12, [(0,0),(12,0),(12,40),(0,40)]),
        'N': (34, [(0,40),(0,0),(12,0),(23,21),(23,0),(34,0),(34,40),(22,40),
                   (11,19),(11,40)]),
        'T': (32, [(0,0),(32,0),(32,10),(22,10),(22,40),(10,40),(10,10),(0,10)]),
        'S': (32, [(0,40),(0,31),(19,31),(21,29),(21,25),(6,25),(0,19),(0,6),(6,0),
                   (32,0),(32,9),(13,9),(11,11),(11,15),(26,15),(32,21),(32,34),(26,40)]),
        'Z': (32, [(0,40),(0,31),(17,10),(0,10),(0,0),(32,0),(32,9),(15,30),(32,30),(32,40)]),
        'E': (29, [(0,0),(29,0),(29,9),(12,9),(12,15),(26,15),(26,24),(12,24),
                   (12,31),(29,31),(29,40),(0,40)]),
        'G': (34, [(7,0),(34,0),(34,10),(14,10),(12,12),(12,29),(14,31),(23,31),
                   (23,25),(18,25),(18,17),(34,17),(34,40),(7,40),(0,33),(0,7)]),
    }
    im = Image.new('RGBA', (448, 78))
    d = ImageDraw.Draw(im)
    for x, y, w, col in [(2,20,86,'#54edff'), (13,29,65,'#2b97ee'), (28,38,49,'#3053bb'),
                         (18,50,68,'#f54a46'), (37,59,55,'#fa9833'), (346,52,79,'#ff4848'),
                         (366,62,44,'#f09222')]:
        d.polygon([(x,y),(x+w,y),(x+w-4,y+6),(x+10,y+6)], INK)
        d.polygon([(x+4,y+1),(x+w-2,y+1),(x+w-5,y+4),(x+10,y+4)], col)
    # Wind-blown chequers peeking out behind the title.
    for i in range(8):
        for j in range(5):
            def flag(a, b):
                return 375+9*a-3*b, 9+9*b+[0, -2, -3, -3, -1, 1, 1, -1, -4][a]
            d.polygon([flag(i,j),flag(i+1,j),flag(i+1,j+1),flag(i,j+1)],
                      WHITE if (i+j) % 2 else INK)
    for title, x0, palette in [
        ('PINTSIZE', 52, ('#ffffff', '#fffde6', '#d9f7ff', '#93e3ff', '#528de9', '#2761bd')),
        ('GP', 303, ('#ffffb2', '#ffe739', '#ffc429', '#ff9428', '#ed4836', '#b42348')),
    ]:
        layer = Image.new('L', im.size)
        pen = ImageDraw.Draw(layer)
        x = x0
        for c in title:
            w, shape, *holes = glyphs[c]
            for path, value in [(shape, 255)]+[(hole, 0) for hole in holes]:
                pen.polygon([(x+u+(40-v)//4, 12+v) for u, v in path], value)
            x += w+4
        def stamp(mask, colour, dx=0, dy=0):
            im.paste(colour, (dx, dy, dx+im.width, dy+im.height), mask)
        border = layer.filter(ImageFilter.MaxFilter(9))
        stamp(border, '#0a0b26', -3, 9)
        stamp(border, '#394a99', -2, 7)
        stamp(border, INK, -1, 4)
        stamp(border, INK)
        for i in range(6, 0, -1):
            stamp(layer, palette[5], -i//3, i)
        stamp(layer, palette[4], 0, 2)
        for y in range(12, 53):
            c = 0 if y < 15 else 1 if y < 30 else 2 if y < 34 else 3 if y < 49 else 4
            im.paste(palette[c], (0,y,im.width,y+1), layer.crop((0,y,im.width,y+1)))
    star(d, 72, 12, 8, 'white')
    star(d, 294, 51, 6, 'white')
    star(d, 380, 13, 7)
    im.save(ART / 'title.png')


def make_backdrop():
    y, x = np.indices((360, 640))
    light = np.maximum(0, 1-((x-325)/390)**2-((y-102)/280)**2)
    grid = (((x+y//3)//26+y//26) % 2) * 5
    dots = ((x % 4 == 0) & (y % 4 == 0)) * 6
    layers = [base+amp*light+grid+dots for base, amp in ((16, 25), (15, 43), (46, 88))]
    im = Image.fromarray(np.uint8(np.stack(layers, axis=2)))
    d = ImageDraw.Draw(im)
    rng = Random(27)
    for i in range(78):
        x = rng.choice([rng.randrange(-70, 160), rng.randrange(417, 650)])
        y = rng.randrange(12, 304)
        w = rng.randrange(8, 108)
        d.polygon([(x,y),(x+w,y),(x+w-4,y+2),(x+8,y+2)],
                  rng.choice(['#2d2c71', '#343588', '#303581', '#214993']))
    for x, y in [(37,94),(562,73),(99,30),(492,83),(611,242),(21,179),(137,80),(580,41)]:
        star(d, x, y, 3, '#646ac0')
    im.save(ART / 'menu.png')


def make_rolling_orange():
    rng = Random(63)
    pores = [(rng.randint(-27, 27), rng.random()*tau) for _ in range(128)]
    sheet = Image.new('RGBA', (24*80, 80))
    for i in range(24):
        im = Image.new('RGBA', (80, 80))
        d = ImageDraw.Draw(im)
        phase = tau*i/24
        y = 40 + round(23*sin(phase))

        def leaf():
            d.line((56,y,64,y-3), INK, 5)
            d.line((56,y-1,63,y-3), '#784025', 2)
            d.polygon([(60,y-1),(64,y-9),(71,y-12),(79,y-12),(76,y-3),
                       (71,y+2),(65,y+3)], '#218646', INK, 2)
            d.polygon([(63,y-3),(67,y-8),(76,y-10),(69,y-4)], '#93ec48')
            d.line((64,y,74,y-8), '#caf969', 1)

        if cos(phase) < 0:
            leaf()
        disc(d,40,40,32,'#b4381c',INK,2)
        disc(d,40,38,29,'#ed5313')
        disc(d,39,36,27,'#ff7910')
        disc(d,37,32,22,'#ff9d0a')
        disc(d,34,29,16,'#ffc329')
        # Roll the peel under a fixed light, rather than spinning a flat disc.
        for u,angle in pores:
            if cos(phase+angle) < .18:
                continue
            v = round((29**2-u*u)**.5 * sin(phase+angle))
            x,h = 40+u,40+v
            d.point((x,h+1),'#ffdd51' if v<0 else '#ff9f23')
            d.line((x,h,x+1,h),'#ed7412' if v<0 else '#c94a1d')
        d.arc((14,13,65,65),194,270,'#ffe66c',3)
        d.arc((20,18,57,55),203,235,WHITE,4)
        disc(d,33,21,2,'#fff69f')
        if cos(phase) >= 0:
            disc(d,56,y,4,'#b93c16')
            leaf()
        else:
            disc(d,24,80-y,3,'#e76312')
            disc(d,24,80-y,1,'#9e311b')
        sheet.paste(im,(i*80,0))
    sheet.save(ART / 'rolling_orange.png')


def make_vehicles():
    sheet = Image.new('RGBA', (160, 80))
    paints = [('#901934', '#f62f37', '#ff8668'), ('#24358e', '#316ef5', '#70dfff'),
              ('#883b24', '#ffae14', '#fff25b'), ('#094b49', '#00c676', '#7afc96')]
    glass, rim = '#244069', '#718bb3'
    for n, (dark, mid, hi) in enumerate(paints):
        car = Image.new('RGBA', (40, 40))
        d = ImageDraw.Draw(car)
        box, line = d.rectangle, d.line
        d.rounded_rectangle((3, 12, 36, 28), 3, INK)
        for x in (6, 25):
            for y in (8, 26):
                d.rounded_rectangle((x,y,x+9,y+5), 1, INK)
                line((x+1,y+1,x+8,y+1), '#676283')
                for i in range(2, 10, 3):
                    line((x+i,y+2,x+i,y+4), '#393954')
        d.rounded_rectangle((5,11,34,28), 2, dark)
        d.rounded_rectangle((6,12,33,25), 2, mid)
        box((7,12,32,13), hi)
        box((10,14,25,25), INK)
        box((11,15,23,24), glass)
        line((11,15,23,15), CYAN)
        d.polygon([(21,15),(24,15),(24,20),(21,23)], '#4bb7ee')
        line((22,16,24,16), WHITE)
        box((13,13,20,26), dark)
        box((13,14,19,24), hi)
        box((14,15,19,24), mid)
        box((26,18,33,20), WHITE)
        box((26,22,32,22), hi)
        for y in (14, 23):
            box((32,y,34,y+2), INK)
            box((33,y,34,y+1), '#fff782')
            box((4,y,6,y+2), '#ff6539')
            box((4,y,4,y+1), '#fff6b5')
        box((6,13,7,26), INK)
        box((8,13,9,25), dark)
        box((8,14,8,24), hi)
        line((35,17,35,22), rim)
        for x in (8, 27):
            box((x,11,x+5,11), hi)
            box((x,28,x+5,28), INK)
        number = [(15,17,18,17,16,22), (15,18,17,17,17,22),
                  (15,17,18,17,18,19,15,20,15,22,18,22), (18,17,15,17,15,19,18,20,18,22,15,22)]
        line(number[n], WHITE)
        sheet.paste(car, (n*40,0))

        hull = Image.new('RGBA', (40, 40))
        d = ImageDraw.Draw(hull)
        d.rounded_rectangle((0,16,8,24), 2, INK)
        d.rectangle((1,17,4,22), rim)
        d.line((2,17,2,21), WHITE)
        d.polygon([(4,9),(22,9),(31,13),(39,19),(39,21),(31,27),(22,31),(4,31)], INK)
        d.polygon([(5,10),(22,10),(31,14),(38,20),(30,26),(21,29),(5,29)], dark)
        d.polygon([(6,10),(22,10),(30,14),(37,20),(29,25),(21,27),(6,27)], WHITE)
        d.polygon([(6,13),(22,12),(31,16),(36,20),(29,23),(21,26),(6,25)], mid)
        d.line((6,13,22,12,31,16), hi, 2)
        d.line((6,25,21,26,31,22), dark)
        d.polygon([(24,18),(34,20),(24,21)], WHITE)
        d.polygon([(11,14),(20,14),(24,18),(24,21),(20,24),(11,24)], INK)
        d.polygon([(17,15),(20,15),(23,18),(23,21),(18,23)], glass)
        d.polygon([(18,15),(20,15),(22,17),(19,21)], '#49b9dd')
        d.line((18,15,20,15,21,16), 'white')
        d.rectangle((12,16,14,21), dark)
        d.line((12,16,12,21), hi)
        d.line((8,12,8,25), WHITE)
        sheet.paste(hull, (n*40,40))
        if n == 0:
            icon = Image.new('RGBA', (48,48))
            pen = ImageDraw.Draw(icon)
            pen.rounded_rectangle((0,0,47,47), 9, INK)
            pen.rounded_rectangle((2,2,45,45), 8, '#2c3684')
            pen.polygon([(2,24),(24,2),(40,2),(2,40)], '#476bdf')
            paste(icon, car, 24, 24, 40)
            icon = icon.resize((256,256), NEAREST)
            icon.save(ART / 'icon.png')
            icon.save(ART / 'icon.ico', sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])
    sheet.save(ART / 'racers.png')


if __name__ == '__main__':
    make_font()
    make_logo()
    make_backdrop()
    make_vehicles()
    make_rolling_orange()
