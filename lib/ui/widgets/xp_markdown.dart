import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';

/// 轻量 Markdown 渲染：只覆盖 GitHub Release 正文会用到的结构。
///
/// 块级：`#`~`####` 标题、`-`/`*`/`+` 无序列表（按缩进分层）、`1.` 有序列表、
/// `---` 分隔线、`|` 表格、`>` 引用、普通段落；行内：`**粗体**`、`*斜体*`、
/// `` `代码` ``、`~~删除线~~`、`[文字](链接)`（只上样式不跳转）、
/// `![替代文字](图片)`（显示替代文字）。
///
/// 不追求完整 GFM：图片、HTML、嵌套引用不渲染。展示 Release notes 足够；
/// 以后需要完整语法时，可整体替换成 flutter_markdown。
class XpMarkdown extends StatelessWidget {
  const XpMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final blocks = _parse(data);
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          _buildBlock(context, blocks[i]),
          if (i != blocks.length - 1) const SizedBox(height: XpSpacing.s),
        ],
      ],
    );
  }

  // ── 块级渲染 ──────────────────────────────────────────────────────────

  Widget _buildBlock(BuildContext context, _MdBlock block) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    switch (block) {
      case _Heading(:final level, :final text):
        final style = switch (level) {
          1 => textTheme.titleLarge,
          2 => textTheme.titleMedium,
          3 => textTheme.titleSmall,
          _ => textTheme.bodyLarge,
        }?.copyWith(fontWeight: FontWeight.w700);
        return Text.rich(
          TextSpan(children: _spans(context, text)),
          style: style,
        );

      case _Paragraph(:final text):
        final style = textTheme.bodyMedium?.copyWith(
          height: 1.5,
          color: scheme.onSurface,
        );
        return Text.rich(
          TextSpan(children: _spans(context, text)),
          style: style,
        );

      case _Rule():
        return Divider(
          height: 1,
          thickness: 1,
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        );

      case _Quote(:final text):
        final style = textTheme.bodySmall?.copyWith(
          height: 1.5,
          color: scheme.onSurfaceVariant,
        );
        return Container(
          padding: const EdgeInsets.only(left: XpSpacing.s),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: scheme.outlineVariant,
                width: 2,
              ),
            ),
          ),
          child: Text.rich(
            TextSpan(children: _spans(context, text)),
            style: style,
          ),
        );

      case _Bullet(:final indent, :final marker, :final text):
        final style = textTheme.bodyMedium?.copyWith(
          height: 1.5,
          color: scheme.onSurface,
        );
        return Padding(
          padding: EdgeInsets.only(left: indent * 16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  marker,
                  style: style?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: XpSpacing.s),
              Expanded(
                child: Text.rich(
                  TextSpan(children: _spans(context, text)),
                  style: style,
                ),
              ),
            ],
          ),
        );

      case _Table(:final rows):
        return _buildTable(context, rows);
    }
  }

  Widget _buildTable(BuildContext context, List<List<String>> rows) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyStyle = theme.textTheme.bodySmall?.copyWith(height: 1.35);
    final headerStyle = bodyStyle?.copyWith(fontWeight: FontWeight.w600);
    final columns = rows.fold<int>(
      0,
      (max, row) => row.length > max ? row.length : max,
    );
    final borderColor = scheme.outlineVariant.withValues(alpha: 0.5);

    return Table(
      border: TableBorder.all(color: borderColor, width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: {
        for (var i = 0; i < columns; i++)
          i: FlexColumnWidth(i == 0 ? 1.2 : 1),
      },
      children: [
        for (var r = 0; r < rows.length; r++)
          TableRow(
            decoration: r == 0
                ? BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                  )
                : null,
            children: [
              for (var c = 0; c < columns; c++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: XpSpacing.s,
                    vertical: XpSpacing.xs,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: _spans(
                        context,
                        c < rows[r].length ? rows[r][c] : '',
                      ),
                    ),
                    style: r == 0 ? headerStyle : bodyStyle,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  // ── 解析 ──────────────────────────────────────────────────────────────

  static final _headingRe = RegExp(r'^(#{1,4})\s+(.*)$');
  static final _bulletRe = RegExp(r'^(\s*)([-*+])\s+(.*)$');
  static final _orderedRe = RegExp(r'^(\s*)(\d{1,3})[.)]\s+(.*)$');
  static final _ruleRe = RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$');
  static final _tableRe = RegExp(r'^\s*\|.*\|\s*$');
  static final _quoteRe = RegExp(r'^\s*>\s?(.*)$');

  List<_MdBlock> _parse(String raw) {
    final lines = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');
    final blocks = <_MdBlock>[];
    var i = 0;

    while (i < lines.length) {
      final line = lines[i];
      if (line.trim().isEmpty) {
        i++;
        continue;
      }

      // 表格：连续的 | ... | 行，第二行的 |---| 分隔行跳过。
      if (_tableRe.hasMatch(line)) {
        final rows = <List<String>>[];
        while (i < lines.length && _tableRe.hasMatch(lines[i])) {
          final cells = _splitTableRow(lines[i]);
          final isSeparator =
              cells.isNotEmpty &&
              cells.every(
                (cell) => RegExp(r'^:?-{2,}:?$').hasMatch(cell),
              );
          if (!isSeparator) rows.add(cells);
          i++;
        }
        if (rows.isNotEmpty) blocks.add(_Table(rows));
        continue;
      }

      if (_ruleRe.hasMatch(line)) {
        blocks.add(const _Rule());
        i++;
        continue;
      }

      final heading = _headingRe.firstMatch(line);
      if (heading != null) {
        blocks.add(
          _Heading(heading.group(1)!.length, heading.group(2)!.trim()),
        );
        i++;
        continue;
      }

      final quote = _quoteRe.firstMatch(line);
      if (quote != null) {
        final parts = <String>[quote.group(1)!.trim()];
        i++;
        while (i < lines.length) {
          final next = _quoteRe.firstMatch(lines[i]);
          if (next == null) break;
          parts.add(next.group(1)!.trim());
          i++;
        }
        blocks.add(_Quote(_joinSoft(parts)));
        continue;
      }

      final bullet = _bulletRe.firstMatch(line);
      if (bullet != null) {
        blocks.add(
          _Bullet(
            _indentLevel(bullet.group(1)!),
            '•',
            bullet.group(3)!.trim(),
          ),
        );
        i++;
        continue;
      }

      final ordered = _orderedRe.firstMatch(line);
      if (ordered != null) {
        blocks.add(
          _Bullet(
            _indentLevel(ordered.group(1)!),
            '${ordered.group(2)}.',
            ordered.group(3)!.trim(),
          ),
        );
        i++;
        continue;
      }

      // 段落：吃到空行或下一个块标记为止。
      final paragraph = <String>[line.trim()];
      i++;
      while (i < lines.length) {
        final next = lines[i];
        if (next.trim().isEmpty) break;
        if (_headingRe.hasMatch(next) ||
            _bulletRe.hasMatch(next) ||
            _orderedRe.hasMatch(next) ||
            _ruleRe.hasMatch(next) ||
            _tableRe.hasMatch(next) ||
            _quoteRe.hasMatch(next)) {
          break;
        }
        paragraph.add(next.trim());
        i++;
      }
      blocks.add(_Paragraph(_joinSoft(paragraph)));
    }

    return blocks;
  }

  /// 缩进层级：两空格一层，最多 3 层（再深的按 3 层缩进显示）。
  int _indentLevel(String leadingSpaces) {
    final width = leadingSpaces.replaceAll('\t', '  ').length;
    final level = width ~/ 2;
    return level > 3 ? 3 : level;
  }

  List<String> _splitTableRow(String line) {
    var s = line.trim();
    if (s.startsWith('|')) s = s.substring(1);
    if (s.endsWith('|')) s = s.substring(0, s.length - 1);
    return s.split('|').map((cell) => cell.trim()).toList();
  }

  /// 软换行合并：中文行尾直接拼接（不插空格），英文行尾补一个空格。
  String _joinSoft(List<String> lines) {
    final out = StringBuffer();
    for (final line in lines) {
      if (out.isEmpty) {
        out.write(line);
        continue;
      }
      final prev = out.toString();
      final lastRune = prev.isEmpty ? 0 : prev.runes.last;
      final joinsWithoutSpace =
          (lastRune >= 0x2E80 && lastRune <= 0x9FFF) || // CJK 字符 / 部首
          (lastRune >= 0x3000 && lastRune <= 0x303F) || // CJK 标点
          (lastRune >= 0xFF00 && lastRune <= 0xFFEF); // 全角符号
      if (!joinsWithoutSpace) out.write(' ');
      out.write(line);
    }
    return out.toString();
  }

  // ── 行内样式 ──────────────────────────────────────────────────────────

  List<InlineSpan> _spans(BuildContext context, String text) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const bold = TextStyle(fontWeight: FontWeight.w700);
    const italic = TextStyle(fontStyle: FontStyle.italic);
    const strike = TextStyle(decoration: TextDecoration.lineThrough);
    final code = TextStyle(
      fontFamily: 'monospace',
      backgroundColor: scheme.surfaceContainerHighest,
      color: scheme.onSurface,
    );
    final link = TextStyle(
      color: scheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: scheme.primary,
    );

    final spans = <InlineSpan>[];
    final plain = StringBuffer();

    void flush() {
      if (plain.isEmpty) return;
      spans.add(TextSpan(text: plain.toString()));
      plain.clear();
    }

    var i = 0;
    while (i < text.length) {
      // **粗体**
      if (text.startsWith('**', i)) {
        final end = text.indexOf('**', i + 2);
        if (end > i + 2) {
          flush();
          spans.add(
            TextSpan(text: text.substring(i + 2, end), style: bold),
          );
          i = end + 2;
          continue;
        }
      }
      // `行内代码`
      if (text[i] == '`') {
        final end = text.indexOf('`', i + 1);
        if (end > i + 1) {
          flush();
          spans.add(
            TextSpan(text: text.substring(i + 1, end), style: code),
          );
          i = end + 1;
          continue;
        }
      }
      // ~~删除线~~
      if (text.startsWith('~~', i)) {
        final end = text.indexOf('~~', i + 2);
        if (end > i + 2) {
          flush();
          spans.add(
            TextSpan(text: text.substring(i + 2, end), style: strike),
          );
          i = end + 2;
          continue;
        }
      }
      // ![替代文字](图片地址)：只显示替代文字
      if (text.startsWith('![', i)) {
        final end = text.indexOf('](', i + 2);
        final close = end >= 0 ? text.indexOf(')', end + 2) : -1;
        if (end > i && close > end) {
          flush();
          final alt = text.substring(i + 2, end);
          if (alt.isNotEmpty) {
            spans.add(TextSpan(text: alt, style: italic));
          }
          i = close + 1;
          continue;
        }
      }
      // [文字](链接)：只上样式，不跳转
      if (text[i] == '[') {
        final end = text.indexOf('](', i + 1);
        final close = end >= 0 ? text.indexOf(')', end + 2) : -1;
        if (end > i && close > end) {
          flush();
          spans.add(
            TextSpan(text: text.substring(i + 1, end), style: link),
          );
          i = close + 1;
          continue;
        }
      }
      // *斜体*
      if (text[i] == '*') {
        final end = text.indexOf('*', i + 1);
        if (end > i + 1) {
          flush();
          spans.add(
            TextSpan(text: text.substring(i + 1, end), style: italic),
          );
          i = end + 1;
          continue;
        }
      }

      plain.write(text[i]);
      i++;
    }
    flush();
    return spans;
  }
}

// ── 块模型 ────────────────────────────────────────────────────────────────

sealed class _MdBlock {
  const _MdBlock();
}

class _Heading extends _MdBlock {
  const _Heading(this.level, this.text);

  final int level;
  final String text;
}

class _Paragraph extends _MdBlock {
  const _Paragraph(this.text);

  final String text;
}

class _Bullet extends _MdBlock {
  const _Bullet(this.indent, this.marker, this.text);

  final int indent;
  final String marker;
  final String text;
}

class _Rule extends _MdBlock {
  const _Rule();
}

class _Table extends _MdBlock {
  const _Table(this.rows);

  /// 第一行为表头；各行列数可能不一致，渲染时按最大列数补齐。
  final List<List<String>> rows;
}

class _Quote extends _MdBlock {
  const _Quote(this.text);

  final String text;
}
