import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

const String rssUserAgent = 'Broadsheet/1.0 (Offline-First RSS Reader)';
const String browserUserAgent =
    'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

const Map<String, String> browserArticleHeaders = {
  'User-Agent': browserUserAgent,
  'Accept':
      'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8',
  'Accept-Language': 'en-US,en;q=0.9',
  'Upgrade-Insecure-Requests': '1',
  'Sec-Fetch-Dest': 'document',
  'Sec-Fetch-Mode': 'navigate',
  'Sec-Fetch-Site': 'none',
  'Sec-Fetch-User': '?1',
};

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

Future<http.Response> fetchFeedString(
  http.Client client,
  String url, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final response = await client
      .get(
        Uri.parse(url),
        headers: const {
          'User-Agent': rssUserAgent,
          'Accept':
              'application/rss+xml, application/atom+xml, application/xml, text/xml, */*;q=0.8',
        },
      )
      .timeout(timeout);

  if (response.statusCode != 200) {
    throw HttpException('Failed to load feed: HTTP ${response.statusCode}');
  }

  return response;
}

/// Fetches an HTML article page while preserving ephemeral in-memory redirect
/// cookies across `301`/`302`/`303`/`307`/`308` hops (common on major news
/// publishers) and returning the final resolved [Uri].
Future<({http.Response response, Uri finalUri})> fetchHtmlWithRedirectCookies(
  http.Client client,
  Uri initialUri, {
  Duration timeout = const Duration(seconds: 10),
  int maxRedirects = 5,
}) async {
  Uri currentUri = initialUri;
  final Map<String, String> cookies = {};

  for (int hop = 0; hop <= maxRedirects; hop++) {
    final request = http.Request('GET', currentUri)
      ..followRedirects = false
      ..headers.addAll(browserArticleHeaders);

    if (cookies.isNotEmpty) {
      request.headers['Cookie'] = cookies.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }

    final streamed = await client.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed).timeout(timeout);

    // Harvest any Set-Cookie name=value pairs strictly for this redirect chain.
    final rawSetCookie = response.headers['set-cookie'];
    if (rawSetCookie != null && rawSetCookie.isNotEmpty) {
      _mergeSetCookieHeader(rawSetCookie, cookies);
    }

    final isRedirect =
        response.statusCode == 301 ||
        response.statusCode == 302 ||
        response.statusCode == 303 ||
        response.statusCode == 307 ||
        response.statusCode == 308;

    final location = response.headers['location'];
    if (isRedirect && location != null && location.isNotEmpty && hop < maxRedirects) {
      final nextUri = currentUri.resolve(location.trim());
      if (nextUri.scheme == 'http' || nextUri.scheme == 'https') {
        // Clear cookies if redirecting to a different host for privacy.
        if (nextUri.host.toLowerCase() != currentUri.host.toLowerCase()) {
          cookies.clear();
        }
        currentUri = nextUri;
        continue;
      }
    }

    return (response: response, finalUri: currentUri);
  }

  throw const HttpException('Too many redirects while loading article.');
}

void _mergeSetCookieHeader(String header, Map<String, String> jar) {
  // Split multiple Set-Cookie values while avoiding commas inside Expires dates.
  final parts = header.split(RegExp(r',(?=\s*[^;,\s]+=)'));
  for (final part in parts) {
    final firstSegment = part.split(';').first.trim();
    final eqIndex = firstSegment.indexOf('=');
    if (eqIndex > 0) {
      final name = firstSegment.substring(0, eqIndex).trim();
      final value = firstSegment.substring(eqIndex + 1).trim();
      if (name.isNotEmpty) {
        jar[name] = value;
      }
    }
  }
}