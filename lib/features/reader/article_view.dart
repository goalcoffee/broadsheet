import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:html2md/html2md.dart' as html2md;
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';
import 'article_header.dart';

class ArticleView extends StatefulWidget {
  final FeedItem article;

  const ArticleView({super.key, required this.article});

  @override
  State<ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends State<ArticleView> {
  late String _markdownContent;
  bool _heroImageFailed = false;

  @override
  void initState() {
    super.initState();
    _markdownContent = html2md.convert(widget.article.body);
  }

  @override
  void didUpdateWidget(covariant ArticleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.body != widget.article.body) {
      _markdownContent = html2md.convert(widget.article.body);
    }
    if (oldWidget.article.imageUrl != widget.article.imageUrl) {
      _heroImageFailed = false;
    }
  }

  Future<void> _launchLink(String? href) async {
    if (href == null || href.isEmpty) return;
    final uri = Uri.tryParse(href);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final article = widget.article;
    final showHeroImage = article.imageUrl.isNotEmpty && !_heroImageFailed;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 108.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArticleHeader(article: article, isWebReader: false),
            const SizedBox(height: 24),

            if (showHeroImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ArticleNetworkImage(
                  imageUrl: article.imageUrl,
                  fit: BoxFit.fitWidth,
                  width: double.infinity,
                  logicalCacheWidth: 720,
                  onError: () {
                    if (mounted && !_heroImageFailed) {
                      setState(() => _heroImageFailed = true);
                    }
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            if (article.subtitle.isNotEmpty)
              Text(
                article.subtitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            const Divider(height: 48, thickness: 1),

            MarkdownBody(
              data: _markdownContent,
              selectable: true,
              onTapLink: (text, href, title) => _launchLink(href),
              styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                p: theme.textTheme.bodyLarge?.copyWith(
                  height: 1.7,
                  letterSpacing: 0.3,
                  fontSize: 16,
                  color: colorScheme.onSurface,
                ),
                a: TextStyle(
                  color: colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}