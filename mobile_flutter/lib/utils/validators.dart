import '../l10n/app_strings.dart';
import '../models/health_models.dart';

/// Immutable country calling code metadata for AuthScreen phone input.
class CountryDialCode {
  const CountryDialCode({
    required this.isoCode,
    required this.flag,
    required this.dialCode,
    required this.countryName,
    required this.minDigits,
    required this.maxDigits,
    required this.sampleHint,
    this.stripLeadingZero = false,
  });

  final String isoCode;
  final String flag;
  final String dialCode;
  final String countryName;
  final int minDigits;
  final int maxDigits;
  final String sampleHint;
  final bool stripLeadingZero;

  String get shortLabel => '$flag $dialCode';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountryDialCode && isoCode == other.isoCode;

  @override
  int get hashCode => isoCode.hashCode;
}

/// Supported country dial codes for Health App authentication.
const List<CountryDialCode> kCountryDialCodes = <CountryDialCode>[
  CountryDialCode(
    isoCode: 'NP',
    flag: '🇳🇵',
    dialCode: '+977',
    countryName: 'Nepal',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '98XXXXXXXX',
  ),
  CountryDialCode(
    isoCode: 'US',
    flag: '🇺🇸',
    dialCode: '+1',
    countryName: 'United States',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '4155551234',
  ),
  CountryDialCode(
    isoCode: 'IN',
    flag: '🇮🇳',
    dialCode: '+91',
    countryName: 'India',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '9876543210',
  ),
  CountryDialCode(
    isoCode: 'GB',
    flag: '🇬🇧',
    dialCode: '+44',
    countryName: 'United Kingdom',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '7700900123',
    stripLeadingZero: true,
  ),
  CountryDialCode(
    isoCode: 'AU',
    flag: '🇦🇺',
    dialCode: '+61',
    countryName: 'Australia',
    minDigits: 9,
    maxDigits: 9,
    sampleHint: '412345678',
    stripLeadingZero: true,
  ),
  CountryDialCode(
    isoCode: 'AE',
    flag: '🇦🇪',
    dialCode: '+971',
    countryName: 'United Arab Emirates',
    minDigits: 9,
    maxDigits: 9,
    sampleHint: '501234567',
    stripLeadingZero: true,
  ),
  CountryDialCode(
    isoCode: 'CA',
    flag: '🇨🇦',
    dialCode: '+1',
    countryName: 'Canada',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '4165550199',
  ),
  CountryDialCode(
    isoCode: 'DE',
    flag: '🇩🇪',
    dialCode: '+49',
    countryName: 'Germany',
    minDigits: 10,
    maxDigits: 11,
    sampleHint: '15123456789',
    stripLeadingZero: true,
  ),
  CountryDialCode(
    isoCode: 'JP',
    flag: '🇯🇵',
    dialCode: '+81',
    countryName: 'Japan',
    minDigits: 10,
    maxDigits: 10,
    sampleHint: '9012345678',
    stripLeadingZero: true,
  ),
  CountryDialCode(
    isoCode: 'SG',
    flag: '🇸🇬',
    dialCode: '+65',
    countryName: 'Singapore',
    minDigits: 8,
    maxDigits: 8,
    sampleHint: '91234567',
  ),
];

/// Strict, reusable bilingual validators for Auth, Vitals, and all Health App forms.
abstract final class FormValidators {
  // Allows Latin letters (A-Z, a-z), Devanagari Unicode range (\u0900-\u097F), and spaces.
  static final RegExp _authNameRegex = RegExp(r'^[A-Za-z\u0900-\u097F ]+$');

  // Permitted phone formatting characters before normalization.
  static final RegExp _phoneAllowedChars = RegExp(r'^[0-9+\-\s()]+$');
  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  // Country-specific local patterns
  static final RegExp _nepalLocalRegex = RegExp(r'^(98|97)\d{8}$');
  static final RegExp _nepalIntlRegex = RegExp(r'^\+?977(98|97)\d{8}$');
  static final RegExp _indiaLocalRegex = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _nanpLocalRegex = RegExp(r'^[2-9]\d{9}$');
  static final RegExp _sgLocalRegex = RegExp(r'^[689]\d{7}$');

  // General international E.164: + followed by 8 to 15 digits (country code starts 1-9).
  static final RegExp _e164Regex = RegExp(r'^\+[1-9]\d{7,14}$');

  static final RegExp _isoDateRegex = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _bpRegex = RegExp(r'^(\d{2,3})\s*/\s*(\d{2,3})$');

  /// Validates Auth full name: 2–60 characters, Latin/Devanagari letters & spaces only.
  static String? validateAuthName(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return s.errNameRequired;
    if (trimmed.length < 2) return s.errNameTooShort;
    if (trimmed.length > 60) return s.errNameTooLong;
    if (!_authNameRegex.hasMatch(trimmed)) return s.errNameInvalidChars;
    return null;
  }

  /// Validates phone number against the selected [CountryDialCode], or full E.164 if prefixed with `+`.
  static String? validatePhoneWithCountry(
    String? value,
    CountryDialCode country,
    AppStrings s,
  ) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return s.errPhoneRequired;
    if (!_phoneAllowedChars.hasMatch(raw)) {
      return s.errPhoneInvalidForCountry(country);
    }

    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.lastIndexOf('+') > 0) {
      return s.errPhoneInvalidForCountry(country);
    }

    // If user pasted full international number with leading '+'
    if (cleaned.startsWith('+')) {
      if (cleaned.startsWith('+977')) {
        return _nepalIntlRegex.hasMatch(cleaned)
            ? null
            : s.errPhoneInvalidForCountry(country);
      }
      return _e164Regex.hasMatch(cleaned)
          ? null
          : s.errPhoneInvalidForCountry(country);
    }

    if (!_digitsOnly.hasMatch(cleaned)) {
      return s.errPhoneInvalidForCountry(country);
    }

    var local = cleaned;
    // Strip leading country dial digits if user typed e.g. 9779841234567 with NP selected
    final dialDigits = country.dialCode.replaceFirst('+', '');
    if (local.startsWith(dialDigits) &&
        local.length >= dialDigits.length + country.minDigits) {
      local = local.substring(dialDigits.length);
    }
    if (country.stripLeadingZero &&
        local.startsWith('0') &&
        local.length == country.minDigits + 1) {
      local = local.substring(1);
    }

    if (local.length < country.minDigits || local.length > country.maxDigits) {
      return s.errPhoneInvalidForCountry(country);
    }

    switch (country.isoCode) {
      case 'NP':
        return _nepalLocalRegex.hasMatch(local)
            ? null
            : s.errPhoneInvalidForCountry(country);
      case 'IN':
        return _indiaLocalRegex.hasMatch(local)
            ? null
            : s.errPhoneInvalidForCountry(country);
      case 'US':
      case 'CA':
        return _nanpLocalRegex.hasMatch(local)
            ? null
            : s.errPhoneInvalidForCountry(country);
      case 'SG':
        return _sgLocalRegex.hasMatch(local)
            ? null
            : s.errPhoneInvalidForCountry(country);
      default:
        return local.startsWith('0')
            ? s.errPhoneInvalidForCountry(country)
            : null;
    }
  }

  /// Normalizes a validated phone string + country selector into canonical E.164 format.
  static String normalizePhoneWithCountry(
    String raw,
    CountryDialCode country,
  ) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.startsWith('+')) {
      return cleaned;
    }

    var local = cleaned;
    final dialDigits = country.dialCode.replaceFirst('+', '');
    if (local.startsWith(dialDigits) &&
        local.length >= dialDigits.length + country.minDigits) {
      local = local.substring(dialDigits.length);
    }
    if (country.stripLeadingZero &&
        local.startsWith('0') &&
        local.length == country.minDigits + 1) {
      local = local.substring(1);
    }
    return '${country.dialCode}$local';
  }

  /// Backwards-compatible Nepal/E.164 phone validator.
  static String? validatePhone(String? value, AppStrings s) {
    return validatePhoneWithCountry(value, kCountryDialCodes.first, s);
  }

  /// Backwards-compatible normalizer defaulting to Nepal (+977).
  static String normalizePhone(String raw) {
    return normalizePhoneWithCountry(raw, kCountryDialCodes.first);
  }

  /// Validates a clinical vital reading against realistic medical ranges.
  static String? validateVitalReading(
    String? value,
    VitalType type,
    AppStrings s,
  ) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errVitalValueRequired;

    switch (type) {
      case VitalType.bloodPressure:
        final match = _bpRegex.firstMatch(trimmed);
        if (match == null) return s.errVitalBpInvalid;
        final sys = int.tryParse(match.group(1)!);
        final dia = int.tryParse(match.group(2)!);
        if (sys == null ||
            dia == null ||
            sys < 60 ||
            sys > 250 ||
            dia < 40 ||
            dia > 150 ||
            sys <= dia) {
          return s.errVitalBpInvalid;
        }
        return null;
      case VitalType.bloodSugar:
        final numVal = double.tryParse(trimmed);
        if (numVal == null || numVal < 30 || numVal > 600) {
          return s.errVitalRangeInvalid('30–600 mg/dL');
        }
        return null;
      case VitalType.heartRate:
        final numVal = int.tryParse(trimmed);
        if (numVal == null || numVal < 30 || numVal > 220) {
          return s.errVitalRangeInvalid('30–220 bpm');
        }
        return null;
      case VitalType.spo2:
        final numVal = int.tryParse(trimmed);
        if (numVal == null || numVal < 50 || numVal > 100) {
          return s.errVitalRangeInvalid('50–100%');
        }
        return null;
    }
  }

  /// Validates family member name (>= 2 chars, <= 60 chars).
  static String? validateMemberName(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errMemberNameRequired;
    if (trimmed.length < 2) return s.errMemberNameTooShort;
    if (trimmed.length > 60) return s.errMemberNameTooLong;
    return null;
  }

  /// Validates prescription medicine name (>= 2 chars).
  static String? validatePrescriptionName(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errRxNameRequired;
    if (trimmed.length < 2) return s.errRxNameTooShort;
    return null;
  }

  /// Validates prescription dosage (required, non-empty).
  static String? validateDosage(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errRxDosageRequired;
    return null;
  }

  /// Validates that at least 1 schedule slot is selected.
  static String? validateScheduleSlots(Set<String>? slots, AppStrings s) {
    if (slots == null || slots.isEmpty) return s.errRxSlotsRequired;
    return null;
  }

  /// Validates medical summary title (>= 2 chars).
  static String? validateSummaryTitle(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errSummaryTitleRequired;
    if (trimmed.length < 2) return s.errSummaryTitleTooShort;
    return null;
  }

  /// Validates a real calendar date strictly matching `YYYY-MM-DD`.
  static String? validateIsoDate(String? value, AppStrings s) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return s.errSummaryDateRequired;
    final match = _isoDateRegex.firstMatch(trimmed);
    if (match == null) return s.errSummaryDateInvalid;

    final year = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    final day = int.tryParse(match.group(3)!);
    if (year == null || month == null || day == null) {
      return s.errSummaryDateInvalid;
    }
    if (year < 1900 ||
        year > 2100 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31) {
      return s.errSummaryDateInvalid;
    }

    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return s.errSummaryDateInvalid;
    }
    return null;
  }
}
