// Télécharge les photos du catalogue depuis free-exercise-db (domaine public, Unlicense) et les livre dans les assets
// de l'app (E02-REQ-27, INV-5 : lisibles sans connexion). Lancer depuis app/ sur un Mac : node tool/fetch_photos.mjs
//
// - tool/photo_sources.json : id du catalogue → dossier de free-exercise-db. Plusieurs ids peuvent citer le même dossier :
//   ses deux photos sont un seul asset partagé.
// - chaque dossier donne deux photos (départ 0.jpg, arrivée 1.jpg), redimensionnées à 480 px en JPEG qualité 60 (sips),
//   écrites à plat dans assets/photos/<Dossier>-0.jpg et -1.jpg (Flutter ne lit pas les sous-dossiers d'assets).
// - une photo déjà présente n'est pas retéléchargée. Relancer ensuite node tool/build_catalogue.mjs.
// Source et licence : tool/PHOTOS_SOURCE.md (hors de assets/photos, qui est embarqué dans l'app en entier).

import { execFileSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const SOURCE = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises";
const SIZE = 480;
const QUALITY = 60;

const here = dirname(fileURLToPath(import.meta.url));
const out = join(here, "..", "assets", "photos");
const sources = JSON.parse(readFileSync(join(here, "photo_sources.json"), "utf8"));
const folders = [...new Set(Object.values(sources))].sort();
const tmp = mkdtempSync(join(tmpdir(), "fluide-photos-"));

let fetched = 0, kept = 0;
const failed = [];
try {
  for (const folder of folders) {
    if (!/^[A-Za-z0-9_-]+$/.test(folder)) throw new Error(`Nom de dossier inattendu : ${folder}`);
    for (const i of [0, 1]) {
      const dest = join(out, `${folder}-${i}.jpg`);
      if (existsSync(dest)) { kept++; continue; }
      const res = await fetch(`${SOURCE}/${folder}/${i}.jpg`);
      if (!res.ok) { failed.push(`${folder}/${i}.jpg (${res.status})`); continue; }
      const raw = join(tmp, `${folder}-${i}.jpg`);
      writeFileSync(raw, Buffer.from(await res.arrayBuffer()));
      execFileSync("sips", ["-Z", String(SIZE), "-s", "format", "jpeg", "-s", "formatOptions", String(QUALITY), raw, "--out", dest], { stdio: "ignore" });
      fetched++;
    }
  }
} finally {
  rmSync(tmp, { recursive: true, force: true });
}
console.log(`${folders.length} dossiers : ${fetched} photos téléchargées, ${kept} déjà là.`);
if (failed.length) {
  console.error(`Introuvables :\n  ${failed.join("\n  ")}`);
  process.exitCode = 1;
}
