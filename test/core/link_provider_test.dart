import 'package:flutter_test/flutter_test.dart';
import 'package:collab_playlist/core/utils/link_provider.dart';

void main() {
  group('providerFromUrl', () {
    test('spotify url -> spotify', () {
      expect(
        providerFromUrl('https://open.spotify.com/track/abc123'),
        'spotify',
      );
    });

    test('youtube.com url -> youtube', () {
      expect(
        providerFromUrl('https://www.youtube.com/watch?v=abc123'),
        'youtube',
      );
    });

    test('youtu.be url -> youtube', () {
      expect(providerFromUrl('https://youtu.be/abc123'), 'youtube');
    });

    test('other url -> other', () {
      expect(providerFromUrl('https://example.com/song'), 'other');
    });

    test('null -> other', () {
      expect(providerFromUrl(null), 'other');
    });

    test('empty/blank -> other', () {
      expect(providerFromUrl(''), 'other');
      expect(providerFromUrl('   '), 'other');
    });

    test('case-insensitive', () {
      expect(providerFromUrl('HTTPS://OPEN.SPOTIFY.COM/x'), 'spotify');
      expect(providerFromUrl('HTTPS://YOUTUBE.COM/x'), 'youtube');
    });
  });
}
