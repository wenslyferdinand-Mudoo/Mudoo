import 'package:shared_preferences/shared_preferences.dart';

import '../logger.dart';

class StartupScanPolicyService {
  static final StartupScanPolicyService instance =
      StartupScanPolicyService._internal();
  factory StartupScanPolicyService() => instance;
  StartupScanPolicyService._internal();

  static const String _keyInitialScanCompleted =
      'startup_scan_initial_completed';
  static const String _keyBootPendingAutoScan = 'startup_scan_boot_pending';

  Future<bool> shouldAutoScan({required bool hasLibraryData}) async {
    final prefs = await SharedPreferences.getInstance();
    final initialCompleted = prefs.getBool(_keyInitialScanCompleted) ?? false;
    final bootPending = prefs.getBool(_keyBootPendingAutoScan) ?? false;

    if (!initialCompleted && hasLibraryData) {
      await prefs.setBool(_keyInitialScanCompleted, true);
      return false;
    }

    if (bootPending) {
      Logger.info('Startup auto-scan required: pending boot refresh');
      return true;
    }

    if (!initialCompleted) {
      Logger.info('Startup auto-scan required: first installation');
      return true;
    }

    return false;
  }

  Future<void> markScanCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyInitialScanCompleted, true);
    await prefs.setBool(_keyBootPendingAutoScan, false);
  }
}
