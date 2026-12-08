// « Coller du coach » : lecture du texte JSON (parseTemplates). Le format est décrit au-dessus de la fonction dans store.js.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { parseTemplates } from "../js/store.js";
import { fresh, byName } from "./helpers.js";

beforeEach(fresh);
const text = data => `Voici ta séance :\n${JSON.stringify({ type: "fluide-templates", version: 1, ...data })}\nBon entraînement !`;

test("lit une séance au milieu d'un message, superset compris", () => {
  const r = parseTemplates(text({ templates: [{ name: "Haut", items: [
    { exercise: "développé couché avec barre", sets: 4, reps: [6, 8], rest: 120, group: "A", weight: 61 },
    { exercise: "Développé couché avec barre", sets: 3, reps: 10, group: "A" }
  ] }] }));
  assert.equal(r.error, undefined);
  const [a, b] = r.templates[0].items;
  assert.equal(r.templates[0].name, "Haut");
  assert.deepEqual([a.exerciseId, a.sets, a.repsMin, a.repsMax, a.rest, a.weight], [byName("Développé couché avec barre").id, 4, 6, 8, 120, 60]);
  assert.deepEqual([b.repsMin, b.repsMax], [10, 10]);
  assert.ok(a.group && a.group === b.group);
});

test("bornes : séries, reps et repos ramenés dans des valeurs possibles", () => {
  const r = parseTemplates(text({ templates: [{ items: [{ exercise: "Développé couché avec barre", sets: 50, reps: [12, 4], rest: -5 }] }] }));
  const it = r.templates[0].items[0];
  assert.deepEqual([it.sets, it.repsMin, it.repsMax, it.rest], [10, 12, 12, 0]);
  assert.equal(r.templates[0].name, "Séance 1");
});

test("réglage d'un muscle : statut et cible bornée", () => {
  const r = parseTemplates(text({ muscles: { Abdos: { status: "focus", target: 99, goal: "endurance" } } }));
  assert.deepEqual(r.muscles, [{ muscle: "Abdos", status: "focus", target: 40, goal: "endurance" }]);
});

test("refuse ce qu'il ne peut pas appliquer, avec un message clair", () => {
  assert.match(parseTemplates("rien ici").error, /Aucune séance/);
  assert.match(parseTemplates("{ pas du json }").error, /incomplet/);
  assert.match(parseTemplates(JSON.stringify({ type: "autre" })).error, /pas une séance Fluide/);
  assert.match(parseTemplates(text({ templates: [{ items: [{ exercise: "Exercice inventé" }] }] })).error, /Pas dans le catalogue : Exercice inventé/);
  assert.match(parseTemplates(text({ muscles: { Nuque: { target: 6 } } })).error, /Muscle inconnu : Nuque/);
  assert.match(parseTemplates(text({})).error, /rien à ajouter/);
  assert.match(parseTemplates(text({ templates: [{ name: "Vide", items: [] }] })).error, /aucun exercice/);
});
