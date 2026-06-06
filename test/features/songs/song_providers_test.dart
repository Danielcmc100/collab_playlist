import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/songs/application/song_providers.dart';
import 'package:collab_playlist/features/songs/data/song_repository.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('songsProvider', () {
    test('emite as musicas de uma playlist ordenadas por order', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SongRepository(firestore: firestore);

      const playlistId = 'p1';
      const author = AppUser(uid: 'u1', name: 'Alice');

      // Semeia duas musicas via repositorio (order calculada com gap de 1000).
      await repository.add(
        playlistId: playlistId,
        title: 'First',
        genre: 'rock',
        by: author,
      );
      await repository.add(
        playlistId: playlistId,
        title: 'Second',
        genre: 'pop',
        by: author,
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Mantem um listener ativo antes de aguardar o future.
      final sub = container.listen(
        songsProvider(playlistId),
        (_, _) {},
      );
      addTearDown(sub.close);

      final songs = await container.read(songsProvider(playlistId).future);

      expect(songs, hasLength(2));
      expect(songs.map((s) => s.title).toList(), <String>['First', 'Second']);
      // Confere ordenacao crescente por order.
      expect(songs.first.order, lessThan(songs.last.order));
    });

    test('emite lista vazia para uma playlist sem musicas', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SongRepository(firestore: firestore);

      const seededPlaylistId = 'p1';
      const emptyPlaylistId = 'empty';
      const author = AppUser(uid: 'u1', name: 'Alice');

      // Semeia outra playlist para garantir isolamento por playlistId.
      await repository.add(
        playlistId: seededPlaylistId,
        title: 'Other',
        genre: 'jazz',
        by: author,
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        songsProvider(emptyPlaylistId),
        (_, _) {},
      );
      addTearDown(sub.close);

      final songs = await container.read(songsProvider(emptyPlaylistId).future);

      expect(songs, isEmpty);
    });

    test('reflete musicas escritas diretamente no Firestore', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = SongRepository(firestore: firestore);

      const playlistId = 'p2';

      // Escreve docs diretamente, fora de ordem, para validar o orderBy.
      final songsCol =
          firestore.collection('playlists').doc(playlistId).collection('songs');
      await songsCol.add(<String, dynamic>{
        'title': 'B',
        'genre': 'rock',
        'provider': SongProvider.other.toValue(),
        'addedBy': const SongAuthor(uid: 'u1').toMap(),
        'order': 2000.0,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1)),
      });
      await songsCol.add(<String, dynamic>{
        'title': 'A',
        'genre': 'pop',
        'provider': SongProvider.other.toValue(),
        'addedBy': const SongAuthor(uid: 'u1').toMap(),
        'order': 1000.0,
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
      });

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        songsProvider(playlistId),
        (_, _) {},
      );
      addTearDown(sub.close);

      final songs = await container.read(songsProvider(playlistId).future);

      expect(songs.map((s) => s.title).toList(), <String>['A', 'B']);
    });
  });
}
