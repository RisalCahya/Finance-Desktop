class JournalMood {
  static const happy = 'happy';
  static const excited = 'excited';
  static const calm = 'calm';
  static const neutral = 'neutral';
  static const sad = 'sad';
  static const stressed = 'stressed';
  static const angry = 'angry';

  static const values = [happy, excited, calm, neutral, sad, stressed, angry];

  static String label(String value) {
    return switch (value) {
      happy => 'Happy',
      excited => 'Excited',
      calm => 'Calm',
      neutral => 'Neutral',
      sad => 'Sad',
      stressed => 'Stressed',
      angry => 'Angry',
      _ => value,
    };
  }
}

class JournalCategory {
  static const personal = 'personal';
  static const work = 'work';
  static const relationship = 'relationship';
  static const health = 'health';
  static const finance = 'finance';
  static const other = 'other';

  static const values = [
    personal,
    work,
    relationship,
    health,
    finance,
    other,
  ];

  static String label(String value) {
    return switch (value) {
      personal => 'Personal',
      work => 'Work',
      relationship => 'Relationship',
      health => 'Health',
      finance => 'Finance',
      other => 'Other',
      _ => value,
    };
  }
}

class JournalEntry {
  final int? id;
  final String title;
  final String content;
  final DateTime entryAt;
  final String mood;
  final String category;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const JournalEntry({
    this.id,
    required this.title,
    required this.content,
    required this.entryAt,
    required this.mood,
    required this.category,
    this.tags = const [],
    this.createdAt,
    this.updatedAt,
  });

  String get entryDateKey =>
      '${entryAt.year.toString().padLeft(4, '0')}-'
      '${entryAt.month.toString().padLeft(2, '0')}-'
      '${entryAt.day.toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'entry_at': entryAt.toIso8601String(),
      'mood': mood,
      'category': category,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory JournalEntry.fromMap(
    Map<String, Object?> map, {
    List<String> tags = const [],
  }) {
    return JournalEntry(
      id: map['id'] as int,
      title: map['title'] as String,
      content: map['content'] as String,
      entryAt: DateTime.parse(map['entry_at'] as String),
      mood: map['mood'] as String,
      category: map['category'] as String,
      tags: List.unmodifiable(tags),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class JournalFilter {
  final String query;
  final DateTime? date;
  final String? mood;
  final String? category;
  final String? tag;

  const JournalFilter({
    this.query = '',
    this.date,
    this.mood,
    this.category,
    this.tag,
  });
}
