import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html_parser;

String? extractFirstImageUrl(String? htmlContent) {
  if (htmlContent == null || htmlContent.trim().isEmpty) return null;

  try {
    final document = html_parser.parse(htmlContent);
    final imgElement = document.querySelector('img');
    if (imgElement != null) {
      final src = imgElement.attributes['src'];
      if (src != null && src.isNotEmpty) {
        // Decode HTML entities in URL (e.g., &#038; -> &)
        return src.replaceAll('&#038;', '&').replaceAll('&amp;', '&');
      }
    }
  } catch (e) {
    debugPrint('Error parsing image from HTML content: $e');
  }

  return null;
}