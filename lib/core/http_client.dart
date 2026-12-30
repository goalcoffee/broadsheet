import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

const String rssUserAgent = 'Broadsheet/1.0 (Offline-First RSS Reader)';
const String browserUserAgent =
    'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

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