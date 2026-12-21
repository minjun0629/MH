"""Render original modal contact sounds and an ambient loop with numpy/scipy.
Only building the Ogg requires ffmpeg. No external samples are used."""
import numpy as np
from scipy import signal
from pathlib import Path
import subprocess, wave
out = Path(__file__).resolve().parent.parent / 'assets/audio'
out.mkdir(exist_ok=True)
rate=44100
rng=np.random.default_rng(128)
def time(t):
    return np.arange(round(t*rate),dtype=np.float64)/rate
def save(name,a,amp=.8):
    data=(a*(amp*32760/np.max(abs(a)))).astype('<i2').tobytes()
    with wave.open(str(out/(name+'.wav')),'wb') as f:
        f.setparams((a.ndim,2,rate,0,'NONE',''))
        f.writeframes(data)

def stick(t,freq):
    a=np.zeros_like(t)
    for factor,magnitude,loss in [(1,.61,29),(1.894,.34,39),(3.3,.27,67),(6.05,.18,113),(8.81,.09,201)]:
        a+=magnitude*np.sin(2*np.pi*(freq*factor)*t)*np.exp(-loss*t)
    tap=signal.lfilter([.23,.32,.28,.14],[1.],rng.normal(size=len(t)))
    return a*(1-np.exp(-t*3400))+.6*tap*np.exp(-160*t)

def pitch(note):
    return 440.*2.**((note-69)/12.)

def bell(t,n,d):
    f=pitch(n)
    a=np.zeros_like(t)
    for p,level,rel in [(1,.71,1.),(2.002,.19,1.6),(3.008,.134,2.6),(4.015,.063,3.8),(5.018,.0424,4.6),(6.024,.013,7.2)]:
        a+=level*np.sin(t*(2*np.pi*f*p))*np.exp(-rel*d*t)
    return a*(1-np.exp(-t*187.))

t=time(.36)
save('place',stick(t,278.)+.35*stick(t,179.),.77)
save('lift',stick(t,438.),.42)
save('switch',stick(t*1.4,706.),.32)
save('take',stick(t,403.)+.94*np.roll(stick(t,244.),round(.086*rate)),.91)
t=time(2.35)
for key,stack in [('check',[71,76]),('victory',[52,59,64,68,71,76]),('start',[50,57,64]),('draw',[54,57,62,69])]:
    a=np.zeros_like(t)
    for i,n in enumerate(stack): a+=bell(np.maximum(0,t-i*.101),n,2.72)
    save(key,a,.41)

# Thirty-two bars, two voices with string resonances and an original melody.
beat=.825
chords=[
    (38,45,53,57,64,69),(34,41,50,53,60,65),(41,48,52,57,60,67),(36,43,50,52,55,62),
    (31,43,50,58,62,65),(34,46,53,57,60,65),(33,45,52,55,62,64),(33,45,52,55,61,64),
    (38,45,53,57,64,69),(36,43,48,55,64,67),(34,41,50,57,60,65),(41,48,53,57,60,67),
    (31,38,46,53,57,62),(33,40,48,52,57,62),(34,41,50,53,57,65),(36,43,50,55,60,64)]
tune=[
    [76,74,69,None],[72,None,69,65],[67,69,72,None],[67,None,64,None],
    [65,69,70,74],[72,None,69,65],[64,67,69,None],[73,None,None,None],
    [74,None,77,76],[72,None,67,None],[69,65,62,None],[60,None,65,67],
    [70,69,65,62],[64,None,69,None],[65,None,69,None],[67,None,None,None]]
length=round(len(chords)*8*beat*rate)
buses=np.zeros((length,2),dtype='f')
def emit(pts,at,amp,pan):
    start=round(rate*at)%length
    a=np.array(pts*amp,dtype='f')
    b=np.stack([a*np.sqrt(.5-pan*.44),a*np.sqrt(.5+pan*.44)],axis=-1)
    n=min(length-start,len(pts))
    buses[start:start+n]+=b[:n]
    if n<len(b): buses[:len(b)-n]+=b[n:]
piano_t=time(6.)
pad_t=time(11.)
def note(at,n,amp,pan):
    t=piano_t
    loss=1.1+(n-36)*.007
    a=.63*bell(t,n,loss)+.37*bell(t*.9991,n,loss*1.01)
    h=signal.lfilter([.16,.45,.36,.17],[1.],rng.normal(size=t.size))*np.exp(-t*95.)*.049
    emit(a+h,at,amp,pan)
for i,chord in enumerate(chords):
    start=i*8*beat
    for k in [0,1,3,4]:
        t=pad_t
        phase=rng.random()*2*np.pi
        f=pitch(chord[k])
        a=np.sin(phase+2*np.pi*t*f+np.sin(t*4)*.23)
        b=np.sin(phase+2*np.pi*t*f*1.0011)
        c=np.sin(phase+t*4*np.pi*f+.16*np.cos(t*3))
        swell=(1.-np.exp(-1.4*t))*np.exp(-t*.19)*np.clip((11.-t)/5.,0.,1.)
        emit((a+.84*b+.19*c)*swell,start,.076 if k==0 else .049,.64-k*.32)
    for j,idx in enumerate([0,1,3,4,2,1,3,4]):
        if (i+j)%4==0 and j>1 or (i in [3,7,11,15] and j>=5):continue
        note(start+beat*j+rng.uniform(-.015,.015),chord[idx],(.38 if j==0 else .19)*rng.uniform(.71,1.),-.37+idx*.08)
    for j,n in enumerate(tune[i]):
        if n is not None:
            note(start+j*beat*2+.07,n,.32 if j==0 else .23,.22)
for k in range(2):
    t=time(4.)
    response=signal.lfilter([.2,.33,.6,.41,.2],[1.],rng.normal(size=t.size))*np.exp(-t*1.44)
    response[t<.049]=0.
    response*=.01
    tail=signal.fftconvolve(buses[:,k],response)
    buses[:,k]+=tail[:length]
    buses[:len(tail)-length,k]+=tail[length:]
buses=signal.sosfilt(signal.butter(2,6500,fs=rate,output='sos'),buses,axis=0)
raw=(buses*.80/np.max(abs(buses))).astype('<f4').tobytes()
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','2','-i','-','-codec:a','libvorbis','-q:a','4',str(out/'nocturne.ogg')],input=raw,check=True)
