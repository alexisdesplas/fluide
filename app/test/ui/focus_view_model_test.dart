// ViewModel des mouvements à faire progresser (story 3.3) : liste relue, « sera retiré » à trois, choix et retrait
// avec leur message, recherche sans accents ni casse, notes « déjà choisi » et « au programme ».

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/ui/settings/focus_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

/// Dépôt dont l'écriture des choix échoue.
class _FailingFocusRepository extends FocusRepository {
  _FailingFocusRepository(super.db, super.catalogue);

  @override
  Future<Result<String?>> choose(String exerciseId) async => Result.error(StateError('disque plein'));

  @override
  Future<Result<void>> remove(String exerciseId) async => Result.error(StateError('disque plein'));
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late FocusRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = FocusRepository(db, catalogue, now: TestClock().now);
    await seedProgram(db);
  });
  tearDown(() => db.close());

  Future<FocusViewModel> open([FocusRepository? repo]) async {
    final vm = FocusViewModel(focusRepository: repo ?? repository, catalogue: catalogue);
    addTearDown(vm.dispose);
    await pumpEventQueue();
    return vm;
  }

  test('empty at first: nothing chosen, nobody leaves', () async {
    final vm = await open();
    expect((vm.loading, vm.failed, vm.count, vm.max, vm.leavingName), (false, false, 0, 3, null));
  });

  test('E03-REQ-16.1 three chosen: « Choisir » stays open and names the one that will leave', () async {
    final vm = await open();
    for (final id in [pullUp, bench, cableCrunch]) {
      await vm.choose.execute(id);
    }
    await pumpEventQueue();
    expect(vm.movements.map((m) => m.exerciseId), [pullUp, bench, cableCrunch]);
    expect(vm.leavingName, 'Traction');
    await vm.choose.execute('developpe-militaire');
    await pumpEventQueue();
    expect(vm.movements.map((m) => m.exerciseId), [bench, cableCrunch, 'developpe-militaire']);
    expect(vm.leavingName, 'Développé couché avec barre');
  });

  test('E03-REQ-19.2 the confirmation names the host template, or says it will progress', () async {
    final vm = await open();
    await vm.choose.execute(bench);
    expect(vm.confirmation, Fr.focusChosen('Développé couché avec barre'));
    vm.clearConfirmation();
    expect(vm.confirmation, isNull);
    await vm.choose.execute('developpe-militaire');
    expect(vm.confirmation, 'Développé militaire ajouté en tête de Haut');
  });

  test('remove: the confirmation, and the list follows', () async {
    final vm = await open();
    await vm.choose.execute(bench);
    await vm.remove.execute(bench);
    await pumpEventQueue();
    expect(vm.confirmation, 'Développé couché avec barre retiré');
    expect(vm.movements, isEmpty);
  });

  test('a failed write: the error message, no confirmation', () async {
    final vm = await open(_FailingFocusRepository(db, catalogue));
    await vm.choose.execute(bench);
    expect((vm.choose.error, vm.message, vm.confirmation), (true, Fr.focusChooseError, null));
    await vm.remove.execute(bench);
    expect(vm.message, Fr.focusRemoveError);
  });

  group('the pick list', () {
    test('the whole catalogue, by muscle then rank', () async {
      final vm = await open();
      final groups = vm.candidates;
      expect(groups.map((g) => g.muscle).toList(), [
        for (final m in Muscle.values)
          if (catalogue.exercises.any((e) => e.muscle == m)) m,
      ]);
      expect(groups.fold<int>(0, (n, g) => n + g.candidates.length), catalogue.exercises.length);
      for (final g in groups) {
        final ranks = [for (final c in g.candidates) c.exercise.rank];
        expect(ranks, [...ranks]..sort());
      }
    });

    test('search without accents nor case: « elevation LATERALE » finds « Élévation latérale »', () async {
      final vm = await open();
      vm.search('elevation LATERALE');
      final names = [
        for (final g in vm.candidates)
          for (final c in g.candidates) c.exercise.name,
      ];
      expect(names, contains('Élévation latérale avec haltères'));
      expect(names.every((n) => n.toLowerCase().contains('latérale')), isTrue);
      expect(vm.candidates.map((g) => g.muscle), contains(Muscle.shoulders));
      vm.search('zzz');
      expect(vm.candidates, isEmpty);
    });

    test('notes: « déjà choisi » and « au programme »', () async {
      final vm = await open();
      await vm.choose.execute(cableCrunch);
      await pumpEventQueue();
      FocusCandidate candidate(String id) =>
          vm.candidates.expand((g) => g.candidates).firstWhere((c) => c.exercise.id == id);
      expect((candidate(cableCrunch).isChosen, candidate(cableCrunch).isInProgram), (true, true));
      expect((candidate(bench).isChosen, candidate(bench).isInProgram), (false, true));
      expect((candidate('developpe-militaire').isChosen, candidate('developpe-militaire').isInProgram), (false, false));
    });
  });
}
