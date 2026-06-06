import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/link_provider.dart';
import '../../auth/domain/app_user.dart';
import '../domain/song.dart';

/// Repositorio das musicas de uma playlist.
///
/// Subcolecao: `playlists/{playlistId}/songs/{songId}`.
class SongRepository {
  SongRepository({FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore firestore;

  /// Referencia tipada (`withConverter`) da subcolecao de musicas.
  CollectionReference<Song> _songsRef(String playlistId) {
    return firestore
        .collection('playlists')
        .doc(playlistId)
        .collection('songs')
        .withConverter<Song>(
          fromFirestore: (snapshot, _) => Song.fromFirestore(snapshot),
          toFirestore: (song, _) => song.toFirestore(),
        );
  }

  /// Emite a lista de musicas ordenada por `order` a cada mudanca.
  Stream<List<Song>> watchSongs(String playlistId) {
    return _songsRef(playlistId)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  /// Adiciona uma musica calculando provider e order automaticamente.
  Future<void> add({
    required String playlistId,
    required String title,
    String? artist,
    required String genre,
    String? link,
    String? coverUrl,
    required AppUser by,
  }) async {
    final ref = _songsRef(playlistId);

    // Detecta o provider a partir do link.
    final provider = SongProvider.fromValue(providerFromUrl(link));

    // Calcula a nova order com gap de 1000 para insercoes futuras baratas.
    final lastSnapshot = await ref
        .orderBy('order', descending: true)
        .limit(1)
        .get();
    final lastOrder = lastSnapshot.docs.isEmpty
        ? null
        : lastSnapshot.docs.first.data().order;
    final newOrder = (lastOrder ?? 0) + 1000;

    final song = Song(
      id: '',
      title: title,
      artist: artist,
      genre: genre,
      link: link,
      coverUrl: coverUrl,
      provider: provider,
      addedBy: SongAuthor(uid: by.uid, name: by.name, photoUrl: by.photoUrl),
      order: newOrder,
      createdAt: DateTime.now(),
    );

    await ref.add(song);
  }

  /// Remove a musica do documento.
  Future<void> remove({
    required String playlistId,
    required String songId,
  }) async {
    await _songsRef(playlistId).doc(songId).delete();
  }

  /// Atualiza apenas o campo `order` da musica.
  Future<void> reorder({
    required String playlistId,
    required String songId,
    required double newOrder,
  }) async {
    await firestore
        .collection('playlists')
        .doc(playlistId)
        .collection('songs')
        .doc(songId)
        .update(<String, dynamic>{'order': newOrder});
  }
}
