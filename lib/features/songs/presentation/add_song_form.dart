import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import '../application/song_providers.dart';
import '../domain/track_metadata.dart';

/// Busca e adiciona uma musica a uma playlist.
///
/// A selecao de um resultado persiste a musica imediatamente e fecha o
/// bottom sheet. Nao ha preenchimento manual neste fluxo.
class AddSongForm extends ConsumerStatefulWidget {
  const AddSongForm({required this.playlistId, super.key});

  final String playlistId;

  @override
  ConsumerState<AddSongForm> createState() => _AddSongFormState();
}

class _AddSongFormState extends ConsumerState<AddSongForm> {
  final _searchController = TextEditingController();

  bool _searching = false;
  bool _adding = false;
  List<TrackMetadata> _results = const [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.length < 2 || _searching || _adding) return;

    setState(() {
      _searching = true;
      _results = const [];
    });

    final results = await ref.read(metadataServiceProvider).searchByName(query);
    if (!mounted) return;

    setState(() {
      _searching = false;
      _results = results;
    });

    if (results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma música encontrada.')),
      );
    }
  }

  Future<void> _selectResult(TrackMetadata metadata) async {
    if (_adding) return;
    setState(() => _adding = true);

    final user = ref.read(authStateProvider).value;
    try {
      await ref
          .read(songRepositoryProvider)
          .add(
            playlistId: widget.playlistId,
            title: metadata.title,
            artist: metadata.artist,
            genre: '',
            link: metadata.link,
            coverUrl: metadata.coverUrl,
            by: user!,
          );

      if (mounted) Navigator.of(context).maybePop();
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authStateProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _searchController,
          autofocus: true,
          enabled: !_adding,
          decoration: InputDecoration(
            labelText: 'Buscar música',
            hintText: 'Digite pelo menos 2 caracteres',
            suffixIcon: _searching || _adding
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    tooltip: 'Buscar',
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                  ),
          ),
          textInputAction: TextInputAction.search,
          onFieldSubmitted: (_) => _search(),
        ),
        if (_results.isNotEmpty) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final result = _results[index];
                return ListTile(
                  enabled: !_adding,
                  leading: _MetadataCover(url: result.coverUrl),
                  title: Text(result.title),
                  subtitle: result.artist == null ? null : Text(result.artist!),
                  onTap: () => _selectResult(result),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _MetadataCover extends StatelessWidget {
  const _MetadataCover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final coverUrl = url;
    if (coverUrl == null || coverUrl.isEmpty) {
      return const SizedBox.square(
        dimension: 40,
        child: Icon(Icons.music_note),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        coverUrl,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            const SizedBox.square(dimension: 40, child: Icon(Icons.music_note)),
      ),
    );
  }
}
