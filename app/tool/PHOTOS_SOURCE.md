# Photos des exercices

Photos du mouvement (départ et arrivée) tirées de [free-exercise-db](https://github.com/yuhonas/free-exercise-db),
publiées dans le domaine public sous [Unlicense](https://github.com/yuhonas/free-exercise-db/blob/main/LICENSE).
Elles sont livrées dans `assets/photos/` ; ce fichier reste hors des assets, qui sont embarqués dans l'app en entier.

- `tool/photo_sources.json` : identifiant du catalogue → dossier de free-exercise-db.
- `node tool/fetch_photos.mjs` télécharge `0.jpg` et `1.jpg` de chaque dossier, redimensionnées à 480 px
  (JPEG qualité 60), sous le nom `<Dossier>-0.jpg` et `<Dossier>-1.jpg`.
- `node tool/build_catalogue.mjs` écrit ensuite le dossier dans le champ `photo` du catalogue, seulement si ses deux
  photos sont là.
