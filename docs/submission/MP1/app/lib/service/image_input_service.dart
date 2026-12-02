import 'package:app_settings/app_settings.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' as image_picker;

import '../domain/exceptions.dart';

/// 사진 가져올 곳
enum ImageSourceType { camera, gallery }

/// 가져온 사진 (파일 이름·경로)
class ImageInput {
  const ImageInput({required this.name, required this.path});

  final String name;
  final String path;
}

/// 사진 가져오기, 임시 사본 삭제, 권한 설정 열기
class ImageInputService {
  ImageInputService({
    image_picker.ImagePicker? imagePicker,
    Future<void> Function()? openSettings,
  }) : _imagePicker = imagePicker ?? image_picker.ImagePicker(),
       _openSettings = openSettings ?? AppSettings.openAppSettings;

  // 권한 거부로 보는 플러그인 오류 코드
  static const _permissionErrorCodes = {
    'camera_access_denied',
    'camera_access_restricted',
    'photo_access_denied',
    'photo_access_restricted',
  };

  final image_picker.ImagePicker _imagePicker;
  final Future<void> Function() _openSettings;

  /// 앱 권한 설정 화면 열기
  /// (한 번 거부하면 OS가 다시 묻지 않아 여기서만 다시 허용 가능)
  Future<void> openPermissionSettings() => _openSettings();

  /// 사진 하나 가져오기. 취소하면 null
  Future<ImageInput?> pick(ImageSourceType source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source == ImageSourceType.camera
            ? image_picker.ImageSource.camera
            : image_picker.ImageSource.gallery,
        imageQuality: 95,
      );
      if (image == null) return null;

      return ImageInput(name: image.name, path: image.path);
    } on PlatformException catch (error) {
      if (_permissionErrorCodes.contains(error.code)) {
        throw const ImagePermissionDeniedException();
      }
      // 플랫폼 메시지는 영어·기술 용어라 보여 주지 않음
      throw const ImageInputUnavailableException();
    }
  }
}
