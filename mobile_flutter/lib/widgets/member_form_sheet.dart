import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// Bottom sheet to Add or Edit a Family Member profile with strict bilingual validation.
class MemberFormSheet extends StatefulWidget {
  const MemberFormSheet({
    super.key,
    required this.store,
    this.existing,
  });

  final HealthStore store;
  final FamilyMember? existing;

  @override
  State<MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<MemberFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _relationController;
  late TextEditingController _phoneController;
  late TextEditingController _emergencyContactNameController;
  late TextEditingController _emergencyContactPhoneController;
  late TextEditingController _allergiesController;
  late TextEditingController _notesController;
  late String _bloodGroup;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _nameController = TextEditingController(text: m?.name ?? '');
    _relationController = TextEditingController(text: m?.relation ?? '');
    _phoneController = TextEditingController(text: m?.phone ?? '');
    _emergencyContactNameController =
        TextEditingController(text: m?.emergencyContactName ?? '');
    _emergencyContactPhoneController =
        TextEditingController(text: m?.emergencyContactPhone ?? '');
    _allergiesController =
        TextEditingController(text: m?.allergies.join(', ') ?? '');
    _notesController = TextEditingController(text: m?.notes ?? '');
    _bloodGroup =
        (m != null && kBloodGroups.contains(m.bloodGroup)) ? m.bloodGroup : 'O+';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _phoneController.dispose();
    _emergencyContactNameController.dispose();
    _emergencyContactPhoneController.dispose();
    _allergiesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    final s = widget.store.strings;
    final allergies = _allergiesController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final saved = await widget.store.saveMember(
      id: widget.existing?.id,
      name: _nameController.text.trim(),
      relation: _relationController.text.trim().isEmpty
          ? 'Family'
          : _relationController.text.trim(),
      bloodGroup: _bloodGroup,
      allergies: allergies,
      notes: _notesController.text.trim(),
      phone: _phoneController.text.trim(),
      emergencyContactName: _emergencyContactNameController.text.trim(),
      emergencyContactPhone: _emergencyContactPhoneController.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? s.updatedToast(saved.name) : s.addedMemberToast(saved.name),
        ),
      ),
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
                    child: Text(
                      _isEditing ? s.editMemberTitle : s.addMemberTitle,
                      style: Theme.of(context).textTheme.titleLarge,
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
                      TextFormField(
                        key: const Key('member_name_field'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: s.memberNameLabel,
                          hintText: s.memberNameHint,
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                        validator: (v) =>
                            FormValidators.validateMemberName(v, s),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('member_relation_field'),
                        controller: _relationController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: s.relationshipLabel,
                          hintText: s.relationshipHint,
                          prefixIcon: const Icon(Icons.family_restroom_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        s.bloodGroupLabel,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kBloodGroups.map((bg) {
                          final selected = _bloodGroup == bg;
                          return SizedBox(
                            height: AppTheme.minTouchTarget,
                            child: ChoiceChip(
                              label: Text(bg),
                              selected: selected,
                              selectedColor: p.primaryTint,
                              side: BorderSide(
                                color: selected ? p.primary : p.border,
                              ),
                              onSelected: (_) =>
                                  setState(() => _bloodGroup = bg),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _allergiesController,
                        decoration: InputDecoration(
                          labelText: s.allergiesFieldLabel,
                          hintText: s.allergiesFieldHint,
                          prefixIcon: Icon(
                            Icons.warning_amber_rounded,
                            color: p.alert,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: s.careNotesLabel,
                          hintText: s.careNotesHint,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('member_phone_field'),
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: s.memberPhoneLabel,
                          hintText: s.memberPhoneHint,
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('member_ec_name_field'),
                              controller: _emergencyContactNameController,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: s.emergencyContactNameLabel,
                                hintText: s.emergencyContactNameHint,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              key: const Key('member_ec_phone_field'),
                              controller: _emergencyContactPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: s.emergencyContactPhoneLabel,
                                hintText: s.emergencyContactPhoneHint,
                              ),
                            ),
                          ),
                        ],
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
                  if (_isEditing && widget.store.members.length > 1) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () async {
                                final nav = Navigator.of(context);
                                await widget.store
                                    .deleteMember(widget.existing!.id);
                                nav.pop();
                              },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          foregroundColor: p.alert,
                          side: BorderSide(
                            color: p.alert.withValues(alpha: 0.4),
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: Text(
                          s.removeButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('member_save_button'),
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
                        _isEditing ? s.updateMemberButton : s.saveMemberButton,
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
