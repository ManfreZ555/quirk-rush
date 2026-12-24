// Bot de equilibrio: juega N partidas sin gráficos y resume el resultado.
// Uso: node tools/bot.mjs [partidas] [reacción 0-1] [punos|canon|prisma] [cometa|farol|tinta|tictac]
import { readFileSync } from "node:fs";
const helpers = `const Rt=.62,ei=Math.PI*2,St=(X,W)=>Math.hypot(W.x-X.x,(W.y-X.y)/Rt),At=(X,W)=>Math.atan2((W.y-X.y)/Rt,W.x-X.x);function zt(X,W,K){return{x:X.x+Math.cos(W)*K,y:X.y+Math.sin(W)*K*Rt}}function Yt(X,W,K){X.x+=Math.cos(W)*K,X.y+=Math.sin(W)*K*Rt}function Ft(X){const W=Math.abs(X.x-320),K=Math.abs(X.y-198)/Rt,Z=92*Rt/54,k=Math.max(0,W+Z*K-(278+55*Z/Rt))/(1+Z*Z);X.x=320+Math.sign(X.x-320)*Math.min(278,W-k),X.y=198+Math.sign(X.y-198)*Math.min(109,(K-Z*k)*Rt)}`;
const { Run, St, At, zt, Ft, Rt } = new Function(helpers + readFileSync(new URL("../src/sim.js", import.meta.url), "utf8") + ";return{Run,St,At,zt,Ft,Rt}")();
const N = +process.argv[2] || 100, skill = +(process.argv[3] ?? .7);
const danger = (g, p) => {
  let d = 0;
  for (const t of g.tells) { if (t.kind === "spawn" || t.progress < .35) continue; if (t.kind === "line") { if (g.segDist(p, t, { x: t.tx, y: t.ty }) < t.r + 14) d += 2; } else if (St(p, t) < t.r + 6) d += 2; }
  for (const s of g.shots) if (s.kind === "enemy") for (const k of [.08, .2, .32]) if (St(p, { x: s.x + s.vx * k, y: s.y + s.vy * k }) < 20) d += 1;
  return d;
};
const total = {}, mates = ["cometa", "farol", "tinta", "tictac"], mate = mates.find(m => process.argv.includes(m)); let games = 0;
function play(style, meta, threat) {
  const g = new Run({ style, meta, threat, ally: mate || mates[games++ % 4] }); let think = 0, input = {}, roomT = [], last = 0;
  for (let f = 0; f < 60 * 1500 && !["won", "lost"].includes(g.phase); f++) {
    if (g.phase === "offer") { const o = g.offer; if (o.kind === "shop") { let ok = false; for (let i = 0; i < 3 && !ok; i++) if (!(o.choices[i].id === "med" && g.hero.hp > g.hero.maxHp - 30)) ok = g.choose(i); if (!ok) g.closeOffer(); } else g.choose(Math.floor(Math.random() * o.choices.length)); continue; }
    if (g.room !== last) { last = g.room; roomT.push(g.time); }
    if ((think -= 1) <= 0) {
      think = 7; const h = g.hero; input = { mx: 0, my: 0, ax: NaN, ay: NaN };
      const goto = p => { const a = At(h, p); input.mx = Math.cos(a); input.my = Math.sin(a) * Rt; };
      if (g.stage === "loot" && g.pickup) goto(g.pickup); else if (g.stage === "doors") goto(g.doors[f % 1 || 0]);
      else {
        const foe = [...g.enemies].sort((a, b) => St(h, a) - St(h, b))[0];
        const want = { punos: 40, canon: 170, prisma: 66 }[style], lost = g.civils.filter(c => c.state === "trapped").sort((a, b) => St(h, a) - St(h, b))[0];
        if (foe) { const d = St(h, foe); input.fire = d < { punos: 70, canon: 400, prisma: 104 }[style]; if (d > want) goto(foe); else if (d < want * .6 && style === "canon") goto(zt(h, At(foe, h), 60)); input.special = d < 250; input.shock = d < 85 && g.enemies.length > 1; input.ult = g.enemies.length > 2 || foe.boss; if (!h.over && h.limit > 70 && d < 160 && Math.random() < .3) input.over = true; }
        if (foe && g.call <= 0 && !g.helper && g.enemies.length > 1 - (foe.kind === "boss" || foe.kind === "rival")) input.ally = true;
        if (h.over && h.limit < 20 && Math.random() < skill) input.over = true;
        if (lost && (!foe || St(h, lost) < 160 || g.rescueTime < 25)) goto(lost);
        if (danger(g, h) && Math.random() < skill) { let best = 1e9, dir = 0; for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, p = zt(h, a, 70); Ft(p); const s = danger(g, p) + Math.random() * .4 + (St(p, { x: 320, y: 198 }) / 900); if (s < best) { best = s; dir = a; } } input.mx = Math.cos(dir); input.my = Math.sin(dir) * Rt; input.dash = Math.random() < .75; input.fire = false; }
      }
    }
    g.step(1 / 60, input); input.over = input.ally = false; g.events.length = 0; for (const k in g.stats) total[k] = (total[k] || 0);
    if (![g.hero.limit, g.flair, g.hero.x, g.hero.y, g.hero.hp].every(Number.isFinite)) throw Error("NaN");
  }
  if (!["won", "lost"].includes(g.phase)) throw Error(`atascado en sala ${g.room} ${g.stage} ${JSON.stringify(g.enemies.map(e => [e.kind, e.x, e.y, e.wait]))}`);
  for (const k in g.stats) total[k] += g.stats[k];
  roomT.push(g.time); return { rooms: roomT.slice(1).map((t, i) => t - roomT[i]), won: g.phase === "won", room: g.room, time: g.time, cores: g.coresWon, boons: g.boons.size, mods: g.perks.size, last: roomT.at(-1) - roomT.at(-2) };
}
const maxed = { vida: 5, fuerza: 5, reflejos: 1, segunda: 2, chispa: 2, contactos: 3, ahorros: 3 }, half = { vida: 2, fuerza: 2, reflejos: 1, segunda: 1 };
const only = process.argv[4];
for (const style of ["punos", "canon", "prisma"].filter(s => !only || s === only)) for (const [label, meta, threat] of [["base nueva", {}, 0], ["base media", half, 0], ["base máxima", maxed, 0], ["máxima amenaza 5", maxed, 5]]) {
  for (const k in total) total[k] = 0;
  const r = Array.from({ length: N }, () => play(style, meta, threat)), avg = k => (r.reduce((s, x) => s + x[k], 0) / N).toFixed(1), w = r.filter(x => x.won);
  console.log(style.padEnd(6), label.padEnd(17), `victorias ${(w.length / N * 100).toFixed(0).padStart(3)} %  sala media ${avg("room")}  tiempo ${avg("time")} s  núcleos ${avg("cores")}  dones ${avg("boons")}  módulos ${avg("mods")}  jefe ${w.length ? (w.reduce((s, x) => s + x.last, 0) / w.length).toFixed(0) : "-"} s`);
  if (process.argv.includes("--detalle")) console.log("       por partida:", Object.entries(total).map(([k, v]) => `${k} ${(v / N).toFixed(1)}`).join(" · "));
}
