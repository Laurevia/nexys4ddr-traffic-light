"""Build the two 320 x 240 indexed pixel maps. Run from the project root."""
from PIL import Image, ImageDraw
from pathlib import Path
import random
random.seed(18)
# Day / deep night. Two intermediate palettes are generated below.
pa={}
def define(key,d,n):
    pa[key]=(d,n)
for i,line in enumerate("""
354 112
485 123
596 134
6a6 145
7b7 155
9c7 266
bd8 286
fd9 fa6
b96 543
ba8 345
dcb 456
eed 567
999 334
bcc 456
dee 478
fff 689
344 112
455 223
566 234
677 345
899 456
abb 567
edd 89a
eb6 c85
fd8 eb6
123 001
235 012
347 124
68a 135
9cd fa7
cef fc9
fff fff
296 145
4ba 157
7ec 269
69c 126
8bf 239
adf 46a
943 323
c54 634
f86 945
fa7 b66
ccc 345
731 312
a62 524
d94 845
fb6 fa6
fc8 fd8
665 223
887 344
aa9 456
ccb 567
846 324
b68 535
e89 946
fac a67
375 123
595 143
8b5 164
bd6 275
d96 fa6
fc7 fd8
fff ffe
eee bbe
""".strip().splitlines()):
    define(i,*line.split())
def rect(x,y,w,h,c):
    if w>0 and h>0: d.rectangle((x,y,x+w-1,y+h-1),fill=c)
def line(x,y,u,v,c):
    d.line((x,y,u,v),fill=c)
def dot(x,y,c): d.point((x,y),fill=c)
def roundbox(x,y,w,h,c,r=3):
    d.rounded_rectangle((x,y,x+w-1,y+h-1),radius=r,fill=c)
def tree(x,y,r=4):
    s=random.choice([0,0,56,0])
    roundbox(x-r+2,y-r+3,2*r+2,2*r,0,r)
    rect(x,y,2,r+2,43)
    roundbox(x-r,y-r,2*r+1,2*r+1,s,r-1)
    roundbox(x-r+1,y-r+1,2*r-1,2*r-2,s+1,r-1)
    roundbox(x-r+1,y-r+1,2*r-3,2*r-4,s+2,r-2)
    rect(x-1,y-r+1,r-1,1,s+3);dot(x-r+1,y-1,s+3)
def roof(x,y,w,h,t,k):
    # A shallow facade, west highlights, roof parapet, skylight and condenser.
    roundbox(x+3,y+4,w+2,h+t,0)
    rect(x,y+t,w,h,25)
    rect(x+1,y+h,w-2,t,k)
    for a in range(y+h+1,y+h+t-1,4):
        for b in range(x+3,x+w-3,5):
            rect(b,a,3,2,26)
            rect(b,a,2,2,random.choice([29,28,30,27]))
    rect(x,y,w,h,25)
    rect(x+1,y+1,w-2,h-2,k+3)
    rect(x+1,y+h-2,w-2,1,k)
    rect(x+2,y+2,w-4,h-5,k+2)
    rect(x+2,y+2,w-4,1,k+1)
    rect(x+2,y+2,1,h-5,k+1)
    if w>16 and h>10:
        rect(x+4,y+4,8,5,k+1);rect(x+4,y+4,7,4,26)
        for n in range(3): rect(x+4+2*n,y+4,1,3,28)
        rect(x+w-8,y+h-8,5,4,k+1);rect(x+w-9,y+h-9,5,4,14)
        rect(x+w-8,y+h-8,3,2,12)
    if w>24: rect(x+5,y+h-5,w//3,1,k+3)
def park(x,y,w,h):
    roundbox(x,y,w,h,4)
    rect(x+2,y+h//2-1,w-4,3,10);rect(x+w//2,y,3,h,10)
    roundbox(x+5,y+4,w-11,h-9,11,7)
    roundbox(x+6,y+5,w-13,h-11,35,6)
    roundbox(x+7,y+7,w-15,h-14,33,5)
    for n in range(6):rect(x+random.randrange(9,w-11),y+random.randrange(7,h-9),3,1,34)
    for u,v in [(x+2,y+3),(x+w-3,y+h-6),(x+1,y+h-6)]:tree(u,v)
def court(x,y,w,h):
    rect(x,y,w,h,56);rect(x+1,y+1,w-2,h-2,11);rect(x+2,y+2,w-4,h-4,32)
    rect(x+w//2,y+2,1,h-4,11)
    for u in (x+2,x+w-6):
        rect(u,y+h//2-4,4,9,11);rect(u+1,y+h//2-3,2,7,40)
    d.ellipse((x+w//2-3,y+h//2-3,x+w//2+3,y+h//2+3),outline=11)
def lamp(x,y):
    if 3<=x<=316 and 6<y<238:
        rect(x-1,y-1,4,2,0);rect(x,y-5,1,6,25)
        rect(x-1,y-6,3,2,44);dot(x,y-6,62)
def buildings():
    for i in range(840):
        x=random.randrange(320);y=random.randrange(240);rect(x,y,2,1,random.choice([2,4]))
    for ya in [-15,36,69,143,188,225]:
        rect(0,ya,320,3,9);rect(0,ya,320,1,10)
    for i,(x,w) in enumerate([(2,49),(78,72),(174,72),(270,50)]):
        for j,(y,h) in enumerate([(-4,34),(41,20),(72,29),(145,36),(193,26),(229,29)]):
            if j==1 and i<3: continue
            if (i,j) in [(0,3),(2,2),(3,1)]:park(x+4,y,w-8,h)
            elif (i,j) in [(1,2),(3,3)]:
                court(x+4,y+1,w-12,h-5)
            else:
                t=6 if h<26 else 10
                u=w//2-5
                roof(x+2,y,u,h-t-3,t,random.choice([38,48,26,43,26,12]))
                roof(x+u+6,y+2,w-u-12,h-t-4,t,random.choice([48,26,12,38,52]))
            for n in (x,x+w-3):tree(n,y+h-4)
    for y in (28,86,162,218):
        for x in (12,85,137,211,275):
            tree(x,y,4)
def vroad(cx):
    rect(cx-14,0,28,240,9);rect(cx-11,0,22,240,13)
    rect(cx-10,0,20,240,16);rect(cx-9,0,18,240,17)
    for x in (cx-9,cx+8):rect(x,0,1,240,20)
    for y in range(0,240,9):rect(cx-1,y,2,6,23)
    for y in (29,61,91,156,189,222):
        lamp(cx-12,y);lamp(cx+11,y+4)
    for y in (12,36,74,98,146,174,201):
        tree(cx+15,y,4);tree(cx-16,y-4,4)
    for y in (93,146):
        u=cx+(-5 if y==93 else 4);v=1 if y==93 else -1
        line(u,y,u,y+v*5,21);line(u-2,y+v*3,u,y+v*5,21);line(u+2,y+v*3,u,y+v*5,21)
def city():
    buildings()
    for cx in (64,160,256):vroad(cx)
    for x in range(3,320,7):
        rect(x,100,5,4,1);rect(x,137,5,3,1)
    for x in range(3,320,14):
        if min(abs(x-c) for c in (64,160,256))>14:
            tree(x,100,4);tree(x,140,4)
    rect(0,103,320,34,13);rect(0,104,320,32,16);rect(0,105,320,30,17)
    for y in (105,134): rect(0,y,320,1,20)
    for y in (115,124): rect(0,y,320,1,23)
    rect(0,116,320,8,18)
    for x in range(3,320,10): rect(x,119,5,1,20)
    for cx in (64,160,256):
        rect(cx-10,102,20,36,17)
        for u in range(-9,10,4):
            rect(cx+u,105,2,1,20);rect(cx+u,134,2,1,20)
        for y in (104,132):
            for x in range(cx-9,cx+9,3):rect(x,y,2,4,21)
        for x in (cx-10,cx+7):
            for y in range(106,135,4):rect(x,y,3,2,21)
        for x in (cx-11,cx+10):rect(x,106,1,28,22)
        for x in (cx-27,cx+23):
            y=129 if x<cx else 110
            line(x-3,y,x+3,y,21)
            u=3 if x<cx else -3
            line(x,y-2,x+u,y,21);line(x,y+2,x+u,y,21)
        for x in (cx-24,cx+28):
            lamp(x,103);lamp(x,142)
    for x in (18,99,198,292):
        rect(x,136,18,3,10);rect(x+1,136,16,1,11)
def single():
    for i in range(920):rect(random.randrange(320),random.randrange(240),2,1,random.choice([2,4]))
    for y in (18,77,164,213):
        rect(0,y,320,4,9);rect(0,y,320,1,10)
    for x in (0,50,225,272):
        for y in (0,51,158,209):
            roof(x+4,y,34,22,6,random.choice([38,26,12,43]))
    for x in range(5,320,13):
        for y in (24,83,159,216): tree(x,y)
    rect(116,0,88,240,13);rect(120,0,80,240,16);rect(122,0,76,240,17)
    rect(0,88,320,64,13);rect(0,91,320,58,16);rect(0,93,320,54,17)
    rect(122,0,76,240,17)
    for x in (158,161):
        rect(x,0,1,93,24);rect(x,147,1,95,24)
    for y in (118,121):
        rect(0,y,122,1,24);rect(198,y,122,1,24)
    for u in (124,195):
        rect(u,0,1,91,20);rect(u,149,1,92,20)
    for y in (95,144):
        rect(0,y,120,1,20);rect(200,y,120,1,20)
    for x in (103,205):
        for y in range(95,146,5):rect(x,y,12,3,21)
    for y in (74,154):
        for x in range(125,196,6):rect(x,y,4,12,21)
    rect(98,122,2,23,22);rect(220,95,2,23,22)
    rect(125,69,33,2,22);rect(162,169,34,2,22)
    for x in range(2,320,16):
        if x<94 or x>221:
            for y in (98,141):rect(x,y,8,1,20)
    for x in (60,242):
        y=132 if x==60 else 107
        u=10 if x==60 else -10
        line(x-u,y,x+u,y,22)
        for v in (-4,4): line(x+u//2,y+v,x+u,y,22)
    for x in (18,64,95,225,256,302):
        lamp(x,90);lamp(x,155)
def mix(a,b,w):
    return ''.join(format(round((int(x,16)*(4-w)+int(y,16)*w)/4),'x') for x,y in zip(a,b))
maps=[]
for paint in (city,single):
    im=Image.new('L',(320,240),3);d=ImageDraw.Draw(im);paint()
    assert max(im.getdata())<64
    a=list(im.getdata());maps+=['%08x'%sum(a[i+j]<<(8*j) for j in range(4)) for i in range(0,len(a),4)]
Path('streets.mem').write_text('\n'.join(maps)+'\n')
lut=[]
for i in range(64):
    day,night=pa[i]
    dawn=mix(mix(day,night,1),'fd9',1)
    dusk=mix(mix(day,night,2),'e73',1)
    lut.append(dawn+night+dusk+day)
Path('colors.mem').write_text('\n'.join(lut)+'\n')
