/* Exporta el arte y el sonido de la versión web a archivos que Godot puede importar.
   Uso: node tools/export-godot.mjs   (necesita Playwright con Chromium)
   Los sprites de letras de src/art.js y src/rig.js salen como PNG editables. */
import { createRequire } from "node:module";
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
const { chromium } = createRequire(import.meta.url)("playwright");
const root = new URL("../", import.meta.url), out = fileURLToPath(new URL("godot/assets/", root));
const hook = "Promise.resolve().then(() => mountArena(frame));";
let html = readFileSync(new URL("Quirk-Rush_v0.5.0.html", root), "utf8");
if (!html.includes(hook)) throw Error("No encuentro el punto de enganche en el HTML");
html = html.replace(hook, "window.__x = s => eval(s);");
const browser = await chromium.launch(), page = await browser.newPage();
page.on("pageerror", e => { console.error(e); process.exitCode = 1; });
await page.route("http://quirk.local/", r => r.fulfill({ contentType: "text/html; charset=utf-8", body: html }));
await page.goto("http://quirk.local/"); await page.waitForFunction(() => window.__x); await page.evaluate(() => document.fonts.ready);
const save = (name, url) => { const file = out + name; mkdirSync(file.replace(/\/[^/]+$/, ""), { recursive: true }); writeFileSync(file, Buffer.from(url.split(",")[1], "base64")); console.log(name); };

const result = await page.evaluate(async () => {
  const x = window.__x, files = {}, make = (w, h) => { const c = Object.assign(document.createElement("canvas"), { width: w, height: h }), d = c.getContext("2d"); d.imageSmoothingEnabled = false; return [c, d]; };
  const ye = x("ye");
  // nombre de cada pieza en el código original → nombre legible
  const NAMES = { gi: "head_rush", xi: "scarf_knot", Fe: "", Le: "", Ti: "torso", Ci: "eyelids", $e: "muzzle", je: "spark",
    Mi: "drone_body", Oe: "drone_wing", Pi: "drone_flame", De: "gunner_leg", Li: "gunner_body", Fi: "gunner_antenna", Ri: "gunner_head", Oi: "gunner_pack", Di: "gunner_gun", wi: "gunner_arm",
    we: "brute_leg", Be: "brute_shoulder", ae: "elbow", Ie: "brute_fist", Ii: "brute_body", Gi: "brute_head", be: "boss_leg", Ne: "boss_shoulder", Ue: "boss_fist", Ui: "boss_body", Ge: "boss_horn", bi: "boss_head",
    GLOVE: "glove", GLOVE_BIG: "glove_big", GLOVE_UP: "glove_up", BOOT: "boot", BOOT_UP: "boot_up", BOMB_A: "bomb_body", BOMB_LEG: "bomb_leg", LASER_HEAD: "laser_head", LASER_LEGS: "laser_legs", KNOT: "ribbon",
    HEAD_PRISMA: "head_prisma", HEAD_SOMBRA: "head_sombra", HEAD_ESCUDO: "head_escudo", HEAD_TINTA: "head_tinta", HEAD_FAROL: "head_farol", HEAD_COMETA: "head_cometa", HEAD_TICTAC: "head_tictac" };
  const parts = Object.entries(NAMES).filter(([, n]) => n).map(([v, name]) => ({ name, part: x(v) }));
  // empaquetado sencillo por filas, igual en todas las hojas
  const W = 128; let cx = 1, cy = 1, row = 0; const regions = {};
  for (const { name, part } of [...parts].sort((a, b) => b.part.h - a.part.h || b.part.w - a.part.w)) { if (cx + part.w + 1 > W) { cx = 1; cy += row + 1; row = 0; } regions[name] = [cx, cy, part.w, part.h]; cx += part.w + 1; row = Math.max(row, part.h); }
  const H = cy + row + 1, suits = Object.keys(x("SUITS"));
  suits.forEach(suit => { const sheet = x("sheetOf")(suit); ["", "_elite", "_ice"].forEach((v, i) => { const [c, d] = make(W, H); for (const { name, part } of parts) { const [rx, ry, w, h] = regions[name]; d.drawImage(sheet, [0, 2, 3][i] * 2 * w, part.top, w, h, rx, ry, w, h); } files[`sprites/parts/${suit}${v}.png`] = c.toDataURL(); }); });
  // siluetas completas de los robots, para romperlos en trozos
  const kinds = ["drone", "gunner", "bomb", "laser", "brute", "boss"], [fc, fd] = make(128 * 3, 128 * kinds.length);
  kinds.forEach((kind, j) => [[false, 0], [true, 0], [false, 1]].forEach(([elite, frozen], i) => { const a = { kind, x: 0, y: 0, facing: 1, moving: false, attack: 0, elite, frozen, chill: 0, burnT: 0, raged: false }, v = x("visualOf")(a); x("compose")(a, v, .4, ""); fd.drawImage(v.canvas, i * 128, j * 128); })); files["sprites/foes.png"] = fc.toDataURL();
  // iconos de 16 × 16
  const icons = Object.keys(x("_t")), cols = 8, [ic, id] = make(cols * 16, Math.ceil(icons.length / cols) * 16);
  icons.forEach((name, i) => { id.save(); id.translate(i % cols * 16, Math.floor(i / cols) * 16); id.fillStyle = "#fff"; id.fill(new Path2D(x("_t")[name]), "evenodd"); id.restore(); });
  const px = id.getImageData(0, 0, ic.width, ic.height); for (let i = 3; i < px.data.length; i += 4) { px.data[i] = px.data[i] > 127 ? 255 : 0; px.data[i - 1] = px.data[i - 2] = px.data[i - 3] = 255; } id.putImageData(px, 0, 0); files["sprites/icons.png"] = ic.toDataURL();
  // retratos: quieto, hablando, parpadeando
  const faces = Object.keys(x("PORTRAITS")), [pc, pd] = make(120, 40 * faces.length);
  for (const [j, f] of faces.entries()) for (const [i, frame] of ["", "talk", "blink"].entries()) { const im = new Image; im.src = x("portrait")(f, frame); await im.decode(); pd.drawImage(im, i * 40, j * 40); } files["sprites/portraits.png"] = pc.toDataURL();
  // explosiones: cinco gamas × dos formas × trece cuadros
  const ramps = ["fogon", "nevada", "contrapeso", "gold", "red"], [bc, bd] = make(96 * 13, 84 * ramps.length * 2); ramps.forEach((r, j) => [0, 1].forEach(s => bd.drawImage(x("blastSheet")(r, s), 0, (j * 2 + s) * 84))); files["sprites/blasts.png"] = bc.toDataURL();
  // público del Festival
  const [tc] = make(640, 360); x("crowd")(tc.getContext("2d"), 0, false); const [cc, cd] = make(640, 152); x("crowdSheets").forEach((s, i) => cd.drawImage(s, 0, i * 76)); files["sprites/crowd.png"] = cc.toDataURL();
  // fondos: la arena con el filtro de cada zona, y la portada
  const css = getComputedStyle(document.documentElement), load = async name => { const im = new Image; im.src = css.getPropertyValue(name).match(/url\(["']?([^"')]+)/)[1]; await im.decode(); return im; };
  const arena = await load("--arena-image"), hero = await load("--hero-image"), filters = ["none", "hue-rotate(-62deg) saturate(1.15) brightness(.8)", "sepia(.45) hue-rotate(-38deg) saturate(1.9) brightness(.72) contrast(1.08)", "saturate(1.2) brightness(1.08) hue-rotate(10deg)"];
  filters.forEach((f, i) => { const [c, d] = make(1280, 720); d.imageSmoothingEnabled = true; d.imageSmoothingQuality = "high"; d.filter = f; d.drawImage(arena, 0, 0, 1280, 720); files[`backgrounds/zone_${i}.webp`] = c.toDataURL("image/webp", .92); });
  { const [c, d] = make(hero.naturalWidth, hero.naturalHeight); d.drawImage(hero, 0, 0); files["backgrounds/cover.webp"] = c.toDataURL("image/webp", .92); }
  { const im = document.querySelector("h1 img"), [c, d] = make(1232, 704); d.imageSmoothingEnabled = true; await im.decode(); d.drawImage(im, 0, 0, 1232, 704); const jp = new Image; jp.src = "data:image/svg+xml;base64," + btoa(unescape(encodeURIComponent(document.querySelector(".jp").outerHTML.replace("<svg", '<svg xmlns="http://www.w3.org/2000/svg" width="604" height="36" color="#ffda56"').replace(/class="jp"/, "")))); try { await jp.decode(); files["sprites/kana.png"] = (() => { const [k, kd] = make(604, 36); kd.drawImage(jp, 0, 0, 604, 36); return k.toDataURL(); })(); } catch { } files["sprites/logo.png"] = c.toDataURL(); }
  // efectos sintetizados → WAV
  const names = ["swing", "coin", "zap", "ice", "boom", "slam", "beam", "break", "good", "door", "blip", "over", "off", "strain", "ting", "counter", "block", "smoke", "rank", "crowd", "no"], synth = x("synth"), keep = { ctx: synth.ctx, out: synth.out, open: synth.open };
  for (const name of names) {
    const ctx = new OfflineAudioContext(1, 44100 * 2, 44100); synth.ctx = ctx; synth.out = ctx.createGain(); synth.out.connect(ctx.destination); synth.open = () => { }; synth.last = {}; synth.play(name, 0);
    const data = (await ctx.startRendering()).getChannelData(0); let peak = 0, end = 0; data.forEach((v, i) => { if (Math.abs(v) > peak) peak = Math.abs(v); if (Math.abs(v) > .0004) end = i; }); const n = Math.min(data.length, end + 400), gain = .89 / peak, buf = new ArrayBuffer(44 + n * 2), dv = new DataView(buf), str = (o, s) => [...s].forEach((c, i) => dv.setUint8(o + i, c.charCodeAt(0)));
    str(0, "RIFF"); dv.setUint32(4, 36 + n * 2, true); str(8, "WAVEfmt "); dv.setUint32(16, 16, true); dv.setUint16(20, 1, true); dv.setUint16(22, 1, true); dv.setUint32(24, 44100, true); dv.setUint32(28, 88200, true); dv.setUint16(32, 2, true); dv.setUint16(34, 16, true); str(36, "data"); dv.setUint32(40, n * 2, true);
    for (let i = 0; i < n; i++) dv.setInt16(44 + i * 2, Math.max(-1, Math.min(1, data[i] * gain * Math.min(1, (n - i) / 200))) * 32767, true);
    let s = ""; new Uint8Array(buf).forEach(b => s += String.fromCharCode(b)); files[`audio/${name}.wav`] = "data:audio/wav;base64," + btoa(s); (files.$gain ??= {})[name] = +(20 * Math.log10(peak / .89)).toFixed(1);
  }
  const si = x("si"); for (const k in si) files[`audio/${k === "music" ? "music" : "hit_" + k}.mp3`] = si[k];
  const info = { regions, suits, icons, faces, ramps, kinds, gain: files.$gain, sample: x("ni") }; delete files.$gain; return { files, info };
});
for (const [name, url] of Object.entries(result.files)) save(name, url);
// Las zonas del atlas y los volúmenes van en un script para que Godot los conozca con su tipo.
const { regions, suits, icons, faces, ramps, kinds, gain, sample } = result.info, names = list => list.map(n => `&"${n}"`).join(", "), db = v => (20 * Math.log10(v)).toFixed(1);
const map = (o, f) => Object.entries(o).map(([k, v]) => `\t&"${k}": ${f(v)},`).join("\n");
writeFileSync(out + "../scripts/view/atlas.gd", `class_name Atlas
extends RefCounted
## Dónde está cada pieza dentro de las hojas de sprites. Lo genera tools/export-godot.mjs.

const SUITS: Array[StringName] = [${names(suits)}]
const ICONS: Array[StringName] = [${names(icons)}]
const FACES: Array[StringName] = [${names(faces)}]
const BLASTS: Array[StringName] = [${names(ramps)}]
const FOES: Array[StringName] = [${names(kinds)}]

const PARTS: Dictionary[StringName, Rect2] = {
${map(regions, r => `Rect2(${r.join(", ")})`)}
}

## Volumen de cada sonido, en decibelios.
const GAIN: Dictionary[StringName, float] = {
${map(gain, v => v.toFixed(1))}
${map(Object.fromEntries(Object.entries(sample).map(([k, v]) => [k === "music" ? k : "hit_" + k, v])), db)}
}
`);
await browser.close();
