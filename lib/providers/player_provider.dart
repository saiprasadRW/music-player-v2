import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/audio_file.dart';

enum RepeatMode { none, one, all }

enum ShuffleMode { off, on }

final playerProvider = ChangeNotifierProvider((ref) => PlayerNotifier());

class PlayerNotifier extends ChangeNotifier {
  String _filePath = '';
  List<AudioFile> _queue = [];
  List<AudioFile> _originalQueue = []; // For shuffle/unshuffle
  int _currentIndex = -1;
  RepeatMode _repeatMode = RepeatMode.none;
  ShuffleMode _shuffleMode = ShuffleMode.off;

  String get filePath => _filePath;
  List<AudioFile> get queue => _queue;
  List<AudioFile> get originalQueue => _originalQueue;
  int get currentIndex => _currentIndex;
  RepeatMode get repeatMode => _repeatMode;
  ShuffleMode get shuffleMode => _shuffleMode;
  AudioFile? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _queue.length
          ? _queue[_currentIndex]
          : null;

  double currentPosition = 0.0;
  double volumeValue = 0.5;
  double totalDuration = 0;
  bool isPlaying = false;
  bool isMuted = false;
  AudioPlayer player = AudioPlayer();

  PlayerNotifier() {
    _initializePlayer();
  }

  void _initializePlayer() {
    // Listen to player completion to automatically play next song
    player.onPlayerComplete.listen((event) {
      if (_repeatMode == RepeatMode.one) {
        // Repeat current song
        _playCurrentSong();
      } else {
        // Move to next song
        onNext();
      }
    });
  }

  // Set a single song (creates a queue with one song)
  void setSong(String path) async {
    final isDifferent = path != _filePath && _filePath.isNotEmpty;

    if (isPlaying && isDifferent) {
      await player.stop();
      currentPosition = 0.0;
      _filePath = path;
      notifyListeners();

      await player.play(DeviceFileSource(_filePath));
      isPlaying = true;
      notifyListeners();
    } else {
      _filePath = path;
      notifyListeners();
    }
  }

  // Set queue and play specific song
  void setQueueAndPlay(List<AudioFile> songs, int startIndex) async {
    if (songs.isEmpty) return;

    _originalQueue = List.from(songs);
    _queue = List.from(songs);

    if (_shuffleMode == ShuffleMode.on) {
      _shuffleQueue(startIndex);
    } else {
      _currentIndex = startIndex.clamp(0, _queue.length - 1);
    }

    await _playCurrentSong();
  }

  // Add song to queue
  void addToQueue(AudioFile song) {
    _queue.add(song);
    _originalQueue.add(song);
    notifyListeners();
  }

  // Add multiple songs to queue
  void addMultipleToQueue(List<AudioFile> songs) {
    _queue.addAll(songs);
    _originalQueue.addAll(songs);
    notifyListeners();
  }

  // Remove song from queue
  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;

    final removedSong = _queue[index];
    _queue.removeAt(index);
    _originalQueue.remove(removedSong);

    // Adjust current index if necessary
    if (index < _currentIndex) {
      _currentIndex--;
    } else if (index == _currentIndex) {
      // If we're removing the current song, stop playing
      onStop();
      if (_queue.isNotEmpty) {
        _currentIndex = _currentIndex.clamp(0, _queue.length - 1);
      } else {
        _currentIndex = -1;
      }
    }

    notifyListeners();
  }

  // Clear queue
  void clearQueue() {
    onStop();
    _queue.clear();
    _originalQueue.clear();
    _currentIndex = -1;
    _filePath = '';
    notifyListeners();
  }

  // Play current song in queue
  Future<void> _playCurrentSong() async {
    if (_currentIndex < 0 || _currentIndex >= _queue.length) return;

    final currentSong = _queue[_currentIndex];
    _filePath = currentSong.path;

    await player.stop();
    currentPosition = 0.0;

    try {
      await player.play(DeviceFileSource(_filePath));
      isPlaying = true;
    } catch (e) {
      isPlaying = false;
      // Move to next song if current song fails to play
      onNext();
    }

    notifyListeners();
  }

  // Shuffle queue
  void _shuffleQueue(int currentSongIndex) {
    if (_queue.length <= 1) return;

    // Remove current song temporarily
    final currentSong = _queue[currentSongIndex];
    _queue.removeAt(currentSongIndex);

    // Shuffle remaining songs
    _queue.shuffle();

    // Put current song at the beginning
    _queue.insert(0, currentSong);
    _currentIndex = 0;
  }

  // Toggle shuffle
  void toggleShuffle() {
    if (_shuffleMode == ShuffleMode.off) {
      _shuffleMode = ShuffleMode.on;
      if (_queue.isNotEmpty && _currentIndex >= 0) {
        _shuffleQueue(_currentIndex);
      }
    } else {
      _shuffleMode = ShuffleMode.off;
      // Restore original order
      _queue = List.from(_originalQueue);
      // Find current song in original queue
      if (currentSong != null) {
        _currentIndex =
            _originalQueue.indexWhere((song) => song.path == currentSong!.path);
      }
    }
    notifyListeners();
  }

  // Toggle repeat mode
  void toggleRepeatMode() {
    switch (_repeatMode) {
      case RepeatMode.none:
        _repeatMode = RepeatMode.all;
        break;
      case RepeatMode.all:
        _repeatMode = RepeatMode.one;
        break;
      case RepeatMode.one:
        _repeatMode = RepeatMode.none;
        break;
    }
    notifyListeners();
  }

  void onPlay() async {
    if (_queue.isEmpty) return;

    if (isPlaying) {
      player.pause();
      isPlaying = false;
      notifyListeners();
      return;
    } else {
      if (_currentIndex < 0) {
        // Start playing from beginning of queue
        _currentIndex = 0;
        await _playCurrentSong();
      } else if (currentPosition == 0.0) {
        await _playCurrentSong();
      } else {
        await player.resume();
        isPlaying = true;
        notifyListeners();
      }
    }
  }

  void onStop() {
    player.stop();
    isPlaying = false;
    currentPosition = 0.0;
    notifyListeners();
  }

  void onProgress() {
    player.onDurationChanged.listen((event) {
      totalDuration = event.inMilliseconds.toDouble();
      notifyListeners();
    });
    player.onPositionChanged.listen((event) {
      if (totalDuration > 0) {
        currentPosition = event.inMilliseconds.toDouble() / totalDuration;
        notifyListeners();
      }
    });
  }

  void onSeekBarChange(double value) {
    currentPosition = value;
    notifyListeners();
    player.seek(Duration(milliseconds: (value * totalDuration).toInt()));
  }

  void onVolumeChange(double value) {
    player.setVolume(value);
    volumeValue = value;
    if (volumeValue == 0) {
      isMuted = true;
    } else {
      isMuted = false;
    }
    notifyListeners();
  }

  void onMuteChanged() {
    if (isMuted) {
      player.setVolume(volumeValue);
    } else {
      player.setVolume(0);
    }
    isMuted = !isMuted;
    notifyListeners();
  }

  void onPrevious() async {
    if (_queue.isEmpty) return;

    // If we're more than 3 seconds into the song, restart current song
    if (currentPosition > 0.05) {
      // 5% of song duration
      await player.seek(Duration.zero);
      currentPosition = 0.0;
      notifyListeners();
      return;
    }

    // Move to previous song
    if (_currentIndex > 0) {
      _currentIndex--;
      await _playCurrentSong();
    } else if (_repeatMode == RepeatMode.all) {
      // If repeat all is on, go to last song
      _currentIndex = _queue.length - 1;
      await _playCurrentSong();
    } else {
      // Restart current song
      await player.seek(Duration.zero);
      currentPosition = 0.0;
      notifyListeners();
    }
  }

  void onNext() async {
    if (_queue.isEmpty) return;

    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await _playCurrentSong();
    } else if (_repeatMode == RepeatMode.all) {
      // If repeat all is on, go to first song
      _currentIndex = 0;
      await _playCurrentSong();
    } else {
      // End of queue and no repeat
      onStop();
    }
  }

  // Jump to specific song in queue
  void jumpToSong(int index) async {
    if (index < 0 || index >= _queue.length) return;

    _currentIndex = index;
    await _playCurrentSong();
  }

  // Move song in queue
  void moveSongInQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= _queue.length ||
        newIndex < 0 ||
        newIndex >= _queue.length) return;

    final song = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, song);

    // Adjust current index
    if (oldIndex == _currentIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex++;
    }

    notifyListeners();
  }

  // Get queue info
  String getQueueInfo() {
    if (_queue.isEmpty) return "No songs in queue";
    return "${_currentIndex + 1} of ${_queue.length}";
  }

  // Check if there's a next song
  bool get hasNext =>
      _queue.isNotEmpty &&
      (_currentIndex < _queue.length - 1 || _repeatMode == RepeatMode.all);

  // Check if there's a previous song
  bool get hasPrevious =>
      _queue.isNotEmpty &&
      (_currentIndex > 0 ||
          _repeatMode == RepeatMode.all ||
          currentPosition > 0.05);

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }
}
