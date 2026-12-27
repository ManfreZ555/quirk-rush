// Pasa los dibujos de art/sprites/*.aseprite a las hojas PNG que lee el juego.
//   node tools/sprites.mjs [ruta del programa Aseprite] [carpeta de salida]
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

const root = fileURLToPath(new URL("..", import.meta.url));
const usual = ["C:/Program Files/Aseprite/Aseprite.exe", "C:/Program Files (x86)/Steam/steamapps/common/Aseprite/Aseprite.exe", "/Applications/Aseprite.app/Contents/MacOS/aseprite"];
const [app = process.env.ASEPRITE || usual.find(existsSync) || "aseprite", out = join(root, "godot/assets/sprites")] = process.argv.slice(2);

const run = (file, ...options) => {
  const r = spawnSync(app, ["--batch", join(root, "art/sprites", file), ...options], { encoding: "utf8" });
  if (r.error) throw new Error(`No encuentro Aseprite en «${app}». Escribe su ruta detrás de tools/sprites.mjs.`);
  if (r.status !== 0) throw new Error(`${file}: ${r.stderr || r.stdout}`);
  console.log(file);
};
const sheet = (png, columns) => ["--sheet", join(out, png), "--sheet-type", "rows", "--sheet-columns", String(columns)];

mkdirSync(join(out, "parts"), { recursive: true });
run("piezas.aseprite", "--save-as", join(out, "parts/{tag}.png"));   // un fotograma por traje
run("retratos.aseprite", ...sheet("portraits.png", 3));
run("explosiones.aseprite", ...sheet("blasts.png", 13));
run("publico.aseprite", ...sheet("crowd.png", 1));
run("iconos.aseprite", "--save-as", join(out, "icons.png"));
