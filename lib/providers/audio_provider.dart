import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/album_data.dart';
import 'package:music_player/models/artist_data.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/models/genre_model.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:music_player/providers/player_provider.dart';
import 'package:permission_handler/permission_handler.dart';

final audioProvider = ChangeNotifierProvider((ref) => AudioNotifier(ref));

class AudioNotifier extends ChangeNotifier {
  static const MethodChannel channel = MethodChannel('audio_scanner');
  final Ref _ref;

  String _currentSong = '';
  List<AudioFile> _songs = [];
  List<AlbumData> _albums = [];
  List<ArtistData> _artists = [];
  List<GenreModel> _genres = [];
  List<String> _folders = [];
  List<PlayListModel> _playlists = [];
  final Logger logger = Logger();

  String get currentSong => _currentSong;
  List<AudioFile> get songs => _songs;
  List<AlbumData> get albums => _albums;
  List<ArtistData> get artists => _artists;
  List<GenreModel> get genres => _genres;
  List<String> get folders => _folders;
  List<PlayListModel> get playlists => _playlists;

  AudioNotifier(this._ref) {
    loadAllMediaData();
  }

  // Play a single song (creates queue with all songs, starts from selected)
  void playSong(AudioFile song) {
    final index = _songs.indexOf(song);
    if (index != -1) {
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(_songs, index);
      _currentSong = song.path;
      notifyListeners();
    }
  }

  // Play songs from a specific list (album, artist, playlist, etc.)
  void playFromList(List<AudioFile> songList, AudioFile selectedSong) {
    final index = songList.indexOf(selectedSong);
    if (index != -1) {
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(songList, index);
      _currentSong = selectedSong.path;
      notifyListeners();
    }
  }

  // Add song to current queue
  void addSongToQueue(AudioFile song) {
    final playerNotifier = _ref.read(playerProvider);
    playerNotifier.addToQueue(song);
  }

  // Add album to queue
  void addAlbumToQueue(String albumName) {
    final albumSongs = getSongsByAlbum(albumName);
    final playerNotifier = _ref.read(playerProvider);
    playerNotifier.addMultipleToQueue(albumSongs);
  }

  // Add artist songs to queue
  void addArtistToQueue(String artistName) {
    final artistSongs = getSongsByArtist(artistName);
    final playerNotifier = _ref.read(playerProvider);
    playerNotifier.addMultipleToQueue(artistSongs);
  }

  // Play entire album
  void playAlbum(String albumName, {AudioFile? startingSong}) {
    final albumSongs = getSongsByAlbum(albumName);
    if (albumSongs.isNotEmpty) {
      final startIndex =
          startingSong != null ? albumSongs.indexOf(startingSong) : 0;
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(
          albumSongs, startIndex.clamp(0, albumSongs.length - 1));
      _currentSong =
          albumSongs[startIndex.clamp(0, albumSongs.length - 1)].path;
      notifyListeners();
    }
  }

  // Play all songs by artist
  void playArtist(String artistName, {AudioFile? startingSong}) {
    final artistSongs = getSongsByArtist(artistName);
    if (artistSongs.isNotEmpty) {
      final startIndex =
          startingSong != null ? artistSongs.indexOf(startingSong) : 0;
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(
          artistSongs, startIndex.clamp(0, artistSongs.length - 1));
      _currentSong =
          artistSongs[startIndex.clamp(0, artistSongs.length - 1)].path;
      notifyListeners();
    }
  }

  // Play all songs by genre
  void playGenre(String genreName, {AudioFile? startingSong}) {
    final genreSongs = getSongsByGenre(genreName);
    if (genreSongs.isNotEmpty) {
      final startIndex =
          startingSong != null ? genreSongs.indexOf(startingSong) : 0;
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(
          genreSongs, startIndex.clamp(0, genreSongs.length - 1));
      _currentSong =
          genreSongs[startIndex.clamp(0, genreSongs.length - 1)].path;
      notifyListeners();
    }
  }

  // Play all songs from folder
  void playFolder(String folderPath, {AudioFile? startingSong}) {
    final folderSongs = getSongsByFolder(folderPath);
    if (folderSongs.isNotEmpty) {
      final startIndex =
          startingSong != null ? folderSongs.indexOf(startingSong) : 0;
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(
          folderSongs, startIndex.clamp(0, folderSongs.length - 1));
      _currentSong =
          folderSongs[startIndex.clamp(0, folderSongs.length - 1)].path;
      notifyListeners();
    }
  }

  // Play all songs (shuffle all)
  void playAllSongs({bool shuffle = false}) {
    if (_songs.isNotEmpty) {
      final playerNotifier = _ref.read(playerProvider);
      playerNotifier.setQueueAndPlay(_songs, 0);
      if (shuffle) {
        playerNotifier.toggleShuffle();
      }
      _currentSong = _songs[0].path;
      notifyListeners();
    }
  }

  void setSong(String path) {
    _currentSong = path;
    notifyListeners();
  }

  void removeSong() {
    _currentSong = '';
    notifyListeners();
  }

  Future<void> loadSongs() async {
    try {
      // Request storage or media permission
      final permission = (await Permission.audio.request());
      if (!permission.isGranted) {
        logger.i("Permission not granted by user");
        return;
      }
      logger.i("Permission granted, loading songs...");
      final List<dynamic> result = await channel.invokeMethod('scanAudioFiles');
      logger.i("Loaded ${result.length} songs");
      logger.i(
          "Song: ${result[0]['albumArtUri']}, type: ${result[0]['albumArtUri'].runtimeType}");
      _songs = result.map((e) => AudioFile.fromMap(e)).toList();
      logger.i('Loaded ${_songs[1].albumArt}');
      notifyListeners();
    } catch (e) {
      logger.e('Error loading songs: $e');
    }
  }

  // Load all albums
  Future<void> loadAlbums() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted for albums");
        return;
      }

      final List<dynamic> result = await channel.invokeMethod('scanAlbums');
      _albums = result
          .map((e) => AlbumData.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      notifyListeners();
    } catch (e) {
      logger.e('Error loading albums: $e');
    }
  }

  // Load all artists
  Future<void> loadArtists() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted for artists");
        return;
      }

      final List<dynamic> result = await channel.invokeMethod('scanArtists');
      _artists = result
          .map((e) => ArtistData.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      notifyListeners();
    } catch (e) {
      logger.e('Error loading artists: $e');
    }
  }

  // Load all genres
  Future<void> loadGenres() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted for genres");
        return;
      }

      final List<dynamic> result = await channel.invokeMethod('scanGenres');
      _genres = result
          .map((e) => GenreModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      notifyListeners();
    } catch (e) {
      logger.e('Error loading genres: $e');
    }
  }

  // Load all folders
  Future<void> loadFolders() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted for folders");
        return;
      }

      final List<dynamic> result = await channel.invokeMethod('scanFolders');
      _folders = result.cast<String>();
      notifyListeners();
    } catch (e) {
      logger.e('Error loading folders: $e');
    }
  }

  // Load all playlists
  Future<void> loadPlaylists() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted for playlists");
        return;
      }

      final List<dynamic> result = await channel.invokeMethod('scanPlaylists');
      _playlists = result.map((e) => PlayListModel.fromMap(e)).toList();
      notifyListeners();
    } catch (e) {
      logger.e('Error loading playlists: $e');
    }
  }

  // Load all data at once
  Future<void> loadAllMediaData() async {
    try {
      final permission = await Permission.audio.request();
      if (!permission.isGranted) {
        logger.i("Permission not granted by user");
        return;
      }

      // Load all data concurrently for better performance
      await Future.wait([
        loadSongs(),
        loadAlbums(),
        loadArtists(),
        loadGenres(),
        loadFolders(),
        loadPlaylists(),
      ]);
    } catch (e) {
      logger.e('Error loading all media data: $e');
    }
  }

  // Refresh all data
  Future<void> refreshMediaData() async {
    _songs.clear();
    _albums.clear();
    _artists.clear();
    _genres.clear();
    _folders.clear();
    _playlists.clear();
    notifyListeners();

    await loadAllMediaData();
  }

  // Get songs by album
  List<AudioFile> getSongsByAlbum(String albumName) {
    return _songs.where((song) => song.album == albumName).toList();
  }

  // Get songs by artist
  List<AudioFile> getSongsByArtist(String artistName) {
    return _songs.where((song) => song.artist == artistName).toList();
  }

  // Get songs by folder
  List<AudioFile> getSongsByFolder(String folderPath) {
    return _songs.where((song) => song.path.contains(folderPath)).toList();
  }

  List<AudioFile> getSongsByGenre(String genreName) {
    return _songs.where((song) => song.genre == genreName).toList();
  }

  // Search functionality
  List<AudioFile> searchSongs(String query) {
    if (query.isEmpty) return _songs;

    final lowercaseQuery = query.toLowerCase();
    return _songs.where((song) {
      return song.title.toLowerCase().contains(lowercaseQuery) ||
          song.artist.toLowerCase().contains(lowercaseQuery) ||
          song.album.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }
}
