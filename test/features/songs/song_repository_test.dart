import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/songs/data/song_repository.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const playlistId = 'playlist-1';
  const user = AppUser(
    uid: 'user-1',
    name: 'Alice',
    photoUrl: 'https://example.com/alice.png',
  );

  late FakeFirebaseFirestore firestore;
  late SongRepository repository;

  // Referencia crua (sem converter) para inspecionar os dados gravados.
  CollectionReference<Map<String, dynamic>> rawSongsRef() =>
      firestore.collection('playlists').doc(playlistId).collection('songs');

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = SongRepository(firestore: firestore);
  });

  test('add cria musica com provider detectado e addedBy preenchido', () async {
    await repository.add(
      playlistId: playlistId,
      title: 'Song A',
      genre: 'rock',
      link: 'https://open.spotify.com/track/123',
      coverUrl: 'https://example.com/cover.jpg',
      by: user,
    );

    final snapshot = await rawSongsRef().get();
    expect(snapshot.docs, hasLength(1));

    final data = snapshot.docs.first.data();
    expect(data['title'], 'Song A');
    expect(data['provider'], SongProvider.spotify.toValue());
    expect(data['coverUrl'], 'https://example.com/cover.jpg');

    final addedBy = data['addedBy'] as Map<String, dynamic>;
    expect(addedBy['uid'], user.uid);
    expect(addedBy['name'], user.name);
    expect(addedBy['photo'], user.photoUrl);
  });

  test('add calcula order crescente (segundo > primeiro)', () async {
    await repository.add(
      playlistId: playlistId,
      title: 'First',
      genre: 'pop',
      by: user,
    );
    await repository.add(
      playlistId: playlistId,
      title: 'Second',
      genre: 'pop',
      by: user,
    );

    final snapshot = await rawSongsRef().orderBy('order').get();
    final orders = snapshot.docs
        .map((d) => (d.data()['order'] as num).toDouble())
        .toList();

    expect(orders, hasLength(2));
    expect(orders[1], greaterThan(orders[0]));
  });

  test('watchSongs retorna musicas ordenadas por order', () async {
    await rawSongsRef().add(<String, dynamic>{
      'title': 'High',
      'order': 3000,
      'provider': 'other',
    });
    await rawSongsRef().add(<String, dynamic>{
      'title': 'Low',
      'order': 1000,
      'provider': 'other',
    });
    await rawSongsRef().add(<String, dynamic>{
      'title': 'Mid',
      'order': 2000,
      'provider': 'other',
    });

    final songs = await repository.watchSongs(playlistId).first;
    expect(songs.map((s) => s.title).toList(), ['Low', 'Mid', 'High']);
  });

  test('remove deleta a musica', () async {
    final docRef = await rawSongsRef().add(<String, dynamic>{
      'title': 'To Delete',
      'order': 1000,
      'provider': 'other',
    });

    await repository.remove(playlistId: playlistId, songId: docRef.id);

    final snapshot = await rawSongsRef().get();
    expect(snapshot.docs, isEmpty);
  });

  test('reorder atualiza apenas o campo order', () async {
    final docRef = await rawSongsRef().add(<String, dynamic>{
      'title': 'Stable',
      'genre': 'jazz',
      'order': 1000,
      'provider': 'spotify',
    });

    await repository.reorder(
      playlistId: playlistId,
      songId: docRef.id,
      newOrder: 5000,
    );

    final data = (await docRef.get()).data()!;
    expect((data['order'] as num).toDouble(), 5000);
    // Outros campos permanecem inalterados.
    expect(data['title'], 'Stable');
    expect(data['genre'], 'jazz');
    expect(data['provider'], 'spotify');
  });
}
