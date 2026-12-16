import 'package:flutter/material.dart';

/// The app's root navigator key (MaterialApp.navigatorKey). Lets code
/// without a BuildContext navigate, e.g. the API client on a 401.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
