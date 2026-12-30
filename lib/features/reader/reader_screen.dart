import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/feed_item.dart';
import '../../models/feed_source.dart';
import '../library/library_provider.dart';
import 'article_view.dart';
import 'web_article_view.dart';

class ArticleReaderScreen extends ConsumerStatefulWidget {
  final FeedItem article;

  const ArticleReaderScreen({super.key, required this.article});

  @override
  ConsumerState<ArticleReaderScreen> createState() =>
      _ArticleReaderScreenState();
}

class _ArticleReaderScreenState extends ConsumerState<ArticleReaderScreen> {
  late bool _useWebReader;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final feeds = ref.read(libraryProvider);
      final parentFeed = feeds.firstWhere(
        (f) => f.url == widget.article.feedUrl || f.title == widget.article.feed,
        orElse: () => FeedSource(
          id: '',
          url: '',
          title: '',
          category: '',
          readingMode: ReadingMode.feed,
        ),
      );

      _useWebReader = parentFeed.readingMode == ReadingMode.reader;
      _initialized = true;
    }
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(widget.article.link);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _shareArticle() {
    final shareText = widget.article.link.isNotEmpty
        ? '${widget.article.title}\n${widget.article.link}'
        : widget.article.title;
    SharePlus.instance.share(
      ShareParams(text: shareText, subject: widget.article.title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget buildActionButtons({required bool isVertical}) {
      final divider = isVertical
          ? const SizedBox(width: 24, child: Divider(height: 16))
          : Container(height: 24, width: 1, color: colorScheme.outlineVariant);

      final children = [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Back to Feeds',
        ),
        const SizedBox(width: 4, height: 4),
        divider,
        const SizedBox(width: 4, height: 4),
        IconButton(
          icon: Icon(
            _useWebReader ? Icons.rss_feed : Icons.article_outlined,
          ),
          tooltip: _useWebReader
              ? 'Switch to Feed Contents View'
              : 'Switch to Reader View',
          onPressed: () => setState(() => _useWebReader = !_useWebReader),
        ),
        const SizedBox(width: 4, height: 4),
        divider,
        const SizedBox(width: 4, height: 4),
        IconButton(
          icon: const Icon(Icons.public),
          onPressed: _openInBrowser,
          tooltip: 'Open in External Browser',
        ),
        const SizedBox(width: 4, height: 4),
        divider,
        const SizedBox(width: 4, height: 4),
        IconButton(
          icon: const Icon(Icons.share_outlined),
          onPressed: _shareArticle,
          tooltip: 'Share Article',
        ),
      ];

      return Container(
        padding: EdgeInsets.symmetric(
          vertical: isVertical ? 12 : 6,
          horizontal: isVertical ? 6 : 12,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: isVertical
            ? Column(mainAxisSize: MainAxisSize.min, children: children)
            : Row(mainAxisSize: MainAxisSize.min, children: children),
      );
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool isWide = constraints.maxWidth >= 840;

          return Stack(
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _useWebReader
                      ? WebArticleView(article: widget.article)
                      : ArticleView(article: widget.article),
                ),
              ),
              if (isWide)
                Positioned(
                  left: 32,
                  top: 0,
                  bottom: 0,
                  child: Center(child: buildActionButtons(isVertical: true)),
                )
              else
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: buildActionButtons(isVertical: false),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}