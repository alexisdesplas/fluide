# Fluide v1 (Flutter)

L'app v1 de Fluide, construite à côté de la PWA (qui reste à la racine du dépôt et seule déployée sur Vercel).
MVVM selon le guide officiel de Flutter : écrans et ViewModels dans `lib/ui/`, dépôts et base drift dans `lib/data/`,
moteur du Système Fluide en Dart pur dans `packages/fluide_engine/`, reprise de la PWA isolée dans `lib/pwa_import/`.

Flutter 3.50 / Dart 3.14. Toutes les commandes se lancent depuis `app/`.

## Lancer

```sh
flutter pub get
flutter run            # simulateur iOS ou émulateur Android
```

La base est locale (SQLite via drift) ; l'app ne fait aucun appel réseau.

## Générer

```sh
dart run build_runner build        # code drift (lib/data/database/app_database.g.dart)
node tool/build_catalogue.mjs      # catalogue d'exercices depuis ../js/exercices.js et tool/exercise_names_en.json
```

L'app est en anglais seulement : tous ses textes sont dans `lib/l10n/en.dart`. Dans le catalogue, `name` est le nom
affiché (traduit dans `tool/exercise_names_en.json`) ; `pwaName` est le nom français de la PWA, lu par l'import et par
les règles qui dépendent du nom (`typicalLoad`, `isIsolationName`, `movementKey`). Ne jamais leur passer `name`.

Le catalogue (`assets/catalogue/exercises.json`) est livré avec l'app, en lecture seule. L'id de chaque exercice
est le slug de son nom ; il ne doit plus changer une fois des données importées. Régénérer après toute modification
de `js/exercices.js` et relire le diff : un id qui change casse les liens des données existantes.

La base a un numéro de schéma (`schemaVersion` dans `lib/data/database/app_database.dart`) : toute table ou colonne
ajoutée passe par une migration dans `onUpgrade`, testée dans `test/data/migration_test.dart`. Chaque schéma a sa base
d'essai dans `test/fixtures/schema_seeds.dart` ; les tests échouent si celle du nouveau schéma manque, ou si une
sauvegarde restaurée ne donne pas la même base que la migration (`backupMigrations` dans
`lib/data/backup/backup_format.dart`).

## Photos des exercices

Les photos du mouvement (départ, arrivée) viennent de [free-exercise-db](https://github.com/yuhonas/free-exercise-db),
domaine public (Unlicense, voir `tool/PHOTOS_SOURCE.md`). Elles sont livrées dans `assets/photos/` : l'app les montre
sans connexion. Rien d'autre que les photos dans ce dossier : il est embarqué dans l'app en entier.

```sh
node tool/fetch_photos.mjs         # télécharge 0.jpg et 1.jpg de chaque dossier, 480 px, JPEG qualité 60 (sips, macOS)
node tool/build_catalogue.mjs      # écrit le dossier dans le champ « photo » du catalogue
```

- `tool/photo_sources.json` dit quel dossier de free-exercise-db illustre quel id du catalogue (314 ids, 242 dossiers ;
  plusieurs ids peuvent partager un dossier, donc un même asset).
- Les photos s'écrivent à plat, `<Dossier>-0.jpg` et `<Dossier>-1.jpg` : Flutter ne lit pas les sous-dossiers d'assets.
- `build_catalogue.mjs` ne cite une photo que si ses deux fichiers sont là : le catalogue ne pointe jamais vers une
  photo absente (`test/data/catalogue_test.dart` le vérifie). Un exercice sans photo s'affiche sans cadre.

## Sons de fin des chronos

Repos, EMOM, Tabata et AMRAP sont ancrés sur leur heure de fin. Chaque fin s'annonce par cinq clics, un par seconde,
puis un son : court pour un changement de phase, plus long pour la vraie fin. Un seul des deux sonne
(`lib/data/services/rest_alarm.dart`) :

- **App à l'écran** : l'app joue les sons (`lib/data/services/sound_player.dart`, audioplayers), même en mode silencieux
  et par-dessus la musique, sans la baisser. Elle annule la notification d'une fin une seconde avant son départ.
- **App cachée ou fermée, écran verrouillé** : une notification locale (flutter_local_notifications) part cinq secondes
  avant la fin et joue un seul fichier, clics et son. Trop tard pour les clics, elle part à la fin avec le son seul.

La permission est demandée au lancement de la première séance ; refusée, le chrono marche quand même et l'app à l'écran
sonne toujours. Au plus 60 notifications sont programmées à la fois, la fin comprise.

- Les horaires (clics, départ des notifications) sont dans `packages/fluide_engine/lib/src/timer_sounds.dart`.
- Les fichiers sont dans `assets/sounds/raw/`, en un seul exemplaire ; leur origine et la façon de les changer sont dans
  `tool/SOUNDS_SOURCE.md`. `test/data/sound_files_test.dart` vérifie qu'ils tiennent dans les horaires et que chaque
  plateforme les trouve.
- iOS : les sons des notifications sont des ressources de la cible Runner, par référence à ce dossier. `AppDelegate.swift`
  pose le délégué des notifications.
- Android : ce dossier est un dossier de ressources (`android/app/build.gradle.kts`), gardé en release par
  `res/raw/keep.xml`. Un canal par son, car Android fige le son d'un canal : pour changer un son déjà publié, changer
  aussi l'id de son canal (`AlarmSound`) et supprimer l'ancien.
- Android : `AndroidManifest.xml` déclare `RECEIVE_BOOT_COMPLETED`, `USE_EXACT_ALARM` (Android 13 et plus, accordée
  à l'installation, aucun réglage à ouvrir), `SCHEDULE_EXACT_ALARM` jusqu'à Android 12 et les récepteurs du plugin ;
  le desugaring est activé dans `android/app/build.gradle.kts`. Si l'heure exacte n'est pas permise, la notification
  passe en alarme inexacte et peut arriver un peu en retard. `USE_EXACT_ALARM` est contrôlée par Google Play à la
  publication.

## Essais sur iPhone

À faire avant de fusionner la séance : mode avion, puis en salle.

1. `flutter run --release` sur l'iPhone branché (ou `flutter install`), accepter les notifications au lancement d'une séance.
2. Lancer une séance type et noter une série. App à l'écran, bouton silencieux activé et musique en cours : cinq clics
   puis le son de fin, musique au même volume. Écran verrouillé, puis app fermée : les mêmes sons, calés sur la fin
   (**bouton silencieux activé** : non vérifié, une notification ordinaire peut rester muette). Rouvrir l'app pendant les
   clics : aucun son en double.
3. Fermer l'app depuis le sélecteur pendant la séance, la rouvrir : elle reprend sur l'écran de séance, à la série à faire.
4. Mener une séance complète, la terminer, relire le bilan puis les charges des séances types sur l'accueil.

## Tester

```sh
flutter analyze
(cd packages/fluide_engine && dart test)
flutter test -j 1
```

Le banc de perf de Progress (étiquette `perf`) est sauté par défaut : en parallèle avec le reste de la suite, il
dépasse son budget de 150 ms. Il se lance seul, la machine au calme :

```sh
flutter test --run-skipped -t perf
```

## Vérifier la sauvegarde Android

À faire avant chaque livraison Android. L'app coupe la copie de ses données vers Google Drive (`allowBackup` et
`res/xml/data_extraction_rules.xml`). `flutter test` le vérifie dans les sources ; le manifeste fusionné d'un APK, où une
dépendance pourrait changer ces valeurs, se vérifie après sa construction :

```sh
flutter build apk --release
FLUIDE_MERGED_MANIFEST=build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml \
  flutter test test/data/android_backup_test.dart
```

Sans la variable, ce test est ignoré.

## Rejouer l'import de l'export PWA réel

À faire avant chaque livraison. L'export (PWA › Réglages › Exporter mes données) reste hors du dépôt public :
il se dépose dans `_bmad-output/private/fluide-export.json` du dossier principal (ignoré par Git).

```sh
FLUIDE_PWA_EXPORT=/chemin/vers/_bmad-output/private/fluide-export.json \
  flutter test test/pwa_import/real_export_test.dart
```

Le test affiche la liste des rejets avec leur raison, compare les comptes et les échantillons (réglages par muscle,
séances types, charges, séances datées, séries et poulies) au JSON brut, et vérifie que tout s'écrit d'un bloc.
Sans la variable, il est ignoré.
