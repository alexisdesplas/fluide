// Outils communs aux tests : store.js se charge sous Node sans localStorage (il part des données de départ).
import { state, replaceState, uid } from "../js/store.js";

const initial = structuredClone(state);

// Repart des données de départ, sans séance faite ni séance en cours.
export function fresh() {
  replaceState(structuredClone(initial));
  state.sessions = [];
  state.active = null;
  return state;
}

export const byName = name => {
  const e = state.exercises.find(x => x.name === name);
  if (!e) throw new Error(`Exercice absent du catalogue : ${name}`);
  return e;
};

// Une séance faite : entries = [{ exerciseId, sets: [[charge, reps], …], format?, tempo? }].
export function addSession(startedAt, entries, extra = {}) {
  const s = {
    id: uid(), name: "Test", startedAt, endedAt: startedAt + 3600000, ...extra,
    entries: entries.map(({ sets, ...e }) => ({ format: "series", ...e, sets: sets.map(([weight, reps]) => ({ weight, reps })) }))
  };
  state.sessions.push(s);
  return s;
}

export const sets = (...pairs) => pairs.map(([weight, reps]) => ({ weight, reps }));
