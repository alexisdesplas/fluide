// Données de l'appli, rangées selon le Système Fluide : profil + matrice de volume, cycle en cours,
// exercices (avec préférences), séances types, séances faites, habitudes. Tout vit dans le localStorage.

import { CATALOGUE } from "./exercices.js";
import { athleticCap } from "./athletic.js";

const KEY = "fluid-v1";
const DAY = 86400000;
// Challenge corde d'Alexis : semaine 1 commencée le lundi 19/10/2026.
const CORDE_START = new Date(2026, 9, 19).getTime();

export const MUSCLES = ["Pecs", "Dos", "Épaules", "Biceps", "Triceps", "Quadris", "Ischios", "Fessiers", "Mollets", "Abdos"];
// Groupes du catalogue hors matrice Fluide : leurs séries ne comptent pas dans l'objectif.
export const GROUPS = [...MUSCLES, "Avant-bras", "Échauffement", "Mobilité"];

export const STATUS = {
  maintien: { label: "Maintenir", range: [4, 8], def: 6 },
  focus: { label: "Progresser", range: [10, 16], def: 12 },
  faible: { label: "Point faible", range: [16, 22], def: 18 }
};

// Objectif de chaque muscle : il fixe les reps et le repos de ses séries (le statut, lui, fixe le volume).
// main : premier exercice d'un gros muscle dans la séance ; other : le reste.
export const GOALS = {
  force: { label: "Force", desc: "Charges lourdes, 4 à 8 reps, 2 min 30 à 3 min de repos.", main: [4, 6, 180], other: [5, 8, 150] },
  hypertrophie: { label: "Hypertrophie", desc: "8 à 15 reps selon l'exercice, 1 min 15 à 2 min 30 de repos." },
  endurance: { label: "Endurance", desc: "Séries longues, 15 à 20 reps, 45 s de repos.", main: [15, 20, 45], other: [15, 20, 45] }
};
export const goalOf = m => state.matrix[m]?.goal || "hypertrophie";

export const CYCLES = {
  volume: { label: "Volume", desc: "Beaucoup de séries, RPE 6-8, reps 8-15. On accumule le travail.", rpe: 7 },
  intensite: { label: "Intensité", desc: "Charges lourdes, volume réduit, RPE 8-9, reps 4-8.", rpe: 8.5 },
  specialisation: { label: "Spécialisation", desc: "Volume concentré sur 1-2 points faibles, le reste en maintien.", rpe: 8 }
};

export const PREFS = {
  aime: "Favori",
  neutre: "Neutre",
  evite: "Je n'aime pas",
  douleur: "Douleur"
};

// Formats d'un exercice. EMOM : un round par intervalle ; Tabata : effort / repos.
export const FORMATS = { series: "Séries", emom: "EMOM", tabata: "Tabata" };
export const FORMAT_DEFAULTS = {
  emom: { rounds: 10, every: 60, repsMin: 5, repsMax: 5 },
  tabata: { rounds: 8, work: 20, off: 10, repsMin: 10, repsMax: 10 }
};
export const isInterval = x => x?.format === "emom" || x?.format === "tabata";
// AMRAP : un circuit d'exercices enchaînés sans repos, autant de tours que possible dans le temps donné.
// Ses exercices forment un groupe ; le premier porte le chrono (clock, target.time). Un tour vaut une série par exercice.
export const isAmrap = x => x?.format === "amrap";
export const amrapMembers = (list, i) => groupOf(list, i)?.members || [i];

// Équivalence pour l'objectif Fluide : un Tabata de 8 rounds compte 2 séries, un EMOM 1 série par tranche de 3 minutes.
// Tabata compté au temps d'effort (80 s = 1 série) : 8 × 20 s = 2 séries, comme validé ; 10 × 30 s = 4 séries.
const roundsToSets = (format, rounds, work = 20) => (!rounds ? 0 : format === "tabata" ? Math.max(1, Math.round((rounds * work) / 80)) : format === "emom" ? Math.ceil(rounds / 3) : rounds);
export const entrySets = e => (isInterval(e) ? roundsToSets(e.format, e.sets.length, e.target?.work ?? e.work) : e.sets.length);
export const itemSets = it => (isInterval(it) ? roundsToSets(it.format, it.rounds, it.work) : it.sets);

// Superset / triset : exercices en séries qui se suivent avec le même groupe. On enchaîne sans repos,
// le repos du dernier exercice tombe après le tour complet. Marche pour les séances types comme pour la séance en cours.
export const GROUP_MAX = 3;
export function groupOf(list, i) {
  const g = list[i]?.group;
  if (!g) return null;
  let from = i, to = i;
  while (from > 0 && list[from - 1].group === g) from--;
  while (to < list.length - 1 && list[to + 1].group === g) to++;
  if (to === from) return null;
  const members = Array.from({ length: to - from + 1 }, (_, k) => from + k);
  return { members, pos: i - from, label: members.length === 2 ? "Superset" : "Triset", last: i === to };
}
export const canLink = (list, i) => {
  const a = list[i], b = list[i + 1];
  if (!a || !b || isInterval(a) || isInterval(b)) return false;
  if (a.group && a.group === b.group) return true; // déjà liés : on peut délier
  return (groupOf(list, i)?.members.length || 1) + (groupOf(list, i + 1)?.members.length || 1) <= GROUP_MAX;
};
// Lie (ou délie) l'élément i et le suivant. Délier coupe le groupe en deux ; un exercice seul perd son groupe.
export function toggleLink(list, i) {
  const a = list[i], b = list[i + 1];
  if (a.group && a.group === b.group) {
    const g = uid();
    for (let k = i + 1; k < list.length && list[k].group === a.group; k++) list[k].group = g;
  } else {
    const g = a.group || uid(), old = b.group;
    for (let k = i + 1; k < list.length && (k === i + 1 || (old && list[k].group === old)); k++) list[k].group = g;
    a.group = g;
  }
  list.forEach((x, k) => { if (x.group && !groupOf(list, k)) delete x.group; });
  save();
}
// Repos réel d'un élément : rien entre deux exercices d'un groupe, le repos prévu après le dernier.
export const restAfter = (list, i) => { const g = groupOf(list, i); return g && !g.last ? 0 : list[i].rest ?? list[i].target?.rest ?? 0; };

// Matériel d'un exercice : il fixe les pas de charge (barre, haltères à l'unité, pile de la machine en lbs).
export const EQUIPS = { barre: "Barre", halteres: "Haltères", poulie: "Poulie", machine: "Machine", smith: "Smith", kettlebell: "Kettlebell", elastique: "Élastique", pdc: "Poids du corps" };

// Matériel de la salle, par famille. Le programme, les alternatives et les variantes ne proposent que celui-là.
export const GEAR = {
  machine: { label: "Machines et poulies", equips: ["machine", "poulie", "smith"] },
  barre: { label: "Barres", equips: ["barre"] },
  halteres: { label: "Haltères", equips: ["halteres"] },
  kettlebell: { label: "Kettlebells", equips: ["kettlebell"] },
  elastique: { label: "Élastiques", equips: ["elastique"] },
  pdc: { label: "Poids du corps", equips: ["pdc"] }
};
// Lieux de la séance : chacun a son matériel, ses charges et son matériel annexe. La salle porte le programme.
export const PLACES = { gym: { label: "À la salle", short: "Salle" }, home: { label: "Chez moi", short: "Chez moi" }, street: { label: "Au street", short: "Street" } };
export const EXTRAS = { bench: "Banc plat", incline: "Banc inclinable", pullup: "Barre de traction", dips: "Barres à dips", rings: "Anneaux ou sangles", chair: "Chaise solide" };
// Valeurs de départ, données par Alexis le 05/11/2026 : salle complète, 2 haltères de 5 kg à la maison, barre et dips au street.
// dumbbells, kettlebells : charges qu'on a (null : toute la gamme). barbellMax : charge max sur la barre (null : sans limite).
const defaultPlaces = () => ({
  gym: { gear: Object.keys(GEAR), dumbbells: null, kettlebells: null, barbellMax: null, extras: Object.keys(EXTRAS) },
  home: { gear: ["halteres", "pdc"], dumbbells: [5], kettlebells: [], barbellMax: null, extras: ["chair"] },
  street: { gear: ["pdc"], dumbbells: [], kettlebells: [], barbellMax: null, extras: ["pullup", "dips"] }
});
export const placeOf = key => state.profile.places[key] || state.profile.places.gym;
export const sessionPlaceKey = () => state.active?.place || "gym";
// Le programme se tient au matériel de la salle.
export const gearOf = () => placeOf("gym").gear;
// Matériel de la séance en cours (choisi avant de commencer), sinon celui de la salle.
export const sessionGear = () => state.active?.gear || gearOf();

// Ce qu'un exercice demande en plus de son matériel, lu dans son nom (le catalogue ne le dit pas).
// gym : équipement qu'on ne trouve qu'à la salle (pupitre, roue abdominale, lest…).
const NEEDS_GYM = /pupitre|support de bras|poignées|roue abdominale|chaise romaine|ghd|médecine-ball|ballon|swiss ball|sac (bulgare|de sable)|pneu|\blog\b|pierre d'atlas|harnais|cadre en bois|rouleau pour poignets|à la corde|sauts? sur boîte|boîte en pistolet|stepbox|poulie|câble|redressement assis incliné|extension du dos|extension de hanches inversée|extension inversée|hyperextension|ischio-jambiers-glutéaux|à 45 degrés|fixée au rack|développé svend/i;
const NEEDS_WEIGHT = /lest[ée]|(avec|et) poids|avec charge|charge additionnelle/i; // au poids du corps : il faut de quoi se lester
const NEEDS_RINGS = /anneaux|trx|sangles|(rowing|écarté|développé|extension des triceps|curl des ischio-jambiers)[^,]* en suspension|v-ups/i;
const NEEDS_PULLUP = /tractions?\b|muscle-up|levier avant|\bdrapeau$|planche arrière|suspen|relevé de jambes à la barre|rowing inversé$|prise garhammer/i;
const NEEDS_DIPS = /\bdips\b(?! (sur|triceps|entre))|barres parallèles/i;
const NEEDS_INCLINE = /incliné|décliné|araignée|seal row|support (pour la )?poitrine/i;
const NEEDS_BENCH = /banc|\bcouché(?!e)|larsen|(développé|écartés?) poliquin|développé tate|développé californien|de bas en haut|hip thrust|pull-over(?! avec haltères et jambes)/i;
const NEEDS_SEAT_LOADED = /\bassis/i;
const NEEDS_SEAT_BODY = /pompes? (inclinée|en déclinaison|diamant en déclinaison)|fente bulgare|squat sauté bulgare|pied surélevé|sur chaise|des chaises|montée sur boîte|sous une table/i;
const needsCache = new Map();
export function needsOf(e) {
  if (needsCache.has(e.name)) return needsCache.get(e.name);
  const n = new Set(), name = e.name, loaded = e.equip === "halteres" || e.equip === "barre";
  if (!["machine", "poulie", "smith"].includes(e.equip)) {
    if ((NEEDS_GYM.test(name) && !(e.equip === "barre" && /poulie|câble/i.test(name))) || (e.equip === "pdc" && NEEDS_WEIGHT.test(name))) n.add("gym");
    if (NEEDS_RINGS.test(name)) n.add("rings");
    else if (e.equip !== "elastique" && NEEDS_PULLUP.test(name)) n.add("pullup");
    if (e.equip !== "elastique" && NEEDS_DIPS.test(name)) n.add("dips");
    if (loaded && NEEDS_INCLINE.test(name) && !/élévation latérale inclinée/i.test(name)) n.add("incline");
    else if (loaded && NEEDS_BENCH.test(name) && !/au sol/i.test(name)) n.add(/hip thrust|pull-over/i.test(name) ? "seat" : "bench");
    else if (e.equip === "pdc" && /banc/i.test(name)) n.add(/incliné|décliné/i.test(name) ? "incline" : "bench");
    if ((loaded && NEEDS_SEAT_LOADED.test(name)) || (e.equip === "pdc" && NEEDS_SEAT_BODY.test(name))) n.add("seat");
  }
  needsCache.set(e.name, n);
  return n;
}
function needsMet(e, key) {
  const x = placeOf(key).extras;
  return [...needsOf(e)].every(n => (n === "gym" ? key === "gym"
    : n === "bench" ? x.includes("bench") || x.includes("incline")
    : n === "seat" ? x.includes("chair") || x.includes("bench") || x.includes("incline")
    : x.includes(n)));
}
// Exercice faisable : son matériel est coché et le lieu a ce qu'il demande. « Pas dans ma salle » ne vaut qu'à la salle.
export const available = (e, gear = sessionGear(), key = sessionPlaceKey()) =>
  !(e.absent && key === "gym") && gear.some(g => GEAR[g].equips.includes(e.equip)) && needsMet(e, key);

// Anciens noms de Fluide → noms de la base d'exercices : l'historique suit, l'id ne change pas.
const RENAMED = {
  "Développé couché": "Développé couché avec barre", "Développé incliné haltères": "Développé incliné avec haltères", "Écarté poulie": "Écartés à la poulie",
  "Pec deck": "Écarté à la machine pour pectoraux", "Dips": "Dips pour les pectoraux", "Tractions": "Traction", "Rowing barre": "Rowing barre buste penché",
  "Tirage vertical": "Tirage vertical à la poulie", "Tirage horizontal": "Rowing assis à la poulie", "Rowing haltère": "Rowing unilatéral avec haltère",
  "Rowing machine": "Rowing poitrine appuyée à la machine", "Développé épaules machine": "Presse à épaules à la machine",
  "Élévations latérales": "Élévation latérale avec haltères", "Élévations latérales poulie": "Élévation latérale à la poulie", "Face pull": "Face pull à la poulie",
  "Oiseau poulie": "Élévation Latérale Arrière Assise au Câble", "Curl barre": "Curl à la barre", "Curl marteau": "Curl prise marteau", "Curl incliné": "Curl incliné assis pour biceps",
  "Curl poulie": "Curl biceps à la barre avec câble", "Extension poulie": "Extension des triceps à la poulie avec barre droite",
  "Barre au front": "Extension des triceps allongé à la barre EZ", "Extension nuque": "Extension des triceps assis avec haltères", "Squat": "Squat avec barre",
  "Fentes bulgares": "Squat bulgare avec haltères", "Leg extension": "Extension des jambes", "Soulevé de terre roumain": "Soulevé de terre roumain",
  "Leg curl": "Curl des ischio-jambiers en position couchée", "Hip thrust": "Hip thrust à la barre", "Abduction machine": "Abduction de la hanche assis",
  "Mollets debout": "Élévation des mollets debout à la machine", "Mollets presse": "Presse à mollets", "Crunch poulie": "Crunch à la poulie à genoux",
  "Relevés de jambes": "Élévation des jambes suspendues"
};
const fromCatalogue = ([name, muscle, equip, photo, rank]) => ({ id: uid(), name, muscle, equip, photo, rank, pref: "neutre", note: "" });
// Photos du mouvement (départ, arrivée) servies par jsDelivr, figées sur une version du dépôt free-exercise-db.
const PHOTOS = "https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@f00c92c7dcf1216a928a52c3706c7ce8e2f71ed5/exercises";
export const exercisePhotos = e => (e?.photo && !e.photo.startsWith("edb:") ? [0, 1].map(i => `${PHOTOS}/${e.photo}/${i}.jpg`) : null);
// Essai : animation 3D d'ExerciseDB (version gratuite, licence des GIF non écrite, à ne pas garder sans accord).
export const exerciseGif = e => (e?.photo?.startsWith("edb:") ? `https://static.exercisedb.dev/media/${e.photo.slice(4)}.gif` : null);
export const hasMovement = e => Boolean(exercisePhotos(e) || exerciseGif(e));

// Charges possibles selon le matériel, toujours stockées en kg. Machine et poulie : pile par 5 lbs.
const range = (from, to, step) => Array.from({ length: Math.round((to - from) / step) + 1 }, (_, i) => Math.round((from + i * step) * 100) / 100);
const LB = 0.45359237;
const SCALES = {
  barre: range(0, 300, 2.5),
  smith: range(0, 300, 2.5),
  pdc: range(0, 100, 2.5),
  elastique: range(0, 100, 2.5),
  kettlebell: [0, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 44, 48],
  halteres: [0, ...range(1, 10, 1), ...range(12, 60, 2)],
  machine: range(0, 300, 5).map(lb => Math.round(lb * LB * 10) / 10),
  poulie: range(0, 300, 5).map(lb => Math.round(lb * LB * 10) / 10)
};
// Machine et poulie se lisent en lbs, comme sur la pile ; barre, haltères et le reste en kg.
export const inLbs = equip => equip === "machine" || equip === "poulie";
// Pile d'une machine précise : par 5 lbs jusqu'à « from », puis par « step » (extension des jambes : 15 en 15 après 80).
export const STACK_STEPS = [5, 10, 15, 20];
const stackScale = ({ from, step }) => [...range(0, from, 5), ...range(from + step, Math.max(300, from + step * 10), step)].map(lb => Math.round(lb * LB * 10) / 10);
// stack : la pile réglée sur l'exercice (sans effet hors machine et poulie).
export const weightScale = (equip, stack) => (stack && inLbs(equip) ? stackScale(stack) : SCALES[equip] || SCALES.barre);
export const nearestWeight = (equip, w, stack) => weightScale(equip, stack).reduce((a, b) => (Math.abs(b - w) < Math.abs(a - w) ? b : a));
export const nextWeight = (equip, w, stack) => weightScale(equip, stack).find(x => x > w + 0.01) ?? w;
export const toLbs = w => Math.round(w / LB);
export const fromLbs = n => Math.round(n * LB * 10) / 10;
// Les haltères se comptent à l'unité : la moitié de la barre, et inversement.
const convertWeight = (from, to, w) => nearestWeight(to, to === "halteres" && from !== "halteres" ? w / 2 : from === "halteres" && to !== "halteres" ? w * 2 : w);
// Charges qu'on a sous la main selon le lieu (null : pas de limite).
export function placeLoads(equip, key = sessionPlaceKey()) {
  const p = placeOf(key);
  if (equip === "halteres") return p.dumbbells;
  if (equip === "kettlebell") return p.kettlebells;
  if (equip === "barre" && p.barbellMax) return SCALES.barre.filter(w => w <= p.barbellMax);
  return null;
}
// Charge courante d'un exercice jamais fait (par haltère pour les haltères) : sert à juger une charge trop légère.
const ISOLATION = /élévation|écarté|curl|extension|kickback|oiseau|rotation|haussement|flexion|inclinaison|pull-over|volant|around/i;
function typicalLoad(e) {
  if (e.equip === "kettlebell") return BIG.includes(e.muscle) ? 16 : 12;
  const small = ISOLATION.test(e.name);
  if (e.equip === "barre") return small ? 20 : BIG.includes(e.muscle) ? 40 : 30;
  return small ? 8 : BIG.includes(e.muscle) ? 20 : 14;
}
// La charge visée au lieu du jour. ok : à peu près la bonne charge. light : au moins la moitié, on garde l'exercice
// en tempo lent avec plus de reps. no : trop léger, ou seulement beaucoup trop lourd.
export function loadFit(equip, want, key = sessionPlaceKey()) {
  const loads = placeLoads(equip, key);
  if (!loads) return { fit: "ok", weight: want };
  if (!loads.length) return { fit: "no", weight: want };
  const sorted = [...loads].sort((a, b) => a - b);
  const lower = sorted.findLast(w => w <= want + 0.01), upper = sorted.find(w => w > want + 0.01);
  if (lower !== undefined && lower / want >= 0.85) return { fit: "ok", weight: lower };
  if (upper !== undefined && upper / want <= 1.25) return { fit: "ok", weight: upper };
  if (lower !== undefined && lower / want >= 0.5) return { fit: "light", weight: lower };
  return { fit: "no", weight: lower ?? upper };
}
const wantOf = e => lastPerformance(e.id)?.maxWeight || typicalLoad(e);
export const reachable = (e, key = sessionPlaceKey()) => !placeLoads(e.equip, key) || loadFit(e.equip, wantOf(e), key).fit !== "no";
// Matériel d'une ligne de séance : celui choisi pour la séance, sinon celui de l'exercice.
export const equipOf = e => e.equip || exercise(e.exerciseId)?.equip || "barre";

// Haut / Bas sur 4 jours : chaque muscle 2x par semaine (noms de la base d'exercices).
const SEED_TEMPLATES = [
  ["Haut A", [["Développé couché avec barre", 3, 6, 10, 60, 150], ["Rowing barre buste penché", 3, 8, 12, 50, 120], ["Développé militaire", 3, 8, 12, 35, 120], ["Élévation latérale avec haltères", 3, 12, 15, 8, 60], ["Curl à la barre", 2, 10, 12, 25, 60], ["Extension des triceps à la poulie avec barre droite", 2, 10, 12, 25, 60]]],
  ["Bas A", [["Squat avec barre", 3, 6, 10, 80, 180], ["Soulevé de terre roumain", 3, 8, 12, 60, 120], ["Extension des jambes", 2, 12, 15, 40, 60], ["Élévation des mollets debout à la machine", 3, 10, 15, 40, 60], ["Crunch à la poulie à genoux", 2, 10, 15, 30, 60]]],
  ["Haut B", [["Traction", 3, 6, 10, 0, 150], ["Développé incliné avec haltères", 3, 8, 12, 22, 120], ["Rowing assis à la poulie", 3, 10, 12, 50, 90], ["Face pull à la poulie", 2, 12, 15, 15, 60], ["Curl prise marteau", 2, 10, 12, 14, 60], ["Extension des triceps allongé à la barre EZ", 2, 10, 12, 25, 60]]],
  ["Bas B", [["Presse à cuisses", 3, 10, 12, 120, 120], ["Hip thrust à la barre", 3, 8, 12, 80, 120], ["Curl des ischio-jambiers en position couchée", 3, 10, 12, 35, 60], ["Presse à mollets", 3, 12, 15, 80, 60], ["Élévation des jambes suspendues", 2, 10, 15, 0, 60]]]
];

export const uid = () => Math.random().toString(36).slice(2, 10);
export const dayKey = (t = Date.now()) => new Date(t).toLocaleDateString("sv-SE"); // AAAA-MM-JJ, heure locale
export const startOfDay = t => { const d = new Date(t); d.setHours(0, 0, 0, 0); return d.getTime(); };
export const startOfWeek = t => { const d = new Date(startOfDay(t)); return d.getTime() - ((d.getDay() + 6) % 7) * DAY; };
// n semaines plus tard, à la même heure locale (un lundi reste un lundi au changement d'heure).
export const addWeeks = (t, n) => { const d = new Date(t); d.setDate(d.getDate() + 7 * n); return d.getTime(); };
// Semaines entre deux lundis : arrondi, l'écart fait une heure de plus ou de moins au changement d'heure.
const weeksBetween = (a, b) => Math.round((startOfWeek(b) - startOfWeek(a)) / (7 * DAY));

// Tabata d'exercices variés, un exercice par round (collé depuis le coach, Réglages › Programme › Coller du coach) :
// un exercice caché (circuit) qui porte la liste des mouvements et son format. Il devient la séance d'un muscle
// (profile.circuits[muscle]) : il remplace alors les exercices de ce muscle dans les séances types et le programme généré.
// Comme le melting pot : jamais proposé comme alternative ni dans le catalogue.
// Posé d'office : le Tabata épaules de la vidéo d'Alexis (24/11/2026, « 10 minute lightweight dumbbell shoulder workout »).
export const SHOULDER_TABATA = {
  name: "Tabata épaules", muscle: "Épaules", equip: "halteres",
  moves: ["Élévation frontale alternée + rowing menton", "Ouverture des deltoïdes arrière", "Push press", "Double élévation frontale, prise pronation",
    "Développé Arnold", "Oiseau penché", "Élévation frontale alternée, marteau puis pronation", "Élévation latérale", "Développé épaules", "Élévation frontale avec rotation"],
  rounds: 10, work: 30, off: 30, reps: 12, weight: 5
};
// st : l'état passé à la migration (state n'existe pas encore pendant le chargement).
export function circuitExercise(def, st = state) {
  let e = st.exercises.find(x => x.circuit && x.name.toLowerCase() === def.name.toLowerCase());
  if (!e) st.exercises.push(e = { id: uid(), name: def.name, pref: "neutre", note: "", circuit: true });
  return Object.assign(e, { muscle: def.muscle, equip: def.equip, moves: def.moves,
    tabata: { rounds: def.rounds, work: def.work, off: def.off, reps: def.reps, weight: def.weight } });
}
export const circuitItem = e => ({ id: uid(), exerciseId: e.id, format: "tabata", rounds: e.tabata.rounds, work: e.tabata.work, off: e.tabata.off,
  repsMin: e.tabata.reps, repsMax: e.tabata.reps, weight: e.tabata.weight });
export const circuitFor = (m, st = state) => { const id = st.profile.circuits?.[m]; return (id && st.exercises.find(e => e.id === id)) || null; };
export const circuitsOf = m => state.exercises.filter(e => e.circuit && e.muscle === m && e.tabata);
export const tabataMoves = e => exercise(e.exerciseId)?.moves || null;
// Chaque séance type qui travaille le muscle le travaille avec le Tabata, à la place de son premier exercice de ce muscle ;
// les autres sortent (un ancien Tabata du muscle compris). Les mouvements à faire progresser restent.
// Renvoie le nombre de séances changées.
export function applyCircuit(m, templates = state.templates, st = state) {
  const c = circuitFor(m, st);
  if (!c) return 0;
  const muscleOf = id => st.exercises.find(e => e.id === id)?.muscle;
  const keep = new Set(st.profile.focus || []);
  let changed = 0;
  for (const t of templates) {
    const out = t.items.filter(it => muscleOf(it.exerciseId) === m && it.exerciseId !== c.id && !keep.has(it.exerciseId) && it.format !== "amrap");
    const has = t.items.some(it => it.exerciseId === c.id);
    if (!out.length) continue;
    const at = t.items.indexOf(out[0]);
    t.items = t.items.flatMap((it, i) => (i === at && !has ? [circuitItem(c)] : out.includes(it) ? [] : [it]));
    t.items.forEach((x, k) => { if (x.group && !groupOf(t.items, k)) delete x.group; });
    changed++;
  }
  return changed;
}
// id : le Tabata qui devient la séance du muscle, ou null pour revenir aux exercices (les séances types gardent leur Tabata).
export function setCircuit(m, id) {
  const p = state.profile;
  p.circuits = { ...p.circuits };
  if (id) p.circuits[m] = id; else delete p.circuits[m];
  const n = id ? applyCircuit(m) : 0;
  save();
  return n;
}

function seed() {
  const exercises = CATALOGUE.map(fromCatalogue);
  const byName = n => exercises.find(e => e.name === n).id;
  const templates = SEED_TEMPLATES.map(([name, items]) => ({
    id: uid(), name,
    items: items.map(([ex, sets, repsMin, repsMax, weight, rest]) => ({ id: uid(), exerciseId: byName(ex), sets, repsMin, repsMax, weight: nearestWeight(exercises.find(e => e.name === ex).equip, weight), rest }))
  }));
  const matrix = {};
  for (const m of MUSCLES) matrix[m] = { status: ["Pecs", "Dos", "Épaules", "Quadris"].includes(m) ? "focus" : "maintien" };
  for (const m of MUSCLES) matrix[m].target = STATUS[matrix[m].status].def;
  const st = {
    version: 1,
    profile: { goal: "Prise de muscle", level: "Intermédiaire", days: 4, split: "hautbas", stepsTarget: 8000, warmup: "Corde à sauter 3-5 min", endurance: "corde", enduranceStart: CORDE_START, endurancePaused: true, circuits: {}, focus: [], places: defaultPlaces(), place: "gym" },
    matrix,
    cycle: { type: "volume", start: startOfWeek(Date.now()), weeks: 6 },
    cycles: [],
    exercises, templates,
    sessions: [], habits: {}, active: null
  };
  st.profile.circuits = { "Épaules": circuitExercise(SHOULDER_TABATA, st).id };
  applyCircuit("Épaules", st.templates, st);
  return st;
}

function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) return migrate(JSON.parse(raw));
  } catch {}
  return withPrograms(seed());
}

// Données d'avant la base d'exercices : les anciens noms sont renommés (même id, l'historique suit),
// puis chaque exercice de la base est ajouté ou complété (muscle, matériel, photos, popularité).
function migrate(st) {
  for (const e of st.exercises) if (RENAMED[e.name] && !st.exercises.some(x => x.name === RENAMED[e.name])) e.name = RENAMED[e.name];
  const byName = new Map(st.exercises.map(e => [e.name, e]));
  for (const row of CATALOGUE) {
    const e = byName.get(row[0]);
    if (!e) st.exercises.push(fromCatalogue(row));
    else { Object.assign(e, { muscle: row[1], equip: e.rank !== undefined ? e.equip : e.equip || row[2], photo: row[3], rank: row[4] }); delete e.sw; }
  }
  for (const e of st.exercises) e.equip = e.equip || "barre";
  // Charges hors des pas du matériel (20 kg sur une pile par 5 lbs…) : calées sur la valeur la plus proche.
  const equipOf_ = id => st.exercises.find(e => e.id === id)?.equip || "barre";
  for (const t of st.templates) for (const it of t.items) if (typeof it.weight === "number") it.weight = nearestWeight(equipOf_(it.exerciseId), it.weight);
  // Objectif jamais choisi : le challenge corde est en cours, il sert d'échauffement. null veut dire « aucun », on le garde.
  if (st.profile.endurance === undefined) Object.assign(st.profile, { endurance: "corde", enduranceStart: CORDE_START });
  // « À définir » (séries longues, repos court) devient l'objectif endurance du muscle.
  for (const m of st.profile.define || []) if (st.matrix[m] && !st.matrix[m].goal) st.matrix[m].goal = "endurance";
  delete st.profile.define;
  // Lieux : la salle a tout, la maison et le street partent du matériel donné par Alexis.
  if (!st.profile.places) { st.profile.places = defaultPlaces(); st.profile.place = "gym"; delete st.profile.gear; }
  // 24/11/2026 : le plan corde passe en pause (Alexis ne fait plus que des échauffements à la corde). Il se relance dans Ta semaine.
  if (st.profile.endurancePaused === undefined) st.profile.endurancePaused = true;
  // Tabata épaules à la place des exercices d'épaules, posé une fois ; il se change dans le réglage du muscle Épaules.
  if (!st.profile.circuits) {
    st.profile.circuits = st.profile.shoulderTabata === false ? {} : { "Épaules": circuitExercise(SHOULDER_TABATA, st).id };
    applyCircuit("Épaules", st.templates, st);
  }
  delete st.profile.shoulderTabata;
  st.profile.focus ||= [];
  return withPrograms(st);
}

// Programmes enregistrés : avant eux, les séances types formaient un seul programme sans nom.
// Le programme en cours garde ses séances dans state.templates (tout le reste de l'app y lit) ; les autres les gardent chez eux.
function withPrograms(st) {
  if (!Array.isArray(st.programs) || !st.programs.length) {
    const id = uid();
    st.programs = [{ id, name: "Mon programme", split: st.profile.split || "perso", templates: [], week: Array(7).fill(null), createdAt: Date.now() }];
    st.programId = id;
  }
  if (!st.programs.some(p => p.id === st.programId)) st.programId = st.programs[0].id;
  for (const p of st.programs) { if (!Array.isArray(p.week) || p.week.length !== 7) p.week = Array(7).fill(null); p.templates ||= []; }
  return st;
}

export let state = load();
// Après le chargement du module (les fonctions plus bas sont alors prêtes) : charges des séances types à jour.
queueMicrotask(() => { if (syncLoads()) save(true); });
const listeners = new Set();

// quiet : on enregistre sans redessiner (steppers, champs en cours de saisie).
// Chaque enregistrement prévient aussi la synchro du compte, s'il y en a un.
const persisters = new Set();
export function save(quiet = false) {
  try { localStorage.setItem(KEY, JSON.stringify(state)); } catch {}
  persisters.forEach(fn => fn());
  if (!quiet) listeners.forEach(fn => fn());
}
export const subscribe = fn => listeners.add(fn);
export const onPersist = fn => persisters.add(fn);

// Import d'un fichier ou données du compte : on les remet au format du jour avant de les prendre.
export function replaceState(next) {
  state = migrate(next);
  save();
}

// ——— Lecture

// pending : Tabatas d'un texte du coach en cours d'aperçu, pas encore ajoutés (ils passent avant, pour montrer la version collée).
let pending = [];
export const exercise = id => pending.find(e => e.id === id) || state.exercises.find(e => e.id === id);
export const clearPending = () => { pending = []; };
// Séances d'un programme pas encore validé (aperçu) : elles se modifient comme des séances types,
// mais rien ne rejoint tes séances avant « Utiliser ce programme ».
let drafts = [];
export const setDrafts = list => { drafts = list; };
export const isDraft = id => drafts.some(t => t.id === id);
export const template = id => state.templates.find(p => p.id === id) || drafts.find(p => p.id === id);
export const session = id => state.sessions.find(s => s.id === id);

// Où on en est dans le bloc : semaines 1 à N, puis une semaine de deload.
// Pendant une reprise après une pause, la semaine ne compte pas dans le bloc : il repart le lundi qui la suit.
export function cyclePosition(t = Date.now()) {
  const c = state.cycle;
  const reprise = inReprise(t);
  // shift : semaines de pause ajoutées au bloc ; start reste le vrai départ (le bilan compte ses séances depuis là).
  const week = weeksBetween(addWeeks(c.start, c.shift || 0), t) + 1;
  const deload = !reprise && week === c.weeks + 1;
  const over = !reprise && week > c.weeks + 1;
  return { week, weeks: c.weeks, deload, over, reprise, label: CYCLES[c.type].label };
}

// 1RM estimé (Epley) : une série de 1 rep vaut sa charge.
export const e1rm = (w, r) => (r <= 1 ? w : w * (1 + r / 30));

// Charge réelle d'une série : une poulie démultipliée (ratio ½) ne déplace que la moitié de la pile.
// Les séries gardent la valeur lue sur la pile et le ratio du moment : l'historique reste comparable d'une poulie à l'autre.
export const effWeight = s => s.weight * (s.ratio || 1);
export const ratioOf = id => exercise(id)?.ratio || 1;
// Valeur à mettre sur la pile pour une charge réelle donnée, calée sur les pas de l'exercice.
export const pileFor = (id, equip, w) => nearestWeight(equip, w / ratioOf(id), exercise(id)?.stack);
export const setVolume = s => effWeight(s) * s.reps;
export const sessionVolume = s => s.entries.reduce((a, e) => a + e.sets.reduce((b, x) => b + setVolume(x), 0), 0);
// Séries au sens Fluide : un Tabata de 8 rounds compte 2 séries, un EMOM 1 série par tranche de 3 rounds.
export const sessionSets = s => s.entries.reduce((a, e) => a + entrySets(e), 0);

export const history = () => [...state.sessions].sort((a, b) => b.startedAt - a.startedAt);

// Séries faites par muscle sur une semaine (lundi → dimanche), séance en cours comprise.
export function weeklySets(t = Date.now()) {
  const from = startOfWeek(t), to = from + 7 * DAY;
  const out = Object.fromEntries(MUSCLES.map(m => [m, 0]));
  const all = state.active ? [...state.sessions, state.active] : state.sessions;
  for (const s of all) {
    if (s.startedAt < from || s.startedAt >= to) continue;
    for (const e of s.entries) {
      const m = exercise(e.exerciseId)?.muscle;
      if (m in out) out[m] += entrySets(e);
    }
  }
  return out;
}

// Compteur Fluide de la semaine : part de la cible remplie, muscle par muscle, plafonnée à 100 %
// pour qu'un muscle en trop ne compense pas un muscle en retard.
export function weeklyGoal(t = Date.now()) {
  const done = weeklySets(t);
  let filled = 0, total = 0, ok = 0, count = 0, sets = 0;
  for (const m of MUSCLES) {
    const target = state.matrix[m].target;
    if (!target) continue;
    count++; total += target; sets += done[m];
    filled += Math.min(done[m], target);
    if (done[m] >= target) ok++;
  }
  return { pct: total ? Math.round((filled / total) * 100) : 0, ok, count, sets, total };
}

// Ordre de proposition : favoris, puis exercices déjà faits, puis les plus courants de la base.
const PREF_RANK = { aime: 0, neutre: 1, evite: 2, douleur: 3 };
export const byUsefulness = (a, b) => PREF_RANK[a.pref] - PREF_RANK[b.pref] || (lastPerformance(b.id) ? 1 : 0) - (lastPerformance(a.id) ? 1 : 0) || (a.rank ?? 999) - (b.rank ?? 999) || a.name.localeCompare(b.name);

// Alternatives quand la machine est prise : même muscle, jamais un exercice en douleur.
export function alternatives(exerciseId) {
  const ex = exercise(exerciseId);
  const all = state.exercises.filter(e => e.id !== exerciseId && e.muscle === ex.muscle && e.pref !== "douleur" && !e.mix && !e.circuit);
  const here = all.filter(e => available(e) && reachable(e));
  return (here.length ? here : all).sort(byUsefulness);
}

// Melting pot : un Tabata ou un EMOM d'exercices choisis sur le moment, sans les saisir. Un par muscle,
// ses rounds comptent pour ce muscle. Jamais proposé dans un programme généré, ni comme alternative.
export function meltingPot(muscle) {
  let e = state.exercises.find(x => x.mix && x.muscle === muscle);
  if (!e) state.exercises.push(e = { id: uid(), name: "Melting pot", muscle, equip: "pdc", pref: "neutre", note: "", mix: true });
  return e;
}

// Même mouvement, autre matériel : « Développé couché avec barre » → « … avec haltères », « … à la machine », « … à la Smith Machine ».
// Le nom sans son matériel sert de clé ; par matériel, l'exercice le plus utile (jamais un exercice en douleur, sauf celui en cours).
const EQUIP_WORDS = /\s+(?:avec|à|au|aux|sur)\s+(?:la\s+|le\s+|une?\s+)?(?:barre(?:\s+ez)?|haltères?|machine(?:\s+smith)?|smith(?:\s+machine)?|poulie(?:\s+(?:basse|haute))?|câbles?|kettlebells?|élastiques?|poids\s+du\s+corps)(?=\s|$)/g;
const movement = name => name.toLowerCase().replace(EQUIP_WORDS, "").replace(/\s+/g, " ").trim();
export function variants(exerciseId) {
  const ex = exercise(exerciseId), key = movement(ex.name), out = { [ex.equip]: ex };
  for (const e of state.exercises.filter(e => e.muscle === ex.muscle && e.id !== ex.id && e.pref !== "douleur" && available(e) && reachable(e) && movement(e.name) === key).sort(byUsefulness))
    out[e.equip] ||= e;
  return out;
}

// Durée estimée : 45 s d'effort par série + le repos prévu, plus l'échauffement.
// Un superset n'a pas de repos entre ses exercices : seul le repos du dernier compte.
export const estimate = t => Math.round((t.items.reduce((a, it, i) =>
  a + (it.format === "emom" ? it.rounds * it.every : it.format === "tabata" ? it.rounds * (it.work + it.off) + 60 : it.sets * (45 + restAfter(t.items, i))), 0) + 300) / 60);

// Séries prévues par muscle si on fait chaque séance type une fois.
export const plannedSets = () => plannedSetsOf(state.templates);

// Performances d'un exercice, une ligne par séance, de la plus ancienne à la plus récente.
// Les rounds d'EMOM et de Tabata n'y entrent pas : charges sous-maximales, elles fausseraient le 1RM.
// Les séries en tempo lent non plus (charge trop légère pour le lieu) : la salle repart de ta vraie charge.
// Les séances de reprise non plus (charges allégées après une pause) : la suite repart de la charge d'avant.
export function exerciseHistory(exerciseId, before = Infinity) {
  const rows = [];
  for (const s of state.sessions) {
    if (s.startedAt >= before || s.reprise) continue;
    const sets = s.entries.filter(e => e.exerciseId === exerciseId && !isInterval(e) && !e.tempo).flatMap(e => e.sets);
    if (!sets.length) continue;
    rows.push({
      sessionId: s.id, date: s.startedAt, sets,
      best1rm: Math.max(...sets.map(x => e1rm(effWeight(x), x.reps))),
      maxWeight: Math.max(...sets.map(effWeight)),
      volume: sets.reduce((a, x) => a + setVolume(x), 0)
    });
  }
  return rows.sort((a, b) => a.date - b.date);
}

export const lastPerformance = (exerciseId, before) => exerciseHistory(exerciseId, before).at(-1) || null;

// Surcharge progressive, objectif hypertrophie (double progression) : on monte les reps dans la fourchette, puis la charge.
// - La charge monte quand toutes les séries de travail atteignent le haut de la fourchette, ou dès qu'une série le dépasse
//   (la charge prévue était trop légère). De combien : d'après le 1RM estimé de la meilleure série, la charge qui fait
//   le bas de la fourchette avec 2 reps en réserve, au moins un pas de matériel. Une charge de départ mal calculée
//   se rattrape donc en une séance. Mouvement à faire progresser : dès qu'une série touche le haut de la fourchette.
// - Une charge plus lourde que prévu devient la nouvelle base (on part de la charge la plus lourde faite).
// - Toutes les séries de travail sous le bas de la fourchette : trop lourd, la charge redescend au même calcul.
// - Repère athlétique atteint (js/athletic.js) : la charge ne monte plus, les reps et le tempo prennent le relais.
// hint : charge (un pas), jump (recalée, plus d'un pas), down (trop lourd), cap (repère atteint), reps (même charge).
export function progressFrom(sets, item, focus = isFocus(item.exerciseId)) {
  const ex = exercise(item.exerciseId), equip = ex?.equip, stack = ex?.stack, ratio = ratioOf(item.exerciseId);
  const top = Math.max(...sets.map(effWeight));
  const work = sets.filter(s => Math.abs(effWeight(s) - top) < 0.01);
  const low = Math.min(...work.map(s => s.reps)), high = Math.max(...work.map(s => s.reps));
  const from = { weight: top, reps: high, sets: work.length };
  const pile = pileFor(item.exerciseId, equip, top);
  if (!(top > 0)) return { weight: pile, reps: Math.min(item.repsMax, low + 1), hint: "reps", from };
  const scale = weightScale(equip, stack);
  const below = w => scale.findLast(x => x * ratio <= w + 0.01) ?? scale[0]; // valeur de pile dont la charge réelle tient sous w
  const fit = Math.max(...work.map(s => e1rm(effWeight(s), s.reps))) / (1 + (item.repsMin + 2) / 30);
  const up = high > item.repsMax || (work.length >= item.sets && low >= item.repsMax) || (focus && high >= item.repsMax);
  if (up) {
    const step = nextWeight(equip, pile, stack);
    let w = Math.max(step, below(fit));
    const cap = athleticCap(ex, item.repsMin);
    if (cap !== null && w * ratio > cap + 0.01) {
      w = Math.max(pile, below(cap));
      if (w <= pile) return { weight: pile, reps: item.repsMax, hint: "cap", from };
    }
    return { weight: w, reps: item.repsMin, hint: w > step ? "jump" : "charge", from };
  }
  if (high < item.repsMin) {
    const prev = scale.findLast(x => x < pile - 0.01) ?? pile;
    return { weight: Math.min(prev, below(fit)), reps: item.repsMin, hint: "down", from };
  }
  return { weight: pile, reps: Math.min(item.repsMax, low + 1), hint: "reps", from };
}

export function suggestion(item, before) {
  const last = lastPerformance(item.exerciseId, before);
  if (!last) return { weight: item.weight, reps: item.repsMin, hint: null, last: null };
  return { ...progressFrom(last.sets, item), last };
}

// ——— Mouvements à faire progresser (Réglages) : en tête de leur séance, frais ; la charge monte dès qu'une série
// touche le haut de la fourchette. Trois au plus.
export const FOCUS_MAX = 3;
export const isFocus = id => (state.profile.focus || []).includes(id);
export function addFocus(exerciseId) {
  const p = state.profile, ex = exercise(exerciseId);
  p.focus = [...(p.focus || []).filter(id => id !== exerciseId), exerciseId].slice(-FOCUS_MAX);
  // Pas encore au programme : il entre en tête de la séance type qui travaille le plus ce muscle.
  let where = state.templates.find(t => t.items.some(it => it.exerciseId === exerciseId));
  let added = false;
  if (!where && state.templates.length) {
    const count = t => t.items.filter(it => exercise(it.exerciseId)?.muscle === ex.muscle).length;
    where = [...state.templates].sort((a, b) => count(b) - count(a))[0];
    const last = lastPerformance(exerciseId);
    const m = MUSCLES.includes(ex.muscle) ? ex.muscle : "Pecs";
    where.items.unshift({ id: uid(), exerciseId, format: "series", sets: 3, ...prescription(m, BIG.includes(m)),
      weight: last ? pileFor(exerciseId, ex.equip, last.maxWeight) : nearestWeight(ex.equip, typicalLoad(ex), ex.stack) });
    added = true;
  }
  save();
  return { template: where?.name || null, added };
}
export function removeFocus(exerciseId) {
  state.profile.focus = (state.profile.focus || []).filter(id => id !== exerciseId);
  save();
}

// Les exercices à faire progresser passent en tête de la séance (avec leur superset), dans l'ordre du programme.
function focusFirst(entries) {
  const blocks = [];
  for (let i = 0; i < entries.length; i++) {
    const g = groupOf(entries, i), members = g ? g.members : [i];
    blocks.push(members.map(k => entries[k]));
    i = members.at(-1);
  }
  const hot = b => b.some(e => isFocus(e.exerciseId));
  return [...blocks.filter(hot), ...blocks.filter(b => !hot(b))].flat();
}

// Charges en mémoire : après une séance, chaque séance type qui contient un exercice fait prend la charge de la prochaine fois
// (celle qu'affichent Aujourd'hui et le Programme). Rien après une reprise : la suite repart de la charge d'avant.
function rememberLoads(s) {
  if (s.reprise) return;
  const done = new Set(s.entries.filter(e => e.format === "series" && !e.tempo && e.sets.length).map(e => e.exerciseId));
  syncLoads(id => done.has(id));
}
// Toutes les séances types recalées sur ce qui a été fait (à l'ouverture : rattrape les charges restées à leur valeur de départ).
function syncLoads(only = () => true) {
  let changed = false;
  for (const t of state.templates) for (const it of t.items) {
    if (isInterval(it) || it.format === "amrap" || !only(it.exerciseId) || !lastPerformance(it.exerciseId)) continue;
    const w = suggestion(it).weight;
    if (w !== it.weight) { it.weight = w; changed = true; }
  }
  return changed;
}

// Records battus dans une séance : meilleur 1RM estimé de l'exercice, comparé à tout ce qui précède.
export function sessionRecords(s) {
  const out = [];
  for (const e of s.entries) {
    if (!e.sets.length || e.tempo) continue;
    const best = Math.max(...e.sets.map(x => e1rm(effWeight(x), x.reps)));
    const prev = exerciseHistory(e.exerciseId, s.startedAt);
    if (!prev.length) continue;
    const prevBest = Math.max(...prev.map(p => p.best1rm));
    if (best > prevBest + 0.01) out.push({ exerciseId: e.exerciseId, value: best, delta: best - prevBest });
  }
  return out;
}

export const habit = (key = dayKey()) => state.habits[key] || {};

// Moyenne des pas sur les 7 derniers jours renseignés.
export function stepsAverage(days = 7) {
  const vals = [];
  for (let i = 0; i < days; i++) {
    const v = state.habits[dayKey(Date.now() - i * DAY)]?.steps;
    if (v) vals.push(v);
  }
  return vals.length ? Math.round(vals.reduce((a, b) => a + b, 0) / vals.length) : null;
}

// ——— Écriture : profil, matrice, cycle

export function setMatrix(muscle, status) {
  state.matrix[muscle] = { status, target: STATUS[status].def };
  save();
}

// Changer l'objectif d'un muscle recale tout de suite les reps et le repos de ses séries dans tes séances types ;
// changer sa cible recale ses séries (fitMuscle). Renvoie le résultat du recalage, ou null si la cible n'a pas bougé.
export function setMuscle(muscle, status, target, goal = goalOf(muscle)) {
  const changed = goal !== goalOf(muscle);
  state.matrix[muscle] = { status, target: Math.max(0, target), ...(goal !== "hypertrophie" && { goal }) };
  if (changed) for (const t of state.templates) t.items.forEach((it, i) => {
    if (isInterval(it) || exercise(it.exerciseId)?.muscle !== muscle) return;
    const first = t.items.findIndex(x => exercise(x.exerciseId)?.muscle === muscle) === i;
    Object.assign(it, prescription(muscle, first && BIG.includes(muscle)));
  });
  const fit = plannedSets()[muscle] !== state.matrix[muscle].target ? fitMuscle(muscle) : null;
  save();
  return fit;
}

// Tous les muscles recalés sur leur cible (séances écartées avant que la cible ne pilote le programme).
export function fitAllMuscles() {
  const out = MUSCLES.map(m => fitMuscle(m));
  save();
  return out;
}

// La cible pilote le programme : les séries du muscle dans les séances types sont ramenées à sa cible.
// Les exercices choisis restent ; on ajoute ou retire des séries en équilibrant les séances, 4 séries au plus par exercice.
// Au-delà, un nouvel exercice du muscle (favoris d'abord) ; à 0 série, l'exercice sort de la séance.
// Un Tabata, un EMOM ou un AMRAP garde ses rounds : il compte, mais ne s'ajuste pas.
// Muscle absent du programme : il entre dans 2 séances qui travaillent la même zone du corps (haut, bas).
// Renvoie { muscle, planned, target, sessions } : séries obtenues et nombre de séances qui le travaillent.
export function fitMuscle(m, templates = state.templates) {
  const target = state.matrix[m].target;
  const of = it => exercise(it.exerciseId)?.muscle === m;
  const adjustable = it => of(it) && !isInterval(it) && !isAmrap(it);
  const setsIn = t => t.items.reduce((a, it) => a + (of(it) ? itemSets(it) : 0), 0);
  const total = () => templates.reduce((a, t) => a + setsIn(t), 0);
  const used = new Set(templates.flatMap(t => t.items.map(it => it.exerciseId)));
  const pool = state.exercises.filter(e => e.muscle === m && e.pref !== "douleur" && !e.mix && !e.circuit && available(e, gearOf(), "gym")).sort(byUsefulness);
  // Le Tabata du muscle remplace ses exercices : on n'en ajoute pas.
  const canAdd = !circuitFor(m) && pool.length > 0;
  const add = t => {
    const inT = new Set(t.items.map(it => it.exerciseId));
    const ex = pool.find(e => !used.has(e.id)) || pool.find(e => !inT.has(e.id)) || pool[0];
    used.add(ex.id);
    const heavy = BIG.includes(m) && !t.items.some(of);
    const it = plannedItem(ex, m, 0, heavy);
    // Après le dernier exercice du muscle ; point faible absent de la séance : en tête, après les autres points faibles ;
    // gros muscle : avant le premier petit muscle (hors points faibles en tête) ; sinon en fin de séance.
    const mus = x => exercise(x.exerciseId)?.muscle;
    const last = t.items.findLastIndex(of);
    const lead = t.items.findIndex(x => !leadsSession(mus(x)));
    const small = t.items.findIndex(x => !BIG.includes(mus(x)) && !leadsSession(mus(x)));
    const at = last >= 0 ? last + 1 : leadsSession(m) ? (lead >= 0 ? lead : t.items.length) : BIG.includes(m) && small >= 0 ? small : t.items.length;
    t.items.splice(at, 0, it);
    return it;
  };
  let hosts = templates.filter(t => t.items.some(of));
  if (!hosts.length && target > 0 && canAdd && templates.length) {
    const zone = LEGS.includes(m) ? LEGS : UPPER;
    const near = templates.filter(t => t.items.some(it => zone.includes(exercise(it.exerciseId)?.muscle)));
    hosts = (near.length ? near : templates).slice().sort((a, b) => a.items.length - b.items.length).slice(0, 2);
    hosts.forEach(add);
  }
  let delta = target - total();
  while (delta > 0) {
    const ts = hosts.slice().sort((a, b) => setsIn(a) - setsIn(b));
    const smallest = t => t.items.filter(adjustable).sort((a, b) => a.sets - b.sets)[0];
    if (!ts.length) break;
    // La séance la moins chargée d'abord ; ses exercices à 4 séries : un exercice de plus (s'il reste au moins 2 séries à placer),
    // sinon une autre séance, sinon une 5e série.
    if (smallest(ts[0])?.sets < 4) { smallest(ts[0]).sets++; delta--; continue; }
    if (canAdd && delta >= 2) { add(ts[0]); continue; }
    const t = ts.find(x => smallest(x)?.sets < 4);
    if (t) { smallest(t).sets++; delta--; continue; }
    const any = ts.map(smallest).filter(Boolean).sort((a, b) => a.sets - b.sets)[0];
    if (!any) break;
    any.sets++; delta--;
  }
  while (delta < 0) {
    const ts = hosts.filter(t => t.items.some(x => adjustable(x) && x.sets > 0)).sort((a, b) => setsIn(b) - setsIn(a));
    if (!ts.length) break;
    // Le dernier exercice du muscle dans la séance la plus chargée (l'isolation, en fin de séance) perd ses séries en premier :
    // le gros mouvement reste et l'exercice en trop sort, plutôt que quatre exercices à 1 série.
    const it = ts[0].items.filter(x => adjustable(x) && x.sets > 0).at(-1);
    it.sets--; delta++;
  }
  for (const t of templates) {
    t.items = t.items.filter(it => !adjustable(it) || it.sets > 0);
    t.items.forEach((x, k) => { if (x.group && !groupOf(t.items, k)) delete x.group; });
  }
  return { muscle: m, planned: total(), target, sessions: templates.filter(t => t.items.some(of)).length };
}

// Nouvel exercice dans une séance type : charge de la dernière fois (ou de départ), reps et repos selon l'objectif du muscle.
function plannedItem(ex, m, sets, heavy, cyc = state.cycle.type) {
  const last = lastPerformance(ex.id);
  const known = state.templates.flatMap(t => t.items).find(i => i.exerciseId === ex.id);
  const weight = last ? pileFor(ex.id, ex.equip, last.maxWeight) : nearestWeight(ex.equip, known ? known.weight : BIG.includes(m) ? 20 : 8, ex.stack);
  return { id: uid(), exerciseId: ex.id, format: "series", sets, ...prescription(m, heavy, cyc), weight };
}

// Lieu modifié pendant une séance pas encore commencée : la séance s'adapte aussitôt.
export function setPlace(key, spec) {
  state.profile.places[key] = spec;
  const a = state.active;
  if (a && (a.place || "gym") === key && !a.entries.some(e => e.sets.length)) setWorkoutPlace(key);
  else save();
}

// Exercice absent de ta salle (pas de machine à mollets…) : plus proposé nulle part, sauf si tu le cherches.
export function setAbsent(exerciseId, absent) {
  const e = exercise(exerciseId);
  if (absent) e.absent = true; else delete e.absent;
  save(true);
}

// Pile d'une machine (pas après un seuil) et poulie démultipliée : les charges prévues sont recalées.
export function setStack(exerciseId, stack, ratio) {
  const e = exercise(exerciseId);
  if (stack) e.stack = stack; else delete e.stack;
  if (ratio && ratio !== 1) e.ratio = ratio; else delete e.ratio;
  const fit = w => nearestWeight(e.equip, w, e.stack);
  for (const t of state.templates) for (const it of t.items) if (it.exerciseId === exerciseId && typeof it.weight === "number") it.weight = fit(it.weight);
  for (const x of state.active?.entries || []) if (x.exerciseId === exerciseId && !x.equip) x.draft.weight = fit(x.draft.weight);
  save();
}

export function setTarget(muscle, target) {
  state.matrix[muscle].target = Math.max(0, target);
  save(true);
}

export function startCycle(type, weeks = 6) {
  const pos = cyclePosition();
  state.cycles.push({ ...state.cycle, end: Date.now(), reached: Math.min(pos.week, state.cycle.weeks + 1) });
  state.cycle = { type, start: startOfWeek(Date.now()), weeks };
  save();
}

// Avance le deload à cette semaine quand le ressenti chute avant la fin du bloc.
export function deloadNow() {
  state.cycle.start = addWeeks(startOfWeek(Date.now()), -state.cycle.weeks - (state.cycle.shift || 0));
  save();
}

export function setHabit(key, field, value, quiet) {
  state.habits[key] = { ...state.habits[key], [field]: value };
  save(quiet);
}

export function toggleFav(exerciseId) {
  const e = exercise(exerciseId);
  e.pref = e.pref === "aime" ? "neutre" : "aime";
  save(true);
}

export function setPref(exerciseId, pref) {
  exercise(exerciseId).pref = pref;
  save();
}

// ——— Programmes : un split génère les séances types, réglées sur la matrice Fluide.
const LEGS = ["Quadris", "Ischios", "Fessiers", "Mollets", "Abdos"];
const UPPER = ["Pecs", "Dos", "Épaules", "Biceps", "Triceps"];
export const SPLITS = {
  fullbody2: { label: "Full body × 2", days: 2, desc: "Tout le corps deux fois par semaine : le minimum pour que chaque muscle revienne 2 fois.",
    sessions: [["Full body A", [...UPPER, ...LEGS]], ["Full body B", [...UPPER, ...LEGS]]] },
  fullbody: { label: "Full body", days: 3, desc: "Tout le corps à chaque séance. Idéal à 3 séances, chaque muscle 3 fois par semaine.",
    sessions: [["Full body A", [...UPPER, ...LEGS]], ["Full body B", [...UPPER, ...LEGS]], ["Full body C", [...UPPER, ...LEGS]]] },
  hautbas: { label: "Haut / Bas", days: 4, desc: "Haut du corps, bas du corps, deux fois chacun. Chaque muscle 2 fois par semaine.",
    sessions: [["Haut A", UPPER], ["Bas A", LEGS], ["Haut B", UPPER], ["Bas B", LEGS]] },
  ppl: { label: "Push / Pull / Legs", days: 3, desc: "Pousser, tirer, jambes. Chaque muscle une fois : simple, mais moins de fréquence.",
    sessions: [["Push", ["Pecs", "Épaules", "Triceps"]], ["Pull", ["Dos", "Biceps"]], ["Legs", LEGS]] },
  ppl6: { label: "Push / Pull / Legs × 2", days: 6, desc: "Le PPL deux fois par semaine : chaque muscle 2 fois, beaucoup de volume.",
    sessions: [["Push A", ["Pecs", "Épaules", "Triceps"]], ["Pull A", ["Dos", "Biceps"]], ["Legs A", LEGS], ["Push B", ["Pecs", "Épaules", "Triceps"]], ["Pull B", ["Dos", "Biceps"]], ["Legs B", LEGS]] },
  hautbasppl: { label: "Haut / Bas + PPL", days: 5, desc: "Haut, Bas, puis Push, Pull, Legs. Chaque muscle 2 fois en 5 séances.",
    sessions: [["Haut", UPPER], ["Bas", LEGS], ["Push", ["Pecs", "Épaules", "Triceps"]], ["Pull", ["Dos", "Biceps"]], ["Legs", LEGS]] },
  muscle: { label: "Un muscle par séance", days: 5, desc: "Pecs, Dos, Jambes, Épaules, Bras. Gros volume par séance, chaque muscle 1 fois.",
    sessions: [["Pecs et abdos", ["Pecs", "Abdos"]], ["Dos", ["Dos"]], ["Jambes", ["Quadris", "Ischios", "Fessiers", "Mollets"]], ["Épaules", ["Épaules"]], ["Bras", ["Biceps", "Triceps"]]] },
  perso: { label: "Personnalisé", days: null, desc: "Tu crées tes séances toi-même, exercice par exercice.", sessions: [] }
};
const BIG = ["Pecs", "Dos", "Quadris", "Ischios", "Fessiers"];
// Points faibles en tête de séance, avec toute l'énergie du début ; les abdos restent en fin (gainage frais pour les gros mouvements).
const leadsSession = m => state.matrix[m]?.status === "faible" && m !== "Abdos";
const LEGS_MAIN = ["Quadris", "Ischios", "Fessiers"];

// Temps par séance proposé (échauffement compris).
export const SESSION_MINUTES = [30, 45, 60, 75, 90];

// Objectif longue durée : un sport d'endurance pratiqué à côté de la muscu. Il pèse sur les jambes :
// le programme garde son jour long loin des séances jambes et prend en charge le renfo que son plan demande.
// Plan corde, semaine par semaine : [blocs, effort, repos] en secondes pour les séances faciles puis le jour long.
// Deload les semaines 3, 7, 11 et 15 ; tentative de l'heure en semaine 18. Le jour récup ne change pas.
const CORDE = [
  [[6, 60, 30], [5, 120, 60]], [[10, 60, 30], [4, 180, 60]], [[7, 60, 30], [5, 120, 60]], [[8, 120, 30], [2, 300, 60]],
  [[3, 300, 60], [1, 480, 0]], [[3, 360, 60], [1, 600, 0]], [[2, 300, 60], [1, 480, 0]], [[3, 480, 60], [1, 900, 0]],
  [[2, 720, 60], [1, 1200, 0]], [[2, 900, 60], [1, 1500, 0]], [[2, 600, 60], [1, 1200, 0]], [[1, 1500, 0], [1, 2100, 0]],
  [[1, 1200, 0], [1, 2400, 0]], [[1, 1500, 0], [1, 2700, 0]], [[1, 900, 0], [1, 2100, 0]], [[1, 1500, 0], [1, 3000, 0]],
  [[1, 1800, 0], [1, 3300, 0]], [[1, 900, 0], [1, 3600, 0]]
];
export const ENDURANCE = {
  corde: { label: "Corde à sauter · 1 h non-stop", short: "Corde à sauter", desc: "18 semaines, tous les jours : 5 séances faciles, 1 jour long, 1 jour récup.",
    calves: { sets: 2, reps: 15, per: 3 },
    weeks: CORDE.map(([easy, long], i) => ({ easy, long, deload: [3, 7, 11, 15].includes(i + 1) })), recup: [5, 60, 30] }
};

// Blocs d'une séance d'endurance : « 10 × 1 min / 30 s », « 8 min non-stop » ; et leur durée totale en secondes.
const span = sec => (sec % 60 ? `${sec} s` : `${sec / 60} min`);
export const blocksLabel = ([n, work, rest]) => (n === 1 ? `${span(work)} non-stop` : `${n} × ${span(work)} / ${span(rest)}`);
export const blocksTotal = ([n, work, rest]) => n * work + (n - 1) * rest;

// Objectif additionnel en cours : null quand il n'y en a pas, ou qu'il est en pause (échauffement des réglages, pas de jour long,
// jambes sans limite). En pause, le plan garde sa semaine de départ.
export const enduranceOn = () => (state.profile.endurancePaused ? null : state.profile.endurance);
export function setEndurancePaused(paused) {
  state.profile.endurancePaused = paused;
  save();
}

// Semaine du plan d'endurance : comptée depuis la semaine 1 (réglée dans « Ta semaine »), bornée à la durée du plan.
export function enduranceWeek(t = Date.now()) {
  const p = state.profile, e = ENDURANCE[enduranceOn()];
  if (!e?.weeks) return null;
  const w = p.enduranceStart == null ? 1 : weeksBetween(p.enduranceStart, t) + 1;
  return Math.min(e.weeks.length, Math.max(1, w));
}
export function setEnduranceWeek(week) {
  state.profile.enduranceStart = addWeeks(startOfWeek(Date.now()), 1 - week);
  save(true);
}

// Séance d'endurance du jour : facile, longue ou récup selon la semaine type du programme en place.
// En reprise : le format récup tous les jours, sans jour long.
export function enduranceToday(t = Date.now()) {
  const e = ENDURANCE[enduranceOn()];
  if (!e?.weeks) return null;
  if (inReprise(t)) return { week: state.reprise.ropeWeek, kind: "reprise", deload: false, blocks: e.recup };
  const week = enduranceWeek(t), plan = e.weeks[week - 1];
  const kind = weekPlan(state.templates, enduranceOn())[(new Date(t).getDay() + 6) % 7].endurance;
  return { week, kind, deload: plan.deload, blocks: kind === "long" ? plan.long : kind === "recup" ? e.recup : plan.easy };
}

// ——— Reprise après une pause (maladie, vacances) : une semaine allégée, puis le bloc et le plan d'endurance
// reprennent le lundi suivant, là où on s'était arrêté. Les semaines manquées décalent la fin du bloc et l'objectif.
export const PAUSE_DAYS = 7; // sans séance depuis une semaine : Aujourd'hui propose la reprise
export const REPRISE_LOAD = 0.9; // charges −10 % pendant la reprise
export const inReprise = (t = Date.now()) => !!state.reprise && t >= state.reprise.start && t < state.reprise.end;

// Lundi où le plan reprend : la semaine en cours sert de reprise s'il en reste au moins 3 jours (départ du lundi au vendredi),
// sinon la reprise court aussi sur la semaine suivante.
export function repriseEnd(t = Date.now()) {
  const left = 7 - (new Date(t).getDay() + 6) % 7;
  return addWeeks(startOfWeek(t), left >= 3 ? 1 : 2);
}

// Semaines proposées au retour : le bloc passe à la semaine qui suit celle de la dernière séance (elle est comptée faite) ;
// le plan d'endurance refait la semaine interrompue, le souffle part plus vite que le muscle.
export function repriseDefaults(t = Date.now()) {
  const last = history()[0]?.startedAt ?? null;
  const ref = last ?? t, c = state.cycle;
  const blocWeek = Math.min(c.weeks + 1, Math.max(1, cyclePosition(ref).week + (last ? 1 : 0)));
  const ropeWeek = enduranceWeek(ref);
  return { last, end: repriseEnd(t), blocWeek, ropeWeek };
}

// Semaine où l'objectif d'endurance tombe si le plan reprend en semaine `week` au lundi `resumeAt`.
export function enduranceGoalWeek(week, resumeAt) {
  const e = ENDURANCE[enduranceOn()];
  return e?.weeks ? addWeeks(resumeAt, e.weeks.length - week) : null;
}

export function startReprise({ blocWeek, ropeWeek }, t = Date.now()) {
  const end = repriseEnd(t);
  state.cycle.shift = weeksBetween(state.cycle.start, addWeeks(end, 1 - blocWeek));
  if (ENDURANCE[enduranceOn()]?.weeks && ropeWeek) state.profile.enduranceStart = addWeeks(end, 1 - ropeWeek);
  state.reprise = { start: startOfDay(t), end, blocWeek, ropeWeek: ropeWeek || null, last: history()[0]?.startedAt ?? null };
  save();
}

// Reprise arrêtée avant la fin : séances normales dès maintenant, le bloc et l'endurance gardent leur décalage.
export function endReprise(t = Date.now()) {
  if (state.reprise) state.reprise.end = Math.min(state.reprise.end, t);
  save();
}

const musclesOf = t => new Set(t.items.map(it => exercise(it.exerciseId)?.muscle));
export const hasLegs = t => [...musclesOf(t)].some(m => LEGS_MAIN.includes(m));

// Génère les séances d'un split : séries par muscle = cible ÷ nombre de séances où il revient,
// réparties en 1 ou 2 exercices ; favoris d'abord, jamais un exercice en douleur, un exercice différent à chaque passage.
// minutes : chaque séance est ramenée sous ce temps. endurance : la corde remplace le travail des mollets par le renfo de son plan,
// et les jambes ne travaillent que 2 fois par semaine (au-delà, la séance garde le haut du corps et les abdos).
// pools : tri des exercices par muscle, partagé quand on génère plusieurs programmes d'affilée.
export function generateProgram(key, { minutes, endurance } = {}, pools = {}) {
  const split = SPLITS[key];
  const calves = ENDURANCE[endurance]?.calves;
  const maxLegs = ENDURANCE[endurance] ? 2 : Infinity;
  let legs = 0;
  const plan = split.sessions.map(([name, ms]) => (ms.some(m => LEGS_MAIN.includes(m)) && ++legs > maxLegs
    ? [name.replace("Full body", "Haut"), ms.filter(m => !LEGS.includes(m) || m === "Abdos")] : [name, ms]));
  const freq = {}; for (const [, ms] of plan) for (const m of ms) freq[m] = (freq[m] || 0) + 1;
  const pool = m => (pools[m] ||= state.exercises.filter(e => e.muscle === m && e.pref !== "douleur" && !e.mix && !e.circuit && available(e, gearOf(), "gym")).sort(byUsefulness));
  // Un exercice différent à chaque passage ; prefer choisit d'abord parmi ceux qui conviennent (barre pour le premier d'un gros muscle).
  const taken = new Set();
  const pick = (m, prefer = () => true) => {
    const p = pool(m); if (!p.length) return null;
    let ex = p.find(e => !taken.has(e.id) && prefer(e)) || p.find(e => !taken.has(e.id));
    if (!ex) { p.forEach(e => taken.delete(e.id)); ex = p.find(prefer) || p[0]; }
    taken.add(ex.id);
    return ex;
  };
  const free = e => e.equip === "barre" || e.equip === "smith";
  const cyc = state.cycle.type;
  // L'objectif du muscle (force, hypertrophie, endurance) fixe reps et repos.
  const item = (ex, m, sets, heavy) => plannedItem(ex, m, sets, heavy, cyc);
  const sessions = plan.map(([name, muscles]) => {
    const items = [];
    const order = [...muscles.filter(m => BIG.includes(m)), ...muscles.filter(m => !BIG.includes(m))];
    for (const m of order) {
      const target = state.matrix[m].target; if (!target || (calves && m === "Mollets")) continue;
      // Muscle qui a son Tabata (réglage du muscle) : le Tabata à la place des exercices.
      const c = circuitFor(m);
      if (c) { items.push(circuitItem(c)); continue; }
      const sets = Math.max(1, Math.round(target / freq[m]));
      // Pas plus de 4 séries par exercice : 12 séries deviennent 3 exercices de 4.
      const count = Math.ceil(sets / 4), parts = Array.from({ length: count }, (_, i) => Math.floor(sets / count) + (i < sets % count ? 1 : 0));
      for (const [j, n] of parts.entries()) {
        const ex = pick(m, j === 0 && BIG.includes(m) ? free : undefined); if (!ex) continue;
        items.push(item(ex, m, n, items.length === 0 && BIG.includes(m)));
      }
    }
    return { id: uid(), name, items };
  });
  // Corde : montées sur pointes lentes en fin de séance, 3 fois par semaine, d'abord les jours jambes.
  const keep = new Set(sessions.flatMap(t => t.items.filter(isInterval).map(it => it.id)));
  const ex = calves && pick("Mollets", e => !/assis/i.test(e.name));
  if (ex) [...sessions].sort((a, b) => hasLegs(b) - hasLegs(a)).slice(0, calves.per).forEach(t => {
    const it = { ...item(ex, "Mollets", calves.sets, false), repsMin: calves.reps, repsMax: calves.reps, rest: 60 };
    t.items.push(it); keep.add(it.id);
  });
  // Plancher de la semaine : le bas de la fourchette Fluide du muscle (ou sa cible si elle est plus basse),
  // réparti sur ses séances pour qu'une séance ne prenne pas toute la marge.
  const setsIn = (t, m) => t.items.reduce((a, it) => a + (exercise(it.exerciseId).muscle === m ? itemSets(it) : 0), 0);
  const low = m => Math.min(state.matrix[m].target, STATUS[state.matrix[m].status].range[0]);
  const canCut = (m, t) => sessions.reduce((a, s) => a + setsIn(s, m), 0) > low(m) && setsIn(t, m) > Math.floor(low(m) / freq[m]);
  for (const t of sessions) fitTime(t, minutes, keep, canCut);
  return sessions;
}

// Reps et repos d'un exercice selon l'objectif du muscle. heavy : premier exercice d'un gros muscle dans la séance.
// En hypertrophie, le bloc en cours décide (intensité : plus lourd).
export function prescription(m, heavy, cyc = state.cycle.type) {
  const g = GOALS[goalOf(m)];
  if (g.main) { const [repsMin, repsMax, rest] = heavy ? g.main : g.other; return { repsMin, repsMax, rest }; }
  const [repsMin, repsMax] = cyc === "intensite" ? (heavy ? [4, 6] : [6, 10]) : heavy ? [6, 10] : BIG.includes(m) ? [8, 12] : [10, 15];
  return { repsMin, repsMax, rest: heavy ? 150 : BIG.includes(m) ? 120 : 75 };
}

// Séance trop longue pour le temps donné : repos raccourcis d'abord, puis une série en moins sur les exercices
// les moins prioritaires (maintenir avant progresser avant point faible, isolation avant polyarticulaires).
// On reste d'abord dans la fourchette Fluide de chaque muscle ; on n'en sort que si le temps ne suffit vraiment pas.
const PRIORITY = { maintien: 0, focus: 1, faible: 2 };
function fitTime(t, minutes, keep, canCut) {
  if (!minutes || estimate(t) <= minutes) return;
  for (const it of t.items) if (!isInterval(it)) it.rest = Math.max(Math.min(60, it.rest), it.rest - 30);
  const muscle = it => exercise(it.exerciseId).muscle;
  const score = it => PRIORITY[state.matrix[muscle(it)].status] * 10 + (BIG.includes(muscle(it)) ? 5 : 0) - it.sets;
  const trim = ok => {
    while (estimate(t) > minutes) {
      const cut = t.items.filter(it => !keep.has(it.id) && ok(it));
      if (!cut.length) return;
      const it = cut.reduce((a, b) => (score(b) < score(a) ? b : a));
      if (--it.sets === 0) t.items = t.items.filter(x => x !== it);
    }
  };
  trim(it => it.sets > 1 && canCut(muscle(it), t));
  trim(it => it.sets > 1);
  trim(() => true);
}

// Recommandation pour une semaine donnée (séances dispo, minutes par séance, objectif longue durée) :
// chaque programme est généré pour cette semaine, puis classé. Il doit tenir dans les séances dispo,
// couvrir la cible Fluide, garder chaque muscle dans sa fourchette, le faire revenir 2 fois.
// short : muscles ramenés vers le bas de leur fourchette pour tenir le temps ; below : muscles passés sous leur fourchette.
export function recommend({ days, minutes, endurance }) {
  const pools = {};
  const calves = ENDURANCE[endurance]?.calves;
  const counted = MUSCLES.filter(m => state.matrix[m].target > 0 && !(calves && m === "Mollets"));
  const total = counted.reduce((a, m) => a + state.matrix[m].target, 0);
  return Object.keys(SPLITS).filter(k => k !== "perso").map(key => {
    const templates = generateProgram(key, { minutes, endurance }, pools);
    const planned = plannedSetsOf(templates);
    const coverage = total ? Math.round((counted.reduce((a, m) => a + Math.min(planned[m], state.matrix[m].target), 0) / total) * 100) : 100;
    const freqs = counted.map(m => templates.filter(t => musclesOf(t).has(m)).length);
    const freq = freqs.length ? Math.min(...freqs) : 0, freqMax = freqs.length ? Math.max(...freqs) : 0;
    const legs = templates.filter(hasLegs).length;
    const short = counted.filter(m => planned[m] < state.matrix[m].target).map(m => ({ muscle: m, planned: planned[m], target: state.matrix[m].target }));
    const below = short.filter(x => x.planned < Math.min(x.target, STATUS[state.matrix[x.muscle].status].range[0]));
    // Séances passées en haut du corps parce que les jambes ont déjà leurs 2 séances.
    const upper = templates.filter((t, i) => SPLITS[key].sessions[i][1].some(m => LEGS_MAIN.includes(m)) && !hasLegs(t)).map(t => t.name);
    const fits = SPLITS[key].days <= days;
    // Temps qu'il faudrait pour toute la cible, quand les minutes données ne suffisent pas.
    const need = coverage < 100 ? Math.max(...generateProgram(key, { endurance }, pools).map(estimate)) : null;
    const score = coverage + (freq >= 2 ? 15 : 0) + (SPLITS[key].days === days ? 10 : 0) - below.length * 20;
    return { key, templates, coverage, freq, freqMax, legs, upper, short, below, fits, need, score };
  }).sort((a, b) => b.fits - a.fits || b.score - a.score || (a.fits ? SPLITS[b.key].days - SPLITS[a.key].days : SPLITS[a.key].days - SPLITS[b.key].days)); // à égalité : au plus près des séances dispo
}

// Semaine type : séances étalées sur la semaine. Avec la corde, le jour long tombe le plus loin possible des séances jambes
// (plutôt un jour sans muscu, plutôt le week-end), le jour récup le lendemain, les autres jours en séance facile.
export const WEEKDAYS = ["Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"];
const SPREAD = { 1: [0], 2: [0, 3], 3: [0, 2, 4], 4: [0, 1, 3, 4], 5: [0, 1, 2, 4, 5], 6: [0, 1, 2, 3, 4, 5], 7: [0, 1, 2, 3, 4, 5, 6] };
export function weekPlan(templates, endurance) {
  const week = WEEKDAYS.map(day => ({ day, session: null, legs: false, endurance: null }));
  (SPREAD[Math.min(templates.length, 7)] || []).forEach((d, i) => Object.assign(week[d], { session: templates[i].name, legs: hasLegs(templates[i]) }));
  if (!ENDURANCE[endurance]) return week;
  const legDays = week.flatMap((x, d) => (x.legs ? [d] : []));
  const dist = d => (legDays.length ? Math.min(...legDays.map(l => Math.min(Math.abs(d - l), 7 - Math.abs(d - l)))) : 3);
  const score = d => dist(d) * 10 + (week[d].session ? 0 : 4) + (d >= 5 ? 2 : 0);
  const long = week.reduce((best, _, d) => (score(d) > score(best) ? d : best), 0);
  week.forEach((x, d) => { x.endurance = d === long ? "long" : d === (long + 1) % 7 ? "recup" : "facile"; });
  return week;
}

// Le nombre de séances reste celui de la semaine donnée : un programme plus court laisse des jours libres.
// Le programme choisi devient un nouveau programme enregistré, avec sa semaine type ; l'ancien reste dans Mes programmes
// (sauf s'il était vide). La semaine type suit la répartition de « Ta semaine ».
export function applyProgram(key, templates) {
  const cur = activeProgram();
  const week = Array(7).fill(null);
  (SPREAD[Math.min(templates.length, 7)] || []).forEach((d, i) => { week[d] = templates[i].id; });
  if (!state.templates.length) {
    Object.assign(cur, { name: SPLITS[key]?.label || cur.name, split: key, week });
    state.templates = templates;
    state.profile.split = key;
    save();
    return cur;
  }
  return createProgram(SPLITS[key]?.label || "Programme", { templates, week, split: key });
}

// ——— Programmes enregistrés et semaine type

export const activeProgram = () => state.programs.find(p => p.id === state.programId);
export const programById = id => state.programs.find(p => p.id === id);
export const programTemplates = p => (p.id === state.programId ? state.templates : p.templates);

// Passer à un autre programme : les séances en cours rentrent dans leur programme, celles de l'autre en sortent.
// Les séances gardent leurs id : l'historique et « faite il y a… » suivent d'un programme à l'autre.
export function switchProgram(id) {
  const cur = activeProgram(), next = programById(id);
  if (!next || next === cur) return;
  cur.templates = state.templates;
  state.templates = next.templates;
  next.templates = [];
  state.programId = next.id;
  state.profile.split = next.split || "perso";
  drafts = [];
  save();
}

export function createProgram(name, { templates = [], week = Array(7).fill(null), split = "perso", sharedFrom, sharedBy } = {}) {
  const p = { id: uid(), name: String(name).trim().slice(0, 40) || "Programme", split, templates, week, createdAt: Date.now() };
  if (sharedFrom) Object.assign(p, { sharedFrom, sharedBy });
  state.programs.push(p);
  switchProgram(p.id);
  save();
  return p;
}

export function renameProgram(id, name) {
  const p = programById(id);
  if (p && name.trim()) { p.name = name.trim().slice(0, 40); save(); }
}

// Copie complète : nouvelles séances (nouveaux id), même semaine type. La copie ne devient pas le programme en cours.
export function duplicateProgram(id) {
  const p = programById(id);
  const map = {};
  const templates = programTemplates(p).map(t => { const c = JSON.parse(JSON.stringify(t)); map[t.id] = c.id = uid(); c.items.forEach(it => { it.id = uid(); }); return c; });
  const groups = {};
  for (const t of templates) for (const it of t.items) if (it.group) it.group = groups[it.group] ||= uid();
  const copy = { id: uid(), name: `${p.name} (copie)`.slice(0, 40), split: p.split, templates, week: p.week.map(x => map[x] || null), createdAt: Date.now() };
  state.programs.push(copy);
  save();
  return copy;
}

// Le programme en cours ne se supprime pas : on passe d'abord à un autre.
export function deleteProgram(id) {
  if (id === state.programId) return;
  state.programs = state.programs.filter(p => p.id !== id);
  save();
}

// Semaine type du programme en cours : un jour (0 = lundi) reçoit une séance type, ou rien (repos).
export const weekdayIndex = (t = Date.now()) => (new Date(t).getDay() + 6) % 7;
export function setWeekDay(day, templateId) {
  activeProgram().week[day] = templateId || null;
  save();
}
// Répartit les séances non vides sur la semaine, comme le programme recommandé (lundi, mercredi, vendredi…).
export function spreadWeek() {
  const list = state.templates.filter(t => t.items.length);
  const week = Array(7).fill(null);
  (SPREAD[Math.min(list.length, 7)] || []).forEach((d, i) => { week[d] = list[i].id; });
  activeProgram().week = week;
  save();
}
export const hasWeekPlan = (p = activeProgram()) => p.week.some(Boolean);
// Séance prévue aujourd'hui dans la semaine type (null : jour de repos, ou pas de semaine type).
export function plannedTemplate(t = Date.now()) {
  const id = activeProgram()?.week[weekdayIndex(t)];
  const tpl = id && state.templates.find(x => x.id === id);
  return tpl?.items.length ? tpl : null;
}

// Séries prévues par muscle pour une liste de séances données (aperçu avant de valider).
export function plannedSetsOf(templates) {
  const out = Object.fromEntries(MUSCLES.map(m => [m, 0]));
  for (const t of templates) for (const it of t.items) { const m = exercise(it.exerciseId)?.muscle; if (m in out) out[m] += itemSets(it); }
  return out;
}

// ——— Écriture : séances types

export function createTemplate(name) {
  const p = { id: uid(), name, items: [] };
  state.templates.push(p);
  save();
  return p;
}

export function deleteTemplate(id) {
  const d = drafts.findIndex(p => p.id === id);
  if (d >= 0) drafts.splice(d, 1);
  state.templates = state.templates.filter(p => p.id !== id);
  const w = activeProgram()?.week;
  if (w) w.forEach((x, d) => { if (x === id) w[d] = null; });
  save();
}

const newItem = exerciseId => {
  const last = lastPerformance(exerciseId);
  const ex = exercise(exerciseId);
  return { id: uid(), exerciseId, format: "series", sets: 3, repsMin: 8, repsMax: 12, weight: last ? pileFor(exerciseId, ex.equip, last.maxWeight) : nearestWeight(ex.equip, 20, ex.stack), rest: 90 };
};

// Exercices choisis dernièrement dans le catalogue : proposés juste après les favoris.
const RECENT_MAX = 8;
export const recentExercises = () => (state.recentExercises || []).map(exercise).filter(Boolean);
export function rememberExercises(ids) {
  state.recentExercises = [...new Set([...[...ids].reverse(), ...(state.recentExercises || [])])].slice(0, RECENT_MAX);
}

export function addItem(templateId, exerciseId) {
  return addItems(templateId, [exerciseId])[0];
}

// Plusieurs exercices d'un coup, dans l'ordre du choix ; chain les enchaîne en superset ou triset (3 au plus).
export function addItems(templateId, exerciseIds, { chain = false } = {}) {
  const items = exerciseIds.map(newItem);
  if (chain && items.length >= 2 && items.length <= GROUP_MAX) { const g = uid(); items.forEach(it => { it.group = g; }); }
  template(templateId).items.push(...items);
  rememberExercises(exerciseIds);
  save();
  return items;
}

export function moveItem(templateId, itemId, dir) {
  const items = template(templateId).items;
  const i = items.findIndex(x => x.id === itemId);
  const j = i + dir;
  if (j < 0 || j >= items.length) return;
  [items[i], items[j]] = [items[j], items[i]];
  items.forEach((x, k) => { if (x.group && !groupOf(items, k)) delete x.group; });
  save();
}

// Changer de format garde la charge, et pose les valeurs par défaut du format.
export function setItemFormat(item, format) {
  item.format = format;
  if (format === "series") { item.sets = item.sets || 3; item.repsMin = 8; item.repsMax = 12; item.rest = item.rest || 90; }
  else { Object.assign(item, FORMAT_DEFAULTS[format]); delete item.group; }
  save(true);
}

// ——— Séances préparées par le coach (skill coach-fluide) : un texte JSON copié, puis collé dans Réglages › Programme.
// { "type": "fluide-templates", "version": 1,
//   "templates": [{ "name": "Haut", "items": [
//     { "exercise": "Développé couché avec barre", "sets": 4, "reps": [6, 8], "rest": 90, "group": "A", "weight": 60 } ] }],
//   "muscles": { "Abdos": { "status": "focus", "target": 12, "goal": "hypertrophie" } },
//   "favorites": ["Crunch à la poulie à genoux"],
//   "replace": ["Abdos"],
//   "additions": [{ "name": "Abdos · bas du ventre", "items": [ … ] }] }
//   "circuits": [{ "name": "Tabata épaules", "muscle": "Épaules", "equip": "halteres", "rounds": 10, "work": 30, "off": 30,
//                  "reps": 12, "weight": 5, "moves": ["Push press", "Développé Arnold", …] }]
// Tout est facultatif, sauf d'avoir au moins une chose à faire.
// circuits : Tabatas d'exercices variés (un mouvement par round, texte libre) qui deviennent LA séance de leur muscle :
// ils remplacent les exercices de ce muscle dans toutes les séances types et dans le programme généré. Un nom déjà connu
// sans « moves » reprend le Tabata existant. rounds : par défaut un par mouvement.
// Dans « items », un Tabata pour une seule séance : { "tabata": "Tabata épaules", "muscle": …, "moves": […], … } ;
// et un exercice du catalogue en EMOM ou Tabata : { "exercise": "Burpees", "format": "tabata", "rounds": 8, "work": 20, "off": 10, "reps": 10 }
// ou { "exercise": "Pompes", "format": "emom", "rounds": 10, "every": 60, "reps": 10 }.
// exercise : nom exact du catalogue (casse libre). group : même lettre sur des exercices qui se suivent = superset.
// weight (kg, facultatif) : sinon la dernière charge faite, celle d'une séance type, ou une charge courante.
// templates : séances neuves. additions : blocs ajoutés à la fin d'une séance type existante (choisie dans l'aperçu).
// muscles : réglage Fluide du muscle (statut, cible de séries, objectif). favorites : exercices passés en favori.
// replace : muscles dont les exercices quittent d'abord toutes tes séances types (les additions les remplacent).
export const IMPORT_TYPE = "fluide-templates";
const clampInt = (v, min, max, def) => (Number.isFinite(+v) ? Math.min(max, Math.max(min, Math.round(+v))) : def);
const findExercise = name => {
  const n = String(name ?? "").trim().toLowerCase();
  return state.exercises.find(e => !e.mix && !e.circuit && e.name.toLowerCase() === n);
};
// Tabata d'exercices variés du texte : un exercice en attente (pending) jusqu'à « Appliquer ». problems : ce qui manque.
function readCircuit(raw, problems) {
  const name = String(raw?.name ?? raw?.tabata ?? "").trim().slice(0, 40);
  if (!name) { problems.push("un Tabata sans nom"); return null; }
  // Déjà lu plus haut dans le même texte (le même Tabata dans deux séances), sinon déjà dans le compte.
  const same = x => x.circuit && x.tabata && x.name.toLowerCase() === name.toLowerCase();
  const known = pending.find(same) || state.exercises.find(same);
  const moves = Array.isArray(raw.moves) ? raw.moves.map(x => String(x).trim().slice(0, 80)).filter(Boolean).slice(0, 40) : known?.moves;
  if (!moves?.length) { problems.push(`${name} : la liste des mouvements (moves)`); return null; }
  const muscle = MUSCLES.includes(raw.muscle) ? raw.muscle : known?.muscle;
  if (!muscle) { problems.push(`${name} : le muscle (${MUSCLES.join(", ")})`); return null; }
  const equip = EQUIPS[raw.equip] ? raw.equip : known?.equip || "halteres", t = known?.tabata || {};
  const num_ = (v, min, max, def) => clampInt(v, min, max, def);
  const tabata = { rounds: num_(raw.rounds, 1, 60, t.rounds ?? moves.length), work: num_(raw.work, 5, 300, t.work ?? 20), off: num_(raw.off, 0, 300, t.off ?? 10),
    reps: num_(raw.reps, 1, 100, t.reps ?? 12), weight: Number.isFinite(+raw.weight) && raw.weight !== null && raw.weight !== "" ? nearestWeight(equip, +raw.weight) : t.weight ?? 0 };
  const e = { ...(known || { id: uid(), pref: "neutre", note: "", circuit: true }), name, muscle, equip, moves, tabata };
  pending = [...pending.filter(x => x.id !== e.id), e];
  return e;
}

// Exercices d'une séance du texte → éléments de séance type. Les noms inconnus vont dans missing.
function importItems(list, missing, problems, create = false) {
  const groups = {};
  const items = (Array.isArray(list) ? list : []).map(it => {
    if (it?.tabata || Array.isArray(it?.moves)) { const c = readCircuit(it, problems); return c && circuitItem(c); }
    let ex = findExercise(it.exercise);
    // Programme partagé par un autre compte : un exercice absent du catalogue mais décrit (muscle, matériel) est créé.
    if (!ex && create && GROUPS.includes(it.muscle) && String(it.exercise ?? "").trim()) {
      ex = { id: uid(), name: String(it.exercise).trim().slice(0, 80), muscle: it.muscle, equip: EQUIPS[it.equip] ? it.equip : "barre", pref: "neutre", note: "" };
      state.exercises.push(ex);
    }
    if (!ex) { missing.push(String(it.exercise ?? "?")); return null; }
    const [lo, hi] = Array.isArray(it.reps) ? it.reps : [it.reps, it.reps];
    const repsMin = clampInt(lo, 1, 50, 8), repsMax = Math.max(repsMin, clampInt(hi, 1, 50, repsMin));
    const last = lastPerformance(ex.id);
    const known = state.templates.flatMap(x => x.items).find(x => x.exerciseId === ex.id && typeof x.weight === "number");
    const weight = Number.isFinite(+it.weight) && it.weight !== null ? nearestWeight(ex.equip, +it.weight, ex.stack)
      : last ? pileFor(ex.id, ex.equip, last.maxWeight)
      : known ? known.weight : nearestWeight(ex.equip, typicalLoad(ex), ex.stack);
    if (it.format === "tabata" || it.format === "emom") {
      const d = FORMAT_DEFAULTS[it.format], r = clampInt(it.reps?.[0] ?? it.reps, 1, 100, d.repsMin);
      return { id: uid(), exerciseId: ex.id, format: it.format, rounds: clampInt(it.rounds, 1, 60, d.rounds), repsMin: r, repsMax: r, weight,
        ...(it.format === "tabata" ? { work: clampInt(it.work, 5, 300, d.work), off: clampInt(it.off, 0, 300, d.off) } : { every: clampInt(it.every, 15, 600, d.every) }) };
    }
    const item = { id: uid(), exerciseId: ex.id, format: "series", sets: clampInt(it.sets, 1, 10, 3), repsMin, repsMax, weight, rest: clampInt(it.rest, 0, 600, 90) };
    if (it.group) item.group = groups[it.group] ||= uid();
    return item;
  }).filter(Boolean);
  // Un groupe qui ne tient pas (exercice seul, ou séparé par un autre) est délié.
  items.forEach((x, k) => { if (x.group && !groupOf(items, k)) delete x.group; });
  return items;
}

// Renvoie { templates, additions, muscles, favorites, replace } prêts à appliquer, ou { error } avec la raison à afficher.
// create : un exercice absent du catalogue mais décrit (muscle, matériel) est créé (programme partagé par un autre compte).
export function parseTemplates(text, { create = false } = {}) {
  const s = String(text ?? ""), a = s.indexOf("{"), b = s.lastIndexOf("}");
  if (a < 0 || b < a) return { error: "Aucune séance dans ce texte. Copie tout le bloc préparé par le coach." };
  let data;
  try { data = JSON.parse(s.slice(a, b + 1)); } catch { return { error: "Le texte est incomplet : recopie tout le bloc, accolades comprises." }; }
  if (data?.type !== IMPORT_TYPE) return { error: "Ce texte n'est pas une séance Fluide." };
  const missing = [], unknown = [], problems = [];
  pending = [];
  const block = (t, i, prefix) => ({ id: uid(), name: String(t?.name ?? "").trim().slice(0, 40) || `${prefix} ${i + 1}`, items: importItems(t?.items, missing, problems, create) });
  const circuits = (Array.isArray(data.circuits) ? data.circuits : []).map(c => readCircuit(c, problems)).filter(Boolean)
    .map(e => ({ muscle: e.muscle, exerciseId: e.id }));
  const templates = (Array.isArray(data.templates) ? data.templates : []).map((t, i) => block(t, i, "Séance"));
  const additions = (Array.isArray(data.additions) ? data.additions : []).map((t, i) => block(t, i, "Ajout"));
  const muscles = Object.entries(data.muscles && typeof data.muscles === "object" ? data.muscles : {}).flatMap(([m, v]) => {
    if (!MUSCLES.includes(m)) { unknown.push(m); return []; }
    const cur = state.matrix[m], status = STATUS[v?.status] ? v.status : cur.status;
    const goal = GOALS[v?.goal] ? v.goal : goalOf(m);
    return [{ muscle: m, status, target: clampInt(v?.target, 0, 40, v?.status ? STATUS[status].def : cur.target), goal }];
  });
  const favorites = (Array.isArray(data.favorites) ? data.favorites : []).flatMap(n => {
    const ex = findExercise(n);
    if (!ex) { missing.push(String(n ?? "?")); return []; }
    return [ex.id];
  });
  const replace = (Array.isArray(data.replace) ? data.replace : []).filter(m => (MUSCLES.includes(m) ? true : (unknown.push(m), false)));
  if (missing.length) return { error: `Pas dans le catalogue : ${[...new Set(missing)].join(", ")}.` };
  if (problems.length) return { error: `Il manque ${problems.join(" ; ")}.` };
  if (unknown.length) return { error: `Muscle inconnu : ${[...new Set(unknown)].join(", ")}.` };
  if (![templates, additions, muscles, favorites, replace, circuits].some(x => x.length)) return { error: "Ce texte ne contient rien à ajouter ni à régler." };
  if ([...templates, ...additions].some(t => !t.items.length)) return { error: "Une des séances n'a aucun exercice." };
  if (additions.length && !state.templates.length) return { error: "Tu n'as pas encore de séance type pour recevoir ces exercices. Choisis d'abord un programme." };
  return { templates, additions, muscles, favorites, replace, circuits };
}

// Aperçu d'un Tabata qui devient la séance de son muscle : les séances types telles qu'elles seraient après « Appliquer ».
export function circuitPreview(circuits) {
  const st = { profile: { ...state.profile, circuits: { ...state.profile.circuits } }, exercises: [...state.exercises.filter(e => !pending.some(p => p.id === e.id)), ...pending] };
  const templates = JSON.parse(JSON.stringify(state.templates));
  for (const { muscle, exerciseId } of circuits) { st.profile.circuits[muscle] = exerciseId; applyCircuit(muscle, templates, st); }
  const before = new Map(state.templates.flatMap(t => t.items.map(it => [it.id, t])));
  const kept = new Set(templates.flatMap(t => t.items.map(it => it.id)));
  return { templates, removed: [...before].filter(([id]) => !kept.has(id)).map(([id, t]) => ({ template: t, item: t.items.find(it => it.id === id) })) };
}

// Exercices que « replace » retirerait de tes séances types : [{ template, item }].
export const replacedItems = muscles => state.templates.flatMap(t =>
  t.items.filter(it => muscles.includes(exercise(it.exerciseId)?.muscle)).map(item => ({ template: t, item })));

// Applique un texte du coach. targets[i] : id de la séance type qui reçoit additions[i].
export function applyImport({ templates = [], additions = [], muscles = [], favorites = [], replace = [], circuits = [] }, targets = []) {
  // Tabatas collés : ajoutés (ou mis à jour) dans tes exercices.
  for (const e of pending) { const cur = state.exercises.find(x => x.id === e.id); if (cur) Object.assign(cur, e); else state.exercises.push(e); }
  pending = [];
  for (const { muscle, status, target, goal } of muscles) setMuscle(muscle, status, target, goal);
  for (const id of favorites) exercise(id).pref = "aime";
  if (replace.length) for (const t of state.templates) {
    t.items = t.items.filter(it => !replace.includes(exercise(it.exerciseId)?.muscle));
    t.items.forEach((x, k) => { if (x.group && !groupOf(t.items, k)) delete x.group; });
  }
  additions.forEach((add, i) => template(targets[i])?.items.push(...add.items));
  state.templates.push(...templates);
  if (circuits.length) {
    state.profile.circuits = { ...state.profile.circuits };
    for (const { muscle, exerciseId } of circuits) { state.profile.circuits[muscle] = exerciseId; applyCircuit(muscle); }
  }
  save();
}

// Programme vers le même format, enrichi pour un autre compte : muscle et matériel de chaque exercice (pour recréer
// ceux qui ne sont pas au catalogue), nom du programme et semaine type (index de séance par jour, null = repos).
export function exportProgram(p) {
  const templates = programTemplates(p).filter(t => t.items.length);
  return {
    type: IMPORT_TYPE, version: 2, name: p.name,
    week: p.week.map(id => { const i = templates.findIndex(t => t.id === id); return i >= 0 ? i : null; }),
    templates: templates.map(t => ({ name: t.name, items: t.items.map((it, i) => {
      const ex = exercise(it.exerciseId), g = groupOf(t.items, i);
      // Tabata d'exercices variés : il part avec ses mouvements, sinon l'autre compte n'aurait qu'un nom.
      if (ex.circuit && ex.moves) return { tabata: ex.name, muscle: ex.muscle, equip: ex.equip, moves: ex.moves, rounds: it.rounds, work: it.work, off: it.off, reps: it.repsMin, weight: it.weight ?? 0 };
      const out = { exercise: ex.name, muscle: ex.muscle, equip: ex.equip, sets: it.sets, reps: [it.repsMin, it.repsMax], rest: it.rest, weight: it.weight ?? null };
      if (g) out.group = String.fromCharCode(65 + t.items.slice(0, g.members[0]).filter((x, k) => groupOf(t.items, k)?.members[0] === k).length);
      if (it.format === "emom" || it.format === "tabata") Object.assign(out, { format: it.format, rounds: it.rounds, every: it.every, work: it.work, off: it.off, reps: [it.repsMin, it.repsMin] });
      return out;
    }) }))
  };
}

// Programme reçu par lien : il devient un programme enregistré, en cours, avec sa semaine type.
// sharedFrom (le jeton du lien) évite de l'ajouter deux fois (ouvert puis repris après la création du compte).
export function addSharedProgram({ token, sender, program }) {
  const done = state.programs.find(p => p.sharedFrom === token);
  if (done) { switchProgram(done.id); return { program: done }; }
  const count = state.exercises.length;
  const parsed = parseTemplates(JSON.stringify(program), { create: true });
  if (parsed.error) { state.exercises.length = count; pending = []; return { error: parsed.error }; }
  // Les Tabatas du programme (en attente pendant la lecture) rejoignent les exercices du compte.
  for (const e of pending) { const cur = state.exercises.find(x => x.id === e.id); if (cur) Object.assign(cur, e); else state.exercises.push(e); }
  pending = [];
  const week = Array.isArray(program.week) && program.week.length === 7
    ? program.week.map(i => (Number.isInteger(i) ? parsed.templates[i]?.id || null : null)) : Array(7).fill(null);
  return { program: createProgram(program.name || "Programme partagé", { templates: parsed.templates, week, sharedFrom: token, sharedBy: sender || null }) };
}

export function addTemplates(list) {
  applyImport({ templates: list });
}

export function removeItem(templateId, itemId) {
  const p = template(templateId);
  p.items = p.items.filter(x => x.id !== itemId);
  p.items.forEach((x, k) => { if (x.group && !groupOf(p.items, k)) delete x.group; });
  save();
}

// Changer le matériel cale les charges des séances types sur ses pas (pile de la machine, haltères à l'unité).
// Autre exercice à la place, dans la séance type : séries, reps, repos et groupe restent, la charge part de ta dernière perf.
export function replaceItemExercise(templateId, itemId, exerciseId) {
  const it = template(templateId).items.find(x => x.id === itemId);
  const last = lastPerformance(exerciseId), equip = exercise(exerciseId).equip;
  it.weight = last ? pileFor(exerciseId, equip, last.maxWeight) : convertWeight(exercise(it.exerciseId).equip, equip, it.weight);
  it.exerciseId = exerciseId;
  rememberExercises([exerciseId]);
  save();
}

export function setEquip(exerciseId, equip) {
  const from = exercise(exerciseId).equip;
  exercise(exerciseId).equip = equip;
  for (const t of state.templates) for (const it of t.items) if (it.exerciseId === exerciseId) it.weight = convertWeight(from, equip, it.weight);
  save();
}

export function createExercise(name, muscle, equip = "barre") {
  const e = { id: uid(), name: name.trim(), muscle, equip, pref: "neutre", note: "" };
  state.exercises.push(e);
  save();
  return e;
}

// ——— Écriture : séance en cours

export function startWorkout(templateId, place = state.profile.place || "gym") {
  const t = template(templateId);
  const now = Date.now();
  const pos = cyclePosition(now);
  state.active = {
    id: uid(), templateId, name: t.name, startedAt: now,
    cycle: state.cycle.type, week: pos.week, deload: pos.deload || pos.reprise, reprise: pos.reprise,
    warmupDone: false, warm: null, cursor: 0, restEndsAt: null, restTotal: 0,
    entries: t.items.map(item => {
      const light = pos.deload || pos.reprise;
      if (isInterval(item)) return { ...intervalEntry(item.exerciseId, item, light), itemId: item.id };
      const s = suggestion(item, now);
      // Deload et reprise : on garde le mouvement, on divise le volume par deux. Reprise : charges −10 % en plus.
      const sets = light ? Math.max(1, Math.ceil(item.sets / 2)) : item.sets;
      const weight = pos.reprise ? s.weight * REPRISE_LOAD : s.weight;
      return {
        exerciseId: item.exerciseId, format: "series", itemId: item.id, startSets: sets, group: item.group,
        target: { sets, repsMin: item.repsMin, repsMax: item.repsMax, rest: item.rest },
        draft: { weight: nearestWeight(exercise(item.exerciseId).equip, weight, exercise(item.exerciseId).stack), reps: s.reps, rpe: null }, hint: light ? null : s.hint, from: s.from,
        sets: []
      };
    })
  };
  state.active.entries = focusFirst(state.active.entries);
  // baseWeight : la charge prévue au programme, avant toute adaptation au lieu.
  state.active.entries.forEach((e, i) => { e.slot = i; e.baseWeight = e.draft.weight; });
  setWorkoutPlace(place);
}

function intervalEntry(exerciseId, item, deload) {
  const rounds = deload ? Math.max(2, Math.ceil(item.rounds / 2)) : item.rounds;
  return {
    exerciseId, format: item.format,
    target: { sets: rounds, rounds, every: item.every, work: item.work, off: item.off, repsMin: item.repsMin, repsMax: item.repsMax, rest: 0 },
    draft: { weight: nearestWeight(exercise(exerciseId)?.equip, item.weight ?? 0), reps: item.repsMin, rpe: null }, hint: null,
    clock: null, sets: []
  };
}

// Chrono d'un exercice en EMOM ou en Tabata, calculé depuis l'heure de départ (survit à la mise en veille).
export function intervalState(e, now = Date.now()) {
  if (!e.clock) return null;
  const t = e.target, el = (now - e.clock) / 1000;
  if (e.format === "emom") {
    const round = Math.floor(el / t.every) + 1;
    return { round, done: round > t.rounds, phase: "effort", left: t.every - (el % t.every), total: t.every };
  }
  const cycle = t.work + t.off, round = Math.floor(el / cycle) + 1, inCycle = el % cycle, work = inCycle < t.work;
  return { round, done: round > t.rounds, phase: work ? "effort" : "repos", left: work ? t.work - inCycle : cycle - inCycle, total: work ? t.work : t.off };
}

export function startClock(index) {
  state.active.entries[index].clock = Date.now();
  state.active.restEndsAt = null; // le chrono EMOM / Tabata remplace le repos en cours
  save();
}

// Rounds d'un EMOM ou d'un Tabata notés tout seuls au chrono (fin de l'effort, ou de la minute), avec la charge
// et les reps réglées : pas besoin de toucher l'écran entre deux rounds. Un round se corrige en touchant sa ligne.
export function catchUpRounds(index, done) {
  const e = state.active.entries[index];
  const n = Math.min(done, e.target.rounds);
  if (e.sets.length >= n) return false;
  while (e.sets.length < n) e.sets.push({ weight: e.draft.weight, reps: e.draft.reps, round: e.sets.length + 1, doneAt: Date.now() });
  return true;
}

export function stopClock(index) {
  state.active.entries[index].clock = null;
  save();
}

export function logSet() {
  const a = state.active;
  const e = a.entries[a.cursor];
  if (isInterval(e)) {
    e.sets.push({ weight: e.draft.weight, reps: e.draft.reps, round: e.sets.length + 1, doneAt: Date.now() });
    if (e.sets.length >= e.target.rounds) e.clock = null;
    save();
    return;
  }
  if (isAmrap(e)) {
    // Circuit : exercice suivant tout de suite, sans repos ; après le dernier, nouveau tour.
    e.sets.push({ weight: e.draft.weight, reps: e.draft.reps, doneAt: Date.now() });
    const m = amrapMembers(a.entries, a.cursor);
    a.cursor = m[(m.indexOf(a.cursor) + 1) % m.length];
    save();
    return;
  }
  e.sets.push({ weight: e.draft.weight, reps: e.draft.reps, rpe: e.draft.rpe, doneAt: Date.now(), ...(ratioOf(e.exerciseId) !== 1 && { ratio: ratioOf(e.exerciseId) }) });
  e.draft.rpe = null;
  // Superset / triset : on passe à l'exercice suivant du groupe sans repos ; le tour fini, repos puis retour au premier.
  const g = groupOf(a.entries, a.cursor);
  if (g) {
    const open = g.members.filter(i => a.entries[i].sets.length < a.entries[i].target.sets);
    const next = open.find(i => i > a.cursor && a.entries[i].sets.length < e.sets.length);
    if (next !== undefined) { a.cursor = next; a.restEndsAt = null; save(); return; }
    const isLastGroup = g.members.at(-1) === a.entries.length - 1;
    if (open.length || !isLastGroup) {
      const rest = a.entries[g.members.at(-1)].target.rest;
      a.restTotal = rest;
      a.restEndsAt = Date.now() + rest * 1000;
    }
    a.cursor = open.length ? open[0] : g.members.at(-1);
    save();
    return;
  }
  // Dernière série d'un exercice : on reste dessus (repos puis « Exercice terminé »), « Suivant » passe au suivant.
  const finished = e.sets.length >= e.target.sets;
  const isLast = a.cursor === a.entries.length - 1;
  if (!(finished && isLast)) {
    a.restTotal = e.target.rest;
    a.restEndsAt = Date.now() + e.target.rest * 1000;
  }
  save();
}

// Lieu de la séance : son matériel devient celui du jour, et on s'en souvient pour la prochaine séance.
export function setWorkoutPlace(key) {
  state.active.place = key;
  state.profile.place = key;
  setWorkoutGear(placeOf(key).gear);
}

// Hors de la salle, jamais choisis d'office : trop difficiles, ou trop faciles pour remplacer un exercice de force.
const NOT_AUTO = /(pompes?|traction) à un bras|pseudo-planche|équilibre|superman|sur les doigts|levier|drapeau|planche (groupée|complète|écartée|arrière|grenouille)|muscle-up|l-sit|pistolet|claquement|pliométrique|archer|posture sur la tête|marche au mur|sprint|sur les genoux|à genoux|contre le mur|touche d'épaule|planche inclinée/i;

// Charge du lieu sur une ligne de séance : calée sur ce qu'on a, en tempo lent si elle est trop légère.
function fitEntryLoad(e, want) {
  const equip = equipOf(e);
  if (!placeLoads(equip)) return;
  const { fit, weight } = loadFit(equip, want);
  if (weight !== undefined) e.draft.weight = weight;
  if (fit !== "light" || (e.format || "series") !== "series") return;
  e.gearFormat = { format: "series", target: e.target, draft: { ...e.draft, weight: e.baseWeight ?? want }, hint: e.hint, ...(e.group && { group: e.group }) };
  e.tempo = true;
  e.target = { ...e.target, repsMin: 15, repsMax: 20, rest: Math.min(e.target.rest, 60) };
  e.draft = { ...e.draft, reps: 15, rpe: null };
  e.hint = null;
}

// Matériel du jour, choisi avant la première série. Pour chaque exercice : il se fait (charge trop légère : tempo lent et plus de reps),
// sinon le même mouvement avec un autre matériel, sinon le meilleur exercice du même muscle, sinon il sort de cette séance.
// Tout revient au programme dès que le matériel est recoché. Les exercices déjà commencés ne bougent pas.
export function setWorkoutGear(gear) {
  const a = state.active;
  a.gear = gear;
  restoreFormats(a);
  const dropped = [];
  a.entries.forEach((e, i) => {
    if (e.sets.length) return;
    const base = exercise(e.gearSwap ? e.swappedFrom : e.exerciseId);
    if (!base || base.mix || base.circuit) return;
    const planned = e.baseWeight ?? e.draft.weight;
    if (available(base) && loadFit(base.equip, planned || wantOf(base)).fit !== "no") {
      if (e.gearSwap) {
        swapExercise(i, base.id);
        delete a.entries[i].gearSwap;
        a.entries[i].draft.weight = planned;
      }
      fitEntryLoad(a.entries[i], planned || wantOf(base));
      return;
    }
    const cur = exercise(e.exerciseId);
    if (cur.id !== base.id && available(cur) && reachable(cur)) { fitEntryLoad(e, wantOf(cur)); return; } // le remplaçant convient encore
    // Jamais un exercice déjà prévu dans la séance (pas deux fois les élévations latérales).
    const used = new Set(a.entries.filter((_, j) => j !== i).map(x => x.exerciseId));
    const ok = x => x.id !== base.id && available(x) && reachable(x) && !used.has(x.id) && (sessionPlaceKey() === "gym" || !NOT_AUTO.test(x.name));
    // Une charge trop légère passe après les exercices qui se font vraiment : loin derrière pour remplacer un polyarticulaire
    // (un développé ne devient pas une élévation à 5 kg), à huit rangs près pour remplacer de l'isolation.
    const penalty = ISOLATION.test(base.name) ? 8 : 1000;
    const score = (x, k) => k + (loadFit(x.equip, wantOf(x)).fit === "light" ? penalty : 0);
    const others = alternatives(base.id).filter(ok).map((x, k) => [x, score(x, k)]).sort((p, q) => p[1] - q[1]).map(p => p[0]);
    const next = Object.values(variants(base.id)).filter(ok).find(x => loadFit(x.equip, wantOf(x)).fit === "ok") || others[0];
    if (!next) { dropped.push(e); return; }
    if (next.id === e.exerciseId) return;
    swapExercise(i, next.id);
    a.entries[i].gearSwap = true;
  });
  // Rien de faisable pour ce muscle : retiré de cette séance. Jamais toute la séance, elle s'afficherait vide.
  if (dropped.length && dropped.length < a.entries.length) {
    a.dropped = dropped;
    a.entries = a.entries.filter(e => !dropped.includes(e));
  }
  a.cursor = Math.min(a.cursor, a.entries.length - 1);
  gearFormats(a, gear);
  save();
}

// Sans machines ni barres, la charge ne monte plus finement : on progresse en densité.
// Kettlebells en AMRAP (tous enchaînés en un circuit), poids du corps en EMOM, haltères en Tabata.
// En salle équipée, tout revient en séries, dans l'ordre du programme.
export const GEAR_FORMATS = { kettlebell: "amrap", pdc: "emom", halteres: "tabata" };
export const outdoorGear = gear => !gear.includes("machine") && !gear.includes("barre");
function restoreFormats(a) {
  if (a.dropped) { a.entries.push(...a.dropped); delete a.dropped; }
  for (const e of a.entries) {
    if (!e.gearFormat) continue;
    const back = e.gearFormat;
    for (const k of ["clock", "lastBeep", "done", "group", "gearFormat", "tempo"]) delete e[k];
    Object.assign(e, back);
    if (!back.group) delete e.group;
  }
  if (a.entries.every(e => e.slot !== undefined)) a.entries.sort((x, y) => x.slot - y.slot);
}
function gearFormats(a, gear) {
  if (!outdoorGear(gear)) return;
  const backup = e => ({ format: e.format || "series", target: e.target, draft: e.draft, hint: e.hint, ...(e.group && { group: e.group }) });
  const circuit = [];
  a.entries.forEach((e, i) => {
    if (e.sets.length || e.clock || e.tempo) return; // tempo lent : déjà adapté, le Tabata n'y laisserait pas de place
    const f = GEAR_FORMATS[equipOf(e)];
    if (!f || f === e.format) return;
    const keep = backup(e);
    if (f === "amrap") { circuit.push(e); e.gearFormat = keep; return; }
    const next = intervalEntry(e.exerciseId, { format: f, weight: e.draft.weight, ...FORMAT_DEFAULTS[f] }, a.deload);
    for (const k of ["format", "target", "draft", "hint", "clock"]) e[k] = next[k];
    delete e.group;
    e.gearFormat = keep;
  });
  if (!circuit.length) return;
  // Le circuit prend la place du premier exercice kettlebell ; ~80 s par série prévue, entre 8 et 20 min.
  const planned = circuit.reduce((n, e) => n + e.gearFormat.target.sets, 0);
  const time = Math.min(20, Math.max(8, Math.round((planned * 80) / 60))) * 60;
  const g = uid(), at = a.entries.indexOf(circuit[0]);
  a.entries = a.entries.filter(e => !circuit.includes(e));
  a.entries.splice(at, 0, ...circuit);
  circuit.forEach((e, k) => Object.assign(e, {
    format: "amrap", group: g, hint: null,
    target: { sets: e.gearFormat.target.sets, repsMin: 10, repsMax: 10, rest: 0, ...(k === 0 && { time }) },
    draft: { ...e.draft, reps: 10, rpe: null }
  }));
  if (circuit.length === 1) delete circuit[0].group;
  a.cursor = 0;
}

export function startAmrap(index) {
  const a = state.active, m = amrapMembers(a.entries, index);
  a.entries[m[0]].clock = Date.now();
  a.cursor = m[0];
  a.restEndsAt = null;
  save();
}
// Temps écoulé (ou arrêt) : les tours faits deviennent les séries de chaque exercice du circuit.
export function endAmrap(index) {
  const a = state.active, m = amrapMembers(a.entries, index), lead = a.entries[m[0]];
  lead.clock = null;
  lead.done = true;
  for (const i of m) a.entries[i].target.sets = a.entries[i].sets.length;
  a.cursor = m.at(-1);
  save();
}
export const amrapLeft = (lead, now = Date.now()) => Math.max(0, lead.target.time - (lead.clock ? (now - lead.clock) / 1000 : 0));

// Corriger une série déjà validée (erreur de saisie), n'importe laquelle de la séance en cours.
export function editSet(index, k, { weight, reps, rpe }) {
  const s = state.active.entries[index].sets[k];
  Object.assign(s, { weight, reps, rpe: rpe ?? null });
  save();
}

// Retirer une série validée : le repos qu'elle avait lancé s'arrête si c'était la dernière de la séance.
export function deleteSet(index, k) {
  const a = state.active, e = a.entries[index];
  const latest = Math.max(...a.entries.flatMap(x => x.sets.map(s => s.doneAt || 0)));
  if ((e.sets[k].doneAt || 0) === latest) a.restEndsAt = null;
  e.sets.splice(k, 1);
  e.sets.forEach((s, i) => { if (s.round) s.round = i + 1; });
  save();
}

// Machine prise : on remplace l'exercice pour cette séance seulement, le programme ne bouge pas.
// Si des séries sont déjà faites, elles restent sur l'exercice d'origine et l'alternative reprend les séries restantes.
export function swapExercise(index, exerciseId) {
  const a = state.active;
  let e = a.entries[index];
  const last = lastPerformance(exerciseId);
  if (e.tempo) { e.target = e.gearFormat.target; delete e.tempo; delete e.gearFormat; }
  if (e.sets.length && !isInterval(e)) {
    const left = Math.max(1, e.target.sets - e.sets.length);
    e.target = { ...e.target, sets: e.sets.length };
    e = { exerciseId: e.exerciseId, format: "series", itemId: e.itemId, group: e.group, target: { ...e.target, sets: left }, draft: { ...e.draft }, sets: [] };
    a.entries.splice(index + 1, 0, e);
    a.cursor = index + 1;
  }
  const from = equipOf(e);
  e.swappedFrom = e.swappedFrom || e.exerciseId;
  if (e.swappedFrom === exerciseId) delete e.swappedFrom; // retour à l'exercice du programme
  e.exerciseId = exerciseId;
  delete e.equip;
  const equip = exercise(exerciseId).equip;
  // Jamais fait : la charge suit le matériel ; kettlebell, on part d'un poids courant (16 kg, 12 kg sur un petit muscle).
  const fresh = equip === "pdc" ? 0 : equip === "kettlebell" ? (BIG.includes(exercise(exerciseId).muscle) ? 16 : 12) : convertWeight(from, equip, e.draft.weight);
  e.draft = { weight: last ? pileFor(exerciseId, equip, last.maxWeight) : fresh, reps: e.target.repsMin, rpe: null };
  e.hint = null;
  fitEntryLoad(e, wantOf(exercise(exerciseId)));
  save();
}

// Séries, EMOM ou Tabata sur l'exercice en cours, avant la première série : pour cette séance seulement.
// En EMOM ou en Tabata, l'exercice sort de son superset. startSets à 0 : la séance type garde ses séries.
export function setEntryFormat(index, format) {
  const a = state.active, e = a.entries[index];
  if (e.sets.length || e.format === format) return;
  const keep = { itemId: e.itemId, swappedFrom: e.swappedFrom, extra: e.extra, slot: e.slot, gearSwap: e.gearSwap };
  let next;
  if (format === "series") {
    const sets = a.deload ? 2 : 3;
    next = { exerciseId: e.exerciseId, format, startSets: 0, group: e.group, target: { sets, repsMin: 8, repsMax: 12, rest: 90 },
      draft: { weight: e.draft.weight, reps: 8, rpe: null }, hint: null, sets: [] };
  } else next = { ...intervalEntry(e.exerciseId, { format, weight: e.draft.weight, ...FORMAT_DEFAULTS[format] }, a.deload), startSets: 0 };
  for (const [k, v] of Object.entries(keep)) if (v !== undefined) next[k] = v;
  a.entries[index] = next;
  a.entries.forEach((x, k) => { if (x.group && !groupOf(a.entries, k)) delete x.group; });
  a.restEndsAt = null;
  save();
}

// Exercice pris à la place, gardé dans la séance type avec son format : les prochaines séances le proposent d'emblée.
export function keepSwap(index) {
  const a = state.active, e = a.entries[index];
  const t = template(a.templateId), it = e.itemId && t?.items.find(i => i.id === e.itemId);
  if (!it || !e.swappedFrom) return null;
  replaceItemExercise(t.id, it.id, e.exerciseId);
  if ((e.format || "series") !== (it.format || "series")) setItemFormat(it, e.format);
  for (const x of a.entries) if (x.itemId === e.itemId && x.exerciseId === e.exerciseId) delete x.swappedFrom;
  save();
  return t;
}

// Exercice hors programme, ajouté juste après l'exercice en cours.
export function addExtra(exerciseId, format = "series") {
  const a = state.active;
  const last = lastPerformance(exerciseId);
  // Pas au milieu d'un superset : l'exercice ajouté passe après le groupe.
  const g = groupOf(a.entries, a.cursor);
  const at = g ? (a.entries[g.members[0]].sets.length ? g.members.at(-1) + 1 : g.members[0]) : a.cursor + (a.entries[a.cursor].sets.length ? 1 : 0);
  a.edited = true;
  const equip = exercise(exerciseId).equip;
  const weight = last ? pileFor(exerciseId, equip, last.maxWeight) : 0;
  a.entries.splice(at, 0, format === "series" ? {
    exerciseId, extra: true, format,
    target: { sets: 3, repsMin: 8, repsMax: 12, rest: 90 },
    draft: { weight: last ? weight : nearestWeight(equip, 20, exercise(exerciseId).stack), reps: 10, rpe: null }, hint: null,
    sets: []
  } : { ...intervalEntry(exerciseId, { format, weight, ...FORMAT_DEFAULTS[format] }), extra: true });
  a.cursor = at;
  save();
}

// ——— Séance en cours personnalisée : séries, ordre, retrait. Le programme ne bouge pas, sauf si on le demande en fin de séance.

export function setEntrySets(index, sets) {
  const e = state.active.entries[index];
  e.target.sets = Math.max(1, e.sets.length, sets);
  if (isInterval(e)) e.target.rounds = e.target.sets;
  state.active.edited = true;
  save(true);
}

export function moveEntry(index, dir) {
  const a = state.active, j = index + dir;
  if (j < 0 || j >= a.entries.length) return;
  [a.entries[index], a.entries[j]] = [a.entries[j], a.entries[index]];
  if (a.cursor === index) a.cursor = j; else if (a.cursor === j) a.cursor = index;
  a.entries.forEach((x, k) => { if (x.group && !groupOf(a.entries, k)) delete x.group; });
  a.edited = true;
  save();
}

export function removeEntry(index) {
  const a = state.active;
  a.entries.splice(index, 1);
  if (a.cursor > index || a.cursor >= a.entries.length) a.cursor = Math.max(0, a.cursor - 1);
  a.entries.forEach((x, k) => { if (x.group && !groupOf(a.entries, k)) delete x.group; });
  a.edited = true;
  save();
}

// Superset décidé en séance (Options › Superset) : l'autre exercice quitte sa place et son groupe,
// vient juste après le groupe de celui-ci, et s'y lie. Pour cette séance ; « Garder » en fin de séance le reporte.
const openEntry = x => !isInterval(x) && !isAmrap(x) && x.sets.length < x.target.sets;
export function supersetCandidates(index) {
  const list = state.active.entries, me = list[index], g = groupOf(list, index);
  if (!openEntry(me) || (g?.members.length || 1) >= GROUP_MAX) return [];
  const end = g ? g.members.at(-1) : index;
  return list.map((x, i) => i).filter(i => i !== index && !(g && g.members.includes(i)) && openEntry(list[i]))
    .sort((i, j) => (i === end + 1 ? -1 : j === end + 1 ? 1 : i - j));
}
export function supersetWith(index, other) {
  const a = state.active, list = a.entries, cur = list[a.cursor], me = list[index], o = list[other];
  list.splice(other, 1);
  delete o.group;
  list.forEach((x, k) => { if (x.group && !groupOf(list, k)) delete x.group; });
  const at = list.indexOf(me), g = groupOf(list, at), end = g ? g.members.at(-1) : at;
  list.splice(end + 1, 0, o);
  const gid = me.group || uid();
  for (let k = g ? g.members[0] : at; k <= end + 1; k++) list[k].group = gid;
  a.cursor = list.indexOf(cur);
  a.edited = true;
  save();
}
export function leaveSuperset(index) {
  const a = state.active, list = a.entries, cur = list[a.cursor], e = list[index], g = groupOf(list, index);
  if (!g) return;
  const end = g.members.at(-1);
  list.splice(index, 1);
  list.splice(end, 0, e); // juste après ce qui reste du groupe
  delete e.group;
  list.forEach((x, k) => { if (x.group && !groupOf(list, k)) delete x.group; });
  a.cursor = list.indexOf(cur);
  a.edited = true;
  save();
}

export function linkEntries(index) {
  toggleLink(state.active.entries, index);
  state.active.edited = true;
  save();
}

// Reporte la séance en cours dans sa séance type : ordre, exercices ajoutés ou retirés, séries en plus ou en moins, groupes.
// Une machine prise reste une exception : la séance type garde l'exercice d'origine.
function keepInTemplate(a) {
  const t = template(a.templateId);
  if (!t) return;
  const seen = new Set(), items = [];
  for (const e of a.entries) {
    const base = e.itemId && t.items.find(i => i.id === e.itemId);
    if (base) {
      if (seen.has(base.id)) continue;
      seen.add(base.id);
      const same = a.entries.filter(x => x.itemId === base.id && isInterval(x) === isInterval(base));
      const item = { ...base, group: e.group };
      if (!isInterval(base)) item.sets = Math.max(1, base.sets + same.reduce((n, x) => n + x.target.sets, 0) - (e.startSets ?? base.sets));
      if (!item.group) delete item.group;
      items.push(item);
    } else if (isInterval(e)) {
      items.push({ id: uid(), exerciseId: e.exerciseId, format: e.format, rounds: e.target.rounds, every: e.target.every, work: e.target.work, off: e.target.off, repsMin: e.target.repsMin, repsMax: e.target.repsMax, weight: e.draft.weight });
    } else {
      const top = e.sets.length ? Math.max(...e.sets.map(x => x.weight)) : e.draft.weight;
      items.push({ id: uid(), exerciseId: e.exerciseId, format: "series", sets: e.target.sets, repsMin: e.target.repsMin, repsMax: e.target.repsMax, weight: top, rest: e.target.rest, ...(e.group ? { group: e.group } : {}) });
    }
  }
  t.items = items;
}

// Prochaine charge d'un exercice de la séance en cours, d'après ses séries du jour et sa fourchette au programme.
export function nextOf(e) {
  if (!e.sets.length) return null;
  const base = e.itemId && template(state.active?.templateId)?.items.find(i => i.id === e.itemId && i.exerciseId === e.exerciseId);
  const { weight, reps, hint } = progressFrom(e.sets, { exerciseId: e.exerciseId, sets: base?.sets ?? e.target.sets, repsMin: e.target.repsMin, repsMax: e.target.repsMax });
  return { weight, reps, hint };
}

export function finishWorkout(feeling, note, keep) {
  const a = state.active;
  const s = {
    id: a.id, templateId: a.templateId, name: a.name, place: a.place || "gym",
    startedAt: a.startedAt, endedAt: Date.now(),
    cycle: a.cycle, week: a.week, deload: a.deload, ...(a.reprise && { reprise: true }), feeling, note: note.trim(),
    entries: a.entries.filter(e => e.sets.length).map(e => ({
      exerciseId: e.exerciseId, swappedFrom: e.swappedFrom, extra: e.extra, equip: e.equip, format: e.format || "series", ...(e.tempo && { tempo: true }),
      ...(e.format === "tabata" && { work: e.target.work }),
      // Charge de la prochaine fois, gardée avec la séance (le bilan la montre).
      ...(!isInterval(e) && !isAmrap(e) && !e.tempo && !a.reprise && { next: nextOf(e) }),
      sets: e.sets.map(({ weight, reps, rpe, ratio }) => ({ weight, reps, rpe, ...(ratio && { ratio }) }))
    }))
  };
  if (keep && a.edited) keepInTemplate(a);
  state.active = null;
  if (!s.entries.length) { save(); return null; }
  state.sessions.push(s);
  rememberLoads(s);
  state.habits[dayKey(s.startedAt)] = { ...state.habits[dayKey(s.startedAt)], session: true };
  save();
  return s;
}

// Séance lancée par erreur : on la jette, séries validées comprises, rien n'est enregistré.
export function discardWorkout() {
  state.active = null;
  save();
}

export function deleteSession(id) {
  state.sessions = state.sessions.filter(s => s.id !== id);
  save();
}
