class StudyTimeSlot {
  final String id;
  final int weekday;
  final int startMinutes;
  final int endMinutes;

  const StudyTimeSlot({
    required this.id,
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
  });

  factory StudyTimeSlot.fromFirestore(Map<String, dynamic> data) {
    return StudyTimeSlot(
      id: data['id'] as String,
      weekday: data['weekday'] as int,
      startMinutes: data['startMinutes'] as int,
      endMinutes: data['endMinutes'] as int,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'weekday': weekday,
      'startMinutes': startMinutes,
      'endMinutes': endMinutes,
    };
  }

  int get durationInMinutes => endMinutes - startMinutes;

  String get dayName {
    return switch (weekday) {
      DateTime.monday => 'Monday',
      DateTime.tuesday => 'Tuesday',
      DateTime.wednesday => 'Wednesday',
      DateTime.thursday => 'Thursday',
      DateTime.friday => 'Friday',
      DateTime.saturday => 'Saturday',
      DateTime.sunday => 'Sunday',
      _ => 'Invalid Day',
    };
  }

  StudyTimeSlot copyWith({
    String? id,
    int? weekday,
    int? startMinutes,
    int? endMinutes,
  }) {
    return StudyTimeSlot(
      id: id ?? this.id,
      weekday: weekday ?? this.weekday,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
    );
  }
}
