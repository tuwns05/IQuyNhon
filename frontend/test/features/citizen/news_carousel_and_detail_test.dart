import 'package:flutter/material.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/model/news_article.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/news_detail_screen.dart';
import 'package:flutter_mvvm_riverpod/features/citizen/ui/widgets/news_carousel_card.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestApp({
  required Widget child,
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      brightness: brightness,
    ),
    home: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'initial slide shows image, source label, date, title, action, and no body snippet',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final firstArticle = kQuyNhonNewsArticles.first;
      final firstParagraph = firstArticle.content.split('\n\n').first;

      await tester.pumpWidget(
        _buildTestApp(
          child: const NewsCarouselCard(isWide: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.text(firstArticle.sourceLabel), findsOneWidget);
      expect(find.text('Ngày đăng: '), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
      expect(find.text(' ${firstArticle.publishedDate}'), findsOneWidget);
      expect(find.text(firstArticle.title), findsOneWidget);
      expect(find.text('Đọc thêm →'), findsOneWidget);
      expect(find.textContaining(firstParagraph), findsNothing);
      expect(find.byKey(const Key('news_carousel_next_button')), findsNothing);
      expect(find.byKey(const Key('news_carousel_prev_button')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switches slides via dot indicator and Web arrow buttons',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _buildTestApp(
          child: const Center(
            child: SizedBox(
              width: 640,
              child: NewsCarouselCard(isWide: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(kQuyNhonNewsArticles[0].title), findsOneWidget);

      await tester.tap(find.byKey(const Key('news_carousel_next_button')));
      await tester.pumpAndSettle();
      expect(find.text(kQuyNhonNewsArticles[1].title), findsOneWidget);

      await tester.tap(find.byKey(const Key('news_carousel_dot_3')));
      await tester.pumpAndSettle();
      expect(find.text(kQuyNhonNewsArticles[3].title), findsOneWidget);

      await tester.tap(find.byKey(const Key('news_carousel_prev_button')));
      await tester.pumpAndSettle();
      expect(find.text(kQuyNhonNewsArticles[2].title), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tapping a slide opens NewsDetailScreen with full content and related news',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final firstArticle = kQuyNhonNewsArticles[0];
      final secondArticle = kQuyNhonNewsArticles[1];
      final firstParagraphs = firstArticle.content.split('\n\n');
      final secondFirstParagraph = secondArticle.content.split('\n\n').first;

      await tester.pumpWidget(
        _buildTestApp(
          child: const Center(
            child: SizedBox(
              width: 640,
              child: NewsCarouselCard(isWide: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(firstArticle.title));
      await tester.pumpAndSettle();

      expect(find.byType(NewsDetailScreen), findsOneWidget);
      expect(find.text('Chi tiết tin tức'), findsOneWidget);
      expect(find.text(firstArticle.title), findsOneWidget);
      expect(find.text('Ngày đăng: ${firstArticle.publishedDate}'), findsOneWidget);
      for (final paragraph in firstParagraphs) {
        expect(find.text(paragraph), findsOneWidget);
      }

      expect(find.text('Tin tức khác'), findsOneWidget);
      expect(find.text(secondArticle.title), findsOneWidget);

      await tester.ensureVisible(find.text(secondArticle.title));
      await tester.tap(find.text(secondArticle.title));
      await tester.pumpAndSettle();

      expect(find.text(secondFirstParagraph), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
