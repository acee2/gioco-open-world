import math
from collections import deque
M64=(1<<64)-1
MW,MH=128,112
def i64(v): 
    v&=M64
    return v
def hash2(x,y,seed=0):
    v=i64(x*374761393 + y*668265263 + seed*2147483647)
    h=v & 0xffffffff
    h=((h ^ (h>>13))*1274126177) & 0xffffffff
    return h ^ (h>>16)
def hu(x,y,s=0): return (hash2(x,y,s)&0xffff)/65535.0
def vn(x,y,seed):
    x0,y0=math.floor(x),math.floor(y); fx,fy=x-x0,y-y0
    sx=fx*fx*(3-2*fx); sy=fy*fy*(3-2*fy)
    a,b,c,d=hu(x0,y0,seed),hu(x0+1,y0,seed),hu(x0,y0+1,seed),hu(x0+1,y0+1,seed)
    ab=a+(b-a)*sx; cd=c+(d-c)*sx; return ab+(cd-ab)*sy
def fbm(x,y,seed): return vn(x,y,seed)*0.6+vn(x*2.1,y*2.1,seed+17)*0.3+vn(x*4.3,y*4.3,seed+41)*0.1
def rnd(v): return math.floor(v+0.5) if v>=0 else -math.floor(-v+0.5)
class RNG:
    def __init__(s,seed): s.st=(seed+0x9E3779B97F4A7C15)&M64
    def next(s):
        s.st=(s.st+0x9E3779B97F4A7C15)&M64; z=s.st
        z=((z^(z>>30))*0xBF58476D1CE4E5B9)&M64
        z=((z^(z>>27))*0x94D049BB133111EB)&M64
        return z^(z>>31)
    def double(s): return (s.next()>>11)/float(1<<53)
SOLID={'tree','deadTree','rock','cliff','caveWall','ruinsWall','houseWall','roof','door','fence','mistWall','bossGate'}
T=[['grass']*MW for _ in range(MH)]
def get(x,y): return T[y][x] if 0<=x<MW and 0<=y<MH else 'rock'
def set_(x,y,t):
    if 0<=x<MW and 0<=y<MH: T[y][x]=t
def cliffY(x): return 56+rnd(math.sin(x/6.0)*1.5)
houses=[(19,20,6,4),(34,20,6,4),(19,7,6,4),(35,7,5,4),(61,36,4,3),(10,62,4,3)]
npcs=[(22,19),(37,19),(22,6),(63,35),(31,11),(12,61)]
camps=[(30,16),(22,52),(100,14),(90,62),(98,85)]
views=[(44,22),(36,70),(116,20),(103,44),(110,72),(86,80)]
steles=[(8,40),(122,6),(54,100),(122,96)]
chests={'meadow':(60,8),'forest_hidden':(4,74),'cave_heart':(6,106),'cave_seal':(38,104),'island':(86,33),'marsh_secret':(112,4),'ruins_bow':(68,77),'s1':(61,69),'s2':(75,79),'s3':(62,79),'high_hidden':(124,64)}
signs=[(28,25),(86,53)]
note=(10,92); cat=(83,31); gate=(98,89); bc=(98,98); ropeX=88
def iscave(x,y): return y>=83 and x<46
def gen():
    for y in range(MH):
        for x in range(MW):
            n=fbm(x/9,y/9,3); f=hu(x,y,11); t='grass'
            if n>0.62 and f<0.55: t='tallGrass'
            elif f<0.04: t='flowers'
            if hu(x,y,5)<0.025: t='tree'
            if hu(x,y,6)<0.006: t='rock'
            set_(x,y,t)
    for y in range(28,83):
        for x in range(2,46):
            n=fbm(x/6,y/6,21); edge=min(1.0,(y-28)/6.0+0.3)
            if n*edge>0.47: set_(x,y,'tree')
            elif hu(x,y,23)<0.25: set_(x,y,'tallGrass')
            else: set_(x,y,'grass')
    for y in range(14,52):
        for x in range(60,106):
            dx,dy=(x-82)/16.0,(y-32)/11.0
            d=math.sqrt(dx*dx+dy*dy)+(vn(x/4,y/4,31)-0.5)*0.25
            if d<0.86: set_(x,y,'water')
            elif d<1.0: set_(x,y,'shallow')
            elif d<1.12: set_(x,y,'sand')
    for y in range(27,38):
        for x in range(78,91):
            dx,dy=(x-84)/3.8,(y-32)/3.0; d=math.sqrt(dx*dx+dy*dy)
            if d<0.7: set_(x,y,'grass')
            elif d<1.0: set_(x,y,'sand')
    for y in range(2,28):
        for x in range(96,126):
            edge=min(1.0,(x-96)/5.0)*min(1.0,(28-y)/5.0)
            if not (edge>0.5 or hu(x,y,42)<edge): continue
            n=fbm(x/5,y/5,41); t='swamp'
            if n>0.62: t='shallow'
            elif hu(x,y,43)<0.06: t='deadTree'
            elif hu(x,y,44)<0.12: t='tallGrass'
            set_(x,y,t)
    for y in range(54,MH):
        for x in range(46,MW):
            if y<cliffY(x): continue
            n=fbm(x/7,y/7,51); t='grass'
            if hu(x,y,52)<0.05: t='rock'
            elif hu(x,y,53)<0.03: t='deadTree'
            elif n>0.6: t='tallGrass'
            elif hu(x,y,54)<0.03: t='flowers'
            set_(x,y,t)
    for x in range(46,MW):
        cy=cliffY(x); set_(x,cy,'cliff'); set_(x,cy+1,'cliff')
    for y in range(54,MH): set_(46,y,'cliff'); set_(47,y,'cliff')
    for x in (ropeX,ropeX+1):
        cy=cliffY(x); set_(x,cy,'ropeAnchor'); set_(x,cy+1,'ropeAnchor')
    for y in range(83,MH):
        for x in range(0,46): set_(x,y,'caveWall')
    rng=RNG(777)
    tg=[(20,86),(10,92),(24,96),(6,106),(18,102),(32,92),(40,98),(38,104),(30,106)]
    def room(c,r):
        ir=math.ceil(r)
        for y in range(c[1]-ir,c[1]+ir+1):
            for x in range(c[0]-ir,c[0]+ir+1):
                dx,dy=x-c[0],y-c[1]
                if dx*dx+dy*dy<=r*r and 2<=x<=43 and 84<=y<=109: set_(x,y,'caveFloor')
    def worm(a,b):
        x,y=a; st=0
        while (x!=b[0] or y!=b[1]) and st<400:
            st+=1; room((x,y),1.3)
            if rng.double()<0.3:
                if rng.double()<0.5: x+= 1 if rng.double()<0.5 else -1
                else: y+= 1 if rng.double()<0.5 else -1
            elif abs(b[0]-x)>abs(b[1]-y): x+= 1 if b[0]>x else -1
            else: y+= 1 if b[1]>y else -1
            x=max(3,min(42,x)); y=max(84,min(108,y))
    prev=(20,84)
    for i in [0,1,2,4,3,4,8,7,6,5,2]:
        worm(prev,tg[i]); prev=tg[i]
    for t in tg: room(t,2.6)
    room(note,2.2)
    set_(20,83,'caveEntrance'); set_(20,84,'caveFloor')
    for y in range(67,82):
        for x in range(59,78): set_(x,y,'ruinsFloor')
    for x in range(59,78):
        if hu(x,67,61)>0.22: set_(x,67,'ruinsWall')
        if hu(x,81,62)>0.22: set_(x,81,'ruinsWall')
    for y in range(67,82):
        if hu(59,y,63)>0.22: set_(59,y,'ruinsWall')
        if hu(77,y,64)>0.22: set_(77,y,'ruinsWall')
    for p in [(63,71),(73,71),(63,77),(73,77)]: set_(*p,'ruinsWall')
    for x in range(65,72):
        if x!=68: set_(x,74,'ruinsWall')
    for y in range(68,81):
        for x in range(60,77):
            if get(x,y)=='ruinsFloor' and hu(x,y,65)<0.1: set_(x,y,'tallGrass')
    for p in [(68,67),(67,67),(59,74),(77,74),(68,81)]: set_(*p,'ruinsFloor')
    for y in range(84,MH):
        for x in range(84,113):
            d=math.hypot(x-bc[0],y-bc[1])
            if d<7.5: set_(x,y,'stoneFloor')
            elif d<10.2: set_(x,y,'rock')
    for y in range(104,MH):
        for x in range(46,MW):
            if math.hypot(x-bc[0],y-bc[1])>=7.5 and (y>=108 or 84<=x<=112): set_(x,y,'rock')
    set_(gate[0],gate[1],'bossGate'); set_(gate[0],gate[1]+1,'bossGate')
    set_(gate[0],gate[1]-1,'stoneFloor'); set_(gate[0],gate[1]-2,'stoneFloor')
    for y in range(106,108): set_(bc[0],y,'mistWall')
    for y in range(3,30):
        for x in range(12,50):
            dx,dy=(x-30)/16,(y-16)/12
            if dx*dx+dy*dy<1: set_(x,y,'flowers' if hu(x,y,71)<0.08 else 'grass')
    for y in range(13,20):
        for x in range(26,35): set_(x,y,'stoneFloor')
    for (hx,hy,w,h) in houses:
        for y in range(hy,hy+h):
            for x in range(hx,hx+w): set_(x,y,'houseWall' if y==hy else 'roof')
        set_(hx+w//2,hy,'door')
        for x in range(hx-1,hx+w+1):
            if get(x,hy-1) in SOLID: set_(x,hy-1,'grass')
    for x in range(16,44):
        if x<28 or x>32: set_(x,3,'fence')
    for x in range(66,71): set_(x,33,'bridge')
    OW={'grass','flowers','tallGrass','tree','rock','deadTree','swamp','sand'}
    def carve(pts,tile='path',width=2):
        for i in range(len(pts)-1):
            x,y=pts[i]; tx,ty=pts[i+1]; st=0
            while (x!=tx or y!=ty) and st<600:
                st+=1
                for oy in range(width):
                    for ox in range(width):
                        if get(x+ox,y+oy) in OW: set_(x+ox,y+oy,tile)
                dx,dy=tx-x,ty-y; jit=hu(x,y,99+i)<0.25
                if abs(dx)>abs(dy):
                    if jit and dy!=0: y+= 1 if dy>0 else -1
                    else: x+= 1 if dx>0 else -1
                else:
                    if jit and dx!=0: x+= 1 if dx>0 else -1
                    else: y+= 1 if dy>0 else -1
            for oy in range(width):
                for ox in range(width):
                    if get(tx+ox,ty+oy) in OW: set_(tx+ox,ty+oy,tile)
    C=cliffY
    paths=[[(30,20),(30,30),(26,40),(22,52),(14,58),(12,60)],[(14,58),(18,68),(20,76),(20,82)],[(22,52),(30,60),(36,69)],[(26,42),(16,41),(9,40)],
      [(34,16),(43,21)],[(44,21),(54,26),(62,34)],[(60,34),(60,46),(70,50),(88,51),(88,C(88)-1)],
      [(34,14),(50,12),(60,9),(96,10),(100,13)],[(100,15),(108,18),(115,20)],[(108,18),(112,10),(112,5)],[(112,10),(121,7)],[(100,15),(104,26),(103,43)],
      [(88,C(88)+2),(90,61)],[(90,63),(80,63),(68,64),(68,66)],[(91,63),(100,68),(109,72)],[(92,63),(94,76),(98,84)],[(94,76),(87,80)],
      [(68,82),(62,92),(55,99)],[(110,73),(118,86),(121,95)],[(110,72),(120,66),(123,64)]]
    for p in paths: carve(p)
    carve([(14,64),(8,70),(4,73)],'tallGrass',1)
    for y in range(108,MH): set_(bc[0],y,'stoneFloor')
    for y in range(MH):
        for x in range(MW):
            if x<2 or y<2 or x>=MW-2 or y>=MH-2:
                if x==bc[0] and y>=108: continue
                if iscave(x,y): set_(x,y,'caveWall'); continue
                set_(x,y,'tree' if (y<56 and x<64) else 'rock')
    pois=camps+views+steles+list(chests.values())+npcs+signs+[note,cat]
    for p in pois:
        cave=iscave(*p)
        for y in range(p[1]-1,p[1]+2):
            for x in range(p[0]-1,p[0]+2):
                t=get(x,y)
                if cave:
                    if t=='caveWall' and 2<x<44 and 83<y<110: set_(x,y,'caveFloor')
                elif t in ('tree','rock','deadTree'): set_(x,y,'grass')
        t=get(*p)
        if t in SOLID and t!='bossGate' and not cave: set_(*p,'grass')
gen()
def reach(start, boat, rope, lantern, gateopen=False, mist=False):
    seen={start}; q=deque([start])
    while q:
        x,y=q.popleft()
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            n=(x+dx,y+dy); t=get(*n)
            if n in seen: continue
            ok = t not in SOLID
            if t=='water': ok=boat
            if t=='ropeAnchor': ok=rope
            if t=='caveEntrance': ok=lantern
            if t=='bossGate': ok=gateopen
            if t=='mistWall': ok=mist
            if ok and 0<=n[0]<MW and 0<=n[1]<MH: seen.add(n); q.append(n)
    return seen
