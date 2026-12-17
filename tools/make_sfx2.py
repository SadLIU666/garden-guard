#!/usr/bin/env python3
# 花园守卫战 音效 v2：柔和的“拟音 + 乐器”音效
# - 乐器部分用 FluidSynth + FluidR3_GM（马林巴、拨弦、钢片琴、竖琴、定音鼓、木鱼……）渲染单音
# - 拟音部分（嗖嗖声、水声、泥土、噼啪声）用 numpy 带通噪声合成
# - 全部 6.5 kHz 低通、去掉尖锐高频，按“短时响度”统一音量，游戏里再按表微调
import numpy as np, os, subprocess, mido, json
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "sfx")
WORK = "/tmp/gg-sfx"
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
os.makedirs(WORK, exist_ok=True)
rng = np.random.default_rng(7)

def T(d): return np.arange(int(d * SR)) / SR
def bp(x, lo, hi, order=2): return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)
def lp(x, f, order=2): return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)
def hp(x, f, order=2): return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)
def noise(d): return rng.standard_normal(int(d * SR))
def adsr(n, a=0.005, decay=0.1, curve=1.0):
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / max(decay, 1e-4)) ** curve
    return e
def sweep_sine(f0, f1, d, shape="exp"):
    t = T(d); k = t / d
    f = f0 * (f1 / f0) ** k if shape == "exp" else f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def mix(*parts):
    n = max(len(p) for p in parts); o = np.zeros(n)
    for p in parts: o[:len(p)] += p
    return o
def at(x, t):  # 延迟 t 秒
    return np.concatenate([np.zeros(int(t * SR)), x])
def whoosh(d, lo=300, hi=2500, up=True, amp=1.0):
    # 中心频率滑动的带通噪声：分段滤波再交叉淡化
    n = int(d * SR); x = noise(d); out = np.zeros(n); segs = 10; L = n // segs
    for i in range(segs):
        c = lo * (hi / lo) ** ((i / (segs - 1)) if up else (1 - i / (segs - 1)))
        y = bp(x, max(60, c * 0.6), min(9000, c * 1.6))
        w = np.zeros(n); s0 = max(0, i * L - L // 2); s1 = min(n, (i + 1) * L + L // 2)
        w[s0:s1] = np.hanning(s1 - s0)
        out += y * w
    env = np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5
    return out * env * amp
def crackle(d, density=300, f=2500):
    n = int(d * SR); x = np.zeros(n)
    idx = rng.integers(0, n, int(density * d)); x[idx] = rng.uniform(-1, 1, len(idx))
    return lp(hp(x, 600), f) * 6
def thud(f0=90, d=0.25, amp=1.0):
    t = T(d); s = sweep_sine(f0 * 1.8, f0, d) * np.exp(-t / (d * 0.3))
    return (s + 0.4 * lp(noise(d), 400) * np.exp(-t / 0.03)) * amp
def blub(f0=300, f1=900, d=0.12):
    t = T(d); return sweep_sine(f0, f1, d) * np.sin(np.pi * np.minimum(1, t / d)) ** 0.7

# ---------- GM 乐器单音（FluidSynth 渲染，带缓存）----------
_gm_cache = {}
def gm(prog, notes, dur=0.6, vel=90, drum=False, gap=0.0, tail=0.8):
    key = (prog, tuple(notes) if isinstance(notes, (list, tuple)) else notes, dur, vel, drum, gap)
    if key in _gm_cache: return _gm_cache[key].copy()
    if not isinstance(notes, (list, tuple)): notes = [notes]
    mid = mido.MidiFile(ticks_per_beat=480); tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage("set_tempo", tempo=500000, time=0))  # 120bpm: 1 拍 = 0.5 秒
    ch = 9 if drum else 0
    if not drum: tr.append(mido.Message("program_change", channel=0, program=prog, time=0))
    tr.append(mido.Message("control_change", channel=ch, control=91, value=30, time=0))
    ev = []
    for i, n in enumerate(notes):
        on = i * gap; ev.append((on, mido.Message("note_on", channel=ch, note=n, velocity=vel)))
        ev.append((on + dur, mido.Message("note_off", channel=ch, note=n, velocity=0)))
    ev.sort(key=lambda e: e[0]); last = 0
    for tsec, m in ev:
        tk = int(tsec * 960); m.time = tk - last; last = tk; tr.append(m)
    tr.append(mido.MetaMessage("end_of_track", time=int(tail * 960)))
    mp = os.path.join(WORK, "gm.mid"); wp = os.path.join(WORK, "gm.wav"); mid.save(mp)
    subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.8", "-r", str(SR), "-F", wp, SF2, mp], check=True)
    sr, x = wavfile.read(wp); x = x.astype(np.float64).mean(axis=1) / 32768.0
    nz = np.nonzero(np.abs(x) > 1e-4)[0]
    x = x[nz[0]:] if len(nz) else x
    _gm_cache[key] = x
    return x.copy()

def fin(x, d=None, fade=0.03, cut=6500):
    if d: x = x[:int(d * SR)]
    x = lp(x, cut, 4); x = hp(x, 45)
    n = len(x); f = min(int(fade * SR), n // 2)
    x[-f:] *= np.linspace(1, 0, f); x[:64] *= np.linspace(0, 1, 64)
    # 短时响度（50ms RMS 最大值）统一到 -14 dBFS，峰值不超过 -1 dB
    w = int(0.05 * SR); r = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "same")).max() + 1e-9
    x = x * (10 ** (-14 / 20) / r)
    pk = np.abs(x).max()
    if pk > 0.89: x *= 0.89 / pk
    return x

S = {}
# ===== 植物：发射 / 释放 =====
S["shoot_seed"] = fin(mix(blub(220, 520, 0.07) * 0.6, bp(noise(0.08), 500, 1800) * adsr(int(0.08 * SR), 0.002, 0.02) * 0.8, gm(108, 67, 0.1, 70) * 0.35), 0.25)
S["shoot_ice"] = fin(mix(whoosh(0.18, 800, 2600, True, 0.7), gm(8, 79, 0.2, 60) * 0.45), 0.5)
S["shoot_spore"] = fin(mix(bp(noise(0.12), 250, 1200) * adsr(int(0.12 * SR), 0.004, 0.04), blub(180, 360, 0.08) * 0.5), 0.2)
S["shoot_needle"] = fin(mix(whoosh(0.16, 600, 3000, True, 1.0), gm(45, 74, 0.1, 70) * 0.3), 0.3)
S["shoot_bubble"] = fin(mix(blub(260, 760, 0.1), at(blub(340, 900, 0.08) * 0.6, 0.05)), 0.25)
S["shoot_spine"] = fin(mix(whoosh(0.12, 900, 3200, True, 0.9), gm(45, 79, 0.08, 64) * 0.3), 0.25)
S["lob"] = fin(mix(gm(115, 64, 0.1, 80) * 0.7, at(whoosh(0.25, 400, 1400, True, 0.5), 0.02)), 0.35)
S["lash"] = fin(mix(whoosh(0.2, 300, 2400, True, 1.2), at(bp(noise(0.03), 800, 3000) * 0.8, 0.17)), 0.3)
S["zap"] = fin(mix(crackle(0.22, 500, 3200) * np.exp(-T(0.22) / 0.1), gm(11, [76, 83], 0.2, 70, gap=0.04) * 0.45), 0.5, cut=4500)
S["bees"] = fin(mix(*[np.sin(2 * np.pi * (190 + 12 * k) * T(0.6) + 3 * np.sin(2 * np.pi * 31 * T(0.6))) * adsr(int(0.6 * SR), 0.06, 0.25) * 0.4 for k in range(3)]), 0.6, cut=3000)
S["chili_fuse"] = fin(mix(crackle(0.5, 220, 2500) * 0.6, lp(noise(0.5), 1200) * 0.15 * np.linspace(0.3, 1, int(0.5 * SR))), 0.5)
S["boom"] = fin(mix(thud(55, 0.9, 1.4), lp(noise(1.0), 900) * np.exp(-T(1.0) / 0.25) * 0.9, at(crackle(0.6, 120, 2000) * np.exp(-T(0.6) / 0.25) * 0.5, 0.05), gm(47, 41, 0.5, 100, tail=1.0) * 0.6), 1.2)
S["boom_small"] = fin(mix(thud(80, 0.5, 1.2), lp(noise(0.5), 1100) * np.exp(-T(0.5) / 0.12) * 0.8, bp(noise(0.25), 400, 1500) * np.exp(-T(0.25) / 0.05) * 0.5), 0.6)
S["berry_arm"] = fin(mix(blub(200, 520, 0.12), gm(13, 72, 0.12, 60) * 0.35), 0.3)
S["stomp"] = fin(mix(gm(116, 45, 0.4, 100) * 0.9, thud(70, 0.4, 0.8), lp(noise(0.35), 600) * np.exp(-T(0.35) / 0.08) * 0.5), 0.6)
S["heal"] = fin(gm(46, [67, 71, 74, 79], 0.5, 64, gap=0.06), 0.9)
S["mint"] = fin(mix(whoosh(0.5, 400, 1100, True, 0.4), gm(88, [72, 76], 0.5, 50, gap=0.1) * 0.5), 0.8)
S["dew_make"] = fin(gm(108, [79, 84], 0.25, 64, gap=0.08), 0.6)
S["collect"] = fin(gm(12, [76, 81], 0.25, 82, gap=0.07), 0.55)
S["plant"] = fin(mix(thud(110, 0.18, 0.9), bp(noise(0.18), 300, 1500) * adsr(int(0.18 * SR), 0.003, 0.05) * 0.8, at(gm(12, 60, 0.15, 60) * 0.25, 0.03)), 0.4)
S["shovel"] = fin(mix(bp(noise(0.25), 400, 2200) * adsr(int(0.25 * SR), 0.01, 0.08), at(thud(140, 0.12, 0.5), 0.05)), 0.35)
S["mower"] = fin(mix(whoosh(0.7, 200, 900, True, 1.0), lp(noise(0.8), 500) * np.sin(np.pi * np.linspace(0, 1, int(0.8 * SR))) * 0.5, at(bp(noise(0.4), 600, 2500) * np.exp(-T(0.4) / 0.12) * 0.6, 0.1)), 0.9)
S["wilt"] = fin(gm(45, [64, 60, 55], 0.2, 70, gap=0.09), 0.6)
# ===== 命中（按伤害类型）=====
S["hit_thorn"] = fin(mix(gm(115, 72, 0.05, 70) * 0.6, bp(noise(0.05), 700, 2500) * adsr(int(0.05 * SR), 0.001, 0.012) * 0.7), 0.15)
S["hit_ice"] = fin(mix(gm(8, 79, 0.12, 60) * 0.5, bp(noise(0.08), 1000, 3000) * adsr(int(0.08 * SR), 0.001, 0.02) * 0.6), 0.35, cut=4200)
S["hit_fire"] = fin(mix(lp(noise(0.3), 1500) * adsr(int(0.3 * SR), 0.01, 0.1), crackle(0.3, 200, 2500) * 0.4), 0.35)
S["hit_elec"] = fin(crackle(0.14, 700, 3500) * np.exp(-T(0.14) / 0.05), 0.2, cut=4000)
S["hit_water"] = fin(mix(blub(700, 260, 0.08), bp(noise(0.1), 600, 2500) * adsr(int(0.1 * SR), 0.002, 0.03) * 0.6), 0.2)
S["hit_blunt"] = fin(mix(thud(120, 0.14, 1.0), gm(115, 52, 0.08, 70) * 0.4), 0.2)
S["hit_whip"] = fin(mix(bp(noise(0.06), 900, 3200) * adsr(int(0.06 * SR), 0.001, 0.015), thud(160, 0.08, 0.4)), 0.15)
S["hit_sting"] = fin(mix(bp(noise(0.04), 1200, 3500) * adsr(int(0.04 * SR), 0.001, 0.01), gm(45, 79, 0.05, 50) * 0.3), 0.12, cut=4500)
S["hit_soft"] = fin(mix(bp(noise(0.07), 300, 1200) * adsr(int(0.07 * SR), 0.002, 0.02), thud(180, 0.06, 0.3)), 0.15)
S["hit_pierce"] = fin(mix(bp(noise(0.05), 1000, 3000) * adsr(int(0.05 * SR), 0.001, 0.012), gm(115, 76, 0.05, 60) * 0.45), 0.15)
# ===== 害虫 =====
S["chomp"] = fin(mix(*[at(bp(noise(0.05), 250, 1100) * adsr(int(0.05 * SR), 0.003, 0.015), k * 0.09) for k in range(2)]), 0.25)
S["die"] = fin(mix(bp(noise(0.25), 400, 2000) * adsr(int(0.25 * SR), 0.005, 0.07), gm(45, [67, 60], 0.12, 64, gap=0.07) * 0.5), 0.4)
S["die_big"] = fin(mix(thud(70, 0.4, 0.9), bp(noise(0.45), 300, 1600) * adsr(int(0.45 * SR), 0.01, 0.15), gm(45, [62, 55, 50], 0.15, 70, gap=0.08) * 0.5), 0.7)
S["split"] = fin(mix(blub(500, 180, 0.12), at(blub(450, 200, 0.1), 0.06)), 0.3)
S["clink"] = fin(mix(gm(9, 76, 0.15, 64) * 0.55, bp(noise(0.04), 1500, 4000) * adsr(int(0.04 * SR), 0.001, 0.01) * 0.4), 0.4, cut=4200)
S["shield_break"] = fin(mix(bp(noise(0.4), 800, 3500) * adsr(int(0.4 * SR), 0.002, 0.08), gm(9, [79, 72, 67], 0.12, 70, gap=0.05) * 0.5, thud(150, 0.15, 0.5)), 0.6)
S["umbrella"] = fin(mix(thud(200, 0.1, 0.6), bp(noise(0.12), 300, 1200) * adsr(int(0.12 * SR), 0.002, 0.03) * 0.7), 0.2)
S["web_spit"] = fin(mix(whoosh(0.16, 500, 1600, True, 0.8), blub(300, 160, 0.08) * 0.4), 0.25)
S["web_land"] = fin(mix(bp(noise(0.2), 400, 1500) * adsr(int(0.2 * SR), 0.005, 0.06), blub(240, 140, 0.12) * 0.4), 0.3)
S["trap"] = fin(mix(blub(200, 600, 0.2), at(blub(300, 800, 0.15) * 0.7, 0.08), gm(11, 72, 0.2, 50) * 0.3), 0.45)
S["bubble_pop"] = fin(mix(blub(900, 350, 0.05), bp(noise(0.04), 800, 3000) * adsr(int(0.04 * SR), 0.001, 0.008) * 0.5), 0.12)
S["pill_roll"] = fin(mix(lp(noise(0.5), 300) * np.sin(np.pi * np.linspace(0, 1, int(0.5 * SR))) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * T(0.5))), thud(140, 0.1, 0.4)), 0.55)
S["pill_bump"] = fin(mix(thud(130, 0.15, 0.9), gm(115, 55, 0.06, 64) * 0.4), 0.25)
S["hop"] = fin(mix(whoosh(0.15, 400, 1500, True, 0.6), blub(220, 440, 0.1) * 0.4), 0.25)
S["flutter"] = fin(bp(noise(0.35), 300, 1400) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 22 * T(0.35)))) * np.sin(np.pi * np.linspace(0, 1, int(0.35 * SR))), 0.4, cut=2500)
S["dragonfly"] = fin(bp(noise(0.5), 200, 900) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 35 * T(0.5)))) * np.sin(np.pi * np.linspace(0, 1, int(0.5 * SR))), 0.5, cut=2000)
S["medic"] = fin(gm(46, [62, 66, 69], 0.4, 55, gap=0.08), 0.7)
S["steal"] = fin(mix(whoosh(0.18, 500, 1800, True, 0.8), at(blub(300, 700, 0.08) * 0.6, 0.12)), 0.3)
S["burrow"] = fin(mix(bp(noise(0.35), 150, 900) * adsr(int(0.35 * SR), 0.02, 0.12), thud(90, 0.2, 0.5)), 0.4)
S["emerge"] = fin(mix(thud(100, 0.2, 0.9), bp(noise(0.3), 200, 1200) * adsr(int(0.3 * SR), 0.005, 0.1) * 0.8), 0.4)
S["boss_stomp"] = fin(mix(gm(116, 38, 0.5, 120) * 1.0, thud(45, 0.7, 1.2), lp(noise(0.7), 500) * np.exp(-T(0.7) / 0.18) * 0.7), 0.9)
S["boss_summon"] = fin(mix(gm(60, [43, 50], 0.6, 90, gap=0.15) * 0.8, lp(noise(0.9), 400) * np.sin(np.pi * np.linspace(0, 1, int(0.9 * SR))) * 0.3), 1.2)
# ===== 界面 / 流程 =====
S["click"] = fin(gm(115, 70, 0.04, 60), 0.1, cut=3500)
S["pop"] = fin(mix(blub(300, 700, 0.06), gm(12, 79, 0.08, 50) * 0.3), 0.15)
S["card"] = fin(gm(12, 72, 0.1, 64), 0.25)
S["alarm"] = fin(gm(60, [55, 60], 0.3, 85, gap=0.28), 1.0)
S["win"] = fin(mix(gm(12, [72, 76, 79, 84], 0.25, 85, gap=0.13), gm(73, [72, 76, 79, 84], 0.25, 64, gap=0.13) * 0.5), 1.6)
S["lose"] = fin(mix(gm(12, [67, 64, 60, 55], 0.3, 75, gap=0.2), gm(71, [67, 64, 60, 55], 0.3, 55, gap=0.2) * 0.4), 1.8)
S["unlock"] = fin(mix(gm(8, [72, 76, 79, 84], 0.3, 70, gap=0.07), gm(46, [60, 67], 0.5, 60, gap=0.0) * 0.4), 1.1)

# ===== v2.0 第四批植物 =====
S["shoot_water"] = fin(mix(blub(420, 900, 0.07), bp(noise(0.08), 500, 1800) * adsr(int(0.08 * SR), 0.002, 0.03) * 0.4), 0.15, cut=3500)
S["shoot_ember"] = fin(mix(whoosh(0.18, 250, 900, True, 0.7), crackle(0.18, 200, 1800) * 0.25, thud(160, 0.08, 0.3)), 0.25, cut=3500)
S["honey"] = fin(mix(gm(11, [67, 74], 0.25, 58, gap=0.08) * 0.7, blub(240, 520, 0.12) * 0.5), 0.6)
S["moss"] = fin(gm(98, [79, 84], 0.3, 42, gap=0.1) * 0.6, 0.7, cut=4000)
S["crystal"] = fin(mix(gm(14, [84, 79, 76, 72], 0.25, 70, gap=0.04) * 0.6, whoosh(0.5, 400, 2400, False, 0.4), thud(90, 0.3, 0.6)), 1.0, cut=5000)
S["fan_gust"] = fin(mix(whoosh(0.7, 200, 1400, True, 1.0), whoosh(0.6, 300, 1100, False, 0.6)), 0.8, cut=3000)
S["pome_burst"] = fin(mix(thud(110, 0.2, 0.9), blub(380, 140, 0.15) * 0.7, bp(noise(0.2), 300, 1500) * adsr(int(0.2 * SR), 0.002, 0.05) * 0.6), 0.35)
S["prism_beam"] = fin(mix(gm(88, [76, 83], 0.35, 60, gap=0.02) * 0.5, gm(14, 88, 0.3, 50) * 0.35, whoosh(0.3, 600, 2000, True, 0.3)), 0.5, cut=5000)
S["acorn_thunk"] = fin(mix(gm(115, 60, 0.08, 80) * 0.7, thud(180, 0.1, 0.7)), 0.2)
S["puff_cloud"] = fin(mix(lp(noise(0.5), 900) * np.sin(np.pi * np.linspace(0, 1, int(0.5 * SR))) * 0.8, blub(200, 120, 0.2) * 0.4), 0.55, cut=2500)
S["caltrop"] = fin(mix(blub(300, 100, 0.3), at(blub(260, 90, 0.25) * 0.7, 0.1), lp(noise(0.5), 700) * adsr(int(0.5 * SR), 0.01, 0.2) * 0.5, thud(70, 0.4, 0.7)), 0.7)
S["net_shoot"] = fin(mix(whoosh(0.2, 400, 1500, True, 0.7), gm(24, 64, 0.1, 50) * 0.3), 0.3, cut=3500)
S["marigold"] = fin(gm(73, [72, 76, 79], 0.2, 55, gap=0.06) * 0.6, 0.6)
S["pear_thorn"] = fin(mix(bp(noise(0.05), 900, 2800) * adsr(int(0.05 * SR), 0.001, 0.01) * 0.5, gm(115, 76, 0.05, 50) * 0.4), 0.12, cut=4000)
S["armor_on"] = fin(mix(gm(24, [55, 62], 0.15, 70, gap=0.05) * 0.6, bp(noise(0.25), 300, 1200) * adsr(int(0.25 * SR), 0.01, 0.08) * 0.6, thud(140, 0.15, 0.5)), 0.4)
S["burrking"] = fin(mix(thud(150, 0.1, 0.6), whoosh(0.14, 500, 1700, True, 0.6), at(whoosh(0.12, 500, 1600, True, 0.4), 0.03)), 0.25, cut=3500)
S["nettle"] = fin(mix(bp(noise(0.08), 700, 2400) * adsr(int(0.08 * SR), 0.001, 0.02) * 0.4, gm(115, 72, 0.05, 40) * 0.3), 0.15, cut=3500)
S["lantern"] = fin(mix(gm(8, [72, 79], 0.4, 55, gap=0.1) * 0.6, gm(89, 67, 0.6, 40) * 0.3), 0.9, cut=4500)
S["snare"] = fin(mix(whoosh(0.25, 200, 800, True, 0.8), lp(noise(0.3), 500) * adsr(int(0.3 * SR), 0.01, 0.1) * 0.5, thud(110, 0.15, 0.4)), 0.4, cut=2500)
S["corona_charge"] = fin(mix(gm(89, [60, 67, 72], 0.6, 50, gap=0.12) * 0.5, whoosh(1.0, 200, 900, True, 0.4)), 1.2, cut=3500)
S["corona_blast"] = fin(mix(thud(60, 0.6, 1.1), lp(noise(0.8), 900) * np.exp(-T(0.8) / 0.2) * 0.8, gm(48, [60, 67, 72], 0.5, 70, gap=0.0) * 0.4), 1.0, cut=3500)
S["plant_water"] = fin(mix(blub(220, 520, 0.12), at(blub(300, 650, 0.1) * 0.6, 0.06), thud(130, 0.1, 0.4)), 0.3)
S["deny"] = fin(gm(115, [55, 52], 0.08, 55, gap=0.07) * 0.6, 0.25)
S["frost_wave"] = fin(mix(whoosh(0.9, 300, 1600, False, 0.8), gm(14, [79, 74, 67], 0.3, 55, gap=0.07) * 0.4), 1.1, cut=4000)
# ===== v2.0 第四批害虫 =====
S["strider"] = fin(mix(blub(500, 700, 0.05), at(blub(480, 680, 0.05) * 0.7, 0.09)), 0.2, cut=3000)
S["diver"] = fin(mix(blub(160, 400, 0.18), bp(noise(0.25), 300, 1300) * adsr(int(0.25 * SR), 0.005, 0.07) * 0.6), 0.35)
S["cutworm"] = fin(mix(lp(noise(0.3), 600) * adsr(int(0.3 * SR), 0.02, 0.1), gm(115, 48, 0.06, 50) * 0.3), 0.35, cut=2000)
S["hornet"] = fin(bp(noise(0.5), 150, 600) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 45 * T(0.5)))) * np.sin(np.pi * np.linspace(0, 1, int(0.5 * SR))), 0.5, cut=1500)
S["eggfly"] = fin(mix(blub(600, 250, 0.1), gm(12, 67, 0.08, 45) * 0.3), 0.2)
S["maggot"] = fin(mix(blub(250, 160, 0.12), lp(noise(0.1), 700) * adsr(int(0.1 * SR), 0.005, 0.03) * 0.4), 0.2, cut=2500)
S["clicker"] = fin(mix(gm(115, 79, 0.04, 70), at(gm(115, 74, 0.04, 55), 0.05)), 0.15, cut=4000)
S["tortoise"] = fin(mix(gm(113, 55, 0.08, 70) * 0.6, thud(170, 0.1, 0.5)), 0.2, cut=3500)
S["slug"] = fin(mix(blub(200, 120, 0.2), at(blub(180, 110, 0.18) * 0.6, 0.08), lp(noise(0.3), 500) * adsr(int(0.3 * SR), 0.01, 0.08) * 0.4), 0.4, cut=2000)
S["cricket"] = fin(mix(*[at(bp(noise(0.03), 2000, 3200) * adsr(int(0.03 * SR), 0.001, 0.008) * 0.5, i * 0.045) for i in range(6)], gm(73, 81, 0.2, 40) * 0.25), 0.4, cut=4000)
S["shepherd"] = fin(gm(73, [72, 79, 72], 0.15, 60, gap=0.1) * 0.6, 0.5)
S["tiger"] = fin(mix(whoosh(0.2, 300, 1200, True, 0.8), thud(120, 0.1, 0.4)), 0.25, cut=3000)
S["rhino"] = fin(mix(thud(70, 0.4, 1.0), gm(116, 41, 0.2, 90) * 0.6, lp(noise(0.3), 600) * adsr(int(0.3 * SR), 0.003, 0.08) * 0.5), 0.5)
S["cicada"] = fin(bp(noise(0.9), 1200, 2600) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 60 * T(0.9)))) * np.sin(np.pi * np.linspace(0, 1, int(0.9 * SR))) * 0.55, 0.9, cut=3200)
S["termite"] = fin(mix(*[at(bp(noise(0.03), 600, 1800) * adsr(int(0.03 * SR), 0.001, 0.01) * 0.6, i * 0.06) for i in range(4)]), 0.3, cut=3000)
S["stick"] = fin(mix(gm(115, 64, 0.05, 70) * 0.6, bp(noise(0.06), 600, 2000) * adsr(int(0.06 * SR), 0.001, 0.015) * 0.4), 0.15, cut=3500)
S["dung"] = fin(mix(lp(noise(0.6), 300) * (0.6 + 0.4 * np.sin(2 * np.pi * 6 * T(0.6))) * np.sin(np.pi * np.linspace(0, 1, int(0.6 * SR))), thud(100, 0.2, 0.4)), 0.65)
S["mantis"] = fin(mix(whoosh(0.25, 600, 2000, False, 0.5), gm(46, [67, 74], 0.2, 45, gap=0.05) * 0.4), 0.4, cut=4000)
S["snowmoth"] = fin(mix(gm(14, [86, 81], 0.2, 45, gap=0.06) * 0.4, whoosh(0.3, 500, 1500, True, 0.4)), 0.45, cut=4000)
S["balloon_pop"] = fin(mix(bp(noise(0.06), 400, 2500) * adsr(int(0.06 * SR), 0.001, 0.012), blub(400, 150, 0.08) * 0.6), 0.2, cut=4000)
S["stag"] = fin(mix(gm(115, [52, 50], 0.06, 80, gap=0.06) * 0.7, thud(160, 0.08, 0.5)), 0.25)
S["longhorn"] = fin(mix(gm(57, [43, 46, 50], 0.4, 85, gap=0.15) * 0.7, thud(55, 0.6, 0.9)), 1.2, cut=3000)
S["longhorn_bomb"] = fin(mix(whoosh(0.5, 900, 250, False, 0.6) if False else whoosh(0.5, 250, 900, False, 0.6), thud(80, 0.3, 0.6)), 0.6, cut=3000)
S["queen"] = fin(mix(gm(70, [41, 44, 48], 0.5, 80, gap=0.2) * 0.6, lp(noise(1.0), 400) * np.sin(np.pi * np.linspace(0, 1, int(1.0 * SR))) * 0.5), 1.4, cut=2500)
S["queen_eggs"] = fin(mix(blub(300, 160, 0.1), at(blub(280, 150, 0.1), 0.12), at(blub(320, 170, 0.1), 0.24)), 0.45)
S["boss_phase"] = fin(mix(gm(48, [48, 55, 60, 63], 0.4, 85, gap=0.1) * 0.6, thud(50, 0.8, 1.0), lp(noise(1.0), 500) * np.exp(-T(1.0) / 0.3) * 0.5), 1.5, cut=3500)
S["banner_big"] = fin(mix(gm(56, [55, 60, 64], 0.35, 75, gap=0.12) * 0.6, gm(47, [43, 43], 0.3, 90, gap=0.18) * 0.6), 1.2, cut=4000)

# ===== v2.1 趣味模式 =====
S["weather_change"] = fin(mix(whoosh(0.7, 300, 1400, True, 0.5), gm(46, [67, 72, 76, 79], 0.4, 64, gap=0.08) * 0.6), 1.1, cut=4500)
S["thunder"] = fin(mix(crackle(0.25, 600, 3000) * np.exp(-T(0.25) / 0.08) * 0.6, at(lp(noise(1.2), 300) * np.exp(-T(1.2) / 0.4) * 1.2, 0.05), at(thud(45, 0.9, 1.0), 0.04)), 1.3, cut=3500)
S["flip"] = fin(mix(bp(noise(0.06), 900, 3000) * adsr(int(0.06 * SR), 0.002, 0.02) * 0.5, gm(115, 76, 0.05, 50) * 0.4), 0.15, cut=4000)
S["match"] = fin(mix(gm(12, [72, 79], 0.25, 80, gap=0.07), gm(9, [84], 0.3, 50, gap=0.0) * 0.3), 0.6)
S["mismatch"] = fin(gm(12, [64, 60], 0.15, 60, gap=0.09) * 0.7, 0.4)
S["beat_hit"] = fin(mix(gm(108, 84, 0.15, 80), blub(500, 1100, 0.05) * 0.4), 0.3)
S["beat_good"] = fin(gm(108, 79, 0.15, 66), 0.3)
S["beat_miss"] = fin(gm(115, 45, 0.06, 45) * 0.5, 0.15, cut=2500)
S["pollinate"] = fin(mix(gm(10, [72, 76], 0.25, 70, gap=0.06), bp(noise(0.15), 1200, 2800) * adsr(int(0.15 * SR), 0.01, 0.05) * 0.1), 0.6, cut=4000)
S["golden"] = fin(gm(9, [67, 72, 76, 79], 0.25, 55, gap=0.05), 0.9, cut=4000)
S["fun_star"] = fin(gm(8, [84, 91], 0.3, 70, gap=0.1), 0.7)
S["bee_hurt"] = fin(mix(gm(115, [50, 47], 0.08, 70, gap=0.08) * 0.6, bp(noise(0.2), 300, 1200) * adsr(int(0.2 * SR), 0.005, 0.06) * 0.5), 0.35, cut=3000)

if __name__ == "__main__":
    import glob
    for f in glob.glob(os.path.join(OUT, "*.wav")):
        os.remove(f)
    stats = {}
    for k, x in S.items():
        wavfile.write(os.path.join(OUT, k + ".wav"), SR, (x * 32767).astype(np.int16))
        X = np.abs(np.fft.rfft(x)) ** 2; fr = np.fft.rfftfreq(len(x), 1 / SR)
        stats[k] = dict(dur=round(len(x) / SR, 2), centroid=int((fr * X).sum() / X.sum()), hi4k=round(float(X[fr > 4000].sum() / X.sum() * 100), 2))
    json.dump(stats, open(os.path.join(WORK, "sfx_stats.json"), "w"), indent=0)
    worst = sorted(stats.items(), key=lambda kv: -kv[1]["hi4k"])[:8]
    print(len(S), "sounds; highest >4k energy:", worst)
