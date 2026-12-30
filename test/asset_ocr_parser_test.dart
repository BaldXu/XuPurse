import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/asset_ocr/asset_ocr_parser.dart';
import 'package:xupurse/domain/auto_capture/auto_capture_models.dart';

void main() {
  CaptureNode n(String text, int left, int top, int right, int bottom) {
    return CaptureNode(
      text: text,
      className: 'ocr',
      left: left,
      top: top,
      right: right,
      bottom: bottom,
    );
  }

  /// 近似用户那张支付宝资产页的 OCR 行（两处余额宝、收益、百分比、份数等干扰）。
  List<CaptureNode> alipayAssetPage() {
    return [
      n('我的资产（元）', 20, 200, 180, 226),
      n('99,039.60', 20, 232, 180, 264),
      n('余额宝-可用', 20, 300, 130, 322),
      n('79,394.25', 20, 330, 170, 360),
      n('+1.76', 178, 332, 230, 358),
      n('余额宝-攒着', 250, 300, 350, 322),
      n('最高7日年化', 250, 326, 360, 346),
      n('1.1390%', 250, 352, 330, 374),
      n('余额及其他', 450, 300, 550, 322),
      n('0.00', 450, 330, 520, 360),
      n('稳健理财', 20, 400, 100, 422),
      n('4.91', 20, 430, 80, 460),
      n('进阶-偏股', 250, 400, 330, 422),
      n('19,595.71', 250, 430, 400, 460),
      n('-40.68', 410, 432, 470, 458),
      n('进阶-黄金', 450, 400, 550, 422),
      n('44.73', 450, 430, 510, 460),
      n('+0.14', 518, 432, 570, 458),
      n('理财资产', 20, 560, 120, 584),
      n('余额', 20, 610, 80, 632),
      n('0.00', 20, 640, 90, 670),
      n('余额宝', 250, 610, 310, 632),
      n('79,394.25', 250, 640, 400, 670),
      n('+1.76', 408, 642, 460, 668),
      n('基金', 250, 700, 310, 722),
      n('19,645.35', 250, 730, 400, 760),
      n('-40.54', 408, 732, 470, 758),
      n('你持有11只基金', 20, 800, 200, 822),
      n('家庭保障 3 份', 20, 840, 160, 862),
      n('54', 20, 20, 60, 44),
      n('269 KB/s', 80, 20, 150, 44),
    ];
  }

  group('AssetOcrParser', () {
    test('资产页：只留余额候选，去掉收益、百分比、份数、电量', () {
      final list = AssetOcrParser.parse(alipayAssetPage());
      final cents = list.map((c) => c.cents).toList();
      expect(cents, [9903960, 7939425, 0, 491, 1959571, 4473, 1964535]);
      // 合计与总资产的校验链仍然成立
      final byCents = {for (final c in list) c.cents: c};
      expect(byCents[7939425]!.count, 2);
      expect(byCents[0]!.count, 2);
      expect(
        byCents[7939425]!.amount + byCents[1964535]!.amount,
        byCents[9903960]!.amount,
      );
    });

    test('上方最近的文本作上下文；基金不会和进阶-偏股混', () {
      final list = AssetOcrParser.parse(alipayAssetPage());
      final byCents = {for (final c in list) c.cents: c};
      expect(byCents[9903960]!.label, '我的资产（元）');
      expect(byCents[1964535]!.label, '基金');
      expect(byCents[1959571]!.label, '进阶-偏股');
      expect(byCents[7939425]!.label, contains('余额宝-可用'));
      expect(byCents[7939425]!.label, contains('余额宝'));
    });

    test('OCR 把千分位读成点也能归一（79.394.25）', () {
      final list = AssetOcrParser.parse([
        n('余额宝', 20, 100, 90, 120),
        n('79.394.25', 20, 130, 170, 160),
      ]);
      expect(list.single.cents, 7939425);
      expect(list.single.amount, 793942500);
    });

    test('金额与收益粘成一行时只取余额，不取收益', () {
      final list = AssetOcrParser.parse([
        n('基金', 20, 100, 90, 120),
        n('19,645.35-40.54', 20, 130, 240, 160),
      ]);
      expect(list.single.cents, 1964535);
      expect(list.single.label, '基金');
    });

    test('带币符的整数也收；裸整数（电量/次数）不收', () {
      final list = AssetOcrParser.parse([
        n('余额', 20, 100, 90, 120),
        n('¥ 100', 20, 130, 110, 160),
        n('54', 200, 130, 230, 160),
        n('3 份', 250, 130, 300, 160),
      ]);
      expect(list.single.cents, 10000);
      expect(list.single.amount, 1000000);
    });

    test('全角数字与全角标点', () {
      final list = AssetOcrParser.parse([
        n('余额宝', 20, 100, 90, 120),
        n('７９，３９４．２５', 20, 130, 170, 160),
      ]);
      expect(list.single.cents, 7939425);
    });

    test('候选保留每次出现的独立标签与区域', () {
      final list = AssetOcrParser.parse(alipayAssetPage());
      final byCents = {for (final c in list) c.cents: c};
      final yuebao = byCents[7939425]!;
      expect(yuebao.labels, containsAll(['余额宝-可用', '余额宝']));
      expect(yuebao.occurrences.length, 2);
      expect(yuebao.occurrences.first.left, 20);
      expect(yuebao.occurrences.last.left, 250);
    });

    test('amountCents 只接受纯金额文本', () {
      expect(AssetOcrParser.amountCents('79,394.25'), 7939425);
      expect(AssetOcrParser.amountCents('¥ 1,000'), 100000);
      expect(AssetOcrParser.amountCents('￥99.00'), 9900);
      expect(AssetOcrParser.amountCents('-40.54'), isNull);
      expect(AssetOcrParser.amountCents('余额宝 79,394.25'), 7939425);
      expect(AssetOcrParser.amountCents('abc'), isNull);
    });

    test('没有金额时返回空列表', () {
      expect(
        AssetOcrParser.parse([
          n('资产概览', 20, 100, 100, 120),
          n('昨日收益', 20, 130, 100, 150),
          n('高出 1.1390%', 20, 160, 150, 180),
        ]),
        isEmpty,
      );
    });
  });
}
