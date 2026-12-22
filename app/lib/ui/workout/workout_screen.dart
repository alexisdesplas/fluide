// Écran de séance (E02-REQ-02) : toute la séance sur la route /workout, sans autre route. Chaque étape a son fichier,
// dans le même cadre (WorkoutFrame) ; celui-ci choisit l'étape et tient les sorties : « Finish » et le geste retour.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../core/fluide_components.dart';
import 'amrap_panel.dart';
import 'edit_panel.dart';
import 'finish_panels.dart';
import 'interval_panel.dart';
import 'rest_panel.dart';
import 'set_panel.dart';
import 'workout_view_model.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.viewModel});
  final WorkoutViewModel viewModel;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // Au retour au premier plan, un repos fini entre-temps laisse la place à la série tout de suite, sans attendre la
  // seconde suivante (E02-REQ-43.2).
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  bool _isLeaving = false;
  bool _isFinishOpen = false;

  WorkoutViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _home() {
    if (_isLeaving) return;
    _isLeaving = true;
    context.go(Routes.home);
  }

  Future<void> _openFinish() async {
    if (_isFinishOpen || vm.finish.running || vm.abandon.running) return;
    _isFinishOpen = true;
    try {
      await showFinishSheet(context, vm);
    } finally {
      _isFinishOpen = false;
    }
  }

  /// Geste retour (E02-REQ-46.2) : il ferme d'abord l'écran de correction ou de préparation, mène à l'accueil depuis le
  /// bilan, et ouvre « Finish » partout ailleurs.
  void _back() {
    switch (vm.mode) {
      case WorkoutMode.correct:
        vm.cancelCorrection();
      case WorkoutMode.prepare:
        vm.cancelPreparing();
      case WorkoutMode.summary:
        _home();
      case WorkoutMode.loading || WorkoutMode.gone:
        break;
      default:
        _openFinish();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: EdgeBackGesture(
      onBack: _back,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final mode = vm.mode;
          if (mode == WorkoutMode.gone) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _home();
            });
          }
          return switch (mode) {
            WorkoutMode.loading || WorkoutMode.gone => const Scaffold(body: Center(child: CircularProgressIndicator())),
            WorkoutMode.toDo => SetPanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.timed => ComingFormatPanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.interval => IntervalPanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.amrap => AmrapPanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.rest => RestPanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.correct => CorrectPanel(vm: vm),
            WorkoutMode.prepare => PreparePanel(vm: vm),
            WorkoutMode.allDone => AllDonePanel(vm: vm, onFinish: _openFinish),
            WorkoutMode.summary => SummaryPanel(vm: vm, onHome: _home),
          };
        },
      ),
    ),
  );
}
