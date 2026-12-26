import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../screens/emergency_screen.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet wrapper delegating directly to [EmergencyHubContent].
/// Preserved for compatibility when opened as a sheet alongside the dedicated SOS tab.
class EmergencyHubSheet extends StatelessWidget {
  const EmergencyHubSheet({
    super.key,
    required this.store,
    required this.onRequestBloodDraft,
    this.onComposeSosMessage,
  });

  final HealthStore store;
  final void Function(FamilyMember member, String bloodGroup)
      onRequestBloodDraft;
  final VoidCallback? onComposeSosMessage;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.strings;
        final p = AppPalette.of(context);
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.92,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 8, 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: p.alertTint,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.emergency_rounded,
                            color: p.alert,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.emergencyHubTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                s.emergencyHubSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('emergency_hub_close'),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          tooltip: s.closeTooltip,
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: EmergencyHubContent(
                      store: store,
                      isBottomSheet: true,
                      onRequestBloodDraft: onRequestBloodDraft,
                      onComposeSosMessage: onComposeSosMessage,
                    ),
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
