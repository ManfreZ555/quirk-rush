/* =====================================================================
   QUIRK RUSH · INTERFAZ, CONTROLES Y PROGRESO
   ===================================================================== */
const ui = { home: yt("#home"), level: yt("#level"), panel: yt("#panel"), overlay: yt("#overlay"), wave: yt("#wave"), notice: yt("#notice"), stick: yt("#stick"), knob: yt("#stick span"), tray: yt("#tray") };
const isTouch = matchMedia("(pointer:coarse)").matches || navigator.maxTouchPoints > 0;
document.body.classList.toggle("touch", isTouch);
const actionButton = go => yt(`#tools [data-go=${go}]`);
const button = (go, text, icon = "", primary = false) => `<button class="action${primary ? " primary" : ""}" data-go="${go}">${icon ? Wt(icon) : ""}${text}</button>`;
const setTool = (go, icon, text) => { const b = actionButton(go); b.title = text; b.setAttribute("aria-label", text); b.innerHTML = Wt(icon); };
const paintSound = () => setTool("sound", Mt.muted ? "mute" : "sound", Mt.muted ? "Activar sonido" : "Silenciar");
paintSound();
document.fullscreenEnabled || (actionButton("full").hidden = true);
document.addEventListener("fullscreenchange", () => setTool("full", document.fullscreenElement ? "shrink" : "full", document.fullscreenElement ? "Salir de pantalla completa" : "Pantalla completa"));

/* ---------- Progreso guardado en este navegador ---------- */
const SAVE_KEY = "qr.meta";
const save = { cores: 0, levels: {}, style: "punos", threat: 0, maxThreat: 0, met: [], runs: 0, wins: 0, best: 0, fans: 0, costume: "cenit", ally: "cometa", duel: false, missions: [], lately: [], done: 0, seen: {}, run: null, opts: { music: 1, sfx: 1, shake: 1, flashes: true, cutins: true, buzz: true, quality: "auto" } };
try {
  const old = JSON.parse(localStorage.getItem(SAVE_KEY) || "null");
  if (old && typeof old === "object") {
    const opts = save.opts; for (const k in save) if (old[k] !== undefined && typeof old[k] === typeof save[k]) save[k] = old[k];
    save.opts = opts; for (const k in opts) if (typeof old.opts?.[k] === typeof opts[k]) opts[k] = old.opts[k];
    if (old.fans === undefined) save.fans = Math.min(200, save.wins * 45 + save.runs * 6);   // quien ya jugaba no empieza de cero
  }
  if (!old) save.wins = Number(localStorage.getItem("qr.wins")) || 0;   // victorias de la v0.1
  if (!STYLES[save.style] || save.style === "prisma" && !save.duel) save.style = "punos"; if (!COSTUMES.some(c => c.id === save.costume && save.fans >= c.fans)) save.costume = "cenit"; if (!(save.fans >= ALLIES[save.ally]?.fans)) save.ally = "cometa"; if (save.run?.v !== 1) save.run = null; for (const k of ["met", "missions", "lately"]) if (!Array.isArray(save[k])) save[k] = [];
  save.threat = Math.min(save.threat, save.maxThreat);
} catch {}
const volumes = () => { for (const k in Ee) Ee[k].volume = ni[k] * save.opts.sfx; ce.volume = ni.music * save.opts.music * (screen === "offer" ? .46 : 1); if (synth.out) synth.out.gain.value = save.opts.sfx; };
const store = () => { try { localStorage.setItem(SAVE_KEY, JSON.stringify(save)); } catch {} };
const metaLevel = id => save.levels[id] || 0;

/* ---------- Sonidos sintetizados (se suman a los tuyos) ---------- */
const synth = {
  ctx: null, last: {},
  open() { this.ctx ??= new AudioContext; if (!this.out) { this.out = this.ctx.createGain(); this.out.connect(this.ctx.destination); } this.out.gain.value = save.opts.sfx; if (this.ctx.state === "suspended") this.ctx.resume(); },
  tone(type, from, to, time, volume, delay = 0) {
    const a = this.ctx, t = a.currentTime + delay, o = a.createOscillator(), g = a.createGain();
    o.type = type; o.frequency.setValueAtTime(from, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, to), t + time);
    g.gain.setValueAtTime(volume, t); g.gain.exponentialRampToValueAtTime(.0001, t + time); o.connect(g).connect(this.out); o.start(t); o.stop(t + time);
  },
  noise(cut, time, volume) {
    const a = this.ctx, b = a.createBuffer(1, a.sampleRate * time, a.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length) ** 2;
    const s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain(); s.buffer = b; f.type = "lowpass"; f.frequency.value = cut; g.gain.value = volume; s.connect(f).connect(g).connect(this.out); s.start();
  },
  play(name, n = 0) {
    if (Mt.muted || !save.opts.sfx) return;
    try { this.open(); } catch { return; }
    const now = this.ctx.currentTime; if (now - (this.last[name] || -1) < .05) return; this.last[name] = now;
    switch (name) {
      case "swing": this.noise(2600, .09, .1); break;
      case "coin": this.tone("square", 880, 880, .05, .025); this.tone("square", 1320, 1320, .1, .025, .05); break;
      case "zap": this.tone("sawtooth", 1800, 120, .16, .06); this.noise(6000, .1, .08); break;
      case "ice": this.tone("triangle", 2400, 900, .22, .07); this.tone("triangle", 3200, 1500, .16, .04, .04); break;
      case "boom": this.noise(700, .42, .4); this.tone("sine", 150, 35, .36, .28); break;
      case "slam": this.tone("sine", 220, 50, .16, .25); this.noise(1200, .1, .16); break;
      case "beam": this.tone("sawtooth", 700, 90, .26, .07); break;
      case "break": this.noise(5000, .22, .18); this.tone("square", 500, 140, .16, .05); break;
      case "good": [523, 659, 784, 1047].forEach((f, i) => this.tone("square", f, f, .12, .03, i * .06)); break;
      case "door": [392, 523, 659].forEach((f, i) => this.tone("triangle", f, f, .2, .07, i * .08)); break;
      case "blip": this.tone("square", 300 + Math.random() * 90, 260, .03, .012); break;
      case "over": this.tone("sawtooth", 90, 620, .34, .07); this.tone("square", 180, 1240, .34, .03, .03); this.noise(3000, .3, .1); break;
      case "off": this.tone("triangle", 500, 180, .16, .06); break;
      case "strain": this.tone("sawtooth", 420, 60, .5, .1); this.noise(900, .4, .16); break;
      case "ting": this.tone("triangle", 1800, 2600, .16, .08); this.tone("sine", 3600, 3600, .22, .03, .05); break;
      case "counter": this.noise(4200, .16, .26); this.tone("square", 900, 160, .18, .08); break;
      case "block": this.tone("square", 1500, 900, .06, .05); this.tone("triangle", 2400, 1800, .1, .05); break;
      case "smoke": this.noise(1100, .22, .16); break;
      case "rank": this.tone("square", 440 * 1.19 ** n, 440 * 1.19 ** n, .08, .03); this.tone("square", 660 * 1.19 ** n, 660 * 1.19 ** n, .12, .03, .06); break;
      case "crowd": this.noise(1500, 1.6, .16); this.noise(2600, 1.1, .1); break;
      case "no": this.tone("square", 180, 120, .14, .04); break;
    }
  }
};
const EVENT_SOUND = { swing: "swing", coin: "coin", core: "good", chain: "zap", zap: "zap", ice: "ice", frost: "ice", shatter: "ice", boom: "boom", slam: "slam", quake: "slam", beam: "beam", break: "break", door: "door", pickup: "good", revive: "good", over: "over", overoff: "off", control: "good", strain: "strain", dodge: "ting", counter: "counter", block: "block", guardbreak: "break", guardup: "block", blink: "smoke", rescue: "good", rank: "rank", lance: "ice", spike: "ice", yield: "crowd", ko: "crowd", denied: "no", assist: "door", bubble: "blip", gale: "smoke", halo: "good", splat: "slam", stasis: "off" };
const EVENT_SAMPLE = { hit: "impact", hurt: "impact", death: "impact", punch: "punch", dash: "dash", special: "dash", ult: "power", shock: "power", rage: "power", yield: "impact", ko: "impact", control: "power", counter: "impact" };

/* ---------- HUD: cada dato se escribe solo cuando cambia ---------- */
const SKILLS = [["fire", "power", "Ataque", "Clic izq.", "attack", "X"], ["special", "pierce", "Especial", "Clic der.", "special", "Y"], ["dash", "boots", "Esquivar", "Espacio", "dash", "A"], ["shock", "storm", "Pulso", "Q", "shock", "B"], ["over", "limit", "Límite", "E", "", "LB"], ["ally", "kite", "Aliado", "F", "", "RB"], ["ult", "charge", "Definitiva", "R", "", "RT"]];
yt("#skills").innerHTML = SKILLS.map(([id, icon, name, key]) => `<button data-skill="${id}" aria-label="${name}" title="${name} · ${key}">${_t[icon] ? Wt(icon) : `<svg class="icon" data-late="${icon}"></svg>`}<i></i><span></span><small>${isTouch ? name : key}</small></button>`).join("");
const skillEls = [...document.querySelectorAll("[data-skill]")].map(el => ({ el, shade: el.querySelector("i"), label: el.querySelector("span"), small: el.querySelector("small"), text: "", left: -1, key: "" }));

yt("#hud").append(banner, cutin.el);
for (const id of ["#life", "#enemyLife"]) { const g = document.createElement("i"); g.className = "ghost"; yt(id).before(g); }   // daño reciente
const hud = Object.fromEntries(["hp", "health", "credits", "cores", "lives", "lifeIcon", "boss", "bossName", "flair"].map(id => [id, yt("#" + id)])); hud.life = yt("#life").parentNode; hud.enemy = yt("#enemyLife").parentNode; hud.grade = yt("#flair b"); hud.gradeBar = yt("#flair i");
const seen = {}, fresh = (key, value) => seen[key] !== value && (seen[key] = value, true);
let run = null, screen = "home", helpFrom = "home", idle = true, hold = 0, noticeTime = 0, lastStage = "", trayKey = "", summary = null, cutTime = 0, held = [], baseTab = "combate", savedRoom = 0;
const pad2 = n => String(n).padStart(2, "0");
function forgetHud() { for (const k in seen) delete seen[k]; trayKey = "-"; for (const s of skillEls) { s.text = ""; s.left = -1; } }
function paintHud() {
  const g = run, h = g.hero;
  if (fresh("hp", h.hp + "/" + h.maxHp)) { const low = h.hp <= h.maxHp * .28; hud.hp.textContent = `${h.hp} / ${h.maxHp}`; hud.life.style.setProperty("--hp", h.hp / h.maxHp * 100 + "%"); hud.health.classList.toggle("danger", low); ui.level.classList.toggle("low", low); }
  for (const [id, n] of [["credits", g.credits], ["cores", g.coresWon]]) { const old = seen[id]; if (fresh(id, n)) { if (n > old) wobble(hud[id], [{ transform: "translateY(-.3em) scale(1.35)", color: "#fff" }, { transform: "none" }]); hud[id].textContent = n; } }
  if (fresh("lives", h.lives)) { hud.lives.textContent = h.lives ? "×" + h.lives : ""; hud.lifeIcon.hidden = !h.lives; }
  const room = `SALA ${pad2(g.room)} / ${ROUTE.length}`, fighting = g.stage === "fight" && g.type === "fight", free = g.civils.filter(c => c.state !== "trapped").length, extra = fighting && g.rescue && free < g.civils.length ? ` · CIVILES ${free}/${g.civils.length} · ${Math.max(0, Math.ceil(g.rescueTime))} s` : fighting ? ` · ${g.total - g.remaining}/${g.total}` : ` · ${ZONES[g.zone].name}`;
  if (fresh("wave", room + extra)) { if (fresh("room", room)) wobble(ui.wave, [{ translate: "0 -190%" }, { translate: "0 12%" }, { translate: "0 0" }], 420); ui.wave.innerHTML = `${room}<span>${extra}</span>`; }
  const bar = g.stage === "fight" || g.stage === "enter" ? g.bossBar() : null; if (fresh("bossOn", !!bar)) hud.boss.hidden = !bar;
  if (bar) { if (fresh("bossName", bar.name)) hud.bossName.textContent = bar.name; if (fresh("bossHp", Math.round(bar.ratio * 500))) hud.enemy.style.setProperty("--hp", bar.ratio * 100 + "%"); }
  const showRank = g.stage === "fight" && g.flair > 4; if (fresh("rankOn", showRank)) hud.flair.hidden = !showRank;
  if (showRank) { if (fresh("rank", g.rank)) { const f = FLAIR[g.rank]; hud.grade.textContent = f.name; hud.flair.style.setProperty("--tone", f.color || "#b3b0d9"); wobble(hud.grade, [{ transform: "scale(1.9) rotate(-12deg)", filter: "brightness(2)" }, { transform: "none", filter: "none" }], 300); } const from = FLAIR[g.rank].at, to = FLAIR[g.rank + 1]?.at || 100; if (fresh("flair", Math.round((g.flair - from) / (to - from) * 40))) hud.gradeBar.style.transform = `scaleX(${Math.max(0, Math.min(1, (g.flair - from) / (to - from)))})`; }
  SKILLS.forEach(([id, , name, key, , button], i) => {
    const s = skillEls[i], { el } = s; let left = 0, text = "";
    if (id === "ult") { left = 1 - h.charge / 100; if (left > 0) text = Math.floor(h.charge) + "%"; }
    else if (id === "over") { left = 1 - h.limit / 100; if (h.strain > 0) text = h.strain.toFixed(1); else if (h.limit < 35 && !h.over) text = Math.floor(h.limit) + "%"; }
    else if (id === "dash") { left = h.dashes ? 0 : h.cd.dash / h.maxCd.dash; if (left > 0) text = h.cd.dash.toFixed(1); }
    else if (id === "ally") { left = g.call / CALL_TIME; if (left > 0) text = String(Math.ceil(g.call)); }
    else if (id !== "fire") { left = h.cd[id] / h.maxCd[id]; if (left > 0) text = h.cd[id].toFixed(1); }
    if (s.text !== text) { if (!text) wobble(el, [{ transform: "translateY(-.5em) scale(1.16)", filter: "brightness(2.4)" }, { transform: "none", filter: "none" }], 320); else if (!s.text && id !== "ult" && id !== "over") wobble(el, [{ transform: "translateY(.35em) scale(.9)" }, { transform: "none" }], 180); if (!text !== !s.text) el.classList.toggle("cooling", !!text); s.label.textContent = s.text = text; }
    left = Math.ceil(left * 50) / 50; if (s.left !== left) { s.shade.style.transform = `scaleY(${left})`; if (id === "ult") el.classList.toggle("ready", left <= 0); s.left = left; }
    if (id === "over" && fresh("over", h.over)) el.classList.toggle("on", h.over); if (id === "ally" && fresh("ally", !!g.helper)) el.classList.toggle("on", !!g.helper);
    const hint = pad.on ? button : isTouch ? name : key, full = id === "dash" && h.maxDashes > 1 ? `${hint} ×${h.dashes}` : hint; if (s.key !== full) s.small.textContent = s.key = full;
  });
  const key = [...g.boons].join() + [...g.perks].join();
  if (key !== trayKey) {
    trayKey = key;
    ui.tray.innerHTML = [...g.boons].map(([id, tier]) => { const b = boonById[id], duo = b.slot === "duo", m = MENTORS[b.mentor]; return `<b style="--tone:${duo ? DUO.color : m.color}" title="${b.name}">${Wt(duo ? "core" : m.icon)}<s style="background:${duo ? DUO.color : RARITY[tier].color}"></s></b>`; }).join("") + [...g.perks].map(id => `<b style="--tone:#c4cdf0" title="${MODULES.find(m => m.id === id).name}">${Wt(id)}</b>`).join("");
    SKILLS.forEach(([, , , , slot], i) => { const b = [...g.boons.keys()].map(id => boonById[id]).find(b => slot && b.slot === slot); skillEls[i].el.style.setProperty("--tone", b ? MENTORS[b.mentor].color : ""); skillEls[i].el.classList.toggle("blessed", !!b); });
  }
}
function notify(title, text = "", time = 1.3, color = "") { ui.notice.innerHTML = `<strong${color ? ` style="color:${color}"` : ""}>${title}</strong>${text ? `<span>${text}</span>` : ""}`; ui.notice.hidden = false; ui.notice.classList.toggle("intro", time > 50); noticeTime = time; }
const keyName = id => { const k = SKILLS.find(k => k[0] === id); return pad.on ? k[5] : isTouch ? "el botón " + k[2] : k[3]; };
function stageNotice() {
  const key = run.room + run.stage; if (key === lastStage) return; lastStage = key;
  if (run.stage === "enter" && run.room > 1 && run.room !== savedRoom) { savedRoom = run.room; save.run = run.snapshot(); store(); }
  if (run.stage === "fight" && run.type === "duel") { const rival = HEROES[run.rivalId]; if (save.opts.cutins && !reducedMotion.matches) { cutTime = 1.5; cutin.duel(STYLES[run.style].hero, run.rivalId); synth.play("crowd"); } else announce(rival.name.toUpperCase(), "Combate del Festival de Héroes", rival.color, 2300); }
  else if (run.stage === "fight" && run.type === "boss") announce("TITÁN", "El coloso de la cima", "#ff3c60", 2300);
  else if (run.stage === "fight" && run.type === "elite") announce(run.bossName.toUpperCase(), "Rompe su armadura dorada para poder empujarlos", "#ffcf4a", 2500);
  else if (run.stage === "fight" && run.rescue) announce("¡RESCATE!", "Quédate junto a los civiles hasta liberarlos", "#7dffb0", 2300);
  else if (run.stage === "fight" && run.hard) notify("Sala de élite", "Rivales con armadura, mejor botín", 1.5, "#ffcf4a");
  else if (run.stage === "fight" && run.room === 6) announce(ZONES[1].name.toUpperCase(), "Territorio de La Marea", "#ff5fd2", 2000);
  else if (run.stage === "fight" && run.room === 2 && !save.seen.limit) { save.seen.limit = true; notify("Prueba tu Límite", `Pulsa ${keyName("over")}: más fuerza y velocidad. Suéltalo en la zona dorada`, 4.5, "#7dffe0"); }
  else if (run.stage === "fight" && run.room === 4 && !save.seen.ally) { save.seen.ally = true; notify("Pide refuerzos", `Pulsa ${keyName("ally")} y ${ALLIES[run.ally].name} peleará a tu lado`, 4.5, ALLIES[run.ally].color); }
  else if (run.stage === "fight" && run.room === 3 && !save.seen.dodge) { save.seen.dodge = true; notify("Esquiva perfecta", "Atraviesa un ataque al esquivar y tu próximo golpe será crítico", 4.5, "#8fdcff"); }
  else if (run.stage === "loot" && run.type === "duel") { const first = !save.duel && run.stats.duel; if (first) { save.duel = true; store(); } notify(first ? "¡Prisma desbloqueada!" : run.stats.duel ? "¡Ganaste el combate!" : "Combate perdido", first ? "Elígela en la base para jugar con ella" : run.stats.duel ? "El público corea tu nombre" : "Tu rival te deja seguir. Recupera el aliento", 3, "#ffd034"); }
  else if (run.stage === "loot" && run.type !== "shop") notify("Sala despejada", run.room === 1 ? "Camina hasta la recompensa" : "", 1.3);
  else if (run.stage === "loot") notify("Don Chatarra", "Acércate al mostrador", 1.6, "#6fe3ff");
  else if (run.stage === "doors" && run.room < 3) notify("Elige una puerta", "El icono es lo que ganarás en la próxima sala", 2.4);
}

/* ---------- Pantallas ---------- */
const tight = text => text.replace(/(\d) (s|%|de)(?=[\s.,)]|$)/g, "$1\u00a0$2");   // que «3 s» no se parta en dos líneas
const boonCard = (c, i, offer) => {
  const { def, tier } = c, duo = def.slot === "duo", rarity = duo ? DUO : RARITY[tier], old = offer.kind === "boon" && run.slotOwner(def.slot, def.id), icon = duo ? "core" : MENTORS[def.mentor].icon;
  return `<button data-go="pick${i}" class="card t${duo ? 3 : tier}" style="--i:${i};--tone:${rarity.color};--art:${duo ? DUO.color : MENTORS[def.mentor].color}"><kbd>${i + 1}</kbd><small>${rarity.name}${duo ? "" : " · " + SLOT[def.slot]}</small>${Wt(icon)}<strong>${def.name}</strong><span>${tight(def.desc(boonValue(def, tier)))}</span>${old ? `<u>Reemplaza ${old.name}</u>` : c.from !== undefined ? `<u>Ahora: ${boonValue(def, c.from)}${def.unit ? " s" : ""}</u>` : ""}<b class="sheen"></b></button>`;
};
const speech = (id, name, tag, color, line) => `<div class="mentor" style="--tone:${color}"><img src="${portrait(id)}" data-face="${id}" width="40" height="40" alt=""><div><h2 id="caption">${name}</h2><small>${tag}</small><p data-line>${line}</p></div></div>`;
const SHOP_LINES = ["Todo es de primera mano. De la primera mano que lo encontró.", "Acepto créditos, tornillos y halagos.", "Si se rompe, no fui yo. Si funciona, sí."];
function offerScreen() {
  const o = run.offer;
  if (o.kind === "shop") return speech("chatarra", "Don Chatarra", "Tienda", "#6fe3ff", o.line ??= pickOne(SHOP_LINES)) + `<div class="choices">${o.choices.map((c, i) => `<button data-go="pick${i}" class="card${c.sold ? " sold" : run.credits < c.cost ? " poor" : ""}" style="--i:${i};--tone:#6fe3ff"><kbd>${i + 1}</kbd><small>${c.sold ? "Vendido" : ""}</small>${Wt(c.icon)}<strong>${c.name}</strong><span>${c.desc}</span><em>${Wt("coin")}${c.cost}</em></button>`).join("")}</div><p class="wallet">${Wt("coin")} Tienes ${run.credits} créditos</p>${button("leave", "SALIR", "back", true)}`;
  if (o.kind === "module") return `<small>Taller</small><h2 id="caption">ELIGE UN MÓDULO</h2><div class="choices">${o.choices.map(({ def }, i) => `<button data-go="pick${i}" class="card" style="--i:${i};--tone:#ff9f6b"><kbd>${i + 1}</kbd><small>Módulo</small>${Wt(def.icon || def.id)}<strong>${def.name}</strong><span>${def.desc(run.style)}</span></button>`).join("")}</div>`;
  if (o.kind === "training") return `<small>Entreno</small><h2 id="caption">MEJORA UN DON</h2><div class="choices">${o.choices.map((c, i) => boonCard(c, i, o)).join("")}</div>`;
  const m = MENTORS[o.mentor]; return speech(o.mentor, m.name, m.tag, m.color, o.line) + `<div class="choices">${o.choices.map((c, i) => boonCard(c, i, o)).join("")}</div>`;
}
const buildList = g => { const list = [...[...g.boons].map(([id, t]) => { const b = boonById[id], duo = b.slot === "duo"; return `<li style="--tone:${duo ? DUO.color : MENTORS[b.mentor].color}">${Wt(duo ? "core" : MENTORS[b.mentor].icon)}<div><strong>${b.name}</strong><span>${tight(b.desc(boonValue(b, t)))}</span></div></li>`; }), ...[...g.perks].map(id => { const m = MODULES.find(m => m.id === id); return `<li style="--tone:#c4cdf0">${Wt(id)}<div><strong>${m.name}</strong><span>${m.desc(g.style)}</span></div></li>`; })]; return list.length ? `<ul class="build">${list.join("")}</ul>` : `<p>Aún no tienes dones. Despeja la sala para conseguir el primero.</p>`; };
/* ---------- Carrera de héroe: licencia, puesto, trajes y misiones ---------- */
function dealMissions() {
  save.missions = save.missions.filter(m => MISSIONS.some(x => x.id === m.id)); const first = ["civil", "control", "duelo"];
  while (save.missions.length < 3) { const have = new Set([...save.missions.map(m => m.id), ...save.lately]), id = (save.done ? null : first.find(i => !have.has(i))) || pickOne(MISSIONS.filter(m => !have.has(m.id))).id; save.missions.push({ id, n: 0 }); }
}
const missionRow = ({ id, n }, done) => { const m = MISSIONS.find(m => m.id === id); return `<li class="${done ? "done" : ""}">${Wt(done ? "star" : "cup")}<div><strong>${m.text}</strong><i><s style="width:${Math.min(100, n / m.goal * 100)}%"></s></i></div><span>${Math.min(n, m.goal)}/${m.goal}</span><em>${Wt("core")}${m.cores}</em></li>`; };
const TABS = {
  combate: ["Combate", () => { const t = save.threat; return `${Object.entries(STYLES).map(([id, s]) => { const locked = id === "prisma" && !save.duel; return `<button data-go="style-${id}" class="pickstyle${save.style === id ? " on" : ""}${locked ? " locked" : ""}" aria-pressed="${save.style === id}">${Wt(locked ? "lock" : s.icon)}<div><strong>${s.name}</strong><span>${locked ? s.lock : s.desc}</span></div></button>`; }).join("")}
    <h3>Nivel de amenaza</h3><div class="threat"><button data-go="threat-down" aria-label="Bajar amenaza"${t ? "" : " disabled"}>−</button><b>${t}</b><button data-go="threat-up" aria-label="Subir amenaza"${t < save.maxThreat ? "" : " disabled"}>+</button><span>${t ? `Rivales +${t * 20} % de vida y daño. Núcleos +${t * 20} %.` : save.maxThreat ? "Dificultad normal." : "Vence al Titán para desbloquear el nivel 1."}</span></div>`; }],
  mejoras: ["Mejoras", () => `<div class="upgrades">${META.map(m => { const lv = metaLevel(m.id), cost = m.costs[lv]; return `<button data-go="buy-${m.id}" class="${cost === undefined ? "full" : save.cores < cost ? "poor" : ""}">${Wt(m.icon)}<div><strong>${m.name}<i>${m.costs.map((_, i) => `<s class="${i < lv ? "on" : ""}"></s>`).join("")}</i></strong><span>${m.desc}</span></div><em>${cost === undefined ? "MÁX." : Wt("core") + cost}</em></button>`; }).join("")}</div>`],
  misiones: ["Misiones", () => `<p>El progreso se conserva entre partidas. Al cumplir una, llega otra.</p><ul class="missions">${save.missions.map(m => missionRow(m)).join("")}</ul><p>Misiones cumplidas: ${save.done}</p>`],
  trajes: ["Trajes", () => `<p>Los ganas al subir de licencia. Solo cambian el aspecto.</p><div class="suits">${COSTUMES.map(c => { const locked = save.fans < c.fans; return `<button data-go="suit-${c.id}" class="${save.costume === c.id ? "on" : ""}${locked ? " locked" : ""}" style="--tone:${c.color}"><canvas data-suit="${c.id}" width="48" height="56" aria-hidden="true"></canvas><strong>${c.name}</strong><span>${locked ? licenseOf(c.fans) : save.costume === c.id ? "Puesto" : "Ponértelo"}</span></button>`; }).join("")}</div>`],
  aliados: ["Aliados", () => `<p>Un compañero de clase acude cuando lo llamas con ${keyName("ally")}. Se recarga en ${CALL_TIME} s de combate.</p><div class="mates">${Object.entries(ALLIES).map(([id, m]) => { const locked = save.fans < m.fans; return `<button data-go="ally-${id}" class="${save.ally === id ? "on" : ""}${locked ? " locked" : ""}" aria-pressed="${save.ally === id}" style="--tone:${m.color}"><canvas data-ally="${id}" width="84" height="84" aria-hidden="true"></canvas><div><strong>${m.name}</strong><small>${locked ? `Llega con la licencia «${licenseOf(m.fans)}»` : m.tag}</small><span>${m.desc}</span></div></button>`; }).join("")}</div>`]
};
function baseScreen() {
  const next = LICENSES.find(l => l[0] > save.fans), from = LICENSES.filter(l => save.fans >= l[0]).pop()[0], hero = HEROES[STYLES[save.style].hero];
  return `<button class="close" data-go="home" aria-label="Cerrar">${Wt("cross")}</button><div class="base"><section class="idcard" style="--tone:${hero.color}"><small>ACADEMIA CÉNIT</small><canvas data-hero="${save.style}" width="88" height="64" aria-hidden="true"></canvas><h2 id="caption">${hero.name.toUpperCase()}</h2><strong>${licenseOf(save.fans)}</strong><p><b>N.º ${positionOf(save.fans)}</b> del ranking de héroes</p><div class="fanbar"><i style="width:${next ? (save.fans - from) / (next[0] - from) * 100 : 100}%"></i></div><p>${save.fans} seguidores${next ? ` · ${next[0]} para ${next[1]}` : ""}</p>${button("play", "SALIR A PATRULLAR", "play", true)}</section>
  <section class="desk"><nav class="tabs">${Object.entries(TABS).map(([id, [name]]) => `<button data-go="tab-${id}" class="${baseTab === id ? "on" : ""}" aria-pressed="${baseTab === id}">${name}</button>`).join("")}<p class="wallet cores">${Wt("core")} ${save.cores}</p></nav><div class="tab">${TABS[baseTab][1]()}</div></section></div>`;
}
function helpScreen() {
  const rows = isTouch ? [["Palanca", "Moverte"], ["Ataque", "Mantén pulsado para el combo o los disparos"], ["Especial", "Onda perforante"], ["Esquivar", "Impulso invulnerable. Atacar justo después embiste"], ["Pulso", "Empuja rivales y borra proyectiles"], ["Límite", "Más fuerza y velocidad. Suéltalo antes de agotarlo"], ["Aliado", "Llama a tu compañero de clase"], ["Definitiva", "Daño masivo al 100 % de carga"]]
    : [["W A S D", "Moverte"], ["Clic izq.", "Combo o disparo hacia el cursor", "X"], ["Clic der.", "Onda perforante", "Y"], ["Espacio", "Esquivar. Atacar justo después embiste", "A"], ["Q", "Pulso: empuja rivales y borra proyectiles", "B"], ["E", "Límite: más fuerza y velocidad mientras dure", "LB"], ["F", "Llama a tu compañero de clase", "RB"], ["R", "Definitiva al 100 % de carga", "RT"], ["Esc", "Pausa y lista de dones", "Start"]];
  return `<button class="close" data-go="close" aria-label="Cerrar">${Wt("cross")}</button><h2 id="caption">CONTROLES</h2><div class="rows">${rows.map(([k, v, p]) => `<div><kbd>${k}</kbd><span>${v}</span>${p ? `<kbd class="padkey">${p}</kbd>` : ""}</div>`).join("")}</div>
  <p><b>Límite:</b> si lo sueltas en la zona dorada de la barra, estalla. Si llega a cero, te hiere y te frena. <b>Esquiva perfecta:</b> atraviesa un ataque y tu próximo golpe será crítico. <b>Rango:</b> variar los golpes da más créditos y carga.</p><p>${isTouch ? "Apuntas solo al rival más cercano." : "Sin ratón: J ataca y K lanza el especial, con apuntado automático. La columna derecha es para mando."}</p>${button("close", "VOLVER", "back", true)}`;
}
const bars = v => `<i class="bars">${[.25, .5, .75, 1].map(n => `<s class="${v >= n - .01 ? "on" : ""}"></s>`).join("")}</i>`, yes = v => `<em>${v ? "Sí" : "No"}</em>`;
const OPTIONS = [["music", "Música", bars], ["sfx", "Efectos de sonido", bars], ["shake", "Temblor de cámara", bars], ["flashes", "Destellos en blanco", yes], ["cutins", "Planos de la definitiva", yes], ["buzz", "Vibración", yes], ["quality", "Calidad gráfica", v => `<em>${{ auto: "Automática", alta: "Alta", baja: "Baja" }[v]}</em>`]];
const optionsScreen = () => `<button class="close" data-go="close" aria-label="Cerrar">${Wt("cross")}</button><h2 id="caption">OPCIONES</h2><div class="options">${OPTIONS.map(([id, name, view]) => `<button data-go="opt-${id}"><strong>${name}</strong>${view(save.opts[id])}</button>`).join("")}</div>${button("close", "VOLVER", "back", true)}`;
function headline(s) {
  const hero = s.hero, rival = s.rival; if (s.won) return s.threat >= 3 ? [`${hero} tumba al Titán más feroz`, "Los expertos creían que era imposible en el nivel de amenaza " + s.threat + "."] : [`¡${hero} derriba al Titán!`, `La ciudad respira. ${rival} asegura que «solo le echó una mano».`];
  if (s.quit) return [`${hero} se retira a descansar`, "La Academia Cénit confirma que está bien y que volverá pronto."];
  if (s.room >= 11) return [`El Titán resiste… por ahora`, `${hero} llegó hasta la cima y se quedó a un paso.`];
  if (s.rescued >= 3) return [`Vecinos a salvo gracias a ${hero}`, `Rescató a ${s.rescued} personas antes de caer en la sala ${s.room}.`];
  if (s.duel) return [`${hero} conquista el Festival`, `Venció a ${rival}, pero La Marea pudo con su patrulla en la sala ${s.room}.`];
  if (s.room >= 6) return [`La Marea golpea el Distrito Neón`, `${hero} aguantó hasta la sala ${s.room}. «Volveré», promete.`];
  return [`Primeros pasos de ${hero}`, `Su patrulla terminó en la sala ${s.room}. Sus mentores ven talento.`];
}
function endScreen(won) {
  const s = summary, [title, text] = headline(s);
  return `<div class="ending"><article class="paper"><header><b>EL CÉNIT</b><span>Edición n.º ${save.runs}</span></header><canvas class="podium" data-hero="${won ? "won" : "lost"}" width="160" height="72" aria-hidden="true"></canvas><h2 id="caption">${title}</h2><p>${text}</p></article><div class="after"><h3 class="${won ? "party" : "fallen"}" aria-label="${won ? "Victoria" : "Derrota"}">${[...(won ? "¡VICTORIA!" : s.quit ? "RETIRADA" : "DERROTA")].map((l, i) => `<b aria-hidden="true" style="--i:${i}">${l}</b>`).join("")}</h3>
  <div class="stats"><div>${s.room}<small>SALA</small></div><div><b data-count="${s.kills}">${s.kills}</b><small>BAJAS</small></div><div>${Math.floor(s.time / 60)}:${pad2(Math.floor(s.time) % 60)}<small>TIEMPO</small></div><div class="gain"><b data-count="${s.cores}" data-pre="+">+${s.cores}</b><small>NÚCLEOS</small></div><div class="fame"><b data-count="${s.fans}" data-pre="+">+${s.fans}</b><small>SEGUIDORES</small></div></div>
  <p class="news">${[s.places[0] !== s.places[1] ? `Subes del puesto <b>${s.places[0]}</b> al <b>${s.places[1]}</b> del ranking.` : `Sigues en el puesto <b>${s.places[1]}</b> del ranking.`, s.license ? `Nueva licencia: <b>${s.license}</b>. Tienes un traje nuevo en la base.` : "", s.unlocked ? `Desbloqueaste el nivel de amenaza <b>${s.unlocked}</b>.` : ""].filter(Boolean).join(" ")}</p>
  <ul class="missions">${s.missions.map(m => missionRow(m, m.won)).join("")}</ul>
  <div class="stack">${button("play", "OTRA PATRULLA", "play", true)}${button("base", "IR A LA BASE", "base")}${button("home", "MENÚ PRINCIPAL", "back")}</div></div></div>`;
}
const SCREENS = { base: baseScreen, help: helpScreen, options: optionsScreen, crash: () => `<h2 id="caption">ALGO HA FALLADO</h2><p>El juego se detuvo por un error inesperado. Tu progreso está a salvo.</p><div class="stack">${save.run ? button("continue", "SEGUIR EN LA SALA " + (save.run.room + 1), "play", true) : ""}${button("home", "MENÚ PRINCIPAL", "back", !save.run)}</div>`, offer: offerScreen, won: () => endScreen(true), lost: () => endScreen(false), pause: () => `<small>Sala ${run.room} de ${ROUTE.length}</small><h2 id="caption">PAUSA</h2>${buildList(run)}<div class="stack">${button("resume", "CONTINUAR", "play", true)}${button("help", "CONTROLES", "pad")}${button("options", "OPCIONES", "tune")}${run.room > 1 ? button("home", "GUARDAR Y SALIR", "base") : ""}${button("quit", "TERMINAR PATRULLA", "back")}</div>` };
function show(next, keepFocus = false) {
  if (next === "help" || next === "options" && screen !== "options") helpFrom = screen;
  const focus = keepFocus && document.activeElement?.dataset?.go; screen = next;
  document.querySelector(".selected")?.classList.remove("selected"); document.activeElement?.blur(); resetInput();
  const side = next === "help" || next === "options", front = next === "home" || next === "base" || side && helpFrom !== "pause"; if (next === "home") homeMenu(); if (next === "base") dealMissions();
  ui.home.hidden = !front; ui.home.inert = next !== "home"; ui.level.hidden = front; ui.level.inert = next !== "playing";
  actionButton("pause").hidden = next !== "playing"; document.body.dataset.screen = next;
  ui.overlay.hidden = next === "playing" || next === "home"; ui.overlay.classList.toggle("still", keepFocus);
  const top = keepFocus ? ui.panel.scrollTop : 0; ui.panel.innerHTML = ui.overlay.hidden ? "" : `<div class="scroll">${SCREENS[next]()}</div>`;
  if (focus) ui.panel.querySelector(`[data-go="${focus}"]`)?.focus({ preventScroll: true }); ui.panel.scrollTop = top;
  if (ui.panel.querySelector("canvas[data-hero]")) doll.mount(); for (const el of ui.panel.querySelectorAll("canvas[data-suit]")) doll.stand(el, el.dataset.suit); for (const el of ui.panel.querySelectorAll("canvas[data-ally]")) doll.mate(el, el.dataset.ally); if (next === "offer") talk.start(); if (next === "won" || next === "lost") countUp();
  volumes(); Mt.music(next === "playing" || next === "offer");
}
/** La fila principal del menú cambia si hay una partida a medias */
function homeMenu() { yt("#start").innerHTML = save.run ? `${button("continue", "SEGUIR", "play", true)}${button("play", "NUEVA", "bolt")}` : button("play", "JUGAR", "play", true); yt("#start").classList.toggle("pair", !!save.run); }
function startRun(saved = null) {
  run = null; if (saved) try { run = Run.resume(saved); } catch (e) { console.warn("No se pudo recuperar la partida", e); }
  const back = !!run; run ??= new Run({ style: save.style, meta: save.levels, threat: save.threat, met: save.met, ally: save.ally }); if (!back) { save.run = null; store(); }
  look.hero = STYLES[run.style].hero; look.costume = save.costume; idle = true; hold = 0; cutTime = 0; held = []; cutin.hide(); savedRoom = run.room; lastStage = run.room + "enter"; summary = null; forgetHud();
  ui.level.dataset.zone = run.zone; skillEls[0].el.querySelector(".icon").outerHTML = Wt(STYLES[run.style].icon); const mate = skillEls[SKILLS.findIndex(s => s[0] === "ally")].el; mate.querySelector(".icon").outerHTML = Wt(ALLIES[run.ally].icon); mate.style.setProperty("--mate", ALLIES[run.ally].color); show("playing");
  notify(back ? "Sigues donde lo dejaste" : "¡Prepárate!", pad.on ? "Mueve la palanca o pulsa X" : isTouch ? "Mueve la palanca o pulsa Ataque" : "WASD para moverte, clic para atacar, Espacio para esquivar", 99); paintHud(); Mt.effect("power");
}
function finishRun(quit = false) {
  if (summary) return; const won = run.phase === "won", cores = Math.round(run.coresWon * (1 + run.threat * .2));
  const s = run.stats, fans = Math.round((run.room * 2 + s.rescued * 4 + s.topRank * 2 + s.duel * 15 + (won ? 40 : 0)) * (1 + run.threat * .15)), hero = STYLES[run.style].hero, was = save.fans; save.fans += fans; dealMissions();
  summary = { won, hero: HEROES[hero].name, rival: HEROES[run.rivalId].name, threat: run.threat, rescued: s.rescued, duel: s.duel, room: run.room, kills: run.kills, time: run.time, cores, quit, unlocked: 0, fans, places: [positionOf(was), positionOf(save.fans)], license: licenseOf(was) !== licenseOf(save.fans) ? licenseOf(save.fans) : "", missions: [] };
  summary.missions = save.missions.map(m => { const def = MISSIONS.find(x => x.id === m.id); m.n += s[def.key] || 0; const won = m.n >= def.goal; if (won) { save.cores += def.cores; save.done++; save.lately = [m.id, ...save.lately].slice(0, 5); } return { ...m, won }; }); save.missions = save.missions.filter((m, i) => !summary.missions[i].won); dealMissions(); if (s.duel) save.duel = true; save.run = null;
  save.cores += cores; save.runs++; save.best = Math.max(save.best, run.room); save.met = [...run.met];
  if (won) { save.wins++; if (run.threat === save.maxThreat && save.maxThreat < MAX_THREAT) summary.unlocked = ++save.maxThreat; }
  store();
}
function command(go) {
  switch (go) {
    case "sound": Mt.toggle(); paintSound(); volumes(); Mt.music(screen === "playing" || screen === "offer"); Mt.muted || Mt.effect("dash"); return;
    case "full": document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen().catch(() => { actionButton("full").hidden = true; }); return;
    case "play": return startRun();
    case "continue": return startRun(save.run);
    case "resume": return show("playing");
    case "home": case "base": case "help": case "options": return show(go);
    case "pause": if (!hold && cutTime <= 0) show("pause"); return;
    case "close": return show(helpFrom);
    case "quit": finishRun(true); return show("lost");
    case "leave": run.closeOffer(); return show("playing");
    case "threat-up": save.threat = Math.min(save.maxThreat, save.threat + 1); store(); return show("base", true);
    case "threat-down": save.threat = Math.max(0, save.threat - 1); store(); return show("base", true);
  }
  if (go.startsWith("tab-")) { baseTab = go.slice(4); return show("base", true); }
  if (go.startsWith("suit-")) { const c = COSTUMES.find(c => c.id === go.slice(5)); if (save.fans < c.fans) return synth.play("no"); save.costume = c.id; store(); synth.play("good"); return show("base", true); }
  if (go.startsWith("ally-")) { const id = go.slice(5); if (save.fans < ALLIES[id].fans) return synth.play("no"); save.ally = id; store(); synth.play("good"); return show("base", true); }
  if (go.startsWith("opt-")) { const id = go.slice(4), o = save.opts; if (typeof o[id] === "boolean") o[id] = !o[id]; else if (id === "quality") { o[id] = { auto: "alta", alta: "baja", baja: "auto" }[o[id]]; quality.reset(); } else o[id] = o[id] >= 1 ? 0 : Math.round((o[id] + .25) * 4) / 4; store(); volumes(); if (id === "sfx") { Mt.effect("dash"); synth.play("coin"); } if (id === "buzz") buzz(90); return show("options", true); }
  if (go === "style-prisma" && !save.duel) return synth.play("no");
  if (go.startsWith("style-")) { save.style = go.slice(6); store(); return show("base", true); }
  if (go.startsWith("buy-")) {
    const m = META.find(m => m.id === go.slice(4)), cost = m.costs[metaLevel(m.id)];
    if (cost === undefined || save.cores < cost) return synth.play("no");
    save.cores -= cost; save.levels[m.id] = metaLevel(m.id) + 1; store(); synth.play("good"); return show("base", true);
  }
  if (go.startsWith("pick") && screen === "offer") {
    const picked = ui.panel.querySelector(`[data-go=${go}]`), tone = picked?.style.getPropertyValue("--art") || picked?.style.getPropertyValue("--tone") || MINT;
    if (!run.choose(Number(go.slice(4)))) { wobble(picked, [{ transform: "translateX(-6px)" }, { transform: "translateX(6px)" }, { transform: "none" }], 200); return synth.play("no"); }
    save.met = [...run.met]; store(); synth.play("good"); if (run.phase === "playing") run.event("enter", run.hero, 0, 0, run.hero, { color: tone }); show(run.phase === "offer" ? "offer" : "playing"); if (run.phase !== "offer") paintHud();
  }
}
document.addEventListener("click", e => { const b = e.target.closest("[data-go]"); if (b) command(b.dataset.go); else if (e.target === ui.overlay && screen === "help") command("close"); });

/* ---------- Teclado, ratón y táctil ---------- */
const keys = new Set, taps = new Set, touches = new Map; let aimX = NaN, aimY = NaN, mouse = 0, stickId = -1, stickX = 0, stickY = 0;
const KEY_ACTION = { Space: "dash", KeyQ: "shock", KeyR: "ult", KeyE: "over", KeyF: "ally", KeyJ: "fire", KeyK: "special" };
function releaseStick() { stickX = stickY = 0; stickId = -1; ui.knob.style.transform = ""; ui.stick.classList.remove("active"); }
function resetInput() { touches.clear(); mouse = 0; keys.clear(); taps.clear(); aimX = aimY = NaN; releaseStick(); }
document.addEventListener("keydown", e => {
  const code = e.code; if (e.isTrusted) pad.on = false; if (e.metaKey || e.altKey || e.ctrlKey || code === "Tab") return;
  if (["Space", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "Enter"].includes(code)) e.preventDefault(); if (e.repeat) return;
  if (code === "KeyM") return command("sound"); if (code === "KeyF" && screen !== "playing" && !actionButton("full").hidden) return command("full");
  if (code === "Escape" || code === "KeyP") { const go = { help: "close", pause: "resume", options: "close", playing: "pause", base: "home" }[screen] || (screen === "offer" && run.offer.kind === "shop" ? "leave" : ""); if (go) command(go); return; }
  if (screen !== "playing") {
    const list = [...(screen === "home" ? ui.home : ui.panel).querySelectorAll("[data-go]:not(.close):not(:disabled)")], current = document.querySelector(".selected") || document.activeElement;
    if (code.startsWith("Arrow")) { const step = code === "ArrowUp" || code === "ArrowLeft" ? -1 : 1, at = list.indexOf(current); document.querySelector(".selected")?.classList.remove("selected"); const next = list[at < 0 ? (step > 0 ? 0 : list.length - 1) : (at + step + list.length) % list.length]; next?.classList.add("selected"); next?.focus({ preventScroll: false }); }
    else if (code === "Enter" || code === "Space") (current?.dataset?.go ? current : screen === "offer" ? null : ui.panel.querySelector(".primary") || list[0])?.click();
    else if (screen === "offer" && /^Digit[123]$/.test(code)) list[Number(code.slice(-1)) - 1]?.click();
    return;
  }
  if (code === "Enter" && document.activeElement?.matches("button")) return document.activeElement.click();
  keys.add(code); if (KEY_ACTION[code]) taps.add(KEY_ACTION[code]);
});
window.addEventListener("keyup", e => keys.delete(e.code));
const autoPause = () => { if (screen === "playing" && !idle) command("pause"); };
window.addEventListener("blur", autoPause); document.addEventListener("visibilitychange", () => { if (document.hidden) { autoPause(); ce.pause(); } else Mt.music(screen === "playing" || screen === "offer"); });
function point(e) { const b = ui.level.getBoundingClientRect(); aimX = (e.clientX - b.left) * 640 / b.width; aimY = (e.clientY - b.top) * 360 / b.height + 13; }
function moveStick(e) { const b = ui.stick.getBoundingClientRect(), x = e.clientX - b.left - b.width / 2, y = e.clientY - b.top - b.height / 2, reach = b.width * .34, far = Math.max(1, Math.hypot(x, y) / reach); stickX = x / far; stickY = y / far; ui.knob.style.transform = `translate(${stickX}px,${stickY}px)`; if (Math.hypot(x, y) < 4) stickX = stickY = 0; }
ui.level.oncontextmenu = e => e.preventDefault();
ui.level.addEventListener("pointerdown", e => {
  if (screen !== "playing") return;
  if (e.target.closest("#stick")) { stickId = e.pointerId; ui.stick.classList.add("active"); ui.stick.setPointerCapture(e.pointerId); return moveStick(e); }
  const skill = e.target.closest("[data-skill]");
  if (!skill && e.pointerType === "mouse") { point(e); mouse = e.buttons; if (e.button === 0 || e.button === 2) taps.add(e.button === 2 ? "special" : "fire"); return; }
  const id = skill?.dataset.skill || "fire"; aimX = aimY = NaN; touches.set(e.pointerId, id); taps.add(id);
});
window.addEventListener("pointermove", e => { if (screen === "playing") e.pointerId === stickId ? moveStick(e) : e.pointerType === "mouse" && !e.target.closest?.("button") && point(e); });
for (const type of ["pointerup", "pointercancel"]) window.addEventListener(type, e => { if (e.pointerType === "mouse") mouse = 0; touches.delete(e.pointerId); if (e.pointerId === stickId) releaseStick(); });
ui.level.addEventListener("mousedown", e => { if (mouse && e.buttons === 3) { mouse = e.buttons; taps.add(e.button === 2 ? "special" : "fire"); } });
window.addEventListener("mouseup", e => { if (mouse) mouse = e.buttons; });
function readInput() {
  const on = id => taps.has(id) || [...touches.values()].includes(id), axis = (a, b) => Number(keys.has(a) || keys.has(b)), auto = keys.has("KeyJ") || keys.has("KeyK"), size = Math.max(1, Math.hypot(stickX, stickY));
  const input = {
    mx: stickX / size || axis("KeyD", "ArrowRight") - axis("KeyA", "ArrowLeft"), my: stickY / size || axis("KeyS", "ArrowDown") - axis("KeyW", "ArrowUp"), ax: auto ? NaN : aimX, ay: auto ? NaN : aimY, over: taps.has("over"), ally: taps.has("ally"),
    dash: on("dash") || keys.has("Space"), fire: !!(mouse & 1) || on("fire") || keys.has("KeyJ"), special: !!(mouse & 2) || on("special") || keys.has("KeyK"), shock: on("shock") || keys.has("KeyQ"), ult: on("ult") || keys.has("KeyR")
  };
  if (pad.on) { input.mx ||= pad.mx; input.my ||= pad.my; for (const id of ["dash", "fire", "special", "shock", "ult"]) input[id] ||= pad.down.has(id); const aim = pad.ax || pad.ay, h = run.hero; input.ax = aim ? h.x + pad.ax * 90 : NaN; input.ay = aim ? h.y + pad.ay * 90 * Rt : NaN; }
  taps.clear(); return input;
}

/* ---------- Mando y vibración ---------- */
const pad = {
  on: false, was: [], wait: 0, mx: 0, my: 0, ax: 0, ay: 0, down: new Set, device: null,
  poll(dt) {
    let p = null; try { p = [...navigator.getGamepads()].find(p => p?.connected && p.buttons.length >= 10); } catch {} this.device = p; if (!p) { if (this.on) { this.on = false; this.down.clear(); this.mx = this.my = this.ax = this.ay = 0; } return; }
    const dead = (x, y) => { const d = Math.hypot(x, y); return d < .24 ? [0, 0] : [x / d * Math.min(1, (d - .24) / .66), y / d * Math.min(1, (d - .24) / .66)]; }, press = p.buttons.map(b => b.pressed || b.value > .5), hit = i => press[i] && !this.was[i];
    [this.mx, this.my] = dead(p.axes[0] || 0, p.axes[1] || 0); [this.ax, this.ay] = dead(p.axes[2] || 0, p.axes[3] || 0); if (press[14] || press[15]) this.mx = press[15] ? 1 : -1; if (press[12] || press[13]) this.my = press[13] ? 1 : -1;
    if (!this.on && (press.some(Boolean) || this.mx || this.my)) this.on = true; const key = code => document.dispatchEvent(new KeyboardEvent("keydown", { code })), map = { 0: "dash", 1: "shock", 2: "fire", 3: "special", 4: "over", 5: "ally", 6: "over", 7: "ult" };
    this.down.clear(); if (screen === "playing") { for (const i in map) if (press[i]) { this.down.add(map[i]); if (hit(i)) taps.add(map[i]); } if (hit(9) || hit(8)) key("Escape"); }
    else { this.wait -= dt; const far = Math.abs(this.mx) > .5 || Math.abs(this.my) > .5; if (!far) this.wait = 0; else if (this.wait <= 0) { this.wait = .22; key(Math.abs(this.my) >= Math.abs(this.mx) ? (this.my > 0 ? "ArrowDown" : "ArrowUp") : this.mx > 0 ? "ArrowRight" : "ArrowLeft"); } if (hit(0)) key("Enter"); if (hit(1) || hit(9)) key("Escape"); }
    this.was = press;
  }
};
function buzz(ms, power = .6) { if (!save.opts.buzz) return; try { if (pad.on) pad.device?.vibrationActuator?.playEffect("dual-rumble", { duration: ms, strongMagnitude: power, weakMagnitude: power * .7 }); else if (isTouch) navigator.vibrate?.(ms); } catch {} }
const EVENT_BUZZ = { hurt: [110, .8], ult: [260, 1], strain: [200, .9], guardbreak: [60, .5], counter: [70, .6], control: [120, .7], rage: [220, .8], yield: [260, 1], over: [60, .5] };

/* ---------- Un fotograma ---------- */
/** Sonido, vibración y sacudidas de los eventos que llegan a la pantalla */
function voice(events) {
  if (events.some(e => e.kind === "hurt" || e.kind === "strain")) wobble(hud.health, [{ transform: "translate(-6px,3px)", filter: "brightness(2)" }, { transform: "translate(6px,-3px)" }, { transform: "translate(-3px,1px)" }, { transform: "none" }]);
  for (const e of events) { if (EVENT_SAMPLE[e.kind] && e.src !== "burn") Mt.effect(EVENT_SAMPLE[e.kind]); if (EVENT_SOUND[e.kind]) synth.play(EVENT_SOUND[e.kind], e.n); if (EVENT_BUZZ[e.kind]) buzz(...EVENT_BUZZ[e.kind]); }
  return events;
}
function frame(dt) {
  pad.poll(dt); if (screen !== "playing") return;
  if (cutTime > 0) { readInput(); if ((cutTime -= dt) <= 0) cutin.hide(); return { game: run, events: cutTime <= 0 ? voice(held.splice(0)) : [], dt: 0 }; }   // el mundo se detiene durante el plano
  const input = readInput();
  if (idle && (input.mx || input.my || input.fire || input.special || input.dash || input.shock)) { idle = false; noticeTime = 0; ui.notice.hidden = true; }
  if (!idle && !hold) {
    run.step(dt, input); if (fresh("zone", run.zone)) ui.level.dataset.zone = run.zone; stageNotice();
    if (run.phase !== "playing") { hold = run.phase === "won" ? 1.3 : run.phase === "lost" ? .9 : .22; if (run.phase !== "offer") finishRun(); }
  } else if (hold && (hold -= dt) <= 0) { hold = 0; const end = run.phase; show(end); if (end === "won") Mt.effect("power"); return; }
  if (!idle && noticeTime > 0 && (noticeTime -= dt) <= 0) ui.notice.hidden = true;
  const events = run.events.splice(0); paintHud();
  if (save.opts.cutins && !reducedMotion.matches && events.some(e => e.kind === "ult")) { cutTime = .56; held = events; cutin.ult(STYLES[run.style].hero); synth.play("over"); return { game: run, events: [], dt: 0 }; }
  return { game: run, events: voice(events), dt };
}
/** Tres fallos seguidos al dibujar: se vuelve a un menú con la partida guardada a mano */
function crashed() { cutTime = 0; held = []; cutin.hide(); show("crash"); }
document.addEventListener("pointerdown", () => { try { synth.open(); } catch {} }, { once: true });
addEventListener("mousemove", e => { if (e.isTrusted && Math.abs(e.movementX) + Math.abs(e.movementY) > 3) pad.on = false; });
Promise.resolve().then(() => { for (const el of document.querySelectorAll("[data-late]")) el.outerHTML = Wt(el.dataset.late); homeMenu(); cover.start(); });
Promise.resolve().then(() => mountArena(frame));
