import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

enum _MedsViewMode { today, all }

/// Medications & daily adherence screen with 1-tap 48dp circular dose checkboxes.
class MedsScreen extends StatefulWidget {
  const MedsScreen({
    super.key,
    required this.store,
    required this.onEditPrescription,
  });

  final HealthStore store;
  final ValueChanged<Prescription> onEditPrescription;

  @override
  State<MedsScreen> createState() => _MedsScreenState();
}

class _MedsScreenState extends State<MedsScreen> {
  _MedsViewMode _mode = _MedsViewMode.today;

  IconData _slotIcon(String slot) {
    switch (slot) {
      case 'Morning':
        return Icons.wb_sunny_outlined;
      case 'Afternoon':
        return Icons.light_mode_outlined;
      case 'Evening':
        return Icons.wb_twilight_rounded;
      case 'Night':
      default:
        return Icons.bedtime_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.strings;
    final p = AppPalette.of(context);
    final taken = store.todayTakenDoses;
    final total = store.todayTotalDoses;
    final ratio = store.todayAdherenceRatio;
    final percent = (ratio * 100).round();
    final grouped = store.groupedTodayDoses();
    final allRx = store.filteredPrescriptions;

    return ListView(
      key: const Key('meds_list_view'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Daily adherence progress card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.todaysAdherence,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          key: const Key('adherence_counter_text'),
                          total == 0
                              ? s.noActiveDosesToday
                              : s.dosesTakenCount(taken, total),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (total > 0 && taken == total)
                          ? p.successTint
                          : p.primaryTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$percent%',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: (total > 0 && taken == total)
                            ? p.success
                            : p.primaryEmphasis,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : ratio,
                  minHeight: 8,
                  backgroundColor: p.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    (total > 0 && taken == total) ? p.success : p.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Today vs All segmented control (48dp height)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SegmentButton(
                  key: const Key('meds_segment_today'),
                  label: s.todaySegment(total),
                  selected: _mode == _MedsViewMode.today,
                  onTap: () => setState(() => _mode = _MedsViewMode.today),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _SegmentButton(
                  key: const Key('meds_segment_all'),
                  label: s.allMedsSegment(allRx.length),
                  selected: _mode == _MedsViewMode.all,
                  onTap: () => setState(() => _mode = _MedsViewMode.all),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (_mode == _MedsViewMode.today) ...[
          if (grouped.isEmpty)
            _EmptyMedsCard(
              title: s.noDosesScheduledTitle,
              subtitle: s.noDosesScheduledSubtitle,
            )
          else
            for (final entry in grouped.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8, left: 2),
                child: Row(
                  children: [
                    Icon(
                      _slotIcon(entry.key),
                      size: 18,
                      color: p.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      s.slotLabel(entry.key),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: p.inkPrimary,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${entry.value.where((d) => d.taken).length}/${entry.value.length}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              for (final dose in entry.value) ...[
                _DoseCard(
                  strings: s,
                  dose: dose,
                  showMemberBadge: store.selectedMemberId == null,
                  onToggle: () =>
                      store.toggleDose(dose.prescription.id, dose.slot),
                  onEdit: () => widget.onEditPrescription(dose.prescription),
                  onRefill: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final updated = await store.refillPrescription(
                      dose.prescription.id,
                      addDays: 30,
                    );
                    if (updated != null) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            s.refilledPrescriptionToast(
                              updated.name,
                              updated.supplyDays,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 4),
            ],
        ] else ...[
          if (allRx.isEmpty)
            _EmptyMedsCard(
              title: s.noPrescriptionsTitle,
              subtitle: s.noPrescriptionsSubtitle,
            )
          else
            for (final rx in allRx) ...[
              _PrescriptionCard(
                strings: s,
                prescription: rx,
                member: store.memberById(rx.memberId),
                onRefill: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final updated = await store.refillPrescription(
                    rx.id,
                    addDays: 30,
                  );
                  if (updated != null) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          s.refilledPrescriptionToast(
                            updated.name,
                            updated.supplyDays,
                          ),
                        ),
                      ),
                    );
                  }
                },
                onEdit: () => widget.onEditPrescription(rx),
                onDelete: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await store.deletePrescription(rx.id);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(s.deletedPrescriptionToast(rx.name)),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.primaryTint : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.primaryEmphasis : p.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.strings,
    required this.dose,
    required this.showMemberBadge,
    required this.onToggle,
    required this.onEdit,
    required this.onRefill,
  });

  final AppStrings strings;
  final DoseItemView dose;
  final bool showMemberBadge;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRefill;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final rx = dose.prescription;
    final taken = dose.taken;

    return Container(
      decoration: BoxDecoration(
        color: taken
            ? p.successTint.withValues(alpha: p.isDark ? 0.55 : 0.35)
            : p.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(
          color: taken ? p.success.withValues(alpha: 0.35) : p.border,
        ),
      ),
      child: Row(
        children: [
          // 1-tap 48dp+ circular dose checkbox
          Semantics(
            checked: taken,
            button: true,
            label: strings.doseCheckboxSemantics(rx.name, dose.slot, taken),
            child: InkWell(
              key: Key('dose_check_${rx.id}_${dose.slot}'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                width: 58,
                height: 64,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: taken ? p.success : p.surface,
                      border: Border.all(
                        color: taken ? p.success : p.primary,
                        width: 2,
                      ),
                    ),
                    child: taken
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(AppTheme.cardRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rx.name,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: taken ? p.inkMuted : p.inkPrimary,
                              decoration:
                                  taken ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        if (showMemberBadge && dose.member != null)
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
                              dose.member!.name,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: p.primaryEmphasis,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (rx.dosage.isNotEmpty) rx.dosage,
                        if (rx.instructions.isNotEmpty) rx.instructions,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (rx.isLowSupply) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            key: Key('dose_low_supply_${rx.id}_${dose.slot}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: p.warningTint,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: p.warning.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 13,
                                  color: p.warning,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  strings.lowSupplyBadge(rx.supplyDays),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.warning,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            key: Key('dose_refill_${rx.id}_${dose.slot}'),
                            onPressed: onRefill,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              foregroundColor: p.primaryEmphasis,
                              backgroundColor: p.primaryTint,
                              side: BorderSide(
                                color: p.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 14),
                            label: Text(
                              strings.refillButton,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (taken) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: p.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            strings.doseTakenBadge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrescriptionCard extends StatelessWidget {
  const _PrescriptionCard({
    required this.strings,
    required this.prescription,
    required this.member,
    required this.onRefill,
    required this.onEdit,
    required this.onDelete,
  });

  final AppStrings strings;
  final Prescription prescription;
  final FamilyMember? member;
  final VoidCallback onRefill;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final isLow = prescription.isLowSupply;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(
          color: isLow ? p.warning.withValues(alpha: 0.5) : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: p.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.medication_rounded,
                  color: p.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prescription.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      [
                        prescription.dosage,
                        if (member != null) member!.name,
                        if (prescription.prescribedBy.isNotEmpty)
                          prescription.prescribedBy,
                      ].where((e) => e.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // Pill Supply Status Badge
              Container(
                key: Key('rx_supply_badge_${prescription.id}'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isLow ? p.warningTint : p.successTint,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (isLow ? p.warning : p.success)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLow
                          ? Icons.warning_amber_rounded
                          : Icons.inventory_2_outlined,
                      size: 13,
                      color: isLow ? p.warning : p.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isLow
                          ? strings.lowSupplyBadge(prescription.supplyDays)
                          : strings.supplyDaysBadge(prescription.supplyDays),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isLow ? p.warning : p.success,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              for (final slot in prescription.slots)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    strings.slotLabel(slot),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.inkMuted,
                    ),
                  ),
                ),
              if (prescription.attachmentName != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.primaryTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.attach_file_rounded,
                        size: 13,
                        color: p.primaryEmphasis,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          prescription.attachmentName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.primaryEmphasis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (prescription.instructions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              prescription.instructions,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (isLow) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: Key('rx_refill_${prescription.id}'),
                onPressed: onRefill,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: p.warning,
                  foregroundColor: p.isDark ? const Color(0xFF1F1400) : Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  strings.refillAdd30Button,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('rx_edit_${prescription.id}'),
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
                child: OutlinedButton.icon(
                  key: Key('rx_delete_${prescription.id}'),
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    foregroundColor: p.alert,
                    side: BorderSide(
                      color: p.alert.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: Text(
                    strings.deleteButton,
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

class _EmptyMedsCard extends StatelessWidget {
  const _EmptyMedsCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.medication_outlined,
            size: 36,
            color: p.primary,
          ),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
