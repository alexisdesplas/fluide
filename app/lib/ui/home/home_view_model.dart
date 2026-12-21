// Accueil : les séances types du programme en cours, relues à chaque changement de la base.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/repositories/program_repository.dart';
import '../../utils/result.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required ProgramRepository programRepository}) {
    _subscription = programRepository.watchActiveProgram().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _program = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
  }

  late final StreamSubscription<Result<ProgramOverview?>> _subscription;

  bool _loading = true;
  bool _failed = false;
  ProgramOverview? _program;

  bool get loading => _loading;
  bool get failed => _failed;

  /// Programme en cours ; null tant que rien n'a été importé.
  ProgramOverview? get program => _program;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
