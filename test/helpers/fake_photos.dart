import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

/// Стандартна камера й галерея телефона замість справжніх.
class FakePhotos {
  final Directory dir;

  /// Камеру закривають без знімка.
  bool isCancelled = false;
  String? cameraError;

  /// null — галерею закривають без вибору.
  File? gallery;
  int shots = 0;
  int galleryOpened = 0;
  File? lastShot;

  FakePhotos(this.dir) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/image_picker'),
            (call) async {
      expect(call.method, 'pickImage');
      // 0 — камера, 1 — галерея.
      if (call.arguments['source'] == 1) {
        galleryOpened++;
        return gallery?.path;
      }
      if (cameraError != null) throw PlatformException(code: cameraError!);
      if (isCancelled) return null;
      lastShot = _write('shot_${++shots}.png');
      return lastShot!.path;
    });
  }

  File addToGallery() => gallery = _write('gallery.png');

  File _write(String name) =>
      File('${dir.path}/$name')..writeAsBytesSync(_png);
}
