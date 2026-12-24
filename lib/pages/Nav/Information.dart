import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../api/routs.dart';
import '../../components/buttons/FaFaNavButton.dart';
import '../../components/buttons/InfoRow.dart';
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
                InfoRow(
                  iconAsset: 'assets/svg/money.svg',
                  title: 'Скарбничка',
                  subtitle: 'Підтримати клуб',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AnnualFeePage()),
                  ),
                ),
                const SizedBox(height: 12),
                InfoRow(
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
                InfoRow(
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
                InfoRow(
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
