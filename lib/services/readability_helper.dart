import 'dart:convert';
import 'dart:math' as math;

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

class ReadabilityHelper {
  static final RegExp _multiNewlineRegex = RegExp(r'\n{3,}');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');
  static final RegExp _positiveHints = RegExp(
    r'article|body|content|entry|main|page|post|story|text|blog|markdown|prose',
    caseSensitive: false,
  );
  static final RegExp _negativeHints = RegExp(
    r'banner|combx|comment|community|consent|cookie|disqus|extra|foot|footer|'
    r'header|legend|menu|modal|nav|newsletter|outbrain|pager|paywall|popup|'
    r'promo|related|remark|rss|share|shoutbox|sidebar|social|sponsor|subscribe|'
    r'taboola|tags|tool|widget',
    caseSensitive: false,
  );
  static final RegExp _jsBlockWallHints = RegExp(
    r'enable javascript|javascript is required|javascript must be enabled|'
    r'checking your browser|just a moment|please verify you are a human|'
    r'access denied|attention required! \| cloudflare|pardon our interruption',
    caseSensitive: false,
  );

  static const Set<String> _articleSchemaTypes = {
    'Article',
    'NewsArticle',
    'BlogPosting',
    'ReportageNewsArticle',
    'AnalysisNewsArticle',
    'OpinionNewsArticle',
    'BackgroundNewsArticle',
    'ReviewNewsArticle',
    'TechArticle',
  };

  /// Returns an absolute `<link rel="amphtml">` URL if declared in [htmlString].
  static String? extractAmpUrl(String htmlString, {Uri? baseUri}) {
    if (htmlString.isEmpty) return null;
    final document = html_parser.parse(htmlString);
    final ampLink = document.querySelector('link[rel="amphtml"][href]');
    final rawHref = ampLink?.attributes['href']?.trim() ?? '';
    if (rawHref.isEmpty) return null;
    final resolved = _resolveUrl(rawHref, baseUri);
    final uri = Uri.tryParse(resolved);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      return resolved;
    }
    return null;
  }

  /// Checks whether [markdown] looks like genuine article prose rather than an
  /// empty JS shell or anti-bot/cookie wall stub.
  static bool isSubstantialArticle(String markdown) {
    final trimmed = markdown.trim();
    if (trimmed.length < 180) return false;
    final sample = trimmed.length > 600 ? trimmed.substring(0, 600) : trimmed;
    if (trimmed.length < 600 && _jsBlockWallHints.hasMatch(sample)) {
      return false;
    }
    return true;
  }

  /// Converts an already-extracted HTML fragment (such as output from Mozilla
  /// `Readability.js`) directly into clean Markdown without stripping document
  /// structure again.
  static String convertHtmlFragmentToMarkdown(
    String htmlFragment, {
    Uri? baseUri,
  }) {
    if (htmlFragment.trim().isEmpty) return '';
    final fragment = html_parser.parseFragment(htmlFragment);
    final wrapper = Element.tag('div');
    for (final node in List<Node>.from(fragment.nodes)) {
      wrapper.append(node);
    }
    return _elementToMarkdown(wrapper, baseUri: baseUri)
        .replaceAll(_multiNewlineRegex, '\n\n')
        .trim();
  }

  /// Extracts clean content and converts structural HTML tags into Markdown.
  ///
  /// Uses JSON-LD `articleBody` extraction alongside Mozilla Readability–style
  /// DOM paragraph/link-density scoring. When [baseUri] is provided, relative
  /// `href` and `img src` URLs are resolved against it so links and images
  /// render reliably in Reader mode.
  static String extractCleanMarkdown(String htmlString, {Uri? baseUri}) {
    final document = html_parser.parse(htmlString);

    // 0. Harvest JSON-LD articleBody before removing <script> nodes.
    final jsonLdMarkdown = _extractJsonLdMarkdown(document);

    // 1. Unwrap <noscript> blocks that hold lazy-loaded <img> tags.
    for (final noscript in document.querySelectorAll('noscript')) {
      final inner = noscript.text.trim();
      if (inner.contains('<img')) {
        final parsed = html_parser.parseFragment(inner);
        final img = parsed.querySelector('img');
        if (img != null && noscript.parent != null) {
          noscript.replaceWith(img);
          continue;
        }
      }
      noscript.remove();
    }

    // 2. Remove clutter nodes.
    document
        .querySelectorAll(
          'nav, footer, header, aside, script, style, iframe, form, '
          'svg, button, dialog, template, '
          '.ads, .ad, .advertisement, .sidebar, .cookie-banner, '
          '.social-share, .comments, .related-articles, .newsletter, '
          '[role="navigation"], [role="banner"], [role="complementary"], '
          '[role="contentinfo"], [role="dialog"], [aria-hidden="true"]',
        )
        .forEach((node) => node.remove());

    // 3. Score semantic & block content containers (Mozilla Readability style).
    final bestCandidate = _selectBestContentContainer(document);

    String domMarkdown = '';
    if (bestCandidate != null) {
      domMarkdown = _elementToMarkdown(bestCandidate, baseUri: baseUri)
          .replaceAll(_multiNewlineRegex, '\n\n')
          .trim();
    }

    // Prefer DOM extraction when substantial (keeps headings, links, images);
    // fall back to JSON-LD articleBody when DOM is thin/JS-hydrated.
    if (isSubstantialArticle(domMarkdown)) {
      return domMarkdown;
    }
    if (jsonLdMarkdown.isNotEmpty &&
        jsonLdMarkdown.length > domMarkdown.length) {
      return jsonLdMarkdown;
    }
    return domMarkdown;
  }

  static Element? _selectBestContentContainer(Document document) {
    final candidates = document.querySelectorAll(
      'article, main, section, div, '
      '.post-content, .entry-content, .article-body, .story-body, '
      '[itemprop="articleBody"]',
    );

    Element? bestCandidate;
    double bestScore = 0;

    for (final candidate in candidates) {
      final rawText = candidate.text.trim();
      if (rawText.length < 180) continue;

      final tag = candidate.localName?.toLowerCase() ?? '';
      final classAndId =
          '${candidate.className} ${candidate.id} ${candidate.attributes['itemprop'] ?? ''}';

      double score = 0;
      if (tag == 'article' ||
          candidate.attributes['itemprop'] == 'articleBody') {
        score += 30;
      } else if (tag == 'main') {
        score += 18;
      } else if (tag == 'section') {
        score += 6;
      }

      if (_positiveHints.hasMatch(classAndId)) score += 20;
      if (_negativeHints.hasMatch(classAndId)) score -= 30;

      // Score paragraphs inside this container.
      final paragraphs = candidate.querySelectorAll('p');
      double paragraphScore = 0;
      int totalParagraphChars = 0;
      for (final p in paragraphs) {
        final pText = p.text.trim();
        if (pText.length < 25) continue;
        totalParagraphChars += pText.length;
        final commas = ','.allMatches(pText).length;
        paragraphScore += 1 + commas + math.min(pText.length / 100.0, 3.0);
      }

      // If no <p> tags exist (e.g. div-based articles), use raw text length modestly.
      if (paragraphScore == 0 && rawText.length >= 250) {
        paragraphScore = math.min(rawText.length / 160.0, 12.0);
      }

      score += paragraphScore * 3.0;

      // Penalize high link density (nav menus, tag clouds, related link lists).
      final linkTextLength = candidate
          .querySelectorAll('a')
          .fold<int>(0, (sum, a) => sum + a.text.trim().length);
      final linkDensity = rawText.isEmpty
          ? 1.0
          : (linkTextLength / rawText.length).clamp(0.0, 1.0);
      score *= (1.0 - linkDensity);

      // Mild preference for tighter containers over huge wrapper <div>s when
      // both contain the same paragraphs.
      if (totalParagraphChars > 0 && rawText.length > totalParagraphChars * 2.5) {
        score *= 0.75;
      }

      if (score > bestScore) {
        bestScore = score;
        bestCandidate = candidate;
      }
    }

    if (bestCandidate != null && bestCandidate.text.trim().length >= 180) {
      return bestCandidate;
    }

    return document.body ?? document.documentElement;
  }

  static String _extractJsonLdMarkdown(Document document) {
    final scripts = document.querySelectorAll(
      'script[type="application/ld+json"]',
    );
    String bestBody = '';

    void inspectNode(dynamic node) {
      if (node is List) {
        for (final item in node) {
          inspectNode(item);
        }
        return;
      }
      if (node is! Map) return;

      final rawType = node['@type'];
      final types = <String>[
        if (rawType is String) rawType,
        if (rawType is List) ...rawType.whereType<String>(),
      ];

      final isArticle = types.any(_articleSchemaTypes.contains);
      if (isArticle) {
        final rawBody = node['articleBody'];
        if (rawBody is String) {
          final cleaned = rawBody.trim();
          if (cleaned.length > bestBody.length) {
            bestBody = cleaned;
          }
        }
      }

      final graph = node['@graph'];
      if (graph != null) inspectNode(graph);
      final mainEntity = node['mainEntity'];
      if (mainEntity != null) inspectNode(mainEntity);
    }

    for (final script in scripts) {
      final raw = script.text.trim();
      if (raw.isEmpty) continue;
      try {
        inspectNode(jsonDecode(raw));
      } catch (_) {
        // Ignore malformed publisher JSON-LD blocks.
      }
    }

    if (bestBody.length < 200) return '';

    // Normalize line breaks into clean Markdown paragraphs.
    final normalized = bestBody
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split(RegExp(r'\n+'))
        .map((line) => line.replaceAll(_whitespaceRegex, ' ').trim())
        .where((line) => line.isNotEmpty)
        .join('\n\n');

    return normalized;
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

  static String _pickBestSrcFromSrcset(String? srcset) {
    if (srcset == null || srcset.trim().isEmpty) return '';
    String bestUrl = '';
    int bestWidth = -1;

    for (final candidate in srcset.split(',')) {
      final parts = candidate.trim().split(RegExp(r'\s+'));
      if (parts.isEmpty || parts.first.isEmpty) continue;
      final url = parts.first;
      int width = 0;
      if (parts.length > 1) {
        final descriptor = parts[1].toLowerCase();
        if (descriptor.endsWith('w')) {
          width = int.tryParse(descriptor.substring(0, descriptor.length - 1)) ?? 0;
        } else if (descriptor.endsWith('x')) {
          final density =
              double.tryParse(descriptor.substring(0, descriptor.length - 1)) ??
              1.0;
          width = (density * 800).round();
        }
      }
      if (bestUrl.isEmpty || width > bestWidth) {
        bestUrl = url;
        bestWidth = width;
      }
    }
    return bestUrl;
  }

  static String _extractImageUrl(Element el, Uri? baseUri) {
    final candidates = [
      el.attributes['src'],
      el.attributes['data-src'],
      el.attributes['data-lazy-src'],
      el.attributes['data-original'],
      _pickBestSrcFromSrcset(el.attributes['srcset']),
      _pickBestSrcFromSrcset(el.attributes['data-srcset']),
    ];

    for (final raw in candidates) {
      if (raw == null || raw.trim().isEmpty) continue;
      final trimmed = raw.trim();
      if (trimmed.startsWith('data:')) continue;
      return _resolveUrl(trimmed, baseUri);
    }
    return '';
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
          case 'picture':
            final img = el.querySelector('img');
            String src = img != null ? _extractImageUrl(img, baseUri) : '';
            if (src.isEmpty) {
              for (final source in el.querySelectorAll('source')) {
                final candidate = _pickBestSrcFromSrcset(
                  source.attributes['srcset'],
                );
                if (candidate.isNotEmpty) {
                  src = _resolveUrl(candidate, baseUri);
                  break;
                }
              }
            }
            final alt = (img?.attributes['alt'] ?? 'Article Image')
                .replaceAll('[', '')
                .replaceAll(']', '')
                .trim();
            if (src.isNotEmpty && !src.startsWith('data:')) {
              buffer.write('\n\n![$alt]($src)\n\n');
            }
            break;
          case 'figure':
            final inner = _elementToMarkdown(el, baseUri: baseUri).trim();
            if (inner.isNotEmpty) buffer.write('\n\n$inner\n\n');
            break;
          case 'figcaption':
            final caption = el.text.replaceAll(_whitespaceRegex, ' ').trim();
            if (caption.isNotEmpty) buffer.write('\n\n*$caption*\n\n');
            break;
          case 'img':
            final src = _extractImageUrl(el, baseUri);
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