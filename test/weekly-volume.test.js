// Objectif Fluide : séries par muscle sur la semaine, équivalences EMOM / Tabata, supersets, bloc et deload.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { state, MUSCLES, weeklySets, weeklyGoal, entrySets, groupOf, restAfter, startOfWeek, cyclePosition } from "../js/store.js";
import { fresh, byName, addSession } from "./helpers.js";

const DAY = 86400000;
beforeEach(fresh);

test("Tabata et EMOM comptent en séries Fluide", () => {
  const rounds = n => Array(n).fill({ weight: 0, reps: 10 });
  assert.equal(entrySets({ format: "tabata", work: 20, sets: rounds(8) }), 2); // 8 × 20 s
  assert.equal(entrySets({ format: "tabata", work: 30, sets: rounds(10) }), 4); // 10 × 30 s
  assert.equal(entrySets({ format: "tabata", work: 20, sets: rounds(1) }), 1); // au moins une
  assert.equal(entrySets({ format: "emom", sets: rounds(10) }), 4); // une par tranche de 3
  assert.equal(entrySets({ format: "series", sets: rounds(3) }), 3);
});

test("séries de la semaine : du lundi au dimanche, séance en cours comprise", () => {
  const bench = byName("Développé couché avec barre");
  const monday = startOfWeek(Date.now());
  addSession(monday + 3600000, [{ exerciseId: bench.id, sets: [[60, 8], [60, 8], [60, 8]] }]);
  addSession(monday - DAY, [{ exerciseId: bench.id, sets: [[60, 8], [60, 8]] }]); // dimanche d'avant
  assert.equal(weeklySets().Pecs, 3);
  state.active = { startedAt: Date.now(), entries: [{ exerciseId: bench.id, format: "series", sets: [{ weight: 60, reps: 8 }] }] };
  assert.equal(weeklySets().Pecs, 4);
});

test("objectif de la semaine : un muscle en trop ne compense pas un muscle en retard", () => {
  for (const m of MUSCLES) state.matrix[m].target = 0;
  state.matrix.Pecs.target = 2;
  state.matrix.Dos.target = 4;
  const bench = byName("Développé couché avec barre");
  addSession(Date.now(), [{ exerciseId: bench.id, sets: Array(5).fill([60, 8]) }]);
  assert.deepEqual(weeklyGoal(), { pct: 33, ok: 1, count: 2, sets: 5, total: 6 });
});

test("superset : pas de repos entre ses exercices, le repos du dernier après le tour", () => {
  const list = [{ group: "a", rest: 60 }, { group: "a", rest: 90 }, { rest: 120 }, { group: "b", rest: 30 }];
  assert.deepEqual(groupOf(list, 0), { members: [0, 1], pos: 0, label: "Superset", last: false });
  assert.equal(groupOf(list, 3), null); // seul dans son groupe
  assert.deepEqual(list.map((_, i) => restAfter(list, i)), [0, 90, 120, 30]);
  assert.equal(groupOf([{ group: "t" }, { group: "t" }, { group: "t" }], 2).label, "Triset");
});

test("bloc : N semaines, puis une semaine de deload", () => {
  state.reprise = null;
  state.cycle = { type: "volume", start: startOfWeek(Date.now()), weeks: 6 };
  assert.deepEqual([cyclePosition().week, cyclePosition().deload], [1, false]);
  state.cycle.start = startOfWeek(Date.now()) - 6 * 7 * DAY;
  assert.deepEqual([cyclePosition().week, cyclePosition().deload, cyclePosition().over], [7, true, false]);
  state.cycle.start -= 7 * DAY;
  assert.equal(cyclePosition().over, true);
});
