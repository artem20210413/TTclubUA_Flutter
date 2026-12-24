import 'dart:io';

import 'package:flutter/material.dart';

/// Знімок, який можна наблизити щипком або подвійним натисканням.
class ZoomablePhoto extends StatefulWidget {
  final String path;

  const ZoomablePhoto({super.key, required this.path});

  @override
  State<ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<ZoomablePhoto> {
  static const _doubleTapScale = 3.0;

  final _transform = TransformationController();
  Offset _tapPosition = Offset.zero;
  Size? _size;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_transform.value.getMaxScaleOnAxis() > 1.01) {
      _transform.value = Matrix4.identity();
      return;
    }
    // Точка під пальцем лишається на місці.
    _setTransform(_doubleTapScale, _tapPosition * (1 - _doubleTapScale));
  }

  void _setTransform(double scale, Offset offset) {
    _transform.value = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(0, 3, offset.dx)
      ..setEntry(1, 3, offset.dy);
  }

  /// Місце під знімок змінилося (клавіатура, картка авто): зсув змінюємо
  /// пропорційно, щоб наближена частина не виїхала за край.
  void _onSize(Size size) {
    final old = _size;
    _size = size;
    if (old == null || old == size || old.isEmpty || size.isEmpty) return;
    final scale = _transform.value.getMaxScaleOnAxis();
    if (scale <= 1.01) return;
    final t = _transform.value.getTranslation();
    final offset =
        Offset(t.x * size.width / old.width, t.y * size.height / old.height);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _setTransform(scale, offset);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      _onSize(constraints.biggest);
      return GestureDetector(
        onDoubleTapDown: (d) => _tapPosition = d.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: 6,
          child: SizedBox.expand(
            child: Image.file(File(widget.path), fit: BoxFit.contain),
          ),
        ),
      );
    });
  }
}
