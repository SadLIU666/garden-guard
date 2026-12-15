#!/usr/bin/env python3
# 花园守卫战 原创背景音乐生成器（纯 numpy 合成，可无缝循环）
# 每首曲子：和弦进行 + 种子随机旋律（动机重复）+ 低音 + 轻打击乐
import numpy as np, subprocess, os, sys
SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "music")
os.makedirs(OUT, exist_ok=True)

def mtof(m): return 440.0 * 2 ** ((m - 69) / 12.0)

def env(n, a, d, s, r, sus_len):
    a = max(1, int(a * SR)); d = max(1, int(d * SR)); r = max(1, int(r * SR))
    sl = max(0, int(sus_len * SR) - a - d)
    e = np.concatenate([np.linspace(0, 1, a), np.linspace(1, s, d), np.full(sl, s), np.linspace(s, 0, r)])
    return e[:n] if len(e) >= n else np.pad(e, (0, n - len(e)))

def tone(freq, dur, kind, vel=1.0):
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    if kind == "pad":
        w = sum(np.sin(2 * np.pi * freq * (1 + dt) * t + ph) / (k + 1) for k, (dt, ph) in enumerate([(0, 0), (0.004, 1.0), (-0.004, 2.0)]))
        w += 0.25 * np.sin(2 * np.pi * freq * 2 * t)
        e = env(n, 0.35, 0.3, 0.7, 0.9, dur)
        return w * e * 0.18 * vel
    if kind == "pluck":
        w = np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 6) + 0.25 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 9)
        e = np.exp(-t * 3.2) * np.minimum(1, t * 400)
        return w * e * 0.32 * vel
    if kind == "bell":
        mod = np.sin(2 * np.pi * freq * 3.5 * t) * 1.6 * np.exp(-t * 3)
        w = np.sin(2 * np.pi * freq * t + mod)
        e = np.exp(-t * 2.2) * np.minimum(1, t * 300)
        return w * e * 0.26 * vel
    if kind == "lead":
        vib = 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 2)
        ph = 2 * np.pi * np.cumsum(freq * (1 + vib)) / SR
        w = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)
        e = env(n, 0.02, 0.12, 0.65, 0.18, dur)
        return w * e * 0.22 * vel
    if kind == "square":
        ph = 2 * np.pi * freq * t
        w = np.sign(np.sin(ph)) * 0.6 + 0.4 * np.sin(ph)
        e = env(n, 0.005, 0.08, 0.5, 0.06, dur)
        return w * e * 0.12 * vel
    if kind == "bass":
        w = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t)
        e = env(n, 0.01, 0.2, 0.6, 0.12, dur)
        return w * e * 0.4 * vel
    raise ValueError(kind)

rng_noise = np.random.default_rng(7)
def drum(kind, vel=1.0):
    n = int(0.5 * SR); t = np.arange(n) / SR
    if kind == "kick":
        f = 110 * np.exp(-t * 18) + 42
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * 0.6 * vel
    if kind == "snare":
        nz = rng_noise.standard_normal(n)
        return (nz * 0.5 * np.exp(-t * 22) + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 18) * 0.4) * 0.35 * vel
    if kind == "hat":
        nz = rng_noise.standard_normal(n)
        nz = np.diff(nz, prepend=0)
        return nz * np.exp(-t * 70) * 0.12 * vel
    if kind == "shaker":
        nz = rng_noise.standard_normal(n)
        return np.diff(nz, prepend=0) * np.exp(-t * 40) * np.minimum(1, t * 200) * 0.07 * vel

MAJ = [0, 2, 4, 5, 7, 9, 11]
MIN = [0, 2, 3, 5, 7, 8, 10]
PENTA_MAJ = [0, 2, 4, 7, 9]
PENTA_MIN = [0, 3, 5, 7, 10]

def chord_notes(root, minor):
    return [root, root + (3 if minor else 4), root + 7]

def render(name, key, tempo, prog, minor, lead, seed, bars_per_chord=1, drums="soft", density=0.6, pad=True, arp="pluck", reps=2, swing=0.0):
    rng = np.random.default_rng(seed)
    beat = 60.0 / tempo
    bar = beat * 4
    reps = max(reps, int(np.ceil(44.0 / (len(prog) * bars_per_chord * bar))))
    nbars = len(prog) * bars_per_chord * reps
    total = nbars * bar
    N = int(total * SR)
    buf = np.zeros(N + int(3 * SR))
    def add(sig, t0):
        i = int(t0 * SR)
        buf[i:i + len(sig)] += sig[:max(0, len(buf) - i)]
    scale = PENTA_MIN if minor else PENTA_MAJ
    # 旋律动机：两小节的节奏 + 音高走向，A A' B A' 结构
    def make_motif():
        rhythm = []
        tpos = 0.0
        while tpos < 8:
            d = rng.choice([0.5, 0.5, 1.0, 1.0, 1.5, 2.0]) if density < 0.7 else rng.choice([0.5, 0.5, 0.5, 1.0, 1.0])
            if tpos + d > 8: d = 8 - tpos
            rest = rng.random() > density + 0.2
            rhythm.append((tpos, d, rest))
            tpos += d
        steps = [int(rng.integers(-2, 3)) for _ in rhythm]
        return rhythm, steps
    motifA = make_motif(); motifB = make_motif()
    for b in range(nbars):
        ci = (b // bars_per_chord) % len(prog)
        deg, cmin = prog[ci]
        root = key + deg
        t0 = b * bar
        cn = chord_notes(root, cmin)
        if b % bars_per_chord == 0:
            if pad:
                for m in cn:
                    add(tone(mtof(m + 48), bar * bars_per_chord, "pad"), t0)
            add(tone(mtof(root + 36), bar * bars_per_chord * 0.98, "bass", 0.9), t0)
        # 琶音
        if arp:
            pattern = [0, 1, 2, 1, 0, 2, 1, 2]
            for k in range(8):
                m = cn[pattern[k]] + 60 + (12 if k in (2, 5) else 0)
                sw = swing * beat * 0.5 if k % 2 == 1 else 0
                add(tone(mtof(m), beat * 0.45, arp, 0.55 if k % 2 else 0.75), t0 + k * beat * 0.5 + sw)
        # 低音节奏
        if drums != "none":
            add(tone(mtof(root + 36), beat * 0.4, "bass", 0.5), t0 + beat * 2.5)
        # 打击乐
        if drums == "soft":
            for k in range(4):
                add(drum("shaker", 0.8 if k % 2 else 0.5), t0 + k * beat + beat * 0.5)
            add(drum("kick", 0.6), t0); add(drum("kick", 0.45), t0 + beat * 2)
        elif drums == "drive":
            for k in range(8):
                add(drum("hat", 1.0 if k % 2 else 0.6), t0 + k * beat * 0.5)
            add(drum("kick"), t0); add(drum("kick", 0.8), t0 + beat * 1.5); add(drum("kick"), t0 + beat * 2)
            add(drum("snare"), t0 + beat); add(drum("snare"), t0 + beat * 3)
        elif drums == "boss":
            for k in range(8):
                add(drum("hat", 1.0), t0 + k * beat * 0.5)
            for k in range(4):
                add(drum("kick", 1.0), t0 + k * beat)
            add(drum("snare", 1.2), t0 + beat); add(drum("snare", 1.2), t0 + beat * 3)
            add(drum("snare", 0.6), t0 + beat * 3.5)
    # 旋律：每两小节一个乐句
    deg_pos = 2
    for phrase in range(nbars // 2):
        section = (phrase // 2) % 4
        rhythm, steps = motifB if section == 2 else motifA
        t_base = phrase * 2 * bar
        pos = deg_pos
        for i, (tp, d, rest) in enumerate(rhythm):
            pos = int(np.clip(pos + steps[i] + (1 if section == 1 and i == len(rhythm) - 1 else 0), 0, 9))
            if rest: continue
            b = phrase * 2 + int(tp // 4)
            ci = (b // bars_per_chord) % len(prog)
            deg, cmin = prog[ci]
            octv, idx = divmod(pos, len(scale))
            m = key + 72 + scale[idx] + 12 * octv - 12
            # 强拍落在和弦音上
            if tp % 2 == 0:
                cn = [(x - key) % 12 for x in chord_notes(key + deg, cmin)]
                while (m - key) % 12 not in cn:
                    m -= 1
            add(tone(mtof(m), d * beat * 0.9, lead, 0.9), t_base + tp * beat)
    # 循环：把尾巴叠回开头，保证无缝
    tail = buf[N:]
    out = buf[:N].copy()
    out[:len(tail)] += tail
    # 柔和的压缩和归一
    out = np.tanh(out * 1.4) / np.tanh(1.4)
    out /= max(1e-6, np.max(np.abs(out))) / 0.8
    wav = os.path.join("/tmp", name + ".wav")
    import wave
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((out * 32767).astype(np.int16).tobytes())
    ogg = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg], check=True)
    print(name, round(total, 1), "s", os.path.getsize(ogg) // 1024, "KB")

TRACKS = {
    # 名称: key, tempo, 和弦进行(度数, 是否小调), 小调, 旋律音色, 种子, 其它
    "title":   dict(key=60, tempo=92,  prog=[(0, 0), (9, 1), (5, 0), (7, 0)], minor=False, lead="bell", seed=11, bars_per_chord=2, drums="soft", density=0.5),
    "ch1":     dict(key=62, tempo=104, prog=[(0, 0), (5, 0), (9, 1), (7, 0)], minor=False, lead="lead", seed=21, drums="soft", density=0.6),
    "ch2":     dict(key=65, tempo=112, prog=[(0, 0), (7, 0), (9, 1), (4, 1), (5, 0), (0, 0), (5, 0), (7, 0)], minor=False, lead="square", seed=32, drums="drive", density=0.65, swing=0.3),
    "ch3":     dict(key=57, tempo=96,  prog=[(0, 1), (8, 0), (3, 0), (10, 0)], minor=True, lead="lead", seed=43, drums="soft", density=0.55, arp="bell"),
    "ch4":     dict(key=64, tempo=84,  prog=[(0, 1), (5, 1), (8, 0), (7, 0)], minor=True, lead="bell", seed=54, bars_per_chord=2, drums="soft", density=0.45, arp="pluck"),
    "ch5":     dict(key=55, tempo=120, prog=[(0, 1), (10, 0), (8, 0), (7, 0)], minor=True, lead="square", seed=65, drums="drive", density=0.7),
    "boss":    dict(key=52, tempo=138, prog=[(0, 1), (1, 0), (0, 1), (10, 0), (8, 0), (7, 0), (8, 0), (7, 0)], minor=True, lead="square", seed=76, drums="boss", density=0.75),
    "endless": dict(key=60, tempo=128, prog=[(0, 1), (8, 0), (10, 0), (7, 0)], minor=True, lead="lead", seed=87, drums="drive", density=0.7, arp="square"),
}
only = sys.argv[1:]
for k, v in TRACKS.items():
    if only and k not in only: continue
    render(k, **v)
