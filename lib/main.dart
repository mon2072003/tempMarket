import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/localization/app_localizations.dart';
import 'core/services/supabase_service.dart';
import 'core/auth/password_recovery_controller.dart';

// ViewModels
import 'viewmodels/theme_viewmodel.dart';
import 'viewmodels/localization_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/products_viewmodel.dart';
import 'viewmodels/cart_viewmodel.dart';
import 'viewmodels/orders_viewmodel.dart';
import 'viewmodels/notifications_viewmodel.dart';

// Views
import 'views/auth/login_view.dart';
import 'views/main_navigation_view.dart';
import 'views/auth/password_update_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final service = SupabaseService();
  final passwordRecovery = PasswordRecoveryController()
    ..inspectInitialUri(Uri.base);
  await service.initialize();
  if (service.isInitialized) {
    passwordRecovery.listenTo(service.client.auth.onAuthStateChange);
  }
  final preferences = await SharedPreferences.getInstance();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeViewModel(
            initialThemeMode: preferences.getBool('local_dark_mode') == true
                ? ThemeMode.dark
                : ThemeMode.light,
            savedPrimaryColor: preferences.getInt('local_theme_primary'),
            savedSecondaryColor: preferences.getInt('local_theme_secondary'),
            savedAccentColor: preferences.getInt('local_theme_accent'),
          )..loadBrandSettings(),
        ),
        ChangeNotifierProvider(
          create: (_) => LocalizationViewModel(
            initialLocale: Locale(
              preferences.getString('local_language_code') ?? 'ar',
            ),
          ),
        ),
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider<PasswordRecoveryController>(
          create: (_) => passwordRecovery,
        ),
        ChangeNotifierProvider(create: (_) => ProductsViewModel()),
        ChangeNotifierProvider(create: (_) => CartViewModel()),
        ChangeNotifierProvider(create: (_) => OrdersViewModel()),
        ChangeNotifierProvider(create: (_) => NotificationsViewModel()),
      ],
      child: const MultiStoreCommerceApp(),
    ),
  );
}

class MultiStoreCommerceApp extends StatelessWidget {
  const MultiStoreCommerceApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeVM = Provider.of<ThemeViewModel>(context);
    final locVM = Provider.of<LocalizationViewModel>(context);

    return MaterialApp(
      title: themeVM.currentBrand.brandNameEn.isEmpty
          ? 'tempMarket'
          : themeVM.currentBrand.brandNameEn,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getLightTheme(themeVM.currentBrand),
      darkTheme: AppTheme.getDarkTheme(themeVM.currentBrand),
      themeMode: themeVM.themeMode,
      locale: locVM.currentLocale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final passwordRecovery = context.watch<PasswordRecoveryController>();
    if (passwordRecovery.isRecoveryPending) {
      return PasswordUpdateView(onCompleted: passwordRecovery.complete);
    }
    final authVM = Provider.of<AuthViewModel>(context);
    if (!authVM.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return authVM.isAuthenticated
        ? const MainNavigationView()
        : const LoginView();
  }
}
