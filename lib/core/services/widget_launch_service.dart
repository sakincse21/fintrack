import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../features/quick_add/presentation/quick_add_sheet.dart';
import '../router/app_router.dart';

class WidgetLaunchService {
  static const MethodChannel _channel = MethodChannel('com.fintrack.app/widget');

  static String? _pendingType;
  static bool _isAppReady = false;

  /// Returns and clears any pending quick-add transaction type.
  static String? consumePendingType() {
    final type = _pendingType;
    _pendingType = null;
    return type;
  }

  /// Current pending type without clearing it.
  static String? get pendingType => _pendingType;

  /// Marks that the app has finished initial startup (splash screen) and is on dashboard.
  static void markAppReady() {
    _isAppReady = true;
  }

  /// Manually sets pending type for testing or programmatic routing.
  @visibleForTesting
  static void setPendingTypeForTesting(String? type) {
    _pendingType = type;
  }

  @visibleForTesting
  static void resetForTesting() {
    _pendingType = null;
    _isAppReady = false;
  }

  /// Initializes the method channel listener and checks for cold-start launch intents.
  static Future<void> init() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onQuickAdd') {
        final type = call.arguments as String?;
        if (type != null) {
          handleQuickAdd(type);
        }
      }
    });

    try {
      final initialType = await _channel.invokeMethod<String>('getInitialQuickAddType');
      if (initialType != null && initialType.isNotEmpty) {
        _pendingType = initialType;
      }
    } catch (e) {
      debugPrint('Widget launch channel check skipped/unavailable: $e');
    }
  }

  /// Handles a quick add request either immediately or queues it for after splash.
  static void handleQuickAdd(String type) {
    if (_isAppReady) {
      openQuickAdd(type);
    } else {
      _pendingType = type;
    }
  }

  /// Opens the QuickAddSheet bottom sheet modal with the chosen type.
  static void openQuickAdd(String type) {
    final navContext = rootNavigatorKey.currentContext;
    if (navContext != null) {
      // Pop any currently open modal or sheet first so we show a clean sheet
      Navigator.of(navContext, rootNavigator: true).popUntil((route) => route.isFirst);
      QuickAddSheet.show(navContext, initialType: type);
    } else {
      appRouter.push('/add-transaction?type=$type');
    }
  }
}
