import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/ui/pages/page_registry.dart';

void main() {
  test('lib/ui/pages 下的页面类都已登记或说明排除原因', () {
    final pageClasses = <String, String>{};
    final pageDir = Directory('lib/ui/pages');
    for (final entity in pageDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final text = entity.readAsStringSync();
      for (final match in RegExp(
        r'^(?:abstract\s+|base\s+|final\s+|sealed\s+)?class\s+([A-Z]\w*Page)\b',
        multiLine: true,
      ).allMatches(text)) {
        pageClasses[match.group(1)!] = entity.path;
      }
    }
    expect(pageClasses, isNotEmpty, reason: '没有扫描到页面类，检查工作目录');

    // 只看登记表正文（从列表声明到宫格函数之前），避免 import 语句里的
    // 类名造成"其实没登记也判定已登记"的假阳性；说明页同样只看 helpTopics 正文。
    final registryText = File(
      'lib/ui/pages/page_registry.dart',
    ).readAsStringSync();
    final helpText = File(
      'lib/ui/pages/help/help_topics.dart',
    ).readAsStringSync();
    String bodyOf(String text, String startMarker, String endMarker) {
      final start = text.indexOf(startMarker);
      if (start < 0) return '';
      final end = text.indexOf(endMarker, start + startMarker.length);
      return end < 0 ? text.substring(start) : text.substring(start, end);
    }

    final registeredText = <String>[
      bodyOf(
        registryText,
        'final List<XpPageEntry> xpPageEntries',
        '/// 「我的-功能」宫格用',
      ),
      bodyOf(helpText, 'final List<HelpTopic> helpTopics', '/// 按 id'),
    ].join('\n');
    expect(registeredText.trim(), isNotEmpty, reason: '没有找到登记表正文');
    final unregistered = <String>[];
    for (final name in pageClasses.keys) {
      final mentioned = RegExp('\\b$name\\b').hasMatch(registeredText);
      if (!mentioned && !kPageRegistryExclusions.containsKey(name)) {
        unregistered.add(name);
      }
    }
    unregistered.sort();
    expect(
      unregistered,
      isEmpty,
      reason:
          '以下页面既没有登记进 xpPageEntries，也没有写进 kPageRegistryExclusions：'
          '$unregistered。适合无参直达的登记进 page_registry.dart；需要业务上下文'
          '/编辑状态的写进 kPageRegistryExclusions 并注明原因。',
    );
  });

  test('页面登记的 id 唯一、我的宫格顺序唯一', () {
    final ids = [for (final entry in xpPageEntries) entry.id];
    expect(ids.toSet().length, ids.length, reason: 'xpPageEntries 存在重复 id');

    final mineOrders = <int>[
      for (final entry in xpPageEntries)
        if (entry.mineOrder != null) entry.mineOrder!,
    ];
    expect(
      mineOrders.toSet().length,
      mineOrders.length,
      reason: 'mineOrder 重复',
    );
    expect(xpMineFeaturePages.length, mineOrders.length);
  });

  test('页面搜索：标题、别名、拼音首字母都能命中', () {
    String topId(String query) => xpSearchPages(query, xpPageEntries).first.id;

    expect(topId('页面搜索'), kPageSearchEntryId);
    expect(topId('主题外观'), 'theme');
    expect(topId('ztwg'), 'theme');
    expect(topId('flhb'), 'category-merge');
    expect(
      xpSearchPages('分类', xpPageEntries).map((e) => e.id),
      containsAll(<String>['categories', 'category-merge']),
    );
    expect(xpSearchPages('zzzzzz', xpPageEntries), isEmpty);
    expect(xpSearchPages('  ', xpPageEntries).length, xpPageEntries.length);
  });
}
