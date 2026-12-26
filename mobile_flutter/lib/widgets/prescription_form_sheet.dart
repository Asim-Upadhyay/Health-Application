import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../utils/clinical_safety.dart';
import '../utils/validators.dart';

/// Bottom sheet to Add, Edit, or Resume a Prescription with strict bilingual validation,
/// Save Draft, and file attachment support.
class PrescriptionFormSheet extends StatefulWidget {
  const PrescriptionFormSheet({
    super.key,
    required this.store,
    this.existing,
    this.draft,
  });

  final HealthStore store;
  final Prescription? existing;
  final HealthDraft? draft;

  @override
  State<PrescriptionFormSheet> createState() => _PrescriptionFormSheetState();
}

class _PrescriptionFormSheetState extends State<PrescriptionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _memberId;
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _prescribedByController;
  late TextEditingController _instructionsController;
  late Set<String> _selectedSlots;
  String? _attachmentName;
  String? _attachmentUrl;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;
  bool get _isResumingDraft => widget.draft != null;

  static String _normalizeSlotName(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.startsWith('morn')) return 'Morning';
    if (lower.startsWith('after') || lower.startsWith('noon')) {
      return 'Afternoon';
    }
    if (lower.startsWith('even')) return 'Evening';
    if (lower.startsWith('night') || lower.startsWith('bed')) return 'Night';
    return raw.trim();
  }

  @override
  void initState() {
    super.initState();
    final rx = widget.existing;
    final draftPayload = widget.draft?.payload;

    _memberId = rx?.memberId ??
        draftPayload?['member_id']?.toString() ??
        widget.draft?.memberId ??
        widget.store.defaultMemberId;
    if (widget.store.memberById(_memberId) == null &&
        widget.store.members.isNotEmpty) {
      _memberId = widget.store.members.first.id;
    }

    _nameController = TextEditingController(
      text: rx?.name ?? draftPayload?['name']?.toString() ?? '',
    );
    _dosageController = TextEditingController(
      text: rx?.dosage ?? draftPayload?['dosage']?.toString() ?? '',
    );
    _prescribedByController = TextEditingController(
      text: rx?.prescribedBy ??
          draftPayload?['prescribed_by']?.toString() ??
          draftPayload?['doctor']?.toString() ??
          '',
    );
    _instructionsController = TextEditingController(
      text: rx?.instructions ?? draftPayload?['instructions']?.toString() ?? '',
    );

    final rawSlots = rx?.slots ??
        (draftPayload?['slots'] is List
            ? (draftPayload!['slots'] as List)
                .map((e) => _normalizeSlotName(e.toString()))
                .where(kDoseSlots.contains)
                .toList()
            : null);
    _selectedSlots = (rawSlots != null && rawSlots.isNotEmpty)
        ? rawSlots.toSet()
        : <String>{'Morning'};

    _attachmentName =
        rx?.attachmentName ?? draftPayload?['attachment_name']?.toString();
    _attachmentUrl =
        rx?.attachmentUrl ?? draftPayload?['attachment_url']?.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _prescribedByController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final s = widget.store.strings;
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: s.attachRxDocLabel,
        type: FileType.custom,
        allowedExtensions: const <String>['pdf', 'png', 'jpg', 'jpeg'],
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
    final nameText = _nameController.text.trim();
    final title = nameText.isNotEmpty ? nameText : s.untitledPrescription;
    await widget.store.saveDraft(
      id: widget.draft?.id,
      kind: DraftKind.prescription,
      memberId: _memberId,
      title: title,
      payload: <String, dynamic>{
        'member_id': _memberId,
        'name': nameText,
        'dosage': _dosageController.text.trim(),
        'slots': kDoseSlots
            .where(_selectedSlots.contains)
            .map(slotToApiWire)
            .toList(),
        'doctor': _prescribedByController.text.trim(),
        'prescribed_by': _prescribedByController.text.trim(),
        'meal_rule': _instructionsController.text.trim(),
        'instructions': _instructionsController.text.trim(),
        if (_attachmentName != null) 'attachment_name': _attachmentName,
        if (_attachmentUrl != null) 'attachment_url': _attachmentUrl,
      },
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.savedToDraftsToast(title))),
    );
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final s = widget.store.strings;
    setState(() => _isSaving = true);
    final orderedSlots = kDoseSlots.where(_selectedSlots.contains).toList();
    final saved = await widget.store.savePrescription(
      id: widget.existing?.id,
      memberId: _memberId,
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      slots: orderedSlots,
      prescribedBy: _prescribedByController.text.trim(),
      instructions: _instructionsController.text.trim(),
      attachmentName: _attachmentName,
      attachmentUrl: _attachmentUrl,
      sourceDraftId: widget.draft?.id,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? s.updatedToast(saved.name) : s.addedMedToast(saved.name),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final p = AppPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final headerTitle = _isEditing
        ? s.editPrescriptionTitle
        : _isResumingDraft
            ? s.resumePrescriptionDraftTitle
            : s.addPrescriptionTitle;
    final selectedMember = widget.store.memberById(_memberId);
    final allergyConflict = selectedMember == null
        ? null
        : ClinicalSafetyChecker.checkDrugAllergy(
            medicationName: _nameController.text,
            allergies: selectedMember.allergies,
          );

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
                          headerTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (_isResumingDraft)
                          Text(
                            s.rxDraftRestoredBanner,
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
                      // Member dropdown
                      DropdownButtonFormField<String>(
                        initialValue: _memberId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: s.familyMemberLabel,
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                        items: widget.store.members
                            .map(
                              (m) => DropdownMenuItem<String>(
                                value: m.id,
                                child: Text(
                                  '${m.name} (${m.relation})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _memberId = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('rx_name_field'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: s.medicineNameLabel,
                          hintText: s.medicineNameHint,
                          prefixIcon: const Icon(Icons.medication_outlined),
                        ),
                        validator: (v) =>
                            FormValidators.validatePrescriptionName(v, s),
                      ),
                      if (allergyConflict != null &&
                          selectedMember != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          key: const Key('rx_allergy_warning_banner'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.alertTint,
                            borderRadius:
                                BorderRadius.circular(AppTheme.buttonRadius),
                            border: Border.all(
                              color: p.alert,
                              width: 1.4,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: p.alert,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      allergyConflict.warningTitle(
                                        isNepali: s.isNepali,
                                      ),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: p.alert,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      allergyConflict.warningBody(
                                        memberName: selectedMember.name,
                                        isNepali: s.isNepali,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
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
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('rx_dosage_field'),
                              controller: _dosageController,
                              decoration: InputDecoration(
                                labelText: s.dosageLabel,
                                hintText: s.dosageHint,
                              ),
                              validator: (v) =>
                                  FormValidators.validateDosage(v, s),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              key: const Key('rx_doctor_field'),
                              controller: _prescribedByController,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: s.prescribedByLabel,
                                hintText: s.prescribedByHint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FormField<Set<String>>(
                        initialValue: Set<String>.from(_selectedSlots),
                        validator: (value) =>
                            FormValidators.validateScheduleSlots(value, s),
                        builder: (field) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.dailyScheduleLabel,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: kDoseSlots.map((slot) {
                                  final selected = _selectedSlots.contains(slot);
                                  return SizedBox(
                                    height: AppTheme.minTouchTarget,
                                    child: FilterChip(
                                      key: Key('rx_slot_$slot'),
                                      label: Text(s.slotLabel(slot)),
                                      selected: selected,
                                      selectedColor: p.primaryTint,
                                      checkmarkColor: p.primaryEmphasis,
                                      side: BorderSide(
                                        color: field.hasError
                                            ? p.alert
                                            : selected
                                                ? p.primary
                                                : p.border,
                                      ),
                                      onSelected: (isSelected) {
                                        setState(() {
                                          if (isSelected) {
                                            _selectedSlots.add(slot);
                                          } else {
                                            _selectedSlots.remove(slot);
                                          }
                                        });
                                        field.didChange(
                                          Set<String>.from(_selectedSlots),
                                        );
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                              if (field.hasError) ...[
                                const SizedBox(height: 6),
                                Text(
                                  field.errorText!,
                                  key: const Key('rx_slots_error_text'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: p.alert,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rx_instructions_field'),
                        controller: _instructionsController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: s.instructionsLabel,
                          hintText: s.instructionsHint,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Attachment section
                      OutlinedButton.icon(
                        onPressed: _pickAttachment,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: Text(
                          _attachmentName != null
                              ? s.attachedFileLabel(_attachmentName!)
                              : s.attachRxDocLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_attachmentName != null) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => setState(() {
                              _attachmentName = null;
                              _attachmentUrl = null;
                            }),
                            child: Text(s.removeAttachmentLabel),
                          ),
                        ),
                      ],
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
                      key: const Key('rx_save_draft_button'),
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
                      key: const Key('rx_save_button'),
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
                        _isEditing ? s.updateButton : s.saveButton,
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
