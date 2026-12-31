import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef WebViewHtmlExtractor =
    Future<HeadlessWebViewResult?> Function(
      String url, {
      required Duration timeout,
    });

@immutable
class HeadlessWebViewResult {
  final String? html;
  final Uri? finalUri;
  final String? error;

  const HeadlessWebViewResult({this.html, this.finalUri, this.error});

  bool get hasHtml => html != null && html!.trim().isNotEmpty;
}

/// Bridges Dart to the privacy-hardened native Android headless WebView
/// extractor ([HeadlessReaderExtractor.kt]), injecting Mozilla's locally
/// bundled `assets/js/Readability.js` with zero third-party proxy servers.
class HeadlessWebViewExtractor {
  static const MethodChannel _channel = MethodChannel(
    'io.github.goalcoffee.broadsheet/reader_extractor',
  );

  static String? _cachedReadabilityScript;

  /// Optional override for unit/widget tests.
  @visibleForTesting
  static WebViewHtmlExtractor? debugExtractorOverride;

  static Future<String?> _loadReadabilityScript() async {
    if (_cachedReadabilityScript != null) return _cachedReadabilityScript;
    try {
      _cachedReadabilityScript = await rootBundle.loadString(
        'assets/js/Readability.js',
      );
      return _cachedReadabilityScript;
    } catch (e) {
      debugPrint('Unable to load bundled Readability.js asset: $e');
      return null;
    }
  }

  /// Extracts clean article HTML using the on-device locked-down headless
  /// Android WebView + Mozilla `Readability.js`.
  ///
  /// Returns `null` on platforms without native support or if extraction yields
  /// no readable content.
  static Future<HeadlessWebViewResult?> extractArticleHtml(
    String url, {
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final override = debugExtractorOverride;
    if (override != null) {
      return override(url, timeout: timeout);
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }

    final script = await _loadReadabilityScript();
    if (script == null || script.isEmpty) return null;

    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('extractWithWebView', {
            'url': url,
            'readabilityScript': script,
            'timeoutMs': timeout.inMilliseconds,
          })
          .timeout(timeout + const Duration(seconds: 2));

      if (raw == null) return null;

      final html = raw['html'] as String?;
      final finalUrlStr = raw['finalUrl'] as String?;
      final error = raw['error'] as String?;
      final finalUri = finalUrlStr != null ? Uri.tryParse(finalUrlStr) : null;

      return HeadlessWebViewResult(
        html: html,
        finalUri: finalUri,
        error: error,
      );
    } on MissingPluginException {
      return null;
    } on TimeoutException {
      return const HeadlessWebViewResult(error: 'WebView extraction timed out');
    } catch (e) {
      debugPrint('Headless WebView extraction error for $url: $e');
      return HeadlessWebViewResult(error: e.toString());
    }
  }
}
