import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:collab_playlist/features/songs/domain/track_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TrackMetadata preserva campos e implementa igualdade', () {
    const first = TrackMetadata(
      title: 'Tempo Perdido',
      artist: 'Legiao Urbana',
      coverUrl: 'https://example.com/cover.jpg',
      link: 'https://music.apple.com/track/1',
      provider: SongProvider.other,
    );
    const second = TrackMetadata(
      title: 'Tempo Perdido',
      artist: 'Legiao Urbana',
      coverUrl: 'https://example.com/cover.jpg',
      link: 'https://music.apple.com/track/1',
      provider: SongProvider.other,
    );

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.title, 'Tempo Perdido');
    expect(first.artist, 'Legiao Urbana');
  });
}
