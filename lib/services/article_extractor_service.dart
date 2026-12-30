import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/http_client.dart';
import 'readability_helper.dart';

class ArticleExtractionResult {
  final String? markdown;
  final int? blockedStatusCode;
  final String? errorMessage;

  const ArticleExtractionResult({
    this.markdown,
    this.blockedStatusCode,
    this.errorMessage,
  });

  bool get hasContent => markdown != null && markdown!.isNotEmpty;
}

/// Shared service for fetching and extracting clean Markdown from article URLs.
///
/// Uses the shared [http.Client] for connection pooling and UTF-8 safe decoding,
/// falling back to Jina Reader when direct extraction returns empty/blocked HTML.
class ArticleExtractorService {
  static bool isValidHttpUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static Future<ArticleExtractionResult> extractArticle(
    http.Client client,
    String articleUrl, {
    Duration directTimeout = const Duration(seconds: 10),
    Duration proxyTimeout = const Duration(seconds: 15),
  }) async {
    if (!isValidHttpUrl(articleUrl)) {
      return const ArticleExtractionResult(
        errorMessage: 'Invalid or missing article URL.',
      );
    }

    final articleUri = Uri.parse(articleUrl);

    try {
      // 1. Direct fetch with browser headers and local Readability extraction
      try {
        final directResponse = await client
            .get(
              articleUri,
              headers: const {
                'User-Agent': browserUserAgent,
                'Accept':
                    'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
              },
            )
            .timeout(directTimeout);

        if (directResponse.statusCode == 200) {
          final htmlBody = utf8.decode(
            directResponse.bodyBytes,
            allowMalformed: true,
          );
          final cleanedMarkdown = ReadabilityHelper.extractCleanMarkdown(
            htmlBody,
            baseUri: articleUri,
          );
          if (cleanedMarkdown.isNotEmpty) {
            return ArticleExtractionResult(markdown: cleanedMarkdown);
          }
        }
      } catch (e) {
        debugPrint('Direct article fetch failed for $articleUrl: $e');
      }

      // 2. Fallback to Jina Reader proxy if direct fetch is blocked or empty
      final proxyUri = Uri.parse('https://r.jina.ai/$articleUrl');
      final proxyResponse = await client
          .get(
            proxyUri,
            headers: const {
              'Accept': 'application/json',
              'X-Engine': 'browser',
              'X-Proxy': 'auto',
            },
          )
          .timeout(proxyTimeout);

      if (proxyResponse.statusCode == 200) {
        final decodedBody = utf8.decode(
          proxyResponse.bodyBytes,
          allowMalformed: true,
        );
        final dynamic decoded = jsonDecode(decodedBody);
        final String markdownContent = decoded is Map<String, dynamic>
            ? (decoded['data']?['content'] as String? ?? '').trim()
            : '';

        if (markdownContent.isNotEmpty) {
          return ArticleExtractionResult(markdown: markdownContent);
        }
        return const ArticleExtractionResult(
          errorMessage: 'No readable content could be extracted from this page.',
        );
      }

      return ArticleExtractionResult(
        blockedStatusCode: proxyResponse.statusCode,
        errorMessage:
            'Reader mode is blocked by this source (Code ${proxyResponse.statusCode}).',
      );
    } catch (e) {
      return ArticleExtractionResult(errorMessage: 'Network error: $e');
    }
  }
}
