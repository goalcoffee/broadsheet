import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:html2md/html2md.dart' as html2md;
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';
import '../library/library_provider.dart';
import 'article_header.dart';
import 'reader_markdown_style.dart';

class ArticleView extends ConsumerStatefulWidget {
  final FeedItem article;

  const ArticleView({super.key, required this.article});

  @override
  ConsumerState<ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends ConsumerState<ArticleView> {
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
    final typoTheme = ref.watch(typographyThemeProvider);
    final textSize = ref.watch(readerTextSizeProvider);
    final lineSpacing = ref.watch(readerLineSpacingProvider);
    final dimImages = ref.watch(dimImagesInDarkModeProvider);
    final article = widget.article;
    final showHeroImage = article.imageUrl.isNotEmpty && !_heroImageFailed;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 108.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArticleHeader(article: article, isWebReader: false),
            const SizedBox(height: 24),

            if (showHeroImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ArticleNetworkImage(
                  imageUrl: article.imageUrl,
                  fit: BoxFit.fitWidth,
                  width: double.infinity,
                  logicalCacheWidth: 650,
                  dimInDarkMode: dimImages,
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
              Container(
                padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: colorScheme.primary.withValues(alpha: 0.55),
                      width: 2.5,
                    ),
                  ),
                ),
                child: Text(
                  article.subtitle,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: textSize.fontSize + 0.5,
                    fontStyle: FontStyle.italic,
                    letterSpacing: typoTheme.bodyLetterSpacing,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ),
            const Divider(height: 44, thickness: 1),

            MarkdownBody(
              data: _markdownContent,
              selectable: true,
              onTapLink: (text, href, title) => _launchLink(href),
              imageBuilder: (uri, title, alt) {
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 16.0),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: ArticleNetworkImage(
                    imageUrl: uri.toString(),
                    fit: BoxFit.cover,
                    logicalCacheWidth: 650,
                    showLoadingIndicator: true,
                    dimInDarkMode: dimImages,
                  ),
                );
              },
              styleSheet: buildReaderMarkdownStyleSheet(
                theme,
                typoTheme: typoTheme,
                textSize: textSize,
                lineSpacing: lineSpacing,
              ),
            ),
          ],
        ),
      ),
    );
  }
}