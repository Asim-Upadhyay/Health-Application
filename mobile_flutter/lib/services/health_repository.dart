import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_models.dart';

const String kDefaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class UploadedFileRef {
  const UploadedFileRef({
    required this.fileName,
    this.fileUrl,
  });

  final String fileName;
  final String? fileUrl;
}

/// Hybrid FastAPI + SharedPreferences repository with seamless offline fallback.
class HealthRepository {
  HealthRepository({
    String? apiBaseUrl,
    http.Client? httpClient,
    this.enableNetwork = true,
    this.requestTimeout = const Duration(milliseconds: 2500),
  })  : apiBaseUrl = _normalizeBaseUrl(apiBaseUrl ?? kDefaultApiBaseUrl),
        _client = httpClient ?? http.Client();

  static const String _cacheKey = 'health_app_bootstrap_v1';
  static const String _languageKey = 'health_app_language_v1';
  static const String _authUserKey = 'health_app_auth_user_v1';
  static const String _tourSeenKey = 'health_app_tour_seen_v1';
  static const String _themeModeKey = 'health_app_theme_mode_v1';

  final String apiBaseUrl;
  final http.Client _client;
  final bool enableNetwork;
  final Duration requestTimeout;

  bool isOnline = false;
  DateTime? lastSyncedAt;

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _uri(String path) => Uri.parse('$apiBaseUrl$path');

  Map<String, String> get _jsonHeaders => const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  /// Loads initial data: tries FastAPI `/api/bootstrap`, falls back to
  /// SharedPreferences cache, and finally realistic seed data.
  Future<HealthBootstrapData> loadBootstrap() async {
    if (enableNetwork) {
      try {
        final response = await _client
            .get(_uri('/api/bootstrap'), headers: _jsonHeaders)
            .timeout(requestTimeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final data = HealthBootstrapData.fromJson(decoded);
            isOnline = true;
            lastSyncedAt = DateTime.now();
            await saveLocalSnapshot(data);
            return data;
          }
        }
      } catch (_) {
        isOnline = false;
      }
    }

    final cached = await loadLocalSnapshot();
    if (cached != null && cached.members.isNotEmpty) {
      return cached;
    }

    final seeded = HealthBootstrapData.seed();
    await saveLocalSnapshot(seeded);
    return seeded;
  }

  Future<HealthBootstrapData?> loadLocalSnapshot() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HealthBootstrapData.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt cache and re-seed cleanly.
    }
    return null;
  }

  Future<void> saveLocalSnapshot(HealthBootstrapData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(data.toJson()));
    } catch (_) {
      // Non-fatal in headless environments without storage plugin.
    }
  }

  Future<FamilyMember> upsertMember(
    FamilyMember member, {
    required bool isNew,
  }) async {
    if (!enableNetwork) return member;
    try {
      final response = isNew
          ? await _client
              .post(
                _uri('/api/members'),
                headers: _jsonHeaders,
                body: jsonEncode(member.toApiJson()),
              )
              .timeout(requestTimeout)
          : await _client
              .put(
                _uri('/api/members/${member.id}'),
                headers: _jsonHeaders,
                body: jsonEncode(member.toApiJson()),
              )
              .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return FamilyMember.fromJson(decoded);
        }
      }
    } catch (_) {
      isOnline = false;
    }
    return member;
  }

  Future<void> deleteMember(String memberId) async {
    if (!enableNetwork) return;
    try {
      final response = await _client
          .delete(_uri('/api/members/$memberId'), headers: _jsonHeaders)
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
      }
    } catch (_) {
      isOnline = false;
    }
  }

  Future<Prescription> upsertPrescription(
    Prescription prescription, {
    required bool isNew,
  }) async {
    if (!enableNetwork) return prescription;
    try {
      final response = isNew
          ? await _client
              .post(
                _uri('/api/prescriptions'),
                headers: _jsonHeaders,
                body: jsonEncode(prescription.toApiJson()),
              )
              .timeout(requestTimeout)
          : await _client
              .put(
                _uri('/api/prescriptions/${prescription.id}'),
                headers: _jsonHeaders,
                body: jsonEncode(prescription.toApiJson()),
              )
              .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return Prescription.fromJson(decoded);
        }
      }
    } catch (_) {
      isOnline = false;
    }
    return prescription;
  }

  Future<void> deletePrescription(String prescriptionId) async {
    if (!enableNetwork) return;
    try {
      final response = await _client
          .delete(
            _uri('/api/prescriptions/$prescriptionId'),
            headers: _jsonHeaders,
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
      }
    } catch (_) {
      isOnline = false;
    }
  }

  Future<void> toggleDose(DoseLog log) async {
    if (!enableNetwork) return;
    try {
      final response = await _client
          .post(
            _uri('/api/doses/toggle'),
            headers: _jsonHeaders,
            body: jsonEncode(log.toApiJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
      }
    } catch (_) {
      isOnline = false;
    }
  }

  Future<MedicalSummary> createSummary(MedicalSummary summary) async {
    if (!enableNetwork) return summary;
    try {
      final response = await _client
          .post(
            _uri('/api/summaries'),
            headers: _jsonHeaders,
            body: jsonEncode(summary.toApiJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return MedicalSummary.fromJson(decoded);
        }
      }
    } catch (_) {
      isOnline = false;
    }
    return summary;
  }

  Future<void> deleteSummary(String summaryId) async {
    if (!enableNetwork) return;
    try {
      final response = await _client
          .delete(_uri('/api/summaries/$summaryId'), headers: _jsonHeaders)
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
      }
    } catch (_) {
      isOnline = false;
    }
  }

  Future<HealthDraft> upsertDraft(
    HealthDraft draft, {
    required bool isNew,
  }) async {
    if (!enableNetwork) return draft;
    try {
      final response = isNew
          ? await _client
              .post(
                _uri('/api/drafts'),
                headers: _jsonHeaders,
                body: jsonEncode(draft.toApiJson()),
              )
              .timeout(requestTimeout)
          : await _client
              .put(
                _uri('/api/drafts/${draft.id}'),
                headers: _jsonHeaders,
                body: jsonEncode(draft.toApiJson()),
              )
              .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return HealthDraft.fromJson(decoded);
        }
      }
    } catch (_) {
      isOnline = false;
    }
    return draft;
  }

  Future<void> deleteDraft(String draftId) async {
    if (!enableNetwork) return;
    try {
      final response = await _client
          .delete(_uri('/api/drafts/$draftId'), headers: _jsonHeaders)
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
      }
    } catch (_) {
      isOnline = false;
    }
  }

  /// Attempts server-side draft publish via `/api/drafts/{id}/publish`.
  /// Returns the decoded JSON response if online, or `null` to signal local publish.
  Future<Map<String, dynamic>?> publishDraftRemote(String draftId) async {
    if (!enableNetwork) return null;
    try {
      final response = await _client
          .post(
            _uri('/api/drafts/$draftId/publish'),
            headers: _jsonHeaders,
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  /// Uploads an attachment to `/api/files` when online; otherwise preserves local filename.
  Future<UploadedFileRef> uploadFile({
    required String fileName,
    Uint8List? bytes,
    String? filePath,
  }) async {
    if (enableNetwork && (bytes != null || filePath != null)) {
      try {
        final request = http.MultipartRequest('POST', _uri('/api/files'));
        if (bytes != null) {
          request.files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: fileName),
          );
        } else if (filePath != null) {
          request.files.add(
            await http.MultipartFile.fromPath('file', filePath, filename: fileName),
          );
        }
        final streamed = await request.send().timeout(requestTimeout);
        final response = await http.Response.fromStream(streamed);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          isOnline = true;
          lastSyncedAt = DateTime.now();
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final name =
                (decoded['filename'] ?? decoded['file_name'] ?? fileName)
                    .toString();
            final rawUrl = (decoded['url'] ?? decoded['file_url'])?.toString();
            final resolvedUrl = rawUrl == null
                ? null
                : rawUrl.startsWith('http')
                    ? rawUrl
                    : '$apiBaseUrl$rawUrl';
            return UploadedFileRef(fileName: name, fileUrl: resolvedUrl);
          }
        }
      } catch (_) {
        isOnline = false;
      }
    }
    return UploadedFileRef(fileName: fileName);
  }

  Future<String?> loadLanguageCode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_languageKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLanguageCode(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, code);
    } catch (_) {
      // Non-fatal if storage unavailable.
    }
  }

  Future<AuthUser?> loadAuthUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_authUserKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final user = AuthUser.fromJson(decoded);
        if (user.name.isNotEmpty && user.phone.isNotEmpty) {
          return user;
        }
      }
    } catch (_) {
      // Ignore corrupt cached auth user.
    }
    return null;
  }

  Future<void> saveAuthUser(AuthUser? user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (user == null) {
        await prefs.remove(_authUserKey);
      } else {
        await prefs.setString(_authUserKey, jsonEncode(user.toJson()));
      }
    } catch (_) {
      // Non-fatal if storage unavailable.
    }
  }

  Future<bool?> loadTourSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey(_tourSeenKey)) return null;
      return prefs.getBool(_tourSeenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTourSeen(bool seen) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_tourSeenKey, seen);
    } catch (_) {
      // Non-fatal if storage unavailable.
    }
  }

  Future<String?> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_themeModeKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveThemeMode(String mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, mode);
    } catch (_) {
      // Non-fatal if storage unavailable.
    }
  }

  Future<HealthVital> createVital(HealthVital vital) async {
    if (!enableNetwork) return vital;
    try {
      final response = await _client
          .post(
            _uri('/api/vitals'),
            headers: _jsonHeaders,
            body: jsonEncode(vital.toJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return HealthVital.fromJson(decoded);
        }
      }
    } catch (_) {
      // Offline-first: keep local reading seamlessly.
    }
    return vital;
  }

  /// Syncs Name + Phone authentication with FastAPI `POST /api/auth/login` when online,
  /// seamlessly falling back to local offline session persistence.
  Future<AuthUser> loginUser({
    required String name,
    required String phone,
    required String language,
  }) async {
    final fallback = AuthUser(
      name: name.trim(),
      phone: phone.trim(),
      provider: 'phone',
      signedInAt: DateTime.now().toIso8601String(),
    );

    if (enableNetwork) {
      try {
        final response = await _client
            .post(
              _uri('/api/auth/login'),
              headers: _jsonHeaders,
              body: jsonEncode(<String, dynamic>{
                'name': fallback.name,
                'phone': fallback.phone,
                'language': language,
              }),
            )
            .timeout(requestTimeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          isOnline = true;
          lastSyncedAt = DateTime.now();
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final rawUser = decoded['user'] is Map
                ? Map<String, dynamic>.from(decoded['user'] as Map)
                : decoded;
            final parsed = AuthUser.fromJson(rawUser);
            if (parsed.name.isNotEmpty && parsed.phone.isNotEmpty) {
              await saveAuthUser(parsed);
              return parsed;
            }
          }
        }
      } catch (_) {
        isOnline = false;
      }
    }

    await saveAuthUser(fallback);
    return fallback;
  }

  /// Syncs an alert to FastAPI `/api/alerts` when online; falls back to local state.
  Future<AppAlert> createAlertRemote(AppAlert alert) async {
    if (!enableNetwork) return alert;
    try {
      final response = await _client
          .post(
            _uri('/api/alerts'),
            headers: _jsonHeaders,
            body: jsonEncode(alert.toJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return AppAlert.fromJson(decoded);
        }
      }
    } catch (_) {
      // Offline-first fallback: retain local alert seamlessly.
    }
    return alert;
  }

  /// Syncs an Ambulance 102 dispatch to FastAPI `/api/emergency/dispatch` when online.
  Future<AmbulanceDispatch> dispatchAmbulanceRemote(
    AmbulanceDispatch dispatch,
  ) async {
    if (!enableNetwork) return dispatch;
    try {
      final response = await _client
          .post(
            _uri('/api/emergency/dispatch'),
            headers: _jsonHeaders,
            body: jsonEncode(dispatch.toJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return AmbulanceDispatch.fromJson(decoded);
        }
      }
    } catch (_) {
      // Offline-first fallback: retain local dispatch seamlessly.
    }
    return dispatch;
  }

  /// Syncs a caregiver communication log to FastAPI `/api/communications` when online.
  Future<CaregiverCommunication> logCommunicationRemote(
    CaregiverCommunication comm,
  ) async {
    if (!enableNetwork) return comm;
    try {
      final response = await _client
          .post(
            _uri('/api/communications'),
            headers: _jsonHeaders,
            body: jsonEncode(comm.toJson()),
          )
          .timeout(requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        isOnline = true;
        lastSyncedAt = DateTime.now();
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return CaregiverCommunication.fromJson(decoded);
        }
      }
    } catch (_) {
      // Offline-first fallback: retain local log seamlessly.
    }
    return comm;
  }
}

