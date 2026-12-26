import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

/// Compact horizontal family member switcher strip with 48dp accessible touch targets.
class MemberSwitcher extends StatelessWidget {
  const MemberSwitcher({
    super.key,
    required this.strings,
    required this.members,
    required this.selectedMemberId,
    required this.onSelect,
    required this.onAddMember,
  });

  final AppStrings strings;
  final List<FamilyMember> members;
  final String? selectedMemberId;
  final ValueChanged<String?> onSelect;
  final VoidCallback onAddMember;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          bottom: BorderSide(color: p.border, width: 1),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        children: [
          _MemberPill(
            key: const Key('member_chip_all'),
            label: strings.allMembers,
            semanticsLabel: strings.filterByMemberSemantics(strings.allMembers),
            selected: selectedMemberId == null,
            icon: Icons.groups_rounded,
            onTap: () => onSelect(null),
          ),
          const SizedBox(width: 8),
          for (final member in members) ...[
            _MemberPill(
              key: Key('member_chip_${member.id}'),
              label: member.name,
              semanticsLabel: strings.filterByMemberSemantics(member.name),
              initials: member.initials,
              selected: selectedMemberId == member.id,
              onTap: () => onSelect(member.id),
            ),
            const SizedBox(width: 8),
          ],
          Semantics(
            button: true,
            label: strings.addFamilyMemberTooltip,
            child: InkWell(
              key: const Key('member_chip_add'),
              onTap: onAddMember,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppTheme.minTouchTarget,
                  minWidth: AppTheme.minTouchTarget,
                ),
                alignment: Alignment.center,
                child: Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border, width: 1.2),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: p.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberPill extends StatelessWidget {
  const _MemberPill({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.selected,
    required this.onTap,
    this.initials,
    this.icon,
  });

  final String label;
  final String semanticsLabel;
  final bool selected;
  final VoidCallback onTap;
  final String? initials;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selectedFg = p.isDark ? const Color(0xFF042F2E) : Colors.white;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? p.primary : p.surfaceSubtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? p.primary : p.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? selectedFg : p.primary,
                  ),
                  const SizedBox(width: 6),
                ] else if (initials != null) ...[
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? selectedFg.withValues(alpha: 0.2)
                          : p.primaryTint,
                    ),
                    child: Text(
                      initials!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: selected ? selectedFg : p.primaryEmphasis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? selectedFg : p.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
