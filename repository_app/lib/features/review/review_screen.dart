import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/theme/app_theme.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  List<RepositoryItemModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await ref.read(apiServiceProvider).getPendingReviews();
      setState(() => _items = result.data);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _review(RepositoryItemModel item, String status) async {
    final commentController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${status == 'approved' ? 'Approve' : status == 'rejected' ? 'Reject' : 'Request Revision'}'),
        content: TextField(
          controller: commentController,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Comment (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(apiServiceProvider).submitReview(item.id, status, commentController.text.isEmpty ? null : commentController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review submitted')));
        _load();
      }
    }
    commentController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review Queue')),
      body: _loading
          ? const LoadingView()
          : _items.isEmpty
              ? const EmptyState(icon: Icons.check_circle_outline, title: 'No pending reviews')
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final item = _items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              if (item.abstract != null) ...[
                                const SizedBox(height: 8),
                                Text(item.abstract!, maxLines: 2, overflow: TextOverflow.ellipsis),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => context.push('/items/${item.id}'),
                                    icon: const Icon(Icons.visibility, size: 18),
                                    label: const Text('View'),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.close, color: AppColors.error),
                                    onPressed: () => _review(item, 'rejected'),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.refresh, color: AppColors.warning),
                                    onPressed: () => _review(item, 'revision'),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.check_circle, color: AppColors.success),
                                    onPressed: () => _review(item, 'approved'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
