import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Decluttered single-tier clinical top bar displaying:
/// Health App brand + contextual Drafts pill + Notifications Bell + Theme + EN/ने.
/// Every interactive control enforces 48dp+ touch targets with zero overflow at 390×844.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    required this.strings,
    required this.language,
    required this.isDarkMode,
    required this.draftsCount,
    required this.unreadAlertsCount,
    required this.onOpenDrafts,
    required this.onOpenAlerts,
    required this.onToggleLanguage,
    required this.onToggleTheme,
    required this.isOnline,
  });

  final AppStrings strings;
  final AppLanguage language;
  final bool isDarkMode;
  final int draftsCount;
  final int unreadAlertsCount;
  final VoidCallback onOpenDrafts;
  final VoidCallback onOpenAlerts;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleTheme;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final isNepali = language == AppLanguage.ne;
    final p = AppPalette.of(context);

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          bottom: BorderSide(color: p.border, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(
            children: [
              // Brand icon with live sync status indicator
              Tooltip(
                message:
                    isOnline ? strings.syncedTooltip : strings.offlineTooltip,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.health_and_safety_rounded,
                        color:
                            p.isDark ? const Color(0xFF042F2E) : Colors.white,
                        size: 18,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isOnline
                              ? p.success
                              : p.inkMuted.withValues(alpha: 0.55),
                          border: Border.all(
                            color: p.surface,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Brand title
              Expanded(
                child: Text(
                  strings.appTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
              ),

              // Contextual Drafts pill (when drafts exist, 48dp+ touch target)
              if (draftsCount > 0)
                Semantics(
                  button: true,
                  label: strings.openDraftsSemantics(draftsCount),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                      minWidth: AppTheme.minTouchTarget,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('drafts_pill_button'),
                        onTap: onOpenDrafts,
                        borderRadius: BorderRadius.circular(24),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.draftAmberTint,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: p.draftAmber.withValues(alpha: 0.38),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_note_rounded,
                                  size: 13.5,
                                  color: p.draftAmber,
                                ),
                                const SizedBox(width: 2.5),
                                Text(
                                  strings.draftsPill(draftsCount),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.draftAmber,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Notifications Bell with unread badge (48dp+ touch target)
              Tooltip(
                message: strings.alertsTooltip,
                child: Semantics(
                  button: true,
                  label: strings.alertsSemantics(unreadAlertsCount),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                      minWidth: AppTheme.minTouchTarget,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('top_bar_alerts_button'),
                        onTap: onOpenAlerts,
                        borderRadius: BorderRadius.circular(24),
                        child: Center(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: unreadAlertsCount > 0
                                      ? p.alertTint
                                      : p.surfaceVariant,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: unreadAlertsCount > 0
                                        ? p.alert.withValues(alpha: 0.35)
                                        : p.border,
                                  ),
                                ),
                                child: Icon(
                                  unreadAlertsCount > 0
                                      ? Icons.notifications_active_rounded
                                      : Icons.notifications_none_rounded,
                                  size: 17,
                                  color: unreadAlertsCount > 0
                                      ? p.alert
                                      : p.inkPrimary,
                                ),
                              ),
                              if (unreadAlertsCount > 0)
                                Positioned(
                                  right: -3,
                                  top: -3,
                                  child: Container(
                                    key: const Key('alerts_unread_badge'),
                                    constraints: const BoxConstraints(
                                      minWidth: 17,
                                      minHeight: 17,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3.5,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: p.alert,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: p.surface,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      unreadAlertsCount > 9
                                          ? '9+'
                                          : '$unreadAlertsCount',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Light / Dark Mode Toggle (48dp+ touch target)
              Tooltip(
                message: strings.themeToggleTooltip(isDarkMode),
                child: Semantics(
                  button: true,
                  label: strings.themeToggleTooltip(isDarkMode),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                      minWidth: AppTheme.minTouchTarget,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('top_bar_theme_toggle'),
                        onTap: onToggleTheme,
                        borderRadius: BorderRadius.circular(24),
                        child: Center(
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: p.surfaceVariant,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.border),
                            ),
                            child: Icon(
                              isDarkMode
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_outlined,
                              size: 16,
                              color: p.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Compact EN / ने toggle (48dp+ touch target)
              Tooltip(
                message: strings.langToggleTooltip,
                child: Semantics(
                  button: true,
                  label: strings.langToggleTooltip,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                      minWidth: AppTheme.minTouchTarget,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('top_bar_lang_toggle'),
                        onTap: onToggleLanguage,
                        borderRadius: BorderRadius.circular(24),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceVariant,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'EN',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: isNepali
                                        ? FontWeight.w500
                                        : FontWeight.w700,
                                    color: isNepali ? p.inkMuted : p.primary,
                                  ),
                                ),
                                Text(
                                  '/',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: p.inkMuted,
                                  ),
                                ),
                                Text(
                                  'ने',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: isNepali
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isNepali ? p.primary : p.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
