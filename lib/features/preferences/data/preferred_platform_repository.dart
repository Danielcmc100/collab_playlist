import 'package:shared_preferences/shared_preferences.dart';

import '../domain/music_platform.dart';

class PreferredPlatformRepository {
  static const _key = 'preferred_music_platform';

  Future<MusicPlatform?> load() async {
    final preferences = await SharedPreferences.getInstance();
    return MusicPlatform.fromValue(preferences.getString(_key));
  }

  Future<void> save(MusicPlatform platform) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, platform.name);
  }
}
