class MemoryCategory {
  static const personal = 'personal';
  static const family = 'family';
  static const friends = 'friends';
  static const travel = 'travel';
  static const achievement = 'achievement';
  static const other = 'other';

  static const values = [
    personal,
    family,
    friends,
    travel,
    achievement,
    other,
  ];

  static String label(String value) {
    return switch (value) {
      personal => 'Personal',
      family => 'Family',
      friends => 'Friends',
      travel => 'Travel',
      achievement => 'Achievement',
      other => 'Other',
      _ => value,
    };
  }
}

class MemoryAlbum {
  final int? id;
  final String name;
  final String? description;

  const MemoryAlbum({this.id, required this.name, this.description});

  factory MemoryAlbum.fromMap(Map<String, Object?> map) {
    return MemoryAlbum(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
    );
  }
}

class MemoryPhoto {
  final int? id;
  final int memoryId;
  final String relativePath;
  final String originalName;
  final int sortOrder;

  const MemoryPhoto({
    this.id,
    required this.memoryId,
    required this.relativePath,
    required this.originalName,
    required this.sortOrder,
  });

  factory MemoryPhoto.fromMap(Map<String, Object?> map) {
    return MemoryPhoto(
      id: map['id'] as int,
      memoryId: map['memory_id'] as int,
      relativePath: map['relative_path'] as String,
      originalName: map['original_name'] as String,
      sortOrder: map['sort_order'] as int,
    );
  }
}

class PersonalMemory {
  final int? id;
  final int? albumId;
  final String title;
  final String story;
  final DateTime memoryDate;
  final String? location;
  final String category;
  final bool isFavorite;
  final List<MemoryPhoto> photos;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PersonalMemory({
    this.id,
    this.albumId,
    required this.title,
    required this.story,
    required this.memoryDate,
    this.location,
    required this.category,
    this.isFavorite = false,
    this.photos = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory PersonalMemory.fromMap(
    Map<String, Object?> map, {
    List<MemoryPhoto> photos = const [],
  }) {
    return PersonalMemory(
      id: map['id'] as int,
      albumId: map['album_id'] as int?,
      title: map['title'] as String,
      story: map['story'] as String,
      memoryDate: DateTime.parse(map['memory_date'] as String),
      location: map['location'] as String?,
      category: map['category'] as String,
      isFavorite: (map['is_favorite'] as int) == 1,
      photos: List.unmodifiable(photos),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class MemoryFilter {
  final String query;
  final String? category;
  final int? albumId;
  final bool favoritesOnly;

  const MemoryFilter({
    this.query = '',
    this.category,
    this.albumId,
    this.favoritesOnly = false,
  });
}
