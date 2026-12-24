import 'package:flutter/material.dart';

import '../../Storage/Search/CarSearchDto.dart';
import '../../config/default.dart';

/// Авто одним рядком: фото, ім'я, місто, модель, номер.
class CarCompactRow extends StatelessWidget {
  final CarSearchDto dto;
  final VoidCallback? onTap;

  /// Що станеться після натискання: іконка з підписом праворуч.
  final ({IconData icon, String label})? action;

  const CarCompactRow({super.key, required this.dto, this.onTap, this.action});

  @override
  Widget build(BuildContext context) {
    final plate = [
      if (dto.personalizedLicensePlate != null) dto.personalizedLicensePlate!,
      dto.licensePlate,
    ].join('  |  ');

    return Material(
      color: const Color(0xFF2C2E31),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  dto.images.isNotEmpty
                      ? dto.images.first.url
                      : CAR_IMAGE_DEFAULT,
                  width: 84,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 84,
                    height: 64,
                    color: Colors.black26,
                    child: const Icon(Icons.directions_car,
                        color: Colors.white30),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _line(dto.user.name,
                        TTTextStyle.title18.copyWith(fontSize: 16),
                        maxLines: 2),
                    _line(plate,
                        TTTextStyle.subtitle.copyWith(color: TTColors.text)),
                    _line(
                      '${dto.modelName} ${dto.geneName} · ${dto.user.citiesText ?? ''}',
                      TTTextStyle.caption,
                    ),
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(action!.icon, color: TTColors.text, size: 24),
                    const SizedBox(height: 2),
                    Text(action!.label,
                        style:
                            TTTextStyle.caption.copyWith(color: TTColors.text)),
                  ],
                ),
                const SizedBox(width: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String text, TextStyle style, {int maxLines = 1}) => Text(text,
      style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
}
