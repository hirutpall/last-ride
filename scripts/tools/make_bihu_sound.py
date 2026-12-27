# Draft 29: the music of the Bihu ground, computed here: a drum (dhol) and a reed horn (pepa). Own rhythm and own little tune, no
# recording used. Run: python -I scripts/tools/make_bihu_sound.py audio      One bar = 4 steps of 0.48 s (D29Bihu.BEAT), 8 bars.
import sys, wave
import numpy as np
R=22050; B=.48; N=int(round(32*B*R)); rng=np.random.default_rng(29)
def save(n,x,peak):
    x=x/np.abs(x).max()*peak; w=wave.open(sys.argv[1]+"/"+n+".wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype("<i2").tobytes()); w.close()
def put(x,t,s):          # (what rings over the end begins the loop again)
    i=int(round(t*R)); np.add.at(x,(i+np.arange(len(s)))%N,s)
def low(v):              # the big skin: a pitch that falls
    t=np.arange(int(.42*R))/R; f=78+58*np.exp(-t*26); return v*(np.sin(2*np.pi*np.cumsum(f)/R)*np.exp(-t*8.5)+.25*rng.normal(size=len(t))*np.exp(-t*90))
def high(v,f=330):       # the small skin with the stick
    t=np.arange(int(.16*R))/R; return v*(sum(a*np.sin(2*np.pi*f*k*t+k) for k,a in((1,1),(1.59,.6),(2.14,.45),(2.65,.25)))*np.exp(-t*30)+.8*np.diff(rng.normal(size=len(t)+1))*np.exp(-t*75))
d=np.zeros(N)
P="D.k.D-kkD.k-D.kk"; Q="D-kkD.kkDkkkDkkk"
for bar in range(8):
    for i,c in enumerate(Q if bar%4==3 else P):
        t=(bar*4+i/4)*B+rng.uniform(-.004,.004)
        if c=="D": put(d,t,low(1)); put(d,t,high(.35,300))
        if c=="k": put(d,t,high(.55 if i%4 else .7))
        if c=="-": put(d,t,high(.28,410))
for d_,g in((.031,.22),(.057,.14)): d=d+g*np.roll(d,int(d_*R))
save("bihu_dhol",np.tanh(d*1.1),.8)
h=np.zeros(N); S=[0,2,4,7,9,12]; base=294.
T=[(0,1.5,3),(1.5,.5,4),(2,1,3),(3,1,2),(4,2.5,1),(8,1,2),(9,.5,3),(9.5,.5,4),(10,1.8,5),(12,1,4),(13,1,3),(14,1.7,2),(16,1.5,3),(17.5,.5,4),(18,1,5),(19,1,4),(20,2.6,3),(24,.5,2),(24.5,.5,3),(25,1,2),(26,1,1),(27,.8,2),(28,2.8,0)]
last=base
for t0,l,k in T:
    f1=base*2**(S[k]/12); n=int(l*B*R*.96); t=np.arange(n)/R; f=f1+(last-f1)*np.exp(-t*28); f=f*(1+.011*np.sin(2*np.pi*5.8*t)*np.clip(t*3,0,1)); ph=2*np.pi*np.cumsum(f)/R
    s=sum(a*np.sin(k_*ph+.3*k_) for k_,a in((1,.7),(2,.8),(3,1),(4,.7),(5,.55),(6,.35),(7,.25),(8,.15),(9,.1)) )
    s=s*np.minimum(1,t/.03)*np.minimum(1,(t[-1]-t)/.06)*(1+.06*rng.normal(size=n)); put(h,t0*B,s); last=f1
for d_,g in((.043,.25),(.079,.18),(.131,.1)): h=h+g*np.roll(h,int(d_*R))
save("bihu_pepa",h,.6)
