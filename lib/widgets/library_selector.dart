import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/library_view_type.dart';

class LibrarySelector extends ConsumerStatefulWidget {
  final LibraryViewType selected;
  final Function(LibraryViewType) onTabTapped;

  const LibrarySelector(this.selected, this.onTabTapped, {super.key});

  @override
  ConsumerState<LibrarySelector> createState() => _LibrarySelectorState();
}

class _LibrarySelectorState extends ConsumerState<LibrarySelector> {
  late ScrollController _scrollController;
  final Map<LibraryViewType, GlobalKey> _tabKeys = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    // Create keys for each tab
    for (var type in LibraryViewType.values) {
      _tabKeys[type] = GlobalKey();
    }

    // Auto-scroll to selected item after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(LibrarySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Auto-scroll when selection changes
    if (widget.selected != oldWidget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
      });
    }
  }

  void _scrollToSelected() {
    final selectedKey = _tabKeys[widget.selected];
    if (selectedKey?.currentContext != null) {
      Scrollable.ensureVisible(
        selectedKey!.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.5, // Center the selected tab
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4),
      child: Row(
        children: LibraryViewType.values.map((type) {
          final isSelected = widget.selected == type;
          return GestureDetector(
            key: _tabKeys[type],
            onTap: () {
              widget.onTabTapped(type);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                border: Border(
                  bottom: isSelected
                      ? const BorderSide(color: Colors.blue, width: 2)
                      : BorderSide.none,
                ),
              ),
              child: Text(
                type.name.toUpperCase(),
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.blue : Colors.black87,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
