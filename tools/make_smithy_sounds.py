# The sounds of the forge are not recordings but worked out here: the anvil as a block of steel that rings in several tones,
# steam, the bellows and the grindstone as shaped noise. Writes assets/audio/*.ogg as loud as prepare_sounds.py does.
import numpy as np, os, sys
from scipy.signal import butter, sosfilt
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import prepare_sounds as ps
R=44100; rng=np.random.default_rng(7)
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'bandpass',fs=R,output='sos'),x)
def t(s): return np.arange(int(s*R))/R
def save(n,x):
    x=x/np.abs(x).max()*.9; k=int(.01*R); x[-k:]*=np.linspace(1,0,k)
    ps.wr(n,ps.limit(x*.25/ps.loud(x)),3)
def anvil(seed,s,hot):
    g=np.random.default_rng(seed); x=t(s); out=np.zeros_like(x)
    # partials of a heavy steel block with a horn: inharmonic, each a pair that beats slowly
    f0=1180*g.uniform(.97,1.03)
    for r,a,d in [(1,1,.85),(1.52,.6,.6),(2.27,.9,.7),(2.94,.5,.4),(3.71,.55,.33),(4.86,.35,.22),(6.1,.25,.14),(7.9,.16,.08)]:
        for df in (0,g.uniform(1.5,5)):
            out+=a*.5*np.exp(-x/(d*(.42 if hot else 1)))*np.sin(2*np.pi*(f0*r+df)*x+g.uniform(0,6.28))
    # the body of the blow: a low knock of block and hammer, and a click
    knock=np.exp(-x/.035)*np.sin(2*np.pi*(150+120*np.exp(-x/.01))*x)*(2.2 if hot else 1.0)
    click=bp(g.normal(size=x.size),1800,9000)*np.exp(-x/.006)*(2.0 if hot else 2.6)
    out=out*(.55 if hot else .9)+knock+click
    # small bounce of the hammer
    b=int(.115*R); o2=np.zeros_like(out); o2[b:]=out[:-b]*.16
    return out+o2
for i in range(3): save(f'anvil_{"abc"[i]}',anvil(20+i,.8,True))
save('anvil_cold_a',anvil(31,1.1,False))
x=t(2.3); n=rng.normal(size=x.size)
env=np.minimum(x/.03,1)*(.25+.75*np.exp(-x/.5))*np.clip((2.3-x)/.5,0,1)
bub=np.zeros_like(x)
for k in range(70):
    a=rng.uniform(0.05,1.9); f=rng.uniform(300,1100); d=rng.uniform(.015,.05); i=int(a*R); y=t(.12); bub[i:i+y.size]+=(np.sin(2*np.pi*(f+f*2*y)*y)*np.exp(-y/d)*rng.uniform(.2,.6))[:max(0,bub.size-i)]
save('quench_a',bp(n,1500,10000)*env*1.3*(1+.35*bp(rng.normal(size=x.size),4,22)*6)+bub*.35)
x=t(1.05); n=rng.normal(size=x.size)
e=np.interp(x,[0,.08,.38,.5,.62,.95,1.05],[0,.6,1,.25,.3,.12,0])
creak=sum(np.sin(2*np.pi*(f+18*np.sin(2*np.pi*3*x))*x) for f in (210,433,655))*np.exp(-((x-.06)/.04)**2)*.14
save('bellows_a',(bp(n,90,520)*2.2+bp(n,520,1900)*.5)*e+creak)
x=t(1.3); n=rng.normal(size=x.size)
mod=1+.28*np.sin(2*np.pi*5.5*x)+.15*np.sin(2*np.pi*11*x)
e=np.interp(x,[0,.12,1.1,1.3],[0,1,1,0])
ring=sum(a*np.sin(2*np.pi*f*x+3*np.sin(2*np.pi*5.5*x)) for f,a in ((2350,.10),(3180,.08),(4720,.05)))
save('grindstone_a',(bp(n,1700,7500)*1.2+bp(n,250,800)*.45+ring)*mod*e)
