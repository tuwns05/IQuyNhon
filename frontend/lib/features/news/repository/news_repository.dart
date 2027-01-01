import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../common/remote/api_client.dart';
import '../../common/remote/auth_interceptor.dart';
import '../model/news_item.dart';

final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  return NewsRepository(apiClient: ref.watch(apiClientProvider));
});

class NewsRepository {
  NewsRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// Public endpoint: fetch general news visible both before and after login.
  Future<List<NewsItem>> fetchNews() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/news',
      options: Options(extra: const {AuthInterceptor.skipAuthKey: true}),
    );
    final data = response['data'];
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(NewsItem.fromJson)
          .toList();
    }
    return const [];
  }

  /// Upload a cover photo using the existing `/media/upload` endpoint (MinIO).
  Future<String> uploadImage(XFile file) async {
    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: file.name.isNotEmpty ? file.name : 'news-cover.jpg',
      ),
    });
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/media/upload',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final root = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final url = root['url']?.toString() ?? '';
    if (url.isEmpty) {
      throw Exception('Không nhận được đường dẫn ảnh sau khi tải lên.');
    }
    return url;
  }

  Future<NewsItem> createNews({
    required String title,
    required String content,
    required String imageUrl,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/news',
      data: {
        'title': title.trim(),
        'content': content.trim(),
        'imageUrl': imageUrl.trim(),
      },
    );
    return NewsItem.fromJson(_unwrapMap(response));
  }

  Future<NewsItem> updateNews({
    required int id,
    String? title,
    String? content,
    String? imageUrl,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/news/$id',
      data: {
        if (title != null) 'title': title.trim(),
        if (content != null) 'content': content.trim(),
        if (imageUrl != null) 'imageUrl': imageUrl.trim(),
      },
    );
    return NewsItem.fromJson(_unwrapMap(response));
  }

  Future<void> deleteNews(int id) async {
    await _apiClient.delete<dynamic>('/news/$id');
  }

  Map<String, dynamic> _unwrapMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }
}
