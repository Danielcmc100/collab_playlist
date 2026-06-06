import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/playlists/application/playlist_providers.dart';
import 'package:collab_playlist/features/playlists/data/playlist_repository.dart';
import 'package:collab_playlist/features/playlists/domain/playlist.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const uid = 'u1';
  const user = AppUser(uid: uid, name: 'Ana');

  /// Semeia uma playlist no fake e devolve o repo backed por ele.
  Future<(PlaylistRepository, String)> seedPlaylist(
    FakeFirebaseFirestore firestore, {
    required String name,
    required List<String> memberIds,
  }) async {
    final playlist = Playlist(
      id: '',
      name: name,
      ownerId: uid,
      code: 'ABC123',
      memberIds: memberIds,
      members: <String, PlaylistMember>{
        uid: const PlaylistMember(name: 'Ana'),
      },
      createdAt: DateTime(2026, 1, 1),
    );
    final ref = await firestore
        .collection('playlists')
        .add(playlist.toFirestore());
    return (PlaylistRepository(firestore: firestore), ref.id);
  }

  test('myPlaylistsProvider emite as playlists do usuario logado', () async {
    final firestore = FakeFirebaseFirestore();
    final (repo, _) = await seedPlaylist(
      firestore,
      name: 'Rock',
      memberIds: <String>[uid],
    );

    final container = ProviderContainer.test(
      overrides: [
        playlistRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => Stream.value(user)),
      ],
    );
    final sub = container.listen(myPlaylistsProvider, (_, __) {});
    addTearDown(sub.close);

    final result = await container.read(myPlaylistsProvider.future);

    expect(result, hasLength(1));
    expect(result.single.name, 'Rock');
    expect(result.single.memberIds, contains(uid));
  });

  test('playlistProvider(id) emite a playlist daquele id', () async {
    final firestore = FakeFirebaseFirestore();
    final (repo, id) = await seedPlaylist(
      firestore,
      name: 'Jazz',
      memberIds: <String>[uid],
    );

    final container = ProviderContainer.test(
      overrides: [
        playlistRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => Stream.value(user)),
      ],
    );
    final sub = container.listen(playlistProvider(id), (_, __) {});
    addTearDown(sub.close);

    final result = await container.read(playlistProvider(id).future);

    expect(result.id, id);
    expect(result.name, 'Jazz');
  });

  test('myPlaylistsProvider emite lista vazia quando deslogado', () async {
    final firestore = FakeFirebaseFirestore();
    final (repo, _) = await seedPlaylist(
      firestore,
      name: 'Rock',
      memberIds: <String>[uid],
    );

    final container = ProviderContainer.test(
      overrides: [
        playlistRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => Stream<AppUser?>.value(null)),
      ],
    );
    final sub = container.listen(myPlaylistsProvider, (_, __) {});
    addTearDown(sub.close);

    final result = await container.read(myPlaylistsProvider.future);

    expect(result, isEmpty);
  });
}
