import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';

class PrivacyPolicyPage extends StatelessWidget {
  final bool isEnglish;

  const PrivacyPolicyPage({super.key, required this.isEnglish});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final assetPath = isEnglish
        ? 'assets/privacy/privacy_policy_en.md'
        : 'assets/privacy/privacy_policy_pt.md';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicyTitle)),
      body: SafeArea(
        child: FutureBuilder<String>(
          future: rootBundle.loadString(assetPath),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.privacyPolicyLoadError),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: _buildPolicyBlocks(
                context,
                snapshot.data!,
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildPolicyBlocks(BuildContext context, String markdown) {
    final theme = Theme.of(context);
    final blocks = <Widget>[];
    final paragraph = StringBuffer();

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SelectableText.rich(
            TextSpan(
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              children: _inlineSpans(
                paragraph.toString().trim(),
                theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ),
        ),
      );
      paragraph.clear();
    }

    for (final line in markdown.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        flushParagraph();
      } else if (trimmed.startsWith('#')) {
        flushParagraph();
        final headingLevel = trimmed.indexOf(' ');
        if (headingLevel <= 0) {
          paragraph.writeln(trimmed);
          continue;
        }
        final heading = trimmed.substring(headingLevel + 1);
        blocks.add(
          Padding(
            padding: EdgeInsets.only(
              top: headingLevel == 1 ? 0 : 12,
              bottom: 8,
            ),
            child: SelectableText(
              heading,
              style: headingLevel == 1
                  ? theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)
                  : theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        );
      } else if (trimmed.startsWith('- ')) {
        flushParagraph();
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 10),
                  child: Icon(Icons.circle, size: 6),
                ),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                      children: _inlineSpans(
                        trimmed.substring(2),
                        theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        paragraph.writeln(trimmed);
      }
    }
    flushParagraph();
    return blocks;
  }

  List<InlineSpan> _inlineSpans(String text, TextStyle? baseStyle) {
    final spans = <InlineSpan>[];
    final boldPattern = RegExp(r'\*\*(.+?)\*\*');
    var cursor = 0;

    for (final match in boldPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }
}
