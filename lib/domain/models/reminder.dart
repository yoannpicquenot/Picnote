/// The hours offered for a reminder before "Other date or time", on lists
/// and in the Pense-bête.
const reminderHours = [9, 12, 18, 20];

/// A notification on a given day at a given time ("9:00", "20:30").
class Reminder {
  const Reminder({required this.date, required this.time});

  /// [date] at [hour]:[minute].
  Reminder.at(DateTime date, int hour, int minute)
    : this(date: date, time: '$hour:${minute.toString().padLeft(2, '0')}');

  final DateTime date;
  final String time;

  int get hour => int.tryParse(time.split(':').first) ?? 9;

  int get minute {
    final parts = time.split(':');
    return parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  }

  Reminder copyWith({DateTime? date, String? time}) => Reminder(date: date ?? this.date, time: time ?? this.time);

  @override
  bool operator ==(Object other) => other is Reminder && other.date == date && other.time == time;

  @override
  int get hashCode => Object.hash(date, time);
}
