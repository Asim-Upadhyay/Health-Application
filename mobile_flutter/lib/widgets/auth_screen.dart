import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// Clean onboarding Sign-In screen with Name + Country Code + Phone strict real-time
/// validation, Light/Dark theme toggle, bilingual EN / ने toggle, and Google fallback note.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.store,
  });

  final HealthStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameFocusNode = FocusNode();

  CountryDialCode _selectedCountry = kCountryDialCodes.first;
  bool _submittedOnce = false;
  bool _isSubmitting = false;
  bool _showGoogleFallback = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _submittedOnce = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final normalizedName =
        _nameController.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final normalizedPhone = FormValidators.normalizePhoneWithCountry(
      _phoneController.text.trim(),
      _selectedCountry,
    );

    await widget.store.signIn(
      name: normalizedName,
      phone: normalizedPhone,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
  }

  void _handleGoogleTapped() {
    setState(() => _showGoogleFallback = true);
    _nameFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.strings;
        final p = AppPalette.of(context);
        final isNepali = widget.store.language == AppLanguage.ne;
        final isDark = widget.store.isDarkMode;

        return Scaffold(
          backgroundColor: p.scaffoldBg,
          body: SafeArea(
            child: Column(
              children: [
                // Slim top bar with brand, Light/Dark theme toggle, & EN / ने language toggle
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.health_and_safety_rounded,
                          color: p.isDark ? const Color(0xFF042F2E) : Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      Tooltip(
                        message: s.themeToggleTooltip(isDark),
                        child: Semantics(
                          button: true,
                          label: s.themeToggleTooltip(isDark),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: AppTheme.minTouchTarget,
                              minHeight: AppTheme.minTouchTarget,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: const Key('auth_theme_toggle'),
                                onTap: widget.store.toggleThemeMode,
                                borderRadius: BorderRadius.circular(24),
                                child: Center(
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: p.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Icon(
                                      isDark
                                          ? Icons.light_mode_rounded
                                          : Icons.dark_mode_outlined,
                                      size: 18,
                                      color: p.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: s.langToggleTooltip,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: AppTheme.minTouchTarget,
                            minHeight: AppTheme.minTouchTarget,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: const Key('auth_lang_toggle'),
                              onTap: () {
                                widget.store.toggleLanguage();
                                if (_submittedOnce) {
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => _formKey.currentState?.validate(),
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(24),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'EN',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isNepali
                                              ? FontWeight.w500
                                              : FontWeight.w700,
                                          color: isNepali
                                              ? p.inkMuted
                                              : p.primary,
                                        ),
                                      ),
                                      Text(
                                        ' / ',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.inkMuted,
                                        ),
                                      ),
                                      Text(
                                        'ने',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isNepali
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isNepali
                                              ? p.primary
                                              : p.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Welcome header
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: p.primaryTint,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: p.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: p.primary,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.favorite_rounded,
                                      color: p.isDark
                                          ? const Color(0xFF042F2E)
                                          : Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.authWelcomeTitle,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                color: p.primaryEmphasis,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          s.authWelcomeSubtitle,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: p.inkPrimary
                                                    .withValues(alpha: 0.85),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Main sign-in card
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: p.border),
                              ),
                              child: Form(
                                key: _formKey,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      s.authCardTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      key: const Key('auth_name_field'),
                                      controller: _nameController,
                                      focusNode: _nameFocusNode,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(
                                        labelText: s.authNameLabel,
                                        hintText: s.authNameHint,
                                        prefixIcon: const Icon(
                                          Icons.person_outline_rounded,
                                        ),
                                      ),
                                      validator: (value) =>
                                          FormValidators.validateAuthName(
                                        value,
                                        s,
                                      ),
                                    ),
                                    const SizedBox(height: 14),

                                    // Country Code Selector + Phone Input Row
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 118,
                                          child: DropdownButtonFormField<
                                              CountryDialCode>(
                                            key: const Key(
                                              'auth_country_code_dropdown',
                                            ),
                                            initialValue: _selectedCountry,
                                            isExpanded: true,
                                            dropdownColor: p.surface,
                                            decoration: InputDecoration(
                                              labelText: s.countryCodeLabel,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 14,
                                              ),
                                            ),
                                            selectedItemBuilder: (ctx) =>
                                                kCountryDialCodes
                                                    .map(
                                                      (c) => Align(
                                                        alignment: Alignment
                                                            .centerLeft,
                                                        child: Text(
                                                          c.shortLabel,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 13.5,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: p.inkPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                            items: kCountryDialCodes
                                                .map(
                                                  (c) => DropdownMenuItem<
                                                      CountryDialCode>(
                                                    value: c,
                                                    child: Text(
                                                      '${c.flag} ${c.dialCode}',
                                                      style: TextStyle(
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: p.inkPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (next) {
                                              if (next == null) return;
                                              setState(() {
                                                _selectedCountry = next;
                                              });
                                              if (_phoneController
                                                  .text
                                                  .trim()
                                                  .isNotEmpty) {
                                                _formKey.currentState
                                                    ?.validate();
                                              }
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: TextFormField(
                                            key: const Key('auth_phone_field'),
                                            controller: _phoneController,
                                            keyboardType: TextInputType.phone,
                                            textInputAction:
                                                TextInputAction.done,
                                            onFieldSubmitted: (_) =>
                                                _handleSubmit(),
                                            decoration: InputDecoration(
                                              labelText: s.authPhoneLabel,
                                              hintText:
                                                  _selectedCountry.sampleHint,
                                              helperText: s.authPhoneHelperFor(
                                                _selectedCountry,
                                              ),
                                              helperMaxLines: 2,
                                              errorMaxLines: 2,
                                            ),
                                            validator: (value) => FormValidators
                                                .validatePhoneWithCountry(
                                              value,
                                              _selectedCountry,
                                              s,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    FilledButton.icon(
                                      key: const Key('auth_submit_button'),
                                      onPressed:
                                          _isSubmitting ? null : _handleSubmit,
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size.fromHeight(46),
                                      ),
                                      icon: _isSubmitting
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                      label: Text(
                                        _isSubmitting
                                            ? s.authSigningIn
                                            : s.authSubmitButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Or divider
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Divider(color: p.border),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            s.authOrDivider,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                        Expanded(
                                          child: Divider(color: p.border),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Continue with Google option button
                                    OutlinedButton(
                                      key: const Key('auth_google_button'),
                                      onPressed: _isSubmitting
                                          ? null
                                          : _handleGoogleTapped,
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(46),
                                        foregroundColor: p.inkPrimary,
                                        side: BorderSide(
                                          color: p.border,
                                          width: 1.3,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 22,
                                            height: 22,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: p.primaryTint,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                            ),
                                            child: Text(
                                              'G',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: p.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Flexible(
                                            child: Text(
                                              s.authContinueGoogle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    if (_showGoogleFallback) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        key: const Key(
                                          'auth_google_fallback_note',
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: p.draftAmberTint,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: p.draftAmber
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.info_outline_rounded,
                                              size: 18,
                                              color: p.draftAmber,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    s.authGoogleFallbackTitle,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: p.draftAmber,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    s.authGoogleFallbackNote,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      color: p.inkPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Offline-ready reassurance footer
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: p.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    s.authOfflineNote,
                                    textAlign: TextAlign.center,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
