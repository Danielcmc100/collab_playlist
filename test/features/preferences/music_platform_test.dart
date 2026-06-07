import 'package:collab_playlist/features/preferences/domain/music_platform.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds Spotify search URL with title and artist', () {
    final uri = MusicPlatform.spotify.searchUri(
      title: 'Tempo Perdido',
      artist: 'Legiao Urbana',
    );

    expect(
      uri.toString(),
      'https://open.spotify.com/search/Tempo%20Perdido%20Legiao%20Urbana',
    );
  });

  test('builds YouTube Music search URL with title only', () {
    final uri = MusicPlatform.youtubeMusic.searchUri(title: 'Evidencias');

    expect(uri.host, 'music.youtube.com');
    expect(uri.queryParameters['q'], 'Evidencias');
  });

  test('builds Apple Music search URL', () {
    final uri = MusicPlatform.appleMusic.searchUri(
      title: 'Garota de Ipanema',
      artist: 'Tom Jobim',
    );

    expect(uri.host, 'music.apple.com');
    expect(uri.queryParameters['term'], 'Garota de Ipanema Tom Jobim');
  });
}
