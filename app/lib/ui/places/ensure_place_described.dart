// Point d'entrée de la story 2 d'E05 : un lieu jamais décrit se décrit avant que la séance démarre.
//
//   if (!await ensurePlaceDescribed(context, kind)) return; // retour sans enregistrer : rien ne démarre

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../data/repositories/places_repository.dart';
import '../../utils/result.dart';

/// Avant de lancer une séance hors de la salle (story 2 d'E05) : ouvre l'écran du lieu s'il n'a jamais été décrit.
/// Vrai si le lieu est décrit (déjà, ou après « Enregistrer ») ; faux si l'utilisateur revient sans enregistrer.
Future<bool> ensurePlaceDescribed(BuildContext context, PlaceKind kind) async {
  if (kind == PlaceKind.gym) return true;
  final described = await context.read<PlacesRepository>().isDescribed(kind);
  if (described case Ok(value: true)) return true;
  if (!context.mounted) return false;
  // Lecture en échec : l'écran du lieu le dit, et rien ne démarre sans « Enregistrer ».
  final saved = await context.push<bool>(Routes.place(kind));
  return saved ?? false;
}
