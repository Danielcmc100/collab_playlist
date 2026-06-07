import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/preferred_platform_repository.dart';
import '../domain/music_platform.dart';

final preferredPlatformRepositoryProvider =
    Provider<PreferredPlatformRepository>((ref) {
      return PreferredPlatformRepository();
    });

final preferredPlatformProvider =
    AsyncNotifierProvider<PreferredPlatformNotifier, MusicPlatform?>(
      PreferredPlatformNotifier.new,
    );

class PreferredPlatformNotifier extends AsyncNotifier<MusicPlatform?> {
  @override
  Future<MusicPlatform?> build() {
    return ref.watch(preferredPlatformRepositoryProvider).load();
  }

  Future<void> select(MusicPlatform platform) async {
    await ref.read(preferredPlatformRepositoryProvider).save(platform);
    state = AsyncData(platform);
  }
}
