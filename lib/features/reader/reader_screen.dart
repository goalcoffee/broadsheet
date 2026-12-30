import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/feed_item.dart';
import '../../models/feed_source.dart';
import '../library/library_provider.dart';
import 'article_view.dart';
import 'reader_appearance_sheet.dart';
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
  bool _showControls = true;
  double _readProgress = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final feeds = ref.read(libraryProvider).feeds;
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
    final url = widget.article.link.trim();
    if (url.isEmpty) return;
    SharePlus.instance.share(ShareParams(text: url));
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    final maxExtent = notification.metrics.maxScrollExtent;
    final pixels = notification.metrics.pixels;
    final nextProgress = maxExtent > 0
        ? (pixels / maxExtent).clamp(0.0, 1.0)
        : 0.0;

    bool nextShowControls = _showControls;
    if (pixels <= 48 || (maxExtent > 0 && pixels >= maxExtent - 24)) {
      nextShowControls = true;
    } else if (notification is UserScrollNotification) {
      if (notification.direction == ScrollDirection.reverse) {
        nextShowControls = false;
      } else if (notification.direction == ScrollDirection.forward) {
        nextShowControls = true;
      }
    }

    if ((nextProgress - _readProgress).abs() >= 0.005 ||
        nextShowControls != _showControls) {
      setState(() {
        _readProgress = nextProgress;
        _showControls = nextShowControls;
      });
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasShareableLink = widget.article.link.trim().isNotEmpty;

    Widget buildActionButtons({required bool isVertical}) {
      final divider = isVertical
          ? const SizedBox(width: 24, child: Divider(height: 16))
          : Container(height: 22, width: 1, color: colorScheme.outlineVariant);

      final children = [
        IconButton(
          icon: const Icon(Icons.arrow_back, size: 20),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Back to Feeds',
        ),
        divider,
        IconButton(
          icon: Icon(
            _useWebReader ? Icons.rss_feed : Icons.article_outlined,
            size: 20,
          ),
          tooltip: _useWebReader
              ? 'Switch to Feed Contents View'
              : 'Switch to Reader View',
          onPressed: () => setState(() {
            _useWebReader = !_useWebReader;
            _readProgress = 0.0;
            _showControls = true;
          }),
        ),
        divider,
        IconButton(
          icon: const Text(
            'Aa',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          onPressed: () => showReaderAppearanceSheet(context),
          tooltip: 'Reading Appearance',
        ),
        divider,
        IconButton(
          icon: const Icon(Icons.public, size: 20),
          onPressed: _openInBrowser,
          tooltip: 'Open in External Browser',
        ),
        divider,
        IconButton(
          icon: const Icon(Icons.share_outlined, size: 20),
          onPressed: hasShareableLink ? _shareArticle : null,
          tooltip: 'Share Article URL',
        ),
      ];

      return Container(
        padding: EdgeInsets.symmetric(
          vertical: isVertical ? 10 : 4,
          horizontal: isVertical ? 4 : 10,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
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
              NotificationListener<ScrollNotification>(
                onNotification: _handleScrollNotification,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: isWide
                      ? null
                      : () => setState(() => _showControls = !_showControls),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      // Research-backed ~65 CPL editorial reading measure.
                      constraints: const BoxConstraints(maxWidth: 650),
                      child: _useWebReader
                          ? WebArticleView(article: widget.article)
                          : ArticleView(article: widget.article),
                    ),
                  ),
                ),
              ),

              // Subtle top reading progress hairline.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: LinearProgressIndicator(
                    value: _readProgress,
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colorScheme.primary.withValues(alpha: 0.45),
                    ),
                  ),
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
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      offset: _showControls
                          ? Offset.zero
                          : const Offset(0, 1.5),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _showControls ? 1.0 : 0.0,
                        child: IgnorePointer(
                          ignoring: !_showControls,
                          child: Center(
                            child: buildActionButtons(isVertical: false),
                          ),
                        ),
                      ),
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