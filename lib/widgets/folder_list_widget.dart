import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/screens/folder_detail_screen.dart';
import 'package:path/path.dart' as path;

// Provider for folder search query
final folderSearchQueryProvider = StateProvider<String>((ref) => '');

class FolderListWidget extends ConsumerStatefulWidget {
  const FolderListWidget({super.key});

  @override
  ConsumerState<FolderListWidget> createState() => _FolderListWidgetState();
}

class _FolderListWidgetState extends ConsumerState<FolderListWidget> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  List<String> _filterFolders(List<String> folders, String query) {
    if (query.isEmpty) return folders;

    final lowercaseQuery = query.toLowerCase();
    return folders.where((folder) {
      // Search by folder name (basename) and full path
      final folderName = path.basename(folder).toLowerCase();
      final fullPath = folder.toLowerCase();
      return folderName.contains(lowercaseQuery) ||
          fullPath.contains(lowercaseQuery);
    }).toList();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(folderSearchQueryProvider.notifier).state = '';
    _focusNode.unfocus();
  }

  String _getFolderDisplayName(String folderPath) {
    // Extract the folder name from the full path for better display
    return path.basename(folderPath);
  }

  String _getParentPath(String folderPath) {
    // Get parent directory for subtitle
    return path.dirname(folderPath);
  }

  @override
  Widget build(BuildContext context) {
    final audioWatcher = ref.watch(audioProvider);
    final searchQuery = ref.watch(folderSearchQueryProvider);

    if (audioWatcher.songs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter folders based on search query
    final filteredFolders = _filterFolders(audioWatcher.folders, searchQuery);

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  onChanged: (value) {
                    ref.read(folderSearchQueryProvider.notifier).state = value;
                  },
                  decoration: InputDecoration(
                    hintText: 'Search folders',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _hasFocus
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: _clearSearch,
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Results count (when searching)
        if (searchQuery.isNotEmpty)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            alignment: Alignment.centerLeft,
            child: Text(
              '${filteredFolders.length} folder${filteredFolders.length != 1 ? 's' : ''} found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Folder list
        Expanded(
          child: filteredFolders.isEmpty && searchQuery.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.folder,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No folders found',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Try searching with different keywords',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: filteredFolders.length,
                  itemBuilder: (context, index) {
                    final folder = filteredFolders[index];
                    final folderName = _getFolderDisplayName(folder);
                    final parentPath = _getParentPath(folder);

                    return ListTile(
                      tileColor: Colors.green[200],
                      leading: const Icon(
                        Icons.folder,
                        color: Colors.green,
                        size: 28,
                      ),
                      title: Text(
                        folderName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        parentPath,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                FolderDetailScreen(folderPath: folder),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
