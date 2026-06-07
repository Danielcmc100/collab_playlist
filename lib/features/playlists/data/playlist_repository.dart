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
  CollectionReference<Playlist> get _collection => firestore
      .collection('playlists')
      .withConverter<Playlist>(
        fromFirestore: (snap, _) => Playlist.fromFirestore(snap),
        toFirestore: (playlist, _) => playlist.toFirestore(),
      );

  /// Colecao de lookup `codes/{code}` -> `{playlistId}`.
  ///
  /// Desacopla a busca por codigo de convite da regra de privacidade da
  /// playlist: qualquer usuario logado pode resolver um codigo para um
  /// `playlistId` sem precisar ler o doc da playlist (do qual ainda nao e
  /// membro). Tambem habilita a checagem de unicidade via `get` por id em vez
  /// de uma query na colecao inteira (que a regra `isMember()` bloquearia).
  CollectionReference<Map<String, dynamic>> get _codes =>
      firestore.collection('codes');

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
  /// O [owner] vira o primeiro membro. Gera um codigo e verifica colisao
  /// fazendo `get` no doc `codes/{code}` (leitura permitida a qualquer logado).
  /// Grava a playlist e o doc de lookup atomicamente num `WriteBatch`.
  ///
  /// NOTA M2: a checagem de unicidade + escrita ideal seria um `runTransaction`
  /// para eliminar a corrida; o `fake_cloud_firestore` tem suporte limitado a
  /// transacao, entao para v1 (baixo volume) o loop get-check + batch e
  /// aceitavel e testavel. Endurecer em M2.
  Future<Playlist> create({
    required String name,
    required AppUser owner,
  }) async {
    // Gera codigo unico: regenera enquanto o doc codes/{code} existir.
    var code = generateInviteCode();
    while ((await _codes.doc(code).get()).exists) {
      code = generateInviteCode();
    }

    final playlistRef = _collection.doc(); // id auto-gerado.
    final playlist = Playlist(
      id: playlistRef.id,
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

    final batch = firestore.batch();
    batch.set(playlistRef, playlist);
    batch.set(_codes.doc(code), <String, dynamic>{
      'playlistId': playlistRef.id,
    });
    await batch.commit();

    return playlist;
  }

  /// Adiciona [user] a playlist correspondente a [code].
  ///
  /// Lanca [InvalidInviteCodeException] se o codigo nao existir. Idempotente:
  /// se o usuario ja for membro, nao faz nada.
  Future<String> joinByCode({
    required String code,
    required AppUser user,
  }) async {
    // Resolve o codigo via lookup (sem ler a playlist, da qual ainda nao e
    // membro). Codigo inexistente -> erro tratavel.
    final codeDoc = await _codes.doc(code.trim().toUpperCase()).get();
    if (!codeDoc.exists) {
      throw const InvalidInviteCodeException();
    }

    final playlistId = codeDoc.data()!['playlistId'] as String;

    // Adiciona o proprio uid sem ler o doc: arrayUnion e idempotente e o campo
    // pontilhado members.<uid> escreve so a propria entrada. A regra de
    // seguranca permite que um logado se adicione (ver firestore.rules).
    await firestore.collection('playlists').doc(playlistId).update(
      <String, dynamic>{
        'memberIds': FieldValue.arrayUnion(<String>[user.uid]),
        'members.${user.uid}': <String, dynamic>{
          'name': user.name ?? '',
          'photo': user.photoUrl,
        },
      },
    );

    return playlistId;
  }

  /// Remove [uid] da playlist [playlistId] (usuario saindo).
  Future<void> leave({required String playlistId, required String uid}) async {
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

  /// Deleta a playlist [playlistId], os docs da subcolecao `songs` e o doc de
  /// lookup `codes/{code}`.
  Future<void> delete(String playlistId) async {
    final docRef = firestore.collection('playlists').doc(playlistId);
    final snap = await docRef.get(); // dono e membro -> leitura permitida.
    final code = snap.data()?['code'] as String?;
    final songs = await docRef.collection('songs').get();

    final batch = firestore.batch();
    for (final song in songs.docs) {
      batch.delete(song.reference);
    }
    batch.delete(docRef);
    if (code != null) {
      batch.delete(_codes.doc(code));
    }
    await batch.commit();
  }
}
