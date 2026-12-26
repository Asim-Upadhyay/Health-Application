import 'package:material_ui/material_ui.dart';

import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Interactive 5-step bilingual guided app tour dialog.
/// Auto-opens once after first sign-in and is replayable anytime from the top bar.
class AppTourDialog extends StatefulWidget {
  const AppTourDialog({
    super.key,
    required this.store,
  });

  final HealthStore store;

  @override
  State<AppTourDialog> createState() => _AppTourDialogState();
}

class _AppTourDialogState extends State<AppTourDialog> {
  int _stepIndex = 0;

  static const List<IconData> _stepIcons = <IconData>[
    Icons.home_rounded,
    Icons.medication_rounded,
    Icons.description_rounded,
    Icons.edit_note_rounded,
    Icons.medical_information_rounded,
  ];

  void _completeTour() {
    widget.store.markTourSeen();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.strings;
        final p = AppPalette.of(context);
        final steps = s.tourSteps;
        final total = steps.length;
        final step = steps[_stepIndex];
        final isFirst = _stepIndex == 0;
        final isLast = _stepIndex == total - 1;

        return Dialog(
          key: const Key('app_tour_dialog'),
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: p.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top pill + Skip button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.primaryTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${s.tourBadgeLabel} · ${s.tourStepProgress(_stepIndex + 1, total)}',
                            key: const Key('tour_step_counter'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.primaryEmphasis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        key: const Key('tour_skip_button'),
                        onPressed: _completeTour,
                        child: Text(s.tourSkip),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 5-step interactive progress indicator bar (tap any segment to jump)
                  Row(
                    children: List<Widget>.generate(total, (idx) {
                      final active = idx <= _stepIndex;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _stepIndex = idx),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              height: 5,
                              margin: EdgeInsets.only(right: idx < total - 1 ? 6 : 0),
                              decoration: BoxDecoration(
                                color: active ? p.primary : p.border,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),

                  // Step icon & content
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: _stepIndex == 3
                              ? p.draftAmberTint
                              : p.primaryTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _stepIcons[_stepIndex],
                          size: 26,
                          color: _stepIndex == 3 ? p.draftAmber : p.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              key: const Key('tour_step_title'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: p.inkMuted,
                                    height: 1.4,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Clinical tip callout
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.tips_and_updates_outlined,
                          size: 17,
                          color: p.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            step.tip,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: p.inkPrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Bottom navigation actions (Back / Next or Finish)
                  Row(
                    children: [
                      if (!isFirst) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('tour_back_button'),
                            onPressed: () => setState(() => _stepIndex -= 1),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: Text(
                              s.tourBack,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          key: isLast
                              ? const Key('tour_finish_button')
                              : const Key('tour_next_button'),
                          onPressed: isLast
                              ? _completeTour
                              : () => setState(() => _stepIndex += 1),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          icon: Icon(
                            isLast
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isLast ? s.tourFinish : s.tourNext,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
