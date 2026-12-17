import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/providers/database_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/widget_launch_service.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_provider.dart';

Future<void> _runPostStartupTasks(ProviderContainer container) async {
  String currencySymbol = '\$';
  try {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(AppConstants.prefCurrencyCode) ?? 'USD';
    currencySymbol = AppConstants.supportedCurrencies
        .firstWhere(
          (c) => c.code == code,
          orElse: () => AppConstants.supportedCurrencies.first,
        )
        .symbol;
  } catch (_) {}

  try {
    await container.read(notificationServiceProvider).init();
  } catch (e) {
    debugPrint('Notifications init failed: $e');
  }

  try {
    await container
        .read(recurringEngineProvider)
        .processDueRecurringTransactions(currencySymbol: currencySymbol);
  } catch (e) {
    debugPrint('Recurring engine startup check error: $e');
  }

  try {
    await container
        .read(recurringEngineProvider)
        .checkLoanReminders(currencySymbol: currencySymbol);
  } catch (e) {
    debugPrint('Loan reminder startup check error: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge UI styling
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  final container = ProviderContainer();

  // Fast check for cold-start home screen widget intent before first route renders
  try {
    await WidgetLaunchService.init();
  } catch (e) {
    debugPrint('Widget launch service init error: $e');
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const FinTrackApp(),
    ),
  );

  // Run notifications, recurring bills, and loan reminder checks asynchronously without blocking first frame
  unawaited(_runPostStartupTasks(container));
}

class FinTrackApp extends ConsumerWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
