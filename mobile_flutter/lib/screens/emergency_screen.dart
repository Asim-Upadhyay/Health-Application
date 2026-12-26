import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Full SOS tab screen rendering Nepal Emergency Quick-Dial, 4-stage Ambulance 102
/// GPS Dispatch Tracker, Family Blood Compatibility Matrix, HAMS Hospital #1
/// Kathmandu Directory, and Communications Log directly inside the 5-tab navigation.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({
    super.key,
    required this.store,
    required this.onRequestBloodDraft,
    required this.onComposeSosMessage,
  });

  final HealthStore store;
  final void Function(FamilyMember member, String bloodGroup)
      onRequestBloodDraft;
  final VoidCallback onComposeSosMessage;

  @override
  Widget build(BuildContext context) {
    return EmergencyHubContent(
      store: store,
      isBottomSheet: false,
      onRequestBloodDraft: onRequestBloodDraft,
      onComposeSosMessage: onComposeSosMessage,
    );
  }
}

/// Shared reusable emergency hub body used by both [EmergencyScreen] (SOS tab)
/// and [EmergencyHubSheet] (modal bottom sheet).
class EmergencyHubContent extends StatefulWidget {
  const EmergencyHubContent({
    super.key,
    required this.store,
    required this.isBottomSheet,
    required this.onRequestBloodDraft,
    this.onComposeSosMessage,
  });

  final HealthStore store;
  final bool isBottomSheet;
  final void Function(FamilyMember member, String bloodGroup)
      onRequestBloodDraft;
  final VoidCallback? onComposeSosMessage;

  @override
  State<EmergencyHubContent> createState() => _EmergencyHubContentState();
}

class _EmergencyHubContentState extends State<EmergencyHubContent> {
  late String _selectedMemberId;
  late String _selectedBloodGroup;
  late TextEditingController _landmarkController;

  @override
  void initState() {
    super.initState();
    final initialMember =
        widget.store.memberById(widget.store.defaultMemberId) ??
            (widget.store.members.isNotEmpty
                ? widget.store.members.first
                : null);
    _selectedMemberId = initialMember?.id ?? 'mem_me';
    _selectedBloodGroup = initialMember?.bloodGroup ?? 'O+';
    _landmarkController = TextEditingController(
      text: widget.store.syncedLandmark,
    );
  }

  @override
  void dispose() {
    _landmarkController.dispose();
    super.dispose();
  }

  FamilyMember _resolvedMember() {
    return widget.store.memberById(_selectedMemberId) ??
        (widget.store.members.isNotEmpty
            ? widget.store.members.first
            : const FamilyMember(
                id: 'mem_me',
                name: 'Asim Upadhyay',
                relation: 'Self',
                bloodGroup: 'O+',
              ));
  }

  IconData _contactIcon(String category) {
    switch (category) {
      case 'ambulance':
        return Icons.local_shipping_rounded;
      case 'heli_rescue':
        return Icons.airplanemode_active_rounded;
      case 'hospital':
        return Icons.local_hospital_rounded;
      case 'police':
        return Icons.local_police_outlined;
      case 'fire':
        return Icons.local_fire_department_rounded;
      case 'traffic':
        return Icons.traffic_rounded;
      case 'health':
        return Icons.health_and_safety_outlined;
      case 'blood_bank':
        return Icons.bloodtype_rounded;
      default:
        return Icons.emergency_rounded;
    }
  }

  Color _contactAccent(String category, AppPalette p) {
    switch (category) {
      case 'ambulance':
      case 'blood_bank':
        return p.alert;
      case 'fire':
      case 'heli_rescue':
        return p.draftAmber;
      default:
        return p.primary;
    }
  }

  Color _contactTint(String category, AppPalette p) {
    switch (category) {
      case 'ambulance':
      case 'blood_bank':
        return p.alertTint;
      case 'fire':
      case 'heli_rescue':
        return p.draftAmberTint;
      default:
        return p.primaryTint;
    }
  }

  Future<void> _showCallConfirmDialog(NepalEmergencyContact contact) async {
    final s = widget.store.strings;
    final p = AppPalette.of(context);
    final displayName = s.isNepali ? contact.nameNe : contact.nameEn;
    final subtitle = s.isNepali ? contact.subtitleNe : contact.subtitleEn;
    final accent = _contactAccent(contact.category, p);
    final tint = _contactTint(contact.category, p);

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          key: const Key('emergency_call_confirm_dialog'),
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            side: BorderSide(color: p.border),
          ),
          titlePadding: const EdgeInsets.fromLTRB(18, 16, 10, 4),
          contentPadding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _contactIcon(contact.category),
                  color: accent,
                  size: 20,
                ),
              ),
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
                key: const Key('confirm_dialog_close'),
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
              Text(
                displayName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: p.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.phone_in_talk_rounded, size: 18, color: accent),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        contact.number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: accent,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('confirm_copy_number_button'),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: contact.number),
                        ).catchError((_) {});
                        Navigator.of(dialogCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.copiedNumberToast(displayName, contact.number),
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
                      key: const Key('confirm_call_log_button'),
                      onPressed: () async {
                        final nav = Navigator.of(dialogCtx);
                        final messenger = ScaffoldMessenger.of(context);
                        Clipboard.setData(
                          ClipboardData(text: contact.number),
                        ).catchError((_) {});
                        await widget.store.logEmergencyCall(
                          contactName: displayName,
                          number: contact.number,
                          subtitle: subtitle,
                        );
                        if (nav.canPop()) {
                          nav.pop();
                        }
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              s.callLoggedToast(displayName, contact.number),
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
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

  Future<void> _handleSyncGps() async {
    final s = widget.store.strings;
    final member = _resolvedMember();
    await widget.store.syncAmbulanceLocation(
      lat: 27.7172,
      lng: 85.3240,
      landmark: _landmarkController.text.trim().isEmpty
          ? 'Lazimpat Chowk, Kathmandu'
          : _landmarkController.text.trim(),
      memberName: member.name,
      bloodGroup: _selectedBloodGroup,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.gpsSyncedToast)),
    );
  }

  Future<void> _handleDispatch102() async {
    final s = widget.store.strings;
    final member = _resolvedMember();
    await widget.store.dispatchAmbulance102(
      memberName: member.name,
      bloodGroup: _selectedBloodGroup,
      lat: widget.store.syncedLat,
      lng: widget.store.syncedLng,
      landmark: _landmarkController.text.trim().isEmpty
          ? 'Lazimpat Chowk, Kathmandu'
          : _landmarkController.text.trim(),
      memberId: member.id,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.ambulanceDispatchedToast(member.name))),
    );
  }

  Future<void> _handleAdvanceDispatch() async {
    final s = widget.store.strings;
    final updated = await widget.store.advanceDispatchStatus();
    if (!mounted || updated == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.isArrived ? s.ambulanceArrivedToast : s.ambulanceEnRouteToast,
        ),
      ),
    );
  }

  Future<void> _handleCancelDispatch() async {
    final s = widget.store.strings;
    await widget.store.cancelActiveDispatch();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.ambulanceCancelledToast)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.strings;
        final p = AppPalette.of(context);
        final quickDial = widget.store.quickDialContacts;
        final hospitals = widget.store.kathmanduHospitals;
        final dispatch = widget.store.activeDispatch;
        final compat = widget.store.bloodCompatibilityFor(_selectedBloodGroup);
        final comms = widget.store.communications;

        final syncedReached =
            widget.store.isLocationSynced || dispatch?.isDispatched == true;
        final dispatchedReached = dispatch?.isDispatched == true;
        final enRouteReached =
            dispatch?.isEnRoute == true || dispatch?.isArrived == true;
        final arrivedReached = dispatch?.isArrived == true;

        return SingleChildScrollView(
          key: const Key('emergency_hub_scroll'),
          padding: EdgeInsets.fromLTRB(
            16,
            14,
            16,
            widget.isBottomSheet ? 24 : 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top SOS hero header (shown when rendered directly in SOS tab)
              if (!widget.isBottomSheet) ...[
                Container(
                  key: const Key('emergency_tab_header'),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: p.alertTint.withValues(alpha: p.isDark ? 0.65 : 0.72),
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(color: p.alert.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.alert,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.emergency_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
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
                            const SizedBox(height: 2),
                            Text(
                              s.emergencyHubSubtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ---------------------------------------------------------------
              // 1. Nepal Emergency 2-Column Equal-Width Quick-Dial
              // ---------------------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.quickDialHeading,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    s.tapToCopyDialHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < quickDial.length; i += 2) ...[
                Row(
                  children: [
                    Expanded(
                      child: _QuickDialCard(
                        key: Key('quick_dial_${quickDial[i].id}'),
                        contact: quickDial[i],
                        isNepali: s.isNepali,
                        icon: _contactIcon(quickDial[i].category),
                        accent: _contactAccent(quickDial[i].category, p),
                        tint: _contactTint(quickDial[i].category, p),
                        onTap: () => _showCallConfirmDialog(quickDial[i]),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (i + 1 < quickDial.length)
                      Expanded(
                        child: _QuickDialCard(
                          key: Key('quick_dial_${quickDial[i + 1].id}'),
                          contact: quickDial[i + 1],
                          isNepali: s.isNepali,
                          icon: _contactIcon(quickDial[i + 1].category),
                          accent: _contactAccent(quickDial[i + 1].category, p),
                          tint: _contactTint(quickDial[i + 1].category, p),
                          onTap: () => _showCallConfirmDialog(quickDial[i + 1]),
                        ),
                      )
                    else
                      const Expanded(child: SizedBox.shrink()),
                  ],
                ),
                if (i + 2 < quickDial.length) const SizedBox(height: 10),
              ],
              const SizedBox(height: 18),

              // ---------------------------------------------------------------
              // 2. 4-Stage Ambulance 102 GPS Sync & Live Dispatch ETA Card
              // ---------------------------------------------------------------
              Container(
                key: const Key('ambulance_tracker_card'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(
                    color: dispatch?.isDispatched == true
                        ? p.alert.withValues(alpha: 0.5)
                        : p.border,
                    width: dispatch?.isDispatched == true ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.alertTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.my_location_rounded,
                            size: 18,
                            color: p.alert,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.ambulanceTrackerHeading,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${s.gpsCoordinatesLabel}: ${widget.store.syncedLat.toStringAsFixed(4)}, ${widget.store.syncedLng.toStringAsFixed(4)}',
                                key: const Key('ambulance_gps_coords_text'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 4-Stage Ambulance GPS Dispatch Stepper (always visible)
                    Row(
                      key: const Key('ambulance_4stage_stepper'),
                      children: [
                        Expanded(
                          child: _DispatchStepPill(
                            key: const Key('ambulance_step_synced'),
                            label: s.dispatchStepSynced,
                            reached: syncedReached,
                            isCurrent: syncedReached && !dispatchedReached,
                            accent: p.primary,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: _DispatchStepPill(
                            key: const Key('ambulance_step_dispatched'),
                            label: s.dispatchStepDispatched,
                            reached: dispatchedReached,
                            isCurrent: dispatch?.status == 'dispatched',
                            accent: arrivedReached ? p.success : p.alert,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: _DispatchStepPill(
                            key: const Key('ambulance_step_en_route'),
                            label: s.dispatchStepEnRoute,
                            reached: enRouteReached,
                            isCurrent: dispatch?.isEnRoute == true,
                            accent: arrivedReached ? p.success : p.alert,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: _DispatchStepPill(
                            key: const Key('ambulance_step_arrived'),
                            label: s.dispatchStepArrived,
                            reached: arrivedReached,
                            isCurrent: arrivedReached,
                            accent: p.success,
                          ),
                        ),
                      ],
                    ),

                    if (dispatch?.isDispatched == true) ...[
                      const SizedBox(height: 10),
                      Container(
                        key: const Key('ambulance_live_eta_banner'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: dispatch!.isArrived
                              ? p.successTint
                              : p.alertTint,
                          borderRadius:
                              BorderRadius.circular(AppTheme.buttonRadius),
                          border: Border.all(
                            color: (dispatch.isArrived ? p.success : p.alert)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  dispatch.isArrived
                                      ? Icons.check_circle_rounded
                                      : Icons.local_shipping_rounded,
                                  size: 20,
                                  color:
                                      dispatch.isArrived ? p.success : p.alert,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dispatch.isArrived
                                            ? s.ambulanceArrivedBanner
                                            : dispatch.isEnRoute
                                                ? s.ambulanceEnRouteBanner(
                                                    dispatch.etaMinutes,
                                                  )
                                                : s.ambulanceDispatchedBanner(
                                                    dispatch.etaMinutes,
                                                  ),
                                        key: const Key(
                                          'ambulance_status_title',
                                        ),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: dispatch.isArrived
                                              ? p.success
                                              : p.alert,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                      ),
                                      Text(
                                        '${dispatch.memberName} (${dispatch.bloodGroup}) · ${dispatch.landmark}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const Key(
                                      'ambulance_cancel_dispatch_button',
                                    ),
                                    onPressed: _handleCancelDispatch,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(46),
                                      backgroundColor: p.surface,
                                      foregroundColor: dispatch.isArrived
                                          ? p.success
                                          : p.alert,
                                      side: BorderSide(
                                        color: (dispatch.isArrived
                                                ? p.success
                                                : p.alert)
                                            .withValues(alpha: 0.4),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                    ),
                                    icon: Icon(
                                      dispatch.isArrived
                                          ? Icons.done_all_rounded
                                          : Icons.close_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      dispatch.isArrived
                                          ? s.completeDispatchButton
                                          : s.endDispatchButton,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                if (!dispatch.isArrived) ...[
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      key: const Key(
                                        'ambulance_advance_status_button',
                                      ),
                                      onPressed: _handleAdvanceDispatch,
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size.fromHeight(46),
                                        backgroundColor: dispatch.isEnRoute
                                            ? p.success
                                            : p.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 10,
                                        ),
                                      ),
                                      icon: Icon(
                                        dispatch.isEnRoute
                                            ? Icons.where_to_vote_rounded
                                            : Icons.directions_car_rounded,
                                        size: 17,
                                      ),
                                      label: Text(
                                        dispatch.isEnRoute
                                            ? s.markArrivedButton
                                            : s.markEnRouteButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ] else if (widget.store.isLocationSynced) ...[
                      const SizedBox(height: 10),
                      Container(
                        key: const Key('ambulance_synced_banner'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.successTint,
                          borderRadius:
                              BorderRadius.circular(AppTheme.buttonRadius),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.gps_fixed_rounded,
                              size: 16,
                              color: p.success,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                s.ambulanceSyncedBanner,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('ambulance_landmark_field'),
                      controller: _landmarkController,
                      decoration: InputDecoration(
                        labelText: s.landmarkFieldLabel,
                        hintText: s.landmarkFieldHint,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Equal-width Sync GPS & Dispatch 102 buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('ambulance_sync_gps_button'),
                            onPressed: _handleSyncGps,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.gps_fixed_rounded, size: 18),
                            label: Text(
                              s.syncGpsButton,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('ambulance_dispatch_102_button'),
                            onPressed: _handleDispatch102,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              backgroundColor: p.alert,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.emergency_rounded, size: 18),
                            label: Text(
                              s.dispatch102Button,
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
              const SizedBox(height: 18),

              // ---------------------------------------------------------------
              // 3. Family Blood Group Selector & Compatibility Matrix
              // ---------------------------------------------------------------
              Container(
                key: const Key('blood_compatibility_card'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.alertTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.bloodtype_rounded,
                            size: 18,
                            color: p.alert,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.bloodCompatibilityHeading,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.alertTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _selectedBloodGroup,
                            key: const Key('selected_blood_group_badge'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: p.alert,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final m in widget.store.members) ...[
                            ChoiceChip(
                              key: Key('blood_member_${m.id}'),
                              label: Text('${m.name} (${m.bloodGroup})'),
                              selected: _selectedMemberId == m.id,
                              selectedColor: p.primaryTint,
                              side: BorderSide(
                                color: _selectedMemberId == m.id
                                    ? p.primary
                                    : p.border,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedMemberId = m.id;
                                  _selectedBloodGroup = m.bloodGroup;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: kBloodGroups.map((bg) {
                        final selected = _selectedBloodGroup == bg;
                        return ChoiceChip(
                          key: Key('blood_group_chip_$bg'),
                          label: Text(bg),
                          selected: selected,
                          selectedColor: p.alertTint,
                          side: BorderSide(
                            color: selected ? p.alert : p.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? p.alert : p.inkMuted,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedBloodGroup = bg),
                        );
                      }).toList(),
                    ),
                    if (_selectedBloodGroup == 'O-' ||
                        _selectedBloodGroup == 'AB+') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.primaryTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _selectedBloodGroup == 'O-'
                              ? s.universalDonorTag
                              : s.universalRecipientTag,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.primaryEmphasis,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _BloodMatrixColumn(
                            key: const Key('blood_can_receive_box'),
                            title: s.canReceiveFromLabel,
                            groups: compat.canReceiveFrom,
                            chipBg: p.successTint,
                            chipFg: p.success,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _BloodMatrixColumn(
                            key: const Key('blood_can_donate_box'),
                            title: s.canDonateToLabel,
                            groups: compat.canDonateTo,
                            chipBg: p.primaryTint,
                            chipFg: p.primaryEmphasis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key(
                              'emergency_request_blood_draft_button',
                            ),
                            onPressed: () {
                              final member = _resolvedMember();
                              if (widget.isBottomSheet) {
                                Navigator.of(context).pop();
                              }
                              widget.onRequestBloodDraft(
                                member,
                                _selectedBloodGroup,
                              );
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.campaign_rounded, size: 18),
                            label: Text(
                              s.requestBloodDraftButton,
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
              const SizedBox(height: 18),

              // ---------------------------------------------------------------
              // 4. Major Kathmandu Hospitals Directory (HAMS #1)
              // ---------------------------------------------------------------
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.kathmanduHospitalsHeading,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    s.tapToCopyDialHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final hospital in hospitals) ...[
                _HospitalContactTile(
                  key: Key('hospital_card_${hospital.id}'),
                  contact: hospital,
                  isNepali: s.isNepali,
                  featuredBadge: hospital.id == 'hosp_hams_er'
                      ? s.featuredHospitalBadge
                      : null,
                  isHamsFeatured: hospital.id.startsWith('hosp_hams'),
                  icon: _contactIcon(hospital.category),
                  accent: _contactAccent(hospital.category, p),
                  tint: _contactTint(hospital.category, p),
                  onTap: () => _showCallConfirmDialog(hospital),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),

              // ---------------------------------------------------------------
              // 5. Communications Log
              // ---------------------------------------------------------------
              Container(
                key: const Key('emergency_comms_log_section'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            Icons.history_edu_rounded,
                            size: 18,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.recentCommsHeading,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        if (widget.onComposeSosMessage != null)
                          TextButton.icon(
                            key: const Key('emergency_compose_sos_button'),
                            onPressed: widget.onComposeSosMessage,
                            icon: const Icon(Icons.edit_note_rounded, size: 17),
                            label: Text(
                              s.composeSosMessageButton,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (comms.isEmpty)
                      Text(
                        s.noCommsYet,
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    else
                      for (final comm in comms.take(5)) ...[
                        _CommLogTile(
                          comm: comm,
                          timeLabel: s.formatRelativeTime(comm.createdAt),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickDialCard extends StatelessWidget {
  const _QuickDialCard({
    super.key,
    required this.contact,
    required this.isNepali,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.onTap,
  });

  final NepalEmergencyContact contact;
  final bool isNepali;
  final IconData icon;
  final Color accent;
  final Color tint;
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
                    child: Icon(icon, size: 16, color: accent),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      contact.number,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: contact.number.length > 6 ? 11.5 : 15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isNepali ? contact.nameNe : contact.nameEn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                isNepali ? contact.subtitleNe : contact.subtitleEn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BloodMatrixColumn extends StatelessWidget {
  const _BloodMatrixColumn({
    super.key,
    required this.title,
    required this.groups,
    required this.chipBg,
    required this.chipFg,
  });

  final String title;
  final List<String> groups;
  final Color chipBg;
  final Color chipFg;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: p.inkMuted,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: groups
                .map(
                  (g) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      g,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: chipFg,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _DispatchStepPill extends StatelessWidget {
  const _DispatchStepPill({
    super.key,
    required this.label,
    required this.reached,
    required this.isCurrent,
    required this.accent,
  });

  final String label;
  final bool reached;
  final bool isCurrent;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isCurrent
            ? accent
            : reached
                ? p.surface
                : p.surfaceVariant.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: reached ? accent.withValues(alpha: 0.55) : p.border,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isCurrent
              ? Colors.white
              : reached
                  ? accent
                  : p.inkMuted,
        ),
      ),
    );
  }
}

class _HospitalContactTile extends StatelessWidget {
  const _HospitalContactTile({
    super.key,
    required this.contact,
    required this.isNepali,
    required this.isHamsFeatured,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.onTap,
    this.featuredBadge,
  });

  final NepalEmergencyContact contact;
  final bool isNepali;
  final bool isHamsFeatured;
  final IconData icon;
  final Color accent;
  final Color tint;
  final VoidCallback onTap;
  final String? featuredBadge;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final shortNumber = contact.number.replaceFirst('+977-', '');

    return Material(
      color: isHamsFeatured
          ? p.primaryTint.withValues(alpha: p.isDark ? 0.35 : 0.42)
          : p.surface,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: isHamsFeatured
                  ? p.primary.withValues(alpha: 0.45)
                  : p.border,
              width: isHamsFeatured ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isNepali ? contact.nameNe : contact.nameEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        if (featuredBadge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              featuredBadge!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isNepali ? contact.subtitleNe : contact.subtitleEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: Key('hospital_call_${contact.id}'),
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  backgroundColor: p.surface,
                  foregroundColor: accent,
                  side: BorderSide(color: accent.withValues(alpha: 0.45)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                icon: const Icon(Icons.call_rounded, size: 14),
                label: Text(
                  shortNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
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

class _CommLogTile extends StatelessWidget {
  const _CommLogTile({
    required this.comm,
    required this.timeLabel,
  });

  final CaregiverCommunication comm;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final isSos = comm.tone.toLowerCase() == 'sos';
    final badgeBg = isSos ? p.alertTint : p.primaryTint;
    final badgeFg = isSos ? p.alert : p.primaryEmphasis;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surfaceVariant,
        borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comm.memberName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${comm.tone.toUpperCase()} · ${comm.channel.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                timeLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            comm.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
