#!/usr/bin/env python3
"""Prepara los fondos de las arenas del juego.

Los originales de `art/arenas` se encajan en la zona de juego (el octógono de
`Geo.clamp_arena`), bajan a la rejilla real de 640 × 360 píxeles y se quedan con
una paleta corta. El estadio del Festival se dibuja entero aquí.

    python3 tools/make-arenas.py            # escribe godot/assets/backgrounds
    python3 tools/make-arenas.py --guide carpeta    # además, copias con el octógono encima
"""
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "art" / "arenas"
TARGET = ROOT / "godot" / "assets" / "backgrounds"
W, H = 640, 360
FLAT = 0.62
CENTER = (320.0, 198.0)


def fit(name, rows, widen, colors, gamma=1.0):
    """Encaja un original: `rows` son pares (fila de origen, fila de destino) de
    0 a 1; `widen`, cuánto se ensancha por arriba y por abajo, y `gamma`, por
    debajo de 1, aclara las sombras."""
    image = Image.open(SOURCE / name).convert("RGB")
    data = np.asarray(image).astype(np.float32)
    h, w = data.shape[:2]
    big = 2
    ys = (np.arange(H * big) + 0.5) / (H * big)
    src = np.interp(ys, [b for _, b in rows], [a for a, _ in rows])
    wide = np.interp(ys, [0.0, 0.25, 0.85, 1.0], widen)
    xs = (np.arange(W * big) + 0.5) / (W * big) - 0.5
    u = np.clip((xs[None, :] / wide[:, None] + 0.5) * w - 0.5, 0, w - 1.001)
    v = np.clip(np.repeat((src * h - 0.5)[:, None], W * big, 1), 0, h - 1.001)
    x0, y0 = u.astype(int), v.astype(int)
    fx, fy = (u - x0)[..., None], (v - y0)[..., None]
    out = (data[y0, x0] * (1 - fx) + data[y0, x0 + 1] * fx) * (1 - fy) + (data[y0 + 1, x0] * (1 - fx) + data[y0 + 1, x0 + 1] * fx) * fy
    out = 255.0 * (out.clip(0, 255) / 255.0) ** gamma
    small = Image.fromarray(out.clip(0, 255).astype(np.uint8)).resize((W, H), Image.BOX)
    small = small.filter(ImageFilter.UnsharpMask(radius=1.0, percent=130, threshold=2))
    return reduce_colors(small, colors)


def reduce_colors(image, colors):
    return image.quantize(colors, method=Image.Quantize.MEDIANCUT, kmeans=3, dither=Image.Dither.NONE).convert("RGB")


def octagon():
    """Las ocho esquinas de la zona por la que se puede andar."""
    side = [(186, -109), (278, -55), (278, 55), (186, 109)]
    return [(CENTER[0] + x, CENTER[1] + y) for x, y in side] + [(CENTER[0] - x, CENTER[1] + y) for x, y in reversed(side)]


# ---------- estadio del Festival ----------

PLUM = ["#0b0818", "#120c22", "#1a112f", "#23183c", "#2d1f4a", "#382757", "#443064", "#523a71", "#66487f", "#805c8e"]
GOLD = ["#2e1626", "#54281f", "#7d4420", "#a86a24", "#d9932a", "#ffc23d", "#ffe27a", "#fff6cf"]
WINE = ["#12071a", "#1e0b22", "#300f2c", "#451535", "#5e1d3e", "#7d2848", "#a03a55"]
WARM = ["#33204a", "#4a2850", "#6d3a50", "#9a5a48", "#d18a3e", "#ffd27a"]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def ramp(colors):
    return np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in colors], np.uint8)


class Stage:
    """Lienzo que se pinta por niveles: cada zona elige un tono de su rampa y las
    mezclas se resuelven con una trama de puntos, como a mano."""

    def __init__(self):
        self.rgb = np.zeros((H, W, 3), np.uint8)
        self.y, self.x = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
        self.dither = np.tile(BAYER, (H // 4, W // 4))
        self.fx = self.x - CENTER[0]
        self.fy = (self.y - CENTER[1]) / FLAT
        self.r = np.hypot(self.fx, self.fy)
        self.a = np.arctan2(self.fy, self.fx)

    def paint(self, where, colors, level, dither=0.75):
        tones = ramp(colors)
        value = np.broadcast_to(np.asarray(level, np.float32), (H, W))
        index = np.clip(np.round(value + self.dither * dither), 0, len(tones) - 1).astype(int)
        self.rgb[where] = tones[index][where]

    def edge(self):
        """Píxeles que faltan hasta salir de la zona de juego (positivo, fuera)."""
        dx, dy = np.abs(self.fx), np.abs(self.y - CENTER[1])
        return np.maximum(np.maximum(dx - 278, (dy - 109) * 1.6), (dx * 55 + dy * 92) / 107.2 - 189.3)

    def ring(self, radius):
        """Distancia en pantalla a una circunferencia pintada en el suelo."""
        r = np.maximum(self.r, 0.5)
        return np.abs(self.r - radius) / np.hypot(self.fx / r, self.fy / r / FLAT)

    def spokes(self, count, shift):
        r = np.maximum(self.r, 0.5)
        step = math.tau / count
        off = np.abs((self.a / step + shift) % 1.0 - 0.5) * -1.0 + 0.5
        return off * step * r / np.hypot(self.fy / r, self.fx / r / FLAT)


def noise(seed, cell_x, cell_y):
    rng = np.random.default_rng(seed)
    return np.repeat(np.repeat(rng.random((H // cell_y + 1, W // cell_x + 1)), cell_y, 0), cell_x, 1)[:H, :W]


def stadium():
    s = Stage()
    edge = s.edge()
    floor = edge < 13
    s.paint(edge > -999, PLUM, 1.0 - s.y / 200.0)
    # Alrededor del escenario, moqueta a cuadros con la luz que rebosa.
    carpet = ((s.x // 10 + s.y // 6) % 2) * 0.7
    s.paint((s.y > 78) & (edge > 20), PLUM, 2.6 + carpet - (edge - 30) / 26.0, 0.8)

    # Losas en anillos: cada una con su tono, junta oscura y canto iluminado.
    rings = [44, 78, 112, 143, 150, 190, 232, 276, 322, 372]
    counts = [1, 10, 20, 30, 1, 30, 40, 40, 50, 50, 60]
    level = np.full((H, W), 3.3, np.float32)
    joint = np.full((H, W), 99.0, np.float32)
    lit = np.zeros((H, W), bool)
    ring_of = np.searchsorted(rings, s.r)
    rng = np.random.default_rng(7)
    for i, count in enumerate(counts):
        band = ring_of == i
        shift = 0.5 * (i % 2)
        tile = np.floor((s.a / math.tau) * count + shift).astype(int) % count
        level[band] += (rng.random(count) * 0.9 - 0.45)[tile][band]
        if count > 1:
            joint[band] = np.minimum(joint, s.spokes(count, shift))[band]
    for radius in rings:
        joint = np.minimum(joint, s.ring(radius))
    lit = np.roll(joint < 0.55, 1, 0) & (joint >= 0.55)

    # Luz: dos focos cálidos, el centro y reflejos rotos que bajan desde los faros.
    def pool(x, y, w, h):
        return np.exp(-(((s.x - x) / w) ** 2 + ((s.y - y) / h) ** 2))
    glow = 1.5 * pool(176, 150, 92, 46) + 1.5 * pool(464, 150, 92, 46) + 1.0 * pool(320, 206, 130, 60)
    level += glow - 1.1 * np.clip((edge + 70) / 80, 0, 1)
    level += (noise(3, 2, 1) - 0.5) * 0.5 + (noise(5, 7, 2) - 0.5) * 0.35
    s.paint(floor, PLUM, level)
    s.paint(floor & (joint < 0.55), PLUM, level - 1.9, 0.3)
    s.paint(floor & lit, PLUM, level + 0.9, 0.5)

    streak = np.zeros((H, W), np.float32)
    for x, w in [(92, 5), (176, 9), (250, 4), (390, 4), (464, 9), (548, 5)]:
        sway = np.round(np.sin(s.y * 0.9 + x) * 1.6)
        streak += np.exp(-((s.x + sway - x) / w) ** 2) * np.clip(1.0 - (s.y - 82) / (70 + w * 7), 0, 1)
    streak *= (noise(11, 6, 2) > 0.3) * (0.6 + 0.4 * noise(13, 3, 1))
    s.paint(floor & (streak > 0.16) & (joint >= 0.55), WARM, streak * 5.2 - 0.4, 0.9)

    # Incrustaciones de oro: dos anillos, y la estrella del Festival en el centro.
    shine = 1.6 + glow * 0.9 + (noise(17, 3, 2) - 0.5) * 1.4
    s.paint(floor & (np.abs(s.r - 146.5) < 3.4), GOLD, shine - 0.3, 0.35)
    s.paint(floor & (s.ring(78) < 0.6), GOLD, shine - 0.2, 0.5)
    s.paint(floor & (s.ring(232) < 0.6), GOLD, shine - 0.5, 0.5)
    fold = np.abs((s.a + math.pi / 2) / (math.tau / 5) % 1.0 - 0.5) * 2.0   # 0 en el valle, 1 en la punta
    turn = (1.0 - fold) * math.pi / 5
    reach = 52 * 0.42 * math.sin(math.pi / 5) / (np.sin(turn) * (1 - 0.42 * math.cos(math.pi / 5)) + 0.42 * math.sin(math.pi / 5) * np.cos(turn))
    star = s.r < reach
    s.paint(star, WARM, 0.5 + 0.35 * glow + 0.8 * ((s.a + math.pi / 2) / (math.tau / 10) % 2.0 < 1.0), 0.4)
    rim = star & (s.r > reach - 2.6)
    s.paint(rim, GOLD, shine - 0.4, 0.3)

    # Reborde del escenario con bombillas, y su frente con cortinas.
    band = (edge >= 13) & (edge < 31)
    s.paint(band, WINE, 3.4 + (s.y < 198) * -0.6 + (noise(23, 4, 2) - 0.5) * 0.6, 0.6)
    s.paint((edge >= 13) & (edge < 16), GOLD, np.where(edge < 14.2, 2.0, 3.0 + s.y / 180.0), 0.2)
    s.paint((edge >= 28) & (edge < 31), GOLD, np.where(edge > 29.8, 2.0, 5.0 - s.y / 220.0), 0.2)
    s.paint((edge >= 16) & (edge < 17.5), PLUM, 0, 0)
    below = (edge >= 31) & (s.y > 252)
    under = edge < 31
    top = np.where(under.any(0), H - 1 - np.argmax(under[::-1], 0), H)   # última fila del reborde en cada columna
    drop = np.where(under.any(0), s.y - top[None, :], 99.0)   # sin escenario encima no hay cortina
    fold_x = np.abs(((s.x - 320) / 40.0 + 0.5) % 1.0 - 0.5) * 2.0
    hang = 15 - 7 * fold_x ** 2
    s.paint(below & (drop < 26), PLUM, 0.4 + drop * 0.05, 0.6)
    s.paint(below & (drop < hang), WINE, 2.6 + 1.6 * np.sin((s.x - 320) * 0.62) * (0.5 + 0.5 * fold_x) - drop * 0.06, 0.5)
    s.paint(below & (np.abs(drop - hang) < 1.1), GOLD, 3.2, 0.25)
    s.paint(below & (drop < 1.5), PLUM, 0, 0)

    image = Image.fromarray(s.rgb)
    draw = ImageDraw.Draw(image)
    path = [(CENTER[0] + x, CENTER[1] + y) for x, y in outline(22)]
    for x, y in along(path, 19.0):
        lamp(draw, round(x), round(y))
    for x in (22, 594):
        speaker(draw, x, 316)
    confetti = ["#19ffdc", "#ff5fd2", "#ffd034", "#f8f2e6"]
    rng = np.random.default_rng(41)
    for _ in range(420):
        x, y = int(rng.integers(0, W - 1)), int(rng.integers(82, H))
        if edge[y, x] > 34 and drop[y, x] > 17:
            draw.rectangle((x, y, x + int(rng.integers(0, 2)), y), fill=confetti[int(rng.integers(0, 4))])
    return image


def outline(grow):
    """El octógono crecido, con el mismo criterio que `Stage.edge`."""
    w, h = 278 + grow, 109 + grow / 1.6
    reach = (189.3 + grow) * 107.2
    side = [((reach - h * 92) / 55, -h), (w, -(reach - w * 55) / 92), (w, (reach - w * 55) / 92), ((reach - h * 92) / 55, h)]
    return side + [(-x, y) for x, y in reversed(side)]


def along(points, step):
    """Puntos repartidos por un contorno cerrado."""
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        length = math.hypot(bx - ax, by - ay)
        count = max(1, round(length / step))
        for i in range(count):
            yield ax + (bx - ax) * i / count, ay + (by - ay) * i / count


def lamp(draw, x, y):
    draw.rectangle((x - 2, y - 1, x + 2, y + 1), fill=GOLD[1])
    draw.rectangle((x - 1, y - 2, x + 1, y + 2), fill=GOLD[1])
    draw.rectangle((x - 1, y - 1, x + 1, y + 1), fill=GOLD[5])
    draw.point((x, y), fill=GOLD[7])
    draw.point((x - 1, y - 1), fill=GOLD[6])


def speaker(draw, x, y):
    draw.rectangle((x, y, x + 24, y + 38), fill=PLUM[0])
    draw.rectangle((x + 1, y + 1, x + 23, y + 37), fill=PLUM[3])
    draw.line((x + 1, y + 1, x + 23, y + 1), fill=PLUM[6])
    for cy, r in ((y + 9, 5), (y + 26, 9)):
        draw.ellipse((x + 12 - r, cy - r, x + 12 + r, cy + r), fill=PLUM[0], outline=PLUM[5])
        draw.ellipse((x + 12 - r // 2, cy - r // 2, x + 12 + r // 2, cy + r // 2), fill=PLUM[2], outline=GOLD[2])


def save(image, name, guide):
    image.save(TARGET / name, "WEBP", lossless=True, quality=100, method=6)
    if guide:
        mark = image.copy()
        ImageDraw.Draw(mark).polygon(octagon(), outline=(0, 255, 160))
        mark.resize((W * 2, H * 2), Image.NEAREST).save(Path(guide) / (Path(name).stem + "_guia.png"))


def make(name, guide):
    flat = [(0, 0), (1, 1)]
    save({
        "zone_0.webp": lambda: fit("azotea.webp", flat, [1.0, 1.0, 1.0, 1.0], 112),
        "zone_1.webp": lambda: fit("barrio.png", [(0, 0), (0.262, 0.212), (0.822, 0.868), (1, 1)], [1.0, 1.05, 1.0, 1.0], 96, 0.84),
        "zone_2.webp": lambda: fit("cima.png", [(0, 0), (0.262, 0.212), (0.782, 0.862), (1, 1)], [1.0, 1.06, 1.0, 1.0], 72),
        "zone_3.webp": stadium,
    }[name](), name, guide)


def main():
    guide = sys.argv[sys.argv.index("--guide") + 1] if "--guide" in sys.argv else None
    with ProcessPoolExecutor() as pool:
        for job in [pool.submit(make, f"zone_{i}.webp", guide) for i in range(4)]:
            job.result()


if __name__ == "__main__":
    main()
