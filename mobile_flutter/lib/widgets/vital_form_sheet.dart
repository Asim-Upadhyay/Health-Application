import 'package:material_ui/material_ui.dart';

import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// Bottom sheet for logging daily health vitals (BP, Blood Sugar, Heart Rate, SpO₂).
class VitalFormSheet extends StatefulWidget {
  const VitalFormSheet({
    super.key,
    required this.store,
    this.initialType = VitalType.bloodPressure,
  });

  final HealthStore store;
  final VitalType initialType;

  @override
  State<VitalFormSheet> createState() => _VitalFormSheetState();
}

class _VitalFormSheetState extends State<VitalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _valueController = TextEditingController();
  final _notesController = TextEditingController();
  late String _memberId;
  late VitalType _vitalType;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _vitalType = widget.initialType;
    _memberId = widget.store.defaultMemberId;
    if (widget.store.memberById(_memberId) == null &&
        widget.store.members.isNotEmpty) {
      _memberId = widget.store.members.first.id;
    }
  }

  @override
  void dispose() {
    _valueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  IconData _vitalIcon(VitalType type) {
    switch (type) {
      case VitalType.bloodPressure:
        return Icons.favorite_outline_rounded;
      case VitalType.bloodSugar:
        return Icons.water_drop_outlined;
      case VitalType.heartRate:
        return Icons.monitor_heart_outlined;
      case VitalType.spo2:
        return Icons.air_rounded;
    }
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final s = widget.store.strings;
    setState(() => _isSaving = true);
    await widget.store.saveVital(
      memberId: _memberId,
      type: _vitalType,
      value: _valueController.text.trim(),
      notes: _notesController.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.vitalSavedToast(s.vitalTypeLabel(_vitalType)))),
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _vitalIcon(_vitalType),
                      color: p.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.logVitalTitle,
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
                      const SizedBox(height: 14),
                      Text(
                        s.vitalTypeFieldLabel,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: VitalType.values.map((type) {
                          final selected = _vitalType == type;
                          return SizedBox(
                            height: AppTheme.minTouchTarget,
                            child: ChoiceChip(
                              key: Key('vital_type_${type.wireValue}'),
                              avatar: Icon(
                                _vitalIcon(type),
                                size: 16,
                                color: selected ? p.primaryEmphasis : p.inkMuted,
                              ),
                              label: Text(s.vitalShortLabel(type)),
                              selected: selected,
                              selectedColor: p.primaryTint,
                              side: BorderSide(
                                color: selected ? p.primary : p.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: selected ? p.primaryEmphasis : p.inkMuted,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _vitalType = type;
                                  _valueController.clear();
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('vital_value_field'),
                        controller: _valueController,
                        keyboardType: _vitalType == VitalType.bloodPressure
                            ? TextInputType.text
                            : const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: s.vitalReadingLabel(_vitalType),
                          hintText: 'e.g., ${_vitalType.samplePlaceholder}',
                          prefixIcon: Icon(_vitalIcon(_vitalType)),
                          suffixText: _vitalType.defaultUnit,
                        ),
                        validator: (v) => FormValidators.validateVitalReading(
                          v,
                          _vitalType,
                          s,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('vital_notes_field'),
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: s.vitalNotesLabel,
                          hintText: s.vitalNotesHint,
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
                    child: FilledButton.icon(
                      key: const Key('vital_save_button'),
                      onPressed: _isSaving ? null : _handleSave,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        s.saveVitalButton,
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
