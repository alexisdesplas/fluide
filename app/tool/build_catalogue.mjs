// Génère le catalogue d'exercices de l'app (AD-9) depuis celui de la PWA (js/exercices.js).
// Lancer depuis app/ : node tool/build_catalogue.mjs
//
// - id : slug ASCII du nom, stable ; « -2 », « -3 »… si deux noms donnent le même slug (noms qui ne diffèrent que par la casse).
// - doublons exacts (même nom) retirés : le premier est gardé.
// - muscle et matériel en anglais.
// - photo : dossier free-exercise-db (tool/photo_sources.json), seulement si ses deux photos sont dans assets/photos
//   (node tool/fetch_photos.mjs d'abord). Sans photo, pas de champ.
// L'ordre du fichier source fixe les suffixes : ne pas réordonner js/exercices.js sans regarder le diff du catalogue.

import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { CATALOGUE } from "../../js/exercices.js";

const FORMAT = "fluide-catalogue";
const VERSION = 2;

const MUSCLES = {
  "Pecs": "chest", "Dos": "back", "Épaules": "shoulders", "Biceps": "biceps", "Triceps": "triceps",
  "Quadris": "quads", "Ischios": "hamstrings", "Fessiers": "glutes", "Mollets": "calves", "Abdos": "abs",
  "Avant-bras": "forearms", "Échauffement": "warmup", "Mobilité": "mobility"
};
const EQUIPMENT = {
  barre: "barbell", halteres: "dumbbell", poulie: "cable", machine: "machine", smith: "smith",
  kettlebell: "kettlebell", elastique: "band", pdc: "bodyweight"
};

export const slug = name => name
  .normalize("NFD").replace(/[\u0300-\u036f]/g, "")
  .replace(/œ/gi, "oe").replace(/æ/gi, "ae")
  .toLowerCase()
  .replace(/[^a-z0-9]+/g, "-")
  .replace(/^-+|-+$/g, "");

export function buildCatalogue(rows, photos = {}) {
  const seenNames = new Set();
  const usedIds = new Set();
  const exercises = [];
  for (const [name, muscle, equip, , rank] of rows) {
    if (seenNames.has(name)) continue;
    seenNames.add(name);
    if (!MUSCLES[muscle]) throw new Error(`Muscle inconnu : ${muscle} (${name})`);
    if (!EQUIPMENT[equip]) throw new Error(`Matériel inconnu : ${equip} (${name})`);
    const base = slug(name);
    if (!base) throw new Error(`Nom sans slug : ${name}`);
    let id = base;
    for (let n = 2; usedIds.has(id); n++) id = `${base}-${n}`;
    usedIds.add(id);
    exercises.push({ id, name, muscle: MUSCLES[muscle], equipment: EQUIPMENT[equip], rank, ...(photos[id] ? { photo: photos[id] } : {}) });
  }
  const unknown = Object.keys(photos).filter(id => !usedIds.has(id));
  if (unknown.length) throw new Error(`Photos pour des ids absents du catalogue : ${unknown.join(", ")}`);
  return { format: FORMAT, version: VERSION, exercises };
}

const here = dirname(fileURLToPath(import.meta.url));
const out = join(here, "..", "assets", "catalogue", "exercises.json");
const photoDir = join(here, "..", "assets", "photos");
const sources = JSON.parse(readFileSync(join(here, "photo_sources.json"), "utf8"));
const photos = Object.fromEntries(Object.entries(sources)
  .filter(([, folder]) => [0, 1].every(i => existsSync(join(photoDir, `${folder}-${i}.jpg`)))));
const catalogue = buildCatalogue(CATALOGUE, photos);
// Une ligne par exercice : le diff d'une nouvelle version se lit exercice par exercice.
const lines = catalogue.exercises.map(e => `  ${JSON.stringify(e)}`).join(",\n");
writeFileSync(out, `{"format": ${JSON.stringify(catalogue.format)}, "version": ${catalogue.version}, "exercises": [\n${lines}\n]}\n`);
console.log(`${catalogue.exercises.length} exercices écrits dans ${out} (${CATALOGUE.length - catalogue.exercises.length} doublon retiré), `
  + `${Object.keys(photos).length} avec photo (${Object.keys(sources).length - Object.keys(photos).length} en attente de fetch_photos)`);
