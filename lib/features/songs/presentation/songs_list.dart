import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../preferences/application/preferred_platform_providers.dart';
import '../application/song_providers.dart';
import '../domain/song.dart';

final songUrlLauncherProvider = Provider<Future<bool> Function(Uri)>((ref) {
  return (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
});

/// Lista de musicas de uma playlist, com reordenacao e remocao.
///
/// Projetada para ser embutida na tela de detalhe da playlist (dentro de um
/// scroll view), por isso usa `shrinkWrap` e `NeverScrollableScrollPhysics`.
class SongsList extends ConsumerWidget {
  const SongsList({super.key, required this.playlistId});

  final String playlistId;

  /// Icone correspondente ao provider da musica.
  IconData _providerIcon(SongProvider provider) {
    switch (provider) {
      case SongProvider.spotify:
        return Icons.music_note;
      case SongProvider.youtube:
        return Icons.smart_display;
      case SongProvider.other:
        return Icons.link;
    }
  }

  /// Abre uma busca da musica na plataforma preferida.
  Future<void> _openLink(WidgetRef ref, Song song) async {
    final platform = ref.read(preferredPlatformProvider).value;
    if (platform == null) return;
    final uri = platform.searchUri(title: song.title, artist: song.artist);
    await ref.read(songUrlLauncherProvider)(uri);
  }

  /// Calcula a nova `order` da musica movida com base nos novos vizinhos.
  void _onReorder(WidgetRef ref, List<Song> songs, int oldIndex, int newIndex) {
    // Quirk do ReorderableListView: ao mover para baixo, newIndex vem com +1.
    var targetIndex = newIndex;
    if (oldIndex < targetIndex) {
      targetIndex -= 1;
    }
    if (targetIndex == oldIndex) return;

    final movedSong = songs[oldIndex];

    // Lista sem a musica movida, para identificar os vizinhos pela posicao.
    final remaining = [...songs]..removeAt(oldIndex);

    final double newOrder;
    if (targetIndex <= 0) {
      // Movida para o topo.
      newOrder = remaining.first.order - 1000;
    } else if (targetIndex >= remaining.length) {
      // Movida para o fim.
      newOrder = remaining.last.order + 1000;
    } else {
      final prev = remaining[targetIndex - 1];
      final next = remaining[targetIndex];
      newOrder = (prev.order + next.order) / 2;
    }

    ref
        .read(songRepositoryProvider)
        .reorder(
          playlistId: playlistId,
          songId: movedSong.id,
          newOrder: newOrder,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(songsProvider(playlistId));
    final preferredPlatform = ref.watch(preferredPlatformProvider).value;

    return songsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stackTrace) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Nao foi possivel carregar as musicas.'),
        ),
      ),
      data: (songs) {
        if (songs.isEmpty) {
          return const _EmptyState();
        }

        return ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: songs.length,
          onReorder: (oldIndex, newIndex) =>
              _onReorder(ref, songs, oldIndex, newIndex),
          itemBuilder: (context, index) {
            final song = songs[index];
            final author = song.addedBy.name ?? 'alguem';
            final artist = song.artist;
            final subtitle = artist == null || artist.isEmpty
                ? 'adicionada por $author'
                : '$artist · adicionada por $author';

            return ListTile(
              key: ValueKey(song.id),
              leading: _SongCover(
                coverUrl: song.coverUrl,
                fallbackIcon: _providerIcon(song.provider),
              ),
              title: Text(song.title),
              subtitle: Text(subtitle),
              onTap: preferredPlatform == null
                  ? null
                  : () => _openLink(ref, song),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remover',
                    onPressed: () => ref
                        .read(songRepositoryProvider)
                        .remove(playlistId: playlistId, songId: song.id),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SongCover extends StatelessWidget {
  const _SongCover({required this.coverUrl, required this.fallbackIcon});

  final String? coverUrl;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final url = coverUrl;
    if (url == null || url.isEmpty) return Icon(fallbackIcon);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        url,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            SizedBox.square(dimension: 40, child: Icon(fallbackIcon)),
      ),
    );
  }
}

/// Estado vazio exibido quando a playlist ainda nao tem musicas.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.library_music_outlined, size: 48),
          SizedBox(height: 12),
          Text(
            'Nenhuma musica ainda',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text('adicionar primeira musica'),
        ],
      ),
    );
  }
}
