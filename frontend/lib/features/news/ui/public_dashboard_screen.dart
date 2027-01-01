import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_theme.dart';
import '../../citizen/model/news_article.dart';
import '../../citizen/ui/news_detail_screen.dart';
import '../../common/ui/providers/app_theme_mode_provider.dart';
import '../../dispatcher/ui/widgets/dispatcher_theme.dart';
import '../provider/news_providers.dart';

/// Public dashboard redesigned to share the exact visual language, palette,
/// typography, and reusable components of the Dispatcher dashboard.
class PublicDashboardScreen extends ConsumerStatefulWidget {
  const PublicDashboardScreen({super.key});

  @override
  ConsumerState<PublicDashboardScreen> createState() =>
      _PublicDashboardScreenState();
}

class _PublicDashboardScreenState extends ConsumerState<PublicDashboardScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openArticle(NewsArticle article, List<NewsArticle> allArticles) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsDetailScreen(
          article: article,
          allArticles: allArticles,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final newsAsync = ref.watch(newsListProvider);
    final allArticles = ref.watch(displayNewsArticlesProvider);

    final q = _searchQuery.trim().toLowerCase();
    final filteredArticles = q.isEmpty
        ? allArticles
        : allArticles
            .where(
              (a) =>
                  a.title.toLowerCase().contains(q) ||
                  a.content.toLowerCase().contains(q) ||
                  a.sourceLabel.toLowerCase().contains(q),
            )
            .toList();

    final featuredArticles = allArticles.take(5).toList();
    final scopedTheme = DispatcherPalette.scopedTheme(context);

    return Theme(
      data: scopedTheme,
      child: Builder(
        builder: (themedCtx) {
          final width = MediaQuery.sizeOf(themedCtx).width;
          final isWide = width >= 840;
          final isCompact = width < 480;

          return Scaffold(
            backgroundColor: DispatcherPalette.canvas(themedCtx),
            body: Column(
              children: [
                // 1. Unified Header matching Dispatcher top bar (68px)
                _PublicTopHeader(
                  isWide: isWide,
                  isCompact: isCompact,
                  onToggleTheme: () {
                    final isDark =
                        Theme.of(themedCtx).brightness == Brightness.dark;
                    ref
                        .read(appThemeModeProvider.notifier)
                        .updateMode(isDark ? ThemeMode.light : ThemeMode.dark);
                  },
                  onRegister: () => themedCtx.go(Routes.register),
                  onSignIn: () => themedCtx.go(Routes.login),
                ),

                // Main Scrollable Body
                Expanded(
                  child: RefreshIndicator(
                    color: DispatcherPalette.primaryBlue,
                    onRefresh: () async {
                      ref.invalidate(newsListProvider);
                      await ref.read(newsListProvider.future);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 28 : 16,
                        vertical: isWide ? 24 : 16,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1320),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 2. Minimalist Welcome Banner
                              _PublicWelcomeBanner(
                                isWide: isWide,
                                searchController: _searchController,
                                onSearchChanged: (value) =>
                                    setState(() => _searchQuery = value),
                                onClearSearch: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                onSignIn: () => themedCtx.go(Routes.login),
                                totalNews: allArticles.length,
                              ),
                              const SizedBox(height: 28),

                              // 3. Section Header: Tin tức & Thông báo
                              _SectionHeaderRow(
                                title: 'Tin tức & Thông báo chung',
                                subtitle:
                                    'Thông tin chính thức từ Trung tâm Điều phối đô thị Quy Nhơn',
                                count: filteredArticles.length,
                                isLoading: newsAsync.isLoading,
                                onRefresh: () =>
                                    ref.invalidate(newsListProvider),
                              ),
                              const SizedBox(height: 14),

                              // Featured Carousel (hidden while searching)
                              if (q.isEmpty && featuredArticles.isNotEmpty) ...[
                                _PublicFeaturedCarousel(
                                  articles: featuredArticles,
                                  isWide: isWide,
                                  onOpenArticle: (article) =>
                                      _openArticle(article, allArticles),
                                ),
                                const SizedBox(height: 28),
                                Row(
                                  children: [
                                    Text(
                                      'Tất cả tin tức',
                                      style: AppTheme.title16.copyWith(
                                        color: DispatcherPalette.textPrimary(
                                            themedCtx),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    DispatcherStatusBadge(
                                      label: '${allArticles.length} bài viết',
                                      color: DispatcherPalette.primaryBlue,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                              ],

                              // 4. News Grid / Empty State
                              if (filteredArticles.isEmpty)
                                DispatcherCard(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 40),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          color: DispatcherPalette.blueTint(
                                              themedCtx),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.search_off_rounded,
                                          size: 28,
                                          color: DispatcherPalette.primaryBlue,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Không tìm thấy tin tức phù hợp',
                                        style: AppTheme.title16.copyWith(
                                          color: DispatcherPalette.textPrimary(
                                              themedCtx),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Thử từ khóa khác hoặc xóa bộ lọc tìm kiếm.',
                                        style: AppTheme.body14.copyWith(
                                          color:
                                              DispatcherPalette.textSecondary(
                                                  themedCtx),
                                        ),
                                      ),
                                      if (q.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                          icon: const Icon(
                                            Icons.clear_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Xóa tìm kiếm'),
                                        ),
                                      ],
                                    ],
                                  ),
                                )
                              else
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cols = constraints.maxWidth >= 1020
                                        ? 3
                                        : constraints.maxWidth >= 660
                                            ? 2
                                            : 1;
                                    return _NewsCardGrid(
                                      articles: filteredArticles,
                                      columns: cols,
                                      onOpenArticle: (article) =>
                                          _openArticle(article, allArticles),
                                    );
                                  },
                                ),
                              const SizedBox(height: 24),

                              // Subtle footer
                              Divider(
                                height: 1,
                                color: DispatcherPalette.border(themedCtx),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'iQuyNhon · Cổng thông tin & phản ánh đô thị khu vực Quy Nhơn',
                                textAlign: TextAlign.center,
                                style: AppTheme.body12.copyWith(
                                  color: DispatcherPalette.textSecondary(
                                      themedCtx),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PublicTopHeader extends StatelessWidget {
  const _PublicTopHeader({
    required this.isWide,
    required this.isCompact,
    required this.onToggleTheme,
    required this.onRegister,
    required this.onSignIn,
  });

  final bool isWide;
  final bool isCompact;
  final VoidCallback onToggleTheme;
  final VoidCallback onRegister;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final isDark = DispatcherPalette.isDark(context);

    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: isWide ? 28 : 16),
      decoration: BoxDecoration(
        color: DispatcherPalette.surface(context),
        border: Border(
          bottom: BorderSide(color: DispatcherPalette.border(context)),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Row(
            children: [
              // Brand Logo
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      DispatcherPalette.primaryBlue,
                      DispatcherPalette.skyBlue,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_city_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'iQuyNhon',
                      style: AppTheme.title16.copyWith(
                        color: DispatcherPalette.textPrimary(context),
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Cổng thông tin đô thị Quy Nhơn',
                      style: AppTheme.body12.copyWith(
                        color: DispatcherPalette.textSecondary(context),
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: AppStrings.toggleThemeTooltip,
                onPressed: onToggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: DispatcherPalette.textSecondary(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 6),
              if (!isCompact) ...[
                OutlinedButton(
                  onPressed: onRegister,
                  child: const Text(AppStrings.register),
                ),
                const SizedBox(width: 10),
              ],
              FilledButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.login_rounded, size: 17),
                label: const Text(AppStrings.signIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicWelcomeBanner extends StatelessWidget {
  const _PublicWelcomeBanner({
    required this.isWide,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSignIn,
    required this.totalNews,
  });

  final bool isWide;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onSignIn;
  final int totalNews;

  @override
  Widget build(BuildContext context) {
    final isDark = DispatcherPalette.isDark(context);

    return Container(
      padding: EdgeInsets.all(isWide ? 28 : 20),
      decoration: BoxDecoration(
        color: DispatcherPalette.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DispatcherPalette.border(context)),
        boxShadow: DispatcherPalette.cardShadow(context),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF111827), Color(0xFF172554)]
              : const [Color(0xFFFFFFFF), Color(0xFFEFF6FF)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const DispatcherStatusBadge(
                label: 'Kênh thông tin công khai',
                color: DispatcherPalette.primaryBlue,
                showDot: true,
              ),
              DispatcherStatusBadge(
                label: '$totalNews tin đang hiển thị',
                color: DispatcherPalette.skyBlue,
                icon: Icons.article_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Chào mừng đến với iQuyNhon',
            style: (isWide ? AppTheme.title24 : AppTheme.title20).copyWith(
              color: DispatcherPalette.textPrimary(context),
              fontSize: isWide ? 26 : 21,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Text(
              'Theo dõi tin tức và thông báo đô thị Quy Nhơn mới nhất. Đăng nhập để gửi phản ánh sự cố và theo dõi tiến độ xử lý trực tuyến.',
              style: AppTheme.body14.copyWith(
                color: DispatcherPalette.textSecondary(context),
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (isWide)
            Row(
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _buildSearchField(context),
                  ),
                ),
                const SizedBox(width: 14),
                FilledButton.icon(
                  onPressed: onSignIn,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text('Đăng nhập để phản ánh'),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSearchField(context),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onSignIn,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text('Đăng nhập để phản ánh'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      controller: searchController,
      onChanged: onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Tìm kiếm tin tức, thông báo...',
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 20,
          color: DispatcherPalette.textSecondary(context),
        ),
        suffixIcon: searchController.text.isNotEmpty
            ? IconButton(
                onPressed: onClearSearch,
                icon: const Icon(Icons.clear_rounded, size: 18),
              )
            : null,
        isDense: true,
      ),
    );
  }
}

class _SectionHeaderRow extends StatelessWidget {
  const _SectionHeaderRow({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.isLoading,
    required this.onRefresh,
  });

  final String title;
  final String subtitle;
  final int count;
  final bool isLoading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: AppTheme.title18.copyWith(
                        color: DispatcherPalette.textPrimary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DispatcherStatusBadge(
                    label: '$count',
                    color: DispatcherPalette.primaryBlue,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTheme.body12.copyWith(
                  color: DispatcherPalette.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (isLoading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: DispatcherPalette.primaryBlue,
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(AppStrings.refresh),
          ),
      ],
    );
  }
}

/// Clean Dispatcher-styled featured news carousel.
/// Uses a side-by-side split layout on desktop/tablet for crisp readability
/// and a stacked card layout on mobile.
class _PublicFeaturedCarousel extends StatefulWidget {
  const _PublicFeaturedCarousel({
    required this.articles,
    required this.isWide,
    required this.onOpenArticle,
  });

  final List<NewsArticle> articles;
  final bool isWide;
  final ValueChanged<NewsArticle> onOpenArticle;

  @override
  State<_PublicFeaturedCarousel> createState() =>
      _PublicFeaturedCarouselState();
}

class _PublicFeaturedCarouselState extends State<_PublicFeaturedCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant _PublicFeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.articles.isNotEmpty && _currentIndex >= widget.articles.length) {
      _currentIndex = widget.articles.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (widget.articles.isEmpty) return;
    final count = widget.articles.length;
    final target = ((index % count) + count) % count;
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    setState(() => _currentIndex = target);
  }

  @override
  Widget build(BuildContext context) {
    final articles = widget.articles;
    final hasMultiple = articles.length > 1;
    final carouselHeight = widget.isWide ? 310.0 : 340.0;

    return Column(
      children: [
        DispatcherCard(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          child: SizedBox(
            height: carouselHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: PageView.builder(
                controller: _pageController,
                itemCount: articles.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final article = articles[index];
                  return _FeaturedSlide(
                    article: article,
                    isWide: widget.isWide,
                    onTap: () => widget.onOpenArticle(article),
                  );
                },
              ),
            ),
          ),
        ),
        if (hasMultiple) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              // Pill indicators
              Row(
                children: List.generate(articles.length, (index) {
                  final active = index == _currentIndex;
                  return GestureDetector(
                    onTap: () => _goTo(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 6),
                      width: active ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active
                            ? DispatcherPalette.primaryBlue
                            : DispatcherPalette.border(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }),
              ),
              const Spacer(),
              Text(
                '${_currentIndex + 1} / ${articles.length}',
                style: AppTheme.body12.copyWith(
                  color: DispatcherPalette.textSecondary(context),
                ),
              ),
              const SizedBox(width: 10),
              _CarouselNavButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Tin trước',
                onTap: () => _goTo(_currentIndex - 1),
              ),
              const SizedBox(width: 6),
              _CarouselNavButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Tin tiếp theo',
                onTap: () => _goTo(_currentIndex + 1),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FeaturedSlide extends StatelessWidget {
  const _FeaturedSlide({
    required this.article,
    required this.isWide,
    required this.onTap,
  });

  final NewsArticle article;
  final bool isWide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final excerpt = article.content.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (isWide) {
      return InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: _PublicNewsImage(
                urlOrAsset: article.imageAsset,
                alignment: article.imageAlignment,
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const DispatcherStatusBadge(
                          label: 'Nổi bật',
                          color: DispatcherPalette.primaryBlue,
                          filled: true,
                        ),
                        DispatcherStatusBadge(
                          label: article.sourceLabel,
                          color: DispatcherPalette.skyBlue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      article.title,
                      style: AppTheme.title20.copyWith(
                        color: DispatcherPalette.textPrimary(context),
                        height: 1.3,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      excerpt,
                      style: AppTheme.body14.copyWith(
                        color: DispatcherPalette.textSecondary(context),
                        height: 1.45,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: DispatcherPalette.textSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          article.publishedDate,
                          style: AppTheme.body12.copyWith(
                            color: DispatcherPalette.textSecondary(context),
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'Đọc thêm →',
                          style: TextStyle(
                            color: DispatcherPalette.primaryBlue,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 175,
            child: _PublicNewsImage(
              urlOrAsset: article.imageAsset,
              alignment: article.imageAlignment,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const DispatcherStatusBadge(
                        label: 'Nổi bật',
                        color: DispatcherPalette.primaryBlue,
                        filled: true,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          article.publishedDate,
                          style: AppTheme.body12.copyWith(
                            color: DispatcherPalette.textSecondary(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.title,
                    style: AppTheme.title16.copyWith(
                      color: DispatcherPalette.textPrimary(context),
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  const Text(
                    'Đọc thêm →',
                    style: TextStyle(
                      color: DispatcherPalette.primaryBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarouselNavButton extends StatelessWidget {
  const _CarouselNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: DispatcherPalette.surface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: DispatcherPalette.border(context)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 20,
              color: DispatcherPalette.textPrimary(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _NewsCardGrid extends StatelessWidget {
  const _NewsCardGrid({
    required this.articles,
    required this.columns,
    required this.onOpenArticle,
  });

  final List<NewsArticle> articles;
  final int columns;
  final ValueChanged<NewsArticle> onOpenArticle;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < articles.length; i += columns) {
      final rowItems = articles.skip(i).take(columns).toList();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var col = 0; col < columns; col++) ...[
                if (col > 0) const SizedBox(width: 16),
                Expanded(
                  child: col < rowItems.length
                      ? _PublicNewsCard(
                          article: rowItems[col],
                          onTap: () => onOpenArticle(rowItems[col]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _PublicNewsCard extends StatelessWidget {
  const _PublicNewsCard({
    required this.article,
    required this.onTap,
  });

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = article.content.replaceAll(RegExp(r'\s+'), ' ').trim();

    return DispatcherCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: _PublicNewsImage(
                urlOrAsset: article.imageAsset,
                alignment: article.imageAlignment,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: DispatcherStatusBadge(
                        label: article.sourceLabel,
                        color: DispatcherPalette.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      article.publishedDate,
                      style: AppTheme.body12.copyWith(
                        color: DispatcherPalette.textSecondary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  article.title,
                  style: AppTheme.title16.copyWith(
                    color: DispatcherPalette.textPrimary(context),
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  preview,
                  style: AppTheme.body14.copyWith(
                    color: DispatcherPalette.textSecondary(context),
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: DispatcherPalette.border(context)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      'Đọc chi tiết',
                      style: AppTheme.title12.copyWith(
                        color: DispatcherPalette.primaryBlue,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: DispatcherPalette.primaryBlue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicNewsImage extends StatelessWidget {
  const _PublicNewsImage({
    required this.urlOrAsset,
    required this.alignment,
  });

  final String urlOrAsset;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final isNetwork = urlOrAsset.startsWith('http://') ||
        urlOrAsset.startsWith('https://');
    if (isNetwork) {
      return Image.network(
        urlOrAsset,
        fit: BoxFit.cover,
        alignment: alignment,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return Image.asset(
      urlOrAsset,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [DispatcherPalette.primaryBlue, DispatcherPalette.skyBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.article_outlined,
        color: Colors.white60,
        size: 40,
      ),
    );
  }
}
