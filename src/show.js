/* =====================================================================
   QUIRK RUSH · ANIMACIÓN DE MENÚS
   Portada viva, retratos que hablan, cartas, rótulos y muñeco del héroe.
   ===================================================================== */
const wobble = (el, frames, ms = 260) => { if (!reducedMotion.matches) el?.animate(frames, { duration: ms, easing: "steps(6,end)" }); };

/* ---------- Portada: la misma ilustración, con viento y electricidad ---------- */
const cover = {
  canvas: Object.assign(document.createElement("canvas"), { id: "live", width: 1672, height: 941 }), image: null, windows: [], bolts: [], last: 0, boltAt: 0, dirty: [],
  start() {
    this.canvas.setAttribute("aria-hidden", "true"); yt(".sky").after(this.canvas); this.c = this.canvas.getContext("2d"); this.c.imageSmoothingEnabled = false;
    const url = getComputedStyle(document.documentElement).getPropertyValue("--hero-image").match(/url\(["']?([^"')]+)/)?.[1]; if (!url || reducedMotion.matches) return;
    const image = new Image; image.onload = () => { this.image = image; this.findWindows(); requestAnimationFrame(t => this.tick(t)); }; image.src = url;
  },
  /** Busca ventanas encendidas en la ciudad para hacerlas parpadear */
  findWindows() {
    try {
      const c = document.createElement("canvas"); c.width = 1672; c.height = 941; const d = c.getContext("2d", { willReadFrequently: true }); d.drawImage(this.image, 0, 0); const px = d.getImageData(0, 0, 1672, 941).data;
      for (let n = 0; n < 9000 && this.windows.length < 90; n++) { const x = 600 + Math.floor(Math.random() * 450), y = 500 + Math.floor(Math.random() * 290), i = (y * 1672 + x) * 4; if (px[i] > 225 && px[i + 1] > 130 && px[i + 1] < 225 && px[i + 2] < 130) this.windows.push({ x: x - 2, y: y - 2, p: Math.random() * 9, s: .3 + Math.random() * 1.4 }); }
    } catch {}
  },
  tick(now) {
    requestAnimationFrame(t => this.tick(t)); if (ui.home.hidden || document.hidden || now - this.last < (quality.level ? 40 : 90)) return; this.last = now; const c = this.c, im = this.image, t = now / 1e3;
    c.clearRect(0, 0, 1672, 941);
    // bufanda: columnas desplazadas; los bordes de la zona se estiran para que no haya cortes
    for (let x = 1392; x < 1672; x += 4) { const k = Math.min(1, (x - 1392) / 170), dy = Math.round((Math.sin(t * 2.6 - x * .021) * 7 + Math.sin(t * 4.3 - x * .043) * 3) * k * k), a = 120, b = 176, e = 420, f = 486; c.drawImage(im, x, a, 4, b - a, x, a, 4, b - a + dy); c.drawImage(im, x, b, 4, e - b, x, b + dy, 4, e - b); c.drawImage(im, x, e, 4, f - e, x, e + dy, 4, f - e - dy); }
    // pelo: filas de la coronilla, más cuanto más arriba
    for (let y = 34; y < 142; y += 3) { const k = 1 - (y - 34) / 108, dx = Math.round((Math.sin(t * 2.1 + y * .05) * 5 + Math.sin(t * 5.2 + y * .09) * 2) * k), a = 1080, b = 1150, e = 1480, f = 1540; if (!dx) continue; c.drawImage(im, a, y, b - a, 3, a, y, b - a + dx, 3); c.drawImage(im, b, y, e - b, 3, b + dx, y, e - b, 3); c.drawImage(im, e, y, f - e, 3, e + dx, y, f - e - dx, 3); }
    for (const w of this.windows) if (Math.sin(t * w.s + w.p) > .55) { c.fillStyle = "#3b1d5c"; c.fillRect(w.x, w.y, 5, 5); }
    // sol: respira
    c.globalCompositeOperation = "lighter"; glow(c, 985, 425, 330, "#ff9b3d", .1 + Math.sin(t * .9) * .05); glow(c, 1000, 838, 190 + Math.sin(t * 13) * 18, "#19ffdc", .2 + Math.random() * .16); c.globalCompositeOperation = "source-over";
    // rayos alrededor del puño: cambian doce veces por segundo
    if (now > this.boltAt) { this.boltAt = now + 80; this.bolts = []; if (Math.random() < .82) for (let i = 0; i < 1 + Math.random() * 3; i++) { const a = Math.random() * 6.28, r = 70 + Math.random() * 40, b = a + (Math.random() - .5) * 1.6, l = r + 40 + Math.random() * 120; this.bolts.push([1006 + Math.cos(a) * r, 832 + Math.sin(a) * r * .75, 1006 + Math.cos(b) * l, 832 + Math.sin(b) * l * .8, Math.random()]); } }
    let seed = 1; const random = Math.random; for (const b of this.bolts) { seed = b[4] * 1e6 + 1; Math.random = () => (seed = seed * 16807 % 2147483647) / 2147483647; lightning(c, b[0], b[1], b[2], b[3], RAMP.mint, 4, 15, .5); } Math.random = random;
  }
};
/** La portada sigue un poco al ratón para dar profundidad */
addEventListener("pointermove", e => { if (e.pointerType === "mouse" && !ui.home.hidden && !reducedMotion.matches) { const x = e.clientX / innerWidth - .5, y = e.clientY / innerHeight - .5; ui.home.style.setProperty("--px", x.toFixed(3)); ui.home.style.setProperty("--py", y.toFixed(3)); } });

/* ---------- Muñeco del héroe para la base y las pantallas finales ---------- */
const doll = {
  a: { kind: "hero", x: 80, y: 74, facing: 1, moving: false, dashing: 0, hurtTime: 0, invuln: 0, chill: 0, burnT: 0, frozen: 0, charge: 0, anim: null }, scarf: null, fx: null, step: 0, wait: 0, last: 0,
  mount() { look.costume = save.costume; look.hero = STYLES[save.style].hero; this.scarf = new Scarf(clothOf(this.a)); this.spikes = []; this.lance = null; this.a.anim = null; this.wait = .7; this.step = 0; this.shots = []; this.slashFx = null; if (!this.on) { this.on = true; requestAnimationFrame(t => this.tick(t)); } },
  /** Figurín quieto para la ficha de cada traje */
  stand(el, costume, ally) { if (ally) return this.mate(el, ally); const a = { ...this.a, costume, x: 0, y: 0, facing: 1 }, v = visualOf(a), c = el.getContext("2d"), pose = compose(a, v, .8, ""), cloth = new Scarf(clothOf(a)); c.imageSmoothingEnabled = false; for (let i = 0; i < 40; i++) cloth.update(el.width / 2 + 4, 29, 1, 60, .03, i * .03); cloth.draw(c); blit(c, v, "hero", el.width / 2 + 4, 52, { image: bakeEdge(v, "#0a0823") }); },
  /** Compañero de clase animado en su ficha: respira y repite su gesto */
  mate(el, id) {
    const c = el.getContext("2d"), a = { kind: "ally", id, x: 0, y: 0, facing: 1, t: 0, moving: false, dashing: 0, hurtTime: 0, anim: null }, v = visualOf(a), tail = SKINS[id].tail, cloth = tail && new Scarf(clothOf(a)), move = { cometa: "cast", farol: "slam", tinta: "heavy", tictac: "power" }[id]; let last = 0, wait = 1 + Math.random() * 2; c.imageSmoothingEnabled = false;
    const draw = now => { const dt = Math.min(.05, (now - last) / 1e3 || .016); last = now; a.t += dt; if (a.anim && (a.anim.t += dt) >= a.anim.dur) a.anim = null; if ((wait -= dt) <= 0) { wait = 2.4 + Math.random(); a.anim = { id: move, t: 0, dur: .6, dir: 0 }; } const X = Math.round(el.width * .52), Y = el.height - 7, pose = compose(a, v, a.t, ""); c.clearRect(0, 0, el.width, el.height); oval(c, X, Y, 15, "#06041a99", 0, .38); if (cloth) { cloth.update(X + 3 - tail.back, Y - tail.up, 1, 0, dt, a.t); cloth.draw(c); } blit(c, v, "ally", X, Y - pose.lift, { sx: pose.sx, sy: pose.sy, lean: pose.lean, image: bakeEdge(v, "#0a0823") }); };
    const loop = now => { if (!el.isConnected) return; draw(now); if (!reducedMotion.matches) requestAnimationFrame(loop); }; for (let i = 0; i < 30; i++) draw(i * 30); last = performance.now(); requestAnimationFrame(loop);
  },
  tick(now) {
    const el = ui.panel.querySelector("canvas[data-hero]"); if (!el) { this.on = false; return; } requestAnimationFrame(t => this.tick(t));
    const dt = Math.min(.05, (now - this.last) / 1e3 || .016), t = now / 1e3, a = this.a, c = el.getContext("2d"), mode = el.dataset.hero; this.last = now; a.y = el.height - 6; a.x = el.width * (STYLES[mode] ? .4 : .5); c.imageSmoothingEnabled = false; c.clearRect(0, 0, el.width, el.height);
    if (a.anim && (a.anim.t += dt) >= a.anim.dur) a.anim = null; const act = (id, dur) => { a.anim = { id, t: 0, dur, dir: 0 }; };
    if (STYLES[mode] && (this.wait -= dt) <= 0) {
      if (mode === "prisma") { const s = this.step++ % 3; act(["jab", "cross", "cast"][s], s === 2 ? .42 : .28); if (s === 2) for (let i = 0; i < 3; i++) this.spikes.push({ x: a.x + 28 + i * 19, t: -.05 - i * .07, seed: i }); else this.lance = { t: 0 }; this.wait = s === 2 ? 1.5 : .3; } else
      if (mode === "punos") { const s = this.step++ % 3; act(["jab", "cross", "heavy"][s], s === 2 ? .42 : .28); this.slashFx = { t: 0, side: s === 1 ? -1 : 1, heavy: s === 2 }; this.wait = s === 2 ? 1.5 : .3; }
      else { act(this.step++ % 2 ? "shootB" : "shootA", .2); this.shots.push({ x: a.x + 24 }); this.wait = this.step % 4 ? .22 : 1.2; }
    }
    const v = visualOf(a), won = mode === "won", lost = mode === "lost"; updateVisual(a, dt, false); v.pose = won ? v.pose + dt : 0; if (lost) a.hurtTime = .05; else a.hurtTime = 0;
    if (won) for (let i = 0; i < 14; i++) { const q = i / 14 * 6.283 + t * .35, w = .1; poly(c, [[a.x, 42], [a.x + Math.cos(q) * 130, 42 + Math.sin(q) * 130], [a.x + Math.cos(q + w * 2) * 130, 42 + Math.sin(q + w * 2) * 130]].map(p => [p[0], Math.min(p[1], 80)]), i % 2 ? "#ffd03426" : "#19ffdc1f"); }
    oval(c, a.x, a.y, 17, "#06041a99", 0, .38); dashes(c, a.x, a.y, 17, lost ? "#ff5b74" : toneOf(a), 8, t * .6, 1, .6);
    const pose = compose(a, v, t, won ? "won" : ""), lean = lost ? -.12 : pose.lean, sy = lost ? .86 + Math.sin(t * 3) * .015 : pose.sy; const hang = SKINS[skinOf(a)].tail; this.scarf.update(a.x + lean * hang.up + 3 - hang.back, a.y - pose.lift - hang.up * sy, 1, 0, dt, t); this.scarf.draw(c); blit(c, v, "hero", a.x, a.y - pose.lift, { sx: pose.sx, sy, lean, image: bakeEdge(v, "#0a0823") });
    if (this.lance && (this.lance.t += dt / .2) < 1) { const q = easeOut(clamp01(this.lance.t * 3)), w = 7 * (1 - clamp01((this.lance.t - .5) * 2)), X = a.x + 14, Y = a.y - 16; poly(c, [[X, Y], [X + 18, Y - w - 1], [X + 62 * q, Y], [X + 18, Y + w + 1]], "#0d0c22"); poly(c, [[X, Y], [X + 18, Y - w], [X + 60 * q, Y], [X + 18, Y + w]], RAMP.prisma[2]); poly(c, [[X + 14, Y - w * .6], [X + 58 * q, Y], [X + 16, Y]], "#fff"); }
    this.spikes = this.spikes.filter(s => (s.t += dt * 1.9) < 1); for (const s of this.spikes) if (s.t > 0) crystal(c, s.x, a.y + 1, 5, 27 * easeOut(clamp01(s.t * 5)) * (1 - clamp01((s.t - .6) / .4)), 3, RAMP.prisma);
    if (this.slashFx && (this.slashFx.t += dt / (this.slashFx.heavy ? .28 : .2)) < 1) slash(c, a.x, a.y - 13, 0, this.slashFx.heavy ? 50 : 42, this.slashFx.heavy ? 1.5 : 1.15, this.slashFx.side, this.slashFx.t, RAMP.mint, this.slashFx.heavy);
    this.shots = this.shots.filter(s => (s.x += dt * 330) < el.width + 12); for (const s of this.shots) { for (let i = 4; i > 0; i--) box(c, RAMP.mint[i > 2 ? 4 : 3], s.x - i * 5, a.y - 18, 5, 3); oval(c, s.x, a.y - 17, 5, RAMP.mint[4], 0, 1); oval(c, s.x, a.y - 17, 4, RAMP.mint[2], 0, 1); oval(c, s.x - 1, a.y - 18, 2, "#fff", 0, 1); }
    if (won) for (let i = 0; i < 22; i++) { const y = (t * (24 + i % 5 * 7) + i * 23) % 96 - 6; box(c, ["#ffd034", "#19ffdc", "#ff5b74", "#c58bff"][i % 4], (i * 37) % el.width + Math.sin(t * 3 + i) * 4, y, 2, Math.sin(t * 9 + i) > 0 ? 3 : 1); }
  }
};

/* ---------- Diálogo: texto que se escribe y retrato que habla y parpadea ---------- */
const talk = {
  start() {
    clearInterval(this.timer); const face = ui.panel.querySelector("[data-face]"), box = ui.panel.querySelector("[data-line]"); if (!face || !box || reducedMotion.matches) return;
    const text = box.textContent, key = face.dataset.face + text, said = this.key === key; this.key = key; let n = said ? text.length : 0, tick = 0, blink = 26;
    box.innerHTML = `<span class="sr"></span><span aria-hidden="true"></span><span aria-hidden="true" class="unsaid"></span>`; const [full, seen, rest] = box.children; full.textContent = text;
    const paint = () => { seen.textContent = text.slice(0, n); rest.textContent = text.slice(n); }; paint(); this.skip = () => { n = text.length; paint(); };
    this.timer = setInterval(() => {
      if (!face.isConnected) return clearInterval(this.timer); tick++; if (n < text.length) { n = Math.min(text.length, n + 2); paint(); if (tick % 2) synth.play("blip"); }
      if (--blink < 0) blink = 40 + Math.random() * 50; const frame = blink < 3 ? "blink" : n < text.length && tick % 4 < 2 ? "talk" : ""; const src = portrait(face.dataset.face, frame); if (face.src !== src) face.src = src;
    }, 45);
  }
};

/* ---------- Plano de cine: la definitiva y el cara a cara del Festival ---------- */
const cutin = {
  el: Object.assign(document.createElement("div"), { id: "cutin", hidden: true }),
  face: id => id === "rush" ? `<div class="art rush"></div>` : `<div class="art pixel"><img src="${portrait(id)}" alt=""></div>`,
  open(html, kind) { this.el.className = kind; this.el.innerHTML = html; this.el.hidden = false; },
  ult(id) { this.open(`<div class="lane" style="--tone:${HEROES[id].color}"><i></i>${this.face(id)}<strong>${id === "rush" ? "IMPACTO CÉNIT" : "CORONA DE CRISTAL"}</strong></div>`, "ult"); },
  duel(a, b) { this.open([a, b].map((id, i) => `<div class="lane ${i ? "right" : "left"}" style="--tone:${HEROES[id].color}"><i></i>${this.face(id)}<strong>${HEROES[id].name.toUpperCase()}</strong></div>`).join("") + `<b class="vs">VS</b>`, "duel"); },
  hide() { this.el.hidden = true; }
};

/* ---------- Rótulo de cine para jefes y zonas ---------- */
const banner = Object.assign(document.createElement("div"), { id: "banner", hidden: true });
function announce(title, text, color, time = 1900) {
  banner.style.setProperty("--tone", color); banner.innerHTML = `<div><strong>${[...title].map((l, i) => `<b style="--i:${i}">${l === " " ? "&nbsp;" : l}</b>`).join("")}</strong><span>${text}</span></div>`; banner.hidden = true; void banner.offsetWidth; banner.hidden = false; clearTimeout(announce.timer); announce.timer = setTimeout(() => { banner.hidden = true; }, time);
}
/** Los números de la pantalla final suben hasta su valor */
function countUp() {
  for (const el of ui.panel.querySelectorAll("[data-count]")) { const end = Number(el.dataset.count), start = performance.now(), pre = el.dataset.pre || ""; if (!end || reducedMotion.matches) continue; const step = now => { if (!el.isConnected) return; const k = Math.min(1, (now - start - 250) / 700); el.textContent = pre + Math.round(end * easeOut(Math.max(0, k))); if (k < 1) requestAnimationFrame(step); }; el.textContent = pre + 0; requestAnimationFrame(step); }
}
