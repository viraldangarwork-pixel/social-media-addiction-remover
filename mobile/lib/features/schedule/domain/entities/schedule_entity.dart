import 'package:equatable/equatable.dart';

/// A blocking schedule rule.
/// Example: Block Instagram 9AM–6PM on Mon–Fri.
class ScheduleEntity extends Equatable {
  final String id;
  final String name;
  final TimeOfDayEntity startTime;
  final TimeOfDayEntity endTime;
  final Set<DayOfWeek> activeDays;
  final List<String> blockedPackages; // Package names
  final bool isEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScheduleEntity({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.activeDays,
    required this.blockedPackages,
    this.isEnabled = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Check if this schedule is currently active.
  bool get isCurrentlyActive {
    if (!isEnabled) return false;

    final now = DateTime.now();
    final currentDay = DayOfWeek.fromDateTime(now);

    if (!activeDays.contains(currentDay)) return false;

    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    // Handle overnight schedules (e.g., 10PM–6AM)
    if (startMinutes <= endMinutes) {
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    } else {
      return currentMinutes >= startMinutes || currentMinutes < endMinutes;
    }
  }

  /// Returns true if this schedule overlaps with [other].
  bool overlapsWith(ScheduleEntity other) {
    // Check if they share any days
    final sharedDays = activeDays.intersection(other.activeDays);
    if (sharedDays.isEmpty) return false;

    // Check time overlap
    final thisStart = startTime.toMinutes;
    final thisEnd = endTime.toMinutes;
    final otherStart = other.startTime.toMinutes;
    final otherEnd = other.endTime.toMinutes;

    return thisStart < otherEnd && thisEnd > otherStart;
  }

  ScheduleEntity copyWith({
    String? name,
    TimeOfDayEntity? startTime,
    TimeOfDayEntity? endTime,
    Set<DayOfWeek>? activeDays,
    List<String>? blockedPackages,
    bool? isEnabled,
  }) {
    return ScheduleEntity(
      id: id,
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      activeDays: activeDays ?? this.activeDays,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      isEnabled: isEnabled ?? this.isEnabled,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
    id, name, startTime, endTime, activeDays, blockedPackages, isEnabled,
  ];
}

/// Simple time-of-day value object.
class TimeOfDayEntity extends Equatable {
  final int hour;   // 0–23
  final int minute; // 0–59

  const TimeOfDayEntity({required this.hour, required this.minute});

  int get toMinutes => hour * 60 + minute;

  String get formatted {
    final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  factory TimeOfDayEntity.fromMinutes(int minutes) {
    return TimeOfDayEntity(hour: minutes ~/ 60, minute: minutes % 60);
  }

  @override
  List<Object?> get props => [hour, minute];
}

/// Day of week enum.
enum DayOfWeek {
  monday, tuesday, wednesday, thursday, friday, saturday, sunday;

  String get shortName {
    switch (this) {
      case DayOfWeek.monday: return 'Mon';
      case DayOfWeek.tuesday: return 'Tue';
      case DayOfWeek.wednesday: return 'Wed';
      case DayOfWeek.thursday: return 'Thu';
      case DayOfWeek.friday: return 'Fri';
      case DayOfWeek.saturday: return 'Sat';
      case DayOfWeek.sunday: return 'Sun';
    }
  }

  static DayOfWeek fromDateTime(DateTime dt) {
    return DayOfWeek.values[dt.weekday - 1];
  }

  /// Mon–Fri preset
  static Set<DayOfWeek> get weekdays =>
      {monday, tuesday, wednesday, thursday, friday};

  /// All days preset
  static Set<DayOfWeek> get allDays =>
      {monday, tuesday, wednesday, thursday, friday, saturday, sunday};
}
