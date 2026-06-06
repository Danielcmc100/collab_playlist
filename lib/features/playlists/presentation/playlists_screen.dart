import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/auth_providers.dart';
import '../application/playlist_providers.dart';
import 'join_dialog.dart';

/// Tela inicial: lista as setlists do usuario e permite criar novas.
class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(myPlaylistsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Minhas Setlists'),
        actions: [
          IconButton(
            tooltip: 'Entrar por codigo',
            icon: const Icon(Icons.group_add),
            onPressed: () => showJoinByCodeDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: playlistsAsync.when(
          data: (playlists) {
            if (playlists.isEmpty) {
              return const _EmptyState();
            }
            return ListView.builder(
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return ListTile(
                  title: Text(playlist.name),
                  subtitle: Text('Codigo: ${playlist.code}'),
                  onTap: () => context.go('/playlist/${playlist.id}'),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nao foi possivel carregar suas setlists. Tente novamente.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCreateDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openCreateDialog(BuildContext context, WidgetRef ref) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => const _CreatePlaylistDialog(),
    );
  }
}

/// Estado vazio exibido quando o usuario ainda nao tem setlists.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.queue_music, size: 72),
            SizedBox(height: 16),
            Text(
              'Nenhuma setlist ainda',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Toque no botao + para criar sua primeira setlist.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog para criar uma nova setlist com validacao de nome.
class _CreatePlaylistDialog extends ConsumerStatefulWidget {
  const _CreatePlaylistDialog();

  @override
  ConsumerState<_CreatePlaylistDialog> createState() =>
      _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState extends ConsumerState<_CreatePlaylistDialog> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Informe um nome');
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voce precisa estar logado.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await ref
          .read(playlistRepositoryProvider)
          .create(name: name, owner: user);
      if (!mounted) return;
      Navigator.of(context).pop();
      context.go('/playlist/${created.id}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao criar a setlist.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova setlist'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: 'Nome', errorText: _errorText),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _submitting ? null : _submit,
          child: const Text('Criar'),
        ),
      ],
    );
  }
}
