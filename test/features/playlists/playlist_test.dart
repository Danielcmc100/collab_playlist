import 'package:collab_playlist/features/playlists/domain/playlist.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Playlist Firestore round-trip', () {
    test(
      'toFirestore/fromFirestore preserva todos os campos (Timestamp<->DateTime)',
      () async {
        final firestore = FakeFirebaseFirestore();

        // createdAt sem microssegundos: Firestore Timestamp tem resolucao de
        // microssegundo, entao usamos um valor estavel para o round-trip.
        final createdAt = DateTime.utc(2026, 6, 6, 12, 30, 45);

        final original = Playlist(
          id: 'playlist-1',
          name: 'Rock Classics',
          ownerId: 'owner-uid',
          code: 'ABC123',
          memberIds: const ['owner-uid', 'member-uid'],
          members: const {
            'owner-uid': PlaylistMember(
              name: 'Daniel',
              photoUrl: 'https://example.com/daniel.png',
            ),
            'member-uid': PlaylistMember(name: 'Sem foto'),
          },
          createdAt: createdAt,
        );

        // Escreve via toFirestore (sem incluir o id no mapa).
        await firestore
            .collection('playlists')
            .doc(original.id)
            .set(original.toFirestore());

        // Le de volta via fromFirestore.
        final snap =
            await firestore.collection('playlists').doc(original.id).get();
        final restored = Playlist.fromFirestore(snap);

        // Timestamp.toDate() retorna horario local; o instante e preservado
        // mas a flag isUtc nao. Comparamos o restante via copyWith e o
        // createdAt pelo mesmo instante.
        expect(
          restored.copyWith(createdAt: original.createdAt),
          equals(original),
        );
        expect(restored.createdAt.isAtSameMomentAs(createdAt), isTrue);
        expect(restored.id, 'playlist-1');
        expect(restored.name, 'Rock Classics');
        expect(restored.ownerId, 'owner-uid');
        expect(restored.code, 'ABC123');
        expect(restored.memberIds, ['owner-uid', 'member-uid']);
        expect(restored.members.length, 2);
        expect(restored.members['owner-uid']?.name, 'Daniel');
        expect(
          restored.members['owner-uid']?.photoUrl,
          'https://example.com/daniel.png',
        );
        expect(restored.members['member-uid']?.photoUrl, isNull);

        // O mapa serializado nao deve conter o id.
        expect(original.toFirestore().containsKey('id'), isFalse);
      },
    );

    test('fromFirestore trata createdAt ausente sem lancar excecao', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('playlists').doc('p2').set(<String, dynamic>{
        'name': 'Sem timestamp',
        'ownerId': 'owner',
        'code': 'ZZZ999',
        'memberIds': <String>['owner'],
        'members': <String, dynamic>{
          'owner': <String, dynamic>{'name': 'Owner', 'photo': null},
        },
      });

      final snap = await firestore.collection('playlists').doc('p2').get();
      final restored = Playlist.fromFirestore(snap);

      expect(restored.createdAt, DateTime.fromMillisecondsSinceEpoch(0));
      expect(restored.name, 'Sem timestamp');
      expect(restored.members['owner']?.photoUrl, isNull);
    });
  });

  group('Playlist equality', () {
    final base = Playlist(
      id: 'p',
      name: 'Name',
      ownerId: 'owner',
      code: 'CODE12',
      memberIds: const ['a', 'b'],
      members: const {'a': PlaylistMember(name: 'A')},
      createdAt: DateTime.utc(2026, 1, 1),
    );

    test('duas instancias iguais sao == e tem mesmo hashCode', () {
      final other = Playlist(
        id: 'p',
        name: 'Name',
        ownerId: 'owner',
        code: 'CODE12',
        memberIds: const ['a', 'b'],
        members: const {'a': PlaylistMember(name: 'A')},
        createdAt: DateTime.utc(2026, 1, 1),
      );

      expect(other, equals(base));
      expect(other.hashCode, equals(base.hashCode));
    });

    test('instancias com campos diferentes nao sao iguais', () {
      expect(base.copyWith(name: 'Outro'), isNot(equals(base)));
      expect(base.copyWith(code: 'XXXXXX'), isNot(equals(base)));
      expect(
        base.copyWith(memberIds: const ['a']),
        isNot(equals(base)),
      );
      expect(
        base.copyWith(
          members: const {'a': PlaylistMember(name: 'Diferente')},
        ),
        isNot(equals(base)),
      );
    });

    test('PlaylistMember tem == e hashCode por valor', () {
      const m1 = PlaylistMember(name: 'X', photoUrl: 'url');
      const m2 = PlaylistMember(name: 'X', photoUrl: 'url');
      const m3 = PlaylistMember(name: 'X');

      expect(m1, equals(m2));
      expect(m1.hashCode, equals(m2.hashCode));
      expect(m1, isNot(equals(m3)));
    });
  });
}
