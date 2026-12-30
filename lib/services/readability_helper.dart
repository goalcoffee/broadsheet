import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

class ReadabilityHelper {
  /// Extracts clean content and converts structural HTML tags into Markdown.
  static String extractCleanMarkdown(String htmlString) {
    final document = html_parser.parse(htmlString);

    // 1. Remove clutter nodes
    document.querySelectorAll(
      'nav, footer, header, aside, script, style, .ads, .sidebar, .cookie-banner, .social-share, .comments',
    ).forEach((node) => node.remove());

    // 2. Query semantic content containers
    final candidates = document.querySelectorAll(
      'article, main, .post-content, .entry-content, .article-body, div[itemprop="articleBody"]',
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

    return _elementToMarkdown(bestCandidate)
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static String _elementToMarkdown(Element element) {
    final buffer = StringBuffer();

    for (final node in element.nodes) {
      if (node.nodeType == Node.TEXT_NODE) {
        final text = node.text?.replaceAll(RegExp(r'\s+'), ' ') ?? '';
        buffer.write(text);
      } else if (node.nodeType == Node.ELEMENT_NODE) {
        final el = node as Element;
        final tag = el.localName?.toLowerCase() ?? '';

        switch (tag) {
          case 'h1':
            buffer.write('\n\n# ${el.text.trim()}\n\n');
            break;
          case 'h2':
            buffer.write('\n\n## ${el.text.trim()}\n\n');
            break;
          case 'h3':
            buffer.write('\n\n### ${el.text.trim()}\n\n');
            break;
          case 'h4':
          case 'h5':
          case 'h6':
            buffer.write('\n\n#### ${el.text.trim()}\n\n');
            break;
          case 'p':
            buffer.write('\n\n${_elementToMarkdown(el).trim()}\n\n');
            break;
          case 'strong':
          case 'b':
            buffer.write(' **${_elementToMarkdown(el).trim()}** ');
            break;
          case 'em':
          case 'i':
            buffer.write(' *${_elementToMarkdown(el).trim()}* ');
            break;
          case 'a':
            final href = el.attributes['href'] ?? '';
            final text = _elementToMarkdown(el).trim();
            if (href.isNotEmpty && text.isNotEmpty) {
              buffer.write(' [$text]($href) ');
            } else {
              buffer.write(text);
            }
            break;
          case 'img':
            final src = el.attributes['src'] ?? el.attributes['data-src'] ?? '';
            final alt = el.attributes['alt'] ?? 'Article Image';
            if (src.isNotEmpty) {
              buffer.write('\n\n![$alt]($src)\n\n');
            }
            break;
          case 'ul':
          case 'ol':
            buffer.write('\n\n');
            for (final child in el.children) {
              if (child.localName?.toLowerCase() == 'li') {
                buffer.write('* ${_elementToMarkdown(child).trim()}\n');
              }
            }
            buffer.write('\n');
            break;
          case 'br':
            buffer.write('\n');
            break;
          default:
            buffer.write(_elementToMarkdown(el));
            break;
        }
      }
    }

    return buffer.toString();
  }
}