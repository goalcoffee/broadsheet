import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

class ReadabilityHelper {
  static final RegExp _multiNewlineRegex = RegExp(r'\n{3,}');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  /// Extracts clean content and converts structural HTML tags into Markdown.
  ///
  /// When [baseUri] is provided, relative `href` and `img src` URLs are
  /// resolved against it so links and images render reliably in Reader mode.
  static String extractCleanMarkdown(String htmlString, {Uri? baseUri}) {
    final document = html_parser.parse(htmlString);

    // 1. Remove clutter nodes
    document
        .querySelectorAll(
          'nav, footer, header, aside, script, style, noscript, iframe, form, '
          'svg, button, .ads, .advertisement, .sidebar, .cookie-banner, '
          '.social-share, .comments, .related-articles, '
          '[role="navigation"], [role="banner"], [role="complementary"]',
        )
        .forEach((node) => node.remove());

    // 2. Query semantic content containers
    final candidates = document.querySelectorAll(
      'article, main, .post-content, .entry-content, .article-body, '
      '[itemprop="articleBody"]',
    );

    Element? bestCandidate;
    int maxTextLength = 0;

    for (final candidate in candidates) {
      final textLength = candidate.text.trim().length;
      if (textLength > maxTextLength) {
        maxTextLength = textLength;
        bestCandidate = candidate;
      }
    }

    // 3. Fallback to body if no container wins
    if (bestCandidate == null || maxTextLength < 200) {
      bestCandidate = document.body ?? document.documentElement;
    }

    if (bestCandidate == null) return '';

    return _elementToMarkdown(bestCandidate, baseUri: baseUri)
        .replaceAll(_multiNewlineRegex, '\n\n')
        .trim();
  }

  static String _resolveUrl(String rawUrl, Uri? baseUri) {
    final cleaned = rawUrl
        .trim()
        .replaceAll('&#038;', '&')
        .replaceAll('&amp;', '&');
    if (cleaned.isEmpty) return '';
    if (baseUri == null) return cleaned;
    try {
      return baseUri.resolve(cleaned).toString();
    } catch (_) {
      return cleaned;
    }
  }

  static String _elementToMarkdown(Element element, {Uri? baseUri}) {
    final buffer = StringBuffer();

    for (final node in element.nodes) {
      if (node.nodeType == Node.TEXT_NODE) {
        final text = node.text?.replaceAll(_whitespaceRegex, ' ') ?? '';
        buffer.write(text);
      } else if (node.nodeType == Node.ELEMENT_NODE) {
        final el = node as Element;
        final tag = el.localName?.toLowerCase() ?? '';

        switch (tag) {
          case 'h1':
            final heading = el.text.trim();
            if (heading.isNotEmpty) buffer.write('\n\n# $heading\n\n');
            break;
          case 'h2':
            final heading = el.text.trim();
            if (heading.isNotEmpty) buffer.write('\n\n## $heading\n\n');
            break;
          case 'h3':
            final heading = el.text.trim();
            if (heading.isNotEmpty) buffer.write('\n\n### $heading\n\n');
            break;
          case 'h4':
          case 'h5':
          case 'h6':
            final heading = el.text.trim();
            if (heading.isNotEmpty) buffer.write('\n\n#### $heading\n\n');
            break;
          case 'p':
            final paragraph = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (paragraph.isNotEmpty) buffer.write('\n\n$paragraph\n\n');
            break;
          case 'blockquote':
            final quote = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (quote.isNotEmpty) {
              final quotedLines = quote
                  .split('\n')
                  .map((line) => '> $line')
                  .join('\n');
              buffer.write('\n\n$quotedLines\n\n');
            }
            break;
          case 'pre':
            final code = el.text.trim();
            if (code.isNotEmpty) buffer.write('\n\n```\n$code\n```\n\n');
            break;
          case 'code':
            final code = el.text.trim();
            if (code.isNotEmpty) buffer.write('`$code`');
            break;
          case 'strong':
          case 'b':
            final inner = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (inner.isNotEmpty) buffer.write(' **$inner** ');
            break;
          case 'em':
          case 'i':
            final inner = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (inner.isNotEmpty) buffer.write(' *$inner* ');
            break;
          case 'a':
            final href = _resolveUrl(el.attributes['href'] ?? '', baseUri);
            final text = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (href.isNotEmpty && text.isNotEmpty) {
              buffer.write(' [$text]($href) ');
            } else {
              buffer.write(text);
            }
            break;
          case 'img':
            final rawSrc =
                el.attributes['src'] ??
                el.attributes['data-src'] ??
                el.attributes['data-lazy-src'] ??
                '';
            final src = _resolveUrl(rawSrc, baseUri);
            final alt = (el.attributes['alt'] ?? 'Article Image')
                .replaceAll('[', '')
                .replaceAll(']', '')
                .trim();
            if (src.isNotEmpty && !src.startsWith('data:')) {
              buffer.write('\n\n![$alt]($src)\n\n');
            }
            break;
          case 'ul':
            buffer.write('\n\n');
            for (final child in el.children) {
              if (child.localName?.toLowerCase() == 'li') {
                final item = _elementToMarkdown(child, baseUri: baseUri).trim();
                if (item.isNotEmpty) buffer.write('* $item\n');
              }
            }
            buffer.write('\n');
            break;
          case 'ol':
            buffer.write('\n\n');
            int index = 1;
            for (final child in el.children) {
              if (child.localName?.toLowerCase() == 'li') {
                final item = _elementToMarkdown(child, baseUri: baseUri).trim();
                if (item.isNotEmpty) {
                  buffer.write('$index. $item\n');
                  index++;
                }
              }
            }
            buffer.write('\n');
            break;
          case 'br':
            buffer.write('\n');
            break;
          default:
            buffer.write(_elementToMarkdown(el, baseUri: baseUri));
            break;
        }
      }
    }

    return buffer.toString();
  }
}