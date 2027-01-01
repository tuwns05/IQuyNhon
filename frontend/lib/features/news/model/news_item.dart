import 'package:flutter/foundation.dart';

import '../../citizen/model/news_article.dart';

/// Represents a general public news item managed by dispatchers.
@immutable
class NewsItem {
  const NewsItem({
    required this.id,
    required this.title,
    required this.content,
    required this.imageUrl,
    this.authorId,
    this.authorName,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String content;
  final String imageUrl;
  final int? authorId;
  final String? authorName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get formattedDate {
    final dt = createdAt;
    if (dt == null) return '—';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  String get excerpt {
    final clean = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 140) return clean;
    return '${clean.substring(0, 140)}...';
  }

  /// Converts to [NewsArticle] so `NewsCarouselCard` and `NewsDetailScreen`
  /// can be reused directly without duplicating reading views.
  NewsArticle toNewsArticle() {
    return NewsArticle(
      id: 'news-$id',
      title: title,
      publishedDate: formattedDate,
      imageAsset: imageUrl,
      content: content,
      sourceLabel: authorName != null && authorName!.isNotEmpty
          ? authorName!
          : 'Tin tức Quy Nhơn',
    );
  }

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    return NewsItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      authorId: json['authorId'] is int
          ? json['authorId'] as int
          : int.tryParse(json['authorId']?.toString() ?? ''),
      authorName: json['authorName']?.toString(),
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)?.toLocal()
          : null,
      updatedAt: json['updatedAt'] is String
          ? DateTime.tryParse(json['updatedAt'] as String)?.toLocal()
          : null,
    );
  }
}
