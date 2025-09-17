import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/library_view_type.dart';
import 'package:music_player/widgets/album_list_widget.dart';
import 'package:music_player/widgets/artist_list_widget.dart';
import 'package:music_player/widgets/folder_list_widget.dart';
import 'package:music_player/widgets/genre_list_widget.dart';
import 'package:music_player/widgets/playlist_list_widget.dart';
import 'package:music_player/widgets/song_list_widget.dart';

class LibraryView extends ConsumerWidget {
  final LibraryViewType viewType;
  const LibraryView(this.viewType, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (viewType) {
      case LibraryViewType.songs:
        return const SongListWidget();
      case LibraryViewType.albums:
        return const AlbumListWidget();
      case LibraryViewType.artists:
        return const ArtistListWidget();
      case LibraryViewType.playlists:
        return const PlaylistListWidget();
      case LibraryViewType.genres:
        return const GenreListWidget();
      case LibraryViewType.folders:
        return const FolderListWidget();
    }
  }
}
