/// Clinical Drug-Allergy Safety Checker (direct & cross-reactive sensitivity checks).
class DrugAllergyConflict {
  const DrugAllergyConflict({
    required this.allergy,
    required this.medication,
    required this.isCrossReactive,
    this.drugClass,
  });

  final String allergy;
  final String medication;
  final bool isCrossReactive;
  final String? drugClass;

  String warningTitle({required bool isNepali}) {
    if (isNepali) {
      return isCrossReactive
          ? 'क्लिनिकल क्रस-एलर्जी चेतावनी!'
          : 'औषधि एलर्जी चेतावनी!';
    }
    return isCrossReactive
        ? 'Clinical Cross-Reactivity Allergy Alert'
        : 'Direct Drug Allergy Alert';
  }

  String warningBody({required String memberName, required bool isNepali}) {
    if (isNepali) {
      if (isCrossReactive && drugClass != null) {
        return '$memberName लाई "$allergy" को एलर्जी छ। "$medication" ($drugClass समूह) सँग क्रस-रियाक्सन हुन सक्छ — कृपया चिकित्सकसँग सल्लाह नगरी नदिनुहोस्।';
      }
      return '$memberName लाई "$allergy" को एलर्जी दर्ता छ, जुन "$medication" सँग मिल्दोजुल्दो छ — कृपया चिकित्सकसँग पुष्टि गर्नुहोस्।';
    }
    if (isCrossReactive && drugClass != null) {
      return '$memberName has a recorded "$allergy" allergy. "$medication" ($drugClass) can trigger cross-reactive hypersensitivity — consult a physician before administering.';
    }
    return '$memberName has a recorded "$allergy" allergy that directly conflicts with "$medication" — verify with a clinician before saving.';
  }
}

class _CrossReactivityRule {
  const _CrossReactivityRule({
    required this.className,
    required this.allergyKeywords,
    required this.drugKeywords,
  });

  final String className;
  final List<String> allergyKeywords;
  final List<String> drugKeywords;
}

abstract final class ClinicalSafetyChecker {
  static const List<_CrossReactivityRule> _rules = <_CrossReactivityRule>[
    _CrossReactivityRule(
      className: 'Penicillin / Beta-Lactam',
      allergyKeywords: <String>[
        'penicillin',
        'amoxicillin',
        'ampicillin',
        'augmentin',
        'beta-lactam',
        'beta lactam',
      ],
      drugKeywords: <String>[
        'penicillin',
        'amoxicillin',
        'amoxycillin',
        'ampicillin',
        'augmentin',
        'amoxyclav',
        'co-amoxiclav',
        'piperacillin',
        'cloxacillin',
        'flucloxacillin',
        'dicloxacillin',
        'benzylpenicillin',
      ],
    ),
    _CrossReactivityRule(
      className: 'Sulfonamide (Sulfa)',
      allergyKeywords: <String>[
        'sulfa',
        'sulfonamide',
        'sulfamethoxazole',
        'bactrim',
        'cotrimoxazole',
      ],
      drugKeywords: <String>[
        'sulfa',
        'bactrim',
        'sulfamethoxazole',
        'cotrimoxazole',
        'co-trimoxazole',
        'septra',
        'sulfasalazine',
        'sulfadiazine',
        'sulfisoxazole',
      ],
    ),
    _CrossReactivityRule(
      className: 'NSAID / Salicylate',
      allergyKeywords: <String>[
        'nsaid',
        'aspirin',
        'salicylate',
        'ibuprofen',
        'naproxen',
        'diclofenac',
      ],
      drugKeywords: <String>[
        'aspirin',
        'ibuprofen',
        'naproxen',
        'diclofenac',
        'ketorolac',
        'indomethacin',
        'meloxicam',
        'piroxicam',
        'celecoxib',
        'mefenamic',
        'advil',
        'motrin',
        'aleve',
        'brufen',
        'flexon',
      ],
    ),
  ];

  /// Checks [medicationName] against a member's [allergies] for direct or
  /// clinically cross-reactive conflicts. Returns `null` when safe.
  static DrugAllergyConflict? checkDrugAllergy({
    required String medicationName,
    required List<String> allergies,
  }) {
    final medClean = medicationName.trim();
    if (medClean.length < 3 || allergies.isEmpty) return null;
    final medLower = medClean.toLowerCase();

    for (final rawAllergy in allergies) {
      final allergyClean = rawAllergy.trim();
      if (allergyClean.length < 3) continue;
      final allergyLower = allergyClean.toLowerCase();

      // 1. Direct match check
      final allergyTokens = allergyLower
          .split(RegExp(r'[\s,/()-]+'))
          .where((t) => t.length >= 3 && t != 'drugs' && t != 'drug' && t != 'allergy')
          .toList();

      if (medLower.contains(allergyLower) || allergyLower.contains(medLower)) {
        return DrugAllergyConflict(
          allergy: allergyClean,
          medication: medClean,
          isCrossReactive: false,
        );
      }

      for (final token in allergyTokens) {
        if (medLower.contains(token)) {
          return DrugAllergyConflict(
            allergy: allergyClean,
            medication: medClean,
            isCrossReactive: false,
          );
        }
      }

      // 2. Cross-reactive drug class check
      for (final rule in _rules) {
        final allergyMatchesRule = rule.allergyKeywords.any(
          (k) => allergyLower.contains(k),
        );
        if (!allergyMatchesRule) continue;

        final drugMatchesRule = rule.drugKeywords.any(
          (k) => medLower.contains(k),
        );
        if (drugMatchesRule) {
          return DrugAllergyConflict(
            allergy: allergyClean,
            medication: medClean,
            isCrossReactive: true,
            drugClass: rule.className,
          );
        }
      }
    }

    return null;
  }
}
