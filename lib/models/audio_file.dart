class AudioFile {
  final int id;
  final String title;
  final String artist;
  final String album;
  final int albumId;
  final String path;
  final int duration;
  final int size;
  final String displayName;
  final int dateAdded;
  final String genre;
  final String? albumArt;

  AudioFile({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.path,
    required this.duration,
    required this.size,
    required this.displayName,
    required this.dateAdded,
    required this.genre,
    this.albumArt,
  });

  factory AudioFile.fromMap(Map<dynamic, dynamic> map) => AudioFile(
        id: map['id'] ?? 0,
        title: map['title'] ?? '',
        artist: map['artist'] ?? '',
        album: map['album'] ?? '',
        albumId: map['albumId'] ?? 0,
        path: map['path'] ?? '',
        duration: map['duration'] ?? 0,
        size: map['size'] ?? 0,
        displayName: map['displayName'] ?? '',
        dateAdded: map['dateAdded'] ?? 0,
        genre: map['genre'] ?? '',
        albumArt: map['albumArtUri'] != null &&
                map['albumArtUri'].toString().isNotEmpty
            ? map['albumArtUri'] as String
            : map['albumArt'] != null && map['albumArt'].toString().isNotEmpty
                ? map['albumArt'] as String
                : null,
      );
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'albumId': albumId,
      'path': path,
      'duration': duration,
      'size': size,
      'displayName': displayName,
      'dateAdded': dateAdded,
      'genre': genre,
      'albumArt': albumArt ?? "",
    };
  }
}
