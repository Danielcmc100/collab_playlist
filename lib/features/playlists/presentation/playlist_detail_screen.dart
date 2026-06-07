import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/invite_link.dart';
import '../../auth/application/auth_providers.dart';
import '../../songs/presentation/add_song_form.dart';
import '../../songs/presentation/songs_list.dart';
import '../application/playlist_providers.dart';
import '../domain/playlist.dart';

/// Tela de detalhe de uma setlist colaborativa.
///
/// Observa [playlistProvider] para a playlist [playlistId] e renderiza:
/// cabecalho com codigo de convite copiavel, lista de membros (com destaque
/// para o dono) e acoes contextuais conforme o usuario seja dono ou membro.
class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistAsync = ref.watch(playlistProvider(playlistId));

    return playlistAsync.when(
      loading: () => Scaffold(
        appBar: _appBar(context),
        body: const SafeArea(
          top: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, stackTrace) => _UnavailableScaffold(),
      data: (playlist) {
        final currentUid = ref.watch(authStateProvider).value?.uid;
        final isOwner = currentUid != null && currentUid == playlist.ownerId;

        return Scaffold(
          appBar: _appBar(context, title: playlist.name),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _InviteCodeHeader(code: playlist.code),
                const SizedBox(height: 24),
                Text('Membros', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ..._buildMembers(
                  context,
                  ref,
                  playlist: playlist,
                  isOwner: isOwner,
                ),
                const SizedBox(height: 24),
                _songsSection(context),
                const SizedBox(height: 24),
                _buildActions(
                  context,
                  ref,
                  playlist: playlist,
                  isOwner: isOwner,
                  currentUid: currentUid,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  AppBar _appBar(BuildContext context, {String? title}) {
    return AppBar(
      leading: IconButton(
        tooltip: 'Voltar',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/'),
      ),
      title: title == null ? null : Text(title),
    );
  }

  /// Secao de musicas da setlist: titulo, botao de adicionar e a lista ao vivo.
  Widget _songsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Musicas', style: Theme.of(context).textTheme.titleMedium),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Adicionar'),
              onPressed: () => _openAddSong(context),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SongsList(playlistId: playlistId),
      ],
    );
  }

  /// Abre o formulario de adicionar musica em um bottom sheet.
  Future<void> _openAddSong(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: SingleChildScrollView(
            child: AddSongForm(playlistId: playlistId),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMembers(
    BuildContext context,
    WidgetRef ref, {
    required Playlist playlist,
    required bool isOwner,
  }) {
    return playlist.members.entries.map((entry) {
      final uid = entry.key;
      final member = entry.value;
      final memberIsOwner = uid == playlist.ownerId;

      return _MemberTile(
        member: member,
        isOwner: memberIsOwner,
        // Dono pode remover outros membros (nunca a si mesmo).
        onRemove: (isOwner && !memberIsOwner)
            ? () => ref
                  .read(playlistRepositoryProvider)
                  .removeMember(playlistId: playlistId, uid: uid)
            : null,
      );
    }).toList();
  }

  Widget _buildActions(
    BuildContext context,
    WidgetRef ref, {
    required Playlist playlist,
    required bool isOwner,
    required String? currentUid,
  }) {
    if (isOwner) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Excluir setlist'),
          onPressed: () => _confirmDelete(context, ref),
        ),
      );
    }

    // Membro nao-dono: apenas sair. Sem uid logado, nada a fazer.
    if (currentUid != null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          icon: const Icon(Icons.exit_to_app),
          label: const Text('Sair da setlist'),
          onPressed: () => ref
              .read(playlistRepositoryProvider)
              .leave(playlistId: playlistId, uid: currentUid),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir setlist'),
        content: const Text('Tem certeza? Esta acao nao pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(playlistRepositoryProvider).delete(playlistId);
    }
  }
}

/// Cabecalho com o codigo de convite e botao de copiar.
class _InviteCodeHeader extends StatelessWidget {
  const _InviteCodeHeader({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Codigo de convite',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(code, style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Copiar codigo',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Codigo copiado')));
              },
            ),
            IconButton(
              tooltip: 'Copiar link de convite',
              icon: const Icon(Icons.link),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: buildInviteLink(code)),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Link copiado')));
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de um membro: avatar, nome, marcador de dono e remover (opcional).
class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.isOwner,
    this.onRemove,
  });

  final PlaylistMember member;
  final bool isOwner;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final photoUrl = member.photoUrl;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
        child: hasPhoto ? null : Text(_initials(member.name)),
      ),
      title: Text(member.name),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isOwner)
            const Chip(
              label: Text('Dono'),
              visualDensity: VisualDensity.compact,
            ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Remover membro',
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }
}

/// Estado de playlist indisponivel (erro ou documento ausente).
class _UnavailableScaffold extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Voltar',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: const SafeArea(
        top: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48),
              SizedBox(height: 12),
              Text('Setlist indisponivel'),
            ],
          ),
        ),
      ),
    );
  }
}
