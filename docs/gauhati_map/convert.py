"""OpenStreetMap extract -> plan of the Gauhati stage (Draft 29).   python -I convert.py <folder with *.json> <out folder> [pics]
Map data (c) OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright . The plan made here is a derived
database: it may be used under the ODbL too.
Three pieces (Panbazar + Uzan Bazar, Commerce + Zoo Road, Ganeshguri) keep their true size and their real streets; between them only the main ways are kept, shortened per axis (WX, WZ)."""
import json,math,sys,random,heapq,zlib,struct
import numpy as np
SRC,OUT=sys.argv[1],sys.argv[2]
E=json.load(open(SRC+"/main.json",encoding="utf-8"))["elements"]; B=json.load(open(SRC+"/buildings.json",encoding="utf-8"))["elements"]
LA,LO=26.1905,91.7523; KX=111320*math.cos(math.radians(LA)); KZ=110790
real=lambda p:((p["lon"]-LO)*KX,-(p["lat"]-LA)*KZ)
# Draft 30: everything at its true size and place. OLD: the pieces of Draft 29 (there both halves of the wide roads are drawn; elsewhere
# the wide roads under the flyovers are one road, `R`). PG: the city as it is built now; all its streets are taken.
BOX=[("uzan",(-900,350,-330,780)),("uzan",(40,350,-545,-330)),("uzan",(350,660,-760,-150)),("uzan",(660,1330,-985,-690)),("zoo",(1960,2760,560,1900)),("ganesh",(2890,3320,3790,4640)),("ganesh",(3320,3600,4340,4800))]
PG=[(-1480,1170),(-1480,-600),(700,-1100),(1335,-1100),(1335,-690),(790,-560),(790,-60),(1100,330),(1900,345),(1960,540),(2765,540),(2790,1900),(2850,2300),(3010,2900),(3260,3650),(3620,4350),(3620,4810),(3290,4810),(2830,4430),(2250,3850),(1750,3330),(1350,2900),(700,2230),(250,1790),(-100,1400),(-560,1400),(-1250,1240)]
def W(p): return (p[0]-4,p[1]-1)                     # Latasil = the middle of the game's map
def inbox(p,m=0): return next((n for n,(a,b,c,d) in BOX if a-m<=p[0]<=b+m and c-m<=p[1]<=d+m),None)
def in_poly(p,g):
    x,z=p; c=False
    for a,b in zip(g,g[1:]+g[:1]):
        if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]: c=not c
    return c
def rim_(p): return min(math.dist(p,seg(p,a,b)) for a,b in zip(PG,PG[1:]+PG[:1]))
def inside(p,m=0):
    i=in_poly(p,PG)
    if m<0: i=i and rim_(p)>=-m
    if m>0 and not i: i=rim_(p)<=m
    if not i: return None
    return "uzan" if p[0]<800 and p[1]<800 else "zoo" if p[0]>1960 and p[1]<1900 else "ganesh" if p[0]>2850 and p[1]>3700 else "town"
# (Draft 29.8: half as wide again as in 29.7; vehicles stand inside the road, people walk beside it)
CL={"primary":18.0,"secondary":15.0,"tertiary":13.0,"primary_link":8.4,"secondary_link":8.4,"residential":9.4,"living_street":8.0,"unclassified":9.4,"service":6.4}
ways=[e for e in E if e["type"]=="way" and e.get("tags",{}).get("highway") in CL]
pos={}; 
for e in ways:
    for i,g in zip(e["nodes"],e["geometry"]): pos[i]=real(g)
# --- the main ways between the pieces: the shortest way on the real net
MAIN=("primary","secondary","primary_link","secondary_link","tertiary")
def net(kinds,cost=lambda e:1):
    G={}
    for e in ways:
        if e["tags"]["highway"] in kinds:
            for a,b in zip(e["nodes"],e["nodes"][1:]):
                L=math.dist(pos[a],pos[b])*cost(e); G.setdefault(a,[]).append((b,L)); G.setdefault(b,[]).append((a,L))
    return G
G=net(MAIN,lambda e:1 if e["tags"]["highway"] in("primary","secondary") else 1.6)
near=lambda p:min(G,key=lambda n:math.dist(pos[n],p))
def path(p,q):
    a,b=near(p),near(q); D={a:0}; pr={}; H=[(0,a)]
    while H:
        d,n=heapq.heappop(H)
        if n==b: break
        if d>D[n]: continue
        for m,l in G[n]:
            if d+l<D.get(m,1e18): D[m]=d+l; pr[m]=n; heapq.heappush(H,(d+l,m))
    out=[b]
    while out[-1]!=a: out.append(pr[out[-1]])
    return [pos[n] for n in out[::-1]]
def chain(*ps):
    r=[]
    for p,q in zip(ps,ps[1:]):
        s=path(p,q); r+=s if not r else s[1:]
    return r
SPIRAL={508673168}      # the real road up to Gandhi Mandap
R={"gnb":chain((-60,455),(500,565),(1500,650),(2313,775)),"zoo_s":chain((2480,1870),(2830,2900),(2935,3340),(3080,3830)),
   "stadium":chain((455,640),(520,1730)),"gs":chain((-60,1305),(520,1730),(1690,2830),(2905,4010))}
MAINW=[e for e in ways if e["tags"]["highway"] in("primary","secondary","tertiary") and e["tags"].get("oneway")=="yes"]
import time as _t; _T0=[_t.time()]
def lap(n): print('  [%5.1f s] %s'%(_t.time()-_T0[0],n))
def seg(p,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]; L=dx*dx+dy*dy or 1e-9; t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/L)); return (a[0]+t*dx,a[1]+t*dy)
def dist(p,g): return min((math.dist(p,q),q) for q in (seg(p,a,b) for a,b in zip(g,g[1:])))
def along(g,step):
    out=[g[0]]
    for a,b in zip(g,g[1:]):
        n=max(1,int(math.dist(a,b)/step+.5)); out+=[(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(1,n+1)]
    return out
def length(g): return sum(math.dist(a,b) for a,b in zip(g,g[1:]))
def smooth(g,n):
    for _ in range(n): g=[g[0]]+[((a[0]+2*b[0]+c[0])/4,(a[1]+2*b[1]+c[1])/4) for a,b,c in zip(g,g[1:],g[2:])]+[g[-1]]
    return g
def even(g,step):
    L=length(g); n=max(1,round(L/step)); out=[g[0]]; s=0; i=0; acc=0
    for k in range(1,n):
        t=L*k/n
        while acc+math.dist(g[i],g[i+1])<t: acc+=math.dist(g[i],g[i+1]); i+=1
        u=(t-acc)/(math.dist(g[i],g[i+1]) or 1); out.append((g[i][0]+(g[i+1][0]-g[i][0])*u,g[i][1]+(g[i+1][1]-g[i][1])*u))
    return out+[g[-1]]
roads=[]     # {p:[[x,y,z]..], w, k, one, name, deck}
def add(pts,w,k,name="",one=False,deck=False,ys=None):
    pts=[q for i,q in enumerate(pts) if i==0 or math.dist(q,pts[i-1])>.05]
    if len(pts)<2: return
    ys=ys or [0]*len(pts); roads.append({"p":[[round(p[0],2),round(y,2),round(p[1],2)] for p,y in zip(pts,ys)],"w":w,"k":k,"one":one,"name":name,"deck":deck})
HI=6.4; RAMP=78.0
def ramp(L,s,a=True,b=True):
    f=lambda d:(lambda t:t*t*(3-2*t)*.35+t*.65)(max(0,min(1,d/RAMP)))
    return HI*min(f(s) if a else 1,f(L-s) if b else 1)
X1_=2496
RL={n:even(g,12) for n,g in R.items()}
RA=np.array([(*p,*q) for g in RL.values() for p,q in zip(g,g[1:])])
def near_R(q):          # the nearest point of the wide roads that are one road (metres, where)
    dx,dy=RA[:,2]-RA[:,0],RA[:,3]-RA[:,1]; t=np.clip(((q[0]-RA[:,0])*dx+(q[1]-RA[:,1])*dy)/(dx*dx+dy*dy+1e-9),0,1); cx,cy=RA[:,0]+t*dx,RA[:,1]+t*dy; d=np.hypot(cx-q[0],cy-q[1]); i=int(d.argmin()); return float(d[i]),(float(cx[i]),float(cy[i]))
def near_R_(q):
    b=(1e9,None)
    for g in RL.values():
        i=min(range(len(g)),key=lambda k:(g[k][0]-q[0])**2+(g[k][1]-q[1])**2)
        for k in(i-1,i):
            if 0<=k<len(g)-1:
                c=seg(q,g[k],g[k+1]); d=math.dist(c,q)
                if d<b[0]: b=(d,c)
    return b
def own(q,t):
    if inbox(q): return False
    return near_R(q)[0]<(22 if t["highway"] in("primary","secondary","tertiary","primary_link","secondary_link") else 13)
# --- streets of the pieces, cut at their rims
SKIP={611570678,114812788,157584895,508689388,508689389,51188926,51188919,1557943398,1559061045,1559061046,1557943399,1557943400,1557943401,1557943402,367630023,543649269,1316345916,1316345917,770574620}     # the flyover of Chandmari (built below as one), a drive inside the college
way_=lambda i:[pos[n] for n in next(e for e in ways if e["id"]==i)["nodes"]]
def cut(g,t):
    out=[]; cur=[]; last=None
    for q in along(g,4):
        mine=inside(q) and own(q,t)
        if inside(q) and not mine:
            if not cur and last: cur=[last]
            cur.append(q)
        else:
            if len(cur)>1:
                if mine: cur.append(near_R(q)[1])
                out.append(cur)
            cur=[]
        last=near_R(q)[1] if mine else None
    if len(cur)>1: out.append(cur)
    return [c for c in out if length(c)>(26 if t["highway"] in("primary","secondary","tertiary") else 14)]
def thin(g,t=.12):
    if len(g)<3: return g
    d,i=max((math.dist(g[k],seg(g[k],g[0],g[-1])),k) for k in range(1,len(g)-1))
    return thin(g[:i+1],t)[:-1]+thin(g[i:],t) if d>t else [g[0],g[-1]]
def unfold(g,n):          # a way that goes forth and back over itself (the route touched a place twice): once is enough
    out=[]; i=0
    while i<len(g):
        out.append(g[i]); j=max((k for k in range(i+4,len(g)) if math.dist(g[i],g[k])<7),default=None)
        if j: print("unfolded",n,"%.0f m"%((j-i)*6)); i=j
        else: i+=1
    return out
DECKS={"Zoo Road Flyover","Mother Teresa Road Flyover","Ganeshguri Flyover","Kalaguru Bishnuprasad Rabha Flyover","Kalaguru Bishnuprasad Rabha Flyover Ramp","Bhangagarh Flyover","Bhangagarh Flyover Ramp","Bishnu Ram Mehdi Flyover","Stadium Overbridge"}
for e in ways:
    t=e["tags"]; g=[pos[n] for n in e["nodes"]]
    if e["id"] in SKIP: continue
    if t.get("bridge") and (t.get("name") in DECKS or t.get("name") is None and t["highway"]=="primary" and length(g)>1500): continue      # (the flyovers: below)
    if e["id"] in SPIRAL: continue
    for n in(0,):
        for part in cut(g,t):      # (the lane beside the music school stays narrow: there is no more room)
            if t["highway"]=="service" and (length(part)<18 or not any(inbox(q) for q in part) and not t.get("name")): continue
            add([W(q) for q in thin(part)],(11.0 if t["highway"]=="unclassified" and t.get("name")=="Rajgarh Road" else 6.2 if t.get("name")=="Rajgarh Byelane 2" else CL[t["highway"]])*(.78 if t.get("oneway")=="yes" and t["highway"] in("primary","secondary") else 1),t["highway"],t.get("name:en") or t.get("name",""),t.get("oneway")=="yes")
lap('the flyovers: the map has')
# --- the flyovers: the map has one line for each direction; here both are ONE deck along the middle between them, in one piece from ramp to ramp
def ways_of(name,least=0): return sorted(([pos[n] for n in e["nodes"]] for e in ways if "bridge" in e["tags"] and e["tags"].get("name")==name and length([pos[n] for n in e["nodes"]])>least),key=lambda g:-length(g))
def halfway(a,b): return [((q[0]+r[0])/2,(q[1]+r[1])/2) for q in along(a,6) for r in(dist(q,b)[1],)]
def north_first(g): return g if g[0][1]<g[-1][1] else g[::-1]
def west_first(g): return g if g[0][0]<g[-1][0] else g[::-1]
z1,z2=map(north_first,ways_of("Zoo Road Flyover")[:2]); ZOO=halfway(z1,z2)
k1,k2=map(west_first,ways_of("Kalaguru Bishnuprasad Rabha Flyover")[:2]); GSF=halfway(k1,k2)
PRI=west_first(max(([pos[n] for n in e["nodes"]] for e in ways if "bridge" in e["tags"] and e["tags"]["highway"]=="primary" and not e["tags"].get("name")),key=length))
m1,m2=[west_first(g)[::-1] for g in ways_of("Mother Teresa Road Flyover")[:2]]       # from the east end
if dist(m1[-1],ZOO)[1][1]>dist(m2[-1],ZOO)[1][1]: m1,m2=m2,m1                       # m1: the northern arm
a1=along(m1,4); k=next(i for i,q in enumerate(a1) if i>8 and dist(q,m2)[0]>8.5)
MT=[((q[0]+c[0])/2,(q[1]+c[1])/2) for q in a1[:k] for c in(dist(q,m2)[1],)]
a2=along(m2,4); k2_=min(range(len(a2)),key=lambda i:math.dist(a2[i],MT[-1]))
ARM1=[MT[-1]]+a1[k+3:]; ARM1.append(dist(ARM1[-1],ZOO)[1]); ARM2=[MT[-1]]+a2[k2_+4:]; ARM2.append(dist(ARM2[-1],ZOO)[1])
GAN=north_first(ways_of("Ganeshguri Flyover")[0]); GAN=GAN[:-1]+[dist(GAN[-1],GSF)[1]]
LNK=west_first(ways_of("Kalaguru Bishnuprasad Rabha Flyover Ramp")[0]); LNK=[dist(LNK[0],GSF)[1]]+LNK+[dist(LNK[-1],GAN)[1]]
def deck(g,w,name,a,b,one=False,soft=3):      # g: metres of the game; a, b: does it come down to the ground at its beginning, its end
    g=even(smooth(even(g,5),soft),5); s_=[0]
    for p,q in zip(g,g[1:]): s_.append(s_[-1]+math.dist(p,q))
    add(g,w,"secondary",name,one,True,[ramp(s_[-1],x,a,b) for x in s_]); print("deck",name,"%.0f m"%s_[-1])
# --- the shortened ways: one line in the middle, two roads beside the piers where a flyover runs above
def mid(g):
    out=[]
    for p in along(g,12):
        best=None
        for e in MAINW:
            q=[pos[n] for n in e["nodes"]]
            if min(math.dist(p,r) for r in q)>220: continue
            d,r=dist(p,q)
            if 4<d<34 and (best is None or d<best[0]): best=(d,r)
        out.append(((p[0]+best[1][0])/2,(p[1]+best[1][1])/2) if best else p)
    return out
wr={}
for n,g in R.items():
    m=[W(q) for q in mid(g) if not inbox(q,-1) or n=='stadium']
    wr[n]=even(smooth(unfold(even(m,6),n),6),5)
def clip_out(g): return [q for q in g]
join=lambda a,b:(lambda m:(a.__setitem__(-1,m),b.__setitem__(0,m)))(((a[-1][0]+b[0][0])/2,(a[-1][1]+b[0][1])/2))
wr["stadium"][0]=min(wr["gnb"],key=lambda q:math.dist(q,wr["stadium"][0])); wr["stadium"][-1]=min(wr["gs"],key=lambda q:math.dist(q,wr["stadium"][-1]))
def snap(g,i,side):     # its end onto the nearest street of the piece
    e=g[i]; best=min((dist(e,[(p[0],p[2]) for p in r["p"]]) for r in roads if not r["deck"] and r["k"] in("primary","secondary","tertiary")),key=lambda t:t[0])
    if best[0]>1: g.insert(0,best[1]) if i==0 else g.append(best[1])
    print("snap",side,"%.0f m"%best[0])
snap(wr["gnb"],0,"gnb"); snap(wr["gnb"],-1,"gnb end"); snap(wr["zoo_s"],0,"zoo_s"); snap(wr["zoo_s"],-1,"zoo_s end"); snap(wr["gs"],-1,"gs"); snap(wr["gs"],0,"gs 0")
NM={"gnb":"G.N.B. Road","zoo_s":"Zoo Road","stadium":"Stadium Road","gs":"G.S. Road"}
def neat(g):               # no hook at its ends
    def bend(a,b,c):
        u=(b[0]-a[0],b[1]-a[1]); v=(c[0]-b[0],c[1]-b[1]); L=math.hypot(*u)*math.hypot(*v); return math.acos(max(-1,min(1,(u[0]*v[0]+u[1]*v[1])/L))) if L else 0
    g=list(g)
    for _ in range(6):
        for k in(1,2):
            if len(g)>6 and bend(g[k-1],g[k],g[k+1])>.6: del g[k]; break
        for k in(-2,-3):
            if len(g)>6 and bend(g[k-1],g[k],g[k+1])>.6: del g[k]; break
    return g
for n in wr: wr[n]=neat(wr[n])
UW=34.0; DW=16.0
for n,g in wr.items():
    under=n!="stadium"
    if n=="stadium":
        g=even(g,5); a_=min(range(len(g)),key=lambda i:math.dist(g[i],W((429,736)))); b_=min(range(len(g)),key=lambda i:math.dist(g[i],W((403,1070))))
        add(thin(g[:a_+1],.1),18.0,"primary",NM[n]); add(thin(g[b_:],.1),18.0,"primary",NM[n]); deck(g[a_:b_+1],14.0,"Stadium Overbridge",True,True); continue
    add(thin(g,.1),(30.0 if n=="gs" else UW) if under else 18.0,"under" if under else "primary",NM[n]); print(n,"%.0f m"%length(g))
def run(real_,way,end):      # the real line as long as it is in its piece, then on along the shortened way
    a=[W(q) for q in along(real_,5) if inbox(q,-14)]; b=even(way,5); k=min(range(len(b)),key=lambda i:math.dist(b[i],a[-1])); return a+b[max(k,0)+5:end]
# Chandmari: up there four flyovers meet in a roundabout; the way south goes down over the railway to Commerce Point
RC=(2313.5,772.5); RR=13.5; west=halfway(way_(1557943402),way_(1557943401)); east=halfway(way_(1557943400),way_(1557943399)); south=halfway(north_first(way_(543649269)),way_(367630023)); north=halfway(way_(1559061045),way_(1559061046))
out_=lambda g:[q for q in g if math.dist(q,RC)>RR+7]
def arm(g):          # from the ring outwards
    g=out_(g); g=g if math.dist(g[0],RC)<math.dist(g[-1],RC) else g[::-1]; a=math.atan2(g[0][1]-RC[1],g[0][0]-RC[0]); return [(RC[0]+math.cos(a)*RR,RC[1]+math.sin(a)*RR)]+g
wa=[W(q) for q in arm(west) if inbox(q,-14)=="zoo"][::-1]; ua=[W(q) for q in along(PRI,5) if inbox(q)=="uzan"]; mw=even(wr["gnb"],5); ia=min(range(len(mw)),key=lambda i:math.dist(mw[i],ua[-1])); ib=min(range(len(mw)),key=lambda i:math.dist(mw[i],wa[0]))
deck(ua+mw[ia+5:ib-4]+wa,DW,"Maharaj Prithu Flyover",True,False,soft=6)
deck([W(q) for q in arm(east) if q[0]<2738],DW,"Maharaj Prithu Flyover",False,True)
deck([W(q) for q in arm(south) if q[1]<1080]+[W((2314.8,1092))],15.0,"Chandmari Railway Flyover",False,True)
deck([W(q) for q in arm(north)],DW,"Chandmari Railway Flyover",False,True)
for h in(0,1): deck([W((RC[0]+math.cos(math.pi*(h+k/16))*RR,RC[1]+math.sin(math.pi*(h+k/16))*RR)) for k in range(17)],8.0,"Chandmari Roundabout",False,False,True,0)
deck(run(ZOO,wr["zoo_s"],min(range(len(even(wr["zoo_s"],5))),key=lambda i:math.dist(even(wr["zoo_s"],5)[i],W(ZOO[-1])))),DW,"Zoo Road Flyover",True,True,soft=6)
deck([W(q) for q in MT],13.0,"Mother Teresa Road Flyover",True,False)
deck([W(q) for q in ARM1][::-1],8.0,"Mother Teresa Road Flyover",False,False,True,2); deck([W(q) for q in ARM2],8.0,"Mother Teresa Road Flyover",False,False,True,2)
deck([W(q) for q in GSF],DW,"Kalaguru Bishnuprasad Rabha Flyover",True,True)
deck([W(q) for q in GAN],9.0,"Ganeshguri Flyover",True,False); deck([W(q) for q in LNK],7.0,"Kalaguru Bishnuprasad Rabha Flyover Ramp",False,False,True,1)
gs=even(wr["gs"],5)
for n_,p_,q_ in(("Bishnu Ram Mehdi Flyover",(308,1558),(706,1898)),("Bhangagarh Flyover",(1437,2633),(1831,3026))):
    a_,b_=(min(range(len(gs)),key=lambda i:math.dist(gs[i],W(z))) for z in(p_,q_)); deck(gs[a_:b_+1],13.0,n_,True,True)
pw=[W(q) for q in halfway(way_(157584895)+way_(508689389)[1:]+way_(508689388)[1:],way_(51188926)+way_(114812788)[1:]+way_(611570678)[1:])]
deck(pw,15.0,"Panbazar Overbridge",True,True)
# --- Sarania Hill (Gandhi Mandap): the real road winds up to the top; its foot lies between the streets round it (HP)
sx=lambda l:[W((x/.8+1050,y/.8+650)) for x,y in l]
HP=sx([(240,822),(200,814),(170,775),(166,700),(192,645),(188,600),(212,545),(262,503),(330,482),(395,480),(430,468),(520,466),(590,500),(628,560),(616,640),(590,720),(560,775),(500,800),(420,815),(330,820)])
HC=W((1575,1447)); HTOP=74.0; RING=35.0
sp=even(smooth(even([W(q) for q in way_(508673168)],5),3),5)
rp=lambda t:(HC[0]+math.cos(t)*RING,HC[1]+math.sin(t)*RING)
c_=next(i for i,q in enumerate(sp) if in_poly(q,HP) and all(in_poly(z,HP) for z in sp[i:i+8])); e_=next(i for i in range(len(sp)-1,0,-1) if math.dist(sp[i],HC)>RING+16)
add(thin(sp[:c_+1]),7.4,"residential","Gandhi Mandap Approach")
te=math.atan2(sp[e_][1]-HC[1],sp[e_][0]-HC[0]); up=even(smooth(even(sp[c_:e_+1]+[rp(te)],5),2),5); L_=length(up); FL,FE=10.0,26.0
hs=[0]
for p,q in zip(up,up[1:]): hs.append(hs[-1]+math.dist(p,q))
hy=[HTOP*(lambda t:t*t*(3-2*t)*.25+t*.75)(max(0,min(1,(x-FL)/(L_-FL-FE)))) for x in hs]
HILL=[(up,hy)]+[([rp(te+(k/20+h)*math.pi) for k in range(21)],[HTOP]*21) for h in(0,1)]
for g,y in HILL: add(g,7.0,"hill","Gandhi Mandap Road",False,True,y)
print("hill road %.0f m, %.1f %%"%(L_,100*HTOP/(L_-FL-FE)))
def hill_grid(st=5):
    xs_=[p[0] for p in HP]; zs_=[p[1] for p in HP]; x0,z0=min(xs_)-15,min(zs_)-15; nx,nz=int((max(xs_)+15-x0)/st)+1,int((max(zs_)+15-z0)/st)+1
    X,Z=np.meshgrid(x0+np.arange(nx)*st,z0+np.arange(nz)*st); W1=np.zeros(X.shape); W2=np.zeros(X.shape); inn=np.zeros(X.shape,bool); e=np.full(X.shape,1e9)
    for a,b in zip(HP,HP[1:]+HP[:1]):
        inn^=((a[1]>Z)!=(b[1]>Z))&(X<(b[0]-a[0])*(Z-a[1])/((b[1]-a[1]) or 1e-9)+a[0])
        dx,dy=b[0]-a[0],b[1]-a[1]; L=dx*dx+dy*dy or 1e-9; u=np.clip(((X-a[0])*dx+(Z-a[1])*dy)/L,0,1); e=np.minimum(e,np.hypot(X-a[0]-u*dx,Z-a[1]-u*dy))
    pts=[(q[0],q[1],y,1) for g,ys in HILL for q,y in zip(g,ys)]+[(q[0],q[1],0,1) for q in even(HP+HP[:1],8)]+[(HC[0]+math.cos(t)*r,HC[1]+math.sin(t)*r,HTOP,1) for t in np.linspace(0,6.283,24) for r in(8,20,30)]
    for a,b,y,k in pts: w=1/((X-a)**2+(Z-b)**2+40)**2; W1+=w; W2+=w*y
    H=np.where(inn,W2/W1*np.clip(e/16,0,1),0); D=np.full(X.shape,1e9); Y=np.zeros(X.shape)
    for g,y in HILL:
        for a,b,ya,yb in zip(g,g[1:],y,y[1:]):
            dx,dy=b[0]-a[0],b[1]-a[1]; L=dx*dx+dy*dy or 1e-9; u=np.clip(((X-a[0])*dx+(Z-a[1])*dy)/L,0,1); d=np.hypot(X-a[0]-u*dx,Z-a[1]-u*dy); m=d<D; D[m]=d[m]; Y[m]=(ya+(yb-ya)*u)[m]
    H+=(np.sin(X*.061+Z*.023)+np.sin(Z*.053-X*.031))*2.0*np.clip((D-14)/14,0,1)*np.clip(e/30,0,1)*inn; H[np.hypot(X-HC[0],Z-HC[1])<RING+8]=HTOP-.22
    w=np.clip((D-8.6)/13,0,1); w=w*w*(3-2*w); H=np.where((D<21.6)&(inn|(D<9)),(Y-.22)*(1-w)+H*w,H); H[(~inn)&(D>9)]=0
    print("Sarania Hill %d x %d"%(nx,nz)); return {"c":HC,"r":[300,250],"top":HTOP,"ring":RING,"x0":x0,"z0":z0,"step":st,"nx":nx,"nz":nz,"h":[int(round(max(v,-.3)*100)) for v in H.ravel()]}
hill=hill_grid()
# --- the roads on the ground keep clear of the low ends of the flyovers
def push():
    low=[]
    for r in roads:
        if r["deck"]:
            for a,b in zip(r["p"],r["p"][1:]):
                if min(a[1],b[1])<4.6 and max(a[1],b[1])>.5: low.append((a,b,r["w"]))
    moved=0
    for r in roads:
        if r["deck"] or r["k"]=="under": continue
        g=[(p[0],p[2]) for p in r["p"]]; g=along(g,5); out=[]
        for q in g:
            best=None
            for a,b,w in low:
                A,B_=(a[0],a[2]),(b[0],b[2]); c=seg(q,A,B_); d=math.dist(q,c)
                if d>(w+r["w"])/2+.5: continue
                L=math.dist(A,B_) or 1; y=a[1]+(b[1]-a[1])*math.dist(A,c)/L
                need=((w+r["w"])/2+.45)*min(1,max(0,(y-.25)/.8))
                if need>d and (best is None or need-d>best[0]): best=(need-d,c,d,(-(B_[1]-A[1])/L,(B_[0]-A[0])/L))
            if best:
                m,c,d,n=best; sd=1 if (q[0]-c[0])*n[0]+(q[1]-c[1])*n[1]>=0 else -1
                if d>w*2: sd=sd
                q=(q[0]+n[0]*sd*min(m,9),q[1]+n[1]*sd*min(m,9)); moved+=1
            out.append(q)
        if len(out)>2: out=smooth(out,2)
        r["p"]=[[round(x,2),0,round(z,2)] for x,z in thin(out,.08)]
    print("points moved off the ramps",moved)
push()
# --- Kharghuli Hill with Belle View Point: M.G. Road climbs round it above the river; heights after those of the real road (71 m .. 105 m above the sea), its foot = 0
def nigh(r,q): return dist(q,[(p[0],p[2]) for p in r["p"]])[0]
def pick(*qs): return next(r for r in roads if not r["deck"] and all(nigh(r,q)<9 for q in qs))
def lay(r,g,ys,name=None): r["p"]=[[round(p[0],2),round(y,2),round(p[1],2)] for p,y in zip(g,ys)]; r["k"]="hill"; r["deck"]=True; r["w"]=min(max(r["w"],5.0),7.4); r["name"]=name or r["name"] or "Kharghuli Hill Road"
def sums(g):
    o=[0]
    for p,q in zip(g,g[1:]): o.append(o[-1]+math.dist(p,q))
    return o
def turned(r,q):          # its line, beginning at the end nearer to q
    g=[(p[0],p[2]) for p in r["p"]]; return g if math.dist(g[0],q)<math.dist(g[-1],q) else g[::-1]
def y_on(r,q):
    b=(1e9,0)
    for a,c in zip(r["p"],r["p"][1:]):
        k=seg(q,(a[0],a[2]),(c[0],c[2])); L=math.dist((a[0],a[2]),(c[0],c[2])) or 1; d=math.dist(k,q)
        if d<b[0]: b=(d,a[1]+(c[1]-a[1])*math.dist(k,(a[0],a[2]))/L)
    return b[1]
mg=pick((1036,-922),(591,-661)); back=pick((1249,-790),(1093,-809)); low_=pick((991,-889),(1090,-938)); r343=pick((916,-812),(934,-754)); r342=pick((888,-816),(869,-747)); r341=pick((947,-820),(1001,-782)); r355=pick((1102,-813),(1144,-833))
roads=[r for r in roads if r in(mg,back) or not(min(p[0] for p in r["p"])>1195 and max(p[2] for p in r["p"])<-685)]      # (stubs that end at the rim of the map)
g=turned(mg,(11,-75)); c=next(i for i,p in enumerate(g) if p[0]>=785); foot_=g[c]; mg["p"]=[[p[0],0,p[1]] for p in g[:c+1]]; mg["w"]=8.4
g=even(smooth(even(g[c:],4),2),4); g[0]=foot_; x_=sums(g); at=lambda x:x_[min(range(int(len(g)*.8)),key=lambda i:abs(g[i][0]-x))]
HX_=[0]+[at(x) for x in(881,976,1030,1073,1119,1165,1196)]+[x_[-1]]; HY_=[0,8,17,23,27,30,33.5,33,31]; ys=np.interp(x_,HX_,HY_)
for _ in range(12): ys[1:-1]=(ys[:-2]+2*ys[1:-1]+ys[2:])/4
top_=dict(mg); top_["w"]=6.4; roads.append(top_); lay(top_,g,ys,"MG Road"); BR=[top_]
def down(r,q,y1,upto=None):
    g=turned(r,q); g=even(g,4); y0=y_on(top_,g[0])
    if upto:
        c=next(i for i,p in enumerate(g) if upto(p)); r2=dict(r); r2["p"]=[[p[0],0,p[1]] for p in g[c:]]; roads.append(r2); g=g[:c+1]
    s_=sums(g); lay(r,g,[y0+(y1-y0)*(lambda t:t*.7+t*t*(3-2*t)*.3)(v/s_[-1]) for v in s_]); BR.append(r)
down(r343,(916,-812),0,lambda p:p[1]>-719); down(r342,(888,-816),0); g=turned(back,(1249,-790)); down(back,(1249,-790),y_on(r343,g[-1])); g=[(p[0],p[2]) for p in back["p"]]; s_=sums(g); m_=s_[min(range(len(g)),key=lambda i:math.dist(g[i],(1102,-812)))]; ys=np.interp(s_,[0,m_-10,s_[-1]],[31,24.5,back["p"][-1][1]])
for _ in range(12): ys[1:-1]=(ys[:-2]+2*ys[1:-1]+ys[2:])/4
lay(back,g,ys); down(low_,(991,-889),5)
for r in(r341,r355):
    g=even([(p[0],p[2]) for p in r["p"]],4); f=lambda q:y_on(top_ if nigh(top_,q)<nigh(back,q) else back,q); s_=sums(g); a_,b_=f(g[0]),f(g[-1]); lay(r,g,[a_+(b_-a_)*v/s_[-1] for v in s_]); BR.append(r)
for r in BR: g=[(p[0],p[2]) for p in r["p"]]; print("hill road",r["name"],"%.0f m"%length(g),"y %.1f .. %.1f"%(r["p"][0][1],r["p"][-1][1]),"steepest %.1f %%"%max(100*abs(b[1]-a[1])/max(math.dist((a[0],a[2]),(b[0],b[2])),1) for a,b in zip(r["p"],r["p"][1:])))
WALLH=([985,1010,1035,1080,1120,1145,1157,1160],[.7,2.6,5.0,5.2,4.2,2.6,1.4,0])
lap('the net: every road cut')
# --- the net: every road cut where it meets another one
def make_net():
    P=[[tuple(p) for p in r["p"]] for r in roads]; cuts=[[] for _ in roads]    # (metres along, node)
    nodes=[]; grid={}
    def node(p,t=2.2):
        kx,kz=int(p[0]//5),int(p[2]//5); c=sorted(i for x in(-1,0,1) for z in(-1,0,1) for i in grid.get((kx+x,kz+z),()))
        for i in c:
            n=nodes[i]
            if math.dist((n[0],n[2]),(p[0],p[2]))<t and abs(n[1]-p[1])<1.3: return i
        nodes.append(p); grid.setdefault((kx,kz),[]).append(len(nodes)-1); return len(nodes)-1
    bx=[(min(p[0] for p in g),max(p[0] for p in g),min(p[2] for p in g),max(p[2] for p in g)) for g in P]
    def on(p,g):
        best=(1e9,0,None); s=0
        for a,b in zip(g,g[1:]):
            c=seg((p[0],p[2]),(a[0],a[2]),(b[0],b[2])); L=math.dist((a[0],a[2]),(b[0],b[2])) or 1e-9; t=math.dist(c,(a[0],a[2]))/L; y=a[1]+(b[1]-a[1])*t; d=math.dist(c,(p[0],p[2]))
            if d<best[0] and abs(y-p[1])<1.3: best=(d,s+t*L,(c[0],y,c[1]))
            s+=L
        return best
    ln=[sum(math.dist((a[0],a[2]),(b[0],b[2])) for a,b in zip(g,g[1:])) for g in P]
    for i,g in enumerate(P):                                # ends that touch another road
        for end,at in((g[0],0.0),(g[-1],ln[i])):
            hit=[]
            for j,h in enumerate(P):
                if i==j or not(bx[j][0]-36<end[0]<bx[j][1]+36 and bx[j][2]-36<end[2]<bx[j][3]+36): continue
                d,s_,q=on(end,h)
                if d<(roads[i]["w"]+roads[j]["w"])/2+1.5: hit.append((d,j,s_,q))
            if hit:
                hit.sort(key=lambda t:t[0]); n=node(hit[0][3])
                for d,j,s_,q in hit:
                    if math.dist((q[0],q[2]),(nodes[n][0],nodes[n][2]))<roads[j]["w"]+3: cuts[j].append((s_,n))
            else: n=node(end)
            cuts[i].append((at,n))
    for i in range(len(P)):                                 # crossings
        for j in range(i+1,len(P)):
            if bx[i][0]>bx[j][1] or bx[j][0]>bx[i][1] or bx[i][2]>bx[j][3] or bx[j][2]>bx[i][3]: continue
            si=0
            for a,b in zip(P[i],P[i][1:]):
                Li=math.dist((a[0],a[2]),(b[0],b[2])); sj=0
                for c,d in zip(P[j],P[j][1:]):
                    Lj=math.dist((c[0],c[2]),(d[0],d[2])); den=(b[0]-a[0])*(d[2]-c[2])-(b[2]-a[2])*(d[0]-c[0])
                    if abs(den)>1e-6:
                        t=((c[0]-a[0])*(d[2]-c[2])-(c[2]-a[2])*(d[0]-c[0]))/den; u=((c[0]-a[0])*(b[2]-a[2])-(c[2]-a[2])*(b[0]-a[0]))/den
                        if 0<=t<=1 and 0<=u<=1:
                            y1=a[1]+(b[1]-a[1])*t; y2=c[1]+(d[1]-c[1])*u
                            if abs(y1-y2)<.6:
                                n=node((a[0]+(b[0]-a[0])*t,y1,a[2]+(b[2]-a[2])*t),4); cuts[i].append((si+t*Li,n)); cuts[j].append((sj+u*Lj,n))
                    sj+=Lj
                si+=Li
    edges=[]
    for i,g in enumerate(P):
        cs=sorted(set((round(s_,2),n) for s_,n in cuts[i])); s=[0]
        for a,b in zip(g,g[1:]): s.append(s[-1]+math.dist((a[0],a[2]),(b[0],b[2])))
        for (sa,na),(sb,nb) in zip(cs,cs[1:]):
            if na==nb or sb-sa<.5: continue
            mid=[list(p) for p,x in zip(g,s) if sa+.5<x<sb-.5]
            edges.append([na,nb,i,[list(nodes[na])]+mid+[list(nodes[nb])]])
    up=list(range(len(nodes)))
    def f(a):
        while up[a]!=a: a=up[a]
        return a
    for a,b,_,_ in edges: up[f(a)]=f(b)
    from collections import Counter
    c=Counter(f(e[0]) for e in edges); print("net",len(nodes),"nodes",len(edges),"edges; pieces",c.most_common(8))
    main=c.most_common(1)[0][0]
    keep=[e for e in edges if f(e[0])==main]; lost=sorted(set(e[2] for e in edges if f(e[0])!=main)); print("not joined",[(roads[i]["name"],roads[i]["k"],roads[i]["deck"],roads[i]["p"][0]) for i in lost])
    joined=set(e[2] for e in keep)
    return [i for i in range(len(roads)) if i not in joined],[[round(v,2) for v in n] for n in nodes],[[a,b,i,[[round(v,2) for v in q] for q in g]] for a,b,i,g in keep]
drop,NN,NE=make_net()
if drop:                      # pieces of streets that lead nowhere
    roads=[r for i,r in enumerate(roads) if i not in drop]; drop,NN,NE=make_net()
lap('areas')
# --- areas
areas=[]
def area(kind,g,name="",real_=True): areas.append({"k":kind,"p":[[round(q[0],2),round(q[1],2)] for q in g],"n":name,"real":real_})
for e in E:
    t=e.get("tags",{}); 
    if e["type"]!="way" or "geometry" not in e: continue
    g=[real(q) for q in e["geometry"]]; c=(sum(q[0] for q in g)/len(g),sum(q[1] for q in g)/len(g)); s=inside(c)
    if not s: continue
    nm=t.get("name",""); w=[W(q) for q in g]
    if t.get("name")=="Shraddhanjali Kanan" or nm=="Shradhanjali Kanan" or t.get("leisure") in("swimming_pool","fitness_centre"): continue
    if e["id"] in(144195804,289681810): area("field",w,nm)
    elif e["id"]==121380515: area("stadium",w,nm)
    elif "Latasil Playground" in nm: area("latasil",w,nm)
    elif t.get("natural")=="water": area("tank" if "ukhuri" in nm else "pond",w,nm)
    elif "City Centre Mall" in nm: area("mall",w,nm)
    elif nm=="High Court": area("court",w,nm)
    elif "planetarium" in nm.lower(): area("planetarium",w,nm)
    elif t.get("religion")=="christian": area("church",w)
    elif t.get("leisure") in("park","garden","pitch"): area("park",w,nm)
MORE=json.load(open(SRC+"/more.json",encoding="utf-8"))["elements"]
CAMPUS={1559095590,1559095596,289681592,289681700,289681879,1388625189,261074468,1335028676,1414223289}
for e in MORE:
    t=e.get("tags",{})
    if e["type"]!="way" or "geometry" not in e or e["nodes"][0]!=e["nodes"][-1]: continue
    g=[real(q) for q in e["geometry"]]
    if not all(inside(q) for q in g) or any(math.dist(q,(1575,1447))<330 for q in g): continue
    w=[W(q) for q in g]; ar=abs(sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(w,w[1:])))/2
    if e["id"] in CAMPUS: area("campus",w,t.get("name:en") or t.get("name",""))
    elif t.get("railway")=="platform": area("platform",w)
    elif (t.get("natural")=="wood" or t.get("landuse") in("forest","cemetery","recreation_ground","grass")) and ar>900: area("wood",w)
bank=[]
for e in E:
    if e["type"]=="relation" and e.get("tags",{}).get("natural")=="water":
        for m in e["members"]:
            g=[real(q) for q in m.get("geometry") or []]
            if any(-210<x<350 and -520<z<0 for x,z in g): bank.append(g)
bank=max(bank,key=len); bank=[q for q in along(bank,4) if -1700<q[0]<1690 and -1500<q[1]<1300]
bank=[(k*10+5,sum(q[1] for q in b)/len(b)) for k in range(-149,170) for b in([q for q in bank if k*10<=q[0]<k*10+10],) if b]      # (one point every 10 m, no inlets)
bank=[(q[0]-4,q[1]-1) for q in bank]
# --- the school of Panbazar: its place in the block between Motilal Nehru Road and A. R. Baruah Road (D29School; metres before the front and to the east)
SC=(-695.0,568.5); SE=(.9655,-.2605); SO=(-.2605,-.9655)
def school(x,z): return W((SC[0]+SE[0]*x+SO[0]*z,SC[1]+SE[1]*x+SO[1]*z))
bnk=[(a,b+7) for a,b in bank if 790<a<1262]
kh=[(772,-775)]+bnk+[(1290,-1040),(1322,-960),(1330,-850),(1300,-720),(1230,-672),(1100,-672),(985,-700),(958,-722),(875,-722),(845,-738),(800,-762)]
def belle_grid(st=4):
    x0,z0=764,-1100; nx,nz=145,110; X,Z=np.meshgrid(x0+np.arange(nx)*st,z0+np.arange(nz)*st); Q=[(p[0],p[2],p[1]) for r in BR for p in r["p"]]
    def far(L):
        D=np.full(X.shape,1e9)
        for a,b in zip(L,L[1:]):
            dx,dy=b[0]-a[0],b[1]-a[1]; l=dx*dx+dy*dy or 1e-9; u=np.clip(((X-a[0])*dx+(Z-a[1])*dy)/l,0,1); D=np.minimum(D,np.hypot(X-a[0]-u*dx,Z-a[1]-u*dy))
        return D
    def within(L):
        m=np.zeros(X.shape,bool)
        for a,b in zip(L,L[1:]+L[:1]):
            if a[1]==b[1]: continue
            m^=((a[1]>Z)!=(b[1]>Z))&(X<(b[0]-a[0])*(Z-a[1])/(b[1]-a[1])+a[0])
        return m
    W1=np.zeros(X.shape); W2=np.zeros(X.shape)
    for a,b,y in Q: w=1/((X-a)**2+(Z-b)**2+30)**2; W1+=w; W2+=w*y
    D=np.full(X.shape,1e9); Y=np.zeros(X.shape); M=np.zeros(X.shape,bool); S=np.zeros(X.shape); HW=np.zeros(X.shape)
    for r in BR:
        for a,b in zip(r["p"],r["p"][1:]):
            dx,dy=b[0]-a[0],b[2]-a[2]; l=dx*dx+dy*dy or 1e-9; u=np.clip(((X-a[0])*dx+(Z-a[2])*dy)/l,0,1); d=np.hypot(X-a[0]-u*dx,Z-a[2]-u*dy); m=d<D; D[m]=d[m]; Y[m]=(a[1]+(b[1]-a[1])*u)[m]; M[m]=r is top_; S[m]=(-(X-a[0])*dy+(Z-a[2])*dx)[m]; HW[m]=np.interp(a[0],*WALLH,left=0,right=0) if r is top_ and a[2]<-840 else 0
    lp=[(p[0],p[2]) for p in top_["p"] if p[0]>=916 or p[2]<-830]; bk=[(p[0],p[2]) for p in back["p"]]; loop=lp+bk; L=within(loop); inn=within(kh); e=far(kh+kh[:1]); t=e/(e+D+1e-6); t=.5*t+.5*t*t*(3-2*t)
    s=np.clip((D-6)/42,0,1); s=s*s*(3-2*s); up=np.minimum(17,np.maximum(15*s,np.where((HW>.3)&(S>0),HW+(D-5)*.35,0)))
    H=np.where(L,W2/W1+up,W2/W1*t)*inn; H+=(np.sin(X*.071+Z*.031)+np.sin(Z*.063-X*.037))*1.3*np.clip((D-16)/14,0,1)*np.clip(e/20,0,1)*inn
    for _ in range(2):
        P=np.pad(H,1,mode="edge"); H=(P[1:-1,1:-1]*2+P[:-2,1:-1]+P[2:,1:-1]+P[1:-1,:-2]+P[1:-1,2:])/6
    w=np.clip((D-6)/9,0,1); w=w*w*(3-2*w); H=np.where(D<15,(Y-.22)*(1-w)+H*w,H)
    dip=(HW>.3)&(S>0)&(D<13.5)&M; H[dip]=Y[dip]-.5
    H[(~inn)&(D>9)]=0
    print("Kharghuli Hill: highest %.0f m, %d x %d"%(H.max(),nx,nz))
    rows=[]; T=top_["p"]
    for i,p in enumerate(T):
        a,b=T[max(i-1,0)],T[min(i+1,len(T)-1)]; l=math.dist((a[0],a[2]),(b[0],b[2])); n=(-(b[2]-a[2])/l,(b[0]-a[0])/l); rows.append([p[0],p[1],p[2],round(n[0],4),round(n[1],4),round(float(np.interp(p[0],*WALLH,left=0,right=0)) if p[2]<-840 else 0,2)])
    return {"x0":x0,"z0":z0,"step":st,"nx":nx,"nz":nz,"h":[int(round(max(v,-.3)*100)) for v in H.ravel()],"rows":rows,"poly":[[round(a,1),round(b,1)] for a,b in kh]}
belle=belle_grid()
area("hill",HP); area("hill",kh)
area("school",[school(x,z) for x,z in((-37,16.5),(99,16.5),(99,-87),(-37,-87))])
RAIL=json.load(open(SRC+"/rail.json",encoding="utf-8"))["elements"]      # the railway, three tracks
rails=[]
for e in MORE:
    if e["type"]=="way" and e.get("tags",{}).get("railway")=="rail":
        c_=[]
        for q in along([real(q) for q in e["geometry"]],10)+[None]:
            if q and inside(q,6): c_.append(W(q))
            else:
                if len(c_)>4: rails.append(even(c_,10))
                c_=[]
rails.sort(key=lambda g:-length(g)); rails=[g for i,g in enumerate(rails) if length(g)>50]
first=min((g for g in rails if g[0][0]<W((2060,0))[0]<g[-1][0] or g[-1][0]<W((2060,0))[0]<g[0][0]),key=lambda g:-min(g,key=lambda q:abs(q[0]-W((2060,0))[0]))[1]); rails.remove(first); rails.insert(0,first)
print("rails",["%.0f m"%length(g) for g in rails])
crossing=[]
for r in roads:
    if r["deck"] or min(p[2] for p in r["p"])>1300 or max(p[2] for p in r["p"])<770: continue
    for a,b in zip(r["p"],r["p"][1:]):
        if max(a[2],b[2])<770 or min(a[2],b[2])>1300: continue
        for n,g in enumerate(rails):
            for c,d in zip(g,g[1:]):
                den=(b[0]-a[0])*(d[1]-c[1])-(b[2]-a[2])*(d[0]-c[0])
                if abs(den)<1e-6: continue
                t=((c[0]-a[0])*(d[1]-c[1])-(c[1]-a[2])*(d[0]-c[0]))/den; u=((c[0]-a[0])*(b[2]-a[2])-(c[1]-a[2])*(b[0]-a[0]))/den
                if 0<=t<=1 and 0<=u<=1: crossing.append([round(c[0]+(d[0]-c[0])*u,2),round(c[1]+(d[1]-c[1])*u,2),r["w"],round(math.atan2(b[0]-a[0],b[2]-a[2]),3)]); print("the railway crosses",r["name"] or r["k"],crossing[-1])
# --- a picture of what is taken (half a metre)
X0,Z0,X1,Z1=-1504,-1104,3640,4840; K=2; TK=np.zeros(((Z1-Z0)*K,(X1-X0)*K),np.uint8)
def stamp_line(M,g,h,v,k=K,op=None):
    H,Wd=M.shape
    for (ax,ay),(bx,by) in zip(g,g[1:]):
        ax,ay,bx,by=(ax-X0)*k,(ay-Z0)*k,(bx-X0)*k,(by-Z0)*k; r=h*k
        x0=max(int(min(ax,bx)-r)-1,0);x1=min(int(max(ax,bx)+r)+2,Wd);y0=max(int(min(ay,by)-r)-1,0);y1=min(int(max(ay,by)+r)+2,H)
        if x0>=x1 or y0>=y1: continue
        Y,X=np.mgrid[y0:y1,x0:x1]; X=X+.5;Y=Y+.5; dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy or 1e-9; t=np.clip(((X-ax)*dx+(Y-ay)*dy)/L,0,1); D=np.sqrt((X-ax-t*dx)**2+(Y-ay-t*dy)**2)
        if op: M[y0:y1,x0:x1]=op(M[y0:y1,x0:x1],D/k)
        else: M[y0:y1,x0:x1][D<=r]=v
def fill(M,g,v,k=K):
    g=[((x-X0)*k,(z-Z0)*k) for x,z in g]; H,Wd=M.shape
    for y in range(max(int(min(p[1] for p in g)),0),min(int(max(p[1] for p in g))+1,H)):
        xs=sorted(a[0]+(y+.5-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a,b in zip(g,g[1:]+g[:1]) if (a[1]<=y+.5)!=(b[1]<=y+.5))
        for q in range(0,len(xs)-1,2): M[y,max(int(xs[q]+.5),0):max(int(xs[q+1]+.5),0)]=v
def probe(M,g,k=K):
    T=[((x-X0)*k,(z-Z0)*k) for x,z in g]; got=0
    for y in range(max(int(min(p[1] for p in T)),0),min(int(max(p[1] for p in T))+1,M.shape[0])):
        xs=sorted(a[0]+(y+.5-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a,b in zip(T,T[1:]+T[:1]) if (a[1]<=y+.5)!=(b[1]<=y+.5))
        for q in range(0,len(xs)-1,2):
            if M[y,max(int(xs[q]),0):max(int(xs[q+1])+1,0)].any(): return True
    return False
riv=[(bank[0][0]-400,bank[0][1]+600)]+bank+[(bank[-1][0]+400,bank[-1][1]-260),(2100,-1500),(-2100,-1500)]
stamp_line(TK,bank,11,2); fill(TK,riv,2)
for a in areas:
    if a["k"] not in("wood","campus"): stamp_line(TK,a["p"]+a["p"][:1],3.0,2); fill(TK,a["p"],2)
for g in rails: stamp_line(TK,g,4.5,2)
for a in areas:
    if a["k"]=="tank": stamp_line(TK,a["p"]+a["p"][:1],13,2)
    if a["k"]=="field": stamp_line(TK,a["p"]+a["p"][:1],7,2)
stamp_line(TK,[W(q) for q in PG+PG[:1]],3,2)
for r in roads: stamp_line(TK,[(p[0],p[2]) for p in r["p"]],r["w"]/2+(1.0 if r["deck"] else 2.1 if r["w"]>7 else 1.2),1)
QG=np.array([(a[0],a[2],b[0],b[2],r["w"]/2) for r in roads if not r["deck"] and r["w"]>6.5 for a,b in zip(r["p"],r["p"][1:])])
def pull(poly,gap):
    g=poly[:-1] if poly[0]==poly[-1] else poly; g=even(g+[g[0]],4)[:-1]; c=(sum(q[0] for q in g)/len(g),sum(q[1] for q in g)/len(g)); o=[]
    for q in g:
        q=tuple(q)
        for _ in range(9):
            dx,dy=QG[:,2]-QG[:,0],QG[:,3]-QG[:,1]; t=np.clip(((q[0]-QG[:,0])*dx+(q[1]-QG[:,1])*dy)/(dx*dx+dy*dy+1e-9),0,1); ex,ey=q[0]-QG[:,0]-t*dx,q[1]-QG[:,1]-t*dy; d=np.hypot(ex,ey)-QG[:,4]-gap; i=int(d.argmin())
            if d[i]>-.05: break
            v=(ex[i],ey[i]); l=math.hypot(*v) or 1; u=(c[0]-q[0]+ex[i],c[1]-q[1]+ey[i])
            if v[0]*u[0]+v[1]*u[1]<0 or l<.3: k=math.hypot(*u) or 1; q=(q[0]+u[0]/k*2.5,q[1]+u[1]/k*2.5)
            else: q=(q[0]+v[0]/l*(-d[i]+.05),q[1]+v[1]/l*(-d[i]+.05))
        if not o or math.dist(o[-1],q)>1.2: o.append(q)
    o=thin(o+[o[0]],.35); return [[round(a,2),round(b,2)] for a,b in o]
for a in areas:
    if a["k"] in("latasil","field","stadium"): a["p"]=pull(a["p"],2.75)
lap('houses: the real outlines')
# --- houses: the real outlines, then guessed ones along the streets
FAR=[[2150,-260,950,470,112],[4150,2650,820,520,140],[1750,4350,900,560,150],[150,4600,760,560,130],[-4675,2670,1100,900,185],[4600,700,700,420,60]]      # hills round the city that nobody can enter: middle, half axes, height (Nabagraha, the zoo's hills, Narakasur, Fatasil, Nilachal)
rnd=random.Random(29); houses=[]; KN=(110,84,20)
# the plots of D29Commerce (Rajgarh Road, its link to Commerce Point): `s` metres along the road, the side (1 = to the right of its way), width, depth, metres from its rim
lots=[]
def lot(n,ids,s_,side,w,d,off):
    g=[]
    for i in ids: g+=way_(i)
    g=[W(q) for q in along(g,1)]; acc=0; k=0
    while k<len(g)-2 and acc<s_: acc+=math.dist(g[k],g[k+1]); k+=1
    a,b=g[max(k-6,0)],g[min(k+6,len(g)-1)]; l=math.dist(a,b); t=((b[0]-a[0])/l,(b[1]-a[1])/l); m=(-t[1]*side,t[0]*side); c0=g[k]; rw=min((dist(c0,[(p[0],p[2]) for p in r["p"]])[0],r["w"]) for r in roads if not r["deck"])[1]/2
    for more in [x*.4 for x in range(30)]:
        o=(c0[0]+m[0]*(rw+off+more),c0[1]+m[1]*(rw+off+more)); q=[(o[0]+t[0]*a_+m[0]*b_,o[1]+t[1]*a_+m[1]*b_) for a_,b_ in((-w/2,0),(w/2,0),(w/2,d),(-w/2,d))]
        if not probe(TK,q): break
    else: print("NO PLACE for lot",n); return
    fill(TK,q,2); stamp_line(TK,q+q[:1],.4,2)
    lots.append({"n":n,"c":[round(o[0]+m[0]*d/2,2),round(o[1]+m[1]*d/2,2)],"out":[round(-m[0],4),round(-m[1],4)],"w":w,"d":d}); print("lot",n,lots[-1]["c"],"%.1f m further"%more)
LINK=[262982735]; RAJ=[588785833]; COL_=[543646780]
RJ2=[1135617343]
lot("music",RAJ,32,-1,24,14,3.4); lot("bungalow",RAJ,5,-1,16,11,3.0)
lot("corner",LINK,28,-1,18,14,2.6); lot("garden",LINK,55,-1,28,20,1.6); lot("phones",LINK,111,-1,19,16,3.2)
lot("stairs",LINK,34,1,22,14,3.0); lot("white",LINK,58,1,22,14,3.0); lot("bakery",LINK,82,1,20,14,3.0); lot("green",LINK,107,1,22,14,3.0)
lot("tiles",RAJ,75,-1,16,14,3.4); lot("grey",RAJ,98,-1,24,16,3.4); lot("hedge",RAJ,172,-1,50,14,2.0); lot("stand",RAJ,253,-1,42,12,.6)
lot("net",RJ2,214,-1,26,14,3.0); lot("brown",RJ2,240,-1,20,14,3.0); lot("wall",RJ2,120,-1,40,18,2.4); lot("cafe",RJ2,48,-1,22,14,2.4); lot("shutters",RJ2,20,-1,26,9,2.4)
lot("college",COL_,20,-1,92,16,7.0)
order=sorted([r for r in roads if not r["deck"]],key=lambda r:-r["w"])
sites=lots+[{"n":"school","c":[round(v,2) for v in school(0,0)],"out":list(SO),"w":2,"d":2}]
def site(n,target,w,d,off=2.7,least=0,far=150):          # the free plot beside a road nearest to `target`
    best=None
    for r in order:
        if r["w"]<least: continue
        g=along([(p[0],p[2]) for p in r["p"]],4)
        for a,b in zip(g,g[1:]):
            if math.dist(a,target)>far: continue
            l=math.dist(a,b) or 1; t=((b[0]-a[0])/l,(b[1]-a[1])/l)
            for side in(1,-1):
                m=(-t[1]*side,t[0]*side); o=(a[0]+m[0]*(r["w"]/2+off),a[1]+m[1]*(r["w"]/2+off))
                q=[(o[0]-t[0]*w/2,o[1]-t[1]*w/2),(o[0]+t[0]*w/2,o[1]+t[1]*w/2),(o[0]+t[0]*w/2+m[0]*d,o[1]+t[1]*w/2+m[1]*d),(o[0]-t[0]*w/2+m[0]*d,o[1]-t[1]*w/2+m[1]*d)]
                c=(o[0]+m[0]*d/2,o[1]+m[1]*d/2); k=math.dist(c,target)
                if (best is None or k<best[0]) and not probe(TK,q): best=(k,q,c,m)
    if best is None: print("NO PLACE for",n); return
    _,q,c,m=best; fill(TK,q,2); stamp_line(TK,q+q[:1],.6,2)
    sites.append({"n":n,"c":[round(c[0],2),round(c[1],2)],"out":[round(-m[0],4),round(-m[1],4)],"w":w,"d":d}); print("site",n,sites[-1]["c"],"%.0f m off"%best[0])
KNP=[W(q) for q in((2547,2811),(2524,2949),(2629,2981),(2644,2947),(2667,2954),(2682,2912),(2788,2906),(2777,2864),(2717,2853))]; fill(TK,KNP,2); stamp_line(TK,KNP+KNP[:1],1,2)      # Shraddhanjali Kanan: its real grounds
# (Draft 29.7) beside the planetarium: the tall court house, the white temple; south of the field the police station; on Zoo Road before Ganeshguri the mall with the cafe
site("court2",(-99,-88),34,20,far=90); site("temple2",(-68,-52),17,15,off=3.0,far=60); site("police",(-39,66),26,14,far=60); site("shops5",(50,36),20,7,off=2.8,far=60); site("times",W((2927,3427)),46,46,off=3.4,least=20,far=260)
def piece(p): return inside((p[0]+4,p[1]+1)) or "way"
def house(g,real_,floors,kind,front=0,**more):
    houses.append({"p":[[round(q[0],2),round(q[1],2)] for q in g],"f":floors,"k":kind,"real":real_,"d":piece(g[0]),"front":front}); houses[-1].update(more)
QS=np.array([(a[0],a[2],b[0],b[2]) for r in roads if not r["deck"] for a,b in zip(r["p"],r["p"][1:])])
skip=0
for e in B:
    g=[real(q) for q in e["geometry"]][:-1]
    if len(g)<3 or not all(inside(q) for q in g): continue
    w=[W(q) for q in g]; ar=abs(sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(w,w[1:]+w[:1])))/2
    if ar<14: continue
    if probe(TK,w):          # (the roads of the game are wider: the house stands a little further back)
        c=(sum(q[0] for q in w)/len(w),sum(q[1] for q in w)/len(w)); m=(np.minimum(QS[:,0],QS[:,2])<c[0]+80)&(np.maximum(QS[:,0],QS[:,2])>c[0]-80)&(np.minimum(QS[:,1],QS[:,3])<c[1]+80)&(np.maximum(QS[:,1],QS[:,3])>c[1]-80); q=QS[m]
        if len(q):
            dx,dy=q[:,2]-q[:,0],q[:,3]-q[:,1]; t=np.clip(((c[0]-q[:,0])*dx+(c[1]-q[:,1])*dy)/(dx*dx+dy*dy+1e-9),0,1); ex,ey=c[0]-q[:,0]-t*dx,c[1]-q[:,1]-t*dy; i=int(np.hypot(ex,ey).argmin()); l=math.hypot(ex[i],ey[i]) or 1
            for k_ in range(1,10):
                v=[(x+ex[i]/l*k_,y+ey[i]/l*k_) for x,y in w]
                if not probe(TK,v): w=v; break
    if any(a["k"] in("mall","court","planetarium","church") and dist(w[0],a["p"]+a["p"][:1])[0]<4 for a in areas) or probe(TK,w): skip+=1; continue
    lv=e["tags"].get("building:levels"); d=piece(w[0])
    house(w,True,int(lv) if lv and lv.isdigit() else (rnd.choice([1,2,2,3,3,4]) if ar<260 else rnd.choice([3,4,4,5,6]) if ar<900 else rnd.choice([3,4,4])),"college" if e["tags"].get("building") in("university","dormitory") else "assam" if d=="uzan" and ar<150 and w[0][0]>-200 and rnd.random()<.35 else "flat")
for h in houses: stamp_line(TK,h["p"]+h["p"][:1],1.0,3); fill(TK,h["p"],3)
site("robotics",(40,70),20,18,least=6.5); site("bazaar",W((328,-165)),26,20); site("temple",(55,30),18,20); site("mosque",(-40,330),22,20); site("market",W((3199,4201)),26,20,far=230); site("shrine",W((3234,4341)),10,9)
bk=min(bank,key=lambda q:abs(q[0]+62)); i=bank.index(bk); t=(bank[i+1][0]-bank[i-1][0],bank[i+1][1]-bank[i-1][1]); l=math.hypot(*t); t=(t[0]/l,t[1]/l); m=(-t[1],t[0]); m=m if m[1]>0 else (-m[0],-m[1])
q=[(bk[0]+t[0]*a+m[0]*b,bk[1]+t[1]*a+m[1]*b) for a,b in((-26,-2),(26,-2),(26,30),(-26,30))]; fill(TK,q,2)
sites.append({"n":"ghat","c":[round(bk[0],2),round(bk[1],2)],"out":[round(-m[0],4),round(-m[1],4)],"w":52,"d":30})
zg=max(([(p[0],p[2]) for p in r["p"]] for r in roads if r["k"]=="under" and r["name"]=="Zoo Road"),key=length); zg=even(zg,6); zg=zg if zg[0][1]<zg[-1][1] else zg[::-1]; a=min(range(len(zg)),key=lambda i:abs(zg[i][1]-2900)); b=min(range(len(zg)),key=lambda i:abs(zg[i][1]-3260)); zoo=[]
for p,q,s_ in zip(zg[a-1:],zg[a:b],zg[a+1:]):
    d=(s_[0]-p[0],s_[1]-p[1]); l=math.hypot(*d); n=(-d[1]/l,d[0]/l); n=n if n[0]>0 else (-n[0],-n[1]); zoo.append((q[0]+n[0]*19.7,q[1]+n[1]*19.7,n))
stamp_line(TK,[(x+n[0]*14,z+n[1]*14) for x,z,n in zoo],14.5,2)
sites.append({"n":"kanan","c":[round(v,2) for v in W((2632,2892))],"out":[.9707,.2402],"w":104,"d":84})
sites.append({"n":"zoo","line":[[round(x,2),round(z,2)] for x,z,_ in zoo],"out":[round(-zoo[len(zoo)//2][2][0],3),round(-zoo[len(zoo)//2][2][1],3)]})
for a in areas:
    if a["k"] in("wood","campus"):
        M_=np.zeros_like(TK); fill(M_,a["p"],1); TK[(M_>0)&(TK==0)]=2
for a in areas:       # room before the mall
    if a["k"] in("mall","court","planetarium"): stamp_line(TK,a["p"]+a["p"][:1],{"mall":17,"court":30,"planetarium":9}[a["k"]],2)
GSL=even(wr["gs"],20); LAT=(-36.0,-3.0)
def tall(a,big,w,d):          # storeys and kind as one sees them there (Draft 30)
    o=rnd.random(); lat=math.dist(a,LAT)
    if d=="uzan" and a[0]>-200:                                   # Uzan Bazar, Latasil, Jorpukhuri: low, old, green
        if lat<190: return (rnd.choice([2,2,3,3,4]),"flat") if o<.68 else (1,"assam")
        if big: return rnd.choice([2,3,3,4,4,5,6]),"shop" if o<.72 else "flat"
        return (1,"assam") if o<.22 else (rnd.choice([2,2,3,3,4,5]),"flat")
    if d=="uzan" or a[0]<-200 and a[1]<900:                       # Panbazar, Fancy Bazar side: old houses of shops, wall to wall
        if big: return rnd.choice([3,4,4,5,5,6,7]),"shop"
        return (1,"assam") if o<.05 else (rnd.choice([2,3,3,4,4,5]),"shop" if o<.55 else "flat")
    if min(math.dist(a,q) for q in GSL)<44 or d=="ganesh" and w>13:       # G.S. Road: high houses of glass and shops
        return rnd.choice([5,6,7,8,8,9,10,12]),"glass" if o<.42 else "shop"
    if big: return rnd.choice([3,4,4,5,5,6,7,8]),"glass" if o<.12 else "shop"
    return (1,"assam") if o<.09 else (rnd.choice([2,2,3,3,4,4,5,6]),"shop" if o<.2 else "flats" if o<.42 else "flat")
for r in order:
    g=[(p[0],p[2]) for p in r["p"]]; big=r["w"]>10 or r["k"] in("primary","secondary","tertiary"); r["wall"]=[]
    for side in(1,-1):
        L=length(g); s=1.0
        while s<L-4:
            i=0;acc=0
            while i<len(g)-2 and acc+math.dist(g[i],g[i+1])<s: acc+=math.dist(g[i],g[i+1]); i+=1
            a,b=g[i],g[i+1]; l=math.dist(a,b) or 1; t=((b[0]-a[0])/l,(b[1]-a[1])/l); u=s-acc; nrm=(-t[1]*side,t[0]*side)
            d=piece(a); placed=False; f,k=tall(a,big,r["w"],d); lat=math.dist(a,LAT)<190
            yard=k in("assam","flat","flats") and rnd.random()<(.92 if lat else .78 if d=="uzan" and a[0]>-200 else .15 if d=="uzan" else .6)
            for wd,dp in((rnd.uniform(13,23),rnd.uniform(13,20)),(12,12),(8,9)) if big else ((rnd.uniform(10,16),rnd.uniform(10,15)),(8,9)):
                o0=r["w"]/2+(2.75 if big else 2.3 if r["w"]>7 else 1.5); back=(rnd.uniform(3.5,6.5) if big or lat else rnd.uniform(2.6,4.6)) if yard else 0; o=(a[0]+t[0]*u+nrm[0]*o0,a[1]+t[1]*u+nrm[1]*o0)
                at=lambda x,y:(o[0]+t[0]*x+nrm[0]*y,o[1]+t[1]*x+nrm[1]*y); side_=1.3 if yard else 0
                lotq=[at(0,0),at(wd+2*side_,0),at(wd+2*side_,back+dp),at(0,back+dp)]; q=[at(side_,back),at(side_+wd,back),at(side_+wd,back+dp),at(side_,back+dp)]
                if probe(TK,lotq): continue
                if wd<10: f=min(f,5)
                more={}
                if yard: w0,w1=at(0,.12),at(wd+2*side_,.12); more["y"]=[round(v,2) for v in(*w0,*w1)]+[round(rnd.uniform(.2,.8),2),rnd.randrange(8)]
                if side<0: q=[q[1],q[0],q[3],q[2]]
                house(q,False,f,k,**more); stamp_line(TK,lotq+lotq[:1],.35,3); fill(TK,lotq,3); s+=wd+2*side_+(rnd.uniform(.1,.7) if yard else rnd.uniform(.3,1.0) if big else rnd.uniform(.8,2.2)); placed=True; break
            if not placed: s+=2.0
lap('behind the first row')
# --- behind the first row: houses in the second row (only to look at; no signs, no shops) and trees in the yards
backs=0; trees=[]
WOODS=[a["p"] for a in areas if a["k"] in("wood","campus")]
nr=np.zeros(((Z1-Z0)//4+1,(X1-X0)//4+1),np.uint8)
for r in roads: stamp_line(nr,[(p[0],p[2]) for p in r["p"]],62,1,1/4)
def turn_at(c):          # which way the street nearest to it runs
    m=(np.minimum(QS[:,0],QS[:,2])<c[0]+80)&(np.maximum(QS[:,0],QS[:,2])>c[0]-80)&(np.minimum(QS[:,1],QS[:,3])<c[1]+80)&(np.maximum(QS[:,1],QS[:,3])>c[1]-80); q=QS[m]
    if not len(q): return rnd.random()*3
    dx,dy=q[:,2]-q[:,0],q[:,3]-q[:,1]; t=np.clip(((c[0]-q[:,0])*dx+(c[1]-q[:,1])*dy)/(dx*dx+dy*dy+1e-9),0,1); i=int(np.hypot(q[:,0]+t*dx-c[0],q[:,1]+t*dy-c[1]).argmin()); return math.atan2(dy[i],dx[i])+rnd.uniform(-.04,.04)
gz=float(Z0)+8
while gz<Z1-8:
    gx=float(X0)+8
    while gx<X1-8:
        c=(gx+rnd.uniform(-4,4),gz+rnd.uniform(-4,4)); gx+=13.0
        if not nr[int((c[1]-Z0)/4),int((c[0]-X0)/4)] or not inside((c[0]+4,c[1]+1),-8): continue
        if probe(TK,[(c[0]-1.6,c[1]-1.6),(c[0]+1.6,c[1]-1.6),(c[0]+1.6,c[1]+1.6),(c[0]-1.6,c[1]+1.6)]): continue
        green=c[0]>-200 and c[1]<330 or c[1]<330; lat=math.dist(c,LAT)<260
        if rnd.random()<(.34 if lat else .5 if green else .72):
            an=turn_at(c); wd,dp=rnd.uniform(8,13),rnd.uniform(7.5,11); done=False
            for wd,dp in((wd,dp),(7,6)):
                q=[(c[0]+math.cos(an)*x-math.sin(an)*y,c[1]+math.sin(an)*x+math.cos(an)*y) for x,y in((-wd/2,-dp/2),(wd/2,-dp/2),(wd/2,dp/2),(-wd/2,dp/2))]
                if not probe(TK,q):
                    f=1 if rnd.random()<.12 else rnd.choice([2,2,3,3,4,4,5]) if not lat else rnd.choice([2,2,3]); house(q,False,f,"assam" if f==1 else "flat",b=1); stamp_line(TK,q+q[:1],.8,3); fill(TK,q,3); backs+=1; done=True; break
            if done: continue
        if rnd.random()<(.95 if lat or green else .5): trees.append([round(c[0],1),round(c[1],1)]); stamp_line(TK,[c,(c[0]+.1,c[1])],2.2,3)
    gz+=13.0
for a in areas:       # woods and the grounds of schools: trees
    if a["k"] not in("wood","campus"): continue
    xs_=[q[0] for q in a["p"]]; zs_=[q[1] for q in a["p"]]; ar=(max(xs_)-min(xs_))*(max(zs_)-min(zs_))
    for _ in range(int(ar/(70 if a["k"]=="wood" else 190))):
        c=(rnd.uniform(min(xs_),max(xs_)),rnd.uniform(min(zs_),max(zs_))); ix,iz=int((c[0]-X0)*K),int((c[1]-Z0)*K)
        if in_poly(c,a["p"]) and 0<ix<TK.shape[1]-2 and 0<iz<TK.shape[0]-2 and TK[iz,ix]!=1 and TK[iz,ix]!=3: trees.append([round(c[0],1),round(c[1],1)]); stamp_line(TK,[c,(c[0]+.1,c[1])],2.0,3)
print("second row",backs,"trees",len(trees),"with a wall",sum("y" in h for h in houses))
for r in roads: r.pop("wall",None)
# --- round it: houses and trees that thin out, only to look at
def y_bank(x):
    b=[q for q in bank]; i=next((i for i,q in enumerate(b) if q[0]>=x),len(b)-1); return b[i][1]
sk=0; far_t=[]; gz=Z0-300.0
hills_=lambda c: any(((c[0]-h[0])/h[2])**2+((c[1]-h[1])/h[3])**2<1.05 for h in FAR)
while gz<Z1+300:
    gx=X0-300.0
    while gx<X1+300:
        c=(gx+rnd.uniform(-6,6),gz+rnd.uniform(-6,6)); gx+=19.0; q=(c[0]+4,c[1]+1)
        if in_poly(q,PG): continue
        d=rim_(q)
        if d<9 or d>300 or c[1]<y_bank(c[0])+24 or in_poly(c,HP) or in_poly(c,kh) or math.dist(c,kh[0])<420 and c[1]<-560: continue
        o=rnd.random(); up=hills_(c)
        if not up and o<(.8 if d<60 else .42 if d<150 else .2):
            an=turn_at(c) if d<70 else rnd.random()*3; wd,dp=rnd.uniform(8,14),rnd.uniform(8,12)
            house([(c[0]+math.cos(an)*x-math.sin(an)*y,c[1]+math.sin(an)*x+math.cos(an)*y) for x,y in((-wd/2,-dp/2),(wd/2,-dp/2),(wd/2,dp/2),(-wd/2,dp/2))],False,rnd.choice([1,2,3,3,4,4,5,6]),"flat",b=1); sk+=1
        elif o<(1 if up else .9 if d<150 else .7): far_t.append([round(c[0],1),round(c[1],1)])
    gz+=19.0
print("round it",sk,"houses",len(far_t),"trees")
# --- Draft 30: the restaurant SUNFLOWER in Panbazar, at its real place on the south side of Hem Baruah Road, larger than the real one. Placed
# last, so that nothing else in the town moves: the guessed houses there get narrower or go.
def sunflower():
    a,b=(-748.8,366.3),(-846.4,406.9); l=math.dist(a,b); t=((b[0]-a[0])/l,(b[1]-a[1])/l); m=(-t[1],t[0]); m=m if m[1]>0 else (-m[0],-m[1])
    u=75.0; w,d=20,34; q=lambda x,y:(a[0]+t[0]*(u+x)+m[0]*(9.3+y),a[1]+t[1]*(u+x)+m[1]*(9.3+y)); c=q(0,d/2); rect=[q(-w/2-.4,-.5),q(w/2+.4,-.5),q(w/2+.4,d+.5),q(-w/2-.4,d+.5)]
    def cuts(p,r):      # do two outlines that bulge nowhere overlap?
        for g in(p,r):
            for e,f in zip(g,g[1:]+g[:1]):
                n=(e[1]-f[1],f[0]-e[0]); P=[n[0]*x+n[1]*y for x,y in p]; R_=[n[0]*x+n[1]*y for x,y in r]
                if max(P)<=min(R_) or max(R_)<=min(P): return False
        return True
    gone=0; thin=0
    for h in houses[:]:
        if math.dist(h["p"][0],c)>70 or not cuts(h["p"],rect): continue
        best=None
        if len(h["p"])==4 and not h["real"]:
            p=h["p"]; mix=lambda i,j,k:[round(p[i][0]+(p[j][0]-p[i][0])*k,2),round(p[i][1]+(p[j][1]-p[i][1])*k,2)]
            for k in(.85,.7,.55,.42):
                for v in([p[0],mix(0,1,k),mix(3,2,k),p[3]],[mix(1,0,k),p[1],p[2],mix(2,3,k)],[p[0],p[1],mix(1,2,k),mix(0,3,k)],[mix(3,0,k),mix(2,1,k),p[2],p[3]]):
                    if best is None and not cuts(v,rect) and min(math.dist(v[0],v[1]),math.dist(v[1],v[2]))>5.5: best=v
        if best: h["p"]=best; h.pop("y",None); thin+=1
        else: houses.remove(h); gone+=1
    trees[:]=[x for x in trees if not in_poly(x,rect)]
    sites.append({"n":"sunflower","c":[round(c[0],2),round(c[1],2)],"out":[round(-m[0],4),round(-m[1],4)],"w":w,"d":d}); print("sunflower",sites[-1],"houses gone",gone,"narrower",thin)
sunflower()
ends=[]              # streets that go on beyond the map: a barricade
for r in roads:
    if r["deck"]: continue
    for a,b in((r["p"][0],r["p"][1]),(r["p"][-1],r["p"][-2])):
        if rim_((a[0]+4,a[2]+1))<6: l=math.dist(a,b) or 1; ends.append([a[0],a[2],round((b[0]-a[0])/l,3),round((b[2]-a[2])/l,3),r["w"]])
lap('where one may go')
# --- where one may go: the pieces and the ways between them
g8=8; AL=np.zeros(((Z1-Z0)//g8,(X1-X0)//g8),np.uint8)
sv=(K,); 
fill(AL,[W(q) for q in PG],1,k=1/g8)
walls=[]
H_,W_=AL.shape
for y in range(H_+1):
    run=None
    for x in range(W_+1):
        e= x<W_ and (AL[y-1,x] if 0<y<=H_ else 0)!=(AL[y,x] if y<H_ else 0)
        if e and run is None: run=x
        if not e and run is not None: walls.append([X0+run*g8,Z0+y*g8,X0+x*g8,Z0+y*g8]); run=None
for x in range(W_+1):
    run=None
    for y in range(H_+1):
        e= y<H_ and (AL[y,x-1] if 0<x<=W_ else 0)!=(AL[y,x] if x<W_ else 0)
        if e and run is None: run=y
        if not e and run is not None: walls.append([X0+x*g8,Z0+run*g8,X0+x*g8,Z0+y*g8]); run=None
lap('the ground picture')
# --- the ground picture, 1 m a point: red = road (0.5 = its rim, 1/12 of a metre each step), green = paving beside it, blue = grass
PW,PH=X1-X0,Z1-Z0; RD=np.zeros((PH,PW),np.float32); PV=np.zeros((PH,PW),np.float32); GR=np.zeros((PH,PW),np.uint8)
for g in rails: stamp_line(PV,g,9,0,1,lambda M,D:np.maximum(M,np.clip(.5+(3.2-D)/12,0,1)))
for r in roads:
    if r["deck"]: continue
    h=r["w"]/2; g=[(p[0],p[2]) for p in r["p"]]
    stamp_line(RD,g,h+6,0,1,lambda M,D:np.maximum(M,np.clip(.5+(h-D)/12,0,1)))
    side=2.6 if r["w"]>6.5 else 1.0; stamp_line(PV,g,h+side+6,0,1,lambda M,D:np.maximum(M,np.clip(.5+(h+side-D)/12,0,1)))
for a in areas:
    if a["k"] in("park","latasil","hill","planetarium","wood","campus","field","stadium"): fill(GR,a["p"],255,1)
    if a["k"] in("latasil","field","stadium"):      # (the field is played on: much bare earth between the grass)
        gz,gx=np.mgrid[0:PH,0:PW]; q=np.array(a["p"]); x0,x1=int(q[:,0].min()-X0),int(q[:,0].max()-X0)+1; z0,z1=int(q[:,1].min()-Z0),int(q[:,1].max()-Z0)+1
        X=gx[z0:z1,x0:x1].astype(float); Z=gz[z0:z1,x0:x1].astype(float); n=np.sin(X*.11+Z*.05)+np.sin(Z*.13-X*.07+1)+.7*np.sin(X*.31+Z*.27)+.5*np.sin(X*.53-Z*.47)
        G_=GR[z0:z1,x0:x1]; GR[z0:z1,x0:x1]=np.where(G_>0,np.clip(135+n*85,0,255),0).astype(np.uint8)
    if a["k"]=="school": fill(PV,a["p"],1,1); fill(PV,[school(x,z) for x,z in((36,-7),(98,-7),(98,-63),(36,-63))],0,1); fill(GR,[school(x,z) for x,z in((37,-8),(97,-8),(97,-62),(37,-62))],255,1)
    if a["k"]=="mall": fill(PV,[(round(x),round(z)) for x,z in a["p"]],1,1); stamp_line(PV,a["p"],21,0,1,lambda M,D:np.maximum(M,np.clip(.5+(15-D)/12,0,1)))
stamp_line(PV,[q for q in bank if -900<q[0]<1210],16,0,1,lambda M,D:np.maximum(M,np.clip(.5+(9-D)/12,0,1)))
def plot(z_,m=0):
    o=z_["out"]; t=(-o[1],o[0]); c=z_["c"]; a,b=z_["w"]/2-m,z_["d"]/2-m; return [(c[0]+t[0]*a*i+o[0]*b*k,c[1]+t[1]*a*i+o[1]*b*k) for i,k in((-1,-1),(1,-1),(1,1),(-1,1))]
LAWN=("kanan","garden","hedge","wall")
STRIP=[W((2676,2901)),W((2783,2884))]; stamp_line(PV,STRIP,14,0,1,lambda M,D:np.maximum(M,np.clip(.5+(3.5-D)/12,0,1)))
for z_ in sites:
    if z_["n"] in LAWN: fill(GR,plot(z_),255,1)
for z_ in sites:
    if "c" in z_ and z_["n"]!="school" and z_["n"] not in LAWN:
        o=z_["out"]; t=(-o[1],o[0]); c=z_["c"]; W2,D2=z_["w"]/2,z_["d"]/2
        if z_["n"]=="ghat": c=(c[0]-o[0]*D2,c[1]-o[1]*D2)
        m_=int(W2+D2+12); x0=max(int(c[0]-X0)-m_,0); z0=max(int(c[1]-Z0)-m_,0); x1=min(x0+2*m_,PW); z1=min(z0+2*m_,PH)
        gz,gx=np.mgrid[z0:z1,x0:x1]; gx=gx+.5+X0-c[0]; gz=gz+.5+Z0-c[1]
        sd=np.minimum(W2-np.abs(gx*t[0]+gz*t[1]),D2-np.abs(gx*o[0]+gz*o[1])); PV[z0:z1,x0:x1]=np.maximum(PV[z0:z1,x0:x1],np.clip(.5+sd/12,0,1))
# (0.5 points a metre, the average of the metres under it: a quarter of the memory)
def small(A):
    A=A.astype(np.float32); h,w=A.shape; y=(np.arange(int(h*.5))+.5)/.5-.5; x=(np.arange(int(w*.5))+.5)/.5-.5; y0=np.clip(y.astype(int),0,h-2); x0=np.clip(x.astype(int),0,w-2); fy=np.clip(y-y0,0,1)[:,None]; fx=np.clip(x-x0,0,1)[None]
    return (A[y0][:,x0]*(1-fy)*(1-fx)+A[y0+1][:,x0]*fy*(1-fx)+A[y0][:,x0+1]*(1-fy)*fx+A[y0+1][:,x0+1]*fy*fx)
IM=np.stack([(RD*255).astype(np.uint8),(PV*255).astype(np.uint8),GR],2)
def png(f,a):
    h,w,_=a.shape; ch=lambda t,b: struct.pack(">I",len(b))+t+b+struct.pack(">I",zlib.crc32(t+b))
    open(f,"wb").write(b"\x89PNG\r\n\x1a\n"+ch(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+ch(b"IDAT",zlib.compress(b"".join(b"\0"+a[y].tobytes() for y in range(h)),9))+ch(b"IEND",b""))
png(OUT+"/gauhati_ground.png",np.stack([small(IM[:,:,k]).astype(np.uint8) for k in range(3)],2))
lap('the map of the game')
# --- the map of the game, 2 m a point (D29Map)
MP=np.zeros((PH,PW,3),np.uint8); MP[:]=(44,48,40)
def tint(mask,c): MP[mask]=c
M=np.zeros((PH,PW),np.uint8)
for a in areas:
    M[:]=0; fill(M,a["p"],1,1); tint(M>0,{"tank":(38,84,108),"pond":(38,84,108),"church":(96,88,78),"park":(48,84,42),"latasil":(62,108,46),"mall":(112,70,120),"court":(104,88,60),"planetarium":(84,84,112),"school":(134,92,72),"hill":(44,74,40),"wood":(44,80,40),"campus":(96,86,62),"field":(62,108,46),"stadium":(62,108,46),"platform":(110,110,104)}[a["k"]])
M[:]=0; fill(M,riv,1,1); tint(M>0,(28,72,98))
M[:]=0
for h in houses: fill(M,h["p"],1,1)
tint(M>0,(86,80,70))
tint(PV>.5,(74,76,68)); tint(RD>.5,(138,138,130))
for z_ in sites:
    if "c" in z_:
        M[:]=0; stamp_line(M,[z_["c"],(z_["c"][0]+.1,z_["c"][1])],min(z_["w"],z_["d"])/2,1,1); tint(M>0,(150,112,60))
M[:]=0
for g in rails: stamp_line(M,g,1.5,1,1)
tint(M>0,(20,20,24)); M[:]=0
for r in roads:
    if r["deck"]: stamp_line(M,[(p[0],p[2]) for p in r["p"]],r["w"]/2+.6,1,1)
tint(M>0,(60,50,30)); M[:]=0
for r in roads:
    if r["deck"]: stamp_line(M,[(p[0],p[2]) for p in r["p"]],r["w"]/2-.6,1,1)
tint(M>0,(206,160,84)); M[:]=0
for r in roads:
    if r["k"]=="hill": stamp_line(M,[(p[0],p[2]) for p in r["p"]],4,1,1)
tint(M>0,(150,150,138))
png(OUT+"/gauhati_map.png",np.stack([small(MP[:,:,k]).astype(np.uint8) for k in range(3)],2))
names=[("RAJGARH ROAD",(2105,1500)),("NEHRU PARK",(-515,195)),("BELLE VIEW POINT",(1040,-935)),("M.G. ROAD",(520,-600)),("PANBAZAR",(-560,330)),("COMMERCE",(2316,1158)),("DON BOKS SCHOOL",(-655,600)),("UZAN BAZAR",(-20,-200)),("FISH MARKET",(328,-160)),("JORPUKHURI",(240,152)),("G.N.B. ROAD",(250,585)),("LATASIL",(14,2)),("STAR OBSERVATORY",(-24,-128)),("DIGHALIPUKHURI",(-116,288)),("HIGH COURT",(-175,38)),("CHANDMARI",(2313,775)),("ZOO ROAD",(2440,1741)),("GANESHGURI",(3215,4230)),("SHEHER CENTRE",(2992,3906)),("G.S. ROAD",(1420,2560)),("NEHRU STADIUM",(560,1115)),("ULUBARI",(480,1690)),("PALTAN BAZAR",(-60,1270)),("RAILWAY STATION",(-250,905)),("BHANGAGARH",(1690,2880)),("CHRISTIAN BASTI",(2560,3790)),("SILPUKHURI",(1132,667)),("ISLAMPUR",(780,900)),("SARANIA",(1130,1330)),("SUKRESHWAR GHAT",(-1160,330)),("JUDGES FIELD",(-343,141)),("COTTON COLLEGE",(-420,440)),("ANIL NAGAR",(2100,2580))]
for a in areas:
    if a["k"]=="mall": a["n"]=""      # (no real name of a business in the game)
plan={"credit":"Map data (c) OpenStreetMap contributors, ODbL 1.0, openstreetmap.org/copyright","area":[X0,Z0,X1-X0,Z1-Z0],"roads":roads,"areas":areas,"trees":trees,"ends":ends,"far_hills":FAR,"bank":[[round(a,2),round(b,2)] for a,b in bank],"houses":houses,"nodes":NN,"edges":NE,"sites":sites,"walls":walls,"hill":hill,"belle":belle,
 "rails":[[[round(a,2),round(b,2)] for a,b in g] for g in rails],"crossing":crossing,
 "names":[["GANDHI MANDAP",HC[0],HC[1]]]+[["SHRADDHANJALI KANAN"]+z_["c"] for z_ in sites if z_["n"]=="kanan"]+[["APONG CAFE"]+z_["c"] for z_ in sites if z_["n"]=="times"]+[["SUNFLOWER"]+z_["c"] for z_ in sites if z_["n"]=="sunflower"]+[[n]+[round(v,1) for v in W(p)] for n,p in names],"slices":{"all":[X0,Z0,X1,Z1]} if True else {n+str(i):[round(W((a,c))[0],1),round(W((a,c))[1],1),round(W((b,d))[0],1),round(W((b,d))[1],1)] for i,(n,(a,b,c,d)) in enumerate(BOX)}}
def join_at_dighalipukhuri(nodes,edges):      # Draft 33: G.N.B. Road beside the first ramp of the long flyover joins the upper road BEHIND the foot of the ramp, not across it (the lines for driving only; the drawn roads stay)
    n=min(range(len(nodes)),key=lambda i:math.dist((nodes[i][0],nodes[i][2]),(-131.29,518.45))); at=[-150.0,0.0,520.6]
    if math.dist((nodes[n][0],nodes[n][2]),(-131.29,518.45))>1: return
    nodes[n]=at
    for e in edges:
        if n not in(e[0],e[1]): continue
        p=e[3] if e[0]==n else e[3][::-1]
        if max(q[1] for q in p)>1: p=[at]+p                                              # (the ramp: a few metres of level road first)
        elif max(q[0] for q in p)>-100: p=[at,[-138.1,0,524.0],[-126,0,531.2],[-118.5,0,534.8]]+[q for q in p if q[0]>-112]      # (from the east, beside the ramp)
        else: p=[at]+[q for q in p if q[0]<-155]
        e[3]=p if e[0]==n else p[::-1]
join_at_dighalipukhuri(plan["nodes"],plan["edges"])
KS=["flat","shop","glass","flats","assam","college"]; cells={}; yards={}
for h in plan["houses"]:
    if h["k"] not in KS: KS.append(h["k"])
    m=(sum(q[0] for q in h["p"])/len(h["p"]),sum(q[1] for q in h["p"])/len(h["p"])); k="%d_%d"%(m[0]//64,m[1]//64)
    cells.setdefault(k,[]).append([h["f"],KS.index(h["k"]),(1 if h["real"] else 0)+(2 if h.get("b") else 0)]+[v for q in h["p"] for v in q])
    if "y" in h: y=h["y"]; yards.setdefault("%d_%d"%((y[0]+y[2])/2//64,(y[1]+y[3])/2//64),[]).append(y)
plan["houses"]=cells; plan["kinds"]=KS; plan["yards"]=yards; plan["far_trees"]=far_t; del plan["slices"]
json.dump(plan,open(OUT+"/gauhati_plan.json","w"),separators=(",",":"))
print("roads",len(roads),"decks",sum(r["deck"] for r in roads),"km %.1f"%(sum(length([(p[0],p[2]) for p in r["p"]]) for r in roads)/1000),"houses real",sum(h["real"] for h in houses),"guessed",sum(not h["real"] for h in houses),"left out",skip,"walls",len(walls),"areas",[(a["k"],a["n"]) for a in areas])
# --- the two maps for the designer
if len(sys.argv)>3:
    sys.path.insert(0,SRC); import importlib.util as iu; sp=iu.spec_from_file_location("draw",SRC+"/draw.py"); m=iu.module_from_spec(sp); sp.loader.exec_module(m)
    p=m.Pic(X0,Z0,X1,Z1,.4); p.poly(riv,(120,165,205)); C={"field":(140,200,110),"stadium":(140,200,110),"wood":(120,170,110),"campus":(225,215,180),"platform":(150,150,160),"tank":(120,165,205),"pond":(120,165,205),"church":(200,170,190),"park":(165,205,140),"latasil":(140,200,110),"mall":(190,120,190),"court":(210,190,150),"planetarium":(190,190,220),"school":(230,130,90),"hill":(150,190,130)}
    for a in areas: p.poly(a["p"],C[a["k"]])
    for h in houses: p.poly(h["p"],(205,150,100) if h["real"] else (222,210,196))
    for d in(False,True):
        for r in roads:
            if r["deck"]==d: p.line([(q[0],q[2]) for q in r["p"]],r["w"],(200,60,40) if d else (95,95,100))
    p.save(SRC+"/game.png")
    p=m.Pic(-1600,-600,3700,4900,.36); m.all_(p)
    for _,(a,b,c,d) in BOX: p.line([(a,c),(b,c),(b,d),(a,d),(a,c)],14,(20,20,20))
    for g in R.values(): p.line(g,20,(20,20,20)); p.line(g,10,(255,240,0))
    p.save(SRC+"/real.png")
