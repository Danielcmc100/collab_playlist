import 'package:collab_playlist/features/preferences/data/preferred_platform_repository.dart';
import 'package:collab_playlist/features/preferences/domain/music_platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('returns null when no platform was selected', () async {
    final repository = PreferredPlatformRepository();

    expect(await repository.load(), isNull);
  });

  test('persists and restores selected platform', () async {
    final repository = PreferredPlatformRepository();

    await repository.save(MusicPlatform.youtubeMusic);

    expect(await repository.load(), MusicPlatform.youtubeMusic);
  });
}
