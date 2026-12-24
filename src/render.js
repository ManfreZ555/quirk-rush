/* =====================================================================
   QUIRK RUSH v0.2.0 · DIBUJO
   ===================================================================== */
const MINT = "#19ffdc", RED = "#ff3c60", GOLD = "#ffda54", FLAT = .62;
const FX_LIFE = {
  hit: .5, hurt: .54, punch: .14, special: .28, shock: .36, dash: .23, ult: .66, spawn: .22, ready: .75, strike: .28, death: .39, heal: .7, shoot: .16,
  swing: .17, zap: .3, chain: .2, slam: .32, beam: .26, break: .5, boom: .4, ice: .4, frost: .34, quake: .34, shatter: .42, pull: .3, coin: .7, core: 1, pickup: .5, enter: .4, revive: .8, rage: .7, spark: .14, clear: .1, door: .1
};
const reducedMotion = matchMedia("(prefers-reduced-motion:reduce)");
const iconPaths = {};
function drawIcon(c, id, x, y, size, color) {
  const p = iconPaths[id] ??= new Path2D(_t[id]); c.save(); c.translate(Math.round(x - size / 2), Math.round(y - size / 2)); c.scale(size / 16, size / 16); c.fillStyle = color; c.fill(p, "evenodd"); c.restore();
}
function oval(c, x, y, r, color, line = 0, flat = FLAT) { c.beginPath(); c.ellipse(x, y, Math.max(0, r), Math.max(0, r * flat), 0, 0, Math.PI * 2); if (line) { c.lineWidth = line; c.strokeStyle = color; c.stroke(); } else { c.fillStyle = color; c.fill(); } }
function glow(c, x, y, r, color) { const g = c.createRadialGradient(x, y, 0, x, y, r); g.addColorStop(0, color + "b0"); g.addColorStop(1, color + "00"); c.fillStyle = g; c.fillRect(x - r, y - r, r * 2, r * 2); }
function label(c, text, x, y, color, size = 16) { c.font = `${size}px "Jersey 10", monospace`; c.textAlign = "center"; c.lineWidth = 3; c.lineJoin = "round"; c.strokeStyle = "#11102a"; c.strokeText(text, x, y); c.fillStyle = color; c.fillText(text, x, y); }
/** Rayo quebrado entre dos puntos */
function zigzag(c, x1, y1, x2, y2, color, width, jitter = 7) {
  const n = Math.max(3, Math.round(Math.hypot(x2 - x1, y2 - y1) / 12)); c.beginPath(); c.moveTo(x1, y1);
  for (let i = 1; i < n; i++) c.lineTo(x1 + (x2 - x1) * i / n + (Math.random() - .5) * jitter * 2, y1 + (y2 - y1) * i / n + (Math.random() - .5) * jitter * 2);
  c.lineTo(x2, y2); c.lineWidth = width; c.strokeStyle = color; c.stroke();
}

function drawTell(c, t) {
  const { x, y, tx, ty, r, progress: p, kind } = t;
  if (kind === "line") {
    c.save(); c.translate(x, y); c.scale(1, FLAT); c.rotate(Math.atan2((ty - y) / FLAT, tx - x));
    const len = Math.hypot(tx - x, (ty - y) / FLAT);
    c.fillStyle = RED + "45"; c.fillRect(0, -r, len, r * 2); c.fillStyle = RED + "88"; c.fillRect(0, -r, len * p, r * 2);
    c.fillStyle = p > .8 ? "#fff6dd" : "#ff8795"; c.fillRect(0, -r, len, 1.5); c.fillRect(0, r, len, 1.5); c.restore(); return;
  }
  const tone = kind === "bolt" ? "#ffb03a" : RED;
  oval(c, x, y, r, tone + "3d"); oval(c, x, y, r * p, tone + "88"); oval(c, x, y, r, p > .8 ? "#fff2b5" : tone, 1.6);
  if (kind === "bolt") drawIcon(c, "bolt", x, y - 2, 14, p > .8 ? "#fff" : "#ffdd59");
  if (kind === "spawn") { oval(c, x, y, r * (1 - p), "#ffac72", 1); glow(c, x, y - 8, 24, RED); c.fillStyle = "#ffe5ab"; c.fillRect(x - 1, y - 14, 3, 8); c.fillRect(x - 1, y - 4, 3, 3); }
}

function drawFoeOrHero(c, a, time, invuln) {
  const { kind, x, y } = a, hero = kind === "hero", frozen = a.frozen > 0;
  if (hero && invuln > 0) { oval(c, x, y, 16 + Math.sin(time * 30) * 2, MINT, 1.5); if (Math.floor(invuln * 16) % 2) c.globalAlpha = .6; }
  const jitter = a.stun > 0 && !frozen ? Math.round(Math.sin(time * 60)) : 0;
  drawActor(c, kind, x + jitter, y, frozen ? 0 : time, a.facing, a.moving && !frozen, a.attack, frozen ? 3 : a.flash ? 1 : a.elite ? 2 : 0);
  c.globalAlpha = 1;
  if (hero) { const top = Math.round(y - 50 + Math.sin(time * 5)); c.fillStyle = "#042037"; c.fillRect(x - 5, top, 10, 4); c.fillRect(x - 3, top + 4, 6, 2); c.fillStyle = MINT; c.fillRect(x - 4, top, 8, 2); c.fillRect(x - 2, top + 2, 4, 2); return; }
  // estados visibles: quemado y frío
  if (a.burnT > 0) for (let i = 0; i < 5; i++) { const k = (time * 2.4 + i * .23) % 1; c.fillStyle = k < .4 ? "#ffdd59" : k < .7 ? "#ff9b3d" : "#ff5b50"; c.fillRect(Math.round(x + Math.sin(i * 2.3 + time * 5) * a.radius * .8), Math.round(y - 4 - k * (a.radius * 2 + 8)), 3 - Math.floor(k * 2), 3); }
  if (a.chill > 0 && !frozen) for (let i = 0; i < 4; i++) { const k = (time * .8 + i * .27) % 1; c.fillStyle = i % 2 ? "#d3f3ff" : "#64b6f0"; c.fillRect(Math.round(x + Math.cos(i * 1.9 + time) * a.radius), Math.round(y - 30 + k * 28), 2, 2); }
  if (a.stun > 0 && !frozen) for (let i = 0; i < 3; i++) { const q = time * 6 + i * 2.1; c.fillStyle = "#ffdd59"; c.fillRect(Math.round(x + Math.cos(q) * 11), Math.round(y - 46 + Math.sin(q) * 3), 3, 3); }
  if (kind === "boss") return;
  const top = Math.round(y - (kind === "brute" ? 49 : kind === "bomb" ? 29 : kind === "laser" ? 38 : 43)), left = Math.round(x - 12);
  c.fillStyle = "#160f29"; c.fillRect(left - 1, top - 1, 26, a.maxArmor ? 8 : 5); c.fillStyle = "#ab2551"; c.fillRect(left, top, 24, 3); c.fillStyle = "#ff655f"; c.fillRect(left, top, Math.ceil(24 * a.hp / a.maxHp), 3);
  if (a.maxArmor) { c.fillStyle = "#5a3a12"; c.fillRect(left, top + 4, 24, 2); c.fillStyle = "#ffcf4a"; c.fillRect(left, top + 4, Math.ceil(24 * a.armor / a.maxArmor), 2); }
}

function drawShot(c, s, time) {
  const foe = s.kind === "enemy", special = s.kind === "special" || s.kind === "wave", color = foe ? RED : MINT, r = s.r;
  c.save(); c.translate(s.x, s.y - 13); c.rotate(Math.atan2(s.vy, s.vx)); glow(c, 0, 0, 3 * r, color);
  if (special) for (let i = 0; i < 3; i++) { c.beginPath(); c.arc(-10 - i * 5, 0, s.kind === "wave" ? 13 : 20, -1.15, 1.15); c.lineWidth = 5 - i; c.strokeStyle = i ? color : "#e1fff4"; c.stroke(); }
  else { c.fillStyle = color + "99"; c.fillRect(-r * 3, -2, r * 3, 4); oval(c, 0, 0, r + 1, foe ? "#a20e46" : "#00679e", 0, 1); oval(c, 0, 0, r, color, 0, 1); oval(c, 0, 0, r * .6, foe ? "#fff29e" : "#f8ffff", 0, 1); }
  c.restore();
}

/* ---------- Escenario ---------- */
const box = (c, color, x, y, w, h) => { c.fillStyle = color; c.fillRect(Math.round(x), Math.round(y), w, h); };
function drawProp(c, p, time) {
  const { x, y } = p;
  if (p.kind === "pillar") {
    oval(c, x + 2, y + 3, 21, "#0a062688");
    box(c, "#0d0c22", x - 16, y - 41, 32, 48); box(c, "#0d0c22", x - 18, y - 2, 36, 10);
    box(c, "#222544", x - 15, y - 34, 30, 34); box(c, "#333965", x - 15, y - 34, 9, 34); box(c, "#576099", x - 13, y - 34, 3, 34); box(c, "#191934", x + 9, y - 34, 6, 34);
    box(c, "#576099", x - 15, y - 40, 30, 8); box(c, "#929ad1", x - 15, y - 40, 30, 2); box(c, "#191934", x - 9, y - 38, 18, 4); box(c, "#333965", x - 7, y - 37, 14, 1);
    for (let i = 0; i < 4; i++) box(c, "#0d0c22", x - 5, y - 25 + i * 4, 12, 2);
    box(c, "#333965", x - 17, y - 1, 34, 6); box(c, "#576099", x - 17, y - 1, 34, 1); for (let i = 0; i < 4; i++) box(c, "#e8a22a", x - 15 + i * 9, y + 1, 5, 3);
    box(c, Math.sin(time * 3 + x) > -.3 ? MINT : "#0c4761", x - 3, y - 30, 7, 2); return;
  }
  const hot = p.fuse > 0 && Math.floor(p.fuse * 24) % 2; oval(c, x + 1, y + 2, 13, "#0a062688"); if (p.fuse) oval(c, x, y, 58, "#ffb03a", 1.5);
  box(c, "#0d0c22", x - 9, y - 23, 18, 26); box(c, "#0d0c22", x - 7, y - 25, 14, 29);
  const [a, b, d] = hot ? ["#fffdf1", "#fff0a3", "#ffdd59"] : ["#c22f4a", "#ff5b50", "#7d1c3c"];
  box(c, a, x - 8, y - 22, 16, 23); box(c, b, x - 6, y - 22, 4, 23); box(c, d, x + 4, y - 22, 4, 23); box(c, "#929ad1", x - 7, y - 24, 14, 3); box(c, "#576099", x - 4, y - 23, 8, 1);
  box(c, "#ffd34c", x - 8, y - 14, 16, 8); for (let i = 0; i < 3; i++) box(c, "#0d0c22", x - 6 + i * 5, y - 14, 2, 8); box(c, d, x - 8, y - 4, 16, 1);
}
function drawDoor(c, d, time, near) {
  const x = d.x, k = Math.min(1, d.age / .35), h = Math.round(33 * k), color = d.color, pulse = .5 + Math.sin(time * 4 + x) * .2;
  c.save(); c.globalAlpha = .55 * k; const g = c.createLinearGradient(0, 78, 0, 128); g.addColorStop(0, color + "aa"); g.addColorStop(1, color + "00"); c.fillStyle = g; c.beginPath(); c.moveTo(x - 21, 78); c.lineTo(x + 21, 78); c.lineTo(x + 34, 128); c.lineTo(x - 34, 128); c.fill(); c.restore();
  box(c, "#0d0c22", x - 27, 78 - h - 4, 54, h + 6); box(c, "#333965", x - 25, 78 - h - 2, 50, h + 2); box(c, "#929ad1", x - 25, 78 - h - 2, 50, 2); box(c, "#0a0823", x - 20, 78 - h + 3, 40, h - 3);
  c.save(); c.beginPath(); c.rect(x - 20, 78 - h + 3, 40, h - 3); c.clip(); c.globalAlpha = pulse; c.fillStyle = color; c.fillRect(x - 20, 44, 40, 36); c.globalAlpha = .5; for (let i = 0; i < 6; i++) { const q = (time * 22 + i * 9) % 46; c.fillStyle = "#fff"; c.fillRect(x - 18 + (i * 13) % 37, 80 - q, 2, 4); } c.restore();
  if (d.hard) for (const s of [-1, 1]) { drawIcon(c, "skull", x + s * 34, 70, 13, "#0d0c22"); drawIcon(c, "skull", x + s * 34, 69, 11, "#ff5b74"); }
  if (k < 1) return;
  const bob = Math.round(Math.sin(time * 3 + x)); oval(c, x, 62 + bob, 13, "#0d0c22", 0, 1); oval(c, x, 62 + bob, 13, color, 1.5, 1); drawIcon(c, d.icon, x, 62 + bob, 16, color);
  label(c, d.name.toUpperCase(), x, 94, near ? "#fff" : color, 12);
  if (d.hard) label(c, "ÉLITE · MEJOR BOTÍN", x, 104, "#ff8795", 10);
}
function drawPickup(c, p, time) {
  if (p.kiosk) {
    const { x, y } = p; oval(c, x, y + 4, 34, "#0a062688"); glow(c, x, y - 26, 48, "#6fe3ff");
    box(c, "#0d0c22", x - 31, y - 52, 62, 58); box(c, "#222544", x - 29, y - 34, 58, 38); box(c, "#0c4761", x - 24, y - 34, 48, 19);
    // tendero
    box(c, "#333965", x - 10, y - 34 + Math.round(Math.sin(time * 3)), 20, 14); box(c, "#0a0823", x - 8, y - 32 + Math.round(Math.sin(time * 3)), 16, 9); const blink = time % 3 < .12 ? 1 : 3; box(c, "#6fe3ff", x - 5, y - 30 + Math.round(Math.sin(time * 3)), 2, blink); box(c, "#6fe3ff", x + 3, y - 30 + Math.round(Math.sin(time * 3)), 2, blink);
    box(c, "#576099", x - 29, y - 15, 58, 4); box(c, "#929ad1", x - 29, y - 15, 58, 1); box(c, "#333965", x - 26, y - 8, 52, 10); drawIcon(c, "coin", x, y - 3, 10, "#ffd34c");
    for (let i = 0; i < 8; i++) { box(c, i % 2 ? "#fff3d6" : "#ff5f80", x - 32 + i * 8, y - 52, 8, 14); box(c, i % 2 ? "#d6c3a4" : "#c22f4a", x - 32 + i * 8, y - 40, 8, 3); }
    label(c, "TIENDA", x, y - 57, "#6fe3ff", 14); return;
  }
  const y = p.y - 16 + Math.sin(time * 3.4) * 3; oval(c, p.x, p.y, 17 + Math.sin(time * 5) * 2, p.color, 1.5); glow(c, p.x, y, 32, p.color);
  oval(c, p.x, y, 14, "#0d0c22", 0, 1); oval(c, p.x, y, 14, p.color, 2, 1); drawIcon(c, p.icon, p.x, y, 17, p.color); label(c, p.name.toUpperCase(), p.x, y - 21, "#fff", 14);
}

/* ---------- Efectos ---------- */
const HIT_COLOR = { burn: "#ff9b3d", chain: "#ffee7a", dash: "#9df5ff", slam: "#d9a8ff", blast: "#ffb066", armor: "#ffcf4a", special: "#8dffe9", hazard: "#ffcf4a" };
function drawFx(c, f, time) {
  const { kind, x, y, tx, ty, r, n } = f, k = f.age / FX_LIFE[kind]; let dots = 0, spread = 19, cy = y - 14, tone = MINT;
  c.save(); c.globalAlpha = 1 - k * k;
  const ring = (color, fill = "3a") => { const q = (1 - (1 - k) ** 3) * r; oval(c, x, y, q, color + fill); oval(c, x, y, q, color, 6 * (1 - k) + .5); oval(c, x, y, q * .93, "#ffffff", 2 * (1 - k) + .2); };
  switch (kind) {
    case "swing": {
      const dir = Math.atan2((ty - y) / FLAT, tx - x), grow = Math.min(1, k * 2.4), a0 = dir - f.half * f.side, a1 = dir + f.half * f.side * (grow * 2 - 1);
      c.translate(x, y - 12); c.scale(1, FLAT); const big = n ? 1.25 : 1;
      for (const [rad, w, color] of [[r * .92, 13 * big, "#0a6f8f"], [r * .94, 8 * big, MINT], [r * .97, 3 * big, "#f4fffb"]]) { c.beginPath(); c.arc(0, 0, rad, a0, a1, f.side < 0); c.lineWidth = w * (1 - k * .8); c.strokeStyle = color; c.stroke(); }
      c.restore(); return;
    }
    case "dash": c.translate(x, y - 15); c.rotate(Math.atan2(ty - y, tx - x)); c.fillStyle = MINT + "ad"; for (let i = 0; i < 6; i++) c.fillRect(k * 24, 4 * i - 10, Math.max(0, Math.hypot(tx - x, ty - y) * Math.min(k * 2, 1) - i * 3), 2); c.restore(); return;
    case "chain": c.lineJoin = "miter"; zigzag(c, x, y - 14, tx, ty - 14, "#ffb03a", 4); zigzag(c, x, y - 14, tx, ty - 14, "#fffbd0", 1.6, 5); c.restore(); return;
    case "beam": c.lineCap = "round"; for (const [w, color] of [[r * 2.4 * (1 - k), "#a20e46"], [r * 1.5 * (1 - k), RED], [r * .7 * (1 - k), "#fff6dd"]]) { c.beginPath(); c.moveTo(x, y - 14); c.lineTo(tx, ty - 6); c.lineWidth = w + .2; c.strokeStyle = color; c.stroke(); } c.restore(); return;
    case "zap": ring("#ffdd59"); c.globalAlpha = 1 - k; zigzag(c, x + 8, 0, x, y, "#ffb03a", 6, 9); zigzag(c, x + 8, 0, x, y, "#fffbd0", 2.5, 7); dots = 10; spread = r; cy = y; tone = "#ffdd59"; break;
    case "boom": ring("#ff7f3f", "55"); oval(c, x, y - 12, r * .62 * (1 - k * .7), k < .3 ? "#fffbe0" : "#ffb03a", 0, .9); dots = 20; spread = r * 1.15; tone = "#ff5b50"; break;
    case "quake": ring("#c58bff"); dots = 14; spread = r; cy = y; tone = "#c58bff"; break;
    case "frost": for (let i = 0; i < 12; i++) { const q = i / 11; c.fillStyle = i % 2 ? "#d3f3ff" : "#64b6f0"; c.fillRect(Math.round(x + (tx - x) * q + Math.sin(i * 5) * 12), Math.round(y + (ty - y) * q - 6 - Math.cos(i * 3) * 8 - k * 8), 4, 4); } c.restore(); return;
    case "ice": case "shatter": if (kind === "shatter") ring("#8fdcff"); for (let i = 0; i < 9; i++) { const a = i * .7, q = (kind === "shatter" ? r : 24) * (.4 + k * .8); c.fillStyle = i % 2 ? "#d3f3ff" : "#64b6f0"; c.beginPath(); const px = x + Math.cos(a) * q, py = y - 14 + Math.sin(a) * q * .7; c.moveTo(px, py - 6); c.lineTo(px + 3, py); c.lineTo(px, py + 5); c.lineTo(px - 3, py); c.fill(); } c.restore(); return;
    case "pull": oval(c, x, y, r * (1 - k), "#c58bff", 3); oval(c, x, y, r * (1 - k) * .6, "#e9d4ff", 2); c.restore(); return;
    case "slam": oval(c, x, y, 26 * k + 6, "#e9d4ff", 3 * (1 - k) + .3); label(c, "¡PUM!", x, y - 44 - 10 * k, "#e2c0ff", 17); dots = 8; spread = 24; tone = "#c58bff"; break;
    case "break": label(c, "¡ARMADURA ROTA!", x, y - 50 - 12 * k, "#ffcf4a", 15); dots = 14; spread = 40; tone = "#ffcf4a"; break;
    case "rage": ring(RED); label(c, "¡FASE 2!", x, y - 74 - 8 * k, "#ff8795", 22); break;
    case "revive": ring(GOLD); label(c, "¡SEGUNDA OPORTUNIDAD!", x, y - 54 - 14 * k, GOLD, 18); dots = 18; spread = r; tone = GOLD; break;
    case "pickup": case "enter": oval(c, x, y, r + 30 * k, f.color, 3 * (1 - k) + .3); dots = 12; spread = 42; tone = f.color; break;
    case "spark": dots = 4; spread = 9; break;
    case "ult": case "shock": case "strike": {
      const color = kind === "strike" ? RED : kind === "ult" ? GOLD : MINT; ring(color);
      if (kind === "ult") { c.fillStyle = "#fff7bc30"; c.fillRect(0, 0, 640, 360); for (let i = 0; i < 10; i++) zigzag(c, x, y, x + Math.cos(i * .628) * r, y + Math.sin(i * .628) * r * FLAT, "#fffebe", 1.8, 10); }
      dots = 20; spread = r; cy = y; tone = color; break;
    }
    case "death": dots = 17; spread = r * 2.8; glow(c, x, cy, r * 2, "#ff642d"); oval(c, x, cy, r * (1 - k), "#fff6a0", 0, 1); tone = GOLD; break;
    case "spawn": oval(c, x, y, r + k * 12, RED, 2); c.restore(); return;
    case "hit": label(c, n, x + (f.off ??= Math.random() * 22 - 11), y - 35 - 26 * k, HIT_COLOR[f.src] || "#fff", f.src === "burn" || f.src === "chain" ? 13 : n >= 60 ? 23 : n >= 30 ? 19 : 16); if (f.src !== "burn") { dots = 6; tone = HIT_COLOR[f.src] || MINT; } break;
    case "hurt": label(c, "−" + n, x, y - 40 - 26 * k, RED, 20); dots = 6; tone = RED; break;
    case "heal": label(c, "+" + n, x, y - 40 - 26 * k, "#7dffb0", 18); break;
    case "coin": label(c, "+" + n, x, y - 18 - 24 * k, "#ffd34c", 13); break;
    case "core": label(c, `+${n} NÚCLEOS`, x, y - 46 - 24 * k, "#c9bfff", 18); break;
    case "ready": label(c, "¡DEFINITIVA!", x, y - 48 - 20 * k, GOLD, 18); break;
    case "clear": case "door": c.restore(); return;
    default: glow(c, x, cy, 18, kind === "shoot" ? RED : MINT); dots = 6; tone = kind === "shoot" ? RED : MINT;
  }
  for (let i = 0; i < dots; i++) { const a = i * 2.4 + x, q = spread * (1 - (1 - k) ** 2) * (.6 + i % 4 * .17); c.fillStyle = i % 3 ? tone : "#fff"; c.fillRect(Math.round(x + Math.cos(a) * q), Math.round(cy + Math.sin(a) * q * FLAT), 2 + i % 3, 2); }
  c.restore();
}

/* ---------- Escena de Phaser ---------- */
class ArenaScene extends xe.Scene {
  effects = []; clock = 0;
  constructor(tick) { super("Arena"); this.tick = tick; }
  create() { this.canvas = this.textures.createCanvas("layer", 640, 360); this.add.image(0, 0, "layer").setOrigin(0); }
  update(_, ms) {
    const frame = this.tick(Math.min(.064, ms / 1e3)); if (!frame) return;
    const { game: g, events, dt } = frame, h = g.hero, c = this.canvas.context;
    if (g !== this.previous || g.room !== this.room) { this.effects = []; this.previous = g; this.room = g.room; this.cameras.main.resetFX(); }
    this.clock += dt; const time = this.clock;
    this.effects = this.effects.filter(f => (f.age += dt) < FX_LIFE[f.kind]);
    for (const e of events) {
      this.effects.push({ ...e, age: 0 });
      const shake = { hurt: .005, ult: .01, shock: .004, boom: .006, slam: .003, rage: .012, revive: .008, quake: .004, zap: .002 }[e.kind] || (e.kind === "swing" && e.n && g.freeze > 0 ? .0025 : 0);
      if (shake && !reducedMotion.matches) this.cameras.main.shake(110, shake);
    }
    c.clearRect(0, 0, 640, 360); c.imageSmoothingEnabled = false;
    // ambiente: brasas al atardecer, lluvia de neón de noche, ceniza en la cima
    for (let i = 0; i < 30; i++) {
      const q = time + i * 19;
      if (g.zone === 1) { c.fillStyle = i % 2 ? "#8fd8ff66" : "#d0a8ff55"; c.fillRect(Math.round((i * 47 + q * 30) % 660 - 10), Math.round((q * 190 + i * 61) % 380 - 10), 1, 7); }
      else { c.fillStyle = i % 2 ? "#ffbf59ad" : "#ffd79b88"; c.fillRect(Math.round((q * 8 + Math.cos(q) * 4) % 640), Math.round((g.zone === 2 ? 330 : 75) - q * 12 % (g.zone === 2 ? 330 : 76)), 1, 1); }
    }
    for (const d of g.doors) { d.age = (d.age || 0) + dt; drawDoor(c, d, time, St(h, d) < 60); }
    for (const z of g.zones) { c.globalAlpha = Math.min(1, z.t * 2); oval(c, z.x, z.y, z.r, "#ff5b5055"); oval(c, z.x, z.y, z.r * .7, "#ff9b3d66"); for (let i = 0; i < 7; i++) { const k = (time * 2 + i * .31 + z.x) % 1; c.fillStyle = k < .4 ? "#fff0a3" : k < .7 ? "#ffb03a" : "#ff5b50"; c.fillRect(Math.round(z.x + Math.sin(i * 2.7) * z.r * .8), Math.round(z.y + Math.cos(i * 1.9) * z.r * .4 - k * 14), 3, 4); } c.globalAlpha = 1; }
    for (const t of g.tells) drawTell(c, t);
    for (const a of [h, ...g.enemies]) oval(c, a.x, a.y, a.kind === "boss" ? 31 : a.kind === "bomb" ? 11 : 15, "#0a062679", 0, .36);
    oval(c, h.x, h.y, 14, MINT, 1, .4);
    const things = [...g.props.map(p => ({ y: p.y, draw: () => drawProp(c, p, time) })), ...[h, ...g.enemies].map(a => ({ y: a.y, draw: () => drawFoeOrHero(c, a, time, h.invuln) }))];
    if (g.pickup) things.push({ y: g.pickup.y, draw: () => drawPickup(c, g.pickup, time) });
    things.sort((a, b) => a.y - b.y).forEach(t => t.draw());
    for (const s of g.shots) drawShot(c, s, time);
    for (const f of this.effects) drawFx(c, f, time);
    if (g.fade > 0) {   // cortinilla diagonal con el color de la recompensa
      const color = (g.stage === "exit" ? g.nextDoor : g.door)?.color || MINT;
      for (let i = 0; i < 17; i++) { const w = 40 * Math.max(0, Math.min(1, g.fade * 1.7 - (g.stage === "exit" ? i : 16 - i) / 24)); if (w <= 0) continue; c.fillStyle = "#08071e"; c.fillRect(i * 40 - 1, 0, w + 2, 360); if (w < 40) { c.fillStyle = color; c.fillRect(i * 40 + w, 0, 2, 360); } }
    }
  }
}
function mountArena(tick) { return new xe.Game({ type: xe.CANVAS, width: 640, height: 360, transparent: true, parent: "field", pixelArt: true, banner: false, scene: new ArenaScene(tick), audio: { noAudio: true }, input: { keyboard: false, mouse: false, touch: false, gamepad: false } }); }
