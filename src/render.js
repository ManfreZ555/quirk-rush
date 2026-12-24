/* =====================================================================
   QUIRK RUSH · ESCENA
   Convierte los eventos de la simulación en animación, luz y partículas.
   ===================================================================== */
const TEXT_COLOR = { burn: "#ff9b3d", chain: "#ffee7a", dash: "#9df5ff", slam: "#d9a8ff", blast: "#ffb066", armor: "#ffcf4a", special: "#8dffe9", hazard: "#ffcf4a", ult: "#ffe27a" };
const slotRamp = (g, slot) => { for (const id of g.boons.keys()) if (boonById[id].slot === slot) return boonById[id].mentor; return STYLES[g.style].hero === "prisma" ? "prisma" : "mint"; };
/** Color propio del héroe según su traje */
const toneOf = h => { const m = SUITS[suitOf(h)].accent?.m; return m && m.length === 7 ? m : MINT; };

const tone0 = h => toneOf(h) + "80";

/* ---------- Avisos enemigos ---------- */
function drawTell(c, t, time) {
  const { x, y, tx, ty, r, progress: p, kind } = t, last = p > .8, blink = last && Math.floor(time * 22) % 2;
  if (kind === "line") {
    const a = Math.atan2((ty - y) / FLAT, tx - x), len = Math.hypot(tx - x, (ty - y) / FLAT), nx = -Math.sin(a), ny = Math.cos(a), at = (d, s) => [x + Math.cos(a) * d + nx * s, y + (Math.sin(a) * d + ny * s) * FLAT], quad = (d0, d1, s0, s1, color) => poly(c, [at(d0, s0), at(d1, s0), at(d1, s1), at(d0, s1)], color);
    quad(0, len, -r, r, RED + "3c"); quad(0, len * p, -r, r, blink ? "#fff6ddb0" : RED + "70");
    for (let d = (time * 150) % 34; d < len; d += 34) { const w = r * .8; poly(c, [at(d, -w), at(d + 5, -w), at(d + 5 + w, 0), at(d + w, 0)], "#ff879566"); poly(c, [at(d + w, 0), at(d + 5 + w, 0), at(d + 5, w), at(d, w)], "#ff879566"); }
    for (const s of [-r, r]) stampLine(c, ...at(0, s), ...at(len, s), 1, last ? "#fff6dd" : "#ff6f80"); return;
  }
  if (kind === "spawn") { oval(c, x, y, r, RED + "30"); oval(c, x, y, r * p, "#ff8a5c40"); dashes(c, x, y, r, "#ff8a5c", 6, time * .9); dashes(c, x, y, r * .6, "#ffd9a0", 4, -time * 1.6, 1); for (let i = 0; i < 7; i++) { const k = (time * 1.7 + i * .15) % 1; box(c, k < .5 ? "#ffe5ab" : "#ff8a5c", x + Math.cos(i * 2.4) * r * .7, y + Math.sin(i * 2.4) * r * .4 - k * 34, 2, 4); } const w = Math.round(r * (.2 + p * .5)); c.globalAlpha = .16 + p * .2; c.fillStyle = "#ff8a5c"; c.fillRect(Math.round(x - w), Math.round(y - 74), w * 2, 74); c.globalAlpha = 1; return; }
  const tone = kind === "bolt" ? "#ffb03a" : RED; oval(c, x, y, r, tone + "34"); oval(c, x, y, r * p, blink ? "#fff6dda0" : tone + "68"); dashes(c, x, y, r, last ? "#fff2b5" : tone, Math.max(6, Math.round(r / 5)), time * 1.2, 2, last ? 1 : .6);
  if (kind === "bolt") drawIcon(c, "bolt", x, y - 2, 14, blink ? "#fff" : "#ffdd59");
}

/* ---------- Escenario ---------- */
function drawProp(c, p, time) {
  const { x, y } = p;
  if (p.kind === "pillar") {
    oval(c, x + 2, y + 3, 21, "#0a062688"); box(c, "#0d0c22", x - 16, y - 41, 32, 48); box(c, "#0d0c22", x - 18, y - 2, 36, 10);
    box(c, "#222544", x - 15, y - 34, 30, 34); box(c, "#333965", x - 15, y - 34, 9, 34); box(c, "#576099", x - 13, y - 34, 3, 34); box(c, "#191934", x + 9, y - 34, 6, 34);
    box(c, "#576099", x - 15, y - 40, 30, 8); box(c, "#929ad1", x - 15, y - 40, 30, 2); box(c, "#191934", x - 9, y - 38, 18, 4); const f = Math.floor(time * 14) % 4; for (let i = 0; i < 4; i++) box(c, (i + f) % 4 ? "#333965" : "#747ca3", x - 8 + i * 4, y - 37, 3, 2);
    for (let i = 0; i < 4; i++) box(c, "#0d0c22", x - 5, y - 25 + i * 4, 12, 2); box(c, "#333965", x - 17, y - 1, 34, 6); box(c, "#576099", x - 17, y - 1, 34, 1); for (let i = 0; i < 4; i++) box(c, "#e8a22a", x - 15 + i * 9, y + 1, 5, 3);
    box(c, "#0c4761", x - 3, y - 30, 8, 2); box(c, MINT, x - 3, y - 30, 2 + Math.floor((Math.sin(time * 3 + x) + 1) * 3), 2); return;
  }
  const hot = p.fuse > 0 && Math.floor(p.fuse * 24) % 2, shake = p.fuse ? Math.round(Math.sin(time * 90) * 1.5) : 0, puff = p.fuse ? 1 : 0; oval(c, x + 1, y + 2, 13, "#0a062688"); if (p.fuse) { oval(c, x, y, 58, "#ff9b2e30"); dashes(c, x, y, 58, "#ffd034", 12, time * 2, 2); }
  const X = x + shake; box(c, "#0d0c22", X - 9 - puff, y - 23, 18 + puff * 2, 26); box(c, "#0d0c22", X - 7, y - 25, 14, 29); const [a, b, d] = hot ? ["#fffdf1", "#fff0a3", "#ffdd59"] : ["#c22f4a", "#ff5b50", "#7d1c3c"];
  box(c, a, X - 8 - puff, y - 22, 16 + puff * 2, 23); box(c, b, X - 6, y - 22, 4, 23); box(c, "#ffb3a0", X - 5, y - 21, 1, 20); box(c, d, X + 4, y - 22, 4 + puff, 23); box(c, "#929ad1", X - 7, y - 24, 14, 3); box(c, "#576099", X - 4, y - 23, 8, 1);
  box(c, "#ffd34c", X - 8, y - 14, 16, 8); for (let i = 0; i < 3; i++) box(c, "#0d0c22", X - 6 + i * 5, y - 14, 2, 8); box(c, d, X - 8, y - 4, 16, 1);
}
function drawDoor(c, d, time, near) {
  const x = d.x, k = clamp01(d.age / .45), h = Math.round(33 * k), color = d.color, open = Math.round(20 * easeOut(clamp01((d.age - .3) / .35)));
  c.globalAlpha = .13 * k; for (let i = 0; i < 4; i++) poly(c, [[x - 20 + i * 2, 78], [x + 20 - i * 2, 78], [x + 38 - i * 5, 132 - i * 9], [x - 38 + i * 5, 132 - i * 9]], color); c.globalAlpha = 1;
  box(c, "#0d0c22", x - 27, 78 - h - 4, 54, h + 6); box(c, near ? "#576099" : "#333965", x - 25, 78 - h - 2, 50, h + 2); box(c, "#929ad1", x - 25, 78 - h - 2, 50, 2); box(c, "#0a0823", x - 20, 78 - h + 3, 40, h - 3); if (h < 8) return;
  c.save(); c.beginPath(); c.rect(x - 20, 78 - h + 3, 40, h - 3); c.clip(); c.globalAlpha = .42; box(c, color, x - 20, 40, 40, 40);
  for (let i = 0; i < 5; i++) { c.globalAlpha = .28; oval(c, x, 62, ((time * 13 + i * 7) % 35) + 2, i % 2 ? "#ffffff" : color, 1.6, .8); } c.globalAlpha = .8; for (let i = 0; i < 7; i++) { const q = (time * (18 + i * 3) + i * 9) % 46; box(c, i % 3 ? color : "#fff", x - 18 + (i * 13) % 37, 80 - q, 1 + i % 2, 3); }
  c.globalAlpha = 1; for (const s of [-1, 1]) { const px = s < 0 ? x - 20 - open : x + open; box(c, "#222544", px, 40, 20, 40); box(c, "#333965", px + 2, 40, 16, 40); box(c, "#e8a22a", s < 0 ? px + 17 : px, 40, 3, 40); } c.restore();
  for (const s of [-1, 1]) box(c, Math.sin(time * 6) > 0 || near ? color : "#333965", x + s * 23 - 1, 78 - h + 6, 2, 5);
  if (d.hard) for (const s of [-1, 1]) { drawIcon(c, "skull", x + s * 34, 70, 13, "#0d0c22"); drawIcon(c, "skull", x + s * 34, 69, 11, Math.sin(time * 7) > -.4 ? "#ff5b74" : "#ffb3b8"); }
  if (open < 16) return; const bob = Math.round(Math.sin(time * 3 + x) * 1.6), R = near ? 15 : 13; oval(c, x, 62 + bob, R, "#0d0c22", 0, 1); oval(c, x, 62 + bob, R, near ? "#fff" : color, 2, 1); drawIcon(c, d.icon, x, 62 + bob, 16, color);
  label(c, d.name.toUpperCase(), x, 94, near ? "#fff" : color, 12); if (d.hard) label(c, "ÉLITE · MEJOR BOTÍN", x, 104, "#ff8795", 10);
}
function drawPickup(c, p, time, age) {
  if (p.kiosk) {
    const { x, y } = p, bob = Math.round(Math.sin(time * 3)); oval(c, x, y + 4, 34, "#0a062688"); box(c, "#0d0c22", x - 31, y - 52, 62, 58); box(c, "#222544", x - 29, y - 34, 58, 38); box(c, "#0c4761", x - 24, y - 34, 48, 19); for (let i = 0; i < 5; i++) box(c, ["#ff5f80", "#7dffb0", "#ffd34c", "#c58bff", "#6fe3ff"][i], x - 21 + i * 9 + (i > 1 ? 3 : 0), y - 20, 4, 4);
    box(c, "#333965", x - 10, y - 34 + bob, 20, 16); box(c, "#929ad1", x - 10, y - 34 + bob, 20, 1); box(c, "#0a0823", x - 8, y - 32 + bob, 16, 9); const blink = time % 3 < .12 ? 1 : 3; box(c, "#6fe3ff", x - 5, y - 30 + bob, 2, blink); box(c, "#6fe3ff", x + 3, y - 30 + bob, 2, blink); box(c, "#6fe3ff", x - 2, y - 26 + bob, 4, 1); box(c, "#576099", x + 13, y - 26 + Math.round(Math.sin(time * 9) * 2), 4, 9); box(c, "#929ad1", x + 12, y - 29 + Math.round(Math.sin(time * 9) * 2), 6, 4);
    box(c, "#576099", x - 29, y - 15, 58, 4); box(c, "#929ad1", x - 29, y - 15, 58, 1); box(c, "#333965", x - 26, y - 8, 52, 10); drawIcon(c, "coin", x, y - 3, 10, "#ffd34c");
    for (let i = 0; i < 8; i++) { const w = Math.round(Math.sin(time * 2.4 + i * .7)); box(c, i % 2 ? "#fff3d6" : "#ff5f80", x - 32 + i * 8, y - 52, 8, 14 + w); box(c, i % 2 ? "#d6c3a4" : "#c22f4a", x - 32 + i * 8, y - 40 + w, 8, 3); } for (let i = 0; i < 9; i++) box(c, (i + Math.floor(time * 4)) % 3 ? "#7a4a12" : "#fff0a3", x - 32 + i * 8, y - 54, 2, 2); label(c, "TIENDA", x, y - 59, "#6fe3ff", 14); return;
  }
  const drop = clamp01(age / .4), y = p.y - 18 + Math.sin(time * 3.4) * 3 - (1 - easeOut(drop)) * 90; c.globalAlpha = .1; for (let i = 0; i < 3; i++) box(c, p.color, p.x - 13 + i * 4, p.y - 110, 26 - i * 8, 110); c.globalAlpha = 1;
  oval(c, p.x, p.y, 15, "#0a062670"); dashes(c, p.x, p.y, 20 + Math.sin(time * 5) * 2, p.color, 6, time * .7); for (let i = 0; i < 4; i++) { const a = time * 2.6 + i * 1.57; box(c, i % 2 ? "#fff" : p.color, p.x + Math.cos(a) * 19, y + Math.sin(a) * 7, 2, 2); }
  oval(c, p.x, y, 15, "#0d0c22", 0, 1); oval(c, p.x, y, 14, p.color, 2, 1); const shine = (time * 1.1) % 1.6; drawIcon(c, p.icon, p.x, y, 17, shine < .12 ? "#fff" : p.color); if (drop === 1) label(c, p.name.toUpperCase(), p.x, y - 22, "#fff", 14);
}
function drawShot(c, s, time, ramp) {
  const foe = s.kind === "enemy", a = Math.atan2(s.vy, s.vx), y = s.y - 13, ux = Math.cos(a), uy = Math.sin(a), r = s.r;
  if (s.kind === "special" || s.kind === "wave") { const R = s.kind === "wave" ? 20 : 32, wob = Math.floor(time * 24) % 2; for (let i = 2; i >= 0; i--) slash(c, s.x - ux * (12 + i * 7), y - uy * (12 + i * 7), Math.atan2(uy / FLAT, ux), R - i * 4 + wob, 1.35, i % 2 ? -1 : 1, .16 + i * .16, ramp, true); return; }
  const q = foe ? RAMP.red : ramp; for (let i = 5; i > 0; i--) { const w = Math.max(1, Math.round((1 - i / 6) * r)); box(c, q[i > 3 ? 4 : i > 1 ? 3 : 2], s.x - ux * i * r * .85 - w / 2, y - uy * i * r * .85 - w / 2, w, w); }
  oval(c, s.x, y, r + 1, q[4], 0, 1); oval(c, s.x, y, r, q[2], 0, 1); oval(c, s.x - 1, y - 1, r * .55, q[Math.floor(time * 20) % 2], 0, 1);
}

/* ---------- Festival de Héroes: gradas llenas, pancartas y confeti ---------- */
const crowdSheets = [];
function crowd(c, time, cheer) {
  if (!crowdSheets.length) for (let f = 0; f < 2; f++) {
    const s = Object.assign(document.createElement("canvas"), { width: 640, height: 76 }), d = s.getContext("2d"); let q = 17; const rnd = n => (q = q * 16807 % 2147483647) % n; box(d, "#1a1230", 0, 0, 640, 76);
    const skin = ["#f7d3bd", "#c98a5a", "#8f5638", "#e0a08e"], hair = ["#0d0c22", "#5a3228", "#c9602a", "#7a45c9", "#e8ecff", "#00a9b0", "#e23355"], cloth = ["#33405a", "#8a3fb0", "#c22f4a", "#00758e", "#d98a2c", "#576099", "#ffd34c"];
    for (let row = 0; row < 5; row++) { const y = 10 + row * 13; box(d, row % 2 ? "#222044" : "#2b2856", 0, y + 5, 640, 14); for (let i = 0; i < 66; i++) { const x = i * 10 + row % 2 * 5 - 6 + rnd(3), a = skin[rnd(4)], h = hair[rnd(7)], t = cloth[rnd(7)], up = (rnd(5) + f) % 2, arms = rnd(6) === 0; const Y = y - up; box(d, "#0d0c22", x - 1, Y - 6, 9, 14); box(d, t, x, Y + 1, 7, 8); box(d, a, x + 1, Y - 4, 5, 5); box(d, h, x + 1, Y - 5, 5, 2); box(d, h, x + (rnd(2) ? 1 : 5), Y - 4, 1, 3); if (arms) { box(d, a, x - 1, Y - 6 - up, 2, 7); box(d, a, x + 6, Y - 6 - up, 2, 7); } } d.globalAlpha = .1 * (4 - row); box(d, "#0a0823", 0, y - 7, 640, 13); d.globalAlpha = 1; }
    crowdSheets.push(s);
  }
  for (let i = 0; i < 16; i++) { const wave = Math.max(0, Math.sin(time * 2.2 - i * .42)) ** 6 * 6 + (cheer ? Math.abs(Math.sin(time * 9 + i)) * 4 : 0), f = crowdSheets[Math.floor(time * (cheer ? 9 : 3.2) + i * .5) % 2]; c.drawImage(f, i * 40, 0, 40, 70, i * 40, -Math.round(wave), 40, 70); }
  box(c, "#0d0c22", 0, 61, 640, 17); box(c, "#2f2648", 0, 63, 640, 13); box(c, "#ffd034", 0, 63, 640, 1); box(c, "#d98a1c", 0, 75, 640, 1); c.font = '11px "Jersey 10", monospace'; c.textAlign = "center"; for (let i = 0; i < 5; i++) { const x = ((i * 160 - time * 14) % 800 + 800) % 800 - 80; c.fillStyle = i % 2 ? "#19ffdc" : "#ffe27a"; c.fillText(i % 2 ? "ACADEMIA CÉNIT" : "FESTIVAL DE HÉROES", x, 73); drawIcon(c, "star", x + 78, 70, 8, "#ff8be0"); }
}
function pennant(c, x, y, time, a, b, icon) { box(c, "#0d0c22", x - 1, y - 4, 3, 40); box(c, "#929ad1", x, y - 3, 1, 38); for (let i = 0; i < 22; i++) { const w = Math.round(Math.sin(time * 4 - i * .42) * i * .11), h = 17 - Math.round(i * .34); box(c, "#0d0c22", x + 2 + i, y + w - 1 + Math.round(i * .17), 1, h + 2); box(c, i % 7 < 2 ? b : a, x + 2 + i, y + w + Math.round(i * .17), 1, h); } drawIcon(c, icon, x + 10, y + 9 + Math.round(Math.sin(time * 4 - 4) * .9), 9, "#fffdf1"); }

/* ---------- Escena: un lienzo de 640 × 360 y su propio bucle ---------- */
class Arena {
  fx = []; texts = []; ghosts = []; bubbles = []; clock = 0; light = new Lighting; dust = new Particles; flash = 0; flashColor = "#fff"; darkness = 0; ended = 0; turn = 0; impact = null; calm = 0; wordWait = 0; cheer = 0;
  decals = Object.assign(document.createElement("canvas"), { width: 640, height: 360 });
  constructor(tick) { this.tick = tick; const el = this.canvas = Object.assign(document.createElement("canvas"), { width: 640, height: 360 }); yt("#field").append(el); this.c = el.getContext("2d"); warmUp(); }
  /** Onomatopeya: como mucho una cada tercio de segundo para no tapar la acción */
  shout(text, x, y, color, size = 22, force = false) { if (this.wordWait > 0 && !force) return; this.wordWait = .34; this.add2("word", .62, { x: Math.max(50, Math.min(590, x)), y: Math.max(74, y), text, color, size }); }
  /** Viñeta en blanco y negro de un par de fotogramas; nunca más de una por segundo y medio */
  frameHit(x, y, foe) { if (!save.opts.flashes || reducedMotion.matches || this.calm > 0) return; this.calm = 1.5; this.impact = { t: .085, x, y, foe, seed: Math.floor(Math.random() * 3) }; }
  confetti(n, x, y, spread = 40) { for (let i = 0; i < n; i++) { const a = Math.random() * 6.3; this.dust.add({ kind: "confetti", x: x + (Math.random() - .5) * spread, y, z: 10 + Math.random() * 20, vx: Math.cos(a) * 90, vy: Math.sin(a) * 40, vz: 90 + Math.random() * 130, g: 150, drag: 1.5, life: 1.4 + Math.random(), color: ["#ffd034", "#19ffdc", "#ff5b74", "#c58bff", "#fffdf1"][i % 5] }); } }
  add2(kind, life, o) { this.fx.push({ kind, life, age: 0, ...o }); }
  say(text, x, y, color, size = 16, o = {}) { this.texts.push({ text, x, y, color, size, age: 0, life: .75, vx: (Math.random() - .5) * 34, vy: -74, ...o }); if (this.texts.length > 60) this.texts.shift(); }
  boom(x, y, z, size, ramp, floor = true) {
    this.add2("blast", .52, { x, y, z, size, ramp, seed: Math.random() < .5 ? 0 : 1, flip: Math.random() < .5 }); this.add2("lamp", .4, { x, y, r: size * 2.6, color: RAMP[ramp][2] }); this.dust.burst(Math.round(size / 3), x, y, z, size * 4.4, RAMP[ramp].slice(0, 4), { up: 170, p: { life: .5 + Math.random() * .3 } });
    if (floor) { this.add2("ring", .34, { x, y, r: size * 1.25, color: RAMP[ramp][1], line: 5 }); this.scorch(x, y, size * .55); }
  }
  scorch(x, y, r) { const d = this.decals.getContext("2d"); d.globalAlpha = .3; oval(d, x, y, r, "#0d0a20"); d.globalAlpha = .34; oval(d, x, y, r * .6, "#0d0a20"); d.globalAlpha = .5; for (let i = 0; i < 9; i++) { const a = Math.random() * 6.3, q = r * (.9 + Math.random() * .5); box(d, "#0d0a20", x + Math.cos(a) * q, y + Math.sin(a) * q * FLAT, 2 + Math.random() * 3, 2); } d.globalAlpha = 1; }
  /** Mancha de tinta que se queda en el suelo toda la sala */
  blot(x, y, r) { const d = this.decals.getContext("2d"); d.globalAlpha = .62; oval(d, x, y, r * .62, "#14112a"); for (let i = 0; i < 11; i++) { const a = i * .571 + Math.random() * .4, q = r * (.55 + Math.random() * .5); oval(d, x + Math.cos(a) * q, y + Math.sin(a) * q * FLAT, 2 + Math.random() * 6, "#14112a"); } d.globalAlpha = 1; }
  /** Círculo de luz de Farol */
  halo(c, q, time) { const k = Math.min(1, q.t * 2), r = q.r + Math.sin(time * 4) * 2; c.globalAlpha = .2 * k; oval(c, q.x, q.y, r, "#ffc23d"); oval(c, q.x, q.y, r * .6, "#fff0a3"); c.globalAlpha = k; oval(c, q.x, q.y, r, "#ffc23d", 2); dashes(c, q.x, q.y, r - 6, "#fff7a9", 14, time * .25, 2, .4); c.globalAlpha = 1; this.light.add(q.x, q.y, r * 2.1, "#ffc23d", k); if (Math.random() < .5) this.dust.add({ kind: "ember", x: q.x + (Math.random() - .5) * r * 1.5, y: q.y + (Math.random() - .5) * r * .9, z: 2, vz: 30, life: .8 }); }
  /** Tiempo detenido: sepia, esfera gigante en el suelo y aguja que marca lo que queda */
  stasis(c, g, time) { const k = Math.min(1, g.stasis * 3), a = -1.571 + 6.283 * (1 - g.stasis / 3), X = 320, Y = 204; c.globalAlpha = .2 * k; c.fillStyle = "#c98a3c"; c.fillRect(0, 0, 640, 360); c.globalAlpha = .55 * k; oval(c, X, Y, 150, "#ffe9b8", 3); for (let i = 0; i < 12; i++) { const q = i * .5236; stampLine(c, X + Math.cos(q) * 134, Y + Math.sin(q) * 134 * FLAT, X + Math.cos(q) * 144, Y + Math.sin(q) * 144 * FLAT, i % 3 ? 2 : 4, "#ffe9b8"); } stampLine(c, X, Y, X + Math.cos(a) * 122, Y + Math.sin(a) * 122 * FLAT, 3, "#ffe9b8"); c.globalAlpha = 1; }
  crack(x, y, r) { const d = this.decals.getContext("2d"); d.globalAlpha = .55; for (let i = 0; i < 7; i++) { let a = i * .9 + Math.random() * .5, px = x, py = y; for (let s = 0; s < 4; s++) { const l = r * (.14 + Math.random() * .16), nx = px + Math.cos(a) * l, ny = py + Math.sin(a) * l * FLAT; stampLine(d, px, py, nx, ny, s < 2 ? 2 : 1, "#100d26"); px = nx; py = ny; a += (Math.random() - .5) * 1.1; } } d.globalAlpha = 1; }

  /* Traduce cada evento de las reglas a espectáculo */
  react(e, g, time) {
    const { x, y, tx, ty, r, n } = e, h = g.hero, P = this.dust, away = Math.atan2(y - h.y, x - h.x);
    switch (e.kind) {
      case "swing": { const dir = Math.atan2((ty - y) / FLAT, tx - x), key = slotRamp(g, "attack"); this.add2("slash", n ? .27 : .2, { dir, r, half: e.half, side: e.side, heavy: !!n, ramp: RAMP[key] }); if (n) { camera.kick(1.4); P.smoke(4, x, y, 2, 14); } break; }
      case "hit": {
        const heavy = n >= 30, color = TEXT_COLOR[e.src] || "#fff"; if (e.foe) { const v = visualOf(e.foe); if (e.src !== "burn") { v.flash = 1; squash(e.foe, heavy ? 9 : 5); v.lean = Math.cos(away) * (heavy ? .34 : .16); } }
        this.say(String(n), x + (Math.random() - .5) * 18, y - 32, color, e.src === "burn" || e.src === "chain" ? 13 : n >= 60 ? 26 : heavy ? 21 : 16, { vx: Math.cos(away) * 26 + (Math.random() - .5) * 26 });
        if (heavy && e.src !== "burn" && e.src !== "assist" && Math.random() < (n >= 60 ? .8 : .28)) this.shout(e.src === "ult" ? "¡BOOOM!" : pickOne(["¡PAM!", "¡ZAS!", "¡CRAC!", "¡BUM!"]), x + (Math.random() - .5) * 40, y - 58, RAMP[slotRamp(g, "attack")][3], n >= 60 ? 25 : 19);
        if (e.src === "burn") { P.add({ kind: "ember", x, y, z: 14, vz: 40, life: .5 }); break; }
        const ramp = e.src === "attack" ? RAMP[slotRamp(g, "attack")] : e.src === "chain" ? RAMP.centella : e.src === "armor" ? RAMP.gold : RAMP.mint, z = 15; this.add2("star", heavy ? .2 : .13, { x: x - Math.cos(away) * 6, y: y - z, r: heavy ? 21 : 13, ramp, spin: Math.random() * 3 }); P.burst(heavy ? 13 : 6, x, y, z, heavy ? 250 : 170, ramp.slice(0, 4), { dir: away, spread: 1.5, up: 70 }); if (heavy) camera.kick(1.6); break;
      }
      case "death": {
        if (!e.foe) break; const v = visualOf(e.foe), boss = e.foe.kind === "boss"; if (boss) { camera.kick(6, .06); this.flash = .7; this.flashColor = "#fff"; this.frameHit(x, y - 30, e.foe); break; }
        P.shatter(v, x, y, 95 + Math.min(120, e.foe.knockback * .4), away, e.foe.kind === "brute" ? 9 : 7, e.foe.kind + e.foe.facing); this.boom(x, y, 14, r * (e.foe.kind === "brute" ? 2.3 : 1.9), e.foe.frozen > 0 || e.foe.chill > 0 ? "nevada" : e.foe.elite ? "contrapeso" : "fogon"); if (e.foe.kind === "brute" || e.foe.elite) camera.kick(3.4); break;
      }
      case "hurt": { const v = visualOf(h); v.reel = 1; v.flash = 1; squash(h, 7); this.say("−" + n, x, y - 42, "#ff5b74", 22, { vy: -92 }); P.burst(12, x, y, 16, 190, RAMP.red.slice(0, 4)); camera.kick(4.6, .02); this.flash = .34; this.flashColor = "#ff2d4a"; break; }
      case "dash": { const key = slotRamp(g, "dash"), a = Math.atan2(ty - y, tx - x); this.dashRamp = RAMP[key]; P.smoke(5, x, y, 2, 13); squash(h, -5); for (let i = 0; i < 7; i++) this.add2("streak", .2 + Math.random() * .12, { x: x + (Math.random() - .5) * 12, y: y - 6 - Math.random() * 28, a, r: 26 + Math.random() * 34, color: RAMP[key][1 + i % 2] }); break; }
      case "punch": case "shoot": { const a = Math.atan2(ty - y, tx - x), foe = e.kind === "shoot", ramp = foe ? RAMP.red : RAMP[slotRamp(g, "attack")]; this.add2("star", .09, { x: x + Math.cos(a) * (r > 20 ? 6 : 21), y: y - 15 + Math.sin(a) * 18, r: 11, ramp, spin: a }); P.burst(3, x + Math.cos(a) * 18, y + Math.sin(a) * 12, 15, 130, ramp, { dir: a, spread: .9, up: 30 }); break; }
      case "special": { const a = Math.atan2(ty - y, tx - x), ramp = RAMP[slotRamp(g, "special")]; camera.kick(2.6, .012); this.add2("star", .18, { x: x + Math.cos(a) * 24, y: y - 16 + Math.sin(a) * 18, r: 27, ramp, spin: a }); P.burst(16, x + Math.cos(a) * 16, y, 15, 260, ramp, { dir: a, spread: 1.1, up: 50 }); P.smoke(4, x, y, 2, 12); break; }
      case "shock": { const ramp = RAMP[slotRamp(g, "shock")]; for (let i = 0; i < 3; i++) this.add2("ring", .42, { x, y, r: r * (1 - i * .16), color: ramp[i + (i ? 1 : 0)], line: 8 - i * 2, wait: i * .05 }); this.add2("lamp", .4, { x, y, r: r * 1.7, color: ramp[2] }); P.smoke(14, x, y, 2, 40); P.burst(22, x, y, 4, 300, ramp, { up: 120 }); this.crack(x + h.facing * 11, y, 40); camera.kick(5, .02); break; }
      case "ult": { this.flash = 1; this.flashColor = "#fff7d0"; this.frameHit(x, y - 20); if (STYLES[g.style].hero === "prisma") for (let q = 0; q < 3; q++) for (let i = 0; i < 8 + q * 5; i++) { const a = i / (8 + q * 5) * 6.283 + q; this.add2("spike", .7, { x: x + Math.cos(a) * (60 + q * 62), y: y + Math.sin(a) * (60 + q * 62) * FLAT, r: 26 + q * 4, ramp: RAMP.prisma, wait: q * .07, seed: i }); } this.add2("ult", .95, { x, y, r }); for (let i = 0; i < 4; i++) this.add2("ring", .6, { x, y, r: r * (1 - i * .14), color: RAMP.gold[i], line: 12 - i * 2, wait: i * .07 }); this.add2("lamp", .8, { x, y, r: 420, color: "#ffd034" }); P.burst(40, x, y, 10, 420, RAMP.gold, { up: 220, p: { life: .8 } }); this.crack(x, y, 90); camera.kick(9, .07); break; }
      case "strike": { this.add2("ring", .28, { x, y, r: r * 1.08, color: "#ffc9b0", line: 6 }); this.add2("disc", .16, { x, y, r, color: "#ff5b62" }); this.add2("lamp", .25, { x, y, r: r * 1.8, color: RED }); P.smoke(Math.round(r / 6), x, y, 1, r * .7); P.burst(Math.round(r / 5), x, y, 2, r * 3.4, RAMP.red, { up: 110 }); if (r > 50) { this.crack(x, y, r * .7); camera.kick(3.2); } break; }
      case "boom": { const lift = e.lift || 0, s = r * .82; this.boom(x, y - lift * .1, 10 + lift, s, g.has("fogon_special") || !e.ramp ? "fogon" : e.ramp, !lift); P.smoke(7, x, y, 6 + lift, r * .5, ["#5c4a6e", "#3d3355", "#241a38"], { life: .8, vz: 34 }); camera.kick(lift ? 3 : 4.4, .01); break; }
      case "collapse": { P.shatter(visualOf(e.corpse?.foe || h), x, y, 0, 0, 9, "boss" + (e.corpse?.foe.facing || 0)); this.confetti(60, x, y, 300); this.shout("¡KABOOM!", x, y - 90, "#f0482f", 34, true); this.boom(x, y, 30, 88, "gold"); this.boom(x - 24, y - 4, 46, 54, "fogon", false); this.boom(x + 26, y + 4, 22, 58, "red", false); for (let i = 0; i < 3; i++) this.add2("ring", .8, { x, y, r: 230 - i * 50, color: RAMP.gold[i], line: 11 - i * 3, wait: i * .08 }); P.coins(26, x, y); this.flash = 1; this.flashColor = "#fff"; camera.kick(9, .09); break; }
      case "zap": { this.add2("zap", .26, { x, y, ramp: e.foe ? RAMP.limite : RAMP.centella }); this.add2("ring", .3, { x, y, r, color: "#fff7a9", line: 4 }); this.add2("lamp", .3, { x, y, r: 130, color: "#ffdd3c" }); P.burst(13, x, y, 3, 230, RAMP.centella, { up: 130 }); this.scorch(x, y, r * .35); camera.kick(2.4); break; }
      case "chain": this.add2("chain", .17, { x, y, tx, ty }); this.add2("star", .12, { x: tx, y: ty - 15, r: 11, ramp: RAMP.centella, spin: 1 }); break;
      case "beam": this.add2("beam", .3, { x, y, tx, ty, r }); P.burst(12, tx, ty, 6, 200, RAMP.red, { up: 80 }); this.scorch(tx, ty, 9); camera.kick(2); break;
      case "slam": this.say("¡PUM!", x, y - 46, "#e2c0ff", 19, { vx: 0 }); this.add2("star", .2, { x, y: y - 14, r: 25, ramp: RAMP.contrapeso, spin: .4 }); P.burst(12, x, y, 14, 230, RAMP.contrapeso, { dir: away + Math.PI, spread: 1.8 }); P.smoke(5, x, y, 8, 14); if (e.foe) squash(e.foe, 12); camera.kick(3.6); break;
      case "quake": this.add2("ring", .34, { x, y, r, color: "#ecd4ff", line: 6 }); P.smoke(9, x, y, 1, r * .6); this.crack(x, y, r * .7); camera.kick(4); break;
      case "shatter": this.add2("ring", .34, { x, y, r, color: "#d3f3ff", line: 5 }); // cae en «ice»
      case "ice": for (let i = 0; i < (e.kind === "ice" ? 10 : 22); i++) { const a = Math.random() * 6.3, v = (e.kind === "ice" ? 60 : 200) * (.4 + Math.random()); P.add({ kind: "shard", x, y, z: 14, vx: Math.cos(a) * v, vy: Math.sin(a) * v * FLAT, vz: 70 + Math.random() * 110, g: 380, drag: 1.6, life: .6, size: 3 + Math.random() * 2 }); } this.add2("lamp", .3, { x, y, r: 100, color: "#7fd6ff" }); break;
      case "frost": for (let i = 0; i < 16; i++) { const q = i / 15; P.add({ kind: "shard", x: mix(x, tx, q) + (Math.random() - .5) * 22, y: mix(y, ty, q) + (Math.random() - .5) * 12, z: 1, vz: 60 + Math.random() * 50, g: 260, life: .5 + Math.random() * .3, size: 3 }); } break;
      case "pull": this.add2("suck", .3, { x, y, r }); break;
      case "break": this.say(e.word || "¡ARMADURA ROTA!", x, y - 54, "#ffcf4a", 17, { vx: 0, vy: -40, life: 1 }); P.burst(20, x, y, 18, 280, RAMP.gold, { up: 160, p: { life: .6 } }); this.add2("star", .24, { x, y: y - 18, r: 32, ramp: RAMP.gold, spin: 0 }); camera.kick(3.6); break;
      case "rage": this.frameHit(x, y - 25, e.foe); this.say(e.duel ? "¡EN SERIO!" : "¡FASE 2!", x, y - (e.duel ? 66 : 88), "#ff8795", 28, { vx: 0, vy: -26, life: 1.4 }); for (let i = 0; i < 4; i++) this.add2("ring", .7, { x, y, r: 280 - i * 40, color: RAMP.red[i], line: 10 - i * 2, wait: i * .09 }); P.burst(34, x, y, 30, 330, RAMP.red, { up: 200, p: { life: .8 } }); this.crack(x, y, 110); this.flash = .42; this.flashColor = "#ff2d4a"; camera.kick(9, .05); break;
      case "revive": this.say("¡SEGUNDA OPORTUNIDAD!", x, y - 56, GOLD, 19, { vx: 0, vy: -26, life: 1.5 }); for (let i = 0; i < 3; i++) this.add2("ring", .7, { x, y, r: r * (1.2 - i * .2), color: RAMP.gold[i], line: 8 - i * 2, wait: i * .1 }); this.add2("pillar", .8, { x, y, color: GOLD }); this.flash = .8; this.flashColor = "#fff3b0"; camera.kick(6, .04); break;
      case "pickup": case "enter": this.add2("ring", .4, { x, y, r: 54, color: e.color, line: 5 }); this.add2("pillar", .5, { x, y, color: e.color }); this.add2("lamp", .5, { x, y, r: 150, color: e.color }); P.burst(20, x, y, 16, 210, [e.color, "#ffffff"], { up: 180, p: { life: .7, g: 260 } }); break;
      case "heal": this.say("+" + n, x, y - 42, "#7dffb0", 19, { vx: 0 }); for (let i = 0; i < 9; i++) P.add({ kind: "spark", x: x + (Math.random() - .5) * 26, y: y + 2, z: Math.random() * 20, vz: 60 + Math.random() * 50, life: .5 + Math.random() * .4, color: i % 2 ? "#7dffb0" : "#e4ffef" }); break;
      case "coin": P.coins(Math.min(16, Math.max(2, Math.round(n / 2))), x, y); if (n > 40) this.say(`+${n} CRÉDITOS`, x, y - 46, "#ffd34c", 19, { vx: 0, vy: -40, life: 1.2 }); break;
      case "core": this.say(`+${n} NÚCLEOS`, x, y - 46, "#c9bfff", 19, { vx: 0, vy: -40, life: 1.2 }); P.burst(18, x, y, 16, 170, ["#a99bff", "#ffffff", "#c9bfff"], { up: 190, p: { life: .8, g: 230 } }); break;
      case "ready": this.say("¡DEFINITIVA!", x, y - 50, GOLD, 20, { vx: 0, vy: -36, life: 1.1 }); this.add2("pillar", .5, { x, y, color: GOLD }); P.burst(16, x, y, 10, 140, RAMP.gold, { up: 200, p: { life: .7 } }); break;
      case "over": { const R = RAMP.limite; this.shout("¡LÍMITE!", x, y - 62, "#1489d6", 26, true); this.add2("focus", .42, { x, y: y - 20, color: "#d9fff6" }); this.add2("pillar", .5, { x, y, color: "#7dffe0" }); for (let i = 0; i < 3; i++) this.add2("ring", .4, { x, y, r: r * (1.5 - i * .3), color: R[i], line: 6 - i, wait: i * .05 }); this.crack(x, y, 46); P.burst(22, x, y, 8, 240, R, { up: 190, p: { life: .6 } }); camera.kick(4, .03); break; }
      case "overoff": this.add2("ring", .3, { x, y, r: 34, color: "#7dffe0", line: 3 }); break;
      case "control": this.shout("¡CONTROL TOTAL!", x, y - 62, "#e08a12", 23, true); this.add2("focus", .36, { x, y: y - 20, color: "#fff3b0" }); for (let i = 0; i < 3; i++) this.add2("ring", .45, { x, y, r: r * (1 - i * .18), color: RAMP.gold[i], line: 9 - i * 2, wait: i * .05 }); this.add2("lamp", .5, { x, y, r: 260, color: "#ffd034" }); P.burst(26, x, y, 10, 330, RAMP.gold, { up: 150, p: { life: .6 } }); camera.kick(5, .03); break;
      case "strain": this.say("¡LÍMITE SUPERADO!", x, y - 52, "#8fb4ff", 18, { vx: 0, vy: -34, life: 1.2 }); this.say("−" + n, x, y - 36, "#ff5b74", 18); P.smoke(12, x, y, 14, 26); P.burst(14, x, y, 16, 170, RAMP.limite); squash(h, 9); camera.kick(4); break;
      case "denied": this.say(e.ally ? (g.helper ? "YA ESTÁ AQUÍ" : g.call > 0 ? "EN CAMINO" : "AHORA NO") : h.strain > 0 ? "AGOTADO" : "SIN ENERGÍA", x, y - 44, "#8fb4ff", 14, { vx: 0 }); break;
      case "dodge": this.shout("¡ESQUIVA PERFECTA!", x, y - 58, "#1489d6", 19, true); this.add2("ring", .5, { x, y, r: 80, color: "#d9fff6", line: 3 }); this.add2("focus", .3, { x, y: y - 20, color: "#8fdcff" }); this.ghosts.push({ image: silhouette(visualOf(h), "#ffffff"), v: visualOf(h), x, y, o: {}, age: -.12 }); camera.kick(1, .025); break;
      case "counter": this.shout("¡CONTRA!", x, y - 60, "#c22f4a", 24, true); this.frameHit(x, y - 18, e.foe); this.add2("star", .26, { x, y: y - 16, r: 40, ramp: RAMP.gold, spin: .3 }); camera.kick(4, .025); break;
      case "evade": this.say("¡FALLO!", x, y - 50, "#c4cdf0", 15, { vx: 0 }); P.smoke(4, x, y, 2, 12); break;
      case "block": { const q = e.dir || 0; if (!(this.blockSaid > time)) { this.blockSaid = time + 1.1; this.say("BLOQUEO", x, y - 64, "#94d8ff", 14, { vx: 0 }); } this.add2("star", .12, { x: x + Math.cos(q) * 17, y: y - 18 + Math.sin(q) * 9, r: 16, ramp: RAMP.nevada, spin: q }); P.burst(6, x + Math.cos(q) * 17, y + Math.sin(q) * 9, 18, 190, RAMP.nevada, { dir: q, spread: 1.4 }); break; }
      case "guardbreak": this.blockSaid = time + 1; this.shout("¡GUARDIA ROTA!", x, y - 72, "#d98a2c", 21, true); this.add2("star", .24, { x, y: y - 18, r: 34, ramp: RAMP.gold, spin: 0 }); P.burst(18, x, y, 20, 270, RAMP.nevada, { up: 160, p: { life: .6 } }); camera.kick(4); break;
      case "guardup": this.add2("ring", .3, { x, y, r: 26, color: "#94d8ff", line: 3 }); break;
      case "rank": { const f = FLAIR[n]; if (f?.word) this.shout(f.word, x, y - 66, f.color, 17 + n * 2, n > 2); break; }
      case "lance": { const ramp = RAMP[slotRamp(g, "attack")]; this.add2("lance", .2, { dir: e.dir, r, side: e.side, ramp }); for (let i = 0; i < 5; i++) P.add({ kind: "bit", ramp, x: tx, y: ty, z: 13, vx: Math.cos(e.dir) * 60 + (Math.random() - .5) * 120, vy: (Math.random() - .5) * 80, vz: 30 + Math.random() * 70, g: 300, life: .4, size: 2.4 }); break; }
      case "spike": { const ramp = e.foe ? RAMP.contrapeso : RAMP[g.guest?.mode === "assist" ? "prisma" : slotRamp(g, "attack")]; this.add2("spike", .55, { x, y, r, ramp, seed: Math.floor(Math.random() * 9) }); this.add2("lamp", .3, { x, y, r: r * 2.6, color: ramp[2] }); P.smoke(3, x, y, 1, r * .6); for (let i = 0; i < 5; i++) P.add({ kind: "bit", ramp, x, y, z: 8, vx: (Math.random() - .5) * 150, vy: (Math.random() - .5) * 80, vz: 80 + Math.random() * 90, g: 380, life: .5, size: 3 }); camera.kick(r > 40 ? 3 : 1.1); break; }
      case "gale": { this.add2("gale", .5, { x, y, r, dir: e.dir }); for (let i = 0; i < 26; i++) { const a = e.dir + (Math.random() - .5) * 1.1, q = Math.random() * 60; P.add({ kind: "bit", x: x + Math.cos(a) * q, y: y + Math.sin(a) * q * FLAT, z: 4 + Math.random() * 26, vx: Math.cos(a) * (260 + Math.random() * 260), vy: Math.sin(a) * (260 + Math.random() * 260) * FLAT, drag: 2.4, life: .5, size: 2, ramp: RAMP.viento }); } camera.kick(2.6); break; }
      case "halo": this.add2("ring", .5, { x, y, r: r * 1.25, color: "#fff0a3", line: 7 }); this.add2("pillar", .5, { x, y, color: "#ffc23d" }); P.burst(20, x, y, 6, 170, RAMP.centella, { up: 120 }); camera.kick(2); break;
      case "splat": this.blot(x, y, r); this.add2("splat", .42, { x, y, r, fx: e.tx, fy: e.ty, seed: Math.random() * 6 }); P.burst(16, x, y, 6, 190, ["#4c4968", "#312e4a", "#1c1a30", "#f0552f", "#1c1a30"], { up: 150 }); this.shout("¡PLAS!", x, y - 56, "#5a4f9c"); camera.kick(2); break;
      case "stasis": this.flash = .5; this.flashColor = "#fff0a3"; for (let i = 0; i < 3; i++) this.add2("ring", .7, { x, y, r: r * (1.4 - i * .25), color: ["#fff6e2", "#e8b04a", "#8a2747"][i], line: 9 - i * 2, wait: i * .07 }); this.shout("¡ALTO!", 320, 150, "#c9862a", 30, true); camera.kick(3); break;
      case "blink": P.smoke(11, x, y, 12, 26, ["#98274e", "#581e49", "#2c0f2e"], { life: .5, vz: 30 }); this.add2("ring", .24, { x, y, r: 24, color: "#e23355", line: 3 }); break;
      case "rescue": this.shout("¡A SALVO!", x, y - 46, "#1fae6b", 21, true); this.add2("pillar", .5, { x, y, color: "#7dffb0" }); this.add2("ring", .4, { x, y, r: 46, color: "#7dffb0", line: 5 }); this.confetti(12, x, y); P.coins(5, x, y); break;
      case "late": this.say("Evacuado", x, y - 40, "#c4cdf0", 14, { vx: 0 }); break;
      case "perfect": if (g.type !== "duel") this.say("SIN UN RASGUÑO  +" + n, x, y - 58, "#8fdcff", 17, { vx: 0, vy: -30, life: 1.5 }); P.coins(3, x, y); break;
      case "bubble": this.bubbles = this.bubbles.filter(b => b.who !== e.who); this.bubbles.push({ who: e.who, text: e.text, life: e.t, age: 0 }); break;
      case "assist": this.add2("pillar", .5, { x, y, color: ALLIES[e.ally]?.color || "#ff8be0" }); this.add2("ring", .5, { x, y, r: 70, color: "#ffffff", line: 5 }); P.smoke(10, x, y, 2, 30); camera.kick(3); break;
      case "yield": visuals.set(g.guest, visualOf(e.foe)); this.frameHit(x, y - 20, g.guest); this.shout("¡COMBATE!", x, y - 78, "#e08a12", 32, true); this.cheer = 6; for (let i = 0; i < 3; i++) this.add2("ring", .7, { x, y, r: 200 - i * 40, color: RAMP.gold[i], line: 10 - i * 2, wait: i * .08 }); this.confetti(70, 320, 120, 520); P.smoke(10, x, y, 2, 30); camera.kick(8, .06); break;
      case "ko": if (e.foe) visuals.set(g.guest, visualOf(e.foe)); this.shout("¡FUERA!", x, y - 60, "#c22f4a", 28, true); this.cheer = 4; P.smoke(12, x, y, 2, 30); camera.kick(6, .04); break;
      case "spark": P.burst(5, x, y, 13, 120, RAMP.mint, { up: 40 }); break;
      case "door": for (const d of g.doors) P.smoke(5, d.x, 82, 2, 22); camera.kick(1.8); break;
    }
  }

  drawFx(c, f, h, time) {
    const k = clamp01((f.age - (f.wait || 0)) / f.life); if (f.age < (f.wait || 0)) return; const { x, y, r } = f;
    switch (f.kind) {
      case "slash": slash(c, h.x, h.y - 13, f.dir, r, f.half, f.side, k, f.ramp, f.heavy); break;
      case "blast": { const s = blastSheet(f.ramp, f.seed), w = Math.round(f.size * 2.3), hh = Math.round(w * BLAST_H / BLAST_W), n = Math.min(BLAST_FRAMES - 1, Math.floor(k * BLAST_FRAMES)); c.save(); c.translate(Math.round(x), Math.round(y - f.z)); if (f.flip) c.scale(-1, 1); c.drawImage(s, n * BLAST_W, 0, BLAST_W, BLAST_H, -w >> 1, -Math.round(hh * .56), w, hh); c.restore(); break; }
      case "ring": { const q = r * easeOut(k), w = f.line * (1 - k); if (w > .4) oval(c, x, y, q, f.color, Math.max(1, w)); break; }
      case "gale": for (let i = 0; i < 9; i++) { const o = (i / 8 - .5) * 1.15, q = f.dir + o, reach = r * easeOut(clamp01(k * 1.5)) * (1 - Math.abs(o) * .25), tail = reach * (.35 + k * .6), pts = []; for (let s = 0; s <= 8; s++) { const l = tail + (reach - tail) * s / 8, b = q + Math.sin(l * .045 + i * 2 - time * 14) * .05; pts.push([x + Math.cos(b) * l, y - 15 + Math.sin(b) * l * FLAT]); } c.globalAlpha = 1 - k * k; for (let s = 1; s < pts.length; s++) stampLine(c, ...pts[s - 1], ...pts[s], i % 3 ? 2 : 4, ["#fff6e2", "#bfe6ff", "#ffc7a3"][i % 3]); } c.globalAlpha = 1; break;
      case "splat": { const q = clamp01(k * 4); if (q < 1) stampLine(c, f.fx + (x - f.fx) * q * .6, f.fy - 34 + (y - f.fy) * q * .6, f.fx + (x - f.fx) * q, f.fy - 34 + (y + 34 - f.fy) * q, 7, "#14112a"); const s = easeOut(clamp01(k * 2.2)), z = 1 - clamp01((k - .5) * 2); for (let i = 0; i < 9; i++) { const a = f.seed + i * .698, l = r * s * (i % 2 ? 1 : .66); wedge(c, [[x + Math.cos(a - .24) * 9, y - 8 * z + Math.sin(a - .24) * 6], [x + Math.cos(a) * l, y - 22 * z * (i % 3 / 2) + Math.sin(a) * l * FLAT], [x + Math.cos(a + .24) * 9, y - 8 * z + Math.sin(a + .24) * 6]], i % 4 ? "#1c1a30" : "#4c4968"); } break; }
      case "disc": c.globalAlpha = .7 * (1 - k); oval(c, x, y, r, f.color); c.globalAlpha = 1; break;
      case "star": { const s = r * (k < .35 ? .55 + k * 1.3 : 1); for (let i = 0; i < 6; i++) { const a = f.spin + i * Math.PI / 3 + (i % 2 ? .22 : 0), l = s * (i % 2 ? .62 : 1), from = l * easeIn(k); for (const [w, color] of [[k < .5 ? 4 : 3, f.ramp[2]], [k < .5 ? 2 : 1, f.ramp[0]]]) stampLine(c, x + Math.cos(a) * from, y + Math.sin(a) * from * .85, x + Math.cos(a) * l, y + Math.sin(a) * l * .85, w, color); } if (k < .5) { oval(c, x, y, s * .42, f.ramp[1], 0, .9); oval(c, x, y, s * .28, f.ramp[0], 0, .9); } break; }
      case "streak": { const l = r * (1 - k), d = 40 * k; stampLine(c, x + Math.cos(f.a) * d, y + Math.sin(f.a) * d, x + Math.cos(f.a) * (d + l), y + Math.sin(f.a) * (d + l), 1, f.color); break; }
      case "zap": if (k < .75) { lightning(c, x + 14, -4, x, y - 2, f.ramp || RAMP.centella, k < .3 ? 5 : 3, 10, .5); oval(c, x, y, 13 * (1 - k), "#fffdf1"); } break;
      case "chain": lightning(c, x, y - 14, f.tx, f.ty - 14, RAMP.centella, k < .5 ? 3 : 2, 7, .3); break;
      case "beam": { const w = 1 - k; for (const [q, color] of [[r * 2.2, RAMP.red[4]], [r * 1.5, RAMP.red[3]], [r, RAMP.red[2]], [r * .45, "#fffbe8"]]) if (q * w >= 1) stampLine(c, x, y - 13, f.tx, f.ty - 5, Math.round(q * w), color); break; }
      case "suck": for (let i = 0; i < 3; i++) dashes(c, x, y, r * Math.max(0, 1 - k - i * .16), i ? "#c58bff" : "#ecd4ff", 9, -time * 3 - i, 2, .5); break;
      case "pillar": { const w = Math.round(22 * (1 - k)); c.globalAlpha = .4 * (1 - k); box(c, f.color, x - w, y - 200, w * 2, 200); c.globalAlpha = .8 * (1 - k); box(c, "#fff", x - w / 3, y - 200, Math.max(1, w / 1.5), 200); c.globalAlpha = 1; break; }
      case "ult": if (k < .7) for (let i = 0; i < 9; i++) if ((i + Math.floor(time * 18)) % 3) { const a = i * .7 + Math.floor(f.age * 14) * .35, q = r * easeOut(Math.min(1, k * 2.2)); lightning(c, h.x, h.y - 24, x + Math.cos(a) * q, y + Math.sin(a) * q * FLAT, RAMP.gold, 3, 12, .4); } break;
      case "word": { const s = wordSheet(f.text, f.color, f.size), z = k < .16 ? .4 + easeOut(k / .16) * .85 : k < .28 ? 1.25 - (k - .16) * 2.1 : 1, w = Math.round(s.width * z), q = Math.round(s.height * z); if (k > .82 && Math.floor(time * 26) % 2) break; c.imageSmoothingEnabled = false; c.drawImage(s, Math.round(x - w / 2 + (k < .2 ? (Math.random() - .5) * 4 : 0)), Math.round(y - q / 2 - easeOut(k) * 12), w, q); break; }
      case "focus": c.globalAlpha = .5 * (1 - k); focusLines(c, x, y, f.color, 250, Math.floor(f.age * 24) % 3); c.globalAlpha = 1; break;
      case "lance": { const q = easeOut(clamp01(k * 3)), out = clamp01((k - .45) / .55), ux = Math.cos(f.dir), uy = Math.sin(f.dir) * FLAT, nx = -Math.sin(f.dir), ny = Math.cos(f.dir) * FLAT, X = h.x + nx * f.side * 5, Y = h.y - 14 + ny * f.side * 5, from = 14 + out * r * .75, to = 14 + r * q, w = 8 * (1 - out), at = (d, s) => [X + ux * d + nx * s, Y + uy * d + ny * s + s * .35], mid = from + (to - from) * .28; if (w < 1) break; poly(c, [at(from, 0), at(mid, -w - 2), at(to + 5, 0), at(mid, w + 2)], "#0d0c22"); poly(c, [at(from + 1, 0), at(mid, -w), at(to + 2, 0), at(mid, w)], f.ramp[3]); poly(c, [at(from + 1, 0), at(mid, -w), at(to + 1, 0), at(mid, w * .2)], f.ramp[2]); poly(c, [at(mid, -w * .6), at(to, 0), at(mid, -w * .1)], f.ramp[0]); break; }
      case "spike": { const up = easeOut(clamp01(k * 5)), gone = clamp01((k - .6) / .4), n = r > 40 ? 7 : 4; for (let i = 0; i < n; i++) { const a = i * 2.4 + f.seed, d = i ? r * .55 : 0, hh = (i ? .75 + (i * 37 + f.seed * 13) % 5 * .1 : 1.35) * r * up * (1 - gone); if (hh > 2) crystal(c, x + Math.cos(a) * d, y + Math.sin(a) * d * FLAT, Math.max(2, r * (i ? .15 : .22)), hh, Math.cos(a) * d * .5 + (i ? 0 : 2), f.ramp); } break; }
      case "lamp": this.light.add(x, y, r, f.color, 1 - k); break;
    }
  }

  /** Vida del fondo: barrio, lluvia, reflectores y tormenta */
  ambience(c, g, dt, time) {
    const z = g.zone, P = this.dust;
    for (let i = 0; i < 6; i++) { const dir = i % 2 ? 1 : -1, x = ((time * (16 + i * 7) * dir + i * 131) % 700 + 700) % 700 - 30, y = 12 + i * 8 + Math.round(Math.sin(time * .7 + i)); box(c, "#1a1636", x, y, 6, 2); box(c, "#fff3b0", dir > 0 ? x + 6 : x - 1, y, 1, 1); if (Math.floor(time * 3 + i) % 2) box(c, "#ff4a60", dir > 0 ? x - 1 : x + 6, y, 1, 1); }
    if (z === 3) { crowd(c, time, this.cheer > 0); c.globalAlpha = .3; oval(c, 320, 190, 150, "#ffd034", 3); oval(c, 320, 190, 143, "#fff3b0", 1); c.globalAlpha = 1; if (Math.random() < dt * (this.cheer > 0 ? 40 : 7)) P.add({ kind: "confetti", x: Math.random() * 640, y: 70 + Math.random() * 240, z: 90, vx: 8, vz: -34, life: 2.6, tiny: true, color: ["#ffd034", "#19ffdc", "#ff5b74", "#c58bff"][Math.floor(Math.random() * 4)] }); return; }
    if (z === 0) for (const x of [34, 240, 392, 586]) pennant(c, x, 36, time, "#00a9b0", "#19ffdc", "star");
    if (z === 2) for (const [bx, s] of [[150, .5], [330, -.36], [500, .43]]) { const a = Math.sin(time * s + bx) * .5; c.globalAlpha = .1; poly(c, [[bx - 3, 72], [bx + 3, 72], [bx + Math.sin(a) * 130 + 22, -10], [bx + Math.sin(a) * 130 - 22, -10]], "#ffd9c0"); c.globalAlpha = 1; }
    if (z === 1) {   // lluvia y ondas en los charcos
      for (let i = 0; i < 18 + quality.level * 14; i++) { const q = time + i * 19, x = (i * 47 + q * 46) % 670 - 10, y = (q * 330 + i * 61) % 390 - 14; box(c, i % 3 ? "#a9e2ff7a" : "#e0c4ff88", x, y, 1, 10); }
      if (Math.random() < dt * 34) this.fx.push({ kind: "ring", life: .38, age: 0, x: 40 + Math.random() * 560, y: 95 + Math.random() * 205, r: 7, color: "#9fd8ff88", line: 1.6 });
    } else if (Math.random() < dt * (z === 2 ? 13 : 6)) P.add({ kind: "ember", x: Math.random() * 640, y: z === 2 ? 60 + Math.random() * 290 : 76 + Math.random() * 30, vx: 8 + Math.random() * 14, vz: 16 + Math.random() * 20, life: 1.6 + Math.random() * 1.4, tiny: true });
  }

  /** Devuelve false si no hay nada que dibujar (menús y pausa). */
  update(ms) {
    const frame = this.tick(Math.min(.064, ms / 1e3)); if (!frame) return false; this.turn++;
    const { game: g, events } = frame, h = g.hero, c = this.c, stop = g.freeze > 0 || !frame.dt, dt = frame.dt * (stop ? .18 : g.slow > 0 ? .55 : 1), P = this.dust;
    if (g !== this.previous || g.room !== this.room) { this.fx = []; this.texts = []; this.ghosts = []; this.bubbles = []; this.cheer = 0; P.list = []; this.decals.getContext("2d").clearRect(0, 0, 640, 360); if (g !== this.previous) this.ended = 0; this.previous = g; this.room = g.room; this.lootAge = 0; }
    this.clock += dt; const time = this.clock; for (const e of events) this.react(e.kind === "collapse" ? { ...e, corpse: this.lastCorpse } : e, g, time); if (g.corpse) this.lastCorpse = g.corpse;
    camera.update(frame.dt, time); this.flash = Math.max(0, this.flash - frame.dt * 3.4); this.calm -= frame.dt; this.wordWait -= frame.dt; this.cheer = Math.max(0, this.cheer - frame.dt); if (g.phase === "lost" || g.phase === "won") this.ended += frame.dt; if (g.pickup) this.lootAge += dt; else this.lootAge = 0;
    c.setTransform(1, 0, 0, 1, 0, 0); c.globalAlpha = 1; c.clearRect(0, 0, 640, 360); c.imageSmoothingEnabled = false;

    // --- poses de todos los personajes ---
    const cast = [h, ...g.enemies]; if (g.corpse) cast.push(Object.assign(g.corpse.foe, { corpse: true })); if (g.guest) cast.push(g.guest); if (g.helper) cast.push(g.helper);
    const drawn = cast.map((a, i) => {
      const v = updateVisual(a, stop ? 0 : dt, a.frozen > 0), hero = a === h, phase = hero ? (g.stage === "finale" ? "victory" : g.phase) : ""; v.pose = hero && (g.stage === "finale" && g.stageTime > 2.3 || g.phase === "won") ? v.pose + dt : 0;
      const half = quality.level < 2 && !hero && v.seen && v.flash <= 0 && (this.turn + i) % 2, pose = half ? v.lastPose : v.lastPose = compose(a, v, time, phase), o = { sx: 1 + v.squash * .6, sy: 1 - v.squash, lean: 0, alpha: 1 }; let z = 0;
      v.seen = true; if (pose) { o.sx *= pose.sx; o.sy *= pose.sy; o.lean = pose.lean * a.facing; z = pose.lift; }
      if (hero) { if (g.phase === "lost") { const k = clamp01(this.ended / .5); o.lean = -a.facing * k * .8; o.sy *= 1 - k * .5; o.sx *= 1 + k * .22; z = Math.sin(k * Math.PI) * 12; } }
      else {
        const walk = a.moving && a.frozen <= 0; if (Math.abs(v.lean) > .005) v.lean *= Math.exp(-dt * 9); o.lean += v.lean + (pose ? 0 : a.kind === "drone" || a.kind === "bomb" ? v.vx * .0022 : v.vx * .0007);
        if (walk && (a.kind === "brute" || a.kind === "gunner")) o.lean += Math.sin(v.stride * Math.PI * 2) * (a.kind === "brute" ? .09 : .05);
        if (a.kind === "drone") z = 2 + Math.sin(time * 4 + a.x) * 1.6; if (a.rush > 0 && !pose) { o.lean = Math.cos(a.direction) * .34; o.sx *= 1.08; }
        const tell = g.tells.find(t => t.owner === a); if (tell) { const q = tell.progress; o.sy *= 1 - q * .11 + (q > .85 ? .08 : 0); o.sx *= 1 + q * .09; o.shake = q * 1.8; o.tell = q; }
        if (a.attack > .55 && !pose) { o.sy *= 1.07; o.lean += a.facing * .1; } if (a.stun > 0) o.lean += Math.sin(time * 13) * .1;
        const drop = a.kind === "boss" ? .52 : .24, k = clamp01(v.age / drop);
        if (a.kind === "boss") { z = (1 - easeIn(k)) * 290; if (k === 1 && !v.landed) { v.landed = true; squash(a, 15); for (let i = 0; i < 3; i++) this.add2("ring", .6, { x: a.x, y: a.y, r: 190 - i * 40, color: ["#ffffff", "#ffc9b0", "#c9c7e6"][i], line: 9 - i * 2, wait: i * .06 }); P.smoke(26, a.x, a.y, 2, 64); this.crack(a.x, a.y, 100); camera.kick(9, .05); Mt.effect("power"); } }
        else if (k < 1) { o.sy *= 1 + (1 - k) * .9; o.sx *= .3 + k * .7; v.flash = Math.max(v.flash, 1 - k * .4); } else if (!v.landed) { v.landed = true; squash(a, 7); P.burst(9, a.x, a.y, 8, 130, RAMP.fogon, { up: 90 }); P.smoke(4, a.x, a.y, 1, 16); }
        if (a.corpse) { o.shake = 2.6; o.sy *= 1 - clamp01(g.stageTime / 2.1) * .16; if (Math.floor(time * 16) % 3 === 0) v.flash = .8; }
      }
      const beat = Math.floor(v.stride * 2); if (a.moving && beat !== v.step && !stop) { v.step = beat; if (pose) P.smoke(2, a.x - a.facing * 5, a.y, 1, 7, g.zone === 1 ? ["#cfeeff", "#7fb8e8"] : undefined, { size: 2.6, life: .28 }); else if (a.kind === "brute") { P.smoke(4, a.x, a.y, 1, 15); squash(a, 3); camera.kick(.7); } }
      if (a.kind === "bomb" && Math.random() < dt * 26) P.add({ kind: "ember", x: a.x + 2 * a.facing, y: a.y, z: 20, vz: 26, life: .35 });
      return { a, v, o, z, x: a.x + (o.shake ? Math.round((Math.random() - .5) * 2 * o.shake) : 0) };
    });

    // --- fondo, suelo y luces ---
    const tone = toneOf(h); this.ambience(c, g, dt, time); c.drawImage(this.decals, 0, 0);
    for (const q of g.civils) if (q.state === "trapped") this.beacon(c, q, time);
    if (g.zone === 1 && quality.level === 2) for (const d of drawn) if (d.v.landed || d.a === h) { c.save(); blit(c, d.v, d.a.kind, d.x, d.a.y + 3 + d.z, { ...d.o, sy: d.o.sy * .72, alpha: .17, mirror: true }); c.restore(); }
    if (g.halo) this.halo(c, g.halo, time);
    for (const s of g.zones) { const k = Math.min(1, s.t * 2); c.globalAlpha = k; oval(c, s.x, s.y, s.r, "#7d1c2e88"); oval(c, s.x, s.y, s.r * .72, "#f0482f88"); oval(c, s.x, s.y, s.r * .4, "#ffb03a99"); c.globalAlpha = 1; this.light.add(s.x, s.y, 70, "#ff7f3f", k * (.8 + Math.random() * .2)); if (Math.random() < dt * 22) P.add({ kind: "ember", x: s.x + (Math.random() - .5) * s.r * 1.5, y: s.y + (Math.random() - .5) * s.r * .8, z: 2, vz: 42 + Math.random() * 30, life: .5 + Math.random() * .3 }); }
    for (const d of g.doors) { d.age = (d.age || 0) + dt; drawDoor(c, d, time, St(h, d) < 60); this.light.add(d.x, 96, 92, d.color, .8 * clamp01(d.age / .4)); }
    for (const t of g.tells) { drawTell(c, t, time); if (t.kind !== "line") this.light.add(t.x, t.y, t.r * 1.6, t.kind === "bolt" ? "#ffb03a" : RED, .25 + t.progress * .4); }
    for (const f of this.fx) if (f.kind === "ring" || f.kind === "disc" || f.kind === "suck" || f.kind === "lamp") this.drawFx(c, f, h, time);
    this.light.add(h.x, h.y - 6, h.charge >= 100 ? 150 : 118, h.over ? "#7dffe0" : h.charge >= 100 ? "#ffd034" : tone, .95); if (h.over) this.light.add(h.x, h.y - 10, 190 + Math.random() * 30, "#19a9ff", .7); for (const q of g.civils) if (q.state !== "gone") this.light.add(q.x, q.y - 6, 74, "#7dffb0", .7); for (const a of g.enemies) this.light.add(a.x, a.y - 6, a.kind === "boss" ? 150 : 62, a.frozen > 0 ? "#7fd6ff" : a.burnT > 0 ? "#ff7f3f" : a.elite ? "#c58bff" : RED, .7);
    if (g.helper) this.light.add(g.helper.x, g.helper.y - 14, 105, ALLIES[g.helper.id].color, .85); for (const s of g.shots) this.light.add(s.x, s.y, s.kind === "special" ? 96 : 46, s.kind === "enemy" ? RED : RAMP[slotRamp(g, s.kind === "special" ? "special" : "attack")][2], .85); if (g.pickup) this.light.add(g.pickup.x, g.pickup.y - 8, 110, g.pickup.color, .9); for (const p of g.props) if (p.kind === "pillar") this.light.add(p.x, p.y, 44, null, .4); else if (p.fuse) this.light.add(p.x, p.y, 100, "#ffb03a", .8);
    const dark = [.24, .4, .36, .2][g.zone] + (h.anim?.id === "ult" ? .34 : 0) + (g.enemies.some(e => e.raged) ? .08 : 0); this.darkness += (dark - this.darkness) * Math.min(1, dt * 7); this.light.draw(c, this.darkness); if (g.stasis > 0) this.stasis(c, g, time);

    // --- sombras y personajes, de atrás hacia delante ---
    for (const d of drawn) { const shrink = 1 / (1 + d.z / 70); oval(c, d.a.x, d.a.y, (d.a.kind === "boss" ? 34 : d.a.kind === "bomb" ? 11 : d.a.kind === "brute" ? 21 : 14) * shrink * d.o.sx, "#06041a99", 0, .38); }
    dashes(c, h.x, h.y, 16, h.invuln > 0 && g.stage !== "finale" ? "#ffffff" : tone, 8, time * .6, 1, .6); if (h.charge >= 100) dashes(c, h.x, h.y, 21 + Math.sin(time * 6) * 2, GOLD, 5, -time, 2, .5);
    if (h.dashing > 0 || h.over && h.moving) { this.ghostWait = (this.ghostWait || 0) - dt; if (this.ghostWait <= 0) { this.ghostWait = h.dashing > 0 ? .022 : .07; const d = drawn[0]; this.ghosts.push({ v: d.v, image: silhouette(d.v, h.over ? RAMP.limite[2 + this.turn % 2] : (this.dashRamp || RAMP.mint)[2]), x: h.x, y: h.y - d.z, o: { ...d.o }, age: 0 }); } }
    this.ghosts = this.ghosts.filter(q => { q.age += dt; if (q.age > .3) { tintPool.push(q.image); return false; } blit(c, q.v, "hero", q.x, q.y, { ...q.o, image: q.image, alpha: .6 * (1 - Math.max(0, q.age) / .3) }); return true; });
    for (const { a } of drawn) if ((a.kind === "rival" || a.kind === "sombra") && a.dashing > 0 && !stop) this.ghosts.push({ v: visualOf(a), image: silhouette(visualOf(a), a.kind === "sombra" ? "#e23355" : a.id === "rush" ? "#19ffdc" : "#ff8be0"), x: a.x, y: a.y, o: {}, age: .06 });
    const things = [...g.props.map(p => ({ y: p.y, draw: () => drawProp(c, p, time) })), ...drawn.map(d => ({ y: d.a.y, draw: () => this.actor(c, d, h, time, dt, g) }))]; for (const q of g.civils) if (q.state !== "gone") things.push({ y: q.y, draw: () => { oval(c, q.x, q.y, 9, "#06041a99", 0, .38); drawCivil(c, q, time + q.x); if (q.state === "trapped") this.rubble(c, q); } }); if (g.pickup) things.push({ y: g.pickup.y, draw: () => drawPickup(c, g.pickup, time, this.lootAge) }); things.sort((a, b) => a.y - b.y).forEach(t => t.draw());

    // --- por encima: proyectiles, efectos, partículas y cifras ---
    for (const s of g.shots) drawShot(c, s, time, RAMP[slotRamp(g, s.kind === "special" ? "special" : "attack")]);
    P.update(dt, h, this.decals.getContext("2d")); this.fx = this.fx.filter(f => (f.age += dt) < f.life + (f.wait || 0)); for (const f of this.fx) if (!["ring", "disc", "suck", "lamp"].includes(f.kind)) this.drawFx(c, f, h, time); P.draw(c, time); for (const d of drawn) if (d.a !== h && d.a.hp !== undefined && !d.a.boss) this.bars(c, d); if (h.over || h.strain > 0) this.gauge(c, h, time);
    this.texts = this.texts.filter(t => { t.age += dt; if (t.age > t.life) return false; t.x += t.vx * dt; t.y += t.vy * dt; t.vy *= Math.exp(-dt * 5); const k = t.age / t.life, pop = t.age < .1 ? 1.55 - t.age * 5.5 : 1; if (k > .78 && Math.floor(time * 26) % 2) return true; label(c, t.text, t.x, t.y, t.age < .06 ? "#fff" : t.color, Math.round(t.size * pop)); return true; });
    this.bubbles = this.bubbles.filter(b => (b.age += frame.dt) < b.life); for (const b of this.bubbles) speechBubble(c, b.text, b.who.x, b.who.y - (b.who.kind === "ally" ? 76 : 58), b.age, HEROES[b.who.id]?.color || ALLIES[b.who.id]?.color || MINT);
    if (this.flash > 0) { c.globalAlpha = Math.min(.75, this.flash * (reducedMotion.matches || !save.opts.flashes ? .2 : .7)); c.fillStyle = this.flashColor; c.fillRect(0, 0, 640, 360); c.globalAlpha = 1; }
    if (g.phase === "lost") { c.globalAlpha = clamp01(this.ended / 1.2) * .7; c.fillStyle = "#12041c"; c.fillRect(0, 0, 640, 360); c.globalAlpha = 1; this.actor(c, drawn[0], h, time, 0, g); }
    if (this.impact && (this.impact.t -= frame.dt || .016) > 0) this.panel(c, drawn, h); else this.impact = null;
    if (g.fade > 0) { const out = g.stage === "exit", color = (out ? g.nextDoor : g.door)?.color || MINT; for (let i = 0; i < 17; i++) { const w = Math.round(40 * clamp01(g.fade * 1.7 - (out ? i : 16 - i) / 24)); if (w <= 0) continue; c.fillStyle = "#08071e"; c.fillRect(i * 40 - 1, 0, w + 2, 360); if (w < 40) { c.fillStyle = color; c.fillRect(i * 40 + w, 0, 3, 360); c.fillStyle = "#fff"; c.fillRect(i * 40 + w + 3, 0, 1, 360); } } }
    return true;
  }
  /** Viñeta de impacto: papel blanco, tinta negra y el golpeado en rojo */
  panel(c, drawn, h) {
    const { x, y, foe, seed } = this.impact; c.fillStyle = "#fffdf1"; c.fillRect(0, 0, 640, 360); focusLines(c, x, y, "#0d0c22", 84, seed); for (const d of drawn) { const s = this.ink = silhouette(d.v, d.a === foe ? "#e2314f" : "#0d0c22", this.ink); blit(c, d.v, d.a.kind, d.x, d.a.y - d.z, { ...d.o, alpha: 1, image: s }); }
  }
  /** Civil atrapado: círculo que se llena mientras lo ayudas */
  beacon(c, q, time) {
    oval(c, q.x, q.y, 31, q.helped ? "#7dffb040" : "#7dffb01c"); dashes(c, q.x, q.y, 31, q.helped ? "#fffdf1" : "#7dffb0", 10, time * .5, 1, .6); const n = 60; c.fillStyle = "#7dffb0"; for (let i = 0; i < n * q.p; i++) { const a = i / n * 6.283 - 1.571; c.fillRect(Math.round(q.x + Math.cos(a) * 26 - 1), Math.round(q.y + Math.sin(a) * 26 * FLAT - 1), 3, 2); }
    if (!q.helped) { const b = Math.round(Math.abs(Math.sin(time * 5)) * 3); drawIcon(c, "civil", q.x, q.y - 41 - b, 13, "#0d0c22"); drawIcon(c, "civil", q.x, q.y - 42 - b, 11, "#7dffb0"); }
  }
  rubble(c, { x, y, p }) { const s = Math.round(p * 5); for (const [i, j, w, h] of [[-13, -5, 9, 8], [4, -4, 10, 7], [-6, 0, 12, 6]]) { const X = Math.round(x + i * (1 + p * .5)), Y = Math.round(y + j + s); box(c, "#0d0c22", X - 1, Y - 1, w + 2, h + 2); box(c, "#333965", X, Y, w, h); box(c, "#576099", X, Y, w, 2); box(c, "#e8a22a", X + 2, Y + 3, 3, 1); } }
  /** Barra del Límite bajo los pies: suéltalo en la zona dorada */
  gauge(c, h, time) { const x = Math.round(h.x - 17), y = Math.round(h.y + 9), w = Math.round(34 * h.limit / 100), hot = h.over && h.limit <= 24; box(c, "#0d0c22", x - 1, y - 1, 36, 5); box(c, "#1f3f8f", x, y, 34, 3); box(c, "#8a5a12", x, y, 8, 3); box(c, h.strain > 0 ? "#576099" : hot ? (Math.floor(time * 16) % 2 ? "#ffffff" : "#ffd034") : "#7dffe0", x, y, w, 3); if (hot) label(c, isTouch ? "¡AHORA!" : "¡E!", h.x, y + 15, "#ffd034", 13); }
  actor(c, d, h, time, dt, g) {
    const { a, v, o, x } = d, y = a.y - d.z, hero = a === h;
    const rig = RIGGED[a.kind], hang = rig && SKINS[skinOf(a)].tail; if (hang) { v.tail ??= new Scarf(clothOf(a)); v.tail.update(x + o.lean * hang.up + (3 - hang.back) * a.facing, y - (hang.up - (v.lastPose?.body[1] || 0)) * o.sy, a.facing, v.vx, Math.min(.05, dt), time); if (o.alpha === 1) v.tail.draw(c); }
    if (hero) { if (h.over && dt > 0) { if (Math.random() < .5) { const q = Math.random() * 6.3; lightning(c, x + Math.cos(q) * 9, y - 22 + Math.sin(q) * 14, x + Math.cos(q) * 27, y - 22 + Math.sin(q) * 30, RAMP.limite, 1, 5, .3); } if (Math.random() < .5) this.dust.add({ kind: "spark", x: x + (Math.random() - .5) * 26, y: a.y + 1, z: Math.random() * 12, vz: 90 + Math.random() * 80, life: .35, color: RAMP.limite[Math.floor(Math.random() * 3)] }); } if (h.strain > 0 && Math.random() < dt * 14) this.dust.smoke(1, x, a.y, 34, 8); if (h.invuln > 0 && h.dashing <= 0 && g.stage === "fight" && Math.floor(h.invuln * 18) % 2) o.alpha = .55; if (h.charge >= 100 && Math.random() < .22) this.dust.add({ kind: "spark", x: x + (Math.random() - .5) * 24, y: a.y + 1, z: Math.random() * 30, vz: 70, life: .3, color: RAMP.gold[Math.floor(Math.random() * 3)] }); }
    // contorno: rojo al preparar un ataque, violeta en élites, fuego en la segunda fase
    let edge = ""; if (o.tell > .12) edge = (o.tell > .8 && Math.floor(time * 24) % 2 ? "#ffffff" : "#ff3c60"); else if (a.elite) edge = (Math.sin(time * 5) > 0 ? "#c58bff" : "#7a45c9"); else if (a.kind === "boss" && a.raged) edge = "#ff5b50" ; else if (a.kind === "rival" && a.raged) edge = Math.sin(time * 9) > 0 ? "#ff5b50" : "#ff8be0"; else if (a.kind === "ally") edge = "#0a0823"; else if (hero) edge = h.over ? (Math.floor(time * 20) % 2 ? "#ffffff" : "#7dffe0") : h.charge >= 100 ? "#ffd034bf" : h.strain > 0 ? "#576099" : tone0(h);
    if (edge && (hero ? o.alpha === 1 : a.frozen <= 0)) blit(c, v, a.kind, x, y, { ...o, image: bakeEdge(v, edge) }); else blit(c, v, a.kind, x, y, o);
    if (a.burnT > 0 && Math.random() < .3) this.dust.add({ kind: "ember", x: x + (Math.random() - .5) * a.radius * 1.8, y: a.y + 1, z: Math.random() * a.radius * 1.6, vz: 46, life: .45 });
    if (a.inked > 0 && Math.random() < .16) this.dust.add({ kind: "bit", x: x + (Math.random() - .5) * a.radius * 1.6, y: a.y + 1, z: 14 + Math.random() * 12, vz: -10, g: 160, life: .5, size: 2, ramp: RAMP.tinta });
    if (a.chill > 0 && Math.random() < .07) this.dust.add({ kind: "shard", x: x + (Math.random() - .5) * a.radius * 2, y: a.y + 1, z: 26, vz: -4, g: 40, life: .7, size: 2 });
    if (a.stun > 0 && a.frozen <= 0) for (let i = 0; i < 3; i++) { const q = time * 6 + i * 2.1; box(c, i % 2 ? "#fff7a9" : "#ffdd59", x + Math.cos(q) * 12, y - FOE_HEIGHT[a.kind] + 4 + Math.sin(q) * 4, 3, 3); }
  }
  bars(c, { a, v }) {
    if (v.age < .3) return; v.shown = v.shown === undefined ? a.hp : Math.max(a.hp, v.shown - a.maxHp * .014); const top = Math.round(a.y - FOE_HEIGHT[a.kind] - 1), left = Math.round(a.x - 13); if (a.kind === "escudo" && a.open <= 0) { box(c, "#0d0a20", left - 1, top - 5, 28, 4); box(c, "#1f4f8f", left, top - 4, 26, 2); box(c, "#94d8ff", left, top - 4, Math.ceil(26 * Math.max(0, a.guard) / 70), 2); } if (a.hp >= a.maxHp && !a.maxArmor) return;
    box(c, "#0d0a20", left - 1, top - 1, 28, a.maxArmor ? 8 : 5); box(c, "#4a1636", left, top, 26, 3); box(c, "#fff0c8", left, top, Math.ceil(26 * v.shown / a.maxHp), 3); box(c, "#e2314f", left, top, Math.ceil(26 * a.hp / a.maxHp), 3); box(c, "#ff8a7a", left, top, Math.ceil(26 * a.hp / a.maxHp), 1);
    if (a.maxArmor) { box(c, "#5a3a12", left, top + 4, 26, 2); box(c, "#ffcf4a", left, top + 4, Math.ceil(26 * a.armor / a.maxArmor), 2); }
  }
}
/** Bucle propio: mide lo que cuesta cada fotograma y, si algo falla, no deja el juego colgado. */
function mountArena(tick) {
  const arena = new Arena(tick); let raf = 0, last = 0, smooth = 16.7, faults = 0;
  const api = { arena, step(now, ms) {
    const start = performance.now(); let drew = false;
    try { drew = arena.update(ms); if (drew && faults) faults = Math.max(0, faults - .02); } catch (e) { console.error(e); if (++faults >= 3) { faults = 0; crashed(); } }
    if (drew) quality.sample(performance.now() - start, ms);
  }, loop: { stop() { cancelAnimationFrame(raf); raf = 0; }, start() { last = 0; raf = requestAnimationFrame(turn); } } };
  function turn(now) { raf = requestAnimationFrame(turn); let ms = last ? now - last : 16.7; last = now; smooth += (Math.min(50, ms) - smooth) * .15; if (Math.abs(ms - smooth) < 3) ms = smooth; api.step(now, ms); }   // quita el temblor del reloj del navegador
  quality.reset(); api.loop.start(); return api;
}
