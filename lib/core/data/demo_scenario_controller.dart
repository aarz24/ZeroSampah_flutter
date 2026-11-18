import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/user_role_provider.dart';
import '../config/env_config.dart';
import '../services/points_ledger_service.dart';
import '../services/tts_service.dart';
import '../../features/ai_chat/gemini_service.dart';
import '../../features/challenges/weekly_challenge_service.dart';
import '../../features/deposit/deposit_service.dart';
import '../../features/events/event_service.dart';
import '../../features/home/home_screen.dart';
import '../../features/maps/drop_point_service.dart';
import '../../features/reports/report_service.dart';

/// Increments whenever the local presentation data is restored. Screens use
/// this revision as a key so their transient forms and scan results reset too.
final demoScenarioControllerProvider =
    NotifierProvider<DemoScenarioController, int>(DemoScenarioController.new);

class DemoScenarioController extends Notifier<int> {
  @override
  int build() => 0;

  void resetToJudgeDemoPreset() {
    if (!EnvConfig.isDemoMode) {
      throw StateError('Reset hanya tersedia dalam mode demo lokal.');
    }
    // Do not sign out Clerk, alter live data, clear another account's persisted
    // queue, or reset accessibility preferences chosen by the presenter.
    ref.read(userRoleProvider.notifier).resetDemoRole();
    ref.invalidate(selectedCommunityProvider);
    ref.invalidate(dropPointsProvider);
    ref.read(depositsProvider.notifier).resetDemo();
    ref.invalidate(pointsLedgerProvider);
    ref.invalidate(eventsProvider);
    ref.invalidate(eventFilterProvider);
    ref.invalidate(reportServiceProvider);
    ref.invalidate(scanHistoryProvider);
    ref.invalidate(chatMessagesProvider);
    ref.invalidate(ttsServiceProvider);
    ref.read(tabIndexProvider.notifier).set(0);
    state++;
  }
}
