// Core domain models for Health App with resilient JSON serialization
// aligned with the FastAPI Pydantic v2 backend and local SharedPreferences cache.

const List<String> kDoseSlots = <String>[
  'Morning',
  'Afternoon',
  'Evening',
  'Night',
];

const List<String> kSummaryCategories = <String>[
  'Lab',
  'Discharge',
  'Prescription',
  'Visit',
];

const List<String> kBloodGroups = <String>[
  'O+',
  'O-',
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
];

/// Nepal emergency hotline or hospital directory entry.
class NepalEmergencyContact {
  const NepalEmergencyContact({
    required this.id,
    required this.nameEn,
    required this.nameNe,
    required this.number,
    required this.category,
    required this.subtitleEn,
    required this.subtitleNe,
    this.isQuickDial = false,
  });

  final String id;
  final String nameEn;
  final String nameNe;
  final String number;
  final String category;
  final String subtitleEn;
  final String subtitleNe;
  final bool isQuickDial;
}

/// Verified Nepal emergency hotlines & major Kathmandu Valley hospitals.
/// HAMS Hospital (Dhumbarahi, Kathmandu) is featured prominently at #1.
const List<NepalEmergencyContact> kNepalEmergencyContacts =
    <NepalEmergencyContact>[
  NepalEmergencyContact(
    id: 'hosp_hams_er',
    nameEn: 'HAMS Hospital 24/7 ER',
    nameNe: 'ह्याम्स अस्पताल २४/७ आकस्मिक',
    number: '+977-1-4377404',
    category: 'hospital',
    subtitleEn: 'Dhumbarahi, Kathmandu · 24/7 Emergency & Trauma',
    subtitleNe: 'धुम्बाराही, काठमाडौं · २४ घण्टा आकस्मिक तथा ट्रमा',
  ),
  NepalEmergencyContact(
    id: 'hosp_hams_ambulance',
    nameEn: 'HAMS 24/7 Road Ambulance',
    nameNe: 'ह्याम्स २४/७ रोड एम्बुलेन्स',
    number: '+977-9801904640',
    category: 'ambulance',
    subtitleEn: 'Dhumbarahi, Kathmandu · 24/7 Road Ambulance',
    subtitleNe: 'धुम्बाराही, काठमाडौं · २४ घण्टा रोड एम्बुलेन्स',
  ),
  NepalEmergencyContact(
    id: 'hosp_hams_heli',
    nameEn: 'HAMS 24/7 Heli Rescue',
    nameNe: 'ह्याम्स २४/७ हेलि रेस्क्यु',
    number: '+977-9801904643',
    category: 'heli_rescue',
    subtitleEn: 'Dhumbarahi, Kathmandu · 24/7 Helicopter Rescue',
    subtitleNe: 'धुम्बाराही, काठमाडौं · २४ घण्टा हेलिकप्टर उद्धार',
  ),
  NepalEmergencyContact(
    id: 'np_102',
    nameEn: 'Ambulance',
    nameNe: 'एम्बुलेन्स',
    number: '102',
    category: 'ambulance',
    subtitleEn: 'Nepal Ambulance Service',
    subtitleNe: 'नेपाल एम्बुलेन्स सेवा',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'np_100',
    nameEn: 'Police',
    nameNe: 'नेपाल प्रहरी',
    number: '100',
    category: 'police',
    subtitleEn: 'Emergency Police Control',
    subtitleNe: 'आपतकालीन प्रहरी कन्ट्रोल',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'np_101',
    nameEn: 'Fire Brigade',
    nameNe: 'दमकल सेवा',
    number: '101',
    category: 'fire',
    subtitleEn: 'Fire & Rescue Response',
    subtitleNe: 'अग्नि नियन्त्रण तथा उद्धार',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'np_103',
    nameEn: 'Traffic Police',
    nameNe: 'ट्राफिक प्रहरी',
    number: '103',
    category: 'traffic',
    subtitleEn: 'Road & Accident Assistance',
    subtitleNe: 'सडक तथा दुर्घटना सहायता',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'np_1115',
    nameEn: 'Hello Swasthya',
    nameNe: 'हेलो स्वास्थ्य',
    number: '1115',
    category: 'health',
    subtitleEn: 'MoHP National Health Line',
    subtitleNe: 'राष्ट्रिय स्वास्थ्य परामर्श',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'np_redcross_blood',
    nameEn: 'Red Cross Blood',
    nameNe: 'रेडक्रस रक्तसञ्चार',
    number: '+977-1-4288485',
    category: 'blood_bank',
    subtitleEn: 'Central Blood Bank, Soaltee',
    subtitleNe: 'केन्द्रीय रक्तसञ्चार, सोल्टीमोड',
    isQuickDial: true,
  ),
  NepalEmergencyContact(
    id: 'hosp_tuth',
    nameEn: 'TU Teaching Hospital (TUTH)',
    nameNe: 'त्रि.वि. शिक्षण अस्पताल (महाराजगञ्ज)',
    number: '+977-1-4412303',
    category: 'hospital',
    subtitleEn: 'Maharajgunj, Kathmandu · 24/7 ER',
    subtitleNe: 'महाराजगञ्ज, काठमाडौं · २४ घण्टा आकस्मिक',
  ),
  NepalEmergencyContact(
    id: 'hosp_bir',
    nameEn: 'Bir Hospital Emergency',
    nameNe: 'वीर अस्पताल आकस्मिक',
    number: '+977-1-4221119',
    category: 'hospital',
    subtitleEn: 'Mahaboudha, Kathmandu · Trauma & ER',
    subtitleNe: 'महाबौद्ध, काठमाडौं · ट्रमा तथा आकस्मिक',
  ),
  NepalEmergencyContact(
    id: 'hosp_patan',
    nameEn: 'Patan Hospital',
    nameNe: 'पाटन अस्पताल',
    number: '+977-1-5522295',
    category: 'hospital',
    subtitleEn: 'Lagankhel, Lalitpur · 24/7 ER',
    subtitleNe: 'लगनखेल, ललितपुर · २४ घण्टा आकस्मिक',
  ),
  NepalEmergencyContact(
    id: 'hosp_norvic',
    nameEn: 'Norvic International Hospital',
    nameNe: 'नर्भिक इन्टरनेशनल अस्पताल',
    number: '+977-1-5970032',
    category: 'hospital',
    subtitleEn: 'Thapathali, Kathmandu · Cardiac & ER',
    subtitleNe: 'थापाथली, काठमाडौं · मुटु तथा आकस्मिक',
  ),
  NepalEmergencyContact(
    id: 'hosp_grande',
    nameEn: 'Grande International Hospital',
    nameNe: 'ग्रान्डी इन्टरनेशनल अस्पताल',
    number: '+977-1-5159266',
    category: 'hospital',
    subtitleEn: 'Dhapasi, Kathmandu · Multi-specialty ER',
    subtitleNe: 'धापासी, काठमाडौं · बहु-विशेषज्ञ आकस्मिक',
  ),
  NepalEmergencyContact(
    id: 'hosp_gangalal',
    nameEn: 'Shahid Gangalal Heart Centre',
    nameNe: 'शहिद गंगालाल राष्ट्रिय हृदय केन्द्र',
    number: '+977-1-4371322',
    category: 'hospital',
    subtitleEn: 'Bansbari, Kathmandu · Cardiac Emergency',
    subtitleNe: 'बाँसबारी, काठमाडौं · आकस्मिक मुटु सेवा',
  ),
];

/// Clinically verified ABO/Rh blood group transfusion compatibility info.
class BloodCompatibility {
  const BloodCompatibility({
    required this.bloodGroup,
    required this.canReceiveFrom,
    required this.canDonateTo,
  });

  final String bloodGroup;
  final List<String> canReceiveFrom;
  final List<String> canDonateTo;
}

const Map<String, BloodCompatibility> kBloodGroupCompatibility =
    <String, BloodCompatibility>{
  'O-': BloodCompatibility(
    bloodGroup: 'O-',
    canReceiveFrom: <String>['O-'],
    canDonateTo: <String>['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
  ),
  'O+': BloodCompatibility(
    bloodGroup: 'O+',
    canReceiveFrom: <String>['O-', 'O+'],
    canDonateTo: <String>['O+', 'A+', 'B+', 'AB+'],
  ),
  'A-': BloodCompatibility(
    bloodGroup: 'A-',
    canReceiveFrom: <String>['O-', 'A-'],
    canDonateTo: <String>['A-', 'A+', 'AB-', 'AB+'],
  ),
  'A+': BloodCompatibility(
    bloodGroup: 'A+',
    canReceiveFrom: <String>['O-', 'O+', 'A-', 'A+'],
    canDonateTo: <String>['A+', 'AB+'],
  ),
  'B-': BloodCompatibility(
    bloodGroup: 'B-',
    canReceiveFrom: <String>['O-', 'B-'],
    canDonateTo: <String>['B-', 'B+', 'AB-', 'AB+'],
  ),
  'B+': BloodCompatibility(
    bloodGroup: 'B+',
    canReceiveFrom: <String>['O-', 'O+', 'B-', 'B+'],
    canDonateTo: <String>['B+', 'AB+'],
  ),
  'AB-': BloodCompatibility(
    bloodGroup: 'AB-',
    canReceiveFrom: <String>['O-', 'A-', 'B-', 'AB-'],
    canDonateTo: <String>['AB-', 'AB+'],
  ),
  'AB+': BloodCompatibility(
    bloodGroup: 'AB+',
    canReceiveFrom: <String>['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
    canDonateTo: <String>['AB+'],
  ),
};

String formatDateIso(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String todayIso() => formatDateIso(DateTime.now());

String _normalizeSlot(String raw) {
  final lower = raw.trim().toLowerCase();
  if (lower.startsWith('morn')) return 'Morning';
  if (lower.startsWith('after') || lower.startsWith('noon')) return 'Afternoon';
  if (lower.startsWith('even')) return 'Evening';
  if (lower.startsWith('night') || lower.startsWith('bed')) return 'Night';
  return raw.trim();
}

String slotToApiWire(String slot) => _normalizeSlot(slot).toLowerCase();

String? _firstFileName(Map<String, dynamic> json) {
  final direct =
      json['attachment_name'] ?? json['attachmentName'] ?? json['file_name'];
  if (direct != null && direct.toString().isNotEmpty) return direct.toString();
  final files = json['files'];
  if (files is List && files.isNotEmpty && files.first is Map) {
    final first = files.first as Map;
    final name = first['name'] ?? first['filename'];
    if (name != null && name.toString().isNotEmpty) return name.toString();
  }
  return null;
}

String? _firstFileUrl(Map<String, dynamic> json) {
  final direct =
      json['attachment_url'] ?? json['attachmentUrl'] ?? json['file_url'];
  if (direct != null && direct.toString().isNotEmpty) return direct.toString();
  final files = json['files'];
  if (files is List && files.isNotEmpty && files.first is Map) {
    final first = files.first as Map;
    final url = first['url'];
    if (url != null && url.toString().isNotEmpty) return url.toString();
  }
  return null;
}

class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.bloodGroup = 'O+',
    this.allergies = const <String>[],
    this.notes = '',
    this.phone = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
  });

  final String id;
  final String name;
  final String relation;
  final String bloodGroup;
  final List<String> allergies;
  final String notes;
  final String phone;
  final String emergencyContactName;
  final String emergencyContactPhone;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  FamilyMember copyWith({
    String? id,
    String? name,
    String? relation,
    String? bloodGroup,
    List<String>? allergies,
    String? notes,
    String? phone,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) {
    return FamilyMember(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      notes: notes ?? this.notes,
      phone: phone ?? this.phone,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
    );
  }

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    final rawAllergies = json['allergies'];
    List<String> parsedAllergies = const <String>[];
    if (rawAllergies is List) {
      parsedAllergies = rawAllergies
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (rawAllergies is String && rawAllergies.trim().isNotEmpty) {
      parsedAllergies = rawAllergies
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final rawBlood =
        (json['blood_group'] ?? json['bloodGroup'] ?? '').toString().trim();

    return FamilyMember(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Member').toString(),
      relation:
          (json['relation'] ?? json['relationship'] ?? 'Family').toString(),
      bloodGroup: rawBlood.isEmpty ? 'O+' : rawBlood,
      allergies: parsedAllergies,
      notes: (json['notes'] ?? '').toString(),
      phone: (json['phone'] ?? json['phone_number'] ?? '').toString().trim(),
      emergencyContactName: (json['emergency_contact_name'] ??
              json['emergencyContactName'] ??
              '')
          .toString()
          .trim(),
      emergencyContactPhone: (json['emergency_contact_phone'] ??
              json['emergencyContactPhone'] ??
              '')
          .toString()
          .trim(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'relation': relation,
        'blood_group': bloodGroup,
        'allergies': allergies,
        'notes': notes,
        if (phone.isNotEmpty) 'phone': phone,
        if (emergencyContactName.isNotEmpty)
          'emergency_contact_name': emergencyContactName,
        if (emergencyContactPhone.isNotEmpty)
          'emergency_contact_phone': emergencyContactPhone,
      };

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'name': name,
        'relation': relation,
        'blood_group': bloodGroup,
        'allergies': allergies,
        'notes': notes,
        if (phone.isNotEmpty) 'phone': phone,
        if (emergencyContactName.isNotEmpty)
          'emergency_contact_name': emergencyContactName,
        if (emergencyContactPhone.isNotEmpty)
          'emergency_contact_phone': emergencyContactPhone,
      };
}

class Prescription {
  const Prescription({
    required this.id,
    required this.memberId,
    required this.name,
    required this.dosage,
    required this.slots,
    this.frequency = 'Daily',
    this.prescribedBy = '',
    this.instructions = '',
    this.startDate = '',
    this.active = true,
    this.supplyDays = 30,
    this.refillThreshold = 7,
    this.attachmentName,
    this.attachmentUrl,
  });

  final String id;
  final String memberId;
  final String name;
  final String dosage;
  final List<String> slots;
  final String frequency;
  final String prescribedBy;
  final String instructions;
  final String startDate;
  final bool active;
  final int supplyDays;
  final int refillThreshold;
  final String? attachmentName;
  final String? attachmentUrl;

  bool get isLowSupply => supplyDays <= refillThreshold;

  Prescription copyWith({
    String? id,
    String? memberId,
    String? name,
    String? dosage,
    List<String>? slots,
    String? frequency,
    String? prescribedBy,
    String? instructions,
    String? startDate,
    bool? active,
    int? supplyDays,
    int? refillThreshold,
    String? attachmentName,
    String? attachmentUrl,
  }) {
    return Prescription(
      id: id ?? this.id,
      memberId: memberId ?? this.memberId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      slots: slots ?? this.slots,
      frequency: frequency ?? this.frequency,
      prescribedBy: prescribedBy ?? this.prescribedBy,
      instructions: instructions ?? this.instructions,
      startDate: startDate ?? this.startDate,
      active: active ?? this.active,
      supplyDays: supplyDays ?? this.supplyDays,
      refillThreshold: refillThreshold ?? this.refillThreshold,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
    );
  }

  factory Prescription.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'] ?? json['schedule_slots'] ?? json['times'];
    List<String> parsedSlots = const <String>['Morning'];
    if (rawSlots is List && rawSlots.isNotEmpty) {
      parsedSlots = rawSlots
          .map((e) => _normalizeSlot(e.toString()))
          .where((e) => kDoseSlots.contains(e))
          .toSet()
          .toList();
      if (parsedSlots.isEmpty) parsedSlots = const <String>['Morning'];
    } else if (rawSlots is String && rawSlots.trim().isNotEmpty) {
      parsedSlots = rawSlots
          .split(',')
          .map((e) => _normalizeSlot(e.trim()))
          .where((e) => kDoseSlots.contains(e))
          .toSet()
          .toList();
      if (parsedSlots.isEmpty) parsedSlots = const <String>['Morning'];
    }

    final instructionsRaw = json['instructions'] ??
        (json['meal_rule'] != null && json['meal_rule'].toString().isNotEmpty
            ? json['meal_rule']
            : json['notes']) ??
        '';

    final rawSupply = json['supply_days'] ?? json['supplyDays'];
    final parsedSupply = rawSupply is num
        ? rawSupply.toInt()
        : int.tryParse(rawSupply?.toString() ?? '') ?? 30;

    final rawThreshold = json['refill_threshold'] ?? json['refillThreshold'];
    final parsedThreshold = rawThreshold is num
        ? rawThreshold.toInt()
        : int.tryParse(rawThreshold?.toString() ?? '') ?? 7;

    return Prescription(
      id: (json['id'] ?? '').toString(),
      memberId: (json['member_id'] ?? json['memberId'] ?? '').toString(),
      name: (json['name'] ?? json['medicine_name'] ?? '').toString(),
      dosage: (json['dosage'] ?? json['dose'] ?? '').toString(),
      slots: parsedSlots,
      frequency: (json['frequency'] ?? 'Daily').toString(),
      prescribedBy:
          (json['doctor'] ?? json['prescribed_by'] ?? json['prescribedBy'] ?? '')
              .toString(),
      instructions: instructionsRaw.toString(),
      startDate:
          (json['start_date'] ?? json['startDate'] ?? todayIso()).toString(),
      active: json['active'] is bool
          ? json['active'] as bool
          : (json['status'] != 'paused'),
      supplyDays: parsedSupply < 0 ? 0 : parsedSupply,
      refillThreshold: parsedThreshold < 0 ? 7 : parsedThreshold,
      attachmentName: _firstFileName(json),
      attachmentUrl: _firstFileUrl(json),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'member_id': memberId,
        'name': name,
        'dosage': dosage,
        'slots': slots,
        'frequency': frequency,
        'doctor': prescribedBy,
        'instructions': instructions,
        'start_date': startDate,
        'active': active,
        'supply_days': supplyDays,
        'refill_threshold': refillThreshold,
        if (attachmentName != null && attachmentName!.isNotEmpty)
          'attachment_name': attachmentName,
        if (attachmentUrl != null && attachmentUrl!.isNotEmpty)
          'attachment_url': attachmentUrl,
      };

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'member_id': memberId,
        'name': name,
        'dosage': dosage,
        'slots': slots.map(slotToApiWire).toList(),
        'meal_rule': instructions,
        'doctor': prescribedBy,
        'notes': instructions,
        'active': active,
        'supply_days': supplyDays,
        'refill_threshold': refillThreshold,
      };
}

class DoseLog {
  const DoseLog({
    required this.prescriptionId,
    required this.slot,
    required this.date,
    required this.taken,
    this.takenAt,
  });

  final String prescriptionId;
  final String slot;
  final String date;
  final bool taken;
  final String? takenAt;

  String get key => '${prescriptionId}_${slot}_$date';

  factory DoseLog.fromJson(Map<String, dynamic> json) {
    return DoseLog(
      prescriptionId:
          (json['prescription_id'] ?? json['prescriptionId'] ?? '').toString(),
      slot: _normalizeSlot((json['slot'] ?? 'Morning').toString()),
      date: (json['date'] ?? json['dose_date'] ?? todayIso()).toString(),
      taken: json['taken'] is bool ? json['taken'] as bool : true,
      takenAt: (json['taken_at'] ?? json['takenAt'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'prescription_id': prescriptionId,
        'slot': slot,
        'date': date,
        'taken': taken,
        if (takenAt != null) 'taken_at': takenAt,
      };

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'date': date,
        'prescription_id': prescriptionId,
        'slot': slotToApiWire(slot),
        'taken': taken,
      };
}

class MedicalSummary {
  const MedicalSummary({
    required this.id,
    required this.memberId,
    required this.title,
    required this.category,
    required this.date,
    this.doctorOrFacility = '',
    this.keyFindings = '',
    this.notes = '',
    this.attachmentName,
    this.attachmentUrl,
  });

  final String id;
  final String memberId;
  final String title;
  final String category;
  final String date;
  final String doctorOrFacility;
  final String keyFindings;
  final String notes;
  final String? attachmentName;
  final String? attachmentUrl;

  factory MedicalSummary.fromJson(Map<String, dynamic> json) {
    final notesStr = (json['notes'] ?? '').toString();
    final findingsStr =
        (json['key_findings'] ?? json['keyFindings'] ?? json['summary'] ?? '')
            .toString();

    return MedicalSummary(
      id: (json['id'] ?? '').toString(),
      memberId: (json['member_id'] ?? json['memberId'] ?? '').toString(),
      title: (json['title'] ?? 'Medical Report').toString(),
      category: _normalizeCategory((json['category'] ?? 'Lab').toString()),
      date: (json['date'] ?? json['report_date'] ?? todayIso()).toString(),
      doctorOrFacility: (json['provider'] ??
              json['doctor_or_facility'] ??
              json['doctorOrFacility'] ??
              json['hospital'] ??
              '')
          .toString(),
      keyFindings: findingsStr.isNotEmpty ? findingsStr : notesStr,
      notes: findingsStr.isNotEmpty ? notesStr : '',
      attachmentName: _firstFileName(json),
      attachmentUrl: _firstFileUrl(json),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'member_id': memberId,
        'title': title,
        'category': category,
        'date': date,
        'provider': doctorOrFacility,
        'key_findings': keyFindings,
        'notes': notes,
        if (attachmentName != null && attachmentName!.isNotEmpty)
          'attachment_name': attachmentName,
        if (attachmentUrl != null && attachmentUrl!.isNotEmpty)
          'attachment_url': attachmentUrl,
      };

  Map<String, dynamic> toApiJson() {
    final combinedNotes = <String>[
      if (keyFindings.trim().isNotEmpty) keyFindings.trim(),
      if (notes.trim().isNotEmpty) notes.trim(),
    ].join('\n\n');
    return <String, dynamic>{
      'member_id': memberId,
      'title': title,
      'category': category,
      'date': date,
      'provider': doctorOrFacility,
      'notes': combinedNotes,
    };
  }
}

String _normalizeCategory(String raw) {
  final lower = raw.trim().toLowerCase();
  if (lower.contains('lab')) return 'Lab';
  if (lower.contains('disch')) return 'Discharge';
  if (lower.contains('presc') || lower.contains('rx')) return 'Prescription';
  if (lower.contains('visit') || lower.contains('consult')) return 'Visit';
  return kSummaryCategories.contains(raw) ? raw : 'Lab';
}

enum DraftKind {
  prescription,
  summary,
  message,
  sos;

  String get wireValue => name;

  String get displayLabel {
    switch (this) {
      case DraftKind.prescription:
        return 'Prescription Draft';
      case DraftKind.summary:
        return 'Summary Draft';
      case DraftKind.message:
        return 'Caregiver Message';
      case DraftKind.sos:
        return 'SOS / Blood Draft';
    }
  }

  static DraftKind fromWire(String? value) {
    final lower = (value ?? '').trim().toLowerCase();
    if (lower.contains('sum') || lower.contains('report')) {
      return DraftKind.summary;
    }
    if (lower == 'sos' || lower.contains('emergency') || lower.contains('blood')) {
      return DraftKind.sos;
    }
    if (lower.contains('msg') || lower.contains('message') || lower.contains('care')) {
      return DraftKind.message;
    }
    return DraftKind.prescription;
  }
}

class HealthDraft {
  const HealthDraft({
    required this.id,
    required this.kind,
    required this.memberId,
    required this.title,
    required this.payload,
    required this.updatedAt,
  });

  final String id;
  final DraftKind kind;
  final String memberId;
  final String title;
  final Map<String, dynamic> payload;
  final DateTime updatedAt;

  HealthDraft copyWith({
    String? id,
    DraftKind? kind,
    String? memberId,
    String? title,
    Map<String, dynamic>? payload,
    DateTime? updatedAt,
  }) {
    return HealthDraft(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      memberId: memberId ?? this.memberId,
      title: title ?? this.title,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory HealthDraft.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'] ?? json['data'];
    final payloadMap = rawPayload is Map<String, dynamic>
        ? Map<String, dynamic>.from(rawPayload)
        : rawPayload is Map
            ? rawPayload.map((k, v) => MapEntry(k.toString(), v))
            : <String, dynamic>{};

    final rawTime =
        (json['updated_at'] ?? json['updatedAt'] ?? json['created_at'])
            ?.toString();
    final parsedTime = rawTime != null
        ? DateTime.tryParse(rawTime) ?? DateTime.now()
        : DateTime.now();

    final kind = DraftKind.fromWire(
      (json['kind'] ?? json['draft_type'] ?? json['type'])?.toString(),
    );

    final inferredTitle = (json['title'] ??
            payloadMap['name'] ??
            payloadMap['title'] ??
            kind.displayLabel)
        .toString();

    return HealthDraft(
      id: (json['id'] ?? '').toString(),
      kind: kind,
      memberId: (json['member_id'] ??
              json['memberId'] ??
              payloadMap['member_id'] ??
              payloadMap['memberId'] ??
              '')
          .toString(),
      title: inferredTitle.trim().isEmpty ? kind.displayLabel : inferredTitle,
      payload: payloadMap,
      updatedAt: parsedTime,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'kind': kind.wireValue,
        'member_id': memberId,
        'title': title,
        'payload': payload,
        'updated_at': updatedAt.toIso8601String(),
      };

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'kind': kind.wireValue,
        'member_id': memberId.isEmpty ? null : memberId,
        'title': title,
        'payload': payload,
      };
}

/// Supported daily health vital categories.
enum VitalType {
  bloodPressure,
  bloodSugar,
  heartRate,
  spo2;

  String get wireValue {
    switch (this) {
      case VitalType.bloodPressure:
        return 'blood_pressure';
      case VitalType.bloodSugar:
        return 'blood_sugar';
      case VitalType.heartRate:
        return 'heart_rate';
      case VitalType.spo2:
        return 'spo2';
    }
  }

  String get defaultUnit {
    switch (this) {
      case VitalType.bloodPressure:
        return 'mmHg';
      case VitalType.bloodSugar:
        return 'mg/dL';
      case VitalType.heartRate:
        return 'bpm';
      case VitalType.spo2:
        return '%';
    }
  }

  String get samplePlaceholder {
    switch (this) {
      case VitalType.bloodPressure:
        return '120/78';
      case VitalType.bloodSugar:
        return '98';
      case VitalType.heartRate:
        return '72';
      case VitalType.spo2:
        return '98';
    }
  }

  static VitalType fromWire(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    if (lower.contains('sugar') || lower.contains('glucose')) {
      return VitalType.bloodSugar;
    }
    if (lower.contains('heart') || lower.contains('pulse') || lower == 'hr') {
      return VitalType.heartRate;
    }
    if (lower.contains('spo2') || lower.contains('oxygen')) {
      return VitalType.spo2;
    }
    return VitalType.bloodPressure;
  }
}

enum VitalStatus { normal, elevated, attention }

/// Individual health vital reading logged for a family member.
class HealthVital {
  const HealthVital({
    required this.id,
    required this.memberId,
    required this.type,
    required this.value,
    required this.unit,
    required this.recordedAt,
    this.notes = '',
  });

  final String id;
  final String memberId;
  final VitalType type;
  final String value;
  final String unit;
  final DateTime recordedAt;
  final String notes;

  VitalStatus get status {
    final trimmed = value.trim();
    switch (type) {
      case VitalType.bloodPressure:
        final parts = trimmed.split('/');
        if (parts.length == 2) {
          final sys = int.tryParse(parts[0].trim());
          final dia = int.tryParse(parts[1].trim());
          if (sys != null && dia != null) {
            if (sys < 130 && dia < 85 && sys >= 90 && dia >= 60) {
              return VitalStatus.normal;
            }
            if (sys < 140 && dia < 90) {
              return VitalStatus.elevated;
            }
            return VitalStatus.attention;
          }
        }
        return VitalStatus.normal;
      case VitalType.bloodSugar:
        final v = double.tryParse(trimmed);
        if (v == null) return VitalStatus.normal;
        if (v >= 70 && v <= 140) return VitalStatus.normal;
        if (v > 140 && v <= 180) return VitalStatus.elevated;
        return VitalStatus.attention;
      case VitalType.heartRate:
        final v = int.tryParse(trimmed);
        if (v == null) return VitalStatus.normal;
        if (v >= 60 && v <= 100) return VitalStatus.normal;
        if ((v >= 50 && v < 60) || (v > 100 && v <= 115)) {
          return VitalStatus.elevated;
        }
        return VitalStatus.attention;
      case VitalType.spo2:
        final v = int.tryParse(trimmed);
        if (v == null) return VitalStatus.normal;
        if (v >= 95) return VitalStatus.normal;
        if (v >= 92) return VitalStatus.elevated;
        return VitalStatus.attention;
    }
  }

  factory HealthVital.fromJson(Map<String, dynamic> json) {
    final type = VitalType.fromWire(
      (json['type'] ?? json['vital_type'])?.toString(),
    );
    final rawTime =
        (json['recorded_at'] ?? json['recordedAt'] ?? json['created_at'])
            ?.toString();
    return HealthVital(
      id: (json['id'] ?? '').toString(),
      memberId: (json['member_id'] ?? json['memberId'] ?? '').toString(),
      type: type,
      value: (json['value'] ?? '').toString(),
      unit: (json['unit'] ?? type.defaultUnit).toString(),
      recordedAt: rawTime != null
          ? DateTime.tryParse(rawTime) ?? DateTime.now()
          : DateTime.now(),
      notes: (json['notes'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'member_id': memberId,
        'type': type.wireValue,
        'value': value,
        'unit': unit,
        'recorded_at': recordedAt.toIso8601String(),
        'notes': notes,
      };
}

/// Clinical, medication, or emergency notification alert.
class AppAlert {
  const AppAlert({
    required this.id,
    required this.category,
    required this.severity,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.memberId,
  });

  final String id;
  final String category; // 'medication', 'emergency', 'vitals', 'system'
  final String severity; // 'critical', 'warning', 'info'
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? memberId;

  AppAlert copyWith({
    String? id,
    String? category,
    String? severity,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    String? memberId,
  }) {
    return AppAlert(
      id: id ?? this.id,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      memberId: memberId ?? this.memberId,
    );
  }

  factory AppAlert.fromJson(Map<String, dynamic> json) {
    final rawTime =
        (json['created_at'] ?? json['createdAt'])?.toString();
    return AppAlert(
      id: (json['id'] ?? '').toString(),
      category: (json['category'] ?? 'system').toString(),
      severity: (json['severity'] ?? 'info').toString(),
      title: (json['title'] ?? 'Health Alert').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: json['is_read'] is bool
          ? json['is_read'] as bool
          : (json['isRead'] is bool ? json['isRead'] as bool : false),
      createdAt: rawTime != null
          ? DateTime.tryParse(rawTime) ?? DateTime.now()
          : DateTime.now(),
      memberId: (json['member_id'] ?? json['memberId'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'category': category,
        'severity': severity,
        'title': title,
        'message': message,
        'is_read': isRead,
        'created_at': createdAt.toIso8601String(),
        if (memberId != null && memberId!.isNotEmpty) 'member_id': memberId,
      };
}

/// Live Nepal Ambulance 102 GPS Sync & Dispatch Tracker state.
class AmbulanceDispatch {
  const AmbulanceDispatch({
    required this.id,
    required this.memberName,
    required this.bloodGroup,
    required this.lat,
    required this.lng,
    required this.landmark,
    required this.status,
    required this.etaMinutes,
    required this.createdAt,
  });

  final String id;
  final String memberName;
  final String bloodGroup;
  final double lat;
  final double lng;
  final String landmark;
  final String status; // 'ready', 'synced', 'dispatched', 'en_route', 'arrived'
  final int etaMinutes;
  final DateTime createdAt;

  bool get isDispatched =>
      status == 'dispatched' || status == 'en_route' || status == 'arrived';

  bool get isEnRoute => status == 'en_route';

  bool get isArrived => status == 'arrived';

  AmbulanceDispatch copyWith({
    String? id,
    String? memberName,
    String? bloodGroup,
    double? lat,
    double? lng,
    String? landmark,
    String? status,
    int? etaMinutes,
    DateTime? createdAt,
  }) {
    return AmbulanceDispatch(
      id: id ?? this.id,
      memberName: memberName ?? this.memberName,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      landmark: landmark ?? this.landmark,
      status: status ?? this.status,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AmbulanceDispatch.fromJson(Map<String, dynamic> json) {
    final rawTime = (json['created_at'] ?? json['createdAt'])?.toString();
    return AmbulanceDispatch(
      id: (json['id'] ?? '').toString(),
      memberName:
          (json['member_name'] ?? json['memberName'] ?? 'Asim Upadhyay')
              .toString(),
      bloodGroup:
          (json['blood_group'] ?? json['bloodGroup'] ?? 'O+').toString(),
      lat: (json['lat'] is num) ? (json['lat'] as num).toDouble() : 27.7172,
      lng: (json['lng'] is num) ? (json['lng'] as num).toDouble() : 85.3240,
      landmark: (json['landmark'] ?? 'Kathmandu Valley').toString(),
      status: (json['status'] ?? 'synced').toString(),
      etaMinutes: (json['eta_minutes'] ?? json['etaMinutes']) is num
          ? ((json['eta_minutes'] ?? json['etaMinutes']) as num).toInt()
          : 0,
      createdAt: rawTime != null
          ? DateTime.tryParse(rawTime) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'member_name': memberName,
        'blood_group': bloodGroup,
        'lat': lat,
        'lng': lng,
        'landmark': landmark,
        'status': status,
        'eta_minutes': etaMinutes,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Logged caregiver outreach message (SMS, WhatsApp, Viber, Clipboard, SOS).
class CaregiverCommunication {
  const CaregiverCommunication({
    required this.id,
    required this.memberName,
    required this.channel,
    required this.tone,
    required this.lang,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String memberName;
  final String channel; // 'sms', 'whatsapp', 'viber', 'clipboard', 'call_note'
  final String tone; // 'gentle', 'urgent', 'sos'
  final String lang; // 'en', 'ne'
  final String message;
  final DateTime createdAt;

  factory CaregiverCommunication.fromJson(Map<String, dynamic> json) {
    final rawTime = (json['created_at'] ?? json['createdAt'])?.toString();
    return CaregiverCommunication(
      id: (json['id'] ?? '').toString(),
      memberName:
          (json['member_name'] ?? json['memberName'] ?? 'Family Member')
              .toString(),
      channel: (json['channel'] ?? 'sms').toString(),
      tone: (json['tone'] ?? 'gentle').toString(),
      lang: (json['lang'] ?? 'en').toString(),
      message: (json['message'] ?? '').toString(),
      createdAt: rawTime != null
          ? DateTime.tryParse(rawTime) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'member_name': memberName,
        'channel': channel,
        'tone': tone,
        'lang': lang,
        'message': message,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Overdue or due-now medication item surfaced for caregiver follow-up.
class OverdueDoseItem {
  const OverdueDoseItem({
    required this.member,
    required this.prescription,
    required this.slot,
    required this.dueLabel,
    required this.minutesOverdue,
  });

  final FamilyMember member;
  final Prescription prescription;
  final String slot;
  final String dueLabel;
  final int minutesOverdue;
}

class HealthBootstrapData {
  const HealthBootstrapData({
    required this.members,
    required this.prescriptions,
    required this.doseLogs,
    required this.summaries,
    required this.drafts,
    this.vitals = const <HealthVital>[],
    this.alerts = const <AppAlert>[],
    this.activeDispatch,
    this.communications = const <CaregiverCommunication>[],
  });

  final List<FamilyMember> members;
  final List<Prescription> prescriptions;
  final List<DoseLog> doseLogs;
  final List<MedicalSummary> summaries;
  final List<HealthDraft> drafts;
  final List<HealthVital> vitals;
  final List<AppAlert> alerts;
  final AmbulanceDispatch? activeDispatch;
  final List<CaregiverCommunication> communications;

  factory HealthBootstrapData.fromJson(Map<String, dynamic> json) {
    final membersList = (json['members'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map>()
        .map((e) => FamilyMember.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final prescriptionsList =
        (json['prescriptions'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Prescription.fromJson(Map<String, dynamic>.from(e)))
            .toList();

    final rawDoseLogs =
        json['dose_logs'] ?? json['doseLogs'] ?? const <dynamic>[];
    final doseLogsList = (rawDoseLogs as List<dynamic>)
        .whereType<Map>()
        .map((e) => DoseLog.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final summariesList =
        (json['summaries'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => MedicalSummary.fromJson(Map<String, dynamic>.from(e)))
            .toList();

    final draftsList = (json['drafts'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map>()
        .map((e) => HealthDraft.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final vitalsList = (json['vitals'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map>()
        .map((e) => HealthVital.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final alertsList = (json['alerts'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map>()
        .map((e) => AppAlert.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final rawDispatch = json['active_dispatch'] ?? json['activeDispatch'];
    final AmbulanceDispatch? parsedDispatch = rawDispatch is Map
        ? AmbulanceDispatch.fromJson(Map<String, dynamic>.from(rawDispatch))
        : null;

    final commsList =
        (json['communications'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map>()
            .map(
              (e) =>
                  CaregiverCommunication.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();

    return HealthBootstrapData(
      members: membersList,
      prescriptions: prescriptionsList,
      doseLogs: doseLogsList,
      summaries: summariesList,
      drafts: draftsList,
      vitals: vitalsList.isEmpty ? seedVitals() : vitalsList,
      alerts: alertsList.isEmpty ? seedAlerts() : alertsList,
      activeDispatch: parsedDispatch,
      communications:
          commsList.isEmpty ? seedCommunications() : commsList,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'members': members.map((e) => e.toJson()).toList(),
        'prescriptions': prescriptions.map((e) => e.toJson()).toList(),
        'dose_logs': doseLogs.map((e) => e.toJson()).toList(),
        'summaries': summaries.map((e) => e.toJson()).toList(),
        'drafts': drafts.map((e) => e.toJson()).toList(),
        'vitals': vitals.map((e) => e.toJson()).toList(),
        'alerts': alerts.map((e) => e.toJson()).toList(),
        if (activeDispatch != null) 'active_dispatch': activeDispatch!.toJson(),
        'communications': communications.map((e) => e.toJson()).toList(),
      };

  static List<HealthVital> seedVitals() {
    final now = DateTime.now();
    return <HealthVital>[
      HealthVital(
        id: 'vit_1',
        memberId: 'mem_me',
        type: VitalType.bloodPressure,
        value: '118/76',
        unit: 'mmHg',
        recordedAt: now.subtract(const Duration(hours: 1)),
        notes: 'Morning seated reading',
      ),
      HealthVital(
        id: 'vit_2',
        memberId: 'mem_mom',
        type: VitalType.bloodSugar,
        value: '104',
        unit: 'mg/dL',
        recordedAt: now.subtract(const Duration(hours: 2)),
        notes: 'Fasting morning reading',
      ),
      HealthVital(
        id: 'vit_3',
        memberId: 'mem_me',
        type: VitalType.heartRate,
        value: '72',
        unit: 'bpm',
        recordedAt: now.subtract(const Duration(hours: 3)),
        notes: 'Resting pulse',
      ),
      HealthVital(
        id: 'vit_4',
        memberId: 'mem_dad',
        type: VitalType.spo2,
        value: '98',
        unit: '%',
        recordedAt: now.subtract(const Duration(hours: 4)),
        notes: 'Room air oximeter check',
      ),
      HealthVital(
        id: 'vit_5',
        memberId: 'mem_mom',
        type: VitalType.bloodPressure,
        value: '126/80',
        unit: 'mmHg',
        recordedAt: now.subtract(const Duration(hours: 5)),
        notes: 'After morning medication',
      ),
      HealthVital(
        id: 'vit_6',
        memberId: 'mem_dad',
        type: VitalType.bloodPressure,
        value: '124/78',
        unit: 'mmHg',
        recordedAt: now.subtract(const Duration(hours: 6)),
        notes: 'Routine evening check',
      ),
    ];
  }

  static List<AppAlert> seedAlerts() {
    final now = DateTime.now();
    return <AppAlert>[
      AppAlert(
        id: 'alert_seed_1',
        category: 'medication',
        severity: 'warning',
        title: 'Morning Dose Watch · Durga Parajuli',
        message:
            'Amlodipine 5 mg (Morning) is pending. Send a gentle check-in or mark taken once confirmed.',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 25)),
        memberId: 'mem_mom',
      ),
      AppAlert(
        id: 'alert_seed_2',
        category: 'emergency',
        severity: 'info',
        title: 'Nepal Emergency & HAMS Hospital Ready',
        message:
            'HAMS Hospital (01-4377404), 102 Ambulance GPS sync, Red Cross Blood Bank (+977-1-4288485), and family blood compatibility are ready offline.',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 2)),
        memberId: 'mem_me',
      ),
    ];
  }

  static List<CaregiverCommunication> seedCommunications() {
    final now = DateTime.now();
    return <CaregiverCommunication>[
      CaregiverCommunication(
        id: 'comm_seed_1',
        memberName: 'Durga Parajuli',
        channel: 'sms',
        tone: 'gentle',
        lang: 'en',
        message:
            'Hi Durga Parajuli, gentle reminder to take Metformin 500 mg with your meal and stay hydrated.',
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
    ];
  }

  /// Rich, clinically realistic seed dataset for the family care circle.
  static HealthBootstrapData seed() {
    final today = todayIso();
    return HealthBootstrapData(
      members: const <FamilyMember>[
        FamilyMember(
          id: 'mem_priyanka',
          name: 'Priyanka',
          relation: 'Family',
          bloodGroup: '',
          allergies: <String>[],
          notes: '',
          phone: '',
          emergencyContactName: 'Asim Upadhyay',
          emergencyContactPhone: '+977-9801000001',
        ),
        FamilyMember(
          id: 'mem_me',
          name: 'Asim Upadhyay',
          relation: 'Self',
          bloodGroup: 'B+',
          allergies: <String>['Penicillin'],
          notes: 'Annual wellness check scheduled in spring.',
          phone: '+977-9801000001',
          emergencyContactName: 'Rehan Bist',
          emergencyContactPhone: '+977-9801000002',
        ),
        FamilyMember(
          id: 'mem_sami',
          name: 'Rehan Bist',
          relation: 'Family',
          bloodGroup: 'A+',
          allergies: <String>[],
          notes: 'Daily iron supplement & wellness tracking.',
          phone: '+977-9801000002',
          emergencyContactName: 'Asim Upadhyay',
          emergencyContactPhone: '+977-9801000001',
        ),
        FamilyMember(
          id: 'mem_mom',
          name: 'Durga Parajuli',
          relation: 'Mother',
          bloodGroup: 'B+',
          allergies: <String>['Sulfa drugs'],
          notes: 'Monitors morning blood pressure daily.',
          phone: '+977-9801000003',
          emergencyContactName: 'Asim Upadhyay',
          emergencyContactPhone: '+977-9801000001',
        ),
        FamilyMember(
          id: 'mem_dad',
          name: 'Tikaram Upadhyay',
          relation: 'Father',
          bloodGroup: 'B+',
          allergies: <String>[],
          notes: 'Cardiology follow-up every 6 months.',
          phone: '+977-9801000004',
          emergencyContactName: 'Asim Upadhyay',
          emergencyContactPhone: '+977-9801000001',
        ),
      ],
      prescriptions: <Prescription>[
        Prescription(
          id: 'rx_priyanka_b12_vitc_iron',
          memberId: 'mem_priyanka',
          name: 'Vitamin B12 + Vitamin C + Iron',
          dosage: '1 tablet',
          slots: const <String>['Morning'],
          prescribedBy: '',
          instructions: 'Take after breakfast',
          startDate: today,
          active: true,
          supplyDays: 30,
        ),
        Prescription(
          id: 'rx_1',
          memberId: 'mem_me',
          name: 'Vitamin D3',
          dosage: '2000 IU',
          slots: const <String>['Morning'],
          prescribedBy: 'HAMS Hospital, Dhumbarahi',
          instructions: 'Take after breakfast',
          startDate: today,
          active: true,
          supplyDays: 24,
        ),
        Prescription(
          id: 'rx_sami_1',
          memberId: 'mem_sami',
          name: 'Iron + Folate',
          dosage: '60 mg',
          slots: const <String>['Morning'],
          prescribedBy: 'HAMS Hospital, Dhumbarahi',
          instructions: 'Take with vitamin C after breakfast',
          startDate: today,
          active: true,
          supplyDays: 28,
        ),
        Prescription(
          id: 'rx_2',
          memberId: 'mem_mom',
          name: 'Amlodipine',
          dosage: '5 mg',
          slots: const <String>['Morning'],
          prescribedBy: 'HAMS Hospital, Dhumbarahi',
          instructions: 'Take with a full glass of water',
          startDate: today,
          active: true,
          supplyDays: 4,
          refillThreshold: 7,
        ),
        Prescription(
          id: 'rx_3',
          memberId: 'mem_mom',
          name: 'Metformin',
          dosage: '500 mg',
          slots: const <String>['Morning', 'Evening'],
          prescribedBy: 'HAMS Hospital, Dhumbarahi',
          instructions: 'Take with meals',
          startDate: today,
          active: true,
          supplyDays: 18,
        ),
        Prescription(
          id: 'rx_4',
          memberId: 'mem_dad',
          name: 'Atorvastatin',
          dosage: '20 mg',
          slots: const <String>['Night'],
          prescribedBy: 'HAMS Hospital Cardiology',
          instructions: 'Take before bedtime',
          startDate: today,
          active: true,
          supplyDays: 30,
        ),
        Prescription(
          id: 'rx_5',
          memberId: 'mem_me',
          name: 'Cetirizine',
          dosage: '10 mg',
          slots: const <String>['Afternoon'],
          prescribedBy: 'HAMS Hospital, Dhumbarahi',
          instructions: 'Take for seasonal allergies',
          startDate: today,
          active: true,
          supplyDays: 16,
        ),
      ],
      doseLogs: <DoseLog>[
        DoseLog(
          prescriptionId: 'rx_1',
          slot: 'Morning',
          date: today,
          taken: true,
          takenAt: DateTime.now().toIso8601String(),
        ),
      ],
      summaries: const <MedicalSummary>[
        MedicalSummary(
          id: 'sum_1',
          memberId: 'mem_mom',
          title: 'Comprehensive Metabolic & HbA1c Panel',
          category: 'Lab',
          date: '2026-11-18',
          doctorOrFacility: 'HAMS Clinical Diagnostics',
          keyFindings:
              'HbA1c 6.3% (improved from 6.7%). Fasting glucose 106 mg/dL. Kidney panel within normal range.',
          notes: 'Continue current Metformin regimen and retest in 6 months.',
          attachmentName: 'durga_parajuli_hba1c_nov2026.pdf',
        ),
        MedicalSummary(
          id: 'sum_2',
          memberId: 'mem_dad',
          title: 'Cardiology Annual Consult & Lipid Profile',
          category: 'Visit',
          date: '2026-10-29',
          doctorOrFacility: 'HAMS Hospital Cardiology',
          keyFindings:
              'LDL cholesterol down to 88 mg/dL. Resting ECG normal sinus rhythm, BP 124/78 mmHg.',
          notes:
              'Maintain Atorvastatin 20 mg nightly and brisk walking 30 min/day.',
          attachmentName: 'tikaram_upadhyay_cardio_visit.pdf',
        ),
        MedicalSummary(
          id: 'sum_3',
          memberId: 'mem_me',
          title: 'Annual Preventive Physical Summary',
          category: 'Discharge',
          date: '2026-09-14',
          doctorOrFacility: 'Harbor Primary Care',
          keyFindings:
              'All vitals normal. Mild Vitamin D insufficiency (24 ng/mL) — started daily supplementation.',
          notes: 'No follow-up imaging required.',
        ),
      ],
      drafts: <HealthDraft>[
        HealthDraft(
          id: 'draft_seed_1',
          kind: DraftKind.summary,
          memberId: 'mem_dad',
          title: 'Knee X-Ray Follow-up Notes',
          payload: const <String, dynamic>{
            'member_id': 'mem_dad',
            'title': 'Knee X-Ray Follow-up Notes',
            'category': 'Lab',
            'date': '2026-12-20',
            'provider': 'City Orthopedic Imaging',
            'key_findings': 'Waiting for radiologist addendum before publishing.',
            'notes': 'Attach PDF once downloaded from portal.',
          },
          updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ],
      vitals: seedVitals(),
      alerts: seedAlerts(),
      communications: seedCommunications(),
    );
  }
}

/// Authenticated app user persisted locally and synced to FastAPI `/api/auth/login`.
class AuthUser {
  const AuthUser({
    required this.name,
    required this.phone,
    this.provider = 'phone',
    this.signedInAt,
  });

  final String name;
  final String phone;
  final String provider;
  final String? signedInAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    final firstChars = parts.first.runes.toList();
    if (parts.length == 1) {
      return String.fromCharCodes(firstChars.take(2)).toUpperCase();
    }
    final lastChars = parts.last.runes.toList();
    final first = String.fromCharCode(firstChars.first);
    final last = lastChars.isNotEmpty ? String.fromCharCode(lastChars.first) : '';
    return '$first$last'.toUpperCase();
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      name: (json['name'] ?? json['full_name'] ?? '').toString().trim(),
      phone: (json['phone'] ?? json['phone_number'] ?? '').toString().trim(),
      provider: (json['provider'] ?? 'phone').toString(),
      signedInAt: (json['signed_in_at'] ?? json['signedInAt'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'phone': phone,
        'provider': provider,
        if (signedInAt != null) 'signed_in_at': signedInAt,
      };
}

