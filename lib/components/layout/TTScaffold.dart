import 'package:flutter/material.dart';

import '../../Storage/Cache/DeviceInsetsCache.dart';
import '../../config/default.dart';

class TTScaffold extends StatelessWidget {
  final String? title;
  final Widget body;
  final bool showBack;
  final Color backgroundColor;
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final VoidCallback? onBackPressed;
  final List<Widget>? actions;
  final double toolbarHeight;

  const TTScaffold({
    super.key,
    this.title = null,
    required this.body,
    this.showBack = true,
    this.backgroundColor = const Color(0xFF2B2F35),
    this.bottom,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.floatingActionButtonLocation,
    this.onBackPressed,
    this.actions,
    this.toolbarHeight = 32,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: TTColors.background,
        extendBody: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: toolbarHeight,
          actions: actions,
          centerTitle: true,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: showBack
              ? IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: onBackPressed ?? () => Navigator.pop(context, true),
                )
              : null,
          title: title != null
              ? Text(
                  title!,
                  style: TTTextStyle.title18,
                )
              : null,
          bottom: bottom,
        ),
        body: body,
        floatingActionButton: floatingActionButton,
        floatingActionButtonLocation: floatingActionButtonLocation,
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}
