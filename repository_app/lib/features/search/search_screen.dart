import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/theme/app_theme.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  List<CategoryModel> _categories = [];
  List<RepositoryItemModel> _items = [];
  int? _selectedCategory;
  String _sort = 'newest';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final categories = await ref.read(apiServiceProvider).getCategories();
    setState(() => _categories = categories);
    await _search();
  }

  Future<void> _search() async {
    setState(() => _loading = true);
    try {
      final result = await ref.read(apiServiceProvider).getItems(
            search: _searchController.text,
            categoryId: _selectedCategory,
            sort: _sort,
          );
      setState(() => _items = result.data);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search title or abstract...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: () {
                  _searchController.clear();
                  _search();
                }),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedCategory == null,
                  onSelected: (_) {
                    setState(() => _selectedCategory = null);
                    _search();
                  },
                ),
                const SizedBox(width: 8),
                ..._categories.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(c.name),
                        selected: _selectedCategory == c.id,
                        onSelected: (_) {
                          setState(() => _selectedCategory = c.id);
                          _search();
                        },
                      ),
                    )),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text('Sort: ', style: TextStyle(color: AppColors.textSecondary)),
                DropdownButton<String>(
                  value: _sort,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Newest')),
                    DropdownMenuItem(value: 'downloads', child: Text('Downloads')),
                    DropdownMenuItem(value: 'views', child: Text('Views')),
                    DropdownMenuItem(value: 'title', child: Text('Title')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _sort = v);
                      _search();
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _items.isEmpty
                    ? const EmptyState(icon: Icons.search_off, title: 'No results found')
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        itemBuilder: (_, i) => ItemCard(
                          item: _items[i],
                          onTap: () => context.push('/items/${_items[i].id}'),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
