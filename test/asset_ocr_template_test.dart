import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xupurse/data/asset_ocr/asset_ocr_template_store.dart';
import 'package:xupurse/domain/asset_ocr/asset_ocr_ai_import.dart';
import 'package:xupurse/domain/asset_ocr/asset_ocr_matcher.dart';
import 'package:xupurse/domain/asset_ocr/asset_ocr_parser.dart';
import 'package:xupurse/domain/asset_ocr/asset_ocr_template.dart';
import 'package:xupurse/domain/auto_capture/auto_capture_models.dart';

const int _w = 600;
const int _h = 800;

CaptureNode _n(String text, int left, int top, int right, int bottom) {
  return CaptureNode(
    text: text,
    className: 'ocr',
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );
}

List<CaptureNode> _fixture() => [
  _n('资产概览', 20, 40, 120, 64),
  _n('余额宝-可用', 20, 200, 140, 222),
  _n('79,394.25', 20, 230, 170, 260),
  _n('+1.76', 178, 232, 230, 258),
  _n('进阶-黄金', 450, 200, 550, 222),
  _n('44.73', 450, 230, 510, 260),
  _n('理财资产', 20, 560, 120, 584),
  _n('基金', 250, 600, 310, 622),
  _n('19,645.35', 250, 630, 400, 660),
  _n('-40.54', 408, 632, 470, 658),
];

List<AssetOcrRegion> _regionsOf(AssetAmountCandidate c) => [
  for (final o in c.occurrences)
    AssetOcrRegion.fromPixels(
      left: o.left,
      top: o.top,
      right: o.right,
      bottom: o.bottom,
      imageWidth: _w,
      imageHeight: _h,
    ),
];

AssetOcrField _field(
  AssetAmountCandidate c,
  String id,
  String name, {
  bool withLabels = true,
  List<AssetOcrRegion>? regions,
}) {
  return AssetOcrField(
    accountId: id,
    accountName: name,
    labelAliases: withLabels ? c.labels : const [],
    regions: regions ?? _regionsOf(c),
  );
}

AssetOcrTemplate _template({
  required List<AssetOcrField> fields,
  List<String> anchors = const [],
}) {
  return AssetOcrTemplate(
    id: 't1',
    name: '支付宝资产页',
    anchors: anchors,
    fields: fields,
    createdAt: 1,
  );
}

void main() {
  final nodes = _fixture();
  final parsed = AssetOcrParser.parse(nodes);
  final byCents = {for (final c in parsed) c.cents: c};

  group('AssetOcrMatcher', () {
    test('手动保存的字段（标签 + 区域）能自动匹配账户', () {
      final yuebao = byCents[7939425]!;
      final gold = byCents[4473]!;
      final template = _template(
        anchors: const ['资产概览', '理财资产'],
        fields: [_field(yuebao, 'a1', '余额宝'), _field(gold, 'a2', '黄金')],
      );
      final result = AssetOcrMatcher.match(
        templates: [template],
        candidates: parsed,
        lines: nodes,
        imageWidth: _w,
        imageHeight: _h,
      );
      expect(result, isNotNull);
      expect(result!.suggestions[yuebao]!.accountId, 'a1');
      expect(result.suggestions[gold]!.accountId, 'a2');
    });

    test('标签被 OCR 漏掉时，区域匹配仍能给出建议', () {
      final yuebao = byCents[7939425]!;
      final template = _template(
        fields: [_field(yuebao, 'a1', '余额宝', withLabels: false)],
      );
      final result = AssetOcrMatcher.match(
        templates: [template],
        candidates: parsed,
        lines: nodes,
        imageWidth: _w,
        imageHeight: _h,
      );
      expect(result, isNotNull);
      expect(result!.suggestions[yuebao]!.accountId, 'a1');
    });

    test('标签与区域指向不同金额时不建议', () {
      final yuebao = byCents[7939425]!;
      final fund = byCents[1964535]!;
      final template = _template(
        fields: [
          AssetOcrField(
            accountId: 'a1',
            accountName: '基金',
            labelAliases: const ['基金'],
            regions: _regionsOf(yuebao),
          ),
        ],
      );
      final result = AssetOcrMatcher.match(
        templates: [template],
        candidates: parsed,
        lines: nodes,
        imageWidth: _w,
        imageHeight: _h,
      );
      expect(result, isNull);
      expect(fund.cents, 1964535);
    });

    test('页面锚点对不上就不套用方案', () {
      final yuebao = byCents[7939425]!;
      final template = _template(
        anchors: const ['别的页面标题'],
        fields: [_field(yuebao, 'a1', '余额宝')],
      );
      final result = AssetOcrMatcher.match(
        templates: [template],
        candidates: parsed,
        lines: nodes,
        imageWidth: _w,
        imageHeight: _h,
      );
      expect(result, isNull);
    });

    test('区域同时罩住多个金额且无标签时不建议', () {
      final template = _template(
        fields: const [
          AssetOcrField(
            accountId: 'a1',
            accountName: '余额宝',
            regions: [AssetOcrRegion(x: 0, y: 0, w: 1, h: 1)],
          ),
        ],
      );
      final result = AssetOcrMatcher.match(
        templates: [template],
        candidates: parsed,
        lines: nodes,
        imageWidth: _w,
        imageHeight: _h,
      );
      expect(result, isNull);
    });
  });

  group('AI 方案导入', () {
    test('解析带代码块的 AI JSON', () {
      final draft = parseAssetOcrAiDraft('''
```json
{
  "name": "支付宝资产页",
  "anchors": ["资产概览", "理财资产"],
  "fields": [
    {
      "accountName": "余额宝",
      "label": "余额宝-可用",
      "amountText": "79,394.25",
      "approxRegion": {"x": 0.1, "y": 0.1, "w": 0.2, "h": 0.1}
    }
  ]
}
```
''');
      expect(draft, isNotNull);
      expect(draft!.name, '支付宝资产页');
      expect(draft.anchors, ['资产概览', '理财资产']);
      expect(draft.fields.single.accountName, '余额宝');
      expect(draft.fields.single.amountText, '79,394.25');
      expect(draft.fields.single.approxRegion, isNotNull);
    });

    test('用本地 OCR 校准区域，近似框只做备案', () {
      final yuebao = byCents[7939425]!;
      final draft = parseAssetOcrAiDraft('''
{
  "name": "支付宝资产页",
  "anchors": ["资产概览", "理财资产"],
  "fields": [
    {"accountName": "余额宝", "label": "余额宝-可用", "amountText": "79,394.25",
     "approxRegion": {"x": 0.1, "y": 0.1, "w": 0.2, "h": 0.1}},
    {"accountName": "基金", "label": "基金", "amountText": "19,645.35"}
  ]
}
''')!;
      final built = buildAiTemplate(
        draft: draft,
        accounts: const [
          AssetOcrAccountRef(id: 'a1', name: '余额宝'),
          AssetOcrAccountRef(id: 'a2', name: '基金'),
        ],
        candidates: parsed,
        imageWidth: _w,
        imageHeight: _h,
        id: 't2',
        nowMs: 123,
      );
      expect(built.ok, isTrue);
      final template = built.template!;
      final yuebaoField = template.fields.firstWhere(
        (f) => f.accountId == 'a1',
      );
      expect(yuebaoField.regions.length, yuebao.occurrences.length);
      expect(yuebaoField.labelAliases, contains('余额宝-可用'));
      expect(built.preview.first, contains('OCR 精确框'));
      expect(template.fields.length, 2);
    });

    test('本地 OCR 没找到金额时退回 AI 近似区域', () {
      final draft = parseAssetOcrAiDraft('''
{
  "name": "测试页",
  "fields": [
    {"accountName": "余额宝", "label": "某个新字段", "amountText": "12,345.67",
     "approxRegion": {"x": 0.2, "y": 0.3, "w": 0.2, "h": 0.05}}
  ]
}
''')!;
      final built = buildAiTemplate(
        draft: draft,
        accounts: const [AssetOcrAccountRef(id: 'a1', name: '余额宝')],
        candidates: parsed,
        imageWidth: _w,
        imageHeight: _h,
        id: 't3',
        nowMs: 123,
      );
      expect(built.ok, isTrue);
      expect(built.template!.fields.single.regions.length, 1);
      expect(built.preview.single, contains('AI 近似框'));
    });

    test('账户名对不上时报错不生成方案', () {
      final draft = parseAssetOcrAiDraft('''
{
  "name": "测试页",
  "fields": [
    {"accountName": "不存在的账户", "label": "基金", "amountText": "19,645.35"}
  ]
}
''')!;
      final built = buildAiTemplate(
        draft: draft,
        accounts: const [AssetOcrAccountRef(id: 'a1', name: '余额宝')],
        candidates: parsed,
        imageWidth: _w,
        imageHeight: _h,
        id: 't4',
        nowMs: 123,
      );
      expect(built.ok, isFalse);
      expect(built.errors.single, contains('账户不存在'));
    });
  });

  group('AssetOcrTemplateStore', () {
    test('保存后读回（JSON roundtrip）', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final yuebao = byCents[7939425]!;
      final template = _template(
        anchors: const ['资产概览'],
        fields: [_field(yuebao, 'a1', '余额宝')],
      );
      final store = AssetOcrTemplateStore();
      await store.save([template]);
      final loaded = await store.load();
      expect(loaded.length, 1);
      expect(loaded.single.name, '支付宝资产页');
      expect(loaded.single.anchors, ['资产概览']);
      final field = loaded.single.fields.single;
      expect(field.accountId, 'a1');
      expect(field.labelAliases, contains('余额宝-可用'));
      expect(field.regions.length, yuebao.occurrences.length);
    });
  });
}
