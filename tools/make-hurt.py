"""Genera godot/assets/audio/hurt.wav, el sonido de recibir daño.
Uso: python3 tools/make-hurt.py"""
import math, random, struct, wave
from pathlib import Path

RATE, SECONDS = 44100, 0.3
random.seed(4)
phase = buzz = low = 0.0
out = []
for i in range(int(RATE * SECONDS)):
    t = i / RATE
    phase += 2 * math.pi * (62 + 150 * math.exp(-t * 22)) / RATE      # golpe grave que cae
    buzz += 2 * math.pi * (240 - 420 * t) / RATE                      # quejido áspero
    low += (random.uniform(-1, 1) - low) * 0.22                       # crujido
    v = math.sin(phase) * math.exp(-t * 11) + 0.32 * math.copysign(1, math.sin(buzz)) * math.exp(-t * 17) + 0.9 * low * math.exp(-t * 34)
    out.append(math.tanh(v * 1.3) * min(1.0, i / 40) * min(1.0, (RATE * SECONDS - i) / 600))
peak = max(map(abs, out))
target = Path(__file__).resolve().parent.parent / "godot/assets/audio/hurt.wav"
with wave.open(str(target), "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(v / peak * 0.89 * 32767)) for v in out))
print(target)
