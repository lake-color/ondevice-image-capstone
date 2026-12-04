import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/service/image_input_service.dart';

import '../support/fakes.dart';

void main() {
  test('discarding deletes the temporary copy of the photo', () async {
    final directory = await Directory.systemTemp.createTemp('picker_copy');
    addTearDown(() => directory.delete(recursive: true));
    final copy = File('${directory.path}/scaled_photo.jpg');
    await copy.writeAsBytes([1, 2, 3]);

    await ImageInputService(imagePicker: FakePicker())
        .discard(ImageInput(name: 'scaled_photo.jpg', path: copy.path));

    expect(await copy.exists(), isFalse);
  });
}
