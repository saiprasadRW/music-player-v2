// ignore_for_file: unrelated_type_equality_checks

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlaylistManager {
  static const String _playlistsKey = 'user_playlists';
  static const String _audioFilesKey = 'audio_files_cache';

  static PlaylistManager? _instance;
  static PlaylistManager get instance => _instance ??= PlaylistManager._();

  PlaylistManager._();

  List<PlayListModel> _playlists = [];
  Map<int, AudioFile> _audioFilesCache = {};

  // Getters
  List<PlayListModel> get playlists => List.unmodifiable(_playlists);

  Logger logger = Logger();

  // Initialize playlist manager
  Future<void> initialize() async {
    await _loadPlaylists();
    // await _createDefaultPlaylists();
  }

  // Cache audio files for quick access
  void cacheAudioFiles(List<AudioFile> audioFiles) {
    _audioFilesCache.clear();
    for (var file in audioFiles) {
      _audioFilesCache[file.id] = file;
    }
    _saveAudioFilesCache();
  }

  // Get audio files for a playlist
  List<AudioFile> getPlaylistAudioFiles(String playlistId) {
    final playlist = getPlaylistById(playlistId);
    if (playlist == null) return [];

    return playlist.songIds
        .where((id) => _audioFilesCache.containsKey(id))
        .map((id) => _audioFilesCache[id]!)
        .toList();
  }

  // Create a new playlist
  Future<int?> createPlaylist(String name, {String description = ''}) async {
    if (name.trim().isEmpty) return null;

    // Check for duplicate names
    if (_playlists.any((p) => p.name.toLowerCase() == name.toLowerCase())) {
      return null;
    }

    final playlist = PlayListModel(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name.trim(),
      description: description.trim(),
      songIds: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _playlists.add(playlist);
    final saved = await _savePlaylists();
    return saved ? playlist.id : null;
  }

  // Add audio file to playlist
  Future<bool> addToPlaylist(String playlistId, AudioFile audioFile) async {
    int? playlistIdInt = int.tryParse(playlistId);
    final playlistIndex = _playlists.indexWhere((p) => p.id == playlistIdInt);
    // logger.i('Playlist index for $playlistId: $playlistIndex');
    // logger.i(
    //     'Adding ${audioFile.displayName} to playlistId: $playlistId'); // Debug
    if (playlistIndex == -1) return false;

    final playlist = _playlists[playlistIndex];
    // logger.i('AudioFile ID: ${audioFile.id}');
    // logger.i('Current playlist songIds: ${playlist.songIds}');
    if (playlist.songIds.contains(audioFile.id)) {
      // logger.i(
      //     '${audioFile.displayName} already exists in playlistId: $playlistId'); // Debug
      return false; // Already exists
    }

    final updatedPlaylist = playlist.copyWith(
      songIds: [...playlist.songIds, audioFile.id],
      updatedAt: DateTime.now(),
    );

    _playlists[playlistIndex] = updatedPlaylist;
    _audioFilesCache[audioFile.id] = audioFile;

    await _savePlaylists();
    await _saveAudioFilesCache();
    return true;
  }

  // Remove audio file from playlist
  Future<bool> removeFromPlaylist(String playlistId, int audioFileId) async {
    int? playlistIdInt = int.tryParse(playlistId);
    final playlistIndex = _playlists.indexWhere((p) => p.id == playlistIdInt);
    if (playlistIndex == -1) return false;

    final playlist = _playlists[playlistIndex];
    final newSongIds =
        playlist.songIds.where((id) => id != audioFileId).toList();

    final updatedPlaylist = playlist.copyWith(
      songIds: newSongIds,
      updatedAt: DateTime.now(),
    );

    _playlists[playlistIndex] = updatedPlaylist;

    //Check in audio files cache
    bool existsInOtherPlaylist = _playlists.any((otherPlaylist) =>
        otherPlaylist.id != playlistIdInt &&
        otherPlaylist.songIds.contains(audioFileId));
    if (!existsInOtherPlaylist) {
      _audioFilesCache.remove(audioFileId);
      // logger.i(
      //     'Removed audio file $audioFileId from cache as it\'s not used in any other playlist');
      await _saveAudioFilesCache();
    } else {
      // logger.i(
      //     'Audio file $audioFileId kept in cache as it exists in other playlists');
    }
    await _savePlaylists();
    return true;
  }

  // Delete playlist
  Future<bool> deletePlaylist(String playlistId) async {
    final playlist = getPlaylistById(playlistId);
    if (playlist == null) {
      // logger.i('Playlist not found: $playlistId');
      return false;
    }

    if (_isDefaultPlaylist(playlist.name)) return false;

    final playlistSongIds = playlist.songIds;

    _playlists.removeWhere((p) => p.id == playlist.id);
    // logger.i('Deleted playlist: ${playlist.name}');

    // Check each song ID from the deleted playlist
    for (int songId in playlistSongIds) {
      // Check if the song exists in any remaining playlist
      bool existsInOtherPlaylist = _playlists.any(
          (remainingPlaylist) => remainingPlaylist.songIds.contains(songId));

      // If the song doesn't exist in any other playlist, remove it from cache
      if (!existsInOtherPlaylist) {
        _audioFilesCache.remove(songId);
        // logger.i(
        //     'Removed audio file $songId from cache as it\'s not used in any other playlist');
      }
    }
    bool? saved = await _savePlaylists();
    // logger.i('Playlists saved: $saved after deleting $playlistId');
    // _audioFilesCache.clear();
    await _saveAudioFilesCache();
    // logger.i('Playlists saved: $saved after deleting $playlistId');
    return saved;
  }

  // Update playlist info
  Future<bool> updatePlaylist(String playlistId,
      {String? name, String? description}) async {
    int? playlistIdInt = int.tryParse(playlistId);
    final playlistIndex = _playlists.indexWhere((p) => p.id == playlistIdInt);
    if (playlistIndex == -1) return false;

    final playlist = _playlists[playlistIndex];

    // Check for duplicate names (excluding current playlist)
    if (name != null && name.trim().isNotEmpty) {
      if (_playlists.any((p) =>
          p.id != playlistIdInt &&
          p.name.toLowerCase() == name.toLowerCase())) {
        return false;
      }
    }

    final updatedPlaylist = playlist.copyWith(
      name: name ?? playlist.name,
      description: description ?? playlist.description,
      updatedAt: DateTime.now(),
    );

    _playlists[playlistIndex] = updatedPlaylist;
    final saved = await _savePlaylists();
    return saved;
  }

  // Get playlist by ID
  PlayListModel? getPlaylistById(String playlistId) {
    try {
      int? playlistIdInt = int.tryParse(playlistId);
      return _playlists.firstWhere((p) => p.id == playlistIdInt);
    } catch (e) {
      return null;
    }
  }

  // Get playlist by name
  PlayListModel? getPlaylistByName(String name) {
    try {
      return _playlists
          .firstWhere((p) => p.name.toLowerCase() == name.toLowerCase());
    } catch (e) {
      return null;
    }
  }

  // Reorder playlists
  Future<void> reorderPlaylists(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final playlist = _playlists.removeAt(oldIndex);
    _playlists.insert(newIndex, playlist);
    await _savePlaylists();
  }

  // Get playlist statistics
  Map<String, dynamic> getPlaylistStats(String playlistId) {
    final audioFiles = getPlaylistAudioFiles(playlistId);
    if (audioFiles.isEmpty) {
      return {
        'count': 0,
        'totalDuration': 0,
        'totalSize': 0,
        'artists': <String>[],
        'genres': <String>[],
      };
    }

    final totalDuration =
        audioFiles.fold<int>(0, (sum, file) => sum + file.duration);
    final totalSize = audioFiles.fold<int>(0, (sum, file) => sum + file.size);
    final artists = audioFiles
        .map((f) => f.artist)
        .where((a) => a.isNotEmpty)
        .toSet()
        .toList();
    final genres = audioFiles
        .map((f) => f.genre)
        .where((g) => g.isNotEmpty)
        .toSet()
        .toList();

    return {
      'count': audioFiles.length,
      'totalDuration': totalDuration,
      'totalSize': totalSize,
      'artists': artists,
      'genres': genres,
    };
  }

  // Private methods
  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final playlistsJson = prefs.getString(_playlistsKey);
      final audioFilesJson = prefs.getString(_audioFilesKey);

      if (playlistsJson != null) {
        final List<dynamic> playlistsList = json.decode(playlistsJson);
        _playlists =
            playlistsList.map((data) => PlayListModel.fromMap(data)).toList();
      }

      if (audioFilesJson != null) {
        final Map<String, dynamic> audioFilesMap = json.decode(audioFilesJson);
        _audioFilesCache = audioFilesMap.map(
          (key, value) => MapEntry(int.parse(key), AudioFile.fromMap(value)),
        );
        // logger.i(
        //     "Loaded audio files: ${_audioFilesCache.values.map((e) => e.displayName).join(", ")}: ${_audioFilesCache.values.map((e) => e.albumArt).join(", ")}");
      }
    } catch (e) {
      // debugPrint('Error loading playlists: $e');
      _playlists = [];
      _audioFilesCache = {};
    }
  }

  Future<bool> _savePlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final playlistsJson =
          json.encode(_playlists.map((p) => p.toMap()).toList());
      await prefs.setString(_playlistsKey, playlistsJson);
      // logger.i('Playlists saved successfully');
      return true;
    } catch (e) {
      // logger.e('Error saving playlists: $e');
      return false;
    }
  }

  Future<void> _saveAudioFilesCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final audioFilesMap = _audioFilesCache.map(
        (key, value) => MapEntry(key.toString(), value.toMap()),
      );
      // logger.i("Audio files: $audioFilesMap");
      final audioFilesJson = json.encode(audioFilesMap);
      // logger.i("Audio files JSON: $audioFilesJson");
      await prefs.setString(_audioFilesKey, audioFilesJson);
    } catch (e) {
      debugPrint('Error saving audio files cache: $e');
    }
  }

  Future<void> _createDefaultPlaylists() async {
    final defaultPlaylists = ['Favorites', 'Recently Added', 'Most Played'];

    for (final name in defaultPlaylists) {
      if (!_playlists.any((p) => p.name == name)) {
        await createPlaylist(name, description: 'Default $name playlist');
      }
    }
  }

  bool _isDefaultPlaylist(String name) {
    const defaultNames = ['Favorites', 'Recently Added', 'Most Played'];
    return defaultNames.contains(name);
  }
}
