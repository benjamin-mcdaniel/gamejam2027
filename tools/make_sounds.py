"""Makes every sound in the game from numbers. No recordings. python3 tools/make_sounds.py godot/sound"""
import sys, subprocess, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100; OUT = sys.argv[1]; rng = np.random.default_rng(7)
T = lambda s: np.arange(int(s * R)) / R
noise = lambda s: rng.standard_normal(int(s * R))
def band(x, lo, hi, o=2):
    if lo and hi: f = butter(o, [lo, hi], 'band', fs=R, output='sos')
    elif lo: f = butter(o, lo, 'high', fs=R, output='sos')
    else: f = butter(o, hi, 'low', fs=R, output='sos')
    return sosfilt(f, x)
def env(s, a, d): t = T(s); return np.minimum(1, t / a) * np.exp(-np.maximum(0, t - a) / d)
def room(x, s=1.2, wet=.25, lo=300, hi=5000): h = band(noise(s), lo, hi) * np.exp(-T(s) / (s / 5)); h /= np.sqrt((h ** 2).sum()); w = fftconvolve(np.pad(x, (0, int(s * R))), h)[:len(x) + int(s * R)]; return np.pad(x, (0, int(s * R))) * (1 - wet) + w * wet
def loop(x, s=1.5): n = int(s * R); k = np.linspace(0, 1, n); x = x.copy(); x[:n] = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k); return x[:-n]
def save(name, x, peak=.8, right=None):
    a = np.stack([x, right]) if right is not None else x[None]; a = a / max(1e-9, abs(a).max()) * peak
    if 'loop' not in name: n = min(200, a.shape[1]); a[:, -n:] *= np.linspace(1, 0, n)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', str(len(a)), '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', f'{OUT}/{name}.ogg'], input=a.T.astype('f4').tobytes(), check=True)
slow = lambda s, f: np.interp(T(s), np.linspace(0, s, int(s * f) + 2), rng.random(int(s * f) + 2))
sweep = lambda f: np.sin(2 * np.pi * np.cumsum(f) / R)
# The valley
def wind(): s = 15.5; x = band(noise(s), 120, 700) * (.35 + slow(s, .5)) + band(noise(s), 900, 2600, 1) * slow(s, .8) ** 2 * .35; return loop(x)
save('wind_loop', wind(), .5, wind())
def lake(): s = 11.5; x = band(noise(s), 250, 1400) * (.2 + slow(s, 1.6) ** 2) + band(noise(s), 1500, 5000) * slow(s, 2.5) ** 3 * .5; return loop(x)
save('water_loop', lake(), .5, lake())
for i in range(6):
    x = np.zeros(int(1.6 * R)); t0 = 0; base = rng.uniform(2200, 4300)
    for k in range(rng.integers(3, 7)):
        d = rng.uniform(.06, .16); t = T(d); f = base * (1 + rng.uniform(-.2, .25) * np.sin(np.pi * t / d * rng.uniform(.5, 2)) + .03 * np.sin(2 * np.pi * 38 * t)); y = sweep(f) * np.sin(np.pi * t / d) ** 1.5; a = int(t0 * R); x[a:a + len(y)] += y * rng.uniform(.5, 1); t0 += d + rng.uniform(.03, .12)
    save(f'bird{i}', room(x, 1.5, .45, 1500, 8000), .4)
# You
for i in range(5): s = .34; x = band(noise(s), 180, 1100, 1) * env(s, .035, .055) * .55 + band(noise(s), 55, 190) * env(s, .018, .05) * 1.3 + band(noise(s), 900, 2200, 1) * env(s, .07, .05) * .16; save(f'step{i}', band(x, None, 1800, 1), .4)
for i in range(3): s = .6; x = band(noise(s), 300, 2400) * env(s, .02, .12) + band(noise(s), 2000, 8000) * env(s, .05, .10) * .5; save(f'splash{i}', room(x, .5, .15), .6)
for i in range(3): s = .5; x = band(noise(s), 1200, 6500) * (slow(s, 40) > .45) * env(s, .05, .12) + band(noise(s), 300, 1200) * env(s, .03, .1) * .5; save(f'rustle{i}', band(x, 300, 9000), .45)
for i in range(3): s = .34; t = T(s); x = band(noise(s), 500 + 200 * i, 3200) * np.sin(np.pi * np.minimum(1, t / .26)) ** 2; save(f'swing{i}', x, .5)
s = .5; save('jump', band(noise(s), 300, 1600) * env(s, .05, .08), .35); save('land', band(noise(s), 50, 300) * env(s, .004, .07) * 2 + band(noise(s), 800, 4000) * env(s, .006, .05) * .5, .6)
def hum(k): s = 9.5; t = T(s); x = sum(np.sin(2 * np.pi * f * k * t + i) * (.5 + .5 * np.sin(2 * np.pi * (.11 + .05 * i) * t + i)) / (i + 1) for i, f in enumerate([110, 165, 220.7, 330, 441])); return loop(x + band(noise(s), 2500, 6000) * .05)
save('levitate_loop', hum(1), .4, hum(1.003))
# Magic
for i in range(4):
    s = .4; t = T(s); x = band(noise(s), 400, 3500) * env(s, .002, .035) + sweep(190 * np.exp(-t * 9) + 60) * env(s, .002, .08) * .9 + .25 * sweep(np.full(len(t), 1700 + 210 * i)) * env(s, .002, .07); save(f'hit{i}', x, .6)
s = 6.5; t = T(s); x = sum(sweep(np.full(len(t), f) * (1 + .004 * np.sin(2 * np.pi * 5.3 * t + i))) / (1 + i * .5) for i, f in enumerate([73.4, 110, 146.8, 220, 293.7, 587])) * (.7 + .3 * np.sin(2 * np.pi * 7 * t)) + band(noise(s), 500, 3000) * .25; save('charge_loop', loop(x, .5), .5)
s = 3.2; t = T(s); x = sweep(95 * np.exp(-t * 2.2) + 28) * env(s, .004, .75) * 1.5 + band(noise(s), 30, 220) * env(s, .01, .7) * 1.6 + band(noise(s), 400, 6000) * env(s, .003, .16) * .9 + .35 * sum(sweep(np.full(len(t), f)) for f in (587, 880, 1174)) * env(s, .01, .5) * .5; save('boom', np.tanh(room(x, 2.2, .3, 60, 3000) * 1.3), .95)
# Raiders
def voice(s, f0, curve, form, rough=.5):
    t = T(s); f = f0 * np.interp(t / s, [0, .25, 1], curve) * (1 + .05 * slow(s, 30)); ph = np.cumsum(f) / R; src = 2 * (ph % 1) - 1; src = src * (1 - rough + rough * (slow(s, 90) > .4)) + noise(s) * .18; y = sum(band(src, a * .82, a * 1.2) * g for a, g in form); return np.tanh(y * 2.2) * np.minimum(1, t / .03) * np.minimum(1, (s - t) / (s * .5))
F = [[(600, 1), (1000, .7), (2400, .25)], [(480, 1), (850, .7), (2300, .2)], [(700, 1), (1150, .8), (2600, .3)]]
for i in range(4): save(f'yell{i}', room(voice(rng.uniform(.5, .8), rng.uniform(85, 130), [.9, 1.45, .8], F[i % 3]), 1.4, .25, 200, 3000), .7)
for i in range(4): save(f'die{i}', room(voice(rng.uniform(.3, .5), rng.uniform(95, 150), [1.5, 1.2, .55], F[(i + 1) % 3]), .8, .15), .6)
for i in range(4):
    s = .5; t = T(s); w = np.sin(np.pi * np.minimum(1, t / .17)) ** 2; x = band(noise(s), 500, 2600) * w * .7; ring = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in ((1830 + 90 * i, .07), (2940, .05), (4310 + 120 * i, .035), (670, .05))) * .35; n = int(.12 * R); x[n:] += ring[:-n] + (band(noise(s), 200, 1400) * env(s, .002, .03))[:-n]; save(f'strike{i}', x, .55)
def march(): s = 7.5; x = np.zeros(int(s * R)); [x.__setitem__(slice(a, a + int(.18 * R)), x[a:a + int(.18 * R)] + (band(noise(.18), 50, 420) * env(.18, .004, .03) * rng.uniform(.3, 1))) for a in rng.integers(0, len(x) - R // 4, 260)]; return loop(x, .8)
save('march_loop', march(), .6, march())
s = .5; t = T(s); save('hurt', voice(.35, 140, [1.3, 1.1, .7], F[1], .2) * .7 + band(noise(.35), 80, 500) * env(.35, .003, .05) * 1.5, .6)
bell = lambda f, s, d: sum(np.sin(2 * np.pi * f * k * T(s)) * np.exp(-T(s) / (d / k)) * g for k, g in ((1, 1), (2.01, .4), (3.02, .2)))
def notes(seq, s, d=.9):
    x = np.zeros(int(s * R))
    for a, f in seq: y = bell(f, s - a, d); k = int(a * R); m = min(len(y), len(x) - k); x[k:k + m] += y[:m]
    return x
save('fall', room(notes([(0, 146.8), (.25, 138.6), (.6, 110)], 2.5) + sweep(70 * np.exp(-T(2.5)) + 30) * env(2.5, .01, .8), 2.5, .4), .7)
save('rise', room(notes([(0, 293.7), (.12, 440), (.24, 587.3), (.4, 880)], 1.8), 2, .4), .5); save('take', room(notes([(0, 880), (.07, 1318)], .7, .3), .8, .25), .4); save('coin', room(notes([(0, 2093), (.05, 2637)], .35, .12), .3, .15), .35); save('click', bell(900, .08, .02), .25)
save('win', room(notes([(0, 293.7), (.0, 440), (.25, 370), (.5, 587.3), (.5, 880), (.9, 1174)], 3, 1.4), 2.5, .4), .6)
# Music: two parts with the same length and key. The second fades in over the first when a fight starts.
BPM = 72; BEAT = 60 / BPM; BARS = 16; L = BARS * 4 * BEAT; N = int(L * R); hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def put(x, a, y): i = int(a * R) % N; idx = (i + np.arange(len(y))) % N; np.add.at(x, idx, y)   # Wraps, so the loop has no seam.
def pluck(f, s=2.6, b=.5):
    n = int(R / f); y = np.zeros(int(s * R)); buf = band(rng.standard_normal(n), None, 3500, 1); last = 0
    for k in range(0, len(y), n): m = min(n, len(y) - k); y[k:k + m] = buf[:m]; buf = .996 * (b * buf + (1 - b) * np.roll(buf, 1))
    return y * np.exp(-T(s) / 1.1)
def bow(f, s, bright=900): t = T(s); x = sum((2 * ((f * d * t + p) % 1) - 1) for d, p in ((1, .1), (1.004, .5), (.996, .8))); return band(x, None, bright) * np.minimum(1, t / .9) * np.minimum(1, (s - t) / 1.1)
CH = [[50, 57, 62, 65], [48, 55, 60, 64], [46, 53, 58, 62], [45, 52, 57, 60], [50, 57, 62, 65], [53, 60, 65, 69], [46, 53, 58, 65], [45, 52, 57, 61]]
calmL, calmR, war, warR = (np.zeros(N) for _ in range(4))
for i, c in enumerate(CH):
    a = i * 8 * BEAT
    for k, m in enumerate(c): y = bow(hz(m), 8 * BEAT + 1, 700 + 90 * k) * .16; put(calmL, a, y * (1 - .18 * k)); put(calmR, a, y * (.46 + .18 * k))
    for k in range(16):
        if rng.random() < .62: m = c[[0, 2, 1, 3, 2, 3, 1, 2][k % 8]] + 12 * (k % 5 == 3) + 12; y = pluck(hz(m)) * rng.uniform(.5, 1) * 1.1; p = rng.uniform(.3, .7); put(calmL, a + k * BEAT / 2, y * p); put(calmR, a + k * BEAT / 2 + .004, y * (1 - p))
MEL = [(0, 74, 3), (3, 72, 1), (4, 69, 4), (8, 67, 3), (11, 69, 1), (12, 64, 4), (16, 65, 3), (19, 67, 1), (20, 70, 4), (24, 69, 6), (32, 74, 3), (35, 77, 1), (36, 76, 2), (38, 74, 2), (40, 72, 3), (43, 74, 1), (44, 69, 4), (48, 70, 3), (51, 69, 1), (52, 65, 4), (56, 64, 4), (60, 61, 3)]
for b, m, d in MEL: s = d * BEAT + .5; t = T(s); y = (np.sin(2 * np.pi * np.cumsum(hz(m) * (1 + .006 * np.sin(2 * np.pi * 4.8 * t) * np.minimum(1, t))) / R) + band(noise(s), 1500, 4000) * .05) * np.minimum(1, t / .12) * np.minimum(1, (s - t) / .4) * .34; put(calmL, b * BEAT, y * .55); put(calmR, b * BEAT, y * .45)
def drum(f, d, n): s = 1.1; t = T(s); return sweep(f * (1 + 1.4 * np.exp(-t * 26))) * np.exp(-t / d) + band(noise(s), 100, 900) * np.exp(-t / .02) * n
for bar in range(BARS):
    for q, v in ((0, 1), (1.5, .55), (2, .8), (2.75, .4), (3, .7), (3.5, .6)) if bar % 2 == 0 else ((0, 1), (1, .5), (1.5, .6), (2, .8), (3, .8), (3.25, .5), (3.5, .7), (3.75, .6)): y = drum(62 if q in (0, 2) else 92, .26, .8) * v * 1.2; put(war, (bar * 4 + q) * BEAT, y * .55); put(warR, (bar * 4 + q) * BEAT, y * .45)
    c = CH[bar // 2]
    for k in range(8): f = hz(c[0] - 12 + (0, 0, 7, 0, 0, 12, 0, 7)[k]); s = .36; t = T(s); y = band(2 * ((f * t) % 1) - 1, None, 620) * env(s, .012, .14) * .85; put(war, (bar * 4 + k / 2) * BEAT, y * .5); put(warR, (bar * 4 + k / 2) * BEAT, y * .5)
    if bar % 2 == 0:
        for m in (c[0], c[1], c[2] if bar % 4 else c[3]): s = 3.2 * BEAT; t = T(s); y = band(sum(2 * ((hz(m) * d * t) % 1) - 1 for d in (1, 1.005)), None, 1500) * np.minimum(1, t / .08) * np.exp(-t / 1.4) * .22; put(war, bar * 4 * BEAT, y * .6); put(warR, bar * 4 * BEAT, y * .4)
def hall(x): h = band(noise(2.6), 150, 4200) * np.exp(-T(2.6) / .6); h /= np.sqrt((h ** 2).sum()); w = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(h, N), N); return x * .75 + w * .38
save('calm_loop', np.tanh(hall(calmL) * .9), .7, np.tanh(hall(calmR) * .9)); save('war_loop', np.tanh(hall(war)), .8, np.tanh(hall(warR)))

# Spells: bells and breath, no falling "pew". Each missile volley rings a few notes of one chord.
def bell(f, s, d): t = T(s); return sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t / (d / k)) * a for k, a in ((1, 1), (2.01, .35), (2.98, .2), (4.2, .1))) * np.minimum(1, t / .004)
def chime(seq, s, d): x = np.zeros(int(s * R)); [x.__setitem__(slice(int(a * R), None), x[int(a * R):] + bell(f, s, d)[:len(x) - int(a * R)]) for a, f in seq]; return x
for i in range(4): s = .9; c = [587.3, 659.3, 740, 880][i]; x = chime([(0, c), (.045, c * 1.5), (.10, c * 2)], s, .22) * .5 + band(noise(s), 900, 4200) * env(s, .07, .14) * .55; save(f'cast{i}', room(x, 1.4, .45, 400, 7000), .45)
s = .9; save('fire', room(band(noise(s), 120, 900) * env(s, .09, .28) * 1.2 + band(noise(s), 900, 3200) * slow(s, 24) * env(s, .05, .2), .8, .2), .55)
s = 1.9; t = T(s); save('burst', sweep(120 * np.exp(-t * 4) + 34) * env(s, .004, .32) + band(noise(s), 60, 700) * env(s, .006, .30) * 1.5 + band(noise(s), 1200, 5000) * (slow(s, 40) > .6) * env(s, .05, .35) * .35, .75)
s = 1.6; save('frost', room(chime([(k * .035, 1174.7 * 2 ** (n / 12)) for k, n in enumerate([0, 7, 3, 12, 10, 15, 19])], s, .35) * .35 + band(noise(s), 2500, 9000) * env(s, .03, .22) * .8, 1.6, .4, 800, 9000), .55)
s = .8; t = T(s); save('blink', room(band(noise(s), 500, 3000) * np.sin(np.pi * np.minimum(1, t / .28)) ** 2 + chime([(.10, 740), (.16, 1108.7)], s, .18) * .4, 1, .4), .5)
s = .7; x = np.zeros(int(s * R))
for a in (0, .17, .33): x[int(a * R):int((a + .12) * R)] += (band(noise(.12), 500, 3600) * (slow(.12, 120) > .4) * env(.12, .008, .03))[:int((a + .12) * R) - int(a * R)]
save('munch', x, .45); s = .3; save('pluck', band(noise(s), 700, 4500) * env(s, .03, .03) + bell(330, s, .04) * .4, .4)
s = .28; save('crack', band(noise(s), 500, 3800) * env(s, .002, .025) + band(noise(s), 180, 900) * env(s, .002, .05) * 1.1, .55)
s = 1.8; t = T(s); x = np.zeros(len(t))
for a in np.cumsum(np.linspace(.16, .05, 14)): i = int(a * R); y = band(noise(.07), 300, 2600) * env(.07, .002, .016); x[i:i + len(y)] += y[:max(0, len(x) - i)] * rng.uniform(.4, 1)
save('timber', x + band(noise(s), 90, 420) * np.linspace(0, 1, len(t)) ** 2 * .7, .6)
s = 1.1; save('crash', band(noise(s), 60, 500) * env(s, .004, .16) * 1.5 + band(noise(s), 500, 4200) * (slow(s, 45) > .5) * env(s, .01, .17) * .8, .65)
s = 4.6; t = T(s); save('void', sum(np.sin(2 * np.pi * f * t * (1 - t * .05) + i) for i, f in enumerate([41, 55, 61.7, 82.4, 110.5])) * np.minimum(1, t / .6) * np.minimum(1, (s - t) / .5) * .3 + band(noise(s), 90, 700) * (t / s) ** 1.5 * .9, .7)
s = .5; save('zap', band(noise(s), 900, 7000) * (slow(s, 110) > .45) * env(s, .004, .09) + band(noise(s), 120, 600) * env(s, .003, .06) * .5, .45)
s = .32; save('shoot', bell(140, s, .05) * .6 + band(noise(s), 700, 4200) * env(s, .012, .05) * .8, .5)
