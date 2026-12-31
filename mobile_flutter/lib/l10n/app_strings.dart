import '../models/health_models.dart';
import '../utils/validators.dart';

/// Supported display languages for Health App.
enum AppLanguage {
  en,
  ne;

  String get code => name;

  static AppLanguage fromCode(String? raw) {
    if (raw != null && raw.trim().toLowerCase().startsWith('ne')) {
      return AppLanguage.ne;
    }
    return AppLanguage.en;
  }
}

/// Content model for a single step in the 5-step guided app tour.
class TourStepContent {
  const TourStepContent({
    required this.title,
    required this.description,
    required this.tip,
  });

  final String title;
  final String description;
  final String tip;
}

/// Centralized bilingual (English & Nepali) strings for Health App.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isNepali => language == AppLanguage.ne;

  // App identity & top bar
  String get appTitle => isNepali ? 'हेल्थ एप' : 'Health App';
  String get syncedTooltip =>
      isNepali ? 'सर्भरसँग सिङ्क छ' : 'Synced with server';
  String get offlineTooltip =>
      isNepali ? 'अफलाइन स्थानीय डेटा' : 'Offline local cache';
  String get tourButtonLabel => isNepali ? 'गाइड' : 'Tour';
  String get tourTooltip =>
      isNepali ? 'एप गाइड हेर्नुहोस्' : 'Open guided app tour';
  String get langToggleTooltip => isNepali
      ? 'Switch language to English'
      : 'भाषा नेपालीमा बदल्नुहोस्';
  String themeToggleTooltip(bool isDark) {
    if (isNepali) {
      return isDark ? 'लाइट मोडमा बदल्नुहोस्' : 'डार्क मोडमा बदल्नुहोस्';
    }
    return isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode';
  }

  String draftsPill(int count) =>
      isNepali ? 'ड्राफ्ट ($count)' : 'Drafts ($count)';
  String openDraftsSemantics(int count) =>
      isNepali ? 'सुरक्षित ड्राफ्ट खोल्नुहोस् ($count)' : 'Open saved drafts ($count)';

  // Bottom navigation (5 Unified Clinical Tabs) & FAB
  String get tabHome => isNepali ? 'होम' : 'Home';
  String get tabMeds => isNepali ? 'औषधि' : 'Meds';
  String get tabSos => isNepali ? 'आकस्मिक' : 'SOS';
  String get tabReports => isNepali ? 'रिपोर्ट' : 'Reports';
  String get tabSummaries => tabReports;
  String get tabFamily => isNepali ? 'परिवार' : 'Family';

  String get fabVital => isNepali ? '+ भाइटल' : '+ Vital';
  String get fabMed => isNepali ? '+ औषधि' : '+ Med';
  String get fabSosDraft => isNepali ? '+ SOS सन्देश' : '+ SOS Msg';
  String get fabUpload => isNepali ? '+ अपलोड' : '+ Upload';
  String get fabMember => isNepali ? '+ सदस्य' : '+ Member';

  // Member switcher
  String get allMembers => isNepali ? 'सबै' : 'All';
  String get addFamilyMemberTooltip =>
      isNepali ? 'परिवार सदस्य थप्नुहोस्' : 'Add family member';
  String filterByMemberSemantics(String label) =>
      isNepali ? '$label अनुसार छान्नुहोस्' : 'Filter by $label';

  // Home Dashboard & Health Vitals
  String get familyCareOverview =>
      isNepali ? 'पारिवारिक स्वास्थ्य सारांश' : 'Family Care Overview';
  String careOverviewFor(String name) =>
      isNepali ? '$name को स्वास्थ्य सारांश' : "$name's Care Overview";
  String get heroGreeting =>
      isNepali ? 'आजको स्वास्थ्य स्थिति' : "Today's Care Pulse";
  String get dailyAdherenceLabel =>
      isNepali ? 'दैनिक सेवन' : 'Daily Adherence';
  String get quickAddMed => isNepali ? '+ औषधि' : '+ Med';
  String get quickUpload => isNepali ? 'अपलोड' : 'Upload';
  String get quickLogVital => isNepali ? 'भाइटल' : 'Log Vital';
  String get healthVitalsHeading =>
      isNepali ? 'स्वास्थ्य सूचकहरू' : 'Health Vitals';
  String get logVitalButton => isNepali ? 'भाइटल थप्नुहोस्' : 'Log Vital';
  String get todaysNextDosesHeading =>
      isNepali ? 'आजका आगामी खुराकहरू' : "Today's Next Doses";
  String get recentReportsHeading =>
      isNepali ? 'हालका रिपोर्टहरू' : 'Recent Reports';
  String get viewAllButton => isNepali ? 'सबै हेर्नुहोस्' : 'View all';
  String get allDosesCompleteTitle =>
      isNepali ? 'आजका सबै खुराक सम्पन्न!' : 'All doses completed today!';
  String get allDosesCompleteSubtitle => isNepali
      ? 'उत्कृष्ट निरन्तरता — आजका सबै निर्धारित औषधि लिइसकियो।'
      : 'Great consistency — every scheduled dose for today is checked off.';
  String get noRecentReportsSubtitle => isNepali
      ? 'ल्याब वा क्लिनिक रिपोर्ट सुरक्षित गर्न अपलोड थिच्नुहोस्।'
      : 'Upload lab results or visit notes to keep them handy here.';

  String vitalTypeLabel(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure:
        return isNepali ? 'रक्तचाप (BP)' : 'Blood Pressure';
      case VitalType.bloodSugar:
        return isNepali ? 'रगतमा चिनी' : 'Blood Sugar';
      case VitalType.heartRate:
        return isNepali ? 'मुटुको धड्कन' : 'Heart Rate';
      case VitalType.spo2:
        return 'SpO₂';
    }
  }

  String vitalShortLabel(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure:
        return 'BP';
      case VitalType.bloodSugar:
        return isNepali ? 'चिनी' : 'Blood Sugar';
      case VitalType.heartRate:
        return isNepali ? 'धड्कन' : 'Heart Rate';
      case VitalType.spo2:
        return 'SpO₂';
    }
  }

  String vitalStatusLabel(VitalStatus status) {
    switch (status) {
      case VitalStatus.normal:
        return isNepali ? 'सामान्य' : 'Normal';
      case VitalStatus.elevated:
        return isNepali ? 'हल्का उच्च' : 'Elevated';
      case VitalStatus.attention:
        return isNepali ? 'ध्यान दिनुहोस्' : 'Check';
    }
  }

  String get logVitalTitle =>
      isNepali ? 'स्वास्थ्य सूचक दर्ता' : 'Log Health Vital';
  String get vitalTypeFieldLabel =>
      isNepali ? 'सूचक प्रकार' : 'Vital Type';
  String vitalReadingLabel(VitalType type) => isNepali
      ? 'मापन (${type.defaultUnit}) *'
      : 'Reading (${type.defaultUnit}) *';
  String get vitalNotesLabel => isNepali ? 'टिप्पणी' : 'Notes';
  String get vitalNotesHint => isNepali
      ? 'जस्तै: बिहान खाली पेटमा, विश्राम अवस्थामा...'
      : 'e.g., Morning fasting, resting seated...';
  String get saveVitalButton =>
      isNepali ? 'भाइटल सुरक्षित गर्नुहोस्' : 'Save Vital';
  String vitalSavedToast(String label) =>
      isNepali ? '$label सुरक्षित भयो' : 'Logged $label reading';
  String get noReadingYet => isNepali ? 'मापन छैन' : 'No reading';

  // Dose slots & summary categories
  String slotLabel(String slot) {
    if (!isNepali) return slot;
    switch (slot) {
      case 'Morning':
        return 'बिहान';
      case 'Afternoon':
        return 'दिउँसो';
      case 'Evening':
        return 'साँझ';
      case 'Night':
        return 'राति';
      default:
        return slot;
    }
  }

  String categoryLabel(String category) {
    if (!isNepali) return category;
    switch (category) {
      case 'All':
        return 'सबै';
      case 'Lab':
        return 'ल्याब';
      case 'Discharge':
        return 'डिस्चार्ज';
      case 'Prescription':
        return 'प्रेस्क्रिप्सन';
      case 'Visit':
        return 'भेट';
      default:
        return category;
    }
  }

  String draftKindLabel(DraftKind kind) {
    if (!isNepali) return kind.displayLabel;
    switch (kind) {
      case DraftKind.prescription:
        return 'औषधि ड्राफ्ट';
      case DraftKind.summary:
        return 'रिपोर्ट ड्राफ्ट';
      case DraftKind.message:
        return 'सन्देश ड्राफ्ट';
      case DraftKind.sos:
        return 'SOS / रक्त ड्राफ्ट';
    }
  }

  // Appearance / Theme settings
  String get appearanceTitle => isNepali ? 'थीम र दृश्य' : 'Appearance';
  String get appearanceSubtitle => isNepali
      ? 'आँखाका लागि सहज क्लिनिकल लाइट वा डार्क मोड छान्नुहोस्'
      : 'Switch between Clinical Daylight and Deep Slate-Teal Dark';
  String get lightModeLabel => isNepali ? 'लाइट' : 'Light';
  String get darkModeLabel => isNepali ? 'डार्क' : 'Dark';

  // Auth screen
  String get authWelcomeTitle =>
      isNepali ? 'परिवारको स्वास्थ्य सहजै व्यवस्थापन गर्नुहोस्' : 'Family Health, Simplified';
  String get authWelcomeSubtitle => isNepali
      ? 'औषधि तालिका, स्वास्थ्य सूचक, मेडिकल रिपोर्ट र परिवारको विवरण एकै सुरक्षित स्थानमा।'
      : 'Track daily prescriptions, vitals, medical reports, and family profiles in one calm place.';
  String get authCardTitle =>
      isNepali ? 'सुरु गर्न साइन इन गर्नुहोस्' : 'Sign in to continue';
  String get authNameLabel => isNepali ? 'पूरा नाम *' : 'Full Name *';
  String get authNameHint =>
      isNepali ? 'जस्तै: असिम उपाध्याय वा Asim Upadhyay' : 'e.g., Asim Upadhyay';
  String get countryCodeLabel => isNepali ? 'कोड' : 'Code';
  String get authPhoneLabel => isNepali ? 'फोन नम्बर *' : 'Phone Number *';
  String authPhoneHelperFor(CountryDialCode country) => isNepali
      ? '${country.flag} ${country.dialCode} को लागि ${country.minDigits == country.maxDigits ? '${country.minDigits}' : '${country.minDigits}–${country.maxDigits}'} अंकको मान्य नम्बर लेख्नुहोस्'
      : '${country.flag} ${country.countryName} (${country.dialCode}) · ${country.minDigits == country.maxDigits ? '${country.minDigits}' : '${country.minDigits}–${country.maxDigits}'} digits';
  String get authSubmitButton => isNepali ? 'साइन इन गर्नुहोस्' : 'Continue';
  String get authSigningIn => isNepali ? 'साइन इन हुँदै...' : 'Signing in...';
  String get authOrDivider => isNepali ? 'वा' : 'or';
  String get authContinueGoogle =>
      isNepali ? 'Google बाट जारी राख्नुहोस्' : 'Continue with Google';
  String get authGoogleFallbackTitle => isNepali
      ? 'Google साइन-इन अहिले उपलब्ध छैन'
      : 'Google Sign-In is not configured';
  String get authGoogleFallbackNote => isNepali
      ? 'यस डेमो वातावरणमा क्लाउड OAuth सेट गरिएको छैन। माथि आफ्नो नाम र फोन नम्बर राखेर तुरुन्तै साइन इन गर्नुहोस्।'
      : 'Cloud OAuth is not configured for this local demo. Use instant Name & Phone sign-in above to enter right away.';
  String get authOfflineNote => isNepali
      ? 'तपाईंको डेटा अफलाइनमा पनि सुरक्षित रहन्छ र अनलाइन हुँदा सिङ्क हुन्छ।'
      : 'Works offline on this device and syncs automatically when connected.';
  String authWelcomeToast(String name) =>
      isNepali ? 'स्वागत छ, $name!' : 'Welcome, $name!';

  // Validation errors (strict bilingual)
  String get errNameRequired =>
      isNepali ? 'कृपया पूरा नाम लेख्नुहोस्' : 'Please enter your full name';
  String get errNameTooShort => isNepali
      ? 'नाम कम्तीमा २ अक्षरको हुनुपर्छ'
      : 'Name must be at least 2 characters';
  String get errNameTooLong => isNepali
      ? 'नाम ६० अक्षरभन्दा कम हुनुपर्छ'
      : 'Name must be 60 characters or fewer';
  String get errNameInvalidChars => isNepali
      ? 'नाममा नेपाली वा अंग्रेजी अक्षर र खाली ठाउँ मात्र प्रयोग गर्नुहोस्'
      : 'Use only English or Nepali letters and spaces';

  String get errPhoneRequired =>
      isNepali ? 'कृपया फोन नम्बर लेख्नुहोस्' : 'Please enter a phone number';
  String errPhoneInvalidForCountry(CountryDialCode country) {
    if (country.isoCode == 'NP') {
      return isNepali
          ? 'मान्य नेपाल मोबाइल नम्बर लेख्नुहोस् (जस्तै: 98XXXXXXXX)'
          : 'Enter a valid Nepal mobile number (e.g., 98XXXXXXXX)';
    }
    final digitsRange = country.minDigits == country.maxDigits
        ? '${country.minDigits}'
        : '${country.minDigits}–${country.maxDigits}';
    return isNepali
        ? '${country.countryName} (${country.dialCode}) को मान्य $digitsRange अंकको नम्बर लेख्नुहोस्'
        : 'Enter a valid $digitsRange-digit ${country.countryName} (${country.dialCode}) number';
  }

  String get errVitalValueRequired =>
      isNepali ? 'कृपया मापन मान लेख्नुहोस्' : 'Please enter a vital reading';
  String get errVitalBpInvalid => isNepali
      ? 'मान्य रक्तचाप लेख्नुहोस् (जस्तै: 120/78)'
      : 'Enter blood pressure as systolic/diastolic (e.g., 120/78)';
  String errVitalRangeInvalid(String range) => isNepali
      ? 'मान्य मान लेख्नुहोस् ($range)'
      : 'Enter a realistic value ($range)';

  String get errMemberNameRequired =>
      isNepali ? 'सदस्यको नाम लेख्नुहोस्' : 'Enter member name';
  String get errMemberNameTooShort => isNepali
      ? 'सदस्यको नाम कम्तीमा २ अक्षरको हुनुपर्छ'
      : 'Member name must be at least 2 characters';
  String get errMemberNameTooLong => isNepali
      ? 'सदस्यको नाम ६० अक्षरभन्दा कम हुनुपर्छ'
      : 'Member name must be 60 characters or fewer';

  String get errRxNameRequired =>
      isNepali ? 'औषधिको नाम लेख्नुहोस्' : 'Enter a medicine name';
  String get errRxNameTooShort => isNepali
      ? 'औषधिको नाम कम्तीमा २ अक्षरको हुनुपर्छ'
      : 'Medicine name must be at least 2 characters';
  String get errRxDosageRequired =>
      isNepali ? 'औषधिको मात्रा लेख्नुहोस् (जस्तै: 10 mg)' : 'Enter dosage (e.g., 10 mg)';
  String get errRxSlotsRequired => isNepali
      ? 'कम्तीमा एउटा समय छान्नुहोस्'
      : 'Select at least one schedule slot';

  String get errSummaryTitleRequired =>
      isNepali ? 'रिपोर्टको शीर्षक लेख्नुहोस्' : 'Enter a report title';
  String get errSummaryTitleTooShort => isNepali
      ? 'शीर्षक कम्तीमा २ अक्षरको हुनुपर्छ'
      : 'Report title must be at least 2 characters';
  String get errSummaryDateRequired =>
      isNepali ? 'मिति लेख्नुहोस् (YYYY-MM-DD)' : 'Enter a date (YYYY-MM-DD)';
  String get errSummaryDateInvalid => isNepali
      ? 'मान्य क्यालेन्डर मिति लेख्नुहोस् (YYYY-MM-DD)'
      : 'Enter a valid calendar date (YYYY-MM-DD)';

  // 5-Step Guided App Tour
  String tourStepProgress(int current, int total) =>
      isNepali ? 'चरण $current / $total' : 'Step $current of $total';
  String get tourSkip => isNepali ? 'छोड्नुहोस्' : 'Skip';
  String get tourBack => isNepali ? 'पछाडि' : 'Back';
  String get tourNext => isNepali ? 'अर्को' : 'Next';
  String get tourFinish => isNepali ? 'सुरु गर्नुहोस्' : 'Finish';
  String get tourBadgeLabel => isNepali ? 'निर्देशित गाइड' : 'Guided Tour';

  List<TourStepContent> get tourSteps => isNepali
      ? const <TourStepContent>[
          TourStepContent(
            title: 'परिवार सदस्य र होम ड्यासबोर्ड',
            description:
                'माथिको पट्टीबाट "सबै" वा कुनै एक सदस्य (जस्तै Rehan Bist, Durga Parajuli वा Tikaram Upadhyay) छानेर उहाँहरूको स्वास्थ्य सूचक, औषधि र रिपोर्ट हेर्नुहोस्।',
            tip: 'सुझाव: होम कार्डबाट एक ट्यापमा औषधि, रिपोर्ट वा भाइटल थप्नुहोस्।',
          ),
          TourStepContent(
            title: 'एक ट्यापमा दैनिक औषधि ट्र्याक',
            description:
                'बिहान, दिउँसो, साँझ र रातिको औषधि खाएपछि गोलो चिन्हमा एक ट्याप गर्नुहोस्। आजको प्रगति रिंग तुरुन्तै अपडेट हुन्छ।',
            tip: 'सुझाव: औषधि ट्याबमा तल दायाँको "+ औषधि" बटनबाट नयाँ औषधि थप्नुहोस्।',
          ),
          TourStepContent(
            title: 'मेडिकल रिपोर्ट र खोज सुविधा',
            description:
                'ल्याब रिपोर्ट, डिस्चार्ज सारांश र क्लिनिक नोट सुरक्षित राख्नुहोस्। श्रेणी अनुसार छान्न र तुरुन्तै खोज्न सकिन्छ।',
            tip: 'सुझाव: PDF वा फोटो फाइल सिधै रिपोर्टमा संलग्न गर्नुहोस्।',
          ),
          TourStepContent(
            title: 'ड्राफ्ट सुरक्षित गरी पछि प्रकाशित',
            description:
                'औषधि वा रिपोर्ट भर्दा बीचमै रोकिनुपरे "ड्राफ्ट सुरक्षित" थिच्नुहोस्। माथिको ड्राफ्ट पिलबाट पछि पुनः सुरु वा प्रकाशित गर्नुहोस्।',
            tip: 'सुझाव: अधुरो जानकारी अफलाइनमा पनि सुरक्षित रहन्छ।',
          ),
          TourStepContent(
            title: 'डाक्टर सारांश, डार्क मोड र द्विभाषी',
            description:
                'परिवार ट्याबबाट रक्त समूह, एलर्जी र सक्रिय औषधिहरू सहितको "डाक्टर सारांश" देखाउनुहोस्, र जुनसुकै बेला लाइट/डार्क वा EN/ने बदल्नुहोस्।',
            tip: 'सुझाव: माथिको "गाइड" बटन थिचेर यो गाइड फेरि हेर्न सकिन्छ।',
          ),
        ]
      : const <TourStepContent>[
          TourStepContent(
            title: 'Family Care Hub & Vitals',
            description:
                'Use the top member strip to view All family records or focus on Asim Upadhyay, Rehan Bist, Durga Parajuli, or Tikaram Upadhyay with live vitals and adherence.',
            tip: 'Tip: Use the Home quick action pills to add meds, upload reports, or log vitals.',
          ),
          TourStepContent(
            title: '1-Tap Daily Medication Tracking',
            description:
                'Check off Morning, Afternoon, Evening, and Night doses with one tap and watch your daily adherence ring update live.',
            tip: 'Tip: Switch to Meds and tap "+ Med" at the bottom-right to add a prescription.',
          ),
          TourStepContent(
            title: 'Medical Reports & Fast Search',
            description:
                'Keep lab results, discharge notes, and clinic visits organized with instant search, category chips, and file attachments.',
            tip: 'Tip: Tap any report card to open full clinical findings and follow-up notes.',
          ),
          TourStepContent(
            title: 'Save Drafts & Publish Anytime',
            description:
                'Need to pause midway while entering a prescription or lab report? Tap Save Draft and resume or publish later from the Drafts pill.',
            tip: 'Tip: Drafts stay saved locally even when you are offline.',
          ),
          TourStepContent(
            title: 'Doctor Summary, Dark Mode & Bilingual',
            description:
                'Open a 1-tap Doctor Summary with blood group, allergies, and active meds in Family, and toggle Light/Dark theme or English / नेपाली anytime.',
            tip: 'Tip: Replay this tour whenever you like using the Tour button in the top bar.',
          ),
        ];

  // Meds screen
  String get todaysAdherence =>
      isNepali ? 'आजको औषधि सेवन' : "Today's Adherence";
  String get noActiveDosesToday => isNepali
      ? 'आज कुनै औषधि तालिका छैन'
      : 'No active doses scheduled today';
  String dosesTakenCount(int taken, int total) => isNepali
      ? 'आज $total मध्ये $taken खुराक लिइयो'
      : '$taken of $total doses taken today';
  String todaySegment(int count) => isNepali ? 'आज ($count)' : 'Today ($count)';
  String allMedsSegment(int count) =>
      isNepali ? 'सबै औषधि ($count)' : 'All Meds ($count)';
  String get noDosesScheduledTitle =>
      isNepali ? 'कुनै खुराक तालिका छैन' : 'No doses scheduled';
  String get noDosesScheduledSubtitle => isNepali
      ? 'नयाँ औषधि थप्न "+ औषधि" थिच्नुहोस् वा अर्को सदस्य छान्नुहोस्।'
      : 'Tap + Med below to add a prescription or switch members.';
  String get noPrescriptionsTitle =>
      isNepali ? 'कुनै औषधि सूचीबद्ध छैन' : 'No prescriptions yet';
  String get noPrescriptionsSubtitle => isNepali
      ? 'सक्रिय औषधि थप्नुहोस् वा सुरक्षित ड्राफ्ट प्रकाशित गर्नुहोस्।'
      : 'Add active prescriptions or publish a saved draft.';
  String get doseTakenBadge => isNepali ? 'लिइयो' : 'Taken';
  String doseCheckboxSemantics(String name, String slot, bool taken) => isNepali
      ? '$name (${slotLabel(slot)}) खुराक ${taken ? 'नलिएको' : 'लिएको'} चिन्ह लगाउनुहोस्'
      : 'Mark $name $slot dose as ${taken ? 'not taken' : 'taken'}';
  String get editPrescriptionTooltip =>
      isNepali ? 'औषधि सम्पादन' : 'Edit prescription';
  String get deletePrescriptionTooltip =>
      isNepali ? 'औषधि हटाउनुहोस्' : 'Delete prescription';

  // Reports / Summaries screen
  String get searchSummariesHint => isNepali
      ? 'ल्याब, भेट, क्लिनिक खोज्नुहोस्...'
      : 'Search labs, visits, clinics...';
  String get clearSearchTooltip => isNepali ? 'खोज मेटाउनुहोस्' : 'Clear search';
  String get noMatchingSummariesTitle =>
      isNepali ? 'कुनै रिपोर्ट फेला परेन' : 'No matching reports';
  String get noMatchingSummariesSubtitle => isNepali
      ? 'ल्याब रिपोर्ट, डिस्चार्ज नोट वा क्लिनिक सारांश थप्न "+ अपलोड" थिच्नुहोस्।'
      : 'Tap + Upload to add a lab result, discharge note, or clinic report.';
  String get closeDetailsTooltip =>
      isNepali ? 'विवरण बन्द गर्नुहोस्' : 'Close details';
  String get keyFindingsLabel => isNepali ? 'मुख्य निष्कर्ष' : 'Key Findings';
  String get noFindingsRecorded => isNepali
      ? 'कुनै क्लिनिकल निष्कर्ष लेखिएको छैन।'
      : 'No clinical findings recorded.';
  String get followUpNotesLabel => isNepali ? 'फलो-अप नोट' : 'Follow-up Notes';
  String get deleteButton => isNepali ? 'हटाउनुहोस्' : 'Delete';
  String get doneButton => isNepali ? 'सम्पन्न' : 'Done';

  // Family screen
  String get signedInAsLabel => isNepali ? 'साइन इन खाता' : 'Signed In';
  String get signOutButton => isNepali ? 'साइन आउट' : 'Sign Out';
  String get signedOutToast =>
      isNepali ? 'सफलतापूर्वक साइन आउट भयो' : 'Signed out successfully';
  String get connectedApiTitle =>
      isNepali ? 'हेल्थ एपीआईसँग जडित' : 'Connected to Health API';
  String get offlineModeTitle => isNepali
      ? 'अफलाइन मोड · उपकरणमा सुरक्षित'
      : 'Offline Mode · Saved on Device';
  String get syncButton => isNepali ? 'सिङ्क' : 'Sync';
  String get syncingButton => isNepali ? 'सिङ्क हुँदै...' : 'Syncing...';
  String get syncSuccessToast =>
      isNepali ? 'सर्भरबाट नवीनतम डेटा सिङ्क भयो' : 'Synced latest data from server';
  String get syncOfflineToast => isNepali
      ? 'सर्भर उपलब्ध छैन — अफलाइन डेटा प्रयोग हुँदैछ'
      : 'Server unreachable — using local offline data';
  String editMemberTooltip(String name) =>
      isNepali ? '$name सम्पादन गर्नुहोस्' : 'Edit $name';
  String allergiesBanner(String list) =>
      isNepali ? 'एलर्जी: $list' : 'Allergies: $list';
  String get noKnownAllergies =>
      isNepali ? 'कुनै ज्ञात एलर्जी छैन' : 'No known allergies';
  String medsCountBadge(int count) =>
      isNepali ? '$count औषधि' : '$count Meds';
  String summariesCountBadge(int count) =>
      isNepali ? '$count रिपोर्ट' : '$count Reports';
  String get doctorSummaryButton =>
      isNepali ? 'डाक्टर सारांश' : 'Doctor Summary';
  String doctorSummaryDialogTitle(String name) =>
      isNepali ? '$name · डाक्टर सारांश' : '$name · Doctor Summary';
  String relationChip(String rel) =>
      isNepali ? 'सम्बन्ध: $rel' : 'Relation: $rel';
  String bloodChip(String bg) =>
      isNepali ? 'रक्त समूह: $bg' : 'Blood: $bg';
  String get allergiesHeading => isNepali ? 'एलर्जी' : 'Allergies';
  String get noDrugFoodAllergies => isNepali
      ? 'कुनै ज्ञात औषधि वा खाना एलर्जी छैन।'
      : 'No known drug or food allergies.';
  String activeMedsHeading(int count) =>
      isNepali ? 'सक्रिय औषधिहरू ($count)' : 'Active Medications ($count)';
  String get noneListed => isNepali ? 'सूचीबद्ध छैन।' : 'None listed.';
  String recentSummariesHeading(int count) =>
      isNepali ? 'हालका रिपोर्टहरू ($count)' : 'Recent Reports ($count)';
  String get noReportsUploaded =>
      isNepali ? 'कुनै रिपोर्ट अपलोड गरिएको छैन।' : 'No reports uploaded.';
  String get closeButton => isNepali ? 'बन्द गर्नुहोस्' : 'Close';

  // Common form actions & toasts
  String get closeTooltip => isNepali ? 'बन्द गर्नुहोस्' : 'Close';
  String get familyMemberLabel => isNepali ? 'परिवार सदस्य' : 'Family Member';
  String get saveDraftButton => isNepali ? 'ड्राफ्ट सुरक्षित' : 'Save Draft';
  String get saveButton => isNepali ? 'सुरक्षित गर्नुहोस्' : 'Save';
  String get updateButton => isNepali ? 'अपडेट गर्नुहोस्' : 'Update';
  String get removeButton => isNepali ? 'हटाउनुहोस्' : 'Remove';
  String get filePickerUnavailableToast => isNepali
      ? 'यो उपकरणमा फाइल चयन उपलब्ध छैन।'
      : 'File picker unavailable on this device.';
  String savedToDraftsToast(String title) =>
      isNepali ? '"$title" ड्राफ्टमा सुरक्षित भयो' : 'Saved "$title" to Drafts';

  // Prescription form
  String get editPrescriptionTitle =>
      isNepali ? 'औषधि सम्पादन' : 'Edit Prescription';
  String get resumePrescriptionDraftTitle =>
      isNepali ? 'औषधि ड्राफ्ट पुनः सुरु' : 'Resume Prescription Draft';
  String get addPrescriptionTitle =>
      isNepali ? 'नयाँ औषधि थप्नुहोस्' : 'Add Prescription';
  String get rxDraftRestoredBanner => isNepali
      ? 'ड्राफ्ट पुनः खुल्यो — प्रकाशित गर्नुहोस् वा ड्राफ्ट अपडेट गर्नुहोस्।'
      : 'Draft restored — save to publish or update draft.';
  String get medicineNameLabel => isNepali ? 'औषधिको नाम *' : 'Medicine Name *';
  String get medicineNameHint => isNepali ? 'जस्तै: Lisinopril' : 'e.g., Lisinopril';
  String get dosageLabel => isNepali ? 'मात्रा *' : 'Dosage *';
  String get dosageHint => isNepali ? 'जस्तै: 10 mg' : 'e.g., 10 mg';
  String get prescribedByLabel => isNepali ? 'चिकित्सक / क्लिनिक' : 'Prescribed By';
  String get prescribedByHint =>
      isNepali ? 'जस्तै: प्राथमिक स्वास्थ्य क्लिनिक' : 'e.g., Primary Care Clinic';
  String get dailyScheduleLabel => isNepali ? 'दैनिक तालिका *' : 'Daily Schedule *';
  String get instructionsLabel => isNepali ? 'निर्देशन' : 'Instructions';
  String get instructionsHint => isNepali
      ? 'जस्तै: खानापछि पानीसँग खाने'
      : 'e.g., Take after meals with water';
  String attachedFileLabel(String name) =>
      isNepali ? 'संलग्न: $name' : 'Attached: $name';
  String get attachRxDocLabel => isNepali
      ? 'प्रेस्क्रिप्सन फोटो / PDF संलग्न गर्नुहोस्'
      : 'Attach Prescription Photo / PDF';
  String get removeAttachmentLabel =>
      isNepali ? 'संलग्न फाइल हटाउनुहोस्' : 'Remove attachment';
  String get untitledPrescription =>
      isNepali ? 'शीर्षकविहीन औषधि' : 'Untitled Prescription';
  String updatedToast(String name) =>
      isNepali ? '$name अपडेट भयो' : 'Updated $name';
  String addedMedToast(String name) =>
      isNepali ? '$name औषधि सूचीमा थपियो' : 'Added $name to Meds';

  // Summary / Report form
  String get resumeSummaryDraftTitle =>
      isNepali ? 'रिपोर्ट ड्राफ्ट पुनः सुरु' : 'Resume Report Draft';
  String get uploadSummaryTitle =>
      isNepali ? 'मेडिकल रिपोर्ट अपलोड' : 'Upload Medical Report';
  String get summaryDraftRestoredBanner => isNepali
      ? 'ड्राफ्ट पुनः खुल्यो — प्रकाशित वा परिवर्तन सुरक्षित गर्नुहोस्।'
      : 'Draft restored — publish or save changes.';
  String get reportTitleLabel => isNepali ? 'रिपोर्टको शीर्षक *' : 'Report Title *';
  String get reportTitleHint =>
      isNepali ? 'जस्तै: वार्षिक रगत जाँच' : 'e.g., Annual Lipid Panel';
  String get categoryLabelHeading => isNepali ? 'श्रेणी' : 'Category';
  String get dateFieldLabel => isNepali ? 'मिति (YYYY-MM-DD) *' : 'Date (YYYY-MM-DD) *';
  String get doctorClinicLabel => isNepali ? 'क्लिनिक / अस्पताल' : 'Clinic / Hospital';
  String get doctorClinicHint =>
      isNepali ? 'जस्तै: City Medical Center' : 'e.g., Quest Labs';
  String get keyFindingsHint => isNepali
      ? 'मुख्य परीक्षण नतिजा वा निदान लेख्नुहोस्...'
      : 'Summarize primary test results or diagnosis...';
  String get followUpNotesHint => isNepali
      ? 'अर्को कदम वा क्लिनिक सल्लाह...'
      : 'Next steps or clinical recommendations...';
  String get attachReportLabel => isNepali
      ? 'ल्याब PDF / रिपोर्ट फोटो संलग्न गर्नुहोस्'
      : 'Attach Lab PDF / Report Image';
  String get untitledSummary =>
      isNepali ? 'शीर्षकविहीन रिपोर्ट' : 'Untitled Report';
  String savedSummaryToast(String title) => isNepali
      ? '"$title" रिपोर्टमा सुरक्षित भयो'
      : 'Saved "$title" to Reports';

  // Member form
  String get editMemberTitle =>
      isNepali ? 'सदस्य सम्पादन' : 'Edit Family Member';
  String get addMemberTitle =>
      isNepali ? 'नयाँ सदस्य थप्नुहोस्' : 'Add Family Member';
  String get memberNameLabel => isNepali ? 'नाम *' : 'Name *';
  String get memberNameHint =>
      isNepali ? 'जस्तै: Rehan Bist' : 'e.g., Rehan Bist';
  String get relationshipLabel => isNepali ? 'सम्बन्ध' : 'Relationship';
  String get relationshipHint =>
      isNepali ? 'जस्तै: आमा, बुबा, श्रीमान्/श्रीमती' : 'e.g., Self, Mother, Spouse';
  String get bloodGroupLabel => isNepali ? 'रक्त समूह' : 'Blood Group';
  String get allergiesFieldLabel =>
      isNepali ? 'एलर्जी (अल्पविरामले छुट्ट्याउनुहोस्)' : 'Allergies (comma separated)';
  String get allergiesFieldHint =>
      isNepali ? 'जस्तै: Penicillin, बदाम' : 'e.g., Penicillin, Peanuts';
  String get careNotesLabel => isNepali ? 'हेरचाह नोट' : 'Care Notes';
  String get careNotesHint => isNepali
      ? 'क्लिनिक, दीर्घ रोग, आपतकालीन जानकारी...'
      : 'Primary clinic, conditions, emergency notes...';
  String get updateMemberButton =>
      isNepali ? 'सदस्य अपडेट गर्नुहोस्' : 'Update Member';
  String get saveMemberButton =>
      isNepali ? 'सदस्य सुरक्षित गर्नुहोस्' : 'Save Member';
  String addedMemberToast(String name) =>
      isNepali ? '$name परिवारमा थपिनुभयो' : 'Added $name to Family';

  // Drafts sheet
  String savedDraftsTitle(int count) =>
      isNepali ? 'सुरक्षित ड्राफ्ट ($count)' : 'Saved Drafts ($count)';
  String get savedDraftsSubtitle => isNepali
      ? 'सम्पादन पुनः सुरु गर्नुहोस्, प्रकाशित गर्नुहोस् वा हटाउनुहोस्।'
      : 'Resume editing, publish immediately, or discard.';
  String get closeDraftsTooltip =>
      isNepali ? 'ड्राफ्ट बन्द गर्नुहोस्' : 'Close drafts';
  String get noPendingDrafts => isNepali
      ? 'सबै पूरा भयो — कुनै बाँकी ड्राफ्ट छैन'
      : 'All caught up — no pending drafts';
  String get resumeButton => isNepali ? 'पुनः सुरु' : 'Resume';
  String get publishButton => isNepali ? 'प्रकाशित' : 'Publish';
  String get deleteDraftTooltip =>
      isNepali ? 'ड्राफ्ट हटाउनुहोस्' : 'Delete draft';
  String publishedDraftToast(String title, bool isRx) => isNepali
      ? '"$title" ${isRx ? 'औषधि' : 'रिपोर्टहरू'}मा प्रकाशित भयो'
      : 'Published "$title" to ${isRx ? 'Meds' : 'Reports'}';

  String formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return isNepali ? 'भर्खरै' : 'Just now';
    if (diff.inMinutes < 60) {
      return isNepali ? '${diff.inMinutes} मिनेट अघि' : '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return isNepali ? '${diff.inHours} घण्टा अघि' : '${diff.inHours}h ago';
    }
    return isNepali ? '${diff.inDays} दिन अघि' : '${diff.inDays}d ago';
  }

  // ---------------------------------------------------------------------------
  // Top Bar: Alerts & SOS 102
  // ---------------------------------------------------------------------------
  String get sosButtonLabel => 'SOS 102';
  String get sosTooltip => isNepali
      ? 'नेपाल आपतकालीन, एम्बुलेन्स १०२ र रक्त हब खोल्नुहोस्'
      : 'Open Nepal Emergency, 102 Ambulance & Blood Hub';
  String get alertsTooltip =>
      isNepali ? 'सूचना केन्द्र खोल्नुहोस्' : 'Open alert notifications';
  String alertsSemantics(int unread) => isNepali
      ? 'सूचनाहरू ($unread नपढिएको)'
      : 'Notifications ($unread unread)';

  // ---------------------------------------------------------------------------
  // Home Dashboard 2x2 KPI Cards & Overdue Medication Watch
  // ---------------------------------------------------------------------------
  String get kpiAdherenceTitle => isNepali ? 'दैनिक सेवन' : 'Adherence';
  String get kpiOverdueTitle => isNepali ? 'बाँकी निगरानी' : 'Overdue Watch';
  String kpiOverdueCount(int count) => isNepali
      ? (count == 0 ? 'सबै समयमै' : '$count खुराक बाँकी')
      : (count == 0 ? 'All on track' : '$count pending');
  String get kpiBloodSosTitle => isNepali ? 'रक्त र SOS' : 'Blood & SOS';
  String get kpiBloodHubSubtitle =>
      isNepali ? 'नेपाल १०२ · रक्त हब' : 'Nepal 102 · Blood Hub';
  String get kpiAmbulanceTitle =>
      isNepali ? 'एम्बुलेन्स GPS' : 'Ambulance GPS';
  String kpiAmbulanceEta(int mins) =>
      isNepali ? 'प्रस्थान · $mins मिनेट' : 'ETA $mins min';
  String kpiAmbulanceEnRoute(int mins) =>
      isNepali ? 'बाटोमा · $mins मिनेट' : 'En Route · ${mins}m';
  String get kpiAmbulanceArrived => isNepali ? 'पुग्यो' : 'Arrived';
  String get kpiAmbulanceSynced => isNepali ? 'GPS सिङ्क छ' : 'GPS Synced';
  String get kpiAmbulanceReady => isNepali ? 'लोकेसन सिङ्क' : 'Tap to Sync';

  String get overdueWatchHeading =>
      isNepali ? 'औषधि हेरचाह निगरानी' : 'Overdue Medication Watch';
  String overdueMoreBadge(int extra) =>
      isNepali ? '+$extra अन्य' : '+$extra more';
  String overdueDueSubtitle(String slot, String dueLabel) => isNepali
      ? '${slotLabel(slot)} तालिका · समय: $dueLabel'
      : '$slot window · Due $dueLabel';
  String get autoDraftButton => isNepali ? 'अटो-ड्राफ्ट' : 'Auto-Draft';
  String get markTakenButton => isNepali ? 'लिइयो' : 'Mark Taken';
  String doseMarkedTakenToast(String medName) => isNepali
      ? '$medName लिएको रूपमा दर्ता भयो'
      : 'Marked $medName as taken';

  // ---------------------------------------------------------------------------
  // Member Optional Phone & Emergency Contact Fields
  // ---------------------------------------------------------------------------
  String get memberPhoneLabel =>
      isNepali ? 'फोन नम्बर (वैकल्पिक)' : 'Phone Number (Optional)';
  String get memberPhoneHint =>
      isNepali ? 'जस्तै: +977-9841XXXXXX' : 'e.g., +977-9841XXXXXX';
  String get emergencyContactNameLabel => isNepali
      ? 'आपतकालीन सम्पर्क नाम'
      : 'Emergency Contact Name';
  String get emergencyContactNameHint =>
      isNepali ? 'जस्तै: Rehan Bist' : 'e.g., Rehan Bist';
  String get emergencyContactPhoneLabel => isNepali
      ? 'आपतकालीन सम्पर्क फोन'
      : 'Emergency Contact Phone';
  String get emergencyContactPhoneHint =>
      isNepali ? 'जस्तै: +977-9841XXXXXX' : 'e.g., +977-9841XXXXXX';
  String emergencyContactLine(String name, String phone) => isNepali
      ? 'आपतकालीन: $name ($phone)'
      : 'Emergency: $name ($phone)';

  // ---------------------------------------------------------------------------
  // Nepal Emergency Hub, Ambulance 102 GPS Sync & Blood Compatibility
  // ---------------------------------------------------------------------------
  String get emergencyHubTitle =>
      isNepali ? 'नेपाल आपतकालीन र रक्त हब' : 'Nepal Emergency & Blood Hub';
  String get emergencyHubSubtitle => isNepali
      ? 'द्रुत डायल, १०२ एम्बुलेन्स GPS र रक्त समूह अनुकूलता'
      : 'Quick-dial hotlines, 102 Ambulance GPS & Blood Compatibility';
  String get quickDialHeading =>
      isNepali ? 'नेपाल आपतकालीन द्रुत डायल' : 'Nepal Emergency Quick-Dial';
  String get tapToCopyDialHint => isNepali
      ? 'कल वा कपी गर्न ट्याप'
      : 'Tap to call or copy';
  String copiedNumberToast(String name, String number) => isNepali
      ? '$name ($number) क्लिपबोर्डमा कपी भयो'
      : 'Copied $name ($number) to clipboard';
  String callLoggedToast(String name, String number) => isNepali
      ? '$name ($number) कपी र कल लग सुरक्षित भयो'
      : 'Call logged & copied: $name ($number)';
  String get callConfirmTitle =>
      isNepali ? 'आपतकालीन सम्पर्क' : 'Emergency Contact';
  String get copyNumberButton => isNepali ? 'कपी' : 'Copy';
  String get callAndLogButton => isNepali ? 'कल र लग' : 'Call & Log';
  String get featuredHospitalBadge =>
      isNepali ? '#१ प्रमाणित' : '#1 Verified';

  String get ambulanceTrackerHeading => isNepali
      ? 'एम्बुलेन्स १०२ GPS सिङ्क र ट्र्याकर'
      : 'Ambulance 102 GPS Sync & Tracker';
  String get ambulancePatientLabel =>
      isNepali ? 'बिरामी छान्नुहोस्' : 'Patient';
  String get gpsCoordinatesLabel =>
      isNepali ? 'GPS निर्देशांक' : 'GPS Coordinates';
  String get landmarkFieldLabel =>
      isNepali ? 'नजिकको स्थान / ल्यान्डमार्क' : 'Nearby Landmark / Address';
  String get landmarkFieldHint => isNepali
      ? 'जस्तै: लाजिम्पाट चोक, काठमाडौं'
      : 'e.g., Lazimpat Chowk, Kathmandu';
  String get syncGpsButton => isNepali ? 'GPS सिङ्क' : 'Sync GPS';
  String get dispatch102Button => isNepali ? '१०२ पठाउनुहोस्' : 'Dispatch 102';
  String get endDispatchButton => isNepali ? 'रद्द' : 'Cancel';
  String get completeDispatchButton => isNepali ? 'सम्पन्न' : 'Done';
  String get dispatchStepSynced => isNepali ? 'GPS सिङ्क' : 'GPS Sync';
  String get dispatchStepDispatched => isNepali ? 'प्रस्थान' : 'Dispatched';
  String get dispatchStepEnRoute => isNepali ? 'बाटोमा' : 'En Route';
  String get dispatchStepArrived => isNepali ? 'पुग्यो' : 'Arrived';
  String get markEnRouteButton => isNepali ? 'बाटोमा' : 'En Route';
  String get markArrivedButton => isNepali ? 'पुग्यो' : 'Arrived';
  String ambulanceDispatchedBanner(int etaMins) => isNepali
      ? 'एम्बुलेन्स १०२ प्रस्थान भयो · अनुमानित समय $etaMins मिनेट'
      : 'Ambulance 102 Dispatched · Live ETA $etaMins min';
  String ambulanceEnRouteBanner(int etaMins) => isNepali
      ? 'एम्बुलेन्स १०२ बाटोमा छ · अनुमानित समय $etaMins मिनेट'
      : 'Ambulance 102 En Route · Live ETA $etaMins min';
  String get ambulanceArrivedBanner => isNepali
      ? 'एम्बुलेन्स १०२ स्थानमा आइपुग्यो'
      : 'Ambulance 102 Arrived at Location';
  String get ambulanceSyncedBanner => isNepali
      ? 'काठमाडौं GPS लोकेसन सिङ्क भयो — १०२ का लागि तयार'
      : 'Kathmandu GPS coordinates synced — ready for 102 dispatch';
  String get gpsSyncedToast => isNepali
      ? 'एम्बुलेन्स GPS लोकेसन सिङ्क भयो (27.7172, 85.3240)'
      : 'Ambulance GPS location synced (27.7172, 85.3240)';
  String ambulanceDispatchedToast(String memberName) => isNepali
      ? '$memberName का लागि एम्बुलेन्स १०२ डिस्प्याच दर्ता भयो'
      : 'Ambulance 102 dispatch logged for $memberName';
  String get ambulanceEnRouteToast => isNepali
      ? 'स्थिति अपडेट: एम्बुलेन्स १०२ बाटोमा छ (४ मिनेट)'
      : 'Status updated: Ambulance 102 En Route (ETA 4 min)';
  String get ambulanceArrivedToast => isNepali
      ? 'स्थिति अपडेट: एम्बुलेन्स १०२ आइपुग्यो'
      : 'Status updated: Ambulance 102 Arrived';
  String get ambulanceCancelledToast => isNepali
      ? 'एम्बुलेन्स १०२ ट्र्याकर रद्द गरियो'
      : 'Ambulance 102 dispatch cancelled';

  String get bloodCompatibilityHeading => isNepali
      ? 'पारिवारिक रक्त समूह अनुकूलता'
      : 'Family Blood Group Compatibility';
  String get canReceiveFromLabel =>
      isNepali ? 'रक्त लिन मिल्ने (Receive)' : 'Can Receive From';
  String get canDonateToLabel =>
      isNepali ? 'रक्त दिन मिल्ने (Donate)' : 'Can Donate To';
  String get universalDonorTag =>
      isNepali ? 'सार्वभौमिक दाता (Universal Donor)' : 'Universal Donor';
  String get universalRecipientTag => isNepali
      ? 'सार्वभौमिक प्रापक (Universal Recipient)'
      : 'Universal Recipient';
  String get requestBloodDraftButton =>
      isNepali ? 'रक्त अनुरोध ड्राफ्ट बनाउनुहोस्' : 'Request Blood Draft';
  String get kathmanduHospitalsHeading =>
      isNepali ? 'प्रमुख काठमाडौं अस्पतालहरू' : 'Major Kathmandu Hospitals';

  // ---------------------------------------------------------------------------
  // Caregiver Auto-Draft Message Sheet
  // ---------------------------------------------------------------------------
  String get caregiverDraftTitle => isNepali
      ? 'केयरगिभर सन्देश ड्राफ्ट'
      : 'Caregiver Auto-Draft Message';
  String get caregiverDraftSubtitle => isNepali
      ? 'स्वचालित द्विभाषी सन्देश सम्पादन, कपी वा ड्राफ्ट सुरक्षित गर्नुहोस्'
      : 'Edit, copy, save to Drafts, or log caregiver outreach';
  String get toneHeading => isNepali ? 'सन्देशको टोन' : 'Message Tone';
  String get toneGentle => isNepali ? 'सौम्य' : 'Gentle';
  String get toneUrgent => isNepali ? 'जरुरी' : 'Urgent';
  String get toneSos => isNepali ? 'SOS आपतकालीन' : 'SOS';
  String get messageLangHeading => isNepali ? 'सन्देश भाषा' : 'Message Language';
  String get messageTextLabel =>
      isNepali ? 'सन्देश विवरण (सम्पादन योग्य)' : 'Message Text (Editable)';
  String get copyTextButton => isNepali ? 'कपी गर्नुहोस्' : 'Copy Text';
  String get logCommunicationButton =>
      isNepali ? 'सम्पर्क लग सुरक्षित' : 'Log Communication';
  String get recentCommsHeading =>
      isNepali ? 'हालका केयरगिभर लगहरू' : 'Recent Communication Log';
  String get noCommsYet => isNepali
      ? 'अहिलेसम्म कुनै सन्देश लग गरिएको छैन।'
      : 'No caregiver messages logged yet.';
  String get messageCopiedToast =>
      isNepali ? 'सन्देश क्लिपबोर्डमा कपी भयो' : 'Message copied to clipboard';
  String get commLoggedToast =>
      isNepali ? 'केयरगिभर सन्देश लगमा सुरक्षित भयो' : 'Communication logged';
  String get enterMessageFirstToast => isNepali
      ? 'कृपया पहिले सन्देश लेख्नुहोस्'
      : 'Please enter a message first';
  String draftPublishedMessageToast(String title) => isNepali
      ? '"$title" केयरगिभर लगमा प्रकाशित भयो'
      : 'Logged "$title" to communications';

  // ---------------------------------------------------------------------------
  // Alert Notifications Center Sheet
  // ---------------------------------------------------------------------------
  String get alertsCenterTitle =>
      isNepali ? 'सूचना केन्द्र' : 'Alert Notifications';
  String alertsUnreadSubtitle(int unread) => isNepali
      ? (unread == 0 ? 'सबै सूचना पढिसकियो' : '$unread नपढिएको सूचना')
      : (unread == 0 ? 'All alerts caught up' : '$unread unread alerts');
  String get markAllReadButton =>
      isNepali ? 'सबै पढियो' : 'Mark All Read';
  String get allAlertsReadToast =>
      isNepali ? 'सबै सूचना पढिएको चिन्ह लगाइयो' : 'All alerts marked as read';
  String get alertFilterAll => isNepali ? 'सबै' : 'All';
  String get alertFilterUnread => isNepali ? 'नपढिएको' : 'Unread';
  String get alertFilterCritical => isNepali ? 'अति जरुरी' : 'Critical';
  String get alertFilterMeds => isNepali ? 'औषधि' : 'Meds';
  String get noAlertsMatchTitle =>
      isNepali ? 'कुनै सूचना छैन' : 'No alerts here';
  String get noAlertsMatchSubtitle => isNepali
      ? 'यो श्रेणीमा कुनै सक्रिय सूचना छैन।'
      : 'No alerts match this filter right now.';
  String get markReadButton => isNepali ? 'पढियो' : 'Mark Read';
  String get openEmergencyButton =>
      isNepali ? 'आपतकालीन हब' : 'Emergency Hub';
  String get readBadgeLabel => isNepali ? 'पढियो' : 'Read';

  // Additional concise actions & interactive feedback toasts
  String get editButton => isNepali ? 'सम्पादन' : 'Edit';
  String get copySummaryButton => isNepali ? 'कपी' : 'Copy';
  String summaryCopiedToast(String name) => isNepali
      ? '$name को डाक्टर सारांश कपी भयो'
      : 'Copied doctor summary for $name';
  String attachmentReadyToast(String fileName) => isNepali
      ? 'संलग्न फाइल नाम कपी भयो: $fileName'
      : 'Copied attachment name: $fileName';
  String deletedSummaryToast(String title) =>
      isNepali ? '"$title" रिपोर्ट हटाइयो' : 'Deleted "$title"';
  String deletedPrescriptionToast(String name) =>
      isNepali ? '$name औषधि सूचीबाट हटाइयो' : 'Removed $name from Meds';
  String get deletedDraftToast =>
      isNepali ? 'ड्राफ्ट हटाइयो' : 'Draft deleted';

  // ---------------------------------------------------------------------------
  // 7-Day Adherence Bar Chart, Pill Supply & 1-Tap Refill (+30d), Guided Tour
  // ---------------------------------------------------------------------------
  String get weeklyAdherenceHeading =>
      isNepali ? '७-दिने औषधि सेवन' : '7-Day Adherence';
  String weeklyAdherenceAvg(int pct) =>
      isNepali ? 'औसत $pct%' : 'Avg $pct%';

  String weekdayShort(int weekday) {
    if (isNepali) {
      switch (weekday) {
        case 1:
          return 'सोम';
        case 2:
          return 'मंगल';
        case 3:
          return 'बुध';
        case 4:
          return 'बिहि';
        case 5:
          return 'शुक्र';
        case 6:
          return 'शनि';
        case 7:
        default:
          return 'आइत';
      }
    }
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
      default:
        return 'Sun';
    }
  }

  String lowSupplyBadge(int days) =>
      isNepali ? 'कम: $days दिन' : 'Low: ${days}d';
  String supplyDaysBadge(int days) =>
      isNepali ? '$days दिन बाँकी' : '${days}d left';
  String get refillButton => isNepali ? 'रिफिल' : 'Refill';
  String get refillAdd30Button => isNepali ? 'रिफिल +३० दिन' : 'Refill +30d';
  String refilledPrescriptionToast(String name, int totalDays) => isNepali
      ? '$name +३० दिन रिफिल भयो (जम्मा $totalDays दिन)'
      : 'Refilled $name (+30d · ${totalDays}d supply)';

  String get composeSosMessageButton =>
      isNepali ? 'नयाँ SOS सन्देश' : 'New SOS Draft';
  String get guidedTourCardTitle =>
      isNepali ? 'निर्देशित एप गाइड' : 'Guided App Tour';
  String get guidedTourCardSubtitle => isNepali
      ? '५-चरणको स्वास्थ्य एप गाइड फेरि हेर्नुहोस्'
      : 'Replay the 5-step clinical overview anytime';
}
