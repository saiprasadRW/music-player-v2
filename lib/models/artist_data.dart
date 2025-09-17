class ArtistData {
  final int id;
  final String artist;
  final int albums;
  final int tracks;

  ArtistData({
    required this.id,
    required this.artist,
    required this.albums,
    required this.tracks,
  });

  factory ArtistData.fromMap(Map<String, dynamic> map) {
    return ArtistData(
      id: map['id']?.toInt() ?? 0,
      artist: map['artist'] ?? 'Unknown Artist',
      albums: map['albums']?.toInt() ?? 0,
      tracks: map['tracks']?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'artist': artist,
      'albums': albums,
      'tracks': tracks,
    };
  }
}
