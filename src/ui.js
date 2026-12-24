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
const save = { cores: 0, levels: {}, style: "punos", threat: 0, maxThreat: 0, met: [], runs: 0, wins: 0, best: 0 };
try {
  const old = JSON.parse(localStorage.getItem(SAVE_KEY) || "null");
  if (old && typeof old === "object") for (const k in save) if (typeof old[k] === typeof save[k]) save[k] = old[k];
  if (!old) save.wins = Number(localStorage.getItem("qr.wins")) || 0;   // victorias de la v0.1
  if (!STYLES[save.style]) save.style = "punos";
  save.threat = Math.min(save.threat, save.maxThreat);
} catch {}
const store = () => { try { localStorage.setItem(SAVE_KEY, JSON.stringify(save)); } catch {} };
const metaLevel = id => save.levels[id] || 0;

/* ---------- Sonidos sintetizados (se suman a los tuyos) ---------- */
const synth = {
  ctx: null, last: {},
  tone(type, from, to, time, volume, delay = 0) {
    const a = this.ctx, t = a.currentTime + delay, o = a.createOscillator(), g = a.createGain();
    o.type = type; o.frequency.setValueAtTime(from, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, to), t + time);
    g.gain.setValueAtTime(volume, t); g.gain.exponentialRampToValueAtTime(.0001, t + time); o.connect(g).connect(a.destination); o.start(t); o.stop(t + time);
  },
  noise(cut, time, volume) {
    const a = this.ctx, b = a.createBuffer(1, a.sampleRate * time, a.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length) ** 2;
    const s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain(); s.buffer = b; f.type = "lowpass"; f.frequency.value = cut; g.gain.value = volume; s.connect(f).connect(g).connect(a.destination); s.start();
  },
  play(name) {
    if (Mt.muted) return;
    try { this.ctx ??= new AudioContext; this.ctx.state === "suspended" && this.ctx.resume(); } catch { return; }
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
      case "no": this.tone("square", 180, 120, .14, .04); break;
    }
  }
};
const EVENT_SOUND = { swing: "swing", coin: "coin", core: "good", chain: "zap", zap: "zap", ice: "ice", frost: "ice", shatter: "ice", boom: "boom", slam: "slam", quake: "slam", beam: "beam", break: "break", door: "door", pickup: "good", revive: "good" };
const EVENT_SAMPLE = { hit: "impact", hurt: "impact", death: "impact", punch: "punch", dash: "dash", special: "dash", ult: "power", shock: "power", rage: "power" };

/* ---------- HUD ---------- */
const SKILLS = [["fire", "power", "Ataque", "Clic izq.", "attack"], ["special", "pierce", "Especial", "Clic der.", "special"], ["dash", "boots", "Esquivar", "Espacio", "dash"], ["shock", "storm", "Pulso", "Q", "shock"], ["ult", "charge", "Definitiva", "R", ""]];
yt("#skills").innerHTML = SKILLS.map(([id, icon, name, key]) => `<button data-skill="${id}" aria-label="${name}" title="${name} · ${key}">${Wt(icon)}<i></i><span></span><small>${isTouch ? name : key}</small></button>`).join("");
const skillEls = [...document.querySelectorAll("[data-skill]")].map(el => ({ el, shade: el.querySelector("i"), label: el.querySelector("span") }));

yt("#hud").append(banner);
for (const id of ["#life", "#enemyLife"]) { const g = document.createElement("i"); g.className = "ghost"; yt(id).before(g); }   // daño reciente
let run = null, screen = "home", helpFrom = "home", idle = true, hold = 0, noticeTime = 0, lastStage = "", trayKey = "", summary = null;
const setText = (el, text) => { if (el.textContent !== text) el.textContent = text; };
const pad = n => String(n).padStart(2, "0");
function paintHud() {
  const g = run, h = g.hero;
  setText(yt("#hp"), `${h.hp} / ${h.maxHp}`); yt("#life").parentNode.style.setProperty("--hp", h.hp / h.maxHp * 100 + "%"); ui.level.classList.toggle("low", h.hp <= h.maxHp * .28 && run.phase === "playing"); yt("#health").classList.toggle("danger", h.hp <= h.maxHp * .28);
  for (const [id, n] of [["#credits", g.credits], ["#cores", g.coresWon]]) { const el = yt(id); if (el.textContent !== String(n)) { if (n > Number(el.textContent)) wobble(el, [{ transform: "translateY(-.3em) scale(1.35)", color: "#fff" }, { transform: "none" }]); el.textContent = n; } } setText(yt("#lives"), h.lives ? "×" + h.lives : ""); yt("#lifeIcon").hidden = !h.lives;
  const room = `SALA ${pad(g.room)} / ${ROUTE.length}`, extra = g.stage === "fight" && g.type === "fight" ? ` · ${g.total - g.remaining}/${g.total}` : ` · ${ZONES[g.zone].name}`;
  if (ui.wave.textContent !== room + extra) { if (!ui.wave.textContent.startsWith(room)) wobble(ui.wave, [{ translate: "0 -190%" }, { translate: "0 12%" }, { translate: "0 0" }], 420); ui.wave.innerHTML = `${room}<span>${extra}</span>`; }
  const bar = g.stage === "fight" || g.stage === "enter" ? g.bossBar() : null; yt("#boss").hidden = !bar;
  if (bar) { setText(yt("#bossName"), bar.name); yt("#enemyLife").parentNode.style.setProperty("--hp", bar.ratio * 100 + "%"); }
  SKILLS.forEach(([id], i) => {
    const { el, shade, label } = skillEls[i]; let left = 0, text = "";
    if (id === "ult") { left = 1 - h.charge / 100; if (left > 0) text = Math.floor(h.charge) + "%"; }
    else if (id === "dash") { left = h.dashes ? 0 : h.cd.dash / h.maxCd.dash; if (left > 0) text = h.cd.dash.toFixed(1); }
    else if (id !== "fire") { left = h.cd[id] / h.maxCd[id]; if (left > 0) text = h.cd[id].toFixed(1); }
    if (label.textContent !== text) { if (!text) wobble(el, [{ transform: "translateY(-.5em) scale(1.16)", filter: "brightness(2.4)" }, { transform: "none", filter: "none" }], 320); else if (!label.textContent && id !== "ult") wobble(el, [{ transform: "translateY(.35em) scale(.9)" }, { transform: "none" }], 180); label.textContent = text; el.classList.toggle("cooling", !!text); }
    if (id === "ult") el.classList.toggle("ready", left <= 0);
    shade.style.height = Math.ceil(left * 100) + "%";
    if (id === "dash" && h.maxDashes > 1) setText(el.querySelector("small"), `${isTouch ? "Esquivar" : "Espacio"} ×${h.dashes}`);
  });
  const key = [...g.boons].join() + [...g.perks].join();
  if (key !== trayKey) {
    trayKey = key;
    ui.tray.innerHTML = [...g.boons].map(([id, tier]) => { const b = boonById[id], duo = b.slot === "duo", m = MENTORS[b.mentor]; return `<b style="--tone:${duo ? DUO.color : m.color}" title="${b.name}">${Wt(duo ? "core" : m.icon)}<s style="background:${duo ? DUO.color : RARITY[tier].color}"></s></b>`; }).join("") + [...g.perks].map(id => `<b style="--tone:#c4cdf0" title="${MODULES.find(m => m.id === id).name}">${Wt(id)}</b>`).join("");
    SKILLS.forEach(([, , , , slot], i) => { const b = [...g.boons.keys()].map(id => boonById[id]).find(b => slot && b.slot === slot); skillEls[i].el.style.setProperty("--tone", b ? MENTORS[b.mentor].color : ""); skillEls[i].el.classList.toggle("blessed", !!b); });
  }
}
function notify(title, text = "", time = 1.3, color = "") { ui.notice.innerHTML = `<strong${color ? ` style="color:${color}"` : ""}>${title}</strong>${text ? `<span>${text}</span>` : ""}`; ui.notice.hidden = false; ui.notice.classList.toggle("intro", time > 50); noticeTime = time; }
function stageNotice() {
  const key = run.room + run.stage; if (key === lastStage) return; lastStage = key;
  if (run.stage === "fight" && run.type === "boss") announce("TITÁN", "El coloso de la cima", "#ff3c60", 2300);
  else if (run.stage === "fight" && run.type === "elite") announce(run.bossName.toUpperCase(), "Rompe su armadura dorada para poder empujarlos", "#ffcf4a", 2500);
  else if (run.stage === "fight" && run.hard) notify("Sala de élite", "Rivales con armadura, mejor botín", 1.5, "#ffcf4a");
  else if (run.stage === "fight" && run.room === 5) announce(ZONES[1].name.toUpperCase(), "Cuidado con el suelo mojado de neón", "#ff5fd2", 2000);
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
function baseScreen() {
  const t = save.threat;
  return `<button class="close" data-go="home" aria-label="Cerrar">${Wt("cross")}</button><div class="base-head"><h2 id="caption">BASE</h2><p class="wallet cores">${Wt("core")} ${save.cores} núcleos</p><canvas data-hero="${save.style}" width="160" height="80" aria-hidden="true"></canvas></div>
  <div class="base"><section><h3>Estilo de combate</h3>${Object.entries(STYLES).map(([id, s]) => `<button data-go="style-${id}" class="pickstyle${save.style === id ? " on" : ""}" aria-pressed="${save.style === id}">${Wt(s.icon)}<div><strong>${s.name}</strong><span>${s.desc}</span></div></button>`).join("")}
  <h3>Nivel de amenaza</h3><div class="threat"><button data-go="threat-down" aria-label="Bajar amenaza"${t ? "" : " disabled"}>−</button><b>${t}</b><button data-go="threat-up" aria-label="Subir amenaza"${t < save.maxThreat ? "" : " disabled"}>+</button><span>${t ? `Rivales +${t * 20} % de vida y daño. Núcleos +${t * 20} %.` : save.maxThreat ? "Dificultad normal." : "Vence al Titán para desbloquear el nivel 1."}</span></div>${button("play", "EMPEZAR PARTIDA", "play", true)}</section>
  <section><h3>Mejoras permanentes</h3><div class="upgrades">${META.map(m => { const lv = metaLevel(m.id), cost = m.costs[lv]; return `<button data-go="buy-${m.id}" class="${cost === undefined ? "full" : save.cores < cost ? "poor" : ""}">${Wt(m.icon)}<div><strong>${m.name}<i>${m.costs.map((_, i) => `<s class="${i < lv ? "on" : ""}"></s>`).join("")}</i></strong><span>${m.desc}</span></div><em>${cost === undefined ? "MÁX." : Wt("core") + cost}</em></button>`; }).join("")}</div></section></div>`;
}
function helpScreen() {
  const rows = isTouch ? [["Palanca", "Moverte"], ["Ataque", "Mantén pulsado para el combo o los disparos"], ["Especial", "Onda perforante"], ["Esquivar", "Impulso invulnerable. Atacar justo después embiste"], ["Pulso", "Empuja rivales y borra proyectiles"], ["Definitiva", "Daño masivo al 100 % de carga"]] : [["W A S D", "Moverte"], ["Clic izq.", "Combo o disparo hacia el cursor"], ["Clic der.", "Onda perforante"], ["Espacio", "Esquivar. Atacar justo después embiste"], ["Q", "Pulso: empuja rivales y borra proyectiles"], ["R", "Definitiva al 100 % de carga"], ["Esc", "Pausa y lista de dones"]];
  return `<button class="close" data-go="close" aria-label="Cerrar">${Wt("cross")}</button><h2 id="caption">CONTROLES</h2><div class="rows">${rows.map(([k, v]) => `<div><kbd>${k}</kbd><span>${v}</span></div>`).join("")}</div>
  <p>Empuja a los rivales contra muros y columnas para dañarlos, y golpea los barriles para que exploten. ${isTouch ? "Apuntas solo al rival más cercano." : "Sin ratón: J ataca y K lanza el especial, con apuntado automático."}</p>${button("close", "VOLVER", "back", true)}`;
}
function endScreen(won) {
  const s = summary; return `<canvas class="podium" data-hero="${won ? "won" : "lost"}" width="160" height="68" aria-hidden="true"></canvas><small>${won ? "Titán derrotado" : s.quit ? "Partida abandonada" : "Caíste en la sala " + s.room}</small><h2 id="caption" class="${won ? "party" : "fallen"}" aria-label="${won ? "Victoria" : "Derrota"}">${[...(won ? "¡VICTORIA!" : "DERROTA")].map((l, i) => `<b aria-hidden="true" style="--i:${i}">${l}</b>`).join("")}</h2>
  <div class="stats"><div>${s.room}<small>SALA</small></div><div><b data-count="${s.kills}">${s.kills}</b><small>BAJAS</small></div><div>${Math.floor(s.time / 60)}:${pad(Math.floor(s.time) % 60)}<small>TIEMPO</small></div><div class="gain"><b data-count="${s.cores}" data-pre="+">+${s.cores}</b><small>NÚCLEOS</small></div></div>
  ${s.unlocked ? `<p>Desbloqueaste el nivel de amenaza ${s.unlocked}.</p>` : `<p>Tienes ${save.cores} núcleos. Gástalos en la base y vuelve más fuerte.</p>`}
  <div class="stack">${button("base", "IR A LA BASE", "base", true)}${button("play", "OTRA PARTIDA", "play")}${button("home", "MENÚ PRINCIPAL", "back")}</div>`;
}
const SCREENS = { base: baseScreen, help: helpScreen, offer: offerScreen, won: () => endScreen(true), lost: () => endScreen(false), pause: () => `<small>Sala ${run.room} de ${ROUTE.length}</small><h2 id="caption">PAUSA</h2>${buildList(run)}<div class="stack">${button("resume", "CONTINUAR", "play", true)}${button("help", "CONTROLES", "pad")}${button("quit", "ABANDONAR", "back")}</div>` };
function show(next, keepFocus = false) {
  if (next === "help") helpFrom = screen;
  const focus = keepFocus && document.activeElement?.dataset?.go; screen = next;
  document.querySelector(".selected")?.classList.remove("selected"); document.activeElement?.blur(); resetInput();
  const front = next === "home" || next === "base" || next === "help" && helpFrom !== "pause";
  ui.home.hidden = !front; ui.home.inert = next !== "home"; ui.level.hidden = front; ui.level.inert = next !== "playing";
  actionButton("pause").hidden = next !== "playing"; document.body.dataset.screen = next;
  ui.overlay.hidden = next === "playing" || next === "home"; ui.overlay.classList.toggle("still", keepFocus);
  const top = keepFocus ? ui.panel.scrollTop : 0; ui.panel.innerHTML = ui.overlay.hidden ? "" : `<div class="scroll">${SCREENS[next]()}</div>`;
  if (focus) ui.panel.querySelector(`[data-go="${focus}"]`)?.focus({ preventScroll: true }); ui.panel.scrollTop = top;
  if (ui.panel.querySelector("canvas[data-hero]")) doll.mount(); if (next === "offer") talk.start(); if (next === "won" || next === "lost") countUp();
  ce.volume = next === "offer" ? .12 : ni.music; Mt.music(next === "playing" || next === "offer");
}
function startRun() {
  run = new Run({ style: save.style, meta: save.levels, threat: save.threat, met: save.met }); idle = true; hold = 0; lastStage = run.room + "enter"; trayKey = "-"; summary = null;
  ui.level.dataset.zone = run.zone; show("playing");
  notify("¡Prepárate!", isTouch ? "Mueve la palanca o pulsa Ataque" : "WASD para moverte, clic para atacar, Espacio para esquivar", 99); paintHud(); Mt.effect("power");
}
function finishRun(quit = false) {
  if (summary) return; const won = run.phase === "won", cores = Math.round(run.coresWon * (1 + run.threat * .2));
  summary = { room: run.room, kills: run.kills, time: run.time, cores, quit, unlocked: 0 };
  save.cores += cores; save.runs++; save.best = Math.max(save.best, run.room); save.met = [...run.met];
  if (won) { save.wins++; if (run.threat === save.maxThreat && save.maxThreat < MAX_THREAT) summary.unlocked = ++save.maxThreat; }
  store();
}
function command(go) {
  switch (go) {
    case "sound": Mt.toggle(); paintSound(); Mt.music(screen === "playing" || screen === "offer"); Mt.muted || Mt.effect("dash"); return;
    case "full": document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen().catch(() => { actionButton("full").hidden = true; }); return;
    case "play": return startRun();
    case "resume": return show("playing");
    case "home": case "base": case "help": return show(go);
    case "pause": if (!hold) show("pause"); return;
    case "close": return show(helpFrom);
    case "quit": finishRun(true); return show("lost");
    case "leave": run.closeOffer(); return show("playing");
    case "threat-up": save.threat = Math.min(save.maxThreat, save.threat + 1); store(); return show("base", true);
    case "threat-down": save.threat = Math.max(0, save.threat - 1); store(); return show("base", true);
  }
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
const KEY_ACTION = { Space: "dash", KeyQ: "shock", KeyR: "ult", KeyJ: "fire", KeyK: "special" };
function releaseStick() { stickX = stickY = 0; stickId = -1; ui.knob.style.transform = ""; ui.stick.classList.remove("active"); }
function resetInput() { touches.clear(); mouse = 0; keys.clear(); taps.clear(); aimX = aimY = NaN; releaseStick(); }
document.addEventListener("keydown", e => {
  const code = e.code; if (e.metaKey || e.altKey || e.ctrlKey || code === "Tab") return;
  if (["Space", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "Enter"].includes(code)) e.preventDefault(); if (e.repeat) return;
  if (code === "KeyM") return command("sound"); if (code === "KeyF" && !actionButton("full").hidden) return command("full");
  if (code === "Escape" || code === "KeyP") { const go = { help: "close", pause: "resume", playing: "pause", base: "home" }[screen] || (screen === "offer" && run.offer.kind === "shop" ? "leave" : ""); if (go) command(go); return; }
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
    mx: stickX / size || axis("KeyD", "ArrowRight") - axis("KeyA", "ArrowLeft"), my: stickY / size || axis("KeyS", "ArrowDown") - axis("KeyW", "ArrowUp"), ax: auto ? NaN : aimX, ay: auto ? NaN : aimY,
    dash: on("dash") || keys.has("Space"), fire: !!(mouse & 1) || on("fire") || keys.has("KeyJ"), special: !!(mouse & 2) || on("special") || keys.has("KeyK"), shock: on("shock") || keys.has("KeyQ"), ult: on("ult") || keys.has("KeyR")
  };
  taps.clear(); return input;
}

/* ---------- Un fotograma ---------- */
function frame(dt) {
  if (screen !== "playing") return;
  const input = readInput();
  if (idle && (input.mx || input.my || input.fire || input.special || input.dash || input.shock)) { idle = false; noticeTime = 0; ui.notice.hidden = true; }
  if (!idle && !hold) {
    run.step(dt, input); ui.level.dataset.zone = run.zone; stageNotice();
    if (run.phase !== "playing") { hold = run.phase === "won" ? 1.3 : run.phase === "lost" ? .9 : .22; if (run.phase !== "offer") finishRun(); }
  } else if (hold && (hold -= dt) <= 0) { hold = 0; const end = run.phase; show(end); if (end === "won") Mt.effect("power"); return; }
  if (!idle && noticeTime > 0 && (noticeTime -= dt) <= 0) ui.notice.hidden = true;
  const events = run.events.splice(0);
  if (events.some(e => e.kind === "hurt")) wobble(yt("#health"), [{ transform: "translate(-6px,3px)", filter: "brightness(2)" }, { transform: "translate(6px,-3px)" }, { transform: "translate(-3px,1px)" }, { transform: "none" }]);
  for (const e of events) { if (EVENT_SAMPLE[e.kind] && e.src !== "burn") Mt.effect(EVENT_SAMPLE[e.kind]); if (EVENT_SOUND[e.kind]) synth.play(EVENT_SOUND[e.kind]); }
  paintHud(); return { game: run, events, dt };
}
document.addEventListener("pointerdown", () => { try { synth.ctx ??= new AudioContext; synth.ctx.resume(); } catch {} }, { once: true });
Promise.resolve().then(() => cover.start());
Promise.resolve().then(() => mountArena(frame));
