import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Family profiles screen with signed-in account + Sign Out card, Appearance Light/Dark
/// theme toggle, blood group badges, allergy alert chips, 1-tap Doctor Summary dialog,
/// and backend sync status indicator.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({
    super.key,
    required this.store,
    required this.onEditMember,
    this.onOpenTour,
  });

  final HealthStore store;
  final ValueChanged<FamilyMember> onEditMember;
  final VoidCallback? onOpenTour;

  void _showDoctorSummaryDialog(BuildContext context, FamilyMember member) {
    final s = store.strings;
    final p = AppPalette.of(context);
    final meds =
        store.prescriptionsFor(member.id).where((rx) => rx.active).toList();
    final reports = store.summariesFor(member.id);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: p.border),
          ),
          title: Row(
            children: [
              Icon(
                Icons.medical_information_rounded,
                color: p.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.doctorSummaryDialogTitle(member.name),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      label: s.relationChip(member.relation),
                      bg: p.surfaceSubtle,
                      fg: p.inkPrimary,
                    ),
                    _InfoChip(
                      label: s.bloodChip(member.bloodGroup),
                      bg: p.primaryTint,
                      fg: p.primaryEmphasis,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  s.allergiesHeading,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                if (member.allergies.isEmpty)
                  Text(
                    s.noDrugFoodAllergies,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: member.allergies
                        .map(
                          (a) => _InfoChip(
                            label: a,
                            bg: p.alertTint,
                            fg: p.alert,
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 14),
                Text(
                  s.activeMedsHeading(meds.length),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                if (meds.isEmpty)
                  Text(
                    s.noneListed,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  for (final rx in meds)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${rx.name} ${rx.dosage} (${rx.slots.map(s.slotLabel).join(', ')})',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                const SizedBox(height: 12),
                Text(
                  s.recentSummariesHeading(reports.length),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                if (reports.isEmpty)
                  Text(
                    s.noReportsUploaded,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  for (final report in reports.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${report.date}: ${report.title} (${s.categoryLabel(report.category)})',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('doctor_summary_copy_button'),
                    onPressed: () {
                      final summaryText = [
                        '${member.name} (${member.relation}) · Blood: ${member.bloodGroup}',
                        'Allergies: ${member.allergies.isEmpty ? 'None known' : member.allergies.join(', ')}',
                        'Active Meds (${meds.length}): ${meds.isEmpty ? 'None' : meds.map((rx) => '${rx.name} ${rx.dosage}').join('; ')}',
                        if (reports.isNotEmpty)
                          'Latest Report: ${reports.first.date} - ${reports.first.title}',
                      ].join('\n');
                      Clipboard.setData(
                        ClipboardData(text: summaryText),
                      ).catchError((_) {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.summaryCopiedToast(member.name)),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: Text(
                      s.copySummaryButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const Key('doctor_summary_close_button'),
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                    child: Text(
                      s.closeButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEmergencyContactDialog(
    BuildContext context,
    FamilyMember member,
  ) async {
    final s = store.strings;
    final p = AppPalette.of(context);
    final contactName = member.emergencyContactName.isNotEmpty
        ? member.emergencyContactName
        : '${member.name} ICE';
    final contactPhone = member.emergencyContactPhone.isNotEmpty
        ? member.emergencyContactPhone
        : member.phone;
    if (contactPhone.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: p.border),
          ),
          title: Row(
            children: [
              Icon(Icons.contact_phone_rounded, color: p.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.callConfirmTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: s.closeTooltip,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(contactName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${member.name} · $contactPhone',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: contactPhone),
                        ).catchError((_) {});
                        Navigator.of(dialogCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.copiedNumberToast(contactName, contactPhone),
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: Text(
                        s.copyNumberButton,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final nav = Navigator.of(dialogCtx);
                        final messenger = ScaffoldMessenger.of(context);
                        Clipboard.setData(
                          ClipboardData(text: contactPhone),
                        ).catchError((_) {});
                        await store.logEmergencyCall(
                          contactName: contactName,
                          number: contactPhone,
                          subtitle: 'ICE for ${member.name}',
                        );
                        if (nav.canPop()) {
                          nav.pop();
                        }
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              s.callLoggedToast(contactName, contactPhone),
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
                      icon: const Icon(Icons.call_rounded, size: 17),
                      label: Text(
                        s.callAndLogButton,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final p = AppPalette.of(context);
    final user = store.currentUser;
    final isDark = store.isDarkMode;
    final members = store.selectedMemberId == null
        ? store.members
        : store.members
            .where((m) => m.id == store.selectedMemberId)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Signed-in Account & Sign Out card
        if (user != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: p.primary,
                  child: Text(
                    user.initials,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.isDark ? const Color(0xFF042F2E) : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.signedInAsLabel} · ${user.phone}',
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (onOpenTour != null)
                  IconButton(
                    key: const Key('family_tour_button'),
                    onPressed: onOpenTour,
                    tooltip: s.tourTooltip,
                    icon: Icon(Icons.help_outline_rounded, color: p.primary),
                  ),
                OutlinedButton.icon(
                  key: const Key('family_sign_out_button'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await store.signOut();
                    messenger.showSnackBar(
                      SnackBar(content: Text(s.signedOutToast)),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: p.alert,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    side: BorderSide(
                      color: p.alert.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: Text(
                    s.signOutButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Appearance (Light / Dark Mode) card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: p.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  size: 20,
                  color: p.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appearanceTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.appearanceSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const Key('family_theme_toggle'),
                onPressed: store.toggleThemeMode,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                icon: Icon(
                  isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 17,
                ),
                label: Text(
                  isDark ? s.lightModeLabel : s.darkModeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Backend sync status card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: store.isOnline ? p.successTint : p.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  store.isOnline
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_off_rounded,
                  size: 20,
                  color: store.isOnline ? p.success : p.primaryEmphasis,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.isOnline
                          ? s.connectedApiTitle
                          : s.offlineModeTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      store.apiBaseUrl,
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const Key('sync_now_button'),
                onPressed: store.isSyncing
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await store.syncNow();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              ok ? s.syncSuccessToast : s.syncOfflineToast,
                            ),
                          ),
                        );
                      },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                child: Text(
                  store.isSyncing ? s.syncingButton : s.syncButton,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        for (final member in members) ...[
          _MemberProfileCard(
            strings: s,
            member: member,
            medsCount: store.prescriptionCountFor(member.id),
            summariesCount: store.summaryCountFor(member.id),
            onEdit: () => onEditMember(member),
            onDoctorSummary: () => _showDoctorSummaryDialog(context, member),
            onEmergencyContactTap: () =>
                _showEmergencyContactDialog(context, member),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _MemberProfileCard extends StatelessWidget {
  const _MemberProfileCard({
    required this.strings,
    required this.member,
    required this.medsCount,
    required this.summariesCount,
    required this.onEdit,
    required this.onDoctorSummary,
    required this.onEmergencyContactTap,
  });

  final AppStrings strings;
  final FamilyMember member;
  final int medsCount;
  final int summariesCount;
  final VoidCallback onEdit;
  final VoidCallback onDoctorSummary;
  final VoidCallback onEmergencyContactTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: p.primaryTint,
                child: Text(
                  member.initials,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.primaryEmphasis,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.name,
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.primaryTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            member.bloodGroup,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.primaryEmphasis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      member.relation,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: strings.editMemberTooltip(member.name),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Allergies alert chip
          if (member.allergies.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.alertTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: p.alert.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 17,
                    color: p.alert,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      strings.allergiesBanner(member.allergies.join(', ')),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.alert,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Text(
                strings.noKnownAllergies,
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          if (member.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              member.notes,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (member.emergencyContactName.isNotEmpty ||
              member.emergencyContactPhone.isNotEmpty) ...[
            const SizedBox(height: 10),
            Material(
              color: p.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                key: Key('member_ice_contact_${member.id}'),
                onTap: onEmergencyContactTap,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.contact_phone_outlined,
                        size: 16,
                        color: p.primary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          strings.emergencyContactLine(
                            member.emergencyContactName.isNotEmpty
                                ? member.emergencyContactName
                                : 'ICE',
                            member.emergencyContactPhone.isNotEmpty
                                ? member.emergencyContactPhone
                                : member.phone,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: p.inkPrimary,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.call_rounded, size: 15, color: p.primary),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricBadge(
                icon: Icons.medication_outlined,
                label: strings.medsCountBadge(medsCount),
              ),
              _MetricBadge(
                icon: Icons.description_outlined,
                label: strings.summariesCountBadge(summariesCount),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('edit_member_${member.id}'),
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: Text(
                    strings.editButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: Key('doctor_summary_${member.id}'),
                  onPressed: onDoctorSummary,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.assignment_ind_outlined, size: 17),
                  label: Text(
                    strings.doctorSummaryButton,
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
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: p.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
