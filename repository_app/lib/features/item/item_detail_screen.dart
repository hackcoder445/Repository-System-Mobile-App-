import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/theme/app_theme.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  RepositoryItemModel? _item;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await ref.read(apiServiceProvider).getItem(widget.id);
      setState(() => _item = item);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFavorite() async {
    if (_item == null) return;
    await ref.read(apiServiceProvider).toggleFavorite(_item!.id, _item!.isFavorited);
    setState(() => _item = RepositoryItemModel(
          id: _item!.id,
          title: _item!.title,
          slug: _item!.slug,
          abstract: _item!.abstract,
          fileName: _item!.fileName,
          fileSize: _item!.fileSize,
          fileUrl: _item!.fileUrl,
          year: _item!.year,
          visibility: _item!.visibility,
          status: _item!.status,
          statusLabel: _item!.statusLabel,
          viewCount: _item!.viewCount,
          downloadCount: _item!.downloadCount,
          publishedAt: _item!.publishedAt,
          user: _item!.user,
          category: _item!.category,
          tags: _item!.tags,
          isFavorited: !_item!.isFavorited,
        ));
  }

  Future<void> _openFile() async {
    if (_item?.fileUrl == null) return;
    final uri = Uri.parse(_item!.fileUrl!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item Details'),
        actions: [
          if (_item != null)
            IconButton(
              icon: Icon(_item!.isFavorited ? Icons.favorite : Icons.favorite_border),
              onPressed: _toggleFavorite,
            ),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _buildContent(),
      floatingActionButton: _item?.fileUrl != null
          ? FloatingActionButton.extended(
              onPressed: _openFile,
              icon: const Icon(Icons.download),
              label: const Text('Download'),
            )
          : null,
    );
  }

  Widget _buildContent() {
    final item = _item!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (item.category != null) _chip(item.category!.name, AppColors.primary),
              if (item.statusLabel != null) _chip(item.statusLabel!, AppColors.warning),
              if (item.year != null) _chip('${item.year}', AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 16),
          if (item.abstract != null) ...[
            const Text('Abstract', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(item.abstract!, style: const TextStyle(height: 1.5, color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _meta(Icons.visibility, '${item.viewCount} views'),
              const SizedBox(width: 16),
              _meta(Icons.download, '${item.downloadCount} downloads'),
            ],
          ),
          if (item.user != null) ...[
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(item.user!.name[0])),
              title: Text(item.user!.name),
              subtitle: Text(item.user!.email),
            ),
          ],
          if (item.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: item.tags.map((t) => Chip(label: Text(t.name), visualDensity: VisualDensity.compact)).toList(),
            ),
          ],
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w500)),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}
