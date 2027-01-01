import 'package:flutter/material.dart';

import '../../../extensions/build_context_extension.dart';
import '../model/news_article.dart';
import 'widgets/quy_nhon_hero_header.dart';

/// Full reading view for a [NewsArticle], including related articles below.
class NewsDetailScreen extends StatelessWidget {
  const NewsDetailScreen({
    super.key,
    required this.article,
    this.allArticles = kQuyNhonNewsArticles,
  });

  final NewsArticle article;
  final List<NewsArticle> allArticles;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primaryText = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final bodyText = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B);
    final mutedText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final paragraphs = article.content
        .split('\n\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final relatedArticles =
        allArticles.where((item) => item.id != article.id).toList();

    return Scaffold(
      backgroundColor: CitizenPalette.canvas(context),
      appBar: AppBar(
        title: Text(
          'Chi tiết tin tức',
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: primaryText),
        foregroundColor: primaryText,
        backgroundColor: CitizenPalette.card(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: CitizenPalette.card(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: CitizenPalette.border(context)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.24 : 0.04),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: _ArticleImage(
                            imageAsset: article.imageAsset,
                            alignment: article.imageAlignment,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? CitizenPalette.primaryEmerald
                                      .withValues(alpha: 0.22)
                                  : CitizenPalette.resolvedBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              article.sourceLabel,
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF8EE5C5)
                                    : CitizenPalette.resolvedFg,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 14,
                                color: mutedText,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Ngày đăng: ${article.publishedDate}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: mutedText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        article.title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.32,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Divider(
                        height: 1,
                        color: CitizenPalette.border(context),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < paragraphs.length; i++) ...[
                        Text(
                          paragraphs[i],
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.65,
                            color: bodyText,
                          ),
                        ),
                        if (i < paragraphs.length - 1)
                          const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
                if (relatedArticles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Tin tức khác',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: CitizenPalette.card(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: CitizenPalette.border(context)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        children: [
                          for (var i = 0; i < relatedArticles.length; i++) ...[
                            _RelatedArticleTile(
                              article: relatedArticles[i],
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => NewsDetailScreen(
                                      article: relatedArticles[i],
                                      allArticles: allArticles,
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (i < relatedArticles.length - 1)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: CitizenPalette.border(context),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RelatedArticleTile extends StatelessWidget {
  const _RelatedArticleTile({
    required this.article,
    required this.onTap,
  });

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primaryText = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedText = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 68,
                child: _ArticleImage(
                  imageAsset: article.imageAsset,
                  alignment: article.imageAlignment,
                  iconSize: 24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.32,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: mutedText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        article.publishedDate,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleImage extends StatelessWidget {
  const _ArticleImage({
    required this.imageAsset,
    required this.alignment,
    this.iconSize = 42,
  });

  final String imageAsset;
  final Alignment alignment;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final isNetwork = imageAsset.startsWith('http://') ||
        imageAsset.startsWith('https://');
    if (isNetwork) {
      return Image.network(
        imageAsset,
        fit: BoxFit.cover,
        alignment: alignment,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return Image.asset(
      imageAsset,
      fit: BoxFit.cover,
      alignment: alignment,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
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
          color: Colors.white60,
          size: iconSize,
        ),
      ),
    );
  }
}
