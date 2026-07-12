import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/services/api_service.dart';
import 'package:repository_app/core/theme/app_theme.dart';
import 'package:repository_app/shared/widgets/common_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<CategoryModel> _categories = [];
  List<RepositoryItemModel> _recent = [];
  List<RepositoryItemModel> _featured = [];
  Map<String, dynamic>? _stats;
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
      final api = ref.read(apiServiceProvider);
      final results = await Future.wait([
        api.getCategories(),
        api.getItems(sort: 'newest'),
        api.getItems(sort: 'downloads'),
      ]);
      
      _categories = results[0] as List<CategoryModel>;
      _recent = (results[1] as PaginatedResponse<RepositoryItemModel>).data;
      _featured = (results[2] as PaginatedResponse<RepositoryItemModel>).data;

      try {
        _stats = await api.getDashboardStats();
      } catch (e) {
        // Silently catch stats load error if user is not fully authenticated yet or offline
        _stats = null;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: const Text(
                  'Repository',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 56),
                      child: Text(
                        'Discover academic resources',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_loading)
              SliverFillRemaining(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildShimmerStats(),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(child: ErrorView(message: _error!, onRetry: _load))
            else ...[
              // Analytics Dashboard Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Overview & Analytics',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Real-time academic activity and trends',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      _buildStatsGrid(),
                      const SizedBox(height: 16),
                      _buildChartsSection(),
                    ],
                  ),
                ),
              ),

              // Categories Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Text(
                    'Categories',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final cat = _categories[i];
                      return HoverScale(
                        scale: 1.06,
                        showShadow: false,
                        child: ActionChip(
                          avatar: Icon(_iconFor(cat.icon), size: 18),
                          label: Text(cat.name),
                          onPressed: () => context.go('/search?category=${cat.id}'),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Feeds Section
              _section('Recently Added', _recent),
              _section('Most Downloaded', _featured),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    if (_stats == null) return const SizedBox.shrink();

    final totalItems = _stats!['total_items'] as int? ?? 0;
    final totalDownloads = _stats!['total_downloads'] as int? ?? 0;
    final myItems = _stats!['my_items'] as int? ?? 0;

    return Row(
      children: [
        Expanded(
          child: _statCounterCard(
            'Total Resources',
            totalItems,
            Icons.library_books,
            const Color(0xFF1E3A5F),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCounterCard(
            'Downloads',
            totalDownloads,
            Icons.cloud_download,
            const Color(0xFF00B894),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCounterCard(
            'My Uploads',
            myItems,
            Icons.cloud_upload,
            const Color(0xFFF39C12),
          ),
        ),
      ],
    );
  }

  Widget _statCounterCard(String label, int value, IconData icon, Color color) {
    return HoverScale(
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedCounter(
                      value: value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartsSection() {
    if (_stats == null) return const SizedBox.shrink();

    final monthlyUploads = _stats!['monthly_uploads'] as List<dynamic>? ?? [];
    final categoryBreakdown = _stats!['categories'] as List<dynamic>? ?? [];
    final totalItems = _stats!['total_items'] as int? ?? 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        
        final uploadsTrendCard = Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.trending_up, color: Color(0xFF00B894), size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Upload Trends (Past 6 Months)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 120,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: AnimatedLineChart(data: monthlyUploads),
                  ),
                ),
              ],
            ),
          ),
        );

        final categoryShareCard = Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pie_chart, color: AppColors.primaryLight, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Resource Share',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...categoryBreakdown.map((cat) {
                  final name = cat['name'] as String? ?? '';
                  final count = cat['count'] as int? ?? 0;
                  
                  final icon = switch (name.toLowerCase()) {
                    'thesis' => Icons.school,
                    'project report' => Icons.article,
                    'folder' => Icons.folder,
                    'presentation' => Icons.slideshow,
                    _ => Icons.category,
                  };

                  return AnimatedCategoryProgress(
                    categoryName: name,
                    count: count,
                    totalCount: totalItems,
                    icon: icon,
                  );
                }),
              ],
            ),
          ),
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: uploadsTrendCard),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: categoryShareCard),
            ],
          );
        } else {
          return Column(
            children: [
              uploadsTrendCard,
              const SizedBox(height: 16),
              categoryShareCard,
            ],
          );
        }
      },
    );
  }

  Widget _buildShimmerStats() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 24,
            width: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 16,
            width: 250,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: List.generate(3, (index) => Expanded(
              child: Container(
                height: 90,
                margin: EdgeInsets.only(right: index == 2 ? 0 : 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            )),
          ),
          const SizedBox(height: 16),
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<RepositoryItemModel> items) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No items yet', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ...items.take(5).map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: HoverScale(
                      borderRadius: BorderRadius.circular(16),
                      child: ItemCard(
                        item: item,
                        onTap: () => context.push('/items/${item.id}'),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  IconData _iconFor(String? icon) {
    return switch (icon) {
      'school' => Icons.school,
      'article' => Icons.article,
      'folder' => Icons.folder,
      'slideshow' => Icons.slideshow,
      _ => Icons.category,
    };
  }
}

// ----------------------------------------------------
// UI ENHANCEMENT WIDGETS
// ----------------------------------------------------

class HoverScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final bool showShadow;
  final double elevation;
  final BorderRadius? borderRadius;
  final Duration duration;

  const HoverScale({
    super.key,
    required this.child,
    this.scale = 1.025,
    this.showShadow = true,
    this.elevation = 4.0,
    this.borderRadius,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  State<HoverScale> createState() => _HoverScaleState();
}

class _HoverScaleState extends State<HoverScale> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? widget.scale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.showShadow
            ? AnimatedPhysicalModel(
                duration: widget.duration,
                curve: Curves.easeOutCubic,
                shape: BoxShape.rectangle,
                borderRadius: widget.borderRadius ?? BorderRadius.circular(16),
                color: Colors.transparent,
                shadowColor: Colors.black.withOpacity(0.08),
                elevation: _isHovered ? widget.elevation : 0.0,
                child: widget.child,
              )
            : widget.child,
      ),
    );
  }
}

class AnimatedCounter extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final String suffix;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutExpo,
      builder: (context, val, child) {
        return Text(
          '${val.toInt()}$suffix',
          style: style,
        );
      },
    );
  }
}

class AnimatedLineChart extends StatefulWidget {
  final List<dynamic> data;

  const AnimatedLineChart({super.key, required this.data});

  @override
  State<AnimatedLineChart> createState() => _AnimatedLineChartState();
}

class _AnimatedLineChartState extends State<AnimatedLineChart> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(double.infinity, 120),
          painter: ChartPainter(
            widget.data.map((e) => (e['count'] as num).toDouble()).toList(),
            widget.data.map((e) => e['month'].toString()).toList(),
            _animation.value,
          ),
        );
      },
    );
  }
}

class ChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final double animationProgress;

  ChartPainter(this.values, this.labels, this.animationProgress);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final paintLine = Paint()
      ..color = const Color(0xFF00B894)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final paintFill = Paint()..style = PaintingStyle.fill;

    final double maxVal = values.reduce((curr, next) => curr > next ? curr : next);
    final double divisor = maxVal == 0 ? 1 : maxVal;

    final double widthBetween = size.width / (values.length - 1);
    final Path path = Path();
    final Path fillPath = Path();

    for (int i = 0; i < values.length; i++) {
      final double x = i * widthBetween;
      final double progressValue = values[i] * animationProgress;
      final double y = size.height - (progressValue / divisor * (size.height - 20)) - 10;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }

      if (i == values.length - 1) {
        fillPath.lineTo(x, size.height);
        fillPath.close();
      }
    }

    final rect = Offset.zero & size;
    paintFill.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF00B894).withOpacity(0.25),
        const Color(0xFF00B894).withOpacity(0.0),
      ],
    ).createShader(rect);

    canvas.drawPath(fillPath, paintFill);
    canvas.drawPath(path, paintLine);

    final pointPaint = Paint()
      ..color = const Color(0xFF1E3A5F)
      ..style = PaintingStyle.fill;
    final pointBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (int i = 0; i < values.length; i++) {
      final double x = i * widthBetween;
      final double progressValue = values[i] * animationProgress;
      final double y = size.height - (progressValue / divisor * (size.height - 20)) - 10;

      canvas.drawCircle(Offset(x, y), 5.0, pointPaint);
      canvas.drawCircle(Offset(x, y), 5.0, pointBorderPaint);

      final TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: Color(0xFF6B7280), fontSize: 9, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, size.height + 4));
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) {
    return oldDelegate.animationProgress != animationProgress || oldDelegate.values != values;
  }
}

class AnimatedCategoryProgress extends StatelessWidget {
  final String categoryName;
  final int count;
  final int totalCount;
  final IconData icon;

  const AnimatedCategoryProgress({
    super.key,
    required this.categoryName,
    required this.count,
    required this.totalCount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final double percentage = totalCount == 0 ? 0.0 : count / totalCount;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: AppColors.primaryLight),
                  const SizedBox(width: 8),
                  Text(
                    categoryName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Text(
                '$count (${(percentage * 100).toStringAsFixed(0)}%)',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: percentage),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, val, child) {
              return Stack(
                children: [
                  Container(
                    height: 8,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: val > 0 ? val : 0.001,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryLight, AppColors.accent],
                        ),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
