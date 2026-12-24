import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tt_club_ua/config/default.dart';
import '../../Services/FaFaPhoto.dart';
import '../SvgIcon.dart';
import '../TTNeumorphicBox.dart';
import '../buttons/CircleButton.dart';
import '../generalModule.dart';

/// Фото: зняти зараз або обрати з галереї.
class PhotoPickerInput extends StatefulWidget {
  final Function(XFile) onImageSelected;
  final XFile? initialImage;
  final double height;

  const PhotoPickerInput({
    super.key,
    required this.onImageSelected,
    this.initialImage,
    this.height = 200,
  });

  @override
  State<PhotoPickerInput> createState() => _PhotoPickerInputState();
}

class _PhotoPickerInputState extends State<PhotoPickerInput> {
  XFile? _pickedImage;

  /// Знімок, зроблений тут: файл тимчасовий і його треба прибрати.
  XFile? _ownShot;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _pickedImage = widget.initialImage;
  }

  @override
  void dispose() {
    _deleteOwnShot();
    super.dispose();
  }

  void _deleteOwnShot() {
    final shot = _ownShot;
    _ownShot = null;
    if (shot != null) File(shot.path).delete().then((_) {}, onError: (_) {});
  }

  Future<void> _pickImage() => _getPhoto(FaFaPhoto.pick, isOwn: false);

  Future<void> _takePhoto() => _getPhoto(FaFaPhoto.take, isOwn: true);

  Future<void> _getPhoto(Future<XFile?> Function() source,
      {required bool isOwn}) async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final photo = await source();
      if (photo == null || !mounted) return;
      _deleteOwnShot();
      if (isOwn) _ownShot = photo;
      setState(() => _pickedImage = photo);
      widget.onImageSelected(photo);
    } catch (e) {
      print('PhotoPickerInput: $e');
      if (mounted) {
        MessageModule(context, FaFaPhoto.errorText(e), MessageType.error);
      }
    } finally {
      _isPicking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _pickedImage;
    return TTNeumorphicBox(
      radius: 32,
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: image == null
            ? PhotoSourceButtons(onTake: _takePhoto, onPick: _pickImage)
            : Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: Image.file(File(image.path), fit: BoxFit.cover),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        _replace('assets/svg/camera-rotate.svg', 'Зняти інше',
                            _takePhoto),
                        const SizedBox(width: 8),
                        _replace('assets/svg/image_add.svg',
                            'Обрати інше з галереї', _pickImage),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _replace(String icon, String tooltip, VoidCallback onTap) =>
      IconButton.filled(
        onPressed: onTap,
        tooltip: tooltip,
        // У файлах камери більші поля, тож на око вона дрібніша.
        icon: SvgIcon(icon, size: icon.contains('camera') ? 30 : 22),
        style: IconButton.styleFrom(
          backgroundColor: Colors.black54,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
        ),
      );
}

/// «Зняти фото» і «З галереї» поруч.
class PhotoSourceButtons extends StatelessWidget {
  final VoidCallback onTake;
  final VoidCallback onPick;

  const PhotoSourceButtons({
    super.key,
    required this.onTake,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          _source('assets/svg/camera.svg', 'Зняти фото', onTake),
          _source('assets/svg/image_add.svg', 'З галереї', onPick),
        ],
      );

  Widget _source(String icon, String label, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleButton(iconAsset: icon, onTap: onTap),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TTTextStyle.subtitle
                      .copyWith(color: TTColors.text_secondary),
                ),
              ],
            ),
          ),
        ),
      );
}
