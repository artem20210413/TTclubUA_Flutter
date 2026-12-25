import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/config/default.dart';
import 'package:tt_club_ua/pages/Nav/Home/Merch/MerchPage.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../Storage/Cache/HomeBannersCache.dart';
// Дні народження на головній вимкнено, код лишився на потім.
// import '../../api/routs/Dto/User/BirthdayItemDto.dart';
import '../../api/routs/home_banners.dart';
// import '../../api/routs/home_birthdays.dart';
import '../../components/TTLoading.dart';
import '../../components/buttons/FaFaNavButton.dart';
import '../../components/card/PromoCard.dart';
import '../../components/card/UserAvatar.dart';
// import '../../components/home/BirthdaysStrip.dart';
import 'Admin/Costs/CostsListScreen.dart';
import 'Home/BuyingCars/BuyingCarsList.dart';
import 'Home/Draw/DrawsPage.dart';
import 'Home/Partners/PartnersPage.dart';
import 'Home/AnnualFeePage.dart';
import 'Home/Quiz/QuizPage.dart';
import 'Home/home_blocks_order.dart';
import 'Map/CityUsersMapScreen.dart';

class Home extends StatefulWidget {
  /// Натискання на аватарку: Nav перемикає на вкладку профілю.
  final VoidCallback onProfileTap;

  const Home({super.key, required this.onProfileTap});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  /// Порядок блоків, коли сервер його не дав. Верхній рядок сюди не входить.
  static const _defaultOrder = [
    'quiz',
    'birthdays',
    'merch',
    'partners',
    'costs',
    'world_map',
    'draws',
    'bazaar',
    'donation',
  ];

  String? userName;
  String? _profileImage;
  bool _isEntryPaid = true;

  /// Статуси банерів з `GET /api/home-banners`: `active` | `inactive` | `hidden`.
  /// Порядок ключів — порядок блоків на екрані зверху вниз.
  ///
  /// Беруться зі збереженої відповіді й не змінюються, поки екран відкритий:
  /// інакше блоки переставлялися б на очах. Свіжа відповідь зберігається і
  /// діє з наступного відкриття вкладки. null — перший запуск, чекаємо на
  /// сервер; порожня мапа — усі банери як звичайно.
  Map<String, String>? _bannerStatuses = HomeBannersCache.statuses;

  /// Скільки на першому запуску чекати на сервер.
  static const _firstLoadTimeout = Duration(seconds: 2);
  Timer? _firstLoadTimer;

  // Дні народження на головній вимкнено, код лишився на потім.
  // /// Іменинники тижня з `GET /api/home/birthdays`. null — ще вантажиться
  // /// або помилка: тоді блоку просто немає.
  // HomeBirthdaysDto? _birthdays;

  @override
  void initState() {
    super.initState();
    _loadUser();
    if (_bannerStatuses == null) {
      _firstLoadTimer = Timer(_firstLoadTimeout, () => _showBlocks({}));
    }
    _loadBannerStatuses();
    // _loadBannersThenBirthdays();
  }

  @override
  void dispose() {
    _firstLoadTimer?.cancel();
    super.dispose();
  }

  /// Показує блоки після першого завантаження. Якщо вони вже на екрані,
  /// нічого не змінює.
  void _showBlocks(Map<String, String> statuses) {
    if (!mounted || _bannerStatuses != null) return;
    _firstLoadTimer?.cancel();
    setState(() => _bannerStatuses = statuses);
  }

  // /// Спершу статуси банерів: якщо блок днів народження прихований,
  // /// його запит не робимо. Без статусів (помилка, 401) — вантажимо як звичайно.
  // Future<void> _loadBannersThenBirthdays() async {
  //   await _loadBannerStatuses();
  //   if (!mounted || _isHidden('birthdays')) return;
  //   await _loadBirthdays();
  // }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, FaFaNavButton.scrollBottomInset(context)),
        child: Column(
          children: [
            SizedBox(height: DeviceInsetsCache.viewPaddingTop + 6),
            Row(
              children: [
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    _greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TTTextStyle.title,
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: 'Профіль',
                  excludeSemantics: true,
                  onTap: widget.onProfileTap,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onProfileTap,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: UserAvatar(
                          radius: 22,
                          enableTap: false,
                          uniqueKey: 'home_profile_avatar',
                          name: userName ?? '',
                          imageUrl: _profileImage,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // --- Плашка про річний внесок ---
            if (!_isEntryPaid) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AnnualFeePage()),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      // Використовуємо прозорий колір акценту для фону
                      color: TTColors.danger.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: TTColors.danger.withOpacity(0.4), width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: TTColors.danger, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Річний внесок не внесено',
                                  style: TTTextStyle.title18),
                              Text(
                                'Зробіть це, щоб підтримати клуб. Якщо ви вважаєте, що це помилка, зверніться до адміністратора.',
                                style: TTTextStyle.subtitle
                                    .copyWith(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            color: AccentColorCache.accentColor, size: 14),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (_bannerStatuses case final statuses?)
              for (final key in orderHomeBlocks(statuses.keys, _defaultOrder))
                if (_buildBlock(key) case final block?) ...[
                  const SizedBox(height: 20),
                  block,
                ],
            if (_bannerStatuses == null)
              const Padding(
                padding: EdgeInsets.only(top: 160),
                child: TTLoading(),
              ),
            // const SizedBox(height: 20),
            // PromoCard(
            //   imagePath: 'assets/ui/banners/budget.webp',
            //   title: 'Підтримати клуб',
            //   // enabled: false,
            //   onButtonTap: () {
            //     Navigator.push(
            //       context,
            //       MaterialPageRoute(
            //           builder: (context) =>
            //               AnnualFeePage()), // Переход на экран публикаций
            //     );
            //   },
            // ),
            // const SizedBox(height: 20),
            // PromoCard(
            //   imagePath: 'assets/ui/banners/ttclubua_in_world.webp',
            //   title: 'TTclubUA у світі',
            //   enabled: false,
            //   onButtonTap: () {
            //     // TODO: действие по нажатию
            //   },
            // ),
            // const SizedBox(height: 20),
            // PromoCard(
            //   imagePath: 'assets/ui/banners/promotions_from_partners.webp',
            //   title: 'Акції  партнерів',
            //   enabled: false,
            //   onButtonTap: () {
            //     // TODO: действие по нажатию
            //   },
            // ),
            // const SizedBox(height: 20),
            // PromoCard(
            //   imagePath: 'assets/ui/banners/military_aid.webp',
            //   title: 'Допомог ЗСУ',
            //   enabled: false,
            //   onButtonTap: () {
            //     // TODO: действие по нажатию
            //   },
            // ),
          ],
        ),
      ),
    );
  }

  /// Віджет блока за ключем або null, якщо показувати нічого:
  /// блок прихований або ключ невідомий.
  Widget? _buildBlock(String key) {
    if (_isHidden(key)) return null;

    switch (key) {
      // Дні народження на головній вимкнено, код лишився на потім.
      // case 'birthdays':
      //   final birthdays = _birthdays;
      //   if (birthdays == null || birthdays.items.isEmpty) return null;
      //   return BirthdaysStrip(
      //     items: birthdays.items,
      //     total: birthdays.total,
      //     enabled: _isEnabled('birthdays'),
      //   );
      case 'quiz':
        // Без ключа від сервера гри немає: старий бекенд її не знає.
        if (_bannerStatuses?.containsKey('quiz') != true) return null;
        return PromoCard(
          imagePath: 'assets/ui/banners/quiz.webp',
          title: 'Чия це TT?',
          enabled: _isEnabled('quiz'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const QuizPage()),
            );
          },
        );
      case 'merch':
        return PromoCard(
          imagePath: 'assets/ui/banners/merch.webp',
          title: 'Мерч',
          enabled: _isEnabled('merch'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      MerchPage()), // Переход на экран публикаций
            );
          },
        );
      case 'partners':
        return PromoCard(
          imagePath: 'assets/ui/banners/promotions_from_partners.webp',
          title: 'Партнери TTclubUA',
          enabled: _isEnabled('partners'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      PartnersPage()), // Переход на экран публикаций
            );
          },
        );
      case 'costs':
        return PromoCard(
          imagePath: 'assets/ui/banners/costs.webp',
          title: 'Витрати клубу',
          enabled: _isEnabled('costs'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      CostsListScreen()), // Переход на экран витрат клубу
            );
          },
        );
      case 'world_map':
        return PromoCard(
          imagePath: 'assets/ui/banners/ttclubua_in_world.webp',
          title: 'TTclubUA у світі',
          enabled: _isEnabled('world_map'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      const CityUsersMapScreen()), // Переход на карту учасників
            );
          },
        );
      case 'draws':
        return PromoCard(
          imagePath: 'assets/ui/banners/banner_raffle.webp',
          title: 'Розіграші',
          enabled: _isEnabled('draws'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      DrawsPage()), // Переход на экран публикаций
            );
          },
        );
      case 'bazaar':
        return PromoCard(
          imagePath: 'assets/ui/banners/buying_car.webp',
          title: 'Базар',
          enabled: _isEnabled('bazaar'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      BuyingCarsList()), // Переход на экран публикаций
            );
          },
        );
      case 'donation':
        return PromoCard(
          imagePath: 'assets/ui/banners/budget.webp',
          title: 'Скарбничка',
          enabled: _isEnabled('donation'),
          onButtonTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AnnualFeePage()),
            );
          },
        );
      default:
        return null;
    }
  }

  /// Лише перше слово імені: разом із прізвищем рядок обрізався.
  String get _greeting {
    final firstName = (userName ?? '').trim().split(RegExp(r'\s+')).first;
    return firstName.isEmpty ? 'Привіт!' : 'Привіт, $firstName!';
  }

  Future<void> _loadUser() async {
    final name = await UserStorage.getUserName();
    final profileImage = await UserStorage.getProfileImagee();
    final isEntryPaid = await UserStorage.isEntryPaid();
    if (!mounted) return;
    setState(() {
      userName = name;
      _profileImage = profileImage;
      _isEntryPaid = isEntryPaid;
    });
  }

  Future<void> _loadBannerStatuses() async {
    try {
      final token = await UserStorage.getToken();
      final res = await API_HOME_BANNERS(token);
      if (res.statusCode != 200) return;

      final data = (jsonDecode(res.body) as Map<String, dynamic>)['data'];
      if (data is! Map) return;

      final statuses =
          data.map((k, v) => MapEntry(k.toString(), v.toString()));
      _showBlocks(statuses);
      await HomeBannersCache.save(statuses);
    } catch (_) {
      // Мережа або парсинг: лишаємо банери як звичайно.
    } finally {
      // Перший запуск і відповіді немає — далі чекати нічого.
      _showBlocks({});
    }
  }

  // Дні народження на головній вимкнено, код лишився на потім.
  // Future<void> _loadBirthdays() async {
  //   try {
  //     final token = await UserStorage.getToken();
  //     final res = await API_HOME_BIRTHDAYS(token);
  //     // 404 — старий бекенд без ендпоінта; 401 уже обробив api-клієнт.
  //     if (res.statusCode != 200) return;
  //
  //     final data = (jsonDecode(res.body) as Map<String, dynamic>)['data'];
  //     if (data is! Map<String, dynamic>) return;
  //     final birthdays = HomeBirthdaysDto.fromJson(data);
  //
  //     if (!mounted) return;
  //     setState(() => _birthdays = birthdays);
  //   } catch (_) {
  //     // Мережа або парсинг: блок просто не показуємо.
  //   }
  // }

  bool _isHidden(String key) => _bannerStatuses?[key] == 'hidden';

  bool _isEnabled(String key) => _bannerStatuses?[key] != 'inactive';
}
