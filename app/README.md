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
node tool/build_catalogue.mjs      # catalogue d'exercices depuis ../js/exercices.js
```

Le catalogue (`assets/catalogue/exercises.json`) est livré avec l'app, en lecture seule. L'id de chaque exercice
est le slug de son nom ; il ne doit plus changer une fois des données importées. Régénérer après toute modification
de `js/exercices.js` et relire le diff : un id qui change casse les liens des données existantes.

## Tester

```sh
flutter analyze
(cd packages/fluide_engine && dart test)
flutter test
```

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
