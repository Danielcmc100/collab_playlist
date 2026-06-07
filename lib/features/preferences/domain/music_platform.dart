enum MusicPlatform {
  spotify('Spotify'),
  youtubeMusic('YouTube Music'),
  appleMusic('Apple Music');

  const MusicPlatform(this.label);

  final String label;

  Uri searchUri({required String title, String? artist}) {
    final query = [
      title.trim(),
      if (artist != null && artist.trim().isNotEmpty) artist.trim(),
    ].join(' ');

    return switch (this) {
      MusicPlatform.spotify => Uri.https('open.spotify.com', '/search/$query'),
      MusicPlatform.youtubeMusic => Uri.https('music.youtube.com', '/search', {
        'q': query,
      }),
      MusicPlatform.appleMusic => Uri.https('music.apple.com', '/us/search', {
        'term': query,
      }),
    };
  }

  static MusicPlatform? fromValue(String? value) {
    for (final platform in values) {
      if (platform.name == value) return platform;
    }
    return null;
  }
}
