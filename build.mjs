// Une src/ con tu HTML original (logo, música, efectos y fuentes) en un solo archivo.
// Desde la v0.4.0 el juego dibuja en su propio lienzo: Phaser ya no hace falta y se retira.
// Uso: node build.mjs [original.html] [salida.html]
import { readFileSync, writeFileSync } from "node:fs";
const [, , from = "original/Quirk-Rush_v0.1.0.html", to = "Quirk-Rush_v0.5.0.html"] = process.argv;
let html = readFileSync(from, "utf8"); const src = n => readFileSync(new URL("src/" + n, import.meta.url), "utf8");
const swap = (a, b, text) => { const i = html.indexOf(a), j = html.indexOf(b, i); if (i < 0 || j < 0 || html.indexOf(a, i + 1) >= 0) throw Error("No encuentro un punto de unión único: " + a.slice(0, 50)); html = html.slice(0, i) + text + html.slice(j); };
const cut = (a, b, text) => { const i = html.indexOf(a), j = html.indexOf(b, i + a.length); if (i < 0 || j < 0) throw Error("No encuentro: " + a.slice(0, 50)); html = html.slice(0, i) + text + html.slice(j); };
const put = (a, text) => { if (html.split(a).length !== 2) throw Error("Marca no única: " + a.slice(0, 50)); html = html.replace(a, () => text); };
swap('const ii=[{id:"power"', "const si={music", "\n" + src("sim.js") + "\n");
swap('const pe=yt("#home")', "function fi(X){return X&&X.__esModule", "\n" + src("show.js") + "\n" + src("ui.js") + "\n");
swap("function mi(){", "const gi=ft(`", "");
swap("function Yi(X,W,K,Z,k,$,p,S,t){", "\n</script></body>", "\n" + ["art.js", "rig.js", "fx.js", "render.js"].map(src).join("\n"));
put("</style></head>", "\n" + src("extra.css") + "</style></head>");
put("<title>Quirk Rush — Demo</title>", `<title>Quirk Rush</title>\n  <meta name="claude:search" content="Quirk Rush, un roguelite de acción en pixel art y en español. El jugador avanza por once salas, elige puertas con recompensas, recibe dones de cuatro mentores, combina sinergias y se enfrenta al Titán. Academia de héroes, rival de clase, rescates, ranking, ciudad de neón, combate con teclado, ratón o pantalla táctil y mejoras permanentes entre partidas.">`);
put('<button class="action" data-go="help"><i data-icon="pad"></i>CONTROLES</button>', '<button class="action" data-go="base"><i data-icon="base"></i>BASE</button>\n          <div class="pair"><button class="action" data-go="help"><i data-icon="pad"></i>CONTROLES</button><button class="action" data-go="options"><i data-icon="tune"></i>OPCIONES</button></div>');
put('<button class="action primary" data-go="play"><i data-icon="play"></i>JUGAR</button>', '<div id="start"></div>');
put("V.0.1.0", "V.0.5.0");
cut("function fi(X){return X&&X.__esModule", 'pi={"#":"#0d0c22"', "const ");
// ilustraciones en AVIF 4:4:4: se ven igual y pesan ocho veces menos que el PNG
for (const name of ["hero", "arena"]) cut(`"${name}":"`, `"${name === "hero" ? "," : "}"}`, `"${name}":"` + readFileSync(new URL(`assets/${name}.avif`, import.meta.url)).toString("base64"));
put("{type:'image/png'}", "{type:'image/avif'}");
html = html.replace(/,url\(data:font\/woff;base64,[A-Za-z0-9+/=]+\) format\("woff"\)/g, "");   // basta con WOFF2
cut("<!--\nphaser\n", "Copyright 2023 The Soft Type Project", "<!--\nJersey 10\n");   // licencias de lo que ya no se incluye
put('<div id="wave"></div>', '<div id="purse"><i data-icon="coin"></i><b id="credits"></b><i data-icon="core"></i><b id="cores"></b><i id="lifeIcon" data-icon="revive"></i><b id="lives"></b></div>\n        <div id="tray"></div>\n        <div id="flair" hidden><b></b><span><i></i></span><small>RANGO</small></div>\n        <div id="wave"></div>');
put('<div id="boss" hidden>', '<div id="boss" hidden><span id="bossName"></span>');
// los iconos nuevos se registran en art.js, al final del módulo: se pintan entonces
put('document.querySelectorAll("[data-icon]").forEach(X=>X.innerHTML=Wt(X.dataset.icon));', 'Promise.resolve().then(()=>document.querySelectorAll("[data-icon]").forEach(X=>X.innerHTML=Wt(X.dataset.icon)));');
writeFileSync(to, html); console.log(to, (html.length / 1e6).toFixed(2) + " MB");
