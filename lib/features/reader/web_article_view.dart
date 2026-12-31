import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/http_client.dart';
import '../../core/widgets/article_network_image.dart';
import '../../models/feed_item.dart';
import '../../services/article_extractor_service.dart';
import '../library/library_provider.dart';
import 'article_header.dart';
import 'reader_markdown_style.dart';

class WebArticleView extends ConsumerStatefulWidget {
  final FeedItem article;

  const WebArticleView({super.key, required this.article});

  @override
  ConsumerState<WebArticleView> createState() => _WebArticleViewState();
}

class _WebArticleViewState extends ConsumerState<WebArticleView> {
  String _scrapedBody = '';
  bool _isLoading = true;
  String? _errorMessage;
  String? _validUrl;

  @override
  void initState() {
    super.initState();
    _validUrl = _resolveArticleUrl();

    final cachedBody = widget.article.cachedReadabilityBody;
    if (cachedBody != null && cachedBody.isNotEmpty) {
      _scrapedBody = cachedBody;
      _isLoading = false;
    } else if (_validUrl != null) {
      _fetchWebArticle();
    } else {
      _errorMessage = 'Invalid or missing article URL.';
      _isLoading = false;
    }
  }

  String? _resolveArticleUrl() {
    final candidate = widget.article.link;
    if (ArticleExtractorService.isValidHttpUrl(candidate)) {
      return candidate;
    }
    return null;
  }

  Future<void> _fetchWebArticle() async {
    final url = _validUrl;
    if (url == null) return;

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final client = ref.read(httpClientProvider);
    final result = await ArticleExtractorService.extractArticle(client, url);

    if (!mounted) return;

    if (result.hasContent) {
      final markdown = result.markdown!;
      setState(() {
        _scrapedBody = markdown;
        _isLoading = false;
      });
      // Persist extracted article so future opens work offline instantly.
      ref
          .read(articlesProvider.notifier)
          .cacheReadabilityBody(widget.article.id, markdown);
    } else {
      setState(() {
        _errorMessage =
            result.errorMessage ?? 'Unable to load article in reader view.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openInAppBrowser() async {
    final url = _validUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.inAppBrowserView,
    );
    if (!launched && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openInExternalBrowser() async {
    final url = _validUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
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

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 108.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArticleHeader(article: widget.article, isWebReader: true),
            const Divider(height: 44, thickness: 1),
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_errorMessage != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32.0),
                  child: Column(
                    children: [
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          if (_validUrl != null)
                            ElevatedButton.icon(
                              onPressed: _openInAppBrowser,
                              icon: const Icon(Icons.web, size: 18),
                              label: const Text('Open in In-App Browser'),
                            ),
                          if (_validUrl != null)
                            OutlinedButton.icon(
                              onPressed: _fetchWebArticle,
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Retry'),
                            ),
                          if (_validUrl != null)
                            TextButton.icon(
                              onPressed: _openInExternalBrowser,
                              icon: const Icon(Icons.open_in_new, size: 18),
                              label: const Text('External Browser'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              MarkdownBody(
                data: _scrapedBody,
                selectable: true,
                styleSheet: buildReaderMarkdownStyleSheet(
                  theme,
                  typoTheme: typoTheme,
                  textSize: textSize,
                  lineSpacing: lineSpacing,
                ),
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
                onTapLink: (text, href, title) async {
                  if (href != null && href.isNotEmpty) {
                    final uri = Uri.tryParse(href);
                    if (uri != null &&
                        (uri.scheme == 'http' || uri.scheme == 'https') &&
                        await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
