import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/playlists/data/playlist_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late PlaylistRepository repository;

  const owner = AppUser(
    uid: 'owner-1',
    name: 'Alice',
    photoUrl: 'https://example.com/alice.png',
    email: 'alice@example.com',
  );

  const joiner = AppUser(
    uid: 'user-2',
    name: 'Bob',
    photoUrl: null,
    email: 'bob@example.com',
  );

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = PlaylistRepository(firestore: firestore);
  });

  test('create sets ownerId/memberIds/members and a 6-char code', () async {
    final playlist = await repository.create(name: 'Rock', owner: owner);

    expect(playlist.id, isNotEmpty);
    expect(playlist.name, 'Rock');
    expect(playlist.ownerId, owner.uid);
    expect(playlist.memberIds, <String>[owner.uid]);
    expect(playlist.members.containsKey(owner.uid), isTrue);
    expect(playlist.members[owner.uid]!.name, 'Alice');
    expect(playlist.members[owner.uid]!.photoUrl, owner.photoUrl);
    expect(playlist.code.length, 6);
    expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(playlist.code), isTrue);

    // Confirma persistencia no Firestore.
    final stored =
        await firestore.collection('playlists').doc(playlist.id).get();
    expect(stored.exists, isTrue);
    expect(stored.data()!['ownerId'], owner.uid);
  });

  test('create twice yields distinct docs', () async {
    final a = await repository.create(name: 'A', owner: owner);
    final b = await repository.create(name: 'B', owner: owner);

    expect(a.id, isNot(b.id));

    final all = await firestore.collection('playlists').get();
    expect(all.docs.length, 2);
  });

  test('joinByCode adds a new member', () async {
    final playlist = await repository.create(name: 'Pop', owner: owner);

    final joinedPlaylistId =
        await repository.joinByCode(code: playlist.code, user: joiner);

    final stored =
        await firestore.collection('playlists').doc(playlist.id).get();
    expect(joinedPlaylistId, playlist.id);
    final data = stored.data()!;
    expect(
      (data['memberIds'] as List).contains(joiner.uid),
      isTrue,
    );
    final members = data['members'] as Map<String, dynamic>;
    expect(members.containsKey(joiner.uid), isTrue);
    expect((members[joiner.uid] as Map)['name'], 'Bob');
    expect((members[joiner.uid] as Map)['photo'], isNull);
  });

  test('joinByCode is idempotent (already-member does not duplicate)',
      () async {
    final playlist = await repository.create(name: 'Jazz', owner: owner);

    await repository.joinByCode(code: playlist.code, user: joiner);
    await repository.joinByCode(code: playlist.code, user: joiner);

    final stored =
        await firestore.collection('playlists').doc(playlist.id).get();
    final memberIds = (stored.data()!['memberIds'] as List).cast<String>();
    expect(memberIds.where((id) => id == joiner.uid).length, 1);
    expect(memberIds.length, 2);
  });

  test('joinByCode with unknown code throws InvalidInviteCodeException',
      () async {
    await repository.create(name: 'Blues', owner: owner);

    expect(
      () => repository.joinByCode(code: 'ZZZZZZ', user: joiner),
      throwsA(isA<InvalidInviteCodeException>()),
    );
  });

  test('delete removes the playlist doc AND its songs subcollection', () async {
    final playlist = await repository.create(name: 'Metal', owner: owner);

    // Semeia um doc na subcolecao songs.
    final songRef = firestore
        .collection('playlists')
        .doc(playlist.id)
        .collection('songs')
        .doc('song-1');
    await songRef.set(<String, dynamic>{'title': 'Track'});

    await repository.delete(playlist.id);

    final storedPlaylist =
        await firestore.collection('playlists').doc(playlist.id).get();
    expect(storedPlaylist.exists, isFalse);

    final storedSong = await songRef.get();
    expect(storedSong.exists, isFalse);
  });

  test('leave removes the member from the playlist', () async {
    final playlist = await repository.create(name: 'Indie', owner: owner);
    await repository.joinByCode(code: playlist.code, user: joiner);

    await repository.leave(playlistId: playlist.id, uid: joiner.uid);

    final stored =
        await firestore.collection('playlists').doc(playlist.id).get();
    final data = stored.data()!;
    expect((data['memberIds'] as List).contains(joiner.uid), isFalse);
    expect(
      (data['members'] as Map<String, dynamic>).containsKey(joiner.uid),
      isFalse,
    );
  });

  test('watchMyPlaylists streams playlists the user belongs to', () async {
    final a = await repository.create(name: 'One', owner: owner);
    await repository.create(name: 'Two', owner: owner);

    final lists = await repository.watchMyPlaylists(owner.uid).first;
    expect(lists.length, 2);
    expect(lists.map((p) => p.id), contains(a.id));
  });
}
