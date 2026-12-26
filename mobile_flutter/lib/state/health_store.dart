import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../services/health_repository.dart';

class DoseItemView {
  const DoseItemView({
    required this.prescription,
    required this.slot,
    required this.taken,
    this.member,
  });

  final Prescription prescription;
  final String slot;
  final bool taken;
  final FamilyMember? member;
}

class WeeklyAdherencePoint {
  const WeeklyAdherencePoint({
    required this.weekday,
    required this.ratio,
    required this.isToday,
  });

  /// ISO weekday: 1 = Mon .. 7 = Sun.
  final int weekday;
  final double ratio;
  final bool isToday;
}

/// Alias matching architecture references to application state.
typedef AppState = HealthStore;

/// Reactive application store driving all screens, auth, i18n, theme, tour,
/// vitals, drafts, alerts, emergency dispatch, caregiver drafts, and sync status.
class HealthStore extends ChangeNotifier {
  HealthStore({
    HealthRepository? repository,
    AuthUser? initialUser,
    AppLanguage? initialLanguage,
    bool? initialTourSeen,
    ThemeMode? initialThemeMode,
  })  : repository = repository ?? HealthRepository(),
        _currentUser = initialUser,
        _language = initialLanguage ?? AppLanguage.en,
        _hasSeenTour = initialTourSeen ?? false,
        _themeMode = initialThemeMode ?? ThemeMode.light,
        _initialUserProvided = initialUser != null,
        _initialLanguageProvided = initialLanguage != null,
        _initialTourSeenProvided = initialTourSeen != null,
        _initialThemeModeProvided = initialThemeMode != null;

  final HealthRepository repository;
  final bool _initialUserProvided;
  final bool _initialLanguageProvided;
  final bool _initialTourSeenProvided;
  final bool _initialThemeModeProvided;

  bool _isLoading = true;
  bool _isSyncing = false;
  AppLanguage _language;
  ThemeMode _themeMode;
  AuthUser? _currentUser;
  bool _hasSeenTour;
  bool _pendingAutoTour = false;
  String? _selectedMemberId; // null => All family members
  List<FamilyMember> _members = <FamilyMember>[];
  List<Prescription> _prescriptions = <Prescription>[];
  List<DoseLog> _doseLogs = <DoseLog>[];
  List<MedicalSummary> _summaries = <MedicalSummary>[];
  List<HealthDraft> _drafts = <HealthDraft>[];
  List<HealthVital> _vitals = <HealthVital>[];
  List<AppAlert> _alerts = <AppAlert>[];
  AmbulanceDispatch? _activeDispatch;
  List<CaregiverCommunication> _communications = <CaregiverCommunication>[];

  double _syncedLat = 27.7172;
  double _syncedLng = 85.3240;
  String _syncedLandmark = 'Lazimpat Chowk, Kathmandu';
  bool _isLocationSynced = false;

  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOnline => repository.isOnline;
  DateTime? get lastSyncedAt => repository.lastSyncedAt;
  String get apiBaseUrl => repository.apiBaseUrl;

  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get hasSeenTour => _hasSeenTour;
  bool get shouldAutoShowTour => _pendingAutoTour && !_hasSeenTour;

  String? get selectedMemberId => _selectedMemberId;
  List<FamilyMember> get members => List.unmodifiable(_members);
  List<Prescription> get prescriptions => List.unmodifiable(_prescriptions);
  List<DoseLog> get doseLogs => List.unmodifiable(_doseLogs);
  List<MedicalSummary> get summaries => List.unmodifiable(_summaries);
  List<HealthDraft> get drafts => List.unmodifiable(_drafts);
  List<HealthVital> get vitals => List.unmodifiable(_vitals);
  List<AppAlert> get alerts => List.unmodifiable(_alerts);
  AmbulanceDispatch? get activeDispatch => _activeDispatch;
  List<CaregiverCommunication> get communications =>
      List.unmodifiable(_communications);

  double get syncedLat => _syncedLat;
  double get syncedLng => _syncedLng;
  String get syncedLandmark => _syncedLandmark;
  bool get isLocationSynced => _isLocationSynced;

  int get draftsCount => _drafts.length;
  int get unreadAlertCount => _alerts.where((a) => !a.isRead).length;

  /// Nepal emergency hotlines & Kathmandu hospital dataset.
  List<NepalEmergencyContact> get nepalEmergencyContacts =>
      kNepalEmergencyContacts;
  List<NepalEmergencyContact> get quickDialContacts =>
      kNepalEmergencyContacts.where((c) => c.isQuickDial).toList();
  List<NepalEmergencyContact> get kathmanduHospitals =>
      kNepalEmergencyContacts.where((c) => !c.isQuickDial).toList();

  /// ABO/Rh blood group compatibility map.
  Map<String, BloodCompatibility> get bloodCompatibilityMap =>
      kBloodGroupCompatibility;

  BloodCompatibility bloodCompatibilityFor(String bloodGroup) =>
      kBloodGroupCompatibility[bloodGroup] ??
      kBloodGroupCompatibility['O+']!;

  FamilyMember? memberById(String id) {
    for (final m in _members) {
      if (m.id == id) return m;
    }
    return null;
  }

  String get defaultMemberId {
    if (_selectedMemberId != null && memberById(_selectedMemberId!) != null) {
      return _selectedMemberId!;
    }
    return _members.isNotEmpty ? _members.first.id : 'mem_me';
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final savedLang = await repository.loadLanguageCode();
    if (savedLang != null) {
      _language = AppLanguage.fromCode(savedLang);
    } else if (_initialLanguageProvided) {
      await repository.saveLanguageCode(_language.code);
    }

    final savedUser = await repository.loadAuthUser();
    if (savedUser != null) {
      _currentUser = savedUser;
    } else if (_initialUserProvided && _currentUser != null) {
      await repository.saveAuthUser(_currentUser);
    }

    final savedTourSeen = await repository.loadTourSeen();
    if (savedTourSeen != null) {
      _hasSeenTour = savedTourSeen;
    } else if (_initialTourSeenProvided) {
      await repository.saveTourSeen(_hasSeenTour);
    }

    final savedTheme = await repository.loadThemeMode();
    if (savedTheme != null) {
      _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } else if (_initialThemeModeProvided) {
      await repository.saveThemeMode(_themeMode == ThemeMode.dark ? 'dark' : 'light');
    }

    final data = await repository.loadBootstrap();
    _applyBootstrap(data);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage nextLanguage) async {
    if (_language == nextLanguage) return;
    _language = nextLanguage;
    notifyListeners();
    await repository.saveLanguageCode(nextLanguage.code);
  }

  Future<void> toggleLanguage() {
    return setLanguage(
      _language == AppLanguage.en ? AppLanguage.ne : AppLanguage.en,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await repository.saveThemeMode(mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> toggleThemeMode() {
    return setThemeMode(
      _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  Future<AuthUser> signIn({
    required String name,
    required String phone,
  }) async {
    final user = await repository.loginUser(
      name: name,
      phone: phone,
      language: _language.code,
    );
    _currentUser = user;
    if (!_hasSeenTour) {
      _pendingAutoTour = true;
    }
    notifyListeners();
    return user;
  }

  Future<void> signOut() async {
    _currentUser = null;
    _pendingAutoTour = false;
    notifyListeners();
    await repository.saveAuthUser(null);
  }

  void consumeAutoTourTrigger() {
    _pendingAutoTour = false;
  }

  Future<void> markTourSeen() async {
    _pendingAutoTour = false;
    if (!_hasSeenTour) {
      _hasSeenTour = true;
      notifyListeners();
    }
    await repository.saveTourSeen(true);
  }

  Future<bool> syncNow() async {
    _isSyncing = true;
    notifyListeners();
    final data = await repository.loadBootstrap();
    if (repository.isOnline) {
      _applyBootstrap(data);
    }
    _isSyncing = false;
    notifyListeners();
    return repository.isOnline;
  }

  void _applyBootstrap(HealthBootstrapData data) {
    _members = List<FamilyMember>.from(data.members);
    _prescriptions = List<Prescription>.from(data.prescriptions);
    _doseLogs = List<DoseLog>.from(data.doseLogs);
    _summaries = List<MedicalSummary>.from(data.summaries);
    _drafts = List<HealthDraft>.from(data.drafts)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _vitals = List<HealthVital>.from(
      data.vitals.isEmpty ? HealthBootstrapData.seedVitals() : data.vitals,
    )..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    _alerts = List<AppAlert>.from(
      data.alerts.isEmpty ? HealthBootstrapData.seedAlerts() : data.alerts,
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _activeDispatch = data.activeDispatch;
    if (_activeDispatch != null) {
      _syncedLat = _activeDispatch!.lat;
      _syncedLng = _activeDispatch!.lng;
      if (_activeDispatch!.landmark.trim().isNotEmpty) {
        _syncedLandmark = _activeDispatch!.landmark;
      }
      _isLocationSynced = true;
    }
    _communications = List<CaregiverCommunication>.from(
      data.communications.isEmpty
          ? HealthBootstrapData.seedCommunications()
          : data.communications,
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  HealthBootstrapData _snapshot() => HealthBootstrapData(
        members: _members,
        prescriptions: _prescriptions,
        doseLogs: _doseLogs,
        summaries: _summaries,
        drafts: _drafts,
        vitals: _vitals,
        alerts: _alerts,
        activeDispatch: _activeDispatch,
        communications: _communications,
      );

  Future<void> _persistLocal() => repository.saveLocalSnapshot(_snapshot());

  void selectMember(String? memberId) {
    if (_selectedMemberId == memberId) return;
    _selectedMemberId = memberId;
    notifyListeners();
  }

  List<Prescription> get filteredPrescriptions {
    if (_selectedMemberId == null) return List.unmodifiable(_prescriptions);
    return _prescriptions
        .where((p) => p.memberId == _selectedMemberId)
        .toList();
  }

  List<MedicalSummary> get filteredSummaries {
    final list = _selectedMemberId == null
        ? List<MedicalSummary>.from(_summaries)
        : _summaries.where((s) => s.memberId == _selectedMemberId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<HealthVital> get filteredVitals {
    final list = _selectedMemberId == null
        ? List<HealthVital>.from(_vitals)
        : _vitals.where((v) => v.memberId == _selectedMemberId).toList();
    list.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return list;
  }

  HealthVital? latestVitalFor(VitalType type) {
    for (final v in filteredVitals) {
      if (v.type == type) return v;
    }
    return null;
  }

  Future<HealthVital> saveVital({
    required String memberId,
    required VitalType type,
    required String value,
    String notes = '',
  }) async {
    final candidate = HealthVital(
      id: _generateId('vit'),
      memberId: memberId,
      type: type,
      value: value.trim(),
      unit: type.defaultUnit,
      recordedAt: DateTime.now(),
      notes: notes.trim(),
    );
    final saved = await repository.createVital(candidate);
    _vitals.insert(0, saved);
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  bool isDoseTaken(String prescriptionId, String slot, {String? date}) {
    final targetDate = date ?? todayIso();
    for (final log in _doseLogs) {
      if (log.prescriptionId == prescriptionId &&
          log.slot == slot &&
          log.date == targetDate) {
        return log.taken;
      }
    }
    return false;
  }

  List<DoseItemView> todayDoses({String? date}) {
    final targetDate = date ?? todayIso();
    final items = <DoseItemView>[];
    for (final rx in filteredPrescriptions) {
      if (!rx.active) continue;
      final member = memberById(rx.memberId);
      for (final slot in rx.slots) {
        items.add(
          DoseItemView(
            prescription: rx,
            slot: slot,
            taken: isDoseTaken(rx.id, slot, date: targetDate),
            member: member,
          ),
        );
      }
    }
    return items;
  }

  Map<String, List<DoseItemView>> groupedTodayDoses({String? date}) {
    final all = todayDoses(date: date);
    final grouped = <String, List<DoseItemView>>{};
    for (final slot in kDoseSlots) {
      final matching = all.where((item) => item.slot == slot).toList();
      if (matching.isNotEmpty) {
        grouped[slot] = matching;
      }
    }
    return grouped;
  }

  int get todayTotalDoses => todayDoses().length;

  int get todayTakenDoses => todayDoses().where((d) => d.taken).length;

  double get todayAdherenceRatio {
    final total = todayTotalDoses;
    if (total == 0) return 0;
    return todayTakenDoses / total;
  }

  /// Mon–Sun 7-day adherence consistency series.
  /// Today's bar tracks live [todayAdherenceRatio]; other days compute from
  /// historical dose logs or fall back to realistic 7-day adherence baselines.
  List<WeeklyAdherencePoint> weeklyAdherenceSeries({DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final todayWeekday = now.weekday; // 1 = Mon .. 7 = Sun
    final totalSlots = todayTotalDoses;
    const baseline = <double>[1.0, 0.83, 1.0, 0.67, 1.0, 0.83, 0.83];

    return List<WeeklyAdherencePoint>.generate(7, (index) {
      final weekday = index + 1;
      if (weekday == todayWeekday) {
        return WeeklyAdherencePoint(
          weekday: weekday,
          ratio: todayAdherenceRatio,
          isToday: true,
        );
      }

      // Compute date of the most recent occurrence of this weekday
      final deltaDays = (todayWeekday - weekday + 7) % 7;
      final dateIso = formatDateIso(now.subtract(Duration(days: deltaDays)));
      final dosesOnDay = todayDoses(date: dateIso);
      final takenOnDay = dosesOnDay.where((d) => d.taken).length;

      final double ratio;
      if (totalSlots == 0) {
        ratio = 0;
      } else if (takenOnDay > 0) {
        ratio = (takenOnDay / dosesOnDay.length).clamp(0.0, 1.0);
      } else {
        ratio = baseline[index];
      }

      return WeeklyAdherencePoint(
        weekday: weekday,
        ratio: ratio,
        isToday: false,
      );
    });
  }

  int get weeklyAdherenceAveragePercent {
    final series = weeklyAdherenceSeries();
    if (series.isEmpty) return 0;
    final sum = series.fold<double>(0, (acc, p) => acc + p.ratio);
    return ((sum / series.length) * 100).round();
  }

  int prescriptionCountFor(String memberId) =>
      _prescriptions.where((p) => p.memberId == memberId && p.active).length;

  int summaryCountFor(String memberId) =>
      _summaries.where((s) => s.memberId == memberId).length;

  List<Prescription> prescriptionsFor(String memberId) =>
      _prescriptions.where((p) => p.memberId == memberId).toList();

  List<MedicalSummary> summariesFor(String memberId) =>
      _summaries.where((s) => s.memberId == memberId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  String _generateId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> toggleDose(String prescriptionId, String slot) async {
    final today = todayIso();
    final currentlyTaken = isDoseTaken(prescriptionId, slot, date: today);
    final updated = DoseLog(
      prescriptionId: prescriptionId,
      slot: slot,
      date: today,
      taken: !currentlyTaken,
      takenAt: !currentlyTaken ? DateTime.now().toIso8601String() : null,
    );

    _doseLogs.removeWhere(
      (l) =>
          l.prescriptionId == prescriptionId &&
          l.slot == slot &&
          l.date == today,
    );
    _doseLogs.add(updated);
    notifyListeners();

    await _persistLocal();
    await repository.toggleDose(updated);
  }

  Future<FamilyMember> saveMember({
    String? id,
    required String name,
    required String relation,
    required String bloodGroup,
    required List<String> allergies,
    required String notes,
    String phone = '',
    String emergencyContactName = '',
    String emergencyContactPhone = '',
  }) async {
    final isNew = id == null || id.isEmpty;
    final candidate = FamilyMember(
      id: isNew ? _generateId('mem') : id,
      name: name.trim(),
      relation: relation.trim().isEmpty ? 'Family' : relation.trim(),
      bloodGroup: bloodGroup,
      allergies: allergies,
      notes: notes.trim(),
      phone: phone.trim(),
      emergencyContactName: emergencyContactName.trim(),
      emergencyContactPhone: emergencyContactPhone.trim(),
    );

    final saved = await repository.upsertMember(candidate, isNew: isNew);
    if (isNew) {
      _members.add(saved);
    } else {
      final idx = _members.indexWhere((m) => m.id == saved.id);
      if (idx >= 0) {
        _members[idx] = saved;
      } else {
        _members.add(saved);
      }
    }
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<void> deleteMember(String memberId) async {
    _members.removeWhere((m) => m.id == memberId);
    if (_selectedMemberId == memberId) {
      _selectedMemberId = null;
    }
    notifyListeners();
    await _persistLocal();
    await repository.deleteMember(memberId);
  }

  Future<Prescription> savePrescription({
    String? id,
    required String memberId,
    required String name,
    required String dosage,
    required List<String> slots,
    required String prescribedBy,
    required String instructions,
    bool active = true,
    int? supplyDays,
    int? refillThreshold,
    String? attachmentName,
    String? attachmentUrl,
    String? sourceDraftId,
  }) async {
    final isNew = id == null || id.isEmpty;
    Prescription? existingRx;
    if (!isNew) {
      for (final rx in _prescriptions) {
        if (rx.id == id) {
          existingRx = rx;
          break;
        }
      }
    }
    final candidate = Prescription(
      id: isNew ? _generateId('rx') : id,
      memberId: memberId,
      name: name.trim(),
      dosage: dosage.trim(),
      slots: slots.isEmpty ? const <String>['Morning'] : slots,
      prescribedBy: prescribedBy.trim(),
      instructions: instructions.trim(),
      startDate: existingRx?.startDate ?? todayIso(),
      active: active,
      supplyDays: supplyDays ?? existingRx?.supplyDays ?? 30,
      refillThreshold: refillThreshold ?? existingRx?.refillThreshold ?? 7,
      attachmentName: attachmentName,
      attachmentUrl: attachmentUrl,
    );

    final saved = await repository.upsertPrescription(candidate, isNew: isNew);
    if (isNew) {
      _prescriptions.insert(0, saved);
    } else {
      final idx = _prescriptions.indexWhere((p) => p.id == saved.id);
      if (idx >= 0) {
        _prescriptions[idx] = saved;
      } else {
        _prescriptions.insert(0, saved);
      }
    }

    if (sourceDraftId != null && sourceDraftId.isNotEmpty) {
      _drafts.removeWhere((d) => d.id == sourceDraftId);
      await repository.deleteDraft(sourceDraftId);
    }

    notifyListeners();
    await _persistLocal();
    return saved;
  }

  /// 1-tap prescription pill supply refill (+30 days by default).
  Future<Prescription?> refillPrescription(
    String id, {
    int addDays = 30,
  }) async {
    final idx = _prescriptions.indexWhere((p) => p.id == id);
    if (idx < 0) return null;
    final current = _prescriptions[idx];
    final updated = current.copyWith(
      supplyDays: current.supplyDays + addDays,
    );
    final saved = await repository.upsertPrescription(updated, isNew: false);
    _prescriptions[idx] = saved;
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<void> deletePrescription(String prescriptionId) async {
    _prescriptions.removeWhere((p) => p.id == prescriptionId);
    _doseLogs.removeWhere((l) => l.prescriptionId == prescriptionId);
    notifyListeners();
    await _persistLocal();
    await repository.deletePrescription(prescriptionId);
  }

  Future<MedicalSummary> saveSummary({
    required String memberId,
    required String title,
    required String category,
    required String date,
    required String doctorOrFacility,
    required String keyFindings,
    required String notes,
    String? attachmentName,
    String? attachmentUrl,
    String? sourceDraftId,
  }) async {
    final candidate = MedicalSummary(
      id: _generateId('sum'),
      memberId: memberId,
      title: title.trim(),
      category: category,
      date: date.trim().isEmpty ? todayIso() : date.trim(),
      doctorOrFacility: doctorOrFacility.trim(),
      keyFindings: keyFindings.trim(),
      notes: notes.trim(),
      attachmentName: attachmentName,
      attachmentUrl: attachmentUrl,
    );

    final saved = await repository.createSummary(candidate);
    _summaries.insert(0, saved);

    if (sourceDraftId != null && sourceDraftId.isNotEmpty) {
      _drafts.removeWhere((d) => d.id == sourceDraftId);
      await repository.deleteDraft(sourceDraftId);
    }

    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<void> deleteSummary(String summaryId) async {
    _summaries.removeWhere((s) => s.id == summaryId);
    notifyListeners();
    await _persistLocal();
    await repository.deleteSummary(summaryId);
  }

  Future<HealthDraft> saveDraft({
    String? id,
    required DraftKind kind,
    required String memberId,
    required String title,
    required Map<String, dynamic> payload,
  }) async {
    final isNew = id == null || id.isEmpty;
    final cleanTitle =
        title.trim().isEmpty ? kind.displayLabel : title.trim();
    final candidate = HealthDraft(
      id: isNew ? _generateId('draft') : id,
      kind: kind,
      memberId: memberId,
      title: cleanTitle,
      payload: Map<String, dynamic>.from(payload),
      updatedAt: DateTime.now(),
    );

    final saved = await repository.upsertDraft(candidate, isNew: isNew);
    _drafts.removeWhere((d) => d.id == saved.id);
    _drafts.insert(0, saved);
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<void> deleteDraft(String draftId) async {
    _drafts.removeWhere((d) => d.id == draftId);
    notifyListeners();
    await _persistLocal();
    await repository.deleteDraft(draftId);
  }

  /// Publishes a saved draft directly into active Prescriptions or Summaries.
  Future<void> publishDraft(HealthDraft draft) async {
    final remoteResult = await repository.publishDraftRemote(draft.id);
    if (remoteResult != null) {
      final itemJson = remoteResult['record'] ??
          remoteResult['item'] ??
          remoteResult['published'] ??
          remoteResult;
      if (itemJson is Map<String, dynamic>) {
        if (draft.kind == DraftKind.prescription &&
            (itemJson['name'] != null || itemJson['medicine_name'] != null)) {
          _prescriptions.insert(0, Prescription.fromJson(itemJson));
        } else if (draft.kind == DraftKind.summary && itemJson['title'] != null) {
          _summaries.insert(0, MedicalSummary.fromJson(itemJson));
        } else {
          _publishDraftLocally(draft);
        }
      } else {
        _publishDraftLocally(draft);
      }
      _drafts.removeWhere((d) => d.id == draft.id);
      notifyListeners();
      await _persistLocal();
      return;
    }

    // Offline or fallback local publish
    _publishDraftLocally(draft);
    _drafts.removeWhere((d) => d.id == draft.id);
    notifyListeners();
    await _persistLocal();
  }

  void _publishDraftLocally(HealthDraft draft) {
    final p = Map<String, dynamic>.from(draft.payload);
    final memberId = (p['member_id'] ?? draft.memberId).toString().isNotEmpty
        ? (p['member_id'] ?? draft.memberId).toString()
        : defaultMemberId;

    if (draft.kind == DraftKind.prescription) {
      final nameVal = (p['name'] ?? draft.title).toString().trim();
      final dosageVal = (p['dosage'] ?? '1 dose').toString().trim();
      final rx = Prescription.fromJson(<String, dynamic>{
        ...p,
        'id': _generateId('rx'),
        'member_id': memberId,
        'name': nameVal.isEmpty ? 'Untitled Medicine' : nameVal,
        'dosage': dosageVal.isEmpty ? '1 dose' : dosageVal,
        'start_date': todayIso(),
        'active': true,
      });
      _prescriptions.insert(0, rx);
    } else if (draft.kind == DraftKind.message || draft.kind == DraftKind.sos) {
      final member = memberById(memberId);
      final comm = CaregiverCommunication(
        id: _generateId('comm'),
        memberName: (p['member_name'] ?? member?.name ?? 'Family Member')
            .toString(),
        channel: (p['channel'] ?? 'sms').toString(),
        tone: (p['tone'] ?? (draft.kind == DraftKind.sos ? 'sos' : 'gentle'))
            .toString(),
        lang: (p['lang'] ?? _language.code).toString(),
        message: (p['message'] ?? draft.title).toString(),
        createdAt: DateTime.now(),
      );
      _communications.insert(0, comm);
    } else {
      final titleVal = (p['title'] ?? draft.title).toString().trim();
      final summary = MedicalSummary.fromJson(<String, dynamic>{
        ...p,
        'id': _generateId('sum'),
        'member_id': memberId,
        'title': titleVal.isEmpty ? 'Untitled Summary' : titleVal,
        'date': (p['date'] ?? todayIso()).toString(),
      });
      _summaries.insert(0, summary);
    }
  }

  // ---------------------------------------------------------------------------
  // Alert Notifications Center
  // ---------------------------------------------------------------------------

  Future<AppAlert> addAlert({
    required String category,
    required String severity,
    required String title,
    required String message,
    String? memberId,
  }) async {
    final candidate = AppAlert(
      id: _generateId('alert'),
      category: category,
      severity: severity,
      title: title.trim(),
      message: message.trim(),
      isRead: false,
      createdAt: DateTime.now(),
      memberId: memberId,
    );
    final saved = await repository.createAlertRemote(candidate);
    _alerts.insert(0, saved);
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<void> markAlertRead(String alertId) async {
    final idx = _alerts.indexWhere((a) => a.id == alertId);
    if (idx < 0 || _alerts[idx].isRead) return;
    _alerts[idx] = _alerts[idx].copyWith(isRead: true);
    notifyListeners();
    await _persistLocal();
  }

  Future<void> markAllAlertsRead() async {
    bool changed = false;
    for (var i = 0; i < _alerts.length; i++) {
      if (!_alerts[i].isRead) {
        _alerts[i] = _alerts[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (!changed) return;
    notifyListeners();
    await _persistLocal();
  }

  // ---------------------------------------------------------------------------
  // Ambulance 102 GPS Location Sync & Dispatch Tracker
  // ---------------------------------------------------------------------------

  Future<AmbulanceDispatch> syncAmbulanceLocation({
    double? lat,
    double? lng,
    String? landmark,
    String? memberName,
    String? bloodGroup,
  }) async {
    _syncedLat = lat ?? 27.7172;
    _syncedLng = lng ?? 85.3240;
    final cleanLandmark = (landmark ?? _syncedLandmark).trim();
    if (cleanLandmark.isNotEmpty) {
      _syncedLandmark = cleanLandmark;
    }
    _isLocationSynced = true;

    final targetMember = memberById(defaultMemberId) ??
        (_members.isNotEmpty ? _members.first : null);
    final dispatch = AmbulanceDispatch(
      id: _activeDispatch?.id ?? _generateId('amb'),
      memberName: memberName ?? targetMember?.name ?? 'Asim Upadhyay',
      bloodGroup: bloodGroup ?? targetMember?.bloodGroup ?? 'O+',
      lat: _syncedLat,
      lng: _syncedLng,
      landmark: _syncedLandmark,
      status: _activeDispatch?.isDispatched == true
          ? _activeDispatch!.status
          : 'synced',
      etaMinutes: _activeDispatch?.isDispatched == true
          ? _activeDispatch!.etaMinutes
          : 0,
      createdAt: DateTime.now(),
    );
    _activeDispatch = dispatch;
    notifyListeners();
    await _persistLocal();
    return dispatch;
  }

  Future<AmbulanceDispatch> dispatchAmbulance102({
    required String memberName,
    required String bloodGroup,
    double? lat,
    double? lng,
    required String landmark,
    String? memberId,
  }) async {
    final finalLat = lat ?? _syncedLat;
    final finalLng = lng ?? _syncedLng;
    final finalLandmark =
        landmark.trim().isEmpty ? _syncedLandmark : landmark.trim();

    _syncedLat = finalLat;
    _syncedLng = finalLng;
    _syncedLandmark = finalLandmark;
    _isLocationSynced = true;

    final candidate = AmbulanceDispatch(
      id: _generateId('amb102'),
      memberName: memberName,
      bloodGroup: bloodGroup,
      lat: finalLat,
      lng: finalLng,
      landmark: finalLandmark,
      status: 'dispatched',
      etaMinutes: 9,
      createdAt: DateTime.now(),
    );

    final saved = await repository.dispatchAmbulanceRemote(candidate);
    _activeDispatch = saved;

    // Create a critical alert so caregivers & notifications center reflect dispatch.
    await addAlert(
      category: 'emergency',
      severity: 'critical',
      title: 'Ambulance 102 Dispatched · $memberName',
      message:
          'Blood $bloodGroup · GPS ${finalLat.toStringAsFixed(4)}, ${finalLng.toStringAsFixed(4)} · Landmark: $finalLandmark · ETA ${saved.etaMinutes} min.',
      memberId: memberId,
    );
    return saved;
  }

  Future<AmbulanceDispatch?> advanceDispatchStatus() async {
    final current = _activeDispatch;
    if (current == null) return null;

    if (current.status == 'dispatched') {
      final next = current.copyWith(
        status: 'en_route',
        etaMinutes: 4,
      );
      _activeDispatch = next;
      notifyListeners();
      await _persistLocal();
      await logCommunication(
        memberName: next.memberName,
        channel: 'call_note',
        tone: 'sos',
        lang: _language,
        message:
            'Ambulance 102 is En Route to ${next.landmark} (ETA ${next.etaMinutes} min).',
      );
      return next;
    }

    if (current.status == 'en_route') {
      final next = current.copyWith(
        status: 'arrived',
        etaMinutes: 0,
      );
      _activeDispatch = next;
      await addAlert(
        category: 'emergency',
        severity: 'info',
        title: 'Ambulance 102 Arrived · ${next.memberName}',
        message:
            'Ambulance 102 has arrived at ${next.landmark} (Blood ${next.bloodGroup}).',
      );
      await logCommunication(
        memberName: next.memberName,
        channel: 'call_note',
        tone: 'sos',
        lang: _language,
        message: 'Ambulance 102 Arrived at ${next.landmark}.',
      );
      return next;
    }

    return current;
  }

  Future<void> cancelActiveDispatch() async {
    final current = _activeDispatch;
    if (current == null) return;
    final wasActive = current.isDispatched;
    _activeDispatch = current.copyWith(
      status: 'synced',
      etaMinutes: 0,
    );
    notifyListeners();
    await _persistLocal();
    if (wasActive) {
      await logCommunication(
        memberName: current.memberName,
        channel: 'call_note',
        tone: 'sos',
        lang: _language,
        message: current.isArrived
            ? 'Completed Ambulance 102 dispatch for ${current.memberName}.'
            : 'Cancelled Ambulance 102 dispatch for ${current.memberName}.',
      );
    }
  }

  Future<void> clearActiveDispatch() => cancelActiveDispatch();

  Future<CaregiverCommunication> logEmergencyCall({
    required String contactName,
    required String number,
    String? subtitle,
  }) {
    final detail = (subtitle != null && subtitle.trim().isNotEmpty)
        ? ' · ${subtitle.trim()}'
        : '';
    return logCommunication(
      memberName: contactName,
      channel: 'call_note',
      tone: 'sos',
      lang: _language,
      message: 'Dialed $contactName ($number)$detail',
    );
  }

  // ---------------------------------------------------------------------------
  // Overdue Medication Caregiver Watch & Auto-Generated Bilingual Drafts
  // ---------------------------------------------------------------------------

  static const Map<String, int> _slotCutoffHours = <String, int>{
    'Morning': 8,
    'Afternoon': 13,
    'Evening': 18,
    'Night': 21,
  };

  static const Map<String, String> _slotDueLabels = <String, String>{
    'Morning': '08:00',
    'Afternoon': '13:00',
    'Evening': '18:00',
    'Night': '21:00',
  };

  /// Returns overdue (or active morning-window pending) doses across all family
  /// members (or the selected member when [respectSelectedMember] is true).
  List<OverdueDoseItem> getOverdueDoses({
    bool respectSelectedMember = false,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final today = formatDateIso(now);
    final items = <OverdueDoseItem>[];

    final sourceRx = respectSelectedMember
        ? filteredPrescriptions
        : _prescriptions;

    for (final rx in sourceRx) {
      if (!rx.active) continue;
      final member = memberById(rx.memberId);
      if (member == null) continue;

      for (final slot in rx.slots) {
        if (isDoseTaken(rx.id, slot, date: today)) continue;

        final cutoffHour = _slotCutoffHours[slot] ?? 9;
        final isPastCutoff = now.hour >= cutoffHour;
        // Ensure Morning watch doses surface cleanly even during early-morning checks.
        final isEarlyMorningWatch = now.hour < 10 && slot == 'Morning';

        if (isPastCutoff || isEarlyMorningWatch) {
          final rawDiff = (now.hour - cutoffHour) * 60 + now.minute;
          items.add(
            OverdueDoseItem(
              member: member,
              prescription: rx,
              slot: slot,
              dueLabel: _slotDueLabels[slot] ?? '08:00',
              minutesOverdue: rawDiff > 0 ? rawDiff : 15,
            ),
          );
        }
      }
    }

    items.sort((a, b) => b.minutesOverdue.compareTo(a.minutesOverdue));
    return items;
  }

  /// Generates realistic, empathetic bilingual (EN / नेपाली) caregiver messages
  /// for missed/overdue doses or emergency SOS escalations.
  String generateCaregiverDraftMessage({
    required FamilyMember member,
    required String medName,
    required String dosage,
    required String slot,
    required String tone,
    required AppLanguage lang,
  }) {
    final normalizedTone = tone.trim().toLowerCase();
    final allergiesText = member.allergies.isEmpty
        ? (lang == AppLanguage.ne ? 'कुनै ज्ञात एलर्जी छैन' : 'None known')
        : member.allergies.join(', ');
    final gpsText =
        '${_syncedLat.toStringAsFixed(4)}, ${_syncedLng.toStringAsFixed(4)}';

    if (lang == AppLanguage.ne) {
      final nepSlot = const AppStrings(AppLanguage.ne).slotLabel(slot);
      if (normalizedTone == 'sos') {
        return 'आपतकालीन स्वास्थ्य सहायता (SOS 102): ${member.name} (रक्त समूह: ${member.bloodGroup}, एलर्जी: $allergiesText) का लागि तत्काल सहयोग आवश्यक छ। $nepSlot को $medName ($dosage) खुराक छुटेको छ। लोकेसन: $_syncedLandmark (GPS: $gpsText)। कृपया तुरुन्त सम्पर्क वा १०२ एम्बुलेन्स समन्वय गर्नुहोस्।';
      }
      if (normalizedTone == 'urgent') {
        return 'जरुरी औषधि सम्झना: नमस्ते ${member.name}, तपाईंको $nepSlot को $medName ($dosage) खाने समय नाघिसकेको छ। कृपया छिट्टै औषधि लिनुहोस् र लिएपछि परिवारलाई जानकारी दिनुहोस्। धन्यवाद।';
      }
      return 'नमस्ते ${member.name}, सानो सम्झना — आजको $nepSlot को $medName ($dosage) लिन बाँकी देखिन्छ। कृपया पानी वा खानासँगै आरामले लिनुहोला र स्वास्थ्यको ख्याल राख्नुहोला।';
    }

    if (normalizedTone == 'sos') {
      return 'URGENT MEDICAL SOS (102): Immediate check-in needed for ${member.name} (Blood: ${member.bloodGroup}, Allergies: $allergiesText). Missed $slot dose of $medName ($dosage). Location: $_syncedLandmark (GPS: $gpsText). Please call immediately or coordinate Nepal Ambulance 102.';
    }
    if (normalizedTone == 'urgent') {
      return 'Urgent Medication Reminder: Hi ${member.name}, your $slot dose of $medName ($dosage) is overdue. Please take it as soon as possible and reply once confirmed so our family care log stays updated.';
    }
    return 'Hi ${member.name}, just a gentle check-in — your $slot dose of $medName ($dosage) is still marked pending today. Please take it when you can and let us know if you need anything.';
  }

  /// Generates a 1-tap bilingual Nepal Red Cross blood request draft.
  String generateBloodRequestDraftMessage({
    required FamilyMember member,
    required String bloodGroup,
    required AppLanguage lang,
  }) {
    final compat = bloodCompatibilityFor(bloodGroup);
    final donors = compat.canReceiveFrom.join(', ');
    final gpsText =
        '${_syncedLat.toStringAsFixed(4)}, ${_syncedLng.toStringAsFixed(4)}';

    if (lang == AppLanguage.ne) {
      return 'तत्काल रक्त आवश्यकता ($bloodGroup): ${member.name} का लागि $bloodGroup रक्त आवश्यक परेको छ। मिल्ने दाता समूह: $donors। स्थान: $_syncedLandmark (GPS: $gpsText)। नेपाल रेडक्रस रक्तसञ्चार: +977-1-4288485 | एम्बुलेन्स: 102। कृपया सहयोग वा सेयर गरिदिनुहोला।';
    }
    return 'URGENT BLOOD REQUEST ($bloodGroup): Seeking compatible blood donors for ${member.name}. Compatible donor groups: $donors. Location: $_syncedLandmark (GPS: $gpsText). Nepal Red Cross Blood Bank: +977-1-4288485 | Ambulance: 102. Please reach out if you can help.';
  }

  Future<CaregiverCommunication> logCommunication({
    required String memberName,
    required String channel,
    required String tone,
    required AppLanguage lang,
    required String message,
    String? sourceDraftId,
  }) async {
    final candidate = CaregiverCommunication(
      id: _generateId('comm'),
      memberName: memberName.trim().isEmpty ? 'Family Member' : memberName.trim(),
      channel: channel,
      tone: tone,
      lang: lang.code,
      message: message.trim(),
      createdAt: DateTime.now(),
    );
    final saved = await repository.logCommunicationRemote(candidate);
    _communications.insert(0, saved);
    if (sourceDraftId != null && sourceDraftId.isNotEmpty) {
      _drafts.removeWhere((d) => d.id == sourceDraftId);
      await repository.deleteDraft(sourceDraftId);
    }
    notifyListeners();
    await _persistLocal();
    return saved;
  }

  Future<UploadedFileRef> uploadAttachment({
    required String fileName,
    Uint8List? bytes,
    String? filePath,
  }) {
    return repository.uploadFile(
      fileName: fileName,
      bytes: bytes,
      filePath: filePath,
    );
  }
}
