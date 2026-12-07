import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/domain/models/app_user.dart';

/// ViewModel for the Profile tab (minimal: who is signed in, and sign out).
class ProfileViewModel extends Notifier<AppUser?> {
  @override
  AppUser? build() => ref.watch(currentUserProvider).value;

  /// Signs out. The router then shows the Welcome screen by itself.
  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final profileViewModelProvider =
    NotifierProvider.autoDispose<ProfileViewModel, AppUser?>(
      ProfileViewModel.new,
    );
