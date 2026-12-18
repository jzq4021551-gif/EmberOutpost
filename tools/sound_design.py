"""Deterministic original audio for Ember Outpost. Requires NumPy and SciPy."""
from pathlib import Path
import wave
import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game/audio/sounds"
OUT.mkdir(parents=True, exist_ok=True)
SR = 44100
R = np.random.default_rng(91451)
TAU = np.pi * 2

def time(n):
    return np.arange(round(n * SR), dtype=np.float64) / SR

def low(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "low", fs=SR, output="sos"), x)

def band(x, a, b, order=2):
    return signal.sosfilt(signal.butter(order, [a, b], "band", fs=SR, output="sos"), x)

def norm(x):
    return x / (np.max(np.abs(x)) + 1e-12)

def noise(t, a=30, b=12000):
    return norm(band(R.normal(size=len(t)), a, b)) * 2

def sine(t, f, phase=0):
    return np.sin(TAU * f * t + phase)

def oscillator(f):
    return np.sin(np.cumsum(f) * (TAU / SR))

def ring(t, f, decay, start=0, phase=0):
    u = np.maximum(0, t - start)
    return np.sin(TAU * f * u + phase) * np.exp(-u/decay) * (u > 0)

def tap(t, f0, f1, decay, start=0):
    u = np.maximum(t-start, 0)
    return np.sin(TAU * (f1*u + (f0-f1)*.014*(1-np.exp(-u/.014)))) * np.exp(-u/decay)

def add(y, x, when, scale=1.0):
    offset = int(SR * when)
    size = min(len(y)-offset, len(x))
    if size > 0:
        y[offset:offset+size] += x[:size] * scale

def reverb(x, tail, send, delay=.026):
    t = time(tail * 5.0)
    impulse = noise(t, 135, 3600) * np.exp(-t/tail)
    impulse[t < delay] = 0
    impulse /= np.linalg.norm(impulse) + 1e-8
    return x + signal.fftconvolve(x, impulse)[:len(x)] * send

def write(name, x, level=.90, loop=False):
    x = np.array(x, dtype='float64')
    if not np.isfinite(x).all() or np.max(np.abs(x)) < 0.0001:
        raise ValueError(name)
    if loop:
        # Render a tail into the beginning so the sample boundary is continuous.
        count = round(SR*.7)
        ramp = np.linspace(0, 1, count)[:,None] if x.ndim==2 else np.linspace(0, 1, count)
        x[:count] = x[:count]*ramp + x[-count:]*(1-ramp)
        x = x[:-count]
    else:
        x[:18] *= np.linspace(0,1,18)
        n = min(int(.032*SR),len(x)//6)
        x[-n:] *= np.linspace(1,0,n)
    x = norm(x) * level
    with wave.open(str(OUT/(name+".wav")), "wb") as fp:
        fp.setnchannels(1 if x.ndim==1 else x.shape[1])
        fp.setsampwidth(2)
        fp.setframerate(SR)
        fp.writeframes((x*32767).astype('<i2').tobytes())
    print(name, round(len(x)/SR, 3), "seconds,",round(20*np.log10(np.sqrt(np.mean(x*x))),2),"dB RMS")

def metal(duration, pitch, strength=1.0):
    t = time(duration)
    x = noise(t,830,10800)*np.exp(-t/.007)*1.02
    x += noise(t,200,1690)*np.exp(-t/.017)*.73
    for ratio, gain in [(1,.29),(1.684,.21),(2.143,.09),(3.74,.107)]:
        x += ring(t,pitch*ratio,.014*strength)*gain
    return x

def gun(rifle):
    t = time(1.015 if rifle else 1.26)
    f = 1.0 if rifle else 1.24
    force = tap(t,218*f,58*f,.075 if rifle else .054)*1.56
    force += tap(t,329*f,105,.044,.004)*.87
    force += noise(t,38,347,)*np.exp(-t/.073)*1.42
    force += noise(t,225,2200)*np.exp(-t/.033)*1.70
    force += noise(t,2650,14700)*np.exp(-t/.011)*1.57
    force += noise(t,680,4600)*np.exp(-t/.065)*(.55 if rifle else .47)
    force = np.tanh(force*1.56)*.93
    # Reflections from both facades and a late diffuse tail.
    echo = low(force,1850)
    for at, amount in [(.036,.167),(.057,.123),(.098,.133),(.181,.08),(.237,.052),(.35,.031)]:
        add(force,echo,at,amount)
    force = reverb(force,.158 if rifle else .2,.287)
    add(force,metal(.2,1411),.008,.33)
    add(force,metal(.2,749),.058 if rifle else .092,.36)
    for i, at in enumerate([.374,.491,.56] if rifle else [.483,.628,.706]):
        for f in [2601,4308]:
            force += ring(t,f*(.984+.017*i),.027,at)*.028/(i+1)
    write("rifle" if rifle else "pistol",np.tanh(force*1.18),.964)

def effects():
    for name, pulses in {
        "mag_out":[(0,1180,1),(.046,802,.71),(.125,512,.92),(.181,882,.32)],
        "mag_in":[(0,525,1),(.044,832,.53),(.205,1242,.68),(.247,711,.78)],
        "equip":[(.014,584,.51),(.107,782,.67),(.191,1602,.82),(.231,760,.51)],
        "empty":[(.003,810,1),(.031,1438,.51)]}.items():
        t = time(.47)
        x = np.zeros_like(t)
        for at, pitch, gain in pulses:
            add(x,metal(.177,pitch),at,gain)
            x += gain * tap(t,229,112,.022,at)*.394
        if name!="empty":
            x += noise(t,900,5600)*np.exp(-((t-.103)/.079)**2)*.168
        write(name, reverb(x,.069,.16))
    for name, fast in [("step",False),("run",True)]:
        t = time(.377)
        sound = tap(t,144 if fast else 116,48,.043)*.88
        sound += noise(t,64,692)*np.exp(-t/.051)
        sound += noise(t,740,3700)*.56*np.exp(-t/.034)
        for i in range(7):
            u = np.maximum(0,t-R.uniform(.013,.105))
            sound += noise(t,1106,7930)*(u>0)*np.exp(-u/.013)*R.uniform(.071,.19)
        write(name,reverb(sound,.09,.176))
    t = time(.422)
    for name in ["hit","critical","bash","stone"]:
        x = noise(t,85,996)*np.exp(-t/.038) + noise(t,983,8208)*np.exp(-t/.016)
        x += tap(t,191,55,.047,.003)*1.16
        if name=="critical":
            x += ring(t,1476,.069)*.54 + ring(t,2218,.082,.022)*.25 + tap(t,487,123,.041)*.754
        if name=="bash":
            x += tap(t,220,46,.081)*1.92 + noise(t,105,460)*np.exp(-t/.097)
        if name=="stone":
            x += noise(t,1300,8200)*np.exp(-t/.067)*1.21+tap(t,4506,2071,.072)*.21
        write(name,reverb(x,.078,.14))
    write("swing",noise(t,92,1440)*np.exp(-((t-.133)/.062)**2))
    for name, freqs in {
        "hover":[708], "click":[375,752], "clear":[426,638,852],
        "alarm":[264,261], "won":[213,318,425,533,638], "lost":[185,129,91]}.items():
        short = name in ["hover","click"]
        t = time(.119 if short else (2.78 if name in ["won","lost"] else 1.46))
        x = np.zeros_like(t)
        for j, f in enumerate(freqs):
            at = j*(.019 if short else (.27 if name=="alarm" else .125))
            decay = .024 if short else (.44 if name in ["won","lost"] else .16)
            x += ring(t,f,decay,at)+ring(t,f*2.003,decay*.6,at)*.31
            if not short:
                x += ring(t,f*.502,decay,at)*.41
                x += tap(t,131,55,.167,at)*.715
        write(name,reverb(x,.173,.23) if not short else x)

def voice(cue, base, secs):
    t = time(secs)
    u = t/secs
    vibrato = np.sin(t*TAU*5.8)*.047+np.sin(t*TAU*23.2)*.023+noise(t,13,45)*.057
    freq = base*(1.17 - u*.38 + vibrato + .14*np.sin(u*7.1))
    phase = np.cumsum(freq)*TAU/SR
    carrier = signal.sawtooth(phase,.729)+signal.sawtooth(phase*.503,.42)*.76
    growl = carrier*(.689+.23*np.sin(phase*.233))+.38*noise(t,88,4400)
    if cue=="snarl":
        formants = [(536,772,1.1),(1032,1384,.83),(1990,2711,.53)]
    else:
        formants = [(223,455,1.0),(680,907,.71),(1204,1594,.26)]
    v = np.zeros_like(t)
    for a,b,gain in formants:
        v += norm(band(growl,a,b))*gain
    v += .68*norm(low(growl,220))
    envelope = (1-np.exp(-t/(.065 if cue=="groan" else .009)))*(1-u)**.97
    v = np.tanh(v*1.62)*envelope*(.8+.19*np.sin(t*27))
    if cue=="pain":
        v += tap(t,198,58,.117)*.84 + noise(t,139,1608)*np.exp(-t/.034)
    write(cue,reverb(v,.22,.26))

def note(f, duration=3.65):
    t = time(duration)
    env = (1-np.exp(-t/.013))*np.exp(-t/.71)
    x = np.zeros_like(t)
    for ratio, gain in [(1,1),(.501,.29),(2.005,.46),(3.01,.114),(4.12,.062)]:
        x += sine(t,ratio*f)*np.exp(-t*.32*ratio)*gain
    return x*env

def atmospheric(kind):
    duration = 24.0
    t = time(duration+.70)
    channels = []
    for s in [-1,1]:
        wind = (noise(t,49,161)*.32+noise(t,231,457)*.172+noise(t,488,2877)*.076)
        wind *= .53+.35*sine(t,.125,.55*s)+.082*sine(t,.375)
        fog = oscillator(312+51*sine(t,1/8))*np.exp(-((t-10.2-s*.086)/2.66)**2)
        wind += fog*.066
        for i in range(110):
            at = R.uniform(0,23.76)
            add(wind,metal(.111,R.uniform(718,2881)),at,R.uniform(.003,.014))
        if kind == "wind":
            channels.append(wind)
            continue
        chord = np.zeros_like(t)
        for f,amp in [(36.708,.36),(55,.23),(73.416,.24),(110,.169),(146.832,.131),(220,.07)]:
            chord += sine(t,f+.087*s,R.random()*TAU)*amp*(.47+.35*sine(t,1/12,R.random()*TAU))
        chord += wind*.63
        melody = [(0,293.66),(1.5,440),(2.25,523.25),(4.5,329.63),(6,293.66),
                  (8.25,220),(9,261.63),(10.5,246.94),(12,196),(13.5,293.66),
                  (14.25,392),(15,440),(17.25,329.63),(18,261.63),(20.25,220),(22.5,146.83)]
        bell = np.zeros_like(t)
        for at,f in melody:
            sample = note(f*(1+.0009*s))
            add(bell,sample,at+.023*(1+s),.257)
            add(bell,sample,at+.384+.1*s,.078)
            if at>19:
                offset = int((duration-at)*SR)
                if offset<len(sample):
                    add(bell,sample[offset:],0,.257)
        chord += reverb(bell,.79,.47,.1)
        channels.append(chord)
    write(kind,np.stack(channels,axis=1),.87,True)

def danger():
    t = time(12.7)
    x = np.zeros_like(t)
    for j in range(34):
        at = .375*j
        if j%4 in [0,3]:
            x += tap(t,132,48,.131,at)*.81 + tap(t,91,36,.076,at+.146)*.44
        if j%4==2:
            add(x,metal(.24,191),at,.43)
            x += tap(t,386,103,.146,at)*.493
        add(x,note(73.416 if (j//8)%2==0 else 65.406,1.38),at,.246)
        add(x,metal(.123,1431),at+.1875,.14)
    x += .245*sine(t,36.706)+.108*sine(t,55.0)
    write("danger",reverb(x,.155,.253),.89,True)

if __name__=="__main__":
    gun(False)
    gun(True)
    effects()
    voice("groan",65,1.35)
    voice("snarl",83,.76)
    voice("pain",126,.492)
    atmospheric("wind")
    atmospheric("theme")
    danger()
