enum EventStatus {
  pending,
  completed,
  failed;

  String toDbValue() => name;

  static EventStatus fromDbValue(String value) {
    return EventStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => EventStatus.pending,
    );
  }
}

class ReminderEvent {
  const ReminderEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    required this.targetDateTime,
    required this.status,
  });

  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime targetDateTime;
  final EventStatus status;

  ReminderEvent copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? createdAt,
    DateTime? targetDateTime,
    EventStatus? status,
  }) {
    return ReminderEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      targetDateTime: targetDateTime ?? this.targetDateTime,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'target_date_time': targetDateTime.toIso8601String(),
      'status': status.toDbValue(),
    };
  }

  factory ReminderEvent.fromMap(Map<String, dynamic> map) {
    return ReminderEvent(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      targetDateTime: DateTime.parse(map['target_date_time'] as String),
      status: EventStatus.fromDbValue(map['status'] as String),
    );
  }
}
