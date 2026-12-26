import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

enum _AlertFilter { all, unread, critical, medication }

/// Filterable Alert Notifications Center bottom sheet with Mark All Read
/// and inline action buttons (Auto-Draft, Emergency Hub, Mark Read).
class AlertsSheet extends StatefulWidget {
  const AlertsSheet({
    super.key,
    required this.store,
    required this.onOpenEmergencyHub,
    required this.onOpenCaregiverDraft,
  });

  final HealthStore store;
  final VoidCallback onOpenEmergencyHub;
  final void Function(FamilyMember? member, AppAlert alert)
      onOpenCaregiverDraft;

  @override
  State<AlertsSheet> createState() => _AlertsSheetState();
}

class _AlertsSheetState extends State<AlertsSheet> {
  _AlertFilter _filter = _AlertFilter.all;

  List<AppAlert> _filteredAlerts(List<AppAlert> alerts) {
    switch (_filter) {
      case _AlertFilter.all:
        return alerts;
      case _AlertFilter.unread:
        return alerts.where((a) => !a.isRead).toList();
      case _AlertFilter.critical:
        return alerts.where((a) => a.severity == 'critical').toList();
      case _AlertFilter.medication:
        return alerts.where((a) => a.category == 'medication').toList();
    }
  }

  IconData _iconFor(AppAlert alert) {
    if (alert.severity == 'critical' || alert.category == 'emergency') {
      return Icons.emergency_rounded;
    }
    if (alert.category == 'medication') {
      return Icons.medication_outlined;
    }
    if (alert.category == 'vitals') {
      return Icons.monitor_heart_outlined;
    }
    return Icons.notifications_active_outlined;
  }

  Color _accentFor(AppAlert alert, AppPalette p) {
    switch (alert.severity) {
      case 'critical':
        return p.alert;
      case 'warning':
        return p.draftAmber;
      default:
        return p.primary;
    }
  }

  Color _tintFor(AppAlert alert, AppPalette p) {
    switch (alert.severity) {
      case 'critical':
        return p.alertTint;
      case 'warning':
        return p.draftAmberTint;
      default:
        return p.primaryTint;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.strings;
        final p = AppPalette.of(context);
        final allAlerts = widget.store.alerts;
        final unreadCount = widget.store.unreadAlertCount;
        final visible = _filteredAlerts(allAlerts);

        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.88,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: unreadCount > 0 ? p.alertTint : p.primaryTint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.notifications_active_outlined,
                          color: unreadCount > 0 ? p.alert : p.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.alertsCenterTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              s.alertsUnreadSubtitle(unreadCount),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (unreadCount > 0)
                        TextButton(
                          key: const Key('alerts_mark_all_read_button'),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await widget.store.markAllAlertsRead();
                            messenger.showSnackBar(
                              SnackBar(content: Text(s.allAlertsReadToast)),
                            );
                          },
                          child: Text(
                            s.markAllReadButton,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      IconButton(
                        key: const Key('alerts_sheet_close'),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: s.closeTooltip,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Filter chips (4 equal-width pills, zero horizontal clipping)
                  Row(
                    children: [
                      Expanded(
                        child: _buildFilterChip(
                          key: const Key('alert_filter_all'),
                          label: s.alertFilterAll,
                          filter: _AlertFilter.all,
                          p: p,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildFilterChip(
                          key: const Key('alert_filter_unread'),
                          label: unreadCount > 0
                              ? '${s.alertFilterUnread} ($unreadCount)'
                              : s.alertFilterUnread,
                          filter: _AlertFilter.unread,
                          p: p,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildFilterChip(
                          key: const Key('alert_filter_critical'),
                          label: s.alertFilterCritical,
                          filter: _AlertFilter.critical,
                          p: p,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildFilterChip(
                          key: const Key('alert_filter_meds'),
                          label: s.alertFilterMeds,
                          filter: _AlertFilter.medication,
                          p: p,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (visible.isEmpty)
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
                            Icons.notifications_none_rounded,
                            size: 36,
                            color: p.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.noAlertsMatchTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.noAlertsMatchSubtitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final alert = visible[index];
                          final accent = _accentFor(alert, p);
                          final tint = _tintFor(alert, p);
                          final member = alert.memberId != null
                              ? widget.store.memberById(alert.memberId!)
                              : null;

                          return Container(
                            key: Key('alert_card_${alert.id}'),
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: alert.isRead
                                  ? p.surface
                                  : tint.withValues(alpha: p.isDark ? 0.3 : 0.25),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: alert.isRead
                                    ? p.border
                                    : accent.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: tint,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Icon(
                                        _iconFor(alert),
                                        size: 17,
                                        color: accent,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (!alert.isRead) ...[
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: accent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  alert.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                s.formatRelativeTime(
                                                  alert.createdAt,
                                                ),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            alert.message,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: p.inkPrimary
                                                      .withValues(alpha: 0.85),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                // Strict equal-width inline action row
                                Row(
                                  children: [
                                    if (alert.category == 'medication') ...[
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          key: Key(
                                            'alert_action_draft_${alert.id}',
                                          ),
                                          onPressed: () {
                                            widget.store
                                                .markAlertRead(alert.id);
                                            Navigator.of(context).pop();
                                            widget.onOpenCaregiverDraft(
                                              member,
                                              alert,
                                            );
                                          },
                                          style: OutlinedButton.styleFrom(
                                            minimumSize:
                                                const Size.fromHeight(46),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 10,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 16,
                                          ),
                                          label: Text(
                                            s.autoDraftButton,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                    ] else if (alert.category ==
                                        'emergency') ...[
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          key: Key(
                                            'alert_action_emergency_${alert.id}',
                                          ),
                                          onPressed: () {
                                            widget.store
                                                .markAlertRead(alert.id);
                                            Navigator.of(context).pop();
                                            widget.onOpenEmergencyHub();
                                          },
                                          style: OutlinedButton.styleFrom(
                                            minimumSize:
                                                const Size.fromHeight(46),
                                            foregroundColor: p.alert,
                                            side: BorderSide(
                                              color: p.alert
                                                  .withValues(alpha: 0.4),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 10,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.emergency_rounded,
                                            size: 16,
                                          ),
                                          label: Text(
                                            s.openEmergencyButton,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: FilledButton.icon(
                                        key: Key(
                                          'alert_mark_read_${alert.id}',
                                        ),
                                        onPressed: alert.isRead
                                            ? null
                                            : () => widget.store
                                                .markAlertRead(alert.id),
                                        style: FilledButton.styleFrom(
                                          minimumSize:
                                              const Size.fromHeight(46),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                        ),
                                        icon: Icon(
                                          alert.isRead
                                              ? Icons.done_all_rounded
                                              : Icons.check_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          alert.isRead
                                              ? s.readBadgeLabel
                                              : s.markReadButton,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
          ),
        );
      },
    );
  }

  Widget _buildFilterChip({
    required Key key,
    required String label,
    required _AlertFilter filter,
    required AppPalette p,
  }) {
    final selected = _filter == filter;
    return Material(
      color: selected ? p.primaryTint : p.surfaceSubtle,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: key,
        onTap: () => setState(() => _filter = filter),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? p.primaryEmphasis : p.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
