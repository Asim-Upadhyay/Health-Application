import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// Bottom sheet to Upload or Resume a Medical Summary with strict bilingual validation,
/// Save Draft, and file picker.
class SummaryFormSheet extends StatefulWidget {
  const SummaryFormSheet({
    super.key,
    required this.store,
    this.draft,
  });

  final HealthStore store;
  final HealthDraft? draft;

  @override
  State<SummaryFormSheet> createState() => _SummaryFormSheetState();
}

class _SummaryFormSheetState extends State<SummaryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _memberId;
  late String _category;
  late TextEditingController _titleController;
  late TextEditingController _dateController;
  late TextEditingController _facilityController;
  late TextEditingController _findingsController;
  late TextEditingController _notesController;
  String? _attachmentName;
  String? _attachmentUrl;
  bool _isSaving = false;

  bool get _isResumingDraft => widget.draft != null;

  @override
  void initState() {
    super.initState();
    final p = widget.draft?.payload;

    _memberId = p?['member_id']?.toString() ??
        widget.draft?.memberId ??
        widget.store.defaultMemberId;
    if (widget.store.memberById(_memberId) == null &&
        widget.store.members.isNotEmpty) {
      _memberId = widget.store.members.first.id;
    }

    final rawCat = p?['category']?.toString() ?? 'Lab';
    _category = kSummaryCategories.contains(rawCat) ? rawCat : 'Lab';

    _titleController =
        TextEditingController(text: p?['title']?.toString() ?? '');
    _dateController =
        TextEditingController(text: p?['date']?.toString() ?? todayIso());
    _facilityController = TextEditingController(
      text: p?['doctor_or_facility']?.toString() ??
          p?['provider']?.toString() ??
          '',
    );
    _findingsController = TextEditingController(
      text: p?['key_findings']?.toString() ?? '',
    );
    _notesController =
        TextEditingController(text: p?['notes']?.toString() ?? '');
    _attachmentName = p?['attachment_name']?.toString();
    _attachmentUrl = p?['attachment_url']?.toString();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _facilityController.dispose();
    _findingsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final s = widget.store.strings;
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: s.attachReportLabel,
        type: FileType.custom,
        allowedExtensions: const <String>['pdf', 'png', 'jpg', 'jpeg', 'txt'],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final uploaded = await widget.store.uploadAttachment(
        fileName: picked.name,
        bytes: bytes,
        filePath: picked.path,
      );
      if (!mounted) return;
      setState(() {
        _attachmentName = uploaded.fileName;
        _attachmentUrl = uploaded.fileUrl;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.filePickerUnavailableToast)),
      );
    }
  }

  Future<void> _handleSaveDraft() async {
    final s = widget.store.strings;
    setState(() => _isSaving = true);
    final titleText = _titleController.text.trim();
    final draftTitle = titleText.isNotEmpty ? titleText : s.untitledSummary;
    await widget.store.saveDraft(
      id: widget.draft?.id,
      kind: DraftKind.summary,
      memberId: _memberId,
      title: draftTitle,
      payload: <String, dynamic>{
        'member_id': _memberId,
        'title': titleText,
        'category': _category,
        'date': _dateController.text.trim().isEmpty
            ? todayIso()
            : _dateController.text.trim(),
        'provider': _facilityController.text.trim(),
        'doctor_or_facility': _facilityController.text.trim(),
        'key_findings': _findingsController.text.trim(),
        'notes': _notesController.text.trim(),
        if (_attachmentName != null) 'attachment_name': _attachmentName,
        if (_attachmentUrl != null) 'attachment_url': _attachmentUrl,
      },
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.savedToDraftsToast(draftTitle))),
    );
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final s = widget.store.strings;
    setState(() => _isSaving = true);
    final saved = await widget.store.saveSummary(
      memberId: _memberId,
      title: _titleController.text.trim(),
      category: _category,
      date: _dateController.text.trim(),
      doctorOrFacility: _facilityController.text.trim(),
      keyFindings: _findingsController.text.trim(),
      notes: _notesController.text.trim(),
      attachmentName: _attachmentName,
      attachmentUrl: _attachmentUrl,
      sourceDraftId: widget.draft?.id,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.savedSummaryToast(saved.title))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final p = AppPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isResumingDraft
                              ? s.resumeSummaryDraftTitle
                              : s.uploadSummaryTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (_isResumingDraft)
                          Text(
                            s.summaryDraftRestoredBanner,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.draftAmber,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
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
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _memberId,
                        decoration: InputDecoration(
                          labelText: s.familyMemberLabel,
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                        items: widget.store.members
                            .map(
                              (m) => DropdownMenuItem<String>(
                                value: m.id,
                                child: Text('${m.name} (${m.relation})'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _memberId = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('summary_title_field'),
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: s.reportTitleLabel,
                          hintText: s.reportTitleHint,
                          prefixIcon: const Icon(Icons.description_outlined),
                        ),
                        validator: (v) =>
                            FormValidators.validateSummaryTitle(v, s),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        s.categoryLabelHeading,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kSummaryCategories.map((cat) {
                          final selected = _category == cat;
                          return SizedBox(
                            height: AppTheme.minTouchTarget,
                            child: ChoiceChip(
                              key: Key('summary_cat_$cat'),
                              label: Text(s.categoryLabel(cat)),
                              selected: selected,
                              selectedColor: p.primaryTint,
                              side: BorderSide(
                                color: selected ? p.primary : p.border,
                              ),
                              onSelected: (_) => setState(() => _category = cat),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('summary_date_field'),
                              controller: _dateController,
                              decoration: InputDecoration(
                                labelText: s.dateFieldLabel,
                                hintText: '2026-12-25',
                              ),
                              validator: (v) =>
                                  FormValidators.validateIsoDate(v, s),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _facilityController,
                              decoration: InputDecoration(
                                labelText: s.doctorClinicLabel,
                                hintText: s.doctorClinicHint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('summary_findings_field'),
                        controller: _findingsController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: s.keyFindingsLabel,
                          hintText: s.keyFindingsHint,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: s.followUpNotesLabel,
                          hintText: s.followUpNotesHint,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _pickFile,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: Text(
                          _attachmentName != null
                              ? s.attachedFileLabel(_attachmentName!)
                              : s.attachReportLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('summary_save_draft_button'),
                      onPressed: _isSaving ? null : _handleSaveDraft,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        foregroundColor: p.draftAmber,
                        side: BorderSide(
                          color: p.draftAmber.withValues(alpha: 0.45),
                        ),
                        backgroundColor:
                            p.draftAmberTint.withValues(alpha: p.isDark ? 0.65 : 0.35),
                      ),
                      icon: const Icon(Icons.save_as_outlined, size: 18),
                      label: Text(
                        s.saveDraftButton,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('summary_save_button'),
                      onPressed: _isSaving ? null : _handleSave,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        s.saveButton,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
