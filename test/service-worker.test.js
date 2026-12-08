// Hors connexion : chaque fichier de l'app est dans le cache de sw.js, et chaque fichier du cache existe.
// Un fichier oublié dans ASSETS fait planter l'app hors ligne sans bruit.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join, relative } from "node:path";

const root = new URL("..", import.meta.url).pathname;
const sw = readFileSync(join(root, "sw.js"), "utf8");
const assets = [...sw.match(/const ASSETS = \[([\s\S]*?)\];/)[1].matchAll(/"\.\/([^"]*)"/g)].map(m => m[1]);

const walk = dir => readdirSync(join(root, dir), { withFileTypes: true }).flatMap(d =>
  d.isDirectory() ? walk(join(dir, d.name)) : [relative(root, join(root, dir, d.name))]);

test("chaque fichier de l'app est en cache", () => {
  const app = ["index.html", "manifest.webmanifest", ...walk("js"), ...walk("css"), ...walk("icons")].filter(f => !f.endsWith(".DS_Store"));
  const missing = app.filter(f => !assets.includes(f));
  assert.deepEqual(missing, [], "à ajouter dans ASSETS (sw.js), avec un CACHE incrémenté");
});

test("chaque fichier du cache existe", () => {
  const gone = assets.filter(f => f && !existsSync(join(root, f)));
  assert.deepEqual(gone, [], "à retirer d'ASSETS (sw.js)");
});

test("le cache porte un numéro de version", () => {
  assert.match(sw, /const CACHE = "fluide-v\d+";/);
});
