import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/library/library_provider.dart';
import '../features/reader/reader_screen.dart';
import '../models/feed_item.dart';
import '../models/feed_source.dart';

class ArticleNavigationHelper {
  static Future<void> openArticle(
    BuildContext context,
    WidgetRef ref,
    FeedItem article,
  ) async {
    // 1. Look up the parent feed configuration
    final feeds = ref.read(libraryProvider).feeds;
    final parentFeed = feeds.firstWhere(
      (f) => f.url == article.feedUrl || f.title == article.feed,
      orElse: () => FeedSource(
        id: '',
        url: '',
        title: '',
        category: '',
        readingMode: ReadingMode.feed,
      ),
    );

    // 2. If set to External Browser, launch URL directly
    if (parentFeed.readingMode == ReadingMode.browser) {
      final uri = Uri.tryParse(article.link);
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }

    if (!context.mounted) return;

    // 3. Otherwise, open the ReaderScreen (which respects reader vs feed view)
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleReaderScreen(article: article),
      ),
    );
  }
}