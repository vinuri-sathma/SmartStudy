import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../core/constants/app_colors.dart';
import '../../models/academic_task.dart';
import '../widgets/smart_task_card.dart';
import '../widgets/task_sync_status.dart';
import '../dialogs/task_form_sheet.dart';
import '../dialogs/task_details_sheet.dart';

class AcademicTasksScreen extends StatefulWidget {
  const AcademicTasksScreen({super.key});

  @override
  State<AcademicTasksScreen> createState() => _AcademicTasksScreenState();
}

class _AcademicTasksScreenState extends State<AcademicTasksScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _canModify(AcademicTaskController controller) {
    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  bool _canAccessSubjects(SubjectController controller) {
    return !controller.isBackendConnected ||
        (!controller.isLoading &&
            controller.hasReceivedSnapshot &&
            !controller.hasError);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showAddTaskSheet() async {
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    if (!_canModify(taskController) || !_canAccessSubjects(subjectController)) {
      _showMessage('Academic data is not available yet.');
      return;
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return TaskFormSheet(
          taskController: taskController,
          subjectController: subjectController,
        );
      },
    );

    if (!mounted || result != true) {
      return;
    }

    _clearFilters();

    _showMessage(
      taskController.isBackendConnected
          ? 'Task creation submitted for synchronization.'
          : 'Task added successfully.',
    );
  }

  String _formatDuration(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) {
      return '$remainingMinutes min';
    }

    if (remainingMinutes == 0) {
      return '$hours hr';
    }

    return '$hours hr $remainingMinutes min';
  }

  void _showTaskDetails(AcademicTask task) {
    final subjectController = context.read<SubjectController>();

    final subject = subjectController.getSubjectById(task.subjectId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return TaskDetailsSheet(
          task: task,
          subjectName: subject?.name ?? 'Unknown Subject',
        );
      },
    );
  }

  Future<void> _showEditTaskSheet(AcademicTask task) async {
    final taskController = context.read<AcademicTaskController>();
    final subjectController = context.read<SubjectController>();

    if (!_canModify(taskController) || !_canAccessSubjects(subjectController)) {
      _showMessage('Academic data is not available yet.');
      return;
    }

    final currentTask = taskController.getTaskById(task.id);

    if (currentTask == null) {
      _showMessage('The selected task no longer exists.');
      return;
    }

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return TaskFormSheet(
          taskController: taskController,
          subjectController: subjectController,
          task: currentTask,
        );
      },
    );

    if (!mounted || result != true) {
      return;
    }

    _clearFilters();

    _showMessage(
      taskController.isBackendConnected
          ? 'Task update submitted for synchronization.'
          : 'Task updated successfully.',
    );
  }

  void _toggleTaskCompletion(AcademicTask task) {
    final controller = context.read<AcademicTaskController>();

    if (!_canModify(controller)) {
      _showMessage('Academic task data is not available yet.');
      return;
    }

    final currentTask = controller.getTaskById(task.id);

    if (currentTask == null) {
      _showMessage('The selected task no longer exists.');
      return;
    }

    final success = controller.toggleTaskCompletion(task.id);

    if (!success) {
      _showMessage(controller.errorMessage ?? 'Unable to update task status.');
      return;
    }

    _showMessage(
      controller.isBackendConnected
          ? 'Task status update submitted for synchronization.'
          : currentTask.isCompleted
          ? 'Task marked as incomplete.'
          : 'Task marked as completed.',
    );
  }

  Future<void> _showLinkedSessionsWarning(
    AcademicTask task,
    int linkedSessionCount,
  ) async {
    final sessionLabel = linkedSessionCount == 1
        ? 'study session'
        : 'study sessions';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 36,
          ),
          title: const Text('Cannot Delete Task'),
          content: Text(
            '"${task.title}" is linked to '
            '$linkedSessionCount $sessionLabel.\n\n'
            'Please delete or reassign the linked study sessions '
            'before deleting this academic task.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteTask(AcademicTask task) async {
    final controller = context.read<AcademicTaskController>();
    final sessionController = context.read<StudySessionController>();

    if (!_canModify(controller)) {
      _showMessage('Academic task data is not available yet.');
      return;
    }

    if (sessionController.isBackendConnected &&
        (sessionController.isLoading ||
            !sessionController.hasReceivedSnapshot ||
            sessionController.hasError)) {
      _showMessage('Study session data is not available yet.');
      return;
    }

    if (controller.getTaskById(task.id) == null) {
      _showMessage('The selected task no longer exists.');
      return;
    }

    final linkedSessionCount = sessionController.countSessionsByTask(task.id);

    if (linkedSessionCount > 0) {
      await _showLinkedSessionsWarning(task, linkedSessionCount);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 32,
          ),
          title: const Text('Delete Task?'),
          content: Text(
            'Are you sure you want to delete "${task.title}"? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) {
      return;
    }

    if (!_canModify(controller)) {
      _showMessage('Academic task data is not available yet.');
      return;
    }

    if (sessionController.isBackendConnected &&
        (sessionController.isLoading ||
            !sessionController.hasReceivedSnapshot ||
            sessionController.hasError)) {
      _showMessage('Study session data is not available yet.');
      return;
    }

    if (controller.getTaskById(task.id) == null) {
      _showMessage('The selected task no longer exists.');
      return;
    }

    final currentLinkedSessionCount = sessionController.countSessionsByTask(
      task.id,
    );

    if (currentLinkedSessionCount > 0) {
      await _showLinkedSessionsWarning(task, currentLinkedSessionCount);
      return;
    }

    final success = controller.deleteTask(
      task.id,
      hasLinkedSessions: sessionController.hasSessionsForTask,
    );

    _showMessage(
      success
          ? controller.isBackendConnected
                ? 'Task deletion submitted for synchronization.'
                : 'Task deleted successfully.'
          : controller.errorMessage ?? 'Unable to delete task.',
    );
  }

  void _clearFilters() {
    _searchController.clear();
    context.read<AcademicTaskController>().clearFilters();
  }

  bool _hasActiveFilters(AcademicTaskController controller) {
    return controller.searchQuery.trim().isNotEmpty ||
        controller.selectedSubjectId != null ||
        controller.selectedPriority != null ||
        controller.selectedStatus != TaskStatusFilter.all;
  }

  Widget _buildSummaryCard(String label, int count, Color color) {
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(
    AcademicTaskController controller,
    SubjectController subjectController,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final subjects = subjectController.subjects;
    final selectedSubjectId = controller.selectedSubjectId;

    final subjectFilter = DropdownButtonFormField<String>(
      key: ValueKey('subject-filter-$selectedSubjectId'),
      initialValue: selectedSubjectId ?? '',
      isExpanded: true,
      style: textTheme.bodySmall,
      decoration: const InputDecoration(
        labelText: 'Subject',
        prefixIcon: Icon(Icons.menu_book_outlined, size: 20),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: [
        const DropdownMenuItem<String>(value: '', child: Text('All Subjects')),
        if (selectedSubjectId != null &&
            !subjects.any((subject) => subject.id == selectedSubjectId))
          DropdownMenuItem<String>(
            value: selectedSubjectId,
            child: const Text('Unavailable Subject'),
          ),
        ...subjects.map(
          (subject) => DropdownMenuItem<String>(
            value: subject.id,
            child: Text(subject.name, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: (value) {
        controller.setSubjectFilter(
          value == null || value.isEmpty ? null : value,
        );
      },
    );

    final priorityFilter = DropdownButtonFormField<String>(
      key: ValueKey('priority-filter-${controller.selectedPriority?.name}'),
      initialValue: controller.selectedPriority?.name ?? '',
      isExpanded: true,
      style: textTheme.bodySmall,
      decoration: const InputDecoration(
        labelText: 'Priority',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: const [
        DropdownMenuItem<String>(value: '', child: Text('All Priorities')),
        DropdownMenuItem<String>(value: 'high', child: Text('High')),
        DropdownMenuItem<String>(value: 'medium', child: Text('Medium')),
        DropdownMenuItem<String>(value: 'low', child: Text('Low')),
      ],
      onChanged: (value) {
        final priority = switch (value) {
          'high' => TaskPriority.high,
          'medium' => TaskPriority.medium,
          'low' => TaskPriority.low,
          _ => null,
        };

        controller.setPriorityFilter(priority);
      },
    );

    final statusFilter = DropdownButtonFormField<TaskStatusFilter>(
      key: ValueKey('status-filter-${controller.selectedStatus.name}'),
      initialValue: controller.selectedStatus,
      isExpanded: true,
      style: textTheme.bodySmall,
      decoration: const InputDecoration(
        labelText: 'Status',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      items: const [
        DropdownMenuItem<TaskStatusFilter>(
          value: TaskStatusFilter.all,
          child: Text('All Statuses'),
        ),
        DropdownMenuItem<TaskStatusFilter>(
          value: TaskStatusFilter.pending,
          child: Text('Pending'),
        ),
        DropdownMenuItem<TaskStatusFilter>(
          value: TaskStatusFilter.completed,
          child: Text('Completed'),
        ),
        DropdownMenuItem<TaskStatusFilter>(
          value: TaskStatusFilter.overdue,
          child: Text('Overdue'),
        ),
      ],
      onChanged: (value) {
        if (value != null) {
          controller.setStatusFilter(value);
        }
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.filter_list_rounded,
              color: AppColors.primaryDark,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text('Filters', style: textTheme.titleMedium)),
            TextButton(
              onPressed: _hasActiveFilters(controller) ? _clearFilters : null,
              child: const Text('Clear Filters'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        subjectFilter,
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 280) {
              return Column(
                children: [
                  priorityFilter,
                  const SizedBox(height: 12),
                  statusFilter,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: priorityFilter),
                const SizedBox(width: 12),
                Expanded(child: statusFilter),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState(
    AcademicTaskController controller,
    SubjectController subjectController,
  ) {
    final textTheme = Theme.of(context).textTheme;

    final hasTasks = controller.totalTasks > 0;

    final isEmptyCache =
        controller.isBackendConnected && controller.isFromCache && !hasTasks;

    final String title;
    final String description;

    if (hasTasks) {
      title = 'No matching tasks';
      description = 'Try changing your search or filters.';
    } else if (isEmptyCache) {
      title = 'No cached tasks';
      description =
          'No academic tasks are currently available in the local cache.';
    } else {
      title = 'No academic tasks yet';
      description =
          'Add your first academic task to start planning your studies.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasTasks ? Icons.search_off_rounded : Icons.assignment_outlined,
                size: 42,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (hasTasks)
              OutlinedButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Clear Filters'),
              )
            else
              FilledButton.icon(
                onPressed:
                    _canModify(controller) &&
                        _canAccessSubjects(subjectController)
                    ? _showAddTaskSheet
                    : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Task'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading tasks...'),
        ],
      ),
    );
  }

  Widget _buildErrorState(AcademicTaskController controller) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppColors.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Unable to load tasks',
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            controller.errorMessage ?? 'Unable to retrieve academic task data.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: controller.isLoading
                ? null
                : () {
                    controller.retryLoading();
                  },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AcademicTaskController>();
    final subjectController = context.watch<SubjectController>();

    final textTheme = Theme.of(context).textTheme;
    final tasks = controller.filteredTasks;
    final hasActiveFilters = _hasActiveFilters(controller);

    final canAddTask =
        _canModify(controller) && _canAccessSubjects(subjectController);

    final String sectionTitle;

    if (controller.searchQuery.trim().isNotEmpty) {
      sectionTitle = 'Search Results';
    } else if (hasActiveFilters) {
      sectionTitle = 'Filtered Tasks';
    } else {
      sectionTitle = 'All Tasks';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Tasks'),
        actions: [
          IconButton(
            onPressed: canAddTask ? _showAddTaskSheet : null,
            tooltip: 'Add Task',
            icon: const Icon(Icons.add_circle_rounded),
            color: AppColors.primaryDark,
            iconSize: 32,
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage and prioritize your academic tasks',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (controller.isBackendConnected) ...[
                      const SizedBox(height: 12),
                      TaskSyncStatus(controller: controller),
                    ],
                    if (!_canAccessSubjects(subjectController)) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Subject data is not available yet. Check the Subjects screen.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: controller.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Search tasks...',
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
                    Row(
                      children: [
                        _buildSummaryCard(
                          'Total Tasks',
                          controller.totalTasks,
                          AppColors.primaryDark,
                        ),
                        const SizedBox(width: 8),
                        _buildSummaryCard(
                          'Pending',
                          controller.pendingTasks,
                          AppColors.mediumPriority,
                        ),
                        const SizedBox(width: 8),
                        _buildSummaryCard(
                          'Completed',
                          controller.completedTasks,
                          AppColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildFilters(controller, subjectController),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sectionTitle,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${tasks.length} '
                          '${tasks.length == 1 ? 'task' : 'tasks'}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (controller.isBackendConnected &&
                !controller.hasReceivedSnapshot &&
                controller.isLoading)
              SliverToBoxAdapter(child: _buildLoadingState())
            else if (controller.isBackendConnected &&
                !controller.hasReceivedSnapshot &&
                controller.hasError)
              SliverToBoxAdapter(child: _buildErrorState(controller))
            else if (controller.isBackendConnected &&
                !controller.hasReceivedSnapshot)
              SliverToBoxAdapter(child: _buildLoadingState())
            else if (tasks.isEmpty)
              SliverToBoxAdapter(
                child: _buildEmptyState(controller, subjectController),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final task = tasks[index];

                    final subject = subjectController.getSubjectById(
                      task.subjectId,
                    );

                    return Padding(
                      key: ValueKey(task.id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SmartTaskCard(
                        title: task.title,
                        subjectName: subject?.name ?? 'Unknown Subject',
                        deadline: DateFormat('dd MMM yyyy, hh:mm a')
                            .format(task.deadline.toLocal()),
                        estimatedDuration: _formatDuration(
                          task.estimatedDuration,
                        ),
                        priorityScore: controller.getPriorityScore(task),
                        isCompleted: task.isCompleted,
                        isOverdue: task.isOverdue,
                        onView: () => _showTaskDetails(task),
                        onToggleComplete: () => _toggleTaskCompletion(task),
                        onEdit: () => _showEditTaskSheet(task),
                        onDelete: () => _confirmDeleteTask(task),
                      ),
                    );
                  }, childCount: tasks.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
