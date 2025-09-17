class PlayListModel {
  final int id;
  final String name;
  final String description;
  final List<int> songIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  PlayListModel({
    required this.id,
    required this.name,
    required this.description,
    required this.songIds,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PlayListModel.fromMap(Map<String, dynamic> map) {
    return PlayListModel(
      id: map['id']?.toInt() ?? 0,
      name: map['name'] ?? 'Unnamed Playlist',
      description: map['description'] ?? '',
      songIds: List<int>.from(map['songIds'] ?? []),
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toString()),
      updatedAt: DateTime.parse(map['updatedAt'] ?? DateTime.now().toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'songIds': songIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  PlayListModel copyWith({
    int? id,
    String? name,
    String? description,
    List<int>? songIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlayListModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      songIds: songIds ?? this.songIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
