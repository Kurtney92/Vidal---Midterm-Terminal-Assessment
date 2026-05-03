class Task {
  final int? id;
  final String? userId;
  final String title;
  final String description;
  final int isSynced;

  const Task({
    this.id,
    this.userId,
    required this.title,
    required this.description,
    required this.isSynced,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'isSynced': isSynced,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as int?,
      userId: map['userId'] as String?,
      title: (map['title'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      isSynced: (map['isSynced'] ?? 0) as int,
    );
  }

  Task copyWith({
    int? id,
    String? userId,
    String? title,
    String? description,
    int? isSynced,
  }) {
    return Task(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
