import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../model/news_article.dart';
import '../news_detail_screen.dart';
import 'quy_nhon_hero_header.dart';

/// Rounded full-bleed news carousel card matching the iGiaLai / Quy Nhơn mockup.
///
/// Displays only the source label, publication date, hairline divider, title,
/// and `'Đọc thêm →'` action over a dark bottom gradient scrim. Full article
/// content is shown only on [NewsDetailScreen].
class NewsCarouselCard extends StatefulWidget {
  const NewsCarouselCard({
    super.key,
    this.articles = kQuyNhonNewsArticles,
    this.isWide = false,
    this.height,
  });

  final List<NewsArticle> articles;
  final bool isWide;
  final double? height;

  @override
  State<NewsCarouselCard> createState() => _NewsCarouselCardState();
}

class _NewsCarouselCardState extends State<NewsCarouselCard> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant NewsCarouselCard oldWidget) {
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

  void _goToPage(int index) {
    if (widget.articles.isEmpty) return;
    final wrapped =
        ((index % widget.articles.length) + widget.articles.length) %
            widget.articles.length;
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        wrapped,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
    setState(() => _currentIndex = wrapped);
  }

  void _openDetail(NewsArticle article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsDetailScreen(
          article: article,
          allArticles: widget.articles,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final articles = widget.articles;
    if (articles.isEmpty) {
      return const SizedBox.shrink();
    }

    final cardHeight = widget.height ?? (widget.isWide ? 330.0 : 250.0);
    final hasMultiple = articles.length > 1;
    final isDark = context.isDarkMode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: cardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: articles.length,
                  onPageChanged: (index) {
                    if (_currentIndex != index) {
                      setState(() => _currentIndex = index);
                    }
                  },
                  itemBuilder: (context, index) {
                    final article = articles[index];
                    return _NewsSlide(
                      article: article,
                      isWide: widget.isWide,
                      onTap: () => _openDetail(article),
                    );
                  },
                ),
                if (widget.isWide && hasMultiple) ...[
                  Positioned(
                    left: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        key: const Key('news_carousel_prev_button'),
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Tin trước',
                        onPressed: () => _goToPage(_currentIndex - 1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _CarouselArrowButton(
                        key: const Key('news_carousel_next_button'),
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Tin tiếp theo',
                        onPressed: () => _goToPage(_currentIndex + 1),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (hasMultiple) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(articles.length, (index) {
              final isActive = index == _currentIndex;
              return Semantics(
                button: true,
                selected: isActive,
                label: 'Chuyển tới tin ${index + 1}',
                child: GestureDetector(
                  key: Key('news_carousel_dot_$index'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _goToPage(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: isActive ? 24 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive
                            ? CitizenPalette.primaryEmerald
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.30)
                                : Colors.black.withValues(alpha: 0.22)),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _NewsSlide extends StatelessWidget {
  const _NewsSlide({
    required this.article,
    required this.isWide,
    required this.onTap,
  });

  final NewsArticle article;
  final bool isWide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paddingH = isWide ? 20.0 : 16.0;
    final paddingV = isWide ? 16.0 : 14.0;

    return Semantics(
      button: true,
      label: article.title,
      child: Material(
        color: const Color(0xFF0F2F2E),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              (article.imageAsset.startsWith('http://') ||
                      article.imageAsset.startsWith('https://'))
                  ? Image.network(
                      article.imageAsset,
                      fit: BoxFit.cover,
                      alignment: article.imageAlignment,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0F4C46),
                              Color(0xFF0E7C5B),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.article_outlined,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      ),
                    )
                  : Image.asset(
                      article.imageAsset,
                      fit: BoxFit.cover,
                      alignment: article.imageAlignment,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0F4C46),
                              Color(0xFF0E7C5B),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.article_outlined,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.44),
                        Colors.black.withValues(alpha: 0.56),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      paddingH,
                      isWide ? 42 : 34,
                      paddingH,
                      paddingV,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article.sourceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: isWide ? 13.5 : 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Ngày đăng: ',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: isWide ? 13 : 12,
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: Colors.white70,
                            ),
                            Text(
                              ' ${article.publishedDate}',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: isWide ? 13 : 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          article.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isWide ? 20 : 17,
                            fontWeight: FontWeight.w700,
                            height: 1.28,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Đọc thêm →',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.38),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
