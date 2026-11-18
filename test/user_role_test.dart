import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';

void main() {
  tearDown(dotenv.clean);

  test('demo toggles role reactively and resets on account change', () {
    dotenv.loadFromString(envString: 'DEMO_MODE=true');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(userRoleProvider), AppUserRole.warga);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
    expect(
      container.read(userProfileProvider).role,
      AppUserRole.operatorDropPoint,
    );
    container
        .read(authenticatedUserProfileProvider.notifier)
        .update(
          const UserProfile(id: 'new-user', name: 'Warga Baru', email: ''),
        );
    expect(container.read(userRoleProvider), AppUserRole.warga);
    expect(container.read(userProfileProvider).id, 'new-user');
  });

  test('live mode cannot promote itself with the demo switch', () {
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
    expect(container.read(userRoleProvider), AppUserRole.warga);
    container
        .read(authenticatedUserProfileProvider.notifier)
        .update(
          const UserProfile(
            id: 'operator',
            name: 'Darto',
            email: '',
            role: AppUserRole.operatorDropPoint,
          ),
        );
    expect(container.read(userRoleProvider), AppUserRole.operatorDropPoint);
    container.read(userRoleProvider.notifier).toggleDemoOperatorMode();
    expect(container.read(userRoleProvider), AppUserRole.operatorDropPoint);
    container.read(authenticatedUserProfileProvider.notifier).update(null);
    expect(container.read(userRoleProvider), AppUserRole.warga);
  });
}
