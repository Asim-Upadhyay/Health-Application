import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/health_models.dart';
import '../state/health_store.dart';
import '../theme/app_theme.dart';

/// Medical reports screen with search, category filters, clean cards, and detail bottom sheet.
class SummariesScreen extends StatefulWidget {
  const SummariesScreen({
    super.key,
    required this.store,
  });

  final HealthStore store;

  @override
  State<SummariesScreen> createState() => _SummariesScreenState();
}

class _SummariesScreenState extends State<SummariesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MedicalSummary> _filteredList() {
    final query = _searchController.text.trim().toLowerCase();
    return widget.store.filteredSummaries.where((s) {
      if (_selectedCategory != 'All' && s.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return s.title.toLowerCase().contains(query) ||
          s.keyFindings.toLowerCase().contains(query) ||
          s.doctorOrFacility.toLowerCase().contains(query) ||
          s.notes.toLowerCase().contains(query) ||
          (s.attachmentName?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Lab':
        return Icons.biotech_outlined;
      case 'Discharge':
        return Icons.local_hospital_outlined;
      case 'Prescription':
        return Icons.medication_outlined;
      case 'Visit':
      default:
        return Icons.assignment_outlined;
    }
  }

  void _openDetailSheet(BuildContext context, MedicalSummary summary) {
    final s = widget.store.strings;
    final p = AppPalette.of(context);
    final member = widget.store.memberById(summary.memberId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.primaryTint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        s.categoryLabel(summary.category),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.primaryEmphasis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        member != null
                            ? '${member.name} · ${summary.date}'
                            : summary.date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: s.closeDetailsTooltip,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  summary.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (summary.doctorOrFacility.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.medical_information_outlined,
                        size: 16,
                        color: p.inkMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          summary.doctorOrFacility,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.keyFindingsLabel,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        summary.keyFindings.isNotEmpty
                            ? summary.keyFindings
                            : s.noFindingsRecorded,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (summary.notes.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          s.followUpNotesLabel,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary.notes,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                if (summary.attachmentName != null) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: p.primaryTint.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: summary.attachmentName!),
                        ).catchError((_) {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.attachmentReadyToast(summary.attachmentName!),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: p.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.insert_drive_file_outlined,
                              color: p.primaryEmphasis,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                summary.attachmentName!,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.primaryEmphasis,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: p.primaryEmphasis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final nav = Navigator.of(sheetCtx);
                          final messenger = ScaffoldMessenger.of(context);
                          await widget.store.deleteSummary(summary.id);
                          nav.pop();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                s.deletedSummaryToast(summary.title),
                              ),
                            ),
                          );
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
                          s.deleteButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          s.doneButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final p = AppPalette.of(context);
    final categories = <String>['All', ...kSummaryCategories];
    final items = _filteredList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        // Search bar
        TextField(
          key: const Key('summaries_search_field'),
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: s.searchSummariesHint,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear_rounded),
                    tooltip: s.clearSearchTooltip,
                  )
                : null,
            fillColor: p.surface,
          ),
        ),
        const SizedBox(height: 12),

        // Category chips (48dp touch height)
        SizedBox(
          height: AppTheme.minTouchTarget,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final selected = _selectedCategory == cat;
              return ChoiceChip(
                key: Key('summary_filter_$cat'),
                label: Text(s.categoryLabel(cat)),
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
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.folder_open_rounded,
                  size: 36,
                  color: p.primary,
                ),
                const SizedBox(height: 10),
                Text(
                  s.noMatchingSummariesTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  s.noMatchingSummariesSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          )
        else
          for (final summary in items) ...[
            _SummaryCard(
              strings: s,
              summary: summary,
              member: widget.store.memberById(summary.memberId),
              icon: _categoryIcon(summary.category),
              onTap: () => _openDetailSheet(context, summary),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.strings,
    required this.summary,
    required this.member,
    required this.icon,
    required this.onTap,
  });

  final AppStrings strings;
  final MedicalSummary summary;
  final FamilyMember? member;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.primaryTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 14, color: p.primaryEmphasis),
                        const SizedBox(width: 4),
                        Text(
                          strings.categoryLabel(summary.category),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.primaryEmphasis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (member != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceSubtle,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          member!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    summary.date,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                summary.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (summary.doctorOrFacility.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  summary.doctorOrFacility,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (summary.keyFindings.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  summary.keyFindings,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: p.inkMuted,
                      ),
                ),
              ],
              if (summary.attachmentName != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.attach_file_rounded,
                      size: 15,
                      color: p.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        summary.attachmentName!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.primaryEmphasis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
