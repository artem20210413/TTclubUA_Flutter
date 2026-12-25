import 'dart:io';
import 'dart:ui';

import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tt_club_ua/Storage/UserStorage.dart';
import 'package:tt_club_ua/components/generalModule.dart';
import 'package:tt_club_ua/config/default.dart';
import 'package:tt_club_ua/pages/Nav/Home.dart';
import 'package:tt_club_ua/pages/Nav/Admin.dart';
import 'package:tt_club_ua/pages/Nav/Mention.dart';
import 'package:tt_club_ua/pages/Nav/User.dart';

import '../Services/PushNotificationService.dart';
import '../Storage/Cache/DeviceInsetsCache.dart';
import '../components/buttons/FaFaNavButton.dart';
import '../components/buttons/NavCircleButton.dart';
import 'AppUpdateService.dart';
import 'Nav/Calendar.dart';
import 'Nav/Information.dart';
import 'Nav/Mention/QuickFaFaScreen.dart';

class Nav extends StatefulWidget {
  const Nav({super.key});

  @override
  State<Nav> createState() => NavState();
}

class NavState extends State<Nav> {
  static const _profileTab = 3;
  static const _mentionTab = 4;

  static const List<({String icon, String label})> _tabs = [
    (icon: 'assets/svg/home.svg', label: 'Головна'),
    (icon: 'assets/svg/calendar.svg', label: 'Календар'),
    (icon: 'assets/svg/info.svg', label: 'Інформація'),
    (icon: 'assets/svg/user.svg', label: 'Профіль'),
  ];

  /// Світлі годинник і значки: на вкладках немає AppBar, який задав би їх сам.
  static const _statusBarStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS
  );

  int _currentIndex = 0;
  bool _isAdmin = false; // Значение по умолчанию
  bool _isLoading = true; // Loading state
  List<Widget> _screens = [];
  bool isNavigationButtonsAndroid = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    PushNotificationService().syncToken();
    Future.microtask(() {
      if (mounted) {
        AppUpdateService.check(context);
      }
    });
    // After the first frame, so a push opened from a cold start can push
    // its screen on top of Nav.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PushNotificationService().onNavMounted();
    });
  }

  @override
  void dispose() {
    PushNotificationService().onNavDisposed();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    DeviceInsetsCache.init(context);
  }

  void setTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return _isLoading
        ? Scaffold(body: CenterLoadingModule)
        : AnnotatedRegion<SystemUiOverlayStyle>(
            value: _statusBarStyle,
            child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: !DeviceInsetsCache.isNavigationButtonsAndroid,
              child: Theme(
                data: floatingMessagesTheme(Theme.of(context)),
                child: Scaffold(
                  backgroundColor: TTColors.background,
                  extendBody: true,
                  // appBar: AppBar(
                  //   toolbarHeight: 20,
                  //   backgroundColor: Colors.transparent,
                  //   surfaceTintColor: Colors.transparent,
                  // ),
                  body: _screens[_currentIndex],

                  // ADD: центральная кнопка под вырез
                  floatingActionButtonLocation:
                      FloatingActionButtonLocation.centerDocked,
                  // З відкритою клавіатурою Scaffold підняв би кнопку над нею.
                  // Порожнє місце замість null — щоб не було анімації появи.
                  floatingActionButton: isKeyboardOpen
                      ? const SizedBox.square(dimension: FaFaNavButton.size)
                      : FaFaNavButton(
                          isActive: _currentIndex == _mentionTab,
                          onTap: () => setTab(_mentionTab),
                          onLongPress: () => QuickFaFaScreen.open(context),
                        ),

                  bottomNavigationBar: AnimatedBottomNavigationBar.builder(
                    itemCount: _tabs.length,
                    activeIndex: _currentIndex,
                    onTap: setTab,
                    height: 80,
                    backgroundColor: TTColors.background_second.withOpacity(0.5),
                    gapLocation: GapLocation.center,
                    // Кнопка + по 8 з кожного боку.
                    gapWidth: FaFaNavButton.size + 16,
                    notchSmoothness: NotchSmoothness.verySmoothEdge,
                    leftCornerRadius: 24,
                    rightCornerRadius: 24,
                    splashColor: Colors.transparent,
                    splashRadius: 0,
                    elevation: 0,
                    // shadow: BoxShadow(
                    //   color: Colors.white.withOpacity(0.12),
                    //   blurRadius: 32,
                    //   spreadRadius: -4,
                    // ),
                    borderColor: TTColors.input,
                    borderWidth: 1.8,
                    scaleFactor: 0.0,
                    tabBuilder: (index, isActive) => NavCircleButton(
                      iconAsset: _tabs[index].icon,
                      label: _tabs[index].label,
                      isActive: isActive,
                    ),
                  ),
                ),
              ),
            ),
            ),
          );
  }

  Future<void> _loadUser() async {
    final isAdmin = await UserStorage.whereInRole([UserRole.admin]);

    setState(() {
      _isAdmin = isAdmin ?? _isAdmin;
    });
    _fetchScreens();

    setState(() {
      _isLoading = false;
    });
  }

  void _fetchScreens() {
    setState(() {
      // Перші чотири — вкладки панелі в порядку _tabs, Mention відкриває
      // лише центральна кнопка.
      _screens = [
        Home(onProfileTap: () => setTab(_profileTab)),
        const Calendar(),
        const Information(),
        const User(),
        const Mention(),
      ];
    });
  }
}

//           // Positioned.fill(
//           //   child: ClipRRect(
//           //     borderRadius: BorderRadius.circular(24),
//           //     child: BackdropFilter(
//           //       filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
//           //       child: Container(
//           //         decoration: BoxDecoration(
//           //           border: Border.all(
//           //             color: Colors.white.withOpacity(0.1),
//           //             width: 2,
//           //           ),
//           //           gradient: LinearGradient(
//           //             begin: Alignment.topCenter,
//           //             end: Alignment.bottomCenter,
//           //             colors: [
//           //               Colors.white.withOpacity(0.12),
//           //               Colors.transparent,
//           //             ],
//           //           ),
//           //         ),
//           //       ),
//           //     ),
//           //   ),
//           // ),
