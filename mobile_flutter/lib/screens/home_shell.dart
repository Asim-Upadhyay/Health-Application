import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../widgets/alerts_sheet.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/app_tour_dialog.dart';
import '../widgets/caregiver_draft_sheet.dart';
import '../widgets/drafts_sheet.dart';
import '../widgets/member_form_sheet.dart';
import '../widgets/member_switcher.dart';
import '../widgets/prescription_form_sheet.dart';
import '../widgets/summary_form_sheet.dart';
import '../widgets/vital_form_sheet.dart';
import 'emergency_screen.dart';
import 'family_screen.dart';
import 'home_screen.dart';
import 'meds_screen.dart';
import 'summaries_screen.dart';

/// Ergonomic thumb-zone 5-tab clinical application shell:
/// Single-tier top bar (Health App + Drafts, Bell, Theme, EN/ने) + Member switcher
/// + 5-tab NavigationBar (Home, Meds, SOS, Reports, Family) + Contextual lower-right FAB.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
  });

  final HealthStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _tourDialogOpen = false;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_checkAutoTour);
    _checkAutoTour();
  }

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_checkAutoTour);
      widget.store.addListener(_checkAutoTour);
      _checkAutoTour();
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_checkAutoTour);
    super.dispose();
  }

  void _checkAutoTour() {
    if (!widget.store.shouldAutoShowTour || _tourDialogOpen) return;
    widget.store.consumeAutoTourTrigger();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _tourDialogOpen) return;
      _openTourDialog();
    });
  }

  Future<void> _openTourDialog() async {
    if (_tourDialogOpen) return;
    _tourDialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AppTourDialog(store: widget.store),
    );
    _tourDialogOpen = false;
    if (!widget.store.hasSeenTour) {
      await widget.store.markTourSeen();
    }
  }

  void _openVitalSheet({VitalType initialType = VitalType.bloodPressure}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => VitalFormSheet(
        store: widget.store,
        initialType: initialType,
      ),
    );
  }

  void _openPrescriptionSheet({Prescription? existing, HealthDraft? draft}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PrescriptionFormSheet(
        store: widget.store,
        existing: existing,
        draft: draft,
      ),
    );
  }

  void _openSummarySheet({HealthDraft? draft}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SummaryFormSheet(
        store: widget.store,
        draft: draft,
      ),
    );
  }

  void _openMemberSheet({FamilyMember? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MemberFormSheet(
        store: widget.store,
        existing: existing,
      ),
    );
  }

  void _navigateToSosTab() {
    setState(() => _tabIndex = 2);
  }

  void _openCaregiverDraftSheet({
    FamilyMember? member,
    String? medName,
    String? dosage,
    String? slot,
    String initialTone = 'gentle',
    String? initialBloodGroup,
    HealthDraft? existingDraft,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CaregiverDraftSheet(
        store: widget.store,
        member: member,
        medName: medName,
        dosage: dosage,
        slot: slot,
        initialTone: initialTone,
        initialBloodGroup: initialBloodGroup,
        existingDraft: existingDraft,
      ),
    );
  }

  void _openAlertsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AlertsSheet(
        store: widget.store,
        onOpenEmergencyHub: _navigateToSosTab,
        onOpenCaregiverDraft: (member, alert) {
          final overdue = widget.store.getOverdueDoses();
          final matched = member != null
              ? overdue.where((o) => o.member.id == member.id).toList()
              : overdue;
          if (matched.isNotEmpty) {
            final item = matched.first;
            _openCaregiverDraftSheet(
              member: item.member,
              medName: item.prescription.name,
              dosage: item.prescription.dosage,
              slot: item.slot,
            );
          } else {
            _openCaregiverDraftSheet(member: member);
          }
        },
      ),
    );
  }

  void _openDraftsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraftsSheet(
        store: widget.store,
        onResumeDraft: (draft) {
          if (draft.kind == DraftKind.prescription) {
            setState(() => _tabIndex = 1);
            _openPrescriptionSheet(draft: draft);
          } else if (draft.kind == DraftKind.message ||
              draft.kind == DraftKind.sos) {
            _openCaregiverDraftSheet(existingDraft: draft);
          } else {
            setState(() => _tabIndex = 3);
            _openSummarySheet(draft: draft);
          }
        },
      ),
    );
  }

  void _handleFabPressed() {
    switch (_tabIndex) {
      case 0:
        _openVitalSheet();
        break;
      case 1:
        _openPrescriptionSheet();
        break;
      case 2:
        _openCaregiverDraftSheet(initialTone: 'sos');
        break;
      case 3:
        _openSummarySheet();
        break;
      case 4:
        _openMemberSheet();
        break;
    }
  }

  String _fabLabel(AppStrings s) {
    switch (_tabIndex) {
      case 0:
        return s.fabVital;
      case 1:
        return s.fabMed;
      case 2:
        return s.fabSosDraft;
      case 3:
        return s.fabUpload;
      case 4:
      default:
        return s.fabMember;
    }
  }

  IconData get _fabIcon {
    switch (_tabIndex) {
      case 0:
        return Icons.monitor_heart_outlined;
      case 1:
        return Icons.add_rounded;
      case 2:
        return Icons.campaign_rounded;
      case 3:
        return Icons.upload_file_rounded;
      case 4:
      default:
        return Icons.person_add_alt_1_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final s = store.strings;
        final p = AppPalette.of(context);
        final isSosTab = _tabIndex == 2;

        return Scaffold(
          body: Column(
            children: [
              AppTopBar(
                strings: s,
                language: store.language,
                isDarkMode: store.isDarkMode,
                draftsCount: store.draftsCount,
                unreadAlertsCount: store.unreadAlertCount,
                onOpenDrafts: _openDraftsSheet,
                onOpenAlerts: _openAlertsSheet,
                onToggleLanguage: store.toggleLanguage,
                onToggleTheme: store.toggleThemeMode,
                isOnline: store.isOnline,
              ),
              MemberSwitcher(
                strings: s,
                members: store.members,
                selectedMemberId: store.selectedMemberId,
                onSelect: store.selectMember,
                onAddMember: () => _openMemberSheet(),
              ),
              Expanded(
                child: store.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : IndexedStack(
                        index: _tabIndex,
                        children: [
                          HomeScreen(
                            store: store,
                            onAddMed: () => _openPrescriptionSheet(),
                            onUploadReport: () => _openSummarySheet(),
                            onLogVital: (type) =>
                                _openVitalSheet(initialType: type),
                            onNavigateToTab: (idx) =>
                                setState(() => _tabIndex = idx),
                            onOpenEmergencyHub: _navigateToSosTab,
                            onOpenCaregiverDraft: (item) =>
                                _openCaregiverDraftSheet(
                              member: item.member,
                              medName: item.prescription.name,
                              dosage: item.prescription.dosage,
                              slot: item.slot,
                            ),
                          ),
                          MedsScreen(
                            store: store,
                            onEditPrescription: (rx) =>
                                _openPrescriptionSheet(existing: rx),
                          ),
                          EmergencyScreen(
                            store: store,
                            onRequestBloodDraft: (member, bloodGroup) {
                              _openCaregiverDraftSheet(
                                member: member,
                                initialTone: 'sos',
                                initialBloodGroup: bloodGroup,
                              );
                            },
                            onComposeSosMessage: () =>
                                _openCaregiverDraftSheet(initialTone: 'sos'),
                          ),
                          SummariesScreen(store: store),
                          FamilyScreen(
                            store: store,
                            onEditMember: (member) =>
                                _openMemberSheet(existing: member),
                            onOpenTour: _openTourDialog,
                          ),
                        ],
                      ),
              ),
            ],
          ),
          floatingActionButton: store.isLoading
              ? null
              : FloatingActionButton.extended(
                  key: const Key('primary_fab'),
                  onPressed: _handleFabPressed,
                  backgroundColor: isSosTab ? p.alert : null,
                  foregroundColor: isSosTab ? Colors.white : null,
                  icon: Icon(_fabIcon, size: 22),
                  label: Text(_fabLabel(s)),
                ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: p.border, width: 1),
              ),
            ),
            child: NavigationBar(
              key: const Key('main_bottom_nav'),
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: <NavigationDestination>[
                NavigationDestination(
                  key: const Key('nav_tab_home'),
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: s.tabHome,
                ),
                NavigationDestination(
                  key: const Key('nav_tab_meds'),
                  icon: const Icon(Icons.medication_outlined),
                  selectedIcon: const Icon(Icons.medication_rounded),
                  label: s.tabMeds,
                ),
                NavigationDestination(
                  key: const Key('nav_tab_sos'),
                  icon: Icon(Icons.emergency_outlined, color: p.alert),
                  selectedIcon: Icon(Icons.emergency_rounded, color: p.alert),
                  label: s.tabSos,
                ),
                NavigationDestination(
                  key: const Key('nav_tab_reports'),
                  icon: const Icon(Icons.description_outlined),
                  selectedIcon: const Icon(Icons.description_rounded),
                  label: s.tabReports,
                ),
                NavigationDestination(
                  key: const Key('nav_tab_family'),
                  icon: const Icon(Icons.groups_outlined),
                  selectedIcon: const Icon(Icons.groups_rounded),
                  label: s.tabFamily,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
