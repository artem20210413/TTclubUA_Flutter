import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tt_club_ua/Storage/Search/ImageUrlDto.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/generalModule.dart';
import 'package:tt_club_ua/api/routs/user.dart';
import 'package:tt_club_ua/api/routs/root.dart';
import 'package:tt_club_ua/config/HardConfig.dart';
import 'package:tt_club_ua/config/LoadingTypeConfig.dart';
import 'package:tt_club_ua/config/default.dart';
import 'package:tt_club_ua/pages/Nav/Admin.dart';

import '../../Storage/Cache/AccentColorCache.dart';
import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../api/routs.dart';
import '../../api/routs/Dto/Car/CarDto.dart';
import '../../api/routs/Dto/User/UserUpdateDto.dart';
import '../../api/routs/auth.dart';
import '../../api/routs/car/car.dart';
import '../../components/TTLoading.dart';
import '../../components/TTNeumorphicBox.dart';
import '../../components/buttons/CircleButton.dart';
import '../../components/buttons/GlowingButton.dart';
import '../../components/card/CarImageBlock.dart';
import '../../components/card/UserAvatar.dart';
import '../../components/inputs/BigTextInput.dart';
import '../../components/viewers/ChangePasswordSection.dart';
import '../../components/viewers/ColorAccentPicker.dart';
import '../../components/viewers/ConfirmAndRun.dart';
import '../../components/viewers/InstagramLink.dart';
import '../../components/viewers/PhotoActionsButton.dart';
import '../../components/viewers/PickAndCropImage.dart';
import '../../components/viewers/TelegramLink.dart';
import 'Admin/User/FinanceScreen.dart';
import 'User/EditCarScreen.dart';
import 'User/ProfileEditPage.dart';

class User extends StatefulWidget {
  const User({super.key});

  @override
  State<User> createState() => _UserState();
}

class _UserState extends State<User> {
  late UserUpdateDto _dto;
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = true;
  bool _canOpenAdminPanel = false;
  Color accentColorButton = Colors.white;
  late List<String> _carImages;
  int _logoutTapCount = 0;

  String userProfileImage = USER_PROFILE_IMAGE_DEFAULT;

  late final ScrollController _carsScrollController;

  void initState() {
    super.initState();

    _carsScrollController = ScrollController();
    _load();
  }

  @override
  void dispose() {
    _carsScrollController.dispose();
    super.dispose();
  }

  @override
  Future<void> _load() async {
    await UserStorage.checkAndUpdate();
    final profileImage = await UserStorage.getProfileImagee();
    final dynamic json = await UserStorage.getUserInfo();
    final canOpenAdminPanel = await UserStorage.canOpenAdminPanel();

    setState(() {
      _dto = UserUpdateDto.fromJson(json);
      accentColorButton = AccentColorCache.accentColor;
      userProfileImage = profileImage ?? userProfileImage;
      _canOpenAdminPanel = canOpenAdminPanel;

      _isLoading = false;

      _carImages = _dto.cars.map((car) {
        if (car.imageUrls != null &&
            car.imageUrls!.isNotEmpty &&
            car.imageUrls!.first.url != null) {
          return car.imageUrls!.first.url!;
        }
        return CAR_IMAGE_DEFAULT;
      }).toList();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) _runCarsHintScroll();
    });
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

  Future<void> _logout() async {
    _logoutTapCount++;
    if (!LoadingTypeConfig.hasLogout) {
      MessageModule(
        context,
        'З TT Club UA просто так не звалиш. У публічній версії ця кнопка — лише для краси.',
        MessageType.error,
      );
    }

    if (LoadingTypeConfig.hasLogout || _logoutTapCount > 5) {
      await UserStorage.clearUserInfo();
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _deleteAccount() async {
    if (!LoadingTypeConfig.hasDeletedAccount) {
      MessageModule(
        context,
        'Ти що, страх втратив? Зараз як дамо пизди!',
        // Ти що, страх втратив? Зараз як дамо пизди! У публічній версії аккаунт не видаляється. Смикай адміна, якщо такий сміливий
        MessageType.error,
      );
      return;
    }

    final token = await UserStorage.getToken();
    final res = await API_DELETE_ACCOUNT(token);
    final isSuccess = await CHECK_API(res, context);

    if (isSuccess) {
      MessageModule(
        context,
        'Всі дані успішно видалено',
        MessageType.information,
      );
    } else {
      MessageModule(
        context,
        'Видалити не вийшло',
        MessageType.error,
      );
    }
    await UserStorage.clearUserInfo();
    Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _pickAndUploadImage() async {
    if (!LoadingTypeConfig.hasChangePhoto) {
      MessageModule(
        context,
        'Ти і так вогонь!',
        MessageType.success,
      );
      return;
    }

    final File? croppedFile = await pickAndCropImage(
      context: context,
      aspectRatio: 1,
    );

    if (croppedFile == null) return;

    final token = await UserStorage.getToken();
    final res = await UPLOAD_USER_PHOTO(token, croppedFile.path);
    final isSuccess = await CHECK_API(res, context);

    if (isSuccess) {
      final newImageUrl = jsonDecode(res.body)['data']['profile_image'];
      setState(() {
        userProfileImage = newImageUrl;
      });
    }
  }

  Future<void> _deleteProfileImage() async {
    if (!LoadingTypeConfig.hasChangePhoto) {
      MessageModule(
        context,
        'Без фото не можна — як ми тебе в потоці впізнаємо? Залиш як є, бро.',
        MessageType.error,
      );
      return;
    }

    final token = await UserStorage.getToken();

    final res = await DELETE_USER_PHOTO(token);
    final isSuccess = await CHECK_API(res, context);

    if (isSuccess) {
      // если бэк вернёт нового юзера — можно обновить локально
      try {
        final body = jsonDecode(res.body);
        if (body['data'] != null && body['data']['user'] != null) {
          UserStorage.saveUserInfo(body['data']['user']);
        }
      } catch (_) {}

      setState(() {
        userProfileImage = USER_PROFILE_IMAGE_DEFAULT;
      });

      MessageModule(
        context,
        'Фото профілю успішно видалено',
        MessageType.success,
      );
    } else {
      MessageModule(
        context,
        'Не вдалося видалити фото',
        MessageType.error,
      );
    }
  }

  /// Інфа про збірку для баг-репортів: версія+білд, платформа, тип збірки.
  String get _buildInfo =>
      'TT Club UA ${HardConfig.version} · ${buildEnvironment()} · ${LoadingTypeConfig.type.name}';

  Future<void> _copyBuildInfo() async {
    await Clipboard.setData(ClipboardData(text: _buildInfo));
    if (!mounted) return;
    MessageModule(
      context,
      'Інформацію про збірку скопійовано',
      MessageType.information,
    );
  }

  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return _isLoading
        ? const TTLoading()
        : SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.only(
                  top: 20, right: 20, bottom: 110, left: 20),
              child: Column(
                children: [
                  SizedBox(height: DeviceInsetsCache.viewPaddingTop),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Row(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 20, bottom: 20),
                                      child: UserAvatar(
                                        radius: 65,
                                        name: _dto.nameController.text,
                                        imageUrl: userProfileImage,
                                      ),
                                    ),

                                    // ОДНА кнопка "действия с фото"
                                    Positioned(
                                      left: 0,
                                      bottom: 0,
                                      child: PhotoActionsButton(
                                        title: 'Фото профілю',
                                        accentColor: accentColorButton,
                                        onChange: _pickAndUploadImage,
                                        onDelete: (userProfileImage !=
                                                USER_PROFILE_IMAGE_DEFAULT)
                                            ? () {
                                                ConfirmAndRun(
                                                  context: context,
                                                  dialogTitle: 'Видалити фото?',
                                                  dialogMessage:
                                                      'Точно видалити фото профілю?',
                                                  action: _deleteProfileImage,
                                                );
                                              }
                                            : null,
                                      ),
                                    ),
                                  ],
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
                          ),
                        ],
                      ),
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
                            username: _dto.instagramNicknameController.text,
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/svg/phone.svg',
                                  height: 15,
                                  colorFilter: ColorFilter.mode(
                                    TTColors.text_secondary,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  LoadingTypeConfig.personalInformationMask(
                                      _dto.phoneController.text ?? '',
                                      defaultValue: '380 (XX) XXX-XX-XX'),
                                  style: TTTextStyle.subtitle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          TelegramLink(
                            context: context,
                            username: _dto.telegramNicknameController.text,
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/svg/cake_outlined.svg',
                                  height: 15,
                                  colorFilter: ColorFilter.mode(
                                    TTColors.text_secondary,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  LoadingTypeConfig.personalInformationMask(
                                      _dto.birthDateController.text ?? '',
                                      defaultValue: '0000-00-00'),
                                  style: TTTextStyle.subtitle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SvgPicture.asset(
                            'assets/svg/user.svg',
                            height: 15,
                            colorFilter: ColorFilter.mode(
                              TTColors.text_secondary,
                              BlendMode.srcIn,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _dto.occupationDescriptionController.text ?? '',
                              style: TTTextStyle.subtitle,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 3,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 18),
                    ],
                  ),
                  // Text('ggg', style: TTTextStyle.title),
                  SizedBox(height: 12),
                  // if (_dto.cars.isEmpty) const SizedBox.shrink(),
                  if (!_dto.cars.isEmpty)
                    SizedBox(
                      height:
                          screenSize.width * 0.78, // высота блока с машинами
                      child: ListView.separated(
                        controller: _carsScrollController,
                        scrollDirection: Axis.horizontal,
                        itemCount: _dto.cars.length,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          CarDto car = _dto.cars[index];
                          String imageUrl = _carImages[index];

                          Future<void> _pickAndUploadImageCar(
                              CarDto car) async {
                            if (!LoadingTypeConfig.hasChangePhoto) {
                              MessageModule(
                                context,
                                'Твоя ТТ-шка і так вогонь!',
                                MessageType.success,
                              );
                              return;
                            }
                            final File? croppedFile = await pickAndCropImage(
                              context: context,
                              aspectRatio: 4 / 3,
                            );

                            if (croppedFile == null) return;

                            final token = await UserStorage.getToken();
                            final res = await CAR_ADD_COLLECTION(
                              token,
                              car.id ?? 0,
                              croppedFile.path,
                            );

                            final isSuccess = await CHECK_API(res, context);
                            if (isSuccess) {
                              final body = jsonDecode(res.body);
                              final newImage = ImageUrlDto.fromJson(
                                  body['data']['imageUrls'].first);
                              final newImageUrl = newImage.url;
                              car.imageUrls?.clear();
                              car.imageUrls.add(newImage);
                              setState(() {
                                // _dto.cars[index].imageUrls.add(newImage);
                                _carImages[index] = newImageUrl;

                                // car.imageUrls?.clear();
                                // car.imageUrls?.add(ImageUrlDto(url: newImageUrl));
                              });
                            }
                          }

                          Future<void> _deleteCarImage(CarDto car) async {
                            if (!LoadingTypeConfig.hasChangePhoto) {
                              MessageModule(
                                context,
                                'Без фото не можна — як ми тебе в потоці впізнаємо? Залиш як є, бро.',
                                MessageType.error,
                              );
                              return;
                            }
                            if (car.imageUrls == null || car.imageUrls!.isEmpty)
                              return;

                            final token = await UserStorage.getToken();

                            final res = await CAR_IMAGE_DELETE(token,
                                car); // пример по аналогии с GOODS_IMAGE_DELETE
                            final isSuccess = await CHECK_API(res, context);

                            if (isSuccess) {
                              _carImages[index] = CAR_IMAGE_DEFAULT;

                              setState(() {
                                imageUrl =
                                    CAR_IMAGE_DEFAULT; // убираем фото локально
                                // при следующем build imageUrl станет CAR_IMAGE_DEFAULT
                              });

                              MessageModule(
                                context,
                                'Фото успішно видалено',
                                MessageType.information,
                              );
                            } else {
                              MessageModule(
                                context,
                                'Не вдалося видалити фото',
                                MessageType.error,
                              );
                            }
                          }

                          return TTNeumorphicBox(
                            padding: EdgeInsets.only(
                                top: 16, bottom: 24, left: 16, right: 24),
                            width: screenSize.width * 0.9,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    CarImageBlock(
                                      height: screenSize.width * 0.45,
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
                                      ],
                                    ),
                                  ],
                                ),
                                Positioned(
                                  left: -15,
                                  bottom: 60,
                                  child: PhotoActionsButton(
                                    title: 'Фото Audi: ' +
                                        car.personalizedLicensePlateController
                                            .text,
                                    accentColor: accentColorButton,
                                    onChange: () => _pickAndUploadImageCar(car),
                                    onDelete:
                                        (_carImages[index] != CAR_IMAGE_DEFAULT)
                                            ? () {
                                                ConfirmAndRun(
                                                  context: context,
                                                  dialogTitle: 'Видалити фото?',
                                                  dialogMessage:
                                                      'Точно видалити фото профілю?',
                                                  action: () =>
                                                      _deleteCarImage(car),
                                                );
                                              }
                                            : null,
                                    additionally:
                                        !LoadingTypeConfig.showProfileEditPage
                                            ? null
                                            : ListTile(
                                                contentPadding: EdgeInsets.zero,
                                                leading: SvgPicture.asset(
                                                  width: 30,
                                                  height: 30,
                                                  'assets/svg/pencil.svg',
                                                  colorFilter: ColorFilter.mode(
                                                    accentColorButton,
                                                    BlendMode.srcIn,
                                                  ),
                                                ),
                                                title: Text(
                                                  'Редагувати',
                                                  style: TTTextStyle.subtitle,
                                                ),
                                                onTap: () async {
                                                  Navigator.pop(context);
                                                  final result =
                                                      await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => EditCarScreen(
                                                          car:
                                                              car), // Передаємо твій CarDto
                                                    ),
                                                  );

                                                  if (result == true) {
                                                    _load(); // Твій метод оновлення списку машин
                                                  }
                                                },
                                              ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                  Padding(
                    padding: EdgeInsets.only(top: 15),
                    child: ColorAccentPicker(
                      onChanged: (color) {
                        setState(() => accentColorButton = color);
                      },
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.only(top: 20),
                    child:
                        ChangePasswordSection(accentColor: accentColorButton),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: GlowingButton(
                            text: 'Вихід',
                            colorGrowing: TTColors.text_secondary,
                            onPressed: () {
                              ConfirmAndRun(
                                context: context,
                                dialogTitle: 'Вийти з акаунту?',
                                dialogMessage:
                                    'Ви впевнені, що хочете вийти зі свого облікового запису?',
                                action: _logout, // 👈 тут просто передаём метод
                              );
                            },
                            // isLoading: _isLoadingSubmit,
                          ),
                        ),
                        if (LoadingTypeConfig.showProfileEditPage)
                          Expanded(
                            flex: 3,
                            child: GlowingButton(
                              margin: EdgeInsets.only(left: 30),
                              text: 'Редагувати',
                              colorGrowing: accentColorButton,
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProfileEditPage(),
                                  ),
                                );
                                if (result == true) _load();

                                // Navigator.push(
                                //   context,
                                //   MaterialPageRoute(
                                //     builder: (context) => const ProfileEditPage(),
                                //   ), // Переход на экран публикаций
                                // );
                              },
                              // isLoading: _isLoadingSubmit,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_canOpenAdminPanel)
                    GlowingButton(
                      margin: const EdgeInsets.only(top: 20),
                      text: 'Для адміна',
                      colorGrowing: accentColorButton,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const Admin(),
                          ), // Переход на экран публикаций
                        );
                      },
                    ),

                  if (LoadingTypeConfig.showFinanceScreen)
                    GlowingButton(
                      margin: const EdgeInsets.only(top: 20),
                      text: 'Мої відрахування',
                      colorGrowing: accentColorButton,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                FinanceScreen(userId: _dto.id),
                          ),
                        );
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 34),
                    child: Center(
                      child: GestureDetector(
                        onTap: () {
                          ConfirmAndRun(
                            context: context,
                            dialogTitle: 'Видалити акаунт?',
                            dialogMessage:
                                'Цю дію неможливо скасувати. Ваш профіль і всі дані будуть видалені назавжди.',
                            action:
                                _deleteAccount, // 👈 тут просто передаём метод
                          );
                        },
                        child: Text(
                          'Видалити акаунт назавжди',
                          style: TTTextStyle.subtitle,
                        ),
                      ),
                    ),
                  ),
                  // Малопомітна версія збірки; тап копіює повну інфу.
                  Padding(
                    padding: const EdgeInsets.only(top: 28),
                    child: Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _copyBuildInfo,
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
                  ),

                  // TileButton(
                  //   icon: Icons.payment_outlined,
                  //   title: 'Фінанси',
                  //   onTap: () {
                  //
                  //     Navigator.push(
                  //       context,
                  //       MaterialPageRoute(
                  //         builder: (context) => FinanceScreen(userDto: _dto),
                  //       ),
                  //     );
                  //   },
                  // ),
                ],
              ),
            ),
          );
  }
}
