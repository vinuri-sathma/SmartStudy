import 'package:cloud_firestore/cloud_firestore.dart';

import 'study_time_slot.dart';

class StudyPreferences {
  final List<int> availableDays;
  final List<StudyTimeSlot> timeSlots;
  final DateTime updatedAt;

  StudyPreferences({
    required List<int> availableDays,
    required List<StudyTimeSlot> timeSlots,
    required this.updatedAt,
  }) : availableDays = List<int>.unmodifiable(availableDays),
       timeSlots = List<StudyTimeSlot>.unmodifiable(timeSlots);

  factory StudyPreferences.fromFirestore(Map<String, dynamic> data) {
    return StudyPreferences(
      availableDays: List<int>.from(data['availableDays'] as List),
      timeSlots: (data['timeSlots'] as List).map((slot) {
        return StudyTimeSlot.fromFirestore(
          Map<String, dynamic>.from(slot as Map),
        );
      }).toList(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'availableDays': availableDays,
      'timeSlots': timeSlots.map((slot) {
        return slot.toFirestore();
      }).toList(),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  bool isDayAvailable(int weekday) {
    return availableDays.contains(weekday);
  }

  List<StudyTimeSlot> getTimeSlotsForDay(int weekday) {
    final slots = timeSlots.where((slot) => slot.weekday == weekday).toList();

    slots.sort(
      (first, second) => first.startMinutes.compareTo(second.startMinutes),
    );

    return List<StudyTimeSlot>.unmodifiable(slots);
  }

  List<StudyTimeSlot> get activeTimeSlots {
    final slots = timeSlots
        .where((slot) => isDayAvailable(slot.weekday))
        .toList();

    slots.sort((first, second) {
      final dayComparison = first.weekday.compareTo(second.weekday);

      if (dayComparison != 0) {
        return dayComparison;
      }

      return first.startMinutes.compareTo(second.startMinutes);
    });

    return List<StudyTimeSlot>.unmodifiable(slots);
  }

  int get totalAvailableDays => availableDays.length;

  int get totalActiveTimeSlots => activeTimeSlots.length;

  int get totalWeeklyStudyMinutes {
    return activeTimeSlots.fold<int>(
      0,
      (total, slot) => total + slot.durationInMinutes,
    );
  }

  double get totalWeeklyStudyHours => totalWeeklyStudyMinutes / 60;

  bool get hasAvailableStudyTime => totalWeeklyStudyMinutes > 0;

  StudyPreferences copyWith({
    List<int>? availableDays,
    List<StudyTimeSlot>? timeSlots,
    DateTime? updatedAt,
  }) {
    return StudyPreferences(
      availableDays: availableDays ?? this.availableDays,
      timeSlots: timeSlots ?? this.timeSlots,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
