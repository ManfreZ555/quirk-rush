/* =====================================================================
   QUIRK RUSH · ESQUELETO Y ANIMACIÓN DE PERSONAJES
   Cada personaje se compone en un lienzo propio de 128 × 128 (pies en
   64, 104). Después se vuelca a la arena con inclinación, estirado y
   sombra. El héroe tiene brazos y piernas articulados y bufanda física.
   ===================================================================== */
const BUF = 128, BX = 64, BY = 104;
const FOE_HEIGHT = { hero: 52, drone: 46, gunner: 48, bomb: 34, laser: 40, brute: 56, boss: 84, rival: 54, sombra: 52, escudo: 52, civil: 30, ally: 58 };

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
  switch (h.dashing > 0 && a?.id !== "lunge" ? "dash" : a?.id) {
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
    case "wind": p.near = [-14, -20 - Math.sin(a.t * 40) * .8]; p.nearSprite = GLOVE_BIG; p.far = [9, -19]; p.lean = -.16; p.body = [-3, 2]; p.head = [-1, 0]; p.sy = .93; p.sx = 1.05; p.nearFoot = [-12, 0]; p.farFoot = [8, 0]; break;
    case "power": { const k = easeOut(clamp01(t * 2.2)); p.near = [mix(-4, -15, k), mix(-8, -13, k)]; p.far = [mix(4, 17, k), mix(-8, -14, k)]; p.sy = k < .5 ? .84 : 1.05; p.sx = k < .5 ? 1.12 : 1; p.head = [0, -1]; p.nearFoot = [-10, 0]; p.farFoot = [10, 0]; break; }
    case "ult": { const rise = Math.sin(clamp01(t / .9) * Math.PI); p.lift = rise * 20; p.near = [-13, -30 - rise * 5]; p.far = [15, -31 - rise * 5]; p.nearSprite = p.farSprite = GLOVE_UP; p.body = [0, -1]; p.head = [-1, -1]; p.nearFoot = [-5, -1]; p.farFoot = [4, -4]; p.sy = 1.06; break; }
  }
  if (!a && !h.moving && h.dashing <= 0) {
    if (v.skid > 0) { p.lean = -.2 * v.skid; p.nearFoot = [-11, 0]; p.farFoot = [12, 0]; p.body = [0, Math.round(3 * v.skid)]; p.near = [-13, -17]; p.far = [9, -20]; }
    else if (v.still > 3.4) { const q = (v.still - 3.4) % 4.2; if (q < .9) { const k = Math.sin(Math.min(1, q / .3) * Math.PI / 2) * (q > .7 ? 1 - (q - .7) / .2 : 1), hit = q > .28 && q < .36 ? 2 : 0; p.near = [mix(-9, 6 + hit, k), mix(-13, -18, k)]; p.far = [mix(11, 13, k), mix(-14, -18, k)]; p.head = [1, 0]; } }   // choca los puños si se aburre
  }
  if (h.over) { p.lean += .06; p.elbow = h.moving ? p.elbow : 1; }
  if (h.strain > 0 && !a) { p.body = [p.body[0] + 1, p.body[1] + 3 + Math.round(Math.sin(time * 9))]; p.head = [2, 2]; p.lean += .14; }
  if (h.mode === "kneel") { p.nearFoot = [-9, 0]; p.farFoot = [7, 0]; p.body = [0, 8 + Math.round(Math.sin(time * 6) * .7)]; p.head = [2, 2]; p.near = [-8, -3]; p.far = [8, -9]; p.lean = .1; }
  if (h.hurtTime > 0 || v.reel > 0) { const k = Math.max(h.hurtTime / .09, v.reel); p.lean = -.28 * k; p.head = [-3, 0]; p.near = [-13, -20]; p.far = [9, -23]; p.body = [-2, 1]; }
  if (phase === "won" || phase === "victory") { const k = Math.min(1, v.pose / .3); p.far = [mix(11, 9, k), mix(-14, -39 + breath, k)]; p.farSprite = GLOVE_UP; p.near = [-8, -13]; p.lean = 0; }
  return p;
}
function drawHeroRig(c, put, p, skin, tone, a) {
  const shield = skin === "escudo" ? shieldOf(a) : null, gear = GEAR[skin]; if (shield?.behind) shield.draw(c); gear?.back?.(c, p, a, a.t || 0);
  const [bx, by] = p.body, hipY = -10 + Math.max(0, by), shoulderN = [-5 + bx, -19 + by], shoulderF = [6 + bx, -19 + by];
  const leg = (hip, foot, main, light) => { const ankle = [foot[0], foot[1] - 4], knee = joint(hip, ankle, 5.2, -1); limb(c, hip, knee, ankle, 4, main, light); put(foot[1] < -4 ? BOOT_UP : BOOT, Math.round(foot[0]) - 3, Math.round(foot[1]) - 5); };
  const arm = (shoulder, hand, sprite, main, light) => {
    const dx = hand[0] - shoulder[0], dy = hand[1] - shoulder[1], dist = Math.hypot(dx, dy); limb(c, shoulder, joint(shoulder, hand, Math.max(6, dist / 2 + .4), p.elbow), hand, 3, main, light);
    put(sprite, Math.round(hand[0] - sprite.w / 2), Math.round(hand[1] - sprite.h / 2));
  };
  leg([3 + bx, hipY], p.farFoot, tone[0], tone[1]);
  arm(shoulderF, p.far, p.farSprite, tone[0], tone[2]);
  leg([-3 + bx, hipY], p.nearFoot, tone[1], tone[2]);
  put(Ti, -6 + bx, -22 + by); const head = SKINS[skin].head, hx = -14 + bx + p.head[0], hy = -21 - head.h + by + p.head[1]; put(head, hx, hy); if (skin === "prisma") put(KNOT, hx - 2, hy + 5); if (p.blink && skin === "rush") put(Ci, 3 + bx + p.head[0], -29 + by + p.head[1]); if (skin === "rush" || skin === "sombra") put(xi, -8 + bx, -25 + by);
  arm(shoulderN, p.near, p.nearSprite, tone[1], tone[3]);
  if (shield && !shield.behind) shield.draw(c); gear?.front?.(c, p, a, a.t || 0);
}
/** Accesorios de los compañeros: dan a cada uno su silueta. Coordenadas con los pies en (0, 0), mirando a la derecha. */
const INK = "#0d0c22", wedge = (c, pts, color) => { c.fillStyle = color; let lo = 1e9, hi = -1e9; for (const p of pts) { lo = Math.min(lo, p[1]); hi = Math.max(hi, p[1]); } for (let y = Math.round(lo); y <= hi; y++) { let a = 1e9, b = -1e9; pts.forEach((p, i) => { const q = pts[(i + 1) % pts.length]; if ((p[1] <= y) !== (q[1] <= y)) { const x = p[0] + (y - p[1]) / (q[1] - p[1]) * (q[0] - p[0]); a = Math.min(a, x); b = Math.max(b, x); } }); if (b >= a) c.fillRect(Math.round(a), y, Math.round(b) - Math.round(a) + 1, 1); } };
const GEAR = {
  // Cometa: una vela de rombo a la espalda que se hincha con cada ráfaga
  cometa: { back(c, p, a, t) {
    const gust = a.anim ? Math.sin(Math.min(1, a.anim.t / a.anim.dur) * Math.PI) : 0, f = Math.sin(t * 7) * 1.6, x = -9 + p.body[0], y = -40 + p.body[1] - gust * 4, w = 25 + f + gust * 5, top = [x + 5, y - 25 - gust * 3], left = [x - w, y - 5 + f], right = [x + w - 4, y - 7 - f], low = [x - 4, y + 24];
    wedge(c, [[top[0], top[1] - 3], [right[0] + 4, right[1]], [low[0], low[1] + 3], [left[0] - 4, left[1]]], INK); const m = [x, y - 6];
    wedge(c, [top, m, left], "#ffc7a3"); wedge(c, [top, right, m], "#ff8f6b"); wedge(c, [left, m, low], "#f0552f"); wedge(c, [m, right, low], "#c23a26"); stampLine(c, ...top, ...low, 1, "#5e3526"); stampLine(c, ...left, ...right, 1, "#5e3526");
    let px = low[0], py = low[1] + 2; for (let i = 0; i < 4; i++) { const nx = px - 7 - gust * 2, ny = py + 3 + Math.sin(t * 6 - i) * 3; stampLine(c, px, py, nx, ny, 1, INK); c.fillStyle = INK; c.fillRect(Math.round(nx) - 3, Math.round(ny) - 2, 7, 5); c.fillStyle = i % 2 ? "#6fb4e6" : "#fff0d6"; c.fillRect(Math.round(nx) - 2, Math.round(ny) - 1, 2, 3); c.fillRect(Math.round(nx) + 1, Math.round(ny) - 1, 2, 3); px = nx; py = ny; }
  } },
  // Farol: un bastón de farola más alto que él, con la luz colgando
  farol: { back(c, p, a, t) {
    const lift = a.anim?.id === "slam" ? Math.sin(Math.min(1, a.anim.t / a.anim.dur * 2) * Math.PI) * 9 : 0, x = Math.round(p.far[0] + 2), foot = 1 - lift, top = -63 - lift, sway = Math.sin(t * 3.1) * 2.4, lx = Math.round(x + 12 + sway), ly = Math.round(top + 9);
    stampLine(c, x, foot, x, top, 5, INK); stampLine(c, x, top, x + 12, top - 1, 5, INK); stampLine(c, x, foot, x, top, 3, "#96631c"); stampLine(c, x - 1, foot, x - 1, top, 1, "#e8b04a"); stampLine(c, x, top, x + 12, top - 1, 3, "#c9862a"); stampLine(c, x + 12, top, lx, ly, 1, INK);
    c.globalAlpha = .28; c.fillStyle = "#ffdd59"; c.fillRect(lx - 11, ly - 1, 23, 20); c.fillRect(lx - 8, ly - 4, 17, 26); c.globalAlpha = 1;
    const r = (k, X, Y, w, h) => { c.fillStyle = k; c.fillRect(X, Y, w, h); }; r(INK, lx - 7, ly, 15, 18); r("#c9862a", lx - 6, ly + 1, 13, 3); r("#fff0a3", lx - 5, ly + 1, 6, 1); r("#ffc23d", lx - 5, ly + 5, 11, 8); r("#fff7a9", lx - 3, ly + 6, 7, 6); r("#ffffff", lx - 1, ly + 7 + Math.round(Math.sin(t * 11)), 3, 4); r(INK, lx - 2, ly + 5, 1, 8); r(INK, lx + 3, ly + 5, 1, 8); r("#96631c", lx - 6, ly + 14, 13, 3);
  } },
  // Tinta: un pincel de su tamaño que gotea
  tinta: { back(c, p, a, t) { if (!a.anim) this.brush(c, p, a, t); }, front(c, p, a, t) { if (a.anim) this.brush(c, p, a, t); }, brush(c, p, a, t) {
    const q = a.anim ? Math.min(1, a.anim.t / a.anim.dur) : 0, ang = a.anim ? mix(-2.5, .75, easeOut(clamp01(q * 1.9))) : -2.12 + Math.sin(t * 2.4) * .05, [hx, hy] = a.anim ? p.near : [-6 + p.body[0], -16 + p.body[1]], X = d => hx + Math.cos(ang) * d, Y = d => hy + Math.sin(ang) * d, nx = -Math.sin(ang), ny = Math.cos(ang);
    stampLine(c, X(-13), Y(-13), X(27), Y(27), 5, INK); stampLine(c, X(-12), Y(-12), X(26), Y(26), 3, "#8a5236"); stampLine(c, X(-12) - 1, Y(-12), X(24) - 1, Y(24), 1, "#d0875a"); stampLine(c, X(22), Y(22), X(27), Y(27), 5, "#f0552f");
    const tuft = (w, end, k) => wedge(c, [[X(27) + nx * w, Y(27) + ny * w], [X(35) + nx * w * 1.25, Y(35) + ny * w * 1.25], [X(end), Y(end)], [X(35) - nx * w * 1.25, Y(35) - ny * w * 1.25], [X(27) - nx * w, Y(27) - ny * w]], k); tuft(6.4, 50, INK); tuft(4.6, 46, "#f6ead0"); wedge(c, [[X(36) + nx * 4.6, Y(36) + ny * 4.6], [X(47), Y(47)], [X(36) - nx * 4.6, Y(36) - ny * 4.6]], "#312e4a");
    const drip = t * 1.4 % 1; if (!a.anim) { c.fillStyle = INK; c.fillRect(Math.round(X(46)), Math.round(Y(46) + drip * 22), 2, 3); }
  } },
  // Tictac: un engranaje enorme a la espalda con su propia esfera
  tictac: { back(c, p, a, t) {
    const x = -8 + p.body[0], y = -31 + p.body[1], spin = t * (a.anim ? 7 : 1.1), R = 21, disc = (r, k) => { c.fillStyle = k; for (let j = -r; j <= r; j++) { const w = Math.round(Math.sqrt(r * r - j * j)); c.fillRect(Math.round(x) - w, Math.round(y) + j, w * 2 + 1, 1); } };
    for (const [g, k] of [[7, INK], [5, "#c9862a"]]) for (let i = 0; i < 10; i++) { const q = spin + i * .6283; stampLine(c, x + Math.cos(q) * (R - 4), y + Math.sin(q) * (R - 4), x + Math.cos(q) * (R + 3 + (g === 7 ? 1 : 0)), y + Math.sin(q) * (R + 3 + (g === 7 ? 1 : 0)), g, k); }
    disc(R, INK); disc(R - 1, "#c9862a"); disc(R - 3, "#e8b04a"); disc(R - 6, INK); disc(R - 7, "#fff6e2"); for (let i = 0; i < 12; i++) { const q = i * .5236; c.fillStyle = "#6f1d3c"; c.fillRect(Math.round(x + Math.cos(q) * 11.5), Math.round(y + Math.sin(q) * 11.5), i % 3 ? 1 : 2, i % 3 ? 1 : 2); }
    stampLine(c, x, y, x + Math.cos(spin) * 10, y + Math.sin(spin) * 10, 2, "#8a2747"); stampLine(c, x, y, x + Math.cos(spin / 12) * 7, y + Math.sin(spin / 12) * 7, 2, INK);
  } }
};
/** Escudo antidisturbios: gira con la mirada y se agrieta al perder guardia */
function shieldOf(a) {
  const lx = Math.cos(a.look) * a.facing, ly = Math.sin(a.look), low = a.open > 0, w = Math.round(6 + Math.abs(ly) * 10), h = 27, x = Math.round(lx * 13 - w / 2 + (low ? -4 : 2)), y = Math.round(-31 + ly * 5 + (low ? 15 : 0)), hurt = 1 - a.guard / 70;
  return { behind: ly < -.45, draw(c) {
    box(c, "#0d0c22", x - 1, y, w + 2, h); box(c, "#0d0c22", x, y - 1, w, h + 2); box(c, low ? "#5b2a3a" : "#2b6cb3", x, y, w, h); box(c, low ? "#8a4a5a" : "#64b6f0", x + 1, y + 1, w - 2, h - 2); box(c, low ? "#b06a7a" : "#94d8ff", x + 1, y + 1, Math.max(2, Math.round(w * .35)), h - 3); box(c, "#fffdf1", x + 2, y + 3, 1, 8);
    box(c, "#d98a2c", x, y + 16, w, 4); box(c, "#0d0c22", x + Math.round(w / 2) - 1, y + 16, 2, 4); if (hurt > .3) stampLine(c, x + 2, y + 4, x + w - 2, y + 12, 1, "#0d0c22"); if (hurt > .6) stampLine(c, x + w - 2, y + 7, x + 2, y + 22, 1, "#0d0c22");
  } };
}

/* ---------- Estado visual por personaje ---------- */
const visuals = new WeakMap;
function visualOf(a) {
  let v = visuals.get(a);
  if (!v) { const canvas = document.createElement("canvas"); canvas.width = canvas.height = BUF; visuals.set(a, v = { canvas, c: canvas.getContext("2d", { willReadFrequently: false }), image: canvas, skid: 0, still: 0, age: 0, squash: 0, squashV: 0, lean: 0, px: a.x, py: a.y, vx: 0, vy: 0, stride: 0, step: 0, reel: 0, pose: 0, flash: 0, z: 0, landed: false, ghost: 0 }); }
  return v;
}
/** Muelle: un golpe aplasta al personaje y este vuelve a su forma. */
const squash = (a, force) => { visualOf(a).squashV += force; };
function updateVisual(a, dt, frozen) {
  const v = visualOf(a); if (dt <= 0) return v;
  if (a.jumped) { a.jumped = false; v.px = a.x; v.py = a.y; v.vx = v.vy = 0; }
  v.age += dt; v.skid = a.dashing > 0 ? 1 : Math.max(0, v.skid - dt * 5); v.still = a.moving || a.anim || a.dashing > 0 || a.stun > 0 ? 0 : v.still + dt; v.flash = Math.max(0, v.flash - dt * 9); v.reel = Math.max(0, v.reel - dt * 4);
  const vx = (a.x - v.px) / dt, vy = (a.y - v.py) / dt; v.px = a.x; v.py = a.y; const k = Math.min(1, dt * 14); v.vx += (vx - v.vx) * k; v.vy += (vy - v.vy) * k;
  const sub = Math.min(dt, .033); v.squashV += (-v.squash * 520 - v.squashV * 17) * sub; v.squash = Math.max(-.4, Math.min(.42, v.squash + v.squashV * sub));
  if (frozen) return v;
  const speed = Math.hypot(vx, vy / Rt); if (speed < 900) v.stride += speed * dt / (RIGGED[a.kind] ? 52 : a.kind === "brute" ? 44 : 60) * (RIGGED[a.kind] && Math.sign(vx) === -a.facing && Math.abs(vx) > 30 ? -1 : 1);
  return v;
}
const limbTone = (suit, variant) => { if (variant === 3) return ["#1f4f8f", "#2b6cb3", "#3d8fd6", "#64b6f0"]; if (variant === 2) return ["#2b1420", "#4d2230", "#8a4a2c", "#c9812f"]; const s = SUITS[suit].suit || {}; return [s.k || "#191934", s.n || "#222544", s.b || "#333965", s.s || "#576099"]; };
/** Contorno de un píxel, horneado una sola vez por fotograma en vez de dibujar cuatro copias en la arena */
function bakeEdge(v, color) {
  v.out ??= Object.assign(document.createElement("canvas"), { width: BUF, height: BUF }); v.oc ??= v.out.getContext("2d"); const c = v.oc, s = edgeSheet ??= Object.assign(document.createElement("canvas"), { width: BUF, height: BUF });
  silhouette(v, color, s); c.globalCompositeOperation = "copy"; c.drawImage(s, 1, 0); c.globalCompositeOperation = "source-over"; c.drawImage(s, -1, 0); c.drawImage(s, 0, 1); c.drawImage(s, 0, -1); c.drawImage(v.canvas, 0, 0); return v.out;
}
let edgeSheet = null;
/** Dibuja al personaje en su lienzo, ya mirando hacia su lado. */
function compose(a, v, time, phase) {
  const c = v.c, hero = RIGGED[a.kind], suit = hero ? suitOf(a) : "cenit", sheet = sheetOf(suit), frozen = a.frozen > 0, variant = frozen ? 3 : a.elite || a.kind === "boss" && a.raged && time % .5 < .06 ? 2 : 0;
  c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, BUF, BUF); c.imageSmoothingEnabled = false; c.setTransform(a.facing < 0 ? -1 : 1, 0, 0, 1, BX, BY);
  const put = ({ w, h, top }, x, y, flip) => c.drawImage(sheet, (variant * 2 + (flip ? 1 : 0)) * w, top, w, h, x - (flip ? w : 0), y, w, h);
  let p = null;
  if (hero) { p = heroPose(a, v, time, phase); drawHeroRig(c, put, p, skinOf(a), limbTone(suit, variant), a); if (SKINS[skinOf(a)].bulk) p.sx *= SKINS[skinOf(a)].bulk; } else zi[a.kind](put, frozen ? 0 : time, a.moving && !frozen, a.attack);
  c.setTransform(1, 0, 0, 1, 0, 0);
  const wash = (color, alpha) => { c.globalCompositeOperation = "source-atop"; c.globalAlpha = alpha; c.fillStyle = color; c.fillRect(0, 0, BUF, BUF); c.globalAlpha = 1; c.globalCompositeOperation = "source-over"; };
  if (!frozen && a.chill > 0) wash("#4aa8ee", .38); if (!frozen && a.inked > 0) wash("#17132e", .5); if (a.burnT > 0) wash("#ff7f3f", .2 + Math.sin(time * 26) * .1);
  if ((a.kind === "boss" || a.kind === "rival") && a.raged) wash("#ff2d4a", .13 + Math.sin(time * 9) * .08);
  if (v.flash > 0) wash("#fffdf3", Math.min(1, v.flash)); return p;
}
/** Vuelca el lienzo con inclinación y estirado en una sola operación, sin suavizar para que siga siendo pixel art. */
function blit(c, v, kind, x, y, { sx = 1, sy = 1, lean = 0, alpha = 1, image = v.canvas, mirror = false } = {}) {
  x = Math.round(x); y = Math.round(y); const old = c.globalAlpha; c.globalAlpha = old * alpha; c.imageSmoothingEnabled = false;
  if (Math.abs(sx - 1) < .015 && Math.abs(sy - 1) < .015 && Math.abs(lean) < .012 && !mirror) c.drawImage(image, x - BX, y - BY);
  else { c.save(); c.transform(sx, 0, mirror ? lean : -lean, mirror ? -sy : sy, x, y); c.drawImage(image, -BX, -BY); c.restore(); }
  c.globalAlpha = old;
}
const tintPool = [];
/** Copia en un solo color: sirve para contornos, estelas y sombras de luz. */
function silhouette(v, color, reuse) {
  const s = reuse || tintPool.pop() || Object.assign(document.createElement("canvas"), { width: BUF, height: BUF }), c = s.getContext("2d");
  c.globalCompositeOperation = "copy"; c.drawImage(v.canvas, 0, 0); c.globalCompositeOperation = "source-in"; c.fillStyle = color; c.fillRect(0, 0, BUF, BUF); c.globalCompositeOperation = "source-over"; return s;
}

/** Colores de la bufanda según el traje */
const clothOf = a => { const t = SKINS[skinOf(a)].tail, s = SUITS[suitOf(a)].accent; return { ...t, colors: t.colors || s && [s.t, s.c, s.m] }; };

/* ---------- Bufanda con física de cuerda ---------- */
class Scarf {
  constructor({ len = 1, wide = 1, colors } = {}) { this.colors = colors; this.tails = [{ n: 10, gap: 3.7 * len, w: 6 * wide, lag: 0 }, { n: 8, gap: 3.4 * len, w: 5 * wide, lag: 1.7 }].map(t => ({ ...t, p: [] })); }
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
    const [dark, mid, light] = this.colors || ["#00758e", "#00bdbb", "#23f7d4"], shine = this.colors ? light : "#cefff3";
    for (const t of [...this.tails].reverse()) for (const pass of [0, 1, 2]) for (let i = 1; i < t.p.length; i++) {
      const a = t.p[i - 1], b = t.p[i], w0 = t.w * (1 - (i - 1) / t.n * .55), slope = b.y - a.y, w = Math.max(2, Math.round(w0));
      if (!pass) stampLine(c, a.x, a.y - lift, b.x, b.y - lift, w + 2, "#0d0c22");
      else if (pass === 1) stampLine(c, a.x, a.y - lift, b.x, b.y - lift, w, slope > .9 ? dark : mid);
      else stampLine(c, a.x, a.y - lift - w / 2 + 1, b.x, b.y - lift - w / 2 + 1, slope < -.4 ? 2 : 1, slope < 0 ? shine : light);
    }
  }
}
