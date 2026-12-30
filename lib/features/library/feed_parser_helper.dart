import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html_parser;

class FeedParserHelper {
  static String? extractFirstImageUrl(String? htmlContent) {
    if (htmlContent == null || htmlContent.trim().isEmpty) return null;

    try {
      final document = html_parser.parse(htmlContent);
      final imgElement = document.querySelector('img');
      if (imgElement != null) {
        final src = imgElement.attributes['src'];
        if (src != null && src.isNotEmpty) {
          return src.replaceAll('&#038;', '&').replaceAll('&amp;', '&');
        }
      }
    } catch (e) {
      debugPrint('Error parsing image from HTML content: $e');
    }

    return null;
  }

  // Converts HTML string (e.g., "<p>Hello</p>") into clean plain text ("Hello")
  static String cleanHtmlText(String? htmlText) {
    if (htmlText == null || htmlText.trim().isEmpty) return '';
    try {
      final document = html_parser.parse(htmlText);
      return document.body?.text.trim() ?? '';
    } catch (e) {
      debugPrint('Error cleaning HTML text: $e');
      return htmlText;
    }
  }

  static DateTime parseFeedDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }
}