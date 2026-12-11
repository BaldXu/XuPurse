import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:xupurse/core/brand/brand_registry.dart';
import 'package:xupurse/ui/pages/account_form_page.dart';
import 'package:xupurse/ui/pages/brand_icon_gallery_page.dart';
import 'package:xupurse/ui/widgets/app_icon.dart';

void main() {
  test('品牌注册表：id 唯一、ref 可解析', () {
    final ids = <String>{};
    for (final b in brandIconList) {
      expect(ids.add(b.id), isTrue, reason: '重复 id: ${b.id}');
      expect(brandIconOf(b.ref)?.id, b.id);
      expect(b.matches(b.label), isTrue, reason: '${b.id} 搜不到自己的中文名');
    }
    expect(brandIconOf('restaurant'), isNull);
    expect(brandIconOf(null), isNull);
  });

  group('按账户名模糊匹配品牌', () {
    test('中文精确 / 带后缀都能命中', () {
      expect(suggestBrandIcons('支付宝').first.id, 'alipay');
      expect(suggestBrandIcons('支付宝余额').first.id, 'alipay');
      expect(suggestBrandIcons('微信零钱').first.id, 'wechat');
      expect(suggestBrandIcons('美团外卖').first.id, 'meituan');
      expect(suggestBrandIcons('星巴克').first.id, 'starbucks');
    });

    test('拼音 / 英文名命中', () {
      expect(suggestBrandIcons('zfb').first.id, 'alipay');
      expect(suggestBrandIcons('Alipay VIP').first.id, 'alipay');
      expect(suggestBrandIcons('chatgpt').first.id, 'openai');
    });

    test('银行 / 券商也能命中', () {
      expect(suggestBrandIcons('招商银行').first.id, 'cmb');
      expect(suggestBrandIcons('招行信用卡').first.id, 'cmb');
      expect(suggestBrandIcons('工行').first.id, 'icbc');
    });

    test('无收录品牌返回空，不硬凑', () {
      expect(suggestBrandIcons('某某小卖部'), isEmpty);
      expect(suggestBrandIcons(''), isEmpty);
      expect(suggestBrandIcons('   '), isEmpty);
    });
  });

  testWidgets('品牌图标库页面可渲染，AppIcon 能路由 brand: 前缀', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: BrandIconGalleryPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('品牌图标库'), findsOneWidget);
    expect(find.text('支付宝'), findsOneWidget);
    expect(find.text('美团'), findsOneWidget);

    // brand: 引用经 AppIcon 渲染时不应退化成兜底书签图标。
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: AppIcon(name: 'brand:alipay'))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('新建账户页：输入名称自动匹配品牌图标', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AccountFormPage())),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('新建账户'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '支付宝');
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('已按名称匹配'), findsOneWidget);
    expect(find.textContaining('支付宝'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
