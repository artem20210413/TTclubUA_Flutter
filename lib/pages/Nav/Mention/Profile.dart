import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/card/UserAvatar.dart';
import 'package:tt_club_ua/components/viewers/TelegramLink.dart';
import 'package:tt_club_ua/config/default.dart';

import '../../../Storage/Cache/AccentColorCache.dart';
import '../../../Storage/Search/CarSearchDto.dart';
import '../../../Storage/Search/UserSearchDto.dart';
import '../../../api/routs/Dto/User/UserUpdateDto.dart';
import '../../../api/routs/User.dart';
import '../../../components/buttons/GlassFabFloatingButton.dart';
import '../../../components/buttons/GlowingButton.dart';
import '../Admin/User/UpdateUserScreen.dart';
import '../../../components/TTLoadError.dart';
import '../../../components/TTLoading.dart';
import '../../../components/TTNeumorphicBox.dart';
import '../../../components/card/CarImageBlock.dart';
import '../../../components/inputs/CustomInputField.dart';
import '../../../components/layout/TTScaffold.dart';
import '../../../components/viewers/InstagramLink.dart';
import '../../../config/LoadingTypeConfig.dart';
import '../../../utils/RetrySnackBar.dart';
import 'SendMention.dart';

class Profile extends StatefulWidget {
  final int? id;

  /// Профіль відкрито з пуша «Фа-Фа»: можна привітати у відповідь.
  final bool fromFaFa;

  const Profile({super.key, this.id, this.fromFaFa = false});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  late UserUpdateDto _dto;

  bool _isLoading = true;
  bool _hasError = false;
  bool _isAdmin = false;

  /// JSON of another user's profile (null when viewing your own) — passed to
  /// the admin edit screen.
  Map<String, dynamic>? _otherUserJson;

  String userProfileImage = USER_PROFILE_IMAGE_DEFAULT;
  late final ScrollController _carsScrollController;

  void initState() {
    super.initState();
    _carsScrollController = ScrollController();

    _load();
  }

  Future<void> _load() async {
    if (_hasError) {
      setState(() {
        _hasError = false;
        _isLoading = true;
      });
    }

    try {
      // Паралельно з профілем, щоб не чекати два таймаути поспіль.
      final session = _refreshSession();

      Map<String, dynamic>? json = await UserStorage.getUserInfo();
      final isOther = widget.id != null && widget.id != json?['id'];
      if (isOther) {
        final token = await UserStorage.getToken();
        final res = await USER_FIND(token, widget.id!);
        if (res.statusCode != 200) {
          throw Exception('USER_FIND ${res.statusCode}');
        }
        json = jsonDecode(res.body)['data'];
      }
      await session;
      if (!isOther) json = await UserStorage.getUserInfo();

      final dto = UserUpdateDto.fromJson(json!);
      final isAdmin = await UserStorage.isAdmin();
      if (!mounted) return;
      setState(() {
        _isAdmin = isAdmin;
        _dto = dto;
        _otherUserJson = isOther ? json : null;
        userProfileImage = json!['profile_image'] ?? USER_PROFILE_IMAGE_DEFAULT;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Profile load failed: $e');
      if (!mounted) return;
      if (_isLoading) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      } else {
        // Не оновилось після редагування: лишаємо вже показаний профіль.
        showRetrySnackBar(context, 'Не вдалося оновити профіль',
            onRetry: _load);
      }
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) _runCarsHintScroll();
    });
  }

  /// Оновлює власні дані й ролі. Без них профіль усе одно можна показати.
  Future<void> _refreshSession() async {
    try {
      await UserStorage.checkAndUpdate();
    } catch (e) {
      debugPrint('Session refresh failed: $e');
    }
  }

  @override
  void dispose() {
    _carsScrollController.dispose();
    super.dispose();
  }

  void _runCarsHintScroll() {
    if (!mounted) return;
    if (_dto.cars.length <= 1) return;
    if (!_carsScrollController.hasClients) return;

    final width = MediaQuery.of(context).size.width;
    final double offset = width * 0.1;

    _carsScrollController
        .animateTo(
      offset,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    )
        .then((_) async {
      await Future.delayed(const Duration(milliseconds: 150));
      if (!_carsScrollController.hasClients) return;
      _carsScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  /// Лише у відповідь на «Фа-Фа» з пуша. Як у гаражі: не собі й не тому,
  /// хто вийшов з клубу.
  bool get _canFaFa =>
      widget.fromFaFa &&
      _otherUserJson != null &&
      _dto.active &&
      _dto.cars.isNotEmpty;

  void _openFaFa(int carIndex) {
    final dto = CarSearchDto.fromJson({
      ..._otherUserJson!['cars'][carIndex],
      'user': _otherUserJson,
    });
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SendMentionScreen(dto: dto)),
    );
  }

  Widget build(BuildContext context) {
    if (_hasError) return TTScaffold(body: TTLoadError(onRetry: _load));

    final screenSize = MediaQuery.of(context).size;

    return TTScaffold(
      // title: '',
      floatingActionButton: _isAdmin && _otherUserJson != null
          ? GlassFabFloatingButton(
              accentColor: AccentColorCache.accentColor,
              iconPath: 'assets/svg/pencil.svg',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UpdateUserScreen(
                        dtoSearch: UserSearchDto.fromJson(_otherUserJson!)),
                  ),
                );
                if (mounted) _load(); // показати зміни після редагування
              },
            )
          : null,
      body: SingleChildScrollView(
        // Знизу місце під кнопку редагування, щоб не закривала «Фа-Фа».
        padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom +
                (_isAdmin && _otherUserJson != null ? 80 : 0)),
        child: TTNeumorphicBox(
            margin: EdgeInsets.only(top: 16, bottom: 16, left: 20, right: 12),
            padding: EdgeInsets.only(top: 0, bottom: 4, left: 0, right: 8),
            child: _isLoading
                ? const TTLoading()
                : Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(clipBehavior: Clip.none, children: [
                              Row(
                                children: [
                                  UserAvatar(
                                    radius: 65,
                                    uniqueKey: _dto.id.toString(),
                                    name: _dto.nameController.text,
                                    imageUrl: userProfileImage,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    // чтобы имя тоже переносилось
                                    child: Text(
                                      _dto.nameController.text,
                                      style: TTTextStyle.title,
                                      // .copyWith(fontSize: 15),
                                      maxLines: 3,
                                      softWrap: true,
                                    ),
                                  ),
                                ],
                              ),
                              if (_dto.isBirthdayToday)
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: TTColors.text, width: 1),
                                          color: TTColors.card,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                        ),
                                        child: SvgPicture.asset(
                                          'assets/svg/cake_outlined.svg',
                                          fit: BoxFit.scaleDown,
                                          colorFilter: ColorFilter.mode(
                                            TTColors.text,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                      // const SizedBox(width: 12),
                                      // // тут был баг: Expanded внутри Row, который сам в Row без ограничений
                                      // Flexible(
                                      //   child: Text(
                                      //     'Сьогодні святкує день народження!',
                                      //     style: TTTextStyle.subtitle
                                      //         .copyWith(fontSize: 10),
                                      //     softWrap: true,
                                      //   ),
                                      // ),
                                    ],
                                  ),
                                )
                            ]),
                            SizedBox(height: 18),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/svg/location.svg',
                                  width: 15,
                                  colorFilter: ColorFilter.mode(
                                    TTColors.text_secondary,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    _dto.citiesText ?? '',
                                    style: TTTextStyle.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InstagramLink(
                                  context: context,
                                  username:
                                      _dto.instagramNicknameController.text,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(width: 4),

                                // 👇 ВАЖНО: именно этот Expanded ограничивает ширину текста городов
                                Expanded(
                                  child: Text(''),
                                ),

                                const SizedBox(width: 8),
                                TelegramLink(
                                    context: context,
                                    username:
                                        _dto.telegramNicknameController.text),
                              ],
                            ),
                            SizedBox(height: 18),
                            Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/svg/user.svg',
                                  width: 14,
                                  colorFilter: ColorFilter.mode(
                                    TTColors.text,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _dto.occupationDescriptionController.text ==
                                            ''
                                        ? 'Не вказано'
                                        : _dto.occupationDescriptionController
                                            .text,
                                    style: TTTextStyle.subtitle
                                        .copyWith(color: TTColors.text),
                                    softWrap: true, // ✅ разрешаем перенос
                                    overflow: TextOverflow
                                        .visible, // ✅ не обрезаем текст
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Text('ggg', style: TTTextStyle.title),
                        SizedBox(height: 12),
                        // если у юзера нет машин
                        if (_dto.cars.isEmpty) const SizedBox.shrink(),

                        SizedBox(
                          // высота блока с машинами: на вузьких екранах не
                          // менше, ніж фото з підписами
                          height: max(screenSize.width * 0.72,
                                  screenSize.width * 0.43 +
                                      42 +
                                      MediaQuery.textScalerOf(context)
                                          .scale(80)) +
                              (_canFaFa ? 72 : 0),
                          child: ListView.separated(
                            controller: _carsScrollController,
                            scrollDirection: Axis.horizontal,
                            itemCount: _dto.cars.length,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final car = _dto.cars[index];
                              // пытаемся вытащить фото
                              final String imageUrl = (car.imageUrls != null &&
                                      car.imageUrls!.isNotEmpty &&
                                      car.imageUrls!.first.url != null)
                                  ? car.imageUrls!.first.url!
                                  : CAR_IMAGE_DEFAULT;

                              return TTNeumorphicBox(
                                padding: EdgeInsets.only(
                                    top: 16, bottom: 24, left: 16, right: 24),
                                width: screenSize.width * 0.83,
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    CarImageBlock(
                                      // Заглушка однакова в кількох авто, а
                                      // теги Hero мають бути різні.
                                      uniqueKey: imageUrl == CAR_IMAGE_DEFAULT
                                          ? 'profile_car_${car.id}'
                                          : null,
                                      height: screenSize.width * 0.43,
                                      imageUrl: imageUrl,
                                    ),
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              car.personalizedLicensePlateController
                                                          .text !=
                                                      ''
                                                  ? '${car.personalizedLicensePlateController.text}   |   ${car.licensePlateController.text}'
                                                  : car.licensePlateController
                                                      .text,
                                              style: TTTextStyle.subtitle
                                                  .copyWith(
                                                      color: TTColors.text),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Audi ${car.model.name} ${car.gene.name}',
                                                maxLines: 2,
                                                style: TTTextStyle.subtitle,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  // Кольорове коло
                                                  Container(
                                                    width: 16,
                                                    height: 16,
                                                    decoration: BoxDecoration(
                                                      color: Color(
                                                        int.parse(car.color.hex
                                                            .replaceFirst(
                                                                '#', '0xff')),
                                                      ),
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                          color: TTColors
                                                              .text_secondary,
                                                          width: 1),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  // Назва кольору
                                                  Flexible(
                                                    child: Text(
                                                      car.color.name,
                                                      style:
                                                          TTTextStyle.subtitle,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (_canFaFa)
                                          GlowingButton(
                                            text: 'ФА-ФА',
                                            margin:
                                                const EdgeInsets.only(top: 14),
                                            colorGrowing:
                                                AccentColorCache.accentColor,
                                            onPressed: () => _openFaFa(index),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        )
// TODO каждую машину отрисовать с полной информацией слайдинг горизонтальный
//                   CarImageBlock(
//                     imageUrl: _dto.cars,
//                     isActiveUser: isActiveUser,
//                   ),
                      ],
                    ),
                  ),
          ),
      ),
    );
  }
}
