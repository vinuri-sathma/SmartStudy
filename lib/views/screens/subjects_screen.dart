import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/subject_card.dart';
import '../dialogs/subject_form_sheet.dart';
import '../../models/subject.dart';
import '../dialogs/subject_details_sheet.dart';
import '../../controllers/academic_task_controller.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showAddSubjectSheet(BuildContext context) async {
    final controller = context.read<SubjectController>();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SubjectFormSheet(controller: controller);
      },
    );

    if (!context.mounted) {
      return;
    }

    if (result == true) {
      _searchController.clear();
      controller.setSearchQuery('');

      _showMessage(context, 'Subject added successfully.');
    }
  }

  Future<void> _showSubjectDetails(
    BuildContext context,
    Subject subject,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SubjectDetailsSheet(subject: subject);
      },
    );
  }

  Future<void> _showEditSubjectSheet(
    BuildContext context,
    Subject subject,
  ) async {
    final controller = context.read<SubjectController>();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SubjectFormSheet(controller: controller, subject: subject);
      },
    );

    if (!context.mounted) {
      return;
    }

    if (result == true) {
      _searchController.clear();
      controller.setSearchQuery('');

      _showMessage(context, 'Subject updated successfully.');
    }
  }

  Future<void> _showLinkedTasksWarning(
    BuildContext context,
    Subject subject,
    int linkedTaskCount,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 40,
          ),
          title: const Text(
            'Cannot Delete Subject',
            textAlign: TextAlign.center,
          ),
          content: Text(
            '"${subject.name}" is linked to '
            '$linkedTaskCount '
            '${linkedTaskCount == 1 ? 'academic task' : 'academic tasks'}.\n\n'
            'Please delete or reassign the associated tasks '
            'before deleting this subject.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteSubject(
    BuildContext context,
    Subject subject,
  ) async {
    final controller = context.read<SubjectController>();

    final taskController = context.read<AcademicTaskController>();

    final linkedTaskCount = taskController.countTasksBySubject(subject.id);

    if (linkedTaskCount > 0) {
      await _showLinkedTasksWarning(context, subject, linkedTaskCount);

      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 40,
          ),
          title: const Text('Delete Subject?', textAlign: TextAlign.center),
          content: Text(
            'Are you sure you want to delete "${subject.name}"?\n\n'
            'This action cannot be undone.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.surface,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || confirmed != true) {
      return;
    }

    final updatedLinkedTaskCount = taskController.countTasksBySubject(
      subject.id,
    );

    if (updatedLinkedTaskCount > 0) {
      await _showLinkedTasksWarning(context, subject, updatedLinkedTaskCount);

      return;
    }

    final success = controller.deleteSubject(
      subject.id,
      hasLinkedTasks: taskController.hasTasksForSubject,
    );

    if (success) {
      _showMessage(context, 'Subject deleted successfully.');
    } else {
      _showMessage(context, 'Unable to delete subject.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SubjectController>();
    final subjects = controller.filteredSubjects;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Subjects'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton.filled(
              tooltip: 'Add subject',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.surface,
              ),
              onPressed: () => _showAddSubjectSheet(context),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manage your academic subjects',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _searchController,
                    onChanged: controller.setSearchQuery,
                    decoration: InputDecoration(
                      hintText: 'Search subjects...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: controller.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                controller.setSearchQuery('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 16),
                  _buildSummaryCard(context, controller.totalSubjects),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          controller.searchQuery.trim().isEmpty
                              ? 'All Subjects'
                              : 'Search Results',
                          style: textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        '${subjects.length} subjects',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: subjects.isEmpty
                  ? _buildEmptyState(
                      context,
                      controller.searchQuery.trim().isNotEmpty,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: subjects.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),

                      itemBuilder: (context, index) {
                        final subject = subjects[index];

                        return SubjectCard(
                          key: ValueKey(subject.id),
                          subject: subject,
                          onView: () => _showSubjectDetails(context, subject),
                          onEdit: () => _showEditSubjectSheet(context, subject),
                          onDelete: () =>
                              _confirmDeleteSubject(context, subject),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, int totalSubjects) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: AppColors.primaryDark,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$totalSubjects',
                  style: textTheme.headlineLarge?.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                Text(
                  'Total Subjects',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isSearching) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSearching ? Icons.search_off_rounded : Icons.menu_book_outlined,
              size: 64,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              isSearching ? 'No subjects found' : 'No subjects yet',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? 'Try searching with a different keyword.'
                  : 'Add your first subject to get started.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (!isSearching) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _showAddSubjectSheet(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Subject'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
