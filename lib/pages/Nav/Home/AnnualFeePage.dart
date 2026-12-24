import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:ui';

import '../../../Storage/UserStorage.dart';
import '../../../api/routs.dart';
import '../../../api/routs/finance.dart';
import '../../../components/TTNeumorphicBox.dart';
import '../../../components/buttons/InfoRow.dart';
import '../../../components/layout/TTScaffold.dart';
import '../../../config/LoadingTypeConfig.dart';
import '../../../config/default.dart';
import '../../../utils/url_launcher.dart';
import '../Admin/User/FinanceScreen.dart';

class AnnualFeePage extends StatefulWidget {
  const AnnualFeePage({super.key});

  @override
  State<AnnualFeePage> createState() => _AnnualFeePageState();
}

class _AnnualFeePageState extends State<AnnualFeePage> {
  /// Внески користувача за сезон, готовий текст. null — ще вантажиться,
  /// помилка або внесків немає: тоді в рядку просто немає суми.
  String? _seasonTotal;

  @override
  void initState() {
    super.initState();
    if (LoadingTypeConfig.showFinanceScreen) _loadSeasonTotal();
  }

  Future<void> _loadSeasonTotal() async {
    try {
      final userId = await UserStorage.getId();
      if (userId == null) return;

      final token = await UserStorage.getToken();
      final res = await FINANCE_STATISTICS(token, userId);
      if (res.statusCode != 200) return;

      final data = (jsonDecode(res.body) as Map<String, dynamic>)['data'];
      if (data is! Map) return;

      final total = num.tryParse('${data['last_year']}');
      if (total == null || total <= 0 || !mounted) return;
      setState(() =>
          _seasonTotal = '${NumberFormat('#,##0.##', 'uk').format(total)} ₴');
    } catch (_) {
      // Сума другорядна: без неї рядок працює як звичайно.
    }
  }

  Future<void> _launchMonobankJar() async {
    final userID = await UserStorage.getId();

    final Uri url =
        Uri.parse(URL_REDIRECT_JAK.replaceAll('{userId}', userID.toString()));

    UrlHelper.openExternal(
      context,
      url,
    );
    // await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMyFinance() async {
    final userId = await UserStorage.getId();
    if (userId == null || !mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FinanceScreen(
          userId: userId,
          openedFromDonation: true,
        ),
      ),
    );
  }

  Future<String> _getJarUrl() async {
    final userID = await UserStorage.getId();
    return URL_REDIRECT_JAK.replaceAll('{userId}', userID.toString());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TTScaffold(
      title: 'Підтримка TT Club UA',
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TTNeumorphicBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('Підтримай спільноту TT Club UA.',
                      textAlign: TextAlign.center, style: TTTextStyle.subtitle),
                  // const SizedBox(height: 20),
                  // TTNeumorphicBox(
                  //   padding: const EdgeInsets.all(12),
                  //   color: TTColors.input,
                  //   child: Center(
                  //     child: Text('- UAH', style: TTTextStyle.title),
                  //   ),
                  // ),
                  const SizedBox(height: 20),

                  FutureBuilder<String>(
                    future: _getJarUrl(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const SizedBox(
                          height: 150,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      return Column(
                        children: [
                          // Додаємо можливість кліку прямо по QR
                          GestureDetector(
                            onTap: _launchMonobankJar, // Викликає перехід на банку
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                // Можна додати легку тінь, щоб було зрозуміло, що це кнопка
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: QrImageView(
                                data: snapshot.data!,
                                version: QrVersions.auto,
                                size: MediaQuery.of(context).size.width * 0.45,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Скануй або тисни на QR',
                            style: TTTextStyle.subtitle.copyWith(
                              fontSize: 12,
                              color: TTColors.text_secondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  // const SizedBox(height: 15),
                  // GlowingButton(
                  //   text: 'Підтримати клуб',
                  //   onPressed: _launchMonobankJar,
                  //   colorGrowing: accentColor,
                  // ),
                  const SizedBox(height: 15),
                  Text(
                    'Підтримка через офіційне посилання Monobank.\n'
                    'Для зарахування коштів не змінюйте поле коментаря',
                    textAlign: TextAlign.center,
                    style: TTTextStyle.subtitle
                        .copyWith(fontSize: 10, color: TTColors.text),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Це добровільна підтримка реального автомобільного клубу TT Club UA. '
                    'Переказ не є покупкою цифрових товарів чи послуг, '
                    'а оплата здійснюється поза межами App Store та Google Play.',
                    textAlign: TextAlign.center,
                    style: TTTextStyle.subtitle.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            if (LoadingTypeConfig.showFinanceScreen)
              InfoRow(
                iconAsset: 'assets/svg/clock-counter-clockwise.svg',
                title: 'Мої відрахування',
                subtitle:
                    _seasonTotal == null ? 'Історія внесків' : 'Цього сезону',
                value: _seasonTotal,
                onTap: _openMyFinance,
              ),

            // секція "Що входить"
            // TTNeumorphicBox(
            //   child: Column(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [
            //       Text('Що входить у річний внесок?',
            //           textAlign: TextAlign.center, style: TTTextStyle.title),
            //       SizedBox(height: 12),
            //       _BulletPoint('Участь у закритих заходах клубу'),
            //       _BulletPoint('Знижки у партнерських сервісах'),
            //       _BulletPoint('Цифровий клубний бейдж'),
            //       _BulletPoint('Подарунковий мерч'),
            //       SizedBox(height: 20),
            //       Text('Часті питання',
            //           textAlign: TextAlign.center, style: TTTextStyle.title),
            //       SizedBox(height: 10),
            //       Text(
            //         'Чи обовʼязковий внесок?',
            //         style: TTTextStyle.subtitle.copyWith(color: TTColors.text),
            //       ),
            //       Text('Так, він підтримує розвиток клубу.\n',
            //           style: TTTextStyle.subtitle),
            //       Text(
            //         'Як отримати мерч?',
            //         style: TTTextStyle.subtitle.copyWith(color: TTColors.text),
            //       ),
            //       Text('Після оплати вам надійде форма для заповнення адреси.',
            //           style: TTTextStyle.subtitle),
            //     ],
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}

// Маркер-рядок списка
class _BulletPoint extends StatelessWidget {
  final String text;

  const _BulletPoint(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: Colors.white54),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
