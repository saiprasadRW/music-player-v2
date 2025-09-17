class AlbumData {
  final int id;
  final String album;
  final String artist;
  final int numberOfSongs;
  final String year;
  final String? albumArt;

  AlbumData({
    required this.id,
    required this.album,
    required this.artist,
    required this.numberOfSongs,
    required this.year,
    this.albumArt,
  });

  factory AlbumData.fromMap(Map<String, dynamic> map) {
    return AlbumData(
      id: map['id']?.toInt() ?? 0,
      album: map['album'] ?? 'Unknown Album',
      artist: map['artist'] ?? 'Unknown Artist',
      numberOfSongs: map['numberOfSongs']?.toInt() ?? 0,
      year: map['year']?.toString() ?? 'Unknown Year',
      albumArt: map['albumArtUri']! != null && map['albumArtUri'].toString().isNotEmpty
          ? map['albumArtUri'] as String
          : "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'album': album,
      'artist': artist,
      'numberOfSongs': numberOfSongs,
      'year': year,
      'albumArt': albumArt??"",
    };
  }
}
