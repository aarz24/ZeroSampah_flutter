import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import '../supabase/supabase_client_provider.dart';

enum AppUserRole {
  warga('Warga'),
  operatorDropPoint('Operator Bank Sampah');

  const AppUserRole(this.label);
  final String label;

  static AppUserRole fromMetadata(Object? role) =>
      role == 'operator' || role == 'admin' ? operatorDropPoint : warga;
}

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.role = AppUserRole.warga,
    this.communityId,
    this.communityName,
    this.managedDropPointId,
    this.managedDropPointName,
  });

  final String id;
  final String name;
  final String email;
  final AppUserRole role;
  final String? communityId;
  final String? communityName;
  final String? managedDropPointId;
  final String? managedDropPointName;

  UserProfile copyWith({
    AppUserRole? role,
    String? communityId,
    String? communityName,
    String? managedDropPointId,
    String? managedDropPointName,
  }) => UserProfile(
    id: id,
    name: name,
    email: email,
    role: role ?? this.role,
    communityId: communityId ?? this.communityId,
    communityName: communityName ?? this.communityName,
    managedDropPointId: managedDropPointId ?? this.managedDropPointId,
    managedDropPointName: managedDropPointName ?? this.managedDropPointName,
  );

  static const demo = UserProfile(
    id: 'demo-rina',
    name: 'Rina',
    email: 'rina@example.test',
    communityId: '10000000-0000-4000-8000-000000000002',
    communityName: 'RT 05 RW 02 Karangpucung',
    managedDropPointId: '20000000-0000-4000-8000-000000000005',
    managedDropPointName: 'Drop-Point Eco Kampus Tel-U Purwokerto',
  );
}

final authenticatedUserProfileProvider =
    NotifierProvider<AuthenticatedUserProfileNotifier, UserProfile?>(
      AuthenticatedUserProfileNotifier.new,
    );

class AuthenticatedUserProfileNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() => null;
  void update(UserProfile? profile) => state = profile;
}

final userRoleProvider = NotifierProvider<UserRoleNotifier, AppUserRole>(
  UserRoleNotifier.new,
);

class UserRoleNotifier extends Notifier<AppUserRole> {
  @override
  AppUserRole build() {
    final identity = ref.watch(
      authenticatedUserProfileProvider.select(
        (profile) => (profile?.id, profile?.role),
      ),
    );
    return identity.$2 ?? AppUserRole.warga;
  }

  void toggleDemoOperatorMode() {
    if (!EnvConfig.isDemoMode) return;
    state = state == AppUserRole.warga
        ? AppUserRole.operatorDropPoint
        : AppUserRole.warga;
  }

  void resetDemoRole() {
    if (EnvConfig.isDemoMode) state = AppUserRole.warga;
  }
}

typedef CommunityMembership = ({String id, String name});
final selectedCommunityProvider =
    NotifierProvider<SelectedCommunityNotifier, CommunityMembership?>(
      SelectedCommunityNotifier.new,
    );

class SelectedCommunityNotifier extends Notifier<CommunityMembership?> {
  @override
  CommunityMembership? build() {
    ref.watch(authenticatedUserProfileProvider.select((p) => p?.id));
    return null;
  }

  void select(String id, String name) => state = (id: id, name: name);
}

final savedCommunityProvider = FutureProvider<CommunityMembership?>((
  ref,
) async {
  final id = ref.watch(authenticatedUserProfileProvider.select((p) => p?.id));
  final client = ref.watch(supabaseClientProvider);
  if (id == null || client == null) return null;
  try {
    final row = await client
        .from('profiles')
        .select('community_id,communities(name)')
        .eq('id', id)
        .maybeSingle();
    final community = row?['communities'];
    if (row?['community_id'] is String && community is Map) {
      return (
        id: row!['community_id'] as String,
        name: community['name'] as String,
      );
    }
  } catch (_) {
    /* A remembered/metadata membership remains available offline. */
  }
  return null;
});
final userProfileProvider = Provider<UserProfile>((ref) {
  final source = ref.watch(authenticatedUserProfileProvider);
  final role = ref.watch(userRoleProvider);
  final selected = ref.watch(selectedCommunityProvider);
  final saved = ref.watch(savedCommunityProvider).asData?.value;
  final profile =
      source ??
      (EnvConfig.isDemoMode
          ? UserProfile.demo
          : const UserProfile(id: '', name: 'Warga', email: ''));
  return profile.copyWith(
    role: role,
    communityId:
        selected?.id ??
        saved?.id ??
        (EnvConfig.isDemoMode ? UserProfile.demo.communityId : null),
    communityName:
        selected?.name ??
        saved?.name ??
        (EnvConfig.isDemoMode ? UserProfile.demo.communityName : null),
    managedDropPointId: EnvConfig.isDemoMode
        ? UserProfile.demo.managedDropPointId
        : null,
    managedDropPointName: EnvConfig.isDemoMode
        ? UserProfile.demo.managedDropPointName
        : null,
  );
});

/// Mirrors trusted Clerk metadata into Riverpod without writing during build.
class ClerkUserRoleBridge extends ConsumerStatefulWidget {
  const ClerkUserRoleBridge({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ClerkUserRoleBridge> createState() =>
      _ClerkUserRoleBridgeState();
}

class _ClerkUserRoleBridgeState extends ConsumerState<ClerkUserRoleBridge> {
  int _revision = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = ClerkAuth.of(context);
    final revision = ++_revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _revision) return;
      final user = auth.user;
      final metadata = user?.publicMetadata;
      String? value(String key) {
        final result = metadata?[key];
        return result is String && result.trim().isNotEmpty ? result : null;
      }

      ref
          .read(authenticatedUserProfileProvider.notifier)
          .update(
            user == null
                ? null
                : UserProfile(
                    id: user.id,
                    name: user.name,
                    email: user.email ?? '',
                    role: AppUserRole.fromMetadata(metadata?['role']),
                    communityId: value('community_id'),
                    communityName: value('community_name'),
                    managedDropPointId: value('managed_drop_point_id'),
                    managedDropPointName: value('managed_drop_point_name'),
                  ),
          );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
