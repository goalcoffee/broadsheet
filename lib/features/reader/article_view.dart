import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:html2md/html2md.dart' as html2md;
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/feed_item.dart';

class ArticleView extends StatelessWidget {
  final FeedItem article;

  const ArticleView({super.key, required this.article});

  Future<void> _launchLink(String? href) async {
    if (href != null) {
      final uri = Uri.parse(href);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Convert HTML body content to Markdown
    final markdownContent = html2md.convert(article.body);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Source & Date Metadata Header
          Text(
            '${article.feed.toUpperCase()} • ${DateFormat('MMMM d, yyyy').format(article.publishedAt)}',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),

          // Article Headline
          Text(
            article.title,
            style: theme.textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold, height: 1.25),
          ),
          const SizedBox(height: 12),

          // Author Byline (Text only, no avatar)
          Text(
            'By ${article.author}',
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),

          // Inline Newspaper Image (Unstretched, natural aspect ratio)
          if (article.imageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                article.imageUrl,
                fit: BoxFit.fitWidth,
                width: double.infinity,
                errorBuilder: (context, error, stack) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Lead Subtitle / Excerpt
          Text(
            article.subtitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade800,
              height: 1.5,
            ),
          ),
          const Divider(height: 48, thickness: 1),

          // Formatted Markdown Body Text with Links
          MarkdownBody(
            data: markdownContent,
            selectable: true,
            onTapLink: (text, href, title) => _launchLink(href),
            styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
              p: theme.textTheme.bodyLarge?.copyWith(
                height: 1.7,
                letterSpacing: 0.3,
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
              a: TextStyle(
                color: theme.colorScheme.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}