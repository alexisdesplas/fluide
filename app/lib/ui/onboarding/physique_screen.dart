// Physique visé : un des huit types (E01-REQ-03.1). Après un import PWA, « Enregistrer » n'écrit que le profil (03.2).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'onboarding_paths.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class PhysiqueScreen extends StatelessWidget {
  const PhysiqueScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  Future<void> _save(BuildContext context) async {
    await viewModel.saveProfile.execute();
    if (viewModel.saveProfile.completed && context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final save = viewModel.saveProfile;
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, save]),
      builder: (context, _) {
        final chosen = viewModel.physique != null;
        return OnboardingScaffold(
          title: Fr.physiqueTitle,
          intro: Fr.physiqueIntro,
          actions: [
            if (viewModel.profileOnly)
              FilledButton(
                onPressed: !chosen || save.running ? null : () => _save(context),
                child: const Text(Fr.saveProfile),
              )
            else
              FilledButton(
                onPressed: chosen ? () => context.push(viewModel.mode.paths.points) : null,
                child: const Text(Fr.continueButton),
              ),
          ],
          children: [
            if (save.error) const OnboardingError(message: Fr.profileSaveError),
            RadioGroup<PhysiqueTarget>(
              groupValue: viewModel.physique,
              onChanged: viewModel.selectPhysique,
              child: Column(
                children: [
                  for (final p in PhysiqueTarget.values)
                    RadioListTile<PhysiqueTarget>(value: p, title: Text(Fr.physiqueName(p))),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
