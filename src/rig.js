/* =====================================================================
   QUIRK RUSH · ESQUELETO Y ANIMACIÓN DE PERSONAJES
   Cada personaje se compone en un lienzo propio de 128 × 128 (pies en
   64, 104). Después se vuelca a la arena con inclinación, estirado y
   sombra. El héroe tiene brazos y piernas articulados y bufanda física.
   ===================================================================== */
const BUF = 128, BX = 64, BY = 104;
const FOE_HEIGHT = { hero: 52, drone: 46, gunner: 48, bomb: 34, laser: 40, brute: 56, boss: 84 };

/* ---------- Piezas nuevas del héroe ---------- */
const GLOVE = ft(`
..######
.#mMMMm##
#cmMMmmcm#
#tcmmmckc#
#kccmcckc#
#nttcccck#
.#dttttc#
..######
`), GLOVE_BIG = ft(`
....########
..##mMMMMMm##
.#cmMMWWMmmcm#
#kccmMMMmmckcc#
#bktcmmmmcckcc#
#nbttcccccckkc#
#nkttccccckccc#
#kndttcccccctc#
.#kddttttttttd#
..##dddddddd##
....########
`), GLOVE_UP = ft(`
..######
.#mMMMm#
#cMMMmmc#
#ckmkmkc#
#tckckct#
#ttccctt#
.#dtttd#
.#kbbbk#
..#####
`), BOOT = ft(`
.#####
#nbsb##
#tccmmc#
#dtttcc#
########
`), BOOT_UP = ft(`
.####
#bsn#
#cmt##
#tcmtc#
.#dttt#
..####
`);

/** Hueso de píxeles: sellos cuadrados a lo largo de una línea. */
function stampLine(c, x1, y1, x2, y2, w, color) {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x2 - x1), Math.abs(y2 - y1)))); c.fillStyle = color;
  for (let i = 0; i <= n; i++) c.fillRect(Math.round(x1 + (x2 - x1) * i / n - w / 2), Math.round(y1 + (y2 - y1) * i / n - w / 2), w, w);
}
function limb(c, a, b, d, w, main, light) {
  stampLine(c, a[0], a[1], b[0], b[1], w + 2, "#0d0c22"); stampLine(c, b[0], b[1], d[0], d[1], w + 2, "#0d0c22");
  stampLine(c, a[0], a[1], b[0], b[1], w, main); stampLine(c, b[0], b[1], d[0], d[1], w, main);
  stampLine(c, a[0] - 1, a[1] - 1, b[0] - 1, b[1] - 1, 1, light);
}
/** Codo o rodilla: dobla hacia `bend` (1 adelante, -1 atrás). */
function joint(a, d, len, bend) {
  const dx = d[0] - a[0], dy = d[1] - a[1], dist = Math.hypot(dx, dy) || 1, h = Math.sqrt(Math.max(0, len * len - dist * dist / 4));
  return [(a[0] + d[0]) / 2 + dy / dist * h * bend, (a[1] + d[1]) / 2 - dx / dist * h * bend];
}
const mix = (a, b, t) => a + (b - a) * t, mix2 = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t)];
const easeOut = t => 1 - (1 - t) ** 3, easeIn = t => t * t * t, clamp01 = t => Math.max(0, Math.min(1, t));
/** Interpola una lista de [momento, posición]. */
function track(keys, t) { for (let i = 1; i < keys.length; i++) if (t <= keys[i][0]) return mix2(keys[i - 1][1], keys[i][1], easeOut(clamp01((t - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0])))); return keys[keys.length - 1][1]; }

/** Devuelve la pose del héroe mirando a la derecha, con los pies en (0, 0). */
function heroPose(h, v, time, phase) {
  const breath = Math.sin(time * 3.2), p = { lean: 0, sx: 1, sy: 1, lift: 0, body: [0, Math.round(breath * .6)], head: [0, 0], near: [-9, -13 + breath], far: [11, -14 + breath * .8], nearFoot: [-4, 0], farFoot: [5, 0], nearSprite: GLOVE, farSprite: GLOVE, elbow: 1, nearFront: true, blink: time % 4.2 < .1 };
  const a = h.anim, t = a ? clamp01(a.t / a.dur) : 0, up = a ? Math.sin(a.dir) : 0, ahead = a ? Math.max(.35, Math.abs(Math.cos(a.dir))) : 1;
  if (h.moving && h.dashing <= 0) {   // carrera: el pie sigue una elipse y el cuerpo rebota en cada apoyo
    const q = v.stride * Math.PI * 2, foot = s => { const k = q + s; return [Math.cos(k) * 9 + 1, Math.min(0, -Math.sin(k) * 7)]; };
    p.nearFoot = foot(0); p.farFoot = foot(Math.PI); const bounce = Math.abs(Math.cos(q)) * 2.4;
    p.body = [2, -Math.round(bounce)]; p.head = [1, Math.round(Math.sin(q * 2 + .6) * .8)]; p.lean = .13;
    p.near = [-3 - Math.cos(q) * 9, -14 - Math.max(0, -Math.cos(q)) * 4 - bounce]; p.far = [6 + Math.cos(q) * 8, -14 - Math.max(0, Math.cos(q)) * 4 - bounce];
  }
  const punch = (reach, y = -18) => [reach * ahead, y + up * reach * .62];
  switch (h.dashing > 0 ? "dash" : a?.id) {
    case "dash": p.lean = .42; p.sx = 1.16; p.sy = .88; p.body = [3, 2]; p.head = [3, 1]; p.near = [-13, -13]; p.far = [-4, -11]; p.nearFoot = [-15, -4]; p.farFoot = [-9, -1]; p.elbow = -1; break;
    case "jab": p.far = track([[0, [2, -17]], [.16, punch(27)], [.45, punch(26)], [1, p.far]], t); p.near = [-5, -18]; p.body = [Math.round(3 * (1 - t)), 1]; p.lean = .16 * (1 - t); p.nearFoot = [-9, 0]; p.farFoot = [8, 0]; p.head = [2, 0]; break;
    case "cross": p.near = track([[0, [-13, -17]], [.18, punch(29)], [.48, punch(28)], [1, p.near]], t); p.far = [6, -21]; p.body = [Math.round(5 * (1 - t)), 1]; p.lean = .24 * (1 - t); p.nearFoot = [-11, 0]; p.farFoot = [9, 0]; p.head = [3, 1]; break;
    case "heavy": {   // se agacha y sube con un gancho gigante
      const wind = clamp01(1 - t / .14), rise = Math.sin(clamp01((t - .1) / .6) * Math.PI);
      p.near = track([[0, [-15, -6]], [.12, [4, -5]], [.32, [26 * ahead, -20 + up * 14]], [.62, [19 * ahead, -36 + up * 6]], [1, [-9, -14]]], t); p.nearSprite = t < .8 ? GLOVE_BIG : GLOVE; p.far = [-7, -15];
      p.lift = rise * 7; p.sy = 1 - wind * .2 + rise * .12; p.sx = 1 + wind * .14 - rise * .06; p.lean = .2 * (1 - t) + .06; p.nearFoot = [-10, wind ? 0 : -3 * rise]; p.farFoot = [7, 0]; p.head = [2, -1]; break;
    }
    case "lunge": p.near = track([[0, [2, -17]], [.1, punch(28)], [.6, punch(26)], [1, p.near]], t); p.nearSprite = t < .7 ? GLOVE_BIG : GLOVE; p.far = [-10, -16]; p.lean = .4 * (1 - t); p.sx = 1 + .2 * (1 - t) ** 2; p.sy = 1 - .1 * (1 - t) ** 2; p.nearFoot = [-15, -2]; p.farFoot = [11, 0]; p.head = [4, 1]; break;
    case "shootA": case "shootB": { const kick = (1 - t) ** 2 * 5, glove = [punch(23)[0] - kick, punch(23)[1]]; if (a.id === "shootA") { p.far = glove; p.near = [-4, -16]; } else { p.near = glove; p.far = [8, -20]; } p.lean += .05 - .1 * (1 - t); if (!h.moving) { p.nearFoot = [-8, 0]; p.farFoot = [7, 0]; } break; }
    case "cast": { const k = track([[0, [-10, -12]], [.25, punch(26, -19)], [.7, punch(24, -19)], [1, [8, -14]]], t); p.near = k; p.far = [k[0] + 1, k[1] - 5]; p.lean = t < .25 ? -.12 : .2 * (1 - t); p.nearFoot = [-11, 0]; p.farFoot = [9, 0]; p.nearSprite = GLOVE_BIG; break; }
    case "slam": { const drop = clamp01(t / .3); p.near = [mix(-4, 9, drop), mix(-36, -5, easeIn(drop))]; p.far = [mix(9, 14, drop), mix(-34, -6, easeIn(drop))]; p.nearSprite = GLOVE_BIG; p.lift = drop < 1 ? Math.sin(drop * Math.PI) * 9 : 0; p.sy = drop < 1 ? 1.08 : .84 + t * .16; p.sx = drop < 1 ? .95 : 1.12 - t * .12; p.body = [2, drop < 1 ? 0 : 3]; p.head = [2, drop < 1 ? 0 : 2]; p.nearFoot = [-9, 0]; p.farFoot = [9, 0]; break; }
    case "ult": { const rise = Math.sin(clamp01(t / .9) * Math.PI); p.lift = rise * 20; p.near = [-13, -30 - rise * 5]; p.far = [15, -31 - rise * 5]; p.nearSprite = p.farSprite = GLOVE_UP; p.body = [0, -1]; p.head = [-1, -1]; p.nearFoot = [-5, -1]; p.farFoot = [4, -4]; p.sy = 1.06; break; }
  }
  if (h.hurtTime > 0 || v.reel > 0) { const k = Math.max(h.hurtTime / .09, v.reel); p.lean = -.28 * k; p.head = [-3, 0]; p.near = [-13, -20]; p.far = [9, -23]; p.body = [-2, 1]; }
  if (phase === "won" || phase === "victory") { const k = Math.min(1, v.pose / .3); p.far = [mix(11, 9, k), mix(-14, -39 + breath, k)]; p.farSprite = GLOVE_UP; p.near = [-8, -13]; p.lean = 0; }
  return p;
}
function drawHeroRig(c, put, p) {
  const [bx, by] = p.body, hipY = -10 + Math.max(0, by), shoulderN = [-5 + bx, -19 + by], shoulderF = [6 + bx, -19 + by];
  const leg = (hip, foot, main, light) => { const ankle = [foot[0], foot[1] - 4], knee = joint(hip, ankle, 5.2, -1); limb(c, hip, knee, ankle, 4, main, light); put(foot[1] < -4 ? BOOT_UP : BOOT, Math.round(foot[0]) - 3, Math.round(foot[1]) - 5); };
  const arm = (shoulder, hand, sprite, main, light) => {
    const dx = hand[0] - shoulder[0], dy = hand[1] - shoulder[1], dist = Math.hypot(dx, dy); limb(c, shoulder, joint(shoulder, hand, Math.max(6, dist / 2 + .4), p.elbow), hand, 3, main, light);
    put(sprite, Math.round(hand[0] - sprite.w / 2), Math.round(hand[1] - sprite.h / 2));
  };
  leg([3 + bx, hipY], p.farFoot, "#191934", "#222544");
  arm(shoulderF, p.far, p.farSprite, "#191934", "#333965");
  leg([-3 + bx, hipY], p.nearFoot, "#222544", "#333965");
  put(Ti, -6 + bx, -22 + by); put(gi, -14 + bx + p.head[0], -39 + by + p.head[1]); if (p.blink) put(Ci, 3 + bx + p.head[0], -29 + by + p.head[1]); put(xi, -8 + bx, -25 + by);
  arm(shoulderN, p.near, p.nearSprite, "#222544", "#576099");
}

/* ---------- Estado visual por personaje ---------- */
const visuals = new WeakMap;
function visualOf(a) {
  let v = visuals.get(a);
  if (!v) { const canvas = document.createElement("canvas"); canvas.width = canvas.height = BUF; visuals.set(a, v = { canvas, c: canvas.getContext("2d"), age: 0, squash: 0, squashV: 0, lean: 0, px: a.x, py: a.y, vx: 0, vy: 0, stride: 0, step: 0, reel: 0, pose: 0, flash: 0, z: 0, landed: false, ghost: 0 }); }
  return v;
}
/** Muelle: un golpe aplasta al personaje y este vuelve a su forma. */
const squash = (a, force) => { visualOf(a).squashV += force; };
function updateVisual(a, dt, frozen) {
  const v = visualOf(a); if (dt <= 0) return v;
  v.age += dt; v.flash = Math.max(0, v.flash - dt * 9); v.reel = Math.max(0, v.reel - dt * 4);
  const vx = (a.x - v.px) / dt, vy = (a.y - v.py) / dt; v.px = a.x; v.py = a.y; const k = Math.min(1, dt * 14); v.vx += (vx - v.vx) * k; v.vy += (vy - v.vy) * k;
  const sub = Math.min(dt, .033); v.squashV += (-v.squash * 520 - v.squashV * 17) * sub; v.squash = Math.max(-.4, Math.min(.42, v.squash + v.squashV * sub));
  if (frozen) return v;
  const speed = Math.hypot(vx, vy / Rt); if (speed < 900) v.stride += speed * dt / (a.kind === "hero" ? 52 : a.kind === "brute" ? 44 : 60) * (a.kind === "hero" && Math.sign(vx) === -a.facing && Math.abs(vx) > 30 ? -1 : 1);
  return v;
}
/** Dibuja al personaje en su lienzo, ya mirando hacia su lado. */
function compose(a, v, time, phase) {
  Re ??= buildSheet(); const c = v.c, hero = a.kind === "hero", frozen = a.frozen > 0, variant = frozen ? 3 : a.elite || a.kind === "boss" && a.raged && time % .5 < .06 ? 2 : 0;
  c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, BUF, BUF); c.imageSmoothingEnabled = false; c.setTransform(a.facing < 0 ? -1 : 1, 0, 0, 1, BX, BY);
  const put = ({ w, h, top }, x, y, flip) => c.drawImage(Re, (variant * 2 + (flip ? 1 : 0)) * w, top, w, h, x - (flip ? w : 0), y, w, h);
  let p = null;
  if (hero) { p = heroPose(a, v, time, phase); drawHeroRig(c, put, p); } else zi[a.kind](put, frozen ? 0 : time, a.moving && !frozen, a.attack);
  c.setTransform(1, 0, 0, 1, 0, 0);
  const wash = (color, alpha) => { c.globalCompositeOperation = "source-atop"; c.globalAlpha = alpha; c.fillStyle = color; c.fillRect(0, 0, BUF, BUF); c.globalAlpha = 1; c.globalCompositeOperation = "source-over"; };
  if (!frozen && a.chill > 0) wash("#4aa8ee", .38); if (a.burnT > 0) wash("#ff7f3f", .2 + Math.sin(time * 26) * .1);
  if (a.kind === "boss" && a.raged) wash("#ff2d4a", .13 + Math.sin(time * 9) * .08);
  if (v.flash > 0) wash("#fffdf3", Math.min(1, v.flash)); return p;
}
/** Vuelca el lienzo con inclinación y estirado, fila a fila para que siga siendo pixel art. */
function blit(c, v, kind, x, y, { sx = 1, sy = 1, lean = 0, alpha = 1, image = v.canvas, mirror = false } = {}) {
  x = Math.round(x); y = Math.round(y); const old = c.globalAlpha; c.globalAlpha = old * alpha; c.imageSmoothingEnabled = false;
  if (Math.abs(sx - 1) < .015 && Math.abs(sy - 1) < .015 && Math.abs(lean) < .012 && !mirror) c.drawImage(image, x - BX, y - BY);
  else {
    const top = Math.max(0, BY - FOE_HEIGHT[kind]), w = Math.round(BUF * sx), bottom = BY + 10;
    for (let r = top; r < bottom; r += 2) { const a = Math.round((r - BY) * sy), b = Math.round((r + 2 - BY) * sy); if (b > a) c.drawImage(image, 0, r, BUF, 2, x - Math.round(w / 2) + Math.round((BY - r) * lean), mirror ? y - b : y + a, w, b - a); }
  }
  c.globalAlpha = old;
}
const tintPool = [];
/** Copia en un solo color: sirve para contornos, estelas y sombras de luz. */
function silhouette(v, color, reuse) {
  const s = reuse || tintPool.pop() || Object.assign(document.createElement("canvas"), { width: BUF, height: BUF }), c = s.getContext("2d");
  c.globalCompositeOperation = "copy"; c.drawImage(v.canvas, 0, 0); c.globalCompositeOperation = "source-in"; c.fillStyle = color; c.fillRect(0, 0, BUF, BUF); c.globalCompositeOperation = "source-over"; return s;
}

/* ---------- Bufanda con física de cuerda ---------- */
class Scarf {
  tails = [{ n: 10, gap: 3.7, w: 6, lag: 0 }, { n: 8, gap: 3.4, w: 5, lag: 1.7 }].map(t => ({ ...t, p: [] }));
  update(x, y, facing, vx, dt, time) {
    for (const t of this.tails) {
      const ax = x - facing * (3 + t.lag), ay = y + t.lag * 1.2;
      if (!t.p.length || Math.hypot(t.p[0].x - ax, t.p[0].y - ay) > 70) t.p = Array.from({ length: t.n }, (_, i) => ({ x: ax - facing * i * t.gap, y: ay + i * .6, ox: ax - facing * i * t.gap, oy: ay + i * .6 }));
      const steps = Math.max(1, Math.round(dt * 120));
      for (let s = 0; s < steps; s++) {
        const k = 1 / 120, still = Math.max(0, 1 - Math.abs(vx) / 90);
        t.p.forEach((q, i) => { if (!i) { q.x += (ax - q.x) * Math.min(1, 1 / (steps - s)); q.y += (ay - q.y) * Math.min(1, 1 / (steps - s)); q.ox = q.x; q.oy = q.y; return; }
          const nx = q.x + (q.x - q.ox) * .95, ny = q.y + (q.y - q.oy) * .95; q.ox = q.x; q.oy = q.y;
          q.x = nx + (-facing * (150 * still + 40) + Math.sin(time * 3.1 + i * .7 + t.lag) * 110) * k * k * 4; q.y = ny + (120 + t.lag * 60 + Math.sin(time * 5.2 - i * .85 + t.lag * 2) * 470 * (i / t.n)) * k * k * 4; });
        for (let r = 0; r < 3; r++) for (let i = 1; i < t.n; i++) { const a = t.p[i - 1], b = t.p[i], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || .01, e = (d - t.gap) / d; if (i === 1) { b.x -= dx * e; b.y -= dy * e; } else { a.x += dx * e / 2; a.y += dy * e / 2; b.x -= dx * e / 2; b.y -= dy * e / 2; } }
      }
    }
  }
  draw(c, lift = 0) {
    for (const t of [...this.tails].reverse()) for (const pass of [0, 1, 2]) for (let i = 1; i < t.p.length; i++) {
      const a = t.p[i - 1], b = t.p[i], w0 = t.w * (1 - (i - 1) / t.n * .55), slope = b.y - a.y, w = Math.max(2, Math.round(w0));
      if (!pass) stampLine(c, a.x, a.y - lift, b.x, b.y - lift, w + 2, "#0d0c22");
      else if (pass === 1) stampLine(c, a.x, a.y - lift, b.x, b.y - lift, w, slope > .9 ? "#00758e" : "#00bdbb");
      else stampLine(c, a.x, a.y - lift - w / 2 + 1, b.x, b.y - lift - w / 2 + 1, slope < -.4 ? 2 : 1, slope < 0 ? "#cefff3" : "#23f7d4");
    }
  }
}
