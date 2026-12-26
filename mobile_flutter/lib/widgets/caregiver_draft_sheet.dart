import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Auto-generated bilingual (EN / नेपाली) Caregiver Draft Message & Outreach Sheet.
/// Supports Gentle, Urgent, and SOS tones, Blood Request templates, saving to Drafts,
/// copying to clipboard, logging communication, and viewing recent communication history.
class CaregiverDraftSheet extends StatefulWidget {
  const CaregiverDraftSheet({
    super.key,
    required this.store,
    this.member,
    this.medName,
    this.dosage,
    this.slot,
    this.initialTone = 'gentle',
    this.initialBloodGroup,
    this.existingDraft,
  });

  final HealthStore store;
  final FamilyMember? member;
  final String? medName;
  final String? dosage;
  final String? slot;
  final String initialTone;
  final String? initialBloodGroup;
  final HealthDraft? existingDraft;

  @override
  State<CaregiverDraftSheet> createState() => _CaregiverDraftSheetState();
}

class _CaregiverDraftSheetState extends State<CaregiverDraftSheet> {
  late FamilyMember _member;
  late String _medName;
  late String _dosage;
  late String _slot;
  late String _tone;
  late AppLanguage _messageLang;
  late bool _isBloodRequestMode;
  late String _bloodGroup;
  late TextEditingController _messageController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final draftPayload = widget.existingDraft?.payload;
    final resolvedMemberId = widget.member?.id ??
        draftPayload?['member_id']?.toString() ??
        widget.existingDraft?.memberId ??
        widget.store.defaultMemberId;

    _member = widget.member ??
        widget.store.memberById(resolvedMemberId) ??
        (widget.store.members.isNotEmpty
            ? widget.store.members.first
            : const FamilyMember(
                id: 'mem_me',
                name: 'Asim Upadhyay',
                relation: 'Self',
              ));

    _medName = widget.medName ??
        draftPayload?['med_name']?.toString() ??
        'Amlodipine';
    _dosage = widget.dosage ?? draftPayload?['dosage']?.toString() ?? '5 mg';
    _slot = widget.slot ?? draftPayload?['slot']?.toString() ?? 'Morning';
    _tone = draftPayload?['tone']?.toString() ?? widget.initialTone;
    _messageLang = draftPayload?['lang'] != null
        ? AppLanguage.fromCode(draftPayload!['lang']?.toString())
        : widget.store.language;
    _isBloodRequestMode = widget.initialBloodGroup != null ||
        draftPayload?['is_blood_request'] == true;
    _bloodGroup = widget.initialBloodGroup ??
        draftPayload?['blood_group']?.toString() ??
        _member.bloodGroup;

    final existingText = draftPayload?['message']?.toString();
    final initialText = (existingText != null && existingText.trim().isNotEmpty)
        ? existingText
        : _buildGeneratedText();
    _messageController = TextEditingController(text: initialText);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _buildGeneratedText() {
    if (_isBloodRequestMode && _tone == 'sos') {
      return widget.store.generateBloodRequestDraftMessage(
        member: _member,
        bloodGroup: _bloodGroup,
        lang: _messageLang,
      );
    }
    return widget.store.generateCaregiverDraftMessage(
      member: _member,
      medName: _medName,
      dosage: _dosage,
      slot: _slot,
      tone: _tone,
      lang: _messageLang,
    );
  }

  void _regenerateMessage() {
    _messageController.text = _buildGeneratedText();
  }

  void _handleCopy() {
    final s = widget.store.strings;
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.enterMessageFirstToast)),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: text)).catchError((_) {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.messageCopiedToast)),
    );
  }

  Future<void> _handleSaveDraft() async {
    final s = widget.store.strings;
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.enterMessageFirstToast)),
      );
      return;
    }
    setState(() => _isSaving = true);
    final isSos = _tone == 'sos' || _isBloodRequestMode;
    final title = _isBloodRequestMode
        ? 'Blood $_bloodGroup · ${_member.name}'
        : '${_tone.toUpperCase()} · ${_member.name} ($_medName)';

    await widget.store.saveDraft(
      id: widget.existingDraft?.id,
      kind: isSos ? DraftKind.sos : DraftKind.message,
      memberId: _member.id,
      title: title,
      payload: <String, dynamic>{
        'member_id': _member.id,
        'member_name': _member.name,
        'med_name': _medName,
        'dosage': _dosage,
        'slot': _slot,
        'tone': _tone,
        'lang': _messageLang.code,
        'is_blood_request': _isBloodRequestMode,
        'blood_group': _bloodGroup,
        'channel': 'sms',
        'message': text,
      },
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.savedToDraftsToast(title))),
    );
  }

  Future<void> _handleLogCommunication() async {
    final s = widget.store.strings;
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.enterMessageFirstToast)),
      );
      return;
    }
    setState(() => _isSaving = true);
    await widget.store.logCommunication(
      memberName: _member.name,
      channel: 'sms',
      tone: _tone,
      lang: _messageLang,
      message: text,
      sourceDraftId: widget.existingDraft?.id,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.commLoggedToast)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final s = widget.store.strings;
        final p = AppPalette.of(context);
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        final comms = widget.store.communications;

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 8, 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: _tone == 'sos'
                                ? p.alertTint
                                : p.primaryTint,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            _tone == 'sos'
                                ? Icons.emergency_share_rounded
                                : Icons.chat_bubble_outline_rounded,
                            color: _tone == 'sos' ? p.alert : p.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.caregiverDraftTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                '${_member.name} · ${_isBloodRequestMode ? _bloodGroup : '$_medName $_dosage'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('caregiver_sheet_close'),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          tooltip: s.closeTooltip,
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Tone selector row (strictly equal width)
                          Text(
                            s.toneHeading,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _ToneChipButton(
                                  key: const Key('caregiver_tone_gentle'),
                                  label: s.toneGentle,
                                  selected: _tone == 'gentle',
                                  accentColor: p.primary,
                                  accentTint: p.primaryTint,
                                  onTap: () {
                                    setState(() {
                                      _tone = 'gentle';
                                      _regenerateMessage();
                                    });
                                  },
                                ),
                              ),
                                const SizedBox(width: 10),
                              Expanded(
                                child: _ToneChipButton(
                                  key: const Key('caregiver_tone_urgent'),
                                  label: s.toneUrgent,
                                  selected: _tone == 'urgent',
                                  accentColor: p.draftAmber,
                                  accentTint: p.draftAmberTint,
                                  onTap: () {
                                    setState(() {
                                      _tone = 'urgent';
                                      _regenerateMessage();
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _ToneChipButton(
                                  key: const Key('caregiver_tone_sos'),
                                  label: s.toneSos,
                                  selected: _tone == 'sos',
                                  accentColor: p.alert,
                                  accentTint: p.alertTint,
                                  onTap: () {
                                    setState(() {
                                      _tone = 'sos';
                                      _regenerateMessage();
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Language toggle row (strictly equal width)
                          Text(
                            s.messageLangHeading,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _ToneChipButton(
                                  key: const Key('caregiver_lang_en'),
                                  label: 'English (EN)',
                                  selected: _messageLang == AppLanguage.en,
                                  accentColor: p.primary,
                                  accentTint: p.primaryTint,
                                  onTap: () {
                                    setState(() {
                                      _messageLang = AppLanguage.en;
                                      _regenerateMessage();
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _ToneChipButton(
                                  key: const Key('caregiver_lang_ne'),
                                  label: 'नेपाली (NE)',
                                  selected: _messageLang == AppLanguage.ne,
                                  accentColor: p.primary,
                                  accentTint: p.primaryTint,
                                  onTap: () {
                                    setState(() {
                                      _messageLang = AppLanguage.ne;
                                      _regenerateMessage();
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Editable auto-generated message field
                          TextField(
                            key: const Key('caregiver_message_field'),
                            controller: _messageController,
                            maxLines: 5,
                            minLines: 4,
                            decoration: InputDecoration(
                              labelText: s.messageTextLabel,
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Equal-width Action Button Row 1: Save Draft & Copy Text
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  key: const Key('caregiver_save_draft_button'),
                                  onPressed:
                                      _isSaving ? null : _handleSaveDraft,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(46),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    foregroundColor: p.draftAmber,
                                    backgroundColor: p.draftAmberTint
                                        .withValues(alpha: p.isDark ? 0.55 : 0.35),
                                    side: BorderSide(
                                      color: p.draftAmber.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.save_as_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    s.saveDraftButton,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  key: const Key('caregiver_copy_button'),
                                  onPressed: _isSaving ? null : _handleCopy,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(46),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    s.copyTextButton,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Full-width Primary Action: Log Communication
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  key: const Key('caregiver_log_comm_button'),
                                  onPressed: _isSaving
                                      ? null
                                      : _handleLogCommunication,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(46),
                                    backgroundColor: _tone == 'sos'
                                        ? p.alert
                                        : p.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.send_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    s.logCommunicationButton,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // Recent Communication Log
                          Text(
                            s.recentCommsHeading,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          if (comms.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: p.surfaceSubtle,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.border),
                              ),
                              child: Text(
                                s.noCommsYet,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            )
                          else
                            for (final log in comms.take(4)) ...[
                              Material(
                                color: p.surfaceSubtle,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: log.message),
                                    ).catchError((_) {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(s.messageCopiedToast),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                log.memberName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: log.tone == 'sos'
                                                    ? p.alertTint
                                                    : log.tone == 'urgent'
                                                        ? p.draftAmberTint
                                                        : p.primaryTint,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '${log.tone.toUpperCase()} · ${log.lang.toUpperCase()}',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: log.tone == 'sos'
                                                      ? p.alert
                                                      : log.tone == 'urgent'
                                                          ? p.draftAmber
                                                          : p.primaryEmphasis,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              s.formatRelativeTime(
                                                log.createdAt,
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          log.message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ToneChipButton extends StatelessWidget {
  const _ToneChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.accentTint,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final Color accentTint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: selected ? accentTint : p.surfaceSubtle,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? accentColor : p.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? accentColor : p.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
