import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(() => client.close());
  return client;
});

Future<http.Response> fetchFeedString(http.Client client, String url) async {
  final response = await client.get(
    Uri.parse(url),
    headers: {
      'User-Agent': 'FlutterRssReader/1.0 (Offline-First RSS Client)',
      'Accept': 'application/rss+xml, application/atom+xml, application/xml, text/xml',
    },
  );

  if (response.statusCode != 200) {
    throw HttpException('Failed to load feed: HTTP ${response.statusCode}');
  }

  return response;
}