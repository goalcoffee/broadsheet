import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../models/feed_item.dart';
import '../../services/readability_helper.dart';

class WebArticleView extends StatefulWidget {
  final FeedItem article;

  const WebArticleView({super.key, required this.article});

  @override
  State<WebArticleView> createState() => _WebArticleViewState();
}

class _WebArticleViewState extends State<WebArticleView> {
  String _scrapedBody = '';
  bool _isLoading = true;
  String? _errorMessage;
  String? _validUrl;

  @override
  void initState() {
    super.initState();
    _validUrl = _resolveArticleUrl();

    // Check if cached readability body is already available offline
    if (widget.article.cachedReadabilityBody != null &&
        widget.article.cachedReadabilityBody!.isNotEmpty) {
      setState(() {
        _scrapedBody = widget.article.cachedReadabilityBody!;
        _isLoading = false;
      });
    } else if (_validUrl != null) {
      _fetchWebArticle();
    } else {
      setState(() {
        _errorMessage = 'Invalid or missing article URL.';
        _isLoading = false;
      });
    }
  }

  String? _resolveArticleUrl() {
    final candidate = widget.article.link;
    if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
      return candidate;
    }
    return null;
  }

  Future<void> _fetchWebArticle() async {
    try {
      // 1. Try direct fetch with browser headers and local Readability extraction
      final directResponse = await http
          .get(
            Uri.parse(_validUrl!),
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
              'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (directResponse.statusCode == 200) {
        final cleanedMarkdown = ReadabilityHelper.extractCleanMarkdown(
          directResponse.body,
        );
        if (cleanedMarkdown.isNotEmpty) {
          if (mounted) {
            setState(() {
              _scrapedBody = cleanedMarkdown;
              _isLoading = false;
            });
          }
          return;
        }
      }

      // 2. Fallback to Jina Reader proxy if direct fetch is blocked or returns empty content
      final proxyUrl = 'https://r.jina.ai/$_validUrl';
      final proxyResponse = await http
          .get(
            Uri.parse(proxyUrl),
            headers: {
              'Accept': 'application/json',
              'X-Engine': 'browser',
              'X-Proxy': 'auto',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (proxyResponse.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(
          proxyResponse.body,
        );
        final String markdownContent = jsonResponse['data']?['content'] ?? '';

        if (mounted) {
          setState(() {
            _scrapedBody = markdownContent.trim();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage =
                'Reader mode is blocked by this source (Code ${proxyResponse.statusCode})';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Network error: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openInBrowser() async {
    if (_validUrl != null) {
      final uri = Uri.parse(_validUrl!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.public,
                size: 14,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'WEB READER VIEW • ${widget.article.feed.toUpperCase()}',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.article.title,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold, height: 1.25),
          ),
          const Divider(height: 48, thickness: 1),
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
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    if (_validUrl != null) ...[
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _openInBrowser,
                        icon: const Icon(Icons.open_in_browser, size: 18),
                        label: const Text('Open in External Browser'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            MarkdownBody(
              data: _scrapedBody,
              selectable: true,
              sizedImageBuilder: (config) {
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 16.0),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Image.network(
                    config.uri.toString(),
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 220,
                        width: double.infinity,
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      (loadingProgress.expectedTotalBytes ?? 1)
                                : null,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        padding: const EdgeInsets.all(16.0),
                        color: Theme.of(context).colorScheme.errorContainer
                            .withValues(alpha: 0.3),
                        child: Row(
                          children: [
                            Icon(
                              Icons.broken_image_outlined,
                              color: Theme.of(context).colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Image unavailable',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
              onTapLink: (text, href, title) async {
                if (href != null && href.isNotEmpty) {
                  final uri = Uri.parse(href);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              },
            ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
