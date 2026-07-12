import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<RepositoryItemModel> _myItems = [];
  List<RepositoryItemModel> _favorites = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(apiServiceProvider);
      final results = await Future.wait([
        api.getMyItems(),
        api.getFavorites(),
      ]);
      setState(() {
        _myItems = (results[0] as PaginatedResponse<RepositoryItemModel>).data;
        _favorites = (results[1] as PaginatedResponse<RepositoryItemModel>).data;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Library'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'My Uploads'),
            Tab(text: 'Favorites'),
          ],
        ),
      ),
      body: _loading
          ? const LoadingView()
          : RefreshIndicator(
              onRefresh: _load,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _list(_myItems, 'No uploads yet', Icons.cloud_upload_outlined),
                  _list(_favorites, 'No favorites yet', Icons.favorite_border),
                ],
              ),
            ),
    );
  }

  Widget _list(List<RepositoryItemModel> items, String empty, IconData icon) {
    if (items.isEmpty) {
      return ListView(children: [SizedBox(height: MediaQuery.of(context).size.height * 0.3, child: EmptyState(icon: icon, title: empty))]);
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (_, i) => ItemCard(
        item: items[i],
        onTap: () => context.push('/items/${items[i].id}'),
      ),
    );
  }
}
