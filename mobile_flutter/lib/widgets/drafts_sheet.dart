import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Bottom sheet displaying all saved Prescription & Summary drafts
/// with 1-tap Resume, Publish, and Delete controls.
class DraftsSheet extends StatelessWidget {
  const DraftsSheet({
    super.key,
    required this.store,
    required this.onResumeDraft,
  });

  final HealthStore store;
  final ValueChanged<HealthDraft> onResumeDraft;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.strings;
        final p = AppPalette.of(context);
        final drafts = store.drafts;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.draftAmberTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.edit_note_rounded,
                        color: p.draftAmber,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.savedDraftsTitle(drafts.length),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            s.savedDraftsSubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: s.closeDraftsTooltip,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (drafts.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 36,
                          color: p.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.noPendingDrafts,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: drafts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final draft = drafts[index];
                        final member = store.memberById(draft.memberId);
                        final isRx = draft.kind == DraftKind.prescription;
                        final isMessageOrSos =
                            draft.kind == DraftKind.message ||
                                draft.kind == DraftKind.sos;
                        final IconData draftIcon;
                        switch (draft.kind) {
                          case DraftKind.prescription:
                            draftIcon = Icons.medication_outlined;
                            break;
                          case DraftKind.summary:
                            draftIcon = Icons.description_outlined;
                            break;
                          case DraftKind.message:
                            draftIcon = Icons.chat_bubble_outline_rounded;
                            break;
                          case DraftKind.sos:
                            draftIcon = Icons.emergency_rounded;
                            break;
                        }
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: draft.kind == DraftKind.sos
                                          ? p.alertTint
                                          : p.draftAmberTint,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      s.draftKindLabel(draft.kind),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: draft.kind == DraftKind.sos
                                            ? p.alert
                                            : p.draftAmber,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (member != null)
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.primaryTint,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          member.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: p.primaryEmphasis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Text(
                                    s.formatRelativeTime(draft.updatedAt),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    draftIcon,
                                    size: 18,
                                    color: draft.kind == DraftKind.sos
                                        ? p.alert
                                        : p.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      draft.title,
                                      style: Theme.of(context).textTheme.titleMedium,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      key: Key('draft_resume_${draft.id}'),
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        onResumeDraft(draft);
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(46),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 10,
                                        ),
                                      ),
                                      icon: const Icon(Icons.edit_outlined, size: 17),
                                      label: Text(
                                        s.resumeButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      key: Key('draft_publish_${draft.id}'),
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        final nav = Navigator.of(context);
                                        await store.publishDraft(draft);
                                        if (store.draftsCount == 0 && nav.canPop()) {
                                          nav.pop();
                                        }
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isMessageOrSos
                                                  ? s.draftPublishedMessageToast(
                                                      draft.title,
                                                    )
                                                  : s.publishedDraftToast(
                                                      draft.title,
                                                      isRx,
                                                    ),
                                            ),
                                          ),
                                        );
                                      },
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size.fromHeight(46),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 10,
                                        ),
                                      ),
                                      icon: const Icon(Icons.publish_rounded, size: 17),
                                      label: Text(
                                        s.publishButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 46,
                                    height: 46,
                                    child: OutlinedButton(
                                      key: Key('draft_delete_${draft.id}'),
                                      onPressed: () async {
                                        final messenger =
                                            ScaffoldMessenger.of(context);
                                        await store.deleteDraft(draft.id);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(s.deletedDraftToast),
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(46, 46),
                                        padding: EdgeInsets.zero,
                                        foregroundColor: p.alert,
                                        side: BorderSide(
                                          color: p.alert.withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Tooltip(
                                        message: s.deleteDraftTooltip,
                                        child: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
