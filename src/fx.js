/* =====================================================================
   QUIRK RUSH · EFECTOS EN PIXEL ART
   Nada de curvas suavizadas: óvalos por filas, tajos y explosiones
   calculados píxel a píxel, partículas con física y luces.
   ===================================================================== */
const MINT = "#19ffdc", RED = "#ff3c60", GOLD = "#ffda54", FLAT = .62;
const reducedMotion = matchMedia("(prefers-reduced-motion:reduce)");
/** Rampas de color: blanco → claro → base → oscuro */
const RAMP = {
  mint: ["#ffffff", "#b8fff0", "#19ffdc", "#00a9b0", "#0b5673"], centella: ["#ffffff", "#fff7a9", "#ffdd3c", "#f59a1c", "#8a3f12"], fogon: ["#fffbe0", "#ffe27a", "#ff9a2e", "#f0482f", "#7d1c2e"],
  tinta: ["#8f8bb0", "#4c4968", "#312e4a", "#1c1a30", "#0d0c22"], viento: ["#ffffff", "#fff6e2", "#bfe6ff", "#6fb4e6", "#2a5f9c"],
  nevada: ["#ffffff", "#d3f3ff", "#7fd6ff", "#3d8fd6", "#1f3f8f"], contrapeso: ["#ffffff", "#ecd4ff", "#c58bff", "#7a45c9", "#3b1f66"], prisma: ["#ffffff", "#ffe2f8", "#ff8be0", "#b04fc0", "#4b1f66"], limite: ["#ffffff", "#d9fff6", "#7dffe0", "#19a9ff", "#1f3f8f"], red: ["#fffbe8", "#ffc9b0", "#ff5b62", "#c9194e", "#5c1236"], gold: ["#ffffff", "#fff3b0", "#ffd034", "#d98a1c", "#6e3a12"]
};
const drawPath = {};
function drawIcon(c, id, x, y, size, color) { const p = drawPath[id] ??= new Path2D(_t[id]); c.save(); c.translate(Math.round(x - size / 2), Math.round(y - size / 2)); c.scale(size / 16, size / 16); c.fillStyle = color; c.fill(p, "evenodd"); c.restore(); }
const box = (c, color, x, y, w, h) => { c.fillStyle = color; c.fillRect(Math.round(x), Math.round(y), w, h); };
/** Óvalo de píxeles: relleno, o anillo si `line` > 0. `gap` lo convierte en línea discontinua. */
function oval(c, x, y, r, color, line = 0, flat = FLAT) {
  if (r < .5) return; const ry = r * flat, inner = r - line, iy = inner * flat; c.fillStyle = color; x = Math.round(x); y = Math.round(y);
  for (let j = -Math.floor(ry); j <= ry; j++) {
    const a = Math.round(r * Math.sqrt(Math.max(0, 1 - (j / ry) ** 2))); if (!line) { c.fillRect(x - a, y + j, a * 2 + 1, 1); continue; }
    const b = Math.abs(j) < iy ? Math.min(a - 1, Math.round(inner * Math.sqrt(1 - (j / iy) ** 2))) : -1;
    if (b < 0) c.fillRect(x - a, y + j, a * 2 + 1, 1); else { c.fillRect(x - a, y + j, a - b, 1); c.fillRect(x + b + 1, y + j, a - b, 1); }
  }
}
function dashes(c, x, y, r, color, count, spin, size = 2, fill = .55) { c.fillStyle = color; const n = Math.round(r * 2.4); for (let i = 0; i < n; i++) if ((i / n * count + spin) % 1 < fill) { const a = i / n * Math.PI * 2; c.fillRect(Math.round(x + Math.cos(a) * r - size / 2), Math.round(y + Math.sin(a) * r * FLAT - size / 2), size, size); } }
/** Polígono convexo relleno por filas */
function poly(c, pts, color) {
  c.fillStyle = color; let lo = 1e9, hi = -1e9; for (const p of pts) { lo = Math.min(lo, p[1]); hi = Math.max(hi, p[1]); }
  for (let y = Math.max(0, Math.round(lo)); y <= Math.min(359, hi); y++) { let a = 1e9, b = -1e9; for (let i = 0; i < pts.length; i++) { const p = pts[i], q = pts[(i + 1) % pts.length]; if ((p[1] <= y) !== (q[1] <= y)) { const x = p[0] + (y - p[1]) / (q[1] - p[1]) * (q[0] - p[0]); a = Math.min(a, x); b = Math.max(b, x); } } if (b > a) c.fillRect(Math.round(a), y, Math.round(b) - Math.round(a), 1); }
}
const glowCache = {};
/** Resplandor por escalones, guardado por color */
function glow(c, x, y, r, color, alpha = .7) {
  let g = glowCache[color];
  if (!g) { g = glowCache[color] = document.createElement("canvas"); g.width = g.height = 64; const d = g.getContext("2d"), q = d.createRadialGradient(32, 32, 0, 32, 32, 32); q.addColorStop(0, color); q.addColorStop(.35, color + "80"); q.addColorStop(.7, color + "24"); q.addColorStop(1, color + "00"); d.fillStyle = q; d.fillRect(0, 0, 64, 64); }
  const old = c.globalAlpha; c.globalAlpha = old * alpha; c.imageSmoothingEnabled = true; c.drawImage(g, x - r, y - r * .8, r * 2, r * 1.6); c.imageSmoothingEnabled = false; c.globalAlpha = old;
}
function label(c, text, x, y, color, size = 16) { c.font = `${size}px "Jersey 10", monospace`; c.textAlign = "center"; c.lineWidth = 3; c.lineJoin = "round"; c.strokeStyle = "#11102a"; c.strokeText(text, Math.round(x), Math.round(y)); c.fillStyle = color; c.fillText(text, Math.round(x), Math.round(y)); }
/** Rayo quebrado con ramas */
function lightning(c, x1, y1, x2, y2, ramp, width = 2, wild = 8, fork = .25) {
  const n = Math.max(2, Math.round(Math.hypot(x2 - x1, y2 - y1) / 13)), pts = [[x1, y1]]; for (let i = 1; i < n; i++) pts.push([mix(x1, x2, i / n) + (Math.random() - .5) * wild * 2, mix(y1, y2, i / n) + (Math.random() - .5) * wild * 1.5]); pts.push([x2, y2]);
  for (const [w, color] of [[width + 3, ramp[3]], [width + 1, ramp[2]], [Math.max(1, width - 1), ramp[0]]]) for (let i = 1; i < pts.length; i++) stampLine(c, ...pts[i - 1], ...pts[i], w, color);
  for (const p of pts) if (Math.random() < fork) { const a = Math.atan2(y2 - y1, x2 - x1) + (Math.random() - .5) * 2.4, l = 7 + Math.random() * 13; stampLine(c, p[0], p[1], p[0] + Math.cos(a) * l, p[1] + Math.sin(a) * l, 1, ramp[1]); }
}

/* ---------- Tajo: media luna píxel a píxel ---------- */
const hexToInt = h => 255 << 24 | parseInt(h.slice(5, 7), 16) << 16 | parseInt(h.slice(3, 5), 16) << 8 | parseInt(h.slice(1, 3), 16);
/** Distancia, ángulo y lienzo de cada radio se calculan una vez y se reutilizan */
const arcs = {};
function arcOf(R) {
  if (arcs[R]) return arcs[R];
  const H = Math.ceil(R * FLAT), W = R * 2 + 2, T = H * 2 + 2, at = [], edge = [], angle = [];
  for (let j = 0; j < T; j++) for (let i = 0; i < W; i++) { const dx = i - R, dy = (j - H) / FLAT, d = Math.sqrt(dx * dx + dy * dy); if (d > R || d < R * .3) continue; at.push(j * W + i); edge.push(R - d); angle.push(Math.atan2(dy, dx)); }
  const canvas = Object.assign(document.createElement("canvas"), { width: W, height: T }), img = new ImageData(W, T);
  return arcs[R] = { H, W, canvas, c: canvas.getContext("2d"), img, px: new Uint32Array(img.data.buffer), at: Int32Array.from(at), edge: Float32Array.from(edge), angle: Float32Array.from(angle) };
}
const rampInts = new Map;
function slash(c, x, y, dir, reach, half, side, k, ramp, heavy) {
  const R = Math.round(reach), { H, W, canvas, c: own, img, px, at, edge, angle } = arcOf(R); let colors = rampInts.get(ramp); if (!colors) rampInts.set(ramp, colors = ramp.map(hexToInt));
  const head = easeOut(clamp01(k / .42)), tail = clamp01((k - .24) / .76) ** 1.6, deep = R * (heavy ? .52 : .36) * (1 - k * .45), span = Math.max(.05, head - tail), turn = Math.PI * 2; px.fill(0);
  for (let n = 0; n < at.length; n++) {
    let s = angle[n] - dir; if (s > Math.PI) s -= turn; else if (s < -Math.PI) s += turn; if (s > Math.PI) s -= turn; else if (s < -Math.PI) s += turn;
    const u0 = (s * side + half) / (half * 2); if (u0 < tail || u0 > head) continue; const u = (u0 - tail) / span, e = edge[n] / Math.max(1, deep * Math.pow(u, .75) * Math.min(1, (1 - u) * 9 + .25)); if (e > 1) continue;
    const idx = e < .16 ? 0 : e < .36 ? 1 : e < .66 ? 2 : e < .86 ? 3 : 4, p = at[n]; if (idx > 2 && (p % W + (p / W | 0)) % 2) continue; px[p] = colors[idx];
  }
  own.putImageData(img, 0, 0); c.drawImage(canvas, Math.round(x) - R, Math.round(y) - H);
}

/* ---------- Calidad: se adapta sola al equipo ---------- */
const quality = {
  level: 2, work: 0, gap: 0, n: 0, good: 0, need: 8,
  get cap() { return [150, 300, 520][this.level]; },
  reset() { this.level = save.opts.quality === "baja" ? 0 : 2; this.n = this.work = this.gap = this.good = 0; this.need = 8; },
  sample(work, gap) {
    if (save.opts.quality !== "auto" || gap > 250) return; this.work += work; this.gap += gap; if (++this.n < 90) return;
    const w = this.work / 90, g = this.gap / 90; this.n = this.work = this.gap = 0;
    if ((g > 21 || w > 12) && this.level > 0) { this.level--; this.good = 0; this.need *= 2; } else if (g < 17.8 && w < 5 && this.level < 2) { if (++this.good > this.need) { this.level++; this.good = 0; } } else this.good = 0;
  }
};

/* ---------- Recursos de manga: onomatopeyas, líneas de velocidad, cristales ---------- */
const words = {};
/** Palabra gritada sobre un estallido de picos. Se dibuja una vez y se guarda. */
function wordSheet(text, color, size) {
  const key = text + color + size; if (words[key]) return words[key];
  const canvas = document.createElement("canvas"), c = canvas.getContext("2d"), font = `${size}px "Jersey 10", monospace`; c.font = font; const w = Math.ceil(c.measureText(text).width) + size * 1.7, h = size * 2; canvas.width = w; canvas.height = h; c.font = font;
  const star = (grow, fill) => { const n = 18, pts = []; for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + .1, r = (i % 2 ? .66 : 1) * grow; pts.push([w / 2 + Math.cos(a) * w * .49 * r, h / 2 + Math.sin(a) * h * .47 * r]); } c.fillStyle = fill; c.beginPath(); pts.forEach((p, i) => c[i ? "lineTo" : "moveTo"](Math.round(p[0]), Math.round(p[1]))); c.fill(); };
  star(1, "#0d0c22"); star(.93, color); star(.8, "#fffdf1"); c.fillStyle = color + "55"; for (let y = 2; y < h; y += 3) for (let x = y % 2; x < w; x += 3) { const q = Math.hypot((x - w / 2) / w * 2, (y - h / 2) / h * 2); if (q > .34 && q < .52) c.fillRect(x, y, 1, 1); }
  c.translate(w / 2, h / 2 + size * .27); c.rotate(-.09); c.textAlign = "center"; c.lineJoin = "round"; c.lineWidth = 4; c.strokeStyle = "#0d0c22"; c.strokeText(text, 0, 0); c.fillStyle = color; c.fillText(text, 0, 0); c.fillStyle = "#ffffff70"; c.fillText(text, 0, -1); c.fillStyle = color; c.fillText(text, 0, 1); return words[key] = canvas;
}
const focusCache = {};
/** Cuñas que apuntan al centro, como en una viñeta de impacto */
function focusLines(c, x, y, color, inner = 120, seed = 0) {
  const key = color + inner + seed; let s = focusCache[key];
  if (!s) { s = focusCache[key] = Object.assign(document.createElement("canvas"), { width: 640, height: 360 }); const d = s.getContext("2d"); let q = seed * 7919 + 11; const rnd = () => (q = q * 16807 % 2147483647) / 2147483647; for (let i = 0; i < 46; i++) { const a = i / 46 * Math.PI * 2 + rnd() * .09, r = inner / 2 * (.8 + rnd() * .7), b = .012 + rnd() * .03; d.fillStyle = color; d.beginPath(); d.moveTo(320 + Math.cos(a) * r, 180 + Math.sin(a) * r * .75); d.lineTo(320 + Math.cos(a - b) * 420, 180 + Math.sin(a - b) * 420); d.lineTo(320 + Math.cos(a + b) * 420, 180 + Math.sin(a + b) * 420); d.fill(); } }
  c.imageSmoothingEnabled = false; c.drawImage(s, Math.round(x - 640), Math.round(y - 360), 1280, 720);
}
/** Aguja de cristal: base, punta y tres caras */
function crystal(c, x, y, w, h, tilt, ramp) {
  const tx = x + tilt, ty = y - h; poly(c, [[x - w - 1, y + 1], [x + w + 1, y + 1], [tx + 1, ty - 2], [tx - 1, ty - 2]], "#0d0c22"); poly(c, [[x - w, y], [x + w, y], [tx, ty]], ramp[3]); poly(c, [[x - w, y], [x + w * .25, y], [tx, ty]], ramp[2]); poly(c, [[x - w * .7, y], [x - w * .15, y], [tx, ty]], ramp[1]);
}
/** Bocadillo con el texto escribiéndose */
function speechBubble(c, text, x, y, k, color) {
  c.font = '13px "Jersey 10", monospace'; const lines = []; let line = ""; for (const w of text.split(" ")) { if (line && c.measureText(line + " " + w).width > 118) { lines.push(line); line = w; } else line = line ? line + " " + w : w; } lines.push(line);
  const w = Math.ceil(Math.max(...lines.map(l => c.measureText(l).width))) + 14, h = lines.length * 11 + 9; x = Math.round(Math.max(w / 2 + 6, Math.min(634 - w / 2, x))); y = Math.round(Math.max(h + 72, y)); const L = Math.round(x - w / 2), T = y - h - 7;
  box(c, "#0d0c22", L - 2, T, w + 4, h); box(c, "#0d0c22", L, T - 2, w, h + 4); box(c, "#fffdf1", L, T, w, h); box(c, color, L, T + h - 2, w, 2); for (let i = 0; i < 6; i++) { box(c, "#0d0c22", x - 7 + i, y - 7 + i + 2, 13 - i * 2, 1); if (i < 5) box(c, i < 1 ? color : "#fffdf1", x - 5 + i, y - 7 + i, 9 - i * 2, 1); }
  c.fillStyle = "#1a1230"; c.textAlign = "left"; let left = Math.floor(k * 46); lines.forEach((l, i) => { if (left > 0) c.fillText(l.slice(0, left), L + 7, T + 12 + i * 11); left -= l.length; }); c.textAlign = "center";
}

/* ---------- Explosiones: bolas de fuego con ruido, 13 cuadros ---------- */
const BLAST_W = 96, BLAST_H = 84, BLAST_FRAMES = 13, blastShapes = [], blastSheets = {};
function blastShape(seed) {
  if (blastShapes[seed]) return blastShapes[seed];
  let s = seed * 9973 + 7; const rnd = () => (s = s * 16807 % 2147483647) / 2147483647, grid = Array.from({ length: 24 * 24 }, rnd);
  const noise = (x, y) => { const X = Math.floor(x), Y = Math.floor(y), fx = x - X, fy = y - Y, g = (i, j) => grid[(j % 24 + 24) % 24 * 24 + (i % 24 + 24) % 24]; return mix(mix(g(X, Y), g(X + 1, Y), fx), mix(g(X, Y + 1), g(X + 1, Y + 1), fx), fy); };
  const puffs = Array.from({ length: 10 }, (_, i) => ({ a: i * .628 + rnd() * .5, d: i ? 13 + rnd() * 15 : 0, r: i ? 11 + rnd() * 9 : 21, late: rnd() * .16 }));
  return blastShapes[seed] = Array.from({ length: BLAST_FRAMES }, (_, f) => {
    const t = f / (BLAST_FRAMES - 1), out = new Uint8Array(BLAST_W * BLAST_H);
    for (let y = 0; y < BLAST_H; y++) for (let x = 0; x < BLAST_W; x++) {
      let v = 0; for (const p of puffs) { const q = clamp01((t - p.late) / (1 - p.late)), grow = easeOut(Math.min(1, q * 2.1)), r = p.r * (.35 + grow * .75), px = 48 + Math.cos(p.a) * p.d * grow, py = 46 + Math.sin(p.a) * p.d * grow * .8 - q * 11; v = Math.max(v, 1 - Math.hypot(x - px, (y - py) * 1.08) / r); }
      if (v <= 0) continue; const m = v * .72 + noise(x * .19, y * .19 + t * 4) * .5 - .16, cut = Math.max(0, t - .28) * 1.12; if (m < cut) continue;
      const heat = (m - cut) * 1.7 + (1 - t) * .75 - t * .62; out[y * BLAST_W + x] = heat > 1.12 ? 1 : heat > .86 ? 2 : heat > .56 ? 3 : heat > .26 ? 4 : heat > .02 ? 5 : 6;
    } return out;
  });
}
function blastSheet(ramp, seed) {
  const key = ramp + seed; if (blastSheets[key]) return blastSheets[key];
  const canvas = document.createElement("canvas"); canvas.width = BLAST_W * BLAST_FRAMES; canvas.height = BLAST_H; const c = canvas.getContext("2d"), r = RAMP[ramp], colors = [0, ...[r[0], r[1], r[2], r[3], r[4], "#241a38"].map(hexToInt)];
  blastShape(seed).forEach((shape, f) => { const img = new ImageData(BLAST_W, BLAST_H), px = new Uint32Array(img.data.buffer); shape.forEach((v, i) => { px[i] = colors[v]; }); c.putImageData(img, f * BLAST_W, 0); });
  return blastSheets[key] = canvas;
}
/** Se preparan de una en una al arrancar para que la primera explosión no dé tirones */
const warmUp = () => { const jobs = ["fogon", "mint", "gold", "nevada", "contrapeso", "centella", "red"].flatMap(r => [0, 1].map(s => [r, s])); const next = () => { const j = jobs.shift(); if (j) { blastSheet(...j); setTimeout(next, 30); } }; setTimeout(next, 400); };

/* ---------- Partículas ---------- */
class Particles {
  list = [];
  add(p) { if (this.list.length >= quality.cap) { if (p.tiny || p.kind === "smoke") return; this.list[this.next = ((this.next || 0) + 1) % this.list.length] = { z: 0, vx: 0, vy: 0, vz: 0, age: 0, life: .5, size: 2, g: 0, drag: 0, ...p }; return; } this.list.push({ z: 0, vx: 0, vy: 0, vz: 0, age: 0, life: .5, size: 2, g: 0, drag: 0, ...p }); }
  burst(n, x, y, z, speed, colors, o = {}) { for (let i = 0; i < n; i++) { const a = o.dir === undefined ? Math.random() * Math.PI * 2 : o.dir + (Math.random() - .5) * (o.spread ?? 1.2), v = speed * (.35 + Math.random() * .75); this.add({ kind: "spark", x, y, z, vx: Math.cos(a) * v, vy: Math.sin(a) * v * FLAT, vz: (o.up ?? 60) * (.3 + Math.random()), g: 330, drag: 2.4, life: .22 + Math.random() * .38, color: colors[i % colors.length], ...o.p }); } }
  smoke(n, x, y, z, spread, tone = ["#c9c7e6", "#77759a", "#3d3a5c"], o = {}) { for (let i = 0; i < n; i++) { const a = Math.random() * Math.PI * 2; this.add({ kind: "smoke", x: x + Math.cos(a) * spread * .3, y: y + Math.sin(a) * spread * .2, z, vx: Math.cos(a) * spread * 1.6, vy: Math.sin(a) * spread * .8, vz: 12 + Math.random() * 22, drag: 3.6, life: .35 + Math.random() * .4, size: 3 + Math.random() * 3.5, tone, ...o }); } }
  /** Rompe el dibujo del personaje en trozos que rebotan y se quedan en el suelo */
  /** Qué casillas ocupa cada tipo de personaje: se mira una sola vez */
  cellsOf(v, key, cell) {
    const known = this.cells ??= {}; if (known[key]) return known[key]; const data = v.c.getImageData(0, 0, BUF, BUF).data, out = known[key] = [];
    for (let sy = 24; sy < BY; sy += cell) for (let sx = 16; sx < 112; sx += cell) { let n = 0; for (let j = 0; j < cell; j += 2) for (let i = 0; i < cell; i += 2) if (data[((sy + j) * BUF + sx + i) * 4 + 3] > 0) n++; if (n >= 5) out.push([sx, sy]); } return out;
  }
  shatter(v, x, y, force, dir, cell = 7, id = "") {
    const copy = document.createElement("canvas"); copy.width = copy.height = BUF; copy.getContext("2d").drawImage(v.canvas, 0, 0); const cells = this.cellsOf(v, id + cell, cell);
    for (const [sx, sy] of cells) {
      const a = Math.atan2(sy - 70, sx - BX), push = force * (.4 + Math.random() * .8); this.add({ kind: "chunk", image: copy, sx, sy, size: cell, x: x + sx - BX, y: y + (Math.random() - .5) * 8, z: BY - sy, vx: Math.cos(a) * push * .7 + Math.cos(dir) * force * .8, vy: (Math.random() - .5) * push * .5 + Math.sin(dir) * force * .35, vz: 60 + Math.random() * 150, g: 520, drag: .8, life: 1 + Math.random() * .7, spin: Math.random() * 4 }); }
  }
  coins(n, x, y) { for (let i = 0; i < n; i++) { const a = Math.random() * Math.PI * 2; this.add({ kind: "coin", x, y, z: 14, vx: Math.cos(a) * 70, vy: Math.sin(a) * 42, vz: 90 + Math.random() * 70, g: 420, drag: 2, life: 2.2, wait: .42 + i * .05 }); } }
  update(dt, hero, decals) {
    let kept = 0; const list = this.list, alive = p => {
      p.age += dt; if (p.age >= p.life) { if (p.kind === "chunk" && p.z <= 1) stampChunk(decals, p, .55); return false; }
      const drag = Math.exp(-p.drag * dt); p.vx *= drag; p.vy *= drag; p.vz -= p.g * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
      if (p.z < 0) { p.z = 0; if (p.kind === "chunk" || p.kind === "coin") { p.vz = Math.abs(p.vz) > 40 ? -p.vz * .42 : 0; p.vx *= .6; p.vy *= .6; } else if (p.g) { p.vz = -p.vz * .3; p.vx *= .5; } }
      if (p.kind === "coin" && p.age > p.wait) { const dx = hero.x - p.x, dy = hero.y - p.y, d = Math.hypot(dx, dy); if (d < 9) return false; const v = 130 + (p.age - p.wait) * 620; p.vx = dx / d * v; p.vy = dy / d * v; p.z = Math.max(p.z, 8); p.g = 0; p.vz = 0; }
      return true;
    };
    for (let i = 0; i < list.length; i++) { const p = list[i]; if (alive(p)) list[kept++] = p; } list.length = kept;
  }
  draw(c, time) {
    for (const p of this.list) { const x = Math.round(p.x), y = Math.round(p.y - p.z), k = p.age / p.life;
      if (p.kind === "spark") { if (k > .7 && Math.floor(time * 40 + p.x) % 2) continue; const l = .028; stampLine(c, p.x, p.y - p.z, p.x - p.vx * l, p.y - p.z - (p.vy - p.vz) * l, k < .45 ? 2 : 1, p.color); }
      else if (p.kind === "smoke") { const r = p.size * (k < .3 ? .6 + k * 1.6 : 1.1 - (k - .3) * 1.2); if (r > .6) { oval(c, x, y, r, p.tone[Math.min(p.tone.length - 1, Math.floor(k * p.tone.length))], 0, .9); } }
      else if (p.kind === "chunk") { if (k > .82 && Math.floor(time * 24) % 2) continue; stampChunk(c, p, 1); }
      else if (p.kind === "coin") { const w = [4, 3, 1, 3][Math.floor(time * 14 + p.wait * 9) % 4]; box(c, "#6e3a12", x - w / 2 - 1, y - 3, w + 2, 6); box(c, "#ffd034", x - w / 2, y - 2, w, 4); if (w > 1) box(c, "#fff3b0", x - w / 2, y - 2, 1, 3); }
      else if (p.kind === "ember") { c.fillStyle = k < .4 ? "#fff0a3" : k < .75 ? "#ff9b3d" : "#c9322f"; const s = p.tiny ? (p.life * 97 | 0) % 3 ? 1 : 2 : 3 - Math.floor(k * 2.4); c.fillRect(Math.round(p.x + Math.sin(time * (p.tiny ? 2 : 7) + p.life * 40) * 3), y, s, s); }
      else if (p.kind === "confetti") { const f = Math.sin(time * 11 + p.life * 50); box(c, p.color, x + Math.sin(time * 3 + p.life * 30) * 5, y, 2, f > 0 ? 3 : 1); }
      else if (p.kind === "bit") { const s = Math.max(1, Math.round(p.size * (1 - k))); box(c, p.ramp[4], x - s - 1, y - s, s * 2 + 2, s * 2); box(c, p.ramp[2], x - s, y - s, s * 2, s * 2); box(c, p.ramp[0], x - s, y - s, s, 1); }
      else if (p.kind === "shard") { const s = Math.max(1, Math.round(p.size * (1 - k))); box(c, "#1f3f8f", x - s - 1, y - s, s * 2 + 2, s * 2); box(c, "#7fd6ff", x - s, y - s, s * 2, s * 2); box(c, "#ffffff", x - s, y - s, s, 1); }
    }
  }
}
function stampChunk(c, p, alpha) { const f = Math.floor(p.age * 9 + p.spin) % 4, old = c.globalAlpha; c.save(); c.globalAlpha = old * alpha; c.imageSmoothingEnabled = false; c.translate(Math.round(p.x), Math.round(p.y - p.z - p.size / 2)); c.rotate(p.z > 0 ? f * Math.PI / 2 : 0); c.drawImage(p.image, p.sx, p.sy, p.size, p.size, -p.size / 2, -p.size / 2, p.size, p.size); c.restore(); }

/* ---------- Luces: una capa de penumbra con agujeros ---------- */
const lightHole = (() => { const g = document.createElement("canvas"); g.width = g.height = 64; const d = g.getContext("2d"), q = d.createRadialGradient(32, 32, 0, 32, 32, 32); q.addColorStop(0, "#fff"); q.addColorStop(.45, "#ffffffb0"); q.addColorStop(1, "#fff0"); d.fillStyle = q; d.fillRect(0, 0, 64, 64); return g; })();
class Lighting {
  canvas = Object.assign(document.createElement("canvas"), { width: 160, height: 90 }); lamps = [];
  add(x, y, r, color, power = 1) { this.lamps.push({ x, y, r, color, power }); }
  draw(c, dark) {
    const s = this.canvas.getContext("2d"); s.globalCompositeOperation = "copy"; s.globalAlpha = 1; s.fillStyle = `rgba(7,5,30,${dark})`; s.fillRect(0, 0, 160, 90); s.globalCompositeOperation = "destination-out";
    for (const l of this.lamps) { s.globalAlpha = Math.min(1, l.power); s.drawImage(lightHole, (l.x - l.r) / 4, (l.y - l.r * .7) / 4, l.r / 2, l.r * .35); }
    c.imageSmoothingEnabled = true; c.drawImage(this.canvas, 0, 0, 640, 360); c.globalCompositeOperation = "lighter";
    if (quality.level) for (const l of this.lamps) if (l.color) glow(c, l.x, l.y, l.r * .85, l.color, .26 * l.power);
    c.globalCompositeOperation = "source-over"; c.imageSmoothingEnabled = false; this.lamps = [];
  }
}

/* ---------- Cámara: temblor y golpe de zoom sobre toda la arena ---------- */
const camera = {
  power: 0, zoom: 0, field: document.querySelector("#field"),
  kick(shake, zoom = 0) { shake *= save.opts.shake; zoom *= save.opts.shake; if (reducedMotion.matches || !shake) return; this.power = Math.min(9, Math.max(this.power, shake)); this.zoom = Math.max(this.zoom, zoom); },
  update(dt, time) {
    this.power *= Math.exp(-dt * 11); this.zoom *= Math.exp(-dt * 6); if (this.power < .12) this.power = 0; if (this.zoom < .002) this.zoom = 0;
    const p = this.power, x = Math.sin(time * 71) * p, y = Math.cos(time * 93) * p * .8, s = 1 + this.zoom + p * .0075, css = p || this.zoom ? `translate(${(x / 6.4).toFixed(3)}%,${(y / 3.6).toFixed(3)}%) scale(${s.toFixed(4)})` : "none";
    if (css !== this.css) this.field.style.setProperty("--cam", this.css = css);
  }
};
