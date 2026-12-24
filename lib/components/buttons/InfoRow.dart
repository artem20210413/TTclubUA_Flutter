import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tt_club_ua/Storage/Cache/AccentColorCache.dart';
import 'package:tt_club_ua/config/default.dart';

/// Рядок-картка: іконка, назва з поясненням і стрілка.
class InfoRow extends StatelessWidget {
  final String iconAsset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Дія веде в інший застосунок, тож замість стрілки інша іконка.
  final bool isExternal;

  /// Коротке значення перед стрілкою, наприклад сума.
  final String? value;

  const InfoRow({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isExternal = false,
    this.value,
  });

  /// На вужчих екранах назва й [value] в один рядок не вміщуються.
  /// Не LayoutBuilder: він не працює в SliverFillRemaining («Інформація»).
  static const _minScreenWidthForValue = 385.0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= _minScreenWidthForValue;
    final accentColor = AccentColorCache.accentColor;

    return Material(
      color: Colors.black.withOpacity(0.3),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TTColors.input),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(17, 15, 12, 15),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: TTColors.input,
                ),
                child: SvgPicture.asset(
                  iconAsset,
                  width: 26,
                  height: 26,
                  colorFilter: ColorFilter.mode(
                    accentColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Зменшується замість переносу посеред слова.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(title,
                          maxLines: 1,
                          style: TTTextStyle.title18.copyWith(fontSize: 17)),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: subtitle,
                        children: [
                          if (value != null && !isWide)
                            TextSpan(
                              text: '  $value',
                              style: TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      style: TTTextStyle.subtitle,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (value case final value? when isWide) ...[
                Text(
                  value,
                  style: TTTextStyle.title18.copyWith(
                    fontSize: 17,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              // Однакова ширина, щоб обидві іконки стояли на одній осі.
              SizedBox(
                width: 24,
                child: Icon(
                  isExternal ? Icons.open_in_new : Icons.chevron_right,
                  size: isExternal ? 20 : 24,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
