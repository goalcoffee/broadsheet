import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html_parser;

class FeedParserHelper {
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  static String? extractFirstImageUrl(String? htmlContent, {Uri? baseUri}) {
    if (htmlContent == null || htmlContent.trim().isEmpty) return null;

    try {
      final document = html_parser.parse(htmlContent);
      final imgElement = document.querySelector('img');
      if (imgElement != null) {
        final rawSrc =
            imgElement.attributes['src'] ??
            imgElement.attributes['data-src'] ??
            imgElement.attributes['data-lazy-src'];
        if (rawSrc != null && rawSrc.trim().isNotEmpty) {
          final decoded = rawSrc
              .trim()
              .replaceAll('&#038;', '&')
              .replaceAll('&amp;', '&');
          if (decoded.startsWith('data:')) return null;
          if (baseUri != null) {
            try {
              return baseUri.resolve(decoded).toString();
            } catch (_) {
              return decoded;
            }
          }
          return decoded;
        }
      }
    } catch (e) {
      debugPrint('Error parsing image from HTML content: $e');
    }

    return null;
  }

  /// Converts an HTML string (e.g., "<p>Hello</p>") into clean single-line plain text.
  static String cleanHtmlText(String? htmlText) {
    if (htmlText == null || htmlText.trim().isEmpty) return '';
    try {
      final document = html_parser.parse(htmlText);
      final text = document.body?.text ?? '';
      return text.replaceAll(_whitespaceRegex, ' ').trim();
    } catch (e) {
      debugPrint('Error cleaning HTML text: $e');
      return htmlText.trim();
    }
  }

  /// Parses RSS/Atom publication dates across DateTime, ISO-8601, and RFC-822/HTTP formats.
  static DateTime parseFeedDate(dynamic value, {DateTime? fallback}) {
    final defaultDate = fallback ?? DateTime.now();
    if (value == null) return defaultDate;
    if (value is DateTime) return value;

    final raw = value.toString().trim();
    if (raw.isEmpty) return defaultDate;

    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;

    try {
      return HttpDate.parse(raw);
    } catch (_) {
      return defaultDate;
    }
  }
}