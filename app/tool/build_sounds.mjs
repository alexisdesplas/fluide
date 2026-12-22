// Génère les sons des chronos (assets/sounds/raw) à partir des deux sons de base : click.wav et timer_end.wav.
// Lancer depuis app/ : node tool/build_sounds.mjs [dossier d'écoute]
//
// - phase_change.wav : deux notes brèves à la même hauteur, sans la montée du son de fin.
// - countdown_*.wav : un clic par seconde, puis le son, pour la notification qui part avant la fin.
// Changer un son : remplacer click.wav ou timer_end.wav, ou régler `phaseChange` ci-dessous, puis relancer.
// Avec un dossier en argument, le script y écrit aussi des fichiers à écouter ; ils ne vont pas dans l'app.

import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 44100;
const CLICKS = 5; // autant que `countdownClicks` dans le moteur ; un test le vérifie
const dir = fileURLToPath(new URL('../assets/sounds/raw/', import.meta.url));

const phaseChange = { hz: 1046.5, startsAt: [0, 0.15], noteSeconds: 0.18, peak: 24000, decay: 22 };

function read(name) {
  const file = readFileSync(join(dir, name));
  const [channels, rate, bits] = [file.readUInt16LE(22), file.readUInt32LE(24), file.readUInt16LE(34)];
  if (channels !== 1 || rate !== RATE || bits !== 16 || file.toString('latin1', 36, 40) !== 'data') {
    throw new Error(`${name} : WAV mono 16 bits à ${RATE} Hz attendu, sans métadonnées`);
  }
  return Array.from({ length: file.readUInt32LE(40) / 2 }, (_, i) => file.readInt16LE(44 + 2 * i));
}

function write(folder, name, samples) {
  const out = Buffer.alloc(44 + 2 * samples.length);
  out.write('RIFF', 0, 'latin1');
  out.writeUInt32LE(36 + 2 * samples.length, 4);
  out.write('WAVEfmt ', 8, 'latin1');
  out.writeUInt32LE(16, 16);
  out.writeUInt16LE(1, 20); // PCM
  out.writeUInt16LE(1, 22);
  out.writeUInt32LE(RATE, 24);
  out.writeUInt32LE(2 * RATE, 28);
  out.writeUInt16LE(2, 32);
  out.writeUInt16LE(16, 34);
  out.write('data', 36, 'latin1');
  out.writeUInt32LE(2 * samples.length, 40);
  samples.forEach((s, i) => out.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(s))), 44 + 2 * i));
  writeFileSync(join(folder, name), out);
  console.log(`${name} : ${(samples.length / RATE).toFixed(2)} s`);
}

const silence = (seconds) => new Array(Math.round(seconds * RATE)).fill(0);

function buildPhaseChange({ hz, startsAt, noteSeconds, peak, decay }) {
  const length = Math.round(noteSeconds * RATE);
  const out = silence(Math.max(...startsAt) + noteSeconds + 0.01);
  for (const start of startsAt) {
    const offset = Math.round(start * RATE);
    for (let i = 0; i < length; i++) {
      const t = i / RATE;
      const envelope = Math.min(1, t / 0.004) * Math.exp(-t * decay) * Math.min(1, (length - i) / (0.008 * RATE));
      const wave = (Math.sin(2 * Math.PI * hz * t) + 0.25 * Math.sin(4 * Math.PI * hz * t)) / 1.15;
      out[offset + i] += peak * envelope * wave;
    }
  }
  return out;
}

const click = read('click.wav');
const timerEnd = read('timer_end.wav');
const phase = buildPhaseChange(phaseChange);
const countdown = (sound) => [
  ...Array.from({ length: CLICKS }, () => [...click, ...new Array(RATE - click.length).fill(0)]).flat(),
  ...sound,
];

write(dir, 'phase_change.wav', phase);
write(dir, 'countdown_phase_change.wav', countdown(phase));
write(dir, 'countdown_timer_end.wav', countdown(timerEnd));

const listening = process.argv[2];
if (listening) {
  mkdirSync(listening, { recursive: true });
  write(listening, 'clics-et-son-de-fin.wav', countdown(timerEnd));
  write(listening, 'clics-et-changement-de-phase.wav', countdown(phase));
  // Phases raccourcies à 10 s : deux changements, puis la vraie fin.
  const padded = (sound) => [...countdown(sound), ...silence(10)].slice(0, 10 * RATE);
  write(listening, 'extrait-tabata.wav', [...padded(phase), ...padded(phase), ...countdown(timerEnd)]);
}
