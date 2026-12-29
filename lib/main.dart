import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/bindings/initial_binding.dart';
import 'app/core/theme/app_theme.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/services/appearance_service.dart';
import 'app/services/push_service.dart';
import 'app/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await _initializeSupabase();
  runApp(const DirectBiteApp());
  PushService.start();
}

Future<void> _initializeSupabase() async {
  try {
    final raw = await rootBundle.loadString('assets/supabase_config.json');
    final config = jsonDecode(raw) as Map<String, dynamic>;
    final url = (config['url'] as String?)?.trim() ?? '';
    final anonKey = (config['anonKey'] as String?)?.trim() ?? '';
    if (!url.startsWith('https://') || anonKey.isEmpty) return;
    await Supabase.initialize(url: url, publishableKey: anonKey, debug: false);
  } catch (_) {
    // The demo catalogue remains available when Supabase is not configured.
  }
}

class DirectBiteApp extends StatelessWidget {
  const DirectBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Needed before the first frame, so earlier than the other services.
    Get.put(StorageService(), permanent: true);
    final appearance = Get.put(AppearanceService(), permanent: true);
    return Obx(() {
      final dark = appearance.isDark.value;
      return GetMaterialApp(
        title: 'DirectBite',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current,
        // Dark status bar icons on light pages, and the other way round.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          child: child!,
        ),
        initialBinding: InitialBinding(),
        initialRoute: AppRoutes.home,
        getPages: AppPages.routes,
        defaultTransition: Transition.cupertino,
        transitionDuration: const Duration(milliseconds: 320),
        locale: const Locale('en', 'PK'),
        fallbackLocale: const Locale('en', 'US'),
      );
    });
  }
}
