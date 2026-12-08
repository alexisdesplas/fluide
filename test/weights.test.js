// Charges : pas du matériel, conversion lbs, 1RM estimé, charges disponibles selon le lieu.
import { test, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { state, nearestWeight, nextWeight, toLbs, fromLbs, e1rm, loadFit } from "../js/store.js";
import { fresh } from "./helpers.js";

beforeEach(fresh);

test("barre : pas de 2,5 kg", () => {
  assert.equal(nearestWeight("barre", 61), 60);
  assert.equal(nearestWeight("barre", 61.4), 62.5);
  assert.equal(nextWeight("barre", 60), 62.5);
});

test("haltères : au kilo jusqu'à 10, puis de 2 en 2", () => {
  assert.equal(nextWeight("halteres", 9), 10);
  assert.equal(nextWeight("halteres", 10), 12);
  assert.equal(nearestWeight("halteres", 13.2), 14);
});

test("kettlebell : les poids qui existent", () => {
  assert.equal(nearestWeight("kettlebell", 25), 24);
  assert.equal(nextWeight("kettlebell", 24), 28);
});

test("machine et poulie : pile par 5 lbs, stockée en kg", () => {
  assert.equal(nearestWeight("machine", 20), 20.4); // 45 lbs
  assert.equal(toLbs(20.4), 45);
  assert.equal(fromLbs(45), 20.4);
});

test("machine avec pile réglée : par 5 lbs, puis par pas plus grands", () => {
  const stack = { from: 80, step: 15 };
  assert.equal(toLbs(nextWeight("machine", fromLbs(75), stack)), 80);
  assert.equal(toLbs(nextWeight("machine", fromLbs(80), stack)), 95);
});

test("1RM estimé (Epley) : une rep vaut sa charge", () => {
  assert.equal(e1rm(100, 1), 100);
  assert.equal(e1rm(100, 0), 100);
  assert.equal(e1rm(90, 10), 120);
});

test("lieu : à la maison, des haltères de 5 kg seulement", () => {
  state.profile.places.home.dumbbells = [5];
  assert.deepEqual(loadFit("halteres", 5, "home"), { fit: "ok", weight: 5 });
  assert.deepEqual(loadFit("halteres", 10, "home"), { fit: "light", weight: 5 }); // tempo lent
  assert.equal(loadFit("halteres", 20, "home").fit, "no");
  assert.equal(loadFit("barre", 100, "gym").fit, "ok"); // la salle a tout
});
