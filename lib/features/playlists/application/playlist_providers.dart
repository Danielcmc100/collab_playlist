import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import '../data/playlist_repository.dart';
import '../domain/playlist.dart';

/// Provider do repositorio de playlists.
final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository();
});

/// Observa as playlists do usuario autenticado.
///
/// Le o uid atual de [authStateProvider]; se deslogado, emite lista vazia.
final myPlaylistsProvider = StreamProvider<List<Playlist>>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) {
    return Stream.value(<Playlist>[]);
  }
  return ref.watch(playlistRepositoryProvider).watchMyPlaylists(uid);
});

/// Observa uma playlist especifica por id.
final playlistProvider = StreamProvider.family<Playlist, String>((ref, id) {
  return ref.watch(playlistRepositoryProvider).watchPlaylist(id);
});
