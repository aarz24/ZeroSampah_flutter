import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/user_role_provider.dart';
import '../../../core/config/env_config.dart';
import '../../../core/data/demo_scenario_controller.dart';
import '../../../core/widgets/ui_kit.dart';

class DemoRoleSwitcherCard extends ConsumerWidget {
  const DemoRoleSwitcherCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(userRoleProvider);
    final demo = EnvConfig.isDemoMode;
    if (!demo) return StatusBadge(role.label, Icons.badge_outlined);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const SectionHeader('Peran aktif'),
        SegmentedButton<AppUserRole>(
          direction: MediaQuery.textScalerOf(context).scale(16) >= 24
              ? Axis.vertical
              : Axis.horizontal,
          segments: const [
            ButtonSegment(
              value: AppUserRole.warga,
              label: Text('Mode Warga'),
              icon: Icon(Icons.person_outline),
            ),
            ButtonSegment(
              value: AppUserRole.operatorDropPoint,
              label: Text('Mode Operator'),
              icon: Icon(Icons.storefront_outlined),
            ),
          ],
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(48, 48),
            selectedBackgroundColor: context.semanticColors.successContainer,
            selectedForegroundColor: context.semanticColors.onSuccessContainer,
          ),
          selected: {role},
          onSelectionChanged: (selection) {
            final next = selection.single;
            if (next == role) return;
            ref.read(userRoleProvider.notifier).toggleDemoOperatorMode();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Beralih ke mode ${next.label}')),
            );
          },
        ),
        const Divider(),
        OutlinedButton.icon(
          icon: const Icon(Icons.restart_alt),
          label: const Text('Reset ke Skenario Demo Juri'),
          onPressed: () async {
            final ok = await showAppConfirmDialog(
              context,
              title: 'Mulai ulang simulasi?',
              message:
                  'Progres sesi ini akan diganti dengan saldo 185 poin dan satu tiket setoran 2,4 kg.',
              confirm: 'Reset simulasi',
              destructive: true,
            );
            if (!ok || !context.mounted) return;
            ref
                .read(demoScenarioControllerProvider.notifier)
                .resetToJudgeDemoPreset();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Skenario Rina siap digunakan kembali.'),
              ),
            );
          },
        ),
      ],
    );
  }
}
