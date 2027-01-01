import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../citizen/model/news_article.dart';
import '../model/news_item.dart';
import '../repository/news_repository.dart';

/// Real public news fetched from `GET /news`.
final newsListProvider = FutureProvider.autoDispose<List<NewsItem>>((ref) {
  return ref.watch(newsRepositoryProvider).fetchNews();
});

/// Converted articles for `NewsCarouselCard` & `NewsDetailScreen`.
/// Falls back to bundled sample articles only when loading or empty/offline.
final displayNewsArticlesProvider = Provider.autoDispose<List<NewsArticle>>(
  (ref) {
    final items = ref.watch(newsListProvider).asData?.value;
    if (items != null && items.isNotEmpty) {
      return items.map((item) => item.toNewsArticle()).toList();
    }
    return kQuyNhonNewsArticles;
  },
);
