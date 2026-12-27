import json,math,sys,zlib,struct
import numpy as np
P="C:/game DeV/LAST RIDE/gauhati_map/"
d=json.load(open(P+"main.json",encoding="utf-8"))["elements"]; B=json.load(open(P+"buildings.json",encoding="utf-8"))["elements"]
LA,LO=26.1905,91.7523; KX=111320*math.cos(math.radians(LA)); KZ=110790
def xy(p): return ((p["lon"]-LO)*KX, -(p["lat"]-LA)*KZ)
class Pic:
    def __init__(s,x0,z0,x1,z1,k): s.x0,s.z0,s.k=x0,z0,k; s.a=np.full((int((z1-z0)*k),int((x1-x0)*k),3),232,np.uint8)
    def line(s,g,w,c):
        g=[((x-s.x0)*s.k,(z-s.z0)*s.k) for x,z in g]; h=max(w*s.k/2,.6); H,W,_=s.a.shape
        for (ax,ay),(bx,by) in zip(g,g[1:]):
            x0=max(int(min(ax,bx)-h)-1,0);x1=min(int(max(ax,bx)+h)+2,W);y0=max(int(min(ay,by)-h)-1,0);y1=min(int(max(ay,by)+h)+2,H)
            if x0>=x1 or y0>=y1: continue
            Y,X=np.mgrid[y0:y1,x0:x1]; dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy or 1e-9
            t=np.clip(((X-ax)*dx+(Y-ay)*dy)/L,0,1); s.a[y0:y1,x0:x1][(X-ax-t*dx)**2+(Y-ay-t*dy)**2<=h*h]=c
    def poly(s,g,c):
        g=[((x-s.x0)*s.k,(z-s.z0)*s.k) for x,z in g]; H,W,_=s.a.shape
        y0=max(int(min(p[1] for p in g)),0);y1=min(int(max(p[1] for p in g))+1,H)
        for y in range(y0,y1):
            xs=sorted(a[0]+(y+.5-a[1])*(b[0]-a[0])/(b[1]-a[1]) for a,b in zip(g,g[1:]+g[:1]) if (a[1]<=y+.5)!=(b[1]<=y+.5))
            for q in range(0,len(xs)-1,2): s.a[y,max(int(xs[q]),0):max(int(xs[q+1]),0)]=c
    def save(s,f):
        h,w,_=s.a.shape; raw=b"".join(b"\0"+s.a[y].tobytes() for y in range(h)); ch=lambda t,b: struct.pack(">I",len(b))+t+b+struct.pack(">I",zlib.crc32(t+b))
        open(f,"wb").write(b"\x89PNG\r\n\x1a\n"+ch(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+ch(b"IDAT",zlib.compress(raw,6))+ch(b"IEND",b""))
WI={"primary":11,"secondary":9,"tertiary":8,"primary_link":6,"secondary_link":6}
def all_(p):
    for e in d:
        t=e.get("tags",{})
        if e["type"]=="relation" and t.get("natural")=="water":
            for m in e["members"]:
                if m.get("geometry"): p.line([xy(q) for q in m["geometry"]],3,(60,110,170))
        if e["type"]!="way": continue
        g=[xy(q) for q in e["geometry"]]
        if t.get("natural")=="water": p.poly(g,(120,165,205))
        elif "leisure" in t: p.poly(g,(165,205,140))
    for e in B: p.poly([xy(q) for q in e["geometry"]],(205,170,130))
    for e in d:
        t=e.get("tags",{}); h=t.get("highway")
        if e["type"]=="way" and h: p.line([xy(q) for q in e["geometry"]],WI.get(h,4),(200,60,40) if "bridge" in t else {"primary":(230,140,40),"secondary":(230,190,60),"tertiary":(110,110,200)}.get(h,(130,130,130)))
    for e in d:
        t=e.get("tags",{})
        if e["type"]=="way" and ("mall" in t.get("name","").lower() or "Court" in t.get("name","") or "planet" in t.get("name","").lower()): p.poly([xy(q) for q in e["geometry"]],(190,120,190))
if __name__=="__main__":
    for n,r in {"city":(-1600,-600,3700,4900,.36),"A":(-420,-520,260,520,1.4),"BC":(2300,1450,3500,4650,.55)}.items():
        p=Pic(*r); all_(p); p.save(P+n+".png"); print(n,p.a.shape)
