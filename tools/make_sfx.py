#!/usr/bin/env python3
# 花园守卫战 原创音效合成器：全部用 numpy 从零合成，无任何外部素材
import numpy as np, wave, os, sys
R = 22050
out = sys.argv[1] if len(sys.argv) > 1 else "sfx"
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(7)

def t_(d): return np.arange(int(d * R)) / R
def env(n, a=0.005, d=None, curve=2.0):
    x = np.linspace(0, 1, n)
    att = np.clip(np.arange(n) / max(1, a * R), 0, 1)
    return att * (1 - x) ** curve
def sweep(f0, f1, d, kind="sin"):
    t = t_(d); f = np.geomspace(max(f0,1), max(f1,1), len(t)); ph = 2*np.pi*np.cumsum(f)/R
    if kind == "sin": return np.sin(ph)
    if kind == "sq": return np.sign(np.sin(ph)) * 0.5
    if kind == "tri": return 2/np.pi*np.arcsin(np.sin(ph))
    if kind == "saw": return ((ph/(2*np.pi)) % 1.0) * 2 - 1
def noise(d): return rng.uniform(-1, 1, int(d * R))
def lp(x, a):  # 一阶低通
    y = np.zeros_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y
def hp(x, a): return x - lp(x, a)
def pad(x, n): return np.pad(x, (0, max(0, n - len(x))))
def mix(*xs):
    n = max(len(x) for x in xs); return sum(pad(x, n) for x in xs)
def save(name, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * vol
    fade = min(200, len(x)); x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())

# 发射：轻快的“噗”声
d=0.09; save("shoot", mix(sweep(620, 260, d)*env(int(d*R),0.002,curve=3), lp(noise(d),0.3)*env(int(d*R),0.001,curve=6)*0.5), 0.55)
# 命中：短促的闷击
d=0.08; save("hit", mix(sweep(240, 90, d)*env(int(d*R),0.001,curve=3), lp(noise(d),0.5)*env(int(d*R),0.001,curve=5)*0.8), 0.6)
# 冰晶：清脆的叮
d=0.25; t=t_(d); e=env(len(t),0.001,curve=3)
save("ice", (np.sin(2*np.pi*1900*t)+0.6*np.sin(2*np.pi*2870*t)+0.4*np.sin(2*np.pi*4100*t))*e + hp(noise(d),0.6)*env(len(t),0.001,curve=10)*0.4, 0.45)
# 爆炸：低频轰鸣 + 噪声
d=0.9; t=t_(d)
save("boom", mix(lp(noise(d),0.08)*env(len(t),0.003,curve=2.2), sweep(110, 28, d)*env(len(t),0.002,curve=2.5)*0.9), 0.95)
# 火焰爆裂
d=0.45; save("fire", mix(lp(noise(d),0.25)*env(int(d*R),0.01,curve=2), sweep(200,60,d)*env(int(d*R),0.002,curve=3)*0.6), 0.75)
# 闪电：噼啪电弧
d=0.32; t=t_(d); n=noise(d); crack=np.where(rng.random(len(t))<0.06, 1.0, 0.15)
save("zap", mix(n*crack*env(len(t),0.001,curve=2.5), sweep(1800,300,d,"saw")*env(len(t),0.001,curve=4)*0.35), 0.6)
# 泡泡发射 / 困住 / 破裂
d=0.14; save("bubble", sweep(300, 900, d)*env(int(d*R),0.01,curve=1.5), 0.45)
d=0.35; t=t_(d); save("trap", np.sin(2*np.pi*(500+300*np.sin(2*np.pi*9*t))*t)*env(len(t),0.02,curve=1.5), 0.4)
d=0.06; save("bubble_pop", mix(sweep(1400, 500, d)*env(int(d*R),0.001,curve=3), hp(noise(d),0.5)*env(int(d*R),0.001,curve=8)*0.6), 0.5)
# 蜜蜂嗡嗡
d=0.35; t=t_(d); f=210+18*np.sin(2*np.pi*23*t); ph=2*np.pi*np.cumsum(f)/R
save("bee", np.sign(np.sin(ph))*0.5*lp(np.ones(len(t)),0.01)*(1-np.linspace(0,1,len(t)))**1.2, 0.3)
# 藤鞭：嗖—啪
d=0.2; t=t_(d); w=hp(noise(d),0.3)*np.interp(t,[0,0.12,0.14,0.2],[0,1,0.2,0])
snap=pad(np.zeros(int(0.12*R)),0); snap=np.concatenate([snap, lp(noise(0.08),0.7)*env(int(0.08*R),0.0005,curve=6)*1.6])
save("lash", mix(w*0.6, snap), 0.65)
# 害虫死亡：软软的“啵”
d=0.22; save("die", mix(sweep(520, 120, d,"tri")*env(int(d*R),0.002,curve=2), lp(noise(0.05),0.4)*env(int(0.05*R),0.001,curve=4)*0.6), 0.6)
# 大型害虫倒下
d=0.5; save("die_big", mix(sweep(300, 50, d,"tri")*env(int(d*R),0.002,curve=2), lp(noise(d),0.12)*env(int(d*R),0.002,curve=3)*0.7), 0.75)
# 种植：泥土“噗”+ 叶子沙沙
d=0.3; save("plant", mix(sweep(170, 70, 0.15)*env(int(0.15*R),0.002,curve=2), hp(noise(d),0.4)*np.interp(t_(d),[0,0.05,0.3],[0,0.35,0])), 0.6)
# 收集露珠：上行的清亮两音
a=np.sin(2*np.pi*1046*t_(0.07))*env(int(0.07*R),0.002,curve=1.5); b=np.sin(2*np.pi*1568*t_(0.16))*env(int(0.16*R),0.002,curve=2)
save("collect", np.concatenate([a, b]) + 0.3*np.concatenate([np.sin(2*np.pi*2092*t_(0.07))*env(int(0.07*R)), np.sin(2*np.pi*3136*t_(0.16))*env(int(0.16*R))]), 0.45)
# 喷水小车：马达启动 + 水声
d=0.8; t=t_(d); f=np.interp(t,[0,0.3,0.8],[70,160,190]); ph=2*np.pi*np.cumsum(f)/R
motor=(np.sign(np.sin(ph))*0.4+np.sin(ph*2)*0.3)*np.interp(t,[0,0.05,0.6,0.8],[0,1,0.8,0])
water=lp(noise(d),0.6)*np.interp(t,[0,0.2,0.8],[0,0.6,0])
save("mower", motor+water, 0.65)
# Boss 踩地
d=0.6; save("stomp", mix(sweep(90, 30, d)*env(int(d*R),0.001,curve=2.5), lp(noise(0.2),0.1)*env(int(0.2*R),0.001,curve=3)), 0.9)
# 护盾：金属叮当 / 破碎
d=0.18; t=t_(d); save("clink", (np.sin(2*np.pi*1250*t)+0.7*np.sin(2*np.pi*1873*t)+0.5*np.sin(2*np.pi*3311*t))*env(len(t),0.0005,curve=4), 0.4)
d=0.5; t=t_(d); shards=sum(np.sin(2*np.pi*f*t)*np.exp(-t*k) for f,k in [(1500,18),(2350,22),(3100,30),(4200,26),(1830,14)])
save("shield_break", shards*np.clip(t*400,0,1) + hp(noise(d),0.5)*np.exp(-t*12)*1.2, 0.6)
# 吐网 / 被网住
d=0.22; save("web", mix(sweep(900, 200, d,"tri")*env(int(d*R),0.002,curve=2)*0.6, hp(noise(d),0.3)*env(int(d*R),0.001,curve=3)*0.5), 0.5)
# 毛虫分裂
d=0.25; t=t_(d); save("split", np.sin(2*np.pi*(260+180*np.sin(2*np.pi*14*t))*t)*env(len(t),0.002,curve=1.6) + lp(noise(d),0.3)*env(len(t),0.001,curve=4)*0.5, 0.55)
# 夜蛾扑翅
d=0.3; t=t_(d); save("flutter", lp(noise(d),0.35)*(0.5+0.5*np.sin(2*np.pi*26*t))**3*np.interp(t,[0,0.05,0.3],[0,1,0]), 0.4)
# 植物被吃掉
d=0.3; save("wilt", sweep(400, 120, d,"tri")*env(int(d*R),0.01,curve=1.6) + hp(noise(d),0.4)*env(int(d*R),0.002,curve=3)*0.4, 0.5)
# 新植物解锁小号角（原创旋律）
seq=[(659,0.1),(784,0.1),(988,0.1),(1319,0.35)]
save("unlock", np.concatenate([ (np.sin(2*np.pi*f*t_(dd))+0.3*np.sin(4*np.pi*f*t_(dd)))*env(int(dd*R),0.004,curve=1.2) for f,dd in seq]), 0.5)
print("ok", len(os.listdir(out)))
