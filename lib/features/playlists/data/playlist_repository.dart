import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/domain/app_user.dart';
import '../../../core/utils/invite_code.dart';
import '../domain/playlist.dart';

/// Lancada quando um codigo de convite nao corresponde a nenhuma playlist.
class InvalidInviteCodeException implements Exception {
  const InvalidInviteCodeException([
    this.message = 'Codigo de convite invalido.',
  ]);

  final String message;

  @override
  String toString() => 'InvalidInviteCodeException: $message';
}

/// Repositorio de acesso a colecao `playlists` no Firestore.
///
/// Usa `withConverter` para mapear documentos para [Playlist] de forma
/// transparente. O [firestore] e injetavel para facilitar testes com
/// `FakeFirebaseFirestore`.
class PlaylistRepository {
  PlaylistRepository({FirebaseFirestore? firestore})
      : firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore firestore;

  /// Colecao tipada `playlists` com converter para [Playlist].
  CollectionReference<Playlist> get _collection =>
      firestore.collection('playlists').withConverter<Playlist>(
            fromFirestore: (snap, _) => Playlist.fromFirestore(snap),
            toFirestore: (playlist, _) => playlist.toFirestore(),
          );

  /// Observa as playlists das quais [uid] e membro.
  Stream<List<Playlist>> watchMyPlaylists(String uid) {
    return _collection
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  /// Observa uma playlist especifica por [id].
  Stream<Playlist> watchPlaylist(String id) {
    return _collection.doc(id).snapshots().map((doc) => doc.data()!);
  }

  /// Cria uma playlist com um codigo de convite unico.
  ///
  /// O [owner] vira o primeiro membro. Gera um codigo, verifica colisao via
  /// query e tenta de novo se preciso.
  ///
  /// NOTA M2: idealmente a verificacao de unicidade do codigo seria feita em
  /// `runTransaction` para evitar corrida; porem o `fake_cloud_firestore` tem
  /// suporte limitado a transacao/query-dentro-de-transacao. Para v1 (baixo
  /// volume) o loop query-check-retry e aceitavel e testavel. Endurecer em M2.
  Future<Playlist> create({
    required String name,
    required AppUser owner,
  }) async {
    final rawCollection = firestore.collection('playlists');

    // Gera codigo unico: regenera em caso de colisao.
    var code = generateInviteCode();
    while (true) {
      final existing =
          await rawCollection.where('code', isEqualTo: code).limit(1).get();
      if (existing.docs.isEmpty) break;
      code = generateInviteCode();
    }

    final playlist = Playlist(
      id: '', // substituido pelo id real apos o add.
      name: name,
      ownerId: owner.uid,
      code: code,
      memberIds: <String>[owner.uid],
      members: <String, PlaylistMember>{
        owner.uid: PlaylistMember(
          name: owner.name ?? '',
          photoUrl: owner.photoUrl,
        ),
      },
      createdAt: DateTime.now(),
    );

    final ref = await _collection.add(playlist);
    return playlist.copyWith(id: ref.id);
  }

  /// Adiciona [user] a playlist correspondente a [code].
  ///
  /// Lanca [InvalidInviteCodeException] se o codigo nao existir. Idempotente:
  /// se o usuario ja for membro, nao faz nada.
  Future<void> joinByCode({
    required String code,
    required AppUser user,
  }) async {
    final rawCollection = firestore.collection('playlists');
    final result =
        await rawCollection.where('code', isEqualTo: code).limit(1).get();

    if (result.docs.isEmpty) {
      throw const InvalidInviteCodeException();
    }

    final docRef = result.docs.first.reference;
    final data = result.docs.first.data();

    final memberIds = (data['memberIds'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        <String>[];

    // Idempotente: ja e membro -> no-op.
    if (memberIds.contains(user.uid)) return;

    // Read-modify-write do mapa members para compatibilidade com o fake
    // (atualizacao por campo pontilhado `members.<uid>` nem sempre e suportada).
    final members = <String, dynamic>{
      ...?(data['members'] as Map<String, dynamic>?),
    };
    members[user.uid] = <String, dynamic>{
      'name': user.name ?? '',
      'photo': user.photoUrl,
    };

    await docRef.update(<String, dynamic>{
      'memberIds': FieldValue.arrayUnion(<String>[user.uid]),
      'members': members,
    });
  }

  /// Remove [uid] da playlist [playlistId] (usuario saindo).
  Future<void> leave({
    required String playlistId,
    required String uid,
  }) async {
    await _removeMember(playlistId: playlistId, uid: uid);
  }

  /// Remove [uid] da playlist [playlistId] (acao iniciada pelo dono).
  Future<void> removeMember({
    required String playlistId,
    required String uid,
  }) async {
    await _removeMember(playlistId: playlistId, uid: uid);
  }

  Future<void> _removeMember({
    required String playlistId,
    required String uid,
  }) async {
    await firestore.collection('playlists').doc(playlistId).update(
      <String, dynamic>{
        'memberIds': FieldValue.arrayRemove(<String>[uid]),
        'members.$uid': FieldValue.delete(),
      },
    );
  }

  /// Deleta a playlist [playlistId] e todos os docs da subcolecao `songs`.
  Future<void> delete(String playlistId) async {
    final docRef = firestore.collection('playlists').doc(playlistId);
    final songs = await docRef.collection('songs').get();

    final batch = firestore.batch();
    for (final song in songs.docs) {
      batch.delete(song.reference);
    }
    batch.delete(docRef);
    await batch.commit();
  }
}
