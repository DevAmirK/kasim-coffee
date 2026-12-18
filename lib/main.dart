import 'widgets/coffee_intro.dart';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

import 'data/product_links.dart';

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local_storage_service.dart';
import 'data/auth_store.dart';
import 'models/user.dart';
import 'screens/root_screen.dart';
import 'providers/settings_provider.dart';

import 'blocs/cart_bloc.dart';

import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    AppLinks().uriLinkStream.listen(
      ProductLinks.pending.receive,
      onError: (Object error) => debugPrint('Invalid product link'),
    );
  }
  final preferences = await SharedPreferences.getInstance();
  final settings = SettingsProvider(LocalStorageService(preferences));
  runApp(
    KasimCoffeeApp(
      settings: settings,
      initialUser: await AuthStore.initialize(),
    ),
  );
}

class KasimCoffeeApp extends StatelessWidget {
  const KasimCoffeeApp({super.key, required this.settings, this.initialUser});

  final SettingsProvider settings;
  final User? initialUser;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        ChangeNotifierProvider.value(value: settings),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, child) => MaterialApp(
          title: 'Kasim Coffee',
          builder: (context, child) => CoffeeIntro(child: child!),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {
              ...const MaterialScrollBehavior().dragDevices,
              PointerDeviceKind.mouse,
            },
          ),
          home: initialUser == null
              ? const LoginScreen()
              : RootScreen(user: initialUser!),
        ),
      ),
    );
  }
}
