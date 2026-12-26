"""효과음을 합성해 assets/audio/sfx 에 만든다. 필요한 것은 numpy 뿐이다."""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")


def tone(f0, f1, dur, kind="sine", vol=0.5, attack=0.005, curve=4.0):
    n = int(SR * dur)
    t = np.linspace(0, 1, n, endpoint=False)
    phase = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** t) / SR
    if kind == "sine":
        w = np.sin(phase)
    elif kind == "soft":
        w = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)
    elif kind == "square":
        w = np.tanh(3 * np.sin(phase))
    else:
        w = np.random.default_rng(7).uniform(-1, 1, n)
        k = max(1, int(SR / max(f0, 1) / 4))
        w = np.convolve(w, np.ones(k) / k, "same") * 1.6
    env = np.minimum(1, np.arange(n) / (SR * attack)) * np.exp(-curve * t)
    env *= np.minimum(1, (n - np.arange(n)) / (SR * 0.006))
    return w * env * vol


def seq(*parts):
    """(시작 초, 소리) 목록을 겹쳐서 합친다."""
    n = max(int(s * SR) + len(w) for s, w in parts)
    out = np.zeros(n)
    for s, w in parts:
        i = int(s * SR)
        out[i:i + len(w)] += w
    return out


def save(name, w):
    peak = np.max(np.abs(w))
    if peak > 0.85:
        w = w * 0.85 / peak
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((w * 32767).astype("<i2").tobytes())


C5, D5, E5, G5, A5, C6, D6, E6, G6, C7 = (
    523, 587, 659, 784, 880, 1047, 1175, 1319, 1568, 2093)

save("flap", seq((0, tone(300, 620, 0.09, vol=0.32)),
                 (0, tone(900, 500, 0.08, "noise", 0.16))))
save("crumb", seq((0, tone(E6, E6, 0.05, vol=0.3)), (0.04, tone(G6, G6, 0.1, vol=0.3))))
save("cookie", seq(*[(i * 0.055, tone(f, f, 0.14, "soft", 0.32))
                     for i, f in enumerate((C6, E6, G6))]))
save("buddy", seq(*[(i * 0.08, tone(f, f * 1.03, 0.2, "soft", 0.34))
                    for i, f in enumerate((G5, C6, E6, C7))]))
save("hurt", seq((0, tone(420, 130, 0.28, "square", 0.34)),
                 (0, tone(500, 300, 0.12, "noise", 0.3))))
save("smash", seq((0, tone(220, 60, 0.25, "square", 0.42)),
                  (0, tone(1200, 300, 0.2, "noise", 0.45))))
save("near", tone(700, 1500, 0.13, "soft", 0.3, curve=3))
save("power", seq(*[(i * 0.05, tone(f, f, 0.22, "soft", 0.3))
                    for i, f in enumerate((C5, E5, G5, C6, E6, G6))]))
save("fever", seq(*[(i * 0.07, tone(f, f, 0.3, "square", 0.2))
                    for i, f in enumerate((C5, G5, C6, E6, G6, C7))],
                  (0.42, tone(C7, C7, 0.5, "soft", 0.25, curve=3))))
save("over", seq(*[(i * 0.15, tone(f, f * 0.97, 0.32, "soft", 0.36))
                   for i, f in enumerate((G5, E5, D5, 392))]))
save("levelup", seq(*[(t, tone(f, f, 0.34, "soft", 0.32))
                      for t, f in ((0, G5), (0.1, C6), (0.2, E6), (0.3, G6), (0.45, E6), (0.55, C7))]))
save("tap", tone(620, 880, 0.06, "soft", 0.28))
save("buy", seq((0, tone(A5, A5, 0.08, "soft", 0.3)), (0.07, tone(D6, D6, 0.1, "soft", 0.3)),
                (0.15, tone(G6, G6, 0.25, "soft", 0.3))))
