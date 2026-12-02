import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

/// 사진 선택기 대역: [file] 반환 또는 [error] 던짐
class FakePicker extends Fake implements ImagePicker {
  FakePicker({this.file, this.error});

  XFile? file;
  final PlatformException? error;
  ImageSource? lastSource;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    if (error != null) throw error!;
    return file;
  }
}
