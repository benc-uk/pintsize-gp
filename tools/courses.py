"""Bake the racing surfaces and their matching, evenly spaced racing lines."""
import json
from math import cos, sin
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageOps

import props
from pixels import ART, CYAN, GOLD, INK, NEAREST, WHITE, disc, paste, star

SIZE = (2304, 1536)
MARGIN = (384, 256)
STEP = 8
TABLE = [
    (810,1190),(1110,1190),(1410,1280),(1760,1260),(2010,1100),(2010,875),
    (1800,759),(1632,610),(1736,401),(1622,245),(1360,250),(1160,420),
    (955,434),(760,264),(486,232),(261,397),(270,603),(478,727),(548,872),
    (412,1052),(504,1172),(644,1190),
]
BATH = [
    (822,1175),(1100,1175),(1380,1020),(1570,1038),(1780,1156),(1964,1070),
    (2028,802),(1960,522),(1750,316),(1505,297),(1344,460),(1355,675),
    (1170,776),(970,687),(867,451),(686,301),(448,330),(278,544),
    (270,825),(404,1067),(625,1174),
]


def loop(points):
    # Resample the closed Catmull-Rom spline by arc length, not by control index.
    a,b,c,d = (np.roll(np.array(points), i, axis=0) for i in (1,0,-1,-2))
    t = np.arange(0,1,.01).reshape(1,-1,1)
    parts = [p[:,None,:] for p in (2*b, c-a, 2*a-5*b+4*c-d, -a+3*b-3*c+d)]
    curve = sum(p*t**i for i,p in enumerate(parts)).reshape(-1,2)*.5
    sampled = resample(curve)
    # Round the tightest apexes so neither edge folds across itself.
    weights = np.exp(-.5*(np.arange(-30,31)/9)**2)
    rounded = sum(weight*np.roll(sampled,i-30,axis=0) for i,weight in enumerate(weights))
    return resample(rounded/weights.sum())


def resample(curve):
    curve = np.vstack((curve,curve[0]))
    arc = np.r_[0,np.linalg.norm(np.diff(curve,axis=0),axis=1).cumsum()]
    samples = np.linspace(0,arc[-1],round(arc[-1]/STEP),endpoint=False)
    return np.column_stack([np.interp(samples,arc,v) for v in curve.T])


def wood(rng):
    im = Image.new('RGB',SIZE)
    d = ImageDraw.Draw(im)
    for i in range(13):
        y = i*124
        base = rng.choice(['#ed9c51','#f0a655','#f2a858','#f7b260','#efa251'])
        d.rectangle((0,y,SIZE[0],y+123),base)
        d.line((0,y,SIZE[0],y),'#aa5837',2)
        d.line((0,y+2,SIZE[0],y+2),'#ffca7a',2)
        d.line((0,y+122,SIZE[0],y+122),'#d47a42')
        for _ in range(245):
            x = rng.randrange(-60,SIZE[0])
            h,w = rng.randint(6,120)+y,rng.randint(7,124)
            v = rng.randrange(-2,3)
            d.line((x,h,x+w//2,h+v,x+w,h+v),
                   rng.choice(['#e18a45','#ffbf67','#ffd078','#e09046']),rng.choice([1,1,2]))
        for _ in range(8):
            x,h = rng.randrange(SIZE[0]),y+rng.randint(20,100)
            for j in range(4):
                r = 9+j*15
                d.arc((x-r,h-2-j*4,x+r,h+4+j*3),3+j*20,306,'#e18b45',2)
            d.ellipse((x-6,h,x+11,h+3),'#ce7439')
    return im


def water(rng):
    im = Image.new('RGB',SIZE,'#159ad0')
    d = ImageDraw.Draw(im)
    for j in range(135):
        for i in range(39):
            x = i*62 + 38*sin(j*.55) + 15*cos(i+j*.7)
            y = j*12 + 12*cos(i*.72+j*.22)
            w = rng.randrange(12,75)
            pts = [(x+k,y+sin((x+k)/10+j*.58)*2) for k in range(0,w,4)]
            d.line(pts,rng.choice(['#1289c4','#1384c2','#2aaed5','#4fcace']),
                   rng.choice([1,2,2,3]))
    for _ in range(1700):
        x,y = rng.randrange(SIZE[0]),rng.randrange(SIZE[1])
        d.line((x,y,x+rng.randrange(3,13),y),rng.choice(['#76e5ee','#0a7bbd']),1)
    return im


def rounded_mask(rect, radius):
    mask = Image.new('L',SIZE)
    ImageDraw.Draw(mask).rounded_rectangle(rect,radius,255)
    return mask


def surround(bath):
    im = Image.new('RGB',(SIZE[0]+2*MARGIN[0], SIZE[1]+2*MARGIN[1]),
                   '#467aa3' if bath else '#41273d')
    d = ImageDraw.Draw(im)
    for i in range(32):
        for j in range(22):
            x, y = i*96,j*96
            cols = ['#b3e2e2','#8ecee0'] if bath else ['#9c5350','#763c48']
            d.rounded_rectangle((x+1,y+1,x+94,y+94),5,cols[(i+j)%2])
            d.line((x+5,y+92,x+91,y+92,x+91,y+5),'#66b0c9' if bath else '#522f45',3)
            d.line((x+6,y+3,x+4,y+3,x+4,y+86),'#d1f6f5' if bath else '#bc7765',2)
    return im


def rotated(centre, forward, corners):
    x,y = centre
    a,b = forward
    return [(round(x+a*u-b*v),round(y+b*u+a*v)) for u,v in corners]


def chevron(d, centre, direction, length, radius, colour):
    d.polygon(rotated(centre, direction, [(-length,-radius),(0,-radius),(length,0),
                                          (0,radius),(-length,radius),(0,0)]),colour)


class Course:
    def __init__(self, bath):
        self.bath = bath
        self.name = 'bath' if bath else 'table'
        self.rng = Random(8 if bath else 7)
        self.path = loop(BATH if bath else TABLE)
        self.n = len(self.path)
        self.half = 88 if bath else 78
        self.fwd = np.roll(self.path,-1,axis=0)-np.roll(self.path,1,axis=0)
        self.fwd /= np.linalg.norm(self.fwd,axis=1)[:,None]
        self.right = self.fwd @ np.array([[0,1],[-1,0]])
        self.items = {'boosts': [], 'slicks': [], 'bumpers': []}
        self.im = water(self.rng) if bath else wood(self.rng)
        self.d = ImageDraw.Draw(self.im)

    def lane(self, offset):
        return self.path+offset*self.right

    def spot(self, i, offset=0):
        return self.path[i%self.n]+self.right[i%self.n]*offset

    def edges(self):
        d, h = self.d, self.half
        boundary = [tuple(row) for row in self.path.round().astype(int)]
        mask = Image.new('L',SIZE)
        ImageDraw.Draw(mask).line(boundary+[boundary[0]],255,h*2,joint='curve')
        off = Image.blend(self.im, Image.new('RGB',SIZE,'#72f9ed' if self.bath else '#9a3a32'),
                          .32 if self.bath else .19)
        self.im.paste(off,mask=ImageOps.invert(mask))
        for side in (-1,1):
            line = self.lane(h*side)
            pts = [tuple(p) for p in np.vstack((line,line[0])).round().astype(int)]
            if self.bath:
                d.line([(x,y+4) for x,y in pts],'#1976af',4)
                d.line(pts,'#174078',4)
                d.line(pts,'#b2f8f9',2)
                for j,(x,y) in enumerate(pts[0:-1:6]):
                    disc(d,x+2,y+4,10,'#067ab5')
                    disc(d,x,y,9,'#bc3653',INK,2)
                    disc(d,x,y-1,7,'#f34347' if j%2 else '#cdf3ff')
                    disc(d,x-2,y-3,3,'#ff8464' if j%2 else 'white')
                    d.line((x-4,y-4,x-2,y-5),'white',2)
                    d.arc((x-13,y-6,x+13,y+10),20,125,'#c2ffff',2)
            else:
                d.line(pts,'#984030',11,joint='curve')
                d.line(pts,WHITE,8,joint='curve')
                for i in range(0,self.n,6):
                    d.line(pts[i:i+4],'#ec4234',8,joint='curve')
                d.line([tuple(p) for p in self.lane((h-6)*side)],'#fff1b7',2)
                for i in range(0,self.n,5):
                    d.line([tuple(self.spot(k,(h+9)*side)) for k in (i,i+2)],'#ffc570',2)
        for i in range(18,self.n-12,26):
            for side in (-1,1):
                pos = self.spot(i,side*(h-23))
                for delta in (-7,6):
                    pt = pos+self.fwd[i]*delta
                    chevron(d,pt+(0,2),self.fwd[i],6,10,'#197f9d' if self.bath else '#bd6336')
                    chevron(d,pt,self.fwd[i],6,10,'#8ff4fa' if self.bath else '#fff3b9')

    def obstacle(self, sprite, x, y, radius, angle=0, scale=1):
        if scale != 1:
            sprite = sprite.resize((round(sprite.width*scale),round(sprite.height*scale)),NEAREST)
        if angle:
            sprite = sprite.rotate(angle,resample=NEAREST,expand=True)
        if radius:
            self.items['bumpers'].append([x,y,radius])
        alpha = sprite.getchannel('A')
        shadow = Image.new('RGBA',sprite.size,'#0b538d' if self.bath else '#682330')
        shadow.putalpha(alpha.point(lambda v: v//2))
        paste(self.im,shadow,x+6,y+10)
        paste(self.im,sprite,x,y)

    def kitchen(self):
        for x,y,angle,scale in [(561,1415,16,.76),(902,903,-11,.96),(992,195,8,.72),
                                (559,486,19,.68),(2090,600,-12,.78),(1595,993,-14,.82)]:
            self.obstacle(props.towel(),x,y,0,angle,scale)
        for x,y,angle,scale in [(541,1368,22,.69),(1260,712,11,1),(1968,554,-15,.92),
                                (213,1020,20,.87)]:
            self.obstacle(props.cutlery(True),x,y,0,angle,scale)
            self.obstacle(props.cutlery(False),x+61,y-12,0,angle,scale)
        for pic,x,y,r,angle in [
            (props.breakfast,705,970,121,-6),(props.coffee,984,1008,75,-19),
            (props.berry,765,1357,34,-24),
            (props.orange,845,1371,49,0),(props.orange,1365,1077,50,-10),
            (props.pancakes,1594,991,123,35),(props.berry,1802,1048,34,44),
            (props.toast,2080,675,81,-18),(props.coffee,1432,589,75,-15),
            (props.breakfast,2011,296,120,18),(props.berry,1554,375,34,44),
            (props.orange,1195,187,50,25),(props.coffee,1010,213,74,134),
            (props.pancakes,848,674,123,-21),(props.toast,561,492,79,15),
            (props.berry,730,527,34,42),(props.orange,195,209,49,10),
            (props.coffee,226,817,73,-23),(props.orange,414,526,45,-19),
            (props.berry,265,1195,31,-23),(props.orange,199,1314,50,22),
        ]:
            self.obstacle(pic(),x,y,r,angle)
        self.obstacle(props.toast(),1008,1354,63,-12,.75)
        for x,y,a in [(411,1310,13),(1212,886,-23),(1856,541,18)]:
            self.obstacle(props.toast(True),x,y,81,a)

    def bathroom(self):
        for x,y,r,a,scale in [(654,998,74,6,1),(875,1340,64,12,.82),(1680,805,90,-23,1.2),
                              (1118,483,64,-26,.86),(411,769,48,13,.64),(487,854,34,12,.46),
                              (550,900,25,12,.34),(1988,296,56,-38,.76)]:
            duck = props.duck()
            if x > 950:
                duck = ImageOps.mirror(duck)
            self.obstacle(duck,x,y,r,a,scale)
        for pic,x,y,r,a in [
            (props.soap,910,984,59,-18),(props.ring,555,1322,74,21),
            (props.drain,1448,1315,74,36),(props.soap,1857,1356,58,18),
            (props.sponge,1790,623,81,-28),(props.ring,1548,517,72,15),
            (props.soap,1251,215,59,15),(props.ring,1082,977,76,0),
            (props.sponge,662,571,80,26),(props.soap,237,1187,57,27),
            (props.sponge,1088,207,78,-16)
        ]:
            self.obstacle(pic(),x,y,r,a)

    def scatter(self):
        rng,d = self.rng,self.d
        for _ in range(460 if self.bath else 365):
            i = rng.randrange(self.n)
            x,y = self.spot(i, rng.choice([-1,1])*(self.half+rng.randint(14,180)))
            for _ in range(rng.randint(2,9)):
                x,y = int(x+rng.randint(-19,19)), int(y+rng.randint(-13,13))
                if self.bath:
                    r = rng.choice([2,3,5,6,11,16])
                    disc(d,x,y,r,'#81edea','#d3ffff')
                    d.arc((x-r+2,y-r+2,x+r-2,y+r-2),199,307,'white',2)
                    d.point((x+1,y+1),'#5abeeb')
                elif rng.random()<.16:
                    col = rng.choice(['#e54b3e','#ea8525','#96b52e','#9a5fab'])
                    disc(d,x+2,y+3,8,'#ac5537')
                    disc(d,x,y,8,col,'#823b37')
                    disc(d,x,y,4,'#c77739','#953e36')
                    d.arc((x-6,y-6,x+6,y+6),190,299,'#ffeba7',2)
                else:
                    r = rng.randrange(1,4)
                    d.polygon([(x-r,y),(x+r,y+r),(x+r,y-r)],'#b85d30')
                    d.line((x-r,y-1,x+1,y-r-1),'#ffdc78',2)

    def grid(self):
        x,y = self.path[0].astype(int)
        h = self.half//8
        for i in range(-h,h):
            for j in (-1,0):
                self.d.rectangle((x+j*8,y+i*8,x+j*8+7,y+i*8+7),INK if (i+j)%2 else WHITE)
        for side in (-1,1):
            for row in range(2):
                u,v = x-46-56*row,y+side*25
                self.d.line((u,v-13,u-22,v-13,u-22,v+13,u,v+13),WHITE,2)
            v = y+side*h*8
            self.d.rectangle((x-14,v-5,x+14,v+5),GOLD,INK,2)
            for i in (-10,-2,6):
                self.d.line((x+i,v+3,x+i+4,v-3),INK,3)

    def boost(self, i, offset):
        p,f = self.spot(i,offset),self.fwd[i]
        self.items['boosts'].append([i*STEP,offset])
        for r,col in [(0,INK),(2,'#42fbf1'),(4,'#194396'),(6,'#182d70')]:
            self.d.polygon(rotated(p,f,[(-29+r,-26+r),(29-r,-26+r),(29-r,26-r),(-29+r,26-r)]),col)
        for t in (-13,0,13):
            chevron(self.d,p+f*t+(0,2),f,9,17,'#ef6623')
            chevron(self.d,p+f*t,f,9,17,GOLD)
            chevron(self.d,p+f*t,f,5,11,'#ffff99')

    def slick(self, i, offset):
        x,y = self.spot(i,offset)
        d = self.d
        self.items['slicks'].append([i*STEP,offset])
        if self.bath:
            for j in range(3):
                r = 33-8*j
                disc(d,x,y,r,['#297db9','#2457a1','#263b88'][j])
                d.arc((x-r,y-r,x+r,y+r),j*127,j*127+211,CYAN,3)
            disc(d,x,y,8,INK)
        else:
            props.blob(d,self.rng,x,y,34,31,['#712049','#a52458','#c73275'])
            for u,v,r in [(-29,22,5),(25,22,7),(32,-18,4),(-33,4,4),(-16,-27,6)]:
                disc(d,x+u,y+v,r,'#c02a6b','#99214b')
                d.line((x+u-2,y+v-1,x+u,y+v-2),'#ff9e99',2)
            d.arc((x-21,y-22,x+12,y+13),165,244,'#ff8aa0',4)
            disc(d,x-12,y-18,3,WHITE)
            d.arc((x-10,y-12,x+22,y+19),10,71,'#f35796',3)

    def finish(self):
        frame = surround(self.bath)
        d = ImageDraw.Draw(frame)
        if self.bath:
            layers = [(40,'#19345f'),(44,'#71a9cb'),(53,'#ecffff'),(61,'white'),(79,'#c9e2f1'),
                      (91,'#82bad6'),(104,'#528bb6'),(111,'#32c5d6')]
            inset,radius = 123,322
        else:
            layers = [(78,INK),(82,'#6a3333'),(98,'#ad563a'),(108,'#ffb75a'),(114,'#ffd075')]
            inset,radius = 119,98
        for w,col in layers:
            d.rounded_rectangle((384+w,256+w,384+SIZE[0]-w,256+SIZE[1]-w),radius+inset-w,col)
        mask = rounded_mask((inset,inset,SIZE[0]-inset,SIZE[1]-inset),radius)
        frame.paste(self.im,MARGIN,mask)
        frame.save(ART / (self.name+'.png'))
        data = {'path':self.path.round(2).tolist(), 'width':self.half, 'step':STEP, **self.items}
        (ART / (self.name+'.json')).write_text(json.dumps(data,separators=(',',':'))+'\n')

    def bake(self):
        self.edges()
        self.scatter()
        if self.bath:
            self.bathroom()
        else:
            self.kitchen()
        self.grid()
        pads = [(.041,0),(.32,23),(.582,-21),(.845,15)]
        traps = [(.122,39),(.26,-40),(.467,36),(.69,-36),(.913,46)]
        if self.bath:
            pads = [(.041,0),(.278,-18),(.507,16),(.803,-22)]
            traps = [(.123,-42),(.236,43),(.39,-41),(.62,38),(.867,40)]
        for t,off in pads:
            self.boost(round(self.n*t),off)
        for t,off in traps:
            self.slick(round(self.n*t),off)
        self.finish()


if __name__ == '__main__':
    for is_bath in (False,True):
        Course(is_bath).bake()
