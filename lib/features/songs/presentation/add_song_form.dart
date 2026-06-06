import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import '../application/song_providers.dart';
import '../domain/track_metadata.dart';

/// Lista fixa de generos oferecidos como [ChoiceChip].
///
/// Reutilizavel em outras telas. A opcao "Outro" e tratada a parte e revela
/// um campo de texto livre para um genero customizado.
const kGenres = <String>[
  'Indie',
  'Rock',
  'MPB',
  'Pop',
  'Sertanejo',
  'Samba',
  'Pagode',
  'Funk',
  'Eletrônica',
  'Hip-Hop',
  'Jazz',
  'Clássica',
];

/// Rotulo da opcao que revela o campo de genero customizado.
const _kOutroLabel = 'Outro';

/// Formulario para adicionar uma musica a uma playlist.
///
/// Pensado para ser exibido em um bottom sheet / dialog, mas implementado como
/// um widget autossuficiente (uma [Column]/[Form]).
class AddSongForm extends ConsumerStatefulWidget {
  const AddSongForm({required this.playlistId, super.key});

  final String playlistId;

  @override
  ConsumerState<AddSongForm> createState() => _AddSongFormState();
}

class _AddSongFormState extends ConsumerState<AddSongForm> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  final _linkController = TextEditingController();
  final _customGenreController = TextEditingController();
  final _linkFocusNode = FocusNode();

  /// Genero selecionado dentre [kGenres] ou `null` quando nenhum/"Outro".
  String? _selectedGenre;

  /// `true` quando o chip "Outro" esta selecionado (revela campo livre).
  bool _customSelected = false;

  bool _submitting = false;
  bool _searching = false;
  bool _enrichingLink = false;
  bool _fieldsLocked = false;
  String? _coverUrl;
  String? _lastEnrichedLink;
  List<TrackMetadata> _results = const [];

  @override
  void initState() {
    super.initState();
    _linkFocusNode.addListener(_onLinkFocusChanged);
  }

  @override
  void dispose() {
    _linkFocusNode
      ..removeListener(_onLinkFocusChanged)
      ..dispose();
    _searchController.dispose();
    _titleController.dispose();
    _artistController.dispose();
    _linkController.dispose();
    _customGenreController.dispose();
    super.dispose();
  }

  void _onLinkFocusChanged() {
    if (!_linkFocusNode.hasFocus) {
      _enrichLink();
    }
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.length < 2 || _searching) return;

    setState(() {
      _searching = true;
      _results = const [];
    });

    final results = await ref.read(metadataServiceProvider).searchByName(query);
    if (!mounted) return;

    setState(() {
      _searching = false;
      _results = results;
      if (results.isEmpty) _fieldsLocked = false;
    });

    if (results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhuma música encontrada. Preencha manualmente.'),
        ),
      );
    }
  }

  void _selectResult(TrackMetadata metadata) {
    _titleController.text = metadata.title;
    _artistController.text = metadata.artist ?? '';
    _linkController.text = metadata.link ?? '';
    setState(() {
      _coverUrl = metadata.coverUrl;
      _fieldsLocked = true;
      _results = const [];
      _lastEnrichedLink = metadata.link;
    });
  }

  void _enableManualMode() {
    setState(() {
      _fieldsLocked = false;
      _results = const [];
      _coverUrl = null;
    });
  }

  Future<void> _enrichLink() async {
    final link = _linkController.text.trim();
    if (link.isEmpty ||
        link == _lastEnrichedLink ||
        _enrichingLink ||
        _fieldsLocked) {
      return;
    }

    setState(() => _enrichingLink = true);
    final metadata = await ref
        .read(metadataServiceProvider)
        .enrichFromLink(link);
    if (!mounted) return;

    setState(() {
      _enrichingLink = false;
      _lastEnrichedLink = link;
      if (metadata != null) {
        _titleController.text = metadata.title;
        if (_artistController.text.trim().isEmpty && metadata.artist != null) {
          _artistController.text = metadata.artist!;
        }
        _coverUrl = metadata.coverUrl;
      }
    });
  }

  /// Genero efetivo a ser enviado ao repositorio.
  String get _effectiveGenre {
    if (_customSelected) return _customGenreController.text.trim();
    return _selectedGenre ?? '';
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);

    final user = ref.read(authStateProvider).value;
    final artist = _artistController.text.trim();
    final link = _linkController.text.trim();

    try {
      await ref
          .read(songRepositoryProvider)
          .add(
            playlistId: widget.playlistId,
            title: _titleController.text.trim(),
            artist: artist.isEmpty ? null : artist,
            genre: _effectiveGenre,
            link: link.isEmpty ? null : link,
            coverUrl: _coverUrl,
            by: user!,
          );

      if (!mounted) return;

      _searchController.clear();
      _titleController.clear();
      _artistController.clear();
      _linkController.clear();
      _customGenreController.clear();
      setState(() {
        _selectedGenre = null;
        _customSelected = false;
        _fieldsLocked = false;
        _coverUrl = null;
        _results = const [];
        _lastEnrichedLink = null;
      });

      Navigator.of(context).maybePop();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mantem o provider de autenticacao ativo para que o usuario atual esteja
    // disponivel via `ref.read(...).value` no momento do submit.
    ref.watch(authStateProvider);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Buscar música',
              hintText: 'Digite pelo menos 2 caracteres',
              suffixIcon: _searching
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
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final result = _results[index];
                  return ListTile(
                    dense: true,
                    leading: _MetadataCover(url: result.coverUrl),
                    title: Text(result.title),
                    subtitle: result.artist == null
                        ? null
                        : Text(result.artist!),
                    onTap: () => _selectResult(result),
                  );
                },
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _enableManualMode,
              child: const Text('Inserir manualmente'),
            ),
          ),
          TextFormField(
            controller: _titleController,
            readOnly: _fieldsLocked,
            decoration: const InputDecoration(labelText: 'Título'),
            textInputAction: TextInputAction.next,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Informe o título';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _artistController,
            readOnly: _fieldsLocked,
            decoration: const InputDecoration(labelText: 'Artista'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _linkController,
            focusNode: _linkFocusNode,
            decoration: const InputDecoration(
              labelText: 'Link',
              hintText: 'Spotify, YouTube ou outro',
            ),
            keyboardType: TextInputType.url,
            onFieldSubmitted: (_) => _enrichLink(),
          ),
          const SizedBox(height: 16),
          const Align(alignment: Alignment.centerLeft, child: Text('Gênero')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final genre in kGenres)
                ChoiceChip(
                  label: Text(genre),
                  selected: !_customSelected && _selectedGenre == genre,
                  onSelected: (selected) {
                    setState(() {
                      _customSelected = false;
                      _selectedGenre = selected ? genre : null;
                    });
                  },
                ),
              ChoiceChip(
                label: const Text(_kOutroLabel),
                selected: _customSelected,
                onSelected: (selected) {
                  setState(() {
                    _customSelected = selected;
                    if (selected) _selectedGenre = null;
                  });
                },
              ),
            ],
          ),
          if (_customSelected) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _customGenreController,
              decoration: const InputDecoration(labelText: 'Outro gênero'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: const Text('Adicionar'),
          ),
        ],
      ),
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
