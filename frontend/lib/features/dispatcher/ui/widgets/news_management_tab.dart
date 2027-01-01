import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../constants/app_strings.dart';
import '../../../../theme/app_theme.dart';
import '../../../citizen/ui/news_detail_screen.dart';
import '../../../news/model/news_item.dart';
import '../../../news/provider/news_providers.dart';
import '../../../news/repository/news_repository.dart';
import 'dispatcher_theme.dart';

class DispatcherNewsManagementTab extends ConsumerWidget {
  const DispatcherNewsManagementTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newsAsync = ref.watch(newsListProvider);

    return RefreshIndicator(
      color: DispatcherPalette.primaryBlue,
      onRefresh: () async {
        ref.invalidate(newsListProvider);
        await ref.read(newsListProvider.future);
      },
      child: newsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: DispatcherPalette.primaryBlue,
          ),
        ),
        error: (err, _) => DispatcherErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(newsListProvider),
          retryLabel: AppStrings.retry,
        ),
        data: (items) {
          if (items.isEmpty) {
            return const DispatcherEmptyView(
              icon: Icons.article_outlined,
              title: 'Chưa có bài tin tức nào',
              subtitle:
                  'Bấm "Đăng tin tức" để tạo tin mới hiển thị trên trang chủ và dashboard công khai.',
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final useTable = constraints.maxWidth >= 860;
              if (useTable) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                  children: [
                    DispatcherCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: constraints.maxWidth - 48,
                            ),
                            child: DataTable(
                              dataRowMinHeight: 72,
                              dataRowMaxHeight: 84,
                              headingRowHeight: 46,
                              columns: const [
                                DataColumn(label: Text('ẢNH BÌA')),
                                DataColumn(label: Text('TIÊU ĐỀ & NỘI DUNG')),
                                DataColumn(label: Text('NGƯỜI ĐĂNG')),
                                DataColumn(label: Text('NGÀY ĐĂNG')),
                                DataColumn(label: Text('THAO TÁC')),
                              ],
                              rows: items.map((item) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: SizedBox(
                                          width: 84,
                                          height: 52,
                                          child: _NewsThumb(
                                            url: item.imageUrl,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 340,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: AppTheme.title14.copyWith(
                                                color: DispatcherPalette
                                                    .textPrimary(context),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.excerpt,
                                              style: AppTheme.body12.copyWith(
                                                color: DispatcherPalette
                                                    .textSecondary(context),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        item.authorName ?? 'Điều phối viên',
                                        style: AppTheme.body12.copyWith(
                                          color: DispatcherPalette
                                              .textSecondary(context),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      DispatcherStatusBadge(
                                        label: item.formattedDate,
                                        color: DispatcherPalette.primaryBlue,
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'Xem trước',
                                            icon: const Icon(
                                              Icons.visibility_outlined,
                                              size: 19,
                                            ),
                                            onPressed: () =>
                                                _openPreview(context, items, item),
                                          ),
                                          IconButton(
                                            tooltip: 'Sửa tin',
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 19,
                                            ),
                                            onPressed: () =>
                                                showNewsFormDialog(
                                              context,
                                              ref,
                                              existing: item,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Xóa tin',
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              size: 19,
                                              color: DispatcherPalette.danger,
                                            ),
                                            onPressed: () => _confirmDelete(
                                              context,
                                              ref,
                                              item,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return DispatcherCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    onTap: () => _openPreview(context, items, item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 88,
                                height: 64,
                                child: _NewsThumb(url: item.imageUrl),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppTheme.title14.copyWith(
                                      color: DispatcherPalette.textPrimary(
                                          context),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.formattedDate} · ${item.authorName ?? "Điều phối viên"}',
                                    style: AppTheme.body12.copyWith(
                                      color: DispatcherPalette.textSecondary(
                                          context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.excerpt,
                          style: AppTheme.body12.copyWith(
                            color: DispatcherPalette.textSecondary(context),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () => showNewsFormDialog(
                                context,
                                ref,
                                existing: item,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Sửa'),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: DispatcherPalette.danger,
                              ),
                              onPressed: () =>
                                  _confirmDelete(context, ref, item),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                              ),
                              label: const Text('Xóa'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _openPreview(
    BuildContext context,
    List<NewsItem> all,
    NewsItem current,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsDetailScreen(
          article: current.toNewsArticle(),
          allArticles: all.map((e) => e.toNewsArticle()).toList(),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    NewsItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xóa bài tin tức'),
        content: Text(
          'Bạn có chắc chắn muốn xóa tin "${item.title}" không?',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DispatcherPalette.danger,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await ref.read(newsRepositoryProvider).deleteNews(item.id);
      ref.invalidate(newsListProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa bài tin tức.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }
}

Future<void> showNewsFormDialog(
  BuildContext context,
  WidgetRef ref, {
  NewsItem? existing,
}) async {
  final titleController = TextEditingController(text: existing?.title ?? '');
  final contentController =
      TextEditingController(text: existing?.content ?? '');
  final imageUrlController =
      TextEditingController(text: existing?.imageUrl ?? '');
  final picker = ImagePicker();
  bool uploading = false;
  bool saving = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          existing == null ? 'Đăng tin tức mới' : 'Cập nhật tin tức',
          style: AppTheme.title18,
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleController,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề tin tức',
                    hintText: 'Nhập tiêu đề bài viết...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentController,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung',
                    hintText:
                        'Nhập nội dung chi tiết (ngăn đoạn bằng 2 dấu xuống dòng)...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: imageUrlController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Ảnh bìa (URL hoặc tải ảnh lên)',
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: uploading || saving
                      ? null
                      : () async {
                          final picked = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 85,
                            maxWidth: 1600,
                          );
                          if (picked == null) return;
                          setState(() {
                            uploading = true;
                            error = null;
                          });
                          try {
                            final url = await ref
                                .read(newsRepositoryProvider)
                                .uploadImage(picked);
                            imageUrlController.text = url;
                            setState(() => uploading = false);
                          } catch (e) {
                            setState(() {
                              uploading = false;
                              error = 'Tải ảnh thất bại: $e';
                            });
                          }
                        },
                  icon: uploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(
                    uploading
                        ? 'Đang tải ảnh lên...'
                        : 'Chọn ảnh từ thiết bị',
                  ),
                ),
                if (imageUrlController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: _NewsThumb(url: imageUrlController.text.trim()),
                    ),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style:
                        AppTheme.body12.copyWith(color: DispatcherPalette.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed:
                saving || uploading ? null : () => Navigator.of(dialogCtx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: saving || uploading
                ? null
                : () async {
                    final title = titleController.text.trim();
                    final content = contentController.text.trim();
                    final imageUrl = imageUrlController.text.trim();
                    if (title.length < 3) {
                      setState(
                        () => error = 'Tiêu đề phải có ít nhất 3 ký tự.',
                      );
                      return;
                    }
                    if (content.length < 10) {
                      setState(
                        () => error = 'Nội dung phải có ít nhất 10 ký tự.',
                      );
                      return;
                    }
                    if (imageUrl.isEmpty) {
                      setState(
                        () => error = 'Vui lòng tải ảnh lên hoặc nhập URL ảnh.',
                      );
                      return;
                    }
                    setState(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      final repo = ref.read(newsRepositoryProvider);
                      if (existing == null) {
                        await repo.createNews(
                          title: title,
                          content: content,
                          imageUrl: imageUrl,
                        );
                      } else {
                        await repo.updateNews(
                          id: existing.id,
                          title: title,
                          content: content,
                          imageUrl: imageUrl,
                        );
                      }
                      ref.invalidate(newsListProvider);
                      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existing == null
                                  ? 'Đã đăng tin tức thành công.'
                                  : 'Đã cập nhật tin tức.',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      setState(() {
                        saving = false;
                        error = e.toString();
                      });
                    }
                  },
            child: Text(existing == null ? 'Đăng tin' : AppStrings.save),
          ),
        ],
      ),
    ),
  );

  titleController.dispose();
  contentController.dispose();
  imageUrlController.dispose();
}

class _NewsThumb extends StatelessWidget {
  const _NewsThumb({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      color: DispatcherPalette.darkSurfaceAlt.withValues(alpha: 0.14),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: DispatcherPalette.lightTextSecondary,
      ),
    );
  }
}
