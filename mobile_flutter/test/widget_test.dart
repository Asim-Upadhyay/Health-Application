import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:health_app/l10n/app_strings.dart';
import 'package:health_app/main.dart';
import 'package:health_app/models/health_models.dart';
import 'package:health_app/services/health_repository.dart';
import 'package:health_app/state/health_store.dart';
import 'package:health_app/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  HealthStore createUnauthenticatedStore() {
    return HealthStore(
      repository: HealthRepository(enableNetwork: false),
    );
  }

  HealthStore createAuthenticatedStore({
    bool tourSeen = true,
    AppLanguage language = AppLanguage.en,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return HealthStore(
      repository: HealthRepository(enableNetwork: false),
      initialUser: const AuthUser(
        name: 'Asim Upadhyay',
        phone: '+9779801000001',
      ),
      initialTourSeen: tourSeen,
      initialLanguage: language,
      initialThemeMode: themeMode,
    );
  }

  testWidgets(
      'AuthScreen supports Country Code selector, strict validation, Google fallback, sign-in auto-tour, and sign-out',
      (WidgetTester tester) async {
    final store = createUnauthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Unauthenticated users land on AuthScreen with Country Code dropdown
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.byKey(const Key('auth_name_field')), findsOneWidget);
    expect(find.byKey(const Key('auth_country_code_dropdown')), findsOneWidget);
    expect(find.byKey(const Key('auth_phone_field')), findsOneWidget);
    expect(find.text('🇳🇵 +977'), findsOneWidget);

    // Tap Google button -> displays graceful fallback note
    await tester.ensureVisible(find.byKey(const Key('auth_google_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth_google_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_google_fallback_note')), findsOneWidget);

    // Switch Country Code to United States (🇺🇸 +1)
    await tester.ensureVisible(
      find.byKey(const Key('auth_country_code_dropdown')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth_country_code_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('🇺🇸 +1').last);
    await tester.pumpAndSettle();
    expect(find.text('🇺🇸 +1'), findsOneWidget);

    // Enter invalid name (contains digits) & invalid phone -> blocked with inline errors
    await tester.enterText(
      find.byKey(const Key('auth_name_field')),
      'Asim123',
    );
    await tester.enterText(
      find.byKey(const Key('auth_phone_field')),
      '12345',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Use only English or Nepali letters and spaces'),
      findsOneWidget,
    );
    expect(
      find.text('Enter a valid 10-digit United States (+1) number'),
      findsOneWidget,
    );
    expect(store.isAuthenticated, isFalse);

    // Enter valid name & US phone -> normalizes with +1, signs in, and auto-opens 5-step Tour
    await tester.enterText(
      find.byKey(const Key('auth_name_field')),
      'Asim Upadhyay',
    );
    await tester.enterText(
      find.byKey(const Key('auth_phone_field')),
      '4155551234',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth_submit_button')));
    await tester.pumpAndSettle();

    expect(store.isAuthenticated, isTrue);
    expect(store.currentUser?.name, 'Asim Upadhyay');
    expect(store.currentUser?.phone, '+14155551234');

    // Guided App Tour auto-opens once after first sign-in
    expect(find.byKey(const Key('app_tour_dialog')), findsOneWidget);
    expect(find.textContaining('Step 1 of 5'), findsOneWidget);

    // Skip tour to interact with main app
    await tester.tap(find.byKey(const Key('tour_skip_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_tour_dialog')), findsNothing);
    expect(find.text('Home'), findsOneWidget);

    // Navigate to Family tab and Sign Out
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.text('Asim Upadhyay'), findsWidgets);
    await tester.tap(find.byKey(const Key('family_sign_out_button')));
    await tester.pumpAndSettle();

    expect(store.isAuthenticated, isFalse);
    expect(find.text('Sign in to continue'), findsOneWidget);
  });

  testWidgets(
      'Light Mode & Dark Mode toggle works across AuthScreen, AppTopBar, and FamilyScreen and persists',
      (WidgetTester tester) async {
    // 1. Toggle on AuthScreen
    final unauthStore = createUnauthenticatedStore();
    await tester.pumpWidget(HealthApp(store: unauthStore));
    await tester.pumpAndSettle();

    expect(unauthStore.themeMode, ThemeMode.light);
    Scaffold authScaffold = tester.widget(find.byType(Scaffold).first);
    expect(authScaffold.backgroundColor, AppColors.scaffoldBg);

    await tester.tap(find.byKey(const Key('auth_theme_toggle')));
    await tester.pumpAndSettle();

    expect(unauthStore.themeMode, ThemeMode.dark);
    authScaffold = tester.widget(find.byType(Scaffold).first);
    expect(authScaffold.backgroundColor, AppColors.darkScaffoldBg);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('health_app_theme_mode_v1'), 'dark');

    // 2. Toggle on AppTopBar & FamilyScreen when authenticated
    final store = createAuthenticatedStore(themeMode: ThemeMode.light);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      HealthApp(key: const ValueKey('authed_theme_app'), store: store),
    );
    await tester.pumpAndSettle();

    expect(store.themeMode, ThemeMode.light);
    await tester.tap(find.byKey(const Key('top_bar_theme_toggle')));
    await tester.pumpAndSettle();
    expect(store.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byKey(const Key('home_hero_care_card'))))
          .scaffoldBackgroundColor,
      AppColors.darkScaffoldBg,
    );

    // Switch back to Light from FamilyScreen Appearance card
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('family_theme_toggle')));
    await tester.pumpAndSettle();
    expect(store.themeMode, ThemeMode.light);
    expect(
      (await SharedPreferences.getInstance())
          .getString('health_app_theme_mode_v1'),
      'light',
    );
  });

  testWidgets(
      'Flagship 4-tab layout renders Home hero adherence ring, horizontal vitals, and Log Vital flow',
      (WidgetTester tester) async {
    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // 4 bottom tabs
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Meds'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);

    // Real family member switcher chips
    expect(find.byKey(const Key('member_chip_all')), findsOneWidget);
    expect(find.text('Asim Upadhyay'), findsWidgets);
    expect(find.text('Sami'), findsWidgets);
    expect(find.text('Durga Parajuli'), findsWidgets);

    // Clinical System v4 Hero Care Card & circular adherence ring
    expect(find.byKey(const Key('home_hero_care_card')), findsOneWidget);
    expect(find.byKey(const Key('home_adherence_ring')), findsOneWidget);
    expect(find.text('14%'), findsOneWidget);
    expect(find.text('1 of 7 doses taken today'), findsOneWidget);
    expect(find.byKey(const Key('home_quick_add_med')), findsOneWidget);
    expect(find.byKey(const Key('home_quick_upload')), findsOneWidget);
    expect(find.byKey(const Key('home_quick_log_vital')), findsOneWidget);

    // Horizontal Health Vitals cards (scroll down past KPI & Overdue cards)
    final homeScrollable = find
        .descendant(
          of: find.byKey(const Key('home_dashboard_list')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('home_vitals_section')),
      180,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_vitals_section')), findsOneWidget);
    expect(find.byKey(const Key('vital_card_blood_pressure')), findsOneWidget);
    expect(find.byKey(const Key('vital_card_blood_sugar')), findsOneWidget);
    expect(find.text('118/76'), findsOneWidget);
    expect(find.text('104'), findsOneWidget);

    // 1-tap dose check from Home updates adherence ring live (1/6 -> 2/6 = 33%)
    await tester.scrollUntilVisible(
      find.byKey(const Key('home_dose_check_rx_2_Morning')),
      180,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_dose_check_rx_2_Morning')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('home_hero_care_card')),
      -220,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('29%'), findsOneWidget);
    expect(find.text('2 of 7 doses taken today'), findsOneWidget);

    // Open Log Vital sheet, test BP validation, and save new reading
    await tester.tap(find.byKey(const Key('home_quick_log_vital')));
    await tester.pumpAndSettle();

    expect(find.text('Log Health Vital'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('vital_value_field')), 'bad');
    await tester.tap(find.byKey(const Key('vital_save_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter blood pressure as systolic/diastolic (e.g., 120/78)'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('vital_value_field')),
      '122/79',
    );
    await tester.tap(find.byKey(const Key('vital_save_button')));
    await tester.pumpAndSettle();

    // Updated latest BP reading now appears on Home card
    await tester.scrollUntilVisible(
      find.byKey(const Key('home_vitals_section')),
      180,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('122/79'), findsOneWidget);
  });

  testWidgets('EN ↔ नेपाली language toggle translates 5-tab UI and persists',
      (WidgetTester tester) async {
    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Health App'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Meds'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);

    // Toggle to Nepali
    await tester.tap(find.byKey(const Key('top_bar_lang_toggle')));
    await tester.pumpAndSettle();

    expect(store.language, AppLanguage.ne);
    expect(find.text('हेल्थ एप'), findsOneWidget);
    expect(find.text('होम'), findsOneWidget);
    expect(find.text('औषधि'), findsOneWidget);
    expect(find.text('आकस्मिक'), findsOneWidget);
    expect(find.text('रिपोर्ट'), findsOneWidget);
    expect(find.text('परिवार'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('health_app_language_v1'), 'ne');

    // Toggle back to English
    await tester.tap(find.byKey(const Key('top_bar_lang_toggle')));
    await tester.pumpAndSettle();
    expect(store.language, AppLanguage.en);
    expect(find.text('Health App'), findsOneWidget);
  });

  testWidgets('5-step Guided App Tour replays from Family tab with Next, Back, and Finish',
      (WidgetTester tester) async {
    final store = createAuthenticatedStore(tourSeen: true);
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('app_tour_dialog')), findsNothing);

    await tester.tap(find.byKey(const Key('nav_tab_family')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('family_tour_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('app_tour_dialog')), findsOneWidget);
    expect(find.textContaining('Step 1 of 5'), findsOneWidget);
    expect(find.byKey(const Key('tour_back_button')), findsNothing);

    await tester.tap(find.byKey(const Key('tour_next_button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 2 of 5'), findsOneWidget);
    expect(find.byKey(const Key('tour_back_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tour_back_button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 1 of 5'), findsOneWidget);

    for (var expectedStep = 2; expectedStep <= 5; expectedStep++) {
      await tester.tap(find.byKey(const Key('tour_next_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step $expectedStep of 5'), findsOneWidget);
    }

    expect(find.byKey(const Key('tour_finish_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tour_finish_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_tour_dialog')), findsNothing);
  });

  testWidgets(
      'Meds tab dose checking, Save Draft -> Publish, and Resume Report Draft work end-to-end',
      (WidgetTester tester) async {
    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Switch to Meds tab
    await tester.tap(find.text('Meds'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 7 doses taken today'), findsOneWidget);
    expect(find.text('Drafts (1)'), findsOneWidget);

    // 1-tap dose toggle on Meds tab
    final medsScrollable = find
        .descendant(
          of: find.byKey(const Key('meds_list_view')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('dose_check_rx_2_Morning')),
      140,
      scrollable: medsScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dose_check_rx_2_Morning')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('adherence_counter_text')),
      -180,
      scrollable: medsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('2 of 7 doses taken today'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('dose_check_rx_2_Morning')),
      140,
      scrollable: medsScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dose_check_rx_2_Morning')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('adherence_counter_text')),
      -180,
      scrollable: medsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('1 of 7 doses taken today'), findsOneWidget);

    // Open Add Prescription bottom sheet via Meds FAB -> Save Draft
    await tester.tap(find.byKey(const Key('primary_fab')));
    await tester.pumpAndSettle();
    expect(find.text('Add Prescription'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('rx_name_field')), 'Lisinopril');
    await tester.enterText(find.byKey(const Key('rx_dosage_field')), '10 mg');
    await tester.tap(find.byKey(const Key('rx_save_draft_button')));
    await tester.pumpAndSettle();

    expect(find.text('Drafts (2)'), findsOneWidget);
    expect(find.text('Lisinopril'), findsNothing);

    // Open Drafts sheet -> Publish Lisinopril into active Meds
    await tester.tap(find.byKey(const Key('drafts_pill_button')));
    await tester.pumpAndSettle();
    expect(find.text('Saved Drafts (2)'), findsOneWidget);

    final lisinoprilDraft = store.drafts.firstWhere(
      (d) => d.title == 'Lisinopril',
    );
    await tester.tap(find.byKey(Key('draft_publish_${lisinoprilDraft.id}')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Close drafts'));
    await tester.pumpAndSettle();

    expect(find.text('Drafts (1)'), findsOneWidget);
    expect(find.text('Lisinopril'), findsOneWidget);
    expect(find.text('1 of 8 doses taken today'), findsOneWidget);

    // Resume seeded summary draft and save into Reports
    await tester.tap(find.byKey(const Key('drafts_pill_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('draft_resume_draft_seed_1')));
    await tester.pumpAndSettle();

    expect(find.text('Resume Report Draft'), findsOneWidget);
    expect(find.text('Knee X-Ray Follow-up Notes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('summary_save_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('drafts_pill_button')), findsNothing);
    expect(find.text('Knee X-Ray Follow-up Notes'), findsOneWidget);
  });

  testWidgets('Strict form validation across Prescription, Report, and Member forms',
      (WidgetTester tester) async {
    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // 1. Prescription form validation on Meds tab
    await tester.tap(find.text('Meds'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('primary_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('rx_name_field')), 'A');
    await tester.tap(find.byKey(const Key('rx_slot_Morning')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rx_save_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Medicine name must be at least 2 characters'),
      findsOneWidget,
    );
    expect(find.text('Enter dosage (e.g., 10 mg)'), findsOneWidget);
    expect(find.text('Select at least one schedule slot'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // 2. Report form validation on Reports tab
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('primary_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('summary_title_field')), 'X');
    await tester.enterText(
      find.byKey(const Key('summary_date_field')),
      '2026-02-30',
    );
    await tester.tap(find.byKey(const Key('summary_save_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Report title must be at least 2 characters'),
      findsOneWidget,
    );
    expect(
      find.text('Enter a valid calendar date (YYYY-MM-DD)'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // 3. Member form validation & Doctor Summary on Family tab
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('doctor_summary_mem_me')));
    await tester.pumpAndSettle();
    expect(find.text('Asim Upadhyay · Doctor Summary'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('primary_fab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('member_name_field')), 'B');
    await tester.tap(find.byKey(const Key('member_save_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Member name must be at least 2 characters'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Accessibility & mobile ergonomics: key interactive controls >= 48dp with zero overflow on 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Decluttered top bar interactive targets >= 48dp (Alerts, Theme, Lang, Drafts)
    for (final key in const <Key>[
      Key('top_bar_alerts_button'),
      Key('top_bar_theme_toggle'),
      Key('top_bar_lang_toggle'),
      Key('drafts_pill_button'),
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.height, greaterThanOrEqualTo(48.0));
      expect(size.width, greaterThanOrEqualTo(48.0));
    }

    // Hero quick action pills >= 48dp height
    for (final key in const <Key>[
      Key('home_quick_add_med'),
      Key('home_quick_upload'),
      Key('home_quick_log_vital'),
    ]) {
      expect(
        tester.getSize(find.byKey(key)).height,
        greaterThanOrEqualTo(48.0),
      );
    }

    // FAB & Bottom NavigationBar >= 48dp
    expect(
      tester.getSize(find.byKey(const Key('primary_fab'))).height,
      greaterThanOrEqualTo(48.0),
    );
    expect(
      tester.getSize(find.byKey(const Key('main_bottom_nav'))).height,
      greaterThanOrEqualTo(48.0),
    );

    // Switch to Nepali + Dark Mode on 390px width to confirm zero overflow
    await tester.tap(find.byKey(const Key('top_bar_lang_toggle')));
    await tester.tap(find.byKey(const Key('top_bar_theme_toggle')));
    await tester.pumpAndSettle();

    // Switch to Meds tab and check 48dp dose checkbox & segment buttons
    await tester.tap(find.text('औषधि'));
    await tester.pumpAndSettle();

    final doseCheckSize =
        tester.getSize(find.byKey(const Key('dose_check_rx_1_Morning')));
    expect(doseCheckSize.width, greaterThanOrEqualTo(48.0));
    expect(doseCheckSize.height, greaterThanOrEqualTo(48.0));

    final segmentSize =
        tester.getSize(find.byKey(const Key('meds_segment_today')));
    expect(segmentSize.height, greaterThanOrEqualTo(48.0));
  });

  testWidgets(
      'Nepal Emergency Hub: 2-col quick-dial, Ambulance 102 GPS sync, Dispatch ETA, and equal button widths at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Verify 2x2 KPI dashboard summary cards on Home
    expect(find.byKey(const Key('home_kpi_grid')), findsOneWidget);
    expect(find.byKey(const Key('kpi_card_adherence')), findsOneWidget);
    expect(find.byKey(const Key('kpi_card_overdue')), findsOneWidget);
    expect(find.byKey(const Key('kpi_card_blood_sos')), findsOneWidget);
    expect(find.byKey(const Key('kpi_card_ambulance_gps')), findsOneWidget);

    // Open dedicated SOS tab via 5-tab bottom navigation
    await tester.tap(find.byKey(const Key('nav_tab_sos')));
    await tester.pumpAndSettle();

    expect(find.text('Nepal Emergency & Blood Hub'), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_102')), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_100')), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_101')), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_103')), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_1115')), findsOneWidget);
    expect(find.byKey(const Key('quick_dial_np_redcross_blood')), findsOneWidget);

    // Scroll to Ambulance 102 GPS card and check equal button widths
    await tester.scrollUntilVisible(
      find.byKey(const Key('ambulance_dispatch_102_button')),
      180,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('emergency_hub_scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    final syncSize =
        tester.getSize(find.byKey(const Key('ambulance_sync_gps_button')));
    final dispatchSize =
        tester.getSize(find.byKey(const Key('ambulance_dispatch_102_button')));
    expect((syncSize.width - dispatchSize.width).abs(), lessThan(1.0));
    expect(syncSize.height, greaterThanOrEqualTo(46.0));
    expect(dispatchSize.height, greaterThanOrEqualTo(46.0));

    // Edit landmark, Sync GPS, then Dispatch 102 -> verifies live ETA & critical alert
    await tester.enterText(
      find.byKey(const Key('ambulance_landmark_field')),
      'Maharajgunj Ring Road, Kathmandu',
    );
    await tester.tap(find.byKey(const Key('ambulance_sync_gps_button')));
    await tester.pumpAndSettle();

    expect(store.isLocationSynced, isTrue);
    expect(find.byKey(const Key('ambulance_synced_banner')), findsOneWidget);

    final initialAlertCount = store.unreadAlertCount;
    await tester.tap(find.byKey(const Key('ambulance_dispatch_102_button')));
    await tester.pumpAndSettle();

    expect(store.activeDispatch?.isDispatched, isTrue);
    expect(store.activeDispatch?.etaMinutes, 9);
    expect(find.byKey(const Key('ambulance_live_eta_banner')), findsOneWidget);
    expect(store.unreadAlertCount, initialAlertCount + 1);
  });

  testWidgets(
      'Blood Group Compatibility Matrix & 1-tap Request Blood Draft flow at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Open Emergency Hub via Blood & SOS KPI card
    await tester.tap(find.byKey(const Key('kpi_card_blood_sos')));
    await tester.pumpAndSettle();

    final hubScrollable = find
        .descendant(
          of: find.byKey(const Key('emergency_hub_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('blood_group_chip_O-')),
      180,
      scrollable: hubScrollable,
    );
    await tester.pumpAndSettle();

    // Select O- blood group -> displays Universal Donor tag & exact receive/donate matrix
    await tester.tap(find.byKey(const Key('blood_group_chip_O-')));
    await tester.pumpAndSettle();

    expect(find.text('Universal Donor'), findsOneWidget);
    expect(
      store.bloodCompatibilityFor('O-').canDonateTo.length,
      8,
    );
    expect(
      store.bloodCompatibilityFor('O-').canReceiveFrom,
      const <String>['O-'],
    );

    // 1-tap Request Blood Draft -> opens CaregiverDraftSheet prefilled with blood request
    await tester.scrollUntilVisible(
      find.byKey(const Key('emergency_request_blood_draft_button')),
      180,
      scrollable: hubScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('emergency_request_blood_draft_button')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('caregiver_message_field')), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('caregiver_message_field')),
    );
    expect(field.controller?.text, contains('URGENT BLOOD REQUEST (O-)'));
    expect(field.controller?.text, contains('+977-1-4288485'));
  });

  testWidgets(
      'Alerts Notifications Bell, Filter Chips, and Mark All Read flow at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Seed data has 2 unread alerts -> unread badge visible
    expect(store.unreadAlertCount, 2);
    expect(find.byKey(const Key('alerts_unread_badge')), findsOneWidget);

    await tester.tap(find.byKey(const Key('top_bar_alerts_button')));
    await tester.pumpAndSettle();

    expect(find.text('Alert Notifications'), findsOneWidget);
    expect(find.byKey(const Key('alert_filter_all')), findsOneWidget);
    expect(find.byKey(const Key('alert_filter_unread')), findsOneWidget);
    expect(find.byKey(const Key('alert_filter_meds')), findsOneWidget);

    // Filter to Meds -> shows medication alert
    await tester.tap(find.byKey(const Key('alert_filter_meds')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Morning Dose Watch'), findsOneWidget);

    // Tap Mark All Read -> unread badge clears
    await tester.tap(find.byKey(const Key('alerts_mark_all_read_button')));
    await tester.pumpAndSettle();

    expect(store.unreadAlertCount, 0);
    await tester.tap(find.byKey(const Key('alerts_sheet_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('alerts_unread_badge')), findsNothing);
  });

  testWidgets(
      'Overdue Medication Caregiver Alert card, Equal-Width Buttons, Bilingual Auto-Draft, Save Draft & Log Communication at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Overdue card appears on Home with equal-width [Auto-Draft] & [Mark Taken] buttons
    await tester.scrollUntilVisible(
      find.byKey(const Key('overdue_auto_draft_button')),
      140,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('home_dashboard_list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    final autoDraftSize =
        tester.getSize(find.byKey(const Key('overdue_auto_draft_button')));
    final markTakenSize =
        tester.getSize(find.byKey(const Key('overdue_mark_taken_button')));
    expect((autoDraftSize.width - markTakenSize.width).abs(), lessThan(1.0));
    expect(autoDraftSize.height, greaterThanOrEqualTo(46.0));
    expect(markTakenSize.height, greaterThanOrEqualTo(46.0));

    // Open Caregiver Auto-Draft sheet
    await tester.tap(find.byKey(const Key('overdue_auto_draft_button')));
    await tester.pumpAndSettle();

    expect(find.text('Caregiver Auto-Draft Message'), findsOneWidget);

    // Check Save Draft & Copy Text button widths are strictly equal
    final saveDraftBtnSize =
        tester.getSize(find.byKey(const Key('caregiver_save_draft_button')));
    final copyBtnSize =
        tester.getSize(find.byKey(const Key('caregiver_copy_button')));
    expect((saveDraftBtnSize.width - copyBtnSize.width).abs(), lessThan(1.0));

    // Switch tone to SOS & language to नेपाली -> verifies live Nepali SOS message generation
    await tester.tap(find.byKey(const Key('caregiver_tone_sos')));
    await tester.tap(find.byKey(const Key('caregiver_lang_ne')));
    await tester.pumpAndSettle();

    final msgField = tester.widget<TextField>(
      find.byKey(const Key('caregiver_message_field')),
    );
    expect(msgField.controller?.text, contains('SOS 102'));
    expect(msgField.controller?.text, contains('रक्त समूह'));

    // Log communication -> adds entry to communications
    final prevComms = store.communications.length;
    await tester.tap(find.byKey(const Key('caregiver_log_comm_button')));
    await tester.pumpAndSettle();
    expect(store.communications.length, prevComms + 1);

    // Save to Drafts -> increments Drafts count with kind DraftKind.sos
    final prevDrafts = store.draftsCount;
    await tester.tap(find.byKey(const Key('caregiver_save_draft_button')));
    await tester.pumpAndSettle();
    expect(store.draftsCount, prevDrafts + 1);
    expect(store.drafts.first.kind, DraftKind.sos);
  });

  testWidgets(
      'HAMS Hospital (Dhumbarahi, Kathmandu) renders prominently at #1 with ER, Road Ambulance, Heli Rescue & working Call/Log confirmation dialog',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Verify official HAMS Hospital contacts at #1-#3 in kNepalEmergencyContacts
    expect(kNepalEmergencyContacts[0].id, 'hosp_hams_er');
    expect(kNepalEmergencyContacts[0].number, '+977-1-4377404');
    expect(kNepalEmergencyContacts[1].id, 'hosp_hams_ambulance');
    expect(kNepalEmergencyContacts[1].number, '+977-9801904640');
    expect(kNepalEmergencyContacts[2].id, 'hosp_hams_heli');
    expect(kNepalEmergencyContacts[2].number, '+977-9801904643');

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Open Emergency Hub
    await tester.tap(find.byKey(const Key('nav_tab_sos')));
    await tester.pumpAndSettle();

    final hubScrollable = find
        .descendant(
          of: find.byKey(const Key('emergency_hub_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;

    // Scroll to Major Kathmandu Hospitals section -> HAMS #1 entries visible
    await tester.scrollUntilVisible(
      find.byKey(const Key('hospital_card_hosp_hams_heli')),
      220,
      scrollable: hubScrollable,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hospital_card_hosp_hams_er')), findsOneWidget);
    expect(
      find.byKey(const Key('hospital_card_hosp_hams_ambulance')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('hospital_card_hosp_hams_heli')),
      findsOneWidget,
    );
    expect(find.text('HAMS Hospital 24/7 ER'), findsOneWidget);
    expect(find.text('HAMS 24/7 Road Ambulance'), findsOneWidget);
    expect(find.text('HAMS 24/7 Heli Rescue'), findsOneWidget);
    expect(find.text('#1 Verified'), findsOneWidget);

    // Tap HAMS Hospital 24/7 ER -> opens actionable confirmation dialog
    final prevComms = store.communications.length;
    await tester.ensureVisible(
      find.byKey(const Key('hospital_card_hosp_hams_er')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hospital_card_hosp_hams_er')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('emergency_call_confirm_dialog')),
      findsOneWidget,
    );
    expect(find.text('+977-1-4377404'), findsOneWidget);

    // Equal-width Copy & Call & Log buttons (height >= 46)
    final copyBtnSize =
        tester.getSize(find.byKey(const Key('confirm_copy_number_button')));
    final callLogBtnSize =
        tester.getSize(find.byKey(const Key('confirm_call_log_button')));
    expect((copyBtnSize.width - callLogBtnSize.width).abs(), lessThan(1.0));
    expect(copyBtnSize.height, greaterThanOrEqualTo(46.0));
    expect(callLogBtnSize.height, greaterThanOrEqualTo(46.0));

    // Tap Call & Log -> logs call in HealthStore.communications + shows toast
    await tester.tap(find.byKey(const Key('confirm_call_log_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('emergency_call_confirm_dialog')), findsNothing);
    expect(store.communications.length, prevComms + 1);
    expect(store.communications.first.memberName, 'HAMS Hospital 24/7 ER');
    expect(store.communications.first.message, contains('+977-1-4377404'));

    // Tap HAMS 24/7 Heli Rescue call button -> verify number & Copy action
    await tester.ensureVisible(
      find.byKey(const Key('hospital_call_hosp_hams_heli')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hospital_call_hosp_hams_heli')));
    await tester.pumpAndSettle();
    expect(find.text('+977-9801904643'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_copy_number_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('emergency_call_confirm_dialog')), findsNothing);
  });

  testWidgets(
      'Ambulance 102 Dispatch advances Dispatched -> En Route -> Arrived and supports Cancel at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_tab_sos')));
    await tester.pumpAndSettle();

    final hubScrollable = find
        .descendant(
          of: find.byKey(const Key('emergency_hub_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('ambulance_dispatch_102_button')),
      180,
      scrollable: hubScrollable,
    );
    await tester.pumpAndSettle();

    // Dispatch 102 -> Dispatched (ETA 9m)
    await tester.tap(find.byKey(const Key('ambulance_dispatch_102_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'dispatched');
    expect(store.activeDispatch?.etaMinutes, 9);

    // Equal-width Cancel & En Route buttons
    final cancelSize = tester
        .getSize(find.byKey(const Key('ambulance_cancel_dispatch_button')));
    final advanceSize = tester
        .getSize(find.byKey(const Key('ambulance_advance_status_button')));
    expect((cancelSize.width - advanceSize.width).abs(), lessThan(1.0));
    expect(cancelSize.height, greaterThanOrEqualTo(46.0));
    expect(advanceSize.height, greaterThanOrEqualTo(46.0));

    // Advance Dispatched -> En Route (ETA 4m)
    await tester.tap(find.byKey(const Key('ambulance_advance_status_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'en_route');
    expect(store.activeDispatch?.etaMinutes, 4);

    // Advance En Route -> Arrived (ETA 0)
    await tester.tap(find.byKey(const Key('ambulance_advance_status_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'arrived');
    expect(store.activeDispatch?.isArrived, isTrue);
    expect(store.activeDispatch?.etaMinutes, 0);

    // Done / Cancel clears active dispatch back to synced
    await tester.tap(find.byKey(const Key('ambulance_cancel_dispatch_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'synced');
    expect(store.activeDispatch?.isDispatched, isFalse);

    // Re-dispatch and verify Cancel works immediately from Dispatched state
    await tester.tap(find.byKey(const Key('ambulance_dispatch_102_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'dispatched');
    await tester.tap(find.byKey(const Key('ambulance_cancel_dispatch_button')));
    await tester.pumpAndSettle();
    expect(store.activeDispatch?.status, 'synced');
  });

  testWidgets(
      'Nepali 390x844 layout renders uniform equal-width buttons with zero overflow across Meds, Family, and Emergency Hub',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore(language: AppLanguage.ne);
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Meds All view: verify uniform Edit & Delete buttons
    await tester.tap(find.text('औषधि'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('meds_segment_all')));
    await tester.pumpAndSettle();

    final editRxSize = tester.getSize(find.byKey(const Key('rx_edit_rx_1')));
    final deleteRxSize =
        tester.getSize(find.byKey(const Key('rx_delete_rx_1')));
    expect((editRxSize.width - deleteRxSize.width).abs(), lessThan(1.0));
    expect(editRxSize.height, greaterThanOrEqualTo(46.0));
    expect(deleteRxSize.height, greaterThanOrEqualTo(46.0));

    // Family screen: verify uniform Edit & Doctor Summary buttons + Doctor Summary dialog Copy & Close
    await tester.tap(find.text('परिवार'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -280));
    await tester.pumpAndSettle();

    final editMemSize =
        tester.getSize(find.byKey(const Key('edit_member_mem_me')));
    final docSumSize =
        tester.getSize(find.byKey(const Key('doctor_summary_mem_me')));
    expect((editMemSize.width - docSumSize.width).abs(), lessThan(1.0));
    expect(editMemSize.height, greaterThanOrEqualTo(46.0));
    expect(docSumSize.height, greaterThanOrEqualTo(46.0));

    await tester.tap(find.byKey(const Key('doctor_summary_mem_me')));
    await tester.pumpAndSettle();
    final copyDocSize =
        tester.getSize(find.byKey(const Key('doctor_summary_copy_button')));
    final closeDocSize =
        tester.getSize(find.byKey(const Key('doctor_summary_close_button')));
    expect((copyDocSize.width - closeDocSize.width).abs(), lessThan(1.0));
    await tester.tap(find.byKey(const Key('doctor_summary_close_button')));
    await tester.pumpAndSettle();

    // Emergency Hub in Nepali: verify HAMS Hospital Nepali title renders cleanly
    await tester.tap(find.byKey(const Key('nav_tab_sos')));
    await tester.pumpAndSettle();
    final hubScrollable = find
        .descendant(
          of: find.byKey(const Key('emergency_hub_scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('hospital_card_hosp_hams_er')),
      220,
      scrollable: hubScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('ह्याम्स अस्पताल २४/७ आकस्मिक'), findsOneWidget);
    expect(find.text('#१ प्रमाणित'), findsOneWidget);
  });

  testWidgets(
      'Clinical System v3: live Drug-Allergy Safety Warning (Amoxicillin) and 1-tap Refill +30d at 390x844',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final store = createAuthenticatedStore();
    await tester.pumpWidget(HealthApp(store: store));
    await tester.pumpAndSettle();

    // Open Add Prescription from Home quick action and type Amoxicillin for Asim Upadhyay (Penicillin allergy)
    await tester.tap(find.byKey(const Key('home_quick_add_med')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('rx_name_field')),
      'Amoxicillin 500mg',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rx_allergy_warning_banner')), findsOneWidget);

    // Close modal and switch to Meds -> All to verify 1-tap Refill +30d
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_tab_meds')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('meds_segment_all')));
    await tester.pumpAndSettle();

    final lowRx = store.prescriptions.firstWhere((r) => r.supplyDays <= 7);
    final beforeDays = lowRx.supplyDays;
    final refillFinder = find.byKey(Key('rx_refill_${lowRx.id}'));
    await tester.scrollUntilVisible(
      refillFinder,
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(refillFinder);
    await tester.pumpAndSettle();

    final afterDays =
        store.prescriptions.firstWhere((r) => r.id == lowRx.id).supplyDays;
    expect(afterDays, beforeDays + 30);
  });
}
