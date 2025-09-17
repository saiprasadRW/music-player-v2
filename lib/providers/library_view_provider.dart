import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/library_view_type.dart';

final libraryViewProvider = StateProvider<LibraryViewType>((ref) {
  return LibraryViewType.songs;
});
