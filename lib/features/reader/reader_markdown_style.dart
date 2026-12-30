import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../core/theme.dart';

/// Builds a calm, editorial [MarkdownStyleSheet] respecting the user's chosen
/// typography theme, reading text size, and line spacing across both Feed
/// Contents View and Web Reader View.
MarkdownStyleSheet buildReaderMarkdownStyleSheet(
  ThemeData theme, {
  required TypographyTheme typoTheme,
  required ReaderTextSize textSize,
  required ReaderLineSpacing lineSpacing,
}) {
  final colorScheme = theme.colorScheme;
  final baseSize = textSize.fontSize;
  final bodyHeight = lineSpacing.height;
  final letterSpacing = typoTheme.bodyLetterSpacing;

  final baseBody =
      theme.textTheme.bodyLarge?.copyWith(
        fontSize: baseSize,
        height: bodyHeight,
        letterSpacing: letterSpacing,
        color: colorScheme.onSurface,
      ) ??
      TextStyle(
        fontSize: baseSize,
        height: bodyHeight,
        letterSpacing: letterSpacing,
        color: colorScheme.onSurface,
      );

  return MarkdownStyleSheet.fromTheme(theme).copyWith(
    p: baseBody,
    pPadding: const EdgeInsets.only(bottom: 14),
    a: TextStyle(
      color: colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: colorScheme.primary.withValues(alpha: 0.6),
    ),
    h1: theme.textTheme.headlineMedium?.copyWith(
      fontSize: baseSize + 7,
      fontWeight: FontWeight.w700,
      height: 1.25,
      color: colorScheme.onSurface,
    ),
    h1Padding: const EdgeInsets.only(top: 22, bottom: 10),
    h2: theme.textTheme.headlineSmall?.copyWith(
      fontSize: baseSize + 4.5,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: colorScheme.onSurface,
    ),
    h2Padding: const EdgeInsets.only(top: 20, bottom: 8),
    h3: theme.textTheme.titleLarge?.copyWith(
      fontSize: baseSize + 2.5,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: colorScheme.onSurface,
    ),
    h3Padding: const EdgeInsets.only(top: 16, bottom: 6),
    h4: theme.textTheme.titleMedium?.copyWith(
      fontSize: baseSize + 1,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: colorScheme.onSurface,
    ),
    blockquote: baseBody.copyWith(
      fontStyle: FontStyle.italic,
      color: colorScheme.onSurfaceVariant,
    ),
    blockquotePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    blockquoteDecoration: BoxDecoration(
      color: colorScheme.surfaceContainerLow,
      border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(6),
        bottomRight: Radius.circular(6),
      ),
    ),
    code: TextStyle(
      fontFamily: 'monospace',
      fontSize: baseSize - 2,
      color: colorScheme.onSurface,
      backgroundColor: colorScheme.surfaceContainerLow,
    ),
    codeblockPadding: const EdgeInsets.all(14),
    codeblockDecoration: BoxDecoration(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: colorScheme.outlineVariant),
    ),
    listBullet: baseBody.copyWith(color: colorScheme.primary),
    listIndent: 22,
    horizontalRuleDecoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: colorScheme.outlineVariant, width: 1),
      ),
    ),
  );
}
