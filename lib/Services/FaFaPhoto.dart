import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Фото для «Фа-Фа»: стандартна камера телефона або галерея.
class FaFaPhoto {
  /// Номер авто ще читається при наближенні, а файл удвічі-втричі менший за
  /// оригінал сучасної камери.
  static const _maxSide = 3840.0;

  /// null — камеру закрили без знімка. Файл тимчасовий, прибирає його той,
  /// хто викликав.
  static Future<XFile?> take() => ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: 90,
      );

  /// null — галерею закрили без вибору.
  static Future<XFile?> pick() =>
      ImagePicker().pickImage(source: ImageSource.gallery);

  static bool isAccessDenied(Object error) =>
      error is PlatformException && error.code.startsWith('camera_access');

  static String errorText(Object error) => isAccessDenied(error)
      ? 'Немає доступу до камери'
      : 'Не вдалося отримати фото. Спробуйте ще раз';
}
