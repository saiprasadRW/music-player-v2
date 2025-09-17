import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/library_view_type.dart';
import 'package:music_player/providers/library_view_provider.dart';
import 'package:music_player/screens/about_screen.dart';
import 'package:music_player/widgets/album_list_widget.dart';
import 'package:music_player/widgets/artist_list_widget.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/folder_list_widget.dart';
import 'package:music_player/widgets/genre_list_widget.dart';
import 'package:music_player/widgets/library_selector.dart';
import 'package:music_player/widgets/library_view.dart';
import 'package:music_player/widgets/song_list_widget.dart';

// Provider to notify search widgets when page changes
final pageChangeNotifierProvider = StateProvider<int>((ref) => 0);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    // Initialize with current view index
    final currentView = ref.read(libraryViewProvider);
    final initialIndex = LibraryViewType.values.indexOf(currentView);
    _pageController = PageController(initialPage: initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void resetFields() {
    // Unfocus any active text fields when page changes
    FocusScope.of(context).unfocus();

    // Clear all search queries when page changes
    ref.read(songSearchQueryProvider.notifier).state = '';
    ref.read(albumSearchQueryProvider.notifier).state = '';
    ref.read(artistSearchQueryProvider.notifier).state = '';
    ref.read(genreSearchQueryProvider.notifier).state = '';
    ref.read(folderSearchQueryProvider.notifier).state = '';

    // Add more search providers here if you have them for other tabs
  }

  void _onPageChanged(int index) {
    resetFields();
    // Update the provider when page changes
    ref.read(libraryViewProvider.notifier).state =
        LibraryViewType.values[index];

    // Notify search widgets about page change
    ref.read(pageChangeNotifierProvider.notifier).state = index;
  }

  void _onTabTapped(LibraryViewType type) {
    resetFields();
    // Handle tab selection - animate to corresponding page
    final index = LibraryViewType.values.indexOf(type);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentView = ref.watch(libraryViewProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.yellow[200],
        title: const Text('Music Player'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              resetFields();
              Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) {
                return const AboutScreen();
              }));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Pass onTabTapped callback to LibrarySelector
          LibrarySelector(currentView, _onTabTapped),
          const Divider(),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              itemCount: LibraryViewType.values.length,
              itemBuilder: (context, index) {
                return LibraryView(LibraryViewType.values[index]);
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          const MusicPlayer(),
    );
  }
}
