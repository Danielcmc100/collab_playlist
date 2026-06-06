import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/song_repository.dart';
import '../domain/song.dart';

/// Provider do repositorio de musicas.
final songRepositoryProvider = Provider<SongRepository>((ref) {
  return SongRepository();
});

/// Stream das musicas de uma playlist, ordenadas por `order`.
///
/// Parametrizado pelo `playlistId` via `family`.
final songsProvider = StreamProvider.family<List<Song>, String>(
  (ref, playlistId) {
    return ref.watch(songRepositoryProvider).watchSongs(playlistId);
  },
);
