# Turns recordings from PixelLab (raw/*.wav, raw/*.mp3 in the current folder) into assets/audio/*.ogg:
# cuts to the hit, brings everything to the same loudness, makes the ambiences endless. Needs ffmpeg and numpy.
import wave,numpy as np,subprocess,os,sys,re
from concurrent.futures import ThreadPoolExecutor
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/audio'); os.makedirs(OUT,exist_ok=True); os.makedirs('w',exist_ok=True)
R=44100
def rd(n):
    w=wave.open(f'raw/{n}.wav'); a=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels()).mean(1)/32768
    assert w.getframerate()==R; return a-a.mean()
def wr(n,a,q,rate=R):
    p=f'w/{n}.wav'; w=wave.open(p,'w'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((np.clip(a,-1,1)*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',p]+(['-ar',str(rate)] if rate!=R else [])+['-map_metadata','-1','-c:a','libvorbis','-q:a',str(q),f'{OUT}/{n}.ogg'],check=True)
def loud(a):   # the loudest 60 ms
    k=int(.06*R); c=np.cumsum(np.r_[0,a*a]); return np.sqrt((c[k:]-c[:-k]).max()/k)
def limit(a,top=.89):
    e=np.abs(a); k=int(.004*R); pad=np.pad(e,(k,k)); m=np.lib.stride_tricks.sliding_window_view(pad,2*k+1).max(1); g=np.minimum(1,top/np.maximum(m,1e-9))
    g=np.convolve(np.pad(g,(k,k),'edge'),np.ones(2*k+1)/(2*k+1),'valid'); return np.clip(a*g,-top,top)
# name: (from, to) seconds; the hit is right at the start
ONE=dict(axe_a=(.24,1.0),axe_b=(.026,.29),axe_c=(.07,.9),split_a=(.04,1.1),split_b=(0,.9),tree_a=(.2,3.4),tree_b=(0,2.2),saw_a=(.04,.6),saw_b=(.06,.62),
 scythe_a=(.18,.72),scythe_b=(0,.9),scythe_c=(.15,.8),pick_a=(0,.9),chisel_a=(0,.5),mallet_b=(0,.5),mallet_c=(0,.7),
 hammer_b=(.24,.7),hoe_a=(.05,.6),hoe_b=(.02,.6),oar_a=(.03,1.4),oar_b=(.03,1.15),oar_c=(0,1.25),fish_a=(.05,1.15),bow_a=(.09,.7),
 rustle_a=(.1,.95),rustle_b=(0,.95),wings_a=(.1,1.6),wings_b=(.03,1.0),gull_a=(0,2),gull_b=(.1,2.95),gull_c=(.05,1.15),gull_d=(0,3),crow_a=(.08,1.5),
 song_a=(0,2.2),song_b=(.3,1.5),bell_a=(0,3),cheer_a=(0,3),done_b=(0,1.6),done_c=(0,1.6),tap_a=(0,.4),tap_b=(0,.4),place_a=(.28,.9),purr_a=(0,3),purr_b=(0,3),rooster_a=(0,2.3),hens_a=(0,1.35),hens_b=(.2,1.2),
 sheep_a=(.17,1.15),sheep_b=(.02,1.2),lamb_a=(.12,1.0),shears_a=(.23,.85),pig_a=(.1,1.5),pig_b=(.1,1.05),piglet_a=(.6,1.2),mud_a=(.08,1.1),cow_a=(.15,1.9),cow_b=(.1,1.55),calf_a=(0,1.3),milking_a=(.28,1.5),cowbell_a=(0,1.4),splash_a=(.09,1.0),splash_b=(.14,1.1),load_down_a=(.53,1.02),parrot_a=(.03,1.35),parrot_b=(.85,1.35),mugs_a=(0,.5),
 hit_a=(.1,1.35),hit_b=(.02,1.6),hit_c=(.08,1.2),hit_d=(.12,1.2),mast_a=(.15,3.0),mast_b=(1.0,3.0),sail_a=(.14,.95),water_a=(.02,1.9),water_b=(.2,1.55),
 anchor_a=(.1,2.5),anchor_b=(.02,2.9),gust_a=(0,2.0),gust_b=(.02,2.0),ram_a=(.3,2.6),ram_b=(.06,2.5),portcullis_a=(0,3.2),gate_door_a=(0,2.0),dig_a=(0,1.3),ballista_a=(.05,.95),mangonel_a=(.05,1.3),trebuchet_a=(.05,2.9),winch_a=(.5,1.5),thud_a=(.02,.7),quack_a=(.05,1.35),
 thunder_a=(.48,3.9),bonk_a=(0,.6),clack_a=(.075,.3),guard_drum_a=(0,2.8),torch_a=(.08,1.4))
def one(n):
    a=rd(n); s,e=ONE[n]; a=a[int(s*R):int(e*R)].copy()
    # exact start: just before the first real sound
    k=int(.003*R); fi=k; fo=min(int(.35*len(a)),int(.18*R))
    a[:fi]*=np.linspace(0,1,fi); a[-fo:]*=np.cos(np.linspace(0,np.pi/2,fo))**2
    a*=.25/loud(a); wr(n,limit(a),3); return n,len(a)/R
LOOP=dict(amb_sea_a=(0,20),amb_sea_b=(0,20),amb_harbour_a=(0,16),amb_forest_a=(.2,20),amb_forest_b=(3.5,13),amb_meadow_a=(0,16),amb_night_a=(.6,19.8),amb_night_b=(.3,14),amb_winter_a=(0,16),
 amb_rain_a=(0,23.9),amb_rain_b=(.3,18.9),amb_river_a=(0,12),amb_village_a=(0,16),loop_fire_a=(0,12),loop_mill_a=(0,12),loop_ship_a=(0,10),loop_cart_a=(.2,8),loop_crane_a=(0,7.9),loop_tavern_a=(.2,12))
def lufs(p):
    t=subprocess.run(['ffmpeg','-hide_banner','-i',p,'-af','ebur128','-f','null','-'],capture_output=True,text=True).stderr; return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',t)[-1])
def loop(n):
    a=rd(n); s,e=LOOP[n]; a=a[int(s*R):int(e*R)]; k=int((1.0 if n in ("loop_cart_a","loop_crane_a") else 2.5)*R)
    t=np.linspace(0,np.pi/2,k); head=a[:k]*np.sin(t)+a[-k:]*np.cos(t); a=np.r_[head,a[k:-k]]   # ends where the head's tail began
    F=np.fft.rfft(a); f=np.fft.rfftfreq(len(a),1/R); a=np.fft.irfft(F*np.clip((f-30)/30,0,1),len(a))   # no rumble (periodic, so the seam stays)
    p=f'w/{n}_m.wav'; g=10**(12/20) if np.abs(a).max()<.2 else 1
    w=wave.open(p,'w'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((np.clip(a*g,-1,1)*32767).astype('<i2').tobytes()); w.close()
    a=a*g*10**((-24-lufs(p))/20); wr(n,limit(a),1 if n.startswith('amb') else 2,32000 if n.startswith('amb') else R)
    return n,len(a)/R,abs(a[0]-a[-1])/np.abs(np.diff(a)).max()
MUS=['music_feast','music_feast_2','med_meadow','med_tavern','med_fantasy','med_harbour','med_meadow_2','med_tavern_2','med_fantasy_2','med_harbour_2','music_shanty','music_shanty_2','bat_horizon_a','bat_horizon_b','bat_broadside_a','bat_broadside_b','bat_fiddle_a','bat_fiddle_b','bat_victory','bat_retreat']
def mus(n):
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',f'raw/{n}.mp3','-af',f'volume={-18-lufs(f"raw/{n}.mp3"):.2f}dB','-ar','44100',*(['-ac','1'] if 'shanty' in n else []),'-map_metadata','-1','-map','0:a','-c:a','libvorbis','-q:a','0',f'{OUT}/{n}.ogg'],check=True); return n
if __name__=='__main__':
    with ThreadPoolExecutor(4) as x:
        r=[*x.map(one,ONE)],[*x.map(loop,LOOP)],[*x.map(mus,MUS)]
    for l in r[1]: print(l)
