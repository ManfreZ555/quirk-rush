// Junta la exportación web de Godot en un solo HTML que se abre con doble clic.
//   node tools/pack-godot-web.mjs [carpeta de la exportación] [archivo de salida]
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { gzipSync } from "node:zlib";
import { join } from "node:path";

const [from = "godot/build/web", to = "Quirk-Rush_v0.6.0.html"] = process.argv.slice(2);
const read = name => readFileSync(join(from, name));
const LOADED = /\.(wasm|pck)$|worklet\.js$/;   // lo que el motor pide por su cuenta al arrancar

const packed = readdirSync(from).filter(name => LOADED.test(name))
  .map(name => `<script type="text/plain" data-file="${name}">${gzipSync(read(name), { level: 9 }).toString("base64")}</script>`);

// Sirve los archivos incrustados donde el motor esperaría descargarlos
const bridge = `<script>
{
	const types = { wasm: "application/wasm", js: "text/javascript" }, blobs = {};
	const name = url => String(url && url.url || url).split("/").pop().split("?")[0];
	const open = file => blobs[file] ||= (async () => {
		const tag = document.querySelector('[data-file="' + file + '"]');
		const zipped = Uint8Array.from(atob(tag.textContent), c => c.charCodeAt(0));
		tag.remove();
		const bytes = await new Response(new Blob([zipped]).stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer();
		return new Blob([bytes], { type: types[file.split(".").pop()] || "application/octet-stream" });
	})();
	const has = file => file in blobs || document.querySelector('[data-file="' + file + '"]');
	const realFetch = window.fetch.bind(window);
	window.fetch = async (url, options) => has(name(url)) ? new Response(await open(name(url))) : realFetch(url, options);
	if (location.protocol === "file:" && navigator.serviceWorker) navigator.serviceWorker.getRegistration = async () => undefined;
	if (window.AudioWorklet) {
		const add = AudioWorklet.prototype.addModule;
		AudioWorklet.prototype.addModule = async function (url, options) {   // desde un archivo local solo se admiten direcciones data:
			return add.call(this, has(name(url)) ? "data:text/javascript," + encodeURIComponent(await (await open(name(url))).text()) : url, options);
		};
	}
}
</script>`;

const licenses = `<!--\n${readFileSync(new URL("../godot/LICENCIAS.txt", import.meta.url), "utf8").replaceAll("--", "- -")}-->`;
const icon = `<link rel="icon" href="data:image/png;base64,${read("index.icon.png").toString("base64")}">`;
const html = read("index.html").toString()
  .replace(/<link[^>]*rel="(icon|apple-touch-icon)"[^>]*>\s*/g, "")
  .replace("</head>", () => icon + "\n</head>")
  .replace("</html>", () => licenses + "\n</html>")
  .replace(/<script src="index\.js"><\/script>/, () => `${packed.join("\n")}\n${bridge}\n<script>${read("index.js").toString().replaceAll("</script", "<\\/script")}</script>`);
if (!html.includes("data-file=\"index.pck\"")) throw new Error("La exportación no tiene la forma esperada");
writeFileSync(to, html);
console.log(`${to}: ${(html.length / 1048576).toFixed(1)} MB`);
