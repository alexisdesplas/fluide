// Changer un exercice d'une séance type : remplaçants proposés, recherche, rien d'écrit avant la confirmation
// (E01-REQ-13, INV-1).

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/ui/replace_exercise/replace_exercise_view_model.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TemplateItem item;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue));
    // Le premier exercice de la première séance : un exercice de Pecs à la barre (gros muscle en premier).
    final first = (await (db.select(db.sessionTemplates)..where((t) => t.position.equals(0))).getSingle()).id;
    item = await (db.select(
      db.templateItems,
    )..where((i) => i.templateId.equals(first) & i.position.equals(0))).getSingle();
  });
  tearDown(() => db.close());

  Future<ReplaceExerciseViewModel> loaded(String itemId) async {
    final vm = ReplaceExerciseViewModel(
      itemId: itemId,
      catalogue: catalogue,
      programRepository: ProgramRepository(db, catalogue),
      settingsRepository: SettingsRepository(db),
    );
    addTearDown(vm.dispose);
    while (vm.load.running) {
      await Future<void>.delayed(Duration.zero);
    }
    return vm;
  }

  test('E01-REQ-13.1 the same muscle by rank, without the current exercise', () async {
    final vm = await loaded(item.id);
    final current = catalogue.byId(item.exerciseId!)!;
    expect(vm.current, current);
    expect(vm.templateName, 'Full body A');
    final expected = catalogue.exercises.where((e) => e.muscle == current.muscle && e.id != current.id).toList()
      ..sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : a.name.compareTo(b.name));
    expect(vm.candidates, expected);
    expect(vm.candidates, isNot(contains(current)));
  });

  test('E01-REQ-13.1 search by name in the whole catalogue, accents and case ignored', () async {
    final vm = await loaded(item.id);
    final current = vm.current!;
    vm.setQuery('SQUAT');
    expect(vm.candidates, isNotEmpty);
    expect(vm.candidates.map((e) => e.muscle).toSet(), isNot({current.muscle}), reason: 'tout le catalogue');
    expect(vm.candidates.every((e) => e.name.toLowerCase().contains('squat')), isTrue);
    final accented = catalogue.exercises.firstWhere((e) => e.name.contains('é') && e.id != current.id);
    vm.setQuery(accented.name.replaceAll('é', 'e').toUpperCase());
    expect(vm.candidates, contains(accented));
    vm.setQuery(current.name);
    expect(vm.candidates, isNot(contains(current)), reason: 'jamais l\'exercice actuel');
    vm.setQuery('zzz introuvable');
    expect(vm.candidates, isEmpty);
  });

  test('E01-REQ-13.6 in pain or absent from the gym: neither in the list nor in the search', () async {
    final usual = (await loaded(item.id)).candidates;
    final pain = usual[0], absent = usual[1];
    for (final (id, preference, isAbsent) in [
      (pain.id, Preference.pain, false),
      (absent.id, Preference.neutral, true),
      (usual[2].id, Preference.dislike, false),
    ]) {
      await db
          .into(db.exerciseSettings)
          .insert(
            ExerciseSettingsCompanion.insert(
              exerciseId: id,
              preference: Value(preference),
              isAbsentAtGym: Value(isAbsent),
            ),
          );
    }
    final vm = await loaded(item.id);
    expect(vm.candidates, usual.skip(2));
    for (final e in [pain, absent]) {
      vm.setQuery(e.name);
      expect(vm.candidates, isNot(contains(e)), reason: e.name);
    }
  });

  test('E01-REQ-13.6 the settings cannot be read: the load fails, nothing to choose', () async {
    await db.customStatement('DROP TABLE week_settings');
    final vm = await loaded(item.id);
    expect(vm.load.error, isTrue);
    expect(vm.candidates, isEmpty);
  });

  test('E01-REQ-13.7 the confirmation tells the starting load, and none for a bodyweight exercise', () {
    expect(
      Fr.replaceConfirmBody('A', 'B', 'Haut', '4 × 10', loaded: true),
      '« B » remplace « A » dans Haut, en 4 × 10. '
      'Il part de la charge de sa dernière séance en séries, ou d\'une charge de départ à ajuster.',
    );
    expect(Fr.replaceConfirmBody('A', 'B', 'Haut', '', loaded: false), '« B » remplace « A » dans Haut.');
  });

  test('E01-REQ-13.2, 13.3 nothing is written before the confirmation', () async {
    final before = await snapshot(db);
    final vm = await loaded(item.id);
    vm.setQuery('squat');
    expect(vm.candidates, isNotEmpty);
    expect(await snapshot(db), before);
  });

  test('E01-REQ-13.4 confirming replaces the exercise, sets and reps kept', () async {
    final vm = await loaded(item.id);
    final replacement = vm.candidates[3];
    await vm.replace.execute(replacement.id);
    expect(vm.replace.completed, isTrue);
    final row = await (db.select(db.templateItems)..where((i) => i.id.equals(item.id))).getSingle();
    expect(
      (row.exerciseId, row.sets, row.repsMin, row.repsMax, row.restSeconds, row.format),
      (replacement.id, item.sets, item.repsMin, item.repsMax, item.restSeconds, ExerciseFormat.series),
    );
  });

  test('an exercise missing from the catalogue: the load fails, nothing to choose', () async {
    await (db.update(db.templateItems)..where((i) => i.id.equals(item.id))).write(
      const TemplateItemsCompanion(exerciseId: Value('absent-du-catalogue')),
    );
    final vm = await loaded(item.id);
    expect(vm.load.error, isTrue);
    expect(vm.current, isNull);
    expect(vm.candidates, isEmpty);
  });

  test('an unknown line: the load fails, nothing to choose', () async {
    final vm = await loaded('nope');
    expect(vm.load.error, isTrue);
    expect(vm.current, isNull);
    expect(vm.candidates, isEmpty);
  });
}
