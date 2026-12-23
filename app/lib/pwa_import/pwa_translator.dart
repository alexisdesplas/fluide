// Traducteur à usage unique : export JSON de la PWA (`fluid-v1`) → modèle v1 + liste des rejets (AD-11, INV-4).
// Le format PWA ne sort pas de ce dossier. Rien n'est écrit ici : le dépôt écrit le résultat d'un bloc.
//
// Lecture du format (js/store.js) :
// - exercices reliés par l'id de l'export → nom (anciens noms compris) → fiche du catalogue ;
// - programme en cours : séances types dans `templates` ; autres programmes : `programs[].templates` ;
// - défauts implicites : objectif hypertrophie, format séries, lieu salle, lieux de `defaultPlaces()` ;
// - une série garde sa charge affichée et son rapport de poulie (`ratio`) ; sa date est celle de sa séance ;
// - blocs (E06-REQ-70 à 72) : `cycle` et `cycles[]` (départ `start + shift`, deload la semaine `weeks + 1`, s'il est
//   atteint), `sessions[].deload` hors `reprise`, `profile.focus` (mouvements choisis, du plus ancien au plus récent).

import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:fluide_engine/fluide_engine.dart';
import 'package:uuid/uuid.dart';

import '../data/catalogue/catalogue.dart';
import '../data/database/app_database.dart';
import '../data/models/imported_data.dart';
import '../data/repositories/settings_repository.dart' show plannedWeekKey;
import 'import_issue.dart';
import 'legacy_names.dart';
import 'pwa_vocabulary.dart';

/// Résultat de la lecture complète d'un export : les données v1 et ce qui n'est pas repris.
class PwaImport {
  const PwaImport({required this.data, required this.issues, this.completion = const PwaCompletion()});
  final ImportedData data;
  final List<ImportIssue> issues;

  /// Ce que le mode « compléter » écrit sur une base déjà importée (AD-20).
  final PwaCompletion completion;
}

/// Ce que la première version de l'import laissait de côté : deloads, blocs passés, mouvements choisis (AD-20).
/// Les mêmes valeurs sont dans [PwaImport.data] pour un import neuf.
class PwaCompletion {
  const PwaCompletion({
    this.deloadStartedAts = const {},
    this.blocks = const [],
    this.stoppedBlocks = const [],
    this.focus = const [],
  });

  /// Début (ms) de chaque séance de deload, hors reprise après une pause (E06-REQ-70.1).
  final Set<int> deloadStartedAts;

  /// Blocs dont la semaine de deload a été atteinte (E06-REQ-71.1), du plus ancien au plus récent.
  final List<Block> blocks;

  /// Lundi de départ des blocs arrêtés avant leur deload, non écrits (E06-REQ-71.2).
  final List<DateTime> stoppedBlocks;

  /// Exercices du catalogue choisis comme mouvements à faire progresser, du plus ancien au plus récent (E06-REQ-72.1).
  final List<String> focus;
}

enum PwaImportFailure {
  /// JSON coupé ou invalide.
  unreadableFile,

  /// JSON valide, mais pas un export de la PWA Fluide.
  notPwaExport,
}

/// Le fichier ne peut pas être lu : rien n'est importé.
class PwaImportException implements Exception {
  const PwaImportException(this.failure, [this.detail]);
  final PwaImportFailure failure;
  final String? detail;

  @override
  String toString() => 'PwaImportException(${failure.name}${detail == null ? '' : ': $detail'})';
}

/// Lit tout l'export avant de rendre quoi que ce soit. Lève [PwaImportException] si le fichier est illisible.
/// [now] : l'instant de l'import ; il dit si le deload du bloc en cours est atteint et date les mouvements choisis.
PwaImport translatePwaExport(String json, Catalogue catalogue, {String Function()? newId, DateTime Function()? now}) {
  final Object? root;
  try {
    root = jsonDecode(json);
  } on FormatException catch (e) {
    throw PwaImportException(PwaImportFailure.unreadableFile, e.message);
  }
  return translatePwaRoot(root, catalogue, newId: newId, now: now);
}

/// Traduit un export déjà décodé. Lève [PwaImportException] si ce n'est pas un export de la PWA.
PwaImport translatePwaRoot(Object? root, Catalogue catalogue, {String Function()? newId, DateTime Function()? now}) {
  if (root is! Map<String, Object?> || root['exercises'] is! List) {
    throw const PwaImportException(PwaImportFailure.notPwaExport);
  }
  return _Translator(root, catalogue, newId ?? const Uuid().v4, (now ?? DateTime.now)()).run();
}

// ——— Lecture tolérante des valeurs JSON

Map<String, Object?>? _map(Object? v) => v is Map<String, Object?> ? v : null;
List<Object?> _list(Object? v) => v is List ? v : const [];
String? _string(Object? v) => v is String ? v : null;
double? _number(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
int? _int(Object? v) => v is num && v.isFinite ? v.round() : null;
bool _true(Object? v) => v == true;

/// Ce que devient un exercice de l'export.
sealed class _ExerciseTarget {
  const _ExerciseTarget();
}

class _CatalogueTarget extends _ExerciseTarget {
  const _CatalogueTarget(this.exercise);
  final CatalogueExercise exercise;
}

class _CircuitTarget extends _ExerciseTarget {
  const _CircuitTarget(this.circuitId);
  final String circuitId;
}

class _UnknownTarget extends _ExerciseTarget {
  _UnknownTarget(this.name);
  final String name;
  int templateItems = 0;
  final Set<int> sessions = {};
}

class _Translator {
  _Translator(this.root, this.catalogue, this.newId, this.now);

  final Map<String, Object?> root;
  final Catalogue catalogue;
  final String Function() newId;
  final DateTime now;

  Map<String, Object?> get profile => _map(root['profile']) ?? const {};

  // Exercices de l'export : id → cible.
  final Map<String, _ExerciseTarget> _targets = {};
  final Map<String, String> _pwaNames = {};
  final List<_UnknownTarget> _unknown = [];
  final Map<String, ExerciseSetting> _settings = {};
  final List<Circuit> _circuits = [];

  // Rejets agrégés.
  final Map<(UnreadableField, String), int> _unreadable = {};
  final Map<NotImportedCategory, int> _notImported = {};

  final Map<PlaceKind, String> _placeIds = {};
  final Map<String, String> _templateIds = {};

  void _reject(UnreadableField field, String subject, [int count = 1]) =>
      _unreadable.update((field, subject), (n) => n + count, ifAbsent: () => count);

  void _skip(NotImportedCategory category, int count) {
    if (count > 0) _notImported.update(category, (n) => n + count, ifAbsent: () => count);
  }

  PwaImport run() {
    _readExercises();
    final places = _readPlaces();
    final muscles = _readMuscles();
    final week = WeekSetting(
      id: 1,
      sessionsPerWeek: _int(profile['days']) ?? pwaDefaultSessionsPerWeek,
      minutesPerSession: _int(profile['minutes']) ?? pwaDefaultMinutesPerSession,
    );
    final programs = <Program>[];
    final weekDays = <ProgramWeekDay>[];
    final templates = <SessionTemplate>[];
    final items = <TemplateItem>[];
    _readPrograms(programs, weekDays, templates, items);
    final sessions = <Session>[];
    final entries = <SessionEntry>[];
    final sets = <WorkoutSet>[];
    _readSessions(sessions, entries, sets);
    final (blocks, stopped) = _readBlocks();
    final focus = _readFocus();
    _readOutOfScope();

    return PwaImport(
      data: ImportedData(
        muscleSettings: muscles,
        weekSetting: week,
        places: places,
        exerciseSettings: _withFocus(focus),
        circuits: _circuits,
        programs: programs,
        programWeekDays: weekDays,
        sessionTemplates: templates,
        templateItems: items,
        sessions: sessions,
        sessionEntries: entries,
        sets: sets,
        blocks: blocks,
      ),
      completion: PwaCompletion(
        deloadStartedAts: {
          for (final s in sessions)
            if (s.isDeload) s.startedAt,
        },
        blocks: blocks,
        stoppedBlocks: stopped,
        focus: focus,
      ),
      issues: [
        for (final u in _unknown)
          ImportIssue.unknownExercise(
            subject: u.name,
            templateItemCount: u.templateItems,
            sessionCount: u.sessions.length,
          ),
        for (final MapEntry(key: (field, subject), value: count) in _unreadable.entries)
          ImportIssue.unreadable(field: field, subject: subject, count: count),
        for (final category in NotImportedCategory.values)
          if (_notImported[category] case final count?) ImportIssue.notImported(category: category, count: count),
        for (final start in stopped) ImportIssue.stoppedBlock(start: start),
      ],
    );
  }

  // ——— Exercices : catalogue, circuits, inconnus ; réglages de l'utilisateur

  void _readExercises() {
    // Comme `migrate()` : un ancien nom n'est renommé que si l'export n'a pas déjà un exercice du nouveau nom
    // (« Squat » au poids du corps et « Squat avec barre » sont alors deux exercices distincts).
    final exportNames = {for (final raw in _list(root['exercises'])) _string(_map(raw)?['name'])?.trim()};
    String resolved(String name) {
      final renamed = legacyNames[name];
      return renamed != null && !exportNames.contains(renamed) ? renamed : name;
    }

    for (final raw in _list(root['exercises'])) {
      final e = _map(raw);
      final id = _string(e?['id']);
      if (e == null || id == null) {
        _reject(UnreadableField.exercise, _string(e?['name']) ?? '');
        continue;
      }
      if (_targets.containsKey(id)) continue;
      final name = (_string(e['name']) ?? '').trim();
      _pwaNames[id] = name;
      if (_true(e['circuit']) || _true(e['mix'])) {
        _targets[id] = _CircuitTarget(_readCircuit(e, name));
        continue;
      }
      final found = catalogue.byPwaName(resolved(name));
      if (found == null) {
        final unknown = _UnknownTarget(name.isEmpty ? id : name);
        _unknown.add(unknown);
        _targets[id] = unknown;
        continue;
      }
      _targets[id] = _CatalogueTarget(found);
      _mergeSetting(found, e, name);
    }
  }

  String _readCircuit(Map<String, Object?> e, String name) {
    final tabata = _map(e['tabata']);
    final muscle = pwaMuscles[_string(e['muscle'])];
    final equipment = pwaEquipment[_string(e['equip'])];
    if (muscle == null || equipment == null) _reject(UnreadableField.circuitSetting, name);
    final circuit = Circuit(
      id: newId(),
      name: name,
      muscle: muscle ?? Muscle.shoulders,
      equipment: equipment ?? pwaDefaultEquipment,
      moves: [for (final m in _list(e['moves'])) ?_string(m)],
      rounds: _int(tabata?['rounds']),
      workSeconds: _int(tabata?['work']),
      restSeconds: _int(tabata?['off']),
      reps: _int(tabata?['reps']),
      weightKg: _number(tabata?['weight']),
    );
    _circuits.add(circuit);
    return circuit.id;
  }

  /// Deux exercices de l'export peuvent mener à la même fiche (ancien et nouveau nom) : leurs réglages se cumulent.
  void _mergeSetting(CatalogueExercise exercise, Map<String, Object?> e, String subject) {
    final exerciseId = exercise.id;
    // Matériel changé dans la PWA (`setEquip`) : les charges de référence sont exprimées pour lui.
    final equipKey = e['equip'];
    final equipment = equipKey == null ? null : pwaEquipment[_string(equipKey)];
    if (equipKey != null && equipment == null) _reject(UnreadableField.equipment, subject);
    final preference = pwaPreferences[_string(e['pref'])] ?? Preference.neutral;
    final isAbsent = _true(e['absent']);
    final ratio = _number(e['ratio']);
    final stack = _map(e['stack']);
    final next = ExerciseSetting(
      exerciseId: exerciseId,
      preference: preference,
      isAbsentAtGym: isAbsent,
      pulleyRatio: ratio != null && ratio != 1 ? ratio : null,
      stackFromLbs: _int(stack?['from']),
      stackStepLbs: _int(stack?['step']),
      equipment: equipment != exercise.equipment ? equipment : null,
    );
    final previous = _settings[exerciseId];
    final merged = previous == null
        ? next
        : ExerciseSetting(
            exerciseId: exerciseId,
            preference: previous.preference != Preference.neutral ? previous.preference : next.preference,
            isAbsentAtGym: previous.isAbsentAtGym || next.isAbsentAtGym,
            pulleyRatio: previous.pulleyRatio ?? next.pulleyRatio,
            stackFromLbs: previous.stackFromLbs ?? next.stackFromLbs,
            stackStepLbs: previous.stackStepLbs ?? next.stackStepLbs,
            equipment: previous.equipment ?? next.equipment,
          );
    final isDefault =
        merged.preference == Preference.neutral &&
        !merged.isAbsentAtGym &&
        merged.pulleyRatio == null &&
        merged.stackFromLbs == null &&
        merged.stackStepLbs == null &&
        merged.equipment == null;
    if (isDefault) {
      _settings.remove(exerciseId);
    } else {
      _settings[exerciseId] = merged;
    }
  }

  /// Cible d'un exercice cité : null si l'id n'existe pas dans l'export (compté comme illisible).
  _ExerciseTarget? _target(Object? exerciseId) {
    final id = _string(exerciseId);
    final target = id == null ? null : _targets[id];
    if (target == null) _reject(UnreadableField.exerciseReference, '');
    return target;
  }

  String _subjectOf(Object? exerciseId) => _pwaNames[_string(exerciseId)] ?? '';

  // ——— Lieux

  List<Place> _readPlaces() {
    final saved = _map(profile['places']);
    final places = <Place>[];
    for (final kind in PlaceKind.values) {
      final defaults = pwaDefaultPlaces[kind]!;
      final raw = _map(saved?[kind.key]);
      final subject = kind.key;
      final gear = raw == null ? defaults.gear : _readGear(raw['gear'], defaults.gear, subject);
      final place = Place(
        id: newId(),
        kind: kind,
        equipmentFamilies: [for (final g in gear) ...?pwaGearFamilies[g]],
        dumbbellsKg: raw == null ? defaults.dumbbells : _readLoads(raw, 'dumbbells', defaults.dumbbells, subject),
        kettlebellsKg: raw == null
            ? defaults.kettlebells
            : _readLoads(raw, 'kettlebells', defaults.kettlebells, subject),
        barbellMaxKg: raw == null ? defaults.barbellMax : _readBarbellMax(raw, defaults.barbellMax, subject),
        extras: raw == null ? defaults.extras : _readExtras(raw['extras'], defaults.extras, subject),
      );
      _placeIds[kind] = place.id;
      places.add(place);
    }
    return places;
  }

  List<String> _readGear(Object? value, List<String> fallback, String subject) {
    if (value is! List) {
      _reject(UnreadableField.place, subject);
      return fallback;
    }
    final gear = <String>[];
    for (final g in value) {
      if (pwaGearFamilies.containsKey(g)) {
        gear.add(g as String);
      } else {
        _reject(UnreadableField.place, subject);
      }
    }
    return gear;
  }

  /// `null` : toute la gamme. Une liste illisible prend le défaut de la PWA.
  List<double>? _readLoads(Map<String, Object?> raw, String key, List<double>? fallback, String subject) {
    final value = raw[key];
    if (value == null) return null;
    if (value is! List || value.any((w) => _number(w) == null)) {
      _reject(UnreadableField.place, subject);
      return fallback;
    }
    return [for (final w in value) _number(w)!];
  }

  double? _readBarbellMax(Map<String, Object?> raw, double? fallback, String subject) {
    final value = raw['barbellMax'];
    if (value == null) return null;
    final max = _number(value);
    if (max == null) _reject(UnreadableField.place, subject);
    return max ?? fallback;
  }

  List<String> _readExtras(Object? value, List<String> fallback, String subject) {
    if (value is! List) {
      _reject(UnreadableField.place, subject);
      return fallback;
    }
    final extras = <String>[];
    for (final x in value) {
      if (pwaExtras.contains(x)) {
        extras.add(x as String);
      } else {
        _reject(UnreadableField.place, subject);
      }
    }
    return extras;
  }

  // ——— Réglages Fluide par muscle

  List<MuscleSetting> _readMuscles() {
    final matrix = _map(root['matrix']) ?? const {};
    final circuits = _map(profile['circuits']) ?? const {};
    final out = <MuscleSetting>[];
    for (final MapEntry(key: name, value: raw) in matrix.entries) {
      final muscle = pwaMuscles[name];
      final row = _map(raw);
      final status = pwaStatuses[_string(row?['status'])];
      final goalKey = row?['goal'];
      final goal = goalKey == null ? pwaDefaultGoal : pwaGoals[_string(goalKey)];
      final target = row?['target'] == null && status != null ? pwaDefaultTargets[status] : _int(row?['target']);
      if (muscle == null || status == null || goal == null || target == null) {
        _reject(UnreadableField.muscleSetting, name);
        continue;
      }
      final circuit = _targets[_string(circuits[name])];
      out.add(
        MuscleSetting(
          muscle: muscle,
          status: status,
          targetSets: target < 0 ? 0 : target,
          goal: goal,
          circuitId: circuit is _CircuitTarget ? circuit.circuitId : null,
        ),
      );
    }
    return out;
  }

  // ——— Programmes, semaine type, séances types

  void _readPrograms(
    List<Program> programs,
    List<ProgramWeekDay> weekDays,
    List<SessionTemplate> templates,
    List<TemplateItem> items,
  ) {
    final saved = [for (final p in _list(root['programs'])) ?_map(p)];
    final activeTemplates = _list(root['templates']);
    // Avant les programmes enregistrés, les séances types formaient un seul programme sans nom (`withPrograms`).
    final list = saved.isEmpty
        ? [
            <String, Object?>{'id': null, 'name': 'My program', 'week': null},
          ]
        : saved;
    final activeId = list.any((p) => p['id'] != null && p['id'] == root['programId'])
        ? root['programId']
        : list.first['id'];
    var activeTaken = false;
    for (final p in list) {
      // Le programme en cours garde ses séances dans `templates` (la copie dans `programs` est vide).
      final isActive = !activeTaken && p['id'] == activeId;
      if (isActive) activeTaken = true;
      final program = Program(
        id: newId(),
        name: _string(p['name'])?.trim().isNotEmpty == true ? _string(p['name'])!.trim() : 'Program',
        isActive: isActive,
        createdAt: _int(p['createdAt']),
      );
      programs.add(program);
      final rawTemplates = isActive ? activeTemplates : _list(p['templates']);
      final own = <String, String>{};
      for (final (position, raw) in rawTemplates.indexed) {
        final t = _map(raw);
        if (t == null) {
          _reject(UnreadableField.template, program.name);
          continue;
        }
        final template = SessionTemplate(
          id: newId(),
          programId: program.id,
          name: _string(t['name']) ?? '',
          position: position,
        );
        templates.add(template);
        final pwaId = _string(t['id']);
        if (pwaId != null) {
          own[pwaId] = template.id;
          _templateIds.putIfAbsent(pwaId, () => template.id);
        }
        _readItems(template, _list(t['items']), items);
      }
      final week = _list(p['week']);
      for (final (weekday, templateId) in week.take(7).indexed) {
        final id = own[_string(templateId)];
        if (id != null) weekDays.add(ProgramWeekDay(programId: program.id, weekday: weekday, templateId: id));
      }
    }
  }

  void _readItems(SessionTemplate template, List<Object?> rawItems, List<TemplateItem> items) {
    final templateId = template.id;
    final groups = <String, String>{};
    final start = items.length;
    var position = 0;
    for (final raw in rawItems) {
      final it = _map(raw);
      if (it == null) {
        _reject(UnreadableField.templateItem, template.name);
        continue;
      }
      final target = _target(it['exerciseId']);
      if (target == null) continue;
      if (target is _UnknownTarget) {
        target.templateItems++;
        continue;
      }
      final subject = _subjectOf(it['exerciseId']);
      final format = it['format'] == null ? pwaDefaultFormat : pwaFormats[_string(it['format'])];
      if (format == null) {
        _reject(UnreadableField.format, subject);
        continue;
      }
      final weight = it['weight'];
      final referenceWeight = _number(weight);
      if (weight != null && referenceWeight == null) _reject(UnreadableField.itemWeight, subject);
      final group = _string(it['group']);
      items.add(
        TemplateItem(
          id: newId(),
          templateId: templateId,
          position: position++,
          exerciseId: target is _CatalogueTarget ? target.exercise.id : null,
          circuitId: target is _CircuitTarget ? target.circuitId : null,
          format: format,
          sets: _int(it['sets']),
          repsMin: _int(it['repsMin']),
          repsMax: _int(it['repsMax']),
          restSeconds: _int(it['rest']),
          referenceWeightKg: referenceWeight,
          groupKey: group == null ? null : groups.putIfAbsent(group, newId),
          rounds: _int(it['rounds']),
          everySeconds: _int(it['every']),
          workSeconds: _int(it['work']),
          offSeconds: _int(it['off']),
          timeSeconds: _int(it['time']),
        ),
      );
    }
    // Trois exercices au plus dans un superset (E07-REQ-17) : les suivants sont gardés, seuls. Un AMRAP n'est pas un
    // superset, son circuit reste entier.
    final detached = detachedBeyondLimit([
      for (final i in items.skip(start)) i.circuitId == null && i.format == ExerciseFormat.series ? i.groupKey : null,
    ]);
    for (final i in detached) {
      items[start + i] = items[start + i].copyWith(groupKey: const Value(null));
    }
    if (detached.isNotEmpty) _reject(UnreadableField.supersetSize, template.name, detached.length);
  }

  // ——— Historique : séances, exercices faits, séries

  void _readSessions(List<Session> sessions, List<SessionEntry> entries, List<WorkoutSet> sets) {
    for (final (index, raw) in _list(root['sessions']).indexed) {
      final s = _map(raw);
      if (s == null) {
        _reject(UnreadableField.sessionDate, '');
        continue;
      }
      final name = _string(s['name']) ?? '';
      final startedAt = _int(s['startedAt']);
      if (startedAt == null) {
        _reject(UnreadableField.sessionDate, name);
        continue;
      }
      final placeKey = s['place'];
      final place = placeKey == null ? pwaDefaultPlace : pwaPlaces[_string(placeKey)];
      if (place == null) _reject(UnreadableField.sessionPlace, name);
      final feelingKey = s['feeling'];
      final feeling = feelingKey == null ? null : pwaFeelings[_string(feelingKey)];
      if (feelingKey != null && feeling == null) _reject(UnreadableField.sessionFeeling, name);
      final session = Session(
        id: newId(),
        templateId: _templateIds[_string(s['templateId'])],
        name: name,
        placeId: _placeIds[place ?? pwaDefaultPlace]!,
        startedAt: startedAt,
        endedAt: _int(s['endedAt']),
        feeling: feeling,
        note: _string(s['note'])?.trim() ?? '',
        // Une séance de reprise après une pause est allégée sans être un deload (E06-REQ-70.1).
        isDeload: _true(s['deload']) && !_true(s['reprise']),
      );
      sessions.add(session);
      var position = 0;
      for (final rawEntry in _list(s['entries'])) {
        final e = _map(rawEntry);
        if (e == null) {
          _reject(UnreadableField.sessionEntry, name);
          continue;
        }
        final target = _target(e['exerciseId']);
        if (target == null) continue;
        if (target is _UnknownTarget) {
          target.sessions.add(index);
          continue;
        }
        final subject = _subjectOf(e['exerciseId']);
        final format = e['format'] == null ? pwaDefaultFormat : pwaFormats[_string(e['format'])];
        if (format == null) {
          _reject(UnreadableField.format, subject);
          continue;
        }
        final equipKey = e['equip'];
        final equipmentOverride = equipKey == null ? null : pwaEquipment[_string(equipKey)];
        if (equipKey != null && equipmentOverride == null) _reject(UnreadableField.equipment, subject);
        final swapped = e['swappedFrom'] == null ? null : _targets[_string(e['swappedFrom'])];
        if (swapped is _UnknownTarget) swapped.sessions.add(index);
        final entry = SessionEntry(
          id: newId(),
          sessionId: session.id,
          position: position++,
          exerciseId: target is _CatalogueTarget ? target.exercise.id : null,
          circuitId: target is _CircuitTarget ? target.circuitId : null,
          format: format,
          equipmentOverride: equipmentOverride,
          swappedFromExerciseId: swapped is _CatalogueTarget ? swapped.exercise.id : null,
          isExtra: _true(e['extra']),
          isTempo: _true(e['tempo']),
          workSeconds: _int(e['work']),
        );
        entries.add(entry);
        var setPosition = 0;
        for (final rawSet in _list(e['sets'])) {
          final x = _map(rawSet);
          if (x == null) {
            _reject(UnreadableField.workoutSet, subject);
            continue;
          }
          final weight = _number(x['weight']);
          final reps = _int(x['reps']);
          if (weight == null) {
            _reject(UnreadableField.setWeight, subject);
            continue;
          }
          if (reps == null) {
            _reject(UnreadableField.setReps, subject);
            continue;
          }
          final rpe = x['rpe'];
          if (rpe != null && _number(rpe) == null) _reject(UnreadableField.setRpe, subject);
          final ratio = _number(x['ratio']);
          sets.add(
            WorkoutSet(
              id: newId(),
              entryId: entry.id,
              position: setPosition++,
              weightKg: weight,
              pulleyRatio: ratio != null && ratio != 1 ? ratio : null,
              reps: reps,
              rpe: _number(rpe),
            ),
          );
        }
      }
    }
  }

  // ——— Blocs et mouvements choisis (E06-REQ-71, 72)

  /// Les blocs atteints, et le départ de ceux arrêtés avant leur deload. Le bloc en cours (`cycle`) est atteint si sa
  /// semaine de deload a commencé à [now], comme `cyclePosition` ; un bloc passé (`cycles[]`), si `reached > weeks`.
  /// Un bloc arrêté avant son deload n'en a pas. « Deload now » de la PWA (`deloadNow`, js/store.js) recule `start`
  /// pour que le deload tombe cette semaine : le deload lu est juste, le début est celui que la PWA a gardé.
  (List<Block>, List<DateTime>) _readBlocks() {
    final reached = <Block>[];
    final stopped = <DateTime>[];
    void read(Map<String, Object?> cycle, {required bool isCurrent}) {
      final start = _int(cycle['start']);
      final weeks = _int(cycle['weeks']);
      if (start == null || weeks == null || weeks < 1) {
        _reject(UnreadableField.block, '');
        return;
      }
      final startDay = DateTime.fromMillisecondsSinceEpoch(start);
      final shifted = DateTime(startDay.year, startDay.month, startDay.day + 7 * (_int(cycle['shift']) ?? 0));
      final deload = DateTime(shifted.year, shifted.month, shifted.day + 7 * weeks);
      final isReached = isCurrent ? !weekStart(now).isBefore(weekStart(deload)) : (_int(cycle['reached']) ?? 0) > weeks;
      if (isReached) {
        reached.add(Block(startWeek: plannedWeekKey(shifted), deloadWeek: plannedWeekKey(deload)));
      } else if (!isCurrent) {
        stopped.add(weekStart(shifted));
      }
    }

    for (final raw in _list(root['cycles'])) {
      final cycle = _map(raw);
      if (cycle == null) {
        _reject(UnreadableField.block, '');
      } else {
        read(cycle, isCurrent: false);
      }
    }
    if (_map(root['cycle']) case final cycle?) read(cycle, isCurrent: true);
    // Deux blocs au même départ : le premier lu reste, comme l'écriture `INSERT OR IGNORE` du mode compléter.
    final byStart = <String, Block>{};
    for (final b in reached) {
      byStart.putIfAbsent(b.startWeek, () => b);
    }
    return (byStart.values.toList()..sort((a, b) => a.startWeek.compareTo(b.startWeek)), stopped..sort());
  }

  /// Les mouvements choisis de la PWA, du plus ancien au plus récent, reliés au catalogue ; trois au plus. Un mouvement
  /// sans fiche est déjà listé comme exercice inconnu.
  List<String> _readFocus() {
    final ids = <String>[];
    for (final raw in _list(profile['focus'])) {
      final target = _targets[_string(raw)];
      if (target is _CatalogueTarget && !ids.contains(target.exercise.id)) ids.add(target.exercise.id);
    }
    return ids.length > focusMax ? ids.sublist(ids.length - focusMax) : ids;
  }

  /// Les réglages d'exercices, avec l'instant du choix des mouvements choisis : celui de l'import, plus leur rang en ms,
  /// pour garder leur ordre (E06-REQ-72.1).
  List<ExerciseSetting> _withFocus(List<String> focus) {
    final settings = Map.of(_settings);
    for (final (rank, id) in focus.indexed) {
      final focusedAt = Value<int?>(now.millisecondsSinceEpoch + rank);
      settings[id] =
          settings[id]?.copyWith(focusedAt: focusedAt) ??
          ExerciseSetting(
            exerciseId: id,
            preference: Preference.neutral,
            isAbsentAtGym: false,
            focusedAt: focusedAt.value,
          );
    }
    return settings.values.toList();
  }

  // ——— Données hors v1 : une ligne par catégorie, avec le nombre d'éléments laissés de côté

  void _readOutOfScope() {
    final habits = _map(root['habits']) ?? const {};
    _skip(NotImportedCategory.dailyHabits, habits.length + (profile['stepsTarget'] != null ? 1 : 0));

    final rope = _map(root['corde']);
    final ropeDays = _map(rope?['done'])?.length ?? 0;
    _skip(NotImportedCategory.ropePlan, ropeDays + (profile['endurance'] != null ? 1 : 0));

    // Les blocs, les deloads et les mouvements choisis sont repris (E06-REQ-73.7) : ils ne sont plus comptés ici.
    final sessions = [for (final s in _list(root['sessions'])) ?_map(s)];
    final returnSessions = sessions.where((s) => _true(s['reprise'])).length;
    _skip(NotImportedCategory.returnAfterBreak, (root['reprise'] != null ? 1 : 0) + returnSessions);

    _skip(NotImportedCategory.activeWorkout, root['active'] != null ? 1 : 0);
    _skip(NotImportedCategory.recentExercises, _list(root['recentExercises']).length);

    const profileFields = ['firstName', 'age', 'height', 'bodyWeight', 'goal', 'level', 'warmup'];
    _skip(NotImportedCategory.profile, profileFields.where((k) => profile[k] != null).length);

    _skip(NotImportedCategory.lastPlace, profile['place'] != null ? 1 : 0);

    final notes = _list(root['exercises']).where((e) => (_string(_map(e)?['note']) ?? '').trim().isNotEmpty);
    _skip(NotImportedCategory.exerciseNotes, notes.length);

    final programs = [for (final p in _list(root['programs'])) ?_map(p)];
    final origins = programs.where((p) {
      final split = _string(p['split']);
      return (split != null && split != 'perso') || p['sharedBy'] != null || p['sharedFrom'] != null;
    });
    final activeSplit = _string(profile['split']);
    _skip(NotImportedCategory.programOrigin, origins.length + (activeSplit != null && activeSplit != 'perso' ? 1 : 0));

    final suggested = sessions.expand((s) => _list(s['entries'])).where((e) => _map(e)?['next'] != null);
    _skip(NotImportedCategory.suggestedLoads, suggested.length);
  }
}
