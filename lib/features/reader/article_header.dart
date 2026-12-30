import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/feed_item.dart';

/// Shared editorial article header used by both Feed Contents view and Web
/// Reader view so switching modes keeps source, publish date, headline, and
/// author byline completely consistent—adding only the Web Reader badge when
/// active.
class ArticleHeader extends StatelessWidget {
  final FeedItem article;
  final bool isWebReader;

  const ArticleHeader({
    super.key,
    required this.article,
    this.isWebReader = false,
  });

  static final DateFormat _articleDateFormat = DateFormat('MMMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${article.feed.toUpperCase()} • ${_articleDateFormat.format(article.publishedAt)}',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.outline,
              ),
            ),
            if (isWebReader)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.public,
                      size: 12,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'WEB READER',
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          article.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'By ${article.author}',
          style: TextStyle(
            fontStyle: FontStyle.italic,
            color: colorScheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
