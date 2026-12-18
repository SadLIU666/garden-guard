#!/usr/bin/env python3
# 花园守卫战 背景音乐 v2：先用规则作曲写成 MIDI，再用 FluidSynth + FluidR3_GM 音色库渲染
# （柔和的木吉他、马林巴、拨弦、长笛、钢片琴、钢琴等），最后低通 + 响度标准化 + 无缝循环。
# 依赖：mido numpy scipy pyloudnorm、fluidsynth、fluid-soundfont-gm、ffmpeg
import mido, random, os, subprocess, numpy as np, json, sys
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
import pyloudnorm as pyln

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "music")
WORK = "/tmp/gg-music"
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
SR = 44100
TPB = 480
os.makedirs(WORK, exist_ok=True)

NOTE = {"C#": 1, "F#": 6, "G#": 8, "C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}
QUAL = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "maj7": [0, 4, 7, 11], "m7": [0, 3, 7, 10], "sus4": [0, 5, 7], "add9": [0, 4, 7, 14], "dim": [0, 3, 6]}

def chord(name):
    root = name[:2] if len(name) > 1 and name[1] in "b#" else name[:1]
    q = name[len(root):]
    return NOTE[root], QUAL[q]

# 曲目设定：调式、速度、和弦（每小节一个，A 段 + B 段）、配器（GM 音色号）
TRACKS = {
  "title":   dict(key="G", scale="major", bpm=92, seed=11,
                  A=["G", "D", "Em", "C", "G", "D", "C", "D"], B=["Em", "C", "G", "D", "Em", "C", "Am7", "D"],
                  mel=73, mel_oct=72, arp=24, pad=48, bass=32, counter=12, drums="soft", swing=0.0),
  "ch1":     dict(key="C", scale="major", bpm=100, seed=21,
                  A=["C", "G", "Am", "F", "C", "G", "F", "G"], B=["F", "G", "Em", "Am", "F", "G", "C", "G"],
                  mel=12, mel_oct=72, arp=24, pad=None, bass=32, counter=45, drums="shaker", swing=0.0),
  "ch2":     dict(key="F", scale="major", bpm=104, seed=31,
                  A=["F", "C", "Dm", "Bb", "F", "C", "Bb", "C"], B=["Bb", "C", "Am", "Dm", "Gm7", "C", "F", "C"],
                  mel=73, mel_oct=72, arp=46, pad=None, bass=32, counter=11, drums="shaker", swing=0.12),
  "ch3":     dict(key="D", scale="dorian", bpm=90, seed=41,
                  A=["Dm", "C", "Dm", "G", "Dm", "C", "Bb", "A"], B=["Bb", "C", "Dm", "Am", "Bb", "C", "G", "A"],
                  mel=73, mel_oct=67, arp=46, pad=49, bass=32, counter=24, drums="soft", swing=0.0),
  "ch4":     dict(key="Eb", scale="major", bpm=80, seed=51,
                  A=["Ebmaj7", "Cm7", "Abmaj7", "Bb", "Ebmaj7", "Cm7", "Ab", "Bb"], B=["Ab", "Bb", "Gm", "Cm", "Ab", "Bb", "Eb", "Bb"],
                  mel=8, mel_oct=67, arp=46, pad=89, bass=32, counter=0, drums="none", swing=0.0),
  "ch5":     dict(key="D", scale="minor", bpm=108, seed=61,
                  A=["Dm", "Bb", "C", "Dm", "Dm", "Bb", "Gm", "A"], B=["Gm", "Dm", "Bb", "A", "Gm", "Dm", "Bb", "A"],
                  mel=68, mel_oct=67, arp=45, pad=48, bass=32, counter=60, drums="march", swing=0.0),
  "ch6":     dict(key="A", scale="major", bpm=96, seed=91,
                  A=["A", "E", "F#m", "D", "A", "E", "D", "E"], B=["D", "E", "C#m", "F#m", "Bm7", "E", "A", "E"],
                  mel=75, mel_oct=72, arp=46, pad=None, bass=32, counter=11, drums="shaker", swing=0.08),
  "ch7":     dict(key="B", scale="minor", bpm=84, seed=101,
                  A=["Bm", "G", "A", "F#m", "Bm", "G", "Em", "F#"], B=["G", "A", "Bm", "Em", "G", "A", "Em", "F#"],
                  mel=77, mel_oct=67, arp=46, pad=89, bass=32, counter=107, drums="soft", swing=0.0),
  "ch8":     dict(key="Bb", scale="mixolydian", bpm=112, seed=111,
                  A=["Bb", "Ab", "Eb", "Bb", "Bb", "Ab", "Eb", "F"], B=["Eb", "F", "Gm", "Cm7", "Eb", "F", "Ab", "F"],
                  mel=71, mel_oct=72, arp=24, pad=None, bass=33, counter=12, drums="march", swing=0.1),
  "ch9":     dict(key="E", scale="major", bpm=88, seed=121,
                  A=["Emaj7", "C#m7", "Amaj7", "B", "Emaj7", "C#m7", "A", "B"], B=["A", "B", "G#m", "C#m", "A", "B", "E", "B"],
                  mel=10, mel_oct=72, arp=8, pad=89, bass=32, counter=14, drums="none", swing=0.0),
  "ch10":    dict(key="C", scale="minor", bpm=100, seed=131,
                  A=["Cm", "Ab", "Bb", "Cm", "Cm", "Ab", "Fm", "G"], B=["Fm", "Cm", "Ab", "G", "Fm", "Cm", "Ab", "G"],
                  mel=71, mel_oct=67, arp=45, pad=48, bass=32, counter=58, drums="march", swing=0.0),
  "fun":     dict(key="G", scale="major", bpm=116, seed=141,
                  A=["G", "Em", "C", "D", "G", "Em", "Am7", "D"], B=["C", "D", "Bm", "Em", "C", "D", "G", "D"],
                  mel=12, mel_oct=72, arp=24, pad=None, bass=32, counter=73, drums="shaker", swing=0.12),
  "rhythm":  dict(key="C", scale="major", bpm=100, seed=151,
                  A=["C", "Am", "F", "G", "C", "Am", "F", "G"], B=["F", "G", "Em", "Am", "F", "G", "C", "G"],
                  mel=11, mel_oct=72, arp=46, pad=None, bass=32, counter=12, drums="march", swing=0.0),
  "boss":    dict(key="E", scale="minor", bpm=124, seed=71,
                  A=["Em", "C", "D", "Em", "Em", "C", "Am", "B"], B=["C", "D", "Em", "Em", "Am", "C", "B", "B"],
                  mel=60, mel_oct=64, arp=45, pad=48, bass=32, counter=47, drums="boss", swing=0.0),
  "ch11":    dict(key="A", scale="minor", bpm=86, seed=161,
                  A=["Am7", "Fmaj7", "C", "G", "Am7", "Fmaj7", "Dm7", "E"], B=["Fmaj7", "G", "Em", "Am", "Dm7", "G", "Am", "E"],
                  mel=8, mel_oct=72, arp=46, pad=89, bass=32, counter=73, drums="soft", swing=0.0),
  "ch12":    dict(key="G", scale="major", bpm=102, seed=171,
                  A=["G", "C", "D", "G", "G", "Em", "C", "D"], B=["C", "D", "Bm", "Em", "C", "Am7", "D", "G"],
                  mel=12, mel_oct=72, arp=24, pad=49, bass=32, counter=79, drums="shaker", swing=0.1),
  "ch13":    dict(key="F", scale="major", bpm=98, seed=181,
                  A=["Fmaj7", "G", "Em", "Am", "Dm7", "G", "C", "C"], B=["Bb", "C", "Am", "Dm", "Gm7", "C", "F", "C"],
                  mel=0, mel_oct=72, arp=46, pad=48, bass=32, counter=60, drums="soft", swing=0.0),
  "boss2":   dict(key="D", scale="minor", bpm=128, seed=191,
                  A=["Dm", "Bb", "C", "Dm", "Dm", "Gm", "Bb", "A"], B=["Bb", "C", "Dm", "Dm", "Gm", "Bb", "A", "A"],
                  mel=60, mel_oct=64, arp=45, pad=48, bass=32, counter=42, drums="boss", swing=0.0),
  "endless": dict(key="G", scale="mixolydian", bpm=112, seed=81,
                  A=["G", "F", "C", "G", "G", "F", "C", "D"], B=["C", "D", "G", "Em", "C", "D", "F", "D"],
                  mel=12, mel_oct=72, arp=24, pad=None, bass=32, counter=73, drums="shaker", swing=0.1),
}
SCALES = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10], "mixolydian": [0, 2, 4, 5, 7, 9, 10]}
RHYTHMS = [  # 一小节 4 拍内的旋律节奏（单位：拍）
    [1, 1, 1, 1], [1.5, 0.5, 1, 1], [1, 0.5, 0.5, 2], [2, 1, 1], [0.5, 0.5, 1, 2], [1, 1, 2], [1.5, 0.5, 2], [0.5, 0.5, 0.5, 0.5, 2], [3, 1], [4]]

def scale_notes(cfg, lo, hi):
    k = NOTE[cfg["key"]]; sc = SCALES[cfg["scale"]]
    return [n for n in range(lo, hi + 1) if (n - k) % 12 in sc]

def chord_tones(name, lo, hi):
    r, q = chord(name)
    pcs = {(r + i) % 12 for i in q}
    return [n for n in range(lo, hi + 1) if n % 12 in pcs]

def nearest(cands, x):
    return min(cands, key=lambda n: (abs(n - x), n))

def make_phrase(cfg, chords, rng, start, motif=None):
    """4 小节乐句：返回 [(beat, dur, note)]，强拍落和弦音，弱拍走音阶。"""
    lo, hi = cfg["mel_oct"] - 3, cfg["mel_oct"] + 12
    sc = scale_notes(cfg, lo, hi)
    out = []; prev = start
    rh = motif["rh"] if motif else [rng.choice(RHYTHMS[:8]) for _ in range(3)] + [rng.choice([[2, 2], [3, 1], [4], [2, 1, 1]])]
    for bar in range(4):
        t = 0.0
        ct = chord_tones(chords[bar], lo, hi)
        for i, d in enumerate(rh[bar]):
            strong = (t % 2 == 0)
            if motif and bar < 2 and i < len(motif["iv"][bar]):
                # 变化重复：沿用动机的音程走向，再贴到当前和弦
                cand = prev + motif["iv"][bar][i]
                n = nearest(ct, cand) if strong else nearest(sc, cand)
            elif strong:
                opts = sorted(ct, key=lambda n: abs(n - prev))[:3]
                n = rng.choice(opts[:2]) if abs(opts[0] - prev) < 1 else opts[0] if rng.random() < 0.6 else rng.choice(opts)
            else:
                idx = sc.index(nearest(sc, prev))
                step = rng.choice([-1, 1, 1, -1, 2, -2])
                n = sc[max(0, min(len(sc) - 1, idx + step))]
            if bar == 3 and i == len(rh[bar]) - 1:
                n = nearest(ct, prev)
            out.append((bar * 4 + t, d, n)); prev = n; t += d
    ivs = [[0] + [b[2] - a[2] for a, b in zip(seg, seg[1:])] for seg in ([o for o in out if int(o[0] // 4) == k] for k in range(4))]
    return out, {"rh": rh, "iv": ivs}

def build(name, cfg):
    rng = random.Random(cfg["seed"])
    bpm = cfg["bpm"]; beat_s = 60.0 / bpm
    prog = cfg["A"] + cfg["B"]
    bars = len(prog)
    # 至少 ~48 秒：不够就整段重复
    reps = 1
    while bars * reps * 4 * beat_s < 46:
        reps += 1
    events = []  # (beat, ch, note, vel, dur)
    def add(ch, beat, note, vel, dur):
        events.append((beat, ch, note, vel, dur))
    for rep in range(reps):
        base = rep * bars * 4
        # 旋律：A 段 a a'，B 段 b a''
        start = cfg["mel_oct"] + 4
        p1, motif = make_phrase(cfg, prog[0:4], rng, start)
        p2, _ = make_phrase(cfg, prog[4:8], rng, p1[-1][2], motif)
        p3, m3 = make_phrase(cfg, prog[8:12], rng, p2[-1][2])
        p4, _ = make_phrase(cfg, prog[12:16], rng, p3[-1][2], motif)
        mel = [(b, d, n) for b, d, n in p1] + [(b + 16, d, n) for b, d, n in p2] + [(b + 32, d, n) for b, d, n in p3] + [(b + 48, d, n) for b, d, n in p4]
        if rep % 2 == 1:
            mel = [(b, d, n - 12 if n > cfg["mel_oct"] + 7 else n) for b, d, n in mel]
        for b, d, n in mel:
            sw = cfg["swing"] if (b % 1) == 0.5 else 0
            add(0, base + b + sw, n, 72 + rng.randint(-6, 6) + (6 if b % 4 == 0 else 0), d * 0.92)
        for bi, cname in enumerate(prog):
            r, q = chord(cname)
            bb = base + bi * 4
            root = 36 + ((r - 36) % 12)
            if root > 43: root -= 12
            # 低音：根音 + 五音
            bass_pat = [(0, 1.5, root), (2, 1, root + 7), (3, 1, root + 12 if cfg["bpm"] < 100 else root)] if cfg["drums"] not in ("boss", "march") else [(0, 0.5, root), (0.5, 0.5, root), (1, 0.5, root + 12), (1.5, 0.5, root), (2, 0.5, root), (2.5, 0.5, root + 7), (3, 0.5, root), (3.5, 0.5, root + 12)]
            for t, d, n in bass_pat:
                add(2, bb + t, n, 70 if t == 0 else 58, d * 0.9)
            # 伴奏琶音（吉他/竖琴/拨弦），中音区
            tones = sorted({48 + ((r + i) % 12) for i in q} | {60 + ((r + q[1]) % 12)})
            tones = [n if n >= 52 else n + 12 for n in tones]
            tones = sorted(tones)
            pat = [0, 1, 2, 1, 3 % len(tones), 1, 2, 1] if len(tones) >= 3 else [0, 1] * 4
            step = 0.5
            for k in range(8):
                add(1, bb + k * step, tones[pat[k] % len(tones)], 52 + (8 if k % 4 == 0 else 0) + rng.randint(-4, 4), 0.9)
            # 垫底和声（弦乐/暖垫），整小节长音
            if cfg["pad"] is not None:
                for i in q[:3]:
                    add(3, bb, 55 + ((r + i - 55) % 12), 38, 3.9)
            # 对位：每两小节一句简单的应答
            if cfg["counter"] is not None and bi % 2 == 1:
                ct = chord_tones(cname, 64, 79)
                c0 = rng.choice(ct)
                for j, (t, d) in enumerate([(2, 0.5), (2.5, 0.5), (3, 1)]):
                    add(4, bb + t, nearest(ct, c0 + [0, 2, -1][j]), 48, d * 0.9)
            # 打击乐（GM 鼓：10 通道），都很轻
            dr = cfg["drums"]
            if dr == "shaker":
                for k in range(8):
                    add(9, bb + k * 0.5, 70, 34 + (10 if k % 2 == 0 else 0), 0.2)
                add(9, bb, 36, 50, 0.3); add(9, bb + 2, 37, 40, 0.2)
                if bi % 2 == 1: add(9, bb + 3.5, 37, 30, 0.2)
            elif dr == "soft":
                add(9, bb, 36, 40, 0.3); add(9, bb + 2, 37, 32, 0.2)
                for k in range(4): add(9, bb + k + 0.5, 70, 26, 0.2)
            elif dr == "march":
                add(9, bb, 36, 60, 0.3); add(9, bb + 2, 36, 50, 0.3)
                for k in range(8): add(9, bb + k * 0.5, 38 if k in (2, 6) else 70, 46 if k in (2, 6) else 28, 0.2)
            elif dr == "boss":
                add(9, bb, 36, 70, 0.3); add(9, bb + 1.5, 36, 55, 0.3); add(9, bb + 2, 38, 55, 0.3); add(9, bb + 3, 36, 60, 0.3)
                for k in range(8): add(9, bb + k * 0.5, 42, 30, 0.1)
                if bi % 4 == 3:
                    for k, n in enumerate([50, 47, 45, 43]): add(9, bb + 2 + k * 0.5, n, 60, 0.3)
    total_beats = bars * reps * 4
    # 写两遍（第二遍取出来做无缝循环：第一遍的混响尾巴会自然叠进开头）
    mid = mido.MidiFile(ticks_per_beat=TPB)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(bpm), time=0))
    progs = {0: cfg["mel"], 1: cfg["arp"], 2: cfg["bass"], 3: cfg["pad"] or 0, 4: cfg["counter"] or 0}
    vols = {0: 92, 1: 72, 2: 88, 3: 50, 4: 60, 9: 70}
    for ch, pg in progs.items():
        tr.append(mido.Message("program_change", channel=ch, program=pg, time=0))
    for ch, v in vols.items():
        tr.append(mido.Message("control_change", channel=ch, control=7, value=v, time=0))
        tr.append(mido.Message("control_change", channel=ch, control=91, value=50, time=0))  # 混响
        tr.append(mido.Message("control_change", channel=ch, control=93, value=12, time=0))
        tr.append(mido.Message("control_change", channel=ch, control=10, value={0: 64, 1: 44, 2: 64, 3: 84, 4: 90, 9: 64}[ch], time=0))
    msgs = []
    for loop in range(2):
        for (b, ch, n, v, d) in events:
            bt = b + loop * total_beats
            msgs.append((bt, 1, mido.Message("note_on", channel=ch, note=int(n), velocity=max(1, min(127, int(v))))))
            msgs.append((bt + d, 0, mido.Message("note_off", channel=ch, note=int(n), velocity=0)))
    msgs.sort(key=lambda x: (x[0], x[1]))
    last = 0
    for bt, _, m in msgs:
        tk = int(round(bt * TPB)); m.time = max(0, tk - last); last = max(last, tk); tr.append(m)
    tr.append(mido.MetaMessage("end_of_track", time=TPB * 8))
    mp = os.path.join(WORK, name + ".mid"); mid.save(mp)
    return mp, total_beats * 60.0 / bpm

def render(name, mp, loop_s):
    wav = os.path.join(WORK, name + ".wav")
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", str(SR), "-R", "1", "-C", "1", "-F", wav, SF2, mp], check=True)
    sr, x = wavfile.read(wav)
    x = x.astype(np.float64) / 32768.0
    L = int(round(loop_s * sr))
    # 柔化：6.5 kHz 低通 + 去掉 40 Hz 以下（对整段滤波再截取第二遍，循环点前后状态一致）
    x = sosfilt(butter(4, 6500, "low", fs=sr, output="sos"), x, axis=0)
    x = sosfilt(butter(2, 40, "high", fs=sr, output="sos"), x, axis=0)
    seg = x[L:2 * L].copy()
    meter = pyln.Meter(sr)
    lufs = meter.integrated_loudness(seg)
    target = -18.0 if name != "boss" else -17.0
    seg = pyln.normalize.loudness(seg, lufs, target)
    peak = np.max(np.abs(seg))
    if peak > 0.89:
        seg *= 0.89 / peak
    fin = os.path.join(WORK, name + "_loop.wav")
    wavfile.write(fin, sr, (seg * 32767).astype(np.int16))
    ogg = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", fin, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    return dict(name=name, seconds=round(len(seg) / sr, 1), lufs_in=round(lufs, 1), lufs=round(meter.integrated_loudness(seg), 1), peak=round(float(np.max(np.abs(seg))), 2))

if __name__ == "__main__":
    names = sys.argv[1:] or list(TRACKS)
    res = []
    for n in names:
        mp, loop_s = build(n, TRACKS[n])
        res.append(render(n, mp, loop_s))
        print(res[-1], flush=True)
    json.dump(res, open(os.path.join(WORK, "stats.json"), "w"), ensure_ascii=False, indent=1)
