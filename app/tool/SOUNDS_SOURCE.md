# Sons des chronos

Sons créés par script pour Fluide, sans banque de sons : libres de droits, publiés avec le code.
`click.wav` et `timer_end.wav` sont les sons de base ; `node tool/build_sounds.mjs` en tire les trois autres.
WAV mono, 44,1 kHz, 16 bits, dans `assets/sounds/raw/` (le nom `raw` est imposé par les ressources Android).

| Fichier | Contenu | Joué par |
| --- | --- | --- |
| `click.wav` | un clic | l'app |
| `phase_change.wav` | deux notes brèves à la même hauteur | l'app et le téléphone |
| `timer_end.wav` | trois notes qui montent | l'app et le téléphone |
| `countdown_phase_change.wav` | cinq clics, un par seconde, puis `phase_change` à 5 s | le téléphone |
| `countdown_timer_end.wav` | cinq clics, un par seconde, puis `timer_end` à 5 s | le téléphone |

Un seul exemplaire de chaque fichier : Android lit ce dossier comme ressource (`build.gradle.kts`), le projet Xcode y
renvoie, et `pubspec.yaml` cite les trois sons que l'app joue elle-même.
Les clics doivent rester calés sur 0, 1, 2, 3 et 4 s, et le son sur 5 s : la notification part 5 s avant la fin.
