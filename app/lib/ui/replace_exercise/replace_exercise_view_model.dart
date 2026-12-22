// Changer l'exercice d'une séance type (E01-REQ-13) : les exercices du même muscle par rang, sans l'actuel, ou une
// recherche par nom dans tout le catalogue ; jamais un exercice en douleur ou absent de la salle (E01-REQ-13.6). Rien ne
// s'écrit avant la confirmation (INV-1).

import 'package:flutter/foundation.dart';

import '../../data/catalogue/catalogue.dart';
import '../../data/models/program_overview.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

class ReplaceExerciseViewModel extends ChangeNotifier {
  ReplaceExerciseViewModel({
    required this.itemId,
    required this._catalogue,
    required this._programRepository,
    required this._settingsRepository,
  }) {
    load = Command0(_load)..execute();
    replace = Command1(_replace);
  }

  /// Ligne de séance type à changer.
  final String itemId;
  final Catalogue _catalogue;
  final ProgramRepository _programRepository;
  final SettingsRepository _settingsRepository;

  /// Lit la ligne dans le programme en cours.
  late final Command0<void> load;

  /// Remplace l'exercice par celui donné, après confirmation.
  late final Command1<void, String> replace;

  TemplateItemOverview? _item;
  String? _templateName;
  Set<String> _discardedIds = const {};
  bool _disposed = false;

  /// Ligne à changer ; null tant qu'elle n'est pas lue.
  TemplateItemOverview? get item => _item;

  /// Séance type de la ligne.
  String? get templateName => _templateName;

  /// Fiche du catalogue de l'exercice actuel.
  CatalogueExercise? get current => _item?.exerciseId == null ? null : _catalogue.byId(_item!.exerciseId!);

  String _query = '';
  String get query => _query;

  void setQuery(String query) {
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  /// Remplaçants possibles. Sans recherche : les exercices du muscle de l'actuel, par rang (E01-REQ-13.1).
  /// Avec une recherche : tout le catalogue dont le nom la contient (sans tenir compte des accents ni de la casse),
  /// le même muscle d'abord. Jamais l'exercice actuel, ni un exercice écarté : en douleur ou absent de la salle
  /// (E01-REQ-13.6).
  List<CatalogueExercise> get candidates {
    final current = this.current;
    if (current == null) return const [];
    final words = _fold(_query).split(' ').where((w) => w.isNotEmpty).toList();
    final found = [
      for (final e in _catalogue.exercises)
        if (e.id != current.id &&
            !_discardedIds.contains(e.id) &&
            (words.isEmpty ? e.muscle == current.muscle : words.every(_fold(e.name).contains)))
          e,
    ];
    int sameMuscle(CatalogueExercise e) => e.muscle == current.muscle ? 0 : 1;
    found.sort(
      (a, b) => switch (sameMuscle(a).compareTo(sameMuscle(b))) {
        0 => switch (a.rank.compareTo(b.rank)) {
          0 => a.name.compareTo(b.name),
          final c => c,
        },
        final c => c,
      },
    );
    return found;
  }

  Future<Result<void>> _load() async {
    final Set<String> discardedIds;
    switch (await _settingsRepository.currentSettings()) {
      case Ok(:final value):
        discardedIds = value.discardedExerciseIds;
      case Error(:final error):
        return Result.error(error);
    }
    final result = await _programRepository.loadActiveProgram();
    switch (result) {
      case Ok(:final value):
        for (final t in value?.templates ?? const <TemplateOverview>[]) {
          for (final i in t.items) {
            if (i.id == itemId && i.exerciseId != null) {
              // Un id absent du catalogue (catalogue plus ancien que les données) : rien à quoi comparer.
              if (_catalogue.byId(i.exerciseId!) == null) {
                return Result.error(StateError('exercice absent du catalogue : ${i.exerciseId}'));
              }
              if (!_disposed) {
                _discardedIds = discardedIds;
                _item = i;
                _templateName = t.name;
                notifyListeners();
              }
              return const Result.ok(null);
            }
          }
        }
        return Result.error(StateError('exercice de séance type introuvable : $itemId'));
      case Error(:final error):
        return Result.error(error);
    }
  }

  Future<Result<void>> _replace(String exerciseId) => _programRepository.replaceTemplateExercise(itemId, exerciseId);

  @override
  void dispose() {
    _disposed = true;
    // Une commande en cours notifie encore à sa fin : elle est laissée au ramasse-miettes.
    if (!load.running) load.dispose();
    if (!replace.running) replace.dispose();
    super.dispose();
  }
}

/// Minuscules sans accents, pour chercher « developpe » dans « Développé ».
String _fold(String text) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final out = StringBuffer();
  for (final c in text.toLowerCase().trim().split('')) {
    final i = from.indexOf(c);
    out.write(switch (c) {
      'œ' => 'oe',
      'æ' => 'ae',
      _ when i >= 0 => to[i],
      _ => c,
    });
  }
  return out.toString();
}
