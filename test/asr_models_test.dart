import 'package:flutter_test/flutter_test.dart';
import 'package:xupurse/domain/asr/asr_models.dart';

void main() {
  test('ASR 模型目录：INT8 与 FP32 两档规格完整', () {
    expect(kAsrModels.length, 2);
    final int8 = asrModelById('sensevoice_small_int8');
    final fp32 = asrModelById('sensevoice_small_fp32');
    expect(int8, isNotNull);
    expect(fp32, isNotNull);
    expect(int8!.precision, AsrPrecision.int8);
    expect(fp32!.precision, AsrPrecision.fp32);
    expect(int8.modelFile.fileName, 'model.int8.onnx');
    expect(fp32.modelFile.fileName, 'model.onnx');
    for (final m in kAsrModels) {
      expect(m.modelFile.sha256, hasLength(64));
      expect(m.tokensFile.sha256, hasLength(64));
      expect(m.modelFile.sizeBytes, greaterThan(0));
      expect(m.tokensFile.sizeBytes, greaterThan(0));
      expect(m.downloadUrls(m.modelFile), hasLength(2));
    }
    expect(int8.modelFile.sizeBytes, lessThan(fp32.modelFile.sizeBytes));
  });

  test('输入语言选项：自动 / 普通话 / 粤语', () {
    expect(AsrLanguage.values.map((e) => e.code), ['auto', 'zh', 'yue']);
    expect(AsrLanguage.fromName('yue'), AsrLanguage.yue);
    expect(AsrLanguage.fromName('乱写'), AsrLanguage.auto);
    expect(AsrLanguage.fromName(null), AsrLanguage.auto);
  });

  test('字节格式化', () {
    expect(formatAsrBytes(239233841), '228 MB');
    expect(formatAsrBytes(937617178), '894 MB');
  });
}
