import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Flagship Home Care Dashboard:
/// Luminous Clinical Teal Hero Care Card (circular adherence ring + quick actions),
/// 2×2 KPI dashboard summary cards, Overdue Medication Caregiver Alert card,
/// horizontal Health Vitals strip, Today's Next Doses, and Recent Reports.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onAddMed,
    required this.onUploadReport,
    required this.onLogVital,
    required this.onNavigateToTab,
    required this.onOpenEmergencyHub,
    required this.onOpenCaregiverDraft,
  });

  final HealthStore store;
  final VoidCallback onAddMed;
  final VoidCallback onUploadReport;
  final ValueChanged<VitalType> onLogVital;
  final ValueChanged<int> onNavigateToTab;
  final VoidCallback onOpenEmergencyHub;
  final ValueChanged<OverdueDoseItem> onOpenCaregiverDraft;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final p = AppPalette.of(context);
    final selectedMember = store.selectedMemberId != null
        ? store.memberById(store.selectedMemberId!)
        : null;
    final focusMember = selectedMember ??
        (store.members.isNotEmpty ? store.members.first : null);

    final taken = store.todayTakenDoses;
    final total = store.todayTotalDoses;
    final ratio = store.todayAdherenceRatio;
    final percent = (ratio * 100).round();

    final allDoses = store.todayDoses();
    final pendingDoses = allDoses.where((d) => !d.taken).toList();
    final upcomingDoses = pendingDoses.isNotEmpty
        ? pendingDoses.take(3).toList()
        : allDoses.take(2).toList();

    final overdueDoses = store.getOverdueDoses(
      respectSelectedMember: store.selectedMemberId != null,
    );
    final activeDispatch = store.activeDispatch;
    final recentReports = store.filteredSummaries.take(2).toList();

    return ListView(
      key: const Key('home_dashboard_list'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        // Luminous Clinical Teal Hero Care Card
        Container(
          key: const Key('home_hero_care_card'),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                p.heroGradientStart,
                p.heroGradientEnd,
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: p.isDark
                  ? p.primary.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.14),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: p.heroGradientStart.withValues(alpha: p.isDark ? 0.25 : 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  s.heroGreeting,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          selectedMember != null
                              ? s.careOverviewFor(selectedMember.name)
                              : s.familyCareOverview,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          key: const Key('home_adherence_subtitle'),
                          total == 0
                              ? s.noActiveDosesToday
                              : s.dosesTakenCount(taken, total),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.88),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Circular Adherence Ring
                  Semantics(
                    label: '${s.dailyAdherenceLabel}: $percent%',
                    child: SizedBox(
                      key: const Key('home_adherence_ring'),
                      width: 78,
                      height: 78,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 74,
                            height: 74,
                            child: CircularProgressIndicator(
                              value: total == 0 ? 0 : ratio,
                              strokeWidth: 7,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.2),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                (total > 0 && taken == total)
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF5EEAD4),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$percent%',
                                key: const Key('home_adherence_percent'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  fontFeatures: <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                '$taken/$total',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.82),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Quick action pills (+ Med, Upload, Log Vital)
              Row(
                children: [
                  Expanded(
                    child: _HeroActionPill(
                      key: const Key('home_quick_add_med'),
                      icon: Icons.medication_outlined,
                      label: s.quickAddMed,
                      onTap: onAddMed,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroActionPill(
                      key: const Key('home_quick_upload'),
                      icon: Icons.upload_file_rounded,
                      label: s.quickUpload,
                      onTap: onUploadReport,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HeroActionPill(
                      key: const Key('home_quick_log_vital'),
                      icon: Icons.monitor_heart_outlined,
                      label: s.quickLogVital,
                      onTap: () => onLogVital(VitalType.bloodPressure),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2x2 Clinical KPI Dashboard Summary Cards
        Column(
          key: const Key('home_kpi_grid'),
          children: [
            Row(
              children: [
                Expanded(
                  child: _KpiDashboardCard(
                    key: const Key('kpi_card_adherence'),
                    icon: Icons.verified_rounded,
                    accent: (total > 0 && taken == total) ? p.success : p.primary,
                    tint: (total > 0 && taken == total)
                        ? p.successTint
                        : p.primaryTint,
                    title: s.kpiAdherenceTitle,
                    value: '$percent% · $taken/$total',
                    subtitle: s.dailyAdherenceLabel,
                    onTap: () => onNavigateToTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiDashboardCard(
                    key: const Key('kpi_card_overdue'),
                    icon: Icons.notifications_active_outlined,
                    accent: overdueDoses.isNotEmpty ? p.draftAmber : p.success,
                    tint: overdueDoses.isNotEmpty
                        ? p.draftAmberTint
                        : p.successTint,
                    title: s.kpiOverdueTitle,
                    value: '${overdueDoses.length}',
                    subtitle: s.kpiOverdueCount(overdueDoses.length),
                    onTap: () {
                      if (overdueDoses.isNotEmpty) {
                        onOpenCaregiverDraft(overdueDoses.first);
                      } else {
                        onNavigateToTab(1);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _KpiDashboardCard(
                    key: const Key('kpi_card_blood_sos'),
                    icon: Icons.bloodtype_rounded,
                    accent: p.alert,
                    tint: p.alertTint,
                    title: s.kpiBloodSosTitle,
                    value: '${focusMember?.bloodGroup ?? 'O+'} · 102',
                    subtitle: s.kpiBloodHubSubtitle,
                    onTap: onOpenEmergencyHub,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiDashboardCard(
                    key: const Key('kpi_card_ambulance_gps'),
                    icon: Icons.my_location_rounded,
                    accent: activeDispatch?.isArrived == true
                        ? p.success
                        : activeDispatch?.isDispatched == true
                            ? p.alert
                            : store.isLocationSynced
                                ? p.success
                                : p.primary,
                    tint: activeDispatch?.isArrived == true
                        ? p.successTint
                        : activeDispatch?.isDispatched == true
                            ? p.alertTint
                            : store.isLocationSynced
                                ? p.successTint
                                : p.primaryTint,
                    title: s.kpiAmbulanceTitle,
                    value: activeDispatch?.isArrived == true
                        ? s.kpiAmbulanceArrived
                        : activeDispatch?.isEnRoute == true
                            ? s.kpiAmbulanceEnRoute(activeDispatch!.etaMinutes)
                            : activeDispatch?.isDispatched == true
                                ? s.kpiAmbulanceEta(activeDispatch!.etaMinutes)
                                : store.isLocationSynced
                                    ? s.kpiAmbulanceSynced
                                    : s.kpiAmbulanceReady,
                    subtitle:
                        '${store.syncedLat.toStringAsFixed(2)}°N, ${store.syncedLng.toStringAsFixed(2)}°E',
                    onTap: onOpenEmergencyHub,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 7-Day Adherence Bar Chart (Mon–Sun weekly consistency)
        _WeeklyAdherenceCard(
          key: const Key('home_weekly_adherence_chart'),
          strings: s,
          points: store.weeklyAdherenceSeries(),
          averagePercent: store.weeklyAdherenceAveragePercent,
          onTap: () => onNavigateToTab(1),
        ),
        const SizedBox(height: 14),

        // Overdue Medication Caregiver Alert Card
        if (overdueDoses.isNotEmpty) ...[
          _OverdueCaregiverCard(
            key: const Key('home_overdue_alert_card'),
            strings: s,
            item: overdueDoses.first,
            extraCount: overdueDoses.length - 1,
            onAutoDraft: () => onOpenCaregiverDraft(overdueDoses.first),
            onMarkTaken: () async {
              final target = overdueDoses.first;
              await store.toggleDose(target.prescription.id, target.slot);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(s.doseMarkedTakenToast(target.prescription.name)),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],

        // Health Vitals section
        Row(
          children: [
            Expanded(
              child: Text(
                s.healthVitalsHeading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              key: const Key('home_log_vital_button'),
              onPressed: () => onLogVital(VitalType.bloodPressure),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(s.logVitalButton),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          key: const Key('home_vitals_section'),
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: VitalType.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final type = VitalType.values[index];
              final latest = store.latestVitalFor(type);
              final member = latest != null
                  ? store.memberById(latest.memberId)
                  : null;
              return _VitalCard(
                key: Key('vital_card_${type.wireValue}'),
                strings: s,
                type: type,
                vital: latest,
                memberName:
                    store.selectedMemberId == null ? member?.name : null,
                onTap: () => onLogVital(type),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // Today's Next Doses section
        Row(
          children: [
            Expanded(
              child: Text(
                s.todaysNextDosesHeading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              key: const Key('home_view_all_meds'),
              onPressed: () => onNavigateToTab(1),
              child: Text(s.viewAllButton),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (allDoses.isEmpty)
          _QuietEmptyCard(
            icon: Icons.medication_outlined,
            title: s.noDosesScheduledTitle,
            subtitle: s.noDosesScheduledSubtitle,
          )
        else if (pendingDoses.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.successTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: p.success, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.allDosesCompleteTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: p.success,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.allDosesCompleteSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          for (final dose in upcomingDoses) ...[
            _HomeDoseRow(
              strings: s,
              dose: dose,
              showMemberBadge: store.selectedMemberId == null,
              onToggle: () => store.toggleDose(dose.prescription.id, dose.slot),
              onOpenMeds: () => onNavigateToTab(1),
            ),
            const SizedBox(height: 8),
          ],

        const SizedBox(height: 12),

        // Recent Reports section
        Row(
          children: [
            Expanded(
              child: Text(
                s.recentReportsHeading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              key: const Key('home_view_all_reports'),
              onPressed: () => onNavigateToTab(3),
              child: Text(s.viewAllButton),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (recentReports.isEmpty)
          _QuietEmptyCard(
            icon: Icons.folder_open_rounded,
            title: s.noMatchingSummariesTitle,
            subtitle: s.noRecentReportsSubtitle,
          )
        else
          for (final report in recentReports) ...[
            _HomeReportRow(
              strings: s,
              summary: report,
              member: store.memberById(report.memberId),
              onTap: () => onNavigateToTab(3),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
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

class _VitalCard extends StatelessWidget {
  const _VitalCard({
    super.key,
    required this.strings,
    required this.type,
    required this.vital,
    required this.memberName,
    required this.onTap,
  });

  final AppStrings strings;
  final VitalType type;
  final HealthVital? vital;
  final String? memberName;
  final VoidCallback onTap;

  IconData _iconFor(VitalType t) {
    switch (t) {
      case VitalType.bloodPressure:
        return Icons.favorite_outline_rounded;
      case VitalType.bloodSugar:
        return Icons.water_drop_outlined;
      case VitalType.heartRate:
        return Icons.monitor_heart_outlined;
      case VitalType.spo2:
        return Icons.air_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final status = vital?.status ?? VitalStatus.normal;
    final Color statusColor;
    final Color statusBg;
    switch (status) {
      case VitalStatus.normal:
        statusColor = p.success;
        statusBg = p.successTint;
        break;
      case VitalStatus.elevated:
        statusColor = p.draftAmber;
        statusBg = p.draftAmberTint;
        break;
      case VitalStatus.attention:
        statusColor = p.alert;
        statusBg = p.alertTint;
        break;
    }

    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          width: 152,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      _iconFor(type),
                      size: 16,
                      color: p.primary,
                    ),
                  ),
                  const Spacer(),
                  if (vital != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        strings.vitalStatusLabel(status),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                strings.vitalShortLabel(type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      vital != null ? vital!.value : '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: p.inkPrimary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    type.defaultUnit,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: p.inkMuted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                vital != null
                    ? [
                        ?memberName,
                        strings.formatRelativeTime(vital!.recordedAt),
                      ].join(' · ')
                    : strings.noReadingYet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: p.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeDoseRow extends StatelessWidget {
  const _HomeDoseRow({
    required this.strings,
    required this.dose,
    required this.showMemberBadge,
    required this.onToggle,
    required this.onOpenMeds,
  });

  final AppStrings strings;
  final DoseItemView dose;
  final bool showMemberBadge;
  final VoidCallback onToggle;
  final VoidCallback onOpenMeds;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final rx = dose.prescription;
    final taken = dose.taken;

    return Container(
      decoration: BoxDecoration(
        color: taken ? p.successTint.withValues(alpha: 0.45) : p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: taken ? p.success.withValues(alpha: 0.35) : p.border,
        ),
      ),
      child: Row(
        children: [
          Semantics(
            checked: taken,
            button: true,
            label: strings.doseCheckboxSemantics(rx.name, dose.slot, taken),
            child: InkWell(
              key: Key('home_dose_check_${rx.id}_${dose.slot}'),
              onTap: onToggle,
              borderRadius: BorderRadius.circular(28),
              child: SizedBox(
                width: 56,
                height: 60,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 28,
                    height: 28,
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
                            size: 16,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onOpenMeds,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rx.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: taken ? p.inkMuted : p.inkPrimary,
                              decoration:
                                  taken ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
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
                            strings.slotLabel(dose.slot),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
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
                        if (showMemberBadge && dose.member != null)
                          dose.member!.name,
                        if (rx.instructions.isNotEmpty) rx.instructions,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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

class _HomeReportRow extends StatelessWidget {
  const _HomeReportRow({
    required this.strings,
    required this.summary,
    required this.member,
    required this.onTap,
  });

  final AppStrings strings;
  final MedicalSummary summary;
  final FamilyMember? member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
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
                  Icons.description_outlined,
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
                      summary.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        strings.categoryLabel(summary.category),
                        if (member != null) member!.name,
                        summary.date,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: p.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiDashboardCard extends StatelessWidget {
  const _KpiDashboardCard({
    super.key,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final Color tint;
  final String title;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 15, color: accent),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: p.inkMuted,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: p.inkPrimary,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverdueCaregiverCard extends StatelessWidget {
  const _OverdueCaregiverCard({
    super.key,
    required this.strings,
    required this.item,
    required this.extraCount,
    required this.onAutoDraft,
    required this.onMarkTaken,
  });

  final AppStrings strings;
  final OverdueDoseItem item;
  final int extraCount;
  final VoidCallback onAutoDraft;
  final VoidCallback onMarkTaken;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.draftAmberTint.withValues(alpha: p.isDark ? 0.35 : 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.draftAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: p.draftAmber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.alarm_on_rounded,
                  size: 18,
                  color: p.draftAmber,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.overdueWatchHeading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: p.draftAmber,
                      ),
                    ),
                    Text(
                      '${item.member.name} · ${item.prescription.name} ${item.prescription.dosage}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              if (extraCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: p.draftAmber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    strings.overdueMoreBadge(extraCount),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.draftAmber,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            strings.overdueDueSubtitle(item.slot, item.dueLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          // Strictly equal-width action button row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('overdue_auto_draft_button'),
                  onPressed: onAutoDraft,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    foregroundColor: p.draftAmber,
                    backgroundColor: p.surface,
                    side: BorderSide(
                      color: p.draftAmber.withValues(alpha: 0.5),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                  label: Text(
                    strings.autoDraftButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('overdue_mark_taken_button'),
                  onPressed: onMarkTaken,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    backgroundColor: p.success,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: Text(
                    strings.markTakenButton,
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

class _WeeklyAdherenceCard extends StatelessWidget {
  const _WeeklyAdherenceCard({
    super.key,
    required this.strings,
    required this.points,
    required this.averagePercent,
    required this.onTap,
  });

  final AppStrings strings;
  final List<WeeklyAdherencePoint> points;
  final int averagePercent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.bar_chart_rounded,
                      size: 17,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      strings.weeklyAdherenceHeading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Container(
                    key: const Key('weekly_adherence_avg_pill'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: averagePercent >= 80
                          ? p.successTint
                          : p.primaryTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      strings.weeklyAdherenceAvg(averagePercent),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: averagePercent >= 80
                            ? p.success
                            : p.primaryEmphasis,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final point in points)
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            key: Key('adherence_bar_day_${point.weekday}'),
                            width: 18,
                            height: 54,
                            alignment: Alignment.bottomCenter,
                            decoration: BoxDecoration(
                              color: p.surfaceVariant,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 18,
                              height: (point.ratio.clamp(0.0, 1.0) * 54)
                                  .clamp(point.ratio > 0 ? 8.0 : 0.0, 54.0),
                              decoration: BoxDecoration(
                                color: point.isToday
                                    ? (point.ratio >= 0.99
                                        ? p.success
                                        : p.primary)
                                    : (point.ratio >= 0.99
                                        ? p.success
                                        : point.ratio >= 0.6
                                            ? p.secondary
                                            : p.warning),
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            strings.weekdayShort(point.weekday),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: point.isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: point.isToday ? p.primary : p.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: point.isToday
                                  ? p.primary
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuietEmptyCard extends StatelessWidget {
  const _QuietEmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: p.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
