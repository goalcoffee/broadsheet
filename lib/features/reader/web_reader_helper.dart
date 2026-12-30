import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

class WebReaderService {
  static Future<String> fetchArticleBody(String url) async {
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return '';

      final document = html_parser.parse(response.body);

      // Remove common non-article clutter
      document.querySelectorAll('nav, footer, header, aside, script, style, .ads, .social-share').forEach((node) => node.remove());

      // Heuristic selectors for main article container
      var contentElement = document.querySelector('article') ??
          document.querySelector('.post-content') ??
          document.querySelector('.entry-content') ??
          document.querySelector('main');

      if (contentElement != null) {
        // Extract inner HTML or clean paragraphs
        return contentElement.innerHtml;
      }

      // Fallback: extract all paragraphs from body
      final paragraphs = document.querySelectorAll('p');
      return paragraphs.map((p) => p.outerHtml).join('\n');
    } catch (e) {
      debugPrint('Error fetching article reader view: $e');
      return '';
    }
  }
}