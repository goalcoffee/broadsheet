import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/http_client.dart';
import 'headless_webview_extractor.dart';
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

/// 100% on-device article extraction service (zero third-party proxy servers).
///
/// Extraction pipeline:
/// - **Tier 1A**: Direct HTTP fetch (mobile browser headers + ephemeral redirect
///   cookies) parsed locally with Mozilla-style Readability scoring & JSON-LD
///   `articleBody` extraction.
/// - **Tier 1B**: Automatic `<link rel="amphtml">` fallback if the main page is
///   a thin client-rendered shell.
/// - **Tier 2**: Locked-down, ephemeral on-device Android headless WebView
///   (blocks 100% of third-party subresources, images, fonts, and CSS) running
///   Mozilla's locally bundled `Readability.js` on a cloned DOM.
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
    Duration webViewTimeout = const Duration(seconds: 12),
    bool allowWebViewFallback = true,
  }) async {
    if (!isValidHttpUrl(articleUrl)) {
      return const ArticleExtractionResult(
        errorMessage: 'Invalid or missing article URL.',
      );
    }

    final articleUri = Uri.parse(articleUrl);
    int? lastBlockedStatus;
    String bestShortFallback = '';
    Uri resolvedUri = articleUri;

    // -------------------------------------------------------------------------
    // TIER 1A: Direct HTTP fetch with redirect cookies + local Readability
    // -------------------------------------------------------------------------
    String? directHtml;
    try {
      final fetched = await fetchHtmlWithRedirectCookies(
        client,
        articleUri,
        timeout: directTimeout,
      );
      resolvedUri = fetched.finalUri;

      if (fetched.response.statusCode == 200) {
        directHtml = utf8.decode(
          fetched.response.bodyBytes,
          allowMalformed: true,
        );
        final cleanedMarkdown = ReadabilityHelper.extractCleanMarkdown(
          directHtml,
          baseUri: resolvedUri,
        );

        if (ReadabilityHelper.isSubstantialArticle(cleanedMarkdown)) {
          return ArticleExtractionResult(markdown: cleanedMarkdown);
        }
        if (cleanedMarkdown.length > bestShortFallback.length) {
          bestShortFallback = cleanedMarkdown;
        }
      } else if (_isBlockedStatus(fetched.response.statusCode)) {
        lastBlockedStatus = fetched.response.statusCode;
      }
    } catch (e) {
      debugPrint('Tier 1 direct fetch failed for $articleUrl: $e');
    }

    // -------------------------------------------------------------------------
    // TIER 1B: AMP HTML fallback (<link rel="amphtml">) if declared
    // -------------------------------------------------------------------------
    if (directHtml != null) {
      final ampUrl = ReadabilityHelper.extractAmpUrl(
        directHtml,
        baseUri: resolvedUri,
      );
      if (ampUrl != null && ampUrl != resolvedUri.toString()) {
        try {
          final ampFetched = await fetchHtmlWithRedirectCookies(
            client,
            Uri.parse(ampUrl),
            timeout: directTimeout,
          );
          if (ampFetched.response.statusCode == 200) {
            final ampHtml = utf8.decode(
              ampFetched.response.bodyBytes,
              allowMalformed: true,
            );
            final ampMarkdown = ReadabilityHelper.extractCleanMarkdown(
              ampHtml,
              baseUri: ampFetched.finalUri,
            );
            if (ReadabilityHelper.isSubstantialArticle(ampMarkdown)) {
              return ArticleExtractionResult(markdown: ampMarkdown);
            }
            if (ampMarkdown.length > bestShortFallback.length) {
              bestShortFallback = ampMarkdown;
            }
          }
        } catch (e) {
          debugPrint('Tier 1B AMP fetch failed for $ampUrl: $e');
        }
      }
    }

    // -------------------------------------------------------------------------
    // TIER 2: Locked-down on-device Android headless WebView + Readability.js
    // -------------------------------------------------------------------------
    if (allowWebViewFallback) {
      final webViewResult = await HeadlessWebViewExtractor.extractArticleHtml(
        resolvedUri.toString(),
        timeout: webViewTimeout,
      );

      if (webViewResult != null && webViewResult.hasHtml) {
        final webViewMarkdown = ReadabilityHelper.convertHtmlFragmentToMarkdown(
          webViewResult.html!,
          baseUri: webViewResult.finalUri ?? resolvedUri,
        );
        if (ReadabilityHelper.isSubstantialArticle(webViewMarkdown)) {
          return ArticleExtractionResult(markdown: webViewMarkdown);
        }
        if (webViewMarkdown.length > bestShortFallback.length) {
          bestShortFallback = webViewMarkdown;
        }
      }
    }

    // Accept shorter legitimate briefs when no JS-wall stub was detected.
    if (bestShortFallback.trim().length >= 80 &&
        !_looksLikeErrorPage(bestShortFallback)) {
      return ArticleExtractionResult(markdown: bestShortFallback.trim());
    }

    if (lastBlockedStatus != null) {
      return ArticleExtractionResult(
        blockedStatusCode: lastBlockedStatus,
        errorMessage:
            'This source restricts reader extraction (HTTP $lastBlockedStatus). '
            'Open it in the in-app browser below.',
      );
    }

    return const ArticleExtractionResult(
      errorMessage:
          'Unable to extract full article text from this page. '
          'Open it in the in-app browser below.',
    );
  }

  static bool _isBlockedStatus(int statusCode) =>
      statusCode == 401 ||
      statusCode == 402 ||
      statusCode == 403 ||
      statusCode == 429 ||
      statusCode == 451;

  static bool _looksLikeErrorPage(String text) {
    final lower = text.toLowerCase();
    return lower.contains('enable javascript') ||
        lower.contains('checking your browser') ||
        lower.contains('verify you are a human') ||
        lower.contains('access denied') ||
        lower.contains('just a moment');
  }
}
