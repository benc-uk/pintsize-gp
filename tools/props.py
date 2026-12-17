"""Tabletop and bath props. Everything is drawn at one world pixel per texel."""
from math import cos, pi, sin, tau
from random import Random

from PIL import Image, ImageDraw

from pixels import CYAN, GOLD, INK, NEAREST, WHITE, disc, paste, star


def canvas(w, h=None):
    im = Image.new('RGBA', (w, h or w))
    return im, ImageDraw.Draw(im)


def blob(d, rng, x, y, w, h, cols):
    points = [(cos(i*tau/23)*rng.uniform(.81,1.12), sin(i*tau/23)*rng.uniform(.85,1.1))
              for i in range(23)]
    for j, col in enumerate(cols):
        d.polygon([(x+u*(w-2*j), y+v*(h-2*j)-j) for u, v in points], col)


def dish(radius):
    r = radius
    im, d = canvas(r*2+1)
    disc(d,r,r,r,'#365084',INK,2)
    disc(d,r,r-3,r-3,'#6aafdc')
    disc(d,r,r-5,r-5,'#d8faff',WHITE,3)
    disc(d,r,r-5,r-11,None,'#41b1da',4)
    disc(d,r,r-5,r-17,None,'#59cae2',2)
    disc(d,r,r-4,r-25,'#93cedd','#549bc5',2)
    disc(d,r,r-1,r-29,'#efffff')
    for a in range(90,280,42):
        d.arc((6,2,2*r-6,2*r-10),a,a+25,'white',3)
    return im, d


def breakfast():
    rng = Random(17)
    im, d = dish(121)
    for y in (160, 181):
        for k, c in enumerate(['#8e3931','#cb4532','#fa7950','#c63230','#ffa462']):
            line = [(x, y+4*sin(x*.15)+abs(120-x)*.09-k*3) for x in range(60,181,2)]
            d.line(line, c, 6 if k < 4 else 2)
        for x in (72,95,127,148,174):
            d.line((x,y-6,x+4,y-8),'#ffcb78',2)
    blob(d,rng,119,98,73,61,['#966646','#efa44f','#ffdf94',WHITE,'#fffef1'])
    for _ in range(46):
        x, y = rng.randrange(72,170),rng.randrange(60,128)
        disc(d,x,y,rng.choice([0,1,1,2]),rng.choice(['#ffe9b5','#ffda85','#b25f31']))
    disc(d,116,99,33,'#fcb436')
    disc(d,116,96,32,'#ed6a1d','#e5551d',2)
    disc(d,115,93,30,'#ffb71b')
    disc(d,113,90,26,'#ffda36')
    d.arc((92,69,132,109),192,277,'#fff896',6)
    disc(d,99,79,4,WHITE)
    disc(d,109,74,2,WHITE)
    for x,y in [(72,99),(81,114),(159,62),(143,52),(86,129),(169,123),(161,113)]:
        d.polygon([(x-4,y-2),(x+4,y),(x,y+4)],'#4f9d47')
    return im


def pancakes():
    rng = Random(42)
    im, d = dish(123)
    for y in (124,115,106):
        disc(d,123,y,83,'#b24a23','#7b392b',2)
        disc(d,123,y-3,81,'#ffc964')
        disc(d,123,y-5,79,'#e78837')
    disc(d,123,99,76,'#ffa341')
    for _ in range(240):
        a, r = rng.random()*tau,rng.randrange(73)
        disc(d,123+cos(a)*r,99+sin(a)*r,rng.randrange(3),rng.choice(['#e97e2d','#ffb949']))
    blob(d,rng,121,107,55,44,['#c15b22','#e47920','#f78c20'])
    for x,y in [(96,102),(121,130),(145,94)]:
        d.rounded_rectangle((x,y,x+14,y+69),7,'#c95b18')
        d.rounded_rectangle((x+2,y,x+12,y+65),7,'#ef7b19')
        d.line((x+3,y+22,x+3,y+62),'#ffb434',2)
        disc(d,x+6,y+62,2,WHITE)
    paste(im,butter(),120,92,19)
    return im


def butter():
    im,d = canvas(52,43)
    d.rounded_rectangle((2,4,50,42),6,'#cb7526','#ae501d',2)
    d.rounded_rectangle((2,2,50,38),6,'#f9a623')
    d.rounded_rectangle((2,1,49,33),5,'#ffe54e',WHITE,2)
    d.line((6,27,6,6,40,6),'#fff597',3)
    return im


def berry():
    im,d = canvas(68,78)
    p = [(3,22),(9,14),(32,10),(59,14),(65,29),(60,44),(47,63),(34,75),(26,72),
         (10,51),(3,36)]
    d.polygon(p,'#af1f37',INK,2)
    d.polygon([(x*.9+1,y*.85+3) for x,y in p],'#ec293c')
    d.ellipse((9,19,34,41),'#fe5141')
    d.arc((10,20,28,41),175,268,'#ffb39a',3)
    for y in range(23,62,10):
        for x in range(9+(y//10 % 2)*6,60,11):
            if abs(34-x) < 28-max(0,(y-33)*.62):
                d.line((x,y,x+1,y+3),'#a73237',3)
                d.line((x,y-1,x,y+1),'#ffe482',2)
    d.polygon([(31,16),(11,4),(17,14),(4,17),(24,19),(30,28),(36,18),(53,25),
               (48,15),(63,10),(41,10),(49,3),(37,7),(35,0),(30,2)],'#3b9c44','#235347',2)
    d.line((15,6,31,15,35,4),'#85db57',3)
    return im


def toast(jam=False):
    rng = Random(90)
    im,d = canvas(164,174)
    for i, col in enumerate(['#542d35','#91411e','#c56927','#f08d2b','#ffba57','#ffdf96']):
        r = 3*i
        d.rounded_rectangle((10+r,16+r,154-r,171-r-i),17,col)
        d.rounded_rectangle((1+r,1+r,162-r,69-r),26,col)
    for _ in range(450):
        x,y = rng.randrange(29,135),rng.randrange(18,149)
        disc(d,x,y,rng.randrange(3),rng.choice(['#ffbf54','#ffeab1','#ffcf78']))
    if jam:
        blob(d,rng,81,82,54,62,['#882447','#c82a50','#ef3656'])
        for i in range(35):
            x, y = rng.randrange(43,116),rng.randrange(39,118)
            d.line((x,y,x+4,y-2),rng.choice(['#ff8c72','#ffb49b','#bd1443']),2)
        paste(im,berry(),75,80,-22)
    else:
        blob(d,rng,79,83,45,36,['#e99827','#ffb62a','#ffcb30'])
        paste(im,butter(),80,80,22)
    return im


def toast_rack():
    im,d = canvas(268,158)
    silver,steel = '#c7e1f0','#607491'
    for x in (17,241):
        for y in (36,133):
            disc(d,x,y,9,steel,INK,2)
            disc(d,x-2,y-2,4,WHITE)
    d.rounded_rectangle((6,23,259,142),15,steel,INK,3)
    d.rounded_rectangle((10,24,255,136),13,silver,WHITE,3)
    d.rounded_rectangle((17,32,248,127),10,'#373052',steel,3)
    bread = toast().resize((72,115),NEAREST)
    for i,x in enumerate(range(16,255,46)):
        if i < 5:
            d.rounded_rectangle((x,13,x+58,126),12,'#703533',INK,2)
            d.rounded_rectangle((x+2,12,x+58,118),10,'#cc6321','#923319',2)
            paste(im,bread,x+30,64+i%2*5,4-i%3*3)
        d.rounded_rectangle((x-7,30,x+6,134),7,steel,INK,2)
        d.rounded_rectangle((x-5,25,x+4,130),5,silver,'#34375e',2)
        d.line((x-2,29,x-2,114),WHITE,2)
        disc(d,x,129,4,WHITE,steel)
    d.rounded_rectangle((116,1,146,153),14,None,INK,7)
    d.rounded_rectangle((116,1,146,153),14,None,silver,5)
    d.line((117,15,117,135),WHITE,2)
    for x,y in [(16,41),(82,135),(146,36),(200,92),(246,119)]:
        star(d,x,y,7,'white')
    return im


def jam_jar():
    im,d = canvas(132)
    for radius,colour in [(65,INK),(63,'#8b2240'),(60,'#ff6581'),(56,'#acdef2'),
                          (53,'#f4fffa'),(49,'#65375e'),(46,'#84123f'),(41,'#c91c52')]:
        disc(d,66,66,radius,colour)
    d.ellipse((33,30,88,88),'#ef3455')
    rng = Random(24)
    for _ in range(42):
        a,r = rng.random()*tau,rng.randrange(36)
        x,y = 66+cos(a)*r,66+sin(a)*r
        d.line((x,y,x+1,y+2),rng.choice(['#ffcd81','#90113f','#ff7963']),2)
    for r,angle,size,col in [(60,207,56,'white'),(55,32,74,'#7fb5d1'),
                             (36,183,64,'#ff877e'),(34,198,38,WHITE),(37,14,66,'#980e43')]:
        d.arc((66-r,66-r,66+r,66+r),angle,angle+size,col,4)
    star(d,99,23,6,'white')
    return im


def coffee():
    im,d = canvas(194,154)
    d.ellipse((120,45,191,115),'#cd2838',INK,3)
    d.ellipse((122,45,190,106),'#f94439')
    d.ellipse((133,58,177,99),(0,0,0,0),INK,2)
    d.arc((121,47,186,102),213,338,'#ff9171',4)
    disc(d,76,77,74,'#b6223d',INK,3)
    disc(d,76,72,71,'#f4423c')
    disc(d,76,70,67,'#ff9766')
    disc(d,76,69,65,WHITE)
    disc(d,76,69,60,'#83545c')
    disc(d,76,73,56,'#fcce85')
    disc(d,76,75,53,'#a0542d')
    disc(d,76,77,49,'#5e2c2f')
    d.arc((34,38,118,117),184,280,'#a75735',5)
    d.arc((36,40,116,115),189,218,'#ffdd99',3)
    d.arc((36,40,116,115),245,260,WHITE,3)
    for i in range(45):
        a = (i * .421) % 4.4
        x,y = 76+cos(a)*(49-i % 8),76+sin(a)*(48-i % 9)
        if y > 83 or x > 96:
            disc(d,x,y,1+i%4,'#bb7140','#f6ac5a')
            d.point((x-1,y-1),WHITE)
    return im


def orange():
    im,d = canvas(102)
    disc(d,51,51,50,'#ea6e12','#883b22',2)
    disc(d,51,48,47,'#ffb218')
    disc(d,51,48,43,'#fff6be')
    for a in range(0,360,45):
        d.pieslice((12,9,90,87),a+2,a+43,'#ff9a15')
        d.arc((16,13,86,83),a+6,a+39,'#ffd34b',4)
        for i in range(8,42,11):
            t = pi*(a+i)/180
            d.line((51+cos(t)*9,48+sin(t)*9,51+cos(t)*29,48+sin(t)*29),'#ffcd45',2)
    disc(d,51,48,6,'#fff7bd')
    return im


def cutlery(fork):
    im,d = canvas(50,220)
    d.rounded_rectangle((14,41,35,216),10,'#6b6792',INK,2)
    d.rounded_rectangle((17,57,30,211),6,'#c9e7ef')
    d.rounded_rectangle((18,57,22,209),2,WHITE)
    if fork:
        d.rounded_rectangle((4,40,44,88),18,'#c3e4f1',INK,2)
        for x in (4,15,26,37):
            d.rounded_rectangle((x,2,x+7,55),3,'#96b3ce',INK,2)
            d.line((x+2,5,x+2,52),WHITE,2)
        d.rectangle((7,47,41,67),'#b5dbf2')
        d.line((9,53,9,67,16,76),WHITE,3)
    else:
        d.ellipse((0,0,49,93),'#69779c',INK,2)
        d.ellipse((2,1,46,88),'#c9e7fa',WHITE,2)
        d.arc((5,8,42,86),160,286,'#798fb6',6)
        d.arc((7,13,42,80),-30,72,'white',6)
    return im


def towel(blue=False):
    im,d = canvas(292,282)
    colours = (WHITE,'#6fd4dc','#218ec3') if blue else (WHITE,'#ff9b8b','#e74046')
    for x in range(15):
        for y in range(15):
            d.rectangle((x*20,y*20,x*20+19,y*20+19),colours[x%2+y%2])
    d.rectangle((4,4,287,277),None,colours[-1],3)
    for y in (10,272):
        for x in range(6,280,8):
            d.line((x,y,x+4,y),WHITE)
    return im


def duck():
    im,d = canvas(186,168)
    d.polygon([(6,87),(0,57),(28,75),(56,83)],'#ffb518',INK,3)
    d.ellipse((9,55,158,162),'#f58818',INK,3)
    d.ellipse((11,55,155,151),'#ffc51c')
    d.ellipse((13,56,150,134),'#ffe639')
    d.polygon([(4,64),(49,83),(25,109)],'#ffe639')
    d.ellipse((22,83,102,135),'#efa31b')
    d.ellipse((23,79,101,129),'#ffdc26')
    d.polygon([(9,78),(50,90),(42,118),(29,111)],'#ffdc26')
    d.line((11,79,44,86,75,85),'#fff882',4)
    disc(d,112,57,55,'#ffa81c',INK,3)
    disc(d,111,55,52,'#ffcf15')
    disc(d,108,49,46,'#ffe631')
    d.arc((70,11,150,88),195,274,'#fffbbc',6)
    disc(d,75,30,3,'white')
    d.ellipse((130,38,144,56),INK)
    disc(d,135,43,3,'white')
    d.ellipse((114,60,134,69),'#ffae25')
    d.polygon([(148,68),(160,61),(182,61),(184,69),(173,85),(153,91),(139,81)],
              '#f45a1f',INK,3)
    d.polygon([(142,78),(152,66),(162,64),(182,64),(175,73),(155,80)],'#ff8a1c')
    d.line((149,70,158,65,178,65),'#ffd350',3)
    d.line((141,78,161,80,178,74),'#b84428',2)
    return im


def soap():
    im,d = canvas(159,103)
    d.rounded_rectangle((1,1,157,101),37,'#ad447b',INK,3)
    d.rounded_rectangle((3,3,155,93),35,'#f06692')
    d.rounded_rectangle((4,2,152,85),34,'#ff9bb3')
    d.rounded_rectangle((12,9,145,79),30,'#ffb0c7','#ffc3da',3)
    d.arc((11,7,65,58),185,269,WHITE,5)
    d.line((43,7,90,7),WHITE,3)
    d.ellipse((38,19,124,70),'#ff97b2','#e77399',2)
    d.arc((39,21,125,72),8,178,'#ffdbe6',3)
    for x,y in [(81,45),(68,49),(91,52),(90,38),(72,37)]:
        disc(d,x,y,8,'#ffa6c4','#ed6e96',2)
    disc(d,80,45,7,'#ffc2d8')
    star(d,137,66,5)
    return im


def sponge():
    rng = Random(88)
    im,d = canvas(193,137)
    for i,col in enumerate([INK,'#b65e1e','#e69113','#ffcc21','#fff05b']):
        d.rounded_rectangle((i*2,i,192-i*2,136-i*6),24,col)
    for i in range(110):
        x,y = rng.randint(18,175),rng.randint(14,100)
        r = rng.choice([1,1,2,2,3,5,7])
        disc(d,x,y,r,'#fffaa6')
        disc(d,x,y-1,r,'#ffd225','#f2a825')
        if r>3:
            d.arc((x-r,y-r-1,x+r,y+r-1),204,315,'#de8919',2)
    return im


def ring():
    im,d = canvas(159)
    disc(d,79,79,78,'#b4edff',INK,3)
    disc(d,79,75,74,WHITE)
    for a in (13,103,193,283):
        d.pieslice((5,1,153,149),a,a+46,'#f34a40')
        d.arc((5,1,153,149),a,a+46,'#c52f43',6)
        d.arc((13,9,145,141),a,a+38,'#ff8970',4)
    disc(d,79,75,41,'#5069a5')
    disc(d,79,78,37,(0,0,0,0),INK,2)
    for a in (22, 112, 202, 292):
        d.arc((18,14,140,136),a,a+47,'white',3)
    return im


def drain():
    im,d = canvas(154)
    for r,col in [(76,'#224272'),(73,'#f0fffe'),(69,'#87b0cc'),(65,WHITE),
                  (61,'#475588'),(56,'#acccde'),(53,'#85a6bf')]:
        disc(d,77,77,r,col)
    for i in range(10):
        a=i*tau/10
        x,y = 77+cos(a)*37,77+sin(a)*37
        disc(d,x,y+2,8,'#d6f6f9')
        disc(d,x,y,8,'#193967','#395682',2)
    disc(d,77,77,21,'#d5efff','#435f8d',2)
    d.line((66,73,88,81),'#4d6897',6)
    star(d,24,25,6)
    return im
