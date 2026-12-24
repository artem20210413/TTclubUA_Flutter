import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../api/routs.dart';
import '../../components/buttons/FaFaNavButton.dart';
import '../../components/generalModule.dart';
import '../../config/HardConfig.dart';
import '../../config/LoadingTypeConfig.dart';
import '../../config/default.dart';
import '../../utils/url_launcher.dart';
import 'Home/AnnualFeePage.dart';
import 'Home/SuggestionsPage.dart';

/// Вкладка «Інформація»: другорядні дії клубу та версія застосунку.
class Information extends StatelessWidget {
  const Information({super.key});

  /// Інфа про збірку для баг-репортів: версія+білд, платформа, тип збірки.
  String get _buildInfo =>
      'TT Club UA ${HardConfig.version} · ${buildEnvironment()} · ${LoadingTypeConfig.type.name}';

  Future<void> _copyBuildInfo(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _buildInfo));
    if (!context.mounted) return;
    MessageModule(
      context,
      'Інформацію про збірку скопійовано',
      MessageType.information,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              DeviceInsetsCache.viewPaddingTop + 6,
              16,
              FaFaNavButton.scrollBottomInset(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _InfoRow(
                  iconAsset: 'assets/svg/money.svg',
                  title: 'Скарбничка',
                  subtitle: 'Підтримати клуб',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AnnualFeePage()),
                  ),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  iconAsset: 'assets/svg/telegram.svg',
                  title: 'Telegram',
                  subtitle: 'Бот клубу',
                  isExternal: true,
                  onTap: () => UrlHelper.openExternal(
                    context,
                    Uri.parse('https://t.me/TTclubUaBot'),
                    title: 'Перехід до Telegram',
                    message:
                        'Ви збираєтесь відкрити зовнішній застосунок Telegram. Продовжити?',
                  ),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  iconAsset: 'assets/svg/instagram.svg',
                  title: 'Instagram',
                  subtitle: 'Сторінка клубу',
                  isExternal: true,
                  onTap: () => UrlHelper.openExternal(
                    context,
                    Uri.parse(
                        'https://www.instagram.com/ttclub_ua?igsh=MTEwaHFieXBsdmZxZQ=='),
                    title: 'Перехід до Instagram',
                    message:
                        'Ви збираєтесь відкрити зовнішній застосунок Instagram. Продовжити?',
                  ),
                ),
                const SizedBox(height: 12),
                _InfoRow(
                  iconAsset: 'assets/svg/lightbulb-filament.svg',
                  title: 'Подати пропозицію',
                  subtitle: 'Ідеї та помилки в застосунку',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SuggestionsPage()),
                  ),
                ),
                const SizedBox(height: 28),
                const Spacer(),
                // Малопомітна версія збірки; тап копіює повну інфу.
                Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _copyBuildInfo(context),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Версія ${HardConfig.version}',
                        style: TTTextStyle.caption.copyWith(
                          color: TTColors.text_secondary.withOpacity(0.5),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String iconAsset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Дія веде в інший застосунок, тож замість стрілки інша іконка.
  final bool isExternal;

  const _InfoRow({
    required this.iconAsset,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isExternal = false,
  });

  @override
  Widget build(BuildContext context) {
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
                    AccentColorCache.accentColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TTTextStyle.title18.copyWith(fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TTTextStyle.subtitle),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Однакова ширина, щоб обидві іконки стояли на одній осі.
              SizedBox(
                width: 24,
                child: Icon(
                  isExternal ? Icons.open_in_new : Icons.chevron_right,
                  size: isExternal ? 20 : 24,
                  color: AccentColorCache.accentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
