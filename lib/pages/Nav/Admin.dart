import 'dart:convert';
import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:tt_club_ua/pages/Nav/Admin/Event/EventsScreen.dart';
import 'package:tt_club_ua/pages/Nav/Admin/Merch/MerchScreen.dart';
import 'package:tt_club_ua/pages/Nav/Admin/Partners/PartnersAdminScreen.dart';
import 'package:tt_club_ua/pages/Nav/Admin/Publication/PublicationsScreen.dart';
import 'package:tt_club_ua/pages/Nav/Admin/System/SystemPage.dart';

import '../../Storage/UserStorage.dart';
import '../../api/routs/registaion.dart';
import '../../api/routs/root.dart';
import '../../api/routs/user.dart';
import '../../components/TTLoading.dart';
import '../../components/generalModule.dart';
import '../../components/interface/SearchBarWidgetState.dart';
import '../../components/interface/TileButton.dart';
import '../../components/layout/TTScaffold.dart';
import '../../components/viewers/ConfirmAndRun.dart';
import '../../config/default.dart';
import 'Admin/Approve/ApproveScreen.dart';
import 'Admin/Costs/CostsListScreen.dart';
import 'Admin/Publication/CreatePostScreen.dart';
import 'Admin/User/SearchUser.dart';

class Admin extends StatefulWidget {
  const Admin({super.key});

  @override
  State<Admin> createState() => _AdminState();
}

class _AdminState extends State<Admin> {
  final TextEditingController _searchController = TextEditingController();
  var countRegistration = 0;
  var isLoadingExcel = false;

  /// Moderators (copywriter roles) can open the panel too, but only admins
  /// see user search, approvals, costs, statistics and the Excel export.
  bool _isAdmin = false;
  bool _isAccessLoaded = false;

  // void _performSearch() {
  //   String searchText = _searchController.text.trim();
  //   if (searchText.isNotEmpty) {
  //     print("Поиск: $searchText"); // Здесь можно добавить реальный поиск
  //   }
  // }

  @override
  void initState() {
    super.initState();
    _loadAccess();
  }

  Future<void> _loadAccess() async {
    final canOpen = await UserStorage.canOpenAdminPanel();
    if (!mounted) return;
    if (!canOpen) {
      MessageModule(
          context, 'У вас немає прав для цієї дії', MessageType.error);
      Navigator.pop(context);
      return;
    }

    final isAdmin = await UserStorage.isAdmin();
    if (!mounted) return;
    setState(() {
      _isAdmin = isAdmin;
      _isAccessLoaded = true;
    });

    if (isAdmin) _loadRegistration();
  }

  void _loadRegistration() async {
    final token = await UserStorage.getToken();
    final res = await REGISTRATION_COUNT(token);
    if (!mounted) return;

    bool isSuccess = await CHECK_API(res, context);
    if (!mounted) return;

    if (isSuccess) {
      setState(() {
        countRegistration = jsonDecode(res.body)['data']['count'] ?? 0;
      });
    } else {
      MessageModule(
          context, 'Затвердженя не успішно отримано', MessageType.error);
    }
  }

  void _performSearch() {
    String searchText = _searchController.text.trim();
    // if (searchText.isNotEmpty) {
    // Переход на страницу результатов
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchUserScreen(searchQuery: searchText),
      ),
    );
    // }
  }

  Future<void> _export_users() async {
    setState(() {
      isLoadingExcel = true;
    });
    final token = await UserStorage.getToken();
    final res = await USER_EXPORT(token);

    bool isSuccess = await CHECK_API(res, context);

    if (isSuccess) {
      MessageModule(
          context, 'запит надіслано до телеграму', MessageType.success);
    } else {
      MessageModule(context, 'Щось не то..', MessageType.error);
    }
    setState(() {
      isLoadingExcel = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAccessLoaded) {
      return const TTScaffold(title: '', body: TTLoading());
    }

    return TTScaffold(
      title: '',
      body: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          // mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(height: 10),
            if (_isAdmin) ...[
              SearchBarWidget(
                controller: _searchController,
                onSearch: _performSearch,
              ),
              SizedBox(height: 10),
            ],
            if (_isAdmin)
              TileButton(
                  icon: Icons.check_circle_outline,
                  title: 'Затвердити учасників',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) =>
                              ApproveScreen()), // Переход на экран публикаций
                    );
                  },
                  iconColor: Colors.green,
                  newCount: countRegistration),
            if (_isAdmin)
              TileButton(
                icon: Icons.payment_outlined,
                iconColor: Colors.white,
                title: 'Витрати',
                // iconColor: COLOR_FIRST_LITE,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            CostsListScreen()), // Переход на экран публикаций
                  );
                },
              ),
            TileButton(
              icon: Icons.article,
              title: 'Публікації',
              iconColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          EventsScreen()), // Переход на экран публикаций
                );
              },
            ),
            TileButton(
              icon: Icons.front_hand_outlined,
              title: 'Партнери',
              iconColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          PartnersAdminScreen()), // Переход на экран публикаций
                );
              },
            ),
            TileButton(
              icon: Icons.local_mall,
              title: 'Мерч',
              iconColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MerchScreen()),
                );
              },
            ),
            if (_isAdmin)
              TileButton(
                icon: Icons.show_chart,
                title: 'Статистика',
                iconColor: Colors.white,
                isLoading: isLoadingExcel,
                // onTap: () => {_export_users()},
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          SystemPage()), // Переход на экран публикаций
                ),
              ),
            if (_isAdmin)
              TileButton(
                icon: Icons.download_sharp,
                title: 'Завантажте всіх учасників в Excel',
                iconColor: Colors.white,
                isLoading: isLoadingExcel,
                // onTap: () => {_export_users()},
                onTap: () => ConfirmAndRun(
                  context: context,
                  action: _export_users,
                  dialogTitle: 'Експорт Excel',
                  dialogMessage:
                      'Ви дійсно хочете відправити Excel-файл до Telegram?',
                ),
              ),

            // ElevatedButton(
            //   onPressed: () {
            //     // Navigator.pushReplacementNamed(context, '/user');
            //     // Navigator.pushNamed(context, '/user');
            //     // Navigator.popAndPushNamed(context, '/user');
            //     // Navigator.pushNamedAndRemoveUntil(
            //     //     context, '/user', (route) => true);
            //   },
            //   child: const Text('User'),
            // ),
          ],
        ),
      ),
    );
  }
//
// void _onSearch() {
//   String searchText = _controller.text.trim();
//   if (searchText.isNotEmpty) {
//     print("Поиск: $searchText"); // Тут можно заменить на свой обработчик
//   }
// }
}
