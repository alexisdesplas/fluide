// Corriger une série d'une séance passée (E06, story 7 ; maquette 16.3 ; E06-REQ-41), sur un écran dédié : la charge
// dans l'unité du matériel copié dans la séance (lbs pour les machines et les poulies), les reps, l'effort, chacun avec
// − et +, la charge et les reps aussi au clavier. « Save » enregistre et revient à la séance ; la flèche revient sans
// rien changer.

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'past_workout_screen.dart';
import 'past_workout_view_model.dart';

class PastSetScreen extends StatefulWidget {
  const PastSetScreen({super.key, required this.viewModel});
  final PastWorkoutViewModel viewModel;

  @override
  State<PastSetScreen> createState() => _PastSetScreenState();
}

class _PastSetScreenState extends State<PastSetScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.save.addListener(_onSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_onSaved);
    super.dispose();
  }

  /// Enregistrée : retour à la séance, qui montre la série corrigée (E06-REQ-41.2).
  void _onSaved() {
    if (widget.viewModel.save.completed && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final workout = vm.workout, editing = vm.editing, draft = vm.draft;
    if (workout == null || editing == null || draft == null) {
      return PastWorkoutFrame(
        backLabel: workout?.name ?? En.calendarTitle,
        child: vm.loading
            ? const SizedBox.shrink()
            : Column(
                key: const ValueKey('past-set-gone'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ErrorTile(workout == null ? En.workoutGone : En.setGone),
                  const SizedBox(height: 16),
                  FlatActionButton(label: En.back, onPressed: () => context.pop()),
                ],
              ),
      );
    }
    final entry = editing.entry;
    final unit = formatLoadUnit(entry.equipment, editing.set.pulleyRatio);
    return PastWorkoutFrame(
      backLabel: workout.name,
      bottom: ListenableBuilder(
        listenable: vm.save,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (vm.save.error) ...[
              const ErrorTile(En.saveError, key: ValueKey('save-error')),
              const SizedBox(height: 8),
            ],
            PrimaryButton(
              key: const ValueKey('save-past-set'),
              label: En.save,
              onPressed: vm.save.running || !vm.canSave ? null : vm.save.execute,
            ),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: const DisplayTitle(En.editSet, size: 40)),
          const SizedBox(height: 4),
          NoteText(En.editSetSubtitle(entry.name, editing.number, workout.startedAt)),
          const SizedBox(height: 24),
          _TypedStepper(
            key: const ValueKey('past-weight'),
            label: entry.equipment.isBodyweight ? En.addedWeight : En.load,
            caption: unit,
            value: formatLoadValue(draft.weightKg, entry.equipment),
            isValid: vm.isWeightValid,
            isDecimal: !entry.equipment.readsInLbs,
            decreaseLabel: En.lighter,
            increaseLabel: En.heavier,
            onDecrease: vm.lighter,
            onIncrease: vm.heavier,
            onTyped: vm.typeWeight,
          ),
          const SizedBox(height: 8),
          _TypedStepper(
            key: const ValueKey('past-reps'),
            label: En.repsLabel,
            value: '${draft.reps}',
            isValid: vm.isRepsValid,
            isDecimal: false,
            decreaseLabel: En.fewerReps,
            increaseLabel: En.moreReps,
            onDecrease: vm.fewerReps,
            onIncrease: vm.moreReps,
            onTyped: vm.typeReps,
          ),
          const SizedBox(height: 8),
          StepperTile(
            key: const ValueKey('past-effort'),
            label: En.rpeLabel,
            caption: En.effortHint(draft.rpe),
            value: En.effortValue(draft.rpe),
            decreaseLabel: En.lessEffort,
            increaseLabel: En.moreEffort,
            onDecrease: vm.lessEffort,
            onIncrease: vm.moreEffort,
          ),
          const SizedBox(height: 20),
          const NoteText(En.editSetNote),
        ],
      ),
    );
  }
}

/// Une valeur et ses − + (comme [StepperTile]), la valeur tapable au clavier : le nombre tapé passe au ViewModel à
/// chaque frappe ; un − ou un + remet le champ à la valeur du ViewModel.
class _TypedStepper extends StatefulWidget {
  const _TypedStepper({
    super.key,
    required this.label,
    this.caption,
    required this.value,
    required this.isValid,
    required this.isDecimal,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
    required this.onTyped,
  });

  final String label;
  final String? caption;
  final String value;

  /// Ce qui est tapé se lit : sinon le champ le garde, pour qu'on le corrige, au lieu de remettre la valeur.
  final bool isValid;
  final bool isDecimal;
  final String decreaseLabel, increaseLabel;
  final VoidCallback onDecrease, onIncrease;
  final ValueChanged<String> onTyped;

  @override
  State<_TypedStepper> createState() => _TypedStepperState();
}

class _TypedStepperState extends State<_TypedStepper> {
  late final _controller = TextEditingController(text: widget.value);

  static double? _parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

  @override
  void didUpdateWidget(_TypedStepper old) {
    super.didUpdateWidget(old);
    // Ce qui est en train d'être tapé (« 72. ») reste tel quel tant qu'il vaut la valeur du ViewModel.
    if (widget.isValid && _parse(_controller.text) != _parse(widget.value)) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: theme.textTheme.titleMedium),
        if (widget.caption case final caption?) Text(caption, style: theme.textTheme.bodySmall),
      ],
    );
    final field = SizedBox(
      width: 112,
      child: TextField(
        controller: _controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.numberWithOptions(decimal: widget.isDecimal),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(widget.isDecimal ? r'[0-9.,]' : r'[0-9]'))],
        style: displayStyle(44, height: 1, color: theme.colorScheme.onSurface),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 4),
        ),
        onChanged: widget.onTyped,
      ),
    );
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundButton(
          icon: FluideIcons.minus,
          tooltip: widget.decreaseLabel,
          onPressed: widget.onDecrease,
          size: roundButtonSmall,
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Semantics(label: widget.label, textField: true, child: field),
          ),
        ),
        RoundButton(
          icon: FluideIcons.plus,
          tooltip: widget.increaseLabel,
          onPressed: widget.onIncrease,
          size: roundButtonSmall,
        ),
      ],
    );
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: usesLargeText(context)
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name, const SizedBox(height: 8), stepper])
          : Row(
              children: [
                Expanded(child: name),
                stepper,
              ],
            ),
    );
  }
}
