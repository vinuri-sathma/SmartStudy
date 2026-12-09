enum UnscheduledReason { overdue, noAvailableTime, insufficientAvailableTime }

class UnscheduledTask {
  final String taskId;
  final String taskTitle;
  final String subjectId;
  final int requiredMinutes;
  final int scheduledMinutes;
  final UnscheduledReason reason;

  const UnscheduledTask({
    required this.taskId,
    required this.taskTitle,
    required this.subjectId,
    required this.requiredMinutes,
    required this.scheduledMinutes,
    required this.reason,
  });

  int get remainingMinutes {
    final remaining = requiredMinutes - scheduledMinutes;

    return remaining > 0 ? remaining : 0;
  }

  bool get isPartiallyScheduled {
    return scheduledMinutes > 0 && remainingMinutes > 0;
  }

  String get reasonLabel {
    return switch (reason) {
      UnscheduledReason.overdue => 'Task deadline has passed',
      UnscheduledReason.noAvailableTime => 'No suitable study time available',
      UnscheduledReason.insufficientAvailableTime =>
        'Insufficient available study time',
    };
  }
}
