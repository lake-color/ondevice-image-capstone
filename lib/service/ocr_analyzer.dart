import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/exceptions.dart';
import 'image_input_service.dart';

/// ML Kit 한국어 OCR
class MlKitOcrAnalyzer {
  const MlKitOcrAnalyzer();

  /// 사진 속 글자 인식. 글자가 없거나 실패하면 AnalysisException
  Future<String> recognize(ImageInput input) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.korean);
    final RecognizedText result;
    try {
      result = await recognizer.processImage(
        InputImage.fromFilePath(input.path),
      );
    } catch (_) {
      throw const AnalysisException('텍스트를 인식하지 못했습니다. 다른 사진으로 다시 시도해 주세요.');
    } finally {
      await recognizer.close();
    }
    final text = result.text.trim();
    if (text.isEmpty) {
      throw const AnalysisException(
        '사진에서 인식할 텍스트를 찾지 못했습니다.\n'
        '글자가 또렷하게 보이는 사진으로 다시 시도해 주세요.',
      );
    }
    return text;
  }
}
