/* =====================================================================
   QUIRK RUSH · REGLAS DEL JUEGO
   Aquí vive todo lo que se puede equilibrar: mentores, dones, módulos,
   enemigos, salas, jefe y mejoras permanentes. No toca el DOM.
   Ayudas heredadas: Rt = achatamiento isométrico, St = distancia,
   At = ángulo, zt = punto a cierta distancia, Yt = mover, Ft = límites.
   ===================================================================== */
const pickOne = list => list[Math.floor(Math.random() * list.length)];
const shuffled = list => list.map(v => [Math.random(), v]).sort((a, b) => a[0] - b[0]).map(v => v[1]);

/* ---------- Rarezas ---------- */
const RARITY = [
  { name: "Común", color: "#c4cdf0", mul: 1 },
  { name: "Raro", color: "#4fb8ff", mul: 1.4 },
  { name: "Épico", color: "#cf86ff", mul: 1.85 },
  { name: "Legendario", color: "#ffb03a", mul: 2.4 }
];
const DUO = { name: "Sinergia", color: "#ff7ac8" };
const SLOT = { attack: "Ataque", special: "Especial", dash: "Esquive", shock: "Pulso", passive: "Pasiva", duo: "Sinergia" };

/* ---------- Mentores: el equivalente a los dioses ---------- */
const MENTORS = {
  centella: {
    name: "Doña Centella", tag: "Heroína n.º 7 · Electricidad", color: "#ffdd59", icon: "bolt",
    first: "Tejo rayos desde antes de que nacieras, criatura. Toma, abrígate con esto.",
    low: "¡Estás más apagado que mi tostadora! Ten, chispa de emergencia.",
    back: "¿Otra vez de vuelta? Bien. Los cables también se pelan antes de funcionar.",
    lines: ["Un rayo nunca pregunta por dónde: salta y ya.", "Si se juntan, mejor. Así con uno los saludas a todos.", "Endereza la espalda. La corriente entra por los pies.", "Este punto se llama «nudo de tormenta». No lo sueltes."]
  },
  fogon: {
    name: "Chef Fogón", tag: "Héroe n.º 12 · Fuego", color: "#ff7f3f", icon: "flame",
    first: "¡Bienvenido a mi cocina! Hoy el plato del día son robots a la brasa.",
    low: "Te sirvieron crudo, ¿eh? Vamos a subirte el fuego.",
    back: "Se te quemó la receta anterior. Mejor: ahora ya sabes a qué huele.",
    lines: ["Fuego lento, muchacho. Que sufran ellos.", "La paciencia es un ingrediente. El otro es muchísima gasolina.", "¡Sal, pimienta y quemaduras de tercer grado!", "Nunca abras el horno antes de tiempo. Excepto ahora."]
  },
  nevada: {
    name: "Nevada", tag: "Heroína n.º 9 · Hielo", color: "#8fdcff", icon: "snow",
    first: "Hola. Hablo poco. El frío hace el resto.",
    low: "Respira. Cuenta hasta tres. Yo los dejo quietos mientras.",
    back: "Te vi caer. Fue… lento. Casi bonito.",
    lines: ["Nadie apunta bien con los dedos congelados.", "La prisa es de ellos. La calma es tuya.", "Shhh. Escucha cómo crujen.", "Traje una bufanda de repuesto. Y esto."]
  },
  contrapeso: {
    name: "Contrapeso", tag: "Héroe retirado · Gravedad", color: "#c58bff", icon: "weight",
    first: "Treinta años moviendo grúas. Todo pesa, chico. Hasta el orgullo.",
    low: "Te veo cargado. Pásame ese peso y lánzaselo a ellos.",
    back: "Caer es solo gravedad. Levantarse es técnica.",
    lines: ["Los muros también pelean, si sabes presentarlos.", "Dobla las rodillas. Ahora dobla la azotea.", "Dame una palanca… no, mejor dame tu puño.", "Lo que sube, baja. Procura que baje encima de alguien."]
  }
};

/* ---------- Dones. base = valor Común; sube con la rareza ---------- */
const BOONS = [
  { id: "centella_attack", mentor: "centella", slot: "attack", name: "Nudillos voltaicos", base: 6, desc: v => `Tu ataque salta a 2 rivales cercanos por ${v} de daño.` },
  { id: "centella_special", mentor: "centella", slot: "special", name: "Lanza trueno", base: 16, desc: v => `El especial salta a 3 rivales por ${v} de daño.` },
  { id: "centella_dash", mentor: "centella", slot: "dash", name: "Paso de trueno", base: 20, desc: v => `Al esquivar cae un rayo donde estabas: ${v} de daño.` },
  { id: "centella_shock", mentor: "centella", slot: "shock", name: "Pulso estático", base: 15, desc: v => `Cada rival alcanzado por el pulso descarga ${v} de daño en otros 2.` },
  { id: "centella_passive", mentor: "centella", slot: "passive", name: "Sobretensión", base: 25, desc: v => `La definitiva se carga un ${v} % más rápido.` },

  { id: "fogon_attack", mentor: "fogon", slot: "attack", name: "Puño a la parrilla", base: 7, desc: v => `Tu ataque quema: ${v} de daño por segundo durante 3 s.` },
  { id: "fogon_special", mentor: "fogon", slot: "special", name: "Flambeado", base: 20, desc: v => `El especial explota en cada rival: ${v} de daño en área.` },
  { id: "fogon_dash", mentor: "fogon", slot: "dash", name: "Rastro ardiente", base: 16, desc: v => `Al esquivar dejas fuego en el suelo: ${v} de daño por segundo.` },
  { id: "fogon_shock", mentor: "fogon", slot: "shock", name: "Horno abierto", base: 12, desc: v => `El pulso quema: ${v} de daño por segundo durante 4 s.` },
  { id: "fogon_passive", mentor: "fogon", slot: "passive", name: "Punto de ebullición", base: 20, desc: v => `Los rivales quemados reciben un ${v} % más de daño.` },

  { id: "nevada_attack", mentor: "nevada", slot: "attack", name: "Golpe bajo cero", base: 15, desc: v => `Tu ataque enfría (ralentiza un 40 %) y hace un ${v} % más de daño.` },
  { id: "nevada_special", mentor: "nevada", slot: "special", name: "Témpano", base: .9, unit: "s", desc: v => `El especial congela durante ${v} s. A los jefes los enfría.` },
  { id: "nevada_dash", mentor: "nevada", slot: "dash", name: "Estela helada", base: 12, desc: v => `Al esquivar enfrías lo que atraviesas y causas ${v} de daño.` },
  { id: "nevada_shock", mentor: "nevada", slot: "shock", name: "Ventisca", base: 1.1, unit: "s", desc: v => `El pulso congela durante ${v} s. A los jefes los enfría.` },
  { id: "nevada_passive", mentor: "nevada", slot: "passive", name: "Sangre fría", base: 12, desc: v => `Recibes un ${v} % menos de daño.` },

  { id: "contrapeso_attack", mentor: "contrapeso", slot: "attack", name: "Mano pesada", base: 25, desc: v => `Tu ataque hace un ${v} % más de daño y empuja mucho más.` },
  { id: "contrapeso_special", mentor: "contrapeso", slot: "special", name: "Punto de colapso", base: 30, desc: v => `El especial atrae a los rivales cercanos y hace un ${v} % más de daño.` },
  { id: "contrapeso_dash", mentor: "contrapeso", slot: "dash", name: "Aterrizaje de grúa", base: 18, desc: v => `Al terminar de esquivar golpeas el suelo: ${v} de daño y empuje.` },
  { id: "contrapeso_shock", mentor: "contrapeso", slot: "shock", name: "Onda sísmica", base: 22, desc: v => `El pulso alcanza un 25 % más y el choque contra el muro suma ${v} de daño.` },
  { id: "contrapeso_passive", mentor: "contrapeso", slot: "passive", name: "Contra la pared", base: 16, desc: v => `Todos tus choques contra muros y columnas suman ${v} de daño.` }
];
const DUOS = [
  { id: "plasma", mentors: ["centella", "fogon"], slot: "duo", name: "Plasma", desc: () => "Tus rayos encadenados también queman: 8 de daño por segundo." },
  { id: "superconductor", mentors: ["centella", "nevada"], slot: "duo", name: "Superconductor", desc: () => "Contra rivales fríos los rayos hacen el doble y saltan una vez más." },
  { id: "volcan", mentors: ["fogon", "contrapeso"], slot: "duo", name: "Volcán", desc: () => "Los rivales quemados estallan al caer: 34 de daño en área." },
  { id: "rompehielos", mentors: ["nevada", "contrapeso"], slot: "duo", name: "Rompehielos", desc: () => "Chocar a un rival frío contra un muro lo hace añicos: triple daño en área." }
];
const boonById = Object.fromEntries([...BOONS, ...DUOS].map(b => [b.id, b]));
function boonValue(def, tier) {
  if (!def.base) return 1;
  const v = def.base * RARITY[tier].mul;
  return def.unit === "s" ? Math.round(v * 10) / 10 : Math.round(v);
}

/* ---------- Módulos del taller (las mejoras de la v0.1) ---------- */
const MODULES = [
  { id: "power", name: "Sobrecarga", desc: () => "Todos tus ataques infligen un 35 % más de daño." },
  { id: "speed", name: "Ráfaga", desc: () => "Tu ataque básico es un 40 % más rápido." },
  { id: "split", name: "Triple impacto", desc: s => s === "punos" ? "El remate del combo lanza tres ondas a distancia." : s === "prisma" ? "El remate hace brotar tres hileras de púas." : "Cada disparo lanza dos proyectiles extra con la mitad de daño." },
  { id: "pierce", name: "Perforación", style: "canon", desc: () => "El disparo atraviesa enemigos y causa un 20 % más de daño." },
  { id: "reach", name: "Brazo largo", style: "punos", icon: "fist", desc: () => "Tus golpes alcanzan un 35 % más lejos y hacen un 15 % más de daño." },
  { id: "heart", name: "Segundo aliento", desc: () => "Gana 30 de vida máxima y recupera la mitad de tu vida." },
  { id: "boots", name: "Paso fugaz", desc: () => "Muévete un 20 % más rápido y recupera la esquiva en la mitad de tiempo." },
  { id: "storm", name: "Onda expansiva", desc: () => "El pulso gana un 40 % de alcance y se recarga en 3 s." },
  { id: "charge", name: "Dínamo", desc: () => "La definitiva se carga un 60 % más rápido." },
  { id: "burst", name: "Divergencia", desc: () => "Tu especial lanza tres ondas perforantes en abanico." }
];

/* ---------- Estilos de combate ---------- */
const STYLES = {
  punos: { name: "Rush · Puños", icon: "fist", hero: "rush", desc: "Combo de tres golpes. El remate empuja y destruye balas, y aguantas un 15 % más." },
  canon: { name: "Rush · Cañón", icon: "pierce", hero: "rush", desc: "Disparos rápidos a distancia. Más seguro, pero con menos daño." },
  prisma: { name: "Prisma · Cristal", icon: "gem", hero: "prisma", desc: "Lanzas largas que atraviesan y púas que brotan del suelo.", lock: "Gana el combate del Festival para jugar como tu rival." }
};
/* Los dos alumnos de la Academia Cénit. El que no elijas será tu rival. */
const HEROES = {
  rush: { name: "Rush", color: "#19ffdc", start: ["No te contengas, Prisma.", "¿Lista? Porque yo no pienso frenar."], rage: "¡Aún me queda un poco más!", win: "Buen combate. Me has hecho sudar.", lose: "Arriba. Mañana entrenamos.", help: "¡Ni se te ocurra rendirte!" },
  prisma: { name: "Prisma", color: "#ff8be0", start: ["Hoy no vas a ser el primero de la clase, Rush.", "Si te contienes, me enfado."], rage: "Vale. Ahora voy en serio.", win: "Tch. Buen combate… esta vez.", lose: "Levántate. Así no vale ganar.", help: "¡Ni se te ocurra perder antes que conmigo!" }
};
/* ---------- Compañeros de clase: refuerzos que llamas en combate ---------- */
const CALL_TIME = 30;       // segundos de combate entre llamada y llamada
const ALLIES = {
  cometa: { name: "Cometa", tag: "Don: ráfagas", color: "#ff8f6b", icon: "kite", fans: 0, stay: 3.3, desc: "Tres ráfagas que empujan a los rivales y se llevan las balas.", lines: ["¡Viento a favor!", "¡Agárrate, que sopla!", "¡Pista libre!"] },
  farol: { name: "Farol", tag: "Don: luz cálida", color: "#ffc23d", icon: "lantern", fans: 90, stay: 6, desc: "Un círculo de luz que te cura, borra balas y quema a quien entra.", lines: ["Quédate a mi luz.", "Nadie se pierde en mi turno.", "Respira. Ya alumbro yo."] },
  tinta: { name: "Tinta", tag: "Don: tinta viva", color: "#f0552f", icon: "brush", fans: 240, stay: 3.4, desc: "Cuatro manchas que frenan a los rivales. Marcados, reciben un 20 % más de daño.", lines: ["Un trazo basta.", "Quietos. Estoy dibujando.", "Esto no se borra."] },
  tictac: { name: "Tictac", tag: "Don: pausa", color: "#e8b04a", icon: "clock", fans: 480, stay: 4.2, desc: "Detiene a los rivales y sus balas durante 3 s. A los jefes solo los frena.", lines: ["Tres segundos. Aprovéchalos.", "Llegas a tiempo. Ellos no.", "Tic… y tac."] }
};
const SWINGS = [
  { dmg: 18, cd: .24, reach: 58, half: 1.05, push: 70 },
  { dmg: 18, cd: .24, reach: 58, half: 1.05, push: 70 },
  { dmg: 36, cd: .42, reach: 68, half: 1.3, push: 330, heavy: true },
  { dmg: 30, cd: .3, reach: 82, half: .75, push: 190, heavy: true, lunge: true }
];

/* ---------- Mejoras permanentes de la Base ---------- */
const META = [
  { id: "vida", name: "Acondicionamiento", icon: "heart", costs: [20, 35, 55, 80, 110], desc: "+10 de vida máxima por nivel" },
  { id: "fuerza", name: "Fuerza bruta", icon: "power", costs: [25, 45, 70, 100, 140], desc: "+5 % de daño por nivel" },
  { id: "reflejos", name: "Doble esquiva", icon: "boots", costs: [90], desc: "Guarda una esquiva extra" },
  { id: "segunda", name: "Segunda oportunidad", icon: "revive", costs: [60, 150], desc: "Te levantas al caer, una vez por nivel" },
  { id: "chispa", name: "Chispa inicial", icon: "charge", costs: [25, 50], desc: "Empieza con +50 % de definitiva" },
  { id: "contactos", name: "Buenos contactos", icon: "up", costs: [40, 75, 120], desc: "Dones raros y épicos más frecuentes" },
  { id: "ahorros", name: "Ahorros", icon: "coin", costs: [20, 40, 65], desc: "+35 créditos al empezar" }
];
const MAX_THREAT = 5;

/* ---------- Licencia, seguidores, trajes y misiones ---------- */
const LICENSES = [[0, "Estudiante"], [90, "Licencia provisional"], [240, "Ayudante"], [480, "Profesional"], [850, "Élite"], [1400, "Leyenda"]];
const licenseOf = fans => LICENSES.filter(l => fans >= l[0]).pop()[1];
const positionOf = fans => Math.max(1, Math.round(300 * Math.exp(-fans / 300)));
const COSTUMES = [
  { id: "cenit", name: "Cénit", fans: 0, color: "#23f7d4" }, { id: "brasa", name: "Brasa", fans: 90, color: "#ff7a3d" }, { id: "neon", name: "Neón", fans: 240, color: "#ff5fd2" },
  { id: "nieve", name: "Nieve", fans: 480, color: "#9fd8ff" }, { id: "oro", name: "Oro", fans: 850, color: "#ffd034" }
];
const MISSIONS = [
  { id: "civil", key: "rescued", goal: 4, cores: 18, text: "Rescata a 4 civiles" },
  { id: "civil2", key: "rescued", goal: 10, cores: 40, text: "Rescata a 10 civiles" },
  { id: "esquiva", key: "dodges", goal: 10, cores: 16, text: "Haz 10 esquivas perfectas" },
  { id: "muro", key: "slams", goal: 40, cores: 16, text: "Estrella a 40 rivales contra muros o columnas" },
  { id: "limpia", key: "clean", goal: 3, cores: 22, text: "Despeja 3 salas sin recibir daño" },
  { id: "rango", key: "topRank", goal: 3, cores: 22, text: "Termina 3 salas con rango S" },
  { id: "control", key: "control", goal: 4, cores: 24, text: "Suelta el Límite 4 veces en la zona dorada" },
  { id: "barril", key: "barrels", goal: 8, cores: 14, text: "Revienta 8 barriles" },
  { id: "elite", key: "elites", goal: 6, cores: 20, text: "Vence a 6 rivales de élite" },
  { id: "duelo", key: "duel", goal: 1, cores: 25, text: "Gana el combate del Festival" },
  { id: "bajas", key: "kills", goal: 80, cores: 16, text: "Detén a 80 villanos y robots" },
  { id: "titan", key: "win", goal: 1, cores: 45, text: "Derrota al Titán" },
  { id: "escudo", key: "guards", goal: 5, cores: 18, text: "Rompe la guardia de 5 escuderos" }
];
const FLAIR = [{ at: 0, name: "D" }, { at: 18, name: "C", word: "¡BIEN!", color: "#8fdcff" }, { at: 40, name: "B", word: "¡GENIAL!", color: "#7dffb0" }, { at: 64, name: "A", word: "¡HEROICO!", color: "#ffb03a" }, { at: 87, name: "S", word: "¡LEYENDA!", color: "#ff5fd2" }];

/* ---------- Ruta y recompensas ---------- */
const ROUTE = ["fight", "fight", "fight", "elite", "shop", "fight", "duel", "fight", "fight", "shop", "boss"];
const ZONES = [
  { name: "Academia Cénit" },
  { name: "Distrito Neón" },
  { name: "Cima del Titán" },
  { name: "Festival de Héroes" }
];
const REWARDS = {
  module: { name: "Taller", icon: "gear", color: "#ff9f6b" },
  heart: { name: "Vitalidad", icon: "heart", color: "#ff5f80" },
  training: { name: "Entreno", icon: "up", color: "#7dffb0" },
  credits: { name: "Créditos", icon: "coin", color: "#ffd34c" },
  cores: { name: "Núcleos", icon: "core", color: "#a99bff" },
  shop: { name: "Tienda", icon: "shop", color: "#6fe3ff" },
  boss: { name: "Titán", icon: "skull", color: "#ff3c60" },
  duel: { name: "Festival", icon: "cup", color: "#ffd034" }
};
const rewardInfo = r => r.type === "boon" ? MENTORS[r.mentor] : REWARDS[r.type];

const FOES = {
  drone: { hp: 46, radius: 12, speed: 67, cost: 1, coins: 3 },
  gunner: { hp: 66, radius: 13, speed: 53, cost: 1.6, coins: 4 },
  bomb: { hp: 36, radius: 11, speed: 92, cost: 1.2, coins: 3 },
  laser: { hp: 90, radius: 13, speed: 34, cost: 2.2, coins: 5 },
  brute: { hp: 180, radius: 17, speed: 48, cost: 3.2, coins: 8 },
  sombra: { hp: 74, radius: 10, speed: 92, cost: 1.9, coins: 6 },    // villana de La Marea: aparece a tu espalda
  escudo: { hp: 140, radius: 14, speed: 42, cost: 2.7, coins: 8 },   // villano de La Marea: bloquea de frente
  rival: { hp: 2700, radius: 11, speed: 112, cost: 0, coins: 30 },
  boss: { hp: 7000, radius: 26, speed: 0, cost: 0, coins: 0 }
};
const SPAWNS = [{ x: 166, y: 110 }, { x: 564, y: 223 }, { x: 165, y: 283 }, { x: 475, y: 107 }, { x: 72, y: 184 }, { x: 477, y: 282 }, { x: 320, y: 103 }, { x: 321, y: 292 }];
const DOOR_X = { 1: [320], 2: [162, 478], 3: [162, 320, 478] };
const PILLARS = [[], [[200, 172], [440, 226]], [[176, 200], [464, 200]], [[320, 158], [226, 252], [414, 252]], [[214, 150], [426, 150], [214, 250], [426, 250]]];
const BARRELS = [[120, 146], [520, 146], [120, 252], [520, 252], [320, 116], [255, 200], [385, 200]];

const CIVIL_SPOTS = [[96, 184], [544, 184], [150, 270], [490, 270], [320, 128], [210, 122], [430, 122]];
function buildPacks(room, hard) {
  const pool = room === 1 ? ["drone"] : room === 2 ? ["drone", "drone", "gunner"] : room === 3 ? ["drone", "gunner", "bomb", "brute"] : room < 6 ? ["drone", "gunner", "bomb", "laser", "brute"] : ["drone", "gunner", "bomb", "laser", "brute", "sombra", "sombra", "escudo", "escudo"];
  const cap = { drone: 5, gunner: 3, bomb: 3, laser: 2, brute: room > 6 ? 2 : 1, sombra: 2, escudo: room > 7 ? 2 : 1 };
  const packs = [];
  for (let n = room < 3 ? 2 : room < 7 ? 3 : 4; n > 0; n--) {
    let left = (3 + room * .6) * (hard ? 1.1 : 1);
    const pack = [], count = {};
    while (pack.length < 7) {
      const fits = pool.filter(k => FOES[k].cost <= left + .25 && (count[k] || 0) < cap[k]);
      if (!fits.length) break;
      const kind = pickOne(fits);
      count[kind] = (count[kind] || 0) + 1; left -= FOES[kind].cost; pack.push({ kind });
    }
    if (hard) pack.sort((a, b) => FOES[b.kind].cost - FOES[a.kind].cost)[0].elite = true;
    packs.push(pack);
  }
  return packs;
}
const MINIBOSSES = [
  { name: "MARTILLOS GEMELOS", packs: [[{ kind: "brute", elite: true, boss: true }, { kind: "brute", elite: true, boss: true }], [{ kind: "drone" }, { kind: "bomb" }, { kind: "bomb" }]] },
  { name: "OJOS DEL DISTRITO", packs: [[{ kind: "laser", elite: true, boss: true }, { kind: "laser", elite: true, boss: true }, { kind: "bomb" }, { kind: "bomb" }], [{ kind: "drone" }, { kind: "drone" }, { kind: "gunner" }]] }
];

/* =====================================================================
   UNA PARTIDA
   ===================================================================== */
class Run {
  phase = "playing";          // playing · offer · won · lost
  stage = "enter";            // enter · fight · loot · doors · exit
  room = 0; time = 0; roomTime = 0; stageTime = 0; kills = 0; credits = 0; coresWon = 0;
  enemies = []; shots = []; tells = []; zones = []; props = []; timers = []; events = [];
  doors = []; pickup = null; offers = [];
  perks = new Set; boons = new Map;
  freeze = 0; slow = 0; fireCd = 0; combo = 0; comboTime = 0; dashDir = 0; dashGap = 0; fade = 1;
  civils = []; rescueTime = 0; rescueSeen = 0; flair = 0; rank = 0; flairKeys = []; guest = null; helped = false;
  stats = { rescued: 0, dodges: 0, slams: 0, clean: 0, topRank: 0, control: 0, barrels: 0, elites: 0, duel: 0, kills: 0, win: 0, guards: 0, calls: 0 };
  buffer = { dash: 0, special: 0, shock: 0, ult: 0, over: 0, ally: 0 };
  helper = null; call = 0; halo = null; stasis = 0;   // refuerzo en pantalla, espera para llamar, círculo de luz y tiempo detenido

  constructor({ style = "punos", meta = {}, threat = 0, met = [], ally = "cometa" } = {}) {
    this.ally = ALLIES[ally] ? ally : "cometa";
    const lvl = id => meta[id] || 0;
    this.style = style; this.meta = meta; this.threat = threat; this.met = new Set(met);
    this.strength = lvl("fuerza") * .05;
    this.luck = lvl("contactos");
    this.credits = lvl("ahorros") * 35;
    const hp = 100 + lvl("vida") * 10, dashes = 1 + lvl("reflejos");
    this.hero = {
      kind: "hero", x: 320, y: 262, facing: 1, hp, maxHp: hp, attack: 0, moving: false, flash: false, hurtTime: 0, invuln: 0,
      dashing: 0, sinceDash: 9, dashes, maxDashes: dashes, charge: Math.min(100, lvl("chispa") * 50), lives: lvl("segunda"), limit: 60, over: false, strain: 0, counter: 0, dodged: false, push: 0, pushDir: 0, radius: 9,
      cd: { special: 0, shock: 0, dash: 0 }, maxCd: { special: 3, shock: 5, dash: .85 }
    };
    this.enterRoom({ type: "fight", reward: { type: "boon", mentor: pickOne(Object.keys(MENTORS)) } });
  }

  /* ---------- utilidades ---------- */
  event(kind, at, r = 0, n = 0, to = at, extra) { this.events.push({ kind, x: at.x, y: at.y, tx: to.x, ty: to.y, r, n, ...extra }); }
  after(t, run) { this.timers.push({ t, run }); }
  has(id) { return this.boons.has(id); }
  get rivalId() { return STYLES[this.style].hero === "prisma" ? "rush" : "prisma"; }
  bubble(who, text, t = 2.2) { this.event("bubble", who, 0, 0, who, { text, who, t }); }
  /** Guarda la partida al entrar en una sala, para poder continuarla otro día. */
  snapshot() {
    const h = this.hero; return { v: 1, ally: this.ally, call: this.call, style: this.style, threat: this.threat, meta: this.meta, met: [...this.met], door: { ...this.door, age: 0 }, room: this.room - 1, credits: this.credits, coresWon: this.coresWon, boons: [...this.boons], perks: [...this.perks], time: this.time, kills: this.kills, stats: this.stats, rescueSeen: this.rescueSeen, hero: { hp: h.hp, maxHp: h.maxHp, lives: h.lives, charge: h.charge, limit: h.limit } };
  }
  static resume(s) {
    const r = new Run(s); Object.assign(r, { credits: s.credits, coresWon: s.coresWon, time: s.time, kills: s.kills, room: s.room, call: s.call || 0, rescueSeen: s.rescueSeen, boons: new Map(s.boons.filter(b => boonById[b[0]])), perks: new Set(s.perks) }); Object.assign(r.stats, s.stats); Object.assign(r.hero, s.hero);
    if (r.perks.has("boots")) r.hero.maxCd.dash *= .5; if (r.perks.has("storm")) r.hero.maxCd.shock = 3; r.events = []; r.enterRoom(s.door); return r;
  }
  val(id) { const b = this.boons.get(id); return b === undefined ? 0 : boonValue(boonById[id], b); }
  get zone() { return this.type === "boss" ? 2 : this.type === "duel" ? 3 : this.room >= 5 ? 1 : 0; }
  get foeDamage() { return (1.25 + (this.room - 1) * .075) * (1 + this.threat * .2); }
  bossBar() {
    if (!this.bossName) return null;
    const all = this.enemies.filter(e => e.boss), hp = all.reduce((s, e) => s + e.hp + e.armor, 0);
    this.bossMax = Math.max(this.bossMax || 1, hp);
    return { name: this.bossName, ratio: all.length || this.stage !== "fight" || this.roomTime > 2 ? hp / this.bossMax : 1 };
  }
  mentorOwned(m) { return [...this.boons.keys()].some(id => boonById[id].mentor === m); }

  /* ---------- salas ---------- */
  enterRoom(door) {
    this.room++;
    this.door = door; this.reward = door.reward; this.hard = !!door.hard; this.type = door.type;
    this.stage = "enter"; this.stageTime = 0; this.roomTime = 0; this.fade = 1;
    this.enemies = []; this.shots = []; this.tells = []; this.zones = []; this.timers = []; this.doors = []; this.pickup = null; this.props = []; this.corpse = null; this.civils = []; this.guest = null; this.helper = this.halo = null; this.stasis = 0; this.roomHurt = false; this.rescue = !!door.rescue;
    this.pack = 0; this.packs = []; this.bossName = ""; this.bossMax = 1; this.hazard = 0;
    const h = this.hero;
    Object.assign(h, { x: 320, y: this.room === 1 ? 225 : 286, invuln: .6, dashing: 0, attack: 0, hurtTime: 0, dashes: h.maxDashes, push: 0, over: false, strain: 0, counter: 0, limit: Math.max(60, h.limit) });
    h.cd = { special: 0, shock: 0, dash: 0 };
    if (this.type === "fight") {
      this.packs = buildPacks(this.room, this.hard);
      if (this.room > 1) {
        const pillars = pickOne(PILLARS);
        this.props = pillars.map(([x, y]) => ({ kind: "pillar", x, y, r: 15 }));
        for (const [x, y] of shuffled(BARRELS).filter(([x, y]) => pillars.every(p => St({ x, y }, { x: p[0], y: p[1] }) > 48)).slice(0, 1 + Math.floor(Math.random() * 3)))
          this.props.push({ kind: "barrel", x, y, r: 10, fuse: 0 });
      }
      if (this.rescue) {
        this.rescueSeen++; this.rescueTime = 48; this.packs = this.packs.slice(0, 2);
        const free = shuffled(CIVIL_SPOTS).filter(([x, y]) => this.props.every(p => St(p, { x, y }) > 44));
        this.civils = free.slice(0, 3).map(([x, y], i) => ({ kind: "civil", x, y, look: (i + this.room) % 4, state: "trapped", p: 0, facing: x < 320 ? 1 : -1, radius: 8 }));
      } else if (this.room >= 6 && Math.random() < .45) this.hazard = 3;
    } else if (this.type === "elite") {
      const mini = pickOne(MINIBOSSES);
      this.bossName = mini.name; this.packs = mini.packs;
      this.props = [[130, 146], [510, 252]].map(([x, y]) => ({ kind: "barrel", x, y, r: 10, fuse: 0 }));
    } else if (this.type === "duel") {
      this.bossName = HEROES[this.rivalId].name.toUpperCase(); this.packs = [[{ kind: "rival", boss: true }]];
    } else if (this.type === "boss") {
      this.bossName = "TITÁN"; this.packs = [[{ kind: "boss", boss: true }]];
    }
    this.remaining = this.total = this.packs.flat().length;
  }
  nextPack() {
    const pack = this.packs[this.pack++], shift = (2 * this.pack + this.room) % SPAWNS.length;
    const spots = SPAWNS.slice(shift).concat(SPAWNS.slice(0, shift)).sort((a, b) => +(St(a, this.hero) < 104) - +(St(b, this.hero) < 104));
    pack.forEach((spec, i) => this.spawn(spec, spec.kind === "boss" || spec.kind === "rival" ? { x: 320, y: 138 } : spots[i], .9 + i * .12));
  }
  spawn(spec, at, delay) {
    const base = FOES[spec.kind], grow = (spec.kind === "boss" || spec.kind === "rival" ? 1 : 1 + (this.room - 1) * .19) * (1 + this.threat * .2);
    const hp = Math.round(base.hp * grow * (spec.boss && spec.kind !== "boss" && spec.kind !== "rival" ? 1.7 : 1));
    this.warn("spawn", null, at, base.radius + 7, delay, () => {
      this.enemies.push({
        x: at.x, y: at.y, kind: spec.kind, elite: !!spec.elite, boss: !!spec.boss, hp, maxHp: hp,
        armor: spec.elite ? Math.round(hp * .5) : 0, maxArmor: spec.elite ? Math.round(hp * .5) : 0,
        speed: base.speed * (1 + this.room * .02) * (1 + this.threat * .05), radius: base.radius, facing: at.x < this.hero.x ? 1 : -1,
        attack: 0, moving: false, flash: false, flashTime: 0, wait: spec.kind === "boss" ? 1.5 : .18, pattern: 0, rush: 0, direction: 0, knockback: 0,
        burnT: 0, burnDps: 0, burnTick: 0, chill: 0, frozen: 0, stun: 0, slam: 0, raged: false, summoned: !!spec.summoned,
        guard: spec.kind === "escudo" ? 70 : 0, open: 0, look: At(at, this.hero), evade: 1, slip: 0, dashing: 0, hurtTime: 0, anim: null, rushDmg: 18
      });
      const e = this.enemies[this.enemies.length - 1]; if (e.kind === "rival") { e.id = this.rivalId; e.wait = 1.5; this.bubble(e, pickOne(HEROES[e.id].start), 2.6); }
      this.event("spawn", at, base.radius);
    });
  }
  clearRoom() {
    this.tells = []; this.shots = this.shots.filter(s => s.kind !== "enemy"); this.zones = this.zones.filter(z => !z.hostile); this.timers = [];
    this.coresWon += this.type === "boss" ? 40 : this.type === "elite" || this.type === "duel" ? 9 : 4;
    this.hero.over = false; if (!this.roomHurt) { this.stats.clean++; if (this.type !== "boss") { this.credits += 6; this.event("perfect", this.hero, 0, 6); } }
    if (this.rank === 4) this.stats.topRank++; if (this.rank >= 3 && this.type !== "boss") { const n = this.rank === 4 ? 14 : 8; this.credits += n; this.event("coin", this.hero, 0, n); }
    if (this.type === "boss") { this.stats.win = 1; this.phase = "won"; return; }
    this.slow = .5; this.heal(5);
    this.stage = "loot"; this.stageTime = 0;
    const spot = St(this.hero, { x: 320, y: 205 }) < 50 ? { x: 320, y: 145 } : { x: 320, y: 205 };
    this.pickup = { ...spot, ...rewardInfo(this.reward), reward: this.reward };
    this.event("clear", this.hero);
  }
  openDoors() {
    this.stage = "doors"; this.stageTime = 0;
    const type = ROUTE[this.room], deck = [];
    if (type === "boss" || type === "shop" || type === "duel") deck.push({ type, reward: { type } });
    else {
      const mentors = shuffled(Object.keys(MENTORS)).map(mentor => ({ type: "boon", mentor }));
      if (type === "elite") deck.push(...mentors.slice(0, 2).map(reward => ({ type, reward, hard: true })));
      else {
        const others = shuffled(["module", "module", "heart", "training", "credits", "cores"].filter(t => t !== "training" || this.boons.size > 1)).filter((t, i, a) => a.indexOf(t) === i);
        const three = Math.random() < .6;
        const list = [mentors[0], Math.random() < .55 ? mentors[1] : { type: others.pop() }];
        if (three) list.push({ type: others.pop() });
        deck.push(...shuffled(list).map(reward => ({ type, reward, hard: false })));
        const rescue = !this.rescueSeen && this.room >= 2 || Math.random() < .3 ? pickOne(deck) : null; if (rescue) rescue.rescue = true;
        if (this.room > 1 && Math.random() < .5) { const d = pickOne(deck); if (d !== rescue) d.hard = true; }
      }
    }
    this.doors = deck.map((d, i) => ({ ...d, ...rewardInfo(d.reward), x: DOOR_X[deck.length][i], y: 92 }));
    this.event("door", { x: 320, y: 92 });
  }

  /* ---------- recompensas ---------- */
  rollTier(bonus = 0) {
    const x = Math.random(), epic = .05 + this.luck * .04 + bonus * .12, rare = .22 + this.luck * .09 + bonus * .3;
    return x < epic ? 2 : x < epic + rare ? 1 : 0;
  }
  boonOffer(mentor, bonus = 0) {
    const m = MENTORS[mentor], h = this.hero;
    let list = shuffled(BOONS.filter(b => b.mentor === mentor && !this.boons.has(b.id)));
    // Primero los huecos libres: reemplazar un don es una opción, no lo normal
    list.sort((a, b) => +!!this.slotOwner(a.slot, a.id) - +!!this.slotOwner(b.slot, b.id));
    const choices = shuffled(list.slice(0, 3)).map(def => ({ def, tier: this.rollTier(bonus) }));
    const duo = DUOS.find(d => d.mentors.includes(mentor) && !this.boons.has(d.id) && d.mentors.every(x => this.mentorOwned(x)));
    if (duo && Math.random() < .55) choices.splice(choices.length > 2 ? 2 : choices.length, 1, { def: duo, tier: 3 });
    if (!choices.length) return this.trainingOffer();
    const line = !this.met.has(mentor) ? m.first : h.hp < h.maxHp * .3 ? m.low : this.room === 1 && Math.random() < .6 ? m.back : pickOne(m.lines);
    this.met.add(mentor);
    return { kind: "boon", mentor, line, choices };
  }
  slotOwner(slot, except) {
    if (slot === "passive" || slot === "duo") return null;
    for (const id of this.boons.keys()) if (id !== except && boonById[id].slot === slot) return boonById[id];
    return null;
  }
  moduleOffer() {
    const list = MODULES.filter(m => !this.perks.has(m.id) && (!m.style || m.style === this.style));
    return { kind: "module", choices: shuffled(list).slice(0, 3).map(def => ({ def })) };
  }
  trainingOffer() {
    const list = [...this.boons].filter(([id, t]) => t < 3 && boonById[id].base);
    if (!list.length) return this.moduleOffer();
    return { kind: "training", choices: shuffled(list).slice(0, 3).map(([id, tier]) => ({ def: boonById[id], tier: tier + 1, from: tier })) };
  }
  shopOffer() {
    const goods = [
      { id: "med", name: "Botiquín", icon: "heart", cost: 40, desc: "Recupera 40 de vida." },
      { id: "boon", name: "Contacto", icon: "bolt", cost: 85, desc: "Un mentor al azar te ofrece un don, con más opciones de que sea raro." },
      { id: "module", name: "Módulo", icon: "gear", cost: 105, desc: "Elige uno entre tres módulos del taller." },
      { id: "maxhp", name: "Refuerzo", icon: "power", cost: 70, desc: "+20 de vida máxima." }
    ];
    return { kind: "shop", choices: [goods[0], ...shuffled(goods.slice(1)).slice(0, 2)] };
  }
  open(offer) { if (offer.choices.length) { this.offers.push(offer); this.phase = "offer"; } }
  get offer() { return this.offers[this.offers.length - 1]; }
  take(reward) {
    const h = this.hero, bonus = this.type === "elite" ? 1 : this.hard ? .7 : 0;
    switch (reward.type) {
      case "boon":   // la élite entrega además un módulo (se muestra después del don)
        if (this.type === "elite") this.open(this.moduleOffer());
        this.open(this.boonOffer(reward.mentor, bonus)); break;
      case "module": this.open(this.moduleOffer()); break;
      case "training": this.open(this.trainingOffer()); break;
      case "heart": { const n = this.hard ? 35 : 25; h.maxHp += n; this.heal(n); break; }
      case "credits": { const n = this.hard ? 110 : 75; this.credits += n; this.event("coin", h, 0, n); break; }
      case "cores": { const n = this.hard ? 20 : 13; this.coresWon += n; this.event("core", h, 0, n); break; }
    }
  }
  /** Devuelve true si la elección se aplicó. */
  choose(i) {
    const offer = this.offer, c = offer?.choices[i];
    if (this.phase !== "offer" || !c) return false;
    if (offer.kind === "shop") {
      if (c.sold || this.credits < c.cost) return false;
      this.credits -= c.cost; c.sold = true;
      if (c.id === "med") this.heal(40);
      if (c.id === "maxhp") { this.hero.maxHp += 20; this.heal(20); }
      if (c.id === "boon") this.open(this.boonOffer(pickOne(Object.keys(MENTORS)), .5));
      if (c.id === "module") this.open(this.moduleOffer());
      return true;
    }
    if (offer.kind === "module") this.addModule(c.def.id);
    else {
      const old = this.slotOwner(c.def.slot, c.def.id);
      if (old) this.boons.delete(old.id);
      this.boons.set(c.def.id, c.tier);
    }
    this.closeOffer();
    return true;
  }
  closeOffer() { this.offers.pop(); if (!this.offers.length) this.phase = "playing"; }
  addModule(id) {
    const h = this.hero; this.perks.add(id);
    if (id === "heart") { h.maxHp += 30; this.heal(Math.round(h.maxHp * .5)); }
    if (id === "boots") h.maxCd.dash *= .5;
    if (id === "storm") h.maxCd.shock = 3;
  }
  heal(n) { const h = this.hero, k = Math.min(n, h.maxHp - h.hp); h.hp += k; if (k > 0) this.event("heal", h, 0, k); }

  /* ---------- bucle ---------- */
  step(dt, input) {
    if (!(dt > 0) || this.phase !== "playing") return;
    dt = Math.min(.1, dt);
    for (const k in this.buffer) this.buffer[k] = input[k] ? .13 : Math.max(0, this.buffer[k] - dt);
    if (this.freeze > 0) { this.freeze -= dt; return; }
    this.time += dt;
    if (this.slow > 0) { this.slow -= dt; dt *= .35; }
    const n = Math.ceil(dt * 90), k = dt / n;
    for (let i = 0; i < n && this.phase === "playing"; i++) this.tick(k, input);
  }
  tick(dt, input) {
    this.roomTime += dt; this.stageTime += dt;
    if (this.stage === "enter") {
      this.fade = Math.max(0, 1 - this.stageTime / .42);
      if (this.stageTime > .42) {
        this.fade = 0; this.stageTime = 0;
        if (this.type === "shop") { this.pickup = { x: 320, y: 176, ...REWARDS.shop, reward: { type: "shop" }, kiosk: true }; this.stage = "loot"; }
        else this.stage = "fight";
      }
    } else if (this.stage === "exit") {
      this.fade = Math.min(1, this.stageTime / .36);
      if (this.stageTime > .36) this.enterRoom(this.nextDoor);
      return;
    }
    this.updateHero(dt, input);
    this.updateHelper(dt); for (const e of this.enemies) if (e.hp > 0) this.updateFoe(e, dt * this.flow(e));
    this.updateShots(dt); this.updateZones(dt); this.updateProps(dt); this.updateCivils(dt); this.updateFlair(dt); if (this.guest) { this.guest.t += dt; const a = this.guest.anim; if (a && (a.t += dt) >= a.dur) this.guest.anim = null; }
    for (const t of this.timers) t.t -= dt;
    const due = this.timers.filter(t => t.t <= 0); this.timers = this.timers.filter(t => t.t > 0); due.forEach(t => t.run());
    this.enemies = this.enemies.filter(e => e.hp > 0);
    this.tells = this.tells.filter(t => !t.owner || t.owner.hp > 0);
    for (const t of [...this.tells]) { t.progress += dt * (t.owner ? this.pace(t.owner) * this.flow(t.owner) : 1) / t.duration; if (t.progress >= 1) t.resolve(); }
    this.tells = this.tells.filter(t => t.progress < 1);
    if (this.hero.hp <= 0) return this.fall();
    if (this.stage === "fight") this.updateFight(dt);
    else if (this.stage === "finale") { if (this.stageTime > 3.2) this.clearRoom(); }
    else if (this.stage === "loot") this.updateLoot();
    else if (this.stage === "doors") this.updateDoors();
  }
  updateFight(dt) {
    if (this.type === "boss" && this.pack && this.roomTime > 2 && !this.enemies.some(e => e.kind === "boss")) return this.finale();
    if (this.rescue) this.updateRescue(dt);
    if (this.remaining <= 0 && !this.civils.some(c => c.state === "trapped")) return this.clearRoom();
    if (this.pack < this.packs.length && this.enemies.length <= 1 && !this.tells.some(t => t.kind === "spawn")) this.nextPack();
    if (this.hazard && (this.hazard -= dt) <= 0) {
      this.hazard = 2.1;
      const at = zt(this.hero, Math.random() * TAU2, Math.random() * 110); Ft(at);
      this.warn("bolt", null, at, 34, 1.05, () => { this.event("zap", at, 34); this.blast(at, 34, 26, { src: "hazard" }); if (St(this.hero, at) < 34) this.hurt(9); });
    }
  }
  /** Rescate: acércate a cada civil hasta liberarlo antes de que se acabe el tiempo. */
  updateRescue(dt) {
    const h = this.hero; this.rescueTime -= dt;
    if (!this.hazard) this.hazard = 2.6;
    for (const c of this.civils) if (c.state === "trapped") {
      if (St(h, c) < 31) { c.p += dt / (h.over ? .5 : .95) * (this.remaining <= 0 ? 2 : 1); c.helped = true; } else { c.p = Math.max(0, c.p - dt * .3); c.helped = false; }
      if (c.p >= 1) { c.state = "free"; c.t = 0; this.stats.rescued++; this.credits += 10; this.addCharge(12); this.addFlair("rescue", 22); this.event("rescue", c, 30, 10, c, { who: c }); }
      else if (this.rescueTime <= 0) { c.state = "free"; c.t = 0; this.event("late", c); }
    }
  }
  updateCivils(dt) { for (const c of this.civils) if (c.state === "free" && (c.t += dt) > .55) { c.facing = c.x < 320 ? -1 : 1; c.x += c.facing * dt * 150; c.running = true; if (c.x < -10 || c.x > 650) c.state = "gone"; } }
  /** El Titán se desmorona: explosiones en cadena antes de dar la victoria. */
  finale() {
    this.stage = "finale"; this.stageTime = 0; this.shots = []; this.tells = []; this.zones = []; this.timers = []; this.hero.invuln = 9; this.slow = .8;
    for (const e of this.enemies) this.event("death", e, e.radius, 0, e, { foe: e });
    this.enemies = []; const c = this.corpse;
    for (let i = 0; i < 9; i++) this.after(.25 + i * .19, () => this.event("boom", { x: c.x + Math.random() * 60 - 30, y: c.y + Math.random() * 16 - 6 }, 34 + i * 2, 0, c, { lift: Math.random() * 50 }));
    this.after(2.15, () => { this.corpse = null; this.freeze = .1; this.event("collapse", c, 150); });
  }
  updateLoot() {
    const p = this.pickup;
    if (!p) return this.openDoors();
    if (this.stageTime < .35 || St(this.hero, p) > (p.kiosk ? 34 : 24)) return;
    this.event("pickup", p, 20, 0, p, { color: p.color });
    if (p.kiosk) { this.shop = this.shopOffer(); this.open(this.shop); this.openDoors(); this.kioskCd = true; return; }
    this.pickup = null; this.take(p.reward);
  }
  updateDoors() {
    const p = this.pickup;
    if (p?.kiosk) {   // la tienda se puede volver a abrir al acercarse de nuevo
      const near = St(this.hero, p) < 34;
      if (near && !this.kioskCd) { this.kioskCd = true; this.open(this.shop); }
      else if (!near && St(this.hero, p) > 48) this.kioskCd = false;
    }
    if (this.stageTime < .45) return;
    const door = this.doors.find(d => St(this.hero, d) < 22);
    if (door) { this.nextDoor = door; this.stage = "exit"; this.stageTime = 0; this.hero.invuln = 1; this.event("enter", door, 20, 0, door, { color: door.color }); }
  }
  fall() {
    const h = this.hero;
    if (h.lives > 0) {
      h.lives--; h.hp = Math.round(h.maxHp * .5); h.invuln = 1.8; this.slow = .7;
      this.shots = this.shots.filter(s => s.kind !== "enemy"); this.tells = this.tells.filter(t => t.kind === "spawn");
      this.event("revive", h, 130); this.pushAll(h, 130, 20, 380);
    } else if (this.type === "duel") {   // en el Festival se pierde el combate, no la partida
      const e = this.enemies.find(e => e.kind === "rival"); h.hp = Math.round(h.maxHp * .35); h.invuln = 2; h.over = false; this.slow = .8; this.enemies = []; this.tells = []; this.timers = []; this.remaining = 0; this.roomHurt = true;
      if (e) { this.guest = { kind: "rival", id: e.id, x: e.x, y: e.y, facing: e.facing, t: 0, mode: "stand" }; this.bubble(this.guest, HEROES[e.id].lose, 3); }
      this.reward = { type: "credits" }; this.event("ko", h, 60, 0, h, { foe: e });
    } else { h.hp = 0; this.phase = "lost"; }
  }

  /* ---------- héroe ---------- */
  aim(input) {
    const h = this.hero, manual = Number.isFinite(input.ax) && Number.isFinite(input.ay), cursor = { x: input.ax, y: input.ay }, auto = !manual || St(h, cursor) < 6;
    let best = 1 / 0, angle = auto ? (input.mx || input.my ? Math.atan2(input.my / Rt, input.mx) : h.facing === 1 ? 0 : Math.PI) : At(h, cursor);
    for (const e of this.enemies) { const d = St(auto ? h : cursor, e); if (d < best && (auto || d < e.radius + 13)) { best = d; angle = At(h, e); } }
    return angle;
  }
  /** Pose que debe mostrar el dibujo; no cambia las reglas. */
  act(id, dur, dir = 0) { this.hero.anim = { id, t: 0, dur, dir }; }
  use(key) { if (this.buffer[key] > 0) { this.buffer[key] = 0; return true; } return false; }
  updateHero(dt, input) {
    const h = this.hero;
    h.cd.special = Math.max(0, h.cd.special - dt); h.cd.shock = Math.max(0, h.cd.shock - dt);
    if (h.dashes < h.maxDashes) { h.cd.dash -= dt; if (h.cd.dash <= 0) { h.dashes++; h.cd.dash = h.dashes < h.maxDashes ? h.maxCd.dash : 0; } }
    this.fireCd = Math.max(0, this.fireCd - dt); this.dashGap = Math.max(0, this.dashGap - dt);
    this.comboTime = Math.max(0, this.comboTime - dt); if (!this.comboTime) this.combo = 0;
    h.invuln = Math.max(0, h.invuln - dt); h.hurtTime = Math.max(0, h.hurtTime - dt); h.flash = h.hurtTime > 0;
    h.attack = Math.max(0, h.attack - dt / .17); h.sinceDash += dt;
    if (h.anim && (h.anim.t += dt) >= h.anim.dur) h.anim = null;
    h.counter = Math.max(0, h.counter - dt); this.updateLimit(dt);
    const moveDir = Math.atan2(input.my / Rt, input.mx), aim = this.aim(input);
    h.moving = input.mx !== 0 || input.my !== 0;
    if (this.buffer.dash > 0 && h.dashes > 0 && !this.dashGap) { this.buffer.dash = 0; this.dash(h.moving ? moveDir : aim); }
    if (h.dashing > 0) {
      Yt(h, this.dashDir, Math.min(h.dashing, dt) * 600); h.dashing = Math.max(0, h.dashing - dt);
      h.facing = Math.cos(this.dashDir) < 0 ? -1 : 1; h.moving = true; h.sinceDash = 0; Ft(h); this.collide(h, true);
      if (!h.dashing) this.dashEnd();
      return;
    }
    if (h.push > 2) { Yt(h, h.pushDir, h.push * dt); h.push *= Math.exp(-dt * 16); }
    if (h.moving) Yt(h, moveDir, dt * (this.perks.has("boots") ? 156 : 130) * (h.over ? 1.24 : h.strain > 0 ? .7 : 1) * (this.style !== "canon" && this.fireCd > .06 ? .55 : 1));
    for (const e of this.enemies) if (e.kind === "boss") { const gap = 34 - St(e, h); if (gap > 0) Yt(h, At(e, h), gap * Math.min(1, dt * 9)); }   // el jefe no se queda encima
    Ft(h); this.collide(h);
    if (input.fire || input.special || Number.isFinite(input.ax)) h.facing = Math.cos(aim) < 0 ? -1 : 1; else if (input.mx) h.facing = Math.sign(input.mx);
    if (h.charge >= 100 && this.use("ult")) this.ultimate();
    else if (!h.cd.shock && this.use("shock")) this.pulse();
    else if (!h.cd.special && this.use("special")) this.special(aim);
    else if (input.fire && !this.fireCd) this[{ punos: "swing", canon: "shoot", prisma: "lance" }[this.style]](aim);
  }

  /* ---------- Límite: más poder a cambio de riesgo ---------- */
  updateLimit(dt) {
    const h = this.hero; if (this.use("over")) this.toggleOver();
    if (h.over) { h.limit -= dt * 27; if (h.limit <= 0) this.backlash(); }
    else if (h.strain > 0) h.strain -= dt;
    else h.limit = Math.min(100, h.limit + dt * (this.stage === "fight" ? 5 : 22));
  }
  toggleOver() {
    const h = this.hero;
    if (!h.over) { if (h.limit < 35 || h.strain > 0 || this.stage !== "fight") return this.event("denied", h); h.over = true; this.event("over", h, 70); this.act("power", .3); return; }
    h.over = false;
    if (h.limit <= 24) { h.limit = 28; this.stats.control++; this.addCharge(8); this.addFlair("control", 20); this.event("control", h, 105); this.pushAll(h, 105, 34, 300, "limit"); } else this.event("overoff", h);
  }
  backlash() { const h = this.hero; h.over = false; h.limit = 0; h.strain = 2.4; h.hp = Math.max(1, h.hp - Math.round(h.maxHp * .1)); h.hurtTime = .2; this.roomHurt = true; this.event("strain", h, 40, Math.round(h.maxHp * .1)); }
  addCharge(n) { const h = this.hero, was = h.charge; h.charge = Math.min(100, h.charge + n); if (was < 100 && h.charge === 100) this.event("ready", h); }

  /* ---------- Rango de estilo: variar los golpes sube, recibirlos baja ---------- */
  addFlair(key, n) {
    if (this.stage !== "fight") return; const same = this.flairKeys.filter(k => k === key).length; this.flairKeys = [key, ...this.flairKeys].slice(0, 4);
    this.flair = Math.min(100, this.flair + n * [1, .75, .5, .32, .2][same]); this.rerank();
  }
  rerank() { let r = 0; FLAIR.forEach((f, i) => { if (this.flair >= f.at - (i <= this.rank ? 5 : 0)) r = i; }); if (r > this.rank) this.event("rank", this.hero, 0, r); this.rank = r; }
  updateFlair(dt) { if (this.stage === "fight" && this.enemies.length) { this.flair = Math.max(0, this.flair - dt * (2.6 + this.rank * 1.7)); this.rerank(); } }
  dash(dir) {
    const h = this.hero;
    if (h.dashes === h.maxDashes) h.cd.dash = h.maxCd.dash;
    h.dashes--; this.dashGap = .2; this.dashDir = dir; h.anim = null; h.dodged = false; h.dashing = .14; h.sinceDash = 0; h.push = 0; h.invuln = Math.max(h.invuln, .26);
    const from = { x: h.x, y: h.y }, to = zt(h, dir, 84); Ft(to);
    this.event("dash", h, 0, 0, to);
    if (this.has("centella_dash")) { this.event("zap", from, 46); this.blast(from, 46, this.val("centella_dash"), { src: "dash" }); }
    if (this.has("fogon_dash")) for (let i = 0; i < 4; i++) { const at = zt(from, dir, 8 + i * 24); Ft(at); this.zones.push({ kind: "fire", x: at.x, y: at.y, r: 22, t: 2.4, dps: this.val("fogon_dash"), tick: 0 }); }
    if (this.has("nevada_dash")) {
      this.event("frost", from, 40, 0, to);
      for (const e of this.enemies) if (e.hp > 0 && this.segDist(e, from, to) < 30 + e.radius) { this.chill(e, 2.6); this.hit(e, this.val("nevada_dash"), { src: "dash" }); }
    }
  }
  dashEnd() {
    if (!this.has("contrapeso_dash")) return;
    this.event("quake", this.hero, 60); this.pushAll(this.hero, 60, this.val("contrapeso_dash"), 360, "dash");
  }
  get haste() { return (this.perks.has("speed") ? 1.4 : 1) * (this.hero.over ? 1.2 : 1); }
  attackMul() { return 1 + this.val("nevada_attack") / 100 + this.val("contrapeso_attack") / 100; }
  swing(aim) {
    const h = this.hero, dashHit = h.sinceDash < .26, stepId = dashHit ? 3 : this.combo, s = SWINGS[stepId], long = this.perks.has("reach");
    const reach = s.reach * (long ? 1.35 : 1), dmg = s.dmg * (long ? 1.15 : 1) * this.attackMul();
    this.fireCd = s.cd / this.haste; this.comboTime = this.fireCd + .4; this.combo = dashHit ? 1 : (this.combo + 1) % 3;
    this.act(["jab", "cross", "heavy", "lunge"][stepId], s.heavy ? .4 : .27, aim);
    h.attack = 1; h.push = s.lunge ? 300 : s.heavy ? 230 : 150; h.pushDir = aim;
    const near = this.enemies.reduce((m, e) => Math.min(m, St(h, e) - e.radius), 1 / 0); if (near < 26) h.push *= .25;
    this.event("swing", h, reach, s.heavy ? 1 : 0, zt(h, aim, reach), { half: s.half, side: stepId === 1 ? -1 : 1, step: stepId });
    const inCone = (p, extra) => { const d = St(h, p); if (d > reach + extra) return false; const diff = Math.abs(Math.atan2(Math.sin(At(h, p) - aim), Math.cos(At(h, p) - aim))); return d < extra + 12 || diff < s.half + extra / Math.max(d, 20) * .6; };
    let landed = false;
    for (const e of [...this.enemies]) if (e.hp > 0 && inCone(e, e.radius)) {
      landed = true; this.hit(e, dmg, { src: "attack", heavy: s.heavy, step: stepId }); this.onAttack(e);
      this.shove(e, At(h, e), s.push * (this.has("contrapeso_attack") ? 1.6 : 1), s.heavy);
    }
    for (const p of this.props) if (p.kind === "barrel" && inCone(p, p.r)) this.light(p);
    if (s.heavy) { this.shots = this.shots.filter(b => b.kind !== "enemy" || !inCone(b, 8)); if (landed) this.freeze = Math.max(this.freeze, .05); }
    if (this.perks.has("split") && s.heavy && !dashHit) for (const a of [-.24, 0, .24]) this.bullet("wave", h, aim + a, 340, 8, 16 * this.attackMul(), 1 / 0);
  }
  /** Prisma: dos lanzas que atraviesan y un remate de púas que brotan del suelo. */
  lance(aim) {
    const h = this.hero, burst = h.sinceDash < .26, step = burst ? 3 : this.combo, mul = this.attackMul();
    this.fireCd = [.25, .25, .46, .34][step] / this.haste; this.comboTime = this.fireCd + .4; this.combo = burst ? 1 : (this.combo + 1) % 3; h.attack = 1; h.push = step < 2 ? 90 : 40; h.pushDir = aim;
    const erupt = (at, r, dmg, delay, proc) => this.after(delay, () => {
      Ft(at); this.event("spike", at, r); this.shots = this.shots.filter(s => s.kind !== "enemy" || St(s, at) > r);
      for (const e of this.blast(at, r, dmg * mul, { src: "attack", heavy: true, step: 2 })) { if (proc) this.onAttack(e); this.shove(e, At(h, e), 210 * (this.has("contrapeso_attack") ? 1.6 : 1), true); }
      for (const p of this.props) if (p.kind === "barrel" && St(at, p) < r + p.r) this.light(p);
    });
    if (step === 3) { this.act("slam", .4); erupt({ x: h.x, y: h.y }, 62, 24, .06, true); return; }
    if (step === 2) { this.act("cast", .4, aim); for (const a of this.perks.has("split") ? [-.5, 0, .5] : [0]) for (let i = 0; i < 3; i++) erupt(zt(h, aim + a, 40 + i * 36), 25, 18, .05 + i * .06, i === 1); return; }
    this.act(step ? "cross" : "jab", .27, aim); const to = zt(h, aim, 96); this.event("lance", h, 96, 0, to, { dir: aim, side: step ? -1 : 1 });
    for (const e of [...this.enemies]) if (e.hp > 0 && this.segDist(e, h, to) < e.radius + 9) { this.hit(e, 15 * mul, { src: "attack", step }); this.onAttack(e); this.shove(e, aim, 60, false); }
    for (const p of this.props) if (p.kind === "barrel" && this.segDist(p, h, to) < p.r + 6) this.light(p);
  }
  shoot(aim) {
    const h = this.hero, pierce = this.perks.has("pierce"), dmg = (pierce ? 15.6 : 13) * this.attackMul(), hits = pierce ? 1 / 0 : 1;
    this.hand = !this.hand; this.act(this.hand ? "shootA" : "shootB", .2, aim);
    h.attack = 1; this.fireCd = .22 / this.haste;
    this.bullet("punch", h, aim, 365, 6, dmg, hits);
    if (this.perks.has("split")) for (const a of [-.21, .21]) this.bullet("punch", h, aim + a, 365, 5, dmg / 2, hits);
    this.event("punch", h, 6, 0, zt(h, aim, 100));
  }
  special(aim) {
    const h = this.hero, dmg = 54 * (1 + this.val("contrapeso_special") / 100);
    h.cd.special = h.maxCd.special; h.attack = 1; this.act("cast", .36, aim);
    for (const a of this.perks.has("burst") ? [-.32, 0, .32] : [0]) this.bullet("special", h, aim + a, 385, 15, dmg, 1 / 0);
    this.event("special", h, 15, 0, zt(h, aim, 100));
  }
  pulse() {
    const h = this.hero, r = 102 * (this.perks.has("storm") ? 1.4 : 1) * (this.has("contrapeso_shock") ? 1.25 : 1);
    h.cd.shock = h.maxCd.shock; h.attack = 1; this.act("slam", .42); this.event("shock", h, r);
    this.shots = this.shots.filter(s => s.kind !== "enemy" || St(h, s) > r);
    const hit = this.pushAll(h, r, 38, 360, "shock");
    for (const e of hit) {
      if (this.has("centella_shock")) this.chain(e, 2, this.val("centella_shock"));
      if (this.has("fogon_shock")) this.burn(e, this.val("fogon_shock"), 4);
      if (this.has("nevada_shock")) this.freezeFoe(e, this.val("nevada_shock"));
    }
  }
  ultimate() {
    const h = this.hero; h.charge = 0; h.attack = 1; this.act("ult", .85); h.invuln = Math.max(.7, h.invuln); this.freeze = .09;
    this.event("ult", h, 270); this.shots = this.shots.filter(s => s.kind !== "enemy");
    this.pushAll(h, 270, 190, 340, "ult");
  }

  /* ---------- daño y estados ---------- */
  pushAll(from, r, dmg, force, src = "shock") {
    const out = [];
    for (const e of [...this.enemies]) if (e.hp > 0 && St(from, e) <= r + e.radius) { out.push(e); if (src === "shock") e.slam = this.val("contrapeso_shock"); this.hit(e, dmg, { src }); this.shove(e, At(from, e), force, true); }
    for (const p of this.props) if (p.kind === "barrel" && St(from, p) < r) this.light(p);
    return out;
  }
  blast(at, r, dmg, opt) { const out = []; for (const e of [...this.enemies]) if (e.hp > 0 && St(at, e) <= r + e.radius) { this.hit(e, dmg, opt); out.push(e); } return out; }
  shove(e, dir, force, interrupt) {
    if (e.hp <= 0 || e.kind === "boss" || e.armor > 0) return;
    e.knockback = Math.max(e.knockback, force * (e.kind === "brute" ? .75 : 1)); e.direction = dir;
    if (interrupt) { this.cancel(e); e.wait = Math.max(e.wait, .45); }
  }
  cancel(e) { this.tells = this.tells.filter(t => t.owner !== e); }
  onAttack(e) {
    if (this.has("centella_attack")) this.chain(e, 2, this.val("centella_attack"));
    if (this.has("fogon_attack")) this.burn(e, this.val("fogon_attack"), 3);
    if (this.has("nevada_attack")) this.chill(e, 2);
  }
  onSpecial(e) {
    if (this.has("centella_special")) this.chain(e, 3, this.val("centella_special"));
    if (this.has("fogon_special")) { this.event("boom", e, 46); this.blast(e, 46, this.val("fogon_special"), { src: "blast" }); }
    if (this.has("nevada_special")) this.freezeFoe(e, this.val("nevada_special"));
    if (this.has("contrapeso_special")) { this.event("pull", e, 95); for (const o of this.enemies) if (o !== e && o.hp > 0 && St(o, e) < 95) this.shove(o, At(o, e), Math.min(420, St(o, e) * 9), true); }
  }
  burn(e, dps, t) { if (e.hp <= 0) return; if (e.burnT <= 0) e.burnTick = .5; e.burnDps = Math.max(e.burnT > 0 ? e.burnDps : 0, dps); e.burnT = Math.max(e.burnT, t); }
  chill(e, t) { e.chill = Math.max(e.chill, t); }
  freezeFoe(e, t) {
    if (e.hp <= 0) return;
    if (e.kind === "boss" || e.armor > 0) return this.chill(e, t * 2);
    e.frozen = Math.max(e.frozen, t); this.chill(e, t + 1.5); this.cancel(e); this.event("ice", e, e.radius);
  }
  pace(e) { return (e.chill > 0 ? (e.kind === "boss" ? .82 : .6) : 1) * (e.inked > 0 ? (e.kind === "boss" ? .85 : .55) : 1); }
  /** Con el tiempo detenido, los rivales casi no avanzan; los jefes van a cámara lenta. */
  flow(e) { return this.stasis > 0 ? (e.boss || e.kind === "boss" || e.kind === "rival" ? .4 : .06) : 1; }
  chain(from, jumps, dmg) {
    const seen = new Set([from]); let at = from;
    if (this.has("superconductor") && from.chill > 0) jumps++;
    for (let i = 0; i < jumps; i++) {
      let next = null, best = 118;
      for (const e of this.enemies) if (e.hp > 0 && !seen.has(e)) { const d = St(at, e); if (d < best) { best = d; next = e; } }
      if (!next) break;
      seen.add(next); this.event("chain", at, 0, 0, next);
      this.hit(next, dmg * (this.has("superconductor") && next.chill > 0 ? 2 : 1), { src: "chain" });
      if (this.has("plasma")) this.burn(next, 8, 3);
      at = next;
    }
    // Contra un solo rival (los jefes) el rayo rebota sobre él: nunca es un don muerto
    if (seen.size === 1 && from.hp > 0) { this.event("chain", { x: from.x + 14, y: from.y - 18 }, 0, 0, from); this.hit(from, dmg * .8, { src: "chain" }); if (this.has("plasma")) this.burn(from, 8, 3); }
  }
  hit(e, amount, { src = "attack", heavy = false, step = 0 } = {}) {
    if (e.hp <= 0) return;
    const h = this.hero, direct = src === "attack" || src === "special";
    if (e.kind === "rival" && direct && e.slip <= 0 && e.evade <= 0 && e.stun <= 0 && !this.tells.some(t => t.owner === e) && Math.random() < .3) { e.evade = 2.6; e.slip = .12; e.direction = At(e, h) + (Math.random() < .5 ? 1 : -1) * 1.9; e.anim = null; return this.event("evade", e, e.radius); }
    if (e.kind === "escudo" && direct && e.guard > 0 && e.open <= 0 && e.stun <= 0 && e.frozen <= 0 && Math.abs(Math.atan2(Math.sin(At(e, h) - e.look), Math.cos(At(e, h) - e.look))) < 1.25) {
      e.guard -= amount * (heavy || src === "special" ? 2.2 : 1); this.event("block", e, e.radius, 0, e, { dir: e.look });
      if (e.guard <= 0) { e.open = 2.6; e.stun = 1.1; this.cancel(e); this.stats.guards++; this.addFlair("guard", 14); this.freeze = Math.max(this.freeze, .06); this.event("guardbreak", e, e.radius); } else return;
    }
    let mul = 1 + (this.perks.has("power") ? .35 : 0) + this.strength + (h.over ? .25 : 0);
    if (h.counter > 0 && direct) { mul *= 1.6; h.counter = 0; this.event("counter", e, e.radius, 0, e, { foe: e }); this.freeze = Math.max(this.freeze, .06); }
    if (e.inked > 0) mul *= 1.2;
    if (e.burnT > 0 && src !== "burn") mul *= 1 + this.val("fogon_passive") / 100;
    let dmg = Math.max(1, Math.round(amount * (src === "hazard" ? 1 : mul))), done = 0;
    e.flashTime = src === "burn" ? .03 : .07; e.flash = src !== "burn";
    if (e.armor > 0) {
      const a = Math.min(e.armor, dmg); e.armor -= a; dmg -= a; done += a;
      this.event("hit", e, e.radius, a, e, { src: "armor", foe: e });
      if (e.armor <= 0) { this.event("break", e, e.radius); e.stun = .9; this.cancel(e); this.freeze = Math.max(this.freeze, .06); }
    }
    if (dmg > 0) { dmg = Math.min(e.hp, dmg); e.hp -= dmg; done += dmg; this.event("hit", e, e.radius, dmg, e, { src, foe: e }); }
    if (src !== "hazard" && src !== "burn" && src !== "assist") this.addFlair(src === "attack" ? "attack" + step : src, Math.min(6, .7 + done * .045));
    if (src !== "ult" && src !== "hazard" && src !== "assist") this.addCharge(done / 8.5 * (1 + (this.perks.has("charge") ? .6 : 0) + this.val("centella_passive") / 100 + this.rank * .04));
    if (e.hp <= 0) this.defeat(e);
  }
  defeat(e) {
    if (e.kind === "rival") return this.yield(e);
    this.event("death", e, e.radius, 0, e, { foe: e }); this.kills++; this.stats.kills++; if (e.elite) this.stats.elites++; this.addFlair("kill", 6); if (!e.summoned) this.remaining--;
    const coins = Math.round(FOES[e.kind].coins * (e.elite ? 2 : 1) * (1 + this.rank * .12)); if (coins && !e.summoned) { this.credits += coins; this.event("coin", e, 0, coins); }
    if (e.kind === "boss") this.corpse = { x: e.x, y: e.y, facing: e.facing, foe: e };
    this.freeze = Math.max(this.freeze, e.kind === "boss" ? .25 : e.elite || e.kind === "brute" ? .07 : .025);
    if (this.has("volcan") && e.burnT > 0) { this.event("boom", e, 56); for (const o of this.blast(e, 56, 34, { src: "blast" })) this.burn(o, 8, 2); }
  }
  /** Tu rival no muere: hinca la rodilla y se queda a verte seguir. */
  yield(e) {
    this.remaining--; this.credits += FOES.rival.coins; this.stats.duel = 1; this.freeze = .22; this.slow = .7; this.shots = []; this.tells = []; this.zones = [];
    this.guest = { kind: "rival", id: e.id, x: e.x, y: e.y, facing: e.facing, t: 0, mode: "kneel" }; this.event("yield", e, 120, 0, e, { foe: e }); this.event("coin", e, 0, FOES.rival.coins); this.bubble(this.guest, HEROES[e.id].win, 3.4);
  }
  slamInto(e) {
    this.stats.slams++; this.addFlair("slam", 9);
    let dmg = 14 + this.val("contrapeso_passive") + e.slam; e.slam = 0; e.knockback = 0; e.stun = Math.max(e.stun, .4);
    this.event("slam", e, e.radius);
    if (this.has("rompehielos") && e.chill > 0) { this.event("shatter", e, 58); this.blast(e, 58, dmg * 3, { src: "slam" }); e.chill = e.frozen = 0; }
    else this.hit(e, dmg, { src: "slam" });
  }
  hurt(n) {
    const h = this.hero; if (this.stage === "exit") return;
    if (h.invuln > 0) {   // esquiva perfecta: atravesar un ataque en plena esquiva
      if (h.sinceDash < .2 && !h.dodged && this.stage === "fight") { h.dodged = true; h.counter = 1.4; this.slow = Math.max(this.slow, .42); this.stats.dodges++; this.addCharge(9); h.limit = Math.min(100, h.limit + 14); this.addFlair("dodge", 16); this.event("dodge", h, 40); }
      return;
    }
    n = Math.max(1, Math.round(n * this.foeDamage * (1 - this.val("nevada_passive") / 100) * ({ punos: .85, canon: 1, prisma: .92 }[this.style])));
    this.roomHurt = true; this.flair *= .55; this.rerank();
    h.hp = Math.max(0, h.hp - n); h.invuln = .62; h.hurtTime = .09; this.freeze = Math.max(this.freeze, .05); this.event("hurt", h, 10, n);
  }

  /* ---------- proyectiles, fuego y escenario ---------- */
  bullet(kind, at, dir, speed, r, damage, hits = 1) { this.shots.push({ kind, x: at.x, y: at.y, vx: Math.cos(dir) * speed, vy: Math.sin(dir) * speed * Rt, r, damage, hits, touched: new Set }); }
  updateShots(dt) {
    const live = [], all = this.shots; this.shots = [];
    for (const s of all) if (this.moveShot(s, s.kind === "enemy" && this.stasis > 0 ? dt * .08 : dt)) live.push(s);
    this.shots = live.concat(this.shots);
  }
  moveShot(s, dt) {
    s.x += dt * s.vx; s.y += dt * s.vy;
    for (const p of this.props) if (St(s, p) < p.r + Math.min(5, s.r)) {
      if (p.kind === "barrel") { if (s.kind !== "enemy") this.light(p); if (s.hits !== 1 / 0) return false; }
      else if (s.kind !== "special") { this.event("spark", s, 5); return false; }
    }
    if (s.kind === "enemy") { if (St(s, this.hero) < s.r + 8) { this.hurt(s.damage); return this.hero.dashing > 0; } }
    else for (const e of [...this.enemies]) {
      if (e.hp <= 0 || s.touched.has(e) || St(s, e) > s.r + e.radius) continue;
      s.touched.add(e); this.hit(e, s.damage, { src: s.kind === "special" ? "special" : "attack" });
      if (s.kind === "special") { this.onSpecial(e); this.shove(e, Math.atan2(s.vy / Rt, s.vx), 120, false); }
      else { this.onAttack(e); if (this.has("contrapeso_attack")) this.shove(e, Math.atan2(s.vy / Rt, s.vx), 150, false); }
      if (--s.hits <= 0) return false;
    }
    return s.x > 15 && s.x < 625 && s.y > 65 && s.y < 328;
  }
  updateZones(dt) {
    for (const z of this.zones) { z.t -= dt; z.tick -= dt; if (z.tick <= 0) { z.tick += .4; for (const e of this.enemies) if (e.hp > 0 && St(z, e) < z.r + e.radius * .6 && !(e.zoneTick > this.time)) { e.zoneTick = this.time + .35; this.hit(e, z.dps * .4, { src: "burn" }); this.burn(e, z.dps * .4, 1); } } }
    this.zones = this.zones.filter(z => z.t > 0);
  }
  light(p) { if (!p.fuse) p.fuse = .38; }
  updateProps(dt) {
    for (const p of [...this.props]) if (p.fuse && (p.fuse -= dt) <= 0) {
      this.props = this.props.filter(q => q !== p); this.event("boom", p, 64); this.stats.barrels++; this.addFlair("barrel", 10);
      for (const e of this.blast(p, 64, 55, { src: "blast" })) this.shove(e, At(p, e), 300, true);
      for (const q of this.props) if (q.kind === "barrel" && St(p, q) < 70) this.light(q);
      if (St(p, this.hero) < 58) this.hurt(12);
    }
  }
  collide(o, dashing) {
    let bumped = false;
    for (const p of this.props) {
      if (dashing && p.kind === "barrel") continue;
      const gap = p.r + (o.radius || 9) * .7 - St(p, o); if (gap <= 0) continue;
      const out = At(p, o); Yt(o, out, gap); bumped = true;
      if (o !== this.hero && o.kind) { const side = Math.sin(At(o, this.hero) - out) < 0 ? -1 : 1; Yt(o, out + side * Math.PI / 2, gap * .9 + .4); }
    }
    return bumped;
  }
  segDist(p, a, b) {
    const ax = a.x, ay = a.y / Rt, dx = b.x - ax, dy = b.y / Rt - ay, px = p.x - ax, py = p.y / Rt - ay;
    const t = Math.max(0, Math.min(1, (px * dx + py * dy) / (dx * dx + dy * dy || 1)));
    return Math.hypot(px - t * dx, py - t * dy);
  }
  /** Avanza desde un punto hasta el borde o la primera columna. */
  ray(from, dir) {
    let at = { x: from.x, y: from.y };
    for (let d = 0; d < 620; d += 8) { const n = zt(from, dir, d + 8); if (n.x < 22 || n.x > 618 || n.y < 82 || n.y > 318 || this.props.some(p => p.kind === "pillar" && St(p, n) < p.r)) break; at = n; }
    return at;
  }

  /* ---------- ataques enemigos ---------- */
  warn(kind, owner, at, r, duration, resolve, to = at) { this.tells.push({ kind, owner, x: at.x, y: at.y, tx: to.x, ty: to.y, r, duration, progress: 0, resolve }); }
  strike(e, at, r, t, dmg, ring = 0, then) {
    this.warn("strike", e, at, r, t, () => { e.attack = 1; then?.(); this.event("strike", at, r); if (St(this.hero, at) < r) this.hurt(dmg); for (let i = 0; i < ring; i++) this.bullet("enemy", at, At(e, this.hero) + ei * i / ring, 115, 5, 12); });
  }
  volley(e, n, spread, speed) {
    const aim = At(e, this.hero), boss = e.kind === "boss", t = boss ? .53 : .65; e.wait = t + (boss ? .62 : 1.35);
    for (let i = 0; i < n; i++) {
      const a = aim + spread * (i - (n - 1) / 2), to = zt(e, a, St(e, this.hero) + 30);
      this.warn("line", e, e, 5, t, () => { if (!i) this.event("shoot", e, 5, 0, to); e.attack = 1; this.bullet("enemy", e, a, speed, 5, boss ? 12 : 10); }, to);
    }
  }
  updateFoe(e, dt) {
    if (e.anim && (e.anim.t += dt) >= e.anim.dur) e.anim = null; e.hurtTime = Math.max(0, e.hurtTime - dt); e.dashing = e.rush > 0 || e.slip > 0 ? .1 : 0;
    e.open = Math.max(0, e.open - dt); if (e.kind === "escudo" && e.guard <= 0 && e.open <= 0) { e.guard = 70; this.event("guardup", e); }
    e.flashTime -= dt; e.flash = e.flash && e.flashTime > 0; e.attack = Math.max(0, e.attack - dt / .24); e.moving = false;
    if (e.burnT > 0) { e.burnT -= dt; e.burnTick -= dt; if (e.burnTick <= 0) { e.burnTick += .5; this.hit(e, e.burnDps * .5, { src: "burn" }); if (e.hp <= 0) return; } }
    e.chill = Math.max(0, e.chill - dt); e.inked = Math.max(0, (e.inked || 0) - dt); e.stun = Math.max(0, e.stun - dt);
    if (e.knockback > 2) {
      Yt(e, e.direction, e.knockback * dt); const x = e.x, y = e.y; Ft(e);
      const wall = Math.hypot(e.x - x, e.y - y) > .05 || this.collide(e);
      if (wall && e.knockback > 110) { this.slamInto(e); if (e.hp <= 0) return; }
      e.knockback *= Math.exp(-dt * 9);
    }
    if (e.frozen > 0) { e.frozen -= dt; return; }
    if (e.stun > 0) return;
    dt *= this.pace(e); e.wait -= dt; e.evade -= dt;
    if (e.slip > 0) { e.slip -= dt; e.moving = true; Yt(e, e.direction, dt * 560); Ft(e); this.collide(e); return; }
    if (e.kind === "escudo") { const turn = At(e, this.hero) - e.look, a = Math.atan2(Math.sin(turn), Math.cos(turn)); if (e.open <= 0 && !this.tells.some(t => t.owner === e)) e.look += Math.sign(a) * Math.min(Math.abs(a), dt * 2.1); }
    if (e.rush > 0) { e.moving = true; Yt(e, e.direction, Math.min(dt, e.rush) * 710); e.rush -= dt; Ft(e); if (St(e, this.hero) < 25) this.hurt(e.rushDmg); return; }
    const h = this.hero, d = St(e, h);
    if (e.wait > 0) {
      if ((e.kind === "sombra" || e.kind === "rival") && e.knockback <= 2 && e.attack <= 0 && !this.tells.some(t => t.owner === e)) {   // rodean al héroe
        const want = e.kind === "rival" ? 105 : 130, side = e.pattern % 2 ? -1 : 1, off = Math.max(-1, Math.min(1, (d - want) / 50)); e.moving = true; e.facing = h.x < e.x ? -1 : 1;
        Yt(e, At(e, h) + side * (Math.PI / 2 - off * 1.2), dt * e.speed * (e.raged ? 1.25 : 1)); Ft(e); this.collide(e);
      }
      if ((e.kind === "gunner" || e.kind === "laser") && e.wait < 1 && e.knockback <= 2 && !this.tells.some(t => t.owner === e)) {
        const away = d < (e.kind === "laser" ? 170 : 135); e.moving = true; e.facing = h.x < e.x ? -1 : 1;
        Yt(e, At(e, h) + (away ? Math.PI : (e.pattern % 2 ? -1 : 1) * Math.PI / 2), dt * e.speed); Ft(e); this.collide(e);
      }
      return;
    }
    e.facing = h.x < e.x ? -1 : 1;
    if (e.kind === "boss") return this.bossAttack(e);
    if (e.kind === "rival") return this.rivalAttack(e);
    if (e.kind === "sombra") {   // se deshace en humo y reaparece a tu espalda
      e.pattern++; this.event("blink", e, e.radius); const to = zt(h, At(e, h), 34); Ft(to); e.x = to.x; e.y = to.y; this.collide(e); e.facing = h.x < e.x ? -1 : 1; e.jumped = true; this.event("blink", e, e.radius);
      const a = At(e, h); this.pose(e, "wind", .55, a); this.strike(e, zt(e, a, 20), e.elite ? 48 : 38, .55, 11, 0, () => this.pose(e, "cross", .3, a)); e.wait = 2.1; return;
    }
    if (e.kind === "escudo" && d < 92) {   // embestida: mientras carga baja la guardia
      const a = e.look, to = zt(e, a, 104); Ft(to); this.pose(e, "wind", .62, a);
      this.warn("line", e, e, 17, .62, () => { e.direction = a; e.rush = .14; e.rushDmg = 15; e.open = 1; e.attack = 1; this.pose(e, "lunge", .34, a); this.event("shoot", e, 25, 0, to); }, to); e.wait = 2; return;
    }
    const dir = At(e, h);
    if (e.kind === "gunner") { if (d < 260) { e.pattern++; return this.volley(e, this.room > 3 && e.pattern % 2 === 0 || e.elite ? 3 : 1, .26, 170 + 6 * this.room); } }
    else if (e.kind === "laser") {
      if (d < 420) {
        e.pattern++; const shots = e.elite ? 2 : 1; e.wait = 2.5;
        for (let i = 0; i < shots; i++) { const a = dir + (i ? (e.pattern % 2 ? .35 : -.35) : 0), to = this.ray(e, a); this.warn("line", e, e, 7, 1 + i * .22, () => { e.attack = 1; this.event("beam", e, 7, 0, to); if (this.segDist(h, e, to) < 14) this.hurt(15); }, to); }
        return;
      }
    } else if (e.kind === "bomb") {
      if (d < 42) {
        e.wait = 9;
        this.warn("strike", e, e, 50, .62, () => { this.event("boom", e, 54); if (St(h, e) < 50) this.hurt(17); const at = { x: e.x, y: e.y }; e.armor = 0; const left = e.hp; e.hp = 0; if (left > 0) this.defeat(e); for (const o of this.blast(at, 54, 40, { src: "blast" })) this.shove(o, At(at, o), 240, true); });
        return;
      }
    } else {
      const brute = e.kind === "brute";
      if (d < (brute ? 62 : 44)) { this.strike(e, zt(e, dir, Math.min(d, brute ? 30 : 22)), brute ? 69 : 36, brute ? .8 : .51, brute ? 18 : 9, brute && e.elite ? 8 : 0); e.wait = brute ? 1.64 : 1.18; return; }
    }
    Yt(e, dir, e.speed * dt); e.moving = true;
    for (const o of this.enemies) { if (o === e || o.hp <= 0) continue; const gap = e.radius + o.radius + 4 - St(e, o); if (gap > 0) Yt(e, At(o, e), gap * Math.min(1, dt * 11)); }
    Ft(e); this.collide(e);
  }
  pose(e, id, dur, dir = 0) { e.anim = { id, t: 0, dur, dir }; }
  /** Tu rival de la academia: estocadas, hileras de púas, abanicos y coronas. */
  rivalAttack(e) {
    const h = this.hero, d = St(e, h), dir = At(e, h), t = e.raged ? .44 : .56;
    if (e.hp < e.maxHp * .5 && !e.raged) { e.raged = true; e.pattern = 0; e.armor = e.maxArmor = Math.round(e.maxHp * .14); e.wait = 1.1; this.freeze = .1; this.pose(e, "power", .8); this.event("rage", e, 110, 0, e, { duel: true }); this.bubble(e, HEROES[e.id].rage); return; }
    const spikes = (a, n, from = 34) => { for (let i = 0; i < n; i++) { const at = zt(e, a, from + i * 34); if (at.x < 30 || at.x > 610 || at.y < 88 || at.y > 312) break; this.warn("strike", e, at, 24, t + i * .085, () => { this.event(e.id === "prisma" ? "spike" : "zap", at, 24, 0, at, { foe: true }); if (St(h, at) < 24) this.hurt(12); }); } };
    const near = d < 62, cycle = e.raged ? ["lunge", "cross", "fan", "lunge", "ring", "rain"] : ["lunge", "spikes", "fan", "lunge", "ring"]; let move = cycle[e.pattern++ % cycle.length]; if (near && Math.random() < .35) move = "ring";
    switch (move) {
      case "lunge": { const to = zt(e, dir, Math.min(d + 60, 260)); Ft(to); const time = St(e, to) / 710; this.pose(e, "wind", t, dir); this.warn("line", e, e, 13, t, () => { e.direction = At(e, to); e.rush = time; e.rushDmg = 14; e.attack = 1; this.pose(e, "lunge", .34, e.direction); this.event("shoot", e, 25, 0, to); }, to); e.wait = t + time + (e.raged ? .5 : .75); break; }
      case "spikes": this.pose(e, "cast", .6, dir); spikes(dir, 8); e.wait = t + 1.2; break;
      case "cross": this.pose(e, "slam", .6); for (const a of [-.42, 0, .42]) spikes(dir + a, 8); e.wait = t + 1.3; break;
      case "fan": this.pose(e, "wind", t, dir); this.volley(e, e.raged ? 7 : 5, .19, 205); e.wait = t + 1; break;
      case "ring": this.pose(e, "wind", t, dir); this.strike(e, { x: e.x, y: e.y }, 72, t, 14, e.raged ? 14 : 9, () => this.pose(e, "slam", .4)); e.wait = t + 1; break;
      case "rain": this.pose(e, "ult", .8); for (let i = 0; i < 7; i++) { const at = i ? { x: 60 + Math.random() * 520, y: 96 + Math.random() * 204 } : { x: h.x, y: h.y }; Ft(at); this.warn("strike", e, at, 34, .75 + i * .12, () => { this.event(e.id === "prisma" ? "spike" : "zap", at, 34, 0, at, { foe: true }); if (St(h, at) < 34) this.hurt(12); }); } e.wait = 2.1; break;
    }
  }
  /** En la segunda fase del Titán, tu rival aparece para echarte una mano. */
  assist(boss) {
    if (this.helped) return; this.helped = true;
    this.after(1.5, () => {
      if (boss.hp <= 0) return; const left = this.hero.x > 320, g = this.guest = { kind: "rival", id: this.rivalId, x: left ? 70 : 570, y: 214, facing: left ? 1 : -1, t: 0, mode: "assist" };
      this.event("assist", g, 60); this.bubble(g, HEROES[g.id].help, 2.4);
      this.after(.85, () => { if (boss.hp <= 0) return; g.anim = { id: "cast", t: 0, dur: .5, dir: At(g, boss) }; const n = 7; for (let i = 1; i <= n; i++) this.after(i * .06, () => this.event(g.id === "prisma" ? "spike" : "zap", { x: g.x + (boss.x - g.x) * i / n, y: g.y + (boss.y - g.y) * i / n }, 28)); this.after(n * .06, () => { if (boss.hp <= 0) return; this.cancel(boss); boss.stun = 2.6; this.hit(boss, 300, { src: "assist" }); this.event("break", boss, 40, 0, boss, { word: "¡AHORA!" }); }); });
      this.after(3.2, () => { if (this.guest === g) { this.event("blink", g, 12); this.guest = null; } });
    });
  }
  /* ---------- refuerzos ---------- */
  callAlly() {
    const h = this.hero, d = ALLIES[this.ally];
    if (this.call > 0 || this.helper || this.stage !== "fight" || !this.enemies.length) return this.event("denied", h, 0, 0, h, { ally: true });
    const side = h.x > 320 ? -1 : 1, g = this.helper = { kind: "ally", id: this.ally, x: h.x + side * 46, y: h.y + 3, facing: -side, t: 0, plan: [], moving: false };
    this.call = CALL_TIME; Ft(g); this.stats.calls++; this.addFlair("ally", 9); this.event("assist", g, 60, 0, g, { ally: g.id }); this.bubble(g, pickOne(d.lines), 1.9); this[g.id + "Plan"](g);
  }
  updateHelper(dt) {
    if (this.stage === "fight" && this.enemies.length && !this.helper) this.call = Math.max(0, this.call - dt);
    if (this.buffer.ally > 0) { this.buffer.ally = 0; this.callAlly(); }
    this.stasis = Math.max(0, this.stasis - dt); if (this.halo) this.updateHalo(dt);
    const g = this.helper; if (!g) return; g.t += dt;
    if (g.anim && (g.anim.t += dt) >= g.anim.dur) g.anim = null;
    while (g.plan.length && g.t >= g.plan[0][0]) g.plan.shift()[1]();
    if (g.t > ALLIES[g.id].stay || this.stage !== "fight" && g.t > .8 && !g.plan.length || this.stage === "finale") { this.event("blink", g, 12); this.helper = null; }
  }
  /** El rival vivo más cercano al héroe; prefiere a los que cumplen `first` */
  nearest(first = () => true) { const h = this.hero, by = (a, b) => St(h, a) - St(h, b), live = this.enemies.filter(e => e.hp > 0); return live.filter(first).sort(by)[0] || live.sort(by)[0]; }
  cometaPlan(g) {
    for (const t of [.55, 1.35, 2.15]) g.plan.push([t, () => {
      const e = this.nearest(), dir = e ? At(g, e) : g.facing > 0 ? 0 : Math.PI, inside = p => St(g, p) < 235 && Math.abs(Math.atan2(Math.sin(At(g, p) - dir), Math.cos(At(g, p) - dir))) < .62 || St(g, p) < 34;
      g.facing = Math.cos(dir) < 0 ? -1 : 1; this.pose(g, "cast", .5, dir); this.event("gale", g, 235, 0, g, { dir });
      this.shots = this.shots.filter(s => s.kind !== "enemy" || !inside(s)); for (const o of [...this.enemies]) if (o.hp > 0 && inside(o)) { this.hit(o, 15, { src: "assist" }); this.shove(o, dir, 430, true); }
    }]);
  }
  farolPlan(g) { g.plan.push([.45, () => { const h = this.hero; this.pose(g, "slam", .5); this.halo = { x: h.x, y: h.y, r: 84, t: 5.2, tick: 0, heal: 0 }; this.event("halo", this.halo, 84); }]); }
  updateHalo(dt) {
    const q = this.halo, h = this.hero; q.t -= dt; q.tick -= dt;
    this.shots = this.shots.filter(s => { if (s.kind !== "enemy" || St(s, q) > q.r) return true; this.event("spark", s, 5); return false; });
    if (q.tick <= 0) { q.tick = .5; if (St(h, q) < q.r && q.heal < 8 && h.hp < h.maxHp) { q.heal++; this.heal(1); } for (const e of [...this.enemies]) if (e.hp > 0 && St(e, q) < q.r + e.radius) this.hit(e, 5, { src: "assist" }); }
    if (q.t <= 0 || this.stage !== "fight") this.halo = null;
  }
  tintaPlan(g) {
    for (let i = 0; i < 4; i++) g.plan.push([.5 + i * .55, () => {
      const e = this.nearest(e => !(e.inked > 0)); if (!e) return; const at = { x: e.x, y: e.y }; g.facing = e.x < g.x ? -1 : 1; this.pose(g, i % 2 ? "cross" : "heavy", .42, 0); this.event("splat", at, 46, 0, g);
      for (const o of [...this.enemies]) if (o.hp > 0 && St(o, at) < 46 + o.radius) { o.inked = 5; this.hit(o, 16, { src: "assist" }); }
    }]);
  }
  tictacPlan(g) { g.plan.push([.6, () => { this.pose(g, "power", .6); this.stasis = 3; this.event("stasis", g, 330); }]); }

  bossAttack(e) {
    const h = this.hero, rage = e.hp < e.maxHp * .5, dir = At(e, h), t = rage ? .6 : .78;
    if (rage && !e.raged) {   // segunda fase: grito, onda y refuerzos
      e.raged = true; e.pattern = 0; e.wait = 1.5; e.attack = 1; this.event("rage", e, 150); this.freeze = .12;
      ["drone", "bomb", "drone"].forEach((kind, i) => this.spawn({ kind, summoned: true }, SPAWNS[[0, 3, 1][i]], .8 + i * .15)); this.assist(e);
      return;
    }
    const cycle = rage ? ["volley", "rush", "rain", "slam", "spiral", "rush", "triple"] : ["volley", "rush", "slam", "triple"];
    switch (cycle[e.pattern++ % cycle.length]) {
      case "volley": this.volley(e, rage ? 7 : 5, .22, 195); break;
      case "rush": {
        const to = zt(e, dir, Math.min(St(e, h) + 70, 400)); Ft(to); const time = St(e, to) / 710;
        this.warn("line", e, e, 25, t, () => { e.direction = At(e, to); e.rush = time; e.attack = 1; this.event("shoot", e, 25, 0, to); }, to); e.wait = t + time + .22; break;
      }
      case "slam": this.strike(e, { x: e.x, y: e.y }, 96, t, 21, rage ? 16 : 12); e.wait = t + .7; break;
      case "triple": {
        const at = { x: h.x, y: h.y }; this.strike(e, at, 58, t, 16);
        for (const s of [-1, 1]) { const side = zt(at, dir + s * Math.PI / 2, 98); Ft(side); this.strike(e, side, 52, t + .24, 16); }
        e.wait = t + .75; break;
      }
      case "rain": {
        for (let i = 0; i < 8; i++) { const at = i ? { x: 60 + Math.random() * 520, y: 96 + Math.random() * 204 } : { x: h.x, y: h.y }; Ft(at); this.strike(e, at, 40, .85 + i * .13, 15); }
        e.wait = 2.1; break;
      }
      case "spiral": {
        for (let k = 0; k < 4; k++) this.after(.35 + k * .28, () => { if (e.hp <= 0) return; e.attack = 1; this.event("shoot", e, 10); for (let i = 0; i < 12; i++) this.bullet("enemy", e, ei * i / 12 + k * .17, 128, 5, 11); });
        e.wait = 1.9; break;
      }
    }
  }
}
const TAU2 = Math.PI * 2;
