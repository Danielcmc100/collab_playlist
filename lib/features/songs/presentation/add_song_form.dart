import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import '../application/song_providers.dart';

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
  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  final _linkController = TextEditingController();
  final _customGenreController = TextEditingController();

  /// Genero selecionado dentre [kGenres] ou `null` quando nenhum/"Outro".
  String? _selectedGenre;

  /// `true` quando o chip "Outro" esta selecionado (revela campo livre).
  bool _customSelected = false;

  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _linkController.dispose();
    _customGenreController.dispose();
    super.dispose();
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
      await ref.read(songRepositoryProvider).add(
            playlistId: widget.playlistId,
            title: _titleController.text.trim(),
            artist: artist.isEmpty ? null : artist,
            genre: _effectiveGenre,
            link: link.isEmpty ? null : link,
            by: user!,
          );

      if (!mounted) return;

      _titleController.clear();
      _artistController.clear();
      _linkController.clear();
      _customGenreController.clear();
      setState(() {
        _selectedGenre = null;
        _customSelected = false;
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
            controller: _titleController,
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
            decoration: const InputDecoration(labelText: 'Artista'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _linkController,
            decoration: const InputDecoration(
              labelText: 'Link',
              hintText: 'Spotify, YouTube ou outro',
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Gênero'),
          ),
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
