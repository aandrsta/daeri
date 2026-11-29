import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class AnimeScreen extends StatefulWidget {
  const AnimeScreen({super.key});

  @override
  State<AnimeScreen> createState() => _AnimeScreenState();
}

class _AnimeScreenState extends State<AnimeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Anime & Manga 🎌'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.roseDark,
          labelColor: AppColors.roseDark,
          unselectedLabelColor: AppColors.textHint,
          tabs: const [
            Tab(text: 'Anime'),
            Tab(text: 'Manga'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () {}, // TODO: add entry
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () {}, // TODO: search
          ),
        ],
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _MediaList(type: 'anime'),
          _MediaList(type: 'manga'),
        ],
      ),
    );
  }
}

class _MediaList extends StatelessWidget {
  const _MediaList({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    // TODO: load from db
    return DaeriEmptyState(
      emoji: type == 'anime' ? '🎌' : '📖',
      title: type == 'anime' ? 'No anime yet' : 'No manga yet',
      subtitle: type == 'anime'
          ? 'Add your first anime to track 🌸'
          : 'Start your manga reading list!',
      action: ElevatedButton(
        onPressed: () {},
        child: Text('Add ${type == "anime" ? "anime" : "manga"}'),
      ),
    );
  }
}
