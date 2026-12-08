// Surcharge progressive (progressFrom, suggestion) : double progression, recalage, descente, repère athlétique.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { state, progressFrom, suggestion, lastPerformance } from "../js/store.js";
import { athleticCap } from "../js/athletic.js";
import { fresh, byName, addSession, sets } from "./helpers.js";

let bench, item;
beforeEach(() => {
  fresh();
  bench = byName("Développé couché avec barre");
  item = { exerciseId: bench.id, format: "series", sets: 3, repsMin: 6, repsMax: 8, weight: 60, rest: 120 };
});

test("dans la fourchette : même charge, une rep de plus", () => {
  const r = progressFrom(sets([60, 7], [60, 7], [60, 6]), item);
  assert.deepEqual([r.weight, r.reps, r.hint], [60, 7, "reps"]);
});

test("toutes les séries au haut de la fourchette : un pas de charge, retour au bas", () => {
  const r = progressFrom(sets([60, 8], [60, 8], [60, 8]), item);
  assert.deepEqual([r.weight, r.reps, r.hint], [62.5, 6, "charge"]);
});

test("une série au-dessus de la fourchette : charge recalée sur le 1RM estimé (plus d'un pas)", () => {
  // 60 × 12 : 1RM estimé 84 kg, soit 66,3 kg pour 6 reps avec 2 en réserve → 65 kg sur la barre.
  const r = progressFrom(sets([60, 12], [60, 8], [60, 8]), item);
  assert.deepEqual([r.weight, r.reps, r.hint], [65, 6, "jump"]);
});

test("toutes les séries sous la fourchette : la charge redescend", () => {
  // 60 × 4 : 1RM estimé 68 kg, soit 53,7 kg pour 6 reps → 52,5 kg (plus bas que le pas précédent, 57,5).
  const r = progressFrom(sets([60, 4], [60, 4], [60, 3]), item);
  assert.deepEqual([r.weight, r.reps, r.hint], [52.5, 6, "down"]);
});

test("la série la plus lourde devient la base : les séries plus légères ne comptent pas", () => {
  const r = progressFrom(sets([70, 7], [60, 8], [60, 8]), item);
  assert.equal(r.from.weight, 70);
  assert.equal(r.from.sets, 1);
  assert.equal(r.hint, "reps");
});

test("pas toutes les séries prévues faites : la charge ne monte pas", () => {
  const r = progressFrom(sets([60, 8], [60, 8]), item);
  assert.equal(r.hint, "reps");
  assert.equal(r.weight, 60);
});

test("mouvement à faire progresser : la charge monte dès qu'une série touche le haut", () => {
  const done = sets([60, 8], [60, 7], [60, 6]);
  assert.equal(progressFrom(done, item, false).hint, "reps");
  const r = progressFrom(done, item, true);
  assert.deepEqual([r.weight, r.hint], [62.5, "charge"]);
});

test("repère athlétique atteint : la charge ne monte plus", () => {
  const cap = athleticCap(bench, item.repsMin);
  assert.ok(cap > 0 && cap < 100, `repère du développé couché : ${cap}`);
  const r = progressFrom(sets([100, 8], [100, 8], [100, 8]), item);
  assert.deepEqual([r.weight, r.reps, r.hint], [100, 8, "cap"]);
});

test("charges en lbs : la pile de la machine garde ses pas de 5 lbs", () => {
  const machine = state.exercises.find(e => e.equip === "machine" && !e.stack);
  const it = { ...item, exerciseId: machine.id };
  const r = progressFrom(sets([20.4, 8], [20.4, 8], [20.4, 8]), it);
  assert.equal(r.weight, 22.7); // 45 lbs → 50 lbs
});

test("suggestion : rien avant la première séance, sinon la dernière séance fait foi", () => {
  assert.deepEqual(suggestion(item), { weight: 60, reps: 6, hint: null, last: null });
  addSession(Date.now() - 2 * 86400000, [{ exerciseId: bench.id, sets: [[60, 8], [60, 8], [60, 8]] }]);
  const s = suggestion(item);
  assert.deepEqual([s.weight, s.hint], [62.5, "charge"]);
});

test("historique : ni les séances de reprise, ni le tempo lent, ni les Tabatas", () => {
  const day = 86400000, now = Date.now();
  addSession(now - 5 * day, [{ exerciseId: bench.id, sets: [[60, 8]] }]);
  addSession(now - 4 * day, [{ exerciseId: bench.id, sets: [[40, 12]] }], { reprise: true });
  addSession(now - 3 * day, [{ exerciseId: bench.id, tempo: true, sets: [[30, 15]] }]);
  addSession(now - 2 * day, [{ exerciseId: bench.id, format: "tabata", sets: [[20, 10], [20, 10]] }]);
  assert.equal(lastPerformance(bench.id).maxWeight, 60);
});
