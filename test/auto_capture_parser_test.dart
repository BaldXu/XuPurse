import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/auto_capture/auto_capture_models.dart';
import 'package:xupurse/domain/auto_capture/auto_capture_parser.dart';

void main() {
  const parser = AutoCaptureParser();

  /// 支付宝账单详情页（收入）的近似节点：正号金额、交易成功、
  /// 创建时间、转账备注、对方账户。
  NativeCaptureEvent alipayIncomeDetail() {
    const texts = [
      '账单详情',
      '天下',
      '+1,580.00',
      '交易成功',
      '创建时间',
      '2026-11-25 18:10:06',
      '收款方式',
      '账户余额',
      '转账备注',
      '转账',
      '对方账户',
      '天下 141***@qq.com',
    ];
    return const NativeCaptureEvent(
      id: 'alipay-income',
      packageName: 'com.eg.android.AlipayGphone',
      appLabel: '支付宝',
      capturedAt: 1796809370000,
      status: CaptureStatus.ok,
      windowTitle: '账单详情',
      texts: texts,
      nodes: [],
    );
  }

  group('支付宝账单详情（收入）', () {
    test('+1,580.00 识别为收入而不是支出', () {
      final candidate = parser.parse(alipayIncomeDetail());
      expect(candidate.amount, 15800000);
      expect(candidate.amountSign, 1);
      expect(candidate.type, 'income');
    });

    test('创建时间按标签解析而不是回落到采集时刻', () {
      final candidate = parser.parse(alipayIncomeDetail());
      final expected = DateTime(2026, 11, 25, 18, 10, 6).millisecondsSinceEpoch;
      expect(candidate.time, expected);
      expect(candidate.missingFields, isNot(contains('time')));
    });

    test('备注与近似分类建议一起产出', () {
      final candidate = parser.parse(alipayIncomeDetail());
      expect(candidate.note, '转账');
      // 收入 + 转账语义 → 建议「转入」类（由确认弹层映射到实际分类）。
      expect(candidate.categoryName, isNotNull);
      expect(candidate.categoryName, '转入');
      expect(candidate.categoryMatchScore, greaterThanOrEqualTo(20));
    });
  });

  group('支出方向', () {
    test('-25.00 识别为支出', () {
      final candidate = parser.parse(
        const NativeCaptureEvent(
          id: 'alipay-expense',
          packageName: 'com.eg.android.AlipayGphone',
          appLabel: '支付宝',
          capturedAt: 1796809370000,
          status: CaptureStatus.ok,
          windowTitle: '账单详情',
          texts: ['-25.00', '交易成功', '商户', '星巴克咖啡'],
          nodes: [],
        ),
      );
      expect(candidate.amount, 250000);
      expect(candidate.amountSign, -1);
      expect(candidate.type, 'expense');
    });

    test('消费商户参与支出分类近似匹配', () {
      final candidate = parser.parse(
        const NativeCaptureEvent(
          id: 'alipay-coffee',
          packageName: 'com.eg.android.AlipayGphone',
          appLabel: '支付宝',
          capturedAt: 1796809370000,
          status: CaptureStatus.ok,
          windowTitle: '账单详情',
          texts: ['-25.00', '交易成功', '星巴克咖啡'],
          nodes: [],
        ),
      );
      expect(candidate.categoryName, '餐饮');
    });
  });

  group('微信结果页候选解析', () {
    test('解析收款结果截图对应的「小号（**鑫）+ ¥0.01」', () {
      final event = NativeCaptureEvent(
        id: 'sample-1',
        packageName: 'com.tencent.mm',
        appLabel: '微信',
        capturedAt: 1796809370000,
        status: CaptureStatus.ok,
        windowTitle: '',
        texts: const ['小号（**鑫）', '¥ 0.01', '完成'],
        nodes: const [
          CaptureNode(
            text: '小号（**鑫）',
            className: 'android.widget.TextView',
            left: 250,
            top: 260,
            right: 520,
            bottom: 300,
          ),
          CaptureNode(
            text: '¥ 0.01',
            className: 'android.widget.TextView',
            left: 280,
            top: 380,
            right: 500,
            bottom: 440,
          ),
          CaptureNode(
            text: '完成',
            className: 'android.widget.Button',
            left: 220,
            top: 1250,
            right: 580,
            bottom: 1350,
          ),
        ],
      );

      final candidate = parser.parse(event);

      expect(candidate.amount, 100);
      expect(candidate.type, 'expense');
      expect(candidate.merchant, '小号（**鑫）');
      expect(candidate.capturedAt, event.capturedAt);
      expect(candidate.missingFields, contains('time'));
    });

    test('付款结果页只有金额和完成按钮也能产生支出候选', () {
      final event = NativeCaptureEvent(
        id: 'sample-2',
        packageName: 'com.tencent.mm',
        appLabel: '微信',
        capturedAt: 1796809370000,
        status: CaptureStatus.ok,
        windowTitle: '',
        texts: const ['¥ 0.01', '完成'],
        nodes: const [
          CaptureNode(
            text: '¥ 0.01',
            className: 'android.widget.TextView',
            left: 280,
            top: 380,
            right: 500,
            bottom: 440,
          ),
          CaptureNode(
            text: '完成',
            className: 'android.widget.Button',
            left: 220,
            top: 1250,
            right: 580,
            bottom: 1350,
          ),
        ],
      );

      final candidate = parser.parse(event);

      expect(candidate.amount, 100);
      expect(candidate.type, 'expense');
      expect(candidate.merchant, isNull);
      expect(candidate.missingFields, contains('merchant'));
    });
  });
}
