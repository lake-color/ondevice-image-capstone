import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/domain/analysis_method.dart';
import 'package:ondevice_image_capstone/domain/analysis_result.dart';

void main() {
  test('saved JSON never contains the photo path', () {
    final result = AnalysisResult(
      method: AnalysisMethod.imageClassification,
      sourceName: 'cat.jpg',
      title: '분류 결과',
      content: 'tabby',
      duration: const Duration(milliseconds: 615),
      createdAt: DateTime.utc(2026, 11, 14),
      confidence: 0.306,
      imagePath: '/data/cache/cat.jpg',
    );

    final json = result.toJson();
    expect(json.containsKey('imagePath'), isFalse);
    expect(json.values, isNot(contains('/data/cache/cat.jpg')));
    expect(AnalysisResult.fromJson(json).content, 'tabby');
  });
}
