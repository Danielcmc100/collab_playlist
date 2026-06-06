import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Song Firestore round-trip', () {
    test('toFirestore -> fromFirestore preserva todos os campos', () async {
      final firestore = FakeFirebaseFirestore();
      final createdAt = DateTime(2026, 6, 6, 12, 30, 15);

      final original = Song(
        id: 'song1',
        title: 'Bohemian Rhapsody',
        artist: 'Queen',
        genre: 'rock',
        link: 'https://open.spotify.com/track/abc',
        coverUrl: 'https://example.com/cover.jpg',
        provider: SongProvider.spotify,
        addedBy: const SongAuthor(
          uid: 'user1',
          name: 'Daniel',
          photoUrl: 'https://example.com/p.png',
        ),
        order: 1.5,
        createdAt: createdAt,
      );

      final collection = firestore
          .collection('playlists')
          .doc('playlist1')
          .collection('songs');

      await collection.doc(original.id).set(original.toFirestore());

      final snap = await collection.doc(original.id).get();
      final restored = Song.fromFirestore(snap);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.artist, original.artist);
      expect(restored.genre, original.genre);
      expect(restored.link, original.link);
      expect(restored.coverUrl, original.coverUrl);
      expect(restored.provider, SongProvider.spotify);
      expect(restored.addedBy, original.addedBy);
      expect(restored.order, 1.5);
      expect(restored.order, isA<double>());
      expect(restored.createdAt, createdAt);
      expect(restored, original);
    });

    test(
      'order armazenado como int e lido como double; provider/link nulos',
      () async {
        final firestore = FakeFirebaseFirestore();
        final createdAt = DateTime(2026, 1, 1);

        final collection = firestore
            .collection('playlists')
            .doc('playlist1')
            .collection('songs');

        // Simula documento legado: order inteiro, provider ausente, link null.
        await collection.doc('legacy').set(<String, dynamic>{
          'title': 'No Link Song',
          'artist': null,
          'genre': 'pop',
          'link': null,
          'addedBy': <String, dynamic>{'uid': 'user2'},
          'order': 3, // int
          'createdAt': Timestamp.fromDate(createdAt),
        });

        final snap = await collection.doc('legacy').get();
        final song = Song.fromFirestore(snap);

        expect(song.order, 3.0);
        expect(song.order, isA<double>());
        expect(song.link, isNull);
        expect(song.coverUrl, isNull);
        expect(song.artist, isNull);
        expect(song.provider, SongProvider.other);
        expect(song.addedBy, const SongAuthor(uid: 'user2'));
        expect(song.createdAt, createdAt);
      },
    );

    test('provider desconhecido faz fallback para other', () {
      expect(SongProvider.fromValue('tidal'), SongProvider.other);
      expect(SongProvider.fromValue(null), SongProvider.other);
      expect(SongProvider.fromValue('youtube'), SongProvider.youtube);
      expect(SongProvider.spotify.toValue(), 'spotify');
    });
  });

  group('Song equality', () {
    Song build() => Song(
      id: 'a',
      title: 'T',
      artist: 'A',
      genre: 'rock',
      link: null,
      provider: SongProvider.other,
      addedBy: const SongAuthor(uid: 'u'),
      order: 1.0,
      createdAt: DateTime(2026),
    );

    test('songs iguais sao == e tem mesmo hashCode', () {
      final a = build();
      final b = build();
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('songs diferentes nao sao ==', () {
      final a = build();
      final b = a.copyWith(title: 'Outro');
      expect(a, isNot(b));
    });

    test('coverUrl participa de copyWith e igualdade', () {
      final a = build();
      final b = a.copyWith(coverUrl: 'https://example.com/cover.jpg');

      expect(b.coverUrl, 'https://example.com/cover.jpg');
      expect(a, isNot(b));
    });
  });
}
