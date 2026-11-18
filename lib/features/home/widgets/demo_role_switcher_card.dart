import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/user_role_provider.dart';
import '../../../core/config/env_config.dart';
import '../../../core/data/demo_scenario_controller.dart';
import '../../../core/theme/app_theme.dart';

class DemoRoleSwitcherCard extends ConsumerWidget {
  const DemoRoleSwitcherCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(userRoleProvider);
    final demo = EnvConfig.isDemoMode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Mode ${role.label}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.green900,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (demo) ...[
              const SizedBox(height: 8),
              const Text('Mode demo lokal · pergantian peran untuk simulasi.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => ref
                    .read(userRoleProvider.notifier)
                    .toggleDemoOperatorMode(),
                icon: const Icon(Icons.swap_horiz),
                label: Text(
                  role == AppUserRole.warga
                      ? 'Ganti ke Operator Bank Sampah'
                      : 'Ganti ke Warga',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () {
                  ref
                      .read(demoScenarioControllerProvider.notifier)
                      .resetToJudgeDemoPreset();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Demo siap: 185 poin, satu tiket 2,4 kg, dan komunitas peringkat 3.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.movie_creation_outlined),
                label: const Text('Reset ke Skenario Demo Juri'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
